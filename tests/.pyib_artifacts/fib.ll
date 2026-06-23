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
  %fib_recursive_ptr = alloca double, align 8
  %fib_recursive_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %fib_recursive_ptr, align 8
  store i32 0, ptr %fib_recursive_tag_ptr, align 4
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
  store double %pop_val10, ptr %fib_recursive_ptr, align 8
  store i32 %pop_tag12, ptr %fib_recursive_tag_ptr, align 4
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double 4.000000e+01, ptr %push_slot14, align 8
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
  %call = call double @py_fn_fib_recursive(double %pop_val20)
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double %call, ptr %push_slot24, align 8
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
  %is_bool = icmp eq i32 %pop_tag32, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %b0
  %bool_true = fcmp one double %pop_val30, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val30 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val30 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val30 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val30 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val30)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp38 = load i32, ptr %sp, align 4
  %push_slot39 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp38
  store double 0.000000e+00, ptr %push_slot39, align 8
  %push_tag_slot40 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp38
  store i32 0, ptr %push_tag_slot40, align 4
  %sp_inc41 = add i32 %sp38, 1
  store i32 %sp_inc41, ptr %sp, align 4
  %sp42 = load i32, ptr %sp, align 4
  %sp_dec43 = sub i32 %sp42, 1
  store i32 %sp_dec43, ptr %sp, align 4
  %pop_slot44 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec43
  %pop_val45 = load double, ptr %pop_slot44, align 8
  %pop_tag_slot46 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec43
  %pop_tag47 = load i32, ptr %pop_tag_slot46, align 4
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

print_dispatch_non_bool:                          ; preds = %b0
  %is_list = icmp eq i32 %pop_tag32, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag32, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag32, 4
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
  %print_list_index33 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index33, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val30 to i32
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %print_list_index33
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %print_list_index33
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
  %print_dict_index34 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index34, 0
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
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index34
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index34
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index34
  %print_dict_value35 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index34
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call36 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call37 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value35)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

list_free_cond:                                   ; preds = %list_free_body, %print_after
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index48 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot49 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index48
  %list_value_base50 = load ptr, ptr %list_value_base_slot49, align 8
  %list_tag_base_slot51 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index48
  %list_tag_base52 = load ptr, ptr %list_tag_base_slot51, align 8
  call void @free(ptr %list_value_base50)
  call void @free(ptr %list_tag_base52)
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
  %dict_free_index53 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot54 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index53
  %dict_key_values_base55 = load ptr, ptr %dict_key_values_slot54, align 8
  %dict_key_tags_slot56 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index53
  %dict_key_tags_base57 = load ptr, ptr %dict_key_tags_slot56, align 8
  %dict_values_slot58 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index53
  %dict_values_base59 = load ptr, ptr %dict_values_slot58, align 8
  %dict_value_tags_slot60 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index53
  %dict_value_tags_base61 = load ptr, ptr %dict_value_tags_slot60, align 8
  call void @free(ptr %dict_key_values_base55)
  call void @free(ptr %dict_key_tags_base57)
  call void @free(ptr %dict_values_base59)
  call void @free(ptr %dict_value_tags_base61)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load
}

define double @py_fn_fib_recursive(double %0) {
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
  %fib_recursive_ptr = alloca double, align 8
  %fib_recursive_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %fib_recursive_ptr, align 8
  store i32 0, ptr %fib_recursive_tag_ptr, align 4
  %n_ptr = alloca double, align 8
  %n_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %n_ptr, align 8
  store i32 0, ptr %n_tag_ptr, align 4
  store double %0, ptr %n_ptr, align 8
  store i32 0, ptr %n_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %load_var = load double, ptr %n_ptr, align 8
  %load_tag = load i32, ptr %n_tag_ptr, align 4
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double %load_var, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1
  store i32 %load_tag, ptr %push_tag_slot, align 4
  %sp_inc = add i32 %sp1, 1
  store i32 %sp_inc, ptr %sp, align 4
  %sp2 = load i32, ptr %sp, align 4
  %push_slot3 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp2
  store double 1.000000e+00, ptr %push_slot3, align 8
  %push_tag_slot4 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp2
  store i32 0, ptr %push_tag_slot4, align 4
  %sp_inc5 = add i32 %sp2, 1
  store i32 %sp_inc5, ptr %sp, align 4
  %sp6 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp6, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  %sp7 = load i32, ptr %sp, align 4
  %sp_dec8 = sub i32 %sp7, 1
  store i32 %sp_dec8, ptr %sp, align 4
  %pop_slot9 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec8
  %pop_val10 = load double, ptr %pop_slot9, align 8
  %pop_tag_slot11 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec8
  %pop_tag12 = load i32, ptr %pop_tag_slot11, align 4
  %cmp = fcmp ole double %pop_val10, %pop_val
  %cmp_f64 = uitofp i1 %cmp to double
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double %cmp_f64, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 1, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %if_cmp = fcmp one double %pop_val20, 0.000000e+00
  br i1 %if_cmp, label %b12, label %b16

b12:                                              ; preds = %b0
  %load_var23 = load double, ptr %n_ptr, align 8
  %load_tag24 = load i32, ptr %n_tag_ptr, align 4
  %sp25 = load i32, ptr %sp, align 4
  %push_slot26 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp25
  store double %load_var23, ptr %push_slot26, align 8
  %push_tag_slot27 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp25
  store i32 %load_tag24, ptr %push_tag_slot27, align 4
  %sp_inc28 = add i32 %sp25, 1
  store i32 %sp_inc28, ptr %sp, align 4
  %sp29 = load i32, ptr %sp, align 4
  %sp_dec30 = sub i32 %sp29, 1
  store i32 %sp_dec30, ptr %sp, align 4
  %pop_slot31 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec30
  %pop_val32 = load double, ptr %pop_slot31, align 8
  %pop_tag_slot33 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec30
  %pop_tag34 = load i32, ptr %pop_tag_slot33, align 4
  %return_value = alloca double, align 8
  store double %pop_val32, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

b16:                                              ; preds = %b0
  %load_var37 = load double, ptr %n_ptr, align 8
  %load_tag38 = load i32, ptr %n_tag_ptr, align 4
  %sp39 = load i32, ptr %sp, align 4
  %push_slot40 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp39
  store double %load_var37, ptr %push_slot40, align 8
  %push_tag_slot41 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp39
  store i32 %load_tag38, ptr %push_tag_slot41, align 4
  %sp_inc42 = add i32 %sp39, 1
  store i32 %sp_inc42, ptr %sp, align 4
  %sp43 = load i32, ptr %sp, align 4
  %push_slot44 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp43
  store double 1.000000e+00, ptr %push_slot44, align 8
  %push_tag_slot45 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp43
  store i32 0, ptr %push_tag_slot45, align 4
  %sp_inc46 = add i32 %sp43, 1
  store i32 %sp_inc46, ptr %sp, align 4
  %sp47 = load i32, ptr %sp, align 4
  %sp_dec48 = sub i32 %sp47, 1
  store i32 %sp_dec48, ptr %sp, align 4
  %pop_slot49 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec48
  %pop_val50 = load double, ptr %pop_slot49, align 8
  %pop_tag_slot51 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec48
  %pop_tag52 = load i32, ptr %pop_tag_slot51, align 4
  %sp53 = load i32, ptr %sp, align 4
  %sp_dec54 = sub i32 %sp53, 1
  store i32 %sp_dec54, ptr %sp, align 4
  %pop_slot55 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec54
  %pop_val56 = load double, ptr %pop_slot55, align 8
  %pop_tag_slot57 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec54
  %pop_tag58 = load i32, ptr %pop_tag_slot57, align 4
  %fsub = fsub double %pop_val56, %pop_val50
  %sp59 = load i32, ptr %sp, align 4
  %push_slot60 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp59
  store double %fsub, ptr %push_slot60, align 8
  %push_tag_slot61 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp59
  store i32 0, ptr %push_tag_slot61, align 4
  %sp_inc62 = add i32 %sp59, 1
  store i32 %sp_inc62, ptr %sp, align 4
  %sp63 = load i32, ptr %sp, align 4
  %sp_dec64 = sub i32 %sp63, 1
  store i32 %sp_dec64, ptr %sp, align 4
  %pop_slot65 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec64
  %pop_val66 = load double, ptr %pop_slot65, align 8
  %pop_tag_slot67 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec64
  %pop_tag68 = load i32, ptr %pop_tag_slot67, align 4
  %call = call double @py_fn_fib_recursive(double %pop_val66)
  %sp69 = load i32, ptr %sp, align 4
  %push_slot70 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp69
  store double %call, ptr %push_slot70, align 8
  %push_tag_slot71 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp69
  store i32 0, ptr %push_tag_slot71, align 4
  %sp_inc72 = add i32 %sp69, 1
  store i32 %sp_inc72, ptr %sp, align 4
  %load_var73 = load double, ptr %n_ptr, align 8
  %load_tag74 = load i32, ptr %n_tag_ptr, align 4
  %sp75 = load i32, ptr %sp, align 4
  %push_slot76 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp75
  store double %load_var73, ptr %push_slot76, align 8
  %push_tag_slot77 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp75
  store i32 %load_tag74, ptr %push_tag_slot77, align 4
  %sp_inc78 = add i32 %sp75, 1
  store i32 %sp_inc78, ptr %sp, align 4
  %sp79 = load i32, ptr %sp, align 4
  %push_slot80 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp79
  store double 2.000000e+00, ptr %push_slot80, align 8
  %push_tag_slot81 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp79
  store i32 0, ptr %push_tag_slot81, align 4
  %sp_inc82 = add i32 %sp79, 1
  store i32 %sp_inc82, ptr %sp, align 4
  %sp83 = load i32, ptr %sp, align 4
  %sp_dec84 = sub i32 %sp83, 1
  store i32 %sp_dec84, ptr %sp, align 4
  %pop_slot85 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec84
  %pop_val86 = load double, ptr %pop_slot85, align 8
  %pop_tag_slot87 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec84
  %pop_tag88 = load i32, ptr %pop_tag_slot87, align 4
  %sp89 = load i32, ptr %sp, align 4
  %sp_dec90 = sub i32 %sp89, 1
  store i32 %sp_dec90, ptr %sp, align 4
  %pop_slot91 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec90
  %pop_val92 = load double, ptr %pop_slot91, align 8
  %pop_tag_slot93 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec90
  %pop_tag94 = load i32, ptr %pop_tag_slot93, align 4
  %fsub95 = fsub double %pop_val92, %pop_val86
  %sp96 = load i32, ptr %sp, align 4
  %push_slot97 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp96
  store double %fsub95, ptr %push_slot97, align 8
  %push_tag_slot98 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp96
  store i32 0, ptr %push_tag_slot98, align 4
  %sp_inc99 = add i32 %sp96, 1
  store i32 %sp_inc99, ptr %sp, align 4
  %sp100 = load i32, ptr %sp, align 4
  %sp_dec101 = sub i32 %sp100, 1
  store i32 %sp_dec101, ptr %sp, align 4
  %pop_slot102 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec101
  %pop_val103 = load double, ptr %pop_slot102, align 8
  %pop_tag_slot104 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec101
  %pop_tag105 = load i32, ptr %pop_tag_slot104, align 4
  %call106 = call double @py_fn_fib_recursive(double %pop_val103)
  %sp107 = load i32, ptr %sp, align 4
  %push_slot108 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp107
  store double %call106, ptr %push_slot108, align 8
  %push_tag_slot109 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp107
  store i32 0, ptr %push_tag_slot109, align 4
  %sp_inc110 = add i32 %sp107, 1
  store i32 %sp_inc110, ptr %sp, align 4
  %sp111 = load i32, ptr %sp, align 4
  %sp_dec112 = sub i32 %sp111, 1
  store i32 %sp_dec112, ptr %sp, align 4
  %pop_slot113 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec112
  %pop_val114 = load double, ptr %pop_slot113, align 8
  %pop_tag_slot115 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec112
  %pop_tag116 = load i32, ptr %pop_tag_slot115, align 4
  %sp117 = load i32, ptr %sp, align 4
  %sp_dec118 = sub i32 %sp117, 1
  store i32 %sp_dec118, ptr %sp, align 4
  %pop_slot119 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec118
  %pop_val120 = load double, ptr %pop_slot119, align 8
  %pop_tag_slot121 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec118
  %pop_tag122 = load i32, ptr %pop_tag_slot121, align 4
  %fadd = fadd double %pop_val120, %pop_val114
  %sp123 = load i32, ptr %sp, align 4
  %push_slot124 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp123
  store double %fadd, ptr %push_slot124, align 8
  %push_tag_slot125 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp123
  store i32 0, ptr %push_tag_slot125, align 4
  %sp_inc126 = add i32 %sp123, 1
  store i32 %sp_inc126, ptr %sp, align 4
  %sp127 = load i32, ptr %sp, align 4
  %sp_dec128 = sub i32 %sp127, 1
  store i32 %sp_dec128, ptr %sp, align 4
  %pop_slot129 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec128
  %pop_val130 = load double, ptr %pop_slot129, align 8
  %pop_tag_slot131 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec128
  %pop_tag132 = load i32, ptr %pop_tag_slot131, align 4
  %return_value133 = alloca double, align 8
  store double %pop_val130, ptr %return_value133, align 8
  %list_free_count134 = load i32, ptr %next_list_id, align 4
  %list_free_i135 = alloca i32, align 4
  store i32 0, ptr %list_free_i135, align 4
  br label %list_free_cond136

list_free_cond:                                   ; preds = %list_free_body, %b12
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index35 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index35
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index35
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
  %dict_free_index36 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index36
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index36
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index36
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index36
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

list_free_cond136:                                ; preds = %list_free_body137, %b16
  %list_free_index139 = load i32, ptr %list_free_i135, align 4
  %list_free_keep_going140 = icmp ult i32 %list_free_index139, %list_free_count134
  br i1 %list_free_keep_going140, label %list_free_body137, label %list_free_after138

list_free_body137:                                ; preds = %list_free_cond136
  %list_free_index141 = load i32, ptr %list_free_i135, align 4
  %list_value_base_slot142 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index141
  %list_value_base143 = load ptr, ptr %list_value_base_slot142, align 8
  %list_tag_base_slot144 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index141
  %list_tag_base145 = load ptr, ptr %list_tag_base_slot144, align 8
  call void @free(ptr %list_value_base143)
  call void @free(ptr %list_tag_base145)
  %list_free_current146 = load i32, ptr %list_free_i135, align 4
  %list_free_next147 = add i32 %list_free_current146, 1
  store i32 %list_free_next147, ptr %list_free_i135, align 4
  br label %list_free_cond136

list_free_after138:                               ; preds = %list_free_cond136
  %dict_free_count148 = load i32, ptr %next_dict_id, align 4
  %dict_free_i149 = alloca i32, align 4
  store i32 0, ptr %dict_free_i149, align 4
  br label %dict_free_cond150

dict_free_cond150:                                ; preds = %dict_free_body151, %list_free_after138
  %dict_free_index153 = load i32, ptr %dict_free_i149, align 4
  %dict_free_keep_going154 = icmp ult i32 %dict_free_index153, %dict_free_count148
  br i1 %dict_free_keep_going154, label %dict_free_body151, label %dict_free_after152

dict_free_body151:                                ; preds = %dict_free_cond150
  %dict_free_index155 = load i32, ptr %dict_free_i149, align 4
  %dict_key_values_slot156 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index155
  %dict_key_values_base157 = load ptr, ptr %dict_key_values_slot156, align 8
  %dict_key_tags_slot158 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index155
  %dict_key_tags_base159 = load ptr, ptr %dict_key_tags_slot158, align 8
  %dict_values_slot160 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index155
  %dict_values_base161 = load ptr, ptr %dict_values_slot160, align 8
  %dict_value_tags_slot162 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index155
  %dict_value_tags_base163 = load ptr, ptr %dict_value_tags_slot162, align 8
  call void @free(ptr %dict_key_values_base157)
  call void @free(ptr %dict_key_tags_base159)
  call void @free(ptr %dict_values_base161)
  call void @free(ptr %dict_value_tags_base163)
  %dict_free_current164 = load i32, ptr %dict_free_i149, align 4
  %dict_free_next165 = add i32 %dict_free_current164, 1
  store i32 %dict_free_next165, ptr %dict_free_i149, align 4
  br label %dict_free_cond150

dict_free_after152:                               ; preds = %dict_free_cond150
  %return_value_load166 = load double, ptr %return_value133, align 8
  ret double %return_value_load166
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
