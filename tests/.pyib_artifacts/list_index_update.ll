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
  %list_id3 = load i32, ptr %next_list_id, align 4
  %next_list_id4 = add i32 %list_id3, 1
  store i32 %next_list_id4, ptr %next_list_id, align 4
  %list_length_ptr5 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id3
  store i32 0, ptr %list_length_ptr5, align 4
  %list_capacity_ptr6 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %list_id3
  store i32 8, ptr %list_capacity_ptr6, align 4
  %list_values_alloc7 = call ptr @malloc(i32 64)
  %list_tags_alloc8 = call ptr @malloc(i32 32)
  %list_value_base_slot9 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_id3
  %list_tag_base_slot10 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_id3
  store ptr %list_values_alloc7, ptr %list_value_base_slot9, align 8
  store ptr %list_tags_alloc8, ptr %list_tag_base_slot10, align 8
  %const_list_id_f64 = uitofp i32 %list_id3 to double
  %append_list_id = fptoui double %const_list_id_f64 to i32
  %list_length_ptr11 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id
  %list_len = load i32, ptr %list_length_ptr11, align 4
  %capacity_list_id = fptoui double %const_list_id_f64 to i32
  %list_capacity_ptr12 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id
  %list_capacity = load i32, ptr %list_capacity_ptr12, align 4
  %list_needs_growth = icmp uge i32 %list_len, %list_capacity
  br i1 %list_needs_growth, label %list_grow, label %list_grow_after

b96:                                              ; preds = %print_after596, %print_after276
  %sp550 = load i32, ptr %sp, align 4
  %sp_dec551 = sub i32 %sp550, 1
  store i32 %sp_dec551, ptr %sp, align 4
  %pop_slot552 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec551
  %pop_val553 = load double, ptr %pop_slot552, align 8
  %pop_tag_slot554 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec551
  %pop_tag555 = load i32, ptr %pop_tag_slot554, align 4
  %iter_current = load double, ptr %iter96_current, align 8
  %iter_end = load double, ptr %iter96_end, align 8
  %iter_has_next = fcmp olt double %iter_current, %iter_end
  br i1 %iter_has_next, label %for96_yield, label %b120

b100:                                             ; preds = %iter_yield_after
  %sp573 = load i32, ptr %sp, align 4
  %sp_dec574 = sub i32 %sp573, 1
  store i32 %sp_dec574, ptr %sp, align 4
  %pop_slot575 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec574
  %pop_val576 = load double, ptr %pop_slot575, align 8
  %pop_tag_slot577 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec574
  %pop_tag578 = load i32, ptr %pop_tag_slot577, align 4
  store double %pop_val576, ptr %n_ptr, align 8
  store i32 %pop_tag578, ptr %n_tag_ptr, align 4
  %load_var579 = load double, ptr %n_ptr, align 8
  %load_tag580 = load i32, ptr %n_tag_ptr, align 4
  %sp581 = load i32, ptr %sp, align 4
  %push_slot582 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp581
  store double %load_var579, ptr %push_slot582, align 8
  %push_tag_slot583 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp581
  store i32 %load_tag580, ptr %push_tag_slot583, align 4
  %sp_inc584 = add i32 %sp581, 1
  store i32 %sp_inc584, ptr %sp, align 4
  %sp585 = load i32, ptr %sp, align 4
  %sp_dec586 = sub i32 %sp585, 1
  store i32 %sp_dec586, ptr %sp, align 4
  %pop_slot587 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec586
  %pop_val588 = load double, ptr %pop_slot587, align 8
  %pop_tag_slot589 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec586
  %pop_tag590 = load i32, ptr %pop_tag_slot589, align 4
  %is_bool597 = icmp eq i32 %pop_tag590, 1
  br i1 %is_bool597, label %print_bool591, label %print_dispatch_non_bool598

b120:                                             ; preds = %b96
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

list_grow:                                        ; preds = %b0
  %list_capacity_doubled = mul i32 %list_capacity, 2
  %list_required_capacity = add i32 %list_len, 1
  %list_doubled_enough = icmp uge i32 %list_capacity_doubled, %list_required_capacity
  %list_new_capacity = select i1 %list_doubled_enough, i32 %list_capacity_doubled, i32 %list_required_capacity
  %list_value_bytes = mul i32 %list_new_capacity, 8
  %list_tag_bytes = mul i32 %list_new_capacity, 4
  %list_value_base_slot13 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id
  %list_tag_base_slot14 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id
  %old_list_values = load ptr, ptr %list_value_base_slot13, align 8
  %old_list_tags = load ptr, ptr %list_tag_base_slot14, align 8
  %new_list_values = call ptr @realloc(ptr %old_list_values, i32 %list_value_bytes)
  %new_list_tags = call ptr @realloc(ptr %old_list_tags, i32 %list_tag_bytes)
  store ptr %new_list_values, ptr %list_value_base_slot13, align 8
  store ptr %new_list_tags, ptr %list_tag_base_slot14, align 8
  store i32 %list_new_capacity, ptr %list_capacity_ptr12, align 4
  br label %list_grow_after

list_grow_after:                                  ; preds = %list_grow, %b0
  %list_store_id = fptoui double %const_list_id_f64 to i32
  %list_value_base_slot15 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id
  %list_value_base = load ptr, ptr %list_value_base_slot15, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %list_len
  %list_tag_base_slot16 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot16, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %list_len
  store double 1.000000e+01, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr11, align 4
  %append_list_id17 = fptoui double %const_list_id_f64 to i32
  %list_length_ptr18 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id17
  %list_len19 = load i32, ptr %list_length_ptr18, align 4
  %capacity_list_id20 = fptoui double %const_list_id_f64 to i32
  %list_capacity_ptr21 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id20
  %list_capacity22 = load i32, ptr %list_capacity_ptr21, align 4
  %list_needs_growth23 = icmp uge i32 %list_len19, %list_capacity22
  br i1 %list_needs_growth23, label %list_grow24, label %list_grow_after25

list_grow24:                                      ; preds = %list_grow_after
  %list_capacity_doubled26 = mul i32 %list_capacity22, 2
  %list_required_capacity27 = add i32 %list_len19, 1
  %list_doubled_enough28 = icmp uge i32 %list_capacity_doubled26, %list_required_capacity27
  %list_new_capacity29 = select i1 %list_doubled_enough28, i32 %list_capacity_doubled26, i32 %list_required_capacity27
  %list_value_bytes30 = mul i32 %list_new_capacity29, 8
  %list_tag_bytes31 = mul i32 %list_new_capacity29, 4
  %list_value_base_slot32 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id20
  %list_tag_base_slot33 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id20
  %old_list_values34 = load ptr, ptr %list_value_base_slot32, align 8
  %old_list_tags35 = load ptr, ptr %list_tag_base_slot33, align 8
  %new_list_values36 = call ptr @realloc(ptr %old_list_values34, i32 %list_value_bytes30)
  %new_list_tags37 = call ptr @realloc(ptr %old_list_tags35, i32 %list_tag_bytes31)
  store ptr %new_list_values36, ptr %list_value_base_slot32, align 8
  store ptr %new_list_tags37, ptr %list_tag_base_slot33, align 8
  store i32 %list_new_capacity29, ptr %list_capacity_ptr21, align 4
  br label %list_grow_after25

list_grow_after25:                                ; preds = %list_grow24, %list_grow_after
  %list_store_id38 = fptoui double %const_list_id_f64 to i32
  %list_value_base_slot39 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id38
  %list_value_base40 = load ptr, ptr %list_value_base_slot39, align 8
  %list_value_ptr41 = getelementptr inbounds double, ptr %list_value_base40, i32 %list_len19
  %list_tag_base_slot42 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id38
  %list_tag_base43 = load ptr, ptr %list_tag_base_slot42, align 8
  %list_tag_ptr44 = getelementptr inbounds i32, ptr %list_tag_base43, i32 %list_len19
  store double 2.000000e+01, ptr %list_value_ptr41, align 8
  store i32 0, ptr %list_tag_ptr44, align 4
  %list_len_inc45 = add i32 %list_len19, 1
  store i32 %list_len_inc45, ptr %list_length_ptr18, align 4
  %append_list_id46 = fptoui double %const_list_id_f64 to i32
  %list_length_ptr47 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id46
  %list_len48 = load i32, ptr %list_length_ptr47, align 4
  %capacity_list_id49 = fptoui double %const_list_id_f64 to i32
  %list_capacity_ptr50 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id49
  %list_capacity51 = load i32, ptr %list_capacity_ptr50, align 4
  %list_needs_growth52 = icmp uge i32 %list_len48, %list_capacity51
  br i1 %list_needs_growth52, label %list_grow53, label %list_grow_after54

list_grow53:                                      ; preds = %list_grow_after25
  %list_capacity_doubled55 = mul i32 %list_capacity51, 2
  %list_required_capacity56 = add i32 %list_len48, 1
  %list_doubled_enough57 = icmp uge i32 %list_capacity_doubled55, %list_required_capacity56
  %list_new_capacity58 = select i1 %list_doubled_enough57, i32 %list_capacity_doubled55, i32 %list_required_capacity56
  %list_value_bytes59 = mul i32 %list_new_capacity58, 8
  %list_tag_bytes60 = mul i32 %list_new_capacity58, 4
  %list_value_base_slot61 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id49
  %list_tag_base_slot62 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id49
  %old_list_values63 = load ptr, ptr %list_value_base_slot61, align 8
  %old_list_tags64 = load ptr, ptr %list_tag_base_slot62, align 8
  %new_list_values65 = call ptr @realloc(ptr %old_list_values63, i32 %list_value_bytes59)
  %new_list_tags66 = call ptr @realloc(ptr %old_list_tags64, i32 %list_tag_bytes60)
  store ptr %new_list_values65, ptr %list_value_base_slot61, align 8
  store ptr %new_list_tags66, ptr %list_tag_base_slot62, align 8
  store i32 %list_new_capacity58, ptr %list_capacity_ptr50, align 4
  br label %list_grow_after54

list_grow_after54:                                ; preds = %list_grow53, %list_grow_after25
  %list_store_id67 = fptoui double %const_list_id_f64 to i32
  %list_value_base_slot68 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id67
  %list_value_base69 = load ptr, ptr %list_value_base_slot68, align 8
  %list_value_ptr70 = getelementptr inbounds double, ptr %list_value_base69, i32 %list_len48
  %list_tag_base_slot71 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id67
  %list_tag_base72 = load ptr, ptr %list_tag_base_slot71, align 8
  %list_tag_ptr73 = getelementptr inbounds i32, ptr %list_tag_base72, i32 %list_len48
  store double 3.000000e+01, ptr %list_value_ptr70, align 8
  store i32 0, ptr %list_tag_ptr73, align 4
  %list_len_inc74 = add i32 %list_len48, 1
  store i32 %list_len_inc74, ptr %list_length_ptr47, align 4
  %append_list_id75 = fptoui double %const_list_id_f64 to i32
  %list_length_ptr76 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id75
  %list_len77 = load i32, ptr %list_length_ptr76, align 4
  %capacity_list_id78 = fptoui double %const_list_id_f64 to i32
  %list_capacity_ptr79 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id78
  %list_capacity80 = load i32, ptr %list_capacity_ptr79, align 4
  %list_needs_growth81 = icmp uge i32 %list_len77, %list_capacity80
  br i1 %list_needs_growth81, label %list_grow82, label %list_grow_after83

list_grow82:                                      ; preds = %list_grow_after54
  %list_capacity_doubled84 = mul i32 %list_capacity80, 2
  %list_required_capacity85 = add i32 %list_len77, 1
  %list_doubled_enough86 = icmp uge i32 %list_capacity_doubled84, %list_required_capacity85
  %list_new_capacity87 = select i1 %list_doubled_enough86, i32 %list_capacity_doubled84, i32 %list_required_capacity85
  %list_value_bytes88 = mul i32 %list_new_capacity87, 8
  %list_tag_bytes89 = mul i32 %list_new_capacity87, 4
  %list_value_base_slot90 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id78
  %list_tag_base_slot91 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id78
  %old_list_values92 = load ptr, ptr %list_value_base_slot90, align 8
  %old_list_tags93 = load ptr, ptr %list_tag_base_slot91, align 8
  %new_list_values94 = call ptr @realloc(ptr %old_list_values92, i32 %list_value_bytes88)
  %new_list_tags95 = call ptr @realloc(ptr %old_list_tags93, i32 %list_tag_bytes89)
  store ptr %new_list_values94, ptr %list_value_base_slot90, align 8
  store ptr %new_list_tags95, ptr %list_tag_base_slot91, align 8
  store i32 %list_new_capacity87, ptr %list_capacity_ptr79, align 4
  br label %list_grow_after83

list_grow_after83:                                ; preds = %list_grow82, %list_grow_after54
  %list_store_id96 = fptoui double %const_list_id_f64 to i32
  %list_value_base_slot97 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id96
  %list_value_base98 = load ptr, ptr %list_value_base_slot97, align 8
  %list_value_ptr99 = getelementptr inbounds double, ptr %list_value_base98, i32 %list_len77
  %list_tag_base_slot100 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id96
  %list_tag_base101 = load ptr, ptr %list_tag_base_slot100, align 8
  %list_tag_ptr102 = getelementptr inbounds i32, ptr %list_tag_base101, i32 %list_len77
  store double 4.000000e+01, ptr %list_value_ptr99, align 8
  store i32 0, ptr %list_tag_ptr102, align 4
  %list_len_inc103 = add i32 %list_len77, 1
  store i32 %list_len_inc103, ptr %list_length_ptr76, align 4
  %sp104 = load i32, ptr %sp, align 4
  %push_slot105 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp104
  store double %const_list_id_f64, ptr %push_slot105, align 8
  %push_tag_slot106 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp104
  store i32 5, ptr %push_tag_slot106, align 4
  %sp_inc107 = add i32 %sp104, 1
  store i32 %sp_inc107, ptr %sp, align 4
  %sp108 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp108, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  %sp109 = load i32, ptr %sp, align 4
  %sp_dec110 = sub i32 %sp109, 1
  store i32 %sp_dec110, ptr %sp, align 4
  %pop_slot111 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec110
  %pop_val112 = load double, ptr %pop_slot111, align 8
  %pop_tag_slot113 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec110
  %pop_tag114 = load i32, ptr %pop_tag_slot113, align 4
  %list_len_id = fptoui double %pop_val to i32
  %list_length_ptr115 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len116 = load i32, ptr %list_length_ptr115, align 4
  %list_extend_i = alloca i32, align 4
  store i32 0, ptr %list_extend_i, align 4
  br label %list_extend_cond

list_extend_cond:                                 ; preds = %list_grow_after132, %list_grow_after83
  %list_extend_index = load i32, ptr %list_extend_i, align 4
  %list_extend_keep_going = icmp ult i32 %list_extend_index, %list_len116
  br i1 %list_extend_keep_going, label %list_extend_body, label %list_extend_after

list_extend_body:                                 ; preds = %list_extend_cond
  %list_extend_index117 = load i32, ptr %list_extend_i, align 4
  %list_load_id = fptoui double %pop_val to i32
  %list_value_base_slot118 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base119 = load ptr, ptr %list_value_base_slot118, align 8
  %list_value_ptr120 = getelementptr inbounds double, ptr %list_value_base119, i32 %list_extend_index117
  %list_tag_base_slot121 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base122 = load ptr, ptr %list_tag_base_slot121, align 8
  %list_tag_ptr123 = getelementptr inbounds i32, ptr %list_tag_base122, i32 %list_extend_index117
  %list_value = load double, ptr %list_value_ptr120, align 8
  %list_tag = load i32, ptr %list_tag_ptr123, align 4
  %append_list_id124 = fptoui double %pop_val112 to i32
  %list_length_ptr125 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id124
  %list_len126 = load i32, ptr %list_length_ptr125, align 4
  %capacity_list_id127 = fptoui double %pop_val112 to i32
  %list_capacity_ptr128 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id127
  %list_capacity129 = load i32, ptr %list_capacity_ptr128, align 4
  %list_needs_growth130 = icmp uge i32 %list_len126, %list_capacity129
  br i1 %list_needs_growth130, label %list_grow131, label %list_grow_after132

list_extend_after:                                ; preds = %list_extend_cond
  %sp153 = load i32, ptr %sp, align 4
  %push_slot154 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp153
  store double %pop_val112, ptr %push_slot154, align 8
  %push_tag_slot155 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp153
  store i32 %pop_tag114, ptr %push_tag_slot155, align 4
  %sp_inc156 = add i32 %sp153, 1
  store i32 %sp_inc156, ptr %sp, align 4
  %sp157 = load i32, ptr %sp, align 4
  %sp_dec158 = sub i32 %sp157, 1
  store i32 %sp_dec158, ptr %sp, align 4
  %pop_slot159 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec158
  %pop_val160 = load double, ptr %pop_slot159, align 8
  %pop_tag_slot161 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec158
  %pop_tag162 = load i32, ptr %pop_tag_slot161, align 4
  store double %pop_val160, ptr %nums_ptr, align 8
  store i32 %pop_tag162, ptr %nums_tag_ptr, align 4
  %load_var = load double, ptr %nums_ptr, align 8
  %load_tag = load i32, ptr %nums_tag_ptr, align 4
  %sp163 = load i32, ptr %sp, align 4
  %push_slot164 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp163
  store double %load_var, ptr %push_slot164, align 8
  %push_tag_slot165 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp163
  store i32 %load_tag, ptr %push_tag_slot165, align 4
  %sp_inc166 = add i32 %sp163, 1
  store i32 %sp_inc166, ptr %sp, align 4
  %sp167 = load i32, ptr %sp, align 4
  %push_slot168 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp167
  store double 0.000000e+00, ptr %push_slot168, align 8
  %push_tag_slot169 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp167
  store i32 0, ptr %push_tag_slot169, align 4
  %sp_inc170 = add i32 %sp167, 1
  store i32 %sp_inc170, ptr %sp, align 4
  %sp171 = load i32, ptr %sp, align 4
  %sp_dec172 = sub i32 %sp171, 1
  store i32 %sp_dec172, ptr %sp, align 4
  %pop_slot173 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec172
  %pop_val174 = load double, ptr %pop_slot173, align 8
  %pop_tag_slot175 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec172
  %pop_tag176 = load i32, ptr %pop_tag_slot175, align 4
  %sp177 = load i32, ptr %sp, align 4
  %sp_dec178 = sub i32 %sp177, 1
  store i32 %sp_dec178, ptr %sp, align 4
  %pop_slot179 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec178
  %pop_val180 = load double, ptr %pop_slot179, align 8
  %pop_tag_slot181 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec178
  %pop_tag182 = load i32, ptr %pop_tag_slot181, align 4
  %subscr_index = fptoui double %pop_val174 to i32
  %list_load_id183 = fptoui double %pop_val180 to i32
  %list_value_base_slot184 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id183
  %list_value_base185 = load ptr, ptr %list_value_base_slot184, align 8
  %list_value_ptr186 = getelementptr inbounds double, ptr %list_value_base185, i32 %subscr_index
  %list_tag_base_slot187 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id183
  %list_tag_base188 = load ptr, ptr %list_tag_base_slot187, align 8
  %list_tag_ptr189 = getelementptr inbounds i32, ptr %list_tag_base188, i32 %subscr_index
  %list_value190 = load double, ptr %list_value_ptr186, align 8
  %list_tag191 = load i32, ptr %list_tag_ptr189, align 4
  %sp192 = load i32, ptr %sp, align 4
  %push_slot193 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp192
  store double %list_value190, ptr %push_slot193, align 8
  %push_tag_slot194 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp192
  store i32 %list_tag191, ptr %push_tag_slot194, align 4
  %sp_inc195 = add i32 %sp192, 1
  store i32 %sp_inc195, ptr %sp, align 4
  %sp196 = load i32, ptr %sp, align 4
  %sp_dec197 = sub i32 %sp196, 1
  store i32 %sp_dec197, ptr %sp, align 4
  %pop_slot198 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec197
  %pop_val199 = load double, ptr %pop_slot198, align 8
  %pop_tag_slot200 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec197
  %pop_tag201 = load i32, ptr %pop_tag_slot200, align 4
  %is_bool = icmp eq i32 %pop_tag201, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

list_grow131:                                     ; preds = %list_extend_body
  %list_capacity_doubled133 = mul i32 %list_capacity129, 2
  %list_required_capacity134 = add i32 %list_len126, 1
  %list_doubled_enough135 = icmp uge i32 %list_capacity_doubled133, %list_required_capacity134
  %list_new_capacity136 = select i1 %list_doubled_enough135, i32 %list_capacity_doubled133, i32 %list_required_capacity134
  %list_value_bytes137 = mul i32 %list_new_capacity136, 8
  %list_tag_bytes138 = mul i32 %list_new_capacity136, 4
  %list_value_base_slot139 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id127
  %list_tag_base_slot140 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id127
  %old_list_values141 = load ptr, ptr %list_value_base_slot139, align 8
  %old_list_tags142 = load ptr, ptr %list_tag_base_slot140, align 8
  %new_list_values143 = call ptr @realloc(ptr %old_list_values141, i32 %list_value_bytes137)
  %new_list_tags144 = call ptr @realloc(ptr %old_list_tags142, i32 %list_tag_bytes138)
  store ptr %new_list_values143, ptr %list_value_base_slot139, align 8
  store ptr %new_list_tags144, ptr %list_tag_base_slot140, align 8
  store i32 %list_new_capacity136, ptr %list_capacity_ptr128, align 4
  br label %list_grow_after132

list_grow_after132:                               ; preds = %list_grow131, %list_extend_body
  %list_store_id145 = fptoui double %pop_val112 to i32
  %list_value_base_slot146 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id145
  %list_value_base147 = load ptr, ptr %list_value_base_slot146, align 8
  %list_value_ptr148 = getelementptr inbounds double, ptr %list_value_base147, i32 %list_len126
  %list_tag_base_slot149 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id145
  %list_tag_base150 = load ptr, ptr %list_tag_base_slot149, align 8
  %list_tag_ptr151 = getelementptr inbounds i32, ptr %list_tag_base150, i32 %list_len126
  store double %list_value, ptr %list_value_ptr148, align 8
  store i32 %list_tag, ptr %list_tag_ptr151, align 4
  %list_len_inc152 = add i32 %list_len126, 1
  store i32 %list_len_inc152, ptr %list_length_ptr125, align 4
  %list_extend_current = load i32, ptr %list_extend_i, align 4
  %list_extend_next = add i32 %list_extend_current, 1
  store i32 %list_extend_next, ptr %list_extend_i, align 4
  br label %list_extend_cond

print_bool:                                       ; preds = %list_extend_after
  %bool_true = fcmp one double %pop_val199, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val199 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id202 = fptoui double %pop_val199 to i32
  %list_length_ptr203 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id202
  %list_len204 = load i32, ptr %list_length_ptr203, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val199 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val199 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val199)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp219 = load i32, ptr %sp, align 4
  %push_slot220 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp219
  store double 0.000000e+00, ptr %push_slot220, align 8
  %push_tag_slot221 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp219
  store i32 0, ptr %push_tag_slot221, align 4
  %sp_inc222 = add i32 %sp219, 1
  store i32 %sp_inc222, ptr %sp, align 4
  %sp223 = load i32, ptr %sp, align 4
  %sp_dec224 = sub i32 %sp223, 1
  store i32 %sp_dec224, ptr %sp, align 4
  %pop_slot225 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec224
  %pop_val226 = load double, ptr %pop_slot225, align 8
  %pop_tag_slot227 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec224
  %pop_tag228 = load i32, ptr %pop_tag_slot227, align 4
  %load_var229 = load double, ptr %nums_ptr, align 8
  %load_tag230 = load i32, ptr %nums_tag_ptr, align 4
  %sp231 = load i32, ptr %sp, align 4
  %push_slot232 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp231
  store double %load_var229, ptr %push_slot232, align 8
  %push_tag_slot233 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp231
  store i32 %load_tag230, ptr %push_tag_slot233, align 4
  %sp_inc234 = add i32 %sp231, 1
  store i32 %sp_inc234, ptr %sp, align 4
  %sp235 = load i32, ptr %sp, align 4
  %push_slot236 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp235
  store double 2.000000e+00, ptr %push_slot236, align 8
  %push_tag_slot237 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp235
  store i32 0, ptr %push_tag_slot237, align 4
  %sp_inc238 = add i32 %sp235, 1
  store i32 %sp_inc238, ptr %sp, align 4
  %sp239 = load i32, ptr %sp, align 4
  %sp_dec240 = sub i32 %sp239, 1
  store i32 %sp_dec240, ptr %sp, align 4
  %pop_slot241 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec240
  %pop_val242 = load double, ptr %pop_slot241, align 8
  %pop_tag_slot243 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec240
  %pop_tag244 = load i32, ptr %pop_tag_slot243, align 4
  %sp245 = load i32, ptr %sp, align 4
  %sp_dec246 = sub i32 %sp245, 1
  store i32 %sp_dec246, ptr %sp, align 4
  %pop_slot247 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec246
  %pop_val248 = load double, ptr %pop_slot247, align 8
  %pop_tag_slot249 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec246
  %pop_tag250 = load i32, ptr %pop_tag_slot249, align 4
  %subscr_index251 = fptoui double %pop_val242 to i32
  %list_load_id252 = fptoui double %pop_val248 to i32
  %list_value_base_slot253 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id252
  %list_value_base254 = load ptr, ptr %list_value_base_slot253, align 8
  %list_value_ptr255 = getelementptr inbounds double, ptr %list_value_base254, i32 %subscr_index251
  %list_tag_base_slot256 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id252
  %list_tag_base257 = load ptr, ptr %list_tag_base_slot256, align 8
  %list_tag_ptr258 = getelementptr inbounds i32, ptr %list_tag_base257, i32 %subscr_index251
  %list_value259 = load double, ptr %list_value_ptr255, align 8
  %list_tag260 = load i32, ptr %list_tag_ptr258, align 4
  %sp261 = load i32, ptr %sp, align 4
  %push_slot262 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp261
  store double %list_value259, ptr %push_slot262, align 8
  %push_tag_slot263 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp261
  store i32 %list_tag260, ptr %push_tag_slot263, align 4
  %sp_inc264 = add i32 %sp261, 1
  store i32 %sp_inc264, ptr %sp, align 4
  %sp265 = load i32, ptr %sp, align 4
  %sp_dec266 = sub i32 %sp265, 1
  store i32 %sp_dec266, ptr %sp, align 4
  %pop_slot267 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec266
  %pop_val268 = load double, ptr %pop_slot267, align 8
  %pop_tag_slot269 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec266
  %pop_tag270 = load i32, ptr %pop_tag_slot269, align 4
  %is_bool277 = icmp eq i32 %pop_tag270, 1
  br i1 %is_bool277, label %print_bool271, label %print_dispatch_non_bool278

print_dispatch_non_bool:                          ; preds = %list_extend_after
  %is_list = icmp eq i32 %pop_tag201, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag201, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag201, 4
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
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len204
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index205 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index205, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id206 = fptoui double %pop_val199 to i32
  %list_value_base_slot207 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id206
  %list_value_base208 = load ptr, ptr %list_value_base_slot207, align 8
  %list_value_ptr209 = getelementptr inbounds double, ptr %list_value_base208, i32 %print_list_index205
  %list_tag_base_slot210 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id206
  %list_tag_base211 = load ptr, ptr %list_tag_base_slot210, align 8
  %list_tag_ptr212 = getelementptr inbounds i32, ptr %list_tag_base211, i32 %print_list_index205
  %list_value213 = load double, ptr %list_value_ptr209, align 8
  %list_tag214 = load i32, ptr %list_tag_ptr212, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value213)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict_cond:                                  ; preds = %print_dict_value, %print_dict
  %print_dict_index = load i32, ptr %print_dict_i, align 4
  %print_dict_keep_going = icmp ult i32 %print_dict_index, %dict_len
  br i1 %print_dict_keep_going, label %print_dict_body, label %print_dict_after

print_dict_body:                                  ; preds = %print_dict_cond
  %print_dict_index215 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index215, 0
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
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index215
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index215
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index215
  %print_dict_value216 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index215
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call217 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call218 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value216)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_bool271:                                    ; preds = %print_after
  %bool_true284 = fcmp one double %pop_val268, 0.000000e+00
  br i1 %bool_true284, label %print_true285, label %print_false286

print_string272:                                  ; preds = %print_dispatch_non_dict282
  %string_id289 = fptoui double %pop_val268 to i32
  switch i32 %string_id289, label %print_string_default290 [
  ]

print_list273:                                    ; preds = %print_dispatch_non_bool278
  %print_list_open291 = call i32 (ptr, ...) @printf(ptr @list_open.5)
  %list_len_id292 = fptoui double %pop_val268 to i32
  %list_length_ptr293 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id292
  %list_len294 = load i32, ptr %list_length_ptr293, align 4
  %print_list_i295 = alloca i32, align 4
  store i32 0, ptr %print_list_i295, align 4
  br label %print_list_cond296

print_dict274:                                    ; preds = %print_dispatch_non_list280
  %print_dict_open319 = call i32 (ptr, ...) @printf(ptr @dict_open.9)
  %dict_len_id320 = fptoui double %pop_val268 to i32
  %dict_length_ptr321 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id320
  %dict_len322 = load i32, ptr %dict_length_ptr321, align 4
  %print_dict_id323 = fptoui double %pop_val268 to i32
  %print_dict_i324 = alloca i32, align 4
  store i32 0, ptr %print_dict_i324, align 4
  br label %print_dict_cond325

print_number275:                                  ; preds = %print_dispatch_non_dict282
  %print_number_call357 = call i32 (ptr, ...) @printf(ptr @fmt_print.15, double %pop_val268)
  br label %print_after276

print_after276:                                   ; preds = %print_number275, %print_dict_after327, %print_list_after298, %print_string_default290, %print_false286, %print_true285
  %sp358 = load i32, ptr %sp, align 4
  %push_slot359 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp358
  store double 0.000000e+00, ptr %push_slot359, align 8
  %push_tag_slot360 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp358
  store i32 0, ptr %push_tag_slot360, align 4
  %sp_inc361 = add i32 %sp358, 1
  store i32 %sp_inc361, ptr %sp, align 4
  %sp362 = load i32, ptr %sp, align 4
  %sp_dec363 = sub i32 %sp362, 1
  store i32 %sp_dec363, ptr %sp, align 4
  %pop_slot364 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec363
  %pop_val365 = load double, ptr %pop_slot364, align 8
  %pop_tag_slot366 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec363
  %pop_tag367 = load i32, ptr %pop_tag_slot366, align 4
  %sp368 = load i32, ptr %sp, align 4
  %push_slot369 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp368
  store double 9.900000e+01, ptr %push_slot369, align 8
  %push_tag_slot370 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp368
  store i32 0, ptr %push_tag_slot370, align 4
  %sp_inc371 = add i32 %sp368, 1
  store i32 %sp_inc371, ptr %sp, align 4
  %load_var372 = load double, ptr %nums_ptr, align 8
  %load_tag373 = load i32, ptr %nums_tag_ptr, align 4
  %sp374 = load i32, ptr %sp, align 4
  %push_slot375 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp374
  store double %load_var372, ptr %push_slot375, align 8
  %push_tag_slot376 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp374
  store i32 %load_tag373, ptr %push_tag_slot376, align 4
  %sp_inc377 = add i32 %sp374, 1
  store i32 %sp_inc377, ptr %sp, align 4
  %sp378 = load i32, ptr %sp, align 4
  %push_slot379 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp378
  store double 1.000000e+00, ptr %push_slot379, align 8
  %push_tag_slot380 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp378
  store i32 0, ptr %push_tag_slot380, align 4
  %sp_inc381 = add i32 %sp378, 1
  store i32 %sp_inc381, ptr %sp, align 4
  %sp382 = load i32, ptr %sp, align 4
  %sp_dec383 = sub i32 %sp382, 1
  store i32 %sp_dec383, ptr %sp, align 4
  %pop_slot384 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec383
  %pop_val385 = load double, ptr %pop_slot384, align 8
  %pop_tag_slot386 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec383
  %pop_tag387 = load i32, ptr %pop_tag_slot386, align 4
  %sp388 = load i32, ptr %sp, align 4
  %sp_dec389 = sub i32 %sp388, 1
  store i32 %sp_dec389, ptr %sp, align 4
  %pop_slot390 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec389
  %pop_val391 = load double, ptr %pop_slot390, align 8
  %pop_tag_slot392 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec389
  %pop_tag393 = load i32, ptr %pop_tag_slot392, align 4
  %sp394 = load i32, ptr %sp, align 4
  %sp_dec395 = sub i32 %sp394, 1
  store i32 %sp_dec395, ptr %sp, align 4
  %pop_slot396 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec395
  %pop_val397 = load double, ptr %pop_slot396, align 8
  %pop_tag_slot398 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec395
  %pop_tag399 = load i32, ptr %pop_tag_slot398, align 4
  %store_subscr_index = fptoui double %pop_val385 to i32
  %list_store_id400 = fptoui double %pop_val391 to i32
  %list_value_base_slot401 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id400
  %list_value_base402 = load ptr, ptr %list_value_base_slot401, align 8
  %list_value_ptr403 = getelementptr inbounds double, ptr %list_value_base402, i32 %store_subscr_index
  %list_tag_base_slot404 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id400
  %list_tag_base405 = load ptr, ptr %list_tag_base_slot404, align 8
  %list_tag_ptr406 = getelementptr inbounds i32, ptr %list_tag_base405, i32 %store_subscr_index
  store double %pop_val397, ptr %list_value_ptr403, align 8
  store i32 %pop_tag399, ptr %list_tag_ptr406, align 4
  %load_var407 = load double, ptr %nums_ptr, align 8
  %load_tag408 = load i32, ptr %nums_tag_ptr, align 4
  %sp409 = load i32, ptr %sp, align 4
  %push_slot410 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp409
  store double %load_var407, ptr %push_slot410, align 8
  %push_tag_slot411 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp409
  store i32 %load_tag408, ptr %push_tag_slot411, align 4
  %sp_inc412 = add i32 %sp409, 1
  store i32 %sp_inc412, ptr %sp, align 4
  %sp413 = load i32, ptr %sp, align 4
  %push_slot414 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp413
  store double 0.000000e+00, ptr %push_slot414, align 8
  %push_tag_slot415 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp413
  store i32 0, ptr %push_tag_slot415, align 4
  %sp_inc416 = add i32 %sp413, 1
  store i32 %sp_inc416, ptr %sp, align 4
  %sp417 = load i32, ptr %sp, align 4
  %sp_dec418 = sub i32 %sp417, 1
  store i32 %sp_dec418, ptr %sp, align 4
  %pop_slot419 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec418
  %pop_val420 = load double, ptr %pop_slot419, align 8
  %pop_tag_slot421 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec418
  %pop_tag422 = load i32, ptr %pop_tag_slot421, align 4
  %sp423 = load i32, ptr %sp, align 4
  %sp_dec424 = sub i32 %sp423, 1
  store i32 %sp_dec424, ptr %sp, align 4
  %pop_slot425 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec424
  %pop_val426 = load double, ptr %pop_slot425, align 8
  %pop_tag_slot427 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec424
  %pop_tag428 = load i32, ptr %pop_tag_slot427, align 4
  %subscr_index429 = fptoui double %pop_val420 to i32
  %list_load_id430 = fptoui double %pop_val426 to i32
  %list_value_base_slot431 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id430
  %list_value_base432 = load ptr, ptr %list_value_base_slot431, align 8
  %list_value_ptr433 = getelementptr inbounds double, ptr %list_value_base432, i32 %subscr_index429
  %list_tag_base_slot434 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id430
  %list_tag_base435 = load ptr, ptr %list_tag_base_slot434, align 8
  %list_tag_ptr436 = getelementptr inbounds i32, ptr %list_tag_base435, i32 %subscr_index429
  %list_value437 = load double, ptr %list_value_ptr433, align 8
  %list_tag438 = load i32, ptr %list_tag_ptr436, align 4
  %sp439 = load i32, ptr %sp, align 4
  %push_slot440 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp439
  store double %list_value437, ptr %push_slot440, align 8
  %push_tag_slot441 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp439
  store i32 %list_tag438, ptr %push_tag_slot441, align 4
  %sp_inc442 = add i32 %sp439, 1
  store i32 %sp_inc442, ptr %sp, align 4
  %load_var443 = load double, ptr %nums_ptr, align 8
  %load_tag444 = load i32, ptr %nums_tag_ptr, align 4
  %sp445 = load i32, ptr %sp, align 4
  %push_slot446 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp445
  store double %load_var443, ptr %push_slot446, align 8
  %push_tag_slot447 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp445
  store i32 %load_tag444, ptr %push_tag_slot447, align 4
  %sp_inc448 = add i32 %sp445, 1
  store i32 %sp_inc448, ptr %sp, align 4
  %sp449 = load i32, ptr %sp, align 4
  %push_slot450 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp449
  store double 1.000000e+00, ptr %push_slot450, align 8
  %push_tag_slot451 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp449
  store i32 0, ptr %push_tag_slot451, align 4
  %sp_inc452 = add i32 %sp449, 1
  store i32 %sp_inc452, ptr %sp, align 4
  %sp453 = load i32, ptr %sp, align 4
  %sp_dec454 = sub i32 %sp453, 1
  store i32 %sp_dec454, ptr %sp, align 4
  %pop_slot455 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec454
  %pop_val456 = load double, ptr %pop_slot455, align 8
  %pop_tag_slot457 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec454
  %pop_tag458 = load i32, ptr %pop_tag_slot457, align 4
  %sp459 = load i32, ptr %sp, align 4
  %sp_dec460 = sub i32 %sp459, 1
  store i32 %sp_dec460, ptr %sp, align 4
  %pop_slot461 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec460
  %pop_val462 = load double, ptr %pop_slot461, align 8
  %pop_tag_slot463 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec460
  %pop_tag464 = load i32, ptr %pop_tag_slot463, align 4
  %subscr_index465 = fptoui double %pop_val456 to i32
  %list_load_id466 = fptoui double %pop_val462 to i32
  %list_value_base_slot467 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id466
  %list_value_base468 = load ptr, ptr %list_value_base_slot467, align 8
  %list_value_ptr469 = getelementptr inbounds double, ptr %list_value_base468, i32 %subscr_index465
  %list_tag_base_slot470 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id466
  %list_tag_base471 = load ptr, ptr %list_tag_base_slot470, align 8
  %list_tag_ptr472 = getelementptr inbounds i32, ptr %list_tag_base471, i32 %subscr_index465
  %list_value473 = load double, ptr %list_value_ptr469, align 8
  %list_tag474 = load i32, ptr %list_tag_ptr472, align 4
  %sp475 = load i32, ptr %sp, align 4
  %push_slot476 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp475
  store double %list_value473, ptr %push_slot476, align 8
  %push_tag_slot477 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp475
  store i32 %list_tag474, ptr %push_tag_slot477, align 4
  %sp_inc478 = add i32 %sp475, 1
  store i32 %sp_inc478, ptr %sp, align 4
  %sp479 = load i32, ptr %sp, align 4
  %sp_dec480 = sub i32 %sp479, 1
  store i32 %sp_dec480, ptr %sp, align 4
  %pop_slot481 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec480
  %pop_val482 = load double, ptr %pop_slot481, align 8
  %pop_tag_slot483 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec480
  %pop_tag484 = load i32, ptr %pop_tag_slot483, align 4
  %sp485 = load i32, ptr %sp, align 4
  %sp_dec486 = sub i32 %sp485, 1
  store i32 %sp_dec486, ptr %sp, align 4
  %pop_slot487 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec486
  %pop_val488 = load double, ptr %pop_slot487, align 8
  %pop_tag_slot489 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec486
  %pop_tag490 = load i32, ptr %pop_tag_slot489, align 4
  %fadd = fadd double %pop_val488, %pop_val482
  %sp491 = load i32, ptr %sp, align 4
  %push_slot492 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp491
  store double %fadd, ptr %push_slot492, align 8
  %push_tag_slot493 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp491
  store i32 0, ptr %push_tag_slot493, align 4
  %sp_inc494 = add i32 %sp491, 1
  store i32 %sp_inc494, ptr %sp, align 4
  %load_var495 = load double, ptr %nums_ptr, align 8
  %load_tag496 = load i32, ptr %nums_tag_ptr, align 4
  %sp497 = load i32, ptr %sp, align 4
  %push_slot498 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp497
  store double %load_var495, ptr %push_slot498, align 8
  %push_tag_slot499 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp497
  store i32 %load_tag496, ptr %push_tag_slot499, align 4
  %sp_inc500 = add i32 %sp497, 1
  store i32 %sp_inc500, ptr %sp, align 4
  %sp501 = load i32, ptr %sp, align 4
  %push_slot502 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp501
  store double 3.000000e+00, ptr %push_slot502, align 8
  %push_tag_slot503 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp501
  store i32 0, ptr %push_tag_slot503, align 4
  %sp_inc504 = add i32 %sp501, 1
  store i32 %sp_inc504, ptr %sp, align 4
  %sp505 = load i32, ptr %sp, align 4
  %sp_dec506 = sub i32 %sp505, 1
  store i32 %sp_dec506, ptr %sp, align 4
  %pop_slot507 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec506
  %pop_val508 = load double, ptr %pop_slot507, align 8
  %pop_tag_slot509 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec506
  %pop_tag510 = load i32, ptr %pop_tag_slot509, align 4
  %sp511 = load i32, ptr %sp, align 4
  %sp_dec512 = sub i32 %sp511, 1
  store i32 %sp_dec512, ptr %sp, align 4
  %pop_slot513 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec512
  %pop_val514 = load double, ptr %pop_slot513, align 8
  %pop_tag_slot515 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec512
  %pop_tag516 = load i32, ptr %pop_tag_slot515, align 4
  %sp517 = load i32, ptr %sp, align 4
  %sp_dec518 = sub i32 %sp517, 1
  store i32 %sp_dec518, ptr %sp, align 4
  %pop_slot519 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec518
  %pop_val520 = load double, ptr %pop_slot519, align 8
  %pop_tag_slot521 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec518
  %pop_tag522 = load i32, ptr %pop_tag_slot521, align 4
  %store_subscr_index523 = fptoui double %pop_val508 to i32
  %list_store_id524 = fptoui double %pop_val514 to i32
  %list_value_base_slot525 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id524
  %list_value_base526 = load ptr, ptr %list_value_base_slot525, align 8
  %list_value_ptr527 = getelementptr inbounds double, ptr %list_value_base526, i32 %store_subscr_index523
  %list_tag_base_slot528 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id524
  %list_tag_base529 = load ptr, ptr %list_tag_base_slot528, align 8
  %list_tag_ptr530 = getelementptr inbounds i32, ptr %list_tag_base529, i32 %store_subscr_index523
  store double %pop_val520, ptr %list_value_ptr527, align 8
  store i32 %pop_tag522, ptr %list_tag_ptr530, align 4
  %load_var531 = load double, ptr %nums_ptr, align 8
  %load_tag532 = load i32, ptr %nums_tag_ptr, align 4
  %sp533 = load i32, ptr %sp, align 4
  %push_slot534 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp533
  store double %load_var531, ptr %push_slot534, align 8
  %push_tag_slot535 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp533
  store i32 %load_tag532, ptr %push_tag_slot535, align 4
  %sp_inc536 = add i32 %sp533, 1
  store i32 %sp_inc536, ptr %sp, align 4
  %sp537 = load i32, ptr %sp, align 4
  %sp_dec538 = sub i32 %sp537, 1
  store i32 %sp_dec538, ptr %sp, align 4
  %pop_slot539 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec538
  %pop_val540 = load double, ptr %pop_slot539, align 8
  %pop_tag_slot541 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec538
  %pop_tag542 = load i32, ptr %pop_tag_slot541, align 4
  %iter96_current = alloca double, align 8
  %iter96_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter96_current, align 8
  %list_len_id543 = fptoui double %pop_val540 to i32
  %list_length_ptr544 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id543
  %list_len545 = load i32, ptr %list_length_ptr544, align 4
  %list_iter_len_f64 = uitofp i32 %list_len545 to double
  %iterable_is_list = icmp eq i32 %pop_tag542, 5
  %iter_end_value = select i1 %iterable_is_list, double %list_iter_len_f64, double %pop_val540
  store double %iter_end_value, ptr %iter96_end, align 8
  %sp546 = load i32, ptr %sp, align 4
  %push_slot547 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp546
  store double %pop_val540, ptr %push_slot547, align 8
  %push_tag_slot548 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp546
  store i32 %pop_tag542, ptr %push_tag_slot548, align 4
  %sp_inc549 = add i32 %sp546, 1
  store i32 %sp_inc549, ptr %sp, align 4
  br label %b96

print_dispatch_non_bool278:                       ; preds = %print_after
  %is_list279 = icmp eq i32 %pop_tag270, 5
  br i1 %is_list279, label %print_list273, label %print_dispatch_non_list280

print_dispatch_non_list280:                       ; preds = %print_dispatch_non_bool278
  %is_dict281 = icmp eq i32 %pop_tag270, 6
  br i1 %is_dict281, label %print_dict274, label %print_dispatch_non_dict282

print_dispatch_non_dict282:                       ; preds = %print_dispatch_non_list280
  %is_string283 = icmp eq i32 %pop_tag270, 4
  br i1 %is_string283, label %print_string272, label %print_number275

print_true285:                                    ; preds = %print_bool271
  %print_true_call287 = call i32 (ptr, ...) @printf(ptr @true_text.3)
  br label %print_after276

print_false286:                                   ; preds = %print_bool271
  %print_false_call288 = call i32 (ptr, ...) @printf(ptr @false_text.4)
  br label %print_after276

print_string_default290:                          ; preds = %print_string272
  br label %print_after276

print_list_cond296:                               ; preds = %print_list_value304, %print_list273
  %print_list_index299 = load i32, ptr %print_list_i295, align 4
  %print_list_keep_going300 = icmp ult i32 %print_list_index299, %list_len294
  br i1 %print_list_keep_going300, label %print_list_body297, label %print_list_after298

print_list_body297:                               ; preds = %print_list_cond296
  %print_list_index301 = load i32, ptr %print_list_i295, align 4
  %print_list_is_first302 = icmp eq i32 %print_list_index301, 0
  br i1 %print_list_is_first302, label %print_list_value304, label %print_list_comma303

print_list_after298:                              ; preds = %print_list_cond296
  %print_list_close318 = call i32 (ptr, ...) @printf(ptr @list_close.8)
  br label %print_after276

print_list_comma303:                              ; preds = %print_list_body297
  %print_list_comma_call305 = call i32 (ptr, ...) @printf(ptr @list_comma.6)
  br label %print_list_value304

print_list_value304:                              ; preds = %print_list_comma303, %print_list_body297
  %list_load_id306 = fptoui double %pop_val268 to i32
  %list_value_base_slot307 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id306
  %list_value_base308 = load ptr, ptr %list_value_base_slot307, align 8
  %list_value_ptr309 = getelementptr inbounds double, ptr %list_value_base308, i32 %print_list_index301
  %list_tag_base_slot310 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id306
  %list_tag_base311 = load ptr, ptr %list_tag_base_slot310, align 8
  %list_tag_ptr312 = getelementptr inbounds i32, ptr %list_tag_base311, i32 %print_list_index301
  %list_value313 = load double, ptr %list_value_ptr309, align 8
  %list_tag314 = load i32, ptr %list_tag_ptr312, align 4
  %print_inline_number_call315 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.7, double %list_value313)
  %print_list_current316 = load i32, ptr %print_list_i295, align 4
  %print_list_next317 = add i32 %print_list_current316, 1
  store i32 %print_list_next317, ptr %print_list_i295, align 4
  br label %print_list_cond296

print_dict_cond325:                               ; preds = %print_dict_value333, %print_dict274
  %print_dict_index328 = load i32, ptr %print_dict_i324, align 4
  %print_dict_keep_going329 = icmp ult i32 %print_dict_index328, %dict_len322
  br i1 %print_dict_keep_going329, label %print_dict_body326, label %print_dict_after327

print_dict_body326:                               ; preds = %print_dict_cond325
  %print_dict_index330 = load i32, ptr %print_dict_i324, align 4
  %print_dict_is_first331 = icmp eq i32 %print_dict_index330, 0
  br i1 %print_dict_is_first331, label %print_dict_value333, label %print_dict_comma332

print_dict_after327:                              ; preds = %print_dict_cond325
  %print_dict_close356 = call i32 (ptr, ...) @printf(ptr @dict_close.14)
  br label %print_after276

print_dict_comma332:                              ; preds = %print_dict_body326
  %print_dict_comma_call334 = call i32 (ptr, ...) @printf(ptr @dict_comma.10)
  br label %print_dict_value333

print_dict_value333:                              ; preds = %print_dict_comma332, %print_dict_body326
  %dict_key_values_slot335 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id323
  %dict_key_values_base336 = load ptr, ptr %dict_key_values_slot335, align 8
  %dict_key_value_ptr337 = getelementptr inbounds double, ptr %dict_key_values_base336, i32 %print_dict_index330
  %print_dict_key338 = load double, ptr %dict_key_value_ptr337, align 8
  %dict_key_tags_slot339 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id323
  %dict_key_tags_base340 = load ptr, ptr %dict_key_tags_slot339, align 8
  %dict_key_tag_ptr341 = getelementptr inbounds i32, ptr %dict_key_tags_base340, i32 %print_dict_index330
  %print_dict_key_tag342 = load i32, ptr %dict_key_tag_ptr341, align 4
  %dict_values_slot343 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id323
  %dict_values_base344 = load ptr, ptr %dict_values_slot343, align 8
  %dict_value_ptr345 = getelementptr inbounds double, ptr %dict_values_base344, i32 %print_dict_index330
  %print_dict_value346 = load double, ptr %dict_value_ptr345, align 8
  %dict_value_tags_slot347 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id323
  %dict_value_tags_base348 = load ptr, ptr %dict_value_tags_slot347, align 8
  %dict_value_tag_ptr349 = getelementptr inbounds i32, ptr %dict_value_tags_base348, i32 %print_dict_index330
  %print_dict_value_tag350 = load i32, ptr %dict_value_tag_ptr349, align 4
  %print_inline_number_call351 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.11, double %print_dict_key338)
  %print_dict_colon352 = call i32 (ptr, ...) @printf(ptr @dict_colon.12)
  %print_inline_number_call353 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.13, double %print_dict_value346)
  %print_dict_current354 = load i32, ptr %print_dict_i324, align 4
  %print_dict_next355 = add i32 %print_dict_current354, 1
  store i32 %print_dict_next355, ptr %print_dict_i324, align 4
  br label %print_dict_cond325

for96_yield:                                      ; preds = %b96
  %iter_next = fadd double %iter_current, 1.000000e+00
  store double %iter_next, ptr %iter96_current, align 8
  %sp556 = load i32, ptr %sp, align 4
  %push_slot557 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp556
  store double %pop_val553, ptr %push_slot557, align 8
  %push_tag_slot558 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp556
  store i32 %pop_tag555, ptr %push_tag_slot558, align 4
  %sp_inc559 = add i32 %sp556, 1
  store i32 %sp_inc559, ptr %sp, align 4
  %iter_item_value = alloca double, align 8
  %iter_item_tag = alloca i32, align 4
  %iter_marker_is_list = icmp eq i32 %pop_tag555, 5
  br i1 %iter_marker_is_list, label %iter_yield_list, label %iter_yield_range

iter_yield_list:                                  ; preds = %for96_yield
  %list_iter_index = fptoui double %iter_current to i32
  %list_load_id560 = fptoui double %pop_val553 to i32
  %list_value_base_slot561 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id560
  %list_value_base562 = load ptr, ptr %list_value_base_slot561, align 8
  %list_value_ptr563 = getelementptr inbounds double, ptr %list_value_base562, i32 %list_iter_index
  %list_tag_base_slot564 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id560
  %list_tag_base565 = load ptr, ptr %list_tag_base_slot564, align 8
  %list_tag_ptr566 = getelementptr inbounds i32, ptr %list_tag_base565, i32 %list_iter_index
  %list_value567 = load double, ptr %list_value_ptr563, align 8
  %list_tag568 = load i32, ptr %list_tag_ptr566, align 4
  store double %list_value567, ptr %iter_item_value, align 8
  store i32 %list_tag568, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_range:                                 ; preds = %for96_yield
  store double %iter_current, ptr %iter_item_value, align 8
  store i32 0, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_after:                                 ; preds = %iter_yield_range, %iter_yield_list
  %iter_item_value_load = load double, ptr %iter_item_value, align 8
  %iter_item_tag_load = load i32, ptr %iter_item_tag, align 4
  %sp569 = load i32, ptr %sp, align 4
  %push_slot570 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp569
  store double %iter_item_value_load, ptr %push_slot570, align 8
  %push_tag_slot571 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp569
  store i32 %iter_item_tag_load, ptr %push_tag_slot571, align 4
  %sp_inc572 = add i32 %sp569, 1
  store i32 %sp_inc572, ptr %sp, align 4
  br label %b100

print_bool591:                                    ; preds = %b100
  %bool_true604 = fcmp one double %pop_val588, 0.000000e+00
  br i1 %bool_true604, label %print_true605, label %print_false606

print_string592:                                  ; preds = %print_dispatch_non_dict602
  %string_id609 = fptoui double %pop_val588 to i32
  switch i32 %string_id609, label %print_string_default610 [
  ]

print_list593:                                    ; preds = %print_dispatch_non_bool598
  %print_list_open611 = call i32 (ptr, ...) @printf(ptr @list_open.18)
  %list_len_id612 = fptoui double %pop_val588 to i32
  %list_length_ptr613 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id612
  %list_len614 = load i32, ptr %list_length_ptr613, align 4
  %print_list_i615 = alloca i32, align 4
  store i32 0, ptr %print_list_i615, align 4
  br label %print_list_cond616

print_dict594:                                    ; preds = %print_dispatch_non_list600
  %print_dict_open639 = call i32 (ptr, ...) @printf(ptr @dict_open.22)
  %dict_len_id640 = fptoui double %pop_val588 to i32
  %dict_length_ptr641 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id640
  %dict_len642 = load i32, ptr %dict_length_ptr641, align 4
  %print_dict_id643 = fptoui double %pop_val588 to i32
  %print_dict_i644 = alloca i32, align 4
  store i32 0, ptr %print_dict_i644, align 4
  br label %print_dict_cond645

print_number595:                                  ; preds = %print_dispatch_non_dict602
  %print_number_call677 = call i32 (ptr, ...) @printf(ptr @fmt_print.28, double %pop_val588)
  br label %print_after596

print_after596:                                   ; preds = %print_number595, %print_dict_after647, %print_list_after618, %print_string_default610, %print_false606, %print_true605
  %sp678 = load i32, ptr %sp, align 4
  %push_slot679 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp678
  store double 0.000000e+00, ptr %push_slot679, align 8
  %push_tag_slot680 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp678
  store i32 0, ptr %push_tag_slot680, align 4
  %sp_inc681 = add i32 %sp678, 1
  store i32 %sp_inc681, ptr %sp, align 4
  %sp682 = load i32, ptr %sp, align 4
  %sp_dec683 = sub i32 %sp682, 1
  store i32 %sp_dec683, ptr %sp, align 4
  %pop_slot684 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec683
  %pop_val685 = load double, ptr %pop_slot684, align 8
  %pop_tag_slot686 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec683
  %pop_tag687 = load i32, ptr %pop_tag_slot686, align 4
  br label %b96

print_dispatch_non_bool598:                       ; preds = %b100
  %is_list599 = icmp eq i32 %pop_tag590, 5
  br i1 %is_list599, label %print_list593, label %print_dispatch_non_list600

print_dispatch_non_list600:                       ; preds = %print_dispatch_non_bool598
  %is_dict601 = icmp eq i32 %pop_tag590, 6
  br i1 %is_dict601, label %print_dict594, label %print_dispatch_non_dict602

print_dispatch_non_dict602:                       ; preds = %print_dispatch_non_list600
  %is_string603 = icmp eq i32 %pop_tag590, 4
  br i1 %is_string603, label %print_string592, label %print_number595

print_true605:                                    ; preds = %print_bool591
  %print_true_call607 = call i32 (ptr, ...) @printf(ptr @true_text.16)
  br label %print_after596

print_false606:                                   ; preds = %print_bool591
  %print_false_call608 = call i32 (ptr, ...) @printf(ptr @false_text.17)
  br label %print_after596

print_string_default610:                          ; preds = %print_string592
  br label %print_after596

print_list_cond616:                               ; preds = %print_list_value624, %print_list593
  %print_list_index619 = load i32, ptr %print_list_i615, align 4
  %print_list_keep_going620 = icmp ult i32 %print_list_index619, %list_len614
  br i1 %print_list_keep_going620, label %print_list_body617, label %print_list_after618

print_list_body617:                               ; preds = %print_list_cond616
  %print_list_index621 = load i32, ptr %print_list_i615, align 4
  %print_list_is_first622 = icmp eq i32 %print_list_index621, 0
  br i1 %print_list_is_first622, label %print_list_value624, label %print_list_comma623

print_list_after618:                              ; preds = %print_list_cond616
  %print_list_close638 = call i32 (ptr, ...) @printf(ptr @list_close.21)
  br label %print_after596

print_list_comma623:                              ; preds = %print_list_body617
  %print_list_comma_call625 = call i32 (ptr, ...) @printf(ptr @list_comma.19)
  br label %print_list_value624

print_list_value624:                              ; preds = %print_list_comma623, %print_list_body617
  %list_load_id626 = fptoui double %pop_val588 to i32
  %list_value_base_slot627 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id626
  %list_value_base628 = load ptr, ptr %list_value_base_slot627, align 8
  %list_value_ptr629 = getelementptr inbounds double, ptr %list_value_base628, i32 %print_list_index621
  %list_tag_base_slot630 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id626
  %list_tag_base631 = load ptr, ptr %list_tag_base_slot630, align 8
  %list_tag_ptr632 = getelementptr inbounds i32, ptr %list_tag_base631, i32 %print_list_index621
  %list_value633 = load double, ptr %list_value_ptr629, align 8
  %list_tag634 = load i32, ptr %list_tag_ptr632, align 4
  %print_inline_number_call635 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.20, double %list_value633)
  %print_list_current636 = load i32, ptr %print_list_i615, align 4
  %print_list_next637 = add i32 %print_list_current636, 1
  store i32 %print_list_next637, ptr %print_list_i615, align 4
  br label %print_list_cond616

print_dict_cond645:                               ; preds = %print_dict_value653, %print_dict594
  %print_dict_index648 = load i32, ptr %print_dict_i644, align 4
  %print_dict_keep_going649 = icmp ult i32 %print_dict_index648, %dict_len642
  br i1 %print_dict_keep_going649, label %print_dict_body646, label %print_dict_after647

print_dict_body646:                               ; preds = %print_dict_cond645
  %print_dict_index650 = load i32, ptr %print_dict_i644, align 4
  %print_dict_is_first651 = icmp eq i32 %print_dict_index650, 0
  br i1 %print_dict_is_first651, label %print_dict_value653, label %print_dict_comma652

print_dict_after647:                              ; preds = %print_dict_cond645
  %print_dict_close676 = call i32 (ptr, ...) @printf(ptr @dict_close.27)
  br label %print_after596

print_dict_comma652:                              ; preds = %print_dict_body646
  %print_dict_comma_call654 = call i32 (ptr, ...) @printf(ptr @dict_comma.23)
  br label %print_dict_value653

print_dict_value653:                              ; preds = %print_dict_comma652, %print_dict_body646
  %dict_key_values_slot655 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id643
  %dict_key_values_base656 = load ptr, ptr %dict_key_values_slot655, align 8
  %dict_key_value_ptr657 = getelementptr inbounds double, ptr %dict_key_values_base656, i32 %print_dict_index650
  %print_dict_key658 = load double, ptr %dict_key_value_ptr657, align 8
  %dict_key_tags_slot659 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id643
  %dict_key_tags_base660 = load ptr, ptr %dict_key_tags_slot659, align 8
  %dict_key_tag_ptr661 = getelementptr inbounds i32, ptr %dict_key_tags_base660, i32 %print_dict_index650
  %print_dict_key_tag662 = load i32, ptr %dict_key_tag_ptr661, align 4
  %dict_values_slot663 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id643
  %dict_values_base664 = load ptr, ptr %dict_values_slot663, align 8
  %dict_value_ptr665 = getelementptr inbounds double, ptr %dict_values_base664, i32 %print_dict_index650
  %print_dict_value666 = load double, ptr %dict_value_ptr665, align 8
  %dict_value_tags_slot667 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id643
  %dict_value_tags_base668 = load ptr, ptr %dict_value_tags_slot667, align 8
  %dict_value_tag_ptr669 = getelementptr inbounds i32, ptr %dict_value_tags_base668, i32 %print_dict_index650
  %print_dict_value_tag670 = load i32, ptr %dict_value_tag_ptr669, align 4
  %print_inline_number_call671 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.24, double %print_dict_key658)
  %print_dict_colon672 = call i32 (ptr, ...) @printf(ptr @dict_colon.25)
  %print_inline_number_call673 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.26, double %print_dict_value666)
  %print_dict_current674 = load i32, ptr %print_dict_i644, align 4
  %print_dict_next675 = add i32 %print_dict_current674, 1
  store i32 %print_dict_next675, ptr %print_dict_i644, align 4
  br label %print_dict_cond645

list_free_cond:                                   ; preds = %list_free_body, %b120
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index688 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot689 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index688
  %list_value_base690 = load ptr, ptr %list_value_base_slot689, align 8
  %list_tag_base_slot691 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index688
  %list_tag_base692 = load ptr, ptr %list_tag_base_slot691, align 8
  call void @free(ptr %list_value_base690)
  call void @free(ptr %list_tag_base692)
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
  %dict_free_index693 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot694 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index693
  %dict_key_values_base695 = load ptr, ptr %dict_key_values_slot694, align 8
  %dict_key_tags_slot696 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index693
  %dict_key_tags_base697 = load ptr, ptr %dict_key_tags_slot696, align 8
  %dict_values_slot698 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index693
  %dict_values_base699 = load ptr, ptr %dict_values_slot698, align 8
  %dict_value_tags_slot700 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index693
  %dict_value_tags_base701 = load ptr, ptr %dict_value_tags_slot700, align 8
  call void @free(ptr %dict_key_values_base695)
  call void @free(ptr %dict_key_tags_base697)
  call void @free(ptr %dict_values_base699)
  call void @free(ptr %dict_value_tags_base701)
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
