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
  %x_ptr = alloca double, align 8
  %x_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %x_ptr, align 8
  store i32 0, ptr %x_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double 1.000000e+00, ptr %push_slot, align 8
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
  store double %pop_val, ptr %x_ptr, align 8
  store i32 %pop_tag, ptr %x_tag_ptr, align 4
  %load_var = load double, ptr %x_ptr, align 8
  %load_tag = load i32, ptr %x_tag_ptr, align 4
  %sp3 = load i32, ptr %sp, align 4
  %push_slot4 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp3
  store double %load_var, ptr %push_slot4, align 8
  %push_tag_slot5 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp3
  store i32 %load_tag, ptr %push_tag_slot5, align 4
  %sp_inc6 = add i32 %sp3, 1
  store i32 %sp_inc6, ptr %sp, align 4
  %sp7 = load i32, ptr %sp, align 4
  %push_slot8 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp7
  store double 1.000000e+00, ptr %push_slot8, align 8
  %push_tag_slot9 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp7
  store i32 0, ptr %push_tag_slot9, align 4
  %sp_inc10 = add i32 %sp7, 1
  store i32 %sp_inc10, ptr %sp, align 4
  %sp11 = load i32, ptr %sp, align 4
  %sp_dec12 = sub i32 %sp11, 1
  store i32 %sp_dec12, ptr %sp, align 4
  %pop_slot13 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec12
  %pop_val14 = load double, ptr %pop_slot13, align 8
  %pop_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec12
  %pop_tag16 = load i32, ptr %pop_tag_slot15, align 4
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %fadd = fadd double %pop_val20, %pop_val14
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double %fadd, ptr %push_slot24, align 8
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
  store double %pop_val30, ptr %x_ptr, align 8
  store i32 %pop_tag32, ptr %x_tag_ptr, align 4
  %load_var33 = load double, ptr %x_ptr, align 8
  %load_tag34 = load i32, ptr %x_tag_ptr, align 4
  %sp35 = load i32, ptr %sp, align 4
  %push_slot36 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp35
  store double %load_var33, ptr %push_slot36, align 8
  %push_tag_slot37 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp35
  store i32 %load_tag34, ptr %push_tag_slot37, align 4
  %sp_inc38 = add i32 %sp35, 1
  store i32 %sp_inc38, ptr %sp, align 4
  %sp39 = load i32, ptr %sp, align 4
  %push_slot40 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp39
  store double 3.000000e+00, ptr %push_slot40, align 8
  %push_tag_slot41 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp39
  store i32 0, ptr %push_tag_slot41, align 4
  %sp_inc42 = add i32 %sp39, 1
  store i32 %sp_inc42, ptr %sp, align 4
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
  %fmul = fmul double %pop_val52, %pop_val46
  %sp55 = load i32, ptr %sp, align 4
  %push_slot56 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp55
  store double %fmul, ptr %push_slot56, align 8
  %push_tag_slot57 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp55
  store i32 0, ptr %push_tag_slot57, align 4
  %sp_inc58 = add i32 %sp55, 1
  store i32 %sp_inc58, ptr %sp, align 4
  %sp59 = load i32, ptr %sp, align 4
  %sp_dec60 = sub i32 %sp59, 1
  store i32 %sp_dec60, ptr %sp, align 4
  %pop_slot61 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec60
  %pop_val62 = load double, ptr %pop_slot61, align 8
  %pop_tag_slot63 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec60
  %pop_tag64 = load i32, ptr %pop_tag_slot63, align 4
  store double %pop_val62, ptr %x_ptr, align 8
  store i32 %pop_tag64, ptr %x_tag_ptr, align 4
  %load_var65 = load double, ptr %x_ptr, align 8
  %load_tag66 = load i32, ptr %x_tag_ptr, align 4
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
  %is_bool = icmp eq i32 %pop_tag76, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %b0
  %bool_true = fcmp one double %pop_val74, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val74 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val74 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val74 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val74 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val74)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp82 = load i32, ptr %sp, align 4
  %push_slot83 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp82
  store double 0.000000e+00, ptr %push_slot83, align 8
  %push_tag_slot84 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp82
  store i32 0, ptr %push_tag_slot84, align 4
  %sp_inc85 = add i32 %sp82, 1
  store i32 %sp_inc85, ptr %sp, align 4
  %sp86 = load i32, ptr %sp, align 4
  %sp_dec87 = sub i32 %sp86, 1
  store i32 %sp_dec87, ptr %sp, align 4
  %pop_slot88 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec87
  %pop_val89 = load double, ptr %pop_slot88, align 8
  %pop_tag_slot90 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec87
  %pop_tag91 = load i32, ptr %pop_tag_slot90, align 4
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

print_dispatch_non_bool:                          ; preds = %b0
  %is_list = icmp eq i32 %pop_tag76, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag76, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag76, 4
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
  %print_list_index77 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index77, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val74 to i32
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %print_list_index77
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %print_list_index77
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
  %print_dict_index78 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index78, 0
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
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index78
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index78
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index78
  %print_dict_value79 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index78
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call80 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call81 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value79)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

list_free_cond:                                   ; preds = %list_free_body, %print_after
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index92 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot93 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index92
  %list_value_base94 = load ptr, ptr %list_value_base_slot93, align 8
  %list_tag_base_slot95 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index92
  %list_tag_base96 = load ptr, ptr %list_tag_base_slot95, align 8
  call void @free(ptr %list_value_base94)
  call void @free(ptr %list_tag_base96)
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
  %dict_free_index97 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot98 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index97
  %dict_key_values_base99 = load ptr, ptr %dict_key_values_slot98, align 8
  %dict_key_tags_slot100 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index97
  %dict_key_tags_base101 = load ptr, ptr %dict_key_tags_slot100, align 8
  %dict_values_slot102 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index97
  %dict_values_base103 = load ptr, ptr %dict_values_slot102, align 8
  %dict_value_tags_slot104 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index97
  %dict_value_tags_base105 = load ptr, ptr %dict_value_tags_slot104, align 8
  call void @free(ptr %dict_key_values_base99)
  call void @free(ptr %dict_key_tags_base101)
  call void @free(ptr %dict_values_base103)
  call void @free(ptr %dict_value_tags_base105)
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
