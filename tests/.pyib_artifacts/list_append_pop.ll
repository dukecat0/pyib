; ModuleID = 'pyib'
source_filename = "pyib"

@true_text = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@true_text.1 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.2 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.3 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.4 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.5 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.6 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print.7 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@true_text.8 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.9 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.10 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.11 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.12 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.13 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print.14 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@true_text.15 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.16 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.17 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.18 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.19 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.20 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print.21 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  %items_ptr = alloca double, align 8
  %items_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %items_ptr, align 8
  store i32 0, ptr %items_tag_ptr, align 4
  %last_ptr = alloca double, align 8
  %last_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %last_ptr, align 8
  store i32 0, ptr %last_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %list_id = load i32, ptr %next_list_id, align 4
  %next_list_id1 = add i32 %list_id, 1
  store i32 %next_list_id1, ptr %next_list_id, align 4
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id
  store i32 0, ptr %list_length_ptr, align 4
  %list_id_f64 = uitofp i32 %list_id to double
  %sp2 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp2
  store double %list_id_f64, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp2
  store i32 5, ptr %push_tag_slot, align 4
  %sp_inc = add i32 %sp2, 1
  store i32 %sp_inc, ptr %sp, align 4
  %sp3 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp3, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  store double %pop_val, ptr %items_ptr, align 8
  store i32 %pop_tag, ptr %items_tag_ptr, align 4
  %load_var = load double, ptr %items_ptr, align 8
  %load_tag = load i32, ptr %items_tag_ptr, align 4
  %sp4 = load i32, ptr %sp, align 4
  %push_slot5 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp4
  store double %load_var, ptr %push_slot5, align 8
  %push_tag_slot6 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp4
  store i32 %load_tag, ptr %push_tag_slot6, align 4
  %sp_inc7 = add i32 %sp4, 1
  store i32 %sp_inc7, ptr %sp, align 4
  %sp8 = load i32, ptr %sp, align 4
  %sp_dec9 = sub i32 %sp8, 1
  store i32 %sp_dec9, ptr %sp, align 4
  %pop_slot10 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec9
  %pop_val11 = load double, ptr %pop_slot10, align 8
  %pop_tag_slot12 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec9
  %pop_tag13 = load i32, ptr %pop_tag_slot12, align 4
  %sp14 = load i32, ptr %sp, align 4
  %push_slot15 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp14
  store double %pop_val11, ptr %push_slot15, align 8
  %push_tag_slot16 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp14
  store i32 %pop_tag13, ptr %push_tag_slot16, align 4
  %sp_inc17 = add i32 %sp14, 1
  store i32 %sp_inc17, ptr %sp, align 4
  %sp18 = load i32, ptr %sp, align 4
  %push_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp18
  store double 1.000000e+00, ptr %push_slot19, align 8
  %push_tag_slot20 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp18
  store i32 0, ptr %push_tag_slot20, align 4
  %sp_inc21 = add i32 %sp18, 1
  store i32 %sp_inc21, ptr %sp, align 4
  %sp22 = load i32, ptr %sp, align 4
  %sp_dec23 = sub i32 %sp22, 1
  store i32 %sp_dec23, ptr %sp, align 4
  %pop_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec23
  %pop_val25 = load double, ptr %pop_slot24, align 8
  %pop_tag_slot26 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec23
  %pop_tag27 = load i32, ptr %pop_tag_slot26, align 4
  %sp28 = load i32, ptr %sp, align 4
  %sp_dec29 = sub i32 %sp28, 1
  store i32 %sp_dec29, ptr %sp, align 4
  %pop_slot30 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec29
  %pop_val31 = load double, ptr %pop_slot30, align 8
  %pop_tag_slot32 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec29
  %pop_tag33 = load i32, ptr %pop_tag_slot32, align 4
  %append_list_id = fptoui double %pop_val31 to i32
  %list_length_ptr34 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id
  %list_len = load i32, ptr %list_length_ptr34, align 4
  %list_store_id = fptoui double %pop_val31 to i32
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id, i32 %list_len
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id, i32 %list_len
  store double %pop_val25, ptr %list_value_ptr, align 8
  store i32 %pop_tag27, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr34, align 4
  %sp35 = load i32, ptr %sp, align 4
  %push_slot36 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp35
  store double 0.000000e+00, ptr %push_slot36, align 8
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
  %load_var45 = load double, ptr %items_ptr, align 8
  %load_tag46 = load i32, ptr %items_tag_ptr, align 4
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
  %sp57 = load i32, ptr %sp, align 4
  %push_slot58 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp57
  store double %pop_val54, ptr %push_slot58, align 8
  %push_tag_slot59 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp57
  store i32 %pop_tag56, ptr %push_tag_slot59, align 4
  %sp_inc60 = add i32 %sp57, 1
  store i32 %sp_inc60, ptr %sp, align 4
  %sp61 = load i32, ptr %sp, align 4
  %push_slot62 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp61
  store double 2.000000e+00, ptr %push_slot62, align 8
  %push_tag_slot63 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp61
  store i32 0, ptr %push_tag_slot63, align 4
  %sp_inc64 = add i32 %sp61, 1
  store i32 %sp_inc64, ptr %sp, align 4
  %sp65 = load i32, ptr %sp, align 4
  %sp_dec66 = sub i32 %sp65, 1
  store i32 %sp_dec66, ptr %sp, align 4
  %pop_slot67 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec66
  %pop_val68 = load double, ptr %pop_slot67, align 8
  %pop_tag_slot69 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec66
  %pop_tag70 = load i32, ptr %pop_tag_slot69, align 4
  %sp71 = load i32, ptr %sp, align 4
  %sp_dec72 = sub i32 %sp71, 1
  store i32 %sp_dec72, ptr %sp, align 4
  %pop_slot73 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec72
  %pop_val74 = load double, ptr %pop_slot73, align 8
  %pop_tag_slot75 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec72
  %pop_tag76 = load i32, ptr %pop_tag_slot75, align 4
  %append_list_id77 = fptoui double %pop_val74 to i32
  %list_length_ptr78 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id77
  %list_len79 = load i32, ptr %list_length_ptr78, align 4
  %list_store_id80 = fptoui double %pop_val74 to i32
  %list_value_ptr81 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id80, i32 %list_len79
  %list_tag_ptr82 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id80, i32 %list_len79
  store double %pop_val68, ptr %list_value_ptr81, align 8
  store i32 %pop_tag70, ptr %list_tag_ptr82, align 4
  %list_len_inc83 = add i32 %list_len79, 1
  store i32 %list_len_inc83, ptr %list_length_ptr78, align 4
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
  %load_var94 = load double, ptr %items_ptr, align 8
  %load_tag95 = load i32, ptr %items_tag_ptr, align 4
  %sp96 = load i32, ptr %sp, align 4
  %push_slot97 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp96
  store double %load_var94, ptr %push_slot97, align 8
  %push_tag_slot98 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp96
  store i32 %load_tag95, ptr %push_tag_slot98, align 4
  %sp_inc99 = add i32 %sp96, 1
  store i32 %sp_inc99, ptr %sp, align 4
  %sp100 = load i32, ptr %sp, align 4
  %sp_dec101 = sub i32 %sp100, 1
  store i32 %sp_dec101, ptr %sp, align 4
  %pop_slot102 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec101
  %pop_val103 = load double, ptr %pop_slot102, align 8
  %pop_tag_slot104 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec101
  %pop_tag105 = load i32, ptr %pop_tag_slot104, align 4
  %sp106 = load i32, ptr %sp, align 4
  %push_slot107 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp106
  store double %pop_val103, ptr %push_slot107, align 8
  %push_tag_slot108 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp106
  store i32 %pop_tag105, ptr %push_tag_slot108, align 4
  %sp_inc109 = add i32 %sp106, 1
  store i32 %sp_inc109, ptr %sp, align 4
  %sp110 = load i32, ptr %sp, align 4
  %push_slot111 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp110
  store double 3.000000e+00, ptr %push_slot111, align 8
  %push_tag_slot112 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp110
  store i32 0, ptr %push_tag_slot112, align 4
  %sp_inc113 = add i32 %sp110, 1
  store i32 %sp_inc113, ptr %sp, align 4
  %sp114 = load i32, ptr %sp, align 4
  %sp_dec115 = sub i32 %sp114, 1
  store i32 %sp_dec115, ptr %sp, align 4
  %pop_slot116 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec115
  %pop_val117 = load double, ptr %pop_slot116, align 8
  %pop_tag_slot118 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec115
  %pop_tag119 = load i32, ptr %pop_tag_slot118, align 4
  %sp120 = load i32, ptr %sp, align 4
  %sp_dec121 = sub i32 %sp120, 1
  store i32 %sp_dec121, ptr %sp, align 4
  %pop_slot122 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec121
  %pop_val123 = load double, ptr %pop_slot122, align 8
  %pop_tag_slot124 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec121
  %pop_tag125 = load i32, ptr %pop_tag_slot124, align 4
  %append_list_id126 = fptoui double %pop_val123 to i32
  %list_length_ptr127 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id126
  %list_len128 = load i32, ptr %list_length_ptr127, align 4
  %list_store_id129 = fptoui double %pop_val123 to i32
  %list_value_ptr130 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id129, i32 %list_len128
  %list_tag_ptr131 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id129, i32 %list_len128
  store double %pop_val117, ptr %list_value_ptr130, align 8
  store i32 %pop_tag119, ptr %list_tag_ptr131, align 4
  %list_len_inc132 = add i32 %list_len128, 1
  store i32 %list_len_inc132, ptr %list_length_ptr127, align 4
  %sp133 = load i32, ptr %sp, align 4
  %push_slot134 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp133
  store double 0.000000e+00, ptr %push_slot134, align 8
  %push_tag_slot135 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp133
  store i32 0, ptr %push_tag_slot135, align 4
  %sp_inc136 = add i32 %sp133, 1
  store i32 %sp_inc136, ptr %sp, align 4
  %sp137 = load i32, ptr %sp, align 4
  %sp_dec138 = sub i32 %sp137, 1
  store i32 %sp_dec138, ptr %sp, align 4
  %pop_slot139 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec138
  %pop_val140 = load double, ptr %pop_slot139, align 8
  %pop_tag_slot141 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec138
  %pop_tag142 = load i32, ptr %pop_tag_slot141, align 4
  %load_var143 = load double, ptr %items_ptr, align 8
  %load_tag144 = load i32, ptr %items_tag_ptr, align 4
  %sp145 = load i32, ptr %sp, align 4
  %push_slot146 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp145
  store double %load_var143, ptr %push_slot146, align 8
  %push_tag_slot147 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp145
  store i32 %load_tag144, ptr %push_tag_slot147, align 4
  %sp_inc148 = add i32 %sp145, 1
  store i32 %sp_inc148, ptr %sp, align 4
  %sp149 = load i32, ptr %sp, align 4
  %sp_dec150 = sub i32 %sp149, 1
  store i32 %sp_dec150, ptr %sp, align 4
  %pop_slot151 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec150
  %pop_val152 = load double, ptr %pop_slot151, align 8
  %pop_tag_slot153 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec150
  %pop_tag154 = load i32, ptr %pop_tag_slot153, align 4
  %is_bool = icmp eq i32 %pop_tag154, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %b0
  %bool_true = fcmp one double %pop_val152, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val152 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val152 to i32
  %list_length_ptr155 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len156 = load i32, ptr %list_length_ptr155, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val152)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_false, %print_true
  %sp160 = load i32, ptr %sp, align 4
  %push_slot161 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp160
  store double 0.000000e+00, ptr %push_slot161, align 8
  %push_tag_slot162 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp160
  store i32 0, ptr %push_tag_slot162, align 4
  %sp_inc163 = add i32 %sp160, 1
  store i32 %sp_inc163, ptr %sp, align 4
  %sp164 = load i32, ptr %sp, align 4
  %sp_dec165 = sub i32 %sp164, 1
  store i32 %sp_dec165, ptr %sp, align 4
  %pop_slot166 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec165
  %pop_val167 = load double, ptr %pop_slot166, align 8
  %pop_tag_slot168 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec165
  %pop_tag169 = load i32, ptr %pop_tag_slot168, align 4
  %load_var170 = load double, ptr %items_ptr, align 8
  %load_tag171 = load i32, ptr %items_tag_ptr, align 4
  %sp172 = load i32, ptr %sp, align 4
  %push_slot173 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp172
  store double %load_var170, ptr %push_slot173, align 8
  %push_tag_slot174 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp172
  store i32 %load_tag171, ptr %push_tag_slot174, align 4
  %sp_inc175 = add i32 %sp172, 1
  store i32 %sp_inc175, ptr %sp, align 4
  %sp176 = load i32, ptr %sp, align 4
  %sp_dec177 = sub i32 %sp176, 1
  store i32 %sp_dec177, ptr %sp, align 4
  %pop_slot178 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec177
  %pop_val179 = load double, ptr %pop_slot178, align 8
  %pop_tag_slot180 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec177
  %pop_tag181 = load i32, ptr %pop_tag_slot180, align 4
  %sp182 = load i32, ptr %sp, align 4
  %push_slot183 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp182
  store double %pop_val179, ptr %push_slot183, align 8
  %push_tag_slot184 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp182
  store i32 %pop_tag181, ptr %push_tag_slot184, align 4
  %sp_inc185 = add i32 %sp182, 1
  store i32 %sp_inc185, ptr %sp, align 4
  %sp186 = load i32, ptr %sp, align 4
  %sp_dec187 = sub i32 %sp186, 1
  store i32 %sp_dec187, ptr %sp, align 4
  %pop_slot188 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec187
  %pop_val189 = load double, ptr %pop_slot188, align 8
  %pop_tag_slot190 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec187
  %pop_tag191 = load i32, ptr %pop_tag_slot190, align 4
  %pop_list_id = fptoui double %pop_val189 to i32
  %list_length_ptr192 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %pop_list_id
  %list_len193 = load i32, ptr %list_length_ptr192, align 4
  %pop_index = sub i32 %list_len193, 1
  %list_load_id194 = fptoui double %pop_val189 to i32
  %list_value_ptr195 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id194, i32 %pop_index
  %list_tag_ptr196 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id194, i32 %pop_index
  %list_value197 = load double, ptr %list_value_ptr195, align 8
  %list_tag198 = load i32, ptr %list_tag_ptr196, align 4
  store i32 %pop_index, ptr %list_length_ptr192, align 4
  %sp199 = load i32, ptr %sp, align 4
  %push_slot200 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp199
  store double %list_value197, ptr %push_slot200, align 8
  %push_tag_slot201 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp199
  store i32 %list_tag198, ptr %push_tag_slot201, align 4
  %sp_inc202 = add i32 %sp199, 1
  store i32 %sp_inc202, ptr %sp, align 4
  %sp203 = load i32, ptr %sp, align 4
  %sp_dec204 = sub i32 %sp203, 1
  store i32 %sp_dec204, ptr %sp, align 4
  %pop_slot205 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec204
  %pop_val206 = load double, ptr %pop_slot205, align 8
  %pop_tag_slot207 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec204
  %pop_tag208 = load i32, ptr %pop_tag_slot207, align 4
  store double %pop_val206, ptr %last_ptr, align 8
  store i32 %pop_tag208, ptr %last_tag_ptr, align 4
  %load_var209 = load double, ptr %last_ptr, align 8
  %load_tag210 = load i32, ptr %last_tag_ptr, align 4
  %sp211 = load i32, ptr %sp, align 4
  %push_slot212 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp211
  store double %load_var209, ptr %push_slot212, align 8
  %push_tag_slot213 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp211
  store i32 %load_tag210, ptr %push_tag_slot213, align 4
  %sp_inc214 = add i32 %sp211, 1
  store i32 %sp_inc214, ptr %sp, align 4
  %sp215 = load i32, ptr %sp, align 4
  %sp_dec216 = sub i32 %sp215, 1
  store i32 %sp_dec216, ptr %sp, align 4
  %pop_slot217 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec216
  %pop_val218 = load double, ptr %pop_slot217, align 8
  %pop_tag_slot219 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec216
  %pop_tag220 = load i32, ptr %pop_tag_slot219, align 4
  %is_bool226 = icmp eq i32 %pop_tag220, 1
  br i1 %is_bool226, label %print_bool221, label %print_dispatch_non_bool227

print_dispatch_non_bool:                          ; preds = %b0
  %is_list = icmp eq i32 %pop_tag154, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag154, 4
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
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len156
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index157 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index157, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val152 to i32
  %list_value_ptr158 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %print_list_index157
  %list_tag_ptr159 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %print_list_index157
  %list_value = load double, ptr %list_value_ptr158, align 8
  %list_tag = load i32, ptr %list_tag_ptr159, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_bool221:                                    ; preds = %print_after
  %bool_true231 = fcmp one double %pop_val218, 0.000000e+00
  br i1 %bool_true231, label %print_true232, label %print_false233

print_string222:                                  ; preds = %print_dispatch_non_list229
  %string_id236 = fptoui double %pop_val218 to i32
  switch i32 %string_id236, label %print_string_default237 [
  ]

print_list223:                                    ; preds = %print_dispatch_non_bool227
  %print_list_open238 = call i32 (ptr, ...) @printf(ptr @list_open.3)
  %list_len_id239 = fptoui double %pop_val218 to i32
  %list_length_ptr240 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id239
  %list_len241 = load i32, ptr %list_length_ptr240, align 4
  %print_list_i242 = alloca i32, align 4
  store i32 0, ptr %print_list_i242, align 4
  br label %print_list_cond243

print_number224:                                  ; preds = %print_dispatch_non_list229
  %print_number_call262 = call i32 (ptr, ...) @printf(ptr @fmt_print.7, double %pop_val218)
  br label %print_after225

print_after225:                                   ; preds = %print_number224, %print_list_after245, %print_string_default237, %print_false233, %print_true232
  %sp263 = load i32, ptr %sp, align 4
  %push_slot264 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp263
  store double 0.000000e+00, ptr %push_slot264, align 8
  %push_tag_slot265 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp263
  store i32 0, ptr %push_tag_slot265, align 4
  %sp_inc266 = add i32 %sp263, 1
  store i32 %sp_inc266, ptr %sp, align 4
  %sp267 = load i32, ptr %sp, align 4
  %sp_dec268 = sub i32 %sp267, 1
  store i32 %sp_dec268, ptr %sp, align 4
  %pop_slot269 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec268
  %pop_val270 = load double, ptr %pop_slot269, align 8
  %pop_tag_slot271 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec268
  %pop_tag272 = load i32, ptr %pop_tag_slot271, align 4
  %load_var273 = load double, ptr %items_ptr, align 8
  %load_tag274 = load i32, ptr %items_tag_ptr, align 4
  %sp275 = load i32, ptr %sp, align 4
  %push_slot276 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp275
  store double %load_var273, ptr %push_slot276, align 8
  %push_tag_slot277 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp275
  store i32 %load_tag274, ptr %push_tag_slot277, align 4
  %sp_inc278 = add i32 %sp275, 1
  store i32 %sp_inc278, ptr %sp, align 4
  %sp279 = load i32, ptr %sp, align 4
  %sp_dec280 = sub i32 %sp279, 1
  store i32 %sp_dec280, ptr %sp, align 4
  %pop_slot281 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec280
  %pop_val282 = load double, ptr %pop_slot281, align 8
  %pop_tag_slot283 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec280
  %pop_tag284 = load i32, ptr %pop_tag_slot283, align 4
  %is_bool290 = icmp eq i32 %pop_tag284, 1
  br i1 %is_bool290, label %print_bool285, label %print_dispatch_non_bool291

print_dispatch_non_bool227:                       ; preds = %print_after
  %is_list228 = icmp eq i32 %pop_tag220, 5
  br i1 %is_list228, label %print_list223, label %print_dispatch_non_list229

print_dispatch_non_list229:                       ; preds = %print_dispatch_non_bool227
  %is_string230 = icmp eq i32 %pop_tag220, 4
  br i1 %is_string230, label %print_string222, label %print_number224

print_true232:                                    ; preds = %print_bool221
  %print_true_call234 = call i32 (ptr, ...) @printf(ptr @true_text.1)
  br label %print_after225

print_false233:                                   ; preds = %print_bool221
  %print_false_call235 = call i32 (ptr, ...) @printf(ptr @false_text.2)
  br label %print_after225

print_string_default237:                          ; preds = %print_string222
  br label %print_after225

print_list_cond243:                               ; preds = %print_list_value251, %print_list223
  %print_list_index246 = load i32, ptr %print_list_i242, align 4
  %print_list_keep_going247 = icmp ult i32 %print_list_index246, %list_len241
  br i1 %print_list_keep_going247, label %print_list_body244, label %print_list_after245

print_list_body244:                               ; preds = %print_list_cond243
  %print_list_index248 = load i32, ptr %print_list_i242, align 4
  %print_list_is_first249 = icmp eq i32 %print_list_index248, 0
  br i1 %print_list_is_first249, label %print_list_value251, label %print_list_comma250

print_list_after245:                              ; preds = %print_list_cond243
  %print_list_close261 = call i32 (ptr, ...) @printf(ptr @list_close.6)
  br label %print_after225

print_list_comma250:                              ; preds = %print_list_body244
  %print_list_comma_call252 = call i32 (ptr, ...) @printf(ptr @list_comma.4)
  br label %print_list_value251

print_list_value251:                              ; preds = %print_list_comma250, %print_list_body244
  %list_load_id253 = fptoui double %pop_val218 to i32
  %list_value_ptr254 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id253, i32 %print_list_index248
  %list_tag_ptr255 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id253, i32 %print_list_index248
  %list_value256 = load double, ptr %list_value_ptr254, align 8
  %list_tag257 = load i32, ptr %list_tag_ptr255, align 4
  %print_inline_number_call258 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.5, double %list_value256)
  %print_list_current259 = load i32, ptr %print_list_i242, align 4
  %print_list_next260 = add i32 %print_list_current259, 1
  store i32 %print_list_next260, ptr %print_list_i242, align 4
  br label %print_list_cond243

print_bool285:                                    ; preds = %print_after225
  %bool_true295 = fcmp one double %pop_val282, 0.000000e+00
  br i1 %bool_true295, label %print_true296, label %print_false297

print_string286:                                  ; preds = %print_dispatch_non_list293
  %string_id300 = fptoui double %pop_val282 to i32
  switch i32 %string_id300, label %print_string_default301 [
  ]

print_list287:                                    ; preds = %print_dispatch_non_bool291
  %print_list_open302 = call i32 (ptr, ...) @printf(ptr @list_open.10)
  %list_len_id303 = fptoui double %pop_val282 to i32
  %list_length_ptr304 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id303
  %list_len305 = load i32, ptr %list_length_ptr304, align 4
  %print_list_i306 = alloca i32, align 4
  store i32 0, ptr %print_list_i306, align 4
  br label %print_list_cond307

print_number288:                                  ; preds = %print_dispatch_non_list293
  %print_number_call326 = call i32 (ptr, ...) @printf(ptr @fmt_print.14, double %pop_val282)
  br label %print_after289

print_after289:                                   ; preds = %print_number288, %print_list_after309, %print_string_default301, %print_false297, %print_true296
  %sp327 = load i32, ptr %sp, align 4
  %push_slot328 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp327
  store double 0.000000e+00, ptr %push_slot328, align 8
  %push_tag_slot329 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp327
  store i32 0, ptr %push_tag_slot329, align 4
  %sp_inc330 = add i32 %sp327, 1
  store i32 %sp_inc330, ptr %sp, align 4
  %sp331 = load i32, ptr %sp, align 4
  %sp_dec332 = sub i32 %sp331, 1
  store i32 %sp_dec332, ptr %sp, align 4
  %pop_slot333 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec332
  %pop_val334 = load double, ptr %pop_slot333, align 8
  %pop_tag_slot335 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec332
  %pop_tag336 = load i32, ptr %pop_tag_slot335, align 4
  %load_var337 = load double, ptr %items_ptr, align 8
  %load_tag338 = load i32, ptr %items_tag_ptr, align 4
  %sp339 = load i32, ptr %sp, align 4
  %push_slot340 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp339
  store double %load_var337, ptr %push_slot340, align 8
  %push_tag_slot341 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp339
  store i32 %load_tag338, ptr %push_tag_slot341, align 4
  %sp_inc342 = add i32 %sp339, 1
  store i32 %sp_inc342, ptr %sp, align 4
  %sp343 = load i32, ptr %sp, align 4
  %sp_dec344 = sub i32 %sp343, 1
  store i32 %sp_dec344, ptr %sp, align 4
  %pop_slot345 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec344
  %pop_val346 = load double, ptr %pop_slot345, align 8
  %pop_tag_slot347 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec344
  %pop_tag348 = load i32, ptr %pop_tag_slot347, align 4
  %sp349 = load i32, ptr %sp, align 4
  %push_slot350 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp349
  store double %pop_val346, ptr %push_slot350, align 8
  %push_tag_slot351 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp349
  store i32 %pop_tag348, ptr %push_tag_slot351, align 4
  %sp_inc352 = add i32 %sp349, 1
  store i32 %sp_inc352, ptr %sp, align 4
  %sp353 = load i32, ptr %sp, align 4
  %push_slot354 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp353
  store double 7.000000e+00, ptr %push_slot354, align 8
  %push_tag_slot355 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp353
  store i32 0, ptr %push_tag_slot355, align 4
  %sp_inc356 = add i32 %sp353, 1
  store i32 %sp_inc356, ptr %sp, align 4
  %sp357 = load i32, ptr %sp, align 4
  %sp_dec358 = sub i32 %sp357, 1
  store i32 %sp_dec358, ptr %sp, align 4
  %pop_slot359 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec358
  %pop_val360 = load double, ptr %pop_slot359, align 8
  %pop_tag_slot361 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec358
  %pop_tag362 = load i32, ptr %pop_tag_slot361, align 4
  %sp363 = load i32, ptr %sp, align 4
  %sp_dec364 = sub i32 %sp363, 1
  store i32 %sp_dec364, ptr %sp, align 4
  %pop_slot365 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec364
  %pop_val366 = load double, ptr %pop_slot365, align 8
  %pop_tag_slot367 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec364
  %pop_tag368 = load i32, ptr %pop_tag_slot367, align 4
  %append_list_id369 = fptoui double %pop_val366 to i32
  %list_length_ptr370 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id369
  %list_len371 = load i32, ptr %list_length_ptr370, align 4
  %list_store_id372 = fptoui double %pop_val366 to i32
  %list_value_ptr373 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id372, i32 %list_len371
  %list_tag_ptr374 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id372, i32 %list_len371
  store double %pop_val360, ptr %list_value_ptr373, align 8
  store i32 %pop_tag362, ptr %list_tag_ptr374, align 4
  %list_len_inc375 = add i32 %list_len371, 1
  store i32 %list_len_inc375, ptr %list_length_ptr370, align 4
  %sp376 = load i32, ptr %sp, align 4
  %push_slot377 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp376
  store double 0.000000e+00, ptr %push_slot377, align 8
  %push_tag_slot378 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp376
  store i32 0, ptr %push_tag_slot378, align 4
  %sp_inc379 = add i32 %sp376, 1
  store i32 %sp_inc379, ptr %sp, align 4
  %sp380 = load i32, ptr %sp, align 4
  %sp_dec381 = sub i32 %sp380, 1
  store i32 %sp_dec381, ptr %sp, align 4
  %pop_slot382 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec381
  %pop_val383 = load double, ptr %pop_slot382, align 8
  %pop_tag_slot384 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec381
  %pop_tag385 = load i32, ptr %pop_tag_slot384, align 4
  %load_var386 = load double, ptr %items_ptr, align 8
  %load_tag387 = load i32, ptr %items_tag_ptr, align 4
  %sp388 = load i32, ptr %sp, align 4
  %push_slot389 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp388
  store double %load_var386, ptr %push_slot389, align 8
  %push_tag_slot390 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp388
  store i32 %load_tag387, ptr %push_tag_slot390, align 4
  %sp_inc391 = add i32 %sp388, 1
  store i32 %sp_inc391, ptr %sp, align 4
  %sp392 = load i32, ptr %sp, align 4
  %sp_dec393 = sub i32 %sp392, 1
  store i32 %sp_dec393, ptr %sp, align 4
  %pop_slot394 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec393
  %pop_val395 = load double, ptr %pop_slot394, align 8
  %pop_tag_slot396 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec393
  %pop_tag397 = load i32, ptr %pop_tag_slot396, align 4
  %sp398 = load i32, ptr %sp, align 4
  %push_slot399 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp398
  store double %pop_val395, ptr %push_slot399, align 8
  %push_tag_slot400 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp398
  store i32 %pop_tag397, ptr %push_tag_slot400, align 4
  %sp_inc401 = add i32 %sp398, 1
  store i32 %sp_inc401, ptr %sp, align 4
  %sp402 = load i32, ptr %sp, align 4
  %push_slot403 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp402
  store double 8.000000e+00, ptr %push_slot403, align 8
  %push_tag_slot404 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp402
  store i32 0, ptr %push_tag_slot404, align 4
  %sp_inc405 = add i32 %sp402, 1
  store i32 %sp_inc405, ptr %sp, align 4
  %sp406 = load i32, ptr %sp, align 4
  %sp_dec407 = sub i32 %sp406, 1
  store i32 %sp_dec407, ptr %sp, align 4
  %pop_slot408 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec407
  %pop_val409 = load double, ptr %pop_slot408, align 8
  %pop_tag_slot410 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec407
  %pop_tag411 = load i32, ptr %pop_tag_slot410, align 4
  %sp412 = load i32, ptr %sp, align 4
  %sp_dec413 = sub i32 %sp412, 1
  store i32 %sp_dec413, ptr %sp, align 4
  %pop_slot414 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec413
  %pop_val415 = load double, ptr %pop_slot414, align 8
  %pop_tag_slot416 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec413
  %pop_tag417 = load i32, ptr %pop_tag_slot416, align 4
  %append_list_id418 = fptoui double %pop_val415 to i32
  %list_length_ptr419 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id418
  %list_len420 = load i32, ptr %list_length_ptr419, align 4
  %list_store_id421 = fptoui double %pop_val415 to i32
  %list_value_ptr422 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id421, i32 %list_len420
  %list_tag_ptr423 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id421, i32 %list_len420
  store double %pop_val409, ptr %list_value_ptr422, align 8
  store i32 %pop_tag411, ptr %list_tag_ptr423, align 4
  %list_len_inc424 = add i32 %list_len420, 1
  store i32 %list_len_inc424, ptr %list_length_ptr419, align 4
  %sp425 = load i32, ptr %sp, align 4
  %push_slot426 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp425
  store double 0.000000e+00, ptr %push_slot426, align 8
  %push_tag_slot427 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp425
  store i32 0, ptr %push_tag_slot427, align 4
  %sp_inc428 = add i32 %sp425, 1
  store i32 %sp_inc428, ptr %sp, align 4
  %sp429 = load i32, ptr %sp, align 4
  %sp_dec430 = sub i32 %sp429, 1
  store i32 %sp_dec430, ptr %sp, align 4
  %pop_slot431 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec430
  %pop_val432 = load double, ptr %pop_slot431, align 8
  %pop_tag_slot433 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec430
  %pop_tag434 = load i32, ptr %pop_tag_slot433, align 4
  %load_var435 = load double, ptr %items_ptr, align 8
  %load_tag436 = load i32, ptr %items_tag_ptr, align 4
  %sp437 = load i32, ptr %sp, align 4
  %push_slot438 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp437
  store double %load_var435, ptr %push_slot438, align 8
  %push_tag_slot439 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp437
  store i32 %load_tag436, ptr %push_tag_slot439, align 4
  %sp_inc440 = add i32 %sp437, 1
  store i32 %sp_inc440, ptr %sp, align 4
  %sp441 = load i32, ptr %sp, align 4
  %sp_dec442 = sub i32 %sp441, 1
  store i32 %sp_dec442, ptr %sp, align 4
  %pop_slot443 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec442
  %pop_val444 = load double, ptr %pop_slot443, align 8
  %pop_tag_slot445 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec442
  %pop_tag446 = load i32, ptr %pop_tag_slot445, align 4
  %is_bool452 = icmp eq i32 %pop_tag446, 1
  br i1 %is_bool452, label %print_bool447, label %print_dispatch_non_bool453

print_dispatch_non_bool291:                       ; preds = %print_after225
  %is_list292 = icmp eq i32 %pop_tag284, 5
  br i1 %is_list292, label %print_list287, label %print_dispatch_non_list293

print_dispatch_non_list293:                       ; preds = %print_dispatch_non_bool291
  %is_string294 = icmp eq i32 %pop_tag284, 4
  br i1 %is_string294, label %print_string286, label %print_number288

print_true296:                                    ; preds = %print_bool285
  %print_true_call298 = call i32 (ptr, ...) @printf(ptr @true_text.8)
  br label %print_after289

print_false297:                                   ; preds = %print_bool285
  %print_false_call299 = call i32 (ptr, ...) @printf(ptr @false_text.9)
  br label %print_after289

print_string_default301:                          ; preds = %print_string286
  br label %print_after289

print_list_cond307:                               ; preds = %print_list_value315, %print_list287
  %print_list_index310 = load i32, ptr %print_list_i306, align 4
  %print_list_keep_going311 = icmp ult i32 %print_list_index310, %list_len305
  br i1 %print_list_keep_going311, label %print_list_body308, label %print_list_after309

print_list_body308:                               ; preds = %print_list_cond307
  %print_list_index312 = load i32, ptr %print_list_i306, align 4
  %print_list_is_first313 = icmp eq i32 %print_list_index312, 0
  br i1 %print_list_is_first313, label %print_list_value315, label %print_list_comma314

print_list_after309:                              ; preds = %print_list_cond307
  %print_list_close325 = call i32 (ptr, ...) @printf(ptr @list_close.13)
  br label %print_after289

print_list_comma314:                              ; preds = %print_list_body308
  %print_list_comma_call316 = call i32 (ptr, ...) @printf(ptr @list_comma.11)
  br label %print_list_value315

print_list_value315:                              ; preds = %print_list_comma314, %print_list_body308
  %list_load_id317 = fptoui double %pop_val282 to i32
  %list_value_ptr318 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id317, i32 %print_list_index312
  %list_tag_ptr319 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id317, i32 %print_list_index312
  %list_value320 = load double, ptr %list_value_ptr318, align 8
  %list_tag321 = load i32, ptr %list_tag_ptr319, align 4
  %print_inline_number_call322 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.12, double %list_value320)
  %print_list_current323 = load i32, ptr %print_list_i306, align 4
  %print_list_next324 = add i32 %print_list_current323, 1
  store i32 %print_list_next324, ptr %print_list_i306, align 4
  br label %print_list_cond307

print_bool447:                                    ; preds = %print_after289
  %bool_true457 = fcmp one double %pop_val444, 0.000000e+00
  br i1 %bool_true457, label %print_true458, label %print_false459

print_string448:                                  ; preds = %print_dispatch_non_list455
  %string_id462 = fptoui double %pop_val444 to i32
  switch i32 %string_id462, label %print_string_default463 [
  ]

print_list449:                                    ; preds = %print_dispatch_non_bool453
  %print_list_open464 = call i32 (ptr, ...) @printf(ptr @list_open.17)
  %list_len_id465 = fptoui double %pop_val444 to i32
  %list_length_ptr466 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id465
  %list_len467 = load i32, ptr %list_length_ptr466, align 4
  %print_list_i468 = alloca i32, align 4
  store i32 0, ptr %print_list_i468, align 4
  br label %print_list_cond469

print_number450:                                  ; preds = %print_dispatch_non_list455
  %print_number_call488 = call i32 (ptr, ...) @printf(ptr @fmt_print.21, double %pop_val444)
  br label %print_after451

print_after451:                                   ; preds = %print_number450, %print_list_after471, %print_string_default463, %print_false459, %print_true458
  %sp489 = load i32, ptr %sp, align 4
  %push_slot490 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp489
  store double 0.000000e+00, ptr %push_slot490, align 8
  %push_tag_slot491 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp489
  store i32 0, ptr %push_tag_slot491, align 4
  %sp_inc492 = add i32 %sp489, 1
  store i32 %sp_inc492, ptr %sp, align 4
  %sp493 = load i32, ptr %sp, align 4
  %sp_dec494 = sub i32 %sp493, 1
  store i32 %sp_dec494, ptr %sp, align 4
  %pop_slot495 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec494
  %pop_val496 = load double, ptr %pop_slot495, align 8
  %pop_tag_slot497 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec494
  %pop_tag498 = load i32, ptr %pop_tag_slot497, align 4
  ret double 0.000000e+00

print_dispatch_non_bool453:                       ; preds = %print_after289
  %is_list454 = icmp eq i32 %pop_tag446, 5
  br i1 %is_list454, label %print_list449, label %print_dispatch_non_list455

print_dispatch_non_list455:                       ; preds = %print_dispatch_non_bool453
  %is_string456 = icmp eq i32 %pop_tag446, 4
  br i1 %is_string456, label %print_string448, label %print_number450

print_true458:                                    ; preds = %print_bool447
  %print_true_call460 = call i32 (ptr, ...) @printf(ptr @true_text.15)
  br label %print_after451

print_false459:                                   ; preds = %print_bool447
  %print_false_call461 = call i32 (ptr, ...) @printf(ptr @false_text.16)
  br label %print_after451

print_string_default463:                          ; preds = %print_string448
  br label %print_after451

print_list_cond469:                               ; preds = %print_list_value477, %print_list449
  %print_list_index472 = load i32, ptr %print_list_i468, align 4
  %print_list_keep_going473 = icmp ult i32 %print_list_index472, %list_len467
  br i1 %print_list_keep_going473, label %print_list_body470, label %print_list_after471

print_list_body470:                               ; preds = %print_list_cond469
  %print_list_index474 = load i32, ptr %print_list_i468, align 4
  %print_list_is_first475 = icmp eq i32 %print_list_index474, 0
  br i1 %print_list_is_first475, label %print_list_value477, label %print_list_comma476

print_list_after471:                              ; preds = %print_list_cond469
  %print_list_close487 = call i32 (ptr, ...) @printf(ptr @list_close.20)
  br label %print_after451

print_list_comma476:                              ; preds = %print_list_body470
  %print_list_comma_call478 = call i32 (ptr, ...) @printf(ptr @list_comma.18)
  br label %print_list_value477

print_list_value477:                              ; preds = %print_list_comma476, %print_list_body470
  %list_load_id479 = fptoui double %pop_val444 to i32
  %list_value_ptr480 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id479, i32 %print_list_index474
  %list_tag_ptr481 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id479, i32 %print_list_index474
  %list_value482 = load double, ptr %list_value_ptr480, align 8
  %list_tag483 = load i32, ptr %list_tag_ptr481, align 4
  %print_inline_number_call484 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.19, double %list_value482)
  %print_list_current485 = load i32, ptr %print_list_i468, align 4
  %print_list_next486 = add i32 %print_list_current485, 1
  store i32 %print_list_next486, ptr %print_list_i468, align 4
  br label %print_list_cond469
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
