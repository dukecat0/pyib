//! Homogeneous values of local dictionaries, joined over allocation aliases.
//! Unmodelled mutators and every escape invalidate the entire alias class.
use super::{
    escape::Aliases,
    tags::{Tag, TagInfo},
    types::{Builtin, Func, Inst, ValueId},
};
use std::collections::{HashMap, HashSet};

pub fn infer(func: &Func, tags: &TagInfo) -> HashMap<ValueId, Tag> {
    let mut progress = crate::telemetry::Analysis::new("dictionary_values");
    if !func
        .blocks
        .iter()
        .flat_map(|b| &b.insts)
        .any(|i| matches!(i, Inst::BuildMap { .. }))
    {
        progress.settled();
        return HashMap::new();
    }
    let aliases = Aliases::of(func);
    let definitions: HashMap<_, _> = func
        .blocks
        .iter()
        .flat_map(|b| &b.insts)
        .filter_map(|i| i.defined_value().map(|v| (v, i)))
        .collect();
    let mut facts = HashMap::new();
    for inst in definitions.values() {
        if let Inst::BuildMap { dst, .. } = inst {
            facts.insert(aliases.root_of(*dst), Tag::Bottom);
        }
    }
    let mut invalid = HashSet::new();
    // Rebinding may join a caller value or another kind of allocation into the
    // same alias class. Every concrete producer must be a dictionary.
    for (value, inst) in &definitions {
        let root = aliases.root_of(*value);
        if facts.contains_key(&root)
            && !matches!(inst, Inst::BuildMap { .. } | Inst::LoadLocal { .. })
        {
            invalid.insert(root);
        }
    }
    let mut writes: Vec<(ValueId, ValueId)> = vec![];
    let safe_key = |key| {
        matches!(
            tags.tag(key),
            Tag::Str | Tag::Int | Tag::Float | Tag::Bool | Tag::None | Tag::NotImplemented
        )
    };
    for block in &func.blocks {
        for inst in &block.insts {
            match inst {
                Inst::BuildMap { dst, pairs } => {
                    let root = aliases.root_of(*dst);
                    for (key, value) in pairs {
                        if !safe_key(*key) {
                            invalid.insert(root);
                        }
                        writes.push((root, *value));
                    }
                }
                Inst::SetSubscript {
                    container,
                    index,
                    value,
                } if facts.contains_key(&aliases.root_of(*container)) => {
                    let root = aliases.root_of(*container);
                    if !safe_key(*index) {
                        invalid.insert(root);
                    }
                    writes.push((root, *value));
                }
                Inst::LoadLocal { dst, local } if (local.0 as usize) < func.param_count => {
                    invalid.insert(aliases.root_of(*dst));
                }
                _ => {}
            }
            // Examine each occurrence separately: d[d] = d must not hide an
            // escape just because the receiver is a supported write.
            for value in inst.used_values() {
                let root = aliases.root_of(value);
                if !facts.contains_key(&root) {
                    continue;
                }
                let allowed = match inst {
                    Inst::StoreLocal { .. } => true,
                    Inst::Subscript {
                        container, index, ..
                    } => value == *container && value != *index && safe_key(*index),
                    Inst::SetSubscript {
                        container,
                        index,
                        value: stored,
                    } => value == *container && value != *index && value != *stored,
                    Inst::CallBuiltin {
                        builtin: Builtin::Len,
                        ..
                    } => true,
                    Inst::CallMethod {
                        obj, name, args, ..
                    } => {
                        value == *obj
                            && name == "get"
                            && !args.contains(obj)
                            && args.first().is_some_and(|k| safe_key(*k))
                    }
                    _ => false,
                };
                if !allowed {
                    invalid.insert(root);
                }
            }
        }
        if let super::types::Terminator::Return(v)
        | super::types::Terminator::Yield { value: v, .. }
        | super::types::Terminator::Suspend { value: v, .. } = block.term
        {
            invalid.insert(aliases.root_of(v));
        }
    }
    facts.retain(|root, _| !invalid.contains(root));
    if facts.is_empty() {
        progress.settled();
        return HashMap::new();
    }
    let mut settled = false;
    for _ in 0..(facts.len() * 4 + 8) {
        progress.step();
        let previous = facts.clone();
        for (root, value) in &writes {
            if let Some(old) = facts.get(root).copied() {
                let tag = value_tag(
                    *value,
                    tags,
                    &definitions,
                    &aliases,
                    &previous,
                    &mut HashSet::new(),
                );
                facts.insert(*root, old.join(tag));
            }
        }
        if facts == previous {
            progress.settled();
            settled = true;
            break;
        }
    }
    if !settled {
        return HashMap::new();
    }
    facts.retain(|_, tag| *tag != Tag::Bottom && *tag != Tag::Top);
    if facts.is_empty() {
        return HashMap::new();
    }
    // Also refine arithmetic and locals fed by reads, preserving generic storage.
    definitions
        .keys()
        .filter_map(|v| {
            let tag = value_tag(
                *v,
                tags,
                &definitions,
                &aliases,
                &facts,
                &mut HashSet::new(),
            );
            matches!(
                tag,
                Tag::Int | Tag::Float | Tag::Bool | Tag::Str | Tag::Number
            )
            .then_some((*v, tag))
        })
        .collect()
}

fn value_tag(
    value: ValueId,
    tags: &TagInfo,
    defs: &HashMap<ValueId, &Inst>,
    aliases: &Aliases,
    facts: &HashMap<ValueId, Tag>,
    visiting: &mut HashSet<ValueId>,
) -> Tag {
    if visiting.len() >= 256 {
        return Tag::Top;
    }
    if !visiting.insert(value) {
        return Tag::Bottom;
    }
    let mut recurse = |v| value_tag(v, tags, defs, aliases, facts, visiting);
    let result = match defs.get(&value).copied() {
        Some(Inst::Subscript { container, .. })
            if facts.contains_key(&aliases.root_of(*container)) =>
        {
            facts[&aliases.root_of(*container)]
        }
        Some(Inst::CallMethod {
            obj, name, args, ..
        }) if name == "get" && facts.contains_key(&aliases.root_of(*obj)) => facts
            [&aliases.root_of(*obj)]
            .join(args.get(1).map(|v| recurse(*v)).unwrap_or(Tag::None)),
        Some(Inst::Bin { op, lhs, rhs, .. }) => {
            super::tags::binary_tag(*op, recurse(*lhs), recurse(*rhs))
        }
        Some(Inst::LoadLocal { .. }) | None => {
            let mut joined = Tag::Bottom;
            let mut found = false;
            for member in aliases.members_of(value) {
                if member == value
                    || matches!(defs.get(&member), Some(Inst::LoadLocal { .. }) | None)
                {
                    continue;
                }
                found = true;
                joined = joined.join(recurse(member));
            }
            if found { joined } else { tags.tag(value) }
        }
        _ => tags.tag(value),
    };
    visiting.remove(&value);
    result
}
