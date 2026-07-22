; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@list_comma.32 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.33 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.42 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.50 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.51 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.52 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.53 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  store double 1.000000e+01, ptr %list_value_ptr.i, align 8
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
  store double 2.000000e+01, ptr %list_value_ptr78.i, align 8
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
  store double 3.000000e+01, ptr %list_value_ptr113.i, align 8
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
  store double 4.000000e+01, ptr %list_value_ptr148.i, align 8
  store i32 0, ptr %list_tag_ptr152.i, align 4
  %list_len_inc153.i = add i32 %list_len122.i, 1
  store i32 %list_len_inc153.i, ptr %list_length_ptr121.i, align 4
  %list_length_ptr_base165.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr166.i = getelementptr inbounds i32, ptr %list_length_ptr_base165.i, i64 %1
  %list_len167.i = load i32, ptr %list_length_ptr166.i, align 4
  %list_extend_keep_going994.not.i = icmp eq i32 %list_len167.i, 0
  br i1 %list_extend_keep_going994.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after129.i, %list_grow_after187.i
  %storemerge995.i = phi i32 [ %list_extend_next.i, %list_grow_after187.i ], [ 0, %list_grow_after129.i ]
  %list_value_base_slot_base169.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot170.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base169.i, i64 %1
  %list_value_base171.i = load ptr, ptr %list_value_base_slot170.i, align 8
  %6 = sext i32 %storemerge995.i to i64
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
  %list_value_base_slot_base243.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot244.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base243.i, i64 %0
  %list_value_base245.i = load ptr, ptr %list_value_base_slot244.i, align 8
  %list_tag_base_slot_base247.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot248.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base247.i, i64 %0
  %list_tag_base249.i = load ptr, ptr %list_tag_base_slot248.i, align 8
  %list_value251.i = load double, ptr %list_value_base245.i, align 8
  %list_tag252.i = load i32, ptr %list_tag_base249.i, align 4
  switch i32 %list_tag252.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 7, label %print_tuple.i
    i32 6, label %print_dict.i
    i32 4, label %print_after.i
  ]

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
  %7 = sext i32 %list_len180.i to i64
  %list_value_ptr206.i = getelementptr inbounds double, ptr %list_value_base205.i, i64 %7
  %list_tag_base_slot_base207.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot208.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base207.i, i64 %0
  %list_tag_base209.i = load ptr, ptr %list_tag_base_slot208.i, align 8
  %list_tag_ptr210.i = getelementptr inbounds i32, ptr %list_tag_base209.i, i64 %7
  store double %list_value.i, ptr %list_value_ptr206.i, align 8
  store i32 %list_tag.i, ptr %list_tag_ptr210.i, align 4
  %list_len_inc211.i = add i32 %list_len180.i, 1
  store i32 %list_len_inc211.i, ptr %list_length_ptr179.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge995.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len167.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

print_bool.i:                                     ; preds = %list_extend_after.i
  %bool_true.i = fcmp ueq double %list_value251.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_list.i:                                     ; preds = %list_extend_after.i
  %putchar965.i = tail call i32 @putchar(i32 91)
  %list_len_id263.i = fptoui double %list_value251.i to i32
  %list_length_ptr_base264.i = load ptr, ptr @pyib_list_lengths, align 8
  %8 = sext i32 %list_len_id263.i to i64
  %list_length_ptr265.i = getelementptr inbounds i32, ptr %list_length_ptr_base264.i, i64 %8
  %list_len266.i = load i32, ptr %list_length_ptr265.i, align 4
  %print_list_keep_going998.not.i = icmp eq i32 %list_len266.i, 0
  br i1 %print_list_keep_going998.not.i, label %print_list_after.i, label %print_list_value.peel.i

print_list_value.peel.i:                          ; preds = %print_list.i
  %list_value_base_slot_base269.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot270.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base269.peel.i, i64 %8
  %list_value_base271.peel.i = load ptr, ptr %list_value_base_slot270.peel.i, align 8
  %list_value277.peel.i = load double, ptr %list_value_base271.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value277.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len266.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %list_extend_after.i
  %putchar962.i = tail call i32 @putchar(i32 40)
  %list_len_id280.i = fptoui double %list_value251.i to i32
  %list_length_ptr_base281.i = load ptr, ptr @pyib_list_lengths, align 8
  %9 = sext i32 %list_len_id280.i to i64
  %list_length_ptr282.i = getelementptr inbounds i32, ptr %list_length_ptr_base281.i, i64 %9
  %list_len283.i = load i32, ptr %list_length_ptr282.i, align 4
  %cond.i = icmp eq i32 %list_len283.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_value293.peel.i

print_list_value293.peel.i:                       ; preds = %print_tuple.i
  %list_value_base_slot_base296.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot297.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base296.peel.i, i64 %9
  %list_value_base298.peel.i = load ptr, ptr %list_value_base_slot297.peel.i, align 8
  %list_value304.peel.i = load double, ptr %list_value_base298.peel.i, align 8
  %print_inline_number_call306.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value304.peel.i)
  %cond1017.i = icmp eq i32 %list_len283.i, 1
  br i1 %cond1017.i, label %print_tuple_single_comma.i, label %print_list_body286.i

print_dict.i:                                     ; preds = %list_extend_after.i
  %putchar.i = tail call i32 @putchar(i32 123)
  unreachable

print_number.i:                                   ; preds = %list_extend_after.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value251.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_tuple_close.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %list_extend_after.i
  %list_value_base_slot_base348.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot349.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base348.i, i64 %0
  %list_value_base350.i = load ptr, ptr %list_value_base_slot349.i, align 8
  %list_value_ptr351.i = getelementptr inbounds nuw i8, ptr %list_value_base350.i, i64 16
  %list_tag_base_slot_base352.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot353.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base352.i, i64 %0
  %list_tag_base354.i = load ptr, ptr %list_tag_base_slot353.i, align 8
  %list_tag_ptr355.i = getelementptr inbounds nuw i8, ptr %list_tag_base354.i, i64 8
  %list_value356.i = load double, ptr %list_value_ptr351.i, align 8
  %list_tag357.i = load i32, ptr %list_tag_ptr355.i, align 4
  switch i32 %list_tag357.i, label %print_number373.i [
    i32 1, label %print_bool368.i
    i32 5, label %print_list370.i
    i32 7, label %print_tuple371.i
    i32 6, label %print_dict372.i
    i32 4, label %print_after374.i
  ]

print_true.i:                                     ; preds = %print_bool.i
  %puts969.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts968.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_value.peel.i, %print_list_body.i
  %storemerge966999.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_value.peel.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base269.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot270.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base269.i, i64 %8
  %list_value_base271.i = load ptr, ptr %list_value_base_slot270.i, align 8
  %10 = sext i32 %storemerge966999.i to i64
  %list_value_ptr272.i = getelementptr inbounds double, ptr %list_value_base271.i, i64 %10
  %list_value277.i = load double, ptr %list_value_ptr272.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value277.i)
  %print_list_next.i = add nuw i32 %storemerge966999.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len266.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_value.peel.i, %print_list.i
  %puts967.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.51)
  br label %print_after.i

print_list_body286.i:                             ; preds = %print_list_value293.peel.i, %print_list_body286.i
  %storemerge963997.i = phi i32 [ %print_list_next308.i, %print_list_body286.i ], [ 1, %print_list_value293.peel.i ]
  %print_list_comma_call294.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base296.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot297.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base296.i, i64 %9
  %list_value_base298.i = load ptr, ptr %list_value_base_slot297.i, align 8
  %11 = sext i32 %storemerge963997.i to i64
  %list_value_ptr299.i = getelementptr inbounds double, ptr %list_value_base298.i, i64 %11
  %list_value304.i = load double, ptr %list_value_ptr299.i, align 8
  %print_inline_number_call306.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value304.i)
  %print_list_next308.i = add nuw i32 %storemerge963997.i, 1
  %print_list_keep_going289.i = icmp ult i32 %print_list_next308.i, %list_len283.i
  br i1 %print_list_keep_going289.i, label %print_list_body286.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_value293.peel.i
  %putchar964.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body286.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.50)
  br label %print_after.i

print_bool368.i:                                  ; preds = %print_after.i
  %bool_true384.i = fcmp ueq double %list_value356.i, 0.000000e+00
  br i1 %bool_true384.i, label %print_false386.i, label %print_true385.i

print_list370.i:                                  ; preds = %print_after.i
  %putchar975.i = tail call i32 @putchar(i32 91)
  %list_len_id392.i = fptoui double %list_value356.i to i32
  %list_length_ptr_base393.i = load ptr, ptr @pyib_list_lengths, align 8
  %12 = sext i32 %list_len_id392.i to i64
  %list_length_ptr394.i = getelementptr inbounds i32, ptr %list_length_ptr_base393.i, i64 %12
  %list_len395.i = load i32, ptr %list_length_ptr394.i, align 4
  %print_list_keep_going4011002.not.i = icmp eq i32 %list_len395.i, 0
  br i1 %print_list_keep_going4011002.not.i, label %print_list_after399.i, label %print_list_value405.peel.i

print_list_value405.peel.i:                       ; preds = %print_list370.i
  %list_value_base_slot_base408.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot409.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base408.peel.i, i64 %12
  %list_value_base410.peel.i = load ptr, ptr %list_value_base_slot409.peel.i, align 8
  %list_value416.peel.i = load double, ptr %list_value_base410.peel.i, align 8
  %print_inline_number_call418.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value416.peel.i)
  %print_list_keep_going401.peel.not.i = icmp eq i32 %list_len395.i, 1
  br i1 %print_list_keep_going401.peel.not.i, label %print_list_after399.i, label %print_list_body398.i

print_tuple371.i:                                 ; preds = %print_after.i
  %putchar971.i = tail call i32 @putchar(i32 40)
  %list_len_id423.i = fptoui double %list_value356.i to i32
  %list_length_ptr_base424.i = load ptr, ptr @pyib_list_lengths, align 8
  %13 = sext i32 %list_len_id423.i to i64
  %list_length_ptr425.i = getelementptr inbounds i32, ptr %list_length_ptr_base424.i, i64 %13
  %list_len426.i = load i32, ptr %list_length_ptr425.i, align 4
  %cond1018.i = icmp eq i32 %list_len426.i, 0
  br i1 %cond1018.i, label %print_tuple_close453.i, label %print_list_value436.peel.i

print_list_value436.peel.i:                       ; preds = %print_tuple371.i
  %list_value_base_slot_base439.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot440.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base439.peel.i, i64 %13
  %list_value_base441.peel.i = load ptr, ptr %list_value_base_slot440.peel.i, align 8
  %list_value447.peel.i = load double, ptr %list_value_base441.peel.i, align 8
  %print_inline_number_call449.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value447.peel.i)
  %cond1019.i = icmp eq i32 %list_len426.i, 1
  br i1 %cond1019.i, label %print_tuple_single_comma452.i, label %print_list_body429.i

print_dict372.i:                                  ; preds = %print_after.i
  %putchar970.i = tail call i32 @putchar(i32 123)
  unreachable

print_number373.i:                                ; preds = %print_after.i
  %print_number_call500.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value356.i)
  br label %print_after374.i

print_after374.i:                                 ; preds = %print_tuple_close453.i, %print_list_after399.i, %print_false386.i, %print_true385.i, %print_number373.i, %print_after.i
  %list_value_base_slot_base544.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot545.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base544.i, i64 %0
  %list_value_base546.i = load ptr, ptr %list_value_base_slot545.i, align 8
  %list_value_ptr547.i = getelementptr inbounds nuw i8, ptr %list_value_base546.i, i64 8
  %list_tag_base_slot_base548.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot549.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base548.i, i64 %0
  %list_tag_base550.i = load ptr, ptr %list_tag_base_slot549.i, align 8
  %list_tag_ptr551.i = getelementptr inbounds nuw i8, ptr %list_tag_base550.i, i64 4
  store double 9.900000e+01, ptr %list_value_ptr547.i, align 8
  store i32 0, ptr %list_tag_ptr551.i, align 4
  %list_value_base578.i = load ptr, ptr %list_value_base_slot545.i, align 8
  %list_tag_base582.i = load ptr, ptr %list_tag_base_slot549.i, align 8
  %list_value584.i = load double, ptr %list_value_base578.i, align 8
  %list_value_ptr617.i = getelementptr inbounds nuw i8, ptr %list_value_base578.i, i64 8
  %list_value622.i = load double, ptr %list_value_ptr617.i, align 8
  %fadd.i = fadd double %list_value584.i, %list_value622.i
  %list_value_ptr677.i = getelementptr inbounds nuw i8, ptr %list_value_base578.i, i64 24
  %list_tag_ptr681.i = getelementptr inbounds nuw i8, ptr %list_tag_base582.i, i64 12
  store double %fadd.i, ptr %list_value_ptr677.i, align 8
  store i32 0, ptr %list_tag_ptr681.i, align 4
  %list_length_ptr_base695.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr696.i = getelementptr inbounds i32, ptr %list_length_ptr_base695.i, i64 %0
  %list_len697.i = load i32, ptr %list_length_ptr696.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len697.i to double
  %iter_has_next_pos1009.not.i = icmp eq i32 %list_len697.i, 0
  br i1 %iter_has_next_pos1009.not.i, label %py_main.exit, label %for64_yield.i

print_true385.i:                                  ; preds = %print_bool368.i
  %puts979.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after374.i

print_false386.i:                                 ; preds = %print_bool368.i
  %puts978.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after374.i

print_list_body398.i:                             ; preds = %print_list_value405.peel.i, %print_list_body398.i
  %storemerge9761003.i = phi i32 [ %print_list_next420.i, %print_list_body398.i ], [ 1, %print_list_value405.peel.i ]
  %print_list_comma_call406.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base408.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot409.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base408.i, i64 %12
  %list_value_base410.i = load ptr, ptr %list_value_base_slot409.i, align 8
  %14 = sext i32 %storemerge9761003.i to i64
  %list_value_ptr411.i = getelementptr inbounds double, ptr %list_value_base410.i, i64 %14
  %list_value416.i = load double, ptr %list_value_ptr411.i, align 8
  %print_inline_number_call418.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value416.i)
  %print_list_next420.i = add nuw i32 %storemerge9761003.i, 1
  %print_list_keep_going401.i = icmp ult i32 %print_list_next420.i, %list_len395.i
  br i1 %print_list_keep_going401.i, label %print_list_body398.i, label %print_list_after399.i, !llvm.loop !3

print_list_after399.i:                            ; preds = %print_list_body398.i, %print_list_value405.peel.i, %print_list370.i
  %puts977.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.51)
  br label %print_after374.i

print_list_body429.i:                             ; preds = %print_list_value436.peel.i, %print_list_body429.i
  %storemerge9721001.i = phi i32 [ %print_list_next451.i, %print_list_body429.i ], [ 1, %print_list_value436.peel.i ]
  %print_list_comma_call437.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base439.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot440.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base439.i, i64 %13
  %list_value_base441.i = load ptr, ptr %list_value_base_slot440.i, align 8
  %15 = sext i32 %storemerge9721001.i to i64
  %list_value_ptr442.i = getelementptr inbounds double, ptr %list_value_base441.i, i64 %15
  %list_value447.i = load double, ptr %list_value_ptr442.i, align 8
  %print_inline_number_call449.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value447.i)
  %print_list_next451.i = add nuw i32 %storemerge9721001.i, 1
  %print_list_keep_going432.i = icmp ult i32 %print_list_next451.i, %list_len426.i
  br i1 %print_list_keep_going432.i, label %print_list_body429.i, label %print_tuple_close453.i, !llvm.loop !4

print_tuple_single_comma452.i:                    ; preds = %print_list_value436.peel.i
  %putchar973.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close453.i

print_tuple_close453.i:                           ; preds = %print_list_body429.i, %print_tuple_single_comma452.i, %print_tuple371.i
  %puts974.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.50)
  br label %print_after374.i

for64_yield.i:                                    ; preds = %print_after374.i, %print_after751.i
  %iter_next10081010.i = phi double [ %iter_next.i, %print_after751.i ], [ 0.000000e+00, %print_after374.i ]
  %iter_next.i = fadd double %iter_next10081010.i, 1.000000e+00
  %list_iter_index.i = fptoui double %iter_next10081010.i to i32
  %list_value_base_slot_base713.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot714.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base713.i, i64 %0
  %list_value_base715.i = load ptr, ptr %list_value_base_slot714.i, align 8
  %16 = sext i32 %list_iter_index.i to i64
  %list_value_ptr716.i = getelementptr inbounds double, ptr %list_value_base715.i, i64 %16
  %list_tag_base_slot_base717.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot718.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base717.i, i64 %0
  %list_tag_base719.i = load ptr, ptr %list_tag_base_slot718.i, align 8
  %list_tag_ptr720.i = getelementptr inbounds i32, ptr %list_tag_base719.i, i64 %16
  %list_value721.i = load double, ptr %list_value_ptr716.i, align 8
  %list_tag722.i = load i32, ptr %list_tag_ptr720.i, align 4
  switch i32 %list_tag722.i, label %print_number750.i [
    i32 1, label %print_bool745.i
    i32 5, label %print_list747.i
    i32 7, label %print_tuple748.i
    i32 6, label %print_dict749.i
    i32 4, label %print_after751.i
  ]

print_bool745.i:                                  ; preds = %for64_yield.i
  %bool_true761.i = fcmp ueq double %list_value721.i, 0.000000e+00
  br i1 %bool_true761.i, label %print_false763.i, label %print_true762.i

print_list747.i:                                  ; preds = %for64_yield.i
  %putchar987.i = tail call i32 @putchar(i32 91)
  %list_len_id769.i = fptoui double %list_value721.i to i32
  %list_length_ptr_base770.i = load ptr, ptr @pyib_list_lengths, align 8
  %17 = sext i32 %list_len_id769.i to i64
  %list_length_ptr771.i = getelementptr inbounds i32, ptr %list_length_ptr_base770.i, i64 %17
  %list_len772.i = load i32, ptr %list_length_ptr771.i, align 4
  %print_list_keep_going7781006.not.i = icmp eq i32 %list_len772.i, 0
  br i1 %print_list_keep_going7781006.not.i, label %print_list_after776.i, label %print_list_value782.peel.i

print_list_value782.peel.i:                       ; preds = %print_list747.i
  %list_value_base_slot_base785.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot786.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base785.peel.i, i64 %17
  %list_value_base787.peel.i = load ptr, ptr %list_value_base_slot786.peel.i, align 8
  %list_value793.peel.i = load double, ptr %list_value_base787.peel.i, align 8
  %print_inline_number_call795.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value793.peel.i)
  %print_list_keep_going778.peel.not.i = icmp eq i32 %list_len772.i, 1
  br i1 %print_list_keep_going778.peel.not.i, label %print_list_after776.i, label %print_list_body775.i

print_tuple748.i:                                 ; preds = %for64_yield.i
  %putchar983.i = tail call i32 @putchar(i32 40)
  %list_len_id800.i = fptoui double %list_value721.i to i32
  %list_length_ptr_base801.i = load ptr, ptr @pyib_list_lengths, align 8
  %18 = sext i32 %list_len_id800.i to i64
  %list_length_ptr802.i = getelementptr inbounds i32, ptr %list_length_ptr_base801.i, i64 %18
  %list_len803.i = load i32, ptr %list_length_ptr802.i, align 4
  %cond1020.i = icmp eq i32 %list_len803.i, 0
  br i1 %cond1020.i, label %print_tuple_close830.i, label %print_list_value813.peel.i

print_list_value813.peel.i:                       ; preds = %print_tuple748.i
  %list_value_base_slot_base816.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot817.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base816.peel.i, i64 %18
  %list_value_base818.peel.i = load ptr, ptr %list_value_base_slot817.peel.i, align 8
  %list_value824.peel.i = load double, ptr %list_value_base818.peel.i, align 8
  %print_inline_number_call826.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value824.peel.i)
  %cond1021.i = icmp eq i32 %list_len803.i, 1
  br i1 %cond1021.i, label %print_tuple_single_comma829.i, label %print_list_body806.i

print_dict749.i:                                  ; preds = %for64_yield.i
  %putchar982.i = tail call i32 @putchar(i32 123)
  unreachable

print_number750.i:                                ; preds = %for64_yield.i
  %print_number_call877.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value721.i)
  br label %print_after751.i

print_after751.i:                                 ; preds = %print_tuple_close830.i, %print_list_after776.i, %print_false763.i, %print_true762.i, %print_number750.i, %for64_yield.i
  %iter_has_next_pos.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next_pos.i, label %for64_yield.i, label %py_main.exit

print_true762.i:                                  ; preds = %print_bool745.i
  %puts991.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after751.i

print_false763.i:                                 ; preds = %print_bool745.i
  %puts990.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after751.i

print_list_body775.i:                             ; preds = %print_list_value782.peel.i, %print_list_body775.i
  %storemerge9881007.i = phi i32 [ %print_list_next797.i, %print_list_body775.i ], [ 1, %print_list_value782.peel.i ]
  %print_list_comma_call783.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base785.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot786.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base785.i, i64 %17
  %list_value_base787.i = load ptr, ptr %list_value_base_slot786.i, align 8
  %19 = sext i32 %storemerge9881007.i to i64
  %list_value_ptr788.i = getelementptr inbounds double, ptr %list_value_base787.i, i64 %19
  %list_value793.i = load double, ptr %list_value_ptr788.i, align 8
  %print_inline_number_call795.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value793.i)
  %print_list_next797.i = add nuw i32 %storemerge9881007.i, 1
  %print_list_keep_going778.i = icmp ult i32 %print_list_next797.i, %list_len772.i
  br i1 %print_list_keep_going778.i, label %print_list_body775.i, label %print_list_after776.i, !llvm.loop !5

print_list_after776.i:                            ; preds = %print_list_body775.i, %print_list_value782.peel.i, %print_list747.i
  %puts989.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.51)
  br label %print_after751.i

print_list_body806.i:                             ; preds = %print_list_value813.peel.i, %print_list_body806.i
  %storemerge9841005.i = phi i32 [ %print_list_next828.i, %print_list_body806.i ], [ 1, %print_list_value813.peel.i ]
  %print_list_comma_call814.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base816.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot817.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base816.i, i64 %18
  %list_value_base818.i = load ptr, ptr %list_value_base_slot817.i, align 8
  %20 = sext i32 %storemerge9841005.i to i64
  %list_value_ptr819.i = getelementptr inbounds double, ptr %list_value_base818.i, i64 %20
  %list_value824.i = load double, ptr %list_value_ptr819.i, align 8
  %print_inline_number_call826.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value824.i)
  %print_list_next828.i = add nuw i32 %storemerge9841005.i, 1
  %print_list_keep_going809.i = icmp ult i32 %print_list_next828.i, %list_len803.i
  br i1 %print_list_keep_going809.i, label %print_list_body806.i, label %print_tuple_close830.i, !llvm.loop !6

print_tuple_single_comma829.i:                    ; preds = %print_list_value813.peel.i
  %putchar985.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close830.i

print_tuple_close830.i:                           ; preds = %print_list_body806.i, %print_tuple_single_comma829.i, %print_tuple748.i
  %puts986.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.50)
  br label %print_after751.i

py_main.exit:                                     ; preds = %print_after751.i, %print_after374.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
