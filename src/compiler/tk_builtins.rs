use super::*;

// `tkinter` -- TKINTER.md Stage 1.
//
// A `Tk` widget is a Tcl path name (`.`, `.w0`) held in `runtime/tcl.c` and
// tagged `TAG_WIDGET`. This is Design A's tcl.c -- the six-symbol wrapper that
// Tk documents, plus one table for the paths. The whole tkinter architecture
// is six Tcl symbols, so the four calls below are the proof that the path
// works: `Tk()`, `Label`, `pack` and `mainloop`. Every later widget is one
// more row in `stdlib.rs` and one more arm here, exactly as `STDLIB.md` says.

/// `tkinter.Tk()`: one Tcl interpreter per process, and the path `"."` that
/// `Tk_Init` creates. No arguments today; an empty `Tk(screenName=...)` style
/// call would need the same probe `build.rs` has to do anyway.
pub(crate) fn emit_tk_new<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if !args.is_empty() || !names.is_empty() {
        return Err("Tk() takes no arguments".to_owned());
    }
    let widget = state
        .builder
        .build_call(state.rt.get("pyib_tk_new"), &[], "tk_new")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_tk_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

fn build_tk_options<'ctx>(
    state: &mut CompilerState<'ctx>,
    names: &[String],
    args: &[StackValueInfo<'ctx>],
    positional: usize,
    allowed: &[&str],
) -> Result<FloatValue<'ctx>, String> {
    for name in names {
        if !allowed.contains(&name.as_str()) {
            return Err(format!("has no '{name}' keyword"));
        }
    }
    let dict = state
        .builder
        .build_call(state.rt.get("pyib_dict_new"), &[], "tk_opts")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_dict_new returned void".to_owned())?
        .into_float_value();
    for (idx, name) in names.iter().enumerate() {
        let value = args[positional + idx];
        let (key_ptr, key_len) = intern_cstr_global(state, name);
        let key_len_val = state.i32_type.const_int(key_len as u64, false);
        let key = state
            .builder
            .build_call(
                state.rt.get("pyib_str_new"),
                &[key_ptr.into(), key_len_val.into()],
                "tk_key",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_str_new returned void".to_owned())?
            .into_float_value();
        state
            .builder
            .build_call(
                state.rt.get("pyib_dict_store"),
                &[
                    dict.into(),
                    key.into(),
                    tag_const(state, TAG_STRING).into(),
                    value.runtime.payload().into(),
                    value.runtime.tag().into(),
                ],
                "tk_opt_store",
            )
            .map_err(builder_error)?;
    }
    Ok(dict)
}

const LABEL_OPTS: &[&str] = &[
    "text", "width", "height", "bg", "background", "fg", "foreground", "relief", "borderwidth", "bd",
    "anchor", "justify", "font", "padx", "pady", "wraplength",
];
const BUTTON_OPTS: &[&str] = &[
    "text", "width", "height", "bg", "background", "fg", "foreground", "relief", "borderwidth", "bd",
    "anchor", "justify", "font", "padx", "pady", "wraplength", "command",
];
const FRAME_OPTS: &[&str] = &[
    "width", "height", "bg", "background", "relief", "borderwidth", "bd", "padx", "pady",
];

/// `tkinter.Label(master, text="")`.
pub(crate) fn emit_tk_label<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let positional = args.len() - names.len();
    if positional != 1 {
        return Err(error_at(
            instruction,
            format!("Label() takes exactly one positional argument (master), got {positional}"),
        ));
    }
    let parent = args[0].runtime;
    let opts = build_tk_options(state, names, args, positional, LABEL_OPTS).map_err(|e| error_at(instruction, format!("Label() {e}")))?;
    let widget = state
        .builder
        .build_call(
            state.rt.get("pyib_label_new"),
            &[parent.payload().into(), opts.into()],
            "label_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_label_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

/// `tkinter.Button` -- same shape as `Label`, stage 3 needs `command`.
pub(crate) fn emit_tk_button<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let positional = args.len() - names.len();
    if positional != 1 {
        return Err(error_at(
            instruction,
            format!("Button() takes exactly one positional argument (master), got {positional}"),
        ));
    }
    let parent = args[0].runtime;
    let opts = build_tk_options(state, names, args, positional, BUTTON_OPTS).map_err(|e| error_at(instruction, format!("Button() {e}")))?;
    let widget = state
        .builder
        .build_call(
            state.rt.get("pyib_button_new"),
            &[parent.payload().into(), opts.into()],
            "button_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_button_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

/// `Frame(master, **kw)` -- width/height/bg etc, same alias table.
pub(crate) fn emit_tk_frame<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let positional = args.len() - names.len();
    if positional != 1 {
        return Err(error_at(
            instruction,
            format!("Frame() takes exactly one positional argument (master), got {positional}"),
        ));
    }
    let parent = args[0].runtime;
    let opts = build_tk_options(state, names, args, positional, FRAME_OPTS).map_err(|e| error_at(instruction, format!("Frame() {e}")))?;
    let widget = state
        .builder
        .build_call(
            state.rt.get("pyib_frame_new"),
            &[parent.payload().into(), opts.into()],
            "frame_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_frame_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

/// One widget method, called with the receiver already popped.
pub(crate) fn emit_widget_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    match name {
        "pack" => {
            if !args.is_empty() {
                return Err(format!("widget.pack() takes no arguments, got {}", args.len()));
            }
            state
                .builder
                .build_call(state.rt.get("pyib_widget_pack"), &[receiver.payload().into()], "widget_pack")
                .map_err(builder_error)?;
            Ok(none_value(state))
        }
        "grid" => {
            if !args.is_empty() {
                return Err(format!("widget.grid() takes no arguments, got {}", args.len()));
            }
            state
                .builder
                .build_call(state.rt.get("pyib_widget_grid"), &[receiver.payload().into()], "widget_grid")
                .map_err(builder_error)?;
            Ok(none_value(state))
        }
        "mainloop" => {
            if !args.is_empty() {
                return Err(format!("widget.mainloop() takes no arguments, got {}", args.len()));
            }
            state
                .builder
                .build_call(state.rt.get("pyib_tk_mainloop"), &[receiver.payload().into()], "tk_mainloop")
                .map_err(builder_error)?;
            Ok(none_value(state))
        }
        "invoke" => {
            if !args.is_empty() {
                return Err(format!("widget.invoke() takes no arguments, got {}", args.len()));
            }
            state
                .builder
                .build_call(state.rt.get("pyib_widget_invoke"), &[receiver.payload().into()], "widget_invoke")
                .map_err(builder_error)?;
            Ok(none_value(state))
        }
        "destroy" => {
            if !args.is_empty() {
                return Err(format!("widget.destroy() takes no arguments, got {}", args.len()));
            }
            state
                .builder
                .build_call(state.rt.get("pyib_widget_destroy"), &[receiver.payload().into()], "widget_destroy")
                .map_err(builder_error)?;
            Ok(none_value(state))
        }
        _ => Err(format!("'Widget.{name}' is not supported")),
    }
}
