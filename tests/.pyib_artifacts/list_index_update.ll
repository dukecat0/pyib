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
  %n_ptr = alloca double, align 8
  %n_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %n_ptr, align 8
  store i32 0, ptr %n_tag_ptr, align 4
  %nums_ptr = alloca double, align 8
  %nums_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %nums_ptr, align 8
  store i32 0, ptr %nums_tag_ptr, align 4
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
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id, i32 %list_len
  store double 1.000000e+01, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr6, align 4
  %append_list_id7 = fptoui double %const_list_id_f64 to i32
  %list_length_ptr8 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id7
  %list_len9 = load i32, ptr %list_length_ptr8, align 4
  %list_store_id10 = fptoui double %const_list_id_f64 to i32
  %list_value_ptr11 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id10, i32 %list_len9
  %list_tag_ptr12 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id10, i32 %list_len9
  store double 2.000000e+01, ptr %list_value_ptr11, align 8
  store i32 0, ptr %list_tag_ptr12, align 4
  %list_len_inc13 = add i32 %list_len9, 1
  store i32 %list_len_inc13, ptr %list_length_ptr8, align 4
  %append_list_id14 = fptoui double %const_list_id_f64 to i32
  %list_length_ptr15 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id14
  %list_len16 = load i32, ptr %list_length_ptr15, align 4
  %list_store_id17 = fptoui double %const_list_id_f64 to i32
  %list_value_ptr18 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id17, i32 %list_len16
  %list_tag_ptr19 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id17, i32 %list_len16
  store double 3.000000e+01, ptr %list_value_ptr18, align 8
  store i32 0, ptr %list_tag_ptr19, align 4
  %list_len_inc20 = add i32 %list_len16, 1
  store i32 %list_len_inc20, ptr %list_length_ptr15, align 4
  %append_list_id21 = fptoui double %const_list_id_f64 to i32
  %list_length_ptr22 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id21
  %list_len23 = load i32, ptr %list_length_ptr22, align 4
  %list_store_id24 = fptoui double %const_list_id_f64 to i32
  %list_value_ptr25 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id24, i32 %list_len23
  %list_tag_ptr26 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id24, i32 %list_len23
  store double 4.000000e+01, ptr %list_value_ptr25, align 8
  store i32 0, ptr %list_tag_ptr26, align 4
  %list_len_inc27 = add i32 %list_len23, 1
  store i32 %list_len_inc27, ptr %list_length_ptr22, align 4
  %sp28 = load i32, ptr %sp, align 4
  %push_slot29 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp28
  store double %const_list_id_f64, ptr %push_slot29, align 8
  %push_tag_slot30 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp28
  store i32 5, ptr %push_tag_slot30, align 4
  %sp_inc31 = add i32 %sp28, 1
  store i32 %sp_inc31, ptr %sp, align 4
  %sp32 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp32, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  %sp33 = load i32, ptr %sp, align 4
  %sp_dec34 = sub i32 %sp33, 1
  store i32 %sp_dec34, ptr %sp, align 4
  %pop_slot35 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec34
  %pop_val36 = load double, ptr %pop_slot35, align 8
  %pop_tag_slot37 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec34
  %pop_tag38 = load i32, ptr %pop_tag_slot37, align 4
  %list_len_id = fptoui double %pop_val to i32
  %list_length_ptr39 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len40 = load i32, ptr %list_length_ptr39, align 4
  %list_extend_i = alloca i32, align 4
  store i32 0, ptr %list_extend_i, align 4
  br label %list_extend_cond

b96:                                              ; preds = %print_after412, %print_after157
  %sp371 = load i32, ptr %sp, align 4
  %sp_dec372 = sub i32 %sp371, 1
  store i32 %sp_dec372, ptr %sp, align 4
  %pop_slot373 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec372
  %pop_val374 = load double, ptr %pop_slot373, align 8
  %pop_tag_slot375 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec372
  %pop_tag376 = load i32, ptr %pop_tag_slot375, align 4
  %iter_current = load double, ptr %iter96_current, align 8
  %iter_end = load double, ptr %iter96_end, align 8
  %iter_has_next = fcmp olt double %iter_current, %iter_end
  br i1 %iter_has_next, label %for96_yield, label %b120

b100:                                             ; preds = %iter_yield_after
  %sp390 = load i32, ptr %sp, align 4
  %sp_dec391 = sub i32 %sp390, 1
  store i32 %sp_dec391, ptr %sp, align 4
  %pop_slot392 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec391
  %pop_val393 = load double, ptr %pop_slot392, align 8
  %pop_tag_slot394 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec391
  %pop_tag395 = load i32, ptr %pop_tag_slot394, align 4
  store double %pop_val393, ptr %n_ptr, align 8
  store i32 %pop_tag395, ptr %n_tag_ptr, align 4
  %load_var396 = load double, ptr %n_ptr, align 8
  %load_tag397 = load i32, ptr %n_tag_ptr, align 4
  %sp398 = load i32, ptr %sp, align 4
  %push_slot399 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp398
  store double %load_var396, ptr %push_slot399, align 8
  %push_tag_slot400 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp398
  store i32 %load_tag397, ptr %push_tag_slot400, align 4
  %sp_inc401 = add i32 %sp398, 1
  store i32 %sp_inc401, ptr %sp, align 4
  %sp402 = load i32, ptr %sp, align 4
  %sp_dec403 = sub i32 %sp402, 1
  store i32 %sp_dec403, ptr %sp, align 4
  %pop_slot404 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec403
  %pop_val405 = load double, ptr %pop_slot404, align 8
  %pop_tag_slot406 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec403
  %pop_tag407 = load i32, ptr %pop_tag_slot406, align 4
  %is_bool413 = icmp eq i32 %pop_tag407, 1
  br i1 %is_bool413, label %print_bool408, label %print_dispatch_non_bool414

b120:                                             ; preds = %b96
  ret double 0.000000e+00

list_extend_cond:                                 ; preds = %list_extend_body, %b0
  %list_extend_index = load i32, ptr %list_extend_i, align 4
  %list_extend_keep_going = icmp ult i32 %list_extend_index, %list_len40
  br i1 %list_extend_keep_going, label %list_extend_body, label %list_extend_after

list_extend_body:                                 ; preds = %list_extend_cond
  %list_extend_index41 = load i32, ptr %list_extend_i, align 4
  %list_load_id = fptoui double %pop_val to i32
  %list_value_ptr42 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %list_extend_index41
  %list_tag_ptr43 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %list_extend_index41
  %list_value = load double, ptr %list_value_ptr42, align 8
  %list_tag = load i32, ptr %list_tag_ptr43, align 4
  %append_list_id44 = fptoui double %pop_val36 to i32
  %list_length_ptr45 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id44
  %list_len46 = load i32, ptr %list_length_ptr45, align 4
  %list_store_id47 = fptoui double %pop_val36 to i32
  %list_value_ptr48 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id47, i32 %list_len46
  %list_tag_ptr49 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id47, i32 %list_len46
  store double %list_value, ptr %list_value_ptr48, align 8
  store i32 %list_tag, ptr %list_tag_ptr49, align 4
  %list_len_inc50 = add i32 %list_len46, 1
  store i32 %list_len_inc50, ptr %list_length_ptr45, align 4
  %list_extend_current = load i32, ptr %list_extend_i, align 4
  %list_extend_next = add i32 %list_extend_current, 1
  store i32 %list_extend_next, ptr %list_extend_i, align 4
  br label %list_extend_cond

list_extend_after:                                ; preds = %list_extend_cond
  %sp51 = load i32, ptr %sp, align 4
  %push_slot52 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp51
  store double %pop_val36, ptr %push_slot52, align 8
  %push_tag_slot53 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp51
  store i32 %pop_tag38, ptr %push_tag_slot53, align 4
  %sp_inc54 = add i32 %sp51, 1
  store i32 %sp_inc54, ptr %sp, align 4
  %sp55 = load i32, ptr %sp, align 4
  %sp_dec56 = sub i32 %sp55, 1
  store i32 %sp_dec56, ptr %sp, align 4
  %pop_slot57 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec56
  %pop_val58 = load double, ptr %pop_slot57, align 8
  %pop_tag_slot59 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec56
  %pop_tag60 = load i32, ptr %pop_tag_slot59, align 4
  store double %pop_val58, ptr %nums_ptr, align 8
  store i32 %pop_tag60, ptr %nums_tag_ptr, align 4
  %load_var = load double, ptr %nums_ptr, align 8
  %load_tag = load i32, ptr %nums_tag_ptr, align 4
  %sp61 = load i32, ptr %sp, align 4
  %push_slot62 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp61
  store double %load_var, ptr %push_slot62, align 8
  %push_tag_slot63 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp61
  store i32 %load_tag, ptr %push_tag_slot63, align 4
  %sp_inc64 = add i32 %sp61, 1
  store i32 %sp_inc64, ptr %sp, align 4
  %sp65 = load i32, ptr %sp, align 4
  %push_slot66 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp65
  store double 0.000000e+00, ptr %push_slot66, align 8
  %push_tag_slot67 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp65
  store i32 0, ptr %push_tag_slot67, align 4
  %sp_inc68 = add i32 %sp65, 1
  store i32 %sp_inc68, ptr %sp, align 4
  %sp69 = load i32, ptr %sp, align 4
  %sp_dec70 = sub i32 %sp69, 1
  store i32 %sp_dec70, ptr %sp, align 4
  %pop_slot71 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec70
  %pop_val72 = load double, ptr %pop_slot71, align 8
  %pop_tag_slot73 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec70
  %pop_tag74 = load i32, ptr %pop_tag_slot73, align 4
  %sp75 = load i32, ptr %sp, align 4
  %sp_dec76 = sub i32 %sp75, 1
  store i32 %sp_dec76, ptr %sp, align 4
  %pop_slot77 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec76
  %pop_val78 = load double, ptr %pop_slot77, align 8
  %pop_tag_slot79 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec76
  %pop_tag80 = load i32, ptr %pop_tag_slot79, align 4
  %subscr_index = fptoui double %pop_val72 to i32
  %list_load_id81 = fptoui double %pop_val78 to i32
  %list_value_ptr82 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id81, i32 %subscr_index
  %list_tag_ptr83 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id81, i32 %subscr_index
  %list_value84 = load double, ptr %list_value_ptr82, align 8
  %list_tag85 = load i32, ptr %list_tag_ptr83, align 4
  %sp86 = load i32, ptr %sp, align 4
  %push_slot87 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp86
  store double %list_value84, ptr %push_slot87, align 8
  %push_tag_slot88 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp86
  store i32 %list_tag85, ptr %push_tag_slot88, align 4
  %sp_inc89 = add i32 %sp86, 1
  store i32 %sp_inc89, ptr %sp, align 4
  %sp90 = load i32, ptr %sp, align 4
  %sp_dec91 = sub i32 %sp90, 1
  store i32 %sp_dec91, ptr %sp, align 4
  %pop_slot92 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec91
  %pop_val93 = load double, ptr %pop_slot92, align 8
  %pop_tag_slot94 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec91
  %pop_tag95 = load i32, ptr %pop_tag_slot94, align 4
  %is_bool = icmp eq i32 %pop_tag95, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %list_extend_after
  %bool_true = fcmp one double %pop_val93, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val93 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id96 = fptoui double %pop_val93 to i32
  %list_length_ptr97 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id96
  %list_len98 = load i32, ptr %list_length_ptr97, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val93)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_false, %print_true
  %sp105 = load i32, ptr %sp, align 4
  %push_slot106 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp105
  store double 0.000000e+00, ptr %push_slot106, align 8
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
  %load_var115 = load double, ptr %nums_ptr, align 8
  %load_tag116 = load i32, ptr %nums_tag_ptr, align 4
  %sp117 = load i32, ptr %sp, align 4
  %push_slot118 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp117
  store double %load_var115, ptr %push_slot118, align 8
  %push_tag_slot119 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp117
  store i32 %load_tag116, ptr %push_tag_slot119, align 4
  %sp_inc120 = add i32 %sp117, 1
  store i32 %sp_inc120, ptr %sp, align 4
  %sp121 = load i32, ptr %sp, align 4
  %push_slot122 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp121
  store double 2.000000e+00, ptr %push_slot122, align 8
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
  %sp131 = load i32, ptr %sp, align 4
  %sp_dec132 = sub i32 %sp131, 1
  store i32 %sp_dec132, ptr %sp, align 4
  %pop_slot133 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec132
  %pop_val134 = load double, ptr %pop_slot133, align 8
  %pop_tag_slot135 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec132
  %pop_tag136 = load i32, ptr %pop_tag_slot135, align 4
  %subscr_index137 = fptoui double %pop_val128 to i32
  %list_load_id138 = fptoui double %pop_val134 to i32
  %list_value_ptr139 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id138, i32 %subscr_index137
  %list_tag_ptr140 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id138, i32 %subscr_index137
  %list_value141 = load double, ptr %list_value_ptr139, align 8
  %list_tag142 = load i32, ptr %list_tag_ptr140, align 4
  %sp143 = load i32, ptr %sp, align 4
  %push_slot144 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp143
  store double %list_value141, ptr %push_slot144, align 8
  %push_tag_slot145 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp143
  store i32 %list_tag142, ptr %push_tag_slot145, align 4
  %sp_inc146 = add i32 %sp143, 1
  store i32 %sp_inc146, ptr %sp, align 4
  %sp147 = load i32, ptr %sp, align 4
  %sp_dec148 = sub i32 %sp147, 1
  store i32 %sp_dec148, ptr %sp, align 4
  %pop_slot149 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec148
  %pop_val150 = load double, ptr %pop_slot149, align 8
  %pop_tag_slot151 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec148
  %pop_tag152 = load i32, ptr %pop_tag_slot151, align 4
  %is_bool158 = icmp eq i32 %pop_tag152, 1
  br i1 %is_bool158, label %print_bool153, label %print_dispatch_non_bool159

print_dispatch_non_bool:                          ; preds = %list_extend_after
  %is_list = icmp eq i32 %pop_tag95, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag95, 4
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
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len98
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index99 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index99, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id100 = fptoui double %pop_val93 to i32
  %list_value_ptr101 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id100, i32 %print_list_index99
  %list_tag_ptr102 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id100, i32 %print_list_index99
  %list_value103 = load double, ptr %list_value_ptr101, align 8
  %list_tag104 = load i32, ptr %list_tag_ptr102, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value103)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_bool153:                                    ; preds = %print_after
  %bool_true163 = fcmp one double %pop_val150, 0.000000e+00
  br i1 %bool_true163, label %print_true164, label %print_false165

print_string154:                                  ; preds = %print_dispatch_non_list161
  %string_id168 = fptoui double %pop_val150 to i32
  switch i32 %string_id168, label %print_string_default169 [
  ]

print_list155:                                    ; preds = %print_dispatch_non_bool159
  %print_list_open170 = call i32 (ptr, ...) @printf(ptr @list_open.3)
  %list_len_id171 = fptoui double %pop_val150 to i32
  %list_length_ptr172 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id171
  %list_len173 = load i32, ptr %list_length_ptr172, align 4
  %print_list_i174 = alloca i32, align 4
  store i32 0, ptr %print_list_i174, align 4
  br label %print_list_cond175

print_number156:                                  ; preds = %print_dispatch_non_list161
  %print_number_call194 = call i32 (ptr, ...) @printf(ptr @fmt_print.7, double %pop_val150)
  br label %print_after157

print_after157:                                   ; preds = %print_number156, %print_list_after177, %print_string_default169, %print_false165, %print_true164
  %sp195 = load i32, ptr %sp, align 4
  %push_slot196 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp195
  store double 0.000000e+00, ptr %push_slot196, align 8
  %push_tag_slot197 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp195
  store i32 0, ptr %push_tag_slot197, align 4
  %sp_inc198 = add i32 %sp195, 1
  store i32 %sp_inc198, ptr %sp, align 4
  %sp199 = load i32, ptr %sp, align 4
  %sp_dec200 = sub i32 %sp199, 1
  store i32 %sp_dec200, ptr %sp, align 4
  %pop_slot201 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec200
  %pop_val202 = load double, ptr %pop_slot201, align 8
  %pop_tag_slot203 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec200
  %pop_tag204 = load i32, ptr %pop_tag_slot203, align 4
  %sp205 = load i32, ptr %sp, align 4
  %push_slot206 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp205
  store double 9.900000e+01, ptr %push_slot206, align 8
  %push_tag_slot207 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp205
  store i32 0, ptr %push_tag_slot207, align 4
  %sp_inc208 = add i32 %sp205, 1
  store i32 %sp_inc208, ptr %sp, align 4
  %load_var209 = load double, ptr %nums_ptr, align 8
  %load_tag210 = load i32, ptr %nums_tag_ptr, align 4
  %sp211 = load i32, ptr %sp, align 4
  %push_slot212 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp211
  store double %load_var209, ptr %push_slot212, align 8
  %push_tag_slot213 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp211
  store i32 %load_tag210, ptr %push_tag_slot213, align 4
  %sp_inc214 = add i32 %sp211, 1
  store i32 %sp_inc214, ptr %sp, align 4
  %sp215 = load i32, ptr %sp, align 4
  %push_slot216 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp215
  store double 1.000000e+00, ptr %push_slot216, align 8
  %push_tag_slot217 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp215
  store i32 0, ptr %push_tag_slot217, align 4
  %sp_inc218 = add i32 %sp215, 1
  store i32 %sp_inc218, ptr %sp, align 4
  %sp219 = load i32, ptr %sp, align 4
  %sp_dec220 = sub i32 %sp219, 1
  store i32 %sp_dec220, ptr %sp, align 4
  %pop_slot221 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec220
  %pop_val222 = load double, ptr %pop_slot221, align 8
  %pop_tag_slot223 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec220
  %pop_tag224 = load i32, ptr %pop_tag_slot223, align 4
  %sp225 = load i32, ptr %sp, align 4
  %sp_dec226 = sub i32 %sp225, 1
  store i32 %sp_dec226, ptr %sp, align 4
  %pop_slot227 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec226
  %pop_val228 = load double, ptr %pop_slot227, align 8
  %pop_tag_slot229 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec226
  %pop_tag230 = load i32, ptr %pop_tag_slot229, align 4
  %sp231 = load i32, ptr %sp, align 4
  %sp_dec232 = sub i32 %sp231, 1
  store i32 %sp_dec232, ptr %sp, align 4
  %pop_slot233 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec232
  %pop_val234 = load double, ptr %pop_slot233, align 8
  %pop_tag_slot235 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec232
  %pop_tag236 = load i32, ptr %pop_tag_slot235, align 4
  %store_subscr_index = fptoui double %pop_val222 to i32
  %list_store_id237 = fptoui double %pop_val228 to i32
  %list_value_ptr238 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id237, i32 %store_subscr_index
  %list_tag_ptr239 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id237, i32 %store_subscr_index
  store double %pop_val234, ptr %list_value_ptr238, align 8
  store i32 %pop_tag236, ptr %list_tag_ptr239, align 4
  %load_var240 = load double, ptr %nums_ptr, align 8
  %load_tag241 = load i32, ptr %nums_tag_ptr, align 4
  %sp242 = load i32, ptr %sp, align 4
  %push_slot243 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp242
  store double %load_var240, ptr %push_slot243, align 8
  %push_tag_slot244 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp242
  store i32 %load_tag241, ptr %push_tag_slot244, align 4
  %sp_inc245 = add i32 %sp242, 1
  store i32 %sp_inc245, ptr %sp, align 4
  %sp246 = load i32, ptr %sp, align 4
  %push_slot247 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp246
  store double 0.000000e+00, ptr %push_slot247, align 8
  %push_tag_slot248 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp246
  store i32 0, ptr %push_tag_slot248, align 4
  %sp_inc249 = add i32 %sp246, 1
  store i32 %sp_inc249, ptr %sp, align 4
  %sp250 = load i32, ptr %sp, align 4
  %sp_dec251 = sub i32 %sp250, 1
  store i32 %sp_dec251, ptr %sp, align 4
  %pop_slot252 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec251
  %pop_val253 = load double, ptr %pop_slot252, align 8
  %pop_tag_slot254 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec251
  %pop_tag255 = load i32, ptr %pop_tag_slot254, align 4
  %sp256 = load i32, ptr %sp, align 4
  %sp_dec257 = sub i32 %sp256, 1
  store i32 %sp_dec257, ptr %sp, align 4
  %pop_slot258 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec257
  %pop_val259 = load double, ptr %pop_slot258, align 8
  %pop_tag_slot260 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec257
  %pop_tag261 = load i32, ptr %pop_tag_slot260, align 4
  %subscr_index262 = fptoui double %pop_val253 to i32
  %list_load_id263 = fptoui double %pop_val259 to i32
  %list_value_ptr264 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id263, i32 %subscr_index262
  %list_tag_ptr265 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id263, i32 %subscr_index262
  %list_value266 = load double, ptr %list_value_ptr264, align 8
  %list_tag267 = load i32, ptr %list_tag_ptr265, align 4
  %sp268 = load i32, ptr %sp, align 4
  %push_slot269 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp268
  store double %list_value266, ptr %push_slot269, align 8
  %push_tag_slot270 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp268
  store i32 %list_tag267, ptr %push_tag_slot270, align 4
  %sp_inc271 = add i32 %sp268, 1
  store i32 %sp_inc271, ptr %sp, align 4
  %load_var272 = load double, ptr %nums_ptr, align 8
  %load_tag273 = load i32, ptr %nums_tag_ptr, align 4
  %sp274 = load i32, ptr %sp, align 4
  %push_slot275 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp274
  store double %load_var272, ptr %push_slot275, align 8
  %push_tag_slot276 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp274
  store i32 %load_tag273, ptr %push_tag_slot276, align 4
  %sp_inc277 = add i32 %sp274, 1
  store i32 %sp_inc277, ptr %sp, align 4
  %sp278 = load i32, ptr %sp, align 4
  %push_slot279 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp278
  store double 1.000000e+00, ptr %push_slot279, align 8
  %push_tag_slot280 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp278
  store i32 0, ptr %push_tag_slot280, align 4
  %sp_inc281 = add i32 %sp278, 1
  store i32 %sp_inc281, ptr %sp, align 4
  %sp282 = load i32, ptr %sp, align 4
  %sp_dec283 = sub i32 %sp282, 1
  store i32 %sp_dec283, ptr %sp, align 4
  %pop_slot284 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec283
  %pop_val285 = load double, ptr %pop_slot284, align 8
  %pop_tag_slot286 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec283
  %pop_tag287 = load i32, ptr %pop_tag_slot286, align 4
  %sp288 = load i32, ptr %sp, align 4
  %sp_dec289 = sub i32 %sp288, 1
  store i32 %sp_dec289, ptr %sp, align 4
  %pop_slot290 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec289
  %pop_val291 = load double, ptr %pop_slot290, align 8
  %pop_tag_slot292 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec289
  %pop_tag293 = load i32, ptr %pop_tag_slot292, align 4
  %subscr_index294 = fptoui double %pop_val285 to i32
  %list_load_id295 = fptoui double %pop_val291 to i32
  %list_value_ptr296 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id295, i32 %subscr_index294
  %list_tag_ptr297 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id295, i32 %subscr_index294
  %list_value298 = load double, ptr %list_value_ptr296, align 8
  %list_tag299 = load i32, ptr %list_tag_ptr297, align 4
  %sp300 = load i32, ptr %sp, align 4
  %push_slot301 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp300
  store double %list_value298, ptr %push_slot301, align 8
  %push_tag_slot302 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp300
  store i32 %list_tag299, ptr %push_tag_slot302, align 4
  %sp_inc303 = add i32 %sp300, 1
  store i32 %sp_inc303, ptr %sp, align 4
  %sp304 = load i32, ptr %sp, align 4
  %sp_dec305 = sub i32 %sp304, 1
  store i32 %sp_dec305, ptr %sp, align 4
  %pop_slot306 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec305
  %pop_val307 = load double, ptr %pop_slot306, align 8
  %pop_tag_slot308 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec305
  %pop_tag309 = load i32, ptr %pop_tag_slot308, align 4
  %sp310 = load i32, ptr %sp, align 4
  %sp_dec311 = sub i32 %sp310, 1
  store i32 %sp_dec311, ptr %sp, align 4
  %pop_slot312 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec311
  %pop_val313 = load double, ptr %pop_slot312, align 8
  %pop_tag_slot314 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec311
  %pop_tag315 = load i32, ptr %pop_tag_slot314, align 4
  %fadd = fadd double %pop_val313, %pop_val307
  %sp316 = load i32, ptr %sp, align 4
  %push_slot317 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp316
  store double %fadd, ptr %push_slot317, align 8
  %push_tag_slot318 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp316
  store i32 0, ptr %push_tag_slot318, align 4
  %sp_inc319 = add i32 %sp316, 1
  store i32 %sp_inc319, ptr %sp, align 4
  %load_var320 = load double, ptr %nums_ptr, align 8
  %load_tag321 = load i32, ptr %nums_tag_ptr, align 4
  %sp322 = load i32, ptr %sp, align 4
  %push_slot323 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp322
  store double %load_var320, ptr %push_slot323, align 8
  %push_tag_slot324 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp322
  store i32 %load_tag321, ptr %push_tag_slot324, align 4
  %sp_inc325 = add i32 %sp322, 1
  store i32 %sp_inc325, ptr %sp, align 4
  %sp326 = load i32, ptr %sp, align 4
  %push_slot327 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp326
  store double 3.000000e+00, ptr %push_slot327, align 8
  %push_tag_slot328 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp326
  store i32 0, ptr %push_tag_slot328, align 4
  %sp_inc329 = add i32 %sp326, 1
  store i32 %sp_inc329, ptr %sp, align 4
  %sp330 = load i32, ptr %sp, align 4
  %sp_dec331 = sub i32 %sp330, 1
  store i32 %sp_dec331, ptr %sp, align 4
  %pop_slot332 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec331
  %pop_val333 = load double, ptr %pop_slot332, align 8
  %pop_tag_slot334 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec331
  %pop_tag335 = load i32, ptr %pop_tag_slot334, align 4
  %sp336 = load i32, ptr %sp, align 4
  %sp_dec337 = sub i32 %sp336, 1
  store i32 %sp_dec337, ptr %sp, align 4
  %pop_slot338 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec337
  %pop_val339 = load double, ptr %pop_slot338, align 8
  %pop_tag_slot340 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec337
  %pop_tag341 = load i32, ptr %pop_tag_slot340, align 4
  %sp342 = load i32, ptr %sp, align 4
  %sp_dec343 = sub i32 %sp342, 1
  store i32 %sp_dec343, ptr %sp, align 4
  %pop_slot344 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec343
  %pop_val345 = load double, ptr %pop_slot344, align 8
  %pop_tag_slot346 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec343
  %pop_tag347 = load i32, ptr %pop_tag_slot346, align 4
  %store_subscr_index348 = fptoui double %pop_val333 to i32
  %list_store_id349 = fptoui double %pop_val339 to i32
  %list_value_ptr350 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id349, i32 %store_subscr_index348
  %list_tag_ptr351 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id349, i32 %store_subscr_index348
  store double %pop_val345, ptr %list_value_ptr350, align 8
  store i32 %pop_tag347, ptr %list_tag_ptr351, align 4
  %load_var352 = load double, ptr %nums_ptr, align 8
  %load_tag353 = load i32, ptr %nums_tag_ptr, align 4
  %sp354 = load i32, ptr %sp, align 4
  %push_slot355 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp354
  store double %load_var352, ptr %push_slot355, align 8
  %push_tag_slot356 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp354
  store i32 %load_tag353, ptr %push_tag_slot356, align 4
  %sp_inc357 = add i32 %sp354, 1
  store i32 %sp_inc357, ptr %sp, align 4
  %sp358 = load i32, ptr %sp, align 4
  %sp_dec359 = sub i32 %sp358, 1
  store i32 %sp_dec359, ptr %sp, align 4
  %pop_slot360 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec359
  %pop_val361 = load double, ptr %pop_slot360, align 8
  %pop_tag_slot362 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec359
  %pop_tag363 = load i32, ptr %pop_tag_slot362, align 4
  %iter96_current = alloca double, align 8
  %iter96_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter96_current, align 8
  %list_len_id364 = fptoui double %pop_val361 to i32
  %list_length_ptr365 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id364
  %list_len366 = load i32, ptr %list_length_ptr365, align 4
  %list_iter_len_f64 = uitofp i32 %list_len366 to double
  %iterable_is_list = icmp eq i32 %pop_tag363, 5
  %iter_end_value = select i1 %iterable_is_list, double %list_iter_len_f64, double %pop_val361
  store double %iter_end_value, ptr %iter96_end, align 8
  %sp367 = load i32, ptr %sp, align 4
  %push_slot368 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp367
  store double %pop_val361, ptr %push_slot368, align 8
  %push_tag_slot369 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp367
  store i32 %pop_tag363, ptr %push_tag_slot369, align 4
  %sp_inc370 = add i32 %sp367, 1
  store i32 %sp_inc370, ptr %sp, align 4
  br label %b96

print_dispatch_non_bool159:                       ; preds = %print_after
  %is_list160 = icmp eq i32 %pop_tag152, 5
  br i1 %is_list160, label %print_list155, label %print_dispatch_non_list161

print_dispatch_non_list161:                       ; preds = %print_dispatch_non_bool159
  %is_string162 = icmp eq i32 %pop_tag152, 4
  br i1 %is_string162, label %print_string154, label %print_number156

print_true164:                                    ; preds = %print_bool153
  %print_true_call166 = call i32 (ptr, ...) @printf(ptr @true_text.1)
  br label %print_after157

print_false165:                                   ; preds = %print_bool153
  %print_false_call167 = call i32 (ptr, ...) @printf(ptr @false_text.2)
  br label %print_after157

print_string_default169:                          ; preds = %print_string154
  br label %print_after157

print_list_cond175:                               ; preds = %print_list_value183, %print_list155
  %print_list_index178 = load i32, ptr %print_list_i174, align 4
  %print_list_keep_going179 = icmp ult i32 %print_list_index178, %list_len173
  br i1 %print_list_keep_going179, label %print_list_body176, label %print_list_after177

print_list_body176:                               ; preds = %print_list_cond175
  %print_list_index180 = load i32, ptr %print_list_i174, align 4
  %print_list_is_first181 = icmp eq i32 %print_list_index180, 0
  br i1 %print_list_is_first181, label %print_list_value183, label %print_list_comma182

print_list_after177:                              ; preds = %print_list_cond175
  %print_list_close193 = call i32 (ptr, ...) @printf(ptr @list_close.6)
  br label %print_after157

print_list_comma182:                              ; preds = %print_list_body176
  %print_list_comma_call184 = call i32 (ptr, ...) @printf(ptr @list_comma.4)
  br label %print_list_value183

print_list_value183:                              ; preds = %print_list_comma182, %print_list_body176
  %list_load_id185 = fptoui double %pop_val150 to i32
  %list_value_ptr186 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id185, i32 %print_list_index180
  %list_tag_ptr187 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id185, i32 %print_list_index180
  %list_value188 = load double, ptr %list_value_ptr186, align 8
  %list_tag189 = load i32, ptr %list_tag_ptr187, align 4
  %print_inline_number_call190 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.5, double %list_value188)
  %print_list_current191 = load i32, ptr %print_list_i174, align 4
  %print_list_next192 = add i32 %print_list_current191, 1
  store i32 %print_list_next192, ptr %print_list_i174, align 4
  br label %print_list_cond175

for96_yield:                                      ; preds = %b96
  %iter_next = fadd double %iter_current, 1.000000e+00
  store double %iter_next, ptr %iter96_current, align 8
  %sp377 = load i32, ptr %sp, align 4
  %push_slot378 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp377
  store double %pop_val374, ptr %push_slot378, align 8
  %push_tag_slot379 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp377
  store i32 %pop_tag376, ptr %push_tag_slot379, align 4
  %sp_inc380 = add i32 %sp377, 1
  store i32 %sp_inc380, ptr %sp, align 4
  %iter_item_value = alloca double, align 8
  %iter_item_tag = alloca i32, align 4
  %iter_marker_is_list = icmp eq i32 %pop_tag376, 5
  br i1 %iter_marker_is_list, label %iter_yield_list, label %iter_yield_range

iter_yield_list:                                  ; preds = %for96_yield
  %list_iter_index = fptoui double %iter_current to i32
  %list_load_id381 = fptoui double %pop_val374 to i32
  %list_value_ptr382 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id381, i32 %list_iter_index
  %list_tag_ptr383 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id381, i32 %list_iter_index
  %list_value384 = load double, ptr %list_value_ptr382, align 8
  %list_tag385 = load i32, ptr %list_tag_ptr383, align 4
  store double %list_value384, ptr %iter_item_value, align 8
  store i32 %list_tag385, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_range:                                 ; preds = %for96_yield
  store double %iter_current, ptr %iter_item_value, align 8
  store i32 0, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_after:                                 ; preds = %iter_yield_range, %iter_yield_list
  %iter_item_value_load = load double, ptr %iter_item_value, align 8
  %iter_item_tag_load = load i32, ptr %iter_item_tag, align 4
  %sp386 = load i32, ptr %sp, align 4
  %push_slot387 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp386
  store double %iter_item_value_load, ptr %push_slot387, align 8
  %push_tag_slot388 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp386
  store i32 %iter_item_tag_load, ptr %push_tag_slot388, align 4
  %sp_inc389 = add i32 %sp386, 1
  store i32 %sp_inc389, ptr %sp, align 4
  br label %b100

print_bool408:                                    ; preds = %b100
  %bool_true418 = fcmp one double %pop_val405, 0.000000e+00
  br i1 %bool_true418, label %print_true419, label %print_false420

print_string409:                                  ; preds = %print_dispatch_non_list416
  %string_id423 = fptoui double %pop_val405 to i32
  switch i32 %string_id423, label %print_string_default424 [
  ]

print_list410:                                    ; preds = %print_dispatch_non_bool414
  %print_list_open425 = call i32 (ptr, ...) @printf(ptr @list_open.10)
  %list_len_id426 = fptoui double %pop_val405 to i32
  %list_length_ptr427 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id426
  %list_len428 = load i32, ptr %list_length_ptr427, align 4
  %print_list_i429 = alloca i32, align 4
  store i32 0, ptr %print_list_i429, align 4
  br label %print_list_cond430

print_number411:                                  ; preds = %print_dispatch_non_list416
  %print_number_call449 = call i32 (ptr, ...) @printf(ptr @fmt_print.14, double %pop_val405)
  br label %print_after412

print_after412:                                   ; preds = %print_number411, %print_list_after432, %print_string_default424, %print_false420, %print_true419
  %sp450 = load i32, ptr %sp, align 4
  %push_slot451 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp450
  store double 0.000000e+00, ptr %push_slot451, align 8
  %push_tag_slot452 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp450
  store i32 0, ptr %push_tag_slot452, align 4
  %sp_inc453 = add i32 %sp450, 1
  store i32 %sp_inc453, ptr %sp, align 4
  %sp454 = load i32, ptr %sp, align 4
  %sp_dec455 = sub i32 %sp454, 1
  store i32 %sp_dec455, ptr %sp, align 4
  %pop_slot456 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec455
  %pop_val457 = load double, ptr %pop_slot456, align 8
  %pop_tag_slot458 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec455
  %pop_tag459 = load i32, ptr %pop_tag_slot458, align 4
  br label %b96

print_dispatch_non_bool414:                       ; preds = %b100
  %is_list415 = icmp eq i32 %pop_tag407, 5
  br i1 %is_list415, label %print_list410, label %print_dispatch_non_list416

print_dispatch_non_list416:                       ; preds = %print_dispatch_non_bool414
  %is_string417 = icmp eq i32 %pop_tag407, 4
  br i1 %is_string417, label %print_string409, label %print_number411

print_true419:                                    ; preds = %print_bool408
  %print_true_call421 = call i32 (ptr, ...) @printf(ptr @true_text.8)
  br label %print_after412

print_false420:                                   ; preds = %print_bool408
  %print_false_call422 = call i32 (ptr, ...) @printf(ptr @false_text.9)
  br label %print_after412

print_string_default424:                          ; preds = %print_string409
  br label %print_after412

print_list_cond430:                               ; preds = %print_list_value438, %print_list410
  %print_list_index433 = load i32, ptr %print_list_i429, align 4
  %print_list_keep_going434 = icmp ult i32 %print_list_index433, %list_len428
  br i1 %print_list_keep_going434, label %print_list_body431, label %print_list_after432

print_list_body431:                               ; preds = %print_list_cond430
  %print_list_index435 = load i32, ptr %print_list_i429, align 4
  %print_list_is_first436 = icmp eq i32 %print_list_index435, 0
  br i1 %print_list_is_first436, label %print_list_value438, label %print_list_comma437

print_list_after432:                              ; preds = %print_list_cond430
  %print_list_close448 = call i32 (ptr, ...) @printf(ptr @list_close.13)
  br label %print_after412

print_list_comma437:                              ; preds = %print_list_body431
  %print_list_comma_call439 = call i32 (ptr, ...) @printf(ptr @list_comma.11)
  br label %print_list_value438

print_list_value438:                              ; preds = %print_list_comma437, %print_list_body431
  %list_load_id440 = fptoui double %pop_val405 to i32
  %list_value_ptr441 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id440, i32 %print_list_index435
  %list_tag_ptr442 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id440, i32 %print_list_index435
  %list_value443 = load double, ptr %list_value_ptr441, align 8
  %list_tag444 = load i32, ptr %list_tag_ptr442, align 4
  %print_inline_number_call445 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.12, double %list_value443)
  %print_list_current446 = load i32, ptr %print_list_i429, align 4
  %print_list_next447 = add i32 %print_list_current446, 1
  store i32 %print_list_next447, ptr %print_list_i429, align 4
  br label %print_list_cond430
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
