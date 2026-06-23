; ModuleID = 'pyib'
source_filename = "pyib"

@true_text = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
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
  br label %b0

b0:                                               ; preds = %entry
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double 1.000000e+01, ptr %push_slot, align 8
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
  store double %pop_val, ptr %a_ptr, align 8
  store i32 %pop_tag, ptr %a_tag_ptr, align 4
  %sp3 = load i32, ptr %sp, align 4
  %push_slot4 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp3
  store double 3.500000e+00, ptr %push_slot4, align 8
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
  store double %pop_val10, ptr %b_ptr, align 8
  store i32 %pop_tag12, ptr %b_tag_ptr, align 4
  %load_var = load double, ptr %a_ptr, align 8
  %load_tag = load i32, ptr %a_tag_ptr, align 4
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double %load_var, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 %load_tag, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  %load_var17 = load double, ptr %b_ptr, align 8
  %load_tag18 = load i32, ptr %b_tag_ptr, align 4
  %sp19 = load i32, ptr %sp, align 4
  %push_slot20 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp19
  store double %load_var17, ptr %push_slot20, align 8
  %push_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp19
  store i32 %load_tag18, ptr %push_tag_slot21, align 4
  %sp_inc22 = add i32 %sp19, 1
  store i32 %sp_inc22, ptr %sp, align 4
  %sp23 = load i32, ptr %sp, align 4
  %sp_dec24 = sub i32 %sp23, 1
  store i32 %sp_dec24, ptr %sp, align 4
  %pop_slot25 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec24
  %pop_val26 = load double, ptr %pop_slot25, align 8
  %pop_tag_slot27 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec24
  %pop_tag28 = load i32, ptr %pop_tag_slot27, align 4
  %sp29 = load i32, ptr %sp, align 4
  %sp_dec30 = sub i32 %sp29, 1
  store i32 %sp_dec30, ptr %sp, align 4
  %pop_slot31 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec30
  %pop_val32 = load double, ptr %pop_slot31, align 8
  %pop_tag_slot33 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec30
  %pop_tag34 = load i32, ptr %pop_tag_slot33, align 4
  %fadd = fadd double %pop_val32, %pop_val26
  %sp35 = load i32, ptr %sp, align 4
  %push_slot36 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp35
  store double %fadd, ptr %push_slot36, align 8
  %push_tag_slot37 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp35
  store i32 0, ptr %push_tag_slot37, align 4
  %sp_inc38 = add i32 %sp35, 1
  store i32 %sp_inc38, ptr %sp, align 4
  %sp39 = load i32, ptr %sp, align 4
  %sp_dec40 = sub i32 %sp39, 1
  store i32 %sp_dec40, ptr %sp, align 4
  %pop_slot41 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec40
  %pop_val42 = load double, ptr %pop_slot41, align 8
  %pop_tag_slot43 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec40
  %pop_tag44 = load i32, ptr %pop_tag_slot43, align 4
  store double %pop_val42, ptr %c_ptr, align 8
  store i32 %pop_tag44, ptr %c_tag_ptr, align 4
  %load_var45 = load double, ptr %c_ptr, align 8
  %load_tag46 = load i32, ptr %c_tag_ptr, align 4
  %sp47 = load i32, ptr %sp, align 4
  %push_slot48 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp47
  store double %load_var45, ptr %push_slot48, align 8
  %push_tag_slot49 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp47
  store i32 %load_tag46, ptr %push_tag_slot49, align 4
  %sp_inc50 = add i32 %sp47, 1
  store i32 %sp_inc50, ptr %sp, align 4
  %sp51 = load i32, ptr %sp, align 4
  %sp_dec52 = sub i32 %sp51, 1
  store i32 %sp_dec52, ptr %sp, align 4
  %pop_slot53 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec52
  %pop_val54 = load double, ptr %pop_slot53, align 8
  %pop_tag_slot55 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec52
  %pop_tag56 = load i32, ptr %pop_tag_slot55, align 4
  %is_bool = icmp eq i32 %pop_tag56, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %b0
  %bool_true = fcmp one double %pop_val54, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val54 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val54 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val54)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_false, %print_true
  %sp58 = load i32, ptr %sp, align 4
  %push_slot59 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp58
  store double 0.000000e+00, ptr %push_slot59, align 8
  %push_tag_slot60 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp58
  store i32 0, ptr %push_tag_slot60, align 4
  %sp_inc61 = add i32 %sp58, 1
  store i32 %sp_inc61, ptr %sp, align 4
  %sp62 = load i32, ptr %sp, align 4
  %sp_dec63 = sub i32 %sp62, 1
  store i32 %sp_dec63, ptr %sp, align 4
  %pop_slot64 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec63
  %pop_val65 = load double, ptr %pop_slot64, align 8
  %pop_tag_slot66 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec63
  %pop_tag67 = load i32, ptr %pop_tag_slot66, align 4
  ret double 0.000000e+00

print_dispatch_non_bool:                          ; preds = %b0
  %is_list = icmp eq i32 %pop_tag56, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag56, 4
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
  %print_list_index57 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index57, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val54 to i32
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %print_list_index57
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %print_list_index57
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
