; ModuleID = 'pyib'
source_filename = "pyib"

@true_text = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@str_const_0 = private unnamed_addr constant [8 x i8] c"before\0A\00", align 1
@str_const_1 = private unnamed_addr constant [7 x i8] c"after\0A\00", align 1
@list_open = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.floor.f64(double) #0

declare i32 @printf(ptr, ...)

declare void @exit(i32)

define double @py_main() {
entry:
  %stack = alloca [1024 x double], align 8
  %stack_tags = alloca [1024 x i32], align 4
  %sp = alloca i32, align 4
  %list_values = alloca [16 x [32 x double]], align 8
  %list_tags = alloca [16 x [32 x i32]], align 4
  %list_lengths = alloca [16 x i32], align 4
  %next_list_id = alloca i32, align 4
  store i32 0, ptr %sp, align 4
  store i32 0, ptr %next_list_id, align 4
  br label %b0

b0:                                               ; preds = %entry
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double 0.000000e+00, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1
  store i32 4, ptr %push_tag_slot, align 4
  %sp_inc = add i32 %sp1, 1
  store i32 %sp_inc, ptr %sp, align 4
  %sp2 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp2, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  %is_bool = icmp eq i32 %pop_tag, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %b0
  %bool_true = fcmp one double %pop_val, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val to i32
  switch i32 %string_id, label %print_string_default [
    i32 0, label %print_string_0
    i32 1, label %print_string_1
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_string_1, %print_string_0, %print_false, %print_true
  %sp5 = load i32, ptr %sp, align 4
  %push_slot6 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp5
  store double 0.000000e+00, ptr %push_slot6, align 8
  %push_tag_slot7 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp5
  store i32 0, ptr %push_tag_slot7, align 4
  %sp_inc8 = add i32 %sp5, 1
  store i32 %sp_inc8, ptr %sp, align 4
  %sp9 = load i32, ptr %sp, align 4
  %sp_dec10 = sub i32 %sp9, 1
  store i32 %sp_dec10, ptr %sp, align 4
  %pop_slot11 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec10
  %pop_val12 = load double, ptr %pop_slot11, align 8
  %pop_tag_slot13 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec10
  %pop_tag14 = load i32, ptr %pop_tag_slot13, align 4
  call void @exit(i32 0)
  unreachable

print_dispatch_non_bool:                          ; preds = %b0
  %is_list = icmp eq i32 %pop_tag, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag, 4
  br i1 %is_string, label %print_string, label %print_number

print_true:                                       ; preds = %print_bool
  %print_true_call = call i32 (ptr, ...) @printf(ptr @true_text)
  br label %print_after

print_false:                                      ; preds = %print_bool
  %print_false_call = call i32 (ptr, ...) @printf(ptr @false_text)
  br label %print_after

print_string_default:                             ; preds = %print_string
  br label %print_after

print_string_0:                                   ; preds = %print_string
  %print_string_call = call i32 (ptr, ...) @printf(ptr @str_const_0)
  br label %print_after

print_string_1:                                   ; preds = %print_string
  %print_string_call3 = call i32 (ptr, ...) @printf(ptr @str_const_1)
  br label %print_after

print_list_cond:                                  ; preds = %print_list_value, %print_list
  %print_list_index = load i32, ptr %print_list_i, align 4
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index4 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index4, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val to i32
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %print_list_index4
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %print_list_index4
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
