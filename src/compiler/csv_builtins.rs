use super::*;

// The `csv` module.
//
// The parsing and formatting are `runtime/csv.c`; everything here is the
// boundary. Two things are worth knowing before reading it.
//
// **A reader is a list, not an iterator.** `csv.reader(f)` in CPython gives back
// a lazy `_csv.reader`; here it gives back the rows, already parsed. `for row in
// csv.reader(f)` and `list(csv.reader(f))` are then identical to CPython, which
// is what nearly all csv code does -- and `next(reader)` and `reader.line_num`
// are not available at all rather than being approximated. Laziness would need a
// generator whose frame is the parser's state, which is a much larger thing than
// the parser.
//
// **A writer is a real value.** It has to be: `w = csv.writer(f)` then
// `w.writerow(...)` is two statements, so something has to carry the file
// between them. `TAG_CSVWRITER`'s payload indexes the runtime's writer table.
//
// What is deliberately absent, because pyib cannot match CPython:
//
//   * `fmtparams` -- `delimiter=';'` and friends. A stdlib call here takes
//     positional arguments only, and a keyword one is already a compile error,
//     so these refuse rather than being silently ignored.
//   * `Sniffer`, `register_dialect`, `get_dialect` -- dialects are classes and
//     a registry of them, neither of which a registry function can return.
//   * `csv.Error` and `field_size_limit` -- both are about raising, and pyib has
//     no catchable exception.

/// The `excel` dialect's delimiter and quote character, which is the only
/// dialect reachable from here: `csv.reader(f, dialect)` would need a dialect
/// *value*, and `delimiter=','` a keyword argument.
///
/// Carried as arguments to the runtime rather than baked into it, so that the
/// day a dialect becomes expressible the C does not change.
const DELIMITER: u64 = b',' as u64;
const QUOTECHAR: u64 = b'"' as u64;

/// The rows of a CSV source, as a list of lists of strings.
///
/// The source may be a file or a sequence of strings, which are the two things
/// CPython's reader accepts that pyib can also model. A bare *string* is
/// refused, and that refusal is worth its message: CPython iterates a string
/// character by character, so `csv.reader("a,b")` there yields a row per
/// character rather than the one row a reader of this code expects.
fn emit_reader_rows<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    source: StackValueInfo<'ctx>,
    what: &str,
) -> Result<FloatValue<'ctx>, String> {
    let (function, argument) = match source.known_tag {
        Some(TAG_FILE) => ("pyib_csv_parse", source.runtime.payload()),
        Some(TAG_LIST) | Some(TAG_TUPLE) => ("pyib_csv_parse_lines", source.runtime.payload()),
        Some(TAG_STRING) => {
            return Err(error_at(
                instruction,
                format!(
                    "{what} on a string: CPython iterates a string one character at a time, \
                     so pass a file or a list of lines"
                ),
            ))
        }
        _ => {
            return Err(error_at(
                instruction,
                format!("{what} needs a file or a list of lines"),
            ))
        }
    };
    Ok(state
        .builder
        .build_call(
            state.rt.get(function),
            &[
                argument.into(),
                state.i32_type.const_int(DELIMITER, false).into(),
                state.i32_type.const_int(QUOTECHAR, false).into(),
            ],
            "csv_rows",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "csv parse returned void".to_owned())?
        .into_float_value())
}

/// `csv.reader(csvfile)`.
pub(crate) fn emit_csv_reader<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let rows = emit_reader_rows(state, instruction, args[0], "csv.reader()")?;
    Ok(RuntimeValue::new(rows, tag_const(state, TAG_LIST)))
}

/// `csv.DictReader(csvfile)`: the rows as dicts keyed by the header row.
pub(crate) fn emit_csv_dictreader<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let rows = emit_reader_rows(state, instruction, args[0], "csv.DictReader()")?;
    let dicts = state
        .builder
        .build_call(
            state.rt.get("pyib_csv_rows_to_dicts"),
            &[rows.into()],
            "csv_dicts",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_csv_rows_to_dicts returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(dicts, tag_const(state, TAG_LIST)))
}

/// The file a writer writes to, checked.
///
/// A read file is refused here rather than at the first `writerow`, because the
/// tag says so at the call site and an error naming `csv.writer` is more use
/// than one naming a write to a snapshot.
fn writer_file<'ctx>(
    instruction: &PyInstruction,
    source: StackValueInfo<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    match source.known_tag {
        Some(TAG_WFILE) => Ok(source.runtime.payload()),
        Some(TAG_FILE) => Err(error_at(
            instruction,
            "csv.writer() needs a file opened for writing, as p.open(\"w\")",
        )),
        _ => Err(error_at(instruction, "csv.writer() needs a file")),
    }
}

/// `csv.writer(csvfile)`.
pub(crate) fn emit_csv_writer<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let file = writer_file(instruction, args[0])?;
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_csv_writer_new"),
            &[file.into()],
            "csv_writer",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_csv_writer_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_CSVWRITER)))
}

/// `csv.DictWriter(csvfile, fieldnames)`.
pub(crate) fn emit_csv_dictwriter<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let file = writer_file(instruction, args[0])?;
    if !matches!(args[1].known_tag, Some(TAG_LIST) | Some(TAG_TUPLE) | None) {
        return Err(error_at(
            instruction,
            "csv.DictWriter() needs a list of field names",
        ));
    }
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_csv_dictwriter_new"),
            &[file.into(), args[1].runtime.payload().into()],
            "csv_dictwriter",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_csv_dictwriter_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_CSVWRITER)))
}

/// `writer.writerow(...)`, `.writerows(...)` and `.writeheader()`.
///
/// Which of the two `writerow` shapes is meant — a sequence for a `writer`, a
/// mapping for a `DictWriter` — is decided by the *argument's* tag rather than
/// by the writer's, because both wear `TAG_CSVWRITER`. The runtime checks the
/// other half: writing a mapping to a writer with no field names is an error
/// there, since only the row knows whether it has them.
pub(crate) fn emit_csv_writer_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let delimiter = state.i32_type.const_int(DELIMITER, false);
    let quotechar = state.i32_type.const_int(QUOTECHAR, false);
    let call = |state: &mut CompilerState<'ctx>, function: &str, row: Option<FloatValue<'ctx>>| {
        let mut arguments: Vec<inkwell::values::BasicMetadataValueEnum> =
            vec![receiver.payload().into()];
        if let Some(row) = row {
            arguments.push(row.into());
        }
        arguments.push(delimiter.into());
        arguments.push(quotechar.into());
        state
            .builder
            .build_call(state.rt.get(function), &arguments, "")
            .map_err(builder_error)
            .map(|_| ())
    };

    match name {
        "writerow" => {
            let [row] = args else {
                return Err(error_at(
                    instruction,
                    format!("writerow() takes one argument, got {}", args.len()),
                ));
            };
            let function = match row.known_tag {
                Some(TAG_DICT) => "pyib_csv_write_dict",
                Some(TAG_LIST) | Some(TAG_TUPLE) | None => "pyib_csv_write_row",
                _ => {
                    return Err(error_at(
                        instruction,
                        "writerow() takes a sequence, or a mapping for a DictWriter",
                    ))
                }
            };
            call(state, function, Some(row.runtime.payload()))?;
        }
        "writerows" => {
            let [rows] = args else {
                return Err(error_at(
                    instruction,
                    format!("writerows() takes one argument, got {}", args.len()),
                ));
            };
            call(state, "pyib_csv_write_rows", Some(rows.runtime.payload()))?;
        }
        "writeheader" => {
            if !args.is_empty() {
                return Err(error_at(instruction, "writeheader() takes no arguments"));
            }
            call(state, "pyib_csv_write_header", None)?;
        }
        _ => {
            return Err(error_at(
                instruction,
                format!("a csv writer has no '{name}'"),
            ))
        }
    }
    Ok(none_value(state))
}
