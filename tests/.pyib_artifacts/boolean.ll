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
  %bool_ptr = alloca double, align 8
  %bool_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %bool_ptr, align 8
  store i32 0, ptr %bool_tag_ptr, align 4
  %bool2_ptr = alloca double, align 8
  %bool2_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %bool2_ptr, align 8
  store i32 0, ptr %bool2_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double 0.000000e+00, ptr %push_slot, align 8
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
  store double 0.000000e+00, ptr %push_slot4, align 8
  %push_tag_slot5 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp3
  store i32 0, ptr %push_tag_slot5, align 4
  %sp_inc6 = add i32 %sp3, 1
  store i32 %sp_inc6, ptr %sp, align 4
  %sp7 = load i32, ptr %sp, align 4
  %sp_dec8 = sub i32 %sp7, 1
  store i32 %sp_dec8, ptr %sp, align 4
  %pop_slot9 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec8
  %pop_val10 = load double, ptr %pop_slot9, align 8
  %pop_tag_slot11 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec8
  %pop_tag12 = load i32, ptr %pop_tag_slot11, align 4
  store double %pop_val10, ptr %bool_ptr, align 8
  store i32 %pop_tag12, ptr %bool_tag_ptr, align 4
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double 0.000000e+00, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 0, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double 0.000000e+00, ptr %push_slot24, align 8
  %push_tag_slot25 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp23
  store i32 0, ptr %push_tag_slot25, align 4
  %sp_inc26 = add i32 %sp23, 1
  store i32 %sp_inc26, ptr %sp, align 4
  %sp27 = load i32, ptr %sp, align 4
  %sp_dec28 = sub i32 %sp27, 1
  store i32 %sp_dec28, ptr %sp, align 4
  %pop_slot29 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec28
  %pop_val30 = load double, ptr %pop_slot29, align 8
  %pop_tag_slot31 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec28
  %pop_tag32 = load i32, ptr %pop_tag_slot31, align 4
  store double %pop_val30, ptr %bool2_ptr, align 8
  store i32 %pop_tag32, ptr %bool2_tag_ptr, align 4
  %call = call double @py_fn_bool()
  %sp33 = load i32, ptr %sp, align 4
  %push_slot34 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp33
  store double %call, ptr %push_slot34, align 8
  %push_tag_slot35 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp33
  store i32 1, ptr %push_tag_slot35, align 4
  %sp_inc36 = add i32 %sp33, 1
  store i32 %sp_inc36, ptr %sp, align 4
  %sp37 = load i32, ptr %sp, align 4
  %sp_dec38 = sub i32 %sp37, 1
  store i32 %sp_dec38, ptr %sp, align 4
  %pop_slot39 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec38
  %pop_val40 = load double, ptr %pop_slot39, align 8
  %pop_tag_slot41 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec38
  %pop_tag42 = load i32, ptr %pop_tag_slot41, align 4
  %is_bool = icmp eq i32 %pop_tag42, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %b0
  %bool_true = fcmp one double %pop_val40, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val40 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val40 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val40 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val40 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val40)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp48 = load i32, ptr %sp, align 4
  %push_slot49 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp48
  store double 0.000000e+00, ptr %push_slot49, align 8
  %push_tag_slot50 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp48
  store i32 0, ptr %push_tag_slot50, align 4
  %sp_inc51 = add i32 %sp48, 1
  store i32 %sp_inc51, ptr %sp, align 4
  %sp52 = load i32, ptr %sp, align 4
  %sp_dec53 = sub i32 %sp52, 1
  store i32 %sp_dec53, ptr %sp, align 4
  %pop_slot54 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec53
  %pop_val55 = load double, ptr %pop_slot54, align 8
  %pop_tag_slot56 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec53
  %pop_tag57 = load i32, ptr %pop_tag_slot56, align 4
  %call58 = call double @py_fn_bool2()
  %sp59 = load i32, ptr %sp, align 4
  %push_slot60 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp59
  store double %call58, ptr %push_slot60, align 8
  %push_tag_slot61 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp59
  store i32 1, ptr %push_tag_slot61, align 4
  %sp_inc62 = add i32 %sp59, 1
  store i32 %sp_inc62, ptr %sp, align 4
  %sp63 = load i32, ptr %sp, align 4
  %sp_dec64 = sub i32 %sp63, 1
  store i32 %sp_dec64, ptr %sp, align 4
  %pop_slot65 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec64
  %pop_val66 = load double, ptr %pop_slot65, align 8
  %pop_tag_slot67 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec64
  %pop_tag68 = load i32, ptr %pop_tag_slot67, align 4
  %is_bool75 = icmp eq i32 %pop_tag68, 1
  br i1 %is_bool75, label %print_bool69, label %print_dispatch_non_bool76

print_dispatch_non_bool:                          ; preds = %b0
  %is_list = icmp eq i32 %pop_tag42, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag42, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag42, 4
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
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index43 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index43, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val40 to i32
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %print_list_index43
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %print_list_index43
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict_cond:                                  ; preds = %print_dict_value, %print_dict
  %print_dict_index = load i32, ptr %print_dict_i, align 4
  %print_dict_keep_going = icmp ult i32 %print_dict_index, %dict_len
  br i1 %print_dict_keep_going, label %print_dict_body, label %print_dict_after

print_dict_body:                                  ; preds = %print_dict_cond
  %print_dict_index44 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index44, 0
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
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index44
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index44
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index44
  %print_dict_value45 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index44
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call46 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call47 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value45)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_bool69:                                     ; preds = %print_after
  %bool_true82 = fcmp one double %pop_val66, 0.000000e+00
  br i1 %bool_true82, label %print_true83, label %print_false84

print_string70:                                   ; preds = %print_dispatch_non_dict80
  %string_id87 = fptoui double %pop_val66 to i32
  switch i32 %string_id87, label %print_string_default88 [
  ]

print_list71:                                     ; preds = %print_dispatch_non_bool76
  %print_list_open89 = call i32 (ptr, ...) @printf(ptr @list_open.5)
  %list_len_id90 = fptoui double %pop_val66 to i32
  %list_length_ptr91 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id90
  %list_len92 = load i32, ptr %list_length_ptr91, align 4
  %print_list_i93 = alloca i32, align 4
  store i32 0, ptr %print_list_i93, align 4
  br label %print_list_cond94

print_dict72:                                     ; preds = %print_dispatch_non_list78
  %print_dict_open117 = call i32 (ptr, ...) @printf(ptr @dict_open.9)
  %dict_len_id118 = fptoui double %pop_val66 to i32
  %dict_length_ptr119 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id118
  %dict_len120 = load i32, ptr %dict_length_ptr119, align 4
  %print_dict_id121 = fptoui double %pop_val66 to i32
  %print_dict_i122 = alloca i32, align 4
  store i32 0, ptr %print_dict_i122, align 4
  br label %print_dict_cond123

print_number73:                                   ; preds = %print_dispatch_non_dict80
  %print_number_call155 = call i32 (ptr, ...) @printf(ptr @fmt_print.15, double %pop_val66)
  br label %print_after74

print_after74:                                    ; preds = %print_number73, %print_dict_after125, %print_list_after96, %print_string_default88, %print_false84, %print_true83
  %sp156 = load i32, ptr %sp, align 4
  %push_slot157 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp156
  store double 0.000000e+00, ptr %push_slot157, align 8
  %push_tag_slot158 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp156
  store i32 0, ptr %push_tag_slot158, align 4
  %sp_inc159 = add i32 %sp156, 1
  store i32 %sp_inc159, ptr %sp, align 4
  %sp160 = load i32, ptr %sp, align 4
  %sp_dec161 = sub i32 %sp160, 1
  store i32 %sp_dec161, ptr %sp, align 4
  %pop_slot162 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec161
  %pop_val163 = load double, ptr %pop_slot162, align 8
  %pop_tag_slot164 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec161
  %pop_tag165 = load i32, ptr %pop_tag_slot164, align 4
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

print_dispatch_non_bool76:                        ; preds = %print_after
  %is_list77 = icmp eq i32 %pop_tag68, 5
  br i1 %is_list77, label %print_list71, label %print_dispatch_non_list78

print_dispatch_non_list78:                        ; preds = %print_dispatch_non_bool76
  %is_dict79 = icmp eq i32 %pop_tag68, 6
  br i1 %is_dict79, label %print_dict72, label %print_dispatch_non_dict80

print_dispatch_non_dict80:                        ; preds = %print_dispatch_non_list78
  %is_string81 = icmp eq i32 %pop_tag68, 4
  br i1 %is_string81, label %print_string70, label %print_number73

print_true83:                                     ; preds = %print_bool69
  %print_true_call85 = call i32 (ptr, ...) @printf(ptr @true_text.3)
  br label %print_after74

print_false84:                                    ; preds = %print_bool69
  %print_false_call86 = call i32 (ptr, ...) @printf(ptr @false_text.4)
  br label %print_after74

print_string_default88:                           ; preds = %print_string70
  br label %print_after74

print_list_cond94:                                ; preds = %print_list_value102, %print_list71
  %print_list_index97 = load i32, ptr %print_list_i93, align 4
  %print_list_keep_going98 = icmp ult i32 %print_list_index97, %list_len92
  br i1 %print_list_keep_going98, label %print_list_body95, label %print_list_after96

print_list_body95:                                ; preds = %print_list_cond94
  %print_list_index99 = load i32, ptr %print_list_i93, align 4
  %print_list_is_first100 = icmp eq i32 %print_list_index99, 0
  br i1 %print_list_is_first100, label %print_list_value102, label %print_list_comma101

print_list_after96:                               ; preds = %print_list_cond94
  %print_list_close116 = call i32 (ptr, ...) @printf(ptr @list_close.8)
  br label %print_after74

print_list_comma101:                              ; preds = %print_list_body95
  %print_list_comma_call103 = call i32 (ptr, ...) @printf(ptr @list_comma.6)
  br label %print_list_value102

print_list_value102:                              ; preds = %print_list_comma101, %print_list_body95
  %list_load_id104 = fptoui double %pop_val66 to i32
  %list_value_base_slot105 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id104
  %list_value_base106 = load ptr, ptr %list_value_base_slot105, align 8
  %list_value_ptr107 = getelementptr inbounds double, ptr %list_value_base106, i32 %print_list_index99
  %list_tag_base_slot108 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id104
  %list_tag_base109 = load ptr, ptr %list_tag_base_slot108, align 8
  %list_tag_ptr110 = getelementptr inbounds i32, ptr %list_tag_base109, i32 %print_list_index99
  %list_value111 = load double, ptr %list_value_ptr107, align 8
  %list_tag112 = load i32, ptr %list_tag_ptr110, align 4
  %print_inline_number_call113 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.7, double %list_value111)
  %print_list_current114 = load i32, ptr %print_list_i93, align 4
  %print_list_next115 = add i32 %print_list_current114, 1
  store i32 %print_list_next115, ptr %print_list_i93, align 4
  br label %print_list_cond94

print_dict_cond123:                               ; preds = %print_dict_value131, %print_dict72
  %print_dict_index126 = load i32, ptr %print_dict_i122, align 4
  %print_dict_keep_going127 = icmp ult i32 %print_dict_index126, %dict_len120
  br i1 %print_dict_keep_going127, label %print_dict_body124, label %print_dict_after125

print_dict_body124:                               ; preds = %print_dict_cond123
  %print_dict_index128 = load i32, ptr %print_dict_i122, align 4
  %print_dict_is_first129 = icmp eq i32 %print_dict_index128, 0
  br i1 %print_dict_is_first129, label %print_dict_value131, label %print_dict_comma130

print_dict_after125:                              ; preds = %print_dict_cond123
  %print_dict_close154 = call i32 (ptr, ...) @printf(ptr @dict_close.14)
  br label %print_after74

print_dict_comma130:                              ; preds = %print_dict_body124
  %print_dict_comma_call132 = call i32 (ptr, ...) @printf(ptr @dict_comma.10)
  br label %print_dict_value131

print_dict_value131:                              ; preds = %print_dict_comma130, %print_dict_body124
  %dict_key_values_slot133 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id121
  %dict_key_values_base134 = load ptr, ptr %dict_key_values_slot133, align 8
  %dict_key_value_ptr135 = getelementptr inbounds double, ptr %dict_key_values_base134, i32 %print_dict_index128
  %print_dict_key136 = load double, ptr %dict_key_value_ptr135, align 8
  %dict_key_tags_slot137 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id121
  %dict_key_tags_base138 = load ptr, ptr %dict_key_tags_slot137, align 8
  %dict_key_tag_ptr139 = getelementptr inbounds i32, ptr %dict_key_tags_base138, i32 %print_dict_index128
  %print_dict_key_tag140 = load i32, ptr %dict_key_tag_ptr139, align 4
  %dict_values_slot141 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id121
  %dict_values_base142 = load ptr, ptr %dict_values_slot141, align 8
  %dict_value_ptr143 = getelementptr inbounds double, ptr %dict_values_base142, i32 %print_dict_index128
  %print_dict_value144 = load double, ptr %dict_value_ptr143, align 8
  %dict_value_tags_slot145 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id121
  %dict_value_tags_base146 = load ptr, ptr %dict_value_tags_slot145, align 8
  %dict_value_tag_ptr147 = getelementptr inbounds i32, ptr %dict_value_tags_base146, i32 %print_dict_index128
  %print_dict_value_tag148 = load i32, ptr %dict_value_tag_ptr147, align 4
  %print_inline_number_call149 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.11, double %print_dict_key136)
  %print_dict_colon150 = call i32 (ptr, ...) @printf(ptr @dict_colon.12)
  %print_inline_number_call151 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.13, double %print_dict_value144)
  %print_dict_current152 = load i32, ptr %print_dict_i122, align 4
  %print_dict_next153 = add i32 %print_dict_current152, 1
  store i32 %print_dict_next153, ptr %print_dict_i122, align 4
  br label %print_dict_cond123

list_free_cond:                                   ; preds = %list_free_body, %print_after74
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index166 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot167 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index166
  %list_value_base168 = load ptr, ptr %list_value_base_slot167, align 8
  %list_tag_base_slot169 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index166
  %list_tag_base170 = load ptr, ptr %list_tag_base_slot169, align 8
  call void @free(ptr %list_value_base168)
  call void @free(ptr %list_tag_base170)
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
  %dict_free_index171 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot172 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index171
  %dict_key_values_base173 = load ptr, ptr %dict_key_values_slot172, align 8
  %dict_key_tags_slot174 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index171
  %dict_key_tags_base175 = load ptr, ptr %dict_key_tags_slot174, align 8
  %dict_values_slot176 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index171
  %dict_values_base177 = load ptr, ptr %dict_values_slot176, align 8
  %dict_value_tags_slot178 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index171
  %dict_value_tags_base179 = load ptr, ptr %dict_value_tags_slot178, align 8
  call void @free(ptr %dict_key_values_base173)
  call void @free(ptr %dict_key_tags_base175)
  call void @free(ptr %dict_values_base177)
  call void @free(ptr %dict_value_tags_base179)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load
}

define double @py_fn_bool() {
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
  br label %b0

b0:                                               ; preds = %entry
  %return_value = alloca double, align 8
  store double 1.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

list_free_cond:                                   ; preds = %list_free_body, %b0
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index1 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index1
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index1
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  call void @free(ptr %list_value_base)
  call void @free(ptr %list_tag_base)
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
  %dict_free_index2 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index2
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index2
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index2
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index2
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  call void @free(ptr %dict_key_values_base)
  call void @free(ptr %dict_key_tags_base)
  call void @free(ptr %dict_values_base)
  call void @free(ptr %dict_value_tags_base)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load
}

define double @py_fn_bool2() {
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
  br label %b0

b0:                                               ; preds = %entry
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

list_free_cond:                                   ; preds = %list_free_body, %b0
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index1 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index1
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index1
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  call void @free(ptr %list_value_base)
  call void @free(ptr %list_tag_base)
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
  %dict_free_index2 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index2
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index2
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index2
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index2
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  call void @free(ptr %dict_key_values_base)
  call void @free(ptr %dict_key_tags_base)
  call void @free(ptr %dict_values_base)
  call void @free(ptr %dict_value_tags_base)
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
