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
  %example_ptr = alloca double, align 8
  %example_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %example_ptr, align 8
  store i32 0, ptr %example_tag_ptr, align 4
  %i_ptr = alloca double, align 8
  %i_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %i_ptr, align 8
  store i32 0, ptr %i_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double 5.000000e+00, ptr %push_slot, align 8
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
  store double %pop_val, ptr %push_slot4, align 8
  %push_tag_slot5 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp3
  store i32 2, ptr %push_tag_slot5, align 4
  %sp_inc6 = add i32 %sp3, 1
  store i32 %sp_inc6, ptr %sp, align 4
  %sp7 = load i32, ptr %sp, align 4
  %sp_dec8 = sub i32 %sp7, 1
  store i32 %sp_dec8, ptr %sp, align 4
  %pop_slot9 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec8
  %pop_val10 = load double, ptr %pop_slot9, align 8
  %pop_tag_slot11 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec8
  %pop_tag12 = load i32, ptr %pop_tag_slot11, align 4
  %iter18_current = alloca double, align 8
  %iter18_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter18_current, align 8
  %list_len_id = fptoui double %pop_val10 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %list_iter_len_f64 = uitofp i32 %list_len to double
  %iterable_is_list = icmp eq i32 %pop_tag12, 5
  %iter_end_value = select i1 %iterable_is_list, double %list_iter_len_f64, double %pop_val10
  store double %iter_end_value, ptr %iter18_end, align 8
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double %pop_val10, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 %pop_tag12, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  br label %b18

b18:                                              ; preds = %print_after, %b0
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %iter_current = load double, ptr %iter18_current, align 8
  %iter_end = load double, ptr %iter18_end, align 8
  %iter_has_next = fcmp olt double %iter_current, %iter_end
  br i1 %iter_has_next, label %for18_yield, label %b42

b22:                                              ; preds = %iter_yield_after
  %sp31 = load i32, ptr %sp, align 4
  %sp_dec32 = sub i32 %sp31, 1
  store i32 %sp_dec32, ptr %sp, align 4
  %pop_slot33 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec32
  %pop_val34 = load double, ptr %pop_slot33, align 8
  %pop_tag_slot35 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec32
  %pop_tag36 = load i32, ptr %pop_tag_slot35, align 4
  store double %pop_val34, ptr %i_ptr, align 8
  store i32 %pop_tag36, ptr %i_tag_ptr, align 4
  %load_var = load double, ptr %i_ptr, align 8
  %load_tag = load i32, ptr %i_tag_ptr, align 4
  %sp37 = load i32, ptr %sp, align 4
  %push_slot38 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp37
  store double %load_var, ptr %push_slot38, align 8
  %push_tag_slot39 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp37
  store i32 %load_tag, ptr %push_tag_slot39, align 4
  %sp_inc40 = add i32 %sp37, 1
  store i32 %sp_inc40, ptr %sp, align 4
  %sp41 = load i32, ptr %sp, align 4
  %sp_dec42 = sub i32 %sp41, 1
  store i32 %sp_dec42, ptr %sp, align 4
  %pop_slot43 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec42
  %pop_val44 = load double, ptr %pop_slot43, align 8
  %pop_tag_slot45 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec42
  %pop_tag46 = load i32, ptr %pop_tag_slot45, align 4
  %is_bool = icmp eq i32 %pop_tag46, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

b42:                                              ; preds = %b18
  %sp66 = load i32, ptr %sp, align 4
  %push_slot67 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp66
  store double 0.000000e+00, ptr %push_slot67, align 8
  %push_tag_slot68 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp66
  store i32 0, ptr %push_tag_slot68, align 4
  %sp_inc69 = add i32 %sp66, 1
  store i32 %sp_inc69, ptr %sp, align 4
  %sp70 = load i32, ptr %sp, align 4
  %sp_dec71 = sub i32 %sp70, 1
  store i32 %sp_dec71, ptr %sp, align 4
  %pop_slot72 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec71
  %pop_val73 = load double, ptr %pop_slot72, align 8
  %pop_tag_slot74 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec71
  %pop_tag75 = load i32, ptr %pop_tag_slot74, align 4
  %sp76 = load i32, ptr %sp, align 4
  %push_slot77 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp76
  store double 0.000000e+00, ptr %push_slot77, align 8
  %push_tag_slot78 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp76
  store i32 0, ptr %push_tag_slot78, align 4
  %sp_inc79 = add i32 %sp76, 1
  store i32 %sp_inc79, ptr %sp, align 4
  %sp80 = load i32, ptr %sp, align 4
  %sp_dec81 = sub i32 %sp80, 1
  store i32 %sp_dec81, ptr %sp, align 4
  %pop_slot82 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec81
  %pop_val83 = load double, ptr %pop_slot82, align 8
  %pop_tag_slot84 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec81
  %pop_tag85 = load i32, ptr %pop_tag_slot84, align 4
  store double %pop_val83, ptr %example_ptr, align 8
  store i32 %pop_tag85, ptr %example_tag_ptr, align 4
  %sp86 = load i32, ptr %sp, align 4
  %push_slot87 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp86
  store double 3.000000e+00, ptr %push_slot87, align 8
  %push_tag_slot88 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp86
  store i32 0, ptr %push_tag_slot88, align 4
  %sp_inc89 = add i32 %sp86, 1
  store i32 %sp_inc89, ptr %sp, align 4
  %sp90 = load i32, ptr %sp, align 4
  %sp_dec91 = sub i32 %sp90, 1
  store i32 %sp_dec91, ptr %sp, align 4
  %pop_slot92 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec91
  %pop_val93 = load double, ptr %pop_slot92, align 8
  %pop_tag_slot94 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec91
  %pop_tag95 = load i32, ptr %pop_tag_slot94, align 4
  %call = call double @py_fn_example(double %pop_val93)
  %sp96 = load i32, ptr %sp, align 4
  %push_slot97 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp96
  store double %call, ptr %push_slot97, align 8
  %push_tag_slot98 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp96
  store i32 0, ptr %push_tag_slot98, align 4
  %sp_inc99 = add i32 %sp96, 1
  store i32 %sp_inc99, ptr %sp, align 4
  %sp100 = load i32, ptr %sp, align 4
  %sp_dec101 = sub i32 %sp100, 1
  store i32 %sp_dec101, ptr %sp, align 4
  %pop_slot102 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec101
  %pop_val103 = load double, ptr %pop_slot102, align 8
  %pop_tag_slot104 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec101
  %pop_tag105 = load i32, ptr %pop_tag_slot104, align 4
  ret double 0.000000e+00

for18_yield:                                      ; preds = %b18
  %iter_next = fadd double %iter_current, 1.000000e+00
  store double %iter_next, ptr %iter18_current, align 8
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double %pop_val20, ptr %push_slot24, align 8
  %push_tag_slot25 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp23
  store i32 %pop_tag22, ptr %push_tag_slot25, align 4
  %sp_inc26 = add i32 %sp23, 1
  store i32 %sp_inc26, ptr %sp, align 4
  %iter_item_value = alloca double, align 8
  %iter_item_tag = alloca i32, align 4
  %iter_marker_is_list = icmp eq i32 %pop_tag22, 5
  br i1 %iter_marker_is_list, label %iter_yield_list, label %iter_yield_range

iter_yield_list:                                  ; preds = %for18_yield
  %list_iter_index = fptoui double %iter_current to i32
  %list_load_id = fptoui double %pop_val20 to i32
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %list_iter_index
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %list_iter_index
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  store double %list_value, ptr %iter_item_value, align 8
  store i32 %list_tag, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_range:                                 ; preds = %for18_yield
  store double %iter_current, ptr %iter_item_value, align 8
  store i32 0, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_after:                                 ; preds = %iter_yield_range, %iter_yield_list
  %iter_item_value_load = load double, ptr %iter_item_value, align 8
  %iter_item_tag_load = load i32, ptr %iter_item_tag, align 4
  %sp27 = load i32, ptr %sp, align 4
  %push_slot28 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp27
  store double %iter_item_value_load, ptr %push_slot28, align 8
  %push_tag_slot29 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp27
  store i32 %iter_item_tag_load, ptr %push_tag_slot29, align 4
  %sp_inc30 = add i32 %sp27, 1
  store i32 %sp_inc30, ptr %sp, align 4
  br label %b22

print_bool:                                       ; preds = %b22
  %bool_true = fcmp one double %pop_val44, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val44 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id47 = fptoui double %pop_val44 to i32
  %list_length_ptr48 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id47
  %list_len49 = load i32, ptr %list_length_ptr48, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val44)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_false, %print_true
  %sp56 = load i32, ptr %sp, align 4
  %push_slot57 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp56
  store double 0.000000e+00, ptr %push_slot57, align 8
  %push_tag_slot58 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp56
  store i32 0, ptr %push_tag_slot58, align 4
  %sp_inc59 = add i32 %sp56, 1
  store i32 %sp_inc59, ptr %sp, align 4
  %sp60 = load i32, ptr %sp, align 4
  %sp_dec61 = sub i32 %sp60, 1
  store i32 %sp_dec61, ptr %sp, align 4
  %pop_slot62 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec61
  %pop_val63 = load double, ptr %pop_slot62, align 8
  %pop_tag_slot64 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec61
  %pop_tag65 = load i32, ptr %pop_tag_slot64, align 4
  br label %b18

print_dispatch_non_bool:                          ; preds = %b22
  %is_list = icmp eq i32 %pop_tag46, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag46, 4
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
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len49
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index50 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index50, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id51 = fptoui double %pop_val44 to i32
  %list_value_ptr52 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id51, i32 %print_list_index50
  %list_tag_ptr53 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id51, i32 %print_list_index50
  %list_value54 = load double, ptr %list_value_ptr52, align 8
  %list_tag55 = load i32, ptr %list_tag_ptr53, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value54)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond
}

define double @py_fn_example(double %0) {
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
  %i_ptr = alloca double, align 8
  %i_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %i_ptr, align 8
  store i32 0, ptr %i_tag_ptr, align 4
  %j_ptr = alloca double, align 8
  %j_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %j_ptr, align 8
  store i32 0, ptr %j_tag_ptr, align 4
  store double %0, ptr %j_ptr, align 8
  store i32 0, ptr %j_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %load_var = load double, ptr %j_ptr, align 8
  %load_tag = load i32, ptr %j_tag_ptr, align 4
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double %load_var, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1
  store i32 %load_tag, ptr %push_tag_slot, align 4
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
  store double %pop_val, ptr %push_slot4, align 8
  %push_tag_slot5 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp3
  store i32 2, ptr %push_tag_slot5, align 4
  %sp_inc6 = add i32 %sp3, 1
  store i32 %sp_inc6, ptr %sp, align 4
  %sp7 = load i32, ptr %sp, align 4
  %sp_dec8 = sub i32 %sp7, 1
  store i32 %sp_dec8, ptr %sp, align 4
  %pop_slot9 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec8
  %pop_val10 = load double, ptr %pop_slot9, align 8
  %pop_tag_slot11 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec8
  %pop_tag12 = load i32, ptr %pop_tag_slot11, align 4
  %iter24_current = alloca double, align 8
  %iter24_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter24_current, align 8
  %list_len_id = fptoui double %pop_val10 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %list_iter_len_f64 = uitofp i32 %list_len to double
  %iterable_is_list = icmp eq i32 %pop_tag12, 5
  %iter_end_value = select i1 %iterable_is_list, double %list_iter_len_f64, double %pop_val10
  store double %iter_end_value, ptr %iter24_end, align 8
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double %pop_val10, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 %pop_tag12, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  br label %b24

b24:                                              ; preds = %print_after, %b0
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %iter_current = load double, ptr %iter24_current, align 8
  %iter_end = load double, ptr %iter24_end, align 8
  %iter_has_next = fcmp olt double %iter_current, %iter_end
  br i1 %iter_has_next, label %for24_yield, label %b54

b28:                                              ; preds = %iter_yield_after
  %sp31 = load i32, ptr %sp, align 4
  %sp_dec32 = sub i32 %sp31, 1
  store i32 %sp_dec32, ptr %sp, align 4
  %pop_slot33 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec32
  %pop_val34 = load double, ptr %pop_slot33, align 8
  %pop_tag_slot35 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec32
  %pop_tag36 = load i32, ptr %pop_tag_slot35, align 4
  store double %pop_val34, ptr %i_ptr, align 8
  store i32 %pop_tag36, ptr %i_tag_ptr, align 4
  %load_var37 = load double, ptr %i_ptr, align 8
  %load_tag38 = load i32, ptr %i_tag_ptr, align 4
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
  %is_bool = icmp eq i32 %pop_tag48, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

b54:                                              ; preds = %b24
  ret double 0.000000e+00

for24_yield:                                      ; preds = %b24
  %iter_next = fadd double %iter_current, 1.000000e+00
  store double %iter_next, ptr %iter24_current, align 8
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double %pop_val20, ptr %push_slot24, align 8
  %push_tag_slot25 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp23
  store i32 %pop_tag22, ptr %push_tag_slot25, align 4
  %sp_inc26 = add i32 %sp23, 1
  store i32 %sp_inc26, ptr %sp, align 4
  %iter_item_value = alloca double, align 8
  %iter_item_tag = alloca i32, align 4
  %iter_marker_is_list = icmp eq i32 %pop_tag22, 5
  br i1 %iter_marker_is_list, label %iter_yield_list, label %iter_yield_range

iter_yield_list:                                  ; preds = %for24_yield
  %list_iter_index = fptoui double %iter_current to i32
  %list_load_id = fptoui double %pop_val20 to i32
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %list_iter_index
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %list_iter_index
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  store double %list_value, ptr %iter_item_value, align 8
  store i32 %list_tag, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_range:                                 ; preds = %for24_yield
  store double %iter_current, ptr %iter_item_value, align 8
  store i32 0, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_after:                                 ; preds = %iter_yield_range, %iter_yield_list
  %iter_item_value_load = load double, ptr %iter_item_value, align 8
  %iter_item_tag_load = load i32, ptr %iter_item_tag, align 4
  %sp27 = load i32, ptr %sp, align 4
  %push_slot28 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp27
  store double %iter_item_value_load, ptr %push_slot28, align 8
  %push_tag_slot29 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp27
  store i32 %iter_item_tag_load, ptr %push_tag_slot29, align 4
  %sp_inc30 = add i32 %sp27, 1
  store i32 %sp_inc30, ptr %sp, align 4
  br label %b28

print_bool:                                       ; preds = %b28
  %bool_true = fcmp one double %pop_val46, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val46 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open.3)
  %list_len_id49 = fptoui double %pop_val46 to i32
  %list_length_ptr50 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id49
  %list_len51 = load i32, ptr %list_length_ptr50, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print.7, double %pop_val46)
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
  br label %b24

print_dispatch_non_bool:                          ; preds = %b28
  %is_list = icmp eq i32 %pop_tag48, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag48, 4
  br i1 %is_string, label %print_string, label %print_number

print_true:                                       ; preds = %print_bool
  %print_true_call = call i32 (ptr, ...) @printf(ptr @true_text.1)
  br label %print_after

print_false:                                      ; preds = %print_bool
  %print_false_call = call i32 (ptr, ...) @printf(ptr @false_text.2)
  br label %print_after

print_string_default:                             ; preds = %print_string
  br label %print_after

print_list_cond:                                  ; preds = %print_list_value, %print_list
  %print_list_index = load i32, ptr %print_list_i, align 4
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len51
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index52 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index52, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close.6)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma.4)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id53 = fptoui double %pop_val46 to i32
  %list_value_ptr54 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id53, i32 %print_list_index52
  %list_tag_ptr55 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id53, i32 %print_list_index52
  %list_value56 = load double, ptr %list_value_ptr54, align 8
  %list_tag57 = load i32, ptr %list_tag_ptr55, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.5, double %list_value56)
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
