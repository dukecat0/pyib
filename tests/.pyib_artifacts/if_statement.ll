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
@dict_open = private unnamed_addr constant [2 x i8] c"{\00", align 1
@dict_comma = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.1 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_colon = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.2 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_close = private unnamed_addr constant [3 x i8] c"}\0A\00", align 1
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@true_text.3 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.4 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@str_const_0.5 = private unnamed_addr constant [7 x i8] c"HELLO\0A\00", align 1
@str_const_1.6 = private unnamed_addr constant [7 x i8] c"WORLD\0A\00", align 1
@str_const_2.7 = private unnamed_addr constant [18 x i8] c"a is less than b\0A\00", align 1
@str_const_3.8 = private unnamed_addr constant [21 x i8] c"c is not equal to d\0A\00", align 1
@list_open.9 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.10 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.11 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.12 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@dict_open.13 = private unnamed_addr constant [2 x i8] c"{\00", align 1
@dict_comma.14 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.15 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_colon.16 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.17 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_close.18 = private unnamed_addr constant [3 x i8] c"}\0A\00", align 1
@fmt_print.19 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  %sp93 = load i32, ptr %sp, align 4
  %push_slot94 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp93
  store double 0.000000e+00, ptr %push_slot94, align 8
  %push_tag_slot95 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp93
  store i32 4, ptr %push_tag_slot95, align 4
  %sp_inc96 = add i32 %sp93, 1
  store i32 %sp_inc96, ptr %sp, align 4
  %sp97 = load i32, ptr %sp, align 4
  %push_slot98 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp97
  store double 1.000000e+00, ptr %push_slot98, align 8
  %push_tag_slot99 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp97
  store i32 4, ptr %push_tag_slot99, align 4
  %sp_inc100 = add i32 %sp97, 1
  store i32 %sp_inc100, ptr %sp, align 4
  %sp101 = load i32, ptr %sp, align 4
  %sp_dec102 = sub i32 %sp101, 1
  store i32 %sp_dec102, ptr %sp, align 4
  %pop_slot103 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec102
  %pop_val104 = load double, ptr %pop_slot103, align 8
  %pop_tag_slot105 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec102
  %pop_tag106 = load i32, ptr %pop_tag_slot105, align 4
  %sp107 = load i32, ptr %sp, align 4
  %sp_dec108 = sub i32 %sp107, 1
  store i32 %sp_dec108, ptr %sp, align 4
  %pop_slot109 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec108
  %pop_val110 = load double, ptr %pop_slot109, align 8
  %pop_tag_slot111 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec108
  %pop_tag112 = load i32, ptr %pop_tag_slot111, align 4
  %cmp113 = fcmp one double %pop_val110, %pop_val104
  %cmp_f64114 = uitofp i1 %cmp113 to double
  %sp115 = load i32, ptr %sp, align 4
  %push_slot116 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp115
  store double %cmp_f64114, ptr %push_slot116, align 8
  %push_tag_slot117 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp115
  store i32 1, ptr %push_tag_slot117, align 4
  %sp_inc118 = add i32 %sp115, 1
  store i32 %sp_inc118, ptr %sp, align 4
  %sp119 = load i32, ptr %sp, align 4
  %sp_dec120 = sub i32 %sp119, 1
  store i32 %sp_dec120, ptr %sp, align 4
  %pop_slot121 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec120
  %pop_val122 = load double, ptr %pop_slot121, align 8
  %pop_tag_slot123 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec120
  %pop_tag124 = load i32, ptr %pop_tag_slot123, align 4
  %if_cmp125 = fcmp one double %pop_val122, 0.000000e+00
  br i1 %if_cmp125, label %b54, label %b72

b54:                                              ; preds = %b44
  %sp126 = load i32, ptr %sp, align 4
  %push_slot127 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp126
  store double 3.000000e+00, ptr %push_slot127, align 8
  %push_tag_slot128 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp126
  store i32 4, ptr %push_tag_slot128, align 4
  %sp_inc129 = add i32 %sp126, 1
  store i32 %sp_inc129, ptr %sp, align 4
  %sp130 = load i32, ptr %sp, align 4
  %sp_dec131 = sub i32 %sp130, 1
  store i32 %sp_dec131, ptr %sp, align 4
  %pop_slot132 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec131
  %pop_val133 = load double, ptr %pop_slot132, align 8
  %pop_tag_slot134 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec131
  %pop_tag135 = load i32, ptr %pop_tag_slot134, align 4
  %is_bool142 = icmp eq i32 %pop_tag135, 1
  br i1 %is_bool142, label %print_bool136, label %print_dispatch_non_bool143

b72:                                              ; preds = %b44
  %return_value255 = alloca double, align 8
  store double 0.000000e+00, ptr %return_value255, align 8
  %list_free_count256 = load i32, ptr %next_list_id, align 4
  %list_free_i257 = alloca i32, align 4
  store i32 0, ptr %list_free_i257, align 4
  br label %list_free_cond258

print_bool:                                       ; preds = %b28
  %bool_true = fcmp one double %pop_val72, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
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

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val72 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val72 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val72)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_string_3, %print_string_2, %print_string_1, %print_string_0, %print_false, %print_true
  %sp83 = load i32, ptr %sp, align 4
  %push_slot84 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp83
  store double 0.000000e+00, ptr %push_slot84, align 8
  %push_tag_slot85 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp83
  store i32 0, ptr %push_tag_slot85, align 4
  %sp_inc86 = add i32 %sp83, 1
  store i32 %sp_inc86, ptr %sp, align 4
  %sp87 = load i32, ptr %sp, align 4
  %sp_dec88 = sub i32 %sp87, 1
  store i32 %sp_dec88, ptr %sp, align 4
  %pop_slot89 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec88
  %pop_val90 = load double, ptr %pop_slot89, align 8
  %pop_tag_slot91 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec88
  %pop_tag92 = load i32, ptr %pop_tag_slot91, align 4
  br label %b44

print_dispatch_non_bool:                          ; preds = %b28
  %is_list = icmp eq i32 %pop_tag74, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag74, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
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
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %print_list_index78
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %print_list_index78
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
  %print_dict_index79 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index79, 0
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
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index79
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index79
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index79
  %print_dict_value80 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index79
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call81 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call82 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value80)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_bool136:                                    ; preds = %b54
  %bool_true149 = fcmp one double %pop_val133, 0.000000e+00
  br i1 %bool_true149, label %print_true150, label %print_false151

print_string137:                                  ; preds = %print_dispatch_non_dict147
  %string_id154 = fptoui double %pop_val133 to i32
  switch i32 %string_id154, label %print_string_default155 [
    i32 0, label %print_string_0156
    i32 1, label %print_string_1157
    i32 2, label %print_string_2158
    i32 3, label %print_string_3159
  ]

print_list138:                                    ; preds = %print_dispatch_non_bool143
  %print_list_open164 = call i32 (ptr, ...) @printf(ptr @list_open.9)
  %list_len_id165 = fptoui double %pop_val133 to i32
  %list_length_ptr166 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id165
  %list_len167 = load i32, ptr %list_length_ptr166, align 4
  %print_list_i168 = alloca i32, align 4
  store i32 0, ptr %print_list_i168, align 4
  br label %print_list_cond169

print_dict139:                                    ; preds = %print_dispatch_non_list145
  %print_dict_open192 = call i32 (ptr, ...) @printf(ptr @dict_open.13)
  %dict_len_id193 = fptoui double %pop_val133 to i32
  %dict_length_ptr194 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id193
  %dict_len195 = load i32, ptr %dict_length_ptr194, align 4
  %print_dict_id196 = fptoui double %pop_val133 to i32
  %print_dict_i197 = alloca i32, align 4
  store i32 0, ptr %print_dict_i197, align 4
  br label %print_dict_cond198

print_number140:                                  ; preds = %print_dispatch_non_dict147
  %print_number_call230 = call i32 (ptr, ...) @printf(ptr @fmt_print.19, double %pop_val133)
  br label %print_after141

print_after141:                                   ; preds = %print_number140, %print_dict_after200, %print_list_after171, %print_string_default155, %print_string_3159, %print_string_2158, %print_string_1157, %print_string_0156, %print_false151, %print_true150
  %sp231 = load i32, ptr %sp, align 4
  %push_slot232 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp231
  store double 0.000000e+00, ptr %push_slot232, align 8
  %push_tag_slot233 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp231
  store i32 0, ptr %push_tag_slot233, align 4
  %sp_inc234 = add i32 %sp231, 1
  store i32 %sp_inc234, ptr %sp, align 4
  %sp235 = load i32, ptr %sp, align 4
  %sp_dec236 = sub i32 %sp235, 1
  store i32 %sp_dec236, ptr %sp, align 4
  %pop_slot237 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec236
  %pop_val238 = load double, ptr %pop_slot237, align 8
  %pop_tag_slot239 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec236
  %pop_tag240 = load i32, ptr %pop_tag_slot239, align 4
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

print_dispatch_non_bool143:                       ; preds = %b54
  %is_list144 = icmp eq i32 %pop_tag135, 5
  br i1 %is_list144, label %print_list138, label %print_dispatch_non_list145

print_dispatch_non_list145:                       ; preds = %print_dispatch_non_bool143
  %is_dict146 = icmp eq i32 %pop_tag135, 6
  br i1 %is_dict146, label %print_dict139, label %print_dispatch_non_dict147

print_dispatch_non_dict147:                       ; preds = %print_dispatch_non_list145
  %is_string148 = icmp eq i32 %pop_tag135, 4
  br i1 %is_string148, label %print_string137, label %print_number140

print_true150:                                    ; preds = %print_bool136
  %print_true_call152 = call i32 (ptr, ...) @printf(ptr @true_text.3)
  br label %print_after141

print_false151:                                   ; preds = %print_bool136
  %print_false_call153 = call i32 (ptr, ...) @printf(ptr @false_text.4)
  br label %print_after141

print_string_default155:                          ; preds = %print_string137
  br label %print_after141

print_string_0156:                                ; preds = %print_string137
  %print_string_call160 = call i32 (ptr, ...) @printf(ptr @str_const_0.5)
  br label %print_after141

print_string_1157:                                ; preds = %print_string137
  %print_string_call161 = call i32 (ptr, ...) @printf(ptr @str_const_1.6)
  br label %print_after141

print_string_2158:                                ; preds = %print_string137
  %print_string_call162 = call i32 (ptr, ...) @printf(ptr @str_const_2.7)
  br label %print_after141

print_string_3159:                                ; preds = %print_string137
  %print_string_call163 = call i32 (ptr, ...) @printf(ptr @str_const_3.8)
  br label %print_after141

print_list_cond169:                               ; preds = %print_list_value177, %print_list138
  %print_list_index172 = load i32, ptr %print_list_i168, align 4
  %print_list_keep_going173 = icmp ult i32 %print_list_index172, %list_len167
  br i1 %print_list_keep_going173, label %print_list_body170, label %print_list_after171

print_list_body170:                               ; preds = %print_list_cond169
  %print_list_index174 = load i32, ptr %print_list_i168, align 4
  %print_list_is_first175 = icmp eq i32 %print_list_index174, 0
  br i1 %print_list_is_first175, label %print_list_value177, label %print_list_comma176

print_list_after171:                              ; preds = %print_list_cond169
  %print_list_close191 = call i32 (ptr, ...) @printf(ptr @list_close.12)
  br label %print_after141

print_list_comma176:                              ; preds = %print_list_body170
  %print_list_comma_call178 = call i32 (ptr, ...) @printf(ptr @list_comma.10)
  br label %print_list_value177

print_list_value177:                              ; preds = %print_list_comma176, %print_list_body170
  %list_load_id179 = fptoui double %pop_val133 to i32
  %list_value_base_slot180 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id179
  %list_value_base181 = load ptr, ptr %list_value_base_slot180, align 8
  %list_value_ptr182 = getelementptr inbounds double, ptr %list_value_base181, i32 %print_list_index174
  %list_tag_base_slot183 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id179
  %list_tag_base184 = load ptr, ptr %list_tag_base_slot183, align 8
  %list_tag_ptr185 = getelementptr inbounds i32, ptr %list_tag_base184, i32 %print_list_index174
  %list_value186 = load double, ptr %list_value_ptr182, align 8
  %list_tag187 = load i32, ptr %list_tag_ptr185, align 4
  %print_inline_number_call188 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.11, double %list_value186)
  %print_list_current189 = load i32, ptr %print_list_i168, align 4
  %print_list_next190 = add i32 %print_list_current189, 1
  store i32 %print_list_next190, ptr %print_list_i168, align 4
  br label %print_list_cond169

print_dict_cond198:                               ; preds = %print_dict_value206, %print_dict139
  %print_dict_index201 = load i32, ptr %print_dict_i197, align 4
  %print_dict_keep_going202 = icmp ult i32 %print_dict_index201, %dict_len195
  br i1 %print_dict_keep_going202, label %print_dict_body199, label %print_dict_after200

print_dict_body199:                               ; preds = %print_dict_cond198
  %print_dict_index203 = load i32, ptr %print_dict_i197, align 4
  %print_dict_is_first204 = icmp eq i32 %print_dict_index203, 0
  br i1 %print_dict_is_first204, label %print_dict_value206, label %print_dict_comma205

print_dict_after200:                              ; preds = %print_dict_cond198
  %print_dict_close229 = call i32 (ptr, ...) @printf(ptr @dict_close.18)
  br label %print_after141

print_dict_comma205:                              ; preds = %print_dict_body199
  %print_dict_comma_call207 = call i32 (ptr, ...) @printf(ptr @dict_comma.14)
  br label %print_dict_value206

print_dict_value206:                              ; preds = %print_dict_comma205, %print_dict_body199
  %dict_key_values_slot208 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id196
  %dict_key_values_base209 = load ptr, ptr %dict_key_values_slot208, align 8
  %dict_key_value_ptr210 = getelementptr inbounds double, ptr %dict_key_values_base209, i32 %print_dict_index203
  %print_dict_key211 = load double, ptr %dict_key_value_ptr210, align 8
  %dict_key_tags_slot212 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id196
  %dict_key_tags_base213 = load ptr, ptr %dict_key_tags_slot212, align 8
  %dict_key_tag_ptr214 = getelementptr inbounds i32, ptr %dict_key_tags_base213, i32 %print_dict_index203
  %print_dict_key_tag215 = load i32, ptr %dict_key_tag_ptr214, align 4
  %dict_values_slot216 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id196
  %dict_values_base217 = load ptr, ptr %dict_values_slot216, align 8
  %dict_value_ptr218 = getelementptr inbounds double, ptr %dict_values_base217, i32 %print_dict_index203
  %print_dict_value219 = load double, ptr %dict_value_ptr218, align 8
  %dict_value_tags_slot220 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id196
  %dict_value_tags_base221 = load ptr, ptr %dict_value_tags_slot220, align 8
  %dict_value_tag_ptr222 = getelementptr inbounds i32, ptr %dict_value_tags_base221, i32 %print_dict_index203
  %print_dict_value_tag223 = load i32, ptr %dict_value_tag_ptr222, align 4
  %print_inline_number_call224 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.15, double %print_dict_key211)
  %print_dict_colon225 = call i32 (ptr, ...) @printf(ptr @dict_colon.16)
  %print_inline_number_call226 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.17, double %print_dict_value219)
  %print_dict_current227 = load i32, ptr %print_dict_i197, align 4
  %print_dict_next228 = add i32 %print_dict_current227, 1
  store i32 %print_dict_next228, ptr %print_dict_i197, align 4
  br label %print_dict_cond198

list_free_cond:                                   ; preds = %list_free_body, %print_after141
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index241 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot242 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index241
  %list_value_base243 = load ptr, ptr %list_value_base_slot242, align 8
  %list_tag_base_slot244 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index241
  %list_tag_base245 = load ptr, ptr %list_tag_base_slot244, align 8
  call void @free(ptr %list_value_base243)
  call void @free(ptr %list_tag_base245)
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
  %dict_free_index246 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot247 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index246
  %dict_key_values_base248 = load ptr, ptr %dict_key_values_slot247, align 8
  %dict_key_tags_slot249 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index246
  %dict_key_tags_base250 = load ptr, ptr %dict_key_tags_slot249, align 8
  %dict_values_slot251 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index246
  %dict_values_base252 = load ptr, ptr %dict_values_slot251, align 8
  %dict_value_tags_slot253 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index246
  %dict_value_tags_base254 = load ptr, ptr %dict_value_tags_slot253, align 8
  call void @free(ptr %dict_key_values_base248)
  call void @free(ptr %dict_key_tags_base250)
  call void @free(ptr %dict_values_base252)
  call void @free(ptr %dict_value_tags_base254)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load

list_free_cond258:                                ; preds = %list_free_body259, %b72
  %list_free_index261 = load i32, ptr %list_free_i257, align 4
  %list_free_keep_going262 = icmp ult i32 %list_free_index261, %list_free_count256
  br i1 %list_free_keep_going262, label %list_free_body259, label %list_free_after260

list_free_body259:                                ; preds = %list_free_cond258
  %list_free_index263 = load i32, ptr %list_free_i257, align 4
  %list_value_base_slot264 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index263
  %list_value_base265 = load ptr, ptr %list_value_base_slot264, align 8
  %list_tag_base_slot266 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index263
  %list_tag_base267 = load ptr, ptr %list_tag_base_slot266, align 8
  call void @free(ptr %list_value_base265)
  call void @free(ptr %list_tag_base267)
  %list_free_current268 = load i32, ptr %list_free_i257, align 4
  %list_free_next269 = add i32 %list_free_current268, 1
  store i32 %list_free_next269, ptr %list_free_i257, align 4
  br label %list_free_cond258

list_free_after260:                               ; preds = %list_free_cond258
  %dict_free_count270 = load i32, ptr %next_dict_id, align 4
  %dict_free_i271 = alloca i32, align 4
  store i32 0, ptr %dict_free_i271, align 4
  br label %dict_free_cond272

dict_free_cond272:                                ; preds = %dict_free_body273, %list_free_after260
  %dict_free_index275 = load i32, ptr %dict_free_i271, align 4
  %dict_free_keep_going276 = icmp ult i32 %dict_free_index275, %dict_free_count270
  br i1 %dict_free_keep_going276, label %dict_free_body273, label %dict_free_after274

dict_free_body273:                                ; preds = %dict_free_cond272
  %dict_free_index277 = load i32, ptr %dict_free_i271, align 4
  %dict_key_values_slot278 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index277
  %dict_key_values_base279 = load ptr, ptr %dict_key_values_slot278, align 8
  %dict_key_tags_slot280 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index277
  %dict_key_tags_base281 = load ptr, ptr %dict_key_tags_slot280, align 8
  %dict_values_slot282 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index277
  %dict_values_base283 = load ptr, ptr %dict_values_slot282, align 8
  %dict_value_tags_slot284 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index277
  %dict_value_tags_base285 = load ptr, ptr %dict_value_tags_slot284, align 8
  call void @free(ptr %dict_key_values_base279)
  call void @free(ptr %dict_key_tags_base281)
  call void @free(ptr %dict_values_base283)
  call void @free(ptr %dict_value_tags_base285)
  %dict_free_current286 = load i32, ptr %dict_free_i271, align 4
  %dict_free_next287 = add i32 %dict_free_current286, 1
  store i32 %dict_free_next287, ptr %dict_free_i271, align 4
  br label %dict_free_cond272

dict_free_after274:                               ; preds = %dict_free_cond272
  %return_value_load288 = load double, ptr %return_value255, align 8
  ret double %return_value_load288
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
