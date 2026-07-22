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
@fmt_print.25 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.68 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.69 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str_data_0 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_1 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.90 = private unnamed_addr constant [2 x i8] c"]\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 16)
  %string_lengths_alloc = tail call ptr @malloc(i32 8)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 5, ptr %string_init_len_slot2, align 4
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
  store double 4.000000e+00, ptr %list_value_ptr.i, align 8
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
  store double 1.000000e+00, ptr %list_value_ptr78.i, align 8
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
  store double 3.000000e+00, ptr %list_value_ptr113.i, align 8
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
  store double 1.000000e+00, ptr %list_value_ptr148.i, align 8
  store i32 0, ptr %list_tag_ptr152.i, align 4
  %list_len_inc153.i = add i32 %list_len122.i, 1
  store i32 %list_len_inc153.i, ptr %list_length_ptr121.i, align 4
  %list_length_ptr_base155.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr156.i = getelementptr inbounds i32, ptr %list_length_ptr_base155.i, i64 %1
  %list_len157.i = load i32, ptr %list_length_ptr156.i, align 4
  %list_capacity_ptr_base159.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr160.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base159.i, i64 %1
  %list_capacity161.i = load i32, ptr %list_capacity_ptr160.i, align 4
  %list_needs_growth162.not.i = icmp ult i32 %list_len157.i, %list_capacity161.i
  br i1 %list_needs_growth162.not.i, label %list_grow_after164.i, label %list_grow163.i

list_grow163.i:                                   ; preds = %list_grow_after129.i
  %list_capacity_doubled165.i = shl i32 %list_capacity161.i, 1
  %list_required_capacity166.i = add i32 %list_len157.i, 1
  %list_new_capacity168.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled165.i, i32 %list_required_capacity166.i)
  %list_value_bytes169.i = shl i32 %list_new_capacity168.i, 3
  %list_tag_bytes170.i = shl i32 %list_new_capacity168.i, 2
  %old_list_values175.i = load ptr, ptr %list_value_base_slot146.i, align 8
  %old_list_tags176.i = load ptr, ptr %list_tag_base_slot150.i, align 8
  %new_list_values177.i = tail call ptr @realloc(ptr %old_list_values175.i, i32 %list_value_bytes169.i)
  %new_list_tags178.i = tail call ptr @realloc(ptr %old_list_tags176.i, i32 %list_tag_bytes170.i)
  store ptr %new_list_values177.i, ptr %list_value_base_slot146.i, align 8
  store ptr %new_list_tags178.i, ptr %list_tag_base_slot150.i, align 8
  store i32 %list_new_capacity168.i, ptr %list_capacity_ptr160.i, align 4
  br label %list_grow_after164.i

list_grow_after164.i:                             ; preds = %list_grow163.i, %list_grow_after129.i
  %list_value_base_slot_base180.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot181.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base180.i, i64 %1
  %list_value_base182.i = load ptr, ptr %list_value_base_slot181.i, align 8
  %6 = sext i32 %list_len157.i to i64
  %list_value_ptr183.i = getelementptr inbounds double, ptr %list_value_base182.i, i64 %6
  %list_tag_base_slot_base184.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot185.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base184.i, i64 %1
  %list_tag_base186.i = load ptr, ptr %list_tag_base_slot185.i, align 8
  %list_tag_ptr187.i = getelementptr inbounds i32, ptr %list_tag_base186.i, i64 %6
  store double 2.000000e+00, ptr %list_value_ptr183.i, align 8
  store i32 0, ptr %list_tag_ptr187.i, align 4
  %list_len_inc188.i = add i32 %list_len157.i, 1
  store i32 %list_len_inc188.i, ptr %list_length_ptr156.i, align 4
  %list_length_ptr_base200.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr201.i = getelementptr inbounds i32, ptr %list_length_ptr_base200.i, i64 %1
  %list_len202.i = load i32, ptr %list_length_ptr201.i, align 4
  %list_extend_keep_going1502.not.i = icmp eq i32 %list_len202.i, 0
  br i1 %list_extend_keep_going1502.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after164.i, %list_grow_after222.i
  %storemerge1503.i = phi i32 [ %list_extend_next.i, %list_grow_after222.i ], [ 0, %list_grow_after164.i ]
  %list_value_base_slot_base204.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot205.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base204.i, i64 %1
  %list_value_base206.i = load ptr, ptr %list_value_base_slot205.i, align 8
  %7 = sext i32 %storemerge1503.i to i64
  %list_value_ptr207.i = getelementptr inbounds double, ptr %list_value_base206.i, i64 %7
  %list_tag_base_slot_base208.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot209.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base208.i, i64 %1
  %list_tag_base210.i = load ptr, ptr %list_tag_base_slot209.i, align 8
  %list_tag_ptr211.i = getelementptr inbounds i32, ptr %list_tag_base210.i, i64 %7
  %list_value.i = load double, ptr %list_value_ptr207.i, align 8
  %list_tag.i = load i32, ptr %list_tag_ptr211.i, align 4
  %list_length_ptr_base213.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr214.i = getelementptr inbounds i32, ptr %list_length_ptr_base213.i, i64 %0
  %list_len215.i = load i32, ptr %list_length_ptr214.i, align 4
  %list_capacity_ptr_base217.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr218.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base217.i, i64 %0
  %list_capacity219.i = load i32, ptr %list_capacity_ptr218.i, align 4
  %list_needs_growth220.not.i = icmp ult i32 %list_len215.i, %list_capacity219.i
  br i1 %list_needs_growth220.not.i, label %list_grow_after222.i, label %list_grow221.i

list_extend_after.i:                              ; preds = %list_grow_after222.i, %list_grow_after164.i
  %list_length_ptr_base288.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr289.i = getelementptr inbounds i32, ptr %list_length_ptr_base288.i, i64 %0
  %list_len290.i = load i32, ptr %list_length_ptr289.i, align 4
  %list_count_keep_going1506.not.i = icmp eq i32 %list_len290.i, 0
  br i1 %list_count_keep_going1506.not.i, label %list_count_after.i, label %list_count_body.lr.ph.i

list_count_body.lr.ph.i:                          ; preds = %list_extend_after.i
  %list_value_base_slot_base293.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot294.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base293.i, i64 %0
  %list_value_base295.i = load ptr, ptr %list_value_base_slot294.i, align 8
  %list_tag_base_slot_base297.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot298.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base297.i, i64 %0
  %list_tag_base299.i = load ptr, ptr %list_tag_base_slot298.i, align 8
  br label %list_count_body.i

list_grow221.i:                                   ; preds = %list_extend_body.i
  %list_capacity_doubled223.i = shl i32 %list_capacity219.i, 1
  %list_required_capacity224.i = add i32 %list_len215.i, 1
  %list_new_capacity226.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled223.i, i32 %list_required_capacity224.i)
  %list_value_bytes227.i = shl i32 %list_new_capacity226.i, 3
  %list_tag_bytes228.i = shl i32 %list_new_capacity226.i, 2
  %list_value_base_slot230.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base204.i, i64 %0
  %list_tag_base_slot232.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base208.i, i64 %0
  %old_list_values233.i = load ptr, ptr %list_value_base_slot230.i, align 8
  %old_list_tags234.i = load ptr, ptr %list_tag_base_slot232.i, align 8
  %new_list_values235.i = tail call ptr @realloc(ptr %old_list_values233.i, i32 %list_value_bytes227.i)
  %new_list_tags236.i = tail call ptr @realloc(ptr %old_list_tags234.i, i32 %list_tag_bytes228.i)
  store ptr %new_list_values235.i, ptr %list_value_base_slot230.i, align 8
  store ptr %new_list_tags236.i, ptr %list_tag_base_slot232.i, align 8
  store i32 %list_new_capacity226.i, ptr %list_capacity_ptr218.i, align 4
  br label %list_grow_after222.i

list_grow_after222.i:                             ; preds = %list_grow221.i, %list_extend_body.i
  %list_value_base_slot_base238.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot239.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base238.i, i64 %0
  %list_value_base240.i = load ptr, ptr %list_value_base_slot239.i, align 8
  %8 = sext i32 %list_len215.i to i64
  %list_value_ptr241.i = getelementptr inbounds double, ptr %list_value_base240.i, i64 %8
  %list_tag_base_slot_base242.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot243.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base242.i, i64 %0
  %list_tag_base244.i = load ptr, ptr %list_tag_base_slot243.i, align 8
  %list_tag_ptr245.i = getelementptr inbounds i32, ptr %list_tag_base244.i, i64 %8
  store double %list_value.i, ptr %list_value_ptr241.i, align 8
  store i32 %list_tag.i, ptr %list_tag_ptr245.i, align 4
  %list_len_inc246.i = add i32 %list_len215.i, 1
  store i32 %list_len_inc246.i, ptr %list_length_ptr214.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge1503.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len202.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_count_body.i:                                ; preds = %list_count_body.i, %list_count_body.lr.ph.i
  %list_count_next30415041508.i = phi i32 [ 0, %list_count_body.lr.ph.i ], [ %list_count_next304.i, %list_count_body.i ]
  %list_count_next15051507.i = phi double [ 0.000000e+00, %list_count_body.lr.ph.i ], [ %list_count_next.i, %list_count_body.i ]
  %9 = sext i32 %list_count_next30415041508.i to i64
  %list_value_ptr296.i = getelementptr inbounds double, ptr %list_value_base295.i, i64 %9
  %list_tag_ptr300.i = getelementptr inbounds i32, ptr %list_tag_base299.i, i64 %9
  %list_value301.i = load double, ptr %list_value_ptr296.i, align 8
  %list_tag302.i = load i32, ptr %list_tag_ptr300.i, align 4
  %value_tag_eq.i = icmp eq i32 %list_tag302.i, 0
  %value_eq.i = fcmp oeq double %list_value301.i, 1.000000e+00
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %list_count_addend.i = uitofp i1 %runtime_eq.i to double
  %list_count_next.i = fadd double %list_count_next15051507.i, %list_count_addend.i
  %list_count_next304.i = add nuw i32 %list_count_next30415041508.i, 1
  %list_count_keep_going.i = icmp ult i32 %list_count_next304.i, %list_len290.i
  br i1 %list_count_keep_going.i, label %list_count_body.i, label %list_count_after.i

list_count_after.i:                               ; preds = %list_count_body.i, %list_extend_after.i
  %list_count_next1505.lcssa.i = phi double [ 0.000000e+00, %list_extend_after.i ], [ %list_count_next.i, %list_count_body.i ]
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.25, double %list_count_next1505.lcssa.i)
  %list_length_ptr_base409.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr410.i = getelementptr inbounds i32, ptr %list_length_ptr_base409.i, i64 %0
  %list_len411.i = load i32, ptr %list_length_ptr410.i, align 4
  %list_index_keep_going1512.not.i = icmp eq i32 %list_len411.i, 0
  br i1 %list_index_keep_going1512.not.i, label %list_index_after.i, label %list_index_body.lr.ph.i

list_index_body.lr.ph.i:                          ; preds = %list_count_after.i
  %list_value_base_slot_base414.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot415.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base414.i, i64 %0
  %list_value_base416.i = load ptr, ptr %list_value_base_slot415.i, align 8
  %list_tag_base_slot_base418.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot419.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base418.i, i64 %0
  %list_tag_base420.i = load ptr, ptr %list_tag_base_slot419.i, align 8
  br label %list_index_body.i

list_index_body.i:                                ; preds = %list_index_body.i, %list_index_body.lr.ph.i
  %list_index_next15101514.i = phi i32 [ 0, %list_index_body.lr.ph.i ], [ %list_index_next.i, %list_index_body.i ]
  %list_index_next_result15111513.i = phi i32 [ -1, %list_index_body.lr.ph.i ], [ %list_index_next_result.i, %list_index_body.i ]
  %list_index_not_found.i = icmp eq i32 %list_index_next_result15111513.i, -1
  %10 = sext i32 %list_index_next15101514.i to i64
  %list_value_ptr417.i = getelementptr inbounds double, ptr %list_value_base416.i, i64 %10
  %list_tag_ptr421.i = getelementptr inbounds i32, ptr %list_tag_base420.i, i64 %10
  %list_value422.i = load double, ptr %list_value_ptr417.i, align 8
  %list_tag423.i = load i32, ptr %list_tag_ptr421.i, align 4
  %value_tag_eq424.i = icmp eq i32 %list_tag423.i, 0
  %value_eq425.i = fcmp oeq double %list_value422.i, 3.000000e+00
  %runtime_eq426.i = and i1 %value_eq425.i, %value_tag_eq424.i
  %list_index_should_store.i = and i1 %list_index_not_found.i, %runtime_eq426.i
  %list_index_next_result.i = select i1 %list_index_should_store.i, i32 %list_index_next15101514.i, i32 %list_index_next_result15111513.i
  %list_index_next.i = add nuw i32 %list_index_next15101514.i, 1
  %list_index_keep_going.i = icmp ult i32 %list_index_next.i, %list_len411.i
  br i1 %list_index_keep_going.i, label %list_index_body.i, label %list_index_after.loopexit.i

list_index_after.loopexit.i:                      ; preds = %list_index_body.i
  %11 = sitofp i32 %list_index_next_result.i to double
  br label %list_index_after.i

list_index_after.i:                               ; preds = %list_index_after.loopexit.i, %list_count_after.i
  %list_index_next_result1511.lcssa.i = phi double [ -1.000000e+00, %list_count_after.i ], [ %11, %list_index_after.loopexit.i ]
  %print_number_call574.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.25, double %list_index_next_result1511.lcssa.i)
  %list_length_ptr_base608.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr609.i = getelementptr inbounds i32, ptr %list_length_ptr_base608.i, i64 %0
  %list_len610.i = load i32, ptr %list_length_ptr609.i, align 4
  %list_sort_outer_keep_going1518.not.i = icmp eq i32 %list_len610.i, 0
  br i1 %list_sort_outer_keep_going1518.not.i, label %print_list676.i, label %list_sort_inner_cond.preheader.lr.ph.i

list_sort_inner_cond.preheader.lr.ph.i:           ; preds = %list_index_after.i
  %list_value_base_slot_base612.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot613.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base612.i, i64 %0
  %list_tag_base_slot_base616.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot617.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base616.i, i64 %0
  %sort_next_in_bounds.i3.not = icmp eq i32 %list_len610.i, 1
  br label %list_sort_inner_cond.preheader.i

list_sort_inner_cond.preheader.i:                 ; preds = %list_sort_inner_after.i, %list_sort_inner_cond.preheader.lr.ph.i
  %storemerge14731519.i = phi i32 [ 0, %list_sort_inner_cond.preheader.lr.ph.i ], [ %list_sort_outer_next.i, %list_sort_inner_after.i ]
  br i1 %sort_next_in_bounds.i3.not, label %list_sort_inner_after.i, label %list_sort_compare.i

list_sort_inner_after.i:                          ; preds = %list_sort_after_compare.i, %list_sort_inner_cond.preheader.i
  %list_sort_outer_next.i = add nuw i32 %storemerge14731519.i, 1
  %list_sort_outer_keep_going.i = icmp ult i32 %list_sort_outer_next.i, %list_len610.i
  br i1 %list_sort_outer_keep_going.i, label %list_sort_inner_cond.preheader.i, label %print_list676.i

list_sort_compare.i:                              ; preds = %list_sort_inner_cond.preheader.i, %list_sort_after_compare.i
  %list_sort_j_next.i5 = phi i32 [ %list_sort_j_next.i, %list_sort_after_compare.i ], [ 1, %list_sort_inner_cond.preheader.i ]
  %storemerge15011517.i4 = phi i32 [ %list_sort_j_next.i5, %list_sort_after_compare.i ], [ 0, %list_sort_inner_cond.preheader.i ]
  %list_value_base614.i = load ptr, ptr %list_value_base_slot613.i, align 8
  %12 = sext i32 %storemerge15011517.i4 to i64
  %list_value_ptr615.i = getelementptr inbounds double, ptr %list_value_base614.i, i64 %12
  %list_value620.i = load double, ptr %list_value_ptr615.i, align 8
  %13 = sext i32 %list_sort_j_next.i5 to i64
  %list_value_ptr626.i = getelementptr inbounds double, ptr %list_value_base614.i, i64 %13
  %list_value631.i = load double, ptr %list_value_ptr626.i, align 8
  %list_sort_swap.i = fcmp ogt double %list_value620.i, %list_value631.i
  br i1 %list_sort_swap.i, label %list_sort_swap633.i, label %list_sort_after_compare.i

list_sort_after_compare.i:                        ; preds = %list_sort_swap633.i, %list_sort_compare.i
  %list_sort_j_next.i = add nuw i32 %list_sort_j_next.i5, 1
  %sort_next_in_bounds.i = icmp ult i32 %list_sort_j_next.i, %list_len610.i
  br i1 %sort_next_in_bounds.i, label %list_sort_compare.i, label %list_sort_inner_after.i

list_sort_swap633.i:                              ; preds = %list_sort_compare.i
  %list_tag_base618.i = load ptr, ptr %list_tag_base_slot617.i, align 8
  %list_tag_ptr630.i = getelementptr inbounds i32, ptr %list_tag_base618.i, i64 %13
  %list_tag632.i = load i32, ptr %list_tag_ptr630.i, align 4
  %list_tag_ptr619.i = getelementptr inbounds i32, ptr %list_tag_base618.i, i64 %12
  %list_tag621.i = load i32, ptr %list_tag_ptr619.i, align 4
  store double %list_value631.i, ptr %list_value_ptr615.i, align 8
  store i32 %list_tag632.i, ptr %list_tag_ptr619.i, align 4
  %list_value_base646.i = load ptr, ptr %list_value_base_slot613.i, align 8
  %list_value_ptr647.i = getelementptr inbounds double, ptr %list_value_base646.i, i64 %13
  %list_tag_base650.i = load ptr, ptr %list_tag_base_slot617.i, align 8
  %list_tag_ptr651.i = getelementptr inbounds i32, ptr %list_tag_base650.i, i64 %13
  store double %list_value620.i, ptr %list_value_ptr647.i, align 8
  store i32 %list_tag621.i, ptr %list_tag_ptr651.i, align 4
  br label %list_sort_after_compare.i

print_list676.i:                                  ; preds = %list_sort_inner_after.i, %list_index_after.i
  %putchar1478.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base702.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr703.i = getelementptr inbounds i32, ptr %list_length_ptr_base702.i, i64 %0
  %list_len704.i = load i32, ptr %list_length_ptr703.i, align 4
  %print_list_keep_going7101520.not.i = icmp eq i32 %list_len704.i, 0
  br i1 %print_list_keep_going7101520.not.i, label %print_list_after708.i, label %print_list_value714.peel.i

print_list_value714.peel.i:                       ; preds = %print_list676.i
  %list_value_base_slot_base717.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot718.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base717.peel.i, i64 %0
  %list_value_base719.peel.i = load ptr, ptr %list_value_base_slot718.peel.i, align 8
  %list_value725.peel.i = load double, ptr %list_value_base719.peel.i, align 8
  %print_inline_number_call727.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value725.peel.i)
  %print_list_keep_going710.peel.not.i = icmp eq i32 %list_len704.i, 1
  br i1 %print_list_keep_going710.peel.not.i, label %print_list_after708.i, label %print_list_body707.i

print_list_body707.i:                             ; preds = %print_list_value714.peel.i, %print_list_body707.i
  %storemerge14791521.i = phi i32 [ %print_list_next729.i, %print_list_body707.i ], [ 1, %print_list_value714.peel.i ]
  %print_list_comma_call715.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base717.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot718.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base717.i, i64 %0
  %list_value_base719.i = load ptr, ptr %list_value_base_slot718.i, align 8
  %14 = sext i32 %storemerge14791521.i to i64
  %list_value_ptr720.i = getelementptr inbounds double, ptr %list_value_base719.i, i64 %14
  %list_value725.i = load double, ptr %list_value_ptr720.i, align 8
  %print_inline_number_call727.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value725.i)
  %print_list_next729.i = add nuw i32 %storemerge14791521.i, 1
  %print_list_keep_going710.i = icmp ult i32 %print_list_next729.i, %list_len704.i
  br i1 %print_list_keep_going710.i, label %print_list_body707.i, label %print_list_after708.i, !llvm.loop !0

print_list_after708.i:                            ; preds = %print_list_body707.i, %print_list_value714.peel.i, %print_list676.i
  %puts1480.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.90)
  %list_length_ptr_base843.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr844.i = getelementptr inbounds i32, ptr %list_length_ptr_base843.i, i64 %0
  %list_len845.i = load i32, ptr %list_length_ptr844.i, align 4
  %list_reverse_half1483.i = lshr i32 %list_len845.i, 1
  %list_reverse_keep_going1522.not.i = icmp ult i32 %list_len845.i, 2
  br i1 %list_reverse_keep_going1522.not.i, label %print_list911.i, label %list_reverse_body.lr.ph.i

list_reverse_body.lr.ph.i:                        ; preds = %print_list_after708.i
  %list_value_base_slot_base848.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot849.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base848.i, i64 %0
  %list_tag_base_slot_base852.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot853.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base852.i, i64 %0
  br label %list_reverse_body.i

list_reverse_body.i:                              ; preds = %list_reverse_body.i, %list_reverse_body.lr.ph.i
  %storemerge14841523.i = phi i32 [ 0, %list_reverse_body.lr.ph.i ], [ %list_reverse_next.i, %list_reverse_body.i ]
  %15 = xor i32 %storemerge14841523.i, -1
  %list_reverse_opposite.i = add i32 %list_len845.i, %15
  %list_value_base850.i = load ptr, ptr %list_value_base_slot849.i, align 8
  %16 = zext nneg i32 %storemerge14841523.i to i64
  %list_value_ptr851.i = getelementptr inbounds nuw double, ptr %list_value_base850.i, i64 %16
  %list_tag_base854.i = load ptr, ptr %list_tag_base_slot853.i, align 8
  %list_tag_ptr855.i = getelementptr inbounds nuw i32, ptr %list_tag_base854.i, i64 %16
  %list_value856.i = load double, ptr %list_value_ptr851.i, align 8
  %list_tag857.i = load i32, ptr %list_tag_ptr855.i, align 4
  %17 = sext i32 %list_reverse_opposite.i to i64
  %list_value_ptr862.i = getelementptr inbounds double, ptr %list_value_base850.i, i64 %17
  %list_tag_ptr866.i = getelementptr inbounds i32, ptr %list_tag_base854.i, i64 %17
  %list_value867.i = load double, ptr %list_value_ptr862.i, align 8
  %list_tag868.i = load i32, ptr %list_tag_ptr866.i, align 4
  store double %list_value867.i, ptr %list_value_ptr851.i, align 8
  store i32 %list_tag868.i, ptr %list_tag_ptr855.i, align 4
  %list_value_base881.i = load ptr, ptr %list_value_base_slot849.i, align 8
  %list_value_ptr882.i = getelementptr inbounds double, ptr %list_value_base881.i, i64 %17
  %list_tag_base885.i = load ptr, ptr %list_tag_base_slot853.i, align 8
  %list_tag_ptr886.i = getelementptr inbounds i32, ptr %list_tag_base885.i, i64 %17
  store double %list_value856.i, ptr %list_value_ptr882.i, align 8
  store i32 %list_tag857.i, ptr %list_tag_ptr886.i, align 4
  %list_reverse_next.i = add nuw nsw i32 %storemerge14841523.i, 1
  %list_reverse_keep_going.i = icmp samesign ult i32 %list_reverse_next.i, %list_reverse_half1483.i
  br i1 %list_reverse_keep_going.i, label %list_reverse_body.i, label %print_list911.i

print_list911.i:                                  ; preds = %list_reverse_body.i, %print_list_after708.i
  %putchar1491.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base937.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr938.i = getelementptr inbounds i32, ptr %list_length_ptr_base937.i, i64 %0
  %list_len939.i = load i32, ptr %list_length_ptr938.i, align 4
  %print_list_keep_going9451524.not.i = icmp eq i32 %list_len939.i, 0
  br i1 %print_list_keep_going9451524.not.i, label %print_list_after943.i, label %print_list_value949.peel.i

print_list_value949.peel.i:                       ; preds = %print_list911.i
  %list_value_base_slot_base952.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot953.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base952.peel.i, i64 %0
  %list_value_base954.peel.i = load ptr, ptr %list_value_base_slot953.peel.i, align 8
  %list_value960.peel.i = load double, ptr %list_value_base954.peel.i, align 8
  %print_inline_number_call962.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value960.peel.i)
  %print_list_keep_going945.peel.not.i = icmp eq i32 %list_len939.i, 1
  br i1 %print_list_keep_going945.peel.not.i, label %print_list_after943.i, label %print_list_body942.i

print_list_body942.i:                             ; preds = %print_list_value949.peel.i, %print_list_body942.i
  %storemerge14921525.i = phi i32 [ %print_list_next964.i, %print_list_body942.i ], [ 1, %print_list_value949.peel.i ]
  %print_list_comma_call950.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base952.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot953.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base952.i, i64 %0
  %list_value_base954.i = load ptr, ptr %list_value_base_slot953.i, align 8
  %18 = sext i32 %storemerge14921525.i to i64
  %list_value_ptr955.i = getelementptr inbounds double, ptr %list_value_base954.i, i64 %18
  %list_value960.i = load double, ptr %list_value_ptr955.i, align 8
  %print_inline_number_call962.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value960.i)
  %print_list_next964.i = add nuw i32 %storemerge14921525.i, 1
  %print_list_keep_going945.i = icmp ult i32 %print_list_next964.i, %list_len939.i
  br i1 %print_list_keep_going945.i, label %print_list_body942.i, label %print_list_after943.i, !llvm.loop !2

print_list_after943.i:                            ; preds = %print_list_body942.i, %print_list_value949.peel.i, %print_list911.i
  %puts1493.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.90)
  %list_id1067.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1068.i = add i32 %list_id1067.i, 1
  store i32 %next_list_id1068.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1069.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1070.not.i = icmp ult i32 %list_id1067.i, %list_table_capacity1069.i
  br i1 %list_table_needs_growth1070.not.i, label %list_table_grow_after1072.i, label %list_table_grow1071.i

list_table_grow1071.i:                            ; preds = %print_list_after943.i
  %list_table_is_empty1073.i = icmp eq i32 %list_table_capacity1069.i, 0
  %list_table_doubled1074.i = shl i32 %list_table_capacity1069.i, 1
  %list_table_new_capacity1075.i = select i1 %list_table_is_empty1073.i, i32 256, i32 %list_table_doubled1074.i
  %list_table_ptr_bytes1076.i = shl i32 %list_table_new_capacity1075.i, 3
  %list_table_i32_bytes1077.i = shl i32 %list_table_new_capacity1075.i, 2
  %list_table_old1078.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1079.i = tail call ptr @realloc(ptr %list_table_old1078.i, i32 %list_table_ptr_bytes1076.i)
  store ptr %list_table_new1079.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1080.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1081.i = tail call ptr @realloc(ptr %list_table_old1080.i, i32 %list_table_ptr_bytes1076.i)
  store ptr %list_table_new1081.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1082.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1083.i = tail call ptr @realloc(ptr %list_table_old1082.i, i32 %list_table_i32_bytes1077.i)
  store ptr %list_table_new1083.i, ptr @pyib_list_lengths, align 8
  %list_table_old1084.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1085.i = tail call ptr @realloc(ptr %list_table_old1084.i, i32 %list_table_i32_bytes1077.i)
  store ptr %list_table_new1085.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1075.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1072.i

list_table_grow_after1072.i:                      ; preds = %list_table_grow1071.i, %print_list_after943.i
  %list_length_ptr_base1086.i = load ptr, ptr @pyib_list_lengths, align 8
  %19 = sext i32 %list_id1067.i to i64
  %list_length_ptr1087.i = getelementptr inbounds i32, ptr %list_length_ptr_base1086.i, i64 %19
  store i32 0, ptr %list_length_ptr1087.i, align 4
  %list_capacity_ptr_base1088.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1089.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1088.i, i64 %19
  store i32 8, ptr %list_capacity_ptr1089.i, align 4
  %list_values_alloc1090.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1091.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1092.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1093.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1092.i, i64 %19
  %list_tag_base_slot_base1094.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1095.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1094.i, i64 %19
  store ptr %list_values_alloc1090.i, ptr %list_value_base_slot1093.i, align 8
  store ptr %list_tags_alloc1091.i, ptr %list_tag_base_slot1095.i, align 8
  %list_length_ptr_base1097.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1098.i = getelementptr inbounds i32, ptr %list_length_ptr_base1097.i, i64 %0
  %list_len1099.i = load i32, ptr %list_length_ptr1098.i, align 4
  %list_copy_keep_going1526.not.i = icmp eq i32 %list_len1099.i, 0
  br i1 %list_copy_keep_going1526.not.i, label %list_copy_after.i, label %list_copy_body.i

list_copy_body.i:                                 ; preds = %list_table_grow_after1072.i, %list_grow_after1122.i
  %storemerge14961527.i = phi i32 [ %list_copy_next.i, %list_grow_after1122.i ], [ 0, %list_table_grow_after1072.i ]
  %20 = xor i32 %storemerge14961527.i, -1
  %copy_reverse_index.i = add i32 %list_len1099.i, %20
  %list_value_base_slot_base1102.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1103.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1102.i, i64 %0
  %list_value_base1104.i = load ptr, ptr %list_value_base_slot1103.i, align 8
  %21 = sext i32 %copy_reverse_index.i to i64
  %list_value_ptr1105.i = getelementptr inbounds double, ptr %list_value_base1104.i, i64 %21
  %list_tag_base_slot_base1106.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1107.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1106.i, i64 %0
  %list_tag_base1108.i = load ptr, ptr %list_tag_base_slot1107.i, align 8
  %list_tag_ptr1109.i = getelementptr inbounds i32, ptr %list_tag_base1108.i, i64 %21
  %list_value1110.i = load double, ptr %list_value_ptr1105.i, align 8
  %list_tag1111.i = load i32, ptr %list_tag_ptr1109.i, align 4
  %list_length_ptr_base1113.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1114.i = getelementptr inbounds i32, ptr %list_length_ptr_base1113.i, i64 %19
  %list_len1115.i = load i32, ptr %list_length_ptr1114.i, align 4
  %list_capacity_ptr_base1117.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1118.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1117.i, i64 %19
  %list_capacity1119.i = load i32, ptr %list_capacity_ptr1118.i, align 4
  %list_needs_growth1120.not.i = icmp ult i32 %list_len1115.i, %list_capacity1119.i
  br i1 %list_needs_growth1120.not.i, label %list_grow_after1122.i, label %list_grow1121.i

list_copy_after.i:                                ; preds = %list_grow_after1122.i, %list_table_grow_after1072.i
  %list_id1157.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1158.i = add i32 %list_id1157.i, 1
  store i32 %next_list_id1158.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1159.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1160.not.i = icmp ult i32 %list_id1157.i, %list_table_capacity1159.i
  br i1 %list_table_needs_growth1160.not.i, label %list_table_grow_after1162.i, label %list_table_grow1161.i

list_grow1121.i:                                  ; preds = %list_copy_body.i
  %list_capacity_doubled1123.i = shl i32 %list_capacity1119.i, 1
  %list_required_capacity1124.i = add i32 %list_len1115.i, 1
  %list_new_capacity1126.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1123.i, i32 %list_required_capacity1124.i)
  %list_value_bytes1127.i = shl i32 %list_new_capacity1126.i, 3
  %list_tag_bytes1128.i = shl i32 %list_new_capacity1126.i, 2
  %list_value_base_slot1130.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1102.i, i64 %19
  %list_tag_base_slot1132.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1106.i, i64 %19
  %old_list_values1133.i = load ptr, ptr %list_value_base_slot1130.i, align 8
  %old_list_tags1134.i = load ptr, ptr %list_tag_base_slot1132.i, align 8
  %new_list_values1135.i = tail call ptr @realloc(ptr %old_list_values1133.i, i32 %list_value_bytes1127.i)
  %new_list_tags1136.i = tail call ptr @realloc(ptr %old_list_tags1134.i, i32 %list_tag_bytes1128.i)
  store ptr %new_list_values1135.i, ptr %list_value_base_slot1130.i, align 8
  store ptr %new_list_tags1136.i, ptr %list_tag_base_slot1132.i, align 8
  store i32 %list_new_capacity1126.i, ptr %list_capacity_ptr1118.i, align 4
  br label %list_grow_after1122.i

list_grow_after1122.i:                            ; preds = %list_grow1121.i, %list_copy_body.i
  %list_value_base_slot_base1138.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1139.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1138.i, i64 %19
  %list_value_base1140.i = load ptr, ptr %list_value_base_slot1139.i, align 8
  %22 = sext i32 %list_len1115.i to i64
  %list_value_ptr1141.i = getelementptr inbounds double, ptr %list_value_base1140.i, i64 %22
  %list_tag_base_slot_base1142.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1143.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1142.i, i64 %19
  %list_tag_base1144.i = load ptr, ptr %list_tag_base_slot1143.i, align 8
  %list_tag_ptr1145.i = getelementptr inbounds i32, ptr %list_tag_base1144.i, i64 %22
  store double %list_value1110.i, ptr %list_value_ptr1141.i, align 8
  store i32 %list_tag1111.i, ptr %list_tag_ptr1145.i, align 4
  %list_len_inc1146.i = add i32 %list_len1115.i, 1
  store i32 %list_len_inc1146.i, ptr %list_length_ptr1114.i, align 4
  %list_copy_next.i = add nuw i32 %storemerge14961527.i, 1
  %list_copy_keep_going.i = icmp ult i32 %list_copy_next.i, %list_len1099.i
  br i1 %list_copy_keep_going.i, label %list_copy_body.i, label %list_copy_after.i

list_table_grow1161.i:                            ; preds = %list_copy_after.i
  %list_table_is_empty1163.i = icmp eq i32 %list_table_capacity1159.i, 0
  %list_table_doubled1164.i = shl i32 %list_table_capacity1159.i, 1
  %list_table_new_capacity1165.i = select i1 %list_table_is_empty1163.i, i32 256, i32 %list_table_doubled1164.i
  %list_table_ptr_bytes1166.i = shl i32 %list_table_new_capacity1165.i, 3
  %list_table_i32_bytes1167.i = shl i32 %list_table_new_capacity1165.i, 2
  %list_table_old1168.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1169.i = tail call ptr @realloc(ptr %list_table_old1168.i, i32 %list_table_ptr_bytes1166.i)
  store ptr %list_table_new1169.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1170.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1171.i = tail call ptr @realloc(ptr %list_table_old1170.i, i32 %list_table_ptr_bytes1166.i)
  store ptr %list_table_new1171.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1172.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1173.i = tail call ptr @realloc(ptr %list_table_old1172.i, i32 %list_table_i32_bytes1167.i)
  store ptr %list_table_new1173.i, ptr @pyib_list_lengths, align 8
  %list_table_old1174.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1175.i = tail call ptr @realloc(ptr %list_table_old1174.i, i32 %list_table_i32_bytes1167.i)
  store ptr %list_table_new1175.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1165.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1162.i

list_table_grow_after1162.i:                      ; preds = %list_table_grow1161.i, %list_copy_after.i
  %list_length_ptr_base1176.i = load ptr, ptr @pyib_list_lengths, align 8
  %23 = sext i32 %list_id1157.i to i64
  %list_length_ptr1177.i = getelementptr inbounds i32, ptr %list_length_ptr_base1176.i, i64 %23
  store i32 0, ptr %list_length_ptr1177.i, align 4
  %list_capacity_ptr_base1178.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1179.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1178.i, i64 %23
  store i32 8, ptr %list_capacity_ptr1179.i, align 4
  %list_values_alloc1180.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1181.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1182.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1183.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1182.i, i64 %23
  %list_tag_base_slot_base1184.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1185.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1184.i, i64 %23
  store ptr %list_values_alloc1180.i, ptr %list_value_base_slot1183.i, align 8
  store ptr %list_tags_alloc1181.i, ptr %list_tag_base_slot1185.i, align 8
  %list_length_ptr_base1188.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1189.i = getelementptr inbounds i32, ptr %list_length_ptr_base1188.i, i64 %19
  %list_len1190.i = load i32, ptr %list_length_ptr1189.i, align 4
  %list_copy_keep_going11961528.not.i = icmp eq i32 %list_len1190.i, 0
  br i1 %list_copy_keep_going11961528.not.i, label %list_copy_after1194.i, label %list_copy_body1193.i

list_copy_body1193.i:                             ; preds = %list_table_grow_after1162.i, %list_grow_after1219.i
  %storemerge14971529.i = phi i32 [ %list_copy_next1245.i, %list_grow_after1219.i ], [ 0, %list_table_grow_after1162.i ]
  %list_value_base_slot_base1199.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1200.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1199.i, i64 %19
  %list_value_base1201.i = load ptr, ptr %list_value_base_slot1200.i, align 8
  %24 = sext i32 %storemerge14971529.i to i64
  %list_value_ptr1202.i = getelementptr inbounds double, ptr %list_value_base1201.i, i64 %24
  %list_tag_base_slot_base1203.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1204.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1203.i, i64 %19
  %list_tag_base1205.i = load ptr, ptr %list_tag_base_slot1204.i, align 8
  %list_tag_ptr1206.i = getelementptr inbounds i32, ptr %list_tag_base1205.i, i64 %24
  %list_value1207.i = load double, ptr %list_value_ptr1202.i, align 8
  %list_tag1208.i = load i32, ptr %list_tag_ptr1206.i, align 4
  %list_length_ptr_base1210.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1211.i = getelementptr inbounds i32, ptr %list_length_ptr_base1210.i, i64 %23
  %list_len1212.i = load i32, ptr %list_length_ptr1211.i, align 4
  %list_capacity_ptr_base1214.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1215.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1214.i, i64 %23
  %list_capacity1216.i = load i32, ptr %list_capacity_ptr1215.i, align 4
  %list_needs_growth1217.not.i = icmp ult i32 %list_len1212.i, %list_capacity1216.i
  br i1 %list_needs_growth1217.not.i, label %list_grow_after1219.i, label %list_grow1218.i

list_copy_after1194.i:                            ; preds = %list_grow_after1219.i, %list_table_grow_after1162.i
  %putchar1498.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base1284.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1285.i = getelementptr inbounds i32, ptr %list_length_ptr_base1284.i, i64 %23
  %list_len1286.i = load i32, ptr %list_length_ptr1285.i, align 4
  %print_list_keep_going12921530.not.i = icmp eq i32 %list_len1286.i, 0
  br i1 %print_list_keep_going12921530.not.i, label %py_main.exit, label %print_list_value1296.peel.i

print_list_value1296.peel.i:                      ; preds = %list_copy_after1194.i
  %list_value_base_slot_base1299.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1300.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1299.peel.i, i64 %23
  %list_value_base1301.peel.i = load ptr, ptr %list_value_base_slot1300.peel.i, align 8
  %list_value1307.peel.i = load double, ptr %list_value_base1301.peel.i, align 8
  %print_inline_number_call1309.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value1307.peel.i)
  %print_list_keep_going1292.peel.not.i = icmp eq i32 %list_len1286.i, 1
  br i1 %print_list_keep_going1292.peel.not.i, label %py_main.exit, label %print_list_body1289.i

list_grow1218.i:                                  ; preds = %list_copy_body1193.i
  %list_capacity_doubled1220.i = shl i32 %list_capacity1216.i, 1
  %list_required_capacity1221.i = add i32 %list_len1212.i, 1
  %list_new_capacity1223.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1220.i, i32 %list_required_capacity1221.i)
  %list_value_bytes1224.i = shl i32 %list_new_capacity1223.i, 3
  %list_tag_bytes1225.i = shl i32 %list_new_capacity1223.i, 2
  %list_value_base_slot1227.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1199.i, i64 %23
  %list_tag_base_slot1229.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1203.i, i64 %23
  %old_list_values1230.i = load ptr, ptr %list_value_base_slot1227.i, align 8
  %old_list_tags1231.i = load ptr, ptr %list_tag_base_slot1229.i, align 8
  %new_list_values1232.i = tail call ptr @realloc(ptr %old_list_values1230.i, i32 %list_value_bytes1224.i)
  %new_list_tags1233.i = tail call ptr @realloc(ptr %old_list_tags1231.i, i32 %list_tag_bytes1225.i)
  store ptr %new_list_values1232.i, ptr %list_value_base_slot1227.i, align 8
  store ptr %new_list_tags1233.i, ptr %list_tag_base_slot1229.i, align 8
  store i32 %list_new_capacity1223.i, ptr %list_capacity_ptr1215.i, align 4
  br label %list_grow_after1219.i

list_grow_after1219.i:                            ; preds = %list_grow1218.i, %list_copy_body1193.i
  %list_value_base_slot_base1235.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1236.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1235.i, i64 %23
  %list_value_base1237.i = load ptr, ptr %list_value_base_slot1236.i, align 8
  %25 = sext i32 %list_len1212.i to i64
  %list_value_ptr1238.i = getelementptr inbounds double, ptr %list_value_base1237.i, i64 %25
  %list_tag_base_slot_base1239.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1240.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1239.i, i64 %23
  %list_tag_base1241.i = load ptr, ptr %list_tag_base_slot1240.i, align 8
  %list_tag_ptr1242.i = getelementptr inbounds i32, ptr %list_tag_base1241.i, i64 %25
  store double %list_value1207.i, ptr %list_value_ptr1238.i, align 8
  store i32 %list_tag1208.i, ptr %list_tag_ptr1242.i, align 4
  %list_len_inc1243.i = add i32 %list_len1212.i, 1
  store i32 %list_len_inc1243.i, ptr %list_length_ptr1211.i, align 4
  %list_copy_next1245.i = add nuw i32 %storemerge14971529.i, 1
  %list_copy_keep_going1196.i = icmp ult i32 %list_copy_next1245.i, %list_len1190.i
  br i1 %list_copy_keep_going1196.i, label %list_copy_body1193.i, label %list_copy_after1194.i

print_list_body1289.i:                            ; preds = %print_list_value1296.peel.i, %print_list_body1289.i
  %storemerge14991531.i = phi i32 [ %print_list_next1311.i, %print_list_body1289.i ], [ 1, %print_list_value1296.peel.i ]
  %print_list_comma_call1297.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base1299.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1300.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1299.i, i64 %23
  %list_value_base1301.i = load ptr, ptr %list_value_base_slot1300.i, align 8
  %26 = sext i32 %storemerge14991531.i to i64
  %list_value_ptr1302.i = getelementptr inbounds double, ptr %list_value_base1301.i, i64 %26
  %list_value1307.i = load double, ptr %list_value_ptr1302.i, align 8
  %print_inline_number_call1309.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value1307.i)
  %print_list_next1311.i = add nuw i32 %storemerge14991531.i, 1
  %print_list_keep_going1292.i = icmp ult i32 %print_list_next1311.i, %list_len1286.i
  br i1 %print_list_keep_going1292.i, label %print_list_body1289.i, label %py_main.exit, !llvm.loop !3

py_main.exit:                                     ; preds = %print_list_body1289.i, %list_copy_after1194.i, %print_list_value1296.peel.i
  %puts1500.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.90)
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
