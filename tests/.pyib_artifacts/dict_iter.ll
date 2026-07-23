; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@pyib_dict_key_values = internal unnamed_addr global ptr null
@pyib_dict_key_tags = internal unnamed_addr global ptr null
@pyib_dict_values = internal unnamed_addr global ptr null
@pyib_dict_value_tags = internal unnamed_addr global ptr null
@pyib_dict_lengths = internal unnamed_addr global ptr null
@pyib_dict_capacities = internal unnamed_addr global ptr null
@pyib_next_dict_id = internal unnamed_addr global i32 0
@pyib_dict_table_capacity = internal unnamed_addr global i32 0
@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@dict_comma.80 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.82 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.83 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.86 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [2 x i8] c"a\00", align 1
@str_data_1 = private unnamed_addr constant [2 x i8] c"b\00", align 1
@str_data_2 = private unnamed_addr constant [2 x i8] c"c\00", align 1
@str.98 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.99 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.100 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.101 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.102 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.103 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 40)
  %string_lengths_alloc = tail call ptr @malloc(i32 20)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 1, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 1, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 2
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 2
  store i32 1, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 3
  store ptr @str.103, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 3
  store i32 4, ptr %string_init_len_slot6, align 4
  %string_init_ptr_slot7 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 4
  store ptr @str.102, ptr %string_init_ptr_slot7, align 8
  %string_init_len_slot8 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 4
  store i32 5, ptr %string_init_len_slot8, align 4
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

b46.i:                                            ; preds = %print_after.i, %dict_grow_after311.i
  %dict_length_ptr_base544.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr545.i = getelementptr inbounds i32, ptr %dict_length_ptr_base544.i, i64 %5
  %dict_len546.i = load i32, ptr %dict_length_ptr545.i, align 4
  %dict_iter_len_f64547.i = uitofp i32 %dict_len546.i to double
  %iter_has_next_pos5642880.not.i = icmp eq i32 %dict_len546.i, 0
  br i1 %iter_has_next_pos5642880.not.i, label %b82.i, label %for54_yield.lr.ph.i

for54_yield.lr.ph.i:                              ; preds = %b46.i
  %dict_key_values_slot_base583.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot584.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base583.i, i64 %5
  %dict_key_values_base585.i = load ptr, ptr %dict_key_values_slot584.i, align 8
  %dict_key_tags_slot_base588.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot589.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base588.i, i64 %5
  %dict_key_tags_base590.i = load ptr, ptr %dict_key_tags_slot589.i, align 8
  %dict_values_slot_base678.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot679.i = getelementptr inbounds ptr, ptr %dict_values_slot_base678.i, i64 %5
  %dict_values_base680.i = load ptr, ptr %dict_values_slot679.i, align 8
  %xtraiter20 = and i32 %dict_len546.i, 1
  %0 = icmp eq i32 %dict_len546.i, 1
  %unroll_iter23 = and i32 %dict_len546.i, -2
  %lcmp.mod21.not = icmp eq i32 %xtraiter20, 0
  br label %for54_yield.i

b82.i:                                            ; preds = %dict_find_after654.i, %b46.i
  %total_ptr.0.lcssa.i = phi double [ 0.000000e+00, %b46.i ], [ %fadd.i, %dict_find_after654.i ]
  %print_number_call863.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.86, double %total_ptr.0.lcssa.i)
  %list_id886.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id887.i = add i32 %list_id886.i, 1
  store i32 %next_list_id887.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity888.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth889.not.i = icmp ult i32 %list_id886.i, %list_table_capacity888.i
  br i1 %list_table_needs_growth889.not.i, label %list_table_grow_after891.i, label %list_table_grow890.i

b160.i:                                           ; preds = %print_after1541.i, %dict_grow_after1314.i
  %dict_id1684.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id1685.i = add i32 %dict_id1684.i, 1
  store i32 %next_dict_id1685.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity1686.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth1687.not.i = icmp ult i32 %dict_id1684.i, %dict_table_capacity1686.i
  br i1 %dict_table_needs_growth1687.not.i, label %dict_table_grow_after1689.i, label %dict_table_grow1688.i

b188.i:                                           ; preds = %for172_yield.i, %dict_table_grow_after1689.i
  %count_num.0.lcssa.i = phi double [ 0.000000e+00, %dict_table_grow_after1689.i ], [ %fadd1857.i, %for172_yield.i ]
  %print_number_call2018.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.86, double %count_num.0.lcssa.i)
  %dict_length_ptr_base2051.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2052.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2051.i, i64 %5
  %dict_len2053.i = load i32, ptr %dict_length_ptr2052.i, align 4
  %dict_iter_len_f642054.i = uitofp i32 %dict_len2053.i to double
  %iter_has_next_pos20712944.not.i = icmp eq i32 %dict_len2053.i, 0
  br i1 %iter_has_next_pos20712944.not.i, label %b248.i, label %for214_yield.i

b248.i:                                           ; preds = %dict_grow_after2283.i, %b188.i
  %dict_length_ptr_base2344.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2345.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2344.i, i64 %5
  %dict_len2346.i = load i32, ptr %dict_length_ptr2345.i, align 4
  %dict_iter_len_f642347.i = uitofp i32 %dict_len2346.i to double
  %iter_has_next_pos23642961.not.i = icmp eq i32 %dict_len2346.i, 0
  br i1 %iter_has_next_pos23642961.not.i, label %py_main.exit, label %for252_yield.i

list_table_grow.i:                                ; preds = %entry
  %list_table_is_empty.i = icmp eq i32 %list_table_capacity.i, 0
  %list_table_doubled.i = shl i32 %list_table_capacity.i, 1
  %list_table_new_capacity.i = select i1 %list_table_is_empty.i, i32 256, i32 %list_table_doubled.i
  %list_table_ptr_bytes.i = shl i32 %list_table_new_capacity.i, 3
  %list_table_i32_bytes.i = shl i32 %list_table_new_capacity.i, 2
  %list_table_old.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new.i = tail call ptr @realloc(ptr %list_table_old.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old10.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new11.i = tail call ptr @realloc(ptr %list_table_old10.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new11.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old12.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new13.i = tail call ptr @realloc(ptr %list_table_old12.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new13.i, ptr @pyib_list_lengths, align 8
  %list_table_old14.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new15.i = tail call ptr @realloc(ptr %list_table_old14.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new15.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after.i

list_table_grow_after.i:                          ; preds = %list_table_grow.i, %entry
  %list_length_ptr_base.i = load ptr, ptr @pyib_list_lengths, align 8
  %1 = sext i32 %list_id.i to i64
  %list_length_ptr.i = getelementptr inbounds i32, ptr %list_length_ptr_base.i, i64 %1
  store i32 0, ptr %list_length_ptr.i, align 4
  %list_capacity_ptr_base.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base.i, i64 %1
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base.i, i64 %1
  %list_tag_base_slot_base.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base.i, i64 %1
  store ptr %list_values_alloc.i, ptr %list_value_base_slot.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_base_slot.i, align 8
  %list_length_ptr_base16.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr17.i = getelementptr inbounds i32, ptr %list_length_ptr_base16.i, i64 %1
  %list_len.i = load i32, ptr %list_length_ptr17.i, align 4
  %list_capacity_ptr_base18.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr19.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base18.i, i64 %1
  %list_capacity.i = load i32, ptr %list_capacity_ptr19.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %list_table_grow_after.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %old_list_values.i = load ptr, ptr %list_value_base_slot.i, align 8
  %new_list_values.i = tail call ptr @realloc(ptr %old_list_values.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr19.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %list_table_grow_after.i
  %list_value_base_slot_base24.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot25.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base24.i, i64 %1
  %list_value_base.i = load ptr, ptr %list_value_base_slot25.i, align 8
  %2 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %2
  %list_tag_base_slot_base26.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot27.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base26.i, i64 %1
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot27.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %2
  store double 1.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr17.i, align 4
  %list_length_ptr_base29.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr30.i = getelementptr inbounds i32, ptr %list_length_ptr_base29.i, i64 %1
  %list_len31.i = load i32, ptr %list_length_ptr30.i, align 4
  %list_capacity_ptr_base33.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr34.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base33.i, i64 %1
  %list_capacity35.i = load i32, ptr %list_capacity_ptr34.i, align 4
  %list_needs_growth36.not.i = icmp ult i32 %list_len31.i, %list_capacity35.i
  br i1 %list_needs_growth36.not.i, label %list_grow_after38.i, label %list_grow37.i

list_grow37.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled39.i = shl i32 %list_capacity35.i, 1
  %list_required_capacity40.i = add i32 %list_len31.i, 1
  %list_new_capacity42.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled39.i, i32 %list_required_capacity40.i)
  %list_value_bytes43.i = shl i32 %list_new_capacity42.i, 3
  %list_tag_bytes44.i = shl i32 %list_new_capacity42.i, 2
  %old_list_values49.i = load ptr, ptr %list_value_base_slot25.i, align 8
  %old_list_tags50.i = load ptr, ptr %list_tag_base_slot27.i, align 8
  %new_list_values51.i = tail call ptr @realloc(ptr %old_list_values49.i, i32 %list_value_bytes43.i)
  %new_list_tags52.i = tail call ptr @realloc(ptr %old_list_tags50.i, i32 %list_tag_bytes44.i)
  store ptr %new_list_values51.i, ptr %list_value_base_slot25.i, align 8
  store ptr %new_list_tags52.i, ptr %list_tag_base_slot27.i, align 8
  store i32 %list_new_capacity42.i, ptr %list_capacity_ptr34.i, align 4
  br label %list_grow_after38.i

list_grow_after38.i:                              ; preds = %list_grow37.i, %list_grow_after.i
  %list_value_base_slot_base54.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot55.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base54.i, i64 %1
  %list_value_base56.i = load ptr, ptr %list_value_base_slot55.i, align 8
  %3 = sext i32 %list_len31.i to i64
  %list_value_ptr57.i = getelementptr inbounds double, ptr %list_value_base56.i, i64 %3
  %list_tag_base_slot_base58.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot59.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base58.i, i64 %1
  %list_tag_base60.i = load ptr, ptr %list_tag_base_slot59.i, align 8
  %list_tag_ptr61.i = getelementptr inbounds i32, ptr %list_tag_base60.i, i64 %3
  store double 2.000000e+00, ptr %list_value_ptr57.i, align 8
  store i32 0, ptr %list_tag_ptr61.i, align 4
  %list_len_inc62.i = add i32 %list_len31.i, 1
  store i32 %list_len_inc62.i, ptr %list_length_ptr30.i, align 4
  %list_length_ptr_base64.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr65.i = getelementptr inbounds i32, ptr %list_length_ptr_base64.i, i64 %1
  %list_len66.i = load i32, ptr %list_length_ptr65.i, align 4
  %list_capacity_ptr_base68.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr69.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base68.i, i64 %1
  %list_capacity70.i = load i32, ptr %list_capacity_ptr69.i, align 4
  %list_needs_growth71.not.i = icmp ult i32 %list_len66.i, %list_capacity70.i
  br i1 %list_needs_growth71.not.i, label %list_grow_after73.i, label %list_grow72.i

list_grow72.i:                                    ; preds = %list_grow_after38.i
  %list_capacity_doubled74.i = shl i32 %list_capacity70.i, 1
  %list_required_capacity75.i = add i32 %list_len66.i, 1
  %list_new_capacity77.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled74.i, i32 %list_required_capacity75.i)
  %list_value_bytes78.i = shl i32 %list_new_capacity77.i, 3
  %list_tag_bytes79.i = shl i32 %list_new_capacity77.i, 2
  %old_list_values84.i = load ptr, ptr %list_value_base_slot55.i, align 8
  %old_list_tags85.i = load ptr, ptr %list_tag_base_slot59.i, align 8
  %new_list_values86.i = tail call ptr @realloc(ptr %old_list_values84.i, i32 %list_value_bytes78.i)
  %new_list_tags87.i = tail call ptr @realloc(ptr %old_list_tags85.i, i32 %list_tag_bytes79.i)
  store ptr %new_list_values86.i, ptr %list_value_base_slot55.i, align 8
  store ptr %new_list_tags87.i, ptr %list_tag_base_slot59.i, align 8
  store i32 %list_new_capacity77.i, ptr %list_capacity_ptr69.i, align 4
  br label %list_grow_after73.i

list_grow_after73.i:                              ; preds = %list_grow72.i, %list_grow_after38.i
  %list_value_base_slot_base89.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot90.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base89.i, i64 %1
  %list_value_base91.i = load ptr, ptr %list_value_base_slot90.i, align 8
  %4 = sext i32 %list_len66.i to i64
  %list_value_ptr92.i = getelementptr inbounds double, ptr %list_value_base91.i, i64 %4
  %list_tag_base_slot_base93.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot94.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base93.i, i64 %1
  %list_tag_base95.i = load ptr, ptr %list_tag_base_slot94.i, align 8
  %list_tag_ptr96.i = getelementptr inbounds i32, ptr %list_tag_base95.i, i64 %4
  store double 3.000000e+00, ptr %list_value_ptr92.i, align 8
  store i32 0, ptr %list_tag_ptr96.i, align 4
  %list_len_inc97.i = add i32 %list_len66.i, 1
  store i32 %list_len_inc97.i, ptr %list_length_ptr65.i, align 4
  %dict_id.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id.i = add i32 %dict_id.i, 1
  store i32 %next_dict_id.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not.i = icmp ult i32 %dict_id.i, %dict_table_capacity.i
  br i1 %dict_table_needs_growth.not.i, label %dict_table_grow_after.i, label %dict_table_grow.i

dict_table_grow.i:                                ; preds = %list_grow_after73.i
  %dict_table_is_empty.i = icmp eq i32 %dict_table_capacity.i, 0
  %dict_table_doubled.i = shl i32 %dict_table_capacity.i, 1
  %dict_table_new_capacity.i = select i1 %dict_table_is_empty.i, i32 256, i32 %dict_table_doubled.i
  %dict_table_ptr_bytes.i = shl i32 %dict_table_new_capacity.i, 3
  %dict_table_i32_bytes.i = shl i32 %dict_table_new_capacity.i, 2
  %dict_table_old.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new.i = tail call ptr @realloc(ptr %dict_table_old.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new.i, ptr @pyib_dict_key_values, align 8
  %dict_table_old121.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new122.i = tail call ptr @realloc(ptr %dict_table_old121.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new122.i, ptr @pyib_dict_key_tags, align 8
  %dict_table_old123.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new124.i = tail call ptr @realloc(ptr %dict_table_old123.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new124.i, ptr @pyib_dict_values, align 8
  %dict_table_old125.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new126.i = tail call ptr @realloc(ptr %dict_table_old125.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new126.i, ptr @pyib_dict_value_tags, align 8
  %dict_table_old127.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new128.i = tail call ptr @realloc(ptr %dict_table_old127.i, i32 %dict_table_i32_bytes.i)
  store ptr %dict_table_new128.i, ptr @pyib_dict_lengths, align 8
  %dict_table_old129.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new130.i = tail call ptr @realloc(ptr %dict_table_old129.i, i32 %dict_table_i32_bytes.i)
  store ptr %dict_table_new130.i, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity.i, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after.i

dict_table_grow_after.i:                          ; preds = %dict_table_grow.i, %list_grow_after73.i
  %dict_length_ptr_base.i = load ptr, ptr @pyib_dict_lengths, align 8
  %5 = sext i32 %dict_id.i to i64
  %dict_length_ptr.i = getelementptr inbounds i32, ptr %dict_length_ptr_base.i, i64 %5
  store i32 0, ptr %dict_length_ptr.i, align 4
  %dict_capacity_ptr_base.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base.i, i64 %5
  store i32 8, ptr %dict_capacity_ptr.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base.i, i64 %5
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot_base.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base.i, i64 %5
  store ptr %dict_key_tags_alloc.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot_base.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot.i = getelementptr inbounds ptr, ptr %dict_values_slot_base.i, i64 %5
  store ptr %dict_values_alloc.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot_base.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base.i, i64 %5
  store ptr %dict_value_tags_alloc.i, ptr %dict_value_tags_slot.i, align 8
  %list_value_base_slot_base131.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot132.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base131.i, i64 %1
  %list_value_base133.i = load ptr, ptr %list_value_base_slot132.i, align 8
  %list_tag_base_slot_base135.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot136.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base135.i, i64 %1
  %list_tag_base137.i = load ptr, ptr %list_tag_base_slot136.i, align 8
  %list_value.i = load double, ptr %list_value_base133.i, align 8
  %list_tag.i = load i32, ptr %list_tag_base137.i, align 4
  %dict_length_ptr_base139.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr140.i = getelementptr inbounds i32, ptr %dict_length_ptr_base139.i, i64 %5
  %dict_len.i = load i32, ptr %dict_length_ptr140.i, align 4
  %dict_find_keep_going2844.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going2844.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %dict_table_grow_after.i
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter = and i32 %dict_len.i, 1
  %6 = icmp eq i32 %dict_len.i, 1
  br i1 %6, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.lr.ph.i.new

dict_find_body.lr.ph.i.new:                       ; preds = %dict_find_body.lr.ph.i
  %unroll_iter = and i32 %dict_len.i, -2
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i.new
  %dict_find_next28422846.i = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result28432845.i = phi i32 [ -1, %dict_find_body.lr.ph.i.new ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %niter = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %niter.next.1, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result28432845.i, -1
  %7 = sext i32 %dict_find_next28422846.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %7
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %7
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, %list_tag.i
  %value_eq.i = fcmp oeq double %dict_key_value.i, %list_value.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next28422846.i, i32 %dict_find_next_result28432845.i
  %dict_find_next.i = or disjoint i32 %dict_find_next28422846.i, 1
  %dict_find_not_found_yet.i.1 = icmp eq i32 %dict_find_next_result.i, -1
  %8 = sext i32 %dict_find_next.i to i64
  %dict_key_value_ptr.i.1 = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %8
  %dict_key_value.i.1 = load double, ptr %dict_key_value_ptr.i.1, align 8
  %dict_key_tag_ptr.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %8
  %dict_key_tag.i.1 = load i32, ptr %dict_key_tag_ptr.i.1, align 4
  %value_tag_eq.i.1 = icmp eq i32 %dict_key_tag.i.1, %list_tag.i
  %value_eq.i.1 = fcmp oeq double %dict_key_value.i.1, %list_value.i
  %runtime_eq.i.1 = and i1 %value_eq.i.1, %value_tag_eq.i.1
  %dict_find_should_store.i.1 = and i1 %dict_find_not_found_yet.i.1, %runtime_eq.i.1
  %dict_find_next_result.i.1 = select i1 %dict_find_should_store.i.1, i32 %dict_find_next.i, i32 %dict_find_next_result.i
  %dict_find_next.i.1 = add nuw i32 %dict_find_next28422846.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i

dict_find_after.i.loopexit.unr-lcssa:             ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next_result.i.lcssa.ph = phi i32 [ undef, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %dict_find_next28422846.i.unr = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result28432845.i.unr = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after.i, label %dict_find_body.i.epil

dict_find_body.i.epil:                            ; preds = %dict_find_after.i.loopexit.unr-lcssa
  %dict_find_not_found_yet.i.epil = icmp eq i32 %dict_find_next_result28432845.i.unr, -1
  %9 = sext i32 %dict_find_next28422846.i.unr to i64
  %dict_key_value_ptr.i.epil = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %9
  %dict_key_value.i.epil = load double, ptr %dict_key_value_ptr.i.epil, align 8
  %dict_key_tag_ptr.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %9
  %dict_key_tag.i.epil = load i32, ptr %dict_key_tag_ptr.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %dict_key_tag.i.epil, %list_tag.i
  %value_eq.i.epil = fcmp oeq double %dict_key_value.i.epil, %list_value.i
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %dict_find_should_store.i.epil = and i1 %dict_find_not_found_yet.i.epil, %runtime_eq.i.epil
  %dict_find_next_result.i.epil = select i1 %dict_find_should_store.i.epil, i32 %dict_find_next28422846.i.unr, i32 %dict_find_next_result28432845.i.unr
  br label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i.epil, %dict_find_after.i.loopexit.unr-lcssa, %dict_table_grow_after.i
  %dict_find_next_result2843.lcssa.i = phi i32 [ -1, %dict_table_grow_after.i ], [ %dict_find_next_result.i.lcssa.ph, %dict_find_after.i.loopexit.unr-lcssa ], [ %dict_find_next_result.i.epil, %dict_find_body.i.epil ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result2843.lcssa.i, -1
  %dict_capacity_ptr_base148.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr149.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base148.i, i64 %5
  %dict_capacity.i = load i32, ptr %dict_capacity_ptr149.i, align 4
  %dict_needs_growth.not.i = icmp ult i32 %dict_len.i, %dict_capacity.i
  br i1 %dict_needs_growth.not.i, label %dict_grow_after.i, label %dict_grow.i

dict_grow.i:                                      ; preds = %dict_find_after.i
  %dict_capacity_doubled.i = shl i32 %dict_capacity.i, 1
  %dict_value_bytes.i = shl i32 %dict_capacity.i, 4
  %dict_tag_bytes.i = shl i32 %dict_capacity.i, 3
  %dict_key_values.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_values158.i = tail call ptr @realloc(ptr %dict_key_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_key_values158.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags159.i = tail call ptr @realloc(ptr %dict_key_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_key_tags159.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values160.i = tail call ptr @realloc(ptr %dict_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_values160.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags161.i = tail call ptr @realloc(ptr %dict_value_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_value_tags161.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled.i, ptr %dict_capacity_ptr149.i, align 4
  br label %dict_grow_after.i

dict_grow_after.i:                                ; preds = %dict_grow.i, %dict_find_after.i
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result2843.lcssa.i
  %dict_key_values_slot_base162.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot163.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base162.i, i64 %5
  %dict_key_values_base164.i = load ptr, ptr %dict_key_values_slot163.i, align 8
  %10 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr165.i = getelementptr inbounds double, ptr %dict_key_values_base164.i, i64 %10
  store double %list_value.i, ptr %dict_key_value_ptr165.i, align 8
  %dict_key_tags_slot_base166.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot167.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base166.i, i64 %5
  %dict_key_tags_base168.i = load ptr, ptr %dict_key_tags_slot167.i, align 8
  %dict_key_tag_ptr169.i = getelementptr inbounds i32, ptr %dict_key_tags_base168.i, i64 %10
  store i32 %list_tag.i, ptr %dict_key_tag_ptr169.i, align 4
  %dict_values_slot_base170.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot171.i = getelementptr inbounds ptr, ptr %dict_values_slot_base170.i, i64 %5
  %dict_values_base.i = load ptr, ptr %dict_values_slot171.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %10
  store double 1.000000e+01, ptr %dict_value_ptr.i, align 8
  %dict_value_tags_slot_base172.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot173.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base172.i, i64 %5
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot173.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %10
  store i32 0, ptr %dict_value_tag_ptr.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr140.i, align 4
  %list_value_base_slot_base175.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot176.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base175.i, i64 %1
  %list_value_base177.i = load ptr, ptr %list_value_base_slot176.i, align 8
  %list_value_ptr178.i = getelementptr inbounds double, ptr %list_value_base177.i, i64 1
  %list_tag_base_slot_base179.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot180.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base179.i, i64 %1
  %list_tag_base181.i = load ptr, ptr %list_tag_base_slot180.i, align 8
  %list_tag_ptr182.i = getelementptr inbounds i32, ptr %list_tag_base181.i, i64 1
  %list_value183.i = load double, ptr %list_value_ptr178.i, align 8
  %list_tag184.i = load i32, ptr %list_tag_ptr182.i, align 4
  %dict_length_ptr_base186.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr187.i = getelementptr inbounds i32, ptr %dict_length_ptr_base186.i, i64 %5
  %dict_len188.i = load i32, ptr %dict_length_ptr187.i, align 4
  %dict_find_keep_going1952850.not.i = icmp eq i32 %dict_len188.i, 0
  br i1 %dict_find_keep_going1952850.not.i, label %dict_find_after193.i, label %dict_find_body192.lr.ph.i

dict_find_body192.lr.ph.i:                        ; preds = %dict_grow_after.i
  %dict_key_values_base201.i = load ptr, ptr %dict_key_values_slot163.i, align 8
  %dict_key_tags_base206.i = load ptr, ptr %dict_key_tags_slot167.i, align 8
  %xtraiter10 = and i32 %dict_len188.i, 1
  %11 = icmp eq i32 %dict_len188.i, 1
  br i1 %11, label %dict_find_after193.i.loopexit.unr-lcssa, label %dict_find_body192.lr.ph.i.new

dict_find_body192.lr.ph.i.new:                    ; preds = %dict_find_body192.lr.ph.i
  %unroll_iter13 = and i32 %dict_len188.i, -2
  br label %dict_find_body192.i

dict_find_body192.i:                              ; preds = %dict_find_body192.i, %dict_find_body192.lr.ph.i.new
  %dict_find_next21528482852.i = phi i32 [ 0, %dict_find_body192.lr.ph.i.new ], [ %dict_find_next215.i.1, %dict_find_body192.i ]
  %dict_find_next_result21328492851.i = phi i32 [ -1, %dict_find_body192.lr.ph.i.new ], [ %dict_find_next_result213.i.1, %dict_find_body192.i ]
  %niter14 = phi i32 [ 0, %dict_find_body192.lr.ph.i.new ], [ %niter14.next.1, %dict_find_body192.i ]
  %dict_find_not_found_yet198.i = icmp eq i32 %dict_find_next_result21328492851.i, -1
  %12 = sext i32 %dict_find_next21528482852.i to i64
  %dict_key_value_ptr202.i = getelementptr inbounds double, ptr %dict_key_values_base201.i, i64 %12
  %dict_key_value203.i = load double, ptr %dict_key_value_ptr202.i, align 8
  %dict_key_tag_ptr207.i = getelementptr inbounds i32, ptr %dict_key_tags_base206.i, i64 %12
  %dict_key_tag208.i = load i32, ptr %dict_key_tag_ptr207.i, align 4
  %value_tag_eq209.i = icmp eq i32 %dict_key_tag208.i, %list_tag184.i
  %value_eq210.i = fcmp oeq double %dict_key_value203.i, %list_value183.i
  %runtime_eq211.i = and i1 %value_eq210.i, %value_tag_eq209.i
  %dict_find_should_store212.i = and i1 %dict_find_not_found_yet198.i, %runtime_eq211.i
  %dict_find_next_result213.i = select i1 %dict_find_should_store212.i, i32 %dict_find_next21528482852.i, i32 %dict_find_next_result21328492851.i
  %dict_find_next215.i = or disjoint i32 %dict_find_next21528482852.i, 1
  %dict_find_not_found_yet198.i.1 = icmp eq i32 %dict_find_next_result213.i, -1
  %13 = sext i32 %dict_find_next215.i to i64
  %dict_key_value_ptr202.i.1 = getelementptr inbounds double, ptr %dict_key_values_base201.i, i64 %13
  %dict_key_value203.i.1 = load double, ptr %dict_key_value_ptr202.i.1, align 8
  %dict_key_tag_ptr207.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base206.i, i64 %13
  %dict_key_tag208.i.1 = load i32, ptr %dict_key_tag_ptr207.i.1, align 4
  %value_tag_eq209.i.1 = icmp eq i32 %dict_key_tag208.i.1, %list_tag184.i
  %value_eq210.i.1 = fcmp oeq double %dict_key_value203.i.1, %list_value183.i
  %runtime_eq211.i.1 = and i1 %value_eq210.i.1, %value_tag_eq209.i.1
  %dict_find_should_store212.i.1 = and i1 %dict_find_not_found_yet198.i.1, %runtime_eq211.i.1
  %dict_find_next_result213.i.1 = select i1 %dict_find_should_store212.i.1, i32 %dict_find_next215.i, i32 %dict_find_next_result213.i
  %dict_find_next215.i.1 = add nuw i32 %dict_find_next21528482852.i, 2
  %niter14.next.1 = add i32 %niter14, 2
  %niter14.ncmp.1.not = icmp eq i32 %niter14.next.1, %unroll_iter13
  br i1 %niter14.ncmp.1.not, label %dict_find_after193.i.loopexit.unr-lcssa, label %dict_find_body192.i

dict_find_after193.i.loopexit.unr-lcssa:          ; preds = %dict_find_body192.i, %dict_find_body192.lr.ph.i
  %dict_find_next_result213.i.lcssa.ph = phi i32 [ undef, %dict_find_body192.lr.ph.i ], [ %dict_find_next_result213.i.1, %dict_find_body192.i ]
  %dict_find_next21528482852.i.unr = phi i32 [ 0, %dict_find_body192.lr.ph.i ], [ %dict_find_next215.i.1, %dict_find_body192.i ]
  %dict_find_next_result21328492851.i.unr = phi i32 [ -1, %dict_find_body192.lr.ph.i ], [ %dict_find_next_result213.i.1, %dict_find_body192.i ]
  %lcmp.mod11.not = icmp eq i32 %xtraiter10, 0
  br i1 %lcmp.mod11.not, label %dict_find_after193.i, label %dict_find_body192.i.epil

dict_find_body192.i.epil:                         ; preds = %dict_find_after193.i.loopexit.unr-lcssa
  %dict_find_not_found_yet198.i.epil = icmp eq i32 %dict_find_next_result21328492851.i.unr, -1
  %14 = sext i32 %dict_find_next21528482852.i.unr to i64
  %dict_key_value_ptr202.i.epil = getelementptr inbounds double, ptr %dict_key_values_base201.i, i64 %14
  %dict_key_value203.i.epil = load double, ptr %dict_key_value_ptr202.i.epil, align 8
  %dict_key_tag_ptr207.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base206.i, i64 %14
  %dict_key_tag208.i.epil = load i32, ptr %dict_key_tag_ptr207.i.epil, align 4
  %value_tag_eq209.i.epil = icmp eq i32 %dict_key_tag208.i.epil, %list_tag184.i
  %value_eq210.i.epil = fcmp oeq double %dict_key_value203.i.epil, %list_value183.i
  %runtime_eq211.i.epil = and i1 %value_eq210.i.epil, %value_tag_eq209.i.epil
  %dict_find_should_store212.i.epil = and i1 %dict_find_not_found_yet198.i.epil, %runtime_eq211.i.epil
  %dict_find_next_result213.i.epil = select i1 %dict_find_should_store212.i.epil, i32 %dict_find_next21528482852.i.unr, i32 %dict_find_next_result21328492851.i.unr
  br label %dict_find_after193.i

dict_find_after193.i:                             ; preds = %dict_find_body192.i.epil, %dict_find_after193.i.loopexit.unr-lcssa, %dict_grow_after.i
  %dict_find_next_result2132849.lcssa.i = phi i32 [ -1, %dict_grow_after.i ], [ %dict_find_next_result213.i.lcssa.ph, %dict_find_after193.i.loopexit.unr-lcssa ], [ %dict_find_next_result213.i.epil, %dict_find_body192.i.epil ]
  %dict_not_found217.i = icmp eq i32 %dict_find_next_result2132849.lcssa.i, -1
  %dict_capacity_ptr_base218.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr219.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base218.i, i64 %5
  %dict_capacity220.i = load i32, ptr %dict_capacity_ptr219.i, align 4
  %dict_needs_growth221.not.i = icmp ult i32 %dict_len188.i, %dict_capacity220.i
  br i1 %dict_needs_growth221.not.i, label %dict_grow_after223.i, label %dict_grow222.i

dict_grow222.i:                                   ; preds = %dict_find_after193.i
  %dict_capacity_doubled224.i = shl i32 %dict_capacity220.i, 1
  %dict_value_bytes225.i = shl i32 %dict_capacity220.i, 4
  %dict_tag_bytes226.i = shl i32 %dict_capacity220.i, 3
  %dict_key_values235.i = load ptr, ptr %dict_key_values_slot163.i, align 8
  %dict_key_values236.i = tail call ptr @realloc(ptr %dict_key_values235.i, i32 %dict_value_bytes225.i)
  store ptr %dict_key_values236.i, ptr %dict_key_values_slot163.i, align 8
  %dict_key_tags237.i = load ptr, ptr %dict_key_tags_slot167.i, align 8
  %dict_key_tags238.i = tail call ptr @realloc(ptr %dict_key_tags237.i, i32 %dict_tag_bytes226.i)
  store ptr %dict_key_tags238.i, ptr %dict_key_tags_slot167.i, align 8
  %dict_values239.i = load ptr, ptr %dict_values_slot171.i, align 8
  %dict_values240.i = tail call ptr @realloc(ptr %dict_values239.i, i32 %dict_value_bytes225.i)
  store ptr %dict_values240.i, ptr %dict_values_slot171.i, align 8
  %dict_value_tags241.i = load ptr, ptr %dict_value_tags_slot173.i, align 8
  %dict_value_tags242.i = tail call ptr @realloc(ptr %dict_value_tags241.i, i32 %dict_tag_bytes226.i)
  store ptr %dict_value_tags242.i, ptr %dict_value_tags_slot173.i, align 8
  store i32 %dict_capacity_doubled224.i, ptr %dict_capacity_ptr219.i, align 4
  br label %dict_grow_after223.i

dict_grow_after223.i:                             ; preds = %dict_grow222.i, %dict_find_after193.i
  %dict_store_index243.i = select i1 %dict_not_found217.i, i32 %dict_len188.i, i32 %dict_find_next_result2132849.lcssa.i
  %dict_key_values_slot_base244.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot245.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base244.i, i64 %5
  %dict_key_values_base246.i = load ptr, ptr %dict_key_values_slot245.i, align 8
  %15 = sext i32 %dict_store_index243.i to i64
  %dict_key_value_ptr247.i = getelementptr inbounds double, ptr %dict_key_values_base246.i, i64 %15
  store double %list_value183.i, ptr %dict_key_value_ptr247.i, align 8
  %dict_key_tags_slot_base248.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot249.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base248.i, i64 %5
  %dict_key_tags_base250.i = load ptr, ptr %dict_key_tags_slot249.i, align 8
  %dict_key_tag_ptr251.i = getelementptr inbounds i32, ptr %dict_key_tags_base250.i, i64 %15
  store i32 %list_tag184.i, ptr %dict_key_tag_ptr251.i, align 4
  %dict_values_slot_base252.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot253.i = getelementptr inbounds ptr, ptr %dict_values_slot_base252.i, i64 %5
  %dict_values_base254.i = load ptr, ptr %dict_values_slot253.i, align 8
  %dict_value_ptr255.i = getelementptr inbounds double, ptr %dict_values_base254.i, i64 %15
  store double 2.000000e+01, ptr %dict_value_ptr255.i, align 8
  %dict_value_tags_slot_base256.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot257.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base256.i, i64 %5
  %dict_value_tags_base258.i = load ptr, ptr %dict_value_tags_slot257.i, align 8
  %dict_value_tag_ptr259.i = getelementptr inbounds i32, ptr %dict_value_tags_base258.i, i64 %15
  store i32 0, ptr %dict_value_tag_ptr259.i, align 4
  %dict_len_inc260.i = zext i1 %dict_not_found217.i to i32
  %dict_next_len261.i = add i32 %dict_len188.i, %dict_len_inc260.i
  store i32 %dict_next_len261.i, ptr %dict_length_ptr187.i, align 4
  %list_value_base_slot_base263.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot264.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base263.i, i64 %1
  %list_value_base265.i = load ptr, ptr %list_value_base_slot264.i, align 8
  %list_value_ptr266.i = getelementptr inbounds double, ptr %list_value_base265.i, i64 2
  %list_tag_base_slot_base267.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot268.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base267.i, i64 %1
  %list_tag_base269.i = load ptr, ptr %list_tag_base_slot268.i, align 8
  %list_tag_ptr270.i = getelementptr inbounds i32, ptr %list_tag_base269.i, i64 2
  %list_value271.i = load double, ptr %list_value_ptr266.i, align 8
  %list_tag272.i = load i32, ptr %list_tag_ptr270.i, align 4
  %dict_length_ptr_base274.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr275.i = getelementptr inbounds i32, ptr %dict_length_ptr_base274.i, i64 %5
  %dict_len276.i = load i32, ptr %dict_length_ptr275.i, align 4
  %dict_find_keep_going2832857.not.i = icmp eq i32 %dict_len276.i, 0
  br i1 %dict_find_keep_going2832857.not.i, label %dict_find_after281.i, label %dict_find_body280.lr.ph.i

dict_find_body280.lr.ph.i:                        ; preds = %dict_grow_after223.i
  %dict_key_values_base289.i = load ptr, ptr %dict_key_values_slot245.i, align 8
  %dict_key_tags_base294.i = load ptr, ptr %dict_key_tags_slot249.i, align 8
  %xtraiter15 = and i32 %dict_len276.i, 1
  %16 = icmp eq i32 %dict_len276.i, 1
  br i1 %16, label %dict_find_after281.i.loopexit.unr-lcssa, label %dict_find_body280.lr.ph.i.new

dict_find_body280.lr.ph.i.new:                    ; preds = %dict_find_body280.lr.ph.i
  %unroll_iter18 = and i32 %dict_len276.i, -2
  br label %dict_find_body280.i

dict_find_body280.i:                              ; preds = %dict_find_body280.i, %dict_find_body280.lr.ph.i.new
  %dict_find_next30328552859.i = phi i32 [ 0, %dict_find_body280.lr.ph.i.new ], [ %dict_find_next303.i.1, %dict_find_body280.i ]
  %dict_find_next_result30128562858.i = phi i32 [ -1, %dict_find_body280.lr.ph.i.new ], [ %dict_find_next_result301.i.1, %dict_find_body280.i ]
  %niter19 = phi i32 [ 0, %dict_find_body280.lr.ph.i.new ], [ %niter19.next.1, %dict_find_body280.i ]
  %dict_find_not_found_yet286.i = icmp eq i32 %dict_find_next_result30128562858.i, -1
  %17 = sext i32 %dict_find_next30328552859.i to i64
  %dict_key_value_ptr290.i = getelementptr inbounds double, ptr %dict_key_values_base289.i, i64 %17
  %dict_key_value291.i = load double, ptr %dict_key_value_ptr290.i, align 8
  %dict_key_tag_ptr295.i = getelementptr inbounds i32, ptr %dict_key_tags_base294.i, i64 %17
  %dict_key_tag296.i = load i32, ptr %dict_key_tag_ptr295.i, align 4
  %value_tag_eq297.i = icmp eq i32 %dict_key_tag296.i, %list_tag272.i
  %value_eq298.i = fcmp oeq double %dict_key_value291.i, %list_value271.i
  %runtime_eq299.i = and i1 %value_eq298.i, %value_tag_eq297.i
  %dict_find_should_store300.i = and i1 %dict_find_not_found_yet286.i, %runtime_eq299.i
  %dict_find_next_result301.i = select i1 %dict_find_should_store300.i, i32 %dict_find_next30328552859.i, i32 %dict_find_next_result30128562858.i
  %dict_find_next303.i = or disjoint i32 %dict_find_next30328552859.i, 1
  %dict_find_not_found_yet286.i.1 = icmp eq i32 %dict_find_next_result301.i, -1
  %18 = sext i32 %dict_find_next303.i to i64
  %dict_key_value_ptr290.i.1 = getelementptr inbounds double, ptr %dict_key_values_base289.i, i64 %18
  %dict_key_value291.i.1 = load double, ptr %dict_key_value_ptr290.i.1, align 8
  %dict_key_tag_ptr295.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base294.i, i64 %18
  %dict_key_tag296.i.1 = load i32, ptr %dict_key_tag_ptr295.i.1, align 4
  %value_tag_eq297.i.1 = icmp eq i32 %dict_key_tag296.i.1, %list_tag272.i
  %value_eq298.i.1 = fcmp oeq double %dict_key_value291.i.1, %list_value271.i
  %runtime_eq299.i.1 = and i1 %value_eq298.i.1, %value_tag_eq297.i.1
  %dict_find_should_store300.i.1 = and i1 %dict_find_not_found_yet286.i.1, %runtime_eq299.i.1
  %dict_find_next_result301.i.1 = select i1 %dict_find_should_store300.i.1, i32 %dict_find_next303.i, i32 %dict_find_next_result301.i
  %dict_find_next303.i.1 = add nuw i32 %dict_find_next30328552859.i, 2
  %niter19.next.1 = add i32 %niter19, 2
  %niter19.ncmp.1.not = icmp eq i32 %niter19.next.1, %unroll_iter18
  br i1 %niter19.ncmp.1.not, label %dict_find_after281.i.loopexit.unr-lcssa, label %dict_find_body280.i

dict_find_after281.i.loopexit.unr-lcssa:          ; preds = %dict_find_body280.i, %dict_find_body280.lr.ph.i
  %dict_find_next_result301.i.lcssa.ph = phi i32 [ undef, %dict_find_body280.lr.ph.i ], [ %dict_find_next_result301.i.1, %dict_find_body280.i ]
  %dict_find_next30328552859.i.unr = phi i32 [ 0, %dict_find_body280.lr.ph.i ], [ %dict_find_next303.i.1, %dict_find_body280.i ]
  %dict_find_next_result30128562858.i.unr = phi i32 [ -1, %dict_find_body280.lr.ph.i ], [ %dict_find_next_result301.i.1, %dict_find_body280.i ]
  %lcmp.mod16.not = icmp eq i32 %xtraiter15, 0
  br i1 %lcmp.mod16.not, label %dict_find_after281.i, label %dict_find_body280.i.epil

dict_find_body280.i.epil:                         ; preds = %dict_find_after281.i.loopexit.unr-lcssa
  %dict_find_not_found_yet286.i.epil = icmp eq i32 %dict_find_next_result30128562858.i.unr, -1
  %19 = sext i32 %dict_find_next30328552859.i.unr to i64
  %dict_key_value_ptr290.i.epil = getelementptr inbounds double, ptr %dict_key_values_base289.i, i64 %19
  %dict_key_value291.i.epil = load double, ptr %dict_key_value_ptr290.i.epil, align 8
  %dict_key_tag_ptr295.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base294.i, i64 %19
  %dict_key_tag296.i.epil = load i32, ptr %dict_key_tag_ptr295.i.epil, align 4
  %value_tag_eq297.i.epil = icmp eq i32 %dict_key_tag296.i.epil, %list_tag272.i
  %value_eq298.i.epil = fcmp oeq double %dict_key_value291.i.epil, %list_value271.i
  %runtime_eq299.i.epil = and i1 %value_eq298.i.epil, %value_tag_eq297.i.epil
  %dict_find_should_store300.i.epil = and i1 %dict_find_not_found_yet286.i.epil, %runtime_eq299.i.epil
  %dict_find_next_result301.i.epil = select i1 %dict_find_should_store300.i.epil, i32 %dict_find_next30328552859.i.unr, i32 %dict_find_next_result30128562858.i.unr
  br label %dict_find_after281.i

dict_find_after281.i:                             ; preds = %dict_find_body280.i.epil, %dict_find_after281.i.loopexit.unr-lcssa, %dict_grow_after223.i
  %dict_find_next_result3012856.lcssa.i = phi i32 [ -1, %dict_grow_after223.i ], [ %dict_find_next_result301.i.lcssa.ph, %dict_find_after281.i.loopexit.unr-lcssa ], [ %dict_find_next_result301.i.epil, %dict_find_body280.i.epil ]
  %dict_not_found305.i = icmp eq i32 %dict_find_next_result3012856.lcssa.i, -1
  %dict_capacity_ptr_base306.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr307.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base306.i, i64 %5
  %dict_capacity308.i = load i32, ptr %dict_capacity_ptr307.i, align 4
  %dict_needs_growth309.not.i = icmp ult i32 %dict_len276.i, %dict_capacity308.i
  br i1 %dict_needs_growth309.not.i, label %dict_grow_after311.i, label %dict_grow310.i

dict_grow310.i:                                   ; preds = %dict_find_after281.i
  %dict_capacity_doubled312.i = shl i32 %dict_capacity308.i, 1
  %dict_value_bytes313.i = shl i32 %dict_capacity308.i, 4
  %dict_tag_bytes314.i = shl i32 %dict_capacity308.i, 3
  %dict_key_values323.i = load ptr, ptr %dict_key_values_slot245.i, align 8
  %dict_key_values324.i = tail call ptr @realloc(ptr %dict_key_values323.i, i32 %dict_value_bytes313.i)
  store ptr %dict_key_values324.i, ptr %dict_key_values_slot245.i, align 8
  %dict_key_tags325.i = load ptr, ptr %dict_key_tags_slot249.i, align 8
  %dict_key_tags326.i = tail call ptr @realloc(ptr %dict_key_tags325.i, i32 %dict_tag_bytes314.i)
  store ptr %dict_key_tags326.i, ptr %dict_key_tags_slot249.i, align 8
  %dict_values327.i = load ptr, ptr %dict_values_slot253.i, align 8
  %dict_values328.i = tail call ptr @realloc(ptr %dict_values327.i, i32 %dict_value_bytes313.i)
  store ptr %dict_values328.i, ptr %dict_values_slot253.i, align 8
  %dict_value_tags329.i = load ptr, ptr %dict_value_tags_slot257.i, align 8
  %dict_value_tags330.i = tail call ptr @realloc(ptr %dict_value_tags329.i, i32 %dict_tag_bytes314.i)
  store ptr %dict_value_tags330.i, ptr %dict_value_tags_slot257.i, align 8
  store i32 %dict_capacity_doubled312.i, ptr %dict_capacity_ptr307.i, align 4
  br label %dict_grow_after311.i

dict_grow_after311.i:                             ; preds = %dict_grow310.i, %dict_find_after281.i
  %dict_store_index331.i = select i1 %dict_not_found305.i, i32 %dict_len276.i, i32 %dict_find_next_result3012856.lcssa.i
  %dict_key_values_slot_base332.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot333.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base332.i, i64 %5
  %dict_key_values_base334.i = load ptr, ptr %dict_key_values_slot333.i, align 8
  %20 = sext i32 %dict_store_index331.i to i64
  %dict_key_value_ptr335.i = getelementptr inbounds double, ptr %dict_key_values_base334.i, i64 %20
  store double %list_value271.i, ptr %dict_key_value_ptr335.i, align 8
  %dict_key_tags_slot_base336.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot337.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base336.i, i64 %5
  %dict_key_tags_base338.i = load ptr, ptr %dict_key_tags_slot337.i, align 8
  %dict_key_tag_ptr339.i = getelementptr inbounds i32, ptr %dict_key_tags_base338.i, i64 %20
  store i32 %list_tag272.i, ptr %dict_key_tag_ptr339.i, align 4
  %dict_values_slot_base340.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot341.i = getelementptr inbounds ptr, ptr %dict_values_slot_base340.i, i64 %5
  %dict_values_base342.i = load ptr, ptr %dict_values_slot341.i, align 8
  %dict_value_ptr343.i = getelementptr inbounds double, ptr %dict_values_base342.i, i64 %20
  store double 3.000000e+01, ptr %dict_value_ptr343.i, align 8
  %dict_value_tags_slot_base344.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot345.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base344.i, i64 %5
  %dict_value_tags_base346.i = load ptr, ptr %dict_value_tags_slot345.i, align 8
  %dict_value_tag_ptr347.i = getelementptr inbounds i32, ptr %dict_value_tags_base346.i, i64 %20
  store i32 0, ptr %dict_value_tag_ptr347.i, align 4
  %dict_len_inc348.i = zext i1 %dict_not_found305.i to i32
  %dict_next_len349.i = add i32 %dict_len276.i, %dict_len_inc348.i
  store i32 %dict_next_len349.i, ptr %dict_length_ptr275.i, align 4
  %dict_length_ptr_base373.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr374.i = getelementptr inbounds i32, ptr %dict_length_ptr_base373.i, i64 %5
  %dict_len375.i = load i32, ptr %dict_length_ptr374.i, align 4
  %dict_iter_len_f64.i = uitofp i32 %dict_len375.i to double
  %iter_has_next_pos2869.not.i = icmp eq i32 %dict_len375.i, 0
  br i1 %iter_has_next_pos2869.not.i, label %b46.i, label %for18_yield.i

for18_yield.i:                                    ; preds = %dict_grow_after311.i, %print_after.i
  %iter_next28682870.i = phi double [ %iter_next.i, %print_after.i ], [ 0.000000e+00, %dict_grow_after311.i ]
  %iter_next.i = fadd double %iter_next28682870.i, 1.000000e+00
  %container_iter_index.i = fptoui double %iter_next28682870.i to i32
  %dict_key_values_slot_base390.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot391.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base390.i, i64 %5
  %dict_key_values_base392.i = load ptr, ptr %dict_key_values_slot391.i, align 8
  %21 = sext i32 %container_iter_index.i to i64
  %dict_key_value_ptr393.i = getelementptr inbounds double, ptr %dict_key_values_base392.i, i64 %21
  %dict_iter_key.i = load double, ptr %dict_key_value_ptr393.i, align 8
  %dict_key_tags_slot_base394.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot395.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base394.i, i64 %5
  %dict_key_tags_base396.i = load ptr, ptr %dict_key_tags_slot395.i, align 8
  %dict_key_tag_ptr397.i = getelementptr inbounds i32, ptr %dict_key_tags_base396.i, i64 %21
  %dict_iter_key_tag.i = load i32, ptr %dict_key_tag_ptr397.i, align 4
  switch i32 %dict_iter_key_tag.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 7, label %print_tuple.i
    i32 6, label %print_dict.i
    i32 4, label %print_string.i
    i32 10, label %print_none.i
  ]

print_bool.i:                                     ; preds = %for18_yield.i
  %bool_true.i = fcmp ueq double %dict_iter_key.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_string.i:                                   ; preds = %for18_yield.i
  %string_id.i = fptoui double %dict_iter_key.i to i32
  %string_ptrs_base.i = load ptr, ptr @pyib_string_ptrs, align 8
  %22 = sext i32 %string_id.i to i64
  %string_ptr_slot.i = getelementptr inbounds ptr, ptr %string_ptrs_base.i, i64 %22
  %string_ptr.i = load ptr, ptr %string_ptr_slot.i, align 8
  %puts2819.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr.i)
  br label %print_after.i

print_list.i:                                     ; preds = %for18_yield.i
  %putchar2827.i = tail call i32 @putchar(i32 91)
  %list_len_id431.i = fptoui double %dict_iter_key.i to i32
  %list_length_ptr_base432.i = load ptr, ptr @pyib_list_lengths, align 8
  %23 = sext i32 %list_len_id431.i to i64
  %list_length_ptr433.i = getelementptr inbounds i32, ptr %list_length_ptr_base432.i, i64 %23
  %list_len434.i = load i32, ptr %list_length_ptr433.i, align 4
  %print_list_keep_going2866.not.i = icmp eq i32 %list_len434.i, 0
  br i1 %print_list_keep_going2866.not.i, label %print_list_after.i, label %print_list_value.peel.i

print_list_value.peel.i:                          ; preds = %print_list.i
  %list_value_base_slot_base437.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot438.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base437.peel.i, i64 %23
  %list_value_base439.peel.i = load ptr, ptr %list_value_base_slot438.peel.i, align 8
  %list_value445.peel.i = load double, ptr %list_value_base439.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value445.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len434.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %for18_yield.i
  %putchar2823.i = tail call i32 @putchar(i32 40)
  %list_len_id448.i = fptoui double %dict_iter_key.i to i32
  %list_length_ptr_base449.i = load ptr, ptr @pyib_list_lengths, align 8
  %24 = sext i32 %list_len_id448.i to i64
  %list_length_ptr450.i = getelementptr inbounds i32, ptr %list_length_ptr_base449.i, i64 %24
  %list_len451.i = load i32, ptr %list_length_ptr450.i, align 4
  %cond.i = icmp eq i32 %list_len451.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_value461.peel.i

print_list_value461.peel.i:                       ; preds = %print_tuple.i
  %list_value_base_slot_base464.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot465.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base464.peel.i, i64 %24
  %list_value_base466.peel.i = load ptr, ptr %list_value_base_slot465.peel.i, align 8
  %list_value472.peel.i = load double, ptr %list_value_base466.peel.i, align 8
  %print_inline_number_call474.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value472.peel.i)
  %cond2973.i = icmp eq i32 %list_len451.i, 1
  br i1 %cond2973.i, label %print_tuple_single_comma.i, label %print_list_body454.i

print_dict.i:                                     ; preds = %for18_yield.i
  %putchar2820.i = tail call i32 @putchar(i32 123)
  %dict_len_id478.i = fptoui double %dict_iter_key.i to i32
  %dict_length_ptr_base479.i = load ptr, ptr @pyib_dict_lengths, align 8
  %25 = sext i32 %dict_len_id478.i to i64
  %dict_length_ptr480.i = getelementptr inbounds i32, ptr %dict_length_ptr_base479.i, i64 %25
  %dict_len481.i = load i32, ptr %dict_length_ptr480.i, align 4
  %print_dict_keep_going2862.not.i = icmp eq i32 %dict_len481.i, 0
  br i1 %print_dict_keep_going2862.not.i, label %print_dict_after.i, label %print_dict_value.peel.i

print_dict_value.peel.i:                          ; preds = %print_dict.i
  %dict_key_values_slot_base483.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot484.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base483.peel.i, i64 %25
  %dict_key_values_base485.peel.i = load ptr, ptr %dict_key_values_slot484.peel.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base485.peel.i, align 8
  %dict_values_slot_base491.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot492.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base491.peel.i, i64 %25
  %dict_values_base493.peel.i = load ptr, ptr %dict_values_slot492.peel.i, align 8
  %print_dict_value495.peel.i = load double, ptr %dict_values_base493.peel.i, align 8
  %print_inline_number_call500.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call501.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value495.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len481.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_none.i:                                     ; preds = %for18_yield.i
  %puts2818.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.98)
  br label %print_after.i

print_number.i:                                   ; preds = %for18_yield.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.86, double %dict_iter_key.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_dict_after.i, %print_tuple_close.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %print_none.i, %print_string.i
  %iter_has_next_pos.i = fcmp olt double %iter_next.i, %dict_iter_len_f64.i
  br i1 %iter_has_next_pos.i, label %for18_yield.i, label %b46.i

print_true.i:                                     ; preds = %print_bool.i
  %puts2831.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.103)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts2830.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.102)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_value.peel.i, %print_list_body.i
  %storemerge28282867.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_value.peel.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %list_value_base_slot_base437.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot438.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base437.i, i64 %23
  %list_value_base439.i = load ptr, ptr %list_value_base_slot438.i, align 8
  %26 = sext i32 %storemerge28282867.i to i64
  %list_value_ptr440.i = getelementptr inbounds double, ptr %list_value_base439.i, i64 %26
  %list_value445.i = load double, ptr %list_value_ptr440.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value445.i)
  %print_list_next.i = add nuw i32 %storemerge28282867.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len434.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_value.peel.i, %print_list.i
  %puts2829.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.101)
  br label %print_after.i

print_list_body454.i:                             ; preds = %print_list_value461.peel.i, %print_list_body454.i
  %storemerge28242865.i = phi i32 [ %print_list_next476.i, %print_list_body454.i ], [ 1, %print_list_value461.peel.i ]
  %print_list_comma_call462.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %list_value_base_slot_base464.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot465.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base464.i, i64 %24
  %list_value_base466.i = load ptr, ptr %list_value_base_slot465.i, align 8
  %27 = sext i32 %storemerge28242865.i to i64
  %list_value_ptr467.i = getelementptr inbounds double, ptr %list_value_base466.i, i64 %27
  %list_value472.i = load double, ptr %list_value_ptr467.i, align 8
  %print_inline_number_call474.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value472.i)
  %print_list_next476.i = add nuw i32 %storemerge28242865.i, 1
  %print_list_keep_going457.i = icmp ult i32 %print_list_next476.i, %list_len451.i
  br i1 %print_list_keep_going457.i, label %print_list_body454.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_value461.peel.i
  %putchar2825.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body454.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts2826.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.100)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_value.peel.i, %print_dict_body.i
  %storemerge28212863.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_value.peel.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %dict_key_values_slot_base483.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot484.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base483.i, i64 %25
  %dict_key_values_base485.i = load ptr, ptr %dict_key_values_slot484.i, align 8
  %28 = sext i32 %storemerge28212863.i to i64
  %dict_key_value_ptr486.i = getelementptr inbounds double, ptr %dict_key_values_base485.i, i64 %28
  %print_dict_key.i = load double, ptr %dict_key_value_ptr486.i, align 8
  %dict_values_slot_base491.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot492.i = getelementptr inbounds ptr, ptr %dict_values_slot_base491.i, i64 %25
  %dict_values_base493.i = load ptr, ptr %dict_values_slot492.i, align 8
  %dict_value_ptr494.i = getelementptr inbounds double, ptr %dict_values_base493.i, i64 %28
  %print_dict_value495.i = load double, ptr %dict_value_ptr494.i, align 8
  %print_inline_number_call500.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call501.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value495.i)
  %print_dict_next.i = add nuw i32 %storemerge28212863.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len481.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !3

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_value.peel.i, %print_dict.i
  %puts2822.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.99)
  br label %print_after.i

for54_yield.i:                                    ; preds = %dict_find_after654.i, %for54_yield.lr.ph.i
  %total_ptr.02882.i = phi double [ 0.000000e+00, %for54_yield.lr.ph.i ], [ %fadd.i, %dict_find_after654.i ]
  %iter_next56728792881.i = phi double [ 0.000000e+00, %for54_yield.lr.ph.i ], [ %iter_next567.i, %dict_find_after654.i ]
  %container_iter_index578.i = fptoui double %iter_next56728792881.i to i32
  %29 = sext i32 %container_iter_index578.i to i64
  %dict_key_value_ptr586.i = getelementptr inbounds double, ptr %dict_key_values_base585.i, i64 %29
  %dict_iter_key587.i = load double, ptr %dict_key_value_ptr586.i, align 8
  %dict_key_tag_ptr591.i = getelementptr inbounds i32, ptr %dict_key_tags_base590.i, i64 %29
  %dict_iter_key_tag592.i = load i32, ptr %dict_key_tag_ptr591.i, align 4
  br i1 %0, label %dict_find_after654.i.unr-lcssa, label %dict_find_body653.i

dict_find_body653.i:                              ; preds = %for54_yield.i, %dict_find_body653.i
  %dict_find_next67628722876.i = phi i32 [ %dict_find_next676.i.1, %dict_find_body653.i ], [ 0, %for54_yield.i ]
  %dict_find_next_result67428732875.i = phi i32 [ %dict_find_next_result674.i.1, %dict_find_body653.i ], [ -1, %for54_yield.i ]
  %niter24 = phi i32 [ %niter24.next.1, %dict_find_body653.i ], [ 0, %for54_yield.i ]
  %dict_find_not_found_yet659.i = icmp eq i32 %dict_find_next_result67428732875.i, -1
  %30 = sext i32 %dict_find_next67628722876.i to i64
  %dict_key_value_ptr663.i = getelementptr inbounds double, ptr %dict_key_values_base585.i, i64 %30
  %dict_key_value664.i = load double, ptr %dict_key_value_ptr663.i, align 8
  %dict_key_tag_ptr668.i = getelementptr inbounds i32, ptr %dict_key_tags_base590.i, i64 %30
  %dict_key_tag669.i = load i32, ptr %dict_key_tag_ptr668.i, align 4
  %value_tag_eq670.i = icmp eq i32 %dict_key_tag669.i, %dict_iter_key_tag592.i
  %value_eq671.i = fcmp oeq double %dict_key_value664.i, %dict_iter_key587.i
  %runtime_eq672.i = and i1 %value_eq671.i, %value_tag_eq670.i
  %dict_find_should_store673.i = and i1 %dict_find_not_found_yet659.i, %runtime_eq672.i
  %dict_find_next_result674.i = select i1 %dict_find_should_store673.i, i32 %dict_find_next67628722876.i, i32 %dict_find_next_result67428732875.i
  %dict_find_next676.i = or disjoint i32 %dict_find_next67628722876.i, 1
  %dict_find_not_found_yet659.i.1 = icmp eq i32 %dict_find_next_result674.i, -1
  %31 = sext i32 %dict_find_next676.i to i64
  %dict_key_value_ptr663.i.1 = getelementptr inbounds double, ptr %dict_key_values_base585.i, i64 %31
  %dict_key_value664.i.1 = load double, ptr %dict_key_value_ptr663.i.1, align 8
  %dict_key_tag_ptr668.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base590.i, i64 %31
  %dict_key_tag669.i.1 = load i32, ptr %dict_key_tag_ptr668.i.1, align 4
  %value_tag_eq670.i.1 = icmp eq i32 %dict_key_tag669.i.1, %dict_iter_key_tag592.i
  %value_eq671.i.1 = fcmp oeq double %dict_key_value664.i.1, %dict_iter_key587.i
  %runtime_eq672.i.1 = and i1 %value_eq671.i.1, %value_tag_eq670.i.1
  %dict_find_should_store673.i.1 = and i1 %dict_find_not_found_yet659.i.1, %runtime_eq672.i.1
  %dict_find_next_result674.i.1 = select i1 %dict_find_should_store673.i.1, i32 %dict_find_next676.i, i32 %dict_find_next_result674.i
  %dict_find_next676.i.1 = add nuw i32 %dict_find_next67628722876.i, 2
  %niter24.next.1 = add i32 %niter24, 2
  %niter24.ncmp.1.not = icmp eq i32 %niter24.next.1, %unroll_iter23
  br i1 %niter24.ncmp.1.not, label %dict_find_after654.i.unr-lcssa, label %dict_find_body653.i

dict_find_after654.i.unr-lcssa:                   ; preds = %dict_find_body653.i, %for54_yield.i
  %dict_find_next_result674.i.lcssa.ph = phi i32 [ undef, %for54_yield.i ], [ %dict_find_next_result674.i.1, %dict_find_body653.i ]
  %dict_find_next67628722876.i.unr = phi i32 [ 0, %for54_yield.i ], [ %dict_find_next676.i.1, %dict_find_body653.i ]
  %dict_find_next_result67428732875.i.unr = phi i32 [ -1, %for54_yield.i ], [ %dict_find_next_result674.i.1, %dict_find_body653.i ]
  br i1 %lcmp.mod21.not, label %dict_find_after654.i, label %dict_find_body653.i.epil

dict_find_body653.i.epil:                         ; preds = %dict_find_after654.i.unr-lcssa
  %dict_find_not_found_yet659.i.epil = icmp eq i32 %dict_find_next_result67428732875.i.unr, -1
  %32 = sext i32 %dict_find_next67628722876.i.unr to i64
  %dict_key_value_ptr663.i.epil = getelementptr inbounds double, ptr %dict_key_values_base585.i, i64 %32
  %dict_key_value664.i.epil = load double, ptr %dict_key_value_ptr663.i.epil, align 8
  %dict_key_tag_ptr668.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base590.i, i64 %32
  %dict_key_tag669.i.epil = load i32, ptr %dict_key_tag_ptr668.i.epil, align 4
  %value_tag_eq670.i.epil = icmp eq i32 %dict_key_tag669.i.epil, %dict_iter_key_tag592.i
  %value_eq671.i.epil = fcmp oeq double %dict_key_value664.i.epil, %dict_iter_key587.i
  %runtime_eq672.i.epil = and i1 %value_eq671.i.epil, %value_tag_eq670.i.epil
  %dict_find_should_store673.i.epil = and i1 %dict_find_not_found_yet659.i.epil, %runtime_eq672.i.epil
  %dict_find_next_result674.i.epil = select i1 %dict_find_should_store673.i.epil, i32 %dict_find_next67628722876.i.unr, i32 %dict_find_next_result67428732875.i.unr
  br label %dict_find_after654.i

dict_find_after654.i:                             ; preds = %dict_find_after654.i.unr-lcssa, %dict_find_body653.i.epil
  %dict_find_next_result674.i.lcssa = phi i32 [ %dict_find_next_result674.i.lcssa.ph, %dict_find_after654.i.unr-lcssa ], [ %dict_find_next_result674.i.epil, %dict_find_body653.i.epil ]
  %iter_next567.i = fadd double %iter_next56728792881.i, 1.000000e+00
  %33 = sext i32 %dict_find_next_result674.i.lcssa to i64
  %dict_value_ptr681.i = getelementptr inbounds double, ptr %dict_values_base680.i, i64 %33
  %dict_value.i = load double, ptr %dict_value_ptr681.i, align 8
  %fadd.i = fadd double %total_ptr.02882.i, %dict_value.i
  %iter_has_next_pos564.i = fcmp olt double %iter_next567.i, %dict_iter_len_f64547.i
  br i1 %iter_has_next_pos564.i, label %for54_yield.i, label %b82.i

list_table_grow890.i:                             ; preds = %b82.i
  %list_table_is_empty892.i = icmp eq i32 %list_table_capacity888.i, 0
  %list_table_doubled893.i = shl i32 %list_table_capacity888.i, 1
  %list_table_new_capacity894.i = select i1 %list_table_is_empty892.i, i32 256, i32 %list_table_doubled893.i
  %list_table_ptr_bytes895.i = shl i32 %list_table_new_capacity894.i, 3
  %list_table_i32_bytes896.i = shl i32 %list_table_new_capacity894.i, 2
  %list_table_old897.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new898.i = tail call ptr @realloc(ptr %list_table_old897.i, i32 %list_table_ptr_bytes895.i)
  store ptr %list_table_new898.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old899.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new900.i = tail call ptr @realloc(ptr %list_table_old899.i, i32 %list_table_ptr_bytes895.i)
  store ptr %list_table_new900.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old901.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new902.i = tail call ptr @realloc(ptr %list_table_old901.i, i32 %list_table_i32_bytes896.i)
  store ptr %list_table_new902.i, ptr @pyib_list_lengths, align 8
  %list_table_old903.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new904.i = tail call ptr @realloc(ptr %list_table_old903.i, i32 %list_table_i32_bytes896.i)
  store ptr %list_table_new904.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity894.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after891.i

list_table_grow_after891.i:                       ; preds = %list_table_grow890.i, %b82.i
  %list_length_ptr_base905.i = load ptr, ptr @pyib_list_lengths, align 8
  %34 = sext i32 %list_id886.i to i64
  %list_length_ptr906.i = getelementptr inbounds i32, ptr %list_length_ptr_base905.i, i64 %34
  store i32 0, ptr %list_length_ptr906.i, align 4
  %list_capacity_ptr_base907.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr908.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base907.i, i64 %34
  store i32 8, ptr %list_capacity_ptr908.i, align 4
  %list_values_alloc909.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc910.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base911.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot912.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base911.i, i64 %34
  %list_tag_base_slot_base913.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot914.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base913.i, i64 %34
  store ptr %list_values_alloc909.i, ptr %list_value_base_slot912.i, align 8
  store ptr %list_tags_alloc910.i, ptr %list_tag_base_slot914.i, align 8
  %list_length_ptr_base917.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr918.i = getelementptr inbounds i32, ptr %list_length_ptr_base917.i, i64 %34
  %list_len919.i = load i32, ptr %list_length_ptr918.i, align 4
  %list_capacity_ptr_base921.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr922.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base921.i, i64 %34
  %list_capacity923.i = load i32, ptr %list_capacity_ptr922.i, align 4
  %list_needs_growth924.not.i = icmp ult i32 %list_len919.i, %list_capacity923.i
  br i1 %list_needs_growth924.not.i, label %list_grow_after926.i, label %list_grow925.i

list_grow925.i:                                   ; preds = %list_table_grow_after891.i
  %list_capacity_doubled927.i = shl i32 %list_capacity923.i, 1
  %list_required_capacity928.i = add i32 %list_len919.i, 1
  %list_new_capacity930.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled927.i, i32 %list_required_capacity928.i)
  %list_value_bytes931.i = shl i32 %list_new_capacity930.i, 3
  %list_tag_bytes932.i = shl i32 %list_new_capacity930.i, 2
  %old_list_values937.i = load ptr, ptr %list_value_base_slot912.i, align 8
  %new_list_values939.i = tail call ptr @realloc(ptr %old_list_values937.i, i32 %list_value_bytes931.i)
  %new_list_tags940.i = tail call ptr @realloc(ptr %list_tags_alloc910.i, i32 %list_tag_bytes932.i)
  store ptr %new_list_values939.i, ptr %list_value_base_slot912.i, align 8
  store ptr %new_list_tags940.i, ptr %list_tag_base_slot914.i, align 8
  store i32 %list_new_capacity930.i, ptr %list_capacity_ptr922.i, align 4
  br label %list_grow_after926.i

list_grow_after926.i:                             ; preds = %list_grow925.i, %list_table_grow_after891.i
  %list_value_base_slot_base942.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot943.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base942.i, i64 %34
  %list_value_base944.i = load ptr, ptr %list_value_base_slot943.i, align 8
  %35 = sext i32 %list_len919.i to i64
  %list_value_ptr945.i = getelementptr inbounds double, ptr %list_value_base944.i, i64 %35
  %list_tag_base_slot_base946.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot947.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base946.i, i64 %34
  %list_tag_base948.i = load ptr, ptr %list_tag_base_slot947.i, align 8
  %list_tag_ptr949.i = getelementptr inbounds i32, ptr %list_tag_base948.i, i64 %35
  store double 0.000000e+00, ptr %list_value_ptr945.i, align 8
  store i32 4, ptr %list_tag_ptr949.i, align 4
  %list_len_inc950.i = add i32 %list_len919.i, 1
  store i32 %list_len_inc950.i, ptr %list_length_ptr918.i, align 4
  %list_length_ptr_base952.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr953.i = getelementptr inbounds i32, ptr %list_length_ptr_base952.i, i64 %34
  %list_len954.i = load i32, ptr %list_length_ptr953.i, align 4
  %list_capacity_ptr_base956.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr957.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base956.i, i64 %34
  %list_capacity958.i = load i32, ptr %list_capacity_ptr957.i, align 4
  %list_needs_growth959.not.i = icmp ult i32 %list_len954.i, %list_capacity958.i
  br i1 %list_needs_growth959.not.i, label %list_grow_after961.i, label %list_grow960.i

list_grow960.i:                                   ; preds = %list_grow_after926.i
  %list_capacity_doubled962.i = shl i32 %list_capacity958.i, 1
  %list_required_capacity963.i = add i32 %list_len954.i, 1
  %list_new_capacity965.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled962.i, i32 %list_required_capacity963.i)
  %list_value_bytes966.i = shl i32 %list_new_capacity965.i, 3
  %list_tag_bytes967.i = shl i32 %list_new_capacity965.i, 2
  %old_list_values972.i = load ptr, ptr %list_value_base_slot943.i, align 8
  %old_list_tags973.i = load ptr, ptr %list_tag_base_slot947.i, align 8
  %new_list_values974.i = tail call ptr @realloc(ptr %old_list_values972.i, i32 %list_value_bytes966.i)
  %new_list_tags975.i = tail call ptr @realloc(ptr %old_list_tags973.i, i32 %list_tag_bytes967.i)
  store ptr %new_list_values974.i, ptr %list_value_base_slot943.i, align 8
  store ptr %new_list_tags975.i, ptr %list_tag_base_slot947.i, align 8
  store i32 %list_new_capacity965.i, ptr %list_capacity_ptr957.i, align 4
  br label %list_grow_after961.i

list_grow_after961.i:                             ; preds = %list_grow960.i, %list_grow_after926.i
  %list_value_base_slot_base977.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot978.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base977.i, i64 %34
  %list_value_base979.i = load ptr, ptr %list_value_base_slot978.i, align 8
  %36 = sext i32 %list_len954.i to i64
  %list_value_ptr980.i = getelementptr inbounds double, ptr %list_value_base979.i, i64 %36
  %list_tag_base_slot_base981.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot982.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base981.i, i64 %34
  %list_tag_base983.i = load ptr, ptr %list_tag_base_slot982.i, align 8
  %list_tag_ptr984.i = getelementptr inbounds i32, ptr %list_tag_base983.i, i64 %36
  store double 1.000000e+00, ptr %list_value_ptr980.i, align 8
  store i32 4, ptr %list_tag_ptr984.i, align 4
  %list_len_inc985.i = add i32 %list_len954.i, 1
  store i32 %list_len_inc985.i, ptr %list_length_ptr953.i, align 4
  %list_length_ptr_base987.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr988.i = getelementptr inbounds i32, ptr %list_length_ptr_base987.i, i64 %34
  %list_len989.i = load i32, ptr %list_length_ptr988.i, align 4
  %list_capacity_ptr_base991.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr992.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base991.i, i64 %34
  %list_capacity993.i = load i32, ptr %list_capacity_ptr992.i, align 4
  %list_needs_growth994.not.i = icmp ult i32 %list_len989.i, %list_capacity993.i
  br i1 %list_needs_growth994.not.i, label %list_grow_after996.i, label %list_grow995.i

list_grow995.i:                                   ; preds = %list_grow_after961.i
  %list_capacity_doubled997.i = shl i32 %list_capacity993.i, 1
  %list_required_capacity998.i = add i32 %list_len989.i, 1
  %list_new_capacity1000.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled997.i, i32 %list_required_capacity998.i)
  %list_value_bytes1001.i = shl i32 %list_new_capacity1000.i, 3
  %list_tag_bytes1002.i = shl i32 %list_new_capacity1000.i, 2
  %old_list_values1007.i = load ptr, ptr %list_value_base_slot978.i, align 8
  %old_list_tags1008.i = load ptr, ptr %list_tag_base_slot982.i, align 8
  %new_list_values1009.i = tail call ptr @realloc(ptr %old_list_values1007.i, i32 %list_value_bytes1001.i)
  %new_list_tags1010.i = tail call ptr @realloc(ptr %old_list_tags1008.i, i32 %list_tag_bytes1002.i)
  store ptr %new_list_values1009.i, ptr %list_value_base_slot978.i, align 8
  store ptr %new_list_tags1010.i, ptr %list_tag_base_slot982.i, align 8
  store i32 %list_new_capacity1000.i, ptr %list_capacity_ptr992.i, align 4
  br label %list_grow_after996.i

list_grow_after996.i:                             ; preds = %list_grow995.i, %list_grow_after961.i
  %list_value_base_slot_base1012.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1013.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1012.i, i64 %34
  %list_value_base1014.i = load ptr, ptr %list_value_base_slot1013.i, align 8
  %37 = sext i32 %list_len989.i to i64
  %list_value_ptr1015.i = getelementptr inbounds double, ptr %list_value_base1014.i, i64 %37
  %list_tag_base_slot_base1016.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1017.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1016.i, i64 %34
  %list_tag_base1018.i = load ptr, ptr %list_tag_base_slot1017.i, align 8
  %list_tag_ptr1019.i = getelementptr inbounds i32, ptr %list_tag_base1018.i, i64 %37
  store double 2.000000e+00, ptr %list_value_ptr1015.i, align 8
  store i32 4, ptr %list_tag_ptr1019.i, align 4
  %list_len_inc1020.i = add i32 %list_len989.i, 1
  store i32 %list_len_inc1020.i, ptr %list_length_ptr988.i, align 4
  %dict_id1049.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id1050.i = add i32 %dict_id1049.i, 1
  store i32 %next_dict_id1050.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity1051.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth1052.not.i = icmp ult i32 %dict_id1049.i, %dict_table_capacity1051.i
  br i1 %dict_table_needs_growth1052.not.i, label %dict_table_grow_after1054.i, label %dict_table_grow1053.i

dict_table_grow1053.i:                            ; preds = %list_grow_after996.i
  %dict_table_is_empty1055.i = icmp eq i32 %dict_table_capacity1051.i, 0
  %dict_table_doubled1056.i = shl i32 %dict_table_capacity1051.i, 1
  %dict_table_new_capacity1057.i = select i1 %dict_table_is_empty1055.i, i32 256, i32 %dict_table_doubled1056.i
  %dict_table_ptr_bytes1058.i = shl i32 %dict_table_new_capacity1057.i, 3
  %dict_table_i32_bytes1059.i = shl i32 %dict_table_new_capacity1057.i, 2
  %dict_table_old1060.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new1061.i = tail call ptr @realloc(ptr %dict_table_old1060.i, i32 %dict_table_ptr_bytes1058.i)
  store ptr %dict_table_new1061.i, ptr @pyib_dict_key_values, align 8
  %dict_table_old1062.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1063.i = tail call ptr @realloc(ptr %dict_table_old1062.i, i32 %dict_table_ptr_bytes1058.i)
  store ptr %dict_table_new1063.i, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1064.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1065.i = tail call ptr @realloc(ptr %dict_table_old1064.i, i32 %dict_table_ptr_bytes1058.i)
  store ptr %dict_table_new1065.i, ptr @pyib_dict_values, align 8
  %dict_table_old1066.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1067.i = tail call ptr @realloc(ptr %dict_table_old1066.i, i32 %dict_table_ptr_bytes1058.i)
  store ptr %dict_table_new1067.i, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1068.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1069.i = tail call ptr @realloc(ptr %dict_table_old1068.i, i32 %dict_table_i32_bytes1059.i)
  store ptr %dict_table_new1069.i, ptr @pyib_dict_lengths, align 8
  %dict_table_old1070.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1071.i = tail call ptr @realloc(ptr %dict_table_old1070.i, i32 %dict_table_i32_bytes1059.i)
  store ptr %dict_table_new1071.i, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity1057.i, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after1054.i

dict_table_grow_after1054.i:                      ; preds = %dict_table_grow1053.i, %list_grow_after996.i
  %dict_length_ptr_base1072.i = load ptr, ptr @pyib_dict_lengths, align 8
  %38 = sext i32 %dict_id1049.i to i64
  %dict_length_ptr1073.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1072.i, i64 %38
  store i32 0, ptr %dict_length_ptr1073.i, align 4
  %dict_capacity_ptr_base1074.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1075.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1074.i, i64 %38
  store i32 8, ptr %dict_capacity_ptr1075.i, align 4
  %dict_key_values_alloc1076.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc1077.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc1078.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc1079.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1080.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1081.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1080.i, i64 %38
  store ptr %dict_key_values_alloc1076.i, ptr %dict_key_values_slot1081.i, align 8
  %dict_key_tags_slot_base1082.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1083.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1082.i, i64 %38
  store ptr %dict_key_tags_alloc1077.i, ptr %dict_key_tags_slot1083.i, align 8
  %dict_values_slot_base1084.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1085.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1084.i, i64 %38
  store ptr %dict_values_alloc1078.i, ptr %dict_values_slot1085.i, align 8
  %dict_value_tags_slot_base1086.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1087.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1086.i, i64 %38
  store ptr %dict_value_tags_alloc1079.i, ptr %dict_value_tags_slot1087.i, align 8
  %list_value_base_slot_base1090.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1091.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1090.i, i64 %34
  %list_value_base1092.i = load ptr, ptr %list_value_base_slot1091.i, align 8
  %list_tag_base_slot_base1094.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1095.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1094.i, i64 %34
  %list_tag_base1096.i = load ptr, ptr %list_tag_base_slot1095.i, align 8
  %list_value1098.i = load double, ptr %list_value_base1092.i, align 8
  %list_tag1099.i = load i32, ptr %list_tag_base1096.i, align 4
  %dict_length_ptr_base1101.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1102.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1101.i, i64 %38
  %dict_len1103.i = load i32, ptr %dict_length_ptr1102.i, align 4
  %dict_find_keep_going11102887.not.i = icmp eq i32 %dict_len1103.i, 0
  br i1 %dict_find_keep_going11102887.not.i, label %dict_find_after1108.i, label %dict_find_body1107.lr.ph.i

dict_find_body1107.lr.ph.i:                       ; preds = %dict_table_grow_after1054.i
  %dict_key_values_base1116.i = load ptr, ptr %dict_key_values_slot1081.i, align 8
  %dict_key_tags_base1121.i = load ptr, ptr %dict_key_tags_slot1083.i, align 8
  %xtraiter25 = and i32 %dict_len1103.i, 1
  %39 = icmp eq i32 %dict_len1103.i, 1
  br i1 %39, label %dict_find_after1108.i.loopexit.unr-lcssa, label %dict_find_body1107.lr.ph.i.new

dict_find_body1107.lr.ph.i.new:                   ; preds = %dict_find_body1107.lr.ph.i
  %unroll_iter28 = and i32 %dict_len1103.i, -2
  br label %dict_find_body1107.i

dict_find_body1107.i:                             ; preds = %dict_find_body1107.i, %dict_find_body1107.lr.ph.i.new
  %dict_find_next113028852889.i = phi i32 [ 0, %dict_find_body1107.lr.ph.i.new ], [ %dict_find_next1130.i.1, %dict_find_body1107.i ]
  %dict_find_next_result112828862888.i = phi i32 [ -1, %dict_find_body1107.lr.ph.i.new ], [ %dict_find_next_result1128.i.1, %dict_find_body1107.i ]
  %niter29 = phi i32 [ 0, %dict_find_body1107.lr.ph.i.new ], [ %niter29.next.1, %dict_find_body1107.i ]
  %dict_find_not_found_yet1113.i = icmp eq i32 %dict_find_next_result112828862888.i, -1
  %40 = sext i32 %dict_find_next113028852889.i to i64
  %dict_key_value_ptr1117.i = getelementptr inbounds double, ptr %dict_key_values_base1116.i, i64 %40
  %dict_key_value1118.i = load double, ptr %dict_key_value_ptr1117.i, align 8
  %dict_key_tag_ptr1122.i = getelementptr inbounds i32, ptr %dict_key_tags_base1121.i, i64 %40
  %dict_key_tag1123.i = load i32, ptr %dict_key_tag_ptr1122.i, align 4
  %value_tag_eq1124.i = icmp eq i32 %dict_key_tag1123.i, %list_tag1099.i
  %value_eq1125.i = fcmp oeq double %dict_key_value1118.i, %list_value1098.i
  %runtime_eq1126.i = and i1 %value_eq1125.i, %value_tag_eq1124.i
  %dict_find_should_store1127.i = and i1 %dict_find_not_found_yet1113.i, %runtime_eq1126.i
  %dict_find_next_result1128.i = select i1 %dict_find_should_store1127.i, i32 %dict_find_next113028852889.i, i32 %dict_find_next_result112828862888.i
  %dict_find_next1130.i = or disjoint i32 %dict_find_next113028852889.i, 1
  %dict_find_not_found_yet1113.i.1 = icmp eq i32 %dict_find_next_result1128.i, -1
  %41 = sext i32 %dict_find_next1130.i to i64
  %dict_key_value_ptr1117.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1116.i, i64 %41
  %dict_key_value1118.i.1 = load double, ptr %dict_key_value_ptr1117.i.1, align 8
  %dict_key_tag_ptr1122.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1121.i, i64 %41
  %dict_key_tag1123.i.1 = load i32, ptr %dict_key_tag_ptr1122.i.1, align 4
  %value_tag_eq1124.i.1 = icmp eq i32 %dict_key_tag1123.i.1, %list_tag1099.i
  %value_eq1125.i.1 = fcmp oeq double %dict_key_value1118.i.1, %list_value1098.i
  %runtime_eq1126.i.1 = and i1 %value_eq1125.i.1, %value_tag_eq1124.i.1
  %dict_find_should_store1127.i.1 = and i1 %dict_find_not_found_yet1113.i.1, %runtime_eq1126.i.1
  %dict_find_next_result1128.i.1 = select i1 %dict_find_should_store1127.i.1, i32 %dict_find_next1130.i, i32 %dict_find_next_result1128.i
  %dict_find_next1130.i.1 = add nuw i32 %dict_find_next113028852889.i, 2
  %niter29.next.1 = add i32 %niter29, 2
  %niter29.ncmp.1.not = icmp eq i32 %niter29.next.1, %unroll_iter28
  br i1 %niter29.ncmp.1.not, label %dict_find_after1108.i.loopexit.unr-lcssa, label %dict_find_body1107.i

dict_find_after1108.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1107.i, %dict_find_body1107.lr.ph.i
  %dict_find_next_result1128.i.lcssa.ph = phi i32 [ undef, %dict_find_body1107.lr.ph.i ], [ %dict_find_next_result1128.i.1, %dict_find_body1107.i ]
  %dict_find_next113028852889.i.unr = phi i32 [ 0, %dict_find_body1107.lr.ph.i ], [ %dict_find_next1130.i.1, %dict_find_body1107.i ]
  %dict_find_next_result112828862888.i.unr = phi i32 [ -1, %dict_find_body1107.lr.ph.i ], [ %dict_find_next_result1128.i.1, %dict_find_body1107.i ]
  %lcmp.mod26.not = icmp eq i32 %xtraiter25, 0
  br i1 %lcmp.mod26.not, label %dict_find_after1108.i, label %dict_find_body1107.i.epil

dict_find_body1107.i.epil:                        ; preds = %dict_find_after1108.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1113.i.epil = icmp eq i32 %dict_find_next_result112828862888.i.unr, -1
  %42 = sext i32 %dict_find_next113028852889.i.unr to i64
  %dict_key_value_ptr1117.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1116.i, i64 %42
  %dict_key_value1118.i.epil = load double, ptr %dict_key_value_ptr1117.i.epil, align 8
  %dict_key_tag_ptr1122.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1121.i, i64 %42
  %dict_key_tag1123.i.epil = load i32, ptr %dict_key_tag_ptr1122.i.epil, align 4
  %value_tag_eq1124.i.epil = icmp eq i32 %dict_key_tag1123.i.epil, %list_tag1099.i
  %value_eq1125.i.epil = fcmp oeq double %dict_key_value1118.i.epil, %list_value1098.i
  %runtime_eq1126.i.epil = and i1 %value_eq1125.i.epil, %value_tag_eq1124.i.epil
  %dict_find_should_store1127.i.epil = and i1 %dict_find_not_found_yet1113.i.epil, %runtime_eq1126.i.epil
  %dict_find_next_result1128.i.epil = select i1 %dict_find_should_store1127.i.epil, i32 %dict_find_next113028852889.i.unr, i32 %dict_find_next_result112828862888.i.unr
  br label %dict_find_after1108.i

dict_find_after1108.i:                            ; preds = %dict_find_body1107.i.epil, %dict_find_after1108.i.loopexit.unr-lcssa, %dict_table_grow_after1054.i
  %dict_find_next_result11282886.lcssa.i = phi i32 [ -1, %dict_table_grow_after1054.i ], [ %dict_find_next_result1128.i.lcssa.ph, %dict_find_after1108.i.loopexit.unr-lcssa ], [ %dict_find_next_result1128.i.epil, %dict_find_body1107.i.epil ]
  %dict_not_found1132.i = icmp eq i32 %dict_find_next_result11282886.lcssa.i, -1
  %dict_capacity_ptr_base1133.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1134.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1133.i, i64 %38
  %dict_capacity1135.i = load i32, ptr %dict_capacity_ptr1134.i, align 4
  %dict_needs_growth1136.not.i = icmp ult i32 %dict_len1103.i, %dict_capacity1135.i
  br i1 %dict_needs_growth1136.not.i, label %dict_grow_after1138.i, label %dict_grow1137.i

dict_grow1137.i:                                  ; preds = %dict_find_after1108.i
  %dict_capacity_doubled1139.i = shl i32 %dict_capacity1135.i, 1
  %dict_value_bytes1140.i = shl i32 %dict_capacity1135.i, 4
  %dict_tag_bytes1141.i = shl i32 %dict_capacity1135.i, 3
  %dict_key_values1150.i = load ptr, ptr %dict_key_values_slot1081.i, align 8
  %dict_key_values1151.i = tail call ptr @realloc(ptr %dict_key_values1150.i, i32 %dict_value_bytes1140.i)
  store ptr %dict_key_values1151.i, ptr %dict_key_values_slot1081.i, align 8
  %dict_key_tags1152.i = load ptr, ptr %dict_key_tags_slot1083.i, align 8
  %dict_key_tags1153.i = tail call ptr @realloc(ptr %dict_key_tags1152.i, i32 %dict_tag_bytes1141.i)
  store ptr %dict_key_tags1153.i, ptr %dict_key_tags_slot1083.i, align 8
  %dict_values1154.i = load ptr, ptr %dict_values_slot1085.i, align 8
  %dict_values1155.i = tail call ptr @realloc(ptr %dict_values1154.i, i32 %dict_value_bytes1140.i)
  store ptr %dict_values1155.i, ptr %dict_values_slot1085.i, align 8
  %dict_value_tags1156.i = load ptr, ptr %dict_value_tags_slot1087.i, align 8
  %dict_value_tags1157.i = tail call ptr @realloc(ptr %dict_value_tags1156.i, i32 %dict_tag_bytes1141.i)
  store ptr %dict_value_tags1157.i, ptr %dict_value_tags_slot1087.i, align 8
  store i32 %dict_capacity_doubled1139.i, ptr %dict_capacity_ptr1134.i, align 4
  br label %dict_grow_after1138.i

dict_grow_after1138.i:                            ; preds = %dict_grow1137.i, %dict_find_after1108.i
  %dict_store_index1158.i = select i1 %dict_not_found1132.i, i32 %dict_len1103.i, i32 %dict_find_next_result11282886.lcssa.i
  %dict_key_values_slot_base1159.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1160.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1159.i, i64 %38
  %dict_key_values_base1161.i = load ptr, ptr %dict_key_values_slot1160.i, align 8
  %43 = sext i32 %dict_store_index1158.i to i64
  %dict_key_value_ptr1162.i = getelementptr inbounds double, ptr %dict_key_values_base1161.i, i64 %43
  store double %list_value1098.i, ptr %dict_key_value_ptr1162.i, align 8
  %dict_key_tags_slot_base1163.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1164.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1163.i, i64 %38
  %dict_key_tags_base1165.i = load ptr, ptr %dict_key_tags_slot1164.i, align 8
  %dict_key_tag_ptr1166.i = getelementptr inbounds i32, ptr %dict_key_tags_base1165.i, i64 %43
  store i32 %list_tag1099.i, ptr %dict_key_tag_ptr1166.i, align 4
  %dict_values_slot_base1167.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1168.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1167.i, i64 %38
  %dict_values_base1169.i = load ptr, ptr %dict_values_slot1168.i, align 8
  %dict_value_ptr1170.i = getelementptr inbounds double, ptr %dict_values_base1169.i, i64 %43
  store double 1.000000e+00, ptr %dict_value_ptr1170.i, align 8
  %dict_value_tags_slot_base1171.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1172.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1171.i, i64 %38
  %dict_value_tags_base1173.i = load ptr, ptr %dict_value_tags_slot1172.i, align 8
  %dict_value_tag_ptr1174.i = getelementptr inbounds i32, ptr %dict_value_tags_base1173.i, i64 %43
  store i32 0, ptr %dict_value_tag_ptr1174.i, align 4
  %dict_len_inc1175.i = zext i1 %dict_not_found1132.i to i32
  %dict_next_len1176.i = add i32 %dict_len1103.i, %dict_len_inc1175.i
  store i32 %dict_next_len1176.i, ptr %dict_length_ptr1102.i, align 4
  %list_value_base_slot_base1178.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1179.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1178.i, i64 %34
  %list_value_base1180.i = load ptr, ptr %list_value_base_slot1179.i, align 8
  %list_value_ptr1181.i = getelementptr inbounds double, ptr %list_value_base1180.i, i64 1
  %list_tag_base_slot_base1182.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1183.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1182.i, i64 %34
  %list_tag_base1184.i = load ptr, ptr %list_tag_base_slot1183.i, align 8
  %list_tag_ptr1185.i = getelementptr inbounds i32, ptr %list_tag_base1184.i, i64 1
  %list_value1186.i = load double, ptr %list_value_ptr1181.i, align 8
  %list_tag1187.i = load i32, ptr %list_tag_ptr1185.i, align 4
  %dict_length_ptr_base1189.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1190.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1189.i, i64 %38
  %dict_len1191.i = load i32, ptr %dict_length_ptr1190.i, align 4
  %dict_find_keep_going11982894.not.i = icmp eq i32 %dict_len1191.i, 0
  br i1 %dict_find_keep_going11982894.not.i, label %dict_find_after1196.i, label %dict_find_body1195.lr.ph.i

dict_find_body1195.lr.ph.i:                       ; preds = %dict_grow_after1138.i
  %dict_key_values_base1204.i = load ptr, ptr %dict_key_values_slot1160.i, align 8
  %dict_key_tags_base1209.i = load ptr, ptr %dict_key_tags_slot1164.i, align 8
  %xtraiter30 = and i32 %dict_len1191.i, 1
  %44 = icmp eq i32 %dict_len1191.i, 1
  br i1 %44, label %dict_find_after1196.i.loopexit.unr-lcssa, label %dict_find_body1195.lr.ph.i.new

dict_find_body1195.lr.ph.i.new:                   ; preds = %dict_find_body1195.lr.ph.i
  %unroll_iter33 = and i32 %dict_len1191.i, -2
  br label %dict_find_body1195.i

dict_find_body1195.i:                             ; preds = %dict_find_body1195.i, %dict_find_body1195.lr.ph.i.new
  %dict_find_next121828922896.i = phi i32 [ 0, %dict_find_body1195.lr.ph.i.new ], [ %dict_find_next1218.i.1, %dict_find_body1195.i ]
  %dict_find_next_result121628932895.i = phi i32 [ -1, %dict_find_body1195.lr.ph.i.new ], [ %dict_find_next_result1216.i.1, %dict_find_body1195.i ]
  %niter34 = phi i32 [ 0, %dict_find_body1195.lr.ph.i.new ], [ %niter34.next.1, %dict_find_body1195.i ]
  %dict_find_not_found_yet1201.i = icmp eq i32 %dict_find_next_result121628932895.i, -1
  %45 = sext i32 %dict_find_next121828922896.i to i64
  %dict_key_value_ptr1205.i = getelementptr inbounds double, ptr %dict_key_values_base1204.i, i64 %45
  %dict_key_value1206.i = load double, ptr %dict_key_value_ptr1205.i, align 8
  %dict_key_tag_ptr1210.i = getelementptr inbounds i32, ptr %dict_key_tags_base1209.i, i64 %45
  %dict_key_tag1211.i = load i32, ptr %dict_key_tag_ptr1210.i, align 4
  %value_tag_eq1212.i = icmp eq i32 %dict_key_tag1211.i, %list_tag1187.i
  %value_eq1213.i = fcmp oeq double %dict_key_value1206.i, %list_value1186.i
  %runtime_eq1214.i = and i1 %value_eq1213.i, %value_tag_eq1212.i
  %dict_find_should_store1215.i = and i1 %dict_find_not_found_yet1201.i, %runtime_eq1214.i
  %dict_find_next_result1216.i = select i1 %dict_find_should_store1215.i, i32 %dict_find_next121828922896.i, i32 %dict_find_next_result121628932895.i
  %dict_find_next1218.i = or disjoint i32 %dict_find_next121828922896.i, 1
  %dict_find_not_found_yet1201.i.1 = icmp eq i32 %dict_find_next_result1216.i, -1
  %46 = sext i32 %dict_find_next1218.i to i64
  %dict_key_value_ptr1205.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1204.i, i64 %46
  %dict_key_value1206.i.1 = load double, ptr %dict_key_value_ptr1205.i.1, align 8
  %dict_key_tag_ptr1210.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1209.i, i64 %46
  %dict_key_tag1211.i.1 = load i32, ptr %dict_key_tag_ptr1210.i.1, align 4
  %value_tag_eq1212.i.1 = icmp eq i32 %dict_key_tag1211.i.1, %list_tag1187.i
  %value_eq1213.i.1 = fcmp oeq double %dict_key_value1206.i.1, %list_value1186.i
  %runtime_eq1214.i.1 = and i1 %value_eq1213.i.1, %value_tag_eq1212.i.1
  %dict_find_should_store1215.i.1 = and i1 %dict_find_not_found_yet1201.i.1, %runtime_eq1214.i.1
  %dict_find_next_result1216.i.1 = select i1 %dict_find_should_store1215.i.1, i32 %dict_find_next1218.i, i32 %dict_find_next_result1216.i
  %dict_find_next1218.i.1 = add nuw i32 %dict_find_next121828922896.i, 2
  %niter34.next.1 = add i32 %niter34, 2
  %niter34.ncmp.1.not = icmp eq i32 %niter34.next.1, %unroll_iter33
  br i1 %niter34.ncmp.1.not, label %dict_find_after1196.i.loopexit.unr-lcssa, label %dict_find_body1195.i

dict_find_after1196.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1195.i, %dict_find_body1195.lr.ph.i
  %dict_find_next_result1216.i.lcssa.ph = phi i32 [ undef, %dict_find_body1195.lr.ph.i ], [ %dict_find_next_result1216.i.1, %dict_find_body1195.i ]
  %dict_find_next121828922896.i.unr = phi i32 [ 0, %dict_find_body1195.lr.ph.i ], [ %dict_find_next1218.i.1, %dict_find_body1195.i ]
  %dict_find_next_result121628932895.i.unr = phi i32 [ -1, %dict_find_body1195.lr.ph.i ], [ %dict_find_next_result1216.i.1, %dict_find_body1195.i ]
  %lcmp.mod31.not = icmp eq i32 %xtraiter30, 0
  br i1 %lcmp.mod31.not, label %dict_find_after1196.i, label %dict_find_body1195.i.epil

dict_find_body1195.i.epil:                        ; preds = %dict_find_after1196.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1201.i.epil = icmp eq i32 %dict_find_next_result121628932895.i.unr, -1
  %47 = sext i32 %dict_find_next121828922896.i.unr to i64
  %dict_key_value_ptr1205.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1204.i, i64 %47
  %dict_key_value1206.i.epil = load double, ptr %dict_key_value_ptr1205.i.epil, align 8
  %dict_key_tag_ptr1210.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1209.i, i64 %47
  %dict_key_tag1211.i.epil = load i32, ptr %dict_key_tag_ptr1210.i.epil, align 4
  %value_tag_eq1212.i.epil = icmp eq i32 %dict_key_tag1211.i.epil, %list_tag1187.i
  %value_eq1213.i.epil = fcmp oeq double %dict_key_value1206.i.epil, %list_value1186.i
  %runtime_eq1214.i.epil = and i1 %value_eq1213.i.epil, %value_tag_eq1212.i.epil
  %dict_find_should_store1215.i.epil = and i1 %dict_find_not_found_yet1201.i.epil, %runtime_eq1214.i.epil
  %dict_find_next_result1216.i.epil = select i1 %dict_find_should_store1215.i.epil, i32 %dict_find_next121828922896.i.unr, i32 %dict_find_next_result121628932895.i.unr
  br label %dict_find_after1196.i

dict_find_after1196.i:                            ; preds = %dict_find_body1195.i.epil, %dict_find_after1196.i.loopexit.unr-lcssa, %dict_grow_after1138.i
  %dict_find_next_result12162893.lcssa.i = phi i32 [ -1, %dict_grow_after1138.i ], [ %dict_find_next_result1216.i.lcssa.ph, %dict_find_after1196.i.loopexit.unr-lcssa ], [ %dict_find_next_result1216.i.epil, %dict_find_body1195.i.epil ]
  %dict_not_found1220.i = icmp eq i32 %dict_find_next_result12162893.lcssa.i, -1
  %dict_capacity_ptr_base1221.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1222.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1221.i, i64 %38
  %dict_capacity1223.i = load i32, ptr %dict_capacity_ptr1222.i, align 4
  %dict_needs_growth1224.not.i = icmp ult i32 %dict_len1191.i, %dict_capacity1223.i
  br i1 %dict_needs_growth1224.not.i, label %dict_grow_after1226.i, label %dict_grow1225.i

dict_grow1225.i:                                  ; preds = %dict_find_after1196.i
  %dict_capacity_doubled1227.i = shl i32 %dict_capacity1223.i, 1
  %dict_value_bytes1228.i = shl i32 %dict_capacity1223.i, 4
  %dict_tag_bytes1229.i = shl i32 %dict_capacity1223.i, 3
  %dict_key_values1238.i = load ptr, ptr %dict_key_values_slot1160.i, align 8
  %dict_key_values1239.i = tail call ptr @realloc(ptr %dict_key_values1238.i, i32 %dict_value_bytes1228.i)
  store ptr %dict_key_values1239.i, ptr %dict_key_values_slot1160.i, align 8
  %dict_key_tags1240.i = load ptr, ptr %dict_key_tags_slot1164.i, align 8
  %dict_key_tags1241.i = tail call ptr @realloc(ptr %dict_key_tags1240.i, i32 %dict_tag_bytes1229.i)
  store ptr %dict_key_tags1241.i, ptr %dict_key_tags_slot1164.i, align 8
  %dict_values1242.i = load ptr, ptr %dict_values_slot1168.i, align 8
  %dict_values1243.i = tail call ptr @realloc(ptr %dict_values1242.i, i32 %dict_value_bytes1228.i)
  store ptr %dict_values1243.i, ptr %dict_values_slot1168.i, align 8
  %dict_value_tags1244.i = load ptr, ptr %dict_value_tags_slot1172.i, align 8
  %dict_value_tags1245.i = tail call ptr @realloc(ptr %dict_value_tags1244.i, i32 %dict_tag_bytes1229.i)
  store ptr %dict_value_tags1245.i, ptr %dict_value_tags_slot1172.i, align 8
  store i32 %dict_capacity_doubled1227.i, ptr %dict_capacity_ptr1222.i, align 4
  br label %dict_grow_after1226.i

dict_grow_after1226.i:                            ; preds = %dict_grow1225.i, %dict_find_after1196.i
  %dict_store_index1246.i = select i1 %dict_not_found1220.i, i32 %dict_len1191.i, i32 %dict_find_next_result12162893.lcssa.i
  %dict_key_values_slot_base1247.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1248.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1247.i, i64 %38
  %dict_key_values_base1249.i = load ptr, ptr %dict_key_values_slot1248.i, align 8
  %48 = sext i32 %dict_store_index1246.i to i64
  %dict_key_value_ptr1250.i = getelementptr inbounds double, ptr %dict_key_values_base1249.i, i64 %48
  store double %list_value1186.i, ptr %dict_key_value_ptr1250.i, align 8
  %dict_key_tags_slot_base1251.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1252.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1251.i, i64 %38
  %dict_key_tags_base1253.i = load ptr, ptr %dict_key_tags_slot1252.i, align 8
  %dict_key_tag_ptr1254.i = getelementptr inbounds i32, ptr %dict_key_tags_base1253.i, i64 %48
  store i32 %list_tag1187.i, ptr %dict_key_tag_ptr1254.i, align 4
  %dict_values_slot_base1255.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1256.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1255.i, i64 %38
  %dict_values_base1257.i = load ptr, ptr %dict_values_slot1256.i, align 8
  %dict_value_ptr1258.i = getelementptr inbounds double, ptr %dict_values_base1257.i, i64 %48
  store double 2.000000e+00, ptr %dict_value_ptr1258.i, align 8
  %dict_value_tags_slot_base1259.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1260.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1259.i, i64 %38
  %dict_value_tags_base1261.i = load ptr, ptr %dict_value_tags_slot1260.i, align 8
  %dict_value_tag_ptr1262.i = getelementptr inbounds i32, ptr %dict_value_tags_base1261.i, i64 %48
  store i32 0, ptr %dict_value_tag_ptr1262.i, align 4
  %dict_len_inc1263.i = zext i1 %dict_not_found1220.i to i32
  %dict_next_len1264.i = add i32 %dict_len1191.i, %dict_len_inc1263.i
  store i32 %dict_next_len1264.i, ptr %dict_length_ptr1190.i, align 4
  %list_value_base_slot_base1266.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1267.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1266.i, i64 %34
  %list_value_base1268.i = load ptr, ptr %list_value_base_slot1267.i, align 8
  %list_value_ptr1269.i = getelementptr inbounds double, ptr %list_value_base1268.i, i64 2
  %list_tag_base_slot_base1270.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1271.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1270.i, i64 %34
  %list_tag_base1272.i = load ptr, ptr %list_tag_base_slot1271.i, align 8
  %list_tag_ptr1273.i = getelementptr inbounds i32, ptr %list_tag_base1272.i, i64 2
  %list_value1274.i = load double, ptr %list_value_ptr1269.i, align 8
  %list_tag1275.i = load i32, ptr %list_tag_ptr1273.i, align 4
  %dict_length_ptr_base1277.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1278.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1277.i, i64 %38
  %dict_len1279.i = load i32, ptr %dict_length_ptr1278.i, align 4
  %dict_find_keep_going12862901.not.i = icmp eq i32 %dict_len1279.i, 0
  br i1 %dict_find_keep_going12862901.not.i, label %dict_find_after1284.i, label %dict_find_body1283.lr.ph.i

dict_find_body1283.lr.ph.i:                       ; preds = %dict_grow_after1226.i
  %dict_key_values_base1292.i = load ptr, ptr %dict_key_values_slot1248.i, align 8
  %dict_key_tags_base1297.i = load ptr, ptr %dict_key_tags_slot1252.i, align 8
  %xtraiter35 = and i32 %dict_len1279.i, 1
  %49 = icmp eq i32 %dict_len1279.i, 1
  br i1 %49, label %dict_find_after1284.i.loopexit.unr-lcssa, label %dict_find_body1283.lr.ph.i.new

dict_find_body1283.lr.ph.i.new:                   ; preds = %dict_find_body1283.lr.ph.i
  %unroll_iter38 = and i32 %dict_len1279.i, -2
  br label %dict_find_body1283.i

dict_find_body1283.i:                             ; preds = %dict_find_body1283.i, %dict_find_body1283.lr.ph.i.new
  %dict_find_next130628992903.i = phi i32 [ 0, %dict_find_body1283.lr.ph.i.new ], [ %dict_find_next1306.i.1, %dict_find_body1283.i ]
  %dict_find_next_result130429002902.i = phi i32 [ -1, %dict_find_body1283.lr.ph.i.new ], [ %dict_find_next_result1304.i.1, %dict_find_body1283.i ]
  %niter39 = phi i32 [ 0, %dict_find_body1283.lr.ph.i.new ], [ %niter39.next.1, %dict_find_body1283.i ]
  %dict_find_not_found_yet1289.i = icmp eq i32 %dict_find_next_result130429002902.i, -1
  %50 = sext i32 %dict_find_next130628992903.i to i64
  %dict_key_value_ptr1293.i = getelementptr inbounds double, ptr %dict_key_values_base1292.i, i64 %50
  %dict_key_value1294.i = load double, ptr %dict_key_value_ptr1293.i, align 8
  %dict_key_tag_ptr1298.i = getelementptr inbounds i32, ptr %dict_key_tags_base1297.i, i64 %50
  %dict_key_tag1299.i = load i32, ptr %dict_key_tag_ptr1298.i, align 4
  %value_tag_eq1300.i = icmp eq i32 %dict_key_tag1299.i, %list_tag1275.i
  %value_eq1301.i = fcmp oeq double %dict_key_value1294.i, %list_value1274.i
  %runtime_eq1302.i = and i1 %value_eq1301.i, %value_tag_eq1300.i
  %dict_find_should_store1303.i = and i1 %dict_find_not_found_yet1289.i, %runtime_eq1302.i
  %dict_find_next_result1304.i = select i1 %dict_find_should_store1303.i, i32 %dict_find_next130628992903.i, i32 %dict_find_next_result130429002902.i
  %dict_find_next1306.i = or disjoint i32 %dict_find_next130628992903.i, 1
  %dict_find_not_found_yet1289.i.1 = icmp eq i32 %dict_find_next_result1304.i, -1
  %51 = sext i32 %dict_find_next1306.i to i64
  %dict_key_value_ptr1293.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1292.i, i64 %51
  %dict_key_value1294.i.1 = load double, ptr %dict_key_value_ptr1293.i.1, align 8
  %dict_key_tag_ptr1298.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1297.i, i64 %51
  %dict_key_tag1299.i.1 = load i32, ptr %dict_key_tag_ptr1298.i.1, align 4
  %value_tag_eq1300.i.1 = icmp eq i32 %dict_key_tag1299.i.1, %list_tag1275.i
  %value_eq1301.i.1 = fcmp oeq double %dict_key_value1294.i.1, %list_value1274.i
  %runtime_eq1302.i.1 = and i1 %value_eq1301.i.1, %value_tag_eq1300.i.1
  %dict_find_should_store1303.i.1 = and i1 %dict_find_not_found_yet1289.i.1, %runtime_eq1302.i.1
  %dict_find_next_result1304.i.1 = select i1 %dict_find_should_store1303.i.1, i32 %dict_find_next1306.i, i32 %dict_find_next_result1304.i
  %dict_find_next1306.i.1 = add nuw i32 %dict_find_next130628992903.i, 2
  %niter39.next.1 = add i32 %niter39, 2
  %niter39.ncmp.1.not = icmp eq i32 %niter39.next.1, %unroll_iter38
  br i1 %niter39.ncmp.1.not, label %dict_find_after1284.i.loopexit.unr-lcssa, label %dict_find_body1283.i

dict_find_after1284.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1283.i, %dict_find_body1283.lr.ph.i
  %dict_find_next_result1304.i.lcssa.ph = phi i32 [ undef, %dict_find_body1283.lr.ph.i ], [ %dict_find_next_result1304.i.1, %dict_find_body1283.i ]
  %dict_find_next130628992903.i.unr = phi i32 [ 0, %dict_find_body1283.lr.ph.i ], [ %dict_find_next1306.i.1, %dict_find_body1283.i ]
  %dict_find_next_result130429002902.i.unr = phi i32 [ -1, %dict_find_body1283.lr.ph.i ], [ %dict_find_next_result1304.i.1, %dict_find_body1283.i ]
  %lcmp.mod36.not = icmp eq i32 %xtraiter35, 0
  br i1 %lcmp.mod36.not, label %dict_find_after1284.i, label %dict_find_body1283.i.epil

dict_find_body1283.i.epil:                        ; preds = %dict_find_after1284.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1289.i.epil = icmp eq i32 %dict_find_next_result130429002902.i.unr, -1
  %52 = sext i32 %dict_find_next130628992903.i.unr to i64
  %dict_key_value_ptr1293.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1292.i, i64 %52
  %dict_key_value1294.i.epil = load double, ptr %dict_key_value_ptr1293.i.epil, align 8
  %dict_key_tag_ptr1298.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1297.i, i64 %52
  %dict_key_tag1299.i.epil = load i32, ptr %dict_key_tag_ptr1298.i.epil, align 4
  %value_tag_eq1300.i.epil = icmp eq i32 %dict_key_tag1299.i.epil, %list_tag1275.i
  %value_eq1301.i.epil = fcmp oeq double %dict_key_value1294.i.epil, %list_value1274.i
  %runtime_eq1302.i.epil = and i1 %value_eq1301.i.epil, %value_tag_eq1300.i.epil
  %dict_find_should_store1303.i.epil = and i1 %dict_find_not_found_yet1289.i.epil, %runtime_eq1302.i.epil
  %dict_find_next_result1304.i.epil = select i1 %dict_find_should_store1303.i.epil, i32 %dict_find_next130628992903.i.unr, i32 %dict_find_next_result130429002902.i.unr
  br label %dict_find_after1284.i

dict_find_after1284.i:                            ; preds = %dict_find_body1283.i.epil, %dict_find_after1284.i.loopexit.unr-lcssa, %dict_grow_after1226.i
  %dict_find_next_result13042900.lcssa.i = phi i32 [ -1, %dict_grow_after1226.i ], [ %dict_find_next_result1304.i.lcssa.ph, %dict_find_after1284.i.loopexit.unr-lcssa ], [ %dict_find_next_result1304.i.epil, %dict_find_body1283.i.epil ]
  %dict_not_found1308.i = icmp eq i32 %dict_find_next_result13042900.lcssa.i, -1
  %dict_capacity_ptr_base1309.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1310.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1309.i, i64 %38
  %dict_capacity1311.i = load i32, ptr %dict_capacity_ptr1310.i, align 4
  %dict_needs_growth1312.not.i = icmp ult i32 %dict_len1279.i, %dict_capacity1311.i
  br i1 %dict_needs_growth1312.not.i, label %dict_grow_after1314.i, label %dict_grow1313.i

dict_grow1313.i:                                  ; preds = %dict_find_after1284.i
  %dict_capacity_doubled1315.i = shl i32 %dict_capacity1311.i, 1
  %dict_value_bytes1316.i = shl i32 %dict_capacity1311.i, 4
  %dict_tag_bytes1317.i = shl i32 %dict_capacity1311.i, 3
  %dict_key_values1326.i = load ptr, ptr %dict_key_values_slot1248.i, align 8
  %dict_key_values1327.i = tail call ptr @realloc(ptr %dict_key_values1326.i, i32 %dict_value_bytes1316.i)
  store ptr %dict_key_values1327.i, ptr %dict_key_values_slot1248.i, align 8
  %dict_key_tags1328.i = load ptr, ptr %dict_key_tags_slot1252.i, align 8
  %dict_key_tags1329.i = tail call ptr @realloc(ptr %dict_key_tags1328.i, i32 %dict_tag_bytes1317.i)
  store ptr %dict_key_tags1329.i, ptr %dict_key_tags_slot1252.i, align 8
  %dict_values1330.i = load ptr, ptr %dict_values_slot1256.i, align 8
  %dict_values1331.i = tail call ptr @realloc(ptr %dict_values1330.i, i32 %dict_value_bytes1316.i)
  store ptr %dict_values1331.i, ptr %dict_values_slot1256.i, align 8
  %dict_value_tags1332.i = load ptr, ptr %dict_value_tags_slot1260.i, align 8
  %dict_value_tags1333.i = tail call ptr @realloc(ptr %dict_value_tags1332.i, i32 %dict_tag_bytes1317.i)
  store ptr %dict_value_tags1333.i, ptr %dict_value_tags_slot1260.i, align 8
  store i32 %dict_capacity_doubled1315.i, ptr %dict_capacity_ptr1310.i, align 4
  br label %dict_grow_after1314.i

dict_grow_after1314.i:                            ; preds = %dict_grow1313.i, %dict_find_after1284.i
  %dict_store_index1334.i = select i1 %dict_not_found1308.i, i32 %dict_len1279.i, i32 %dict_find_next_result13042900.lcssa.i
  %dict_key_values_slot_base1335.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1336.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1335.i, i64 %38
  %dict_key_values_base1337.i = load ptr, ptr %dict_key_values_slot1336.i, align 8
  %53 = sext i32 %dict_store_index1334.i to i64
  %dict_key_value_ptr1338.i = getelementptr inbounds double, ptr %dict_key_values_base1337.i, i64 %53
  store double %list_value1274.i, ptr %dict_key_value_ptr1338.i, align 8
  %dict_key_tags_slot_base1339.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1340.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1339.i, i64 %38
  %dict_key_tags_base1341.i = load ptr, ptr %dict_key_tags_slot1340.i, align 8
  %dict_key_tag_ptr1342.i = getelementptr inbounds i32, ptr %dict_key_tags_base1341.i, i64 %53
  store i32 %list_tag1275.i, ptr %dict_key_tag_ptr1342.i, align 4
  %dict_values_slot_base1343.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1344.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1343.i, i64 %38
  %dict_values_base1345.i = load ptr, ptr %dict_values_slot1344.i, align 8
  %dict_value_ptr1346.i = getelementptr inbounds double, ptr %dict_values_base1345.i, i64 %53
  store double 3.000000e+00, ptr %dict_value_ptr1346.i, align 8
  %dict_value_tags_slot_base1347.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1348.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1347.i, i64 %38
  %dict_value_tags_base1349.i = load ptr, ptr %dict_value_tags_slot1348.i, align 8
  %dict_value_tag_ptr1350.i = getelementptr inbounds i32, ptr %dict_value_tags_base1349.i, i64 %53
  store i32 0, ptr %dict_value_tag_ptr1350.i, align 4
  %dict_len_inc1351.i = zext i1 %dict_not_found1308.i to i32
  %dict_next_len1352.i = add i32 %dict_len1279.i, %dict_len_inc1351.i
  store i32 %dict_next_len1352.i, ptr %dict_length_ptr1278.i, align 4
  %dict_length_ptr_base1385.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1386.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1385.i, i64 %38
  %dict_len1387.i = load i32, ptr %dict_length_ptr1386.i, align 4
  %dict_iter_len_f641388.i = uitofp i32 %dict_len1387.i to double
  %iter_has_next_pos14052920.not.i = icmp eq i32 %dict_len1387.i, 0
  br i1 %iter_has_next_pos14052920.not.i, label %b160.i, label %for120_yield.i

for120_yield.i:                                   ; preds = %dict_grow_after1314.i, %print_after1541.i
  %iter_next140829192921.i = phi double [ %iter_next1408.i, %print_after1541.i ], [ 0.000000e+00, %dict_grow_after1314.i ]
  %iter_next1408.i = fadd double %iter_next140829192921.i, 1.000000e+00
  %container_iter_index1419.i = fptoui double %iter_next140829192921.i to i32
  %dict_key_values_slot_base1424.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1425.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1424.i, i64 %38
  %dict_key_values_base1426.i = load ptr, ptr %dict_key_values_slot1425.i, align 8
  %54 = sext i32 %container_iter_index1419.i to i64
  %dict_key_value_ptr1427.i = getelementptr inbounds double, ptr %dict_key_values_base1426.i, i64 %54
  %dict_iter_key1428.i = load double, ptr %dict_key_value_ptr1427.i, align 8
  %dict_key_tags_slot_base1429.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1430.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1429.i, i64 %38
  %dict_key_tags_base1431.i = load ptr, ptr %dict_key_tags_slot1430.i, align 8
  %dict_key_tag_ptr1432.i = getelementptr inbounds i32, ptr %dict_key_tags_base1431.i, i64 %54
  %dict_iter_key_tag1433.i = load i32, ptr %dict_key_tag_ptr1432.i, align 4
  %dict_length_ptr_base1483.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1484.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1483.i, i64 %38
  %dict_len1485.i = load i32, ptr %dict_length_ptr1484.i, align 4
  %dict_find_keep_going14922908.not.i = icmp eq i32 %dict_len1485.i, 0
  br i1 %dict_find_keep_going14922908.not.i, label %dict_find_after1490.i, label %dict_find_body1489.i.preheader

dict_find_body1489.i.preheader:                   ; preds = %for120_yield.i
  %xtraiter40 = and i32 %dict_len1485.i, 1
  %55 = icmp eq i32 %dict_len1485.i, 1
  br i1 %55, label %dict_find_after1490.i.loopexit.unr-lcssa, label %dict_find_body1489.i.preheader.new

dict_find_body1489.i.preheader.new:               ; preds = %dict_find_body1489.i.preheader
  %unroll_iter43 = and i32 %dict_len1485.i, -2
  br label %dict_find_body1489.i

dict_find_body1489.i:                             ; preds = %dict_find_body1489.i, %dict_find_body1489.i.preheader.new
  %dict_find_next151229062910.i = phi i32 [ 0, %dict_find_body1489.i.preheader.new ], [ %dict_find_next1512.i.1, %dict_find_body1489.i ]
  %dict_find_next_result151029072909.i = phi i32 [ -1, %dict_find_body1489.i.preheader.new ], [ %dict_find_next_result1510.i.1, %dict_find_body1489.i ]
  %niter44 = phi i32 [ 0, %dict_find_body1489.i.preheader.new ], [ %niter44.next.1, %dict_find_body1489.i ]
  %dict_find_not_found_yet1495.i = icmp eq i32 %dict_find_next_result151029072909.i, -1
  %56 = sext i32 %dict_find_next151229062910.i to i64
  %dict_key_value_ptr1499.i = getelementptr inbounds double, ptr %dict_key_values_base1426.i, i64 %56
  %dict_key_value1500.i = load double, ptr %dict_key_value_ptr1499.i, align 8
  %dict_key_tag_ptr1504.i = getelementptr inbounds i32, ptr %dict_key_tags_base1431.i, i64 %56
  %dict_key_tag1505.i = load i32, ptr %dict_key_tag_ptr1504.i, align 4
  %value_tag_eq1506.i = icmp eq i32 %dict_key_tag1505.i, %dict_iter_key_tag1433.i
  %value_eq1507.i = fcmp oeq double %dict_key_value1500.i, %dict_iter_key1428.i
  %runtime_eq1508.i = and i1 %value_eq1507.i, %value_tag_eq1506.i
  %dict_find_should_store1509.i = and i1 %dict_find_not_found_yet1495.i, %runtime_eq1508.i
  %dict_find_next_result1510.i = select i1 %dict_find_should_store1509.i, i32 %dict_find_next151229062910.i, i32 %dict_find_next_result151029072909.i
  %dict_find_next1512.i = or disjoint i32 %dict_find_next151229062910.i, 1
  %dict_find_not_found_yet1495.i.1 = icmp eq i32 %dict_find_next_result1510.i, -1
  %57 = sext i32 %dict_find_next1512.i to i64
  %dict_key_value_ptr1499.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1426.i, i64 %57
  %dict_key_value1500.i.1 = load double, ptr %dict_key_value_ptr1499.i.1, align 8
  %dict_key_tag_ptr1504.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1431.i, i64 %57
  %dict_key_tag1505.i.1 = load i32, ptr %dict_key_tag_ptr1504.i.1, align 4
  %value_tag_eq1506.i.1 = icmp eq i32 %dict_key_tag1505.i.1, %dict_iter_key_tag1433.i
  %value_eq1507.i.1 = fcmp oeq double %dict_key_value1500.i.1, %dict_iter_key1428.i
  %runtime_eq1508.i.1 = and i1 %value_eq1507.i.1, %value_tag_eq1506.i.1
  %dict_find_should_store1509.i.1 = and i1 %dict_find_not_found_yet1495.i.1, %runtime_eq1508.i.1
  %dict_find_next_result1510.i.1 = select i1 %dict_find_should_store1509.i.1, i32 %dict_find_next1512.i, i32 %dict_find_next_result1510.i
  %dict_find_next1512.i.1 = add nuw i32 %dict_find_next151229062910.i, 2
  %niter44.next.1 = add i32 %niter44, 2
  %niter44.ncmp.1.not = icmp eq i32 %niter44.next.1, %unroll_iter43
  br i1 %niter44.ncmp.1.not, label %dict_find_after1490.i.loopexit.unr-lcssa, label %dict_find_body1489.i

dict_find_after1490.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1489.i, %dict_find_body1489.i.preheader
  %dict_find_next_result1510.i.lcssa.ph = phi i32 [ undef, %dict_find_body1489.i.preheader ], [ %dict_find_next_result1510.i.1, %dict_find_body1489.i ]
  %dict_find_next151229062910.i.unr = phi i32 [ 0, %dict_find_body1489.i.preheader ], [ %dict_find_next1512.i.1, %dict_find_body1489.i ]
  %dict_find_next_result151029072909.i.unr = phi i32 [ -1, %dict_find_body1489.i.preheader ], [ %dict_find_next_result1510.i.1, %dict_find_body1489.i ]
  %lcmp.mod41.not = icmp eq i32 %xtraiter40, 0
  br i1 %lcmp.mod41.not, label %dict_find_after1490.i, label %dict_find_body1489.i.epil

dict_find_body1489.i.epil:                        ; preds = %dict_find_after1490.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1495.i.epil = icmp eq i32 %dict_find_next_result151029072909.i.unr, -1
  %58 = sext i32 %dict_find_next151229062910.i.unr to i64
  %dict_key_value_ptr1499.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1426.i, i64 %58
  %dict_key_value1500.i.epil = load double, ptr %dict_key_value_ptr1499.i.epil, align 8
  %dict_key_tag_ptr1504.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1431.i, i64 %58
  %dict_key_tag1505.i.epil = load i32, ptr %dict_key_tag_ptr1504.i.epil, align 4
  %value_tag_eq1506.i.epil = icmp eq i32 %dict_key_tag1505.i.epil, %dict_iter_key_tag1433.i
  %value_eq1507.i.epil = fcmp oeq double %dict_key_value1500.i.epil, %dict_iter_key1428.i
  %runtime_eq1508.i.epil = and i1 %value_eq1507.i.epil, %value_tag_eq1506.i.epil
  %dict_find_should_store1509.i.epil = and i1 %dict_find_not_found_yet1495.i.epil, %runtime_eq1508.i.epil
  %dict_find_next_result1510.i.epil = select i1 %dict_find_should_store1509.i.epil, i32 %dict_find_next151229062910.i.unr, i32 %dict_find_next_result151029072909.i.unr
  br label %dict_find_after1490.i

dict_find_after1490.i:                            ; preds = %dict_find_body1489.i.epil, %dict_find_after1490.i.loopexit.unr-lcssa, %for120_yield.i
  %dict_find_next_result15102907.lcssa.i = phi i32 [ -1, %for120_yield.i ], [ %dict_find_next_result1510.i.lcssa.ph, %dict_find_after1490.i.loopexit.unr-lcssa ], [ %dict_find_next_result1510.i.epil, %dict_find_body1489.i.epil ]
  %dict_values_slot_base1514.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1515.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1514.i, i64 %38
  %dict_values_base1516.i = load ptr, ptr %dict_values_slot1515.i, align 8
  %59 = sext i32 %dict_find_next_result15102907.lcssa.i to i64
  %dict_value_ptr1517.i = getelementptr inbounds double, ptr %dict_values_base1516.i, i64 %59
  %dict_value_tags_slot_base1518.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1519.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1518.i, i64 %38
  %dict_value_tags_base1520.i = load ptr, ptr %dict_value_tags_slot1519.i, align 8
  %dict_value_tag_ptr1521.i = getelementptr inbounds i32, ptr %dict_value_tags_base1520.i, i64 %59
  %dict_value1522.i = load double, ptr %dict_value_ptr1517.i, align 8
  %dict_value_tag1523.i = load i32, ptr %dict_value_tag_ptr1521.i, align 4
  switch i32 %dict_value_tag1523.i, label %print_number1540.i [
    i32 1, label %print_bool1534.i
    i32 5, label %print_list1536.i
    i32 7, label %print_tuple1537.i
    i32 6, label %print_dict1538.i
    i32 4, label %print_string1535.i
    i32 10, label %print_none1539.i
  ]

print_bool1534.i:                                 ; preds = %dict_find_after1490.i
  %bool_true1553.i = fcmp ueq double %dict_value1522.i, 0.000000e+00
  br i1 %bool_true1553.i, label %print_false1555.i, label %print_true1554.i

print_string1535.i:                               ; preds = %dict_find_after1490.i
  %string_id1558.i = fptoui double %dict_value1522.i to i32
  %string_ptrs_base1559.i = load ptr, ptr @pyib_string_ptrs, align 8
  %60 = sext i32 %string_id1558.i to i64
  %string_ptr_slot1560.i = getelementptr inbounds ptr, ptr %string_ptrs_base1559.i, i64 %60
  %string_ptr1561.i = load ptr, ptr %string_ptr_slot1560.i, align 8
  %puts2805.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1561.i)
  br label %print_after1541.i

print_list1536.i:                                 ; preds = %dict_find_after1490.i
  %putchar2813.i = tail call i32 @putchar(i32 91)
  %list_len_id1564.i = fptoui double %dict_value1522.i to i32
  %list_length_ptr_base1565.i = load ptr, ptr @pyib_list_lengths, align 8
  %61 = sext i32 %list_len_id1564.i to i64
  %list_length_ptr1566.i = getelementptr inbounds i32, ptr %list_length_ptr_base1565.i, i64 %61
  %list_len1567.i = load i32, ptr %list_length_ptr1566.i, align 4
  %print_list_keep_going15732917.not.i = icmp eq i32 %list_len1567.i, 0
  br i1 %print_list_keep_going15732917.not.i, label %print_list_after1571.i, label %print_list_value1577.peel.i

print_list_value1577.peel.i:                      ; preds = %print_list1536.i
  %list_value_base_slot_base1580.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1581.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1580.peel.i, i64 %61
  %list_value_base1582.peel.i = load ptr, ptr %list_value_base_slot1581.peel.i, align 8
  %list_value1588.peel.i = load double, ptr %list_value_base1582.peel.i, align 8
  %print_inline_number_call1590.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value1588.peel.i)
  %print_list_keep_going1573.peel.not.i = icmp eq i32 %list_len1567.i, 1
  br i1 %print_list_keep_going1573.peel.not.i, label %print_list_after1571.i, label %print_list_body1570.i

print_tuple1537.i:                                ; preds = %dict_find_after1490.i
  %putchar2809.i = tail call i32 @putchar(i32 40)
  %list_len_id1595.i = fptoui double %dict_value1522.i to i32
  %list_length_ptr_base1596.i = load ptr, ptr @pyib_list_lengths, align 8
  %62 = sext i32 %list_len_id1595.i to i64
  %list_length_ptr1597.i = getelementptr inbounds i32, ptr %list_length_ptr_base1596.i, i64 %62
  %list_len1598.i = load i32, ptr %list_length_ptr1597.i, align 4
  %cond2974.i = icmp eq i32 %list_len1598.i, 0
  br i1 %cond2974.i, label %print_tuple_close1625.i, label %print_list_value1608.peel.i

print_list_value1608.peel.i:                      ; preds = %print_tuple1537.i
  %list_value_base_slot_base1611.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1612.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1611.peel.i, i64 %62
  %list_value_base1613.peel.i = load ptr, ptr %list_value_base_slot1612.peel.i, align 8
  %list_value1619.peel.i = load double, ptr %list_value_base1613.peel.i, align 8
  %print_inline_number_call1621.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value1619.peel.i)
  %cond2975.i = icmp eq i32 %list_len1598.i, 1
  br i1 %cond2975.i, label %print_tuple_single_comma1624.i, label %print_list_body1601.i

print_dict1538.i:                                 ; preds = %dict_find_after1490.i
  %putchar2806.i = tail call i32 @putchar(i32 123)
  %dict_len_id1630.i = fptoui double %dict_value1522.i to i32
  %dict_length_ptr_base1631.i = load ptr, ptr @pyib_dict_lengths, align 8
  %63 = sext i32 %dict_len_id1630.i to i64
  %dict_length_ptr1632.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1631.i, i64 %63
  %dict_len1633.i = load i32, ptr %dict_length_ptr1632.i, align 4
  %print_dict_keep_going16402913.not.i = icmp eq i32 %dict_len1633.i, 0
  br i1 %print_dict_keep_going16402913.not.i, label %print_dict_after1638.i, label %print_dict_value1644.peel.i

print_dict_value1644.peel.i:                      ; preds = %print_dict1538.i
  %dict_key_values_slot_base1646.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1647.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1646.peel.i, i64 %63
  %dict_key_values_base1648.peel.i = load ptr, ptr %dict_key_values_slot1647.peel.i, align 8
  %print_dict_key1650.peel.i = load double, ptr %dict_key_values_base1648.peel.i, align 8
  %dict_values_slot_base1656.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1657.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1656.peel.i, i64 %63
  %dict_values_base1658.peel.i = load ptr, ptr %dict_values_slot1657.peel.i, align 8
  %print_dict_value1660.peel.i = load double, ptr %dict_values_base1658.peel.i, align 8
  %print_inline_number_call1666.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key1650.peel.i)
  %print_dict_colon1667.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call1668.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value1660.peel.i)
  %print_dict_keep_going1640.peel.not.i = icmp eq i32 %dict_len1633.i, 1
  br i1 %print_dict_keep_going1640.peel.not.i, label %print_dict_after1638.i, label %print_dict_body1637.i

print_none1539.i:                                 ; preds = %dict_find_after1490.i
  %puts2804.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.98)
  br label %print_after1541.i

print_number1540.i:                               ; preds = %dict_find_after1490.i
  %print_number_call1673.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.86, double %dict_value1522.i)
  br label %print_after1541.i

print_after1541.i:                                ; preds = %print_dict_after1638.i, %print_tuple_close1625.i, %print_list_after1571.i, %print_false1555.i, %print_true1554.i, %print_number1540.i, %print_none1539.i, %print_string1535.i
  %iter_has_next_pos1405.i = fcmp olt double %iter_next1408.i, %dict_iter_len_f641388.i
  br i1 %iter_has_next_pos1405.i, label %for120_yield.i, label %b160.i

print_true1554.i:                                 ; preds = %print_bool1534.i
  %puts2817.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.103)
  br label %print_after1541.i

print_false1555.i:                                ; preds = %print_bool1534.i
  %puts2816.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.102)
  br label %print_after1541.i

print_list_body1570.i:                            ; preds = %print_list_value1577.peel.i, %print_list_body1570.i
  %storemerge28142918.i = phi i32 [ %print_list_next1592.i, %print_list_body1570.i ], [ 1, %print_list_value1577.peel.i ]
  %print_list_comma_call1578.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %list_value_base_slot_base1580.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1581.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1580.i, i64 %61
  %list_value_base1582.i = load ptr, ptr %list_value_base_slot1581.i, align 8
  %64 = sext i32 %storemerge28142918.i to i64
  %list_value_ptr1583.i = getelementptr inbounds double, ptr %list_value_base1582.i, i64 %64
  %list_value1588.i = load double, ptr %list_value_ptr1583.i, align 8
  %print_inline_number_call1590.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value1588.i)
  %print_list_next1592.i = add nuw i32 %storemerge28142918.i, 1
  %print_list_keep_going1573.i = icmp ult i32 %print_list_next1592.i, %list_len1567.i
  br i1 %print_list_keep_going1573.i, label %print_list_body1570.i, label %print_list_after1571.i, !llvm.loop !4

print_list_after1571.i:                           ; preds = %print_list_body1570.i, %print_list_value1577.peel.i, %print_list1536.i
  %puts2815.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.101)
  br label %print_after1541.i

print_list_body1601.i:                            ; preds = %print_list_value1608.peel.i, %print_list_body1601.i
  %storemerge28102916.i = phi i32 [ %print_list_next1623.i, %print_list_body1601.i ], [ 1, %print_list_value1608.peel.i ]
  %print_list_comma_call1609.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %list_value_base_slot_base1611.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1612.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1611.i, i64 %62
  %list_value_base1613.i = load ptr, ptr %list_value_base_slot1612.i, align 8
  %65 = sext i32 %storemerge28102916.i to i64
  %list_value_ptr1614.i = getelementptr inbounds double, ptr %list_value_base1613.i, i64 %65
  %list_value1619.i = load double, ptr %list_value_ptr1614.i, align 8
  %print_inline_number_call1621.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value1619.i)
  %print_list_next1623.i = add nuw i32 %storemerge28102916.i, 1
  %print_list_keep_going1604.i = icmp ult i32 %print_list_next1623.i, %list_len1598.i
  br i1 %print_list_keep_going1604.i, label %print_list_body1601.i, label %print_tuple_close1625.i, !llvm.loop !5

print_tuple_single_comma1624.i:                   ; preds = %print_list_value1608.peel.i
  %putchar2811.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1625.i

print_tuple_close1625.i:                          ; preds = %print_list_body1601.i, %print_tuple_single_comma1624.i, %print_tuple1537.i
  %puts2812.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.100)
  br label %print_after1541.i

print_dict_body1637.i:                            ; preds = %print_dict_value1644.peel.i, %print_dict_body1637.i
  %storemerge28072914.i = phi i32 [ %print_dict_next1670.i, %print_dict_body1637.i ], [ 1, %print_dict_value1644.peel.i ]
  %print_dict_comma_call1645.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %dict_key_values_slot_base1646.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1647.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1646.i, i64 %63
  %dict_key_values_base1648.i = load ptr, ptr %dict_key_values_slot1647.i, align 8
  %66 = sext i32 %storemerge28072914.i to i64
  %dict_key_value_ptr1649.i = getelementptr inbounds double, ptr %dict_key_values_base1648.i, i64 %66
  %print_dict_key1650.i = load double, ptr %dict_key_value_ptr1649.i, align 8
  %dict_values_slot_base1656.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1657.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1656.i, i64 %63
  %dict_values_base1658.i = load ptr, ptr %dict_values_slot1657.i, align 8
  %dict_value_ptr1659.i = getelementptr inbounds double, ptr %dict_values_base1658.i, i64 %66
  %print_dict_value1660.i = load double, ptr %dict_value_ptr1659.i, align 8
  %print_inline_number_call1666.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key1650.i)
  %print_dict_colon1667.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call1668.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value1660.i)
  %print_dict_next1670.i = add nuw i32 %storemerge28072914.i, 1
  %print_dict_keep_going1640.i = icmp ult i32 %print_dict_next1670.i, %dict_len1633.i
  br i1 %print_dict_keep_going1640.i, label %print_dict_body1637.i, label %print_dict_after1638.i, !llvm.loop !6

print_dict_after1638.i:                           ; preds = %print_dict_body1637.i, %print_dict_value1644.peel.i, %print_dict1538.i
  %puts2808.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.99)
  br label %print_after1541.i

dict_table_grow1688.i:                            ; preds = %b160.i
  %dict_table_is_empty1690.i = icmp eq i32 %dict_table_capacity1686.i, 0
  %dict_table_doubled1691.i = shl i32 %dict_table_capacity1686.i, 1
  %dict_table_new_capacity1692.i = select i1 %dict_table_is_empty1690.i, i32 256, i32 %dict_table_doubled1691.i
  %dict_table_ptr_bytes1693.i = shl i32 %dict_table_new_capacity1692.i, 3
  %dict_table_i32_bytes1694.i = shl i32 %dict_table_new_capacity1692.i, 2
  %dict_table_old1695.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new1696.i = tail call ptr @realloc(ptr %dict_table_old1695.i, i32 %dict_table_ptr_bytes1693.i)
  store ptr %dict_table_new1696.i, ptr @pyib_dict_key_values, align 8
  %dict_table_old1697.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1698.i = tail call ptr @realloc(ptr %dict_table_old1697.i, i32 %dict_table_ptr_bytes1693.i)
  store ptr %dict_table_new1698.i, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1699.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1700.i = tail call ptr @realloc(ptr %dict_table_old1699.i, i32 %dict_table_ptr_bytes1693.i)
  store ptr %dict_table_new1700.i, ptr @pyib_dict_values, align 8
  %dict_table_old1701.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1702.i = tail call ptr @realloc(ptr %dict_table_old1701.i, i32 %dict_table_ptr_bytes1693.i)
  store ptr %dict_table_new1702.i, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1703.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1704.i = tail call ptr @realloc(ptr %dict_table_old1703.i, i32 %dict_table_i32_bytes1694.i)
  store ptr %dict_table_new1704.i, ptr @pyib_dict_lengths, align 8
  %dict_table_old1705.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1706.i = tail call ptr @realloc(ptr %dict_table_old1705.i, i32 %dict_table_i32_bytes1694.i)
  store ptr %dict_table_new1706.i, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity1692.i, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after1689.i

dict_table_grow_after1689.i:                      ; preds = %dict_table_grow1688.i, %b160.i
  %dict_length_ptr_base1707.i = load ptr, ptr @pyib_dict_lengths, align 8
  %67 = sext i32 %dict_id1684.i to i64
  %dict_length_ptr1708.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1707.i, i64 %67
  store i32 0, ptr %dict_length_ptr1708.i, align 4
  %dict_capacity_ptr_base1709.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1710.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1709.i, i64 %67
  store i32 8, ptr %dict_capacity_ptr1710.i, align 4
  %dict_key_values_alloc1711.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc1712.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc1713.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc1714.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1715.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1716.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1715.i, i64 %67
  store ptr %dict_key_values_alloc1711.i, ptr %dict_key_values_slot1716.i, align 8
  %dict_key_tags_slot_base1717.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1718.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1717.i, i64 %67
  store ptr %dict_key_tags_alloc1712.i, ptr %dict_key_tags_slot1718.i, align 8
  %dict_values_slot_base1719.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1720.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1719.i, i64 %67
  store ptr %dict_values_alloc1713.i, ptr %dict_values_slot1720.i, align 8
  %dict_value_tags_slot_base1721.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1722.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1721.i, i64 %67
  store ptr %dict_value_tags_alloc1714.i, ptr %dict_value_tags_slot1722.i, align 8
  %dict_length_ptr_base1765.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1766.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1765.i, i64 %67
  %dict_len1767.i = load i32, ptr %dict_length_ptr1766.i, align 4
  %dict_iter_len_f641768.i = uitofp i32 %dict_len1767.i to double
  %iter_has_next_pos17852924.not.i = icmp eq i32 %dict_len1767.i, 0
  br i1 %iter_has_next_pos17852924.not.i, label %b188.i, label %for172_yield.i

for172_yield.i:                                   ; preds = %dict_table_grow_after1689.i, %for172_yield.i
  %count_num.02926.i = phi double [ %fadd1857.i, %for172_yield.i ], [ 0.000000e+00, %dict_table_grow_after1689.i ]
  %iter_next178829232925.i = phi double [ %iter_next1788.i, %for172_yield.i ], [ 0.000000e+00, %dict_table_grow_after1689.i ]
  %iter_next1788.i = fadd double %iter_next178829232925.i, 1.000000e+00
  %fadd1857.i = fadd double %count_num.02926.i, 1.000000e+00
  %iter_has_next_pos1785.i = fcmp olt double %iter_next1788.i, %dict_iter_len_f641768.i
  br i1 %iter_has_next_pos1785.i, label %for172_yield.i, label %b188.i

for214_yield.i:                                   ; preds = %b188.i, %dict_grow_after2283.i
  %iter_next207429432945.i = phi double [ %iter_next2074.i, %dict_grow_after2283.i ], [ 0.000000e+00, %b188.i ]
  %iter_next2074.i = fadd double %iter_next207429432945.i, 1.000000e+00
  %container_iter_index2085.i = fptoui double %iter_next207429432945.i to i32
  %dict_key_values_slot_base2090.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2091.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2090.i, i64 %5
  %dict_key_values_base2092.i = load ptr, ptr %dict_key_values_slot2091.i, align 8
  %68 = sext i32 %container_iter_index2085.i to i64
  %dict_key_value_ptr2093.i = getelementptr inbounds double, ptr %dict_key_values_base2092.i, i64 %68
  %dict_iter_key2094.i = load double, ptr %dict_key_value_ptr2093.i, align 8
  %dict_key_tags_slot_base2095.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2096.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2095.i, i64 %5
  %dict_key_tags_base2097.i = load ptr, ptr %dict_key_tags_slot2096.i, align 8
  %dict_key_tag_ptr2098.i = getelementptr inbounds i32, ptr %dict_key_tags_base2097.i, i64 %68
  %dict_iter_key_tag2099.i = load i32, ptr %dict_key_tag_ptr2098.i, align 4
  %dict_length_ptr_base2149.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2150.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2149.i, i64 %5
  %dict_len2151.i = load i32, ptr %dict_length_ptr2150.i, align 4
  %dict_find_keep_going21582931.not.i = icmp eq i32 %dict_len2151.i, 0
  br i1 %dict_find_keep_going21582931.not.i, label %dict_find_after2156.i, label %dict_find_body2155.i.preheader

dict_find_body2155.i.preheader:                   ; preds = %for214_yield.i
  %xtraiter45 = and i32 %dict_len2151.i, 1
  %69 = icmp eq i32 %dict_len2151.i, 1
  br i1 %69, label %dict_find_after2156.i.loopexit.unr-lcssa, label %dict_find_body2155.i.preheader.new

dict_find_body2155.i.preheader.new:               ; preds = %dict_find_body2155.i.preheader
  %unroll_iter48 = and i32 %dict_len2151.i, -2
  br label %dict_find_body2155.i

dict_find_body2155.i:                             ; preds = %dict_find_body2155.i, %dict_find_body2155.i.preheader.new
  %dict_find_next217829292933.i = phi i32 [ 0, %dict_find_body2155.i.preheader.new ], [ %dict_find_next2178.i.1, %dict_find_body2155.i ]
  %dict_find_next_result217629302932.i = phi i32 [ -1, %dict_find_body2155.i.preheader.new ], [ %dict_find_next_result2176.i.1, %dict_find_body2155.i ]
  %niter49 = phi i32 [ 0, %dict_find_body2155.i.preheader.new ], [ %niter49.next.1, %dict_find_body2155.i ]
  %dict_find_not_found_yet2161.i = icmp eq i32 %dict_find_next_result217629302932.i, -1
  %70 = sext i32 %dict_find_next217829292933.i to i64
  %dict_key_value_ptr2165.i = getelementptr inbounds double, ptr %dict_key_values_base2092.i, i64 %70
  %dict_key_value2166.i = load double, ptr %dict_key_value_ptr2165.i, align 8
  %dict_key_tag_ptr2170.i = getelementptr inbounds i32, ptr %dict_key_tags_base2097.i, i64 %70
  %dict_key_tag2171.i = load i32, ptr %dict_key_tag_ptr2170.i, align 4
  %value_tag_eq2172.i = icmp eq i32 %dict_key_tag2171.i, %dict_iter_key_tag2099.i
  %value_eq2173.i = fcmp oeq double %dict_key_value2166.i, %dict_iter_key2094.i
  %runtime_eq2174.i = and i1 %value_eq2173.i, %value_tag_eq2172.i
  %dict_find_should_store2175.i = and i1 %dict_find_not_found_yet2161.i, %runtime_eq2174.i
  %dict_find_next_result2176.i = select i1 %dict_find_should_store2175.i, i32 %dict_find_next217829292933.i, i32 %dict_find_next_result217629302932.i
  %dict_find_next2178.i = or disjoint i32 %dict_find_next217829292933.i, 1
  %dict_find_not_found_yet2161.i.1 = icmp eq i32 %dict_find_next_result2176.i, -1
  %71 = sext i32 %dict_find_next2178.i to i64
  %dict_key_value_ptr2165.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2092.i, i64 %71
  %dict_key_value2166.i.1 = load double, ptr %dict_key_value_ptr2165.i.1, align 8
  %dict_key_tag_ptr2170.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2097.i, i64 %71
  %dict_key_tag2171.i.1 = load i32, ptr %dict_key_tag_ptr2170.i.1, align 4
  %value_tag_eq2172.i.1 = icmp eq i32 %dict_key_tag2171.i.1, %dict_iter_key_tag2099.i
  %value_eq2173.i.1 = fcmp oeq double %dict_key_value2166.i.1, %dict_iter_key2094.i
  %runtime_eq2174.i.1 = and i1 %value_eq2173.i.1, %value_tag_eq2172.i.1
  %dict_find_should_store2175.i.1 = and i1 %dict_find_not_found_yet2161.i.1, %runtime_eq2174.i.1
  %dict_find_next_result2176.i.1 = select i1 %dict_find_should_store2175.i.1, i32 %dict_find_next2178.i, i32 %dict_find_next_result2176.i
  %dict_find_next2178.i.1 = add nuw i32 %dict_find_next217829292933.i, 2
  %niter49.next.1 = add i32 %niter49, 2
  %niter49.ncmp.1.not = icmp eq i32 %niter49.next.1, %unroll_iter48
  br i1 %niter49.ncmp.1.not, label %dict_find_after2156.i.loopexit.unr-lcssa, label %dict_find_body2155.i

dict_find_after2156.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2155.i, %dict_find_body2155.i.preheader
  %dict_find_next_result2176.i.lcssa.ph = phi i32 [ undef, %dict_find_body2155.i.preheader ], [ %dict_find_next_result2176.i.1, %dict_find_body2155.i ]
  %dict_find_next217829292933.i.unr = phi i32 [ 0, %dict_find_body2155.i.preheader ], [ %dict_find_next2178.i.1, %dict_find_body2155.i ]
  %dict_find_next_result217629302932.i.unr = phi i32 [ -1, %dict_find_body2155.i.preheader ], [ %dict_find_next_result2176.i.1, %dict_find_body2155.i ]
  %lcmp.mod46.not = icmp eq i32 %xtraiter45, 0
  br i1 %lcmp.mod46.not, label %dict_find_after2156.i, label %dict_find_body2155.i.epil

dict_find_body2155.i.epil:                        ; preds = %dict_find_after2156.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2161.i.epil = icmp eq i32 %dict_find_next_result217629302932.i.unr, -1
  %72 = sext i32 %dict_find_next217829292933.i.unr to i64
  %dict_key_value_ptr2165.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2092.i, i64 %72
  %dict_key_value2166.i.epil = load double, ptr %dict_key_value_ptr2165.i.epil, align 8
  %dict_key_tag_ptr2170.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2097.i, i64 %72
  %dict_key_tag2171.i.epil = load i32, ptr %dict_key_tag_ptr2170.i.epil, align 4
  %value_tag_eq2172.i.epil = icmp eq i32 %dict_key_tag2171.i.epil, %dict_iter_key_tag2099.i
  %value_eq2173.i.epil = fcmp oeq double %dict_key_value2166.i.epil, %dict_iter_key2094.i
  %runtime_eq2174.i.epil = and i1 %value_eq2173.i.epil, %value_tag_eq2172.i.epil
  %dict_find_should_store2175.i.epil = and i1 %dict_find_not_found_yet2161.i.epil, %runtime_eq2174.i.epil
  %dict_find_next_result2176.i.epil = select i1 %dict_find_should_store2175.i.epil, i32 %dict_find_next217829292933.i.unr, i32 %dict_find_next_result217629302932.i.unr
  br label %dict_find_after2156.i

dict_find_after2156.i:                            ; preds = %dict_find_body2155.i.epil, %dict_find_after2156.i.loopexit.unr-lcssa, %for214_yield.i
  %dict_find_next_result21762930.lcssa.i = phi i32 [ -1, %for214_yield.i ], [ %dict_find_next_result2176.i.lcssa.ph, %dict_find_after2156.i.loopexit.unr-lcssa ], [ %dict_find_next_result2176.i.epil, %dict_find_body2155.i.epil ]
  %dict_values_slot_base2180.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2181.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2180.i, i64 %5
  %dict_values_base2182.i = load ptr, ptr %dict_values_slot2181.i, align 8
  %73 = sext i32 %dict_find_next_result21762930.lcssa.i to i64
  %dict_value_ptr2183.i = getelementptr inbounds double, ptr %dict_values_base2182.i, i64 %73
  %dict_value_tags_slot_base2184.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2185.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2184.i, i64 %5
  %dict_value2188.i = load double, ptr %dict_value_ptr2183.i, align 8
  %fadd2210.i = fadd double %dict_value2188.i, 1.000000e+00
  br i1 %dict_find_keep_going21582931.not.i, label %dict_find_after2253.i, label %dict_find_body2252.i.preheader

dict_find_body2252.i.preheader:                   ; preds = %dict_find_after2156.i
  %xtraiter50 = and i32 %dict_len2151.i, 1
  %74 = icmp eq i32 %dict_len2151.i, 1
  br i1 %74, label %dict_find_after2253.i.loopexit.unr-lcssa, label %dict_find_body2252.i.preheader.new

dict_find_body2252.i.preheader.new:               ; preds = %dict_find_body2252.i.preheader
  %unroll_iter53 = and i32 %dict_len2151.i, -2
  br label %dict_find_body2252.i

dict_find_body2252.i:                             ; preds = %dict_find_body2252.i, %dict_find_body2252.i.preheader.new
  %dict_find_next227529362940.i = phi i32 [ 0, %dict_find_body2252.i.preheader.new ], [ %dict_find_next2275.i.1, %dict_find_body2252.i ]
  %dict_find_next_result227329372939.i = phi i32 [ -1, %dict_find_body2252.i.preheader.new ], [ %dict_find_next_result2273.i.1, %dict_find_body2252.i ]
  %niter54 = phi i32 [ 0, %dict_find_body2252.i.preheader.new ], [ %niter54.next.1, %dict_find_body2252.i ]
  %dict_find_not_found_yet2258.i = icmp eq i32 %dict_find_next_result227329372939.i, -1
  %75 = sext i32 %dict_find_next227529362940.i to i64
  %dict_key_value_ptr2262.i = getelementptr inbounds double, ptr %dict_key_values_base2092.i, i64 %75
  %dict_key_value2263.i = load double, ptr %dict_key_value_ptr2262.i, align 8
  %dict_key_tag_ptr2267.i = getelementptr inbounds i32, ptr %dict_key_tags_base2097.i, i64 %75
  %dict_key_tag2268.i = load i32, ptr %dict_key_tag_ptr2267.i, align 4
  %value_tag_eq2269.i = icmp eq i32 %dict_key_tag2268.i, %dict_iter_key_tag2099.i
  %value_eq2270.i = fcmp oeq double %dict_key_value2263.i, %dict_iter_key2094.i
  %runtime_eq2271.i = and i1 %value_eq2270.i, %value_tag_eq2269.i
  %dict_find_should_store2272.i = and i1 %dict_find_not_found_yet2258.i, %runtime_eq2271.i
  %dict_find_next_result2273.i = select i1 %dict_find_should_store2272.i, i32 %dict_find_next227529362940.i, i32 %dict_find_next_result227329372939.i
  %dict_find_next2275.i = or disjoint i32 %dict_find_next227529362940.i, 1
  %dict_find_not_found_yet2258.i.1 = icmp eq i32 %dict_find_next_result2273.i, -1
  %76 = sext i32 %dict_find_next2275.i to i64
  %dict_key_value_ptr2262.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2092.i, i64 %76
  %dict_key_value2263.i.1 = load double, ptr %dict_key_value_ptr2262.i.1, align 8
  %dict_key_tag_ptr2267.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2097.i, i64 %76
  %dict_key_tag2268.i.1 = load i32, ptr %dict_key_tag_ptr2267.i.1, align 4
  %value_tag_eq2269.i.1 = icmp eq i32 %dict_key_tag2268.i.1, %dict_iter_key_tag2099.i
  %value_eq2270.i.1 = fcmp oeq double %dict_key_value2263.i.1, %dict_iter_key2094.i
  %runtime_eq2271.i.1 = and i1 %value_eq2270.i.1, %value_tag_eq2269.i.1
  %dict_find_should_store2272.i.1 = and i1 %dict_find_not_found_yet2258.i.1, %runtime_eq2271.i.1
  %dict_find_next_result2273.i.1 = select i1 %dict_find_should_store2272.i.1, i32 %dict_find_next2275.i, i32 %dict_find_next_result2273.i
  %dict_find_next2275.i.1 = add nuw i32 %dict_find_next227529362940.i, 2
  %niter54.next.1 = add i32 %niter54, 2
  %niter54.ncmp.1.not = icmp eq i32 %niter54.next.1, %unroll_iter53
  br i1 %niter54.ncmp.1.not, label %dict_find_after2253.i.loopexit.unr-lcssa, label %dict_find_body2252.i

dict_find_after2253.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2252.i, %dict_find_body2252.i.preheader
  %dict_find_next_result2273.i.lcssa.ph = phi i32 [ undef, %dict_find_body2252.i.preheader ], [ %dict_find_next_result2273.i.1, %dict_find_body2252.i ]
  %dict_find_next227529362940.i.unr = phi i32 [ 0, %dict_find_body2252.i.preheader ], [ %dict_find_next2275.i.1, %dict_find_body2252.i ]
  %dict_find_next_result227329372939.i.unr = phi i32 [ -1, %dict_find_body2252.i.preheader ], [ %dict_find_next_result2273.i.1, %dict_find_body2252.i ]
  %lcmp.mod51.not = icmp eq i32 %xtraiter50, 0
  br i1 %lcmp.mod51.not, label %dict_find_after2253.i, label %dict_find_body2252.i.epil

dict_find_body2252.i.epil:                        ; preds = %dict_find_after2253.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2258.i.epil = icmp eq i32 %dict_find_next_result227329372939.i.unr, -1
  %77 = sext i32 %dict_find_next227529362940.i.unr to i64
  %dict_key_value_ptr2262.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2092.i, i64 %77
  %dict_key_value2263.i.epil = load double, ptr %dict_key_value_ptr2262.i.epil, align 8
  %dict_key_tag_ptr2267.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2097.i, i64 %77
  %dict_key_tag2268.i.epil = load i32, ptr %dict_key_tag_ptr2267.i.epil, align 4
  %value_tag_eq2269.i.epil = icmp eq i32 %dict_key_tag2268.i.epil, %dict_iter_key_tag2099.i
  %value_eq2270.i.epil = fcmp oeq double %dict_key_value2263.i.epil, %dict_iter_key2094.i
  %runtime_eq2271.i.epil = and i1 %value_eq2270.i.epil, %value_tag_eq2269.i.epil
  %dict_find_should_store2272.i.epil = and i1 %dict_find_not_found_yet2258.i.epil, %runtime_eq2271.i.epil
  %dict_find_next_result2273.i.epil = select i1 %dict_find_should_store2272.i.epil, i32 %dict_find_next227529362940.i.unr, i32 %dict_find_next_result227329372939.i.unr
  br label %dict_find_after2253.i

dict_find_after2253.i:                            ; preds = %dict_find_body2252.i.epil, %dict_find_after2253.i.loopexit.unr-lcssa, %dict_find_after2156.i
  %dict_find_next_result22732937.lcssa.i = phi i32 [ -1, %dict_find_after2156.i ], [ %dict_find_next_result2273.i.lcssa.ph, %dict_find_after2253.i.loopexit.unr-lcssa ], [ %dict_find_next_result2273.i.epil, %dict_find_body2252.i.epil ]
  %dict_not_found2277.i = icmp eq i32 %dict_find_next_result22732937.lcssa.i, -1
  %dict_capacity_ptr_base2278.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2279.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2278.i, i64 %5
  %dict_capacity2280.i = load i32, ptr %dict_capacity_ptr2279.i, align 4
  %dict_needs_growth2281.not.i = icmp ult i32 %dict_len2151.i, %dict_capacity2280.i
  br i1 %dict_needs_growth2281.not.i, label %dict_grow_after2283.i, label %dict_grow2282.i

dict_grow2282.i:                                  ; preds = %dict_find_after2253.i
  %dict_capacity_doubled2284.i = shl i32 %dict_capacity2280.i, 1
  %dict_value_bytes2285.i = shl i32 %dict_capacity2280.i, 4
  %dict_tag_bytes2286.i = shl i32 %dict_capacity2280.i, 3
  %dict_key_values2296.i = tail call ptr @realloc(ptr %dict_key_values_base2092.i, i32 %dict_value_bytes2285.i)
  store ptr %dict_key_values2296.i, ptr %dict_key_values_slot2091.i, align 8
  %dict_key_tags2297.i = load ptr, ptr %dict_key_tags_slot2096.i, align 8
  %dict_key_tags2298.i = tail call ptr @realloc(ptr %dict_key_tags2297.i, i32 %dict_tag_bytes2286.i)
  store ptr %dict_key_tags2298.i, ptr %dict_key_tags_slot2096.i, align 8
  %dict_values2299.i = load ptr, ptr %dict_values_slot2181.i, align 8
  %dict_values2300.i = tail call ptr @realloc(ptr %dict_values2299.i, i32 %dict_value_bytes2285.i)
  store ptr %dict_values2300.i, ptr %dict_values_slot2181.i, align 8
  %dict_value_tags2301.i = load ptr, ptr %dict_value_tags_slot2185.i, align 8
  %dict_value_tags2302.i = tail call ptr @realloc(ptr %dict_value_tags2301.i, i32 %dict_tag_bytes2286.i)
  store ptr %dict_value_tags2302.i, ptr %dict_value_tags_slot2185.i, align 8
  store i32 %dict_capacity_doubled2284.i, ptr %dict_capacity_ptr2279.i, align 4
  br label %dict_grow_after2283.i

dict_grow_after2283.i:                            ; preds = %dict_grow2282.i, %dict_find_after2253.i
  %dict_store_index2303.i = select i1 %dict_not_found2277.i, i32 %dict_len2151.i, i32 %dict_find_next_result22732937.lcssa.i
  %dict_key_values_slot_base2304.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2305.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2304.i, i64 %5
  %dict_key_values_base2306.i = load ptr, ptr %dict_key_values_slot2305.i, align 8
  %78 = sext i32 %dict_store_index2303.i to i64
  %dict_key_value_ptr2307.i = getelementptr inbounds double, ptr %dict_key_values_base2306.i, i64 %78
  store double %dict_iter_key2094.i, ptr %dict_key_value_ptr2307.i, align 8
  %dict_key_tags_slot_base2308.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2309.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2308.i, i64 %5
  %dict_key_tags_base2310.i = load ptr, ptr %dict_key_tags_slot2309.i, align 8
  %dict_key_tag_ptr2311.i = getelementptr inbounds i32, ptr %dict_key_tags_base2310.i, i64 %78
  store i32 %dict_iter_key_tag2099.i, ptr %dict_key_tag_ptr2311.i, align 4
  %dict_values_slot_base2312.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2313.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2312.i, i64 %5
  %dict_values_base2314.i = load ptr, ptr %dict_values_slot2313.i, align 8
  %dict_value_ptr2315.i = getelementptr inbounds double, ptr %dict_values_base2314.i, i64 %78
  store double %fadd2210.i, ptr %dict_value_ptr2315.i, align 8
  %dict_value_tags_slot_base2316.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2317.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2316.i, i64 %5
  %dict_value_tags_base2318.i = load ptr, ptr %dict_value_tags_slot2317.i, align 8
  %dict_value_tag_ptr2319.i = getelementptr inbounds i32, ptr %dict_value_tags_base2318.i, i64 %78
  store i32 0, ptr %dict_value_tag_ptr2319.i, align 4
  %dict_len_inc2320.i = zext i1 %dict_not_found2277.i to i32
  %dict_next_len2321.i = add i32 %dict_len2151.i, %dict_len_inc2320.i
  store i32 %dict_next_len2321.i, ptr %dict_length_ptr2150.i, align 4
  %iter_has_next_pos2071.i = fcmp olt double %iter_next2074.i, %dict_iter_len_f642054.i
  br i1 %iter_has_next_pos2071.i, label %for214_yield.i, label %b248.i

for252_yield.i:                                   ; preds = %b248.i, %print_after2500.i
  %iter_next236729602962.i = phi double [ %iter_next2367.i, %print_after2500.i ], [ 0.000000e+00, %b248.i ]
  %iter_next2367.i = fadd double %iter_next236729602962.i, 1.000000e+00
  %container_iter_index2378.i = fptoui double %iter_next236729602962.i to i32
  %dict_key_values_slot_base2383.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2384.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2383.i, i64 %5
  %dict_key_values_base2385.i = load ptr, ptr %dict_key_values_slot2384.i, align 8
  %79 = sext i32 %container_iter_index2378.i to i64
  %dict_key_value_ptr2386.i = getelementptr inbounds double, ptr %dict_key_values_base2385.i, i64 %79
  %dict_iter_key2387.i = load double, ptr %dict_key_value_ptr2386.i, align 8
  %dict_key_tags_slot_base2388.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2389.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2388.i, i64 %5
  %dict_key_tags_base2390.i = load ptr, ptr %dict_key_tags_slot2389.i, align 8
  %dict_key_tag_ptr2391.i = getelementptr inbounds i32, ptr %dict_key_tags_base2390.i, i64 %79
  %dict_iter_key_tag2392.i = load i32, ptr %dict_key_tag_ptr2391.i, align 4
  %dict_length_ptr_base2442.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2443.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2442.i, i64 %5
  %dict_len2444.i = load i32, ptr %dict_length_ptr2443.i, align 4
  %dict_find_keep_going24512949.not.i = icmp eq i32 %dict_len2444.i, 0
  br i1 %dict_find_keep_going24512949.not.i, label %dict_find_after2449.i, label %dict_find_body2448.i.preheader

dict_find_body2448.i.preheader:                   ; preds = %for252_yield.i
  %xtraiter55 = and i32 %dict_len2444.i, 1
  %80 = icmp eq i32 %dict_len2444.i, 1
  br i1 %80, label %dict_find_after2449.i.loopexit.unr-lcssa, label %dict_find_body2448.i.preheader.new

dict_find_body2448.i.preheader.new:               ; preds = %dict_find_body2448.i.preheader
  %unroll_iter58 = and i32 %dict_len2444.i, -2
  br label %dict_find_body2448.i

dict_find_body2448.i:                             ; preds = %dict_find_body2448.i, %dict_find_body2448.i.preheader.new
  %dict_find_next247129472951.i = phi i32 [ 0, %dict_find_body2448.i.preheader.new ], [ %dict_find_next2471.i.1, %dict_find_body2448.i ]
  %dict_find_next_result246929482950.i = phi i32 [ -1, %dict_find_body2448.i.preheader.new ], [ %dict_find_next_result2469.i.1, %dict_find_body2448.i ]
  %niter59 = phi i32 [ 0, %dict_find_body2448.i.preheader.new ], [ %niter59.next.1, %dict_find_body2448.i ]
  %dict_find_not_found_yet2454.i = icmp eq i32 %dict_find_next_result246929482950.i, -1
  %81 = sext i32 %dict_find_next247129472951.i to i64
  %dict_key_value_ptr2458.i = getelementptr inbounds double, ptr %dict_key_values_base2385.i, i64 %81
  %dict_key_value2459.i = load double, ptr %dict_key_value_ptr2458.i, align 8
  %dict_key_tag_ptr2463.i = getelementptr inbounds i32, ptr %dict_key_tags_base2390.i, i64 %81
  %dict_key_tag2464.i = load i32, ptr %dict_key_tag_ptr2463.i, align 4
  %value_tag_eq2465.i = icmp eq i32 %dict_key_tag2464.i, %dict_iter_key_tag2392.i
  %value_eq2466.i = fcmp oeq double %dict_key_value2459.i, %dict_iter_key2387.i
  %runtime_eq2467.i = and i1 %value_eq2466.i, %value_tag_eq2465.i
  %dict_find_should_store2468.i = and i1 %dict_find_not_found_yet2454.i, %runtime_eq2467.i
  %dict_find_next_result2469.i = select i1 %dict_find_should_store2468.i, i32 %dict_find_next247129472951.i, i32 %dict_find_next_result246929482950.i
  %dict_find_next2471.i = or disjoint i32 %dict_find_next247129472951.i, 1
  %dict_find_not_found_yet2454.i.1 = icmp eq i32 %dict_find_next_result2469.i, -1
  %82 = sext i32 %dict_find_next2471.i to i64
  %dict_key_value_ptr2458.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2385.i, i64 %82
  %dict_key_value2459.i.1 = load double, ptr %dict_key_value_ptr2458.i.1, align 8
  %dict_key_tag_ptr2463.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2390.i, i64 %82
  %dict_key_tag2464.i.1 = load i32, ptr %dict_key_tag_ptr2463.i.1, align 4
  %value_tag_eq2465.i.1 = icmp eq i32 %dict_key_tag2464.i.1, %dict_iter_key_tag2392.i
  %value_eq2466.i.1 = fcmp oeq double %dict_key_value2459.i.1, %dict_iter_key2387.i
  %runtime_eq2467.i.1 = and i1 %value_eq2466.i.1, %value_tag_eq2465.i.1
  %dict_find_should_store2468.i.1 = and i1 %dict_find_not_found_yet2454.i.1, %runtime_eq2467.i.1
  %dict_find_next_result2469.i.1 = select i1 %dict_find_should_store2468.i.1, i32 %dict_find_next2471.i, i32 %dict_find_next_result2469.i
  %dict_find_next2471.i.1 = add nuw i32 %dict_find_next247129472951.i, 2
  %niter59.next.1 = add i32 %niter59, 2
  %niter59.ncmp.1.not = icmp eq i32 %niter59.next.1, %unroll_iter58
  br i1 %niter59.ncmp.1.not, label %dict_find_after2449.i.loopexit.unr-lcssa, label %dict_find_body2448.i

dict_find_after2449.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2448.i, %dict_find_body2448.i.preheader
  %dict_find_next_result2469.i.lcssa.ph = phi i32 [ undef, %dict_find_body2448.i.preheader ], [ %dict_find_next_result2469.i.1, %dict_find_body2448.i ]
  %dict_find_next247129472951.i.unr = phi i32 [ 0, %dict_find_body2448.i.preheader ], [ %dict_find_next2471.i.1, %dict_find_body2448.i ]
  %dict_find_next_result246929482950.i.unr = phi i32 [ -1, %dict_find_body2448.i.preheader ], [ %dict_find_next_result2469.i.1, %dict_find_body2448.i ]
  %lcmp.mod56.not = icmp eq i32 %xtraiter55, 0
  br i1 %lcmp.mod56.not, label %dict_find_after2449.i, label %dict_find_body2448.i.epil

dict_find_body2448.i.epil:                        ; preds = %dict_find_after2449.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2454.i.epil = icmp eq i32 %dict_find_next_result246929482950.i.unr, -1
  %83 = sext i32 %dict_find_next247129472951.i.unr to i64
  %dict_key_value_ptr2458.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2385.i, i64 %83
  %dict_key_value2459.i.epil = load double, ptr %dict_key_value_ptr2458.i.epil, align 8
  %dict_key_tag_ptr2463.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2390.i, i64 %83
  %dict_key_tag2464.i.epil = load i32, ptr %dict_key_tag_ptr2463.i.epil, align 4
  %value_tag_eq2465.i.epil = icmp eq i32 %dict_key_tag2464.i.epil, %dict_iter_key_tag2392.i
  %value_eq2466.i.epil = fcmp oeq double %dict_key_value2459.i.epil, %dict_iter_key2387.i
  %runtime_eq2467.i.epil = and i1 %value_eq2466.i.epil, %value_tag_eq2465.i.epil
  %dict_find_should_store2468.i.epil = and i1 %dict_find_not_found_yet2454.i.epil, %runtime_eq2467.i.epil
  %dict_find_next_result2469.i.epil = select i1 %dict_find_should_store2468.i.epil, i32 %dict_find_next247129472951.i.unr, i32 %dict_find_next_result246929482950.i.unr
  br label %dict_find_after2449.i

dict_find_after2449.i:                            ; preds = %dict_find_body2448.i.epil, %dict_find_after2449.i.loopexit.unr-lcssa, %for252_yield.i
  %dict_find_next_result24692948.lcssa.i = phi i32 [ -1, %for252_yield.i ], [ %dict_find_next_result2469.i.lcssa.ph, %dict_find_after2449.i.loopexit.unr-lcssa ], [ %dict_find_next_result2469.i.epil, %dict_find_body2448.i.epil ]
  %dict_values_slot_base2473.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2474.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2473.i, i64 %5
  %dict_values_base2475.i = load ptr, ptr %dict_values_slot2474.i, align 8
  %84 = sext i32 %dict_find_next_result24692948.lcssa.i to i64
  %dict_value_ptr2476.i = getelementptr inbounds double, ptr %dict_values_base2475.i, i64 %84
  %dict_value_tags_slot_base2477.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2478.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2477.i, i64 %5
  %dict_value_tags_base2479.i = load ptr, ptr %dict_value_tags_slot2478.i, align 8
  %dict_value_tag_ptr2480.i = getelementptr inbounds i32, ptr %dict_value_tags_base2479.i, i64 %84
  %dict_value2481.i = load double, ptr %dict_value_ptr2476.i, align 8
  %dict_value_tag2482.i = load i32, ptr %dict_value_tag_ptr2480.i, align 4
  switch i32 %dict_value_tag2482.i, label %print_number2499.i [
    i32 1, label %print_bool2493.i
    i32 5, label %print_list2495.i
    i32 7, label %print_tuple2496.i
    i32 6, label %print_dict2497.i
    i32 4, label %print_string2494.i
    i32 10, label %print_none2498.i
  ]

print_bool2493.i:                                 ; preds = %dict_find_after2449.i
  %bool_true2512.i = fcmp ueq double %dict_value2481.i, 0.000000e+00
  br i1 %bool_true2512.i, label %print_false2514.i, label %print_true2513.i

print_string2494.i:                               ; preds = %dict_find_after2449.i
  %string_id2517.i = fptoui double %dict_value2481.i to i32
  %string_ptrs_base2518.i = load ptr, ptr @pyib_string_ptrs, align 8
  %85 = sext i32 %string_id2517.i to i64
  %string_ptr_slot2519.i = getelementptr inbounds ptr, ptr %string_ptrs_base2518.i, i64 %85
  %string_ptr2520.i = load ptr, ptr %string_ptr_slot2519.i, align 8
  %puts2793.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2520.i)
  br label %print_after2500.i

print_list2495.i:                                 ; preds = %dict_find_after2449.i
  %putchar2799.i = tail call i32 @putchar(i32 91)
  %list_len_id2523.i = fptoui double %dict_value2481.i to i32
  %list_length_ptr_base2524.i = load ptr, ptr @pyib_list_lengths, align 8
  %86 = sext i32 %list_len_id2523.i to i64
  %list_length_ptr2525.i = getelementptr inbounds i32, ptr %list_length_ptr_base2524.i, i64 %86
  %list_len2526.i = load i32, ptr %list_length_ptr2525.i, align 4
  %print_list_keep_going25322958.not.i = icmp eq i32 %list_len2526.i, 0
  br i1 %print_list_keep_going25322958.not.i, label %print_list_after2530.i, label %print_list_value2536.peel.i

print_list_value2536.peel.i:                      ; preds = %print_list2495.i
  %list_value_base_slot_base2539.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2540.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2539.peel.i, i64 %86
  %list_value_base2541.peel.i = load ptr, ptr %list_value_base_slot2540.peel.i, align 8
  %list_value2547.peel.i = load double, ptr %list_value_base2541.peel.i, align 8
  %print_inline_number_call2549.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value2547.peel.i)
  %print_list_keep_going2532.peel.not.i = icmp eq i32 %list_len2526.i, 1
  br i1 %print_list_keep_going2532.peel.not.i, label %print_list_after2530.i, label %print_list_body2529.i

print_tuple2496.i:                                ; preds = %dict_find_after2449.i
  %putchar2795.i = tail call i32 @putchar(i32 40)
  %list_len_id2554.i = fptoui double %dict_value2481.i to i32
  %list_length_ptr_base2555.i = load ptr, ptr @pyib_list_lengths, align 8
  %87 = sext i32 %list_len_id2554.i to i64
  %list_length_ptr2556.i = getelementptr inbounds i32, ptr %list_length_ptr_base2555.i, i64 %87
  %list_len2557.i = load i32, ptr %list_length_ptr2556.i, align 4
  %cond2976.i = icmp eq i32 %list_len2557.i, 0
  br i1 %cond2976.i, label %print_tuple_close2584.i, label %print_list_value2567.peel.i

print_list_value2567.peel.i:                      ; preds = %print_tuple2496.i
  %list_value_base_slot_base2570.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2571.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2570.peel.i, i64 %87
  %list_value_base2572.peel.i = load ptr, ptr %list_value_base_slot2571.peel.i, align 8
  %list_value2578.peel.i = load double, ptr %list_value_base2572.peel.i, align 8
  %print_inline_number_call2580.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value2578.peel.i)
  %cond2977.i = icmp eq i32 %list_len2557.i, 1
  br i1 %cond2977.i, label %print_tuple_single_comma2583.i, label %print_list_body2560.i

print_dict2497.i:                                 ; preds = %dict_find_after2449.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id2589.i = fptoui double %dict_value2481.i to i32
  %dict_length_ptr_base2590.i = load ptr, ptr @pyib_dict_lengths, align 8
  %88 = sext i32 %dict_len_id2589.i to i64
  %dict_length_ptr2591.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2590.i, i64 %88
  %dict_len2592.i = load i32, ptr %dict_length_ptr2591.i, align 4
  %print_dict_keep_going25992954.not.i = icmp eq i32 %dict_len2592.i, 0
  br i1 %print_dict_keep_going25992954.not.i, label %print_dict_after2597.i, label %print_dict_value2603.peel.i

print_dict_value2603.peel.i:                      ; preds = %print_dict2497.i
  %dict_key_values_slot_base2605.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2606.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2605.peel.i, i64 %88
  %dict_key_values_base2607.peel.i = load ptr, ptr %dict_key_values_slot2606.peel.i, align 8
  %print_dict_key2609.peel.i = load double, ptr %dict_key_values_base2607.peel.i, align 8
  %dict_values_slot_base2615.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2616.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2615.peel.i, i64 %88
  %dict_values_base2617.peel.i = load ptr, ptr %dict_values_slot2616.peel.i, align 8
  %print_dict_value2619.peel.i = load double, ptr %dict_values_base2617.peel.i, align 8
  %print_inline_number_call2625.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key2609.peel.i)
  %print_dict_colon2626.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call2627.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value2619.peel.i)
  %print_dict_keep_going2599.peel.not.i = icmp eq i32 %dict_len2592.i, 1
  br i1 %print_dict_keep_going2599.peel.not.i, label %print_dict_after2597.i, label %print_dict_body2596.i

print_none2498.i:                                 ; preds = %dict_find_after2449.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.98)
  br label %print_after2500.i

print_number2499.i:                               ; preds = %dict_find_after2449.i
  %print_number_call2632.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.86, double %dict_value2481.i)
  br label %print_after2500.i

print_after2500.i:                                ; preds = %print_dict_after2597.i, %print_tuple_close2584.i, %print_list_after2530.i, %print_false2514.i, %print_true2513.i, %print_number2499.i, %print_none2498.i, %print_string2494.i
  %iter_has_next_pos2364.i = fcmp olt double %iter_next2367.i, %dict_iter_len_f642347.i
  br i1 %iter_has_next_pos2364.i, label %for252_yield.i, label %py_main.exit

print_true2513.i:                                 ; preds = %print_bool2493.i
  %puts2803.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.103)
  br label %print_after2500.i

print_false2514.i:                                ; preds = %print_bool2493.i
  %puts2802.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.102)
  br label %print_after2500.i

print_list_body2529.i:                            ; preds = %print_list_value2536.peel.i, %print_list_body2529.i
  %storemerge28002959.i = phi i32 [ %print_list_next2551.i, %print_list_body2529.i ], [ 1, %print_list_value2536.peel.i ]
  %print_list_comma_call2537.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %list_value_base_slot_base2539.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2540.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2539.i, i64 %86
  %list_value_base2541.i = load ptr, ptr %list_value_base_slot2540.i, align 8
  %89 = sext i32 %storemerge28002959.i to i64
  %list_value_ptr2542.i = getelementptr inbounds double, ptr %list_value_base2541.i, i64 %89
  %list_value2547.i = load double, ptr %list_value_ptr2542.i, align 8
  %print_inline_number_call2549.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value2547.i)
  %print_list_next2551.i = add nuw i32 %storemerge28002959.i, 1
  %print_list_keep_going2532.i = icmp ult i32 %print_list_next2551.i, %list_len2526.i
  br i1 %print_list_keep_going2532.i, label %print_list_body2529.i, label %print_list_after2530.i, !llvm.loop !7

print_list_after2530.i:                           ; preds = %print_list_body2529.i, %print_list_value2536.peel.i, %print_list2495.i
  %puts2801.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.101)
  br label %print_after2500.i

print_list_body2560.i:                            ; preds = %print_list_value2567.peel.i, %print_list_body2560.i
  %storemerge27962957.i = phi i32 [ %print_list_next2582.i, %print_list_body2560.i ], [ 1, %print_list_value2567.peel.i ]
  %print_list_comma_call2568.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %list_value_base_slot_base2570.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2571.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2570.i, i64 %87
  %list_value_base2572.i = load ptr, ptr %list_value_base_slot2571.i, align 8
  %90 = sext i32 %storemerge27962957.i to i64
  %list_value_ptr2573.i = getelementptr inbounds double, ptr %list_value_base2572.i, i64 %90
  %list_value2578.i = load double, ptr %list_value_ptr2573.i, align 8
  %print_inline_number_call2580.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %list_value2578.i)
  %print_list_next2582.i = add nuw i32 %storemerge27962957.i, 1
  %print_list_keep_going2563.i = icmp ult i32 %print_list_next2582.i, %list_len2557.i
  br i1 %print_list_keep_going2563.i, label %print_list_body2560.i, label %print_tuple_close2584.i, !llvm.loop !8

print_tuple_single_comma2583.i:                   ; preds = %print_list_value2567.peel.i
  %putchar2797.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2584.i

print_tuple_close2584.i:                          ; preds = %print_list_body2560.i, %print_tuple_single_comma2583.i, %print_tuple2496.i
  %puts2798.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.100)
  br label %print_after2500.i

print_dict_body2596.i:                            ; preds = %print_dict_value2603.peel.i, %print_dict_body2596.i
  %storemerge2955.i = phi i32 [ %print_dict_next2629.i, %print_dict_body2596.i ], [ 1, %print_dict_value2603.peel.i ]
  %print_dict_comma_call2604.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %dict_key_values_slot_base2605.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2606.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2605.i, i64 %88
  %dict_key_values_base2607.i = load ptr, ptr %dict_key_values_slot2606.i, align 8
  %91 = sext i32 %storemerge2955.i to i64
  %dict_key_value_ptr2608.i = getelementptr inbounds double, ptr %dict_key_values_base2607.i, i64 %91
  %print_dict_key2609.i = load double, ptr %dict_key_value_ptr2608.i, align 8
  %dict_values_slot_base2615.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2616.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2615.i, i64 %88
  %dict_values_base2617.i = load ptr, ptr %dict_values_slot2616.i, align 8
  %dict_value_ptr2618.i = getelementptr inbounds double, ptr %dict_values_base2617.i, i64 %91
  %print_dict_value2619.i = load double, ptr %dict_value_ptr2618.i, align 8
  %print_inline_number_call2625.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key2609.i)
  %print_dict_colon2626.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call2627.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value2619.i)
  %print_dict_next2629.i = add nuw i32 %storemerge2955.i, 1
  %print_dict_keep_going2599.i = icmp ult i32 %print_dict_next2629.i, %dict_len2592.i
  br i1 %print_dict_keep_going2599.i, label %print_dict_body2596.i, label %print_dict_after2597.i, !llvm.loop !9

print_dict_after2597.i:                           ; preds = %print_dict_body2596.i, %print_dict_value2603.peel.i, %print_dict2497.i
  %puts2794.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.99)
  br label %print_after2500.i

py_main.exit:                                     ; preds = %print_after2500.i, %b248.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
!7 = distinct !{!7, !1}
!8 = distinct !{!8, !1}
!9 = distinct !{!9, !1}
