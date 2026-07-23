; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@pyib_next_string_id = internal unnamed_addr global i32 0
@pyib_string_table_capacity = internal unnamed_addr global i32 0
@num_str_fmt = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.166 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [6 x i8] c"hello\00", align 1
@str_data_1 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_2 = private unnamed_addr constant [6 x i8] c"False\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

declare i32 @snprintf(ptr, i32, ptr, ...) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 24)
  %string_lengths_alloc = tail call ptr @malloc(i32 12)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store i32 3, ptr @pyib_string_table_capacity, align 4
  store i32 3, ptr @pyib_next_string_id, align 4
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 5, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 4, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 2
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 2
  store i32 5, ptr %string_init_len_slot4, align 4
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

list_table_grow.i:                                ; preds = %entry
  %list_table_is_empty.i = icmp eq i32 %list_table_capacity.i, 0
  %list_table_doubled.i = shl i32 %list_table_capacity.i, 1
  %list_table_new_capacity.i = select i1 %list_table_is_empty.i, i32 256, i32 %list_table_doubled.i
  %list_table_ptr_bytes.i = shl i32 %list_table_new_capacity.i, 3
  %list_table_i32_bytes.i = shl i32 %list_table_new_capacity.i, 2
  %list_table_old.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new.i = tail call ptr @realloc(ptr %list_table_old.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2.i = tail call ptr @realloc(ptr %list_table_old1.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new2.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4.i = tail call ptr @realloc(ptr %list_table_old3.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new4.i, ptr @pyib_list_lengths, align 8
  %list_table_old5.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6.i = tail call ptr @realloc(ptr %list_table_old5.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new6.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after.i

list_table_grow_after.i:                          ; preds = %list_table_grow.i, %entry
  %list_length_ptr_base.i = load ptr, ptr @pyib_list_lengths, align 8
  %0 = sext i32 %list_id.i to i64
  %list_length_ptr.i = getelementptr inbounds i32, ptr %list_length_ptr_base.i, i64 %0
  store i32 0, ptr %list_length_ptr.i, align 4
  %list_capacity_ptr_base.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base.i, i64 %0
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base.i, i64 %0
  %list_tag_base_slot_base.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base.i, i64 %0
  store ptr %list_values_alloc.i, ptr %list_value_base_slot.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_base_slot.i, align 8
  %list_id8.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9.i = add i32 %list_id8.i, 1
  store i32 %next_list_id9.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity10.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth11.not.i = icmp ult i32 %list_id8.i, %list_table_capacity10.i
  br i1 %list_table_needs_growth11.not.i, label %list_table_grow_after13.i, label %list_table_grow12.i

list_table_grow12.i:                              ; preds = %list_table_grow_after.i
  %list_table_is_empty14.i = icmp eq i32 %list_table_capacity10.i, 0
  %list_table_doubled15.i = shl i32 %list_table_capacity10.i, 1
  %list_table_new_capacity16.i = select i1 %list_table_is_empty14.i, i32 256, i32 %list_table_doubled15.i
  %list_table_ptr_bytes17.i = shl i32 %list_table_new_capacity16.i, 3
  %list_table_i32_bytes18.i = shl i32 %list_table_new_capacity16.i, 2
  %list_table_new20.i = tail call ptr @realloc(ptr %list_value_base_slot_base.i, i32 %list_table_ptr_bytes17.i)
  store ptr %list_table_new20.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old21.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new22.i = tail call ptr @realloc(ptr %list_table_old21.i, i32 %list_table_ptr_bytes17.i)
  store ptr %list_table_new22.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old23.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new24.i = tail call ptr @realloc(ptr %list_table_old23.i, i32 %list_table_i32_bytes18.i)
  store ptr %list_table_new24.i, ptr @pyib_list_lengths, align 8
  %list_table_old25.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new26.i = tail call ptr @realloc(ptr %list_table_old25.i, i32 %list_table_i32_bytes18.i)
  store ptr %list_table_new26.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity16.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after13.i

list_table_grow_after13.i:                        ; preds = %list_table_grow12.i, %list_table_grow_after.i
  %list_length_ptr_base27.i = load ptr, ptr @pyib_list_lengths, align 8
  %1 = sext i32 %list_id8.i to i64
  %list_length_ptr28.i = getelementptr inbounds i32, ptr %list_length_ptr_base27.i, i64 %1
  store i32 0, ptr %list_length_ptr28.i, align 4
  %list_capacity_ptr_base29.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr30.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base29.i, i64 %1
  store i32 8, ptr %list_capacity_ptr30.i, align 4
  %list_values_alloc31.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc32.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base33.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot34.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base33.i, i64 %1
  %list_tag_base_slot_base35.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot36.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base35.i, i64 %1
  store ptr %list_values_alloc31.i, ptr %list_value_base_slot34.i, align 8
  store ptr %list_tags_alloc32.i, ptr %list_tag_base_slot36.i, align 8
  %list_length_ptr_base37.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr38.i = getelementptr inbounds i32, ptr %list_length_ptr_base37.i, i64 %1
  %list_len.i = load i32, ptr %list_length_ptr38.i, align 4
  %list_capacity_ptr_base39.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr40.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base39.i, i64 %1
  %list_capacity.i = load i32, ptr %list_capacity_ptr40.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %list_table_grow_after13.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %old_list_values.i = load ptr, ptr %list_value_base_slot34.i, align 8
  %new_list_values.i = tail call ptr @realloc(ptr %old_list_values.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc32.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot34.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot36.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr40.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %list_table_grow_after13.i
  %list_value_base_slot_base45.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot46.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base45.i, i64 %1
  %list_value_base.i = load ptr, ptr %list_value_base_slot46.i, align 8
  %2 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %2
  %list_tag_base_slot_base47.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot48.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base47.i, i64 %1
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot48.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %2
  store double 3.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr38.i, align 4
  %list_length_ptr_base50.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr51.i = getelementptr inbounds i32, ptr %list_length_ptr_base50.i, i64 %1
  %list_len52.i = load i32, ptr %list_length_ptr51.i, align 4
  %list_capacity_ptr_base54.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr55.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base54.i, i64 %1
  %list_capacity56.i = load i32, ptr %list_capacity_ptr55.i, align 4
  %list_needs_growth57.not.i = icmp ult i32 %list_len52.i, %list_capacity56.i
  br i1 %list_needs_growth57.not.i, label %list_grow_after59.i, label %list_grow58.i

list_grow58.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled60.i = shl i32 %list_capacity56.i, 1
  %list_required_capacity61.i = add i32 %list_len52.i, 1
  %list_new_capacity63.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled60.i, i32 %list_required_capacity61.i)
  %list_value_bytes64.i = shl i32 %list_new_capacity63.i, 3
  %list_tag_bytes65.i = shl i32 %list_new_capacity63.i, 2
  %old_list_values70.i = load ptr, ptr %list_value_base_slot46.i, align 8
  %old_list_tags71.i = load ptr, ptr %list_tag_base_slot48.i, align 8
  %new_list_values72.i = tail call ptr @realloc(ptr %old_list_values70.i, i32 %list_value_bytes64.i)
  %new_list_tags73.i = tail call ptr @realloc(ptr %old_list_tags71.i, i32 %list_tag_bytes65.i)
  store ptr %new_list_values72.i, ptr %list_value_base_slot46.i, align 8
  store ptr %new_list_tags73.i, ptr %list_tag_base_slot48.i, align 8
  store i32 %list_new_capacity63.i, ptr %list_capacity_ptr55.i, align 4
  br label %list_grow_after59.i

list_grow_after59.i:                              ; preds = %list_grow58.i, %list_grow_after.i
  %list_value_base_slot_base75.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot76.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base75.i, i64 %1
  %list_value_base77.i = load ptr, ptr %list_value_base_slot76.i, align 8
  %3 = sext i32 %list_len52.i to i64
  %list_value_ptr78.i = getelementptr inbounds double, ptr %list_value_base77.i, i64 %3
  %list_tag_base_slot_base79.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot80.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base79.i, i64 %1
  %list_tag_base81.i = load ptr, ptr %list_tag_base_slot80.i, align 8
  %list_tag_ptr82.i = getelementptr inbounds i32, ptr %list_tag_base81.i, i64 %3
  store double -7.000000e+00, ptr %list_value_ptr78.i, align 8
  store i32 0, ptr %list_tag_ptr82.i, align 4
  %list_len_inc83.i = add i32 %list_len52.i, 1
  store i32 %list_len_inc83.i, ptr %list_length_ptr51.i, align 4
  %list_length_ptr_base85.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr86.i = getelementptr inbounds i32, ptr %list_length_ptr_base85.i, i64 %1
  %list_len87.i = load i32, ptr %list_length_ptr86.i, align 4
  %list_capacity_ptr_base89.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr90.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base89.i, i64 %1
  %list_capacity91.i = load i32, ptr %list_capacity_ptr90.i, align 4
  %list_needs_growth92.not.i = icmp ult i32 %list_len87.i, %list_capacity91.i
  br i1 %list_needs_growth92.not.i, label %list_grow_after94.i, label %list_grow93.i

list_grow93.i:                                    ; preds = %list_grow_after59.i
  %list_capacity_doubled95.i = shl i32 %list_capacity91.i, 1
  %list_required_capacity96.i = add i32 %list_len87.i, 1
  %list_new_capacity98.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled95.i, i32 %list_required_capacity96.i)
  %list_value_bytes99.i = shl i32 %list_new_capacity98.i, 3
  %list_tag_bytes100.i = shl i32 %list_new_capacity98.i, 2
  %old_list_values105.i = load ptr, ptr %list_value_base_slot76.i, align 8
  %old_list_tags106.i = load ptr, ptr %list_tag_base_slot80.i, align 8
  %new_list_values107.i = tail call ptr @realloc(ptr %old_list_values105.i, i32 %list_value_bytes99.i)
  %new_list_tags108.i = tail call ptr @realloc(ptr %old_list_tags106.i, i32 %list_tag_bytes100.i)
  store ptr %new_list_values107.i, ptr %list_value_base_slot76.i, align 8
  store ptr %new_list_tags108.i, ptr %list_tag_base_slot80.i, align 8
  store i32 %list_new_capacity98.i, ptr %list_capacity_ptr90.i, align 4
  br label %list_grow_after94.i

list_grow_after94.i:                              ; preds = %list_grow93.i, %list_grow_after59.i
  %list_value_base_slot_base110.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot111.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base110.i, i64 %1
  %list_value_base112.i = load ptr, ptr %list_value_base_slot111.i, align 8
  %4 = sext i32 %list_len87.i to i64
  %list_value_ptr113.i = getelementptr inbounds double, ptr %list_value_base112.i, i64 %4
  %list_tag_base_slot_base114.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot115.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base114.i, i64 %1
  %list_tag_base116.i = load ptr, ptr %list_tag_base_slot115.i, align 8
  %list_tag_ptr117.i = getelementptr inbounds i32, ptr %list_tag_base116.i, i64 %4
  store double 2.000000e+00, ptr %list_value_ptr113.i, align 8
  store i32 0, ptr %list_tag_ptr117.i, align 4
  %list_len_inc118.i = add i32 %list_len87.i, 1
  store i32 %list_len_inc118.i, ptr %list_length_ptr86.i, align 4
  %list_length_ptr_base120.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr121.i = getelementptr inbounds i32, ptr %list_length_ptr_base120.i, i64 %1
  %list_len122.i = load i32, ptr %list_length_ptr121.i, align 4
  %list_capacity_ptr_base124.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr125.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base124.i, i64 %1
  %list_capacity126.i = load i32, ptr %list_capacity_ptr125.i, align 4
  %list_needs_growth127.not.i = icmp ult i32 %list_len122.i, %list_capacity126.i
  br i1 %list_needs_growth127.not.i, label %list_grow_after129.i, label %list_grow128.i

list_grow128.i:                                   ; preds = %list_grow_after94.i
  %list_capacity_doubled130.i = shl i32 %list_capacity126.i, 1
  %list_required_capacity131.i = add i32 %list_len122.i, 1
  %list_new_capacity133.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled130.i, i32 %list_required_capacity131.i)
  %list_value_bytes134.i = shl i32 %list_new_capacity133.i, 3
  %list_tag_bytes135.i = shl i32 %list_new_capacity133.i, 2
  %old_list_values140.i = load ptr, ptr %list_value_base_slot111.i, align 8
  %old_list_tags141.i = load ptr, ptr %list_tag_base_slot115.i, align 8
  %new_list_values142.i = tail call ptr @realloc(ptr %old_list_values140.i, i32 %list_value_bytes134.i)
  %new_list_tags143.i = tail call ptr @realloc(ptr %old_list_tags141.i, i32 %list_tag_bytes135.i)
  store ptr %new_list_values142.i, ptr %list_value_base_slot111.i, align 8
  store ptr %new_list_tags143.i, ptr %list_tag_base_slot115.i, align 8
  store i32 %list_new_capacity133.i, ptr %list_capacity_ptr125.i, align 4
  br label %list_grow_after129.i

list_grow_after129.i:                             ; preds = %list_grow128.i, %list_grow_after94.i
  %list_value_base_slot_base145.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot146.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base145.i, i64 %1
  %list_value_base147.i = load ptr, ptr %list_value_base_slot146.i, align 8
  %5 = sext i32 %list_len122.i to i64
  %list_value_ptr148.i = getelementptr inbounds double, ptr %list_value_base147.i, i64 %5
  %list_tag_base_slot_base149.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot150.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base149.i, i64 %1
  %list_tag_base151.i = load ptr, ptr %list_tag_base_slot150.i, align 8
  %list_tag_ptr152.i = getelementptr inbounds i32, ptr %list_tag_base151.i, i64 %5
  store double 9.000000e+00, ptr %list_value_ptr148.i, align 8
  store i32 0, ptr %list_tag_ptr152.i, align 4
  %list_len_inc153.i = add i32 %list_len122.i, 1
  store i32 %list_len_inc153.i, ptr %list_length_ptr121.i, align 4
  %list_length_ptr_base165.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr166.i = getelementptr inbounds i32, ptr %list_length_ptr_base165.i, i64 %1
  %list_len167.i = load i32, ptr %list_length_ptr166.i, align 4
  %list_extend_keep_going1838.not.i = icmp eq i32 %list_len167.i, 0
  br i1 %list_extend_keep_going1838.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after129.i, %list_grow_after187.i
  %storemerge1839.i = phi i32 [ %list_extend_next.i, %list_grow_after187.i ], [ 0, %list_grow_after129.i ]
  %list_value_base_slot_base169.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot170.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base169.i, i64 %1
  %list_value_base171.i = load ptr, ptr %list_value_base_slot170.i, align 8
  %6 = sext i32 %storemerge1839.i to i64
  %list_value_ptr172.i = getelementptr inbounds double, ptr %list_value_base171.i, i64 %6
  %list_tag_base_slot_base173.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot174.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base173.i, i64 %1
  %list_tag_base175.i = load ptr, ptr %list_tag_base_slot174.i, align 8
  %list_tag_ptr176.i = getelementptr inbounds i32, ptr %list_tag_base175.i, i64 %6
  %list_value.i = load double, ptr %list_value_ptr172.i, align 8
  %list_tag.i = load i32, ptr %list_tag_ptr176.i, align 4
  %list_length_ptr_base178.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr179.i = getelementptr inbounds i32, ptr %list_length_ptr_base178.i, i64 %0
  %list_len180.i = load i32, ptr %list_length_ptr179.i, align 4
  %list_capacity_ptr_base182.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr183.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base182.i, i64 %0
  %list_capacity184.i = load i32, ptr %list_capacity_ptr183.i, align 4
  %list_needs_growth185.not.i = icmp ult i32 %list_len180.i, %list_capacity184.i
  br i1 %list_needs_growth185.not.i, label %list_grow_after187.i, label %list_grow186.i

list_extend_after.i:                              ; preds = %list_grow_after187.i, %list_grow_after129.i
  %list_length_ptr_base233.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr234.i = getelementptr inbounds i32, ptr %list_length_ptr_base233.i, i64 %0
  %list_len235.i = load i32, ptr %list_length_ptr234.i, align 4
  %len_f64.i = uitofp i32 %list_len235.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.166, double %len_f64.i)
  %list_length_ptr_base320.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr321.i = getelementptr inbounds i32, ptr %list_length_ptr_base320.i, i64 %0
  %list_len322.i = load i32, ptr %list_length_ptr321.i, align 4
  %list_sum_keep_going1842.not.i = icmp eq i32 %list_len322.i, 0
  br i1 %list_sum_keep_going1842.not.i, label %list_sum_after.i, label %list_sum_body.lr.ph.i

list_sum_body.lr.ph.i:                            ; preds = %list_extend_after.i
  %list_value_base_slot_base325.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot326.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base325.i, i64 %0
  %list_value_base327.i = load ptr, ptr %list_value_base_slot326.i, align 8
  %xtraiter = and i32 %list_len322.i, 3
  %7 = icmp ult i32 %list_len322.i, 4
  br i1 %7, label %list_sum_after.i.loopexit.unr-lcssa, label %list_sum_body.lr.ph.i.new

list_sum_body.lr.ph.i.new:                        ; preds = %list_sum_body.lr.ph.i
  %unroll_iter = and i32 %list_len322.i, -4
  br label %list_sum_body.i

list_grow186.i:                                   ; preds = %list_extend_body.i
  %list_capacity_doubled188.i = shl i32 %list_capacity184.i, 1
  %list_required_capacity189.i = add i32 %list_len180.i, 1
  %list_new_capacity191.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled188.i, i32 %list_required_capacity189.i)
  %list_value_bytes192.i = shl i32 %list_new_capacity191.i, 3
  %list_tag_bytes193.i = shl i32 %list_new_capacity191.i, 2
  %list_value_base_slot195.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base169.i, i64 %0
  %list_tag_base_slot197.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base173.i, i64 %0
  %old_list_values198.i = load ptr, ptr %list_value_base_slot195.i, align 8
  %old_list_tags199.i = load ptr, ptr %list_tag_base_slot197.i, align 8
  %new_list_values200.i = tail call ptr @realloc(ptr %old_list_values198.i, i32 %list_value_bytes192.i)
  %new_list_tags201.i = tail call ptr @realloc(ptr %old_list_tags199.i, i32 %list_tag_bytes193.i)
  store ptr %new_list_values200.i, ptr %list_value_base_slot195.i, align 8
  store ptr %new_list_tags201.i, ptr %list_tag_base_slot197.i, align 8
  store i32 %list_new_capacity191.i, ptr %list_capacity_ptr183.i, align 4
  br label %list_grow_after187.i

list_grow_after187.i:                             ; preds = %list_grow186.i, %list_extend_body.i
  %list_value_base_slot_base203.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot204.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base203.i, i64 %0
  %list_value_base205.i = load ptr, ptr %list_value_base_slot204.i, align 8
  %8 = sext i32 %list_len180.i to i64
  %list_value_ptr206.i = getelementptr inbounds double, ptr %list_value_base205.i, i64 %8
  %list_tag_base_slot_base207.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot208.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base207.i, i64 %0
  %list_tag_base209.i = load ptr, ptr %list_tag_base_slot208.i, align 8
  %list_tag_ptr210.i = getelementptr inbounds i32, ptr %list_tag_base209.i, i64 %8
  store double %list_value.i, ptr %list_value_ptr206.i, align 8
  store i32 %list_tag.i, ptr %list_tag_ptr210.i, align 4
  %list_len_inc211.i = add i32 %list_len180.i, 1
  store i32 %list_len_inc211.i, ptr %list_length_ptr179.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge1839.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len167.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i.new
  %list_sum_next33618401844.i = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %list_sum_next336.i.3, %list_sum_body.i ]
  %list_sum_next18411843.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i.new ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %niter = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %niter.next.3, %list_sum_body.i ]
  %9 = sext i32 %list_sum_next33618401844.i to i64
  %list_value_ptr328.i = getelementptr inbounds double, ptr %list_value_base327.i, i64 %9
  %list_value333.i = load double, ptr %list_value_ptr328.i, align 8
  %list_sum_next.i = fadd double %list_sum_next18411843.i, %list_value333.i
  %list_sum_next336.i = or disjoint i32 %list_sum_next33618401844.i, 1
  %10 = sext i32 %list_sum_next336.i to i64
  %list_value_ptr328.i.1 = getelementptr inbounds double, ptr %list_value_base327.i, i64 %10
  %list_value333.i.1 = load double, ptr %list_value_ptr328.i.1, align 8
  %list_sum_next.i.1 = fadd double %list_sum_next.i, %list_value333.i.1
  %list_sum_next336.i.1 = or disjoint i32 %list_sum_next33618401844.i, 2
  %11 = sext i32 %list_sum_next336.i.1 to i64
  %list_value_ptr328.i.2 = getelementptr inbounds double, ptr %list_value_base327.i, i64 %11
  %list_value333.i.2 = load double, ptr %list_value_ptr328.i.2, align 8
  %list_sum_next.i.2 = fadd double %list_sum_next.i.1, %list_value333.i.2
  %list_sum_next336.i.2 = or disjoint i32 %list_sum_next33618401844.i, 3
  %12 = sext i32 %list_sum_next336.i.2 to i64
  %list_value_ptr328.i.3 = getelementptr inbounds double, ptr %list_value_base327.i, i64 %12
  %list_value333.i.3 = load double, ptr %list_value_ptr328.i.3, align 8
  %list_sum_next.i.3 = fadd double %list_sum_next.i.2, %list_value333.i.3
  %list_sum_next336.i.3 = add nuw i32 %list_sum_next33618401844.i, 4
  %niter.next.3 = add i32 %niter, 4
  %niter.ncmp.3.not = icmp eq i32 %niter.next.3, %unroll_iter
  br i1 %niter.ncmp.3.not, label %list_sum_after.i.loopexit.unr-lcssa, label %list_sum_body.i

list_sum_after.i.loopexit.unr-lcssa:              ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next.i.lcssa.ph = phi double [ undef, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %list_sum_next33618401844.i.unr = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next336.i.3, %list_sum_body.i ]
  %list_sum_next18411843.i.unr = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %list_sum_after.i, label %list_sum_body.i.epil

list_sum_body.i.epil:                             ; preds = %list_sum_after.i.loopexit.unr-lcssa, %list_sum_body.i.epil
  %list_sum_next33618401844.i.epil = phi i32 [ %list_sum_next336.i.epil, %list_sum_body.i.epil ], [ %list_sum_next33618401844.i.unr, %list_sum_after.i.loopexit.unr-lcssa ]
  %list_sum_next18411843.i.epil = phi double [ %list_sum_next.i.epil, %list_sum_body.i.epil ], [ %list_sum_next18411843.i.unr, %list_sum_after.i.loopexit.unr-lcssa ]
  %epil.iter = phi i32 [ %epil.iter.next, %list_sum_body.i.epil ], [ 0, %list_sum_after.i.loopexit.unr-lcssa ]
  %13 = sext i32 %list_sum_next33618401844.i.epil to i64
  %list_value_ptr328.i.epil = getelementptr inbounds double, ptr %list_value_base327.i, i64 %13
  %list_value333.i.epil = load double, ptr %list_value_ptr328.i.epil, align 8
  %list_sum_next.i.epil = fadd double %list_sum_next18411843.i.epil, %list_value333.i.epil
  %list_sum_next336.i.epil = add nuw i32 %list_sum_next33618401844.i.epil, 1
  %epil.iter.next = add i32 %epil.iter, 1
  %epil.iter.cmp.not = icmp eq i32 %epil.iter.next, %xtraiter
  br i1 %epil.iter.cmp.not, label %list_sum_after.i, label %list_sum_body.i.epil, !llvm.loop !0

list_sum_after.i:                                 ; preds = %list_sum_after.i.loopexit.unr-lcssa, %list_sum_body.i.epil, %list_extend_after.i
  %list_sum_next1841.lcssa.i = phi double [ 0.000000e+00, %list_extend_after.i ], [ %list_sum_next.i.lcssa.ph, %list_sum_after.i.loopexit.unr-lcssa ], [ %list_sum_next.i.epil, %list_sum_body.i.epil ]
  %print_number_call486.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.166, double %list_sum_next1841.lcssa.i)
  %list_length_ptr_base510.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr511.i = getelementptr inbounds i32, ptr %list_length_ptr_base510.i, i64 %0
  %list_len512.i = load i32, ptr %list_length_ptr511.i, align 4
  %list_value_base_slot_base514.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot515.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base514.i, i64 %0
  %list_value_base516.i = load ptr, ptr %list_value_base_slot515.i, align 8
  %list_value522.i = load double, ptr %list_value_base516.i, align 8
  %list_min_max_keep_going1847.i = icmp ugt i32 %list_len512.i, 1
  br i1 %list_min_max_keep_going1847.i, label %list_min_max_body.i.preheader, label %list_min_max_after.i

list_min_max_body.i.preheader:                    ; preds = %list_sum_after.i
  %14 = add i32 %list_len512.i, -1
  %xtraiter6 = and i32 %14, 1
  %15 = icmp eq i32 %list_len512.i, 2
  br i1 %15, label %list_min_max_after.i.loopexit.unr-lcssa, label %list_min_max_body.i.preheader.new

list_min_max_body.i.preheader.new:                ; preds = %list_min_max_body.i.preheader
  %unroll_iter10 = and i32 %14, -2
  br label %list_min_max_body.i

list_min_max_body.i:                              ; preds = %list_min_max_body.i, %list_min_max_body.i.preheader.new
  %storemerge18361849.i = phi i32 [ 1, %list_min_max_body.i.preheader.new ], [ %list_min_max_next537.i.1, %list_min_max_body.i ]
  %list_min_max_next18461848.i = phi double [ %list_value522.i, %list_min_max_body.i.preheader.new ], [ %list_min_max_next.i.1, %list_min_max_body.i ]
  %niter11 = phi i32 [ 0, %list_min_max_body.i.preheader.new ], [ %niter11.next.1, %list_min_max_body.i ]
  %16 = sext i32 %storemerge18361849.i to i64
  %list_value_ptr529.i = getelementptr inbounds double, ptr %list_value_base516.i, i64 %16
  %list_value534.i = load double, ptr %list_value_ptr529.i, align 8
  %list_min_max_cmp.i = fcmp olt double %list_value534.i, %list_min_max_next18461848.i
  %list_min_max_next.i = select i1 %list_min_max_cmp.i, double %list_value534.i, double %list_min_max_next18461848.i
  %list_min_max_next537.i = add nuw i32 %storemerge18361849.i, 1
  %17 = sext i32 %list_min_max_next537.i to i64
  %list_value_ptr529.i.1 = getelementptr inbounds double, ptr %list_value_base516.i, i64 %17
  %list_value534.i.1 = load double, ptr %list_value_ptr529.i.1, align 8
  %list_min_max_cmp.i.1 = fcmp olt double %list_value534.i.1, %list_min_max_next.i
  %list_min_max_next.i.1 = select i1 %list_min_max_cmp.i.1, double %list_value534.i.1, double %list_min_max_next.i
  %list_min_max_next537.i.1 = add nuw i32 %storemerge18361849.i, 2
  %niter11.next.1 = add i32 %niter11, 2
  %niter11.ncmp.1.not = icmp eq i32 %niter11.next.1, %unroll_iter10
  br i1 %niter11.ncmp.1.not, label %list_min_max_after.i.loopexit.unr-lcssa, label %list_min_max_body.i

list_min_max_after.i.loopexit.unr-lcssa:          ; preds = %list_min_max_body.i, %list_min_max_body.i.preheader
  %list_min_max_next.i.lcssa.ph = phi double [ undef, %list_min_max_body.i.preheader ], [ %list_min_max_next.i.1, %list_min_max_body.i ]
  %storemerge18361849.i.unr = phi i32 [ 1, %list_min_max_body.i.preheader ], [ %list_min_max_next537.i.1, %list_min_max_body.i ]
  %list_min_max_next18461848.i.unr = phi double [ %list_value522.i, %list_min_max_body.i.preheader ], [ %list_min_max_next.i.1, %list_min_max_body.i ]
  %lcmp.mod8.not = icmp eq i32 %xtraiter6, 0
  br i1 %lcmp.mod8.not, label %list_min_max_after.i, label %list_min_max_body.i.epil

list_min_max_body.i.epil:                         ; preds = %list_min_max_after.i.loopexit.unr-lcssa
  %18 = sext i32 %storemerge18361849.i.unr to i64
  %list_value_ptr529.i.epil = getelementptr inbounds double, ptr %list_value_base516.i, i64 %18
  %list_value534.i.epil = load double, ptr %list_value_ptr529.i.epil, align 8
  %list_min_max_cmp.i.epil = fcmp olt double %list_value534.i.epil, %list_min_max_next18461848.i.unr
  %list_min_max_next.i.epil = select i1 %list_min_max_cmp.i.epil, double %list_value534.i.epil, double %list_min_max_next18461848.i.unr
  br label %list_min_max_after.i

list_min_max_after.i:                             ; preds = %list_min_max_body.i.epil, %list_min_max_after.i.loopexit.unr-lcssa, %list_sum_after.i
  %list_min_max_next1846.lcssa.i = phi double [ %list_value522.i, %list_sum_after.i ], [ %list_min_max_next.i.lcssa.ph, %list_min_max_after.i.loopexit.unr-lcssa ], [ %list_min_max_next.i.epil, %list_min_max_body.i.epil ]
  %print_number_call687.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.166, double %list_min_max_next1846.lcssa.i)
  %list_length_ptr_base711.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr712.i = getelementptr inbounds i32, ptr %list_length_ptr_base711.i, i64 %0
  %list_len713.i = load i32, ptr %list_length_ptr712.i, align 4
  %list_value_base_slot_base716.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot717.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base716.i, i64 %0
  %list_value_base718.i = load ptr, ptr %list_value_base_slot717.i, align 8
  %list_value724.i = load double, ptr %list_value_base718.i, align 8
  %list_min_max_keep_going7311852.i = icmp ugt i32 %list_len713.i, 1
  br i1 %list_min_max_keep_going7311852.i, label %list_min_max_body728.i.preheader, label %list_min_max_after729.i

list_min_max_body728.i.preheader:                 ; preds = %list_min_max_after.i
  %19 = add i32 %list_len713.i, -1
  %xtraiter12 = and i32 %19, 1
  %20 = icmp eq i32 %list_len713.i, 2
  br i1 %20, label %list_min_max_after729.i.loopexit.unr-lcssa, label %list_min_max_body728.i.preheader.new

list_min_max_body728.i.preheader.new:             ; preds = %list_min_max_body728.i.preheader
  %unroll_iter16 = and i32 %19, -2
  br label %list_min_max_body728.i

list_min_max_body728.i:                           ; preds = %list_min_max_body728.i, %list_min_max_body728.i.preheader.new
  %storemerge18371854.i = phi i32 [ 1, %list_min_max_body728.i.preheader.new ], [ %list_min_max_next748.i.1, %list_min_max_body728.i ]
  %list_min_max_next74618511853.i = phi double [ %list_value724.i, %list_min_max_body728.i.preheader.new ], [ %list_min_max_next746.i.1, %list_min_max_body728.i ]
  %niter17 = phi i32 [ 0, %list_min_max_body728.i.preheader.new ], [ %niter17.next.1, %list_min_max_body728.i ]
  %21 = sext i32 %storemerge18371854.i to i64
  %list_value_ptr737.i = getelementptr inbounds double, ptr %list_value_base718.i, i64 %21
  %list_value742.i = load double, ptr %list_value_ptr737.i, align 8
  %list_min_max_cmp745.i = fcmp ogt double %list_value742.i, %list_min_max_next74618511853.i
  %list_min_max_next746.i = select i1 %list_min_max_cmp745.i, double %list_value742.i, double %list_min_max_next74618511853.i
  %list_min_max_next748.i = add nuw i32 %storemerge18371854.i, 1
  %22 = sext i32 %list_min_max_next748.i to i64
  %list_value_ptr737.i.1 = getelementptr inbounds double, ptr %list_value_base718.i, i64 %22
  %list_value742.i.1 = load double, ptr %list_value_ptr737.i.1, align 8
  %list_min_max_cmp745.i.1 = fcmp ogt double %list_value742.i.1, %list_min_max_next746.i
  %list_min_max_next746.i.1 = select i1 %list_min_max_cmp745.i.1, double %list_value742.i.1, double %list_min_max_next746.i
  %list_min_max_next748.i.1 = add nuw i32 %storemerge18371854.i, 2
  %niter17.next.1 = add i32 %niter17, 2
  %niter17.ncmp.1.not = icmp eq i32 %niter17.next.1, %unroll_iter16
  br i1 %niter17.ncmp.1.not, label %list_min_max_after729.i.loopexit.unr-lcssa, label %list_min_max_body728.i

list_min_max_after729.i.loopexit.unr-lcssa:       ; preds = %list_min_max_body728.i, %list_min_max_body728.i.preheader
  %list_min_max_next746.i.lcssa.ph = phi double [ undef, %list_min_max_body728.i.preheader ], [ %list_min_max_next746.i.1, %list_min_max_body728.i ]
  %storemerge18371854.i.unr = phi i32 [ 1, %list_min_max_body728.i.preheader ], [ %list_min_max_next748.i.1, %list_min_max_body728.i ]
  %list_min_max_next74618511853.i.unr = phi double [ %list_value724.i, %list_min_max_body728.i.preheader ], [ %list_min_max_next746.i.1, %list_min_max_body728.i ]
  %lcmp.mod14.not = icmp eq i32 %xtraiter12, 0
  br i1 %lcmp.mod14.not, label %list_min_max_after729.i, label %list_min_max_body728.i.epil

list_min_max_body728.i.epil:                      ; preds = %list_min_max_after729.i.loopexit.unr-lcssa
  %23 = sext i32 %storemerge18371854.i.unr to i64
  %list_value_ptr737.i.epil = getelementptr inbounds double, ptr %list_value_base718.i, i64 %23
  %list_value742.i.epil = load double, ptr %list_value_ptr737.i.epil, align 8
  %list_min_max_cmp745.i.epil = fcmp ogt double %list_value742.i.epil, %list_min_max_next74618511853.i.unr
  %list_min_max_next746.i.epil = select i1 %list_min_max_cmp745.i.epil, double %list_value742.i.epil, double %list_min_max_next74618511853.i.unr
  br label %list_min_max_after729.i

list_min_max_after729.i:                          ; preds = %list_min_max_body728.i.epil, %list_min_max_after729.i.loopexit.unr-lcssa, %list_min_max_after.i
  %list_min_max_next7461851.lcssa.i = phi double [ %list_value724.i, %list_min_max_after.i ], [ %list_min_max_next746.i.lcssa.ph, %list_min_max_after729.i.loopexit.unr-lcssa ], [ %list_min_max_next746.i.epil, %list_min_max_body728.i.epil ]
  %print_number_call899.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.166, double %list_min_max_next7461851.lcssa.i)
  %print_number_call1069.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.166, double 1.200000e+01)
  %print_number_call1239.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.166, double 4.000000e+00)
  %print_number_call1409.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.166, double 6.500000e+00)
  %num_str_buf.i = tail call ptr @malloc(i32 32)
  %num_str_len.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf.i, i32 32, ptr nonnull @num_str_fmt, double 1.230000e+02)
  %new_string_id.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth.not.i = icmp ult i32 %new_string_id.i, %string_table_capacity.i
  br i1 %string_table_needs_growth.not.i, label %py_main.exit, label %string_table_grow.i

string_table_grow.i:                              ; preds = %list_min_max_after729.i
  %string_table_is_empty.i = icmp eq i32 %string_table_capacity.i, 0
  %string_table_doubled.i = shl i32 %string_table_capacity.i, 1
  %string_table_new_capacity.i = select i1 %string_table_is_empty.i, i32 256, i32 %string_table_doubled.i
  %string_table_ptr_bytes.i = shl i32 %string_table_new_capacity.i, 3
  %string_table_i32_bytes.i = shl i32 %string_table_new_capacity.i, 2
  %string_table_old.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new.i = tail call ptr @realloc(ptr %string_table_old.i, i32 %string_table_ptr_bytes.i)
  store ptr %string_table_new.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1430.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1431.i = tail call ptr @realloc(ptr %string_table_old1430.i, i32 %string_table_i32_bytes.i)
  store ptr %string_table_new1431.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity.i, ptr @pyib_string_table_capacity, align 4
  br label %py_main.exit

py_main.exit:                                     ; preds = %list_min_max_after729.i, %string_table_grow.i
  %string_ptrs_store_base.i = load ptr, ptr @pyib_string_ptrs, align 8
  %24 = sext i32 %new_string_id.i to i64
  %string_store_ptr_slot.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base.i, i64 %24
  store ptr %num_str_buf.i, ptr %string_store_ptr_slot.i, align 8
  %string_lengths_store_base.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot.i = getelementptr inbounds i32, ptr %string_lengths_store_base.i, i64 %24
  store i32 %num_str_len.i, ptr %string_store_len_slot.i, align 4
  %next_string_id.i = add i32 %new_string_id.i, 1
  store i32 %next_string_id.i, ptr @pyib_next_string_id, align 4
  %string_ptr1469.i = load ptr, ptr %string_store_ptr_slot.i, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1469.i)
  %print_number_call1751.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.166, double 5.000000e+00)
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.unroll.disable"}
