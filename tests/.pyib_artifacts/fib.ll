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

print_string:                                     ; preds = %print_dispatch_non_list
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

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val30)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_false, %print_true
  %sp34 = load i32, ptr %sp, align 4
  %push_slot35 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp34
  store double 0.000000e+00, ptr %push_slot35, align 8
  %push_tag_slot36 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp34
  store i32 0, ptr %push_tag_slot36, align 4
  %sp_inc37 = add i32 %sp34, 1
  store i32 %sp_inc37, ptr %sp, align 4
  %sp38 = load i32, ptr %sp, align 4
  %sp_dec39 = sub i32 %sp38, 1
  store i32 %sp_dec39, ptr %sp, align 4
  %pop_slot40 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec39
  %pop_val41 = load double, ptr %pop_slot40, align 8
  %pop_tag_slot42 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec39
  %pop_tag43 = load i32, ptr %pop_tag_slot42, align 4
  ret double 0.000000e+00

print_dispatch_non_bool:                          ; preds = %b0
  %is_list = icmp eq i32 %pop_tag32, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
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
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %print_list_index33
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %print_list_index33
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond
}

define double @py_fn_fib_recursive(double %0) {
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
  ret double %pop_val32

b16:                                              ; preds = %b0
  %load_var35 = load double, ptr %n_ptr, align 8
  %load_tag36 = load i32, ptr %n_tag_ptr, align 4
  %sp37 = load i32, ptr %sp, align 4
  %push_slot38 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp37
  store double %load_var35, ptr %push_slot38, align 8
  %push_tag_slot39 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp37
  store i32 %load_tag36, ptr %push_tag_slot39, align 4
  %sp_inc40 = add i32 %sp37, 1
  store i32 %sp_inc40, ptr %sp, align 4
  %sp41 = load i32, ptr %sp, align 4
  %push_slot42 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp41
  store double 1.000000e+00, ptr %push_slot42, align 8
  %push_tag_slot43 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp41
  store i32 0, ptr %push_tag_slot43, align 4
  %sp_inc44 = add i32 %sp41, 1
  store i32 %sp_inc44, ptr %sp, align 4
  %sp45 = load i32, ptr %sp, align 4
  %sp_dec46 = sub i32 %sp45, 1
  store i32 %sp_dec46, ptr %sp, align 4
  %pop_slot47 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec46
  %pop_val48 = load double, ptr %pop_slot47, align 8
  %pop_tag_slot49 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec46
  %pop_tag50 = load i32, ptr %pop_tag_slot49, align 4
  %sp51 = load i32, ptr %sp, align 4
  %sp_dec52 = sub i32 %sp51, 1
  store i32 %sp_dec52, ptr %sp, align 4
  %pop_slot53 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec52
  %pop_val54 = load double, ptr %pop_slot53, align 8
  %pop_tag_slot55 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec52
  %pop_tag56 = load i32, ptr %pop_tag_slot55, align 4
  %fsub = fsub double %pop_val54, %pop_val48
  %sp57 = load i32, ptr %sp, align 4
  %push_slot58 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp57
  store double %fsub, ptr %push_slot58, align 8
  %push_tag_slot59 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp57
  store i32 0, ptr %push_tag_slot59, align 4
  %sp_inc60 = add i32 %sp57, 1
  store i32 %sp_inc60, ptr %sp, align 4
  %sp61 = load i32, ptr %sp, align 4
  %sp_dec62 = sub i32 %sp61, 1
  store i32 %sp_dec62, ptr %sp, align 4
  %pop_slot63 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec62
  %pop_val64 = load double, ptr %pop_slot63, align 8
  %pop_tag_slot65 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec62
  %pop_tag66 = load i32, ptr %pop_tag_slot65, align 4
  %call = call double @py_fn_fib_recursive(double %pop_val64)
  %sp67 = load i32, ptr %sp, align 4
  %push_slot68 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp67
  store double %call, ptr %push_slot68, align 8
  %push_tag_slot69 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp67
  store i32 0, ptr %push_tag_slot69, align 4
  %sp_inc70 = add i32 %sp67, 1
  store i32 %sp_inc70, ptr %sp, align 4
  %load_var71 = load double, ptr %n_ptr, align 8
  %load_tag72 = load i32, ptr %n_tag_ptr, align 4
  %sp73 = load i32, ptr %sp, align 4
  %push_slot74 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp73
  store double %load_var71, ptr %push_slot74, align 8
  %push_tag_slot75 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp73
  store i32 %load_tag72, ptr %push_tag_slot75, align 4
  %sp_inc76 = add i32 %sp73, 1
  store i32 %sp_inc76, ptr %sp, align 4
  %sp77 = load i32, ptr %sp, align 4
  %push_slot78 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp77
  store double 2.000000e+00, ptr %push_slot78, align 8
  %push_tag_slot79 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp77
  store i32 0, ptr %push_tag_slot79, align 4
  %sp_inc80 = add i32 %sp77, 1
  store i32 %sp_inc80, ptr %sp, align 4
  %sp81 = load i32, ptr %sp, align 4
  %sp_dec82 = sub i32 %sp81, 1
  store i32 %sp_dec82, ptr %sp, align 4
  %pop_slot83 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec82
  %pop_val84 = load double, ptr %pop_slot83, align 8
  %pop_tag_slot85 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec82
  %pop_tag86 = load i32, ptr %pop_tag_slot85, align 4
  %sp87 = load i32, ptr %sp, align 4
  %sp_dec88 = sub i32 %sp87, 1
  store i32 %sp_dec88, ptr %sp, align 4
  %pop_slot89 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec88
  %pop_val90 = load double, ptr %pop_slot89, align 8
  %pop_tag_slot91 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec88
  %pop_tag92 = load i32, ptr %pop_tag_slot91, align 4
  %fsub93 = fsub double %pop_val90, %pop_val84
  %sp94 = load i32, ptr %sp, align 4
  %push_slot95 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp94
  store double %fsub93, ptr %push_slot95, align 8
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
  %call104 = call double @py_fn_fib_recursive(double %pop_val101)
  %sp105 = load i32, ptr %sp, align 4
  %push_slot106 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp105
  store double %call104, ptr %push_slot106, align 8
  %push_tag_slot107 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp105
  store i32 0, ptr %push_tag_slot107, align 4
  %sp_inc108 = add i32 %sp105, 1
  store i32 %sp_inc108, ptr %sp, align 4
  %sp109 = load i32, ptr %sp, align 4
  %sp_dec110 = sub i32 %sp109, 1
  store i32 %sp_dec110, ptr %sp, align 4
  %pop_slot111 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec110
  %pop_val112 = load double, ptr %pop_slot111, align 8
  %pop_tag_slot113 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec110
  %pop_tag114 = load i32, ptr %pop_tag_slot113, align 4
  %sp115 = load i32, ptr %sp, align 4
  %sp_dec116 = sub i32 %sp115, 1
  store i32 %sp_dec116, ptr %sp, align 4
  %pop_slot117 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec116
  %pop_val118 = load double, ptr %pop_slot117, align 8
  %pop_tag_slot119 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec116
  %pop_tag120 = load i32, ptr %pop_tag_slot119, align 4
  %fadd = fadd double %pop_val118, %pop_val112
  %sp121 = load i32, ptr %sp, align 4
  %push_slot122 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp121
  store double %fadd, ptr %push_slot122, align 8
  %push_tag_slot123 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp121
  store i32 0, ptr %push_tag_slot123, align 4
  %sp_inc124 = add i32 %sp121, 1
  store i32 %sp_inc124, ptr %sp, align 4
  %sp125 = load i32, ptr %sp, align 4
  %sp_dec126 = sub i32 %sp125, 1
  store i32 %sp_dec126, ptr %sp, align 4
  %pop_slot127 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec126
  %pop_val128 = load double, ptr %pop_slot127, align 8
  %pop_tag_slot129 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec126
  %pop_tag130 = load i32, ptr %pop_tag_slot129, align 4
  ret double %pop_val128
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
