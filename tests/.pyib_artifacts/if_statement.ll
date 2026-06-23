; ModuleID = 'pyib'
source_filename = "pyib"

@true_text = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@str_const_0 = private unnamed_addr constant [7 x i8] c"HELLO\0A\00", align 1
@str_const_1 = private unnamed_addr constant [7 x i8] c"WORLD\0A\00", align 1
@str_const_2 = private unnamed_addr constant [18 x i8] c"a is less than b\0A\00", align 1
@str_const_3 = private unnamed_addr constant [21 x i8] c"c is not equal to d\0A\00", align 1
@list_open = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@true_text.1 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.2 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@str_const_0.3 = private unnamed_addr constant [7 x i8] c"HELLO\0A\00", align 1
@str_const_1.4 = private unnamed_addr constant [7 x i8] c"WORLD\0A\00", align 1
@str_const_2.5 = private unnamed_addr constant [18 x i8] c"a is less than b\0A\00", align 1
@str_const_3.6 = private unnamed_addr constant [21 x i8] c"c is not equal to d\0A\00", align 1
@list_open.7 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.8 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.9 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.10 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print.11 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  %d_ptr = alloca double, align 8
  %d_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %d_ptr, align 8
  store i32 0, ptr %d_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double 2.000000e+00, ptr %push_slot, align 8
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
  store double 3.000000e+00, ptr %push_slot4, align 8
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
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double 0.000000e+00, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 4, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  store double %pop_val20, ptr %c_ptr, align 8
  store i32 %pop_tag22, ptr %c_tag_ptr, align 4
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double 1.000000e+00, ptr %push_slot24, align 8
  %push_tag_slot25 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp23
  store i32 4, ptr %push_tag_slot25, align 4
  %sp_inc26 = add i32 %sp23, 1
  store i32 %sp_inc26, ptr %sp, align 4
  %sp27 = load i32, ptr %sp, align 4
  %sp_dec28 = sub i32 %sp27, 1
  store i32 %sp_dec28, ptr %sp, align 4
  %pop_slot29 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec28
  %pop_val30 = load double, ptr %pop_slot29, align 8
  %pop_tag_slot31 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec28
  %pop_tag32 = load i32, ptr %pop_tag_slot31, align 4
  store double %pop_val30, ptr %d_ptr, align 8
  store i32 %pop_tag32, ptr %d_tag_ptr, align 4
  %load_var = load double, ptr %a_ptr, align 8
  %load_tag = load i32, ptr %a_tag_ptr, align 4
  %sp33 = load i32, ptr %sp, align 4
  %push_slot34 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp33
  store double %load_var, ptr %push_slot34, align 8
  %push_tag_slot35 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp33
  store i32 %load_tag, ptr %push_tag_slot35, align 4
  %sp_inc36 = add i32 %sp33, 1
  store i32 %sp_inc36, ptr %sp, align 4
  %load_var37 = load double, ptr %b_ptr, align 8
  %load_tag38 = load i32, ptr %b_tag_ptr, align 4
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
  %sp49 = load i32, ptr %sp, align 4
  %sp_dec50 = sub i32 %sp49, 1
  store i32 %sp_dec50, ptr %sp, align 4
  %pop_slot51 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec50
  %pop_val52 = load double, ptr %pop_slot51, align 8
  %pop_tag_slot53 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec50
  %pop_tag54 = load i32, ptr %pop_tag_slot53, align 4
  %cmp = fcmp olt double %pop_val52, %pop_val46
  %cmp_f64 = uitofp i1 %cmp to double
  %sp55 = load i32, ptr %sp, align 4
  %push_slot56 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp55
  store double %cmp_f64, ptr %push_slot56, align 8
  %push_tag_slot57 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp55
  store i32 1, ptr %push_tag_slot57, align 4
  %sp_inc58 = add i32 %sp55, 1
  store i32 %sp_inc58, ptr %sp, align 4
  %sp59 = load i32, ptr %sp, align 4
  %sp_dec60 = sub i32 %sp59, 1
  store i32 %sp_dec60, ptr %sp, align 4
  %pop_slot61 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec60
  %pop_val62 = load double, ptr %pop_slot61, align 8
  %pop_tag_slot63 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec60
  %pop_tag64 = load i32, ptr %pop_tag_slot63, align 4
  %if_cmp = fcmp one double %pop_val62, 0.000000e+00
  br i1 %if_cmp, label %b28, label %b44

b28:                                              ; preds = %b0
  %sp65 = load i32, ptr %sp, align 4
  %push_slot66 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp65
  store double 2.000000e+00, ptr %push_slot66, align 8
  %push_tag_slot67 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp65
  store i32 4, ptr %push_tag_slot67, align 4
  %sp_inc68 = add i32 %sp65, 1
  store i32 %sp_inc68, ptr %sp, align 4
  %sp69 = load i32, ptr %sp, align 4
  %sp_dec70 = sub i32 %sp69, 1
  store i32 %sp_dec70, ptr %sp, align 4
  %pop_slot71 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec70
  %pop_val72 = load double, ptr %pop_slot71, align 8
  %pop_tag_slot73 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec70
  %pop_tag74 = load i32, ptr %pop_tag_slot73, align 4
  %is_bool = icmp eq i32 %pop_tag74, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

b44:                                              ; preds = %print_after, %b0
  %sp89 = load i32, ptr %sp, align 4
  %push_slot90 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp89
  store double 0.000000e+00, ptr %push_slot90, align 8
  %push_tag_slot91 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp89
  store i32 4, ptr %push_tag_slot91, align 4
  %sp_inc92 = add i32 %sp89, 1
  store i32 %sp_inc92, ptr %sp, align 4
  %sp93 = load i32, ptr %sp, align 4
  %push_slot94 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp93
  store double 1.000000e+00, ptr %push_slot94, align 8
  %push_tag_slot95 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp93
  store i32 4, ptr %push_tag_slot95, align 4
  %sp_inc96 = add i32 %sp93, 1
  store i32 %sp_inc96, ptr %sp, align 4
  %sp97 = load i32, ptr %sp, align 4
  %sp_dec98 = sub i32 %sp97, 1
  store i32 %sp_dec98, ptr %sp, align 4
  %pop_slot99 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec98
  %pop_val100 = load double, ptr %pop_slot99, align 8
  %pop_tag_slot101 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec98
  %pop_tag102 = load i32, ptr %pop_tag_slot101, align 4
  %sp103 = load i32, ptr %sp, align 4
  %sp_dec104 = sub i32 %sp103, 1
  store i32 %sp_dec104, ptr %sp, align 4
  %pop_slot105 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec104
  %pop_val106 = load double, ptr %pop_slot105, align 8
  %pop_tag_slot107 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec104
  %pop_tag108 = load i32, ptr %pop_tag_slot107, align 4
  %cmp109 = fcmp one double %pop_val106, %pop_val100
  %cmp_f64110 = uitofp i1 %cmp109 to double
  %sp111 = load i32, ptr %sp, align 4
  %push_slot112 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp111
  store double %cmp_f64110, ptr %push_slot112, align 8
  %push_tag_slot113 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp111
  store i32 1, ptr %push_tag_slot113, align 4
  %sp_inc114 = add i32 %sp111, 1
  store i32 %sp_inc114, ptr %sp, align 4
  %sp115 = load i32, ptr %sp, align 4
  %sp_dec116 = sub i32 %sp115, 1
  store i32 %sp_dec116, ptr %sp, align 4
  %pop_slot117 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec116
  %pop_val118 = load double, ptr %pop_slot117, align 8
  %pop_tag_slot119 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec116
  %pop_tag120 = load i32, ptr %pop_tag_slot119, align 4
  %if_cmp121 = fcmp one double %pop_val118, 0.000000e+00
  br i1 %if_cmp121, label %b54, label %b72

b54:                                              ; preds = %b44
  %sp122 = load i32, ptr %sp, align 4
  %push_slot123 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp122
  store double 3.000000e+00, ptr %push_slot123, align 8
  %push_tag_slot124 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp122
  store i32 4, ptr %push_tag_slot124, align 4
  %sp_inc125 = add i32 %sp122, 1
  store i32 %sp_inc125, ptr %sp, align 4
  %sp126 = load i32, ptr %sp, align 4
  %sp_dec127 = sub i32 %sp126, 1
  store i32 %sp_dec127, ptr %sp, align 4
  %pop_slot128 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec127
  %pop_val129 = load double, ptr %pop_slot128, align 8
  %pop_tag_slot130 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec127
  %pop_tag131 = load i32, ptr %pop_tag_slot130, align 4
  %is_bool137 = icmp eq i32 %pop_tag131, 1
  br i1 %is_bool137, label %print_bool132, label %print_dispatch_non_bool138

b72:                                              ; preds = %b44
  ret double 0.000000e+00

print_bool:                                       ; preds = %b28
  %bool_true = fcmp one double %pop_val72, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val72 to i32
  switch i32 %string_id, label %print_string_default [
    i32 0, label %print_string_0
    i32 1, label %print_string_1
    i32 2, label %print_string_2
    i32 3, label %print_string_3
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val72 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val72)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_string_3, %print_string_2, %print_string_1, %print_string_0, %print_false, %print_true
  %sp79 = load i32, ptr %sp, align 4
  %push_slot80 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp79
  store double 0.000000e+00, ptr %push_slot80, align 8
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
  br label %b44

print_dispatch_non_bool:                          ; preds = %b28
  %is_list = icmp eq i32 %pop_tag74, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag74, 4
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
  %print_string_call75 = call i32 (ptr, ...) @printf(ptr @str_const_1)
  br label %print_after

print_string_2:                                   ; preds = %print_string
  %print_string_call76 = call i32 (ptr, ...) @printf(ptr @str_const_2)
  br label %print_after

print_string_3:                                   ; preds = %print_string
  %print_string_call77 = call i32 (ptr, ...) @printf(ptr @str_const_3)
  br label %print_after

print_list_cond:                                  ; preds = %print_list_value, %print_list
  %print_list_index = load i32, ptr %print_list_i, align 4
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index78 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index78, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val72 to i32
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %print_list_index78
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %print_list_index78
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_bool132:                                    ; preds = %b54
  %bool_true142 = fcmp one double %pop_val129, 0.000000e+00
  br i1 %bool_true142, label %print_true143, label %print_false144

print_string133:                                  ; preds = %print_dispatch_non_list140
  %string_id147 = fptoui double %pop_val129 to i32
  switch i32 %string_id147, label %print_string_default148 [
    i32 0, label %print_string_0149
    i32 1, label %print_string_1150
    i32 2, label %print_string_2151
    i32 3, label %print_string_3152
  ]

print_list134:                                    ; preds = %print_dispatch_non_bool138
  %print_list_open157 = call i32 (ptr, ...) @printf(ptr @list_open.7)
  %list_len_id158 = fptoui double %pop_val129 to i32
  %list_length_ptr159 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id158
  %list_len160 = load i32, ptr %list_length_ptr159, align 4
  %print_list_i161 = alloca i32, align 4
  store i32 0, ptr %print_list_i161, align 4
  br label %print_list_cond162

print_number135:                                  ; preds = %print_dispatch_non_list140
  %print_number_call181 = call i32 (ptr, ...) @printf(ptr @fmt_print.11, double %pop_val129)
  br label %print_after136

print_after136:                                   ; preds = %print_number135, %print_list_after164, %print_string_default148, %print_string_3152, %print_string_2151, %print_string_1150, %print_string_0149, %print_false144, %print_true143
  %sp182 = load i32, ptr %sp, align 4
  %push_slot183 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp182
  store double 0.000000e+00, ptr %push_slot183, align 8
  %push_tag_slot184 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp182
  store i32 0, ptr %push_tag_slot184, align 4
  %sp_inc185 = add i32 %sp182, 1
  store i32 %sp_inc185, ptr %sp, align 4
  %sp186 = load i32, ptr %sp, align 4
  %sp_dec187 = sub i32 %sp186, 1
  store i32 %sp_dec187, ptr %sp, align 4
  %pop_slot188 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec187
  %pop_val189 = load double, ptr %pop_slot188, align 8
  %pop_tag_slot190 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec187
  %pop_tag191 = load i32, ptr %pop_tag_slot190, align 4
  ret double 0.000000e+00

print_dispatch_non_bool138:                       ; preds = %b54
  %is_list139 = icmp eq i32 %pop_tag131, 5
  br i1 %is_list139, label %print_list134, label %print_dispatch_non_list140

print_dispatch_non_list140:                       ; preds = %print_dispatch_non_bool138
  %is_string141 = icmp eq i32 %pop_tag131, 4
  br i1 %is_string141, label %print_string133, label %print_number135

print_true143:                                    ; preds = %print_bool132
  %print_true_call145 = call i32 (ptr, ...) @printf(ptr @true_text.1)
  br label %print_after136

print_false144:                                   ; preds = %print_bool132
  %print_false_call146 = call i32 (ptr, ...) @printf(ptr @false_text.2)
  br label %print_after136

print_string_default148:                          ; preds = %print_string133
  br label %print_after136

print_string_0149:                                ; preds = %print_string133
  %print_string_call153 = call i32 (ptr, ...) @printf(ptr @str_const_0.3)
  br label %print_after136

print_string_1150:                                ; preds = %print_string133
  %print_string_call154 = call i32 (ptr, ...) @printf(ptr @str_const_1.4)
  br label %print_after136

print_string_2151:                                ; preds = %print_string133
  %print_string_call155 = call i32 (ptr, ...) @printf(ptr @str_const_2.5)
  br label %print_after136

print_string_3152:                                ; preds = %print_string133
  %print_string_call156 = call i32 (ptr, ...) @printf(ptr @str_const_3.6)
  br label %print_after136

print_list_cond162:                               ; preds = %print_list_value170, %print_list134
  %print_list_index165 = load i32, ptr %print_list_i161, align 4
  %print_list_keep_going166 = icmp ult i32 %print_list_index165, %list_len160
  br i1 %print_list_keep_going166, label %print_list_body163, label %print_list_after164

print_list_body163:                               ; preds = %print_list_cond162
  %print_list_index167 = load i32, ptr %print_list_i161, align 4
  %print_list_is_first168 = icmp eq i32 %print_list_index167, 0
  br i1 %print_list_is_first168, label %print_list_value170, label %print_list_comma169

print_list_after164:                              ; preds = %print_list_cond162
  %print_list_close180 = call i32 (ptr, ...) @printf(ptr @list_close.10)
  br label %print_after136

print_list_comma169:                              ; preds = %print_list_body163
  %print_list_comma_call171 = call i32 (ptr, ...) @printf(ptr @list_comma.8)
  br label %print_list_value170

print_list_value170:                              ; preds = %print_list_comma169, %print_list_body163
  %list_load_id172 = fptoui double %pop_val129 to i32
  %list_value_ptr173 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id172, i32 %print_list_index167
  %list_tag_ptr174 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id172, i32 %print_list_index167
  %list_value175 = load double, ptr %list_value_ptr173, align 8
  %list_tag176 = load i32, ptr %list_tag_ptr174, align 4
  %print_inline_number_call177 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.9, double %list_value175)
  %print_list_current178 = load i32, ptr %print_list_i161, align 4
  %print_list_next179 = add i32 %print_list_current178, 1
  store i32 %print_list_next179, ptr %print_list_i161, align 4
  br label %print_list_cond162
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
