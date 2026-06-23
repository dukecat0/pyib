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
@true_text.3 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.4 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.5 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.6 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.7 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.8 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@dict_open.9 = private unnamed_addr constant [2 x i8] c"{\00", align 1
@dict_comma.10 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.11 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_colon.12 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.13 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_close.14 = private unnamed_addr constant [3 x i8] c"}\0A\00", align 1
@fmt_print.15 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@true_text.16 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.17 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.18 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.19 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.20 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.21 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@dict_open.22 = private unnamed_addr constant [2 x i8] c"{\00", align 1
@dict_comma.23 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.24 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_colon.25 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.26 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_close.27 = private unnamed_addr constant [3 x i8] c"}\0A\00", align 1
@fmt_print.28 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@true_text.29 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.30 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.31 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.32 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.33 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.34 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@dict_open.35 = private unnamed_addr constant [2 x i8] c"{\00", align 1
@dict_comma.36 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.37 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_colon.38 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.39 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_close.40 = private unnamed_addr constant [3 x i8] c"}\0A\00", align 1
@fmt_print.41 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  %list_capacity_ptr = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %list_id
  store i32 8, ptr %list_capacity_ptr, align 4
  %list_values_alloc = call ptr @malloc(i32 64)
  %list_tags_alloc = call ptr @malloc(i32 32)
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_id
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_id
  store ptr %list_values_alloc, ptr %list_value_base_slot, align 8
  store ptr %list_tags_alloc, ptr %list_tag_base_slot, align 8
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
  %capacity_list_id = fptoui double %pop_val31 to i32
  %list_capacity_ptr35 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id
  %list_capacity = load i32, ptr %list_capacity_ptr35, align 4
  %list_needs_growth = icmp uge i32 %list_len, %list_capacity
  br i1 %list_needs_growth, label %list_grow, label %list_grow_after

list_grow:                                        ; preds = %b0
  %list_capacity_doubled = mul i32 %list_capacity, 2
  %list_required_capacity = add i32 %list_len, 1
  %list_doubled_enough = icmp uge i32 %list_capacity_doubled, %list_required_capacity
  %list_new_capacity = select i1 %list_doubled_enough, i32 %list_capacity_doubled, i32 %list_required_capacity
  %list_value_bytes = mul i32 %list_new_capacity, 8
  %list_tag_bytes = mul i32 %list_new_capacity, 4
  %list_value_base_slot36 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id
  %list_tag_base_slot37 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id
  %old_list_values = load ptr, ptr %list_value_base_slot36, align 8
  %old_list_tags = load ptr, ptr %list_tag_base_slot37, align 8
  %new_list_values = call ptr @realloc(ptr %old_list_values, i32 %list_value_bytes)
  %new_list_tags = call ptr @realloc(ptr %old_list_tags, i32 %list_tag_bytes)
  store ptr %new_list_values, ptr %list_value_base_slot36, align 8
  store ptr %new_list_tags, ptr %list_tag_base_slot37, align 8
  store i32 %list_new_capacity, ptr %list_capacity_ptr35, align 4
  br label %list_grow_after

list_grow_after:                                  ; preds = %list_grow, %b0
  %list_store_id = fptoui double %pop_val31 to i32
  %list_value_base_slot38 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id
  %list_value_base = load ptr, ptr %list_value_base_slot38, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %list_len
  %list_tag_base_slot39 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot39, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %list_len
  store double %pop_val25, ptr %list_value_ptr, align 8
  store i32 %pop_tag27, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr34, align 4
  %sp40 = load i32, ptr %sp, align 4
  %push_slot41 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp40
  store double 0.000000e+00, ptr %push_slot41, align 8
  %push_tag_slot42 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp40
  store i32 0, ptr %push_tag_slot42, align 4
  %sp_inc43 = add i32 %sp40, 1
  store i32 %sp_inc43, ptr %sp, align 4
  %sp44 = load i32, ptr %sp, align 4
  %sp_dec45 = sub i32 %sp44, 1
  store i32 %sp_dec45, ptr %sp, align 4
  %pop_slot46 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec45
  %pop_val47 = load double, ptr %pop_slot46, align 8
  %pop_tag_slot48 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec45
  %pop_tag49 = load i32, ptr %pop_tag_slot48, align 4
  %load_var50 = load double, ptr %items_ptr, align 8
  %load_tag51 = load i32, ptr %items_tag_ptr, align 4
  %sp52 = load i32, ptr %sp, align 4
  %push_slot53 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp52
  store double %load_var50, ptr %push_slot53, align 8
  %push_tag_slot54 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp52
  store i32 %load_tag51, ptr %push_tag_slot54, align 4
  %sp_inc55 = add i32 %sp52, 1
  store i32 %sp_inc55, ptr %sp, align 4
  %sp56 = load i32, ptr %sp, align 4
  %sp_dec57 = sub i32 %sp56, 1
  store i32 %sp_dec57, ptr %sp, align 4
  %pop_slot58 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec57
  %pop_val59 = load double, ptr %pop_slot58, align 8
  %pop_tag_slot60 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec57
  %pop_tag61 = load i32, ptr %pop_tag_slot60, align 4
  %sp62 = load i32, ptr %sp, align 4
  %push_slot63 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp62
  store double %pop_val59, ptr %push_slot63, align 8
  %push_tag_slot64 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp62
  store i32 %pop_tag61, ptr %push_tag_slot64, align 4
  %sp_inc65 = add i32 %sp62, 1
  store i32 %sp_inc65, ptr %sp, align 4
  %sp66 = load i32, ptr %sp, align 4
  %push_slot67 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp66
  store double 2.000000e+00, ptr %push_slot67, align 8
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
  %sp_dec77 = sub i32 %sp76, 1
  store i32 %sp_dec77, ptr %sp, align 4
  %pop_slot78 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec77
  %pop_val79 = load double, ptr %pop_slot78, align 8
  %pop_tag_slot80 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec77
  %pop_tag81 = load i32, ptr %pop_tag_slot80, align 4
  %append_list_id82 = fptoui double %pop_val79 to i32
  %list_length_ptr83 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id82
  %list_len84 = load i32, ptr %list_length_ptr83, align 4
  %capacity_list_id85 = fptoui double %pop_val79 to i32
  %list_capacity_ptr86 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id85
  %list_capacity87 = load i32, ptr %list_capacity_ptr86, align 4
  %list_needs_growth88 = icmp uge i32 %list_len84, %list_capacity87
  br i1 %list_needs_growth88, label %list_grow89, label %list_grow_after90

list_grow89:                                      ; preds = %list_grow_after
  %list_capacity_doubled91 = mul i32 %list_capacity87, 2
  %list_required_capacity92 = add i32 %list_len84, 1
  %list_doubled_enough93 = icmp uge i32 %list_capacity_doubled91, %list_required_capacity92
  %list_new_capacity94 = select i1 %list_doubled_enough93, i32 %list_capacity_doubled91, i32 %list_required_capacity92
  %list_value_bytes95 = mul i32 %list_new_capacity94, 8
  %list_tag_bytes96 = mul i32 %list_new_capacity94, 4
  %list_value_base_slot97 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id85
  %list_tag_base_slot98 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id85
  %old_list_values99 = load ptr, ptr %list_value_base_slot97, align 8
  %old_list_tags100 = load ptr, ptr %list_tag_base_slot98, align 8
  %new_list_values101 = call ptr @realloc(ptr %old_list_values99, i32 %list_value_bytes95)
  %new_list_tags102 = call ptr @realloc(ptr %old_list_tags100, i32 %list_tag_bytes96)
  store ptr %new_list_values101, ptr %list_value_base_slot97, align 8
  store ptr %new_list_tags102, ptr %list_tag_base_slot98, align 8
  store i32 %list_new_capacity94, ptr %list_capacity_ptr86, align 4
  br label %list_grow_after90

list_grow_after90:                                ; preds = %list_grow89, %list_grow_after
  %list_store_id103 = fptoui double %pop_val79 to i32
  %list_value_base_slot104 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id103
  %list_value_base105 = load ptr, ptr %list_value_base_slot104, align 8
  %list_value_ptr106 = getelementptr inbounds double, ptr %list_value_base105, i32 %list_len84
  %list_tag_base_slot107 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id103
  %list_tag_base108 = load ptr, ptr %list_tag_base_slot107, align 8
  %list_tag_ptr109 = getelementptr inbounds i32, ptr %list_tag_base108, i32 %list_len84
  store double %pop_val73, ptr %list_value_ptr106, align 8
  store i32 %pop_tag75, ptr %list_tag_ptr109, align 4
  %list_len_inc110 = add i32 %list_len84, 1
  store i32 %list_len_inc110, ptr %list_length_ptr83, align 4
  %sp111 = load i32, ptr %sp, align 4
  %push_slot112 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp111
  store double 0.000000e+00, ptr %push_slot112, align 8
  %push_tag_slot113 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp111
  store i32 0, ptr %push_tag_slot113, align 4
  %sp_inc114 = add i32 %sp111, 1
  store i32 %sp_inc114, ptr %sp, align 4
  %sp115 = load i32, ptr %sp, align 4
  %sp_dec116 = sub i32 %sp115, 1
  store i32 %sp_dec116, ptr %sp, align 4
  %pop_slot117 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec116
  %pop_val118 = load double, ptr %pop_slot117, align 8
  %pop_tag_slot119 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec116
  %pop_tag120 = load i32, ptr %pop_tag_slot119, align 4
  %load_var121 = load double, ptr %items_ptr, align 8
  %load_tag122 = load i32, ptr %items_tag_ptr, align 4
  %sp123 = load i32, ptr %sp, align 4
  %push_slot124 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp123
  store double %load_var121, ptr %push_slot124, align 8
  %push_tag_slot125 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp123
  store i32 %load_tag122, ptr %push_tag_slot125, align 4
  %sp_inc126 = add i32 %sp123, 1
  store i32 %sp_inc126, ptr %sp, align 4
  %sp127 = load i32, ptr %sp, align 4
  %sp_dec128 = sub i32 %sp127, 1
  store i32 %sp_dec128, ptr %sp, align 4
  %pop_slot129 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec128
  %pop_val130 = load double, ptr %pop_slot129, align 8
  %pop_tag_slot131 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec128
  %pop_tag132 = load i32, ptr %pop_tag_slot131, align 4
  %sp133 = load i32, ptr %sp, align 4
  %push_slot134 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp133
  store double %pop_val130, ptr %push_slot134, align 8
  %push_tag_slot135 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp133
  store i32 %pop_tag132, ptr %push_tag_slot135, align 4
  %sp_inc136 = add i32 %sp133, 1
  store i32 %sp_inc136, ptr %sp, align 4
  %sp137 = load i32, ptr %sp, align 4
  %push_slot138 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp137
  store double 3.000000e+00, ptr %push_slot138, align 8
  %push_tag_slot139 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp137
  store i32 0, ptr %push_tag_slot139, align 4
  %sp_inc140 = add i32 %sp137, 1
  store i32 %sp_inc140, ptr %sp, align 4
  %sp141 = load i32, ptr %sp, align 4
  %sp_dec142 = sub i32 %sp141, 1
  store i32 %sp_dec142, ptr %sp, align 4
  %pop_slot143 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec142
  %pop_val144 = load double, ptr %pop_slot143, align 8
  %pop_tag_slot145 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec142
  %pop_tag146 = load i32, ptr %pop_tag_slot145, align 4
  %sp147 = load i32, ptr %sp, align 4
  %sp_dec148 = sub i32 %sp147, 1
  store i32 %sp_dec148, ptr %sp, align 4
  %pop_slot149 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec148
  %pop_val150 = load double, ptr %pop_slot149, align 8
  %pop_tag_slot151 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec148
  %pop_tag152 = load i32, ptr %pop_tag_slot151, align 4
  %append_list_id153 = fptoui double %pop_val150 to i32
  %list_length_ptr154 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id153
  %list_len155 = load i32, ptr %list_length_ptr154, align 4
  %capacity_list_id156 = fptoui double %pop_val150 to i32
  %list_capacity_ptr157 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id156
  %list_capacity158 = load i32, ptr %list_capacity_ptr157, align 4
  %list_needs_growth159 = icmp uge i32 %list_len155, %list_capacity158
  br i1 %list_needs_growth159, label %list_grow160, label %list_grow_after161

list_grow160:                                     ; preds = %list_grow_after90
  %list_capacity_doubled162 = mul i32 %list_capacity158, 2
  %list_required_capacity163 = add i32 %list_len155, 1
  %list_doubled_enough164 = icmp uge i32 %list_capacity_doubled162, %list_required_capacity163
  %list_new_capacity165 = select i1 %list_doubled_enough164, i32 %list_capacity_doubled162, i32 %list_required_capacity163
  %list_value_bytes166 = mul i32 %list_new_capacity165, 8
  %list_tag_bytes167 = mul i32 %list_new_capacity165, 4
  %list_value_base_slot168 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id156
  %list_tag_base_slot169 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id156
  %old_list_values170 = load ptr, ptr %list_value_base_slot168, align 8
  %old_list_tags171 = load ptr, ptr %list_tag_base_slot169, align 8
  %new_list_values172 = call ptr @realloc(ptr %old_list_values170, i32 %list_value_bytes166)
  %new_list_tags173 = call ptr @realloc(ptr %old_list_tags171, i32 %list_tag_bytes167)
  store ptr %new_list_values172, ptr %list_value_base_slot168, align 8
  store ptr %new_list_tags173, ptr %list_tag_base_slot169, align 8
  store i32 %list_new_capacity165, ptr %list_capacity_ptr157, align 4
  br label %list_grow_after161

list_grow_after161:                               ; preds = %list_grow160, %list_grow_after90
  %list_store_id174 = fptoui double %pop_val150 to i32
  %list_value_base_slot175 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id174
  %list_value_base176 = load ptr, ptr %list_value_base_slot175, align 8
  %list_value_ptr177 = getelementptr inbounds double, ptr %list_value_base176, i32 %list_len155
  %list_tag_base_slot178 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id174
  %list_tag_base179 = load ptr, ptr %list_tag_base_slot178, align 8
  %list_tag_ptr180 = getelementptr inbounds i32, ptr %list_tag_base179, i32 %list_len155
  store double %pop_val144, ptr %list_value_ptr177, align 8
  store i32 %pop_tag146, ptr %list_tag_ptr180, align 4
  %list_len_inc181 = add i32 %list_len155, 1
  store i32 %list_len_inc181, ptr %list_length_ptr154, align 4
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
  %load_var192 = load double, ptr %items_ptr, align 8
  %load_tag193 = load i32, ptr %items_tag_ptr, align 4
  %sp194 = load i32, ptr %sp, align 4
  %push_slot195 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp194
  store double %load_var192, ptr %push_slot195, align 8
  %push_tag_slot196 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp194
  store i32 %load_tag193, ptr %push_tag_slot196, align 4
  %sp_inc197 = add i32 %sp194, 1
  store i32 %sp_inc197, ptr %sp, align 4
  %sp198 = load i32, ptr %sp, align 4
  %sp_dec199 = sub i32 %sp198, 1
  store i32 %sp_dec199, ptr %sp, align 4
  %pop_slot200 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec199
  %pop_val201 = load double, ptr %pop_slot200, align 8
  %pop_tag_slot202 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec199
  %pop_tag203 = load i32, ptr %pop_tag_slot202, align 4
  %is_bool = icmp eq i32 %pop_tag203, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %list_grow_after161
  %bool_true = fcmp one double %pop_val201, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val201 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val201 to i32
  %list_length_ptr204 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len205 = load i32, ptr %list_length_ptr204, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val201 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val201 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val201)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp217 = load i32, ptr %sp, align 4
  %push_slot218 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp217
  store double 0.000000e+00, ptr %push_slot218, align 8
  %push_tag_slot219 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp217
  store i32 0, ptr %push_tag_slot219, align 4
  %sp_inc220 = add i32 %sp217, 1
  store i32 %sp_inc220, ptr %sp, align 4
  %sp221 = load i32, ptr %sp, align 4
  %sp_dec222 = sub i32 %sp221, 1
  store i32 %sp_dec222, ptr %sp, align 4
  %pop_slot223 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec222
  %pop_val224 = load double, ptr %pop_slot223, align 8
  %pop_tag_slot225 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec222
  %pop_tag226 = load i32, ptr %pop_tag_slot225, align 4
  %load_var227 = load double, ptr %items_ptr, align 8
  %load_tag228 = load i32, ptr %items_tag_ptr, align 4
  %sp229 = load i32, ptr %sp, align 4
  %push_slot230 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp229
  store double %load_var227, ptr %push_slot230, align 8
  %push_tag_slot231 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp229
  store i32 %load_tag228, ptr %push_tag_slot231, align 4
  %sp_inc232 = add i32 %sp229, 1
  store i32 %sp_inc232, ptr %sp, align 4
  %sp233 = load i32, ptr %sp, align 4
  %sp_dec234 = sub i32 %sp233, 1
  store i32 %sp_dec234, ptr %sp, align 4
  %pop_slot235 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec234
  %pop_val236 = load double, ptr %pop_slot235, align 8
  %pop_tag_slot237 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec234
  %pop_tag238 = load i32, ptr %pop_tag_slot237, align 4
  %sp239 = load i32, ptr %sp, align 4
  %push_slot240 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp239
  store double %pop_val236, ptr %push_slot240, align 8
  %push_tag_slot241 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp239
  store i32 %pop_tag238, ptr %push_tag_slot241, align 4
  %sp_inc242 = add i32 %sp239, 1
  store i32 %sp_inc242, ptr %sp, align 4
  %sp243 = load i32, ptr %sp, align 4
  %sp_dec244 = sub i32 %sp243, 1
  store i32 %sp_dec244, ptr %sp, align 4
  %pop_slot245 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec244
  %pop_val246 = load double, ptr %pop_slot245, align 8
  %pop_tag_slot247 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec244
  %pop_tag248 = load i32, ptr %pop_tag_slot247, align 4
  %pop_list_id = fptoui double %pop_val246 to i32
  %list_length_ptr249 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %pop_list_id
  %list_len250 = load i32, ptr %list_length_ptr249, align 4
  %pop_index = sub i32 %list_len250, 1
  %list_load_id251 = fptoui double %pop_val246 to i32
  %list_value_base_slot252 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id251
  %list_value_base253 = load ptr, ptr %list_value_base_slot252, align 8
  %list_value_ptr254 = getelementptr inbounds double, ptr %list_value_base253, i32 %pop_index
  %list_tag_base_slot255 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id251
  %list_tag_base256 = load ptr, ptr %list_tag_base_slot255, align 8
  %list_tag_ptr257 = getelementptr inbounds i32, ptr %list_tag_base256, i32 %pop_index
  %list_value258 = load double, ptr %list_value_ptr254, align 8
  %list_tag259 = load i32, ptr %list_tag_ptr257, align 4
  store i32 %pop_index, ptr %list_length_ptr249, align 4
  %sp260 = load i32, ptr %sp, align 4
  %push_slot261 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp260
  store double %list_value258, ptr %push_slot261, align 8
  %push_tag_slot262 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp260
  store i32 %list_tag259, ptr %push_tag_slot262, align 4
  %sp_inc263 = add i32 %sp260, 1
  store i32 %sp_inc263, ptr %sp, align 4
  %sp264 = load i32, ptr %sp, align 4
  %sp_dec265 = sub i32 %sp264, 1
  store i32 %sp_dec265, ptr %sp, align 4
  %pop_slot266 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec265
  %pop_val267 = load double, ptr %pop_slot266, align 8
  %pop_tag_slot268 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec265
  %pop_tag269 = load i32, ptr %pop_tag_slot268, align 4
  store double %pop_val267, ptr %last_ptr, align 8
  store i32 %pop_tag269, ptr %last_tag_ptr, align 4
  %load_var270 = load double, ptr %last_ptr, align 8
  %load_tag271 = load i32, ptr %last_tag_ptr, align 4
  %sp272 = load i32, ptr %sp, align 4
  %push_slot273 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp272
  store double %load_var270, ptr %push_slot273, align 8
  %push_tag_slot274 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp272
  store i32 %load_tag271, ptr %push_tag_slot274, align 4
  %sp_inc275 = add i32 %sp272, 1
  store i32 %sp_inc275, ptr %sp, align 4
  %sp276 = load i32, ptr %sp, align 4
  %sp_dec277 = sub i32 %sp276, 1
  store i32 %sp_dec277, ptr %sp, align 4
  %pop_slot278 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec277
  %pop_val279 = load double, ptr %pop_slot278, align 8
  %pop_tag_slot280 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec277
  %pop_tag281 = load i32, ptr %pop_tag_slot280, align 4
  %is_bool288 = icmp eq i32 %pop_tag281, 1
  br i1 %is_bool288, label %print_bool282, label %print_dispatch_non_bool289

print_dispatch_non_bool:                          ; preds = %list_grow_after161
  %is_list = icmp eq i32 %pop_tag203, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag203, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag203, 4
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
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len205
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index206 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index206, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val201 to i32
  %list_value_base_slot207 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base208 = load ptr, ptr %list_value_base_slot207, align 8
  %list_value_ptr209 = getelementptr inbounds double, ptr %list_value_base208, i32 %print_list_index206
  %list_tag_base_slot210 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base211 = load ptr, ptr %list_tag_base_slot210, align 8
  %list_tag_ptr212 = getelementptr inbounds i32, ptr %list_tag_base211, i32 %print_list_index206
  %list_value = load double, ptr %list_value_ptr209, align 8
  %list_tag = load i32, ptr %list_tag_ptr212, align 4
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
  %print_dict_index213 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index213, 0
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
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index213
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index213
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index213
  %print_dict_value214 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index213
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call215 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call216 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value214)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_bool282:                                    ; preds = %print_after
  %bool_true295 = fcmp one double %pop_val279, 0.000000e+00
  br i1 %bool_true295, label %print_true296, label %print_false297

print_string283:                                  ; preds = %print_dispatch_non_dict293
  %string_id300 = fptoui double %pop_val279 to i32
  switch i32 %string_id300, label %print_string_default301 [
  ]

print_list284:                                    ; preds = %print_dispatch_non_bool289
  %print_list_open302 = call i32 (ptr, ...) @printf(ptr @list_open.5)
  %list_len_id303 = fptoui double %pop_val279 to i32
  %list_length_ptr304 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id303
  %list_len305 = load i32, ptr %list_length_ptr304, align 4
  %print_list_i306 = alloca i32, align 4
  store i32 0, ptr %print_list_i306, align 4
  br label %print_list_cond307

print_dict285:                                    ; preds = %print_dispatch_non_list291
  %print_dict_open330 = call i32 (ptr, ...) @printf(ptr @dict_open.9)
  %dict_len_id331 = fptoui double %pop_val279 to i32
  %dict_length_ptr332 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id331
  %dict_len333 = load i32, ptr %dict_length_ptr332, align 4
  %print_dict_id334 = fptoui double %pop_val279 to i32
  %print_dict_i335 = alloca i32, align 4
  store i32 0, ptr %print_dict_i335, align 4
  br label %print_dict_cond336

print_number286:                                  ; preds = %print_dispatch_non_dict293
  %print_number_call368 = call i32 (ptr, ...) @printf(ptr @fmt_print.15, double %pop_val279)
  br label %print_after287

print_after287:                                   ; preds = %print_number286, %print_dict_after338, %print_list_after309, %print_string_default301, %print_false297, %print_true296
  %sp369 = load i32, ptr %sp, align 4
  %push_slot370 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp369
  store double 0.000000e+00, ptr %push_slot370, align 8
  %push_tag_slot371 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp369
  store i32 0, ptr %push_tag_slot371, align 4
  %sp_inc372 = add i32 %sp369, 1
  store i32 %sp_inc372, ptr %sp, align 4
  %sp373 = load i32, ptr %sp, align 4
  %sp_dec374 = sub i32 %sp373, 1
  store i32 %sp_dec374, ptr %sp, align 4
  %pop_slot375 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec374
  %pop_val376 = load double, ptr %pop_slot375, align 8
  %pop_tag_slot377 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec374
  %pop_tag378 = load i32, ptr %pop_tag_slot377, align 4
  %load_var379 = load double, ptr %items_ptr, align 8
  %load_tag380 = load i32, ptr %items_tag_ptr, align 4
  %sp381 = load i32, ptr %sp, align 4
  %push_slot382 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp381
  store double %load_var379, ptr %push_slot382, align 8
  %push_tag_slot383 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp381
  store i32 %load_tag380, ptr %push_tag_slot383, align 4
  %sp_inc384 = add i32 %sp381, 1
  store i32 %sp_inc384, ptr %sp, align 4
  %sp385 = load i32, ptr %sp, align 4
  %sp_dec386 = sub i32 %sp385, 1
  store i32 %sp_dec386, ptr %sp, align 4
  %pop_slot387 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec386
  %pop_val388 = load double, ptr %pop_slot387, align 8
  %pop_tag_slot389 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec386
  %pop_tag390 = load i32, ptr %pop_tag_slot389, align 4
  %is_bool397 = icmp eq i32 %pop_tag390, 1
  br i1 %is_bool397, label %print_bool391, label %print_dispatch_non_bool398

print_dispatch_non_bool289:                       ; preds = %print_after
  %is_list290 = icmp eq i32 %pop_tag281, 5
  br i1 %is_list290, label %print_list284, label %print_dispatch_non_list291

print_dispatch_non_list291:                       ; preds = %print_dispatch_non_bool289
  %is_dict292 = icmp eq i32 %pop_tag281, 6
  br i1 %is_dict292, label %print_dict285, label %print_dispatch_non_dict293

print_dispatch_non_dict293:                       ; preds = %print_dispatch_non_list291
  %is_string294 = icmp eq i32 %pop_tag281, 4
  br i1 %is_string294, label %print_string283, label %print_number286

print_true296:                                    ; preds = %print_bool282
  %print_true_call298 = call i32 (ptr, ...) @printf(ptr @true_text.3)
  br label %print_after287

print_false297:                                   ; preds = %print_bool282
  %print_false_call299 = call i32 (ptr, ...) @printf(ptr @false_text.4)
  br label %print_after287

print_string_default301:                          ; preds = %print_string283
  br label %print_after287

print_list_cond307:                               ; preds = %print_list_value315, %print_list284
  %print_list_index310 = load i32, ptr %print_list_i306, align 4
  %print_list_keep_going311 = icmp ult i32 %print_list_index310, %list_len305
  br i1 %print_list_keep_going311, label %print_list_body308, label %print_list_after309

print_list_body308:                               ; preds = %print_list_cond307
  %print_list_index312 = load i32, ptr %print_list_i306, align 4
  %print_list_is_first313 = icmp eq i32 %print_list_index312, 0
  br i1 %print_list_is_first313, label %print_list_value315, label %print_list_comma314

print_list_after309:                              ; preds = %print_list_cond307
  %print_list_close329 = call i32 (ptr, ...) @printf(ptr @list_close.8)
  br label %print_after287

print_list_comma314:                              ; preds = %print_list_body308
  %print_list_comma_call316 = call i32 (ptr, ...) @printf(ptr @list_comma.6)
  br label %print_list_value315

print_list_value315:                              ; preds = %print_list_comma314, %print_list_body308
  %list_load_id317 = fptoui double %pop_val279 to i32
  %list_value_base_slot318 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id317
  %list_value_base319 = load ptr, ptr %list_value_base_slot318, align 8
  %list_value_ptr320 = getelementptr inbounds double, ptr %list_value_base319, i32 %print_list_index312
  %list_tag_base_slot321 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id317
  %list_tag_base322 = load ptr, ptr %list_tag_base_slot321, align 8
  %list_tag_ptr323 = getelementptr inbounds i32, ptr %list_tag_base322, i32 %print_list_index312
  %list_value324 = load double, ptr %list_value_ptr320, align 8
  %list_tag325 = load i32, ptr %list_tag_ptr323, align 4
  %print_inline_number_call326 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.7, double %list_value324)
  %print_list_current327 = load i32, ptr %print_list_i306, align 4
  %print_list_next328 = add i32 %print_list_current327, 1
  store i32 %print_list_next328, ptr %print_list_i306, align 4
  br label %print_list_cond307

print_dict_cond336:                               ; preds = %print_dict_value344, %print_dict285
  %print_dict_index339 = load i32, ptr %print_dict_i335, align 4
  %print_dict_keep_going340 = icmp ult i32 %print_dict_index339, %dict_len333
  br i1 %print_dict_keep_going340, label %print_dict_body337, label %print_dict_after338

print_dict_body337:                               ; preds = %print_dict_cond336
  %print_dict_index341 = load i32, ptr %print_dict_i335, align 4
  %print_dict_is_first342 = icmp eq i32 %print_dict_index341, 0
  br i1 %print_dict_is_first342, label %print_dict_value344, label %print_dict_comma343

print_dict_after338:                              ; preds = %print_dict_cond336
  %print_dict_close367 = call i32 (ptr, ...) @printf(ptr @dict_close.14)
  br label %print_after287

print_dict_comma343:                              ; preds = %print_dict_body337
  %print_dict_comma_call345 = call i32 (ptr, ...) @printf(ptr @dict_comma.10)
  br label %print_dict_value344

print_dict_value344:                              ; preds = %print_dict_comma343, %print_dict_body337
  %dict_key_values_slot346 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id334
  %dict_key_values_base347 = load ptr, ptr %dict_key_values_slot346, align 8
  %dict_key_value_ptr348 = getelementptr inbounds double, ptr %dict_key_values_base347, i32 %print_dict_index341
  %print_dict_key349 = load double, ptr %dict_key_value_ptr348, align 8
  %dict_key_tags_slot350 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id334
  %dict_key_tags_base351 = load ptr, ptr %dict_key_tags_slot350, align 8
  %dict_key_tag_ptr352 = getelementptr inbounds i32, ptr %dict_key_tags_base351, i32 %print_dict_index341
  %print_dict_key_tag353 = load i32, ptr %dict_key_tag_ptr352, align 4
  %dict_values_slot354 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id334
  %dict_values_base355 = load ptr, ptr %dict_values_slot354, align 8
  %dict_value_ptr356 = getelementptr inbounds double, ptr %dict_values_base355, i32 %print_dict_index341
  %print_dict_value357 = load double, ptr %dict_value_ptr356, align 8
  %dict_value_tags_slot358 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id334
  %dict_value_tags_base359 = load ptr, ptr %dict_value_tags_slot358, align 8
  %dict_value_tag_ptr360 = getelementptr inbounds i32, ptr %dict_value_tags_base359, i32 %print_dict_index341
  %print_dict_value_tag361 = load i32, ptr %dict_value_tag_ptr360, align 4
  %print_inline_number_call362 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.11, double %print_dict_key349)
  %print_dict_colon363 = call i32 (ptr, ...) @printf(ptr @dict_colon.12)
  %print_inline_number_call364 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.13, double %print_dict_value357)
  %print_dict_current365 = load i32, ptr %print_dict_i335, align 4
  %print_dict_next366 = add i32 %print_dict_current365, 1
  store i32 %print_dict_next366, ptr %print_dict_i335, align 4
  br label %print_dict_cond336

print_bool391:                                    ; preds = %print_after287
  %bool_true404 = fcmp one double %pop_val388, 0.000000e+00
  br i1 %bool_true404, label %print_true405, label %print_false406

print_string392:                                  ; preds = %print_dispatch_non_dict402
  %string_id409 = fptoui double %pop_val388 to i32
  switch i32 %string_id409, label %print_string_default410 [
  ]

print_list393:                                    ; preds = %print_dispatch_non_bool398
  %print_list_open411 = call i32 (ptr, ...) @printf(ptr @list_open.18)
  %list_len_id412 = fptoui double %pop_val388 to i32
  %list_length_ptr413 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id412
  %list_len414 = load i32, ptr %list_length_ptr413, align 4
  %print_list_i415 = alloca i32, align 4
  store i32 0, ptr %print_list_i415, align 4
  br label %print_list_cond416

print_dict394:                                    ; preds = %print_dispatch_non_list400
  %print_dict_open439 = call i32 (ptr, ...) @printf(ptr @dict_open.22)
  %dict_len_id440 = fptoui double %pop_val388 to i32
  %dict_length_ptr441 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id440
  %dict_len442 = load i32, ptr %dict_length_ptr441, align 4
  %print_dict_id443 = fptoui double %pop_val388 to i32
  %print_dict_i444 = alloca i32, align 4
  store i32 0, ptr %print_dict_i444, align 4
  br label %print_dict_cond445

print_number395:                                  ; preds = %print_dispatch_non_dict402
  %print_number_call477 = call i32 (ptr, ...) @printf(ptr @fmt_print.28, double %pop_val388)
  br label %print_after396

print_after396:                                   ; preds = %print_number395, %print_dict_after447, %print_list_after418, %print_string_default410, %print_false406, %print_true405
  %sp478 = load i32, ptr %sp, align 4
  %push_slot479 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp478
  store double 0.000000e+00, ptr %push_slot479, align 8
  %push_tag_slot480 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp478
  store i32 0, ptr %push_tag_slot480, align 4
  %sp_inc481 = add i32 %sp478, 1
  store i32 %sp_inc481, ptr %sp, align 4
  %sp482 = load i32, ptr %sp, align 4
  %sp_dec483 = sub i32 %sp482, 1
  store i32 %sp_dec483, ptr %sp, align 4
  %pop_slot484 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec483
  %pop_val485 = load double, ptr %pop_slot484, align 8
  %pop_tag_slot486 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec483
  %pop_tag487 = load i32, ptr %pop_tag_slot486, align 4
  %load_var488 = load double, ptr %items_ptr, align 8
  %load_tag489 = load i32, ptr %items_tag_ptr, align 4
  %sp490 = load i32, ptr %sp, align 4
  %push_slot491 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp490
  store double %load_var488, ptr %push_slot491, align 8
  %push_tag_slot492 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp490
  store i32 %load_tag489, ptr %push_tag_slot492, align 4
  %sp_inc493 = add i32 %sp490, 1
  store i32 %sp_inc493, ptr %sp, align 4
  %sp494 = load i32, ptr %sp, align 4
  %sp_dec495 = sub i32 %sp494, 1
  store i32 %sp_dec495, ptr %sp, align 4
  %pop_slot496 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec495
  %pop_val497 = load double, ptr %pop_slot496, align 8
  %pop_tag_slot498 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec495
  %pop_tag499 = load i32, ptr %pop_tag_slot498, align 4
  %sp500 = load i32, ptr %sp, align 4
  %push_slot501 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp500
  store double %pop_val497, ptr %push_slot501, align 8
  %push_tag_slot502 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp500
  store i32 %pop_tag499, ptr %push_tag_slot502, align 4
  %sp_inc503 = add i32 %sp500, 1
  store i32 %sp_inc503, ptr %sp, align 4
  %sp504 = load i32, ptr %sp, align 4
  %push_slot505 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp504
  store double 7.000000e+00, ptr %push_slot505, align 8
  %push_tag_slot506 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp504
  store i32 0, ptr %push_tag_slot506, align 4
  %sp_inc507 = add i32 %sp504, 1
  store i32 %sp_inc507, ptr %sp, align 4
  %sp508 = load i32, ptr %sp, align 4
  %sp_dec509 = sub i32 %sp508, 1
  store i32 %sp_dec509, ptr %sp, align 4
  %pop_slot510 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec509
  %pop_val511 = load double, ptr %pop_slot510, align 8
  %pop_tag_slot512 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec509
  %pop_tag513 = load i32, ptr %pop_tag_slot512, align 4
  %sp514 = load i32, ptr %sp, align 4
  %sp_dec515 = sub i32 %sp514, 1
  store i32 %sp_dec515, ptr %sp, align 4
  %pop_slot516 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec515
  %pop_val517 = load double, ptr %pop_slot516, align 8
  %pop_tag_slot518 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec515
  %pop_tag519 = load i32, ptr %pop_tag_slot518, align 4
  %append_list_id520 = fptoui double %pop_val517 to i32
  %list_length_ptr521 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id520
  %list_len522 = load i32, ptr %list_length_ptr521, align 4
  %capacity_list_id523 = fptoui double %pop_val517 to i32
  %list_capacity_ptr524 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id523
  %list_capacity525 = load i32, ptr %list_capacity_ptr524, align 4
  %list_needs_growth526 = icmp uge i32 %list_len522, %list_capacity525
  br i1 %list_needs_growth526, label %list_grow527, label %list_grow_after528

print_dispatch_non_bool398:                       ; preds = %print_after287
  %is_list399 = icmp eq i32 %pop_tag390, 5
  br i1 %is_list399, label %print_list393, label %print_dispatch_non_list400

print_dispatch_non_list400:                       ; preds = %print_dispatch_non_bool398
  %is_dict401 = icmp eq i32 %pop_tag390, 6
  br i1 %is_dict401, label %print_dict394, label %print_dispatch_non_dict402

print_dispatch_non_dict402:                       ; preds = %print_dispatch_non_list400
  %is_string403 = icmp eq i32 %pop_tag390, 4
  br i1 %is_string403, label %print_string392, label %print_number395

print_true405:                                    ; preds = %print_bool391
  %print_true_call407 = call i32 (ptr, ...) @printf(ptr @true_text.16)
  br label %print_after396

print_false406:                                   ; preds = %print_bool391
  %print_false_call408 = call i32 (ptr, ...) @printf(ptr @false_text.17)
  br label %print_after396

print_string_default410:                          ; preds = %print_string392
  br label %print_after396

print_list_cond416:                               ; preds = %print_list_value424, %print_list393
  %print_list_index419 = load i32, ptr %print_list_i415, align 4
  %print_list_keep_going420 = icmp ult i32 %print_list_index419, %list_len414
  br i1 %print_list_keep_going420, label %print_list_body417, label %print_list_after418

print_list_body417:                               ; preds = %print_list_cond416
  %print_list_index421 = load i32, ptr %print_list_i415, align 4
  %print_list_is_first422 = icmp eq i32 %print_list_index421, 0
  br i1 %print_list_is_first422, label %print_list_value424, label %print_list_comma423

print_list_after418:                              ; preds = %print_list_cond416
  %print_list_close438 = call i32 (ptr, ...) @printf(ptr @list_close.21)
  br label %print_after396

print_list_comma423:                              ; preds = %print_list_body417
  %print_list_comma_call425 = call i32 (ptr, ...) @printf(ptr @list_comma.19)
  br label %print_list_value424

print_list_value424:                              ; preds = %print_list_comma423, %print_list_body417
  %list_load_id426 = fptoui double %pop_val388 to i32
  %list_value_base_slot427 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id426
  %list_value_base428 = load ptr, ptr %list_value_base_slot427, align 8
  %list_value_ptr429 = getelementptr inbounds double, ptr %list_value_base428, i32 %print_list_index421
  %list_tag_base_slot430 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id426
  %list_tag_base431 = load ptr, ptr %list_tag_base_slot430, align 8
  %list_tag_ptr432 = getelementptr inbounds i32, ptr %list_tag_base431, i32 %print_list_index421
  %list_value433 = load double, ptr %list_value_ptr429, align 8
  %list_tag434 = load i32, ptr %list_tag_ptr432, align 4
  %print_inline_number_call435 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.20, double %list_value433)
  %print_list_current436 = load i32, ptr %print_list_i415, align 4
  %print_list_next437 = add i32 %print_list_current436, 1
  store i32 %print_list_next437, ptr %print_list_i415, align 4
  br label %print_list_cond416

print_dict_cond445:                               ; preds = %print_dict_value453, %print_dict394
  %print_dict_index448 = load i32, ptr %print_dict_i444, align 4
  %print_dict_keep_going449 = icmp ult i32 %print_dict_index448, %dict_len442
  br i1 %print_dict_keep_going449, label %print_dict_body446, label %print_dict_after447

print_dict_body446:                               ; preds = %print_dict_cond445
  %print_dict_index450 = load i32, ptr %print_dict_i444, align 4
  %print_dict_is_first451 = icmp eq i32 %print_dict_index450, 0
  br i1 %print_dict_is_first451, label %print_dict_value453, label %print_dict_comma452

print_dict_after447:                              ; preds = %print_dict_cond445
  %print_dict_close476 = call i32 (ptr, ...) @printf(ptr @dict_close.27)
  br label %print_after396

print_dict_comma452:                              ; preds = %print_dict_body446
  %print_dict_comma_call454 = call i32 (ptr, ...) @printf(ptr @dict_comma.23)
  br label %print_dict_value453

print_dict_value453:                              ; preds = %print_dict_comma452, %print_dict_body446
  %dict_key_values_slot455 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id443
  %dict_key_values_base456 = load ptr, ptr %dict_key_values_slot455, align 8
  %dict_key_value_ptr457 = getelementptr inbounds double, ptr %dict_key_values_base456, i32 %print_dict_index450
  %print_dict_key458 = load double, ptr %dict_key_value_ptr457, align 8
  %dict_key_tags_slot459 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id443
  %dict_key_tags_base460 = load ptr, ptr %dict_key_tags_slot459, align 8
  %dict_key_tag_ptr461 = getelementptr inbounds i32, ptr %dict_key_tags_base460, i32 %print_dict_index450
  %print_dict_key_tag462 = load i32, ptr %dict_key_tag_ptr461, align 4
  %dict_values_slot463 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id443
  %dict_values_base464 = load ptr, ptr %dict_values_slot463, align 8
  %dict_value_ptr465 = getelementptr inbounds double, ptr %dict_values_base464, i32 %print_dict_index450
  %print_dict_value466 = load double, ptr %dict_value_ptr465, align 8
  %dict_value_tags_slot467 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id443
  %dict_value_tags_base468 = load ptr, ptr %dict_value_tags_slot467, align 8
  %dict_value_tag_ptr469 = getelementptr inbounds i32, ptr %dict_value_tags_base468, i32 %print_dict_index450
  %print_dict_value_tag470 = load i32, ptr %dict_value_tag_ptr469, align 4
  %print_inline_number_call471 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.24, double %print_dict_key458)
  %print_dict_colon472 = call i32 (ptr, ...) @printf(ptr @dict_colon.25)
  %print_inline_number_call473 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.26, double %print_dict_value466)
  %print_dict_current474 = load i32, ptr %print_dict_i444, align 4
  %print_dict_next475 = add i32 %print_dict_current474, 1
  store i32 %print_dict_next475, ptr %print_dict_i444, align 4
  br label %print_dict_cond445

list_grow527:                                     ; preds = %print_after396
  %list_capacity_doubled529 = mul i32 %list_capacity525, 2
  %list_required_capacity530 = add i32 %list_len522, 1
  %list_doubled_enough531 = icmp uge i32 %list_capacity_doubled529, %list_required_capacity530
  %list_new_capacity532 = select i1 %list_doubled_enough531, i32 %list_capacity_doubled529, i32 %list_required_capacity530
  %list_value_bytes533 = mul i32 %list_new_capacity532, 8
  %list_tag_bytes534 = mul i32 %list_new_capacity532, 4
  %list_value_base_slot535 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id523
  %list_tag_base_slot536 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id523
  %old_list_values537 = load ptr, ptr %list_value_base_slot535, align 8
  %old_list_tags538 = load ptr, ptr %list_tag_base_slot536, align 8
  %new_list_values539 = call ptr @realloc(ptr %old_list_values537, i32 %list_value_bytes533)
  %new_list_tags540 = call ptr @realloc(ptr %old_list_tags538, i32 %list_tag_bytes534)
  store ptr %new_list_values539, ptr %list_value_base_slot535, align 8
  store ptr %new_list_tags540, ptr %list_tag_base_slot536, align 8
  store i32 %list_new_capacity532, ptr %list_capacity_ptr524, align 4
  br label %list_grow_after528

list_grow_after528:                               ; preds = %list_grow527, %print_after396
  %list_store_id541 = fptoui double %pop_val517 to i32
  %list_value_base_slot542 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id541
  %list_value_base543 = load ptr, ptr %list_value_base_slot542, align 8
  %list_value_ptr544 = getelementptr inbounds double, ptr %list_value_base543, i32 %list_len522
  %list_tag_base_slot545 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id541
  %list_tag_base546 = load ptr, ptr %list_tag_base_slot545, align 8
  %list_tag_ptr547 = getelementptr inbounds i32, ptr %list_tag_base546, i32 %list_len522
  store double %pop_val511, ptr %list_value_ptr544, align 8
  store i32 %pop_tag513, ptr %list_tag_ptr547, align 4
  %list_len_inc548 = add i32 %list_len522, 1
  store i32 %list_len_inc548, ptr %list_length_ptr521, align 4
  %sp549 = load i32, ptr %sp, align 4
  %push_slot550 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp549
  store double 0.000000e+00, ptr %push_slot550, align 8
  %push_tag_slot551 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp549
  store i32 0, ptr %push_tag_slot551, align 4
  %sp_inc552 = add i32 %sp549, 1
  store i32 %sp_inc552, ptr %sp, align 4
  %sp553 = load i32, ptr %sp, align 4
  %sp_dec554 = sub i32 %sp553, 1
  store i32 %sp_dec554, ptr %sp, align 4
  %pop_slot555 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec554
  %pop_val556 = load double, ptr %pop_slot555, align 8
  %pop_tag_slot557 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec554
  %pop_tag558 = load i32, ptr %pop_tag_slot557, align 4
  %load_var559 = load double, ptr %items_ptr, align 8
  %load_tag560 = load i32, ptr %items_tag_ptr, align 4
  %sp561 = load i32, ptr %sp, align 4
  %push_slot562 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp561
  store double %load_var559, ptr %push_slot562, align 8
  %push_tag_slot563 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp561
  store i32 %load_tag560, ptr %push_tag_slot563, align 4
  %sp_inc564 = add i32 %sp561, 1
  store i32 %sp_inc564, ptr %sp, align 4
  %sp565 = load i32, ptr %sp, align 4
  %sp_dec566 = sub i32 %sp565, 1
  store i32 %sp_dec566, ptr %sp, align 4
  %pop_slot567 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec566
  %pop_val568 = load double, ptr %pop_slot567, align 8
  %pop_tag_slot569 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec566
  %pop_tag570 = load i32, ptr %pop_tag_slot569, align 4
  %sp571 = load i32, ptr %sp, align 4
  %push_slot572 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp571
  store double %pop_val568, ptr %push_slot572, align 8
  %push_tag_slot573 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp571
  store i32 %pop_tag570, ptr %push_tag_slot573, align 4
  %sp_inc574 = add i32 %sp571, 1
  store i32 %sp_inc574, ptr %sp, align 4
  %sp575 = load i32, ptr %sp, align 4
  %push_slot576 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp575
  store double 8.000000e+00, ptr %push_slot576, align 8
  %push_tag_slot577 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp575
  store i32 0, ptr %push_tag_slot577, align 4
  %sp_inc578 = add i32 %sp575, 1
  store i32 %sp_inc578, ptr %sp, align 4
  %sp579 = load i32, ptr %sp, align 4
  %sp_dec580 = sub i32 %sp579, 1
  store i32 %sp_dec580, ptr %sp, align 4
  %pop_slot581 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec580
  %pop_val582 = load double, ptr %pop_slot581, align 8
  %pop_tag_slot583 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec580
  %pop_tag584 = load i32, ptr %pop_tag_slot583, align 4
  %sp585 = load i32, ptr %sp, align 4
  %sp_dec586 = sub i32 %sp585, 1
  store i32 %sp_dec586, ptr %sp, align 4
  %pop_slot587 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec586
  %pop_val588 = load double, ptr %pop_slot587, align 8
  %pop_tag_slot589 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec586
  %pop_tag590 = load i32, ptr %pop_tag_slot589, align 4
  %append_list_id591 = fptoui double %pop_val588 to i32
  %list_length_ptr592 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id591
  %list_len593 = load i32, ptr %list_length_ptr592, align 4
  %capacity_list_id594 = fptoui double %pop_val588 to i32
  %list_capacity_ptr595 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id594
  %list_capacity596 = load i32, ptr %list_capacity_ptr595, align 4
  %list_needs_growth597 = icmp uge i32 %list_len593, %list_capacity596
  br i1 %list_needs_growth597, label %list_grow598, label %list_grow_after599

list_grow598:                                     ; preds = %list_grow_after528
  %list_capacity_doubled600 = mul i32 %list_capacity596, 2
  %list_required_capacity601 = add i32 %list_len593, 1
  %list_doubled_enough602 = icmp uge i32 %list_capacity_doubled600, %list_required_capacity601
  %list_new_capacity603 = select i1 %list_doubled_enough602, i32 %list_capacity_doubled600, i32 %list_required_capacity601
  %list_value_bytes604 = mul i32 %list_new_capacity603, 8
  %list_tag_bytes605 = mul i32 %list_new_capacity603, 4
  %list_value_base_slot606 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id594
  %list_tag_base_slot607 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id594
  %old_list_values608 = load ptr, ptr %list_value_base_slot606, align 8
  %old_list_tags609 = load ptr, ptr %list_tag_base_slot607, align 8
  %new_list_values610 = call ptr @realloc(ptr %old_list_values608, i32 %list_value_bytes604)
  %new_list_tags611 = call ptr @realloc(ptr %old_list_tags609, i32 %list_tag_bytes605)
  store ptr %new_list_values610, ptr %list_value_base_slot606, align 8
  store ptr %new_list_tags611, ptr %list_tag_base_slot607, align 8
  store i32 %list_new_capacity603, ptr %list_capacity_ptr595, align 4
  br label %list_grow_after599

list_grow_after599:                               ; preds = %list_grow598, %list_grow_after528
  %list_store_id612 = fptoui double %pop_val588 to i32
  %list_value_base_slot613 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id612
  %list_value_base614 = load ptr, ptr %list_value_base_slot613, align 8
  %list_value_ptr615 = getelementptr inbounds double, ptr %list_value_base614, i32 %list_len593
  %list_tag_base_slot616 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id612
  %list_tag_base617 = load ptr, ptr %list_tag_base_slot616, align 8
  %list_tag_ptr618 = getelementptr inbounds i32, ptr %list_tag_base617, i32 %list_len593
  store double %pop_val582, ptr %list_value_ptr615, align 8
  store i32 %pop_tag584, ptr %list_tag_ptr618, align 4
  %list_len_inc619 = add i32 %list_len593, 1
  store i32 %list_len_inc619, ptr %list_length_ptr592, align 4
  %sp620 = load i32, ptr %sp, align 4
  %push_slot621 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp620
  store double 0.000000e+00, ptr %push_slot621, align 8
  %push_tag_slot622 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp620
  store i32 0, ptr %push_tag_slot622, align 4
  %sp_inc623 = add i32 %sp620, 1
  store i32 %sp_inc623, ptr %sp, align 4
  %sp624 = load i32, ptr %sp, align 4
  %sp_dec625 = sub i32 %sp624, 1
  store i32 %sp_dec625, ptr %sp, align 4
  %pop_slot626 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec625
  %pop_val627 = load double, ptr %pop_slot626, align 8
  %pop_tag_slot628 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec625
  %pop_tag629 = load i32, ptr %pop_tag_slot628, align 4
  %load_var630 = load double, ptr %items_ptr, align 8
  %load_tag631 = load i32, ptr %items_tag_ptr, align 4
  %sp632 = load i32, ptr %sp, align 4
  %push_slot633 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp632
  store double %load_var630, ptr %push_slot633, align 8
  %push_tag_slot634 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp632
  store i32 %load_tag631, ptr %push_tag_slot634, align 4
  %sp_inc635 = add i32 %sp632, 1
  store i32 %sp_inc635, ptr %sp, align 4
  %sp636 = load i32, ptr %sp, align 4
  %sp_dec637 = sub i32 %sp636, 1
  store i32 %sp_dec637, ptr %sp, align 4
  %pop_slot638 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec637
  %pop_val639 = load double, ptr %pop_slot638, align 8
  %pop_tag_slot640 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec637
  %pop_tag641 = load i32, ptr %pop_tag_slot640, align 4
  %is_bool648 = icmp eq i32 %pop_tag641, 1
  br i1 %is_bool648, label %print_bool642, label %print_dispatch_non_bool649

print_bool642:                                    ; preds = %list_grow_after599
  %bool_true655 = fcmp one double %pop_val639, 0.000000e+00
  br i1 %bool_true655, label %print_true656, label %print_false657

print_string643:                                  ; preds = %print_dispatch_non_dict653
  %string_id660 = fptoui double %pop_val639 to i32
  switch i32 %string_id660, label %print_string_default661 [
  ]

print_list644:                                    ; preds = %print_dispatch_non_bool649
  %print_list_open662 = call i32 (ptr, ...) @printf(ptr @list_open.31)
  %list_len_id663 = fptoui double %pop_val639 to i32
  %list_length_ptr664 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id663
  %list_len665 = load i32, ptr %list_length_ptr664, align 4
  %print_list_i666 = alloca i32, align 4
  store i32 0, ptr %print_list_i666, align 4
  br label %print_list_cond667

print_dict645:                                    ; preds = %print_dispatch_non_list651
  %print_dict_open690 = call i32 (ptr, ...) @printf(ptr @dict_open.35)
  %dict_len_id691 = fptoui double %pop_val639 to i32
  %dict_length_ptr692 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id691
  %dict_len693 = load i32, ptr %dict_length_ptr692, align 4
  %print_dict_id694 = fptoui double %pop_val639 to i32
  %print_dict_i695 = alloca i32, align 4
  store i32 0, ptr %print_dict_i695, align 4
  br label %print_dict_cond696

print_number646:                                  ; preds = %print_dispatch_non_dict653
  %print_number_call728 = call i32 (ptr, ...) @printf(ptr @fmt_print.41, double %pop_val639)
  br label %print_after647

print_after647:                                   ; preds = %print_number646, %print_dict_after698, %print_list_after669, %print_string_default661, %print_false657, %print_true656
  %sp729 = load i32, ptr %sp, align 4
  %push_slot730 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp729
  store double 0.000000e+00, ptr %push_slot730, align 8
  %push_tag_slot731 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp729
  store i32 0, ptr %push_tag_slot731, align 4
  %sp_inc732 = add i32 %sp729, 1
  store i32 %sp_inc732, ptr %sp, align 4
  %sp733 = load i32, ptr %sp, align 4
  %sp_dec734 = sub i32 %sp733, 1
  store i32 %sp_dec734, ptr %sp, align 4
  %pop_slot735 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec734
  %pop_val736 = load double, ptr %pop_slot735, align 8
  %pop_tag_slot737 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec734
  %pop_tag738 = load i32, ptr %pop_tag_slot737, align 4
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

print_dispatch_non_bool649:                       ; preds = %list_grow_after599
  %is_list650 = icmp eq i32 %pop_tag641, 5
  br i1 %is_list650, label %print_list644, label %print_dispatch_non_list651

print_dispatch_non_list651:                       ; preds = %print_dispatch_non_bool649
  %is_dict652 = icmp eq i32 %pop_tag641, 6
  br i1 %is_dict652, label %print_dict645, label %print_dispatch_non_dict653

print_dispatch_non_dict653:                       ; preds = %print_dispatch_non_list651
  %is_string654 = icmp eq i32 %pop_tag641, 4
  br i1 %is_string654, label %print_string643, label %print_number646

print_true656:                                    ; preds = %print_bool642
  %print_true_call658 = call i32 (ptr, ...) @printf(ptr @true_text.29)
  br label %print_after647

print_false657:                                   ; preds = %print_bool642
  %print_false_call659 = call i32 (ptr, ...) @printf(ptr @false_text.30)
  br label %print_after647

print_string_default661:                          ; preds = %print_string643
  br label %print_after647

print_list_cond667:                               ; preds = %print_list_value675, %print_list644
  %print_list_index670 = load i32, ptr %print_list_i666, align 4
  %print_list_keep_going671 = icmp ult i32 %print_list_index670, %list_len665
  br i1 %print_list_keep_going671, label %print_list_body668, label %print_list_after669

print_list_body668:                               ; preds = %print_list_cond667
  %print_list_index672 = load i32, ptr %print_list_i666, align 4
  %print_list_is_first673 = icmp eq i32 %print_list_index672, 0
  br i1 %print_list_is_first673, label %print_list_value675, label %print_list_comma674

print_list_after669:                              ; preds = %print_list_cond667
  %print_list_close689 = call i32 (ptr, ...) @printf(ptr @list_close.34)
  br label %print_after647

print_list_comma674:                              ; preds = %print_list_body668
  %print_list_comma_call676 = call i32 (ptr, ...) @printf(ptr @list_comma.32)
  br label %print_list_value675

print_list_value675:                              ; preds = %print_list_comma674, %print_list_body668
  %list_load_id677 = fptoui double %pop_val639 to i32
  %list_value_base_slot678 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id677
  %list_value_base679 = load ptr, ptr %list_value_base_slot678, align 8
  %list_value_ptr680 = getelementptr inbounds double, ptr %list_value_base679, i32 %print_list_index672
  %list_tag_base_slot681 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id677
  %list_tag_base682 = load ptr, ptr %list_tag_base_slot681, align 8
  %list_tag_ptr683 = getelementptr inbounds i32, ptr %list_tag_base682, i32 %print_list_index672
  %list_value684 = load double, ptr %list_value_ptr680, align 8
  %list_tag685 = load i32, ptr %list_tag_ptr683, align 4
  %print_inline_number_call686 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.33, double %list_value684)
  %print_list_current687 = load i32, ptr %print_list_i666, align 4
  %print_list_next688 = add i32 %print_list_current687, 1
  store i32 %print_list_next688, ptr %print_list_i666, align 4
  br label %print_list_cond667

print_dict_cond696:                               ; preds = %print_dict_value704, %print_dict645
  %print_dict_index699 = load i32, ptr %print_dict_i695, align 4
  %print_dict_keep_going700 = icmp ult i32 %print_dict_index699, %dict_len693
  br i1 %print_dict_keep_going700, label %print_dict_body697, label %print_dict_after698

print_dict_body697:                               ; preds = %print_dict_cond696
  %print_dict_index701 = load i32, ptr %print_dict_i695, align 4
  %print_dict_is_first702 = icmp eq i32 %print_dict_index701, 0
  br i1 %print_dict_is_first702, label %print_dict_value704, label %print_dict_comma703

print_dict_after698:                              ; preds = %print_dict_cond696
  %print_dict_close727 = call i32 (ptr, ...) @printf(ptr @dict_close.40)
  br label %print_after647

print_dict_comma703:                              ; preds = %print_dict_body697
  %print_dict_comma_call705 = call i32 (ptr, ...) @printf(ptr @dict_comma.36)
  br label %print_dict_value704

print_dict_value704:                              ; preds = %print_dict_comma703, %print_dict_body697
  %dict_key_values_slot706 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id694
  %dict_key_values_base707 = load ptr, ptr %dict_key_values_slot706, align 8
  %dict_key_value_ptr708 = getelementptr inbounds double, ptr %dict_key_values_base707, i32 %print_dict_index701
  %print_dict_key709 = load double, ptr %dict_key_value_ptr708, align 8
  %dict_key_tags_slot710 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id694
  %dict_key_tags_base711 = load ptr, ptr %dict_key_tags_slot710, align 8
  %dict_key_tag_ptr712 = getelementptr inbounds i32, ptr %dict_key_tags_base711, i32 %print_dict_index701
  %print_dict_key_tag713 = load i32, ptr %dict_key_tag_ptr712, align 4
  %dict_values_slot714 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id694
  %dict_values_base715 = load ptr, ptr %dict_values_slot714, align 8
  %dict_value_ptr716 = getelementptr inbounds double, ptr %dict_values_base715, i32 %print_dict_index701
  %print_dict_value717 = load double, ptr %dict_value_ptr716, align 8
  %dict_value_tags_slot718 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id694
  %dict_value_tags_base719 = load ptr, ptr %dict_value_tags_slot718, align 8
  %dict_value_tag_ptr720 = getelementptr inbounds i32, ptr %dict_value_tags_base719, i32 %print_dict_index701
  %print_dict_value_tag721 = load i32, ptr %dict_value_tag_ptr720, align 4
  %print_inline_number_call722 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.37, double %print_dict_key709)
  %print_dict_colon723 = call i32 (ptr, ...) @printf(ptr @dict_colon.38)
  %print_inline_number_call724 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.39, double %print_dict_value717)
  %print_dict_current725 = load i32, ptr %print_dict_i695, align 4
  %print_dict_next726 = add i32 %print_dict_current725, 1
  store i32 %print_dict_next726, ptr %print_dict_i695, align 4
  br label %print_dict_cond696

list_free_cond:                                   ; preds = %list_free_body, %print_after647
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index739 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot740 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index739
  %list_value_base741 = load ptr, ptr %list_value_base_slot740, align 8
  %list_tag_base_slot742 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index739
  %list_tag_base743 = load ptr, ptr %list_tag_base_slot742, align 8
  call void @free(ptr %list_value_base741)
  call void @free(ptr %list_tag_base743)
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
  %dict_free_index744 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot745 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index744
  %dict_key_values_base746 = load ptr, ptr %dict_key_values_slot745, align 8
  %dict_key_tags_slot747 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index744
  %dict_key_tags_base748 = load ptr, ptr %dict_key_tags_slot747, align 8
  %dict_values_slot749 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index744
  %dict_values_base750 = load ptr, ptr %dict_values_slot749, align 8
  %dict_value_tags_slot751 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index744
  %dict_value_tags_base752 = load ptr, ptr %dict_value_tags_slot751, align 8
  call void @free(ptr %dict_key_values_base746)
  call void @free(ptr %dict_key_tags_base748)
  call void @free(ptr %dict_values_base750)
  call void @free(ptr %dict_value_tags_base752)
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
