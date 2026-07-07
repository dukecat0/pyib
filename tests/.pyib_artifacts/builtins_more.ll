; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@fmt_print.158 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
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
  %list_extend_keep_going1792.not.i = icmp eq i32 %list_len167.i, 0
  br i1 %list_extend_keep_going1792.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after129.i, %list_grow_after187.i
  %storemerge1793.i = phi i32 [ %list_extend_next.i, %list_grow_after187.i ], [ 0, %list_grow_after129.i ]
  %list_value_base_slot_base169.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot170.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base169.i, i64 %1
  %list_value_base171.i = load ptr, ptr %list_value_base_slot170.i, align 8
  %6 = sext i32 %storemerge1793.i to i64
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
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double %len_f64.i)
  %list_length_ptr_base320.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr321.i = getelementptr inbounds i32, ptr %list_length_ptr_base320.i, i64 %0
  %list_len322.i = load i32, ptr %list_length_ptr321.i, align 4
  %list_sum_keep_going1796.not.i = icmp eq i32 %list_len322.i, 0
  br i1 %list_sum_keep_going1796.not.i, label %list_sum_after.i, label %list_sum_body.lr.ph.i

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
  %list_extend_next.i = add nuw i32 %storemerge1793.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len167.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i.new
  %list_sum_next33617941798.i = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %list_sum_next336.i.3, %list_sum_body.i ]
  %list_sum_next17951797.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i.new ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %niter = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %niter.next.3, %list_sum_body.i ]
  %9 = sext i32 %list_sum_next33617941798.i to i64
  %list_value_ptr328.i = getelementptr inbounds double, ptr %list_value_base327.i, i64 %9
  %list_value333.i = load double, ptr %list_value_ptr328.i, align 8
  %list_sum_next.i = fadd double %list_sum_next17951797.i, %list_value333.i
  %list_sum_next336.i = or disjoint i32 %list_sum_next33617941798.i, 1
  %10 = sext i32 %list_sum_next336.i to i64
  %list_value_ptr328.i.1 = getelementptr inbounds double, ptr %list_value_base327.i, i64 %10
  %list_value333.i.1 = load double, ptr %list_value_ptr328.i.1, align 8
  %list_sum_next.i.1 = fadd double %list_sum_next.i, %list_value333.i.1
  %list_sum_next336.i.1 = or disjoint i32 %list_sum_next33617941798.i, 2
  %11 = sext i32 %list_sum_next336.i.1 to i64
  %list_value_ptr328.i.2 = getelementptr inbounds double, ptr %list_value_base327.i, i64 %11
  %list_value333.i.2 = load double, ptr %list_value_ptr328.i.2, align 8
  %list_sum_next.i.2 = fadd double %list_sum_next.i.1, %list_value333.i.2
  %list_sum_next336.i.2 = or disjoint i32 %list_sum_next33617941798.i, 3
  %12 = sext i32 %list_sum_next336.i.2 to i64
  %list_value_ptr328.i.3 = getelementptr inbounds double, ptr %list_value_base327.i, i64 %12
  %list_value333.i.3 = load double, ptr %list_value_ptr328.i.3, align 8
  %list_sum_next.i.3 = fadd double %list_sum_next.i.2, %list_value333.i.3
  %list_sum_next336.i.3 = add nuw i32 %list_sum_next33617941798.i, 4
  %niter.next.3 = add i32 %niter, 4
  %niter.ncmp.3.not = icmp eq i32 %niter.next.3, %unroll_iter
  br i1 %niter.ncmp.3.not, label %list_sum_after.i.loopexit.unr-lcssa, label %list_sum_body.i

list_sum_after.i.loopexit.unr-lcssa:              ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next.i.lcssa.ph = phi double [ undef, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %list_sum_next33617941798.i.unr = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next336.i.3, %list_sum_body.i ]
  %list_sum_next17951797.i.unr = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %list_sum_after.i, label %list_sum_body.i.epil

list_sum_body.i.epil:                             ; preds = %list_sum_after.i.loopexit.unr-lcssa, %list_sum_body.i.epil
  %list_sum_next33617941798.i.epil = phi i32 [ %list_sum_next336.i.epil, %list_sum_body.i.epil ], [ %list_sum_next33617941798.i.unr, %list_sum_after.i.loopexit.unr-lcssa ]
  %list_sum_next17951797.i.epil = phi double [ %list_sum_next.i.epil, %list_sum_body.i.epil ], [ %list_sum_next17951797.i.unr, %list_sum_after.i.loopexit.unr-lcssa ]
  %epil.iter = phi i32 [ %epil.iter.next, %list_sum_body.i.epil ], [ 0, %list_sum_after.i.loopexit.unr-lcssa ]
  %13 = sext i32 %list_sum_next33617941798.i.epil to i64
  %list_value_ptr328.i.epil = getelementptr inbounds double, ptr %list_value_base327.i, i64 %13
  %list_value333.i.epil = load double, ptr %list_value_ptr328.i.epil, align 8
  %list_sum_next.i.epil = fadd double %list_sum_next17951797.i.epil, %list_value333.i.epil
  %list_sum_next336.i.epil = add nuw i32 %list_sum_next33617941798.i.epil, 1
  %epil.iter.next = add i32 %epil.iter, 1
  %epil.iter.cmp.not = icmp eq i32 %epil.iter.next, %xtraiter
  br i1 %epil.iter.cmp.not, label %list_sum_after.i, label %list_sum_body.i.epil, !llvm.loop !0

list_sum_after.i:                                 ; preds = %list_sum_after.i.loopexit.unr-lcssa, %list_sum_body.i.epil, %list_extend_after.i
  %list_sum_next1795.lcssa.i = phi double [ 0.000000e+00, %list_extend_after.i ], [ %list_sum_next.i.lcssa.ph, %list_sum_after.i.loopexit.unr-lcssa ], [ %list_sum_next.i.epil, %list_sum_body.i.epil ]
  %print_number_call481.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double %list_sum_next1795.lcssa.i)
  %list_length_ptr_base505.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr506.i = getelementptr inbounds i32, ptr %list_length_ptr_base505.i, i64 %0
  %list_len507.i = load i32, ptr %list_length_ptr506.i, align 4
  %list_value_base_slot_base509.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot510.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base509.i, i64 %0
  %list_value_base511.i = load ptr, ptr %list_value_base_slot510.i, align 8
  %list_value517.i = load double, ptr %list_value_base511.i, align 8
  %list_min_max_keep_going1801.i = icmp ugt i32 %list_len507.i, 1
  br i1 %list_min_max_keep_going1801.i, label %list_min_max_body.i.preheader, label %list_min_max_after.i

list_min_max_body.i.preheader:                    ; preds = %list_sum_after.i
  %14 = add i32 %list_len507.i, -1
  %xtraiter2 = and i32 %14, 1
  %15 = icmp eq i32 %list_len507.i, 2
  br i1 %15, label %list_min_max_after.i.loopexit.unr-lcssa, label %list_min_max_body.i.preheader.new

list_min_max_body.i.preheader.new:                ; preds = %list_min_max_body.i.preheader
  %unroll_iter6 = and i32 %14, -2
  br label %list_min_max_body.i

list_min_max_body.i:                              ; preds = %list_min_max_body.i, %list_min_max_body.i.preheader.new
  %storemerge17901803.i = phi i32 [ 1, %list_min_max_body.i.preheader.new ], [ %list_min_max_next532.i.1, %list_min_max_body.i ]
  %list_min_max_next18001802.i = phi double [ %list_value517.i, %list_min_max_body.i.preheader.new ], [ %list_min_max_next.i.1, %list_min_max_body.i ]
  %niter7 = phi i32 [ 0, %list_min_max_body.i.preheader.new ], [ %niter7.next.1, %list_min_max_body.i ]
  %16 = sext i32 %storemerge17901803.i to i64
  %list_value_ptr524.i = getelementptr inbounds double, ptr %list_value_base511.i, i64 %16
  %list_value529.i = load double, ptr %list_value_ptr524.i, align 8
  %list_min_max_cmp.i = fcmp olt double %list_value529.i, %list_min_max_next18001802.i
  %list_min_max_next.i = select i1 %list_min_max_cmp.i, double %list_value529.i, double %list_min_max_next18001802.i
  %list_min_max_next532.i = add nuw i32 %storemerge17901803.i, 1
  %17 = sext i32 %list_min_max_next532.i to i64
  %list_value_ptr524.i.1 = getelementptr inbounds double, ptr %list_value_base511.i, i64 %17
  %list_value529.i.1 = load double, ptr %list_value_ptr524.i.1, align 8
  %list_min_max_cmp.i.1 = fcmp olt double %list_value529.i.1, %list_min_max_next.i
  %list_min_max_next.i.1 = select i1 %list_min_max_cmp.i.1, double %list_value529.i.1, double %list_min_max_next.i
  %list_min_max_next532.i.1 = add nuw i32 %storemerge17901803.i, 2
  %niter7.next.1 = add i32 %niter7, 2
  %niter7.ncmp.1.not = icmp eq i32 %niter7.next.1, %unroll_iter6
  br i1 %niter7.ncmp.1.not, label %list_min_max_after.i.loopexit.unr-lcssa, label %list_min_max_body.i

list_min_max_after.i.loopexit.unr-lcssa:          ; preds = %list_min_max_body.i, %list_min_max_body.i.preheader
  %list_min_max_next.i.lcssa.ph = phi double [ undef, %list_min_max_body.i.preheader ], [ %list_min_max_next.i.1, %list_min_max_body.i ]
  %storemerge17901803.i.unr = phi i32 [ 1, %list_min_max_body.i.preheader ], [ %list_min_max_next532.i.1, %list_min_max_body.i ]
  %list_min_max_next18001802.i.unr = phi double [ %list_value517.i, %list_min_max_body.i.preheader ], [ %list_min_max_next.i.1, %list_min_max_body.i ]
  %lcmp.mod4.not = icmp eq i32 %xtraiter2, 0
  br i1 %lcmp.mod4.not, label %list_min_max_after.i, label %list_min_max_body.i.epil

list_min_max_body.i.epil:                         ; preds = %list_min_max_after.i.loopexit.unr-lcssa
  %18 = sext i32 %storemerge17901803.i.unr to i64
  %list_value_ptr524.i.epil = getelementptr inbounds double, ptr %list_value_base511.i, i64 %18
  %list_value529.i.epil = load double, ptr %list_value_ptr524.i.epil, align 8
  %list_min_max_cmp.i.epil = fcmp olt double %list_value529.i.epil, %list_min_max_next18001802.i.unr
  %list_min_max_next.i.epil = select i1 %list_min_max_cmp.i.epil, double %list_value529.i.epil, double %list_min_max_next18001802.i.unr
  br label %list_min_max_after.i

list_min_max_after.i:                             ; preds = %list_min_max_body.i.epil, %list_min_max_after.i.loopexit.unr-lcssa, %list_sum_after.i
  %list_min_max_next1800.lcssa.i = phi double [ %list_value517.i, %list_sum_after.i ], [ %list_min_max_next.i.lcssa.ph, %list_min_max_after.i.loopexit.unr-lcssa ], [ %list_min_max_next.i.epil, %list_min_max_body.i.epil ]
  %print_number_call677.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double %list_min_max_next1800.lcssa.i)
  %list_length_ptr_base701.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr702.i = getelementptr inbounds i32, ptr %list_length_ptr_base701.i, i64 %0
  %list_len703.i = load i32, ptr %list_length_ptr702.i, align 4
  %list_value_base_slot_base706.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot707.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base706.i, i64 %0
  %list_value_base708.i = load ptr, ptr %list_value_base_slot707.i, align 8
  %list_value714.i = load double, ptr %list_value_base708.i, align 8
  %list_min_max_keep_going7211806.i = icmp ugt i32 %list_len703.i, 1
  br i1 %list_min_max_keep_going7211806.i, label %list_min_max_body718.i.preheader, label %py_main.exit

list_min_max_body718.i.preheader:                 ; preds = %list_min_max_after.i
  %19 = add i32 %list_len703.i, -1
  %xtraiter8 = and i32 %19, 1
  %20 = icmp eq i32 %list_len703.i, 2
  br i1 %20, label %py_main.exit.loopexit.unr-lcssa, label %list_min_max_body718.i.preheader.new

list_min_max_body718.i.preheader.new:             ; preds = %list_min_max_body718.i.preheader
  %unroll_iter12 = and i32 %19, -2
  br label %list_min_max_body718.i

list_min_max_body718.i:                           ; preds = %list_min_max_body718.i, %list_min_max_body718.i.preheader.new
  %storemerge17911808.i = phi i32 [ 1, %list_min_max_body718.i.preheader.new ], [ %list_min_max_next738.i.1, %list_min_max_body718.i ]
  %list_min_max_next73618051807.i = phi double [ %list_value714.i, %list_min_max_body718.i.preheader.new ], [ %list_min_max_next736.i.1, %list_min_max_body718.i ]
  %niter13 = phi i32 [ 0, %list_min_max_body718.i.preheader.new ], [ %niter13.next.1, %list_min_max_body718.i ]
  %21 = sext i32 %storemerge17911808.i to i64
  %list_value_ptr727.i = getelementptr inbounds double, ptr %list_value_base708.i, i64 %21
  %list_value732.i = load double, ptr %list_value_ptr727.i, align 8
  %list_min_max_cmp735.i = fcmp ogt double %list_value732.i, %list_min_max_next73618051807.i
  %list_min_max_next736.i = select i1 %list_min_max_cmp735.i, double %list_value732.i, double %list_min_max_next73618051807.i
  %list_min_max_next738.i = add nuw i32 %storemerge17911808.i, 1
  %22 = sext i32 %list_min_max_next738.i to i64
  %list_value_ptr727.i.1 = getelementptr inbounds double, ptr %list_value_base708.i, i64 %22
  %list_value732.i.1 = load double, ptr %list_value_ptr727.i.1, align 8
  %list_min_max_cmp735.i.1 = fcmp ogt double %list_value732.i.1, %list_min_max_next736.i
  %list_min_max_next736.i.1 = select i1 %list_min_max_cmp735.i.1, double %list_value732.i.1, double %list_min_max_next736.i
  %list_min_max_next738.i.1 = add nuw i32 %storemerge17911808.i, 2
  %niter13.next.1 = add i32 %niter13, 2
  %niter13.ncmp.1.not = icmp eq i32 %niter13.next.1, %unroll_iter12
  br i1 %niter13.ncmp.1.not, label %py_main.exit.loopexit.unr-lcssa, label %list_min_max_body718.i

py_main.exit.loopexit.unr-lcssa:                  ; preds = %list_min_max_body718.i, %list_min_max_body718.i.preheader
  %list_min_max_next736.i.lcssa.ph = phi double [ undef, %list_min_max_body718.i.preheader ], [ %list_min_max_next736.i.1, %list_min_max_body718.i ]
  %storemerge17911808.i.unr = phi i32 [ 1, %list_min_max_body718.i.preheader ], [ %list_min_max_next738.i.1, %list_min_max_body718.i ]
  %list_min_max_next73618051807.i.unr = phi double [ %list_value714.i, %list_min_max_body718.i.preheader ], [ %list_min_max_next736.i.1, %list_min_max_body718.i ]
  %lcmp.mod10.not = icmp eq i32 %xtraiter8, 0
  br i1 %lcmp.mod10.not, label %py_main.exit, label %list_min_max_body718.i.epil

list_min_max_body718.i.epil:                      ; preds = %py_main.exit.loopexit.unr-lcssa
  %23 = sext i32 %storemerge17911808.i.unr to i64
  %list_value_ptr727.i.epil = getelementptr inbounds double, ptr %list_value_base708.i, i64 %23
  %list_value732.i.epil = load double, ptr %list_value_ptr727.i.epil, align 8
  %list_min_max_cmp735.i.epil = fcmp ogt double %list_value732.i.epil, %list_min_max_next73618051807.i.unr
  %list_min_max_next736.i.epil = select i1 %list_min_max_cmp735.i.epil, double %list_value732.i.epil, double %list_min_max_next73618051807.i.unr
  br label %py_main.exit

py_main.exit:                                     ; preds = %list_min_max_body718.i.epil, %py_main.exit.loopexit.unr-lcssa, %list_min_max_after.i
  %list_min_max_next7361805.lcssa.i = phi double [ %list_value714.i, %list_min_max_after.i ], [ %list_min_max_next736.i.lcssa.ph, %py_main.exit.loopexit.unr-lcssa ], [ %list_min_max_next736.i.epil, %list_min_max_body718.i.epil ]
  %print_number_call884.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double %list_min_max_next7361805.lcssa.i)
  %print_number_call1049.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double 1.200000e+01)
  %print_number_call1214.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double 4.000000e+00)
  %print_number_call1379.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double 6.500000e+00)
  %print_number_call1544.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double 1.230000e+02)
  %print_number_call1709.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double 5.000000e+00)
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.unroll.disable"}
