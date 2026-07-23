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
@list_comma.35 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.36 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.46 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.56 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.57 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.58 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.59 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.60 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  store ptr @str.60, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str.59, ptr %string_init_ptr_slot1, align 8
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
  %list_extend_keep_going1014.not.i = icmp eq i32 %list_len167.i, 0
  br i1 %list_extend_keep_going1014.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after129.i, %list_grow_after187.i
  %storemerge1015.i = phi i32 [ %list_extend_next.i, %list_grow_after187.i ], [ 0, %list_grow_after129.i ]
  %list_value_base_slot_base169.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot170.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base169.i, i64 %1
  %list_value_base171.i = load ptr, ptr %list_value_base_slot170.i, align 8
  %6 = sext i32 %storemerge1015.i to i64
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
    i32 4, label %print_string.i
    i32 10, label %print_none.i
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
  %list_extend_next.i = add nuw i32 %storemerge1015.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len167.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

print_bool.i:                                     ; preds = %list_extend_after.i
  %bool_true.i = fcmp ueq double %list_value251.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_string.i:                                   ; preds = %list_extend_after.i
  %string_id.i = fptoui double %list_value251.i to i32
  %string_ptrs_base.i = load ptr, ptr @pyib_string_ptrs, align 8
  %8 = sext i32 %string_id.i to i64
  %string_ptr_slot.i = getelementptr inbounds ptr, ptr %string_ptrs_base.i, i64 %8
  %string_ptr.i = load ptr, ptr %string_ptr_slot.i, align 8
  %puts976.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr.i)
  br label %print_after.i

print_list.i:                                     ; preds = %list_extend_after.i
  %putchar981.i = tail call i32 @putchar(i32 91)
  %list_len_id263.i = fptoui double %list_value251.i to i32
  %list_length_ptr_base264.i = load ptr, ptr @pyib_list_lengths, align 8
  %9 = sext i32 %list_len_id263.i to i64
  %list_length_ptr265.i = getelementptr inbounds i32, ptr %list_length_ptr_base264.i, i64 %9
  %list_len266.i = load i32, ptr %list_length_ptr265.i, align 4
  %print_list_keep_going1018.not.i = icmp eq i32 %list_len266.i, 0
  br i1 %print_list_keep_going1018.not.i, label %print_list_after.i, label %print_list_value.peel.i

print_list_value.peel.i:                          ; preds = %print_list.i
  %list_value_base_slot_base269.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot270.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base269.peel.i, i64 %9
  %list_value_base271.peel.i = load ptr, ptr %list_value_base_slot270.peel.i, align 8
  %list_value277.peel.i = load double, ptr %list_value_base271.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value277.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len266.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %list_extend_after.i
  %putchar977.i = tail call i32 @putchar(i32 40)
  %list_len_id280.i = fptoui double %list_value251.i to i32
  %list_length_ptr_base281.i = load ptr, ptr @pyib_list_lengths, align 8
  %10 = sext i32 %list_len_id280.i to i64
  %list_length_ptr282.i = getelementptr inbounds i32, ptr %list_length_ptr_base281.i, i64 %10
  %list_len283.i = load i32, ptr %list_length_ptr282.i, align 4
  %cond.i = icmp eq i32 %list_len283.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_value293.peel.i

print_list_value293.peel.i:                       ; preds = %print_tuple.i
  %list_value_base_slot_base296.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot297.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base296.peel.i, i64 %10
  %list_value_base298.peel.i = load ptr, ptr %list_value_base_slot297.peel.i, align 8
  %list_value304.peel.i = load double, ptr %list_value_base298.peel.i, align 8
  %print_inline_number_call306.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value304.peel.i)
  %cond1037.i = icmp eq i32 %list_len283.i, 1
  br i1 %cond1037.i, label %print_tuple_single_comma.i, label %print_list_body286.i

print_dict.i:                                     ; preds = %list_extend_after.i
  %putchar.i = tail call i32 @putchar(i32 123)
  unreachable

print_none.i:                                     ; preds = %list_extend_after.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after.i

print_number.i:                                   ; preds = %list_extend_after.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.46, double %list_value251.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_tuple_close.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %print_none.i, %print_string.i
  %list_value_base_slot_base348.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot349.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base348.i, i64 %0
  %list_value_base350.i = load ptr, ptr %list_value_base_slot349.i, align 8
  %list_value_ptr351.i = getelementptr inbounds double, ptr %list_value_base350.i, i64 2
  %list_tag_base_slot_base352.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot353.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base352.i, i64 %0
  %list_tag_base354.i = load ptr, ptr %list_tag_base_slot353.i, align 8
  %list_tag_ptr355.i = getelementptr inbounds i32, ptr %list_tag_base354.i, i64 2
  %list_value356.i = load double, ptr %list_value_ptr351.i, align 8
  %list_tag357.i = load i32, ptr %list_tag_ptr355.i, align 4
  switch i32 %list_tag357.i, label %print_number374.i [
    i32 1, label %print_bool368.i
    i32 5, label %print_list370.i
    i32 7, label %print_tuple371.i
    i32 6, label %print_dict372.i
    i32 4, label %print_string369.i
    i32 10, label %print_none373.i
  ]

print_true.i:                                     ; preds = %print_bool.i
  %puts985.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.60)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts984.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.59)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_value.peel.i, %print_list_body.i
  %storemerge9821019.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_value.peel.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base269.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot270.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base269.i, i64 %9
  %list_value_base271.i = load ptr, ptr %list_value_base_slot270.i, align 8
  %11 = sext i32 %storemerge9821019.i to i64
  %list_value_ptr272.i = getelementptr inbounds double, ptr %list_value_base271.i, i64 %11
  %list_value277.i = load double, ptr %list_value_ptr272.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value277.i)
  %print_list_next.i = add nuw i32 %storemerge9821019.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len266.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_value.peel.i, %print_list.i
  %puts983.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.58)
  br label %print_after.i

print_list_body286.i:                             ; preds = %print_list_value293.peel.i, %print_list_body286.i
  %storemerge9781017.i = phi i32 [ %print_list_next308.i, %print_list_body286.i ], [ 1, %print_list_value293.peel.i ]
  %print_list_comma_call294.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base296.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot297.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base296.i, i64 %10
  %list_value_base298.i = load ptr, ptr %list_value_base_slot297.i, align 8
  %12 = sext i32 %storemerge9781017.i to i64
  %list_value_ptr299.i = getelementptr inbounds double, ptr %list_value_base298.i, i64 %12
  %list_value304.i = load double, ptr %list_value_ptr299.i, align 8
  %print_inline_number_call306.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value304.i)
  %print_list_next308.i = add nuw i32 %storemerge9781017.i, 1
  %print_list_keep_going289.i = icmp ult i32 %print_list_next308.i, %list_len283.i
  br i1 %print_list_keep_going289.i, label %print_list_body286.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_value293.peel.i
  %putchar979.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body286.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts980.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.57)
  br label %print_after.i

print_bool368.i:                                  ; preds = %print_after.i
  %bool_true387.i = fcmp ueq double %list_value356.i, 0.000000e+00
  br i1 %bool_true387.i, label %print_false389.i, label %print_true388.i

print_string369.i:                                ; preds = %print_after.i
  %string_id392.i = fptoui double %list_value356.i to i32
  %string_ptrs_base393.i = load ptr, ptr @pyib_string_ptrs, align 8
  %13 = sext i32 %string_id392.i to i64
  %string_ptr_slot394.i = getelementptr inbounds ptr, ptr %string_ptrs_base393.i, i64 %13
  %string_ptr395.i = load ptr, ptr %string_ptr_slot394.i, align 8
  %puts987.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr395.i)
  br label %print_after375.i

print_list370.i:                                  ; preds = %print_after.i
  %putchar993.i = tail call i32 @putchar(i32 91)
  %list_len_id398.i = fptoui double %list_value356.i to i32
  %list_length_ptr_base399.i = load ptr, ptr @pyib_list_lengths, align 8
  %14 = sext i32 %list_len_id398.i to i64
  %list_length_ptr400.i = getelementptr inbounds i32, ptr %list_length_ptr_base399.i, i64 %14
  %list_len401.i = load i32, ptr %list_length_ptr400.i, align 4
  %print_list_keep_going4071022.not.i = icmp eq i32 %list_len401.i, 0
  br i1 %print_list_keep_going4071022.not.i, label %print_list_after405.i, label %print_list_value411.peel.i

print_list_value411.peel.i:                       ; preds = %print_list370.i
  %list_value_base_slot_base414.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot415.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base414.peel.i, i64 %14
  %list_value_base416.peel.i = load ptr, ptr %list_value_base_slot415.peel.i, align 8
  %list_value422.peel.i = load double, ptr %list_value_base416.peel.i, align 8
  %print_inline_number_call424.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value422.peel.i)
  %print_list_keep_going407.peel.not.i = icmp eq i32 %list_len401.i, 1
  br i1 %print_list_keep_going407.peel.not.i, label %print_list_after405.i, label %print_list_body404.i

print_tuple371.i:                                 ; preds = %print_after.i
  %putchar989.i = tail call i32 @putchar(i32 40)
  %list_len_id429.i = fptoui double %list_value356.i to i32
  %list_length_ptr_base430.i = load ptr, ptr @pyib_list_lengths, align 8
  %15 = sext i32 %list_len_id429.i to i64
  %list_length_ptr431.i = getelementptr inbounds i32, ptr %list_length_ptr_base430.i, i64 %15
  %list_len432.i = load i32, ptr %list_length_ptr431.i, align 4
  %cond1038.i = icmp eq i32 %list_len432.i, 0
  br i1 %cond1038.i, label %print_tuple_close459.i, label %print_list_value442.peel.i

print_list_value442.peel.i:                       ; preds = %print_tuple371.i
  %list_value_base_slot_base445.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot446.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base445.peel.i, i64 %15
  %list_value_base447.peel.i = load ptr, ptr %list_value_base_slot446.peel.i, align 8
  %list_value453.peel.i = load double, ptr %list_value_base447.peel.i, align 8
  %print_inline_number_call455.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value453.peel.i)
  %cond1039.i = icmp eq i32 %list_len432.i, 1
  br i1 %cond1039.i, label %print_tuple_single_comma458.i, label %print_list_body435.i

print_dict372.i:                                  ; preds = %print_after.i
  %putchar988.i = tail call i32 @putchar(i32 123)
  unreachable

print_none373.i:                                  ; preds = %print_after.i
  %puts986.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after375.i

print_number374.i:                                ; preds = %print_after.i
  %print_number_call507.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.46, double %list_value356.i)
  br label %print_after375.i

print_after375.i:                                 ; preds = %print_tuple_close459.i, %print_list_after405.i, %print_false389.i, %print_true388.i, %print_number374.i, %print_none373.i, %print_string369.i
  %list_value_base_slot_base551.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot552.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base551.i, i64 %0
  %list_value_base553.i = load ptr, ptr %list_value_base_slot552.i, align 8
  %list_value_ptr554.i = getelementptr inbounds double, ptr %list_value_base553.i, i64 1
  %list_tag_base_slot_base555.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot556.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base555.i, i64 %0
  %list_tag_base557.i = load ptr, ptr %list_tag_base_slot556.i, align 8
  %list_tag_ptr558.i = getelementptr inbounds i32, ptr %list_tag_base557.i, i64 1
  store double 9.900000e+01, ptr %list_value_ptr554.i, align 8
  store i32 0, ptr %list_tag_ptr558.i, align 4
  %list_value_base585.i = load ptr, ptr %list_value_base_slot552.i, align 8
  %list_tag_base589.i = load ptr, ptr %list_tag_base_slot556.i, align 8
  %list_value591.i = load double, ptr %list_value_base585.i, align 8
  %list_value_ptr624.i = getelementptr inbounds double, ptr %list_value_base585.i, i64 1
  %list_value629.i = load double, ptr %list_value_ptr624.i, align 8
  %fadd.i = fadd double %list_value591.i, %list_value629.i
  %list_value_ptr684.i = getelementptr inbounds double, ptr %list_value_base585.i, i64 3
  %list_tag_ptr688.i = getelementptr inbounds i32, ptr %list_tag_base589.i, i64 3
  store double %fadd.i, ptr %list_value_ptr684.i, align 8
  store i32 0, ptr %list_tag_ptr688.i, align 4
  %list_length_ptr_base702.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr703.i = getelementptr inbounds i32, ptr %list_length_ptr_base702.i, i64 %0
  %list_len704.i = load i32, ptr %list_length_ptr703.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len704.i to double
  %iter_has_next_pos1029.not.i = icmp eq i32 %list_len704.i, 0
  br i1 %iter_has_next_pos1029.not.i, label %py_main.exit, label %for132_yield.i

print_true388.i:                                  ; preds = %print_bool368.i
  %puts997.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.60)
  br label %print_after375.i

print_false389.i:                                 ; preds = %print_bool368.i
  %puts996.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.59)
  br label %print_after375.i

print_list_body404.i:                             ; preds = %print_list_value411.peel.i, %print_list_body404.i
  %storemerge9941023.i = phi i32 [ %print_list_next426.i, %print_list_body404.i ], [ 1, %print_list_value411.peel.i ]
  %print_list_comma_call412.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base414.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot415.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base414.i, i64 %14
  %list_value_base416.i = load ptr, ptr %list_value_base_slot415.i, align 8
  %16 = sext i32 %storemerge9941023.i to i64
  %list_value_ptr417.i = getelementptr inbounds double, ptr %list_value_base416.i, i64 %16
  %list_value422.i = load double, ptr %list_value_ptr417.i, align 8
  %print_inline_number_call424.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value422.i)
  %print_list_next426.i = add nuw i32 %storemerge9941023.i, 1
  %print_list_keep_going407.i = icmp ult i32 %print_list_next426.i, %list_len401.i
  br i1 %print_list_keep_going407.i, label %print_list_body404.i, label %print_list_after405.i, !llvm.loop !3

print_list_after405.i:                            ; preds = %print_list_body404.i, %print_list_value411.peel.i, %print_list370.i
  %puts995.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.58)
  br label %print_after375.i

print_list_body435.i:                             ; preds = %print_list_value442.peel.i, %print_list_body435.i
  %storemerge9901021.i = phi i32 [ %print_list_next457.i, %print_list_body435.i ], [ 1, %print_list_value442.peel.i ]
  %print_list_comma_call443.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base445.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot446.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base445.i, i64 %15
  %list_value_base447.i = load ptr, ptr %list_value_base_slot446.i, align 8
  %17 = sext i32 %storemerge9901021.i to i64
  %list_value_ptr448.i = getelementptr inbounds double, ptr %list_value_base447.i, i64 %17
  %list_value453.i = load double, ptr %list_value_ptr448.i, align 8
  %print_inline_number_call455.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value453.i)
  %print_list_next457.i = add nuw i32 %storemerge9901021.i, 1
  %print_list_keep_going438.i = icmp ult i32 %print_list_next457.i, %list_len432.i
  br i1 %print_list_keep_going438.i, label %print_list_body435.i, label %print_tuple_close459.i, !llvm.loop !4

print_tuple_single_comma458.i:                    ; preds = %print_list_value442.peel.i
  %putchar991.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close459.i

print_tuple_close459.i:                           ; preds = %print_list_body435.i, %print_tuple_single_comma458.i, %print_tuple371.i
  %puts992.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.57)
  br label %print_after375.i

for132_yield.i:                                   ; preds = %print_after375.i, %print_after759.i
  %iter_next10281030.i = phi double [ %iter_next.i, %print_after759.i ], [ 0.000000e+00, %print_after375.i ]
  %iter_next.i = fadd double %iter_next10281030.i, 1.000000e+00
  %container_iter_index.i = fptoui double %iter_next10281030.i to i32
  %list_value_base_slot_base720.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot721.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base720.i, i64 %0
  %list_value_base722.i = load ptr, ptr %list_value_base_slot721.i, align 8
  %18 = sext i32 %container_iter_index.i to i64
  %list_value_ptr723.i = getelementptr inbounds double, ptr %list_value_base722.i, i64 %18
  %list_tag_base_slot_base724.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot725.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base724.i, i64 %0
  %list_tag_base726.i = load ptr, ptr %list_tag_base_slot725.i, align 8
  %list_tag_ptr727.i = getelementptr inbounds i32, ptr %list_tag_base726.i, i64 %18
  %list_value728.i = load double, ptr %list_value_ptr723.i, align 8
  %list_tag729.i = load i32, ptr %list_tag_ptr727.i, align 4
  switch i32 %list_tag729.i, label %print_number758.i [
    i32 1, label %print_bool752.i
    i32 5, label %print_list754.i
    i32 7, label %print_tuple755.i
    i32 6, label %print_dict756.i
    i32 4, label %print_string753.i
    i32 10, label %print_none757.i
  ]

print_bool752.i:                                  ; preds = %for132_yield.i
  %bool_true771.i = fcmp ueq double %list_value728.i, 0.000000e+00
  br i1 %bool_true771.i, label %print_false773.i, label %print_true772.i

print_string753.i:                                ; preds = %for132_yield.i
  %string_id776.i = fptoui double %list_value728.i to i32
  %string_ptrs_base777.i = load ptr, ptr @pyib_string_ptrs, align 8
  %19 = sext i32 %string_id776.i to i64
  %string_ptr_slot778.i = getelementptr inbounds ptr, ptr %string_ptrs_base777.i, i64 %19
  %string_ptr779.i = load ptr, ptr %string_ptr_slot778.i, align 8
  %puts1001.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr779.i)
  br label %print_after759.i

print_list754.i:                                  ; preds = %for132_yield.i
  %putchar1007.i = tail call i32 @putchar(i32 91)
  %list_len_id782.i = fptoui double %list_value728.i to i32
  %list_length_ptr_base783.i = load ptr, ptr @pyib_list_lengths, align 8
  %20 = sext i32 %list_len_id782.i to i64
  %list_length_ptr784.i = getelementptr inbounds i32, ptr %list_length_ptr_base783.i, i64 %20
  %list_len785.i = load i32, ptr %list_length_ptr784.i, align 4
  %print_list_keep_going7911026.not.i = icmp eq i32 %list_len785.i, 0
  br i1 %print_list_keep_going7911026.not.i, label %print_list_after789.i, label %print_list_value795.peel.i

print_list_value795.peel.i:                       ; preds = %print_list754.i
  %list_value_base_slot_base798.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot799.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base798.peel.i, i64 %20
  %list_value_base800.peel.i = load ptr, ptr %list_value_base_slot799.peel.i, align 8
  %list_value806.peel.i = load double, ptr %list_value_base800.peel.i, align 8
  %print_inline_number_call808.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value806.peel.i)
  %print_list_keep_going791.peel.not.i = icmp eq i32 %list_len785.i, 1
  br i1 %print_list_keep_going791.peel.not.i, label %print_list_after789.i, label %print_list_body788.i

print_tuple755.i:                                 ; preds = %for132_yield.i
  %putchar1003.i = tail call i32 @putchar(i32 40)
  %list_len_id813.i = fptoui double %list_value728.i to i32
  %list_length_ptr_base814.i = load ptr, ptr @pyib_list_lengths, align 8
  %21 = sext i32 %list_len_id813.i to i64
  %list_length_ptr815.i = getelementptr inbounds i32, ptr %list_length_ptr_base814.i, i64 %21
  %list_len816.i = load i32, ptr %list_length_ptr815.i, align 4
  %cond1040.i = icmp eq i32 %list_len816.i, 0
  br i1 %cond1040.i, label %print_tuple_close843.i, label %print_list_value826.peel.i

print_list_value826.peel.i:                       ; preds = %print_tuple755.i
  %list_value_base_slot_base829.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot830.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base829.peel.i, i64 %21
  %list_value_base831.peel.i = load ptr, ptr %list_value_base_slot830.peel.i, align 8
  %list_value837.peel.i = load double, ptr %list_value_base831.peel.i, align 8
  %print_inline_number_call839.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value837.peel.i)
  %cond1041.i = icmp eq i32 %list_len816.i, 1
  br i1 %cond1041.i, label %print_tuple_single_comma842.i, label %print_list_body819.i

print_dict756.i:                                  ; preds = %for132_yield.i
  %putchar1002.i = tail call i32 @putchar(i32 123)
  unreachable

print_none757.i:                                  ; preds = %for132_yield.i
  %puts1000.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after759.i

print_number758.i:                                ; preds = %for132_yield.i
  %print_number_call891.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.46, double %list_value728.i)
  br label %print_after759.i

print_after759.i:                                 ; preds = %print_tuple_close843.i, %print_list_after789.i, %print_false773.i, %print_true772.i, %print_number758.i, %print_none757.i, %print_string753.i
  %iter_has_next_pos.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next_pos.i, label %for132_yield.i, label %py_main.exit

print_true772.i:                                  ; preds = %print_bool752.i
  %puts1011.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.60)
  br label %print_after759.i

print_false773.i:                                 ; preds = %print_bool752.i
  %puts1010.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.59)
  br label %print_after759.i

print_list_body788.i:                             ; preds = %print_list_value795.peel.i, %print_list_body788.i
  %storemerge10081027.i = phi i32 [ %print_list_next810.i, %print_list_body788.i ], [ 1, %print_list_value795.peel.i ]
  %print_list_comma_call796.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base798.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot799.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base798.i, i64 %20
  %list_value_base800.i = load ptr, ptr %list_value_base_slot799.i, align 8
  %22 = sext i32 %storemerge10081027.i to i64
  %list_value_ptr801.i = getelementptr inbounds double, ptr %list_value_base800.i, i64 %22
  %list_value806.i = load double, ptr %list_value_ptr801.i, align 8
  %print_inline_number_call808.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value806.i)
  %print_list_next810.i = add nuw i32 %storemerge10081027.i, 1
  %print_list_keep_going791.i = icmp ult i32 %print_list_next810.i, %list_len785.i
  br i1 %print_list_keep_going791.i, label %print_list_body788.i, label %print_list_after789.i, !llvm.loop !5

print_list_after789.i:                            ; preds = %print_list_body788.i, %print_list_value795.peel.i, %print_list754.i
  %puts1009.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.58)
  br label %print_after759.i

print_list_body819.i:                             ; preds = %print_list_value826.peel.i, %print_list_body819.i
  %storemerge10041025.i = phi i32 [ %print_list_next841.i, %print_list_body819.i ], [ 1, %print_list_value826.peel.i ]
  %print_list_comma_call827.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base829.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot830.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base829.i, i64 %21
  %list_value_base831.i = load ptr, ptr %list_value_base_slot830.i, align 8
  %23 = sext i32 %storemerge10041025.i to i64
  %list_value_ptr832.i = getelementptr inbounds double, ptr %list_value_base831.i, i64 %23
  %list_value837.i = load double, ptr %list_value_ptr832.i, align 8
  %print_inline_number_call839.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value837.i)
  %print_list_next841.i = add nuw i32 %storemerge10041025.i, 1
  %print_list_keep_going822.i = icmp ult i32 %print_list_next841.i, %list_len816.i
  br i1 %print_list_keep_going822.i, label %print_list_body819.i, label %print_tuple_close843.i, !llvm.loop !6

print_tuple_single_comma842.i:                    ; preds = %print_list_value826.peel.i
  %putchar1005.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close843.i

print_tuple_close843.i:                           ; preds = %print_list_body819.i, %print_tuple_single_comma842.i, %print_tuple755.i
  %puts1006.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.57)
  br label %print_after759.i

py_main.exit:                                     ; preds = %print_after759.i, %print_after375.i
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
