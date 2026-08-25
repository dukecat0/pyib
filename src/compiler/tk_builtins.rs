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
const ENTRY_OPTS: &[&str] = &[
    "width", "textvariable", "bg", "background", "fg", "foreground", "relief", "borderwidth", "bd",
    "font", "show", "state", "justify",
];
const CHECKBUTTON_OPTS: &[&str] = &[
    "text", "variable", "onvalue", "offvalue", "command", "width", "height", "bg", "background", "fg",
    "foreground", "relief", "borderwidth", "bd", "anchor", "justify", "font", "padx", "pady",
    "wraplength", "state", "indicatoron", "selectcolor",
];
const RADIOBUTTON_OPTS: &[&str] = &[
    "text", "variable", "value", "command", "width", "height", "bg", "background", "fg", "foreground",
    "relief", "borderwidth", "bd", "anchor", "justify", "font", "padx", "pady", "wraplength", "state",
    "indicatoron", "selectcolor",
];
const SCALE_OPTS: &[&str] = &[
    "from_", "from", "to", "orient", "variable", "command", "width", "bg", "background", "fg",
    "foreground", "relief", "borderwidth", "bd", "font", "state", "length", "sliderlength", "showvalue",
    "resolution", "tickinterval",
];
const LISTBOX_OPTS: &[&str] = &[
    "height", "width", "bg", "background", "fg", "foreground", "relief", "borderwidth", "bd", "font",
    "selectmode", "state", "activestyle",
];
const SCROLLBAR_OPTS: &[&str] = &[
    "orient", "command", "width", "bg", "background", "relief", "borderwidth", "bd",
];
const TOPLEVEL_OPTS: &[&str] = &[
    "bg", "background", "relief", "borderwidth", "bd", "padx", "pady",
];
const VAR_OPTS: &[&str] = &["value"];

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

pub(crate) fn emit_entry_new<'ctx>(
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
            format!("Entry() takes exactly one positional argument (master), got {positional}"),
        ));
    }
    let parent = args[0].runtime;
    let opts = build_tk_options(state, names, args, positional, ENTRY_OPTS).map_err(|e| error_at(instruction, format!("Entry() {e}")))?;
    let widget = state
        .builder
        .build_call(
            state.rt.get("pyib_entry_new"),
            &[parent.payload().into(), opts.into()],
            "entry_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_entry_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

pub(crate) fn emit_checkbutton_new<'ctx>(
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
            format!("Checkbutton() takes exactly one positional argument (master), got {positional}"),
        ));
    }
    let parent = args[0].runtime;
    let opts = build_tk_options(state, names, args, positional, CHECKBUTTON_OPTS)
        .map_err(|e| error_at(instruction, format!("Checkbutton() {e}")))?;
    let widget = state
        .builder
        .build_call(
            state.rt.get("pyib_checkbutton_new"),
            &[parent.payload().into(), opts.into()],
            "checkbutton_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_checkbutton_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

pub(crate) fn emit_radiobutton_new<'ctx>(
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
            format!("Radiobutton() takes exactly one positional argument (master), got {positional}"),
        ));
    }
    let parent = args[0].runtime;
    let opts = build_tk_options(state, names, args, positional, RADIOBUTTON_OPTS)
        .map_err(|e| error_at(instruction, format!("Radiobutton() {e}")))?;
    let widget = state
        .builder
        .build_call(
            state.rt.get("pyib_radiobutton_new"),
            &[parent.payload().into(), opts.into()],
            "radiobutton_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_radiobutton_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

pub(crate) fn emit_scale_new<'ctx>(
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
            format!("Scale() takes exactly one positional argument (master), got {positional}"),
        ));
    }
    let parent = args[0].runtime;
    // Normalize from_ -> from for Tcl
    let mut norm_names = names.to_owned();
    for n in &mut norm_names {
        if n == "from_" {
            *n = "from".to_owned();
        }
    }
    let opts = build_tk_options(state, &norm_names, args, positional, SCALE_OPTS)
        .map_err(|e| error_at(instruction, format!("Scale() {e}")))?;
    let widget = state
        .builder
        .build_call(
            state.rt.get("pyib_scale_new"),
            &[parent.payload().into(), opts.into()],
            "scale_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_scale_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

pub(crate) fn emit_listbox_new<'ctx>(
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
            format!("Listbox() takes exactly one positional argument (master), got {positional}"),
        ));
    }
    let parent = args[0].runtime;
    let opts = build_tk_options(state, names, args, positional, LISTBOX_OPTS)
        .map_err(|e| error_at(instruction, format!("Listbox() {e}")))?;
    let widget = state
        .builder
        .build_call(
            state.rt.get("pyib_listbox_new"),
            &[parent.payload().into(), opts.into()],
            "listbox_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_listbox_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

pub(crate) fn emit_scrollbar_new<'ctx>(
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
            format!("Scrollbar() takes exactly one positional argument (master), got {positional}"),
        ));
    }
    let parent = args[0].runtime;
    let opts = build_tk_options(state, names, args, positional, SCROLLBAR_OPTS)
        .map_err(|e| error_at(instruction, format!("Scrollbar() {e}")))?;
    let widget = state
        .builder
        .build_call(
            state.rt.get("pyib_scrollbar_new"),
            &[parent.payload().into(), opts.into()],
            "scrollbar_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_scrollbar_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

pub(crate) fn emit_toplevel_new<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    // Toplevel(master=None) — master is optional, defaults to root "."
    let positional = args.len() - names.len();
    let (parent, opts) = if positional == 1 {
        (args[0].runtime, build_tk_options(state, names, args, positional, TOPLEVEL_OPTS).map_err(|e| error_at(instruction, format!("Toplevel() {e}")))?)
    } else if positional == 0 {
        // No parent given — use root "." via pyib_tk_new id 0? Instead pass 0.0 as parent sentinel and let runtime handle.
        let dummy = RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_WIDGET));
        (dummy, build_tk_options(state, names, args, positional, TOPLEVEL_OPTS).map_err(|e| error_at(instruction, format!("Toplevel() {e}")))?)
    } else {
        return Err(error_at(instruction, format!("Toplevel() takes at most one positional argument (master), got {positional}")));
    };
    let widget = state
        .builder
        .build_call(
            state.rt.get("pyib_toplevel_new"),
            &[parent.payload().into(), opts.into()],
            "toplevel_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_toplevel_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(widget, tag_const(state, TAG_WIDGET)))
}

pub(crate) fn emit_stringvar_new<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    // StringVar(value="") etc. All var types share one table; the tag tells
    // get/set how to convert. TKINTER_TODO 5.5.
    let positional = args.len() - names.len();
    if positional != 0 {
        return Err(error_at(
            instruction,
            format!("StringVar() takes no positional arguments, got {positional}"),
        ));
    }
    for name in names {
        if !VAR_OPTS.contains(&name.as_str()) {
            return Err(error_at(instruction, format!("StringVar() has no '{name}' keyword")));
        }
    }
    // Extract initial value if any: look up "value" in opts dict. For stage 5
    // minimal we can just handle value=="": if dict empty, make empty string.
    // Instead, pass the value directly to pyib_var_new: find the "value" entry
    // among the args, or use empty string.
    let mut init_val = state.f64_type.const_float(0.0);
    let mut init_tag = tag_const(state, TAG_STRING);
    let mut has_init = false;
    for (idx, name) in names.iter().enumerate() {
        if name == "value" {
            let info = args[positional + idx];
            init_val = info.runtime.payload();
            init_tag = info.runtime.tag();
            has_init = true;
            break;
        }
    }
    if !has_init {
        // empty string
        let (ptr, len) = intern_cstr_global(state, "");
        let empty = state
            .builder
            .build_call(state.rt.get("pyib_str_new"), &[ptr.into(), state.i32_type.const_int(len as u64, false).into()], "var_empty")
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_str_new returned void".to_owned())?
            .into_float_value();
        init_val = empty;
        init_tag = tag_const(state, TAG_STRING);
    }
    let var = state
        .builder
        .build_call(
            state.rt.get("pyib_var_new"),
            &[init_val.into(), init_tag.into()],
            "var_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_var_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(var, tag_const(state, TAG_VAR)))
}

pub(crate) fn emit_var_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    match name {
        "get" => {
            if !args.is_empty() {
                return Err(format!("Var.get() takes no arguments, got {}", args.len()));
            }
            let val = state
                .builder
                .build_call(state.rt.get("pyib_var_get"), &[receiver.payload().into()], "var_get")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_var_get returned void".to_owned())?
                .into_float_value();
            // StringVar.get() returns string; IntVar would return int but we
            // return string and let the caller handle. For Entry demo, string
            // is correct. Tag as STRING for now.
            Ok(RuntimeValue::new(val, tag_const(state, TAG_STRING)))
        }
        "set" => {
            if args.len() != 1 {
                return Err(format!("Var.set() takes exactly one argument, got {}", args.len()));
            }
            state
                .builder
                .build_call(
                    state.rt.get("pyib_var_set"),
                    &[
                        receiver.payload().into(),
                        args[0].runtime.payload().into(),
                        args[0].runtime.tag().into(),
                    ],
                    "var_set",
                )
                .map_err(builder_error)?;
            Ok(none_value(state))
        }
        _ => Err(format!("'Var.{name}' is not supported")),
    }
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
        "get" => {
            if !args.is_empty() {
                return Err(format!("widget.get() takes no arguments, got {}", args.len()));
            }
            let val = state
                .builder
                .build_call(state.rt.get("pyib_entry_get"), &[receiver.payload().into()], "entry_get")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_entry_get returned void".to_owned())?
                .into_float_value();
            Ok(RuntimeValue::new(val, tag_const(state, TAG_STRING)))
        }
        _ => Err(format!("'Widget.{name}' is not supported")),
    }
}
