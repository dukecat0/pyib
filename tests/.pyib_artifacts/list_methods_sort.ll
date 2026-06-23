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
@true_text.22 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.23 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.24 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.25 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.26 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.27 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print.28 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  %list_ptr = alloca double, align 8
  %list_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %list_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %reversed_ptr = alloca double, align 8
  %reversed_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %reversed_ptr, align 8
  store i32 0, ptr %reversed_tag_ptr, align 4
  %values_ptr = alloca double, align 8
  %values_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %values_ptr, align 8
  store i32 0, ptr %values_tag_ptr, align 4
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
  %list_id3 = load i32, ptr %next_list_id, align 4
  %next_list_id4 = add i32 %list_id3, 1
  store i32 %next_list_id4, ptr %next_list_id, align 4
  %list_length_ptr5 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id3
  store i32 0, ptr %list_length_ptr5, align 4
  %const_list_id_f64 = uitofp i32 %list_id3 to double
  %append_list_id = fptoui double %const_list_id_f64 to i32
  %list_length_ptr6 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id
  %list_len = load i32, ptr %list_length_ptr6, align 4
  %list_store_id = fptoui double %const_list_id_f64 to i32
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id, i32 %list_len
  %list_tag_ptr7 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id, i32 %list_len
  store double 4.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr7, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr6, align 4
  %append_list_id8 = fptoui double %const_list_id_f64 to i32
  %list_length_ptr9 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id8
  %list_len10 = load i32, ptr %list_length_ptr9, align 4
  %list_store_id11 = fptoui double %const_list_id_f64 to i32
  %list_value_ptr12 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id11, i32 %list_len10
  %list_tag_ptr13 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id11, i32 %list_len10
  store double 1.000000e+00, ptr %list_value_ptr12, align 8
  store i32 0, ptr %list_tag_ptr13, align 4
  %list_len_inc14 = add i32 %list_len10, 1
  store i32 %list_len_inc14, ptr %list_length_ptr9, align 4
  %append_list_id15 = fptoui double %const_list_id_f64 to i32
  %list_length_ptr16 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id15
  %list_len17 = load i32, ptr %list_length_ptr16, align 4
  %list_store_id18 = fptoui double %const_list_id_f64 to i32
  %list_value_ptr19 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id18, i32 %list_len17
  %list_tag_ptr20 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id18, i32 %list_len17
  store double 3.000000e+00, ptr %list_value_ptr19, align 8
  store i32 0, ptr %list_tag_ptr20, align 4
  %list_len_inc21 = add i32 %list_len17, 1
  store i32 %list_len_inc21, ptr %list_length_ptr16, align 4
  %append_list_id22 = fptoui double %const_list_id_f64 to i32
  %list_length_ptr23 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id22
  %list_len24 = load i32, ptr %list_length_ptr23, align 4
  %list_store_id25 = fptoui double %const_list_id_f64 to i32
  %list_value_ptr26 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id25, i32 %list_len24
  %list_tag_ptr27 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id25, i32 %list_len24
  store double 1.000000e+00, ptr %list_value_ptr26, align 8
  store i32 0, ptr %list_tag_ptr27, align 4
  %list_len_inc28 = add i32 %list_len24, 1
  store i32 %list_len_inc28, ptr %list_length_ptr23, align 4
  %append_list_id29 = fptoui double %const_list_id_f64 to i32
  %list_length_ptr30 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id29
  %list_len31 = load i32, ptr %list_length_ptr30, align 4
  %list_store_id32 = fptoui double %const_list_id_f64 to i32
  %list_value_ptr33 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id32, i32 %list_len31
  %list_tag_ptr34 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id32, i32 %list_len31
  store double 2.000000e+00, ptr %list_value_ptr33, align 8
  store i32 0, ptr %list_tag_ptr34, align 4
  %list_len_inc35 = add i32 %list_len31, 1
  store i32 %list_len_inc35, ptr %list_length_ptr30, align 4
  %sp36 = load i32, ptr %sp, align 4
  %push_slot37 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp36
  store double %const_list_id_f64, ptr %push_slot37, align 8
  %push_tag_slot38 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp36
  store i32 5, ptr %push_tag_slot38, align 4
  %sp_inc39 = add i32 %sp36, 1
  store i32 %sp_inc39, ptr %sp, align 4
  %sp40 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp40, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  %sp41 = load i32, ptr %sp, align 4
  %sp_dec42 = sub i32 %sp41, 1
  store i32 %sp_dec42, ptr %sp, align 4
  %pop_slot43 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec42
  %pop_val44 = load double, ptr %pop_slot43, align 8
  %pop_tag_slot45 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec42
  %pop_tag46 = load i32, ptr %pop_tag_slot45, align 4
  %list_len_id = fptoui double %pop_val to i32
  %list_length_ptr47 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len48 = load i32, ptr %list_length_ptr47, align 4
  %list_extend_i = alloca i32, align 4
  store i32 0, ptr %list_extend_i, align 4
  br label %list_extend_cond

list_extend_cond:                                 ; preds = %list_extend_body, %b0
  %list_extend_index = load i32, ptr %list_extend_i, align 4
  %list_extend_keep_going = icmp ult i32 %list_extend_index, %list_len48
  br i1 %list_extend_keep_going, label %list_extend_body, label %list_extend_after

list_extend_body:                                 ; preds = %list_extend_cond
  %list_extend_index49 = load i32, ptr %list_extend_i, align 4
  %list_load_id = fptoui double %pop_val to i32
  %list_value_ptr50 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %list_extend_index49
  %list_tag_ptr51 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %list_extend_index49
  %list_value = load double, ptr %list_value_ptr50, align 8
  %list_tag = load i32, ptr %list_tag_ptr51, align 4
  %append_list_id52 = fptoui double %pop_val44 to i32
  %list_length_ptr53 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id52
  %list_len54 = load i32, ptr %list_length_ptr53, align 4
  %list_store_id55 = fptoui double %pop_val44 to i32
  %list_value_ptr56 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id55, i32 %list_len54
  %list_tag_ptr57 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id55, i32 %list_len54
  store double %list_value, ptr %list_value_ptr56, align 8
  store i32 %list_tag, ptr %list_tag_ptr57, align 4
  %list_len_inc58 = add i32 %list_len54, 1
  store i32 %list_len_inc58, ptr %list_length_ptr53, align 4
  %list_extend_current = load i32, ptr %list_extend_i, align 4
  %list_extend_next = add i32 %list_extend_current, 1
  store i32 %list_extend_next, ptr %list_extend_i, align 4
  br label %list_extend_cond

list_extend_after:                                ; preds = %list_extend_cond
  %sp59 = load i32, ptr %sp, align 4
  %push_slot60 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp59
  store double %pop_val44, ptr %push_slot60, align 8
  %push_tag_slot61 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp59
  store i32 %pop_tag46, ptr %push_tag_slot61, align 4
  %sp_inc62 = add i32 %sp59, 1
  store i32 %sp_inc62, ptr %sp, align 4
  %sp63 = load i32, ptr %sp, align 4
  %sp_dec64 = sub i32 %sp63, 1
  store i32 %sp_dec64, ptr %sp, align 4
  %pop_slot65 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec64
  %pop_val66 = load double, ptr %pop_slot65, align 8
  %pop_tag_slot67 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec64
  %pop_tag68 = load i32, ptr %pop_tag_slot67, align 4
  store double %pop_val66, ptr %values_ptr, align 8
  store i32 %pop_tag68, ptr %values_tag_ptr, align 4
  %load_var = load double, ptr %values_ptr, align 8
  %load_tag = load i32, ptr %values_tag_ptr, align 4
  %sp69 = load i32, ptr %sp, align 4
  %push_slot70 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp69
  store double %load_var, ptr %push_slot70, align 8
  %push_tag_slot71 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp69
  store i32 %load_tag, ptr %push_tag_slot71, align 4
  %sp_inc72 = add i32 %sp69, 1
  store i32 %sp_inc72, ptr %sp, align 4
  %sp73 = load i32, ptr %sp, align 4
  %sp_dec74 = sub i32 %sp73, 1
  store i32 %sp_dec74, ptr %sp, align 4
  %pop_slot75 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec74
  %pop_val76 = load double, ptr %pop_slot75, align 8
  %pop_tag_slot77 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec74
  %pop_tag78 = load i32, ptr %pop_tag_slot77, align 4
  %sp79 = load i32, ptr %sp, align 4
  %push_slot80 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp79
  store double %pop_val76, ptr %push_slot80, align 8
  %push_tag_slot81 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp79
  store i32 %pop_tag78, ptr %push_tag_slot81, align 4
  %sp_inc82 = add i32 %sp79, 1
  store i32 %sp_inc82, ptr %sp, align 4
  %sp83 = load i32, ptr %sp, align 4
  %push_slot84 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp83
  store double 1.000000e+00, ptr %push_slot84, align 8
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
  %sp93 = load i32, ptr %sp, align 4
  %sp_dec94 = sub i32 %sp93, 1
  store i32 %sp_dec94, ptr %sp, align 4
  %pop_slot95 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec94
  %pop_val96 = load double, ptr %pop_slot95, align 8
  %pop_tag_slot97 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec94
  %pop_tag98 = load i32, ptr %pop_tag_slot97, align 4
  %list_len_id99 = fptoui double %pop_val96 to i32
  %list_length_ptr100 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id99
  %list_len101 = load i32, ptr %list_length_ptr100, align 4
  %list_count_i = alloca i32, align 4
  %list_count = alloca double, align 8
  store i32 0, ptr %list_count_i, align 4
  store double 0.000000e+00, ptr %list_count, align 8
  br label %list_count_cond

list_count_cond:                                  ; preds = %list_count_body, %list_extend_after
  %list_count_index = load i32, ptr %list_count_i, align 4
  %list_count_keep_going = icmp ult i32 %list_count_index, %list_len101
  br i1 %list_count_keep_going, label %list_count_body, label %list_count_after

list_count_body:                                  ; preds = %list_count_cond
  %list_count_index102 = load i32, ptr %list_count_i, align 4
  %list_load_id103 = fptoui double %pop_val96 to i32
  %list_value_ptr104 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id103, i32 %list_count_index102
  %list_tag_ptr105 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id103, i32 %list_count_index102
  %list_value106 = load double, ptr %list_value_ptr104, align 8
  %list_tag107 = load i32, ptr %list_tag_ptr105, align 4
  %value_tag_eq = icmp eq i32 %list_tag107, %pop_tag92
  %value_eq = fcmp oeq double %list_value106, %pop_val90
  %runtime_eq = and i1 %value_tag_eq, %value_eq
  %list_count_current = load double, ptr %list_count, align 8
  %list_count_addend = uitofp i1 %runtime_eq to double
  %list_count_next = fadd double %list_count_current, %list_count_addend
  store double %list_count_next, ptr %list_count, align 8
  %list_count_current108 = load i32, ptr %list_count_i, align 4
  %list_count_next109 = add i32 %list_count_current108, 1
  store i32 %list_count_next109, ptr %list_count_i, align 4
  br label %list_count_cond

list_count_after:                                 ; preds = %list_count_cond
  %list_count_result = load double, ptr %list_count, align 8
  %sp110 = load i32, ptr %sp, align 4
  %push_slot111 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp110
  store double %list_count_result, ptr %push_slot111, align 8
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
  %is_bool = icmp eq i32 %pop_tag119, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %list_count_after
  %bool_true = fcmp one double %pop_val117, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val117 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id120 = fptoui double %pop_val117 to i32
  %list_length_ptr121 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id120
  %list_len122 = load i32, ptr %list_length_ptr121, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val117)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_false, %print_true
  %sp129 = load i32, ptr %sp, align 4
  %push_slot130 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp129
  store double 0.000000e+00, ptr %push_slot130, align 8
  %push_tag_slot131 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp129
  store i32 0, ptr %push_tag_slot131, align 4
  %sp_inc132 = add i32 %sp129, 1
  store i32 %sp_inc132, ptr %sp, align 4
  %sp133 = load i32, ptr %sp, align 4
  %sp_dec134 = sub i32 %sp133, 1
  store i32 %sp_dec134, ptr %sp, align 4
  %pop_slot135 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec134
  %pop_val136 = load double, ptr %pop_slot135, align 8
  %pop_tag_slot137 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec134
  %pop_tag138 = load i32, ptr %pop_tag_slot137, align 4
  %load_var139 = load double, ptr %values_ptr, align 8
  %load_tag140 = load i32, ptr %values_tag_ptr, align 4
  %sp141 = load i32, ptr %sp, align 4
  %push_slot142 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp141
  store double %load_var139, ptr %push_slot142, align 8
  %push_tag_slot143 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp141
  store i32 %load_tag140, ptr %push_tag_slot143, align 4
  %sp_inc144 = add i32 %sp141, 1
  store i32 %sp_inc144, ptr %sp, align 4
  %sp145 = load i32, ptr %sp, align 4
  %sp_dec146 = sub i32 %sp145, 1
  store i32 %sp_dec146, ptr %sp, align 4
  %pop_slot147 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec146
  %pop_val148 = load double, ptr %pop_slot147, align 8
  %pop_tag_slot149 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec146
  %pop_tag150 = load i32, ptr %pop_tag_slot149, align 4
  %sp151 = load i32, ptr %sp, align 4
  %push_slot152 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp151
  store double %pop_val148, ptr %push_slot152, align 8
  %push_tag_slot153 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp151
  store i32 %pop_tag150, ptr %push_tag_slot153, align 4
  %sp_inc154 = add i32 %sp151, 1
  store i32 %sp_inc154, ptr %sp, align 4
  %sp155 = load i32, ptr %sp, align 4
  %push_slot156 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp155
  store double 3.000000e+00, ptr %push_slot156, align 8
  %push_tag_slot157 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp155
  store i32 0, ptr %push_tag_slot157, align 4
  %sp_inc158 = add i32 %sp155, 1
  store i32 %sp_inc158, ptr %sp, align 4
  %sp159 = load i32, ptr %sp, align 4
  %sp_dec160 = sub i32 %sp159, 1
  store i32 %sp_dec160, ptr %sp, align 4
  %pop_slot161 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec160
  %pop_val162 = load double, ptr %pop_slot161, align 8
  %pop_tag_slot163 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec160
  %pop_tag164 = load i32, ptr %pop_tag_slot163, align 4
  %sp165 = load i32, ptr %sp, align 4
  %sp_dec166 = sub i32 %sp165, 1
  store i32 %sp_dec166, ptr %sp, align 4
  %pop_slot167 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec166
  %pop_val168 = load double, ptr %pop_slot167, align 8
  %pop_tag_slot169 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec166
  %pop_tag170 = load i32, ptr %pop_tag_slot169, align 4
  %list_len_id171 = fptoui double %pop_val168 to i32
  %list_length_ptr172 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id171
  %list_len173 = load i32, ptr %list_length_ptr172, align 4
  %list_index_i = alloca i32, align 4
  %list_index_result = alloca i32, align 4
  store i32 0, ptr %list_index_i, align 4
  store i32 -1, ptr %list_index_result, align 4
  br label %list_index_cond

print_dispatch_non_bool:                          ; preds = %list_count_after
  %is_list = icmp eq i32 %pop_tag119, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag119, 4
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
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len122
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index123 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index123, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id124 = fptoui double %pop_val117 to i32
  %list_value_ptr125 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id124, i32 %print_list_index123
  %list_tag_ptr126 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id124, i32 %print_list_index123
  %list_value127 = load double, ptr %list_value_ptr125, align 8
  %list_tag128 = load i32, ptr %list_tag_ptr126, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value127)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

list_index_cond:                                  ; preds = %list_index_body, %print_after
  %list_index_index = load i32, ptr %list_index_i, align 4
  %list_index_keep_going = icmp ult i32 %list_index_index, %list_len173
  br i1 %list_index_keep_going, label %list_index_body, label %list_index_after

list_index_body:                                  ; preds = %list_index_cond
  %list_index_index174 = load i32, ptr %list_index_i, align 4
  %list_index_current = load i32, ptr %list_index_result, align 4
  %list_index_not_found = icmp eq i32 %list_index_current, -1
  %list_load_id175 = fptoui double %pop_val168 to i32
  %list_value_ptr176 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id175, i32 %list_index_index174
  %list_tag_ptr177 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id175, i32 %list_index_index174
  %list_value178 = load double, ptr %list_value_ptr176, align 8
  %list_tag179 = load i32, ptr %list_tag_ptr177, align 4
  %value_tag_eq180 = icmp eq i32 %list_tag179, %pop_tag164
  %value_eq181 = fcmp oeq double %list_value178, %pop_val162
  %runtime_eq182 = and i1 %value_tag_eq180, %value_eq181
  %list_index_should_store = and i1 %list_index_not_found, %runtime_eq182
  %list_index_next_result = select i1 %list_index_should_store, i32 %list_index_index174, i32 %list_index_current
  store i32 %list_index_next_result, ptr %list_index_result, align 4
  %list_index_current183 = load i32, ptr %list_index_i, align 4
  %list_index_next = add i32 %list_index_current183, 1
  store i32 %list_index_next, ptr %list_index_i, align 4
  br label %list_index_cond

list_index_after:                                 ; preds = %list_index_cond
  %list_index_result184 = load i32, ptr %list_index_result, align 4
  %list_index_result_f64 = sitofp i32 %list_index_result184 to double
  %sp185 = load i32, ptr %sp, align 4
  %push_slot186 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp185
  store double %list_index_result_f64, ptr %push_slot186, align 8
  %push_tag_slot187 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp185
  store i32 0, ptr %push_tag_slot187, align 4
  %sp_inc188 = add i32 %sp185, 1
  store i32 %sp_inc188, ptr %sp, align 4
  %sp189 = load i32, ptr %sp, align 4
  %sp_dec190 = sub i32 %sp189, 1
  store i32 %sp_dec190, ptr %sp, align 4
  %pop_slot191 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec190
  %pop_val192 = load double, ptr %pop_slot191, align 8
  %pop_tag_slot193 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec190
  %pop_tag194 = load i32, ptr %pop_tag_slot193, align 4
  %is_bool200 = icmp eq i32 %pop_tag194, 1
  br i1 %is_bool200, label %print_bool195, label %print_dispatch_non_bool201

print_bool195:                                    ; preds = %list_index_after
  %bool_true205 = fcmp one double %pop_val192, 0.000000e+00
  br i1 %bool_true205, label %print_true206, label %print_false207

print_string196:                                  ; preds = %print_dispatch_non_list203
  %string_id210 = fptoui double %pop_val192 to i32
  switch i32 %string_id210, label %print_string_default211 [
  ]

print_list197:                                    ; preds = %print_dispatch_non_bool201
  %print_list_open212 = call i32 (ptr, ...) @printf(ptr @list_open.3)
  %list_len_id213 = fptoui double %pop_val192 to i32
  %list_length_ptr214 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id213
  %list_len215 = load i32, ptr %list_length_ptr214, align 4
  %print_list_i216 = alloca i32, align 4
  store i32 0, ptr %print_list_i216, align 4
  br label %print_list_cond217

print_number198:                                  ; preds = %print_dispatch_non_list203
  %print_number_call236 = call i32 (ptr, ...) @printf(ptr @fmt_print.7, double %pop_val192)
  br label %print_after199

print_after199:                                   ; preds = %print_number198, %print_list_after219, %print_string_default211, %print_false207, %print_true206
  %sp237 = load i32, ptr %sp, align 4
  %push_slot238 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp237
  store double 0.000000e+00, ptr %push_slot238, align 8
  %push_tag_slot239 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp237
  store i32 0, ptr %push_tag_slot239, align 4
  %sp_inc240 = add i32 %sp237, 1
  store i32 %sp_inc240, ptr %sp, align 4
  %sp241 = load i32, ptr %sp, align 4
  %sp_dec242 = sub i32 %sp241, 1
  store i32 %sp_dec242, ptr %sp, align 4
  %pop_slot243 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec242
  %pop_val244 = load double, ptr %pop_slot243, align 8
  %pop_tag_slot245 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec242
  %pop_tag246 = load i32, ptr %pop_tag_slot245, align 4
  %load_var247 = load double, ptr %values_ptr, align 8
  %load_tag248 = load i32, ptr %values_tag_ptr, align 4
  %sp249 = load i32, ptr %sp, align 4
  %push_slot250 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp249
  store double %load_var247, ptr %push_slot250, align 8
  %push_tag_slot251 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp249
  store i32 %load_tag248, ptr %push_tag_slot251, align 4
  %sp_inc252 = add i32 %sp249, 1
  store i32 %sp_inc252, ptr %sp, align 4
  %sp253 = load i32, ptr %sp, align 4
  %sp_dec254 = sub i32 %sp253, 1
  store i32 %sp_dec254, ptr %sp, align 4
  %pop_slot255 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec254
  %pop_val256 = load double, ptr %pop_slot255, align 8
  %pop_tag_slot257 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec254
  %pop_tag258 = load i32, ptr %pop_tag_slot257, align 4
  %sp259 = load i32, ptr %sp, align 4
  %push_slot260 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp259
  store double %pop_val256, ptr %push_slot260, align 8
  %push_tag_slot261 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp259
  store i32 %pop_tag258, ptr %push_tag_slot261, align 4
  %sp_inc262 = add i32 %sp259, 1
  store i32 %sp_inc262, ptr %sp, align 4
  %sp263 = load i32, ptr %sp, align 4
  %sp_dec264 = sub i32 %sp263, 1
  store i32 %sp_dec264, ptr %sp, align 4
  %pop_slot265 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec264
  %pop_val266 = load double, ptr %pop_slot265, align 8
  %pop_tag_slot267 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec264
  %pop_tag268 = load i32, ptr %pop_tag_slot267, align 4
  %list_len_id269 = fptoui double %pop_val266 to i32
  %list_length_ptr270 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id269
  %list_len271 = load i32, ptr %list_length_ptr270, align 4
  %list_sort_i = alloca i32, align 4
  store i32 0, ptr %list_sort_i, align 4
  br label %list_sort_outer_cond

print_dispatch_non_bool201:                       ; preds = %list_index_after
  %is_list202 = icmp eq i32 %pop_tag194, 5
  br i1 %is_list202, label %print_list197, label %print_dispatch_non_list203

print_dispatch_non_list203:                       ; preds = %print_dispatch_non_bool201
  %is_string204 = icmp eq i32 %pop_tag194, 4
  br i1 %is_string204, label %print_string196, label %print_number198

print_true206:                                    ; preds = %print_bool195
  %print_true_call208 = call i32 (ptr, ...) @printf(ptr @true_text.1)
  br label %print_after199

print_false207:                                   ; preds = %print_bool195
  %print_false_call209 = call i32 (ptr, ...) @printf(ptr @false_text.2)
  br label %print_after199

print_string_default211:                          ; preds = %print_string196
  br label %print_after199

print_list_cond217:                               ; preds = %print_list_value225, %print_list197
  %print_list_index220 = load i32, ptr %print_list_i216, align 4
  %print_list_keep_going221 = icmp ult i32 %print_list_index220, %list_len215
  br i1 %print_list_keep_going221, label %print_list_body218, label %print_list_after219

print_list_body218:                               ; preds = %print_list_cond217
  %print_list_index222 = load i32, ptr %print_list_i216, align 4
  %print_list_is_first223 = icmp eq i32 %print_list_index222, 0
  br i1 %print_list_is_first223, label %print_list_value225, label %print_list_comma224

print_list_after219:                              ; preds = %print_list_cond217
  %print_list_close235 = call i32 (ptr, ...) @printf(ptr @list_close.6)
  br label %print_after199

print_list_comma224:                              ; preds = %print_list_body218
  %print_list_comma_call226 = call i32 (ptr, ...) @printf(ptr @list_comma.4)
  br label %print_list_value225

print_list_value225:                              ; preds = %print_list_comma224, %print_list_body218
  %list_load_id227 = fptoui double %pop_val192 to i32
  %list_value_ptr228 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id227, i32 %print_list_index222
  %list_tag_ptr229 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id227, i32 %print_list_index222
  %list_value230 = load double, ptr %list_value_ptr228, align 8
  %list_tag231 = load i32, ptr %list_tag_ptr229, align 4
  %print_inline_number_call232 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.5, double %list_value230)
  %print_list_current233 = load i32, ptr %print_list_i216, align 4
  %print_list_next234 = add i32 %print_list_current233, 1
  store i32 %print_list_next234, ptr %print_list_i216, align 4
  br label %print_list_cond217

list_sort_outer_cond:                             ; preds = %list_sort_inner_after, %print_after199
  %list_sort_outer_index = load i32, ptr %list_sort_i, align 4
  %list_sort_outer_keep_going = icmp ult i32 %list_sort_outer_index, %list_len271
  br i1 %list_sort_outer_keep_going, label %list_sort_outer_body, label %list_sort_outer_after

list_sort_outer_body:                             ; preds = %list_sort_outer_cond
  %list_sort_j = alloca i32, align 4
  store i32 0, ptr %list_sort_j, align 4
  br label %list_sort_inner_cond

list_sort_outer_after:                            ; preds = %list_sort_outer_cond
  %sp289 = load i32, ptr %sp, align 4
  %push_slot290 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp289
  store double 0.000000e+00, ptr %push_slot290, align 8
  %push_tag_slot291 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp289
  store i32 0, ptr %push_tag_slot291, align 4
  %sp_inc292 = add i32 %sp289, 1
  store i32 %sp_inc292, ptr %sp, align 4
  %sp293 = load i32, ptr %sp, align 4
  %sp_dec294 = sub i32 %sp293, 1
  store i32 %sp_dec294, ptr %sp, align 4
  %pop_slot295 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec294
  %pop_val296 = load double, ptr %pop_slot295, align 8
  %pop_tag_slot297 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec294
  %pop_tag298 = load i32, ptr %pop_tag_slot297, align 4
  %load_var299 = load double, ptr %values_ptr, align 8
  %load_tag300 = load i32, ptr %values_tag_ptr, align 4
  %sp301 = load i32, ptr %sp, align 4
  %push_slot302 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp301
  store double %load_var299, ptr %push_slot302, align 8
  %push_tag_slot303 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp301
  store i32 %load_tag300, ptr %push_tag_slot303, align 4
  %sp_inc304 = add i32 %sp301, 1
  store i32 %sp_inc304, ptr %sp, align 4
  %sp305 = load i32, ptr %sp, align 4
  %sp_dec306 = sub i32 %sp305, 1
  store i32 %sp_dec306, ptr %sp, align 4
  %pop_slot307 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec306
  %pop_val308 = load double, ptr %pop_slot307, align 8
  %pop_tag_slot309 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec306
  %pop_tag310 = load i32, ptr %pop_tag_slot309, align 4
  %is_bool316 = icmp eq i32 %pop_tag310, 1
  br i1 %is_bool316, label %print_bool311, label %print_dispatch_non_bool317

list_sort_inner_cond:                             ; preds = %list_sort_after_compare, %list_sort_outer_body
  %list_sort_inner_index = load i32, ptr %list_sort_j, align 4
  %list_sort_inner_keep_going = icmp ult i32 %list_sort_inner_index, %list_len271
  br i1 %list_sort_inner_keep_going, label %list_sort_inner_body, label %list_sort_inner_after

list_sort_inner_body:                             ; preds = %list_sort_inner_cond
  %list_sort_j_value = load i32, ptr %list_sort_j, align 4
  %list_sort_j_next = add i32 %list_sort_j_value, 1
  %sort_next_in_bounds = icmp ult i32 %list_sort_j_next, %list_len271
  br i1 %sort_next_in_bounds, label %list_sort_compare, label %list_sort_after_compare

list_sort_inner_after:                            ; preds = %list_sort_inner_cond
  %list_sort_outer_current = load i32, ptr %list_sort_i, align 4
  %list_sort_outer_next = add i32 %list_sort_outer_current, 1
  store i32 %list_sort_outer_next, ptr %list_sort_i, align 4
  br label %list_sort_outer_cond

list_sort_compare:                                ; preds = %list_sort_inner_body
  %list_load_id272 = fptoui double %pop_val266 to i32
  %list_value_ptr273 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id272, i32 %list_sort_j_value
  %list_tag_ptr274 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id272, i32 %list_sort_j_value
  %list_value275 = load double, ptr %list_value_ptr273, align 8
  %list_tag276 = load i32, ptr %list_tag_ptr274, align 4
  %list_load_id277 = fptoui double %pop_val266 to i32
  %list_value_ptr278 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id277, i32 %list_sort_j_next
  %list_tag_ptr279 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id277, i32 %list_sort_j_next
  %list_value280 = load double, ptr %list_value_ptr278, align 8
  %list_tag281 = load i32, ptr %list_tag_ptr279, align 4
  %list_sort_swap = fcmp ogt double %list_value275, %list_value280
  br i1 %list_sort_swap, label %list_sort_swap282, label %list_sort_after_compare

list_sort_after_compare:                          ; preds = %list_sort_swap282, %list_sort_compare, %list_sort_inner_body
  %list_sort_inner_current = load i32, ptr %list_sort_j, align 4
  %list_sort_inner_next = add i32 %list_sort_inner_current, 1
  store i32 %list_sort_inner_next, ptr %list_sort_j, align 4
  br label %list_sort_inner_cond

list_sort_swap282:                                ; preds = %list_sort_compare
  %list_store_id283 = fptoui double %pop_val266 to i32
  %list_value_ptr284 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id283, i32 %list_sort_j_value
  %list_tag_ptr285 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id283, i32 %list_sort_j_value
  store double %list_value280, ptr %list_value_ptr284, align 8
  store i32 %list_tag281, ptr %list_tag_ptr285, align 4
  %list_store_id286 = fptoui double %pop_val266 to i32
  %list_value_ptr287 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id286, i32 %list_sort_j_next
  %list_tag_ptr288 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id286, i32 %list_sort_j_next
  store double %list_value275, ptr %list_value_ptr287, align 8
  store i32 %list_tag276, ptr %list_tag_ptr288, align 4
  br label %list_sort_after_compare

print_bool311:                                    ; preds = %list_sort_outer_after
  %bool_true321 = fcmp one double %pop_val308, 0.000000e+00
  br i1 %bool_true321, label %print_true322, label %print_false323

print_string312:                                  ; preds = %print_dispatch_non_list319
  %string_id326 = fptoui double %pop_val308 to i32
  switch i32 %string_id326, label %print_string_default327 [
  ]

print_list313:                                    ; preds = %print_dispatch_non_bool317
  %print_list_open328 = call i32 (ptr, ...) @printf(ptr @list_open.10)
  %list_len_id329 = fptoui double %pop_val308 to i32
  %list_length_ptr330 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id329
  %list_len331 = load i32, ptr %list_length_ptr330, align 4
  %print_list_i332 = alloca i32, align 4
  store i32 0, ptr %print_list_i332, align 4
  br label %print_list_cond333

print_number314:                                  ; preds = %print_dispatch_non_list319
  %print_number_call352 = call i32 (ptr, ...) @printf(ptr @fmt_print.14, double %pop_val308)
  br label %print_after315

print_after315:                                   ; preds = %print_number314, %print_list_after335, %print_string_default327, %print_false323, %print_true322
  %sp353 = load i32, ptr %sp, align 4
  %push_slot354 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp353
  store double 0.000000e+00, ptr %push_slot354, align 8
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
  %load_var363 = load double, ptr %values_ptr, align 8
  %load_tag364 = load i32, ptr %values_tag_ptr, align 4
  %sp365 = load i32, ptr %sp, align 4
  %push_slot366 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp365
  store double %load_var363, ptr %push_slot366, align 8
  %push_tag_slot367 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp365
  store i32 %load_tag364, ptr %push_tag_slot367, align 4
  %sp_inc368 = add i32 %sp365, 1
  store i32 %sp_inc368, ptr %sp, align 4
  %sp369 = load i32, ptr %sp, align 4
  %sp_dec370 = sub i32 %sp369, 1
  store i32 %sp_dec370, ptr %sp, align 4
  %pop_slot371 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec370
  %pop_val372 = load double, ptr %pop_slot371, align 8
  %pop_tag_slot373 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec370
  %pop_tag374 = load i32, ptr %pop_tag_slot373, align 4
  %sp375 = load i32, ptr %sp, align 4
  %push_slot376 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp375
  store double %pop_val372, ptr %push_slot376, align 8
  %push_tag_slot377 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp375
  store i32 %pop_tag374, ptr %push_tag_slot377, align 4
  %sp_inc378 = add i32 %sp375, 1
  store i32 %sp_inc378, ptr %sp, align 4
  %sp379 = load i32, ptr %sp, align 4
  %sp_dec380 = sub i32 %sp379, 1
  store i32 %sp_dec380, ptr %sp, align 4
  %pop_slot381 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec380
  %pop_val382 = load double, ptr %pop_slot381, align 8
  %pop_tag_slot383 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec380
  %pop_tag384 = load i32, ptr %pop_tag_slot383, align 4
  %list_len_id385 = fptoui double %pop_val382 to i32
  %list_length_ptr386 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id385
  %list_len387 = load i32, ptr %list_length_ptr386, align 4
  %list_reverse_half = udiv i32 %list_len387, 2
  %list_reverse_i = alloca i32, align 4
  store i32 0, ptr %list_reverse_i, align 4
  br label %list_reverse_cond

print_dispatch_non_bool317:                       ; preds = %list_sort_outer_after
  %is_list318 = icmp eq i32 %pop_tag310, 5
  br i1 %is_list318, label %print_list313, label %print_dispatch_non_list319

print_dispatch_non_list319:                       ; preds = %print_dispatch_non_bool317
  %is_string320 = icmp eq i32 %pop_tag310, 4
  br i1 %is_string320, label %print_string312, label %print_number314

print_true322:                                    ; preds = %print_bool311
  %print_true_call324 = call i32 (ptr, ...) @printf(ptr @true_text.8)
  br label %print_after315

print_false323:                                   ; preds = %print_bool311
  %print_false_call325 = call i32 (ptr, ...) @printf(ptr @false_text.9)
  br label %print_after315

print_string_default327:                          ; preds = %print_string312
  br label %print_after315

print_list_cond333:                               ; preds = %print_list_value341, %print_list313
  %print_list_index336 = load i32, ptr %print_list_i332, align 4
  %print_list_keep_going337 = icmp ult i32 %print_list_index336, %list_len331
  br i1 %print_list_keep_going337, label %print_list_body334, label %print_list_after335

print_list_body334:                               ; preds = %print_list_cond333
  %print_list_index338 = load i32, ptr %print_list_i332, align 4
  %print_list_is_first339 = icmp eq i32 %print_list_index338, 0
  br i1 %print_list_is_first339, label %print_list_value341, label %print_list_comma340

print_list_after335:                              ; preds = %print_list_cond333
  %print_list_close351 = call i32 (ptr, ...) @printf(ptr @list_close.13)
  br label %print_after315

print_list_comma340:                              ; preds = %print_list_body334
  %print_list_comma_call342 = call i32 (ptr, ...) @printf(ptr @list_comma.11)
  br label %print_list_value341

print_list_value341:                              ; preds = %print_list_comma340, %print_list_body334
  %list_load_id343 = fptoui double %pop_val308 to i32
  %list_value_ptr344 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id343, i32 %print_list_index338
  %list_tag_ptr345 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id343, i32 %print_list_index338
  %list_value346 = load double, ptr %list_value_ptr344, align 8
  %list_tag347 = load i32, ptr %list_tag_ptr345, align 4
  %print_inline_number_call348 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.12, double %list_value346)
  %print_list_current349 = load i32, ptr %print_list_i332, align 4
  %print_list_next350 = add i32 %print_list_current349, 1
  store i32 %print_list_next350, ptr %print_list_i332, align 4
  br label %print_list_cond333

list_reverse_cond:                                ; preds = %list_reverse_body, %print_after315
  %list_reverse_index = load i32, ptr %list_reverse_i, align 4
  %list_reverse_keep_going = icmp ult i32 %list_reverse_index, %list_reverse_half
  br i1 %list_reverse_keep_going, label %list_reverse_body, label %list_reverse_after

list_reverse_body:                                ; preds = %list_reverse_cond
  %list_reverse_index388 = load i32, ptr %list_reverse_i, align 4
  %list_reverse_last = sub i32 %list_len387, 1
  %list_reverse_opposite = sub i32 %list_reverse_last, %list_reverse_index388
  %list_load_id389 = fptoui double %pop_val382 to i32
  %list_value_ptr390 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id389, i32 %list_reverse_index388
  %list_tag_ptr391 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id389, i32 %list_reverse_index388
  %list_value392 = load double, ptr %list_value_ptr390, align 8
  %list_tag393 = load i32, ptr %list_tag_ptr391, align 4
  %list_load_id394 = fptoui double %pop_val382 to i32
  %list_value_ptr395 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id394, i32 %list_reverse_opposite
  %list_tag_ptr396 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id394, i32 %list_reverse_opposite
  %list_value397 = load double, ptr %list_value_ptr395, align 8
  %list_tag398 = load i32, ptr %list_tag_ptr396, align 4
  %list_store_id399 = fptoui double %pop_val382 to i32
  %list_value_ptr400 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id399, i32 %list_reverse_index388
  %list_tag_ptr401 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id399, i32 %list_reverse_index388
  store double %list_value397, ptr %list_value_ptr400, align 8
  store i32 %list_tag398, ptr %list_tag_ptr401, align 4
  %list_store_id402 = fptoui double %pop_val382 to i32
  %list_value_ptr403 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id402, i32 %list_reverse_opposite
  %list_tag_ptr404 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id402, i32 %list_reverse_opposite
  store double %list_value392, ptr %list_value_ptr403, align 8
  store i32 %list_tag393, ptr %list_tag_ptr404, align 4
  %list_reverse_current = load i32, ptr %list_reverse_i, align 4
  %list_reverse_next = add i32 %list_reverse_current, 1
  store i32 %list_reverse_next, ptr %list_reverse_i, align 4
  br label %list_reverse_cond

list_reverse_after:                               ; preds = %list_reverse_cond
  %sp405 = load i32, ptr %sp, align 4
  %push_slot406 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp405
  store double 0.000000e+00, ptr %push_slot406, align 8
  %push_tag_slot407 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp405
  store i32 0, ptr %push_tag_slot407, align 4
  %sp_inc408 = add i32 %sp405, 1
  store i32 %sp_inc408, ptr %sp, align 4
  %sp409 = load i32, ptr %sp, align 4
  %sp_dec410 = sub i32 %sp409, 1
  store i32 %sp_dec410, ptr %sp, align 4
  %pop_slot411 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec410
  %pop_val412 = load double, ptr %pop_slot411, align 8
  %pop_tag_slot413 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec410
  %pop_tag414 = load i32, ptr %pop_tag_slot413, align 4
  %load_var415 = load double, ptr %values_ptr, align 8
  %load_tag416 = load i32, ptr %values_tag_ptr, align 4
  %sp417 = load i32, ptr %sp, align 4
  %push_slot418 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp417
  store double %load_var415, ptr %push_slot418, align 8
  %push_tag_slot419 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp417
  store i32 %load_tag416, ptr %push_tag_slot419, align 4
  %sp_inc420 = add i32 %sp417, 1
  store i32 %sp_inc420, ptr %sp, align 4
  %sp421 = load i32, ptr %sp, align 4
  %sp_dec422 = sub i32 %sp421, 1
  store i32 %sp_dec422, ptr %sp, align 4
  %pop_slot423 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec422
  %pop_val424 = load double, ptr %pop_slot423, align 8
  %pop_tag_slot425 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec422
  %pop_tag426 = load i32, ptr %pop_tag_slot425, align 4
  %is_bool432 = icmp eq i32 %pop_tag426, 1
  br i1 %is_bool432, label %print_bool427, label %print_dispatch_non_bool433

print_bool427:                                    ; preds = %list_reverse_after
  %bool_true437 = fcmp one double %pop_val424, 0.000000e+00
  br i1 %bool_true437, label %print_true438, label %print_false439

print_string428:                                  ; preds = %print_dispatch_non_list435
  %string_id442 = fptoui double %pop_val424 to i32
  switch i32 %string_id442, label %print_string_default443 [
  ]

print_list429:                                    ; preds = %print_dispatch_non_bool433
  %print_list_open444 = call i32 (ptr, ...) @printf(ptr @list_open.17)
  %list_len_id445 = fptoui double %pop_val424 to i32
  %list_length_ptr446 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id445
  %list_len447 = load i32, ptr %list_length_ptr446, align 4
  %print_list_i448 = alloca i32, align 4
  store i32 0, ptr %print_list_i448, align 4
  br label %print_list_cond449

print_number430:                                  ; preds = %print_dispatch_non_list435
  %print_number_call468 = call i32 (ptr, ...) @printf(ptr @fmt_print.21, double %pop_val424)
  br label %print_after431

print_after431:                                   ; preds = %print_number430, %print_list_after451, %print_string_default443, %print_false439, %print_true438
  %sp469 = load i32, ptr %sp, align 4
  %push_slot470 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp469
  store double 0.000000e+00, ptr %push_slot470, align 8
  %push_tag_slot471 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp469
  store i32 0, ptr %push_tag_slot471, align 4
  %sp_inc472 = add i32 %sp469, 1
  store i32 %sp_inc472, ptr %sp, align 4
  %sp473 = load i32, ptr %sp, align 4
  %sp_dec474 = sub i32 %sp473, 1
  store i32 %sp_dec474, ptr %sp, align 4
  %pop_slot475 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec474
  %pop_val476 = load double, ptr %pop_slot475, align 8
  %pop_tag_slot477 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec474
  %pop_tag478 = load i32, ptr %pop_tag_slot477, align 4
  %load_var479 = load double, ptr %values_ptr, align 8
  %load_tag480 = load i32, ptr %values_tag_ptr, align 4
  %sp481 = load i32, ptr %sp, align 4
  %push_slot482 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp481
  store double %load_var479, ptr %push_slot482, align 8
  %push_tag_slot483 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp481
  store i32 %load_tag480, ptr %push_tag_slot483, align 4
  %sp_inc484 = add i32 %sp481, 1
  store i32 %sp_inc484, ptr %sp, align 4
  %sp485 = load i32, ptr %sp, align 4
  %sp_dec486 = sub i32 %sp485, 1
  store i32 %sp_dec486, ptr %sp, align 4
  %pop_slot487 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec486
  %pop_val488 = load double, ptr %pop_slot487, align 8
  %pop_tag_slot489 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec486
  %pop_tag490 = load i32, ptr %pop_tag_slot489, align 4
  %list_id491 = load i32, ptr %next_list_id, align 4
  %next_list_id492 = add i32 %list_id491, 1
  store i32 %next_list_id492, ptr %next_list_id, align 4
  %list_length_ptr493 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id491
  store i32 0, ptr %list_length_ptr493, align 4
  %copy_list_id_f64 = uitofp i32 %list_id491 to double
  %list_len_id494 = fptoui double %pop_val488 to i32
  %list_length_ptr495 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id494
  %list_len496 = load i32, ptr %list_length_ptr495, align 4
  %list_copy_i = alloca i32, align 4
  store i32 0, ptr %list_copy_i, align 4
  br label %list_copy_cond

print_dispatch_non_bool433:                       ; preds = %list_reverse_after
  %is_list434 = icmp eq i32 %pop_tag426, 5
  br i1 %is_list434, label %print_list429, label %print_dispatch_non_list435

print_dispatch_non_list435:                       ; preds = %print_dispatch_non_bool433
  %is_string436 = icmp eq i32 %pop_tag426, 4
  br i1 %is_string436, label %print_string428, label %print_number430

print_true438:                                    ; preds = %print_bool427
  %print_true_call440 = call i32 (ptr, ...) @printf(ptr @true_text.15)
  br label %print_after431

print_false439:                                   ; preds = %print_bool427
  %print_false_call441 = call i32 (ptr, ...) @printf(ptr @false_text.16)
  br label %print_after431

print_string_default443:                          ; preds = %print_string428
  br label %print_after431

print_list_cond449:                               ; preds = %print_list_value457, %print_list429
  %print_list_index452 = load i32, ptr %print_list_i448, align 4
  %print_list_keep_going453 = icmp ult i32 %print_list_index452, %list_len447
  br i1 %print_list_keep_going453, label %print_list_body450, label %print_list_after451

print_list_body450:                               ; preds = %print_list_cond449
  %print_list_index454 = load i32, ptr %print_list_i448, align 4
  %print_list_is_first455 = icmp eq i32 %print_list_index454, 0
  br i1 %print_list_is_first455, label %print_list_value457, label %print_list_comma456

print_list_after451:                              ; preds = %print_list_cond449
  %print_list_close467 = call i32 (ptr, ...) @printf(ptr @list_close.20)
  br label %print_after431

print_list_comma456:                              ; preds = %print_list_body450
  %print_list_comma_call458 = call i32 (ptr, ...) @printf(ptr @list_comma.18)
  br label %print_list_value457

print_list_value457:                              ; preds = %print_list_comma456, %print_list_body450
  %list_load_id459 = fptoui double %pop_val424 to i32
  %list_value_ptr460 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id459, i32 %print_list_index454
  %list_tag_ptr461 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id459, i32 %print_list_index454
  %list_value462 = load double, ptr %list_value_ptr460, align 8
  %list_tag463 = load i32, ptr %list_tag_ptr461, align 4
  %print_inline_number_call464 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.19, double %list_value462)
  %print_list_current465 = load i32, ptr %print_list_i448, align 4
  %print_list_next466 = add i32 %print_list_current465, 1
  store i32 %print_list_next466, ptr %print_list_i448, align 4
  br label %print_list_cond449

list_copy_cond:                                   ; preds = %list_copy_body, %print_after431
  %list_copy_index = load i32, ptr %list_copy_i, align 4
  %list_copy_keep_going = icmp ult i32 %list_copy_index, %list_len496
  br i1 %list_copy_keep_going, label %list_copy_body, label %list_copy_after

list_copy_body:                                   ; preds = %list_copy_cond
  %list_copy_index497 = load i32, ptr %list_copy_i, align 4
  %copy_last = sub i32 %list_len496, 1
  %copy_reverse_index = sub i32 %copy_last, %list_copy_index497
  %list_load_id498 = fptoui double %pop_val488 to i32
  %list_value_ptr499 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id498, i32 %copy_reverse_index
  %list_tag_ptr500 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id498, i32 %copy_reverse_index
  %list_value501 = load double, ptr %list_value_ptr499, align 8
  %list_tag502 = load i32, ptr %list_tag_ptr500, align 4
  %append_list_id503 = fptoui double %copy_list_id_f64 to i32
  %list_length_ptr504 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id503
  %list_len505 = load i32, ptr %list_length_ptr504, align 4
  %list_store_id506 = fptoui double %copy_list_id_f64 to i32
  %list_value_ptr507 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id506, i32 %list_len505
  %list_tag_ptr508 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id506, i32 %list_len505
  store double %list_value501, ptr %list_value_ptr507, align 8
  store i32 %list_tag502, ptr %list_tag_ptr508, align 4
  %list_len_inc509 = add i32 %list_len505, 1
  store i32 %list_len_inc509, ptr %list_length_ptr504, align 4
  %list_copy_current = load i32, ptr %list_copy_i, align 4
  %list_copy_next = add i32 %list_copy_current, 1
  store i32 %list_copy_next, ptr %list_copy_i, align 4
  br label %list_copy_cond

list_copy_after:                                  ; preds = %list_copy_cond
  %sp510 = load i32, ptr %sp, align 4
  %push_slot511 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp510
  store double %copy_list_id_f64, ptr %push_slot511, align 8
  %push_tag_slot512 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp510
  store i32 5, ptr %push_tag_slot512, align 4
  %sp_inc513 = add i32 %sp510, 1
  store i32 %sp_inc513, ptr %sp, align 4
  %sp514 = load i32, ptr %sp, align 4
  %sp_dec515 = sub i32 %sp514, 1
  store i32 %sp_dec515, ptr %sp, align 4
  %pop_slot516 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec515
  %pop_val517 = load double, ptr %pop_slot516, align 8
  %pop_tag_slot518 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec515
  %pop_tag519 = load i32, ptr %pop_tag_slot518, align 4
  %list_id520 = load i32, ptr %next_list_id, align 4
  %next_list_id521 = add i32 %list_id520, 1
  store i32 %next_list_id521, ptr %next_list_id, align 4
  %list_length_ptr522 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id520
  store i32 0, ptr %list_length_ptr522, align 4
  %copy_list_id_f64523 = uitofp i32 %list_id520 to double
  %list_len_id524 = fptoui double %pop_val517 to i32
  %list_length_ptr525 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id524
  %list_len526 = load i32, ptr %list_length_ptr525, align 4
  %list_copy_i527 = alloca i32, align 4
  store i32 0, ptr %list_copy_i527, align 4
  br label %list_copy_cond528

list_copy_cond528:                                ; preds = %list_copy_body529, %list_copy_after
  %list_copy_index531 = load i32, ptr %list_copy_i527, align 4
  %list_copy_keep_going532 = icmp ult i32 %list_copy_index531, %list_len526
  br i1 %list_copy_keep_going532, label %list_copy_body529, label %list_copy_after530

list_copy_body529:                                ; preds = %list_copy_cond528
  %list_copy_index533 = load i32, ptr %list_copy_i527, align 4
  %list_load_id534 = fptoui double %pop_val517 to i32
  %list_value_ptr535 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id534, i32 %list_copy_index533
  %list_tag_ptr536 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id534, i32 %list_copy_index533
  %list_value537 = load double, ptr %list_value_ptr535, align 8
  %list_tag538 = load i32, ptr %list_tag_ptr536, align 4
  %append_list_id539 = fptoui double %copy_list_id_f64523 to i32
  %list_length_ptr540 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id539
  %list_len541 = load i32, ptr %list_length_ptr540, align 4
  %list_store_id542 = fptoui double %copy_list_id_f64523 to i32
  %list_value_ptr543 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id542, i32 %list_len541
  %list_tag_ptr544 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id542, i32 %list_len541
  store double %list_value537, ptr %list_value_ptr543, align 8
  store i32 %list_tag538, ptr %list_tag_ptr544, align 4
  %list_len_inc545 = add i32 %list_len541, 1
  store i32 %list_len_inc545, ptr %list_length_ptr540, align 4
  %list_copy_current546 = load i32, ptr %list_copy_i527, align 4
  %list_copy_next547 = add i32 %list_copy_current546, 1
  store i32 %list_copy_next547, ptr %list_copy_i527, align 4
  br label %list_copy_cond528

list_copy_after530:                               ; preds = %list_copy_cond528
  %sp548 = load i32, ptr %sp, align 4
  %push_slot549 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp548
  store double %copy_list_id_f64523, ptr %push_slot549, align 8
  %push_tag_slot550 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp548
  store i32 5, ptr %push_tag_slot550, align 4
  %sp_inc551 = add i32 %sp548, 1
  store i32 %sp_inc551, ptr %sp, align 4
  %sp552 = load i32, ptr %sp, align 4
  %sp_dec553 = sub i32 %sp552, 1
  store i32 %sp_dec553, ptr %sp, align 4
  %pop_slot554 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec553
  %pop_val555 = load double, ptr %pop_slot554, align 8
  %pop_tag_slot556 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec553
  %pop_tag557 = load i32, ptr %pop_tag_slot556, align 4
  %is_bool563 = icmp eq i32 %pop_tag557, 1
  br i1 %is_bool563, label %print_bool558, label %print_dispatch_non_bool564

print_bool558:                                    ; preds = %list_copy_after530
  %bool_true568 = fcmp one double %pop_val555, 0.000000e+00
  br i1 %bool_true568, label %print_true569, label %print_false570

print_string559:                                  ; preds = %print_dispatch_non_list566
  %string_id573 = fptoui double %pop_val555 to i32
  switch i32 %string_id573, label %print_string_default574 [
  ]

print_list560:                                    ; preds = %print_dispatch_non_bool564
  %print_list_open575 = call i32 (ptr, ...) @printf(ptr @list_open.24)
  %list_len_id576 = fptoui double %pop_val555 to i32
  %list_length_ptr577 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id576
  %list_len578 = load i32, ptr %list_length_ptr577, align 4
  %print_list_i579 = alloca i32, align 4
  store i32 0, ptr %print_list_i579, align 4
  br label %print_list_cond580

print_number561:                                  ; preds = %print_dispatch_non_list566
  %print_number_call599 = call i32 (ptr, ...) @printf(ptr @fmt_print.28, double %pop_val555)
  br label %print_after562

print_after562:                                   ; preds = %print_number561, %print_list_after582, %print_string_default574, %print_false570, %print_true569
  %sp600 = load i32, ptr %sp, align 4
  %push_slot601 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp600
  store double 0.000000e+00, ptr %push_slot601, align 8
  %push_tag_slot602 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp600
  store i32 0, ptr %push_tag_slot602, align 4
  %sp_inc603 = add i32 %sp600, 1
  store i32 %sp_inc603, ptr %sp, align 4
  %sp604 = load i32, ptr %sp, align 4
  %sp_dec605 = sub i32 %sp604, 1
  store i32 %sp_dec605, ptr %sp, align 4
  %pop_slot606 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec605
  %pop_val607 = load double, ptr %pop_slot606, align 8
  %pop_tag_slot608 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec605
  %pop_tag609 = load i32, ptr %pop_tag_slot608, align 4
  ret double 0.000000e+00

print_dispatch_non_bool564:                       ; preds = %list_copy_after530
  %is_list565 = icmp eq i32 %pop_tag557, 5
  br i1 %is_list565, label %print_list560, label %print_dispatch_non_list566

print_dispatch_non_list566:                       ; preds = %print_dispatch_non_bool564
  %is_string567 = icmp eq i32 %pop_tag557, 4
  br i1 %is_string567, label %print_string559, label %print_number561

print_true569:                                    ; preds = %print_bool558
  %print_true_call571 = call i32 (ptr, ...) @printf(ptr @true_text.22)
  br label %print_after562

print_false570:                                   ; preds = %print_bool558
  %print_false_call572 = call i32 (ptr, ...) @printf(ptr @false_text.23)
  br label %print_after562

print_string_default574:                          ; preds = %print_string559
  br label %print_after562

print_list_cond580:                               ; preds = %print_list_value588, %print_list560
  %print_list_index583 = load i32, ptr %print_list_i579, align 4
  %print_list_keep_going584 = icmp ult i32 %print_list_index583, %list_len578
  br i1 %print_list_keep_going584, label %print_list_body581, label %print_list_after582

print_list_body581:                               ; preds = %print_list_cond580
  %print_list_index585 = load i32, ptr %print_list_i579, align 4
  %print_list_is_first586 = icmp eq i32 %print_list_index585, 0
  br i1 %print_list_is_first586, label %print_list_value588, label %print_list_comma587

print_list_after582:                              ; preds = %print_list_cond580
  %print_list_close598 = call i32 (ptr, ...) @printf(ptr @list_close.27)
  br label %print_after562

print_list_comma587:                              ; preds = %print_list_body581
  %print_list_comma_call589 = call i32 (ptr, ...) @printf(ptr @list_comma.25)
  br label %print_list_value588

print_list_value588:                              ; preds = %print_list_comma587, %print_list_body581
  %list_load_id590 = fptoui double %pop_val555 to i32
  %list_value_ptr591 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id590, i32 %print_list_index585
  %list_tag_ptr592 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id590, i32 %print_list_index585
  %list_value593 = load double, ptr %list_value_ptr591, align 8
  %list_tag594 = load i32, ptr %list_tag_ptr592, align 4
  %print_inline_number_call595 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.26, double %list_value593)
  %print_list_current596 = load i32, ptr %print_list_i579, align 4
  %print_list_next597 = add i32 %print_list_current596, 1
  store i32 %print_list_next597, ptr %print_list_i579, align 4
  br label %print_list_cond580
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
