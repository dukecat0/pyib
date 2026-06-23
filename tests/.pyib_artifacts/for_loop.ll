; ModuleID = 'pyib'
source_filename = "pyib"

@true_text = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@dict_open = private unnamed_addr constant [2 x i8] c"{\00", align 1
@dict_comma = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.1 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_colon = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.2 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_close = private unnamed_addr constant [3 x i8] c"}\0A\00", align 1
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@true_text.3 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.4 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.5 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.6 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.7 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.8 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@dict_open.9 = private unnamed_addr constant [2 x i8] c"{\00", align 1
@dict_comma.10 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.11 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_colon.12 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.13 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_close.14 = private unnamed_addr constant [3 x i8] c"}\0A\00", align 1
@fmt_print.15 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.floor.f64(double) #0

declare i32 @printf(ptr, ...)

declare ptr @malloc(i32)

declare ptr @realloc(ptr, i32)

declare void @free(ptr)

declare void @exit(i32)

define double @py_main() {
entry:
  %stack = alloca [1024 x double], align 8
  %stack_tags = alloca [1024 x i32], align 4
  %sp = alloca i32, align 4
  %list_value_ptrs = alloca [16 x ptr], align 8
  %list_tag_ptrs = alloca [16 x ptr], align 8
  %list_lengths = alloca [16 x i32], align 4
  %list_capacities = alloca [16 x i32], align 4
  %next_list_id = alloca i32, align 4
  %dict_key_values = alloca [16 x ptr], align 8
  %dict_key_tags = alloca [16 x ptr], align 8
  %dict_values = alloca [16 x ptr], align 8
  %dict_value_tags = alloca [16 x ptr], align 8
  %dict_lengths = alloca [16 x i32], align 4
  %dict_capacities = alloca [16 x i32], align 4
  %next_dict_id = alloca i32, align 4
  store i32 0, ptr %sp, align 4
  store i32 0, ptr %next_list_id, align 4
  store i32 0, ptr %next_dict_id, align 4
  %example_ptr = alloca double, align 8
  %example_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %example_ptr, align 8
  store i32 0, ptr %example_tag_ptr, align 4
  %i_ptr = alloca double, align 8
  %i_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %i_ptr, align 8
  store i32 0, ptr %i_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double 5.000000e+00, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1
  store i32 0, ptr %push_tag_slot, align 4
  %sp_inc = add i32 %sp1, 1
  store i32 %sp_inc, ptr %sp, align 4
  %sp2 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp2, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  %sp3 = load i32, ptr %sp, align 4
  %push_slot4 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp3
  store double %pop_val, ptr %push_slot4, align 8
  %push_tag_slot5 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp3
  store i32 2, ptr %push_tag_slot5, align 4
  %sp_inc6 = add i32 %sp3, 1
  store i32 %sp_inc6, ptr %sp, align 4
  %sp7 = load i32, ptr %sp, align 4
  %sp_dec8 = sub i32 %sp7, 1
  store i32 %sp_dec8, ptr %sp, align 4
  %pop_slot9 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec8
  %pop_val10 = load double, ptr %pop_slot9, align 8
  %pop_tag_slot11 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec8
  %pop_tag12 = load i32, ptr %pop_tag_slot11, align 4
  %iter18_current = alloca double, align 8
  %iter18_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter18_current, align 8
  %list_len_id = fptoui double %pop_val10 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %list_iter_len_f64 = uitofp i32 %list_len to double
  %iterable_is_list = icmp eq i32 %pop_tag12, 5
  %iter_end_value = select i1 %iterable_is_list, double %list_iter_len_f64, double %pop_val10
  store double %iter_end_value, ptr %iter18_end, align 8
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double %pop_val10, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 %pop_tag12, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  br label %b18

b18:                                              ; preds = %print_after, %b0
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %iter_current = load double, ptr %iter18_current, align 8
  %iter_end = load double, ptr %iter18_end, align 8
  %iter_has_next = fcmp olt double %iter_current, %iter_end
  br i1 %iter_has_next, label %for18_yield, label %b42

b22:                                              ; preds = %iter_yield_after
  %sp31 = load i32, ptr %sp, align 4
  %sp_dec32 = sub i32 %sp31, 1
  store i32 %sp_dec32, ptr %sp, align 4
  %pop_slot33 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec32
  %pop_val34 = load double, ptr %pop_slot33, align 8
  %pop_tag_slot35 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec32
  %pop_tag36 = load i32, ptr %pop_tag_slot35, align 4
  store double %pop_val34, ptr %i_ptr, align 8
  store i32 %pop_tag36, ptr %i_tag_ptr, align 4
  %load_var = load double, ptr %i_ptr, align 8
  %load_tag = load i32, ptr %i_tag_ptr, align 4
  %sp37 = load i32, ptr %sp, align 4
  %push_slot38 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp37
  store double %load_var, ptr %push_slot38, align 8
  %push_tag_slot39 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp37
  store i32 %load_tag, ptr %push_tag_slot39, align 4
  %sp_inc40 = add i32 %sp37, 1
  store i32 %sp_inc40, ptr %sp, align 4
  %sp41 = load i32, ptr %sp, align 4
  %sp_dec42 = sub i32 %sp41, 1
  store i32 %sp_dec42, ptr %sp, align 4
  %pop_slot43 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec42
  %pop_val44 = load double, ptr %pop_slot43, align 8
  %pop_tag_slot45 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec42
  %pop_tag46 = load i32, ptr %pop_tag_slot45, align 4
  %is_bool = icmp eq i32 %pop_tag46, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

b42:                                              ; preds = %b18
  %sp74 = load i32, ptr %sp, align 4
  %push_slot75 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp74
  store double 0.000000e+00, ptr %push_slot75, align 8
  %push_tag_slot76 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp74
  store i32 0, ptr %push_tag_slot76, align 4
  %sp_inc77 = add i32 %sp74, 1
  store i32 %sp_inc77, ptr %sp, align 4
  %sp78 = load i32, ptr %sp, align 4
  %sp_dec79 = sub i32 %sp78, 1
  store i32 %sp_dec79, ptr %sp, align 4
  %pop_slot80 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec79
  %pop_val81 = load double, ptr %pop_slot80, align 8
  %pop_tag_slot82 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec79
  %pop_tag83 = load i32, ptr %pop_tag_slot82, align 4
  %sp84 = load i32, ptr %sp, align 4
  %push_slot85 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp84
  store double 0.000000e+00, ptr %push_slot85, align 8
  %push_tag_slot86 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp84
  store i32 0, ptr %push_tag_slot86, align 4
  %sp_inc87 = add i32 %sp84, 1
  store i32 %sp_inc87, ptr %sp, align 4
  %sp88 = load i32, ptr %sp, align 4
  %sp_dec89 = sub i32 %sp88, 1
  store i32 %sp_dec89, ptr %sp, align 4
  %pop_slot90 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec89
  %pop_val91 = load double, ptr %pop_slot90, align 8
  %pop_tag_slot92 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec89
  %pop_tag93 = load i32, ptr %pop_tag_slot92, align 4
  store double %pop_val91, ptr %example_ptr, align 8
  store i32 %pop_tag93, ptr %example_tag_ptr, align 4
  %sp94 = load i32, ptr %sp, align 4
  %push_slot95 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp94
  store double 3.000000e+00, ptr %push_slot95, align 8
  %push_tag_slot96 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp94
  store i32 0, ptr %push_tag_slot96, align 4
  %sp_inc97 = add i32 %sp94, 1
  store i32 %sp_inc97, ptr %sp, align 4
  %sp98 = load i32, ptr %sp, align 4
  %sp_dec99 = sub i32 %sp98, 1
  store i32 %sp_dec99, ptr %sp, align 4
  %pop_slot100 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec99
  %pop_val101 = load double, ptr %pop_slot100, align 8
  %pop_tag_slot102 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec99
  %pop_tag103 = load i32, ptr %pop_tag_slot102, align 4
  %call = call double @py_fn_example(double %pop_val101)
  %sp104 = load i32, ptr %sp, align 4
  %push_slot105 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp104
  store double %call, ptr %push_slot105, align 8
  %push_tag_slot106 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp104
  store i32 0, ptr %push_tag_slot106, align 4
  %sp_inc107 = add i32 %sp104, 1
  store i32 %sp_inc107, ptr %sp, align 4
  %sp108 = load i32, ptr %sp, align 4
  %sp_dec109 = sub i32 %sp108, 1
  store i32 %sp_dec109, ptr %sp, align 4
  %pop_slot110 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec109
  %pop_val111 = load double, ptr %pop_slot110, align 8
  %pop_tag_slot112 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec109
  %pop_tag113 = load i32, ptr %pop_tag_slot112, align 4
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

for18_yield:                                      ; preds = %b18
  %iter_next = fadd double %iter_current, 1.000000e+00
  store double %iter_next, ptr %iter18_current, align 8
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double %pop_val20, ptr %push_slot24, align 8
  %push_tag_slot25 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp23
  store i32 %pop_tag22, ptr %push_tag_slot25, align 4
  %sp_inc26 = add i32 %sp23, 1
  store i32 %sp_inc26, ptr %sp, align 4
  %iter_item_value = alloca double, align 8
  %iter_item_tag = alloca i32, align 4
  %iter_marker_is_list = icmp eq i32 %pop_tag22, 5
  br i1 %iter_marker_is_list, label %iter_yield_list, label %iter_yield_range

iter_yield_list:                                  ; preds = %for18_yield
  %list_iter_index = fptoui double %iter_current to i32
  %list_load_id = fptoui double %pop_val20 to i32
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %list_iter_index
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %list_iter_index
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  store double %list_value, ptr %iter_item_value, align 8
  store i32 %list_tag, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_range:                                 ; preds = %for18_yield
  store double %iter_current, ptr %iter_item_value, align 8
  store i32 0, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_after:                                 ; preds = %iter_yield_range, %iter_yield_list
  %iter_item_value_load = load double, ptr %iter_item_value, align 8
  %iter_item_tag_load = load i32, ptr %iter_item_tag, align 4
  %sp27 = load i32, ptr %sp, align 4
  %push_slot28 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp27
  store double %iter_item_value_load, ptr %push_slot28, align 8
  %push_tag_slot29 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp27
  store i32 %iter_item_tag_load, ptr %push_tag_slot29, align 4
  %sp_inc30 = add i32 %sp27, 1
  store i32 %sp_inc30, ptr %sp, align 4
  br label %b22

print_bool:                                       ; preds = %b22
  %bool_true = fcmp one double %pop_val44, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val44 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id47 = fptoui double %pop_val44 to i32
  %list_length_ptr48 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id47
  %list_len49 = load i32, ptr %list_length_ptr48, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val44 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val44 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val44)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp64 = load i32, ptr %sp, align 4
  %push_slot65 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp64
  store double 0.000000e+00, ptr %push_slot65, align 8
  %push_tag_slot66 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp64
  store i32 0, ptr %push_tag_slot66, align 4
  %sp_inc67 = add i32 %sp64, 1
  store i32 %sp_inc67, ptr %sp, align 4
  %sp68 = load i32, ptr %sp, align 4
  %sp_dec69 = sub i32 %sp68, 1
  store i32 %sp_dec69, ptr %sp, align 4
  %pop_slot70 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec69
  %pop_val71 = load double, ptr %pop_slot70, align 8
  %pop_tag_slot72 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec69
  %pop_tag73 = load i32, ptr %pop_tag_slot72, align 4
  br label %b18

print_dispatch_non_bool:                          ; preds = %b22
  %is_list = icmp eq i32 %pop_tag46, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag46, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag46, 4
  br i1 %is_string, label %print_string, label %print_number

print_true:                                       ; preds = %print_bool
  %print_true_call = call i32 (ptr, ...) @printf(ptr @true_text)
  br label %print_after

print_false:                                      ; preds = %print_bool
  %print_false_call = call i32 (ptr, ...) @printf(ptr @false_text)
  br label %print_after

print_string_default:                             ; preds = %print_string
  br label %print_after

print_list_cond:                                  ; preds = %print_list_value, %print_list
  %print_list_index = load i32, ptr %print_list_i, align 4
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len49
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index50 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index50, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id51 = fptoui double %pop_val44 to i32
  %list_value_base_slot52 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id51
  %list_value_base53 = load ptr, ptr %list_value_base_slot52, align 8
  %list_value_ptr54 = getelementptr inbounds double, ptr %list_value_base53, i32 %print_list_index50
  %list_tag_base_slot55 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id51
  %list_tag_base56 = load ptr, ptr %list_tag_base_slot55, align 8
  %list_tag_ptr57 = getelementptr inbounds i32, ptr %list_tag_base56, i32 %print_list_index50
  %list_value58 = load double, ptr %list_value_ptr54, align 8
  %list_tag59 = load i32, ptr %list_tag_ptr57, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value58)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict_cond:                                  ; preds = %print_dict_value, %print_dict
  %print_dict_index = load i32, ptr %print_dict_i, align 4
  %print_dict_keep_going = icmp ult i32 %print_dict_index, %dict_len
  br i1 %print_dict_keep_going, label %print_dict_body, label %print_dict_after

print_dict_body:                                  ; preds = %print_dict_cond
  %print_dict_index60 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index60, 0
  br i1 %print_dict_is_first, label %print_dict_value, label %print_dict_comma

print_dict_after:                                 ; preds = %print_dict_cond
  %print_dict_close = call i32 (ptr, ...) @printf(ptr @dict_close)
  br label %print_after

print_dict_comma:                                 ; preds = %print_dict_body
  %print_dict_comma_call = call i32 (ptr, ...) @printf(ptr @dict_comma)
  br label %print_dict_value

print_dict_value:                                 ; preds = %print_dict_comma, %print_dict_body
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index60
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index60
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index60
  %print_dict_value61 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index60
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call62 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call63 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value61)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

list_free_cond:                                   ; preds = %list_free_body, %b42
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index114 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot115 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index114
  %list_value_base116 = load ptr, ptr %list_value_base_slot115, align 8
  %list_tag_base_slot117 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index114
  %list_tag_base118 = load ptr, ptr %list_tag_base_slot117, align 8
  call void @free(ptr %list_value_base116)
  call void @free(ptr %list_tag_base118)
  %list_free_current = load i32, ptr %list_free_i, align 4
  %list_free_next = add i32 %list_free_current, 1
  store i32 %list_free_next, ptr %list_free_i, align 4
  br label %list_free_cond

list_free_after:                                  ; preds = %list_free_cond
  %dict_free_count = load i32, ptr %next_dict_id, align 4
  %dict_free_i = alloca i32, align 4
  store i32 0, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_cond:                                   ; preds = %dict_free_body, %list_free_after
  %dict_free_index = load i32, ptr %dict_free_i, align 4
  %dict_free_keep_going = icmp ult i32 %dict_free_index, %dict_free_count
  br i1 %dict_free_keep_going, label %dict_free_body, label %dict_free_after

dict_free_body:                                   ; preds = %dict_free_cond
  %dict_free_index119 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot120 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index119
  %dict_key_values_base121 = load ptr, ptr %dict_key_values_slot120, align 8
  %dict_key_tags_slot122 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index119
  %dict_key_tags_base123 = load ptr, ptr %dict_key_tags_slot122, align 8
  %dict_values_slot124 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index119
  %dict_values_base125 = load ptr, ptr %dict_values_slot124, align 8
  %dict_value_tags_slot126 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index119
  %dict_value_tags_base127 = load ptr, ptr %dict_value_tags_slot126, align 8
  call void @free(ptr %dict_key_values_base121)
  call void @free(ptr %dict_key_tags_base123)
  call void @free(ptr %dict_values_base125)
  call void @free(ptr %dict_value_tags_base127)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load
}

define double @py_fn_example(double %0) {
entry:
  %stack = alloca [1024 x double], align 8
  %stack_tags = alloca [1024 x i32], align 4
  %sp = alloca i32, align 4
  %list_value_ptrs = alloca [16 x ptr], align 8
  %list_tag_ptrs = alloca [16 x ptr], align 8
  %list_lengths = alloca [16 x i32], align 4
  %list_capacities = alloca [16 x i32], align 4
  %next_list_id = alloca i32, align 4
  %dict_key_values = alloca [16 x ptr], align 8
  %dict_key_tags = alloca [16 x ptr], align 8
  %dict_values = alloca [16 x ptr], align 8
  %dict_value_tags = alloca [16 x ptr], align 8
  %dict_lengths = alloca [16 x i32], align 4
  %dict_capacities = alloca [16 x i32], align 4
  %next_dict_id = alloca i32, align 4
  store i32 0, ptr %sp, align 4
  store i32 0, ptr %next_list_id, align 4
  store i32 0, ptr %next_dict_id, align 4
  %i_ptr = alloca double, align 8
  %i_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %i_ptr, align 8
  store i32 0, ptr %i_tag_ptr, align 4
  %j_ptr = alloca double, align 8
  %j_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %j_ptr, align 8
  store i32 0, ptr %j_tag_ptr, align 4
  store double %0, ptr %j_ptr, align 8
  store i32 0, ptr %j_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %load_var = load double, ptr %j_ptr, align 8
  %load_tag = load i32, ptr %j_tag_ptr, align 4
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double %load_var, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1
  store i32 %load_tag, ptr %push_tag_slot, align 4
  %sp_inc = add i32 %sp1, 1
  store i32 %sp_inc, ptr %sp, align 4
  %sp2 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp2, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  %sp3 = load i32, ptr %sp, align 4
  %push_slot4 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp3
  store double %pop_val, ptr %push_slot4, align 8
  %push_tag_slot5 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp3
  store i32 2, ptr %push_tag_slot5, align 4
  %sp_inc6 = add i32 %sp3, 1
  store i32 %sp_inc6, ptr %sp, align 4
  %sp7 = load i32, ptr %sp, align 4
  %sp_dec8 = sub i32 %sp7, 1
  store i32 %sp_dec8, ptr %sp, align 4
  %pop_slot9 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec8
  %pop_val10 = load double, ptr %pop_slot9, align 8
  %pop_tag_slot11 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec8
  %pop_tag12 = load i32, ptr %pop_tag_slot11, align 4
  %iter24_current = alloca double, align 8
  %iter24_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter24_current, align 8
  %list_len_id = fptoui double %pop_val10 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %list_iter_len_f64 = uitofp i32 %list_len to double
  %iterable_is_list = icmp eq i32 %pop_tag12, 5
  %iter_end_value = select i1 %iterable_is_list, double %list_iter_len_f64, double %pop_val10
  store double %iter_end_value, ptr %iter24_end, align 8
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double %pop_val10, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 %pop_tag12, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  br label %b24

b24:                                              ; preds = %print_after, %b0
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %iter_current = load double, ptr %iter24_current, align 8
  %iter_end = load double, ptr %iter24_end, align 8
  %iter_has_next = fcmp olt double %iter_current, %iter_end
  br i1 %iter_has_next, label %for24_yield, label %b54

b28:                                              ; preds = %iter_yield_after
  %sp31 = load i32, ptr %sp, align 4
  %sp_dec32 = sub i32 %sp31, 1
  store i32 %sp_dec32, ptr %sp, align 4
  %pop_slot33 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec32
  %pop_val34 = load double, ptr %pop_slot33, align 8
  %pop_tag_slot35 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec32
  %pop_tag36 = load i32, ptr %pop_tag_slot35, align 4
  store double %pop_val34, ptr %i_ptr, align 8
  store i32 %pop_tag36, ptr %i_tag_ptr, align 4
  %load_var37 = load double, ptr %i_ptr, align 8
  %load_tag38 = load i32, ptr %i_tag_ptr, align 4
  %sp39 = load i32, ptr %sp, align 4
  %push_slot40 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp39
  store double %load_var37, ptr %push_slot40, align 8
  %push_tag_slot41 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp39
  store i32 %load_tag38, ptr %push_tag_slot41, align 4
  %sp_inc42 = add i32 %sp39, 1
  store i32 %sp_inc42, ptr %sp, align 4
  %sp43 = load i32, ptr %sp, align 4
  %sp_dec44 = sub i32 %sp43, 1
  store i32 %sp_dec44, ptr %sp, align 4
  %pop_slot45 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec44
  %pop_val46 = load double, ptr %pop_slot45, align 8
  %pop_tag_slot47 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec44
  %pop_tag48 = load i32, ptr %pop_tag_slot47, align 4
  %is_bool = icmp eq i32 %pop_tag48, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

b54:                                              ; preds = %b24
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

for24_yield:                                      ; preds = %b24
  %iter_next = fadd double %iter_current, 1.000000e+00
  store double %iter_next, ptr %iter24_current, align 8
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double %pop_val20, ptr %push_slot24, align 8
  %push_tag_slot25 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp23
  store i32 %pop_tag22, ptr %push_tag_slot25, align 4
  %sp_inc26 = add i32 %sp23, 1
  store i32 %sp_inc26, ptr %sp, align 4
  %iter_item_value = alloca double, align 8
  %iter_item_tag = alloca i32, align 4
  %iter_marker_is_list = icmp eq i32 %pop_tag22, 5
  br i1 %iter_marker_is_list, label %iter_yield_list, label %iter_yield_range

iter_yield_list:                                  ; preds = %for24_yield
  %list_iter_index = fptoui double %iter_current to i32
  %list_load_id = fptoui double %pop_val20 to i32
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %list_iter_index
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %list_iter_index
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  store double %list_value, ptr %iter_item_value, align 8
  store i32 %list_tag, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_range:                                 ; preds = %for24_yield
  store double %iter_current, ptr %iter_item_value, align 8
  store i32 0, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_after:                                 ; preds = %iter_yield_range, %iter_yield_list
  %iter_item_value_load = load double, ptr %iter_item_value, align 8
  %iter_item_tag_load = load i32, ptr %iter_item_tag, align 4
  %sp27 = load i32, ptr %sp, align 4
  %push_slot28 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp27
  store double %iter_item_value_load, ptr %push_slot28, align 8
  %push_tag_slot29 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp27
  store i32 %iter_item_tag_load, ptr %push_tag_slot29, align 4
  %sp_inc30 = add i32 %sp27, 1
  store i32 %sp_inc30, ptr %sp, align 4
  br label %b28

print_bool:                                       ; preds = %b28
  %bool_true = fcmp one double %pop_val46, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val46 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open.5)
  %list_len_id49 = fptoui double %pop_val46 to i32
  %list_length_ptr50 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id49
  %list_len51 = load i32, ptr %list_length_ptr50, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open.9)
  %dict_len_id = fptoui double %pop_val46 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val46 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print.15, double %pop_val46)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp66 = load i32, ptr %sp, align 4
  %push_slot67 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp66
  store double 0.000000e+00, ptr %push_slot67, align 8
  %push_tag_slot68 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp66
  store i32 0, ptr %push_tag_slot68, align 4
  %sp_inc69 = add i32 %sp66, 1
  store i32 %sp_inc69, ptr %sp, align 4
  %sp70 = load i32, ptr %sp, align 4
  %sp_dec71 = sub i32 %sp70, 1
  store i32 %sp_dec71, ptr %sp, align 4
  %pop_slot72 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec71
  %pop_val73 = load double, ptr %pop_slot72, align 8
  %pop_tag_slot74 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec71
  %pop_tag75 = load i32, ptr %pop_tag_slot74, align 4
  br label %b24

print_dispatch_non_bool:                          ; preds = %b28
  %is_list = icmp eq i32 %pop_tag48, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag48, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag48, 4
  br i1 %is_string, label %print_string, label %print_number

print_true:                                       ; preds = %print_bool
  %print_true_call = call i32 (ptr, ...) @printf(ptr @true_text.3)
  br label %print_after

print_false:                                      ; preds = %print_bool
  %print_false_call = call i32 (ptr, ...) @printf(ptr @false_text.4)
  br label %print_after

print_string_default:                             ; preds = %print_string
  br label %print_after

print_list_cond:                                  ; preds = %print_list_value, %print_list
  %print_list_index = load i32, ptr %print_list_i, align 4
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len51
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index52 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index52, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close.8)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma.6)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id53 = fptoui double %pop_val46 to i32
  %list_value_base_slot54 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id53
  %list_value_base55 = load ptr, ptr %list_value_base_slot54, align 8
  %list_value_ptr56 = getelementptr inbounds double, ptr %list_value_base55, i32 %print_list_index52
  %list_tag_base_slot57 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id53
  %list_tag_base58 = load ptr, ptr %list_tag_base_slot57, align 8
  %list_tag_ptr59 = getelementptr inbounds i32, ptr %list_tag_base58, i32 %print_list_index52
  %list_value60 = load double, ptr %list_value_ptr56, align 8
  %list_tag61 = load i32, ptr %list_tag_ptr59, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.7, double %list_value60)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict_cond:                                  ; preds = %print_dict_value, %print_dict
  %print_dict_index = load i32, ptr %print_dict_i, align 4
  %print_dict_keep_going = icmp ult i32 %print_dict_index, %dict_len
  br i1 %print_dict_keep_going, label %print_dict_body, label %print_dict_after

print_dict_body:                                  ; preds = %print_dict_cond
  %print_dict_index62 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index62, 0
  br i1 %print_dict_is_first, label %print_dict_value, label %print_dict_comma

print_dict_after:                                 ; preds = %print_dict_cond
  %print_dict_close = call i32 (ptr, ...) @printf(ptr @dict_close.14)
  br label %print_after

print_dict_comma:                                 ; preds = %print_dict_body
  %print_dict_comma_call = call i32 (ptr, ...) @printf(ptr @dict_comma.10)
  br label %print_dict_value

print_dict_value:                                 ; preds = %print_dict_comma, %print_dict_body
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index62
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index62
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index62
  %print_dict_value63 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index62
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call64 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.11, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon.12)
  %print_inline_number_call65 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.13, double %print_dict_value63)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

list_free_cond:                                   ; preds = %list_free_body, %b54
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index76 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot77 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index76
  %list_value_base78 = load ptr, ptr %list_value_base_slot77, align 8
  %list_tag_base_slot79 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index76
  %list_tag_base80 = load ptr, ptr %list_tag_base_slot79, align 8
  call void @free(ptr %list_value_base78)
  call void @free(ptr %list_tag_base80)
  %list_free_current = load i32, ptr %list_free_i, align 4
  %list_free_next = add i32 %list_free_current, 1
  store i32 %list_free_next, ptr %list_free_i, align 4
  br label %list_free_cond

list_free_after:                                  ; preds = %list_free_cond
  %dict_free_count = load i32, ptr %next_dict_id, align 4
  %dict_free_i = alloca i32, align 4
  store i32 0, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_cond:                                   ; preds = %dict_free_body, %list_free_after
  %dict_free_index = load i32, ptr %dict_free_i, align 4
  %dict_free_keep_going = icmp ult i32 %dict_free_index, %dict_free_count
  br i1 %dict_free_keep_going, label %dict_free_body, label %dict_free_after

dict_free_body:                                   ; preds = %dict_free_cond
  %dict_free_index81 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot82 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index81
  %dict_key_values_base83 = load ptr, ptr %dict_key_values_slot82, align 8
  %dict_key_tags_slot84 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index81
  %dict_key_tags_base85 = load ptr, ptr %dict_key_tags_slot84, align 8
  %dict_values_slot86 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index81
  %dict_values_base87 = load ptr, ptr %dict_values_slot86, align 8
  %dict_value_tags_slot88 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index81
  %dict_value_tags_base89 = load ptr, ptr %dict_value_tags_slot88, align 8
  call void @free(ptr %dict_key_values_base83)
  call void @free(ptr %dict_key_tags_base85)
  call void @free(ptr %dict_values_base87)
  call void @free(ptr %dict_value_tags_base89)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
