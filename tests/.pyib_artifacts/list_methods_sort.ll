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
@fmt_print.26 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.71 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.72 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str_data_0 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_1 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.96 = private unnamed_addr constant [2 x i8] c"]\00", align 1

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
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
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
  %list_extend_keep_going1520.not.i = icmp eq i32 %list_len202.i, 0
  br i1 %list_extend_keep_going1520.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after164.i, %list_grow_after222.i
  %storemerge1521.i = phi i32 [ %list_extend_next.i, %list_grow_after222.i ], [ 0, %list_grow_after164.i ]
  %list_value_base_slot_base204.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot205.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base204.i, i64 %1
  %list_value_base206.i = load ptr, ptr %list_value_base_slot205.i, align 8
  %7 = sext i32 %storemerge1521.i to i64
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
  %list_count_keep_going1524.not.i = icmp eq i32 %list_len290.i, 0
  br i1 %list_count_keep_going1524.not.i, label %list_count_after.i, label %list_count_body.lr.ph.i

list_count_body.lr.ph.i:                          ; preds = %list_extend_after.i
  %list_value_base_slot_base293.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot294.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base293.i, i64 %0
  %list_value_base295.i = load ptr, ptr %list_value_base_slot294.i, align 8
  %list_tag_base_slot_base297.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot298.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base297.i, i64 %0
  %list_tag_base299.i = load ptr, ptr %list_tag_base_slot298.i, align 8
  %xtraiter = and i32 %list_len290.i, 1
  %8 = icmp eq i32 %list_len290.i, 1
  br i1 %8, label %list_count_after.i.loopexit.unr-lcssa, label %list_count_body.lr.ph.i.new

list_count_body.lr.ph.i.new:                      ; preds = %list_count_body.lr.ph.i
  %unroll_iter = and i32 %list_len290.i, -2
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
  %9 = sext i32 %list_len215.i to i64
  %list_value_ptr241.i = getelementptr inbounds double, ptr %list_value_base240.i, i64 %9
  %list_tag_base_slot_base242.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot243.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base242.i, i64 %0
  %list_tag_base244.i = load ptr, ptr %list_tag_base_slot243.i, align 8
  %list_tag_ptr245.i = getelementptr inbounds i32, ptr %list_tag_base244.i, i64 %9
  store double %list_value.i, ptr %list_value_ptr241.i, align 8
  store i32 %list_tag.i, ptr %list_tag_ptr245.i, align 4
  %list_len_inc246.i = add i32 %list_len215.i, 1
  store i32 %list_len_inc246.i, ptr %list_length_ptr214.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge1521.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len202.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_count_body.i:                                ; preds = %list_count_body.i, %list_count_body.lr.ph.i.new
  %list_count_next30415221526.i = phi i32 [ 0, %list_count_body.lr.ph.i.new ], [ %list_count_next304.i.1, %list_count_body.i ]
  %list_count_next15231525.i = phi double [ 0.000000e+00, %list_count_body.lr.ph.i.new ], [ %list_count_next.i.1, %list_count_body.i ]
  %niter = phi i32 [ 0, %list_count_body.lr.ph.i.new ], [ %niter.next.1, %list_count_body.i ]
  %10 = sext i32 %list_count_next30415221526.i to i64
  %list_value_ptr296.i = getelementptr inbounds double, ptr %list_value_base295.i, i64 %10
  %list_tag_ptr300.i = getelementptr inbounds i32, ptr %list_tag_base299.i, i64 %10
  %list_value301.i = load double, ptr %list_value_ptr296.i, align 8
  %list_tag302.i = load i32, ptr %list_tag_ptr300.i, align 4
  %value_tag_eq.i = icmp eq i32 %list_tag302.i, 0
  %value_eq.i = fcmp oeq double %list_value301.i, 1.000000e+00
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %list_count_addend.i = uitofp i1 %runtime_eq.i to double
  %list_count_next.i = fadd double %list_count_next15231525.i, %list_count_addend.i
  %list_count_next304.i = or disjoint i32 %list_count_next30415221526.i, 1
  %11 = sext i32 %list_count_next304.i to i64
  %list_value_ptr296.i.1 = getelementptr inbounds double, ptr %list_value_base295.i, i64 %11
  %list_tag_ptr300.i.1 = getelementptr inbounds i32, ptr %list_tag_base299.i, i64 %11
  %list_value301.i.1 = load double, ptr %list_value_ptr296.i.1, align 8
  %list_tag302.i.1 = load i32, ptr %list_tag_ptr300.i.1, align 4
  %value_tag_eq.i.1 = icmp eq i32 %list_tag302.i.1, 0
  %value_eq.i.1 = fcmp oeq double %list_value301.i.1, 1.000000e+00
  %runtime_eq.i.1 = and i1 %value_eq.i.1, %value_tag_eq.i.1
  %list_count_addend.i.1 = uitofp i1 %runtime_eq.i.1 to double
  %list_count_next.i.1 = fadd double %list_count_next.i, %list_count_addend.i.1
  %list_count_next304.i.1 = add nuw i32 %list_count_next30415221526.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %list_count_after.i.loopexit.unr-lcssa, label %list_count_body.i

list_count_after.i.loopexit.unr-lcssa:            ; preds = %list_count_body.i, %list_count_body.lr.ph.i
  %list_count_next.i.lcssa.ph = phi double [ undef, %list_count_body.lr.ph.i ], [ %list_count_next.i.1, %list_count_body.i ]
  %list_count_next30415221526.i.unr = phi i32 [ 0, %list_count_body.lr.ph.i ], [ %list_count_next304.i.1, %list_count_body.i ]
  %list_count_next15231525.i.unr = phi double [ 0.000000e+00, %list_count_body.lr.ph.i ], [ %list_count_next.i.1, %list_count_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %list_count_after.i, label %list_count_body.i.epil

list_count_body.i.epil:                           ; preds = %list_count_after.i.loopexit.unr-lcssa
  %12 = sext i32 %list_count_next30415221526.i.unr to i64
  %list_value_ptr296.i.epil = getelementptr inbounds double, ptr %list_value_base295.i, i64 %12
  %list_tag_ptr300.i.epil = getelementptr inbounds i32, ptr %list_tag_base299.i, i64 %12
  %list_value301.i.epil = load double, ptr %list_value_ptr296.i.epil, align 8
  %list_tag302.i.epil = load i32, ptr %list_tag_ptr300.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %list_tag302.i.epil, 0
  %value_eq.i.epil = fcmp oeq double %list_value301.i.epil, 1.000000e+00
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %list_count_addend.i.epil = uitofp i1 %runtime_eq.i.epil to double
  %list_count_next.i.epil = fadd double %list_count_next15231525.i.unr, %list_count_addend.i.epil
  br label %list_count_after.i

list_count_after.i:                               ; preds = %list_count_body.i.epil, %list_count_after.i.loopexit.unr-lcssa, %list_extend_after.i
  %list_count_next1523.lcssa.i = phi double [ 0.000000e+00, %list_extend_after.i ], [ %list_count_next.i.lcssa.ph, %list_count_after.i.loopexit.unr-lcssa ], [ %list_count_next.i.epil, %list_count_body.i.epil ]
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double %list_count_next1523.lcssa.i)
  %list_length_ptr_base409.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr410.i = getelementptr inbounds i32, ptr %list_length_ptr_base409.i, i64 %0
  %list_len411.i = load i32, ptr %list_length_ptr410.i, align 4
  %list_index_keep_going1530.not.i = icmp eq i32 %list_len411.i, 0
  br i1 %list_index_keep_going1530.not.i, label %list_index_after.i, label %list_index_body.lr.ph.i

list_index_body.lr.ph.i:                          ; preds = %list_count_after.i
  %list_value_base_slot_base414.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot415.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base414.i, i64 %0
  %list_value_base416.i = load ptr, ptr %list_value_base_slot415.i, align 8
  %list_tag_base_slot_base418.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot419.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base418.i, i64 %0
  %list_tag_base420.i = load ptr, ptr %list_tag_base_slot419.i, align 8
  %xtraiter7 = and i32 %list_len411.i, 1
  %13 = icmp eq i32 %list_len411.i, 1
  br i1 %13, label %list_index_after.i.loopexit.unr-lcssa, label %list_index_body.lr.ph.i.new

list_index_body.lr.ph.i.new:                      ; preds = %list_index_body.lr.ph.i
  %unroll_iter10 = and i32 %list_len411.i, -2
  br label %list_index_body.i

list_index_body.i:                                ; preds = %list_index_body.i, %list_index_body.lr.ph.i.new
  %list_index_next15281532.i = phi i32 [ 0, %list_index_body.lr.ph.i.new ], [ %list_index_next.i.1, %list_index_body.i ]
  %list_index_next_result15291531.i = phi i32 [ -1, %list_index_body.lr.ph.i.new ], [ %list_index_next_result.i.1, %list_index_body.i ]
  %niter11 = phi i32 [ 0, %list_index_body.lr.ph.i.new ], [ %niter11.next.1, %list_index_body.i ]
  %list_index_not_found.i = icmp eq i32 %list_index_next_result15291531.i, -1
  %14 = sext i32 %list_index_next15281532.i to i64
  %list_value_ptr417.i = getelementptr inbounds double, ptr %list_value_base416.i, i64 %14
  %list_tag_ptr421.i = getelementptr inbounds i32, ptr %list_tag_base420.i, i64 %14
  %list_value422.i = load double, ptr %list_value_ptr417.i, align 8
  %list_tag423.i = load i32, ptr %list_tag_ptr421.i, align 4
  %value_tag_eq424.i = icmp eq i32 %list_tag423.i, 0
  %value_eq425.i = fcmp oeq double %list_value422.i, 3.000000e+00
  %runtime_eq426.i = and i1 %value_eq425.i, %value_tag_eq424.i
  %list_index_should_store.i = and i1 %list_index_not_found.i, %runtime_eq426.i
  %list_index_next_result.i = select i1 %list_index_should_store.i, i32 %list_index_next15281532.i, i32 %list_index_next_result15291531.i
  %list_index_next.i = or disjoint i32 %list_index_next15281532.i, 1
  %list_index_not_found.i.1 = icmp eq i32 %list_index_next_result.i, -1
  %15 = sext i32 %list_index_next.i to i64
  %list_value_ptr417.i.1 = getelementptr inbounds double, ptr %list_value_base416.i, i64 %15
  %list_tag_ptr421.i.1 = getelementptr inbounds i32, ptr %list_tag_base420.i, i64 %15
  %list_value422.i.1 = load double, ptr %list_value_ptr417.i.1, align 8
  %list_tag423.i.1 = load i32, ptr %list_tag_ptr421.i.1, align 4
  %value_tag_eq424.i.1 = icmp eq i32 %list_tag423.i.1, 0
  %value_eq425.i.1 = fcmp oeq double %list_value422.i.1, 3.000000e+00
  %runtime_eq426.i.1 = and i1 %value_eq425.i.1, %value_tag_eq424.i.1
  %list_index_should_store.i.1 = and i1 %list_index_not_found.i.1, %runtime_eq426.i.1
  %list_index_next_result.i.1 = select i1 %list_index_should_store.i.1, i32 %list_index_next.i, i32 %list_index_next_result.i
  %list_index_next.i.1 = add nuw i32 %list_index_next15281532.i, 2
  %niter11.next.1 = add i32 %niter11, 2
  %niter11.ncmp.1.not = icmp eq i32 %niter11.next.1, %unroll_iter10
  br i1 %niter11.ncmp.1.not, label %list_index_after.i.loopexit.unr-lcssa, label %list_index_body.i

list_index_after.i.loopexit.unr-lcssa:            ; preds = %list_index_body.i, %list_index_body.lr.ph.i
  %list_index_next_result.i.lcssa.ph = phi i32 [ undef, %list_index_body.lr.ph.i ], [ %list_index_next_result.i.1, %list_index_body.i ]
  %list_index_next15281532.i.unr = phi i32 [ 0, %list_index_body.lr.ph.i ], [ %list_index_next.i.1, %list_index_body.i ]
  %list_index_next_result15291531.i.unr = phi i32 [ -1, %list_index_body.lr.ph.i ], [ %list_index_next_result.i.1, %list_index_body.i ]
  %lcmp.mod8.not = icmp eq i32 %xtraiter7, 0
  br i1 %lcmp.mod8.not, label %list_index_after.i, label %list_index_body.i.epil

list_index_body.i.epil:                           ; preds = %list_index_after.i.loopexit.unr-lcssa
  %list_index_not_found.i.epil = icmp eq i32 %list_index_next_result15291531.i.unr, -1
  %16 = sext i32 %list_index_next15281532.i.unr to i64
  %list_value_ptr417.i.epil = getelementptr inbounds double, ptr %list_value_base416.i, i64 %16
  %list_tag_ptr421.i.epil = getelementptr inbounds i32, ptr %list_tag_base420.i, i64 %16
  %list_value422.i.epil = load double, ptr %list_value_ptr417.i.epil, align 8
  %list_tag423.i.epil = load i32, ptr %list_tag_ptr421.i.epil, align 4
  %value_tag_eq424.i.epil = icmp eq i32 %list_tag423.i.epil, 0
  %value_eq425.i.epil = fcmp oeq double %list_value422.i.epil, 3.000000e+00
  %runtime_eq426.i.epil = and i1 %value_eq425.i.epil, %value_tag_eq424.i.epil
  %list_index_should_store.i.epil = and i1 %list_index_not_found.i.epil, %runtime_eq426.i.epil
  %list_index_next_result.i.epil = select i1 %list_index_should_store.i.epil, i32 %list_index_next15281532.i.unr, i32 %list_index_next_result15291531.i.unr
  br label %list_index_after.i

list_index_after.i:                               ; preds = %list_index_body.i.epil, %list_index_after.i.loopexit.unr-lcssa, %list_count_after.i
  %list_index_next_result1529.lcssa.i = phi i32 [ -1, %list_count_after.i ], [ %list_index_next_result.i.lcssa.ph, %list_index_after.i.loopexit.unr-lcssa ], [ %list_index_next_result.i.epil, %list_index_body.i.epil ]
  %list_index_result_f64.i = sitofp i32 %list_index_next_result1529.lcssa.i to double
  %print_number_call578.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double %list_index_result_f64.i)
  %list_length_ptr_base612.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr613.i = getelementptr inbounds i32, ptr %list_length_ptr_base612.i, i64 %0
  %list_len614.i = load i32, ptr %list_length_ptr613.i, align 4
  %list_sort_outer_keep_going1536.not.i = icmp eq i32 %list_len614.i, 0
  br i1 %list_sort_outer_keep_going1536.not.i, label %print_list680.i, label %list_sort_inner_cond.preheader.lr.ph.i

list_sort_inner_cond.preheader.lr.ph.i:           ; preds = %list_index_after.i
  %list_value_base_slot_base616.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot617.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base616.i, i64 %0
  %list_tag_base_slot_base620.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot621.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base620.i, i64 %0
  %sort_next_in_bounds.i3.not = icmp eq i32 %list_len614.i, 1
  br label %list_sort_inner_cond.preheader.i

list_sort_inner_cond.preheader.i:                 ; preds = %list_sort_inner_after.i, %list_sort_inner_cond.preheader.lr.ph.i
  %storemerge14891537.i = phi i32 [ 0, %list_sort_inner_cond.preheader.lr.ph.i ], [ %list_sort_outer_next.i, %list_sort_inner_after.i ]
  br i1 %sort_next_in_bounds.i3.not, label %list_sort_inner_after.i, label %list_sort_compare.i

list_sort_inner_after.i:                          ; preds = %list_sort_after_compare.i, %list_sort_inner_cond.preheader.i
  %list_sort_outer_next.i = add nuw i32 %storemerge14891537.i, 1
  %list_sort_outer_keep_going.i = icmp ult i32 %list_sort_outer_next.i, %list_len614.i
  br i1 %list_sort_outer_keep_going.i, label %list_sort_inner_cond.preheader.i, label %print_list680.i

list_sort_compare.i:                              ; preds = %list_sort_inner_cond.preheader.i, %list_sort_after_compare.i
  %list_sort_j_next.i5 = phi i32 [ %list_sort_j_next.i, %list_sort_after_compare.i ], [ 1, %list_sort_inner_cond.preheader.i ]
  %storemerge15191535.i4 = phi i32 [ %list_sort_j_next.i5, %list_sort_after_compare.i ], [ 0, %list_sort_inner_cond.preheader.i ]
  %list_value_base618.i = load ptr, ptr %list_value_base_slot617.i, align 8
  %17 = sext i32 %storemerge15191535.i4 to i64
  %list_value_ptr619.i = getelementptr inbounds double, ptr %list_value_base618.i, i64 %17
  %list_value624.i = load double, ptr %list_value_ptr619.i, align 8
  %18 = sext i32 %list_sort_j_next.i5 to i64
  %list_value_ptr630.i = getelementptr inbounds double, ptr %list_value_base618.i, i64 %18
  %list_value635.i = load double, ptr %list_value_ptr630.i, align 8
  %list_sort_swap.i = fcmp ogt double %list_value624.i, %list_value635.i
  br i1 %list_sort_swap.i, label %list_sort_swap637.i, label %list_sort_after_compare.i

list_sort_after_compare.i:                        ; preds = %list_sort_swap637.i, %list_sort_compare.i
  %list_sort_j_next.i = add nuw i32 %list_sort_j_next.i5, 1
  %sort_next_in_bounds.i = icmp ult i32 %list_sort_j_next.i, %list_len614.i
  br i1 %sort_next_in_bounds.i, label %list_sort_compare.i, label %list_sort_inner_after.i

list_sort_swap637.i:                              ; preds = %list_sort_compare.i
  %list_tag_base622.i = load ptr, ptr %list_tag_base_slot621.i, align 8
  %list_tag_ptr634.i = getelementptr inbounds i32, ptr %list_tag_base622.i, i64 %18
  %list_tag636.i = load i32, ptr %list_tag_ptr634.i, align 4
  %list_tag_ptr623.i = getelementptr inbounds i32, ptr %list_tag_base622.i, i64 %17
  %list_tag625.i = load i32, ptr %list_tag_ptr623.i, align 4
  store double %list_value635.i, ptr %list_value_ptr619.i, align 8
  store i32 %list_tag636.i, ptr %list_tag_ptr623.i, align 4
  %list_value_base650.i = load ptr, ptr %list_value_base_slot617.i, align 8
  %list_value_ptr651.i = getelementptr inbounds double, ptr %list_value_base650.i, i64 %18
  %list_tag_base654.i = load ptr, ptr %list_tag_base_slot621.i, align 8
  %list_tag_ptr655.i = getelementptr inbounds i32, ptr %list_tag_base654.i, i64 %18
  store double %list_value624.i, ptr %list_value_ptr651.i, align 8
  store i32 %list_tag625.i, ptr %list_tag_ptr655.i, align 4
  br label %list_sort_after_compare.i

print_list680.i:                                  ; preds = %list_sort_inner_after.i, %list_index_after.i
  %putchar1495.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base709.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr710.i = getelementptr inbounds i32, ptr %list_length_ptr_base709.i, i64 %0
  %list_len711.i = load i32, ptr %list_length_ptr710.i, align 4
  %print_list_keep_going7171538.not.i = icmp eq i32 %list_len711.i, 0
  br i1 %print_list_keep_going7171538.not.i, label %print_list_after715.i, label %print_list_value721.peel.i

print_list_value721.peel.i:                       ; preds = %print_list680.i
  %list_value_base_slot_base724.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot725.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base724.peel.i, i64 %0
  %list_value_base726.peel.i = load ptr, ptr %list_value_base_slot725.peel.i, align 8
  %list_value732.peel.i = load double, ptr %list_value_base726.peel.i, align 8
  %print_inline_number_call734.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.72, double %list_value732.peel.i)
  %print_list_keep_going717.peel.not.i = icmp eq i32 %list_len711.i, 1
  br i1 %print_list_keep_going717.peel.not.i, label %print_list_after715.i, label %print_list_body714.i

print_list_body714.i:                             ; preds = %print_list_value721.peel.i, %print_list_body714.i
  %storemerge14961539.i = phi i32 [ %print_list_next736.i, %print_list_body714.i ], [ 1, %print_list_value721.peel.i ]
  %print_list_comma_call722.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.71)
  %list_value_base_slot_base724.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot725.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base724.i, i64 %0
  %list_value_base726.i = load ptr, ptr %list_value_base_slot725.i, align 8
  %19 = sext i32 %storemerge14961539.i to i64
  %list_value_ptr727.i = getelementptr inbounds double, ptr %list_value_base726.i, i64 %19
  %list_value732.i = load double, ptr %list_value_ptr727.i, align 8
  %print_inline_number_call734.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.72, double %list_value732.i)
  %print_list_next736.i = add nuw i32 %storemerge14961539.i, 1
  %print_list_keep_going717.i = icmp ult i32 %print_list_next736.i, %list_len711.i
  br i1 %print_list_keep_going717.i, label %print_list_body714.i, label %print_list_after715.i, !llvm.loop !0

print_list_after715.i:                            ; preds = %print_list_body714.i, %print_list_value721.peel.i, %print_list680.i
  %puts1497.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.96)
  %list_length_ptr_base851.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr852.i = getelementptr inbounds i32, ptr %list_length_ptr_base851.i, i64 %0
  %list_len853.i = load i32, ptr %list_length_ptr852.i, align 4
  %list_reverse_half1500.i = lshr i32 %list_len853.i, 1
  %list_reverse_keep_going1540.not.i = icmp ult i32 %list_len853.i, 2
  br i1 %list_reverse_keep_going1540.not.i, label %print_list919.i, label %list_reverse_body.lr.ph.i

list_reverse_body.lr.ph.i:                        ; preds = %print_list_after715.i
  %list_value_base_slot_base856.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot857.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base856.i, i64 %0
  %list_tag_base_slot_base860.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot861.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base860.i, i64 %0
  br label %list_reverse_body.i

list_reverse_body.i:                              ; preds = %list_reverse_body.i, %list_reverse_body.lr.ph.i
  %storemerge15011541.i = phi i32 [ 0, %list_reverse_body.lr.ph.i ], [ %list_reverse_next.i, %list_reverse_body.i ]
  %20 = xor i32 %storemerge15011541.i, -1
  %list_reverse_opposite.i = add i32 %list_len853.i, %20
  %list_value_base858.i = load ptr, ptr %list_value_base_slot857.i, align 8
  %21 = zext nneg i32 %storemerge15011541.i to i64
  %list_value_ptr859.i = getelementptr inbounds double, ptr %list_value_base858.i, i64 %21
  %list_tag_base862.i = load ptr, ptr %list_tag_base_slot861.i, align 8
  %list_tag_ptr863.i = getelementptr inbounds i32, ptr %list_tag_base862.i, i64 %21
  %list_value864.i = load double, ptr %list_value_ptr859.i, align 8
  %list_tag865.i = load i32, ptr %list_tag_ptr863.i, align 4
  %22 = sext i32 %list_reverse_opposite.i to i64
  %list_value_ptr870.i = getelementptr inbounds double, ptr %list_value_base858.i, i64 %22
  %list_tag_ptr874.i = getelementptr inbounds i32, ptr %list_tag_base862.i, i64 %22
  %list_value875.i = load double, ptr %list_value_ptr870.i, align 8
  %list_tag876.i = load i32, ptr %list_tag_ptr874.i, align 4
  store double %list_value875.i, ptr %list_value_ptr859.i, align 8
  store i32 %list_tag876.i, ptr %list_tag_ptr863.i, align 4
  %list_value_base889.i = load ptr, ptr %list_value_base_slot857.i, align 8
  %list_value_ptr890.i = getelementptr inbounds double, ptr %list_value_base889.i, i64 %22
  %list_tag_base893.i = load ptr, ptr %list_tag_base_slot861.i, align 8
  %list_tag_ptr894.i = getelementptr inbounds i32, ptr %list_tag_base893.i, i64 %22
  store double %list_value864.i, ptr %list_value_ptr890.i, align 8
  store i32 %list_tag865.i, ptr %list_tag_ptr894.i, align 4
  %list_reverse_next.i = add nuw nsw i32 %storemerge15011541.i, 1
  %list_reverse_keep_going.i = icmp ult i32 %list_reverse_next.i, %list_reverse_half1500.i
  br i1 %list_reverse_keep_going.i, label %list_reverse_body.i, label %print_list919.i

print_list919.i:                                  ; preds = %list_reverse_body.i, %print_list_after715.i
  %putchar1509.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base948.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr949.i = getelementptr inbounds i32, ptr %list_length_ptr_base948.i, i64 %0
  %list_len950.i = load i32, ptr %list_length_ptr949.i, align 4
  %print_list_keep_going9561542.not.i = icmp eq i32 %list_len950.i, 0
  br i1 %print_list_keep_going9561542.not.i, label %print_list_after954.i, label %print_list_value960.peel.i

print_list_value960.peel.i:                       ; preds = %print_list919.i
  %list_value_base_slot_base963.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot964.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base963.peel.i, i64 %0
  %list_value_base965.peel.i = load ptr, ptr %list_value_base_slot964.peel.i, align 8
  %list_value971.peel.i = load double, ptr %list_value_base965.peel.i, align 8
  %print_inline_number_call973.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.72, double %list_value971.peel.i)
  %print_list_keep_going956.peel.not.i = icmp eq i32 %list_len950.i, 1
  br i1 %print_list_keep_going956.peel.not.i, label %print_list_after954.i, label %print_list_body953.i

print_list_body953.i:                             ; preds = %print_list_value960.peel.i, %print_list_body953.i
  %storemerge15101543.i = phi i32 [ %print_list_next975.i, %print_list_body953.i ], [ 1, %print_list_value960.peel.i ]
  %print_list_comma_call961.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.71)
  %list_value_base_slot_base963.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot964.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base963.i, i64 %0
  %list_value_base965.i = load ptr, ptr %list_value_base_slot964.i, align 8
  %23 = sext i32 %storemerge15101543.i to i64
  %list_value_ptr966.i = getelementptr inbounds double, ptr %list_value_base965.i, i64 %23
  %list_value971.i = load double, ptr %list_value_ptr966.i, align 8
  %print_inline_number_call973.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.72, double %list_value971.i)
  %print_list_next975.i = add nuw i32 %storemerge15101543.i, 1
  %print_list_keep_going956.i = icmp ult i32 %print_list_next975.i, %list_len950.i
  br i1 %print_list_keep_going956.i, label %print_list_body953.i, label %print_list_after954.i, !llvm.loop !2

print_list_after954.i:                            ; preds = %print_list_body953.i, %print_list_value960.peel.i, %print_list919.i
  %puts1511.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.96)
  %list_id1079.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1080.i = add i32 %list_id1079.i, 1
  store i32 %next_list_id1080.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1081.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1082.not.i = icmp ult i32 %list_id1079.i, %list_table_capacity1081.i
  br i1 %list_table_needs_growth1082.not.i, label %list_table_grow_after1084.i, label %list_table_grow1083.i

list_table_grow1083.i:                            ; preds = %print_list_after954.i
  %list_table_is_empty1085.i = icmp eq i32 %list_table_capacity1081.i, 0
  %list_table_doubled1086.i = shl i32 %list_table_capacity1081.i, 1
  %list_table_new_capacity1087.i = select i1 %list_table_is_empty1085.i, i32 256, i32 %list_table_doubled1086.i
  %list_table_ptr_bytes1088.i = shl i32 %list_table_new_capacity1087.i, 3
  %list_table_i32_bytes1089.i = shl i32 %list_table_new_capacity1087.i, 2
  %list_table_old1090.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1091.i = tail call ptr @realloc(ptr %list_table_old1090.i, i32 %list_table_ptr_bytes1088.i)
  store ptr %list_table_new1091.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1092.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1093.i = tail call ptr @realloc(ptr %list_table_old1092.i, i32 %list_table_ptr_bytes1088.i)
  store ptr %list_table_new1093.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1094.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1095.i = tail call ptr @realloc(ptr %list_table_old1094.i, i32 %list_table_i32_bytes1089.i)
  store ptr %list_table_new1095.i, ptr @pyib_list_lengths, align 8
  %list_table_old1096.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1097.i = tail call ptr @realloc(ptr %list_table_old1096.i, i32 %list_table_i32_bytes1089.i)
  store ptr %list_table_new1097.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1087.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1084.i

list_table_grow_after1084.i:                      ; preds = %list_table_grow1083.i, %print_list_after954.i
  %list_length_ptr_base1098.i = load ptr, ptr @pyib_list_lengths, align 8
  %24 = sext i32 %list_id1079.i to i64
  %list_length_ptr1099.i = getelementptr inbounds i32, ptr %list_length_ptr_base1098.i, i64 %24
  store i32 0, ptr %list_length_ptr1099.i, align 4
  %list_capacity_ptr_base1100.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1101.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1100.i, i64 %24
  store i32 8, ptr %list_capacity_ptr1101.i, align 4
  %list_values_alloc1102.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1103.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1104.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1105.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1104.i, i64 %24
  %list_tag_base_slot_base1106.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1107.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1106.i, i64 %24
  store ptr %list_values_alloc1102.i, ptr %list_value_base_slot1105.i, align 8
  store ptr %list_tags_alloc1103.i, ptr %list_tag_base_slot1107.i, align 8
  %list_length_ptr_base1109.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1110.i = getelementptr inbounds i32, ptr %list_length_ptr_base1109.i, i64 %0
  %list_len1111.i = load i32, ptr %list_length_ptr1110.i, align 4
  %list_copy_keep_going1544.not.i = icmp eq i32 %list_len1111.i, 0
  br i1 %list_copy_keep_going1544.not.i, label %list_copy_after.i, label %list_copy_body.i

list_copy_body.i:                                 ; preds = %list_table_grow_after1084.i, %list_grow_after1134.i
  %storemerge15141545.i = phi i32 [ %list_copy_next.i, %list_grow_after1134.i ], [ 0, %list_table_grow_after1084.i ]
  %25 = xor i32 %storemerge15141545.i, -1
  %copy_reverse_index.i = add i32 %list_len1111.i, %25
  %list_value_base_slot_base1114.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1115.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1114.i, i64 %0
  %list_value_base1116.i = load ptr, ptr %list_value_base_slot1115.i, align 8
  %26 = sext i32 %copy_reverse_index.i to i64
  %list_value_ptr1117.i = getelementptr inbounds double, ptr %list_value_base1116.i, i64 %26
  %list_tag_base_slot_base1118.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1119.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1118.i, i64 %0
  %list_tag_base1120.i = load ptr, ptr %list_tag_base_slot1119.i, align 8
  %list_tag_ptr1121.i = getelementptr inbounds i32, ptr %list_tag_base1120.i, i64 %26
  %list_value1122.i = load double, ptr %list_value_ptr1117.i, align 8
  %list_tag1123.i = load i32, ptr %list_tag_ptr1121.i, align 4
  %list_length_ptr_base1125.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1126.i = getelementptr inbounds i32, ptr %list_length_ptr_base1125.i, i64 %24
  %list_len1127.i = load i32, ptr %list_length_ptr1126.i, align 4
  %list_capacity_ptr_base1129.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1130.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1129.i, i64 %24
  %list_capacity1131.i = load i32, ptr %list_capacity_ptr1130.i, align 4
  %list_needs_growth1132.not.i = icmp ult i32 %list_len1127.i, %list_capacity1131.i
  br i1 %list_needs_growth1132.not.i, label %list_grow_after1134.i, label %list_grow1133.i

list_copy_after.i:                                ; preds = %list_grow_after1134.i, %list_table_grow_after1084.i
  %list_id1169.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1170.i = add i32 %list_id1169.i, 1
  store i32 %next_list_id1170.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1171.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1172.not.i = icmp ult i32 %list_id1169.i, %list_table_capacity1171.i
  br i1 %list_table_needs_growth1172.not.i, label %list_table_grow_after1174.i, label %list_table_grow1173.i

list_grow1133.i:                                  ; preds = %list_copy_body.i
  %list_capacity_doubled1135.i = shl i32 %list_capacity1131.i, 1
  %list_required_capacity1136.i = add i32 %list_len1127.i, 1
  %list_new_capacity1138.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1135.i, i32 %list_required_capacity1136.i)
  %list_value_bytes1139.i = shl i32 %list_new_capacity1138.i, 3
  %list_tag_bytes1140.i = shl i32 %list_new_capacity1138.i, 2
  %list_value_base_slot1142.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1114.i, i64 %24
  %list_tag_base_slot1144.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1118.i, i64 %24
  %old_list_values1145.i = load ptr, ptr %list_value_base_slot1142.i, align 8
  %old_list_tags1146.i = load ptr, ptr %list_tag_base_slot1144.i, align 8
  %new_list_values1147.i = tail call ptr @realloc(ptr %old_list_values1145.i, i32 %list_value_bytes1139.i)
  %new_list_tags1148.i = tail call ptr @realloc(ptr %old_list_tags1146.i, i32 %list_tag_bytes1140.i)
  store ptr %new_list_values1147.i, ptr %list_value_base_slot1142.i, align 8
  store ptr %new_list_tags1148.i, ptr %list_tag_base_slot1144.i, align 8
  store i32 %list_new_capacity1138.i, ptr %list_capacity_ptr1130.i, align 4
  br label %list_grow_after1134.i

list_grow_after1134.i:                            ; preds = %list_grow1133.i, %list_copy_body.i
  %list_value_base_slot_base1150.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1151.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1150.i, i64 %24
  %list_value_base1152.i = load ptr, ptr %list_value_base_slot1151.i, align 8
  %27 = sext i32 %list_len1127.i to i64
  %list_value_ptr1153.i = getelementptr inbounds double, ptr %list_value_base1152.i, i64 %27
  %list_tag_base_slot_base1154.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1155.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1154.i, i64 %24
  %list_tag_base1156.i = load ptr, ptr %list_tag_base_slot1155.i, align 8
  %list_tag_ptr1157.i = getelementptr inbounds i32, ptr %list_tag_base1156.i, i64 %27
  store double %list_value1122.i, ptr %list_value_ptr1153.i, align 8
  store i32 %list_tag1123.i, ptr %list_tag_ptr1157.i, align 4
  %list_len_inc1158.i = add i32 %list_len1127.i, 1
  store i32 %list_len_inc1158.i, ptr %list_length_ptr1126.i, align 4
  %list_copy_next.i = add nuw i32 %storemerge15141545.i, 1
  %list_copy_keep_going.i = icmp ult i32 %list_copy_next.i, %list_len1111.i
  br i1 %list_copy_keep_going.i, label %list_copy_body.i, label %list_copy_after.i

list_table_grow1173.i:                            ; preds = %list_copy_after.i
  %list_table_is_empty1175.i = icmp eq i32 %list_table_capacity1171.i, 0
  %list_table_doubled1176.i = shl i32 %list_table_capacity1171.i, 1
  %list_table_new_capacity1177.i = select i1 %list_table_is_empty1175.i, i32 256, i32 %list_table_doubled1176.i
  %list_table_ptr_bytes1178.i = shl i32 %list_table_new_capacity1177.i, 3
  %list_table_i32_bytes1179.i = shl i32 %list_table_new_capacity1177.i, 2
  %list_table_old1180.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1181.i = tail call ptr @realloc(ptr %list_table_old1180.i, i32 %list_table_ptr_bytes1178.i)
  store ptr %list_table_new1181.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1182.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1183.i = tail call ptr @realloc(ptr %list_table_old1182.i, i32 %list_table_ptr_bytes1178.i)
  store ptr %list_table_new1183.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1184.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1185.i = tail call ptr @realloc(ptr %list_table_old1184.i, i32 %list_table_i32_bytes1179.i)
  store ptr %list_table_new1185.i, ptr @pyib_list_lengths, align 8
  %list_table_old1186.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1187.i = tail call ptr @realloc(ptr %list_table_old1186.i, i32 %list_table_i32_bytes1179.i)
  store ptr %list_table_new1187.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1177.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1174.i

list_table_grow_after1174.i:                      ; preds = %list_table_grow1173.i, %list_copy_after.i
  %list_length_ptr_base1188.i = load ptr, ptr @pyib_list_lengths, align 8
  %28 = sext i32 %list_id1169.i to i64
  %list_length_ptr1189.i = getelementptr inbounds i32, ptr %list_length_ptr_base1188.i, i64 %28
  store i32 0, ptr %list_length_ptr1189.i, align 4
  %list_capacity_ptr_base1190.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1191.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1190.i, i64 %28
  store i32 8, ptr %list_capacity_ptr1191.i, align 4
  %list_values_alloc1192.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1193.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1194.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1195.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1194.i, i64 %28
  %list_tag_base_slot_base1196.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1197.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1196.i, i64 %28
  store ptr %list_values_alloc1192.i, ptr %list_value_base_slot1195.i, align 8
  store ptr %list_tags_alloc1193.i, ptr %list_tag_base_slot1197.i, align 8
  %list_length_ptr_base1200.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1201.i = getelementptr inbounds i32, ptr %list_length_ptr_base1200.i, i64 %24
  %list_len1202.i = load i32, ptr %list_length_ptr1201.i, align 4
  %list_copy_keep_going12081546.not.i = icmp eq i32 %list_len1202.i, 0
  br i1 %list_copy_keep_going12081546.not.i, label %list_copy_after1206.i, label %list_copy_body1205.i

list_copy_body1205.i:                             ; preds = %list_table_grow_after1174.i, %list_grow_after1231.i
  %storemerge15151547.i = phi i32 [ %list_copy_next1257.i, %list_grow_after1231.i ], [ 0, %list_table_grow_after1174.i ]
  %list_value_base_slot_base1211.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1212.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1211.i, i64 %24
  %list_value_base1213.i = load ptr, ptr %list_value_base_slot1212.i, align 8
  %29 = sext i32 %storemerge15151547.i to i64
  %list_value_ptr1214.i = getelementptr inbounds double, ptr %list_value_base1213.i, i64 %29
  %list_tag_base_slot_base1215.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1216.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1215.i, i64 %24
  %list_tag_base1217.i = load ptr, ptr %list_tag_base_slot1216.i, align 8
  %list_tag_ptr1218.i = getelementptr inbounds i32, ptr %list_tag_base1217.i, i64 %29
  %list_value1219.i = load double, ptr %list_value_ptr1214.i, align 8
  %list_tag1220.i = load i32, ptr %list_tag_ptr1218.i, align 4
  %list_length_ptr_base1222.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1223.i = getelementptr inbounds i32, ptr %list_length_ptr_base1222.i, i64 %28
  %list_len1224.i = load i32, ptr %list_length_ptr1223.i, align 4
  %list_capacity_ptr_base1226.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1227.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1226.i, i64 %28
  %list_capacity1228.i = load i32, ptr %list_capacity_ptr1227.i, align 4
  %list_needs_growth1229.not.i = icmp ult i32 %list_len1224.i, %list_capacity1228.i
  br i1 %list_needs_growth1229.not.i, label %list_grow_after1231.i, label %list_grow1230.i

list_copy_after1206.i:                            ; preds = %list_grow_after1231.i, %list_table_grow_after1174.i
  %putchar1516.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base1299.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1300.i = getelementptr inbounds i32, ptr %list_length_ptr_base1299.i, i64 %28
  %list_len1301.i = load i32, ptr %list_length_ptr1300.i, align 4
  %print_list_keep_going13071548.not.i = icmp eq i32 %list_len1301.i, 0
  br i1 %print_list_keep_going13071548.not.i, label %py_main.exit, label %print_list_value1311.peel.i

print_list_value1311.peel.i:                      ; preds = %list_copy_after1206.i
  %list_value_base_slot_base1314.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1315.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1314.peel.i, i64 %28
  %list_value_base1316.peel.i = load ptr, ptr %list_value_base_slot1315.peel.i, align 8
  %list_value1322.peel.i = load double, ptr %list_value_base1316.peel.i, align 8
  %print_inline_number_call1324.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.72, double %list_value1322.peel.i)
  %print_list_keep_going1307.peel.not.i = icmp eq i32 %list_len1301.i, 1
  br i1 %print_list_keep_going1307.peel.not.i, label %py_main.exit, label %print_list_body1304.i

list_grow1230.i:                                  ; preds = %list_copy_body1205.i
  %list_capacity_doubled1232.i = shl i32 %list_capacity1228.i, 1
  %list_required_capacity1233.i = add i32 %list_len1224.i, 1
  %list_new_capacity1235.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1232.i, i32 %list_required_capacity1233.i)
  %list_value_bytes1236.i = shl i32 %list_new_capacity1235.i, 3
  %list_tag_bytes1237.i = shl i32 %list_new_capacity1235.i, 2
  %list_value_base_slot1239.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1211.i, i64 %28
  %list_tag_base_slot1241.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1215.i, i64 %28
  %old_list_values1242.i = load ptr, ptr %list_value_base_slot1239.i, align 8
  %old_list_tags1243.i = load ptr, ptr %list_tag_base_slot1241.i, align 8
  %new_list_values1244.i = tail call ptr @realloc(ptr %old_list_values1242.i, i32 %list_value_bytes1236.i)
  %new_list_tags1245.i = tail call ptr @realloc(ptr %old_list_tags1243.i, i32 %list_tag_bytes1237.i)
  store ptr %new_list_values1244.i, ptr %list_value_base_slot1239.i, align 8
  store ptr %new_list_tags1245.i, ptr %list_tag_base_slot1241.i, align 8
  store i32 %list_new_capacity1235.i, ptr %list_capacity_ptr1227.i, align 4
  br label %list_grow_after1231.i

list_grow_after1231.i:                            ; preds = %list_grow1230.i, %list_copy_body1205.i
  %list_value_base_slot_base1247.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1248.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1247.i, i64 %28
  %list_value_base1249.i = load ptr, ptr %list_value_base_slot1248.i, align 8
  %30 = sext i32 %list_len1224.i to i64
  %list_value_ptr1250.i = getelementptr inbounds double, ptr %list_value_base1249.i, i64 %30
  %list_tag_base_slot_base1251.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1252.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1251.i, i64 %28
  %list_tag_base1253.i = load ptr, ptr %list_tag_base_slot1252.i, align 8
  %list_tag_ptr1254.i = getelementptr inbounds i32, ptr %list_tag_base1253.i, i64 %30
  store double %list_value1219.i, ptr %list_value_ptr1250.i, align 8
  store i32 %list_tag1220.i, ptr %list_tag_ptr1254.i, align 4
  %list_len_inc1255.i = add i32 %list_len1224.i, 1
  store i32 %list_len_inc1255.i, ptr %list_length_ptr1223.i, align 4
  %list_copy_next1257.i = add nuw i32 %storemerge15151547.i, 1
  %list_copy_keep_going1208.i = icmp ult i32 %list_copy_next1257.i, %list_len1202.i
  br i1 %list_copy_keep_going1208.i, label %list_copy_body1205.i, label %list_copy_after1206.i

print_list_body1304.i:                            ; preds = %print_list_value1311.peel.i, %print_list_body1304.i
  %storemerge15171549.i = phi i32 [ %print_list_next1326.i, %print_list_body1304.i ], [ 1, %print_list_value1311.peel.i ]
  %print_list_comma_call1312.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.71)
  %list_value_base_slot_base1314.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1315.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1314.i, i64 %28
  %list_value_base1316.i = load ptr, ptr %list_value_base_slot1315.i, align 8
  %31 = sext i32 %storemerge15171549.i to i64
  %list_value_ptr1317.i = getelementptr inbounds double, ptr %list_value_base1316.i, i64 %31
  %list_value1322.i = load double, ptr %list_value_ptr1317.i, align 8
  %print_inline_number_call1324.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.72, double %list_value1322.i)
  %print_list_next1326.i = add nuw i32 %storemerge15171549.i, 1
  %print_list_keep_going1307.i = icmp ult i32 %print_list_next1326.i, %list_len1301.i
  br i1 %print_list_keep_going1307.i, label %print_list_body1304.i, label %py_main.exit, !llvm.loop !3

py_main.exit:                                     ; preds = %print_list_body1304.i, %list_copy_after1206.i, %print_list_value1311.peel.i
  %puts1518.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.96)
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
