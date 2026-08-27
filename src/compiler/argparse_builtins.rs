use super::*;
use crate::compiler::types::{ArgAction, ArgNargs};

pub(crate) fn emit_argparser_create<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state.next_argparse_id;
    state.next_argparse_id += 1;
    while state.argparse_defs.len() <= id {
        state.argparse_defs.push(Vec::new());
    }
    while state.argparse_infos.len() <= id {
        state.argparse_infos.push(ArgParserInfo::default());
    }
    let mut info = ArgParserInfo::default();
    for (i, name) in names.iter().enumerate() {
        let idx = args.len() - names.len() + i;
        if idx >= args.len() { continue; }
        let val = &args[idx];
        match name.as_str() {
            "prog" => {
                if let Some(sid) = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload())) {
                    info.prog = Some(sid);
                }
            }
            "prefix_chars" => {
                if let Some(sid) = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload())) {
                    info.prefix_chars = state.string_values[sid].clone();
                }
            }
            "allow_abbrev" => {
                if let Some((v,_)) = val.runtime.payload().get_constant() {
                    info.allow_abbrev = v != 0.0;
                }
            }
            "add_help" => {
                if let Some((v,_)) = val.runtime.payload().get_constant() {
                    info.add_help = v != 0.0;
                }
            }
            "exit_on_error" => {
                if let Some((v,_)) = val.runtime.payload().get_constant() {
                    info.exit_on_error = v != 0.0;
                }
            }
            "usage" => {
                if let Some(sid) = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload())) {
                    info.usage = Some(sid);
                }
            }
            "description" => {
                if let Some(sid) = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload())) {
                    info.description = Some(sid);
                }
            }
            "epilog" => {
                if let Some(sid) = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload())) {
                    info.epilog = Some(sid);
                }
            }
            _ => {}
        }
    }
    state.argparse_infos[id] = info;
    Ok(RuntimeValue::new(state.f64_type.const_float(id as f64), tag_const(state, TAG_ARGPARSER)))
}

pub(crate) fn dest_from_flag(flag: &str) -> String {
    flag.trim_start_matches('-').replace('-', "_")
}

pub(crate) fn emit_argparser_add_argument<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    parser_id: usize,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if parser_id >= state.argparse_defs.len() {
        return Err(error_at(instruction, "argparser: unknown parser"));
    }
    let pos_count = args.len() - names.len();
    if pos_count == 0 {
        return Err(error_at(instruction, "add_argument() requires at least one argument"));
    }
    let mut flag_ids: Vec<usize> = Vec::new();
    for i in 0..pos_count {
        let sid = args[i].known_string_id.or_else(|| const_string_id(state, args[i].runtime.payload()))
            .ok_or_else(|| error_at(instruction, "add_argument() names must be string constants"))?;
        flag_ids.push(sid);
    }
    let is_optional = flag_ids.iter().any(|&id| state.string_values[id].starts_with('-'));
    let mut dest_id: Option<usize> = None;
    let mut action = ArgAction::Store;
    let mut nargs = ArgNargs::None;
    let mut default_id: Option<usize> = None;
    let mut default_is_suppress = false;
    let mut const_id: Option<usize> = None;
    let mut type_name: Option<String> = None;
    let mut required = false;
    let mut help_id: Option<usize> = None;

    for (ki, kname) in names.iter().enumerate() {
        let idx = pos_count + ki;
        let val = &args[idx];
        match kname.as_str() {
            "dest" => {
                let sid = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload()))
                    .ok_or_else(|| error_at(instruction, "dest must be a string constant"))?;
                dest_id = Some(sid);
            }
            "action" => {
                let sid = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload()))
                    .ok_or_else(|| error_at(instruction, "action must be a string constant"))?;
                let s = &state.string_values[sid];
                action = match s.as_str() {
                    "store" => ArgAction::Store,
                    "store_const" => ArgAction::StoreConst,
                    "store_true" => ArgAction::StoreTrue,
                    "store_false" => ArgAction::StoreFalse,
                    "append" => ArgAction::Append,
                    "append_const" => ArgAction::AppendConst,
                    "count" => ArgAction::Count,
                    "help" => ArgAction::Help,
                    "version" => ArgAction::Version,
                    "extend" => ArgAction::Extend,
                    _ => ArgAction::Store,
                };
            }
            "nargs" => {
                if let Some(sid) = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload())) {
                    let s = &state.string_values[sid];
                    nargs = match s.as_str() {
                        "?" => ArgNargs::Optional,
                        "*" => ArgNargs::ZeroOrMore,
                        "+" => ArgNargs::OneOrMore,
                        "..." => ArgNargs::Remainder,
                        "A..." => ArgNargs::Remainder,
                        _ => {
                            if let Ok(n) = s.parse::<usize>() {
                                ArgNargs::Count(n)
                            } else { ArgNargs::None }
                        }
                    };
                } else if let Some((v,_)) = val.runtime.payload().get_constant() {
                    nargs = ArgNargs::Count(v as usize);
                }
            }
            "default" => {
                if let Some(sid) = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload())) {
                    let s = &state.string_values[sid];
                    if s == "==SUPPRESS==" {
                        default_is_suppress = true;
                    } else {
                        default_id = Some(sid);
                    }
                }
            }
            "const" => {
                if let Some(sid) = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload())) {
                    const_id = Some(sid);
                }
            }
            "type" => {
                if let Some(sid) = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload())) {
                    type_name = Some(state.string_values[sid].clone());
                } else if let Some(gid) = val.known_global_name {
                    let gname = &state.string_values[gid];
                    if gname == "int" || gname == "float" || gname == "str" {
                        type_name = Some(gname.clone());
                    }
                }
            }
            "required" => {
                if let Some((v,_)) = val.runtime.payload().get_constant() {
                    required = v != 0.0;
                }
            }
            "help" => {
                if let Some(sid) = val.known_string_id.or_else(|| const_string_id(state, val.runtime.payload())) {
                    help_id = Some(sid);
                }
            }
            _ => {}
        }
    }

    let final_dest_id = if let Some(d) = dest_id {
        d
    } else {
        let dest_str = if is_optional {
            let mut best: Option<String> = None;
            for &fid in &flag_ids {
                let f = &state.string_values[fid];
                if f.starts_with("--") {
                    if best.is_none() || f.len() > best.as_ref().unwrap().len() {
                        best = Some(f.clone());
                    }
                }
            }
            let flag = best.unwrap_or_else(|| state.string_values[flag_ids[0]].clone());
            dest_from_flag(&flag)
        } else {
            dest_from_flag(&state.string_values[flag_ids[0]])
        };
        string_id(state, &dest_str)?
    };

    for &fid in &flag_ids {
        let kind = if state.string_values[fid].starts_with('-') { b'f' } else { b'p' };
        let mut def = ArgparserDef::simple(fid, kind, final_dest_id);
        def.action = action.clone();
        def.nargs = nargs.clone();
        if default_is_suppress {
            let sid = string_id(state, "==SUPPRESS==")?;
            def.default_id = Some(sid);
        } else {
            def.default_id = default_id;
        }
        def.const_id = const_id;
        def.type_name = type_name.clone();
        def.required = required;
        def.help_id = help_id;
        state.argparse_defs[parser_id].push(def);
    }
    Ok(none_value(state))
}

pub(crate) fn emit_namespace_create<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let dict = state.builder.build_call(state.rt.get("pyib_dict_new"), &[], "ns_dict").map_err(builder_error)?.try_as_basic_value().basic().ok_or_else(|| "pyib_dict_new returned void".to_owned())?.into_float_value();
    let ns = RuntimeValue::new(dict, tag_const(state, TAG_NAMESPACE));
    let pos_count = args.len() - names.len();
    for (ki, kname) in names.iter().enumerate() {
        let idx = pos_count + ki;
        let val = args[idx].runtime;
        let key_id = string_id(state, kname)?;
        let key = RuntimeValue::new(state.f64_type.const_float(key_id as f64), tag_const(state, TAG_STRING));
        state.builder.build_call(state.rt.get("pyib_dict_store"), &[dict.into(), key.payload().into(), key.tag().into(), val.payload().into(), val.tag().into()], "").map_err(builder_error)?;
    }
    Ok(ns)
}

pub(crate) fn emit_namespace_get<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    attr: &str,
    receiver: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let key_id = string_id(state, attr)?;
    let key = RuntimeValue::new(state.f64_type.const_float(key_id as f64), tag_const(state, TAG_STRING));
    let dict = receiver.payload();
    let val = emit_dict_load_key(state, unit, RuntimeValue::new(dict, tag_const(state, TAG_DICT)), RuntimeValue::new(key.payload(), key.tag()), None).unwrap_or_else(|_| none_value(state));
    Ok(val)
}

pub(crate) fn emit_namespace_set<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    attr: &str,
    receiver: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let key_id = string_id(state, attr)?;
    let key = RuntimeValue::new(state.f64_type.const_float(key_id as f64), tag_const(state, TAG_STRING));
    let dict = receiver.payload();
    state.builder.build_call(state.rt.get("pyib_dict_store"), &[dict.into(), key.payload().into(), key.tag().into(), value.payload().into(), value.tag().into()], "").map_err(builder_error)?;
    Ok(())
}

pub(crate) fn emit_argparser_parse_args<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    parser_id: usize,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if parser_id >= state.argparse_defs.len() {
        return Err(error_at(instruction, "argparser: unknown parser"));
    }
    let mut input_list_opt: Option<RuntimeValue<'ctx>> = None;
    let pos_count = args.len() - names.len();
    if pos_count >= 1 {
        input_list_opt = Some(args[0].runtime);
    }
    for (ki, kname) in names.iter().enumerate() {
        let idx = pos_count + ki;
        if kname == "args" {
            input_list_opt = Some(args[idx].runtime);
        }
    }
    let input_list = if let Some(v) = input_list_opt {
        v
    } else {
        let empty = allocate_list(state, unit)?;
        RuntimeValue::new(empty, tag_const(state, TAG_LIST))
    };

    let defs = state.argparse_defs[parser_id].clone();
    if defs.is_empty() {
        return Err(error_at(instruction, "parse_args() called on a parser with no arguments"));
    }

    let ns_dict = state.builder.build_call(state.rt.get("pyib_dict_new"), &[], "ns_dict").map_err(builder_error)?.try_as_basic_value().basic().ok_or_else(|| "pyib_dict_new returned void".to_owned())?.into_float_value();
    let ns_rv = RuntimeValue::new(ns_dict, tag_const(state, TAG_NAMESPACE));

    for def in &defs {
        if let Some(did) = def.default_id {
            let s = &state.string_values[did];
            if s == "==SUPPRESS==" { continue; }
            let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
            let val_id = string_id(state, s)?;
            let val = RuntimeValue::new(state.f64_type.const_float(val_id as f64), tag_const(state, TAG_STRING));
            state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), val.payload().into(), val.tag().into()], "").map_err(builder_error)?;
        } else {
            match def.action {
                ArgAction::StoreTrue => {
                    let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
                    let val = RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_BOOL));
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), val.payload().into(), val.tag().into()], "").map_err(builder_error)?;
                }
                ArgAction::StoreFalse => {
                    let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
                    let val = RuntimeValue::new(state.f64_type.const_float(1.0), tag_const(state, TAG_BOOL));
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), val.payload().into(), val.tag().into()], "").map_err(builder_error)?;
                }
                ArgAction::Count => {
                    let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
                    let val = RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_INT));
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), val.payload().into(), val.tag().into()], "").map_err(builder_error)?;
                }
                ArgAction::Append | ArgAction::Extend => {
                    let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
                    let lid = allocate_list(state, unit)?;
                    let lrv = RuntimeValue::new(lid, tag_const(state, TAG_LIST));
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), lrv.payload().into(), lrv.tag().into()], "").map_err(builder_error)?;
                }
                _ => {
                    let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
                    let val = none_value(state);
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), val.payload().into(), val.tag().into()], "").map_err(builder_error)?;
                }
            }
        }
    }

    let input_len = emit_list_length(state, unit, input_list)?;
    let one = state.i32_type.const_int(1, false);
    let two = state.i32_type.const_int(2, false);
    let pos_ptr = state.builder.build_alloca(state.i32_type, "ap_pos").map_err(builder_error)?;
    state.builder.build_store(pos_ptr, state.i32_type.const_zero()).map_err(builder_error)?;
    let idx_ptr = state.builder.build_alloca(state.i32_type, "ap_idx").map_err(builder_error)?;
    state.builder.build_store(idx_ptr, state.i32_type.const_zero()).map_err(builder_error)?;

    let function = state.builder.get_insert_block().ok_or_else(|| "argparse: no current block".to_owned())?.get_parent().ok_or_else(|| "argparse: no parent function".to_owned())?;
    let cond_bb = state.context.append_basic_block(function, "ap_cond");
    let body_bb = state.context.append_basic_block(function, "ap_body");
    let flag_bb = state.context.append_basic_block(function, "ap_flag");
    let pos_bb = state.context.append_basic_block(function, "ap_pos");
    let after_bb = state.context.append_basic_block(function, "ap_after");
    state.builder.build_unconditional_branch(cond_bb).map_err(builder_error)?;
    state.builder.position_at_end(cond_bb);
    let idx = state.builder.build_load(state.i32_type, idx_ptr, "ap_idx").map_err(builder_error)?.into_int_value();
    let keep = state.builder.build_int_compare(inkwell::IntPredicate::ULT, idx, input_len, "ap_keep").map_err(builder_error)?;
    state.builder.build_conditional_branch(keep, body_bb, after_bb).map_err(builder_error)?;
    state.builder.position_at_end(body_bb);
    let elem = emit_list_load_index(state, unit, input_list, idx)?;
    let is_flag = emit_is_byte_at(state, elem, state.i32_type.const_zero(), b'-', "ap_is_flag")?;
    state.builder.build_conditional_branch(is_flag, flag_bb, pos_bb).map_err(builder_error)?;

    let optional_defs: Vec<(usize, &ArgparserDef)> = defs.iter().enumerate().filter(|(_, d)| d.kind == b'f').collect();
    if optional_defs.is_empty() {
        state.builder.position_at_end(flag_bb);
        let nxt = state.builder.build_int_add(idx, one, "ap_skip").map_err(builder_error)?;
        state.builder.build_store(idx_ptr, nxt).map_err(builder_error)?;
        state.builder.build_unconditional_branch(cond_bb).map_err(builder_error)?;
    } else {
        state.builder.position_at_end(flag_bb);
        let mut next_bb: Option<inkwell::basic_block::BasicBlock> = None;
        for (fi, (_, def)) in optional_defs.iter().enumerate() {
            let check_bb = state.context.append_basic_block(function, &format!("ap_chk_{fi}"));
            let matched_bb = state.context.append_basic_block(function, &format!("ap_matched_{fi}"));
            let cont_bb = if fi + 1 < optional_defs.len() {
                state.context.append_basic_block(function, &format!("ap_cont_{fi}"))
            } else {
                let nm = state.context.append_basic_block(function, "ap_nomatch");
                nm
            };
            if fi == 0 {
                state.builder.build_unconditional_branch(check_bb).map_err(builder_error)?;
            } else if let Some(prev) = next_bb {
                state.builder.position_at_end(prev);
                state.builder.build_unconditional_branch(check_bb).map_err(builder_error)?;
            }
            state.builder.position_at_end(check_bb);
            let name_f64 = state.f64_type.const_float(def.name_id as f64);
            let eq = state.builder.build_call(state.string_eq_fn, &[elem.payload().into(), name_f64.into()], &format!("ap_eq_{fi}")).map_err(builder_error)?.try_as_basic_value().basic().ok_or_else(|| "pyib_string_eq returned void".to_owned())?.into_int_value();
            state.builder.build_conditional_branch(eq, matched_bb, cont_bb).map_err(builder_error)?;
            state.builder.position_at_end(matched_bb);
            match def.action {
                ArgAction::StoreTrue => {
                    let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
                    let val = RuntimeValue::new(state.f64_type.const_float(1.0), tag_const(state, TAG_BOOL));
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), val.payload().into(), val.tag().into()], "").map_err(builder_error)?;
                    let nxt = state.builder.build_int_add(idx, one, "ap_next").map_err(builder_error)?;
                    state.builder.build_store(idx_ptr, nxt).map_err(builder_error)?;
                }
                ArgAction::StoreFalse => {
                    let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
                    let val = RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_BOOL));
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), val.payload().into(), val.tag().into()], "").map_err(builder_error)?;
                    let nxt = state.builder.build_int_add(idx, one, "ap_next").map_err(builder_error)?;
                    state.builder.build_store(idx_ptr, nxt).map_err(builder_error)?;
                }
                ArgAction::StoreConst => {
                    let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
                    let val = if let Some(cid) = def.const_id {
                        RuntimeValue::new(state.f64_type.const_float(cid as f64), tag_const(state, TAG_STRING))
                    } else { none_value(state) };
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), val.payload().into(), val.tag().into()], "").map_err(builder_error)?;
                    let nxt = state.builder.build_int_add(idx, one, "ap_next").map_err(builder_error)?;
                    state.builder.build_store(idx_ptr, nxt).map_err(builder_error)?;
                }
                ArgAction::Count => {
                    let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
                    let val = RuntimeValue::new(state.f64_type.const_float(1.0), tag_const(state, TAG_INT));
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), val.payload().into(), val.tag().into()], "").map_err(builder_error)?;
                    let nxt = state.builder.build_int_add(idx, one, "ap_next").map_err(builder_error)?;
                    state.builder.build_store(idx_ptr, nxt).map_err(builder_error)?;
                }
                _ => {
                    let vpos = state.builder.build_int_add(idx, one, "ap_vpos").map_err(builder_error)?;
                    let safe = state.builder.build_int_compare(inkwell::IntPredicate::ULT, vpos, input_len, "ap_safe").map_err(builder_error)?;
                    let vidx = state.builder.build_select(safe, vpos, idx, "ap_vidx").map_err(builder_error)?.into_int_value();
                    let val = emit_list_load_index(state, unit, input_list, vidx)?;
                    let final_val = if let Some(t) = &def.type_name {
                        if t == "int" {
                            let fv = emit_string_to_number(state, unit, instruction, val, true)?;
                            RuntimeValue::new(fv, tag_const(state, TAG_INT))
                        } else if t == "float" {
                            let fv = emit_string_to_number(state, unit, instruction, val, false)?;
                            RuntimeValue::new(fv, tag_const(state, TAG_FLOAT))
                        } else { val }
                    } else { val };
                    let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), final_val.payload().into(), final_val.tag().into()], "").map_err(builder_error)?;
                    let nxt = state.builder.build_int_add(idx, two, "ap_next").map_err(builder_error)?;
                    state.builder.build_store(idx_ptr, nxt).map_err(builder_error)?;
                }
            }
            state.builder.build_unconditional_branch(cond_bb).map_err(builder_error)?;
            next_bb = Some(cont_bb);
        }
        if let Some(nm) = next_bb {
            state.builder.position_at_end(nm);
            let nxt = state.builder.build_int_add(idx, one, "ap_skip").map_err(builder_error)?;
            state.builder.build_store(idx_ptr, nxt).map_err(builder_error)?;
            state.builder.build_unconditional_branch(cond_bb).map_err(builder_error)?;
        }
    }

    state.builder.position_at_end(pos_bb);
    let pos = state.builder.build_load(state.i32_type, pos_ptr, "ap_pos").map_err(builder_error)?.into_int_value();
    let num_pos = defs.iter().filter(|d| d.kind == b'p').count() as u64;
    let within = state.builder.build_int_compare(inkwell::IntPredicate::ULT, pos, state.i32_type.const_int(num_pos, false), "ap_within").map_err(builder_error)?;
    let pos_ok = state.context.append_basic_block(function, "ap_pos_ok");
    let pos_skip = state.context.append_basic_block(function, "ap_pos_skip");
    state.builder.build_conditional_branch(within, pos_ok, pos_skip).map_err(builder_error)?;
    state.builder.position_at_end(pos_ok);
    for (i, def) in defs.iter().filter(|d| d.kind == b'p').enumerate() {
        let check = state.context.append_basic_block(function, &format!("ap_pos_chk_{i}"));
        let matched = state.context.append_basic_block(function, &format!("ap_pos_matched_{i}"));
        // The current block is `pos_ok` on the first iteration and the
        // previous `ap_pos_next` on later ones; both are fresh, so this
        // terminates it. Branching only when `first` left every
        // `ap_pos_next_{i}` with no terminator once there were two or more
        // positional arguments -- "does not have a terminator" at verify.
        state.builder.build_unconditional_branch(check).map_err(builder_error)?;
        state.builder.position_at_end(check);
        let is_this = state.builder.build_int_compare(inkwell::IntPredicate::EQ, pos, state.i32_type.const_int(i as u64, false), "ap_pos_eq").map_err(builder_error)?;
        let next_chk = if i + 1 < num_pos as usize {
            state.context.append_basic_block(function, &format!("ap_pos_next_{i}"))
        } else {
            pos_skip
        };
        state.builder.build_conditional_branch(is_this, matched, next_chk).map_err(builder_error)?;
        state.builder.position_at_end(matched);
        let key = RuntimeValue::new(state.f64_type.const_float(def.dest_id as f64), tag_const(state, TAG_STRING));
        state.builder.build_call(state.rt.get("pyib_dict_store"), &[ns_dict.into(), key.payload().into(), key.tag().into(), elem.payload().into(), elem.tag().into()], "").map_err(builder_error)?;
        let new_pos = state.builder.build_int_add(pos, one, "ap_new_pos").map_err(builder_error)?;
        state.builder.build_store(pos_ptr, new_pos).map_err(builder_error)?;
        let nxt = state.builder.build_int_add(idx, one, "ap_next_pos").map_err(builder_error)?;
        state.builder.build_store(idx_ptr, nxt).map_err(builder_error)?;
        state.builder.build_unconditional_branch(cond_bb).map_err(builder_error)?;
        if i + 1 < num_pos as usize {
            state.builder.position_at_end(next_chk);
        }
    }
    if num_pos == 0 {
        state.builder.position_at_end(pos_ok);
        state.builder.build_unconditional_branch(pos_skip).map_err(builder_error)?;
    }
    state.builder.position_at_end(pos_skip);
    let nxt2 = state.builder.build_int_add(idx, one, "ap_skip_pos").map_err(builder_error)?;
    state.builder.build_store(idx_ptr, nxt2).map_err(builder_error)?;
    state.builder.build_unconditional_branch(cond_bb).map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    Ok(ns_rv)
}
