//! Dropping branches whose condition is decided at compile time.
//!
//! Two facts a compiled binary knows that a Python process does not: the
//! platform it targets, and that `typing.TYPE_CHECKING` is `False`. Real
//! libraries branch on both, and pyib was lowering *all* the arms -- so a
//! Linux build still had to make sense of a `win32` block it could never run.
//!
//! That is not just wasted work, it is the difference between compiling and
//! not. `platformdirs/unix.py` opens with
//!
//! ```python
//! if sys.platform == "win32":
//!     def getuid() -> int: ...
//! else:
//!     from os import getuid
//! ```
//!
//! which binds one name two ways. pyib refuses that, correctly: it resolves
//! names without any notion of statement order, so it cannot say which binding
//! is live. Once the dead arm is gone there is only one binding and the
//! question does not arise.
//!
//! Unreachable instructions are rewritten to `NOP` in place rather than
//! removed. Offsets stay put, so jump targets and the exception table keep
//! meaning exactly what they meant, and every analysis pass already filters
//! `NOP` out of its instruction list -- which is what makes the dead binding
//! invisible to them without touching a single one.

use super::*;

/// A value pyib knows at compile time.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum ConstValue {
    Str(&'static str),
    Bool(bool),
}

/// Module-level names bound exactly once, to a boolean literal, keyed
/// `module:name`.
///
/// `TYPE_CHECKING = False` written out longhand is common in generated files --
/// `platformdirs/version.py` does it rather than importing from `typing` --
/// and the `if TYPE_CHECKING:` that follows guards the same kind of
/// type-only code. Requiring a single binding is what makes this safe without
/// modelling statement order: a name assigned once cannot be anything else at
/// any point in the module.
fn module_constant_bools(units: &[CodeUnit]) -> HashMap<String, bool> {
    let mut found: HashMap<String, bool> = HashMap::new();
    let mut rebound: HashSet<String> = HashSet::new();

    for unit in units {
        let significant: Vec<&PyInstruction> = unit
            .instructions
            .iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        for (index, instruction) in significant.iter().enumerate() {
            let binds_globally = match instruction.opname.as_str() {
                "STORE_NAME" => unit.is_module_body,
                "STORE_GLOBAL" => true,
                _ => false,
            };
            if !binds_globally {
                continue;
            }
            let Some(name) = extract_name(instruction) else {
                continue;
            };
            let key = qualify(&unit.module, &name);
            // A second binding, anywhere, and the name is off the table.
            if found.remove(&key).is_some() {
                rebound.insert(key.clone());
            }
            if rebound.contains(&key) {
                continue;
            }
            let value = significant
                .get(index.wrapping_sub(1))
                .filter(|previous| previous.opname == "LOAD_CONST")
                .and_then(|previous| previous.argval.as_bool());
            match value {
                Some(value) => {
                    found.insert(key, value);
                }
                None => {
                    rebound.insert(key);
                }
            }
        }
    }
    found
}

/// The compile-time value of a bare name: an alias into a builtin module
/// (`from sys import platform`, `from typing import TYPE_CHECKING`) or a
/// module-level boolean constant.
fn resolve_name(
    module: &str,
    aliases: &HashMap<String, String>,
    constants: &HashMap<String, bool>,
    name: &str,
) -> Option<ConstValue> {
    if let Some(value) = constants.get(&qualify(module, name)) {
        return Some(ConstValue::Bool(*value));
    }
    let target = aliases.get(&qualify(module, name))?;
    let (source, member) = split_unit_name(target);
    resolve_member(source, member)
}

/// The compile-time value of `module.member`.
fn resolve_member(module: &str, member: &str) -> Option<ConstValue> {
    if let Some(text) = builtin_string_constant(module, member) {
        return Some(ConstValue::Str(text));
    }
    builtin_bool_constant(module, member).map(ConstValue::Bool)
}

/// The compile-time value of the operand ending at `index`, which is either a
/// bare name (`platform`) or a module attribute (`sys.platform`).
fn operand_value(
    unit: &CodeUnit,
    significant: &[&PyInstruction],
    index: usize,
    aliases: &HashMap<String, String>,
    module_refs: &HashMap<String, String>,
    constants: &HashMap<String, bool>,
) -> Option<ConstValue> {
    let last = significant.get(index)?;
    if last.opname == "LOAD_ATTR" || last.opname == "LOAD_METHOD" {
        let member = extract_name(last)?;
        let base = significant.get(index.wrapping_sub(1))?;
        if !matches!(base.opname.as_str(), "LOAD_NAME" | "LOAD_GLOBAL") {
            return None;
        }
        let base_name = extract_name(base)?;
        let source = module_refs.get(&qualify(&unit.module, &base_name))?;
        return resolve_member(source, &member);
    }
    if matches!(last.opname.as_str(), "LOAD_NAME" | "LOAD_GLOBAL") {
        let name = extract_name(last)?;
        return resolve_name(&unit.module, aliases, constants, &name);
    }
    None
}

/// Whether the conditional jump at `jump_index` is always taken, always not
/// taken, or unknown.
///
/// Only two shapes are recognised, because only two occur: a bare compile-time
/// boolean (`if TYPE_CHECKING:`) and a comparison of a compile-time string
/// against a literal (`if sys.platform == "win32":`). Anything else returns
/// `None` and both arms stay live, which is always the safe answer.
fn jump_is_taken(
    unit: &CodeUnit,
    significant: &[&PyInstruction],
    jump_index: usize,
    aliases: &HashMap<String, String>,
    module_refs: &HashMap<String, String>,
    constants: &HashMap<String, bool>,
) -> Option<bool> {
    let jump = significant.get(jump_index)?;
    let jumps_on_true = jump.opname.contains("IF_TRUE");
    let previous = significant.get(jump_index.wrapping_sub(1))?;

    let value = if previous.opname == "COMPARE_OP" {
        let symbol = previous.argrepr.trim();
        if symbol != "==" && symbol != "!=" {
            return None;
        }
        let literal = significant.get(jump_index.wrapping_sub(2))?;
        if literal.opname != "LOAD_CONST" {
            return None;
        }
        let expected = literal.argval.as_str()?;
        let ConstValue::Str(actual) = operand_value(
            unit,
            significant,
            jump_index.wrapping_sub(3),
            aliases,
            module_refs,
            constants,
        )?
        else {
            return None;
        };
        let equal = actual == expected;
        if symbol == "==" {
            equal
        } else {
            !equal
        }
    } else {
        match operand_value(
            unit,
            significant,
            jump_index.wrapping_sub(1),
            aliases,
            module_refs,
            constants,
        )? {
            ConstValue::Bool(value) => value,
            // A string is truthy unless empty, but no real code branches on a
            // bare `sys.platform`, so this stays unhandled rather than guessed.
            ConstValue::Str(_) => return None,
        }
    };

    // `POP_JUMP_IF_TRUE` jumps when the value is true, `POP_JUMP_IF_FALSE` when
    // it is false.
    Some(value == jumps_on_true)
}

/// Instruction indices reachable from the unit's entry, given what the constant
/// conditions decide.
///
/// Returns `None` when anything about the control flow is unexpected -- an
/// unreadable jump target, a target that is not an instruction boundary. The
/// caller then prunes nothing, which is the only safe way to be wrong here.
fn reachable_indices(unit: &CodeUnit, decisions: &HashMap<usize, bool>) -> Option<HashSet<usize>> {
    let index_of: HashMap<usize, usize> = unit
        .instructions
        .iter()
        .enumerate()
        .map(|(index, instruction)| (instruction.offset, index))
        .collect();

    let successors = |index: usize| -> Option<Vec<usize>> {
        let instruction = &unit.instructions[index];
        let opname = instruction.opname.as_str();
        let fallthrough = index + 1;
        if is_unconditional_jump(opname) {
            let target = jump_target(instruction).ok()?;
            return Some(vec![*index_of.get(&target)?]);
        }
        if is_conditional_jump(opname) {
            let target = *index_of.get(&jump_target(instruction).ok()?)?;
            return Some(match decisions.get(&instruction.offset) {
                Some(true) => vec![target],
                Some(false) => vec![fallthrough],
                None => vec![target, fallthrough],
            });
        }
        if is_iteration_step(opname) {
            let target = *index_of.get(&jump_target(instruction).ok()?)?;
            return Some(vec![target, fallthrough]);
        }
        if matches!(
            opname,
            "RETURN_VALUE" | "RETURN_CONST" | "RERAISE" | "RAISE_VARARGS"
        ) {
            return Some(Vec::new());
        }
        Some(vec![fallthrough])
    };

    let mut reachable: HashSet<usize> = HashSet::new();
    let mut pending = vec![0usize];
    loop {
        while let Some(index) = pending.pop() {
            if index >= unit.instructions.len() || !reachable.insert(index) {
                continue;
            }
            pending.extend(successors(index)?);
        }

        // A handler is reachable if anything it covers is. Re-run until that
        // settles, since a handler body can reach code that another handler
        // covers.
        let mut grew = false;
        for entry in &unit.exception_table {
            let target = match index_of.get(&entry.target) {
                Some(target) => *target,
                None => continue,
            };
            if reachable.contains(&target) {
                continue;
            }
            let covered = reachable.iter().any(|index| {
                let offset = unit.instructions[*index].offset;
                offset >= entry.start && offset < entry.end
            });
            if covered {
                pending.push(target);
                grew = true;
            }
        }
        if !grew && pending.is_empty() {
            break;
        }
    }
    Some(reachable)
}

/// `co_name` of the code object a `LOAD_CONST` pushes, if it pushes one.
fn loaded_code_name(instruction: &PyInstruction) -> Option<&str> {
    if instruction.opname != "LOAD_CONST" {
        return None;
    }
    code_object_name(instruction.argval.as_str()?)
}

/// Rewrite unreachable instructions to `NOP`, and drop the units that only
/// unreachable code ever defined.
///
/// Dropping the units matters as much as the rewrite. `platformdirs/unix.py`
/// defines a `getuid` in its `win32` arm; blanking the `STORE_NAME` hides the
/// *binding*, but the function's code object is still a unit, and
/// `resolve_symbol` prefers a defined function over an import alias -- so
/// `getuid()` would have resolved to the dead stub that raises.
pub(crate) fn prune_dead_code(
    units: &mut Vec<CodeUnit>,
    aliases: &HashMap<String, String>,
    module_refs: &HashMap<String, String>,
) {
    // Per module: code objects still loaded from live code, and ones only dead
    // code loaded. A name in both stays -- it is defined somewhere reachable.
    let mut live_code: HashSet<(String, String)> = HashSet::new();
    let mut dead_code: HashSet<(String, String)> = HashSet::new();
    let constants = module_constant_bools(units);

    for unit in units.iter_mut() {
        let significant: Vec<(usize, &PyInstruction)> = unit
            .instructions
            .iter()
            .enumerate()
            .filter(|(_, i)| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        let significant_only: Vec<&PyInstruction> =
            significant.iter().map(|(_, i)| *i).collect();

        let mut decisions = HashMap::new();
        for (slot, instruction) in significant_only.iter().enumerate() {
            if !is_conditional_jump(&instruction.opname) {
                continue;
            }
            if let Some(taken) = jump_is_taken(
                unit,
                &significant_only,
                slot,
                aliases,
                module_refs,
                &constants,
            ) {
                decisions.insert(instruction.offset, taken);
            }
        }
        if decisions.is_empty() {
            for instruction in &unit.instructions {
                if let Some(name) = loaded_code_name(instruction) {
                    live_code.insert((unit.module.clone(), name.to_owned()));
                }
            }
            continue;
        }

        let Some(reachable) = reachable_indices(unit, &decisions) else {
            continue;
        };

        for (index, instruction) in unit.instructions.iter().enumerate() {
            if let Some(name) = loaded_code_name(instruction) {
                let key = (unit.module.clone(), name.to_owned());
                if reachable.contains(&index) {
                    live_code.insert(key);
                } else {
                    dead_code.insert(key);
                }
            }
        }

        // An entry whose handler is unreachable covers only dead code: the
        // walk above makes a handler reachable as soon as anything it covers
        // is. Its handler is about to become `NOP`s, which no block starts at,
        // so keeping the entry made lowering refuse the whole unit ("an
        // exception handler target is not a block leader") -- 3.12's inlined
        // comprehension in a pruned `if FLAG:` arm, whose cleanup handler sits
        // after the function's return.
        let target_index: HashMap<usize, usize> = unit
            .instructions
            .iter()
            .enumerate()
            .map(|(index, instruction)| (instruction.offset, index))
            .collect();
        unit.exception_table.retain(|entry| {
            target_index.get(&entry.target).is_none_or(|index| reachable.contains(index))
        });

        for (index, instruction) in unit.instructions.iter_mut().enumerate() {
            if reachable.contains(&index) {
                continue;
            }
            instruction.opname = "NOP".to_owned();
            instruction.arg = None;
            instruction.argval = JsonValue::Null;
            instruction.argrepr = String::new();
        }
    }

    let dropped: HashSet<String> = dead_code
        .difference(&live_code)
        .map(|(module, name)| qualify(module, name))
        .collect();
    if dropped.is_empty() {
        return;
    }
    // Anything nested inside a dropped definition goes with it.
    units.retain(|unit| {
        !dropped.contains(&unit.name)
            && !dropped
                .iter()
                .any(|gone| unit.name.starts_with(&format!("{gone}.")))
    });
}

/// Drop modules nothing reachable imports any more.
///
/// The bridge walks imports from the source text, so it collects a module named
/// in a branch that cannot run. `platformdirs/__init__.py` imports `windows`,
/// `macos`, and `android` from arms selected by `sys.platform`, and `windows`
/// opens with `import ctypes` -- a module pyib has no answer for. Its body
/// cannot be stubbed, so unless the module goes away entirely, a Linux build
/// fails on code it would never run.
///
/// Reachability starts at `__main__` and follows the imports that survived
/// pruning. A package counts as reached by any of its submodules, since
/// importing `pkg.sub` runs `pkg/__init__.py` first.
pub(crate) fn prune_unused_modules(units: &mut Vec<CodeUnit>) {
    let import_names = collect_import_names(units);
    let import_members = collect_import_from_symbols(units);
    let known: HashSet<&str> = units.iter().map(|unit| unit.module.as_str()).collect();

    let mut live: HashSet<String> = HashSet::new();
    let mut pending = vec!["__main__".to_owned()];
    while let Some(module) = pending.pop() {
        if !live.insert(module.clone()) {
            continue;
        }
        // Importing `a.b.c` runs `a` and `a.b` on the way.
        let parts: Vec<&str> = module.split('.').collect();
        for depth in 1..parts.len() {
            pending.push(parts[..depth].join("."));
        }
        for unit in units.iter().filter(|unit| unit.module == module) {
            for instruction in &unit.instructions {
                // `from pkg import child` loads pkg.child even when no unit
                // spells IMPORT_NAME pkg.child. Discovery has already resolved
                // whether that member is a submodule; retain its initializer
                // and transitive imports instead of deleting its storage.
                if instruction.opname == "IMPORT_FROM" {
                    if let Some(target) = import_members.get(&(unit.name.clone(), instruction.offset)) {
                        if let Some((source, member)) = target.rsplit_once(':') {
                            let child = format!("{source}.{member}");
                            if known.contains(child.as_str()) {
                                pending.push(child);
                            }
                        }
                    }
                }
                if instruction.opname != "IMPORT_NAME" {
                    continue;
                }
                if let Some(target) = import_names.get(&(unit.name.clone(), instruction.offset)) {
                    pending.push(target.clone());
                }
            }
        }
    }

    units.retain(|unit| live.contains(&unit.module));
}

/// Work out which modules cannot be built at all, drop them, and report them so
/// their import sites can trap instead.
///
/// `platformdirs/__init__.py` imports `platformdirs.android` from a branch
/// guarded by `os.getenv("ANDROID_DATA")` -- a runtime test, so no amount of
/// constant folding removes it -- and `android.py` opens with `import re`.
/// There is no regex engine here and there is not going to be one, so that
/// module simply cannot exist.
///
/// Making the *import site* the failure point is what keeps the rest
/// compilable: the branch is not taken on any machine that is not Android, and
/// if it ever were, the program says so and exits rather than doing something
/// else. This is the same trade the per-unit stubs make, one level up.
///
/// Unavailability propagates: a module body that imports something unavailable
/// cannot finish running, so the module it defines is unavailable too. Reaching
/// `__main__` is where it stops being a trade -- the script's own imports are
/// not optional, so that is still a compile error naming the module.
pub(crate) fn resolve_unavailable_modules(
    units: &mut Vec<CodeUnit>,
    known_modules: &HashSet<String>,
    already_failed: &HashSet<String>,
) -> Result<HashSet<String>, String> {
    let import_names = collect_import_names(units);
    let mut unavailable: HashSet<String> = import_names
        .values()
        .filter(|target| !known_modules.contains(*target))
        .cloned()
        .collect();
    unavailable.extend(already_failed.iter().cloned());

    // The script's own imports are not optional: if the file in front of the
    // user names a module pyib has no answer for, saying so at compile time is
    // more use than a binary that dies when it reaches the line. Library code
    // gets the opposite treatment, because a library always imports more than
    // any one caller needs.
    for unit in units.iter().filter(|unit| unit.module == "__main__") {
        for instruction in &unit.instructions {
            if instruction.opname != "IMPORT_NAME" {
                continue;
            }
            let Some(target) = import_names.get(&(unit.name.clone(), instruction.offset)) else {
                continue;
            };
            if unavailable.contains(target) {
                return Err(error_at(
                    instruction,
                    format!(
                        "cannot import '{target}': no compilable Python source or native \
                         builtin implementation was found; use PYIB_PACKAGE_PATH for \
                         additional source directories"
                    ),
                ));
            }
        }
    }

    units.retain(|unit| !unavailable.contains(&unit.module));
    Ok(unavailable)
}
