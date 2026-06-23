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
  %add_ptr = alloca double, align 8
  %add_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %add_ptr, align 8
  store i32 0, ptr %add_tag_ptr, align 4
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
  store double %pop_val10, ptr %add_ptr, align 8
  store i32 %pop_tag12, ptr %add_tag_ptr, align 4
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double 1.000000e+00, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 0, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  %sp17 = load i32, ptr %sp, align 4
  %push_slot18 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp17
  store double 2.000000e+00, ptr %push_slot18, align 8
  %push_tag_slot19 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp17
  store i32 0, ptr %push_tag_slot19, align 4
  %sp_inc20 = add i32 %sp17, 1
  store i32 %sp_inc20, ptr %sp, align 4
  %sp21 = load i32, ptr %sp, align 4
  %push_slot22 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp21
  store double 3.000000e+00, ptr %push_slot22, align 8
  %push_tag_slot23 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp21
  store i32 0, ptr %push_tag_slot23, align 4
  %sp_inc24 = add i32 %sp21, 1
  store i32 %sp_inc24, ptr %sp, align 4
  %sp25 = load i32, ptr %sp, align 4
  %push_slot26 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp25
  store double 4.000000e+00, ptr %push_slot26, align 8
  %push_tag_slot27 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp25
  store i32 0, ptr %push_tag_slot27, align 4
  %sp_inc28 = add i32 %sp25, 1
  store i32 %sp_inc28, ptr %sp, align 4
  %sp29 = load i32, ptr %sp, align 4
  %push_slot30 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp29
  store double 5.000000e+00, ptr %push_slot30, align 8
  %push_tag_slot31 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp29
  store i32 0, ptr %push_tag_slot31, align 4
  %sp_inc32 = add i32 %sp29, 1
  store i32 %sp_inc32, ptr %sp, align 4
  %sp33 = load i32, ptr %sp, align 4
  %push_slot34 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp33
  store double 6.000000e+00, ptr %push_slot34, align 8
  %push_tag_slot35 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp33
  store i32 0, ptr %push_tag_slot35, align 4
  %sp_inc36 = add i32 %sp33, 1
  store i32 %sp_inc36, ptr %sp, align 4
  %sp37 = load i32, ptr %sp, align 4
  %sp_dec38 = sub i32 %sp37, 1
  store i32 %sp_dec38, ptr %sp, align 4
  %pop_slot39 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec38
  %pop_val40 = load double, ptr %pop_slot39, align 8
  %pop_tag_slot41 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec38
  %pop_tag42 = load i32, ptr %pop_tag_slot41, align 4
  %sp43 = load i32, ptr %sp, align 4
  %sp_dec44 = sub i32 %sp43, 1
  store i32 %sp_dec44, ptr %sp, align 4
  %pop_slot45 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec44
  %pop_val46 = load double, ptr %pop_slot45, align 8
  %pop_tag_slot47 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec44
  %pop_tag48 = load i32, ptr %pop_tag_slot47, align 4
  %sp49 = load i32, ptr %sp, align 4
  %sp_dec50 = sub i32 %sp49, 1
  store i32 %sp_dec50, ptr %sp, align 4
  %pop_slot51 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec50
  %pop_val52 = load double, ptr %pop_slot51, align 8
  %pop_tag_slot53 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec50
  %pop_tag54 = load i32, ptr %pop_tag_slot53, align 4
  %sp55 = load i32, ptr %sp, align 4
  %sp_dec56 = sub i32 %sp55, 1
  store i32 %sp_dec56, ptr %sp, align 4
  %pop_slot57 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec56
  %pop_val58 = load double, ptr %pop_slot57, align 8
  %pop_tag_slot59 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec56
  %pop_tag60 = load i32, ptr %pop_tag_slot59, align 4
  %sp61 = load i32, ptr %sp, align 4
  %sp_dec62 = sub i32 %sp61, 1
  store i32 %sp_dec62, ptr %sp, align 4
  %pop_slot63 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec62
  %pop_val64 = load double, ptr %pop_slot63, align 8
  %pop_tag_slot65 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec62
  %pop_tag66 = load i32, ptr %pop_tag_slot65, align 4
  %sp67 = load i32, ptr %sp, align 4
  %sp_dec68 = sub i32 %sp67, 1
  store i32 %sp_dec68, ptr %sp, align 4
  %pop_slot69 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec68
  %pop_val70 = load double, ptr %pop_slot69, align 8
  %pop_tag_slot71 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec68
  %pop_tag72 = load i32, ptr %pop_tag_slot71, align 4
  %call = call double @py_fn_add(double %pop_val70, double %pop_val64, double %pop_val58, double %pop_val52, double %pop_val46, double %pop_val40)
  %sp73 = load i32, ptr %sp, align 4
  %push_slot74 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp73
  store double %call, ptr %push_slot74, align 8
  %push_tag_slot75 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp73
  store i32 0, ptr %push_tag_slot75, align 4
  %sp_inc76 = add i32 %sp73, 1
  store i32 %sp_inc76, ptr %sp, align 4
  %sp77 = load i32, ptr %sp, align 4
  %sp_dec78 = sub i32 %sp77, 1
  store i32 %sp_dec78, ptr %sp, align 4
  %pop_slot79 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec78
  %pop_val80 = load double, ptr %pop_slot79, align 8
  %pop_tag_slot81 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec78
  %pop_tag82 = load i32, ptr %pop_tag_slot81, align 4
  %is_bool = icmp eq i32 %pop_tag82, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %b0
  %bool_true = fcmp one double %pop_val80, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val80 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val80 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val80 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val80 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val80)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp88 = load i32, ptr %sp, align 4
  %push_slot89 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp88
  store double 0.000000e+00, ptr %push_slot89, align 8
  %push_tag_slot90 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp88
  store i32 0, ptr %push_tag_slot90, align 4
  %sp_inc91 = add i32 %sp88, 1
  store i32 %sp_inc91, ptr %sp, align 4
  %sp92 = load i32, ptr %sp, align 4
  %sp_dec93 = sub i32 %sp92, 1
  store i32 %sp_dec93, ptr %sp, align 4
  %pop_slot94 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec93
  %pop_val95 = load double, ptr %pop_slot94, align 8
  %pop_tag_slot96 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec93
  %pop_tag97 = load i32, ptr %pop_tag_slot96, align 4
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

print_dispatch_non_bool:                          ; preds = %b0
  %is_list = icmp eq i32 %pop_tag82, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag82, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag82, 4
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
  %print_list_index83 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index83, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val80 to i32
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %print_list_index83
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %print_list_index83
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
  %print_dict_index84 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index84, 0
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
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index84
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index84
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index84
  %print_dict_value85 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index84
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call86 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call87 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value85)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

list_free_cond:                                   ; preds = %list_free_body, %print_after
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index98 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot99 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index98
  %list_value_base100 = load ptr, ptr %list_value_base_slot99, align 8
  %list_tag_base_slot101 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index98
  %list_tag_base102 = load ptr, ptr %list_tag_base_slot101, align 8
  call void @free(ptr %list_value_base100)
  call void @free(ptr %list_tag_base102)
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
  %dict_free_index103 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot104 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index103
  %dict_key_values_base105 = load ptr, ptr %dict_key_values_slot104, align 8
  %dict_key_tags_slot106 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index103
  %dict_key_tags_base107 = load ptr, ptr %dict_key_tags_slot106, align 8
  %dict_values_slot108 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index103
  %dict_values_base109 = load ptr, ptr %dict_values_slot108, align 8
  %dict_value_tags_slot110 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index103
  %dict_value_tags_base111 = load ptr, ptr %dict_value_tags_slot110, align 8
  call void @free(ptr %dict_key_values_base105)
  call void @free(ptr %dict_key_tags_base107)
  call void @free(ptr %dict_values_base109)
  call void @free(ptr %dict_value_tags_base111)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load
}

define double @py_fn_add(double %0, double %1, double %2, double %3, double %4, double %5) {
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
  %a_ptr = alloca double, align 8
  %a_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %a_ptr, align 8
  store i32 0, ptr %a_tag_ptr, align 4
  %b_ptr = alloca double, align 8
  %b_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %b_ptr, align 8
  store i32 0, ptr %b_tag_ptr, align 4
  %c_ptr = alloca double, align 8
  %c_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %c_ptr, align 8
  store i32 0, ptr %c_tag_ptr, align 4
  %d_ptr = alloca double, align 8
  %d_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %d_ptr, align 8
  store i32 0, ptr %d_tag_ptr, align 4
  %e_ptr = alloca double, align 8
  %e_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %e_ptr, align 8
  store i32 0, ptr %e_tag_ptr, align 4
  %f_ptr = alloca double, align 8
  %f_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %f_ptr, align 8
  store i32 0, ptr %f_tag_ptr, align 4
  store double %0, ptr %a_ptr, align 8
  store i32 0, ptr %a_tag_ptr, align 4
  store double %1, ptr %b_ptr, align 8
  store i32 0, ptr %b_tag_ptr, align 4
  store double %2, ptr %c_ptr, align 8
  store i32 0, ptr %c_tag_ptr, align 4
  store double %3, ptr %d_ptr, align 8
  store i32 0, ptr %d_tag_ptr, align 4
  store double %4, ptr %e_ptr, align 8
  store i32 0, ptr %e_tag_ptr, align 4
  store double %5, ptr %f_ptr, align 8
  store i32 0, ptr %f_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %load_var = load double, ptr %a_ptr, align 8
  %load_tag = load i32, ptr %a_tag_ptr, align 4
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double %load_var, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1
  store i32 %load_tag, ptr %push_tag_slot, align 4
  %sp_inc = add i32 %sp1, 1
  store i32 %sp_inc, ptr %sp, align 4
  %load_var2 = load double, ptr %b_ptr, align 8
  %load_tag3 = load i32, ptr %b_tag_ptr, align 4
  %sp4 = load i32, ptr %sp, align 4
  %push_slot5 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp4
  store double %load_var2, ptr %push_slot5, align 8
  %push_tag_slot6 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp4
  store i32 %load_tag3, ptr %push_tag_slot6, align 4
  %sp_inc7 = add i32 %sp4, 1
  store i32 %sp_inc7, ptr %sp, align 4
  %sp8 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp8, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  %sp9 = load i32, ptr %sp, align 4
  %sp_dec10 = sub i32 %sp9, 1
  store i32 %sp_dec10, ptr %sp, align 4
  %pop_slot11 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec10
  %pop_val12 = load double, ptr %pop_slot11, align 8
  %pop_tag_slot13 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec10
  %pop_tag14 = load i32, ptr %pop_tag_slot13, align 4
  %fadd = fadd double %pop_val12, %pop_val
  %sp15 = load i32, ptr %sp, align 4
  %push_slot16 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp15
  store double %fadd, ptr %push_slot16, align 8
  %push_tag_slot17 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp15
  store i32 0, ptr %push_tag_slot17, align 4
  %sp_inc18 = add i32 %sp15, 1
  store i32 %sp_inc18, ptr %sp, align 4
  %load_var19 = load double, ptr %c_ptr, align 8
  %load_tag20 = load i32, ptr %c_tag_ptr, align 4
  %sp21 = load i32, ptr %sp, align 4
  %push_slot22 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp21
  store double %load_var19, ptr %push_slot22, align 8
  %push_tag_slot23 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp21
  store i32 %load_tag20, ptr %push_tag_slot23, align 4
  %sp_inc24 = add i32 %sp21, 1
  store i32 %sp_inc24, ptr %sp, align 4
  %sp25 = load i32, ptr %sp, align 4
  %sp_dec26 = sub i32 %sp25, 1
  store i32 %sp_dec26, ptr %sp, align 4
  %pop_slot27 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec26
  %pop_val28 = load double, ptr %pop_slot27, align 8
  %pop_tag_slot29 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec26
  %pop_tag30 = load i32, ptr %pop_tag_slot29, align 4
  %sp31 = load i32, ptr %sp, align 4
  %sp_dec32 = sub i32 %sp31, 1
  store i32 %sp_dec32, ptr %sp, align 4
  %pop_slot33 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec32
  %pop_val34 = load double, ptr %pop_slot33, align 8
  %pop_tag_slot35 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec32
  %pop_tag36 = load i32, ptr %pop_tag_slot35, align 4
  %fadd37 = fadd double %pop_val34, %pop_val28
  %sp38 = load i32, ptr %sp, align 4
  %push_slot39 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp38
  store double %fadd37, ptr %push_slot39, align 8
  %push_tag_slot40 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp38
  store i32 0, ptr %push_tag_slot40, align 4
  %sp_inc41 = add i32 %sp38, 1
  store i32 %sp_inc41, ptr %sp, align 4
  %load_var42 = load double, ptr %d_ptr, align 8
  %load_tag43 = load i32, ptr %d_tag_ptr, align 4
  %sp44 = load i32, ptr %sp, align 4
  %push_slot45 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp44
  store double %load_var42, ptr %push_slot45, align 8
  %push_tag_slot46 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp44
  store i32 %load_tag43, ptr %push_tag_slot46, align 4
  %sp_inc47 = add i32 %sp44, 1
  store i32 %sp_inc47, ptr %sp, align 4
  %sp48 = load i32, ptr %sp, align 4
  %sp_dec49 = sub i32 %sp48, 1
  store i32 %sp_dec49, ptr %sp, align 4
  %pop_slot50 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec49
  %pop_val51 = load double, ptr %pop_slot50, align 8
  %pop_tag_slot52 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec49
  %pop_tag53 = load i32, ptr %pop_tag_slot52, align 4
  %sp54 = load i32, ptr %sp, align 4
  %sp_dec55 = sub i32 %sp54, 1
  store i32 %sp_dec55, ptr %sp, align 4
  %pop_slot56 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec55
  %pop_val57 = load double, ptr %pop_slot56, align 8
  %pop_tag_slot58 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec55
  %pop_tag59 = load i32, ptr %pop_tag_slot58, align 4
  %fadd60 = fadd double %pop_val57, %pop_val51
  %sp61 = load i32, ptr %sp, align 4
  %push_slot62 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp61
  store double %fadd60, ptr %push_slot62, align 8
  %push_tag_slot63 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp61
  store i32 0, ptr %push_tag_slot63, align 4
  %sp_inc64 = add i32 %sp61, 1
  store i32 %sp_inc64, ptr %sp, align 4
  %load_var65 = load double, ptr %e_ptr, align 8
  %load_tag66 = load i32, ptr %e_tag_ptr, align 4
  %sp67 = load i32, ptr %sp, align 4
  %push_slot68 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp67
  store double %load_var65, ptr %push_slot68, align 8
  %push_tag_slot69 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp67
  store i32 %load_tag66, ptr %push_tag_slot69, align 4
  %sp_inc70 = add i32 %sp67, 1
  store i32 %sp_inc70, ptr %sp, align 4
  %sp71 = load i32, ptr %sp, align 4
  %sp_dec72 = sub i32 %sp71, 1
  store i32 %sp_dec72, ptr %sp, align 4
  %pop_slot73 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec72
  %pop_val74 = load double, ptr %pop_slot73, align 8
  %pop_tag_slot75 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec72
  %pop_tag76 = load i32, ptr %pop_tag_slot75, align 4
  %sp77 = load i32, ptr %sp, align 4
  %sp_dec78 = sub i32 %sp77, 1
  store i32 %sp_dec78, ptr %sp, align 4
  %pop_slot79 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec78
  %pop_val80 = load double, ptr %pop_slot79, align 8
  %pop_tag_slot81 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec78
  %pop_tag82 = load i32, ptr %pop_tag_slot81, align 4
  %fadd83 = fadd double %pop_val80, %pop_val74
  %sp84 = load i32, ptr %sp, align 4
  %push_slot85 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp84
  store double %fadd83, ptr %push_slot85, align 8
  %push_tag_slot86 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp84
  store i32 0, ptr %push_tag_slot86, align 4
  %sp_inc87 = add i32 %sp84, 1
  store i32 %sp_inc87, ptr %sp, align 4
  %load_var88 = load double, ptr %f_ptr, align 8
  %load_tag89 = load i32, ptr %f_tag_ptr, align 4
  %sp90 = load i32, ptr %sp, align 4
  %push_slot91 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp90
  store double %load_var88, ptr %push_slot91, align 8
  %push_tag_slot92 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp90
  store i32 %load_tag89, ptr %push_tag_slot92, align 4
  %sp_inc93 = add i32 %sp90, 1
  store i32 %sp_inc93, ptr %sp, align 4
  %sp94 = load i32, ptr %sp, align 4
  %sp_dec95 = sub i32 %sp94, 1
  store i32 %sp_dec95, ptr %sp, align 4
  %pop_slot96 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec95
  %pop_val97 = load double, ptr %pop_slot96, align 8
  %pop_tag_slot98 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec95
  %pop_tag99 = load i32, ptr %pop_tag_slot98, align 4
  %sp100 = load i32, ptr %sp, align 4
  %sp_dec101 = sub i32 %sp100, 1
  store i32 %sp_dec101, ptr %sp, align 4
  %pop_slot102 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec101
  %pop_val103 = load double, ptr %pop_slot102, align 8
  %pop_tag_slot104 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec101
  %pop_tag105 = load i32, ptr %pop_tag_slot104, align 4
  %fadd106 = fadd double %pop_val103, %pop_val97
  %sp107 = load i32, ptr %sp, align 4
  %push_slot108 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp107
  store double %fadd106, ptr %push_slot108, align 8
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
  %return_value = alloca double, align 8
  store double %pop_val114, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

list_free_cond:                                   ; preds = %list_free_body, %b0
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index117 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index117
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index117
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
  %dict_free_index118 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index118
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index118
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index118
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index118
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
