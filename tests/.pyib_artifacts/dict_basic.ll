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
@dict_comma.141 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.143 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.144 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.146 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.182 = private unnamed_addr constant [2 x i8] c"b\00", align 1
@str.183 = private unnamed_addr constant [2 x i8] c"a\00", align 1
@str.184 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.185 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.186 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.187 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.188 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  %list_table_old6.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new7.i = tail call ptr @realloc(ptr %list_table_old6.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new7.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old8.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9.i = tail call ptr @realloc(ptr %list_table_old8.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new9.i, ptr @pyib_list_lengths, align 8
  %list_table_old10.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new11.i = tail call ptr @realloc(ptr %list_table_old10.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new11.i, ptr @pyib_list_capacities, align 8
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
  %list_length_ptr_base12.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr13.i = getelementptr inbounds i32, ptr %list_length_ptr_base12.i, i64 %0
  %list_len.i = load i32, ptr %list_length_ptr13.i, align 4
  %list_capacity_ptr_base14.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr15.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base14.i, i64 %0
  %list_capacity.i = load i32, ptr %list_capacity_ptr15.i, align 4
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
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr15.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %list_table_grow_after.i
  %list_value_base_slot_base20.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot21.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base20.i, i64 %0
  %list_value_base.i = load ptr, ptr %list_value_base_slot21.i, align 8
  %1 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %1
  %list_tag_base_slot_base22.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot23.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base22.i, i64 %0
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot23.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %1
  store double 1.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr13.i, align 4
  %list_length_ptr_base25.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr26.i = getelementptr inbounds i32, ptr %list_length_ptr_base25.i, i64 %0
  %list_len27.i = load i32, ptr %list_length_ptr26.i, align 4
  %list_capacity_ptr_base29.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr30.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base29.i, i64 %0
  %list_capacity31.i = load i32, ptr %list_capacity_ptr30.i, align 4
  %list_needs_growth32.not.i = icmp ult i32 %list_len27.i, %list_capacity31.i
  br i1 %list_needs_growth32.not.i, label %list_grow_after34.i, label %list_grow33.i

list_grow33.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled35.i = shl i32 %list_capacity31.i, 1
  %list_required_capacity36.i = add i32 %list_len27.i, 1
  %list_new_capacity38.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled35.i, i32 %list_required_capacity36.i)
  %list_value_bytes39.i = shl i32 %list_new_capacity38.i, 3
  %list_tag_bytes40.i = shl i32 %list_new_capacity38.i, 2
  %old_list_values45.i = load ptr, ptr %list_value_base_slot21.i, align 8
  %old_list_tags46.i = load ptr, ptr %list_tag_base_slot23.i, align 8
  %new_list_values47.i = tail call ptr @realloc(ptr %old_list_values45.i, i32 %list_value_bytes39.i)
  %new_list_tags48.i = tail call ptr @realloc(ptr %old_list_tags46.i, i32 %list_tag_bytes40.i)
  store ptr %new_list_values47.i, ptr %list_value_base_slot21.i, align 8
  store ptr %new_list_tags48.i, ptr %list_tag_base_slot23.i, align 8
  store i32 %list_new_capacity38.i, ptr %list_capacity_ptr30.i, align 4
  br label %list_grow_after34.i

list_grow_after34.i:                              ; preds = %list_grow33.i, %list_grow_after.i
  %list_value_base_slot_base50.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot51.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base50.i, i64 %0
  %list_value_base52.i = load ptr, ptr %list_value_base_slot51.i, align 8
  %2 = sext i32 %list_len27.i to i64
  %list_value_ptr53.i = getelementptr inbounds double, ptr %list_value_base52.i, i64 %2
  %list_tag_base_slot_base54.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot55.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base54.i, i64 %0
  %list_tag_base56.i = load ptr, ptr %list_tag_base_slot55.i, align 8
  %list_tag_ptr57.i = getelementptr inbounds i32, ptr %list_tag_base56.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr53.i, align 8
  store i32 0, ptr %list_tag_ptr57.i, align 4
  %list_len_inc58.i = add i32 %list_len27.i, 1
  store i32 %list_len_inc58.i, ptr %list_length_ptr26.i, align 4
  %dict_id.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id.i = add i32 %dict_id.i, 1
  store i32 %next_dict_id.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not.i = icmp ult i32 %dict_id.i, %dict_table_capacity.i
  br i1 %dict_table_needs_growth.not.i, label %dict_table_grow_after.i, label %dict_table_grow.i

dict_table_grow.i:                                ; preds = %list_grow_after34.i
  %dict_table_is_empty.i = icmp eq i32 %dict_table_capacity.i, 0
  %dict_table_doubled.i = shl i32 %dict_table_capacity.i, 1
  %dict_table_new_capacity.i = select i1 %dict_table_is_empty.i, i32 256, i32 %dict_table_doubled.i
  %dict_table_ptr_bytes.i = shl i32 %dict_table_new_capacity.i, 3
  %dict_table_i32_bytes.i = shl i32 %dict_table_new_capacity.i, 2
  %dict_table_old.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new.i = tail call ptr @realloc(ptr %dict_table_old.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new.i, ptr @pyib_dict_key_values, align 8
  %dict_table_old76.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new77.i = tail call ptr @realloc(ptr %dict_table_old76.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new77.i, ptr @pyib_dict_key_tags, align 8
  %dict_table_old78.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new79.i = tail call ptr @realloc(ptr %dict_table_old78.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new79.i, ptr @pyib_dict_values, align 8
  %dict_table_old80.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new81.i = tail call ptr @realloc(ptr %dict_table_old80.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new81.i, ptr @pyib_dict_value_tags, align 8
  %dict_table_old82.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new83.i = tail call ptr @realloc(ptr %dict_table_old82.i, i32 %dict_table_i32_bytes.i)
  store ptr %dict_table_new83.i, ptr @pyib_dict_lengths, align 8
  %dict_table_old84.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new85.i = tail call ptr @realloc(ptr %dict_table_old84.i, i32 %dict_table_i32_bytes.i)
  store ptr %dict_table_new85.i, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity.i, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after.i

dict_table_grow_after.i:                          ; preds = %dict_table_grow.i, %list_grow_after34.i
  %dict_length_ptr_base.i = load ptr, ptr @pyib_dict_lengths, align 8
  %3 = sext i32 %dict_id.i to i64
  %dict_length_ptr.i = getelementptr inbounds i32, ptr %dict_length_ptr_base.i, i64 %3
  store i32 0, ptr %dict_length_ptr.i, align 4
  %dict_capacity_ptr_base.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base.i, i64 %3
  store i32 8, ptr %dict_capacity_ptr.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base.i, i64 %3
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot_base.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base.i, i64 %3
  store ptr %dict_key_tags_alloc.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot_base.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot.i = getelementptr inbounds ptr, ptr %dict_values_slot_base.i, i64 %3
  store ptr %dict_values_alloc.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot_base.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base.i, i64 %3
  store ptr %dict_value_tags_alloc.i, ptr %dict_value_tags_slot.i, align 8
  %list_value_base_slot_base86.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot87.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base86.i, i64 %0
  %list_value_base88.i = load ptr, ptr %list_value_base_slot87.i, align 8
  %list_tag_base_slot_base90.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot91.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base90.i, i64 %0
  %list_tag_base92.i = load ptr, ptr %list_tag_base_slot91.i, align 8
  %list_value.i = load double, ptr %list_value_base88.i, align 8
  %list_tag.i = load i32, ptr %list_tag_base92.i, align 4
  %dict_length_ptr_base94.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr95.i = getelementptr inbounds i32, ptr %dict_length_ptr_base94.i, i64 %3
  %dict_len.i = load i32, ptr %dict_length_ptr95.i, align 4
  %dict_find_keep_going2866.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going2866.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %dict_table_grow_after.i
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next28642868.i = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i, %dict_find_body.i ]
  %dict_find_next_result28652867.i = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result28652867.i, -1
  %4 = sext i32 %dict_find_next28642868.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %4
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %4
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, %list_tag.i
  %value_eq.i = fcmp oeq double %dict_key_value.i, %list_value.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next28642868.i, i32 %dict_find_next_result28652867.i
  %dict_find_next.i = add nuw i32 %dict_find_next28642868.i, 1
  %dict_find_keep_going.i = icmp ult i32 %dict_find_next.i, %dict_len.i
  br i1 %dict_find_keep_going.i, label %dict_find_body.i, label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i, %dict_table_grow_after.i
  %dict_find_next_result2865.lcssa.i = phi i32 [ -1, %dict_table_grow_after.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result2865.lcssa.i, -1
  %dict_capacity_ptr_base103.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr104.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base103.i, i64 %3
  %dict_capacity.i = load i32, ptr %dict_capacity_ptr104.i, align 4
  %dict_needs_growth.not.i = icmp ult i32 %dict_len.i, %dict_capacity.i
  br i1 %dict_needs_growth.not.i, label %dict_grow_after.i, label %dict_grow.i

dict_grow.i:                                      ; preds = %dict_find_after.i
  %dict_capacity_doubled.i = shl i32 %dict_capacity.i, 1
  %dict_value_bytes.i = shl i32 %dict_capacity.i, 4
  %dict_tag_bytes.i = shl i32 %dict_capacity.i, 3
  %dict_key_values.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_values113.i = tail call ptr @realloc(ptr %dict_key_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_key_values113.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags114.i = tail call ptr @realloc(ptr %dict_key_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_key_tags114.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values115.i = tail call ptr @realloc(ptr %dict_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_values115.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags116.i = tail call ptr @realloc(ptr %dict_value_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_value_tags116.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled.i, ptr %dict_capacity_ptr104.i, align 4
  br label %dict_grow_after.i

dict_grow_after.i:                                ; preds = %dict_grow.i, %dict_find_after.i
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result2865.lcssa.i
  %dict_key_values_slot_base117.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot118.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base117.i, i64 %3
  %dict_key_values_base119.i = load ptr, ptr %dict_key_values_slot118.i, align 8
  %5 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr120.i = getelementptr inbounds double, ptr %dict_key_values_base119.i, i64 %5
  store double %list_value.i, ptr %dict_key_value_ptr120.i, align 8
  %dict_key_tags_slot_base121.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot122.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base121.i, i64 %3
  %dict_key_tags_base123.i = load ptr, ptr %dict_key_tags_slot122.i, align 8
  %dict_key_tag_ptr124.i = getelementptr inbounds i32, ptr %dict_key_tags_base123.i, i64 %5
  store i32 %list_tag.i, ptr %dict_key_tag_ptr124.i, align 4
  %dict_values_slot_base125.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot126.i = getelementptr inbounds ptr, ptr %dict_values_slot_base125.i, i64 %3
  %dict_values_base.i = load ptr, ptr %dict_values_slot126.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %5
  store double 1.000000e+01, ptr %dict_value_ptr.i, align 8
  %dict_value_tags_slot_base127.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot128.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base127.i, i64 %3
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot128.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %5
  store i32 0, ptr %dict_value_tag_ptr.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr95.i, align 4
  %list_value_base_slot_base130.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot131.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base130.i, i64 %0
  %list_value_base132.i = load ptr, ptr %list_value_base_slot131.i, align 8
  %list_value_ptr133.i = getelementptr inbounds nuw i8, ptr %list_value_base132.i, i64 8
  %list_tag_base_slot_base134.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot135.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base134.i, i64 %0
  %list_tag_base136.i = load ptr, ptr %list_tag_base_slot135.i, align 8
  %list_tag_ptr137.i = getelementptr inbounds nuw i8, ptr %list_tag_base136.i, i64 4
  %list_value138.i = load double, ptr %list_value_ptr133.i, align 8
  %list_tag139.i = load i32, ptr %list_tag_ptr137.i, align 4
  %dict_length_ptr_base141.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr142.i = getelementptr inbounds i32, ptr %dict_length_ptr_base141.i, i64 %3
  %dict_len143.i = load i32, ptr %dict_length_ptr142.i, align 4
  %dict_find_keep_going1502872.not.i = icmp eq i32 %dict_len143.i, 0
  br i1 %dict_find_keep_going1502872.not.i, label %dict_find_after148.i, label %dict_find_body147.lr.ph.i

dict_find_body147.lr.ph.i:                        ; preds = %dict_grow_after.i
  %dict_key_values_base156.i = load ptr, ptr %dict_key_values_slot118.i, align 8
  %dict_key_tags_base161.i = load ptr, ptr %dict_key_tags_slot122.i, align 8
  br label %dict_find_body147.i

dict_find_body147.i:                              ; preds = %dict_find_body147.i, %dict_find_body147.lr.ph.i
  %dict_find_next17028702874.i = phi i32 [ 0, %dict_find_body147.lr.ph.i ], [ %dict_find_next170.i, %dict_find_body147.i ]
  %dict_find_next_result16828712873.i = phi i32 [ -1, %dict_find_body147.lr.ph.i ], [ %dict_find_next_result168.i, %dict_find_body147.i ]
  %dict_find_not_found_yet153.i = icmp eq i32 %dict_find_next_result16828712873.i, -1
  %6 = sext i32 %dict_find_next17028702874.i to i64
  %dict_key_value_ptr157.i = getelementptr inbounds double, ptr %dict_key_values_base156.i, i64 %6
  %dict_key_value158.i = load double, ptr %dict_key_value_ptr157.i, align 8
  %dict_key_tag_ptr162.i = getelementptr inbounds i32, ptr %dict_key_tags_base161.i, i64 %6
  %dict_key_tag163.i = load i32, ptr %dict_key_tag_ptr162.i, align 4
  %value_tag_eq164.i = icmp eq i32 %dict_key_tag163.i, %list_tag139.i
  %value_eq165.i = fcmp oeq double %dict_key_value158.i, %list_value138.i
  %runtime_eq166.i = and i1 %value_eq165.i, %value_tag_eq164.i
  %dict_find_should_store167.i = and i1 %dict_find_not_found_yet153.i, %runtime_eq166.i
  %dict_find_next_result168.i = select i1 %dict_find_should_store167.i, i32 %dict_find_next17028702874.i, i32 %dict_find_next_result16828712873.i
  %dict_find_next170.i = add nuw i32 %dict_find_next17028702874.i, 1
  %dict_find_keep_going150.i = icmp ult i32 %dict_find_next170.i, %dict_len143.i
  br i1 %dict_find_keep_going150.i, label %dict_find_body147.i, label %dict_find_after148.i

dict_find_after148.i:                             ; preds = %dict_find_body147.i, %dict_grow_after.i
  %dict_find_next_result1682871.lcssa.i = phi i32 [ -1, %dict_grow_after.i ], [ %dict_find_next_result168.i, %dict_find_body147.i ]
  %dict_not_found172.i = icmp eq i32 %dict_find_next_result1682871.lcssa.i, -1
  %dict_capacity_ptr_base173.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr174.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base173.i, i64 %3
  %dict_capacity175.i = load i32, ptr %dict_capacity_ptr174.i, align 4
  %dict_needs_growth176.not.i = icmp ult i32 %dict_len143.i, %dict_capacity175.i
  br i1 %dict_needs_growth176.not.i, label %dict_grow_after178.i, label %dict_grow177.i

dict_grow177.i:                                   ; preds = %dict_find_after148.i
  %dict_capacity_doubled179.i = shl i32 %dict_capacity175.i, 1
  %dict_value_bytes180.i = shl i32 %dict_capacity175.i, 4
  %dict_tag_bytes181.i = shl i32 %dict_capacity175.i, 3
  %dict_key_values190.i = load ptr, ptr %dict_key_values_slot118.i, align 8
  %dict_key_values191.i = tail call ptr @realloc(ptr %dict_key_values190.i, i32 %dict_value_bytes180.i)
  store ptr %dict_key_values191.i, ptr %dict_key_values_slot118.i, align 8
  %dict_key_tags192.i = load ptr, ptr %dict_key_tags_slot122.i, align 8
  %dict_key_tags193.i = tail call ptr @realloc(ptr %dict_key_tags192.i, i32 %dict_tag_bytes181.i)
  store ptr %dict_key_tags193.i, ptr %dict_key_tags_slot122.i, align 8
  %dict_values194.i = load ptr, ptr %dict_values_slot126.i, align 8
  %dict_values195.i = tail call ptr @realloc(ptr %dict_values194.i, i32 %dict_value_bytes180.i)
  store ptr %dict_values195.i, ptr %dict_values_slot126.i, align 8
  %dict_value_tags196.i = load ptr, ptr %dict_value_tags_slot128.i, align 8
  %dict_value_tags197.i = tail call ptr @realloc(ptr %dict_value_tags196.i, i32 %dict_tag_bytes181.i)
  store ptr %dict_value_tags197.i, ptr %dict_value_tags_slot128.i, align 8
  store i32 %dict_capacity_doubled179.i, ptr %dict_capacity_ptr174.i, align 4
  br label %dict_grow_after178.i

dict_grow_after178.i:                             ; preds = %dict_grow177.i, %dict_find_after148.i
  %dict_store_index198.i = select i1 %dict_not_found172.i, i32 %dict_len143.i, i32 %dict_find_next_result1682871.lcssa.i
  %dict_key_values_slot_base199.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot200.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base199.i, i64 %3
  %dict_key_values_base201.i = load ptr, ptr %dict_key_values_slot200.i, align 8
  %7 = sext i32 %dict_store_index198.i to i64
  %dict_key_value_ptr202.i = getelementptr inbounds double, ptr %dict_key_values_base201.i, i64 %7
  store double %list_value138.i, ptr %dict_key_value_ptr202.i, align 8
  %dict_key_tags_slot_base203.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot204.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base203.i, i64 %3
  %dict_key_tags_base205.i = load ptr, ptr %dict_key_tags_slot204.i, align 8
  %dict_key_tag_ptr206.i = getelementptr inbounds i32, ptr %dict_key_tags_base205.i, i64 %7
  store i32 %list_tag139.i, ptr %dict_key_tag_ptr206.i, align 4
  %dict_values_slot_base207.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot208.i = getelementptr inbounds ptr, ptr %dict_values_slot_base207.i, i64 %3
  %dict_values_base209.i = load ptr, ptr %dict_values_slot208.i, align 8
  %dict_value_ptr210.i = getelementptr inbounds double, ptr %dict_values_base209.i, i64 %7
  store double 2.000000e+01, ptr %dict_value_ptr210.i, align 8
  %dict_value_tags_slot_base211.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot212.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base211.i, i64 %3
  %dict_value_tags_base213.i = load ptr, ptr %dict_value_tags_slot212.i, align 8
  %dict_value_tag_ptr214.i = getelementptr inbounds i32, ptr %dict_value_tags_base213.i, i64 %7
  store i32 0, ptr %dict_value_tag_ptr214.i, align 4
  %dict_len_inc215.i = zext i1 %dict_not_found172.i to i32
  %dict_next_len216.i = add i32 %dict_len143.i, %dict_len_inc215.i
  store i32 %dict_next_len216.i, ptr %dict_length_ptr142.i, align 4
  %dict_length_ptr_base247.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr248.i = getelementptr inbounds i32, ptr %dict_length_ptr_base247.i, i64 %3
  %dict_len249.i = load i32, ptr %dict_length_ptr248.i, align 4
  %dict_find_keep_going2562879.not.i = icmp eq i32 %dict_len249.i, 0
  br i1 %dict_find_keep_going2562879.not.i, label %dict_find_after254.i, label %dict_find_body253.lr.ph.i

dict_find_body253.lr.ph.i:                        ; preds = %dict_grow_after178.i
  %dict_key_values_base262.i = load ptr, ptr %dict_key_values_slot200.i, align 8
  %dict_key_tags_base267.i = load ptr, ptr %dict_key_tags_slot204.i, align 8
  br label %dict_find_body253.i

dict_find_body253.i:                              ; preds = %dict_find_body253.i, %dict_find_body253.lr.ph.i
  %dict_find_next27628772881.i = phi i32 [ 0, %dict_find_body253.lr.ph.i ], [ %dict_find_next276.i, %dict_find_body253.i ]
  %dict_find_next_result27428782880.i = phi i32 [ -1, %dict_find_body253.lr.ph.i ], [ %dict_find_next_result274.i, %dict_find_body253.i ]
  %dict_find_not_found_yet259.i = icmp eq i32 %dict_find_next_result27428782880.i, -1
  %8 = sext i32 %dict_find_next27628772881.i to i64
  %dict_key_value_ptr263.i = getelementptr inbounds double, ptr %dict_key_values_base262.i, i64 %8
  %dict_key_value264.i = load double, ptr %dict_key_value_ptr263.i, align 8
  %dict_key_tag_ptr268.i = getelementptr inbounds i32, ptr %dict_key_tags_base267.i, i64 %8
  %dict_key_tag269.i = load i32, ptr %dict_key_tag_ptr268.i, align 4
  %value_tag_eq270.i = icmp eq i32 %dict_key_tag269.i, 0
  %value_eq271.i = fcmp oeq double %dict_key_value264.i, 1.000000e+00
  %runtime_eq272.i = and i1 %value_eq271.i, %value_tag_eq270.i
  %dict_find_should_store273.i = and i1 %dict_find_not_found_yet259.i, %runtime_eq272.i
  %dict_find_next_result274.i = select i1 %dict_find_should_store273.i, i32 %dict_find_next27628772881.i, i32 %dict_find_next_result27428782880.i
  %dict_find_next276.i = add nuw i32 %dict_find_next27628772881.i, 1
  %dict_find_keep_going256.i = icmp ult i32 %dict_find_next276.i, %dict_len249.i
  br i1 %dict_find_keep_going256.i, label %dict_find_body253.i, label %dict_find_after254.i

dict_find_after254.i:                             ; preds = %dict_find_body253.i, %dict_grow_after178.i
  %dict_find_next_result2742878.lcssa.i = phi i32 [ -1, %dict_grow_after178.i ], [ %dict_find_next_result274.i, %dict_find_body253.i ]
  %dict_values_base280.i = load ptr, ptr %dict_values_slot208.i, align 8
  %9 = sext i32 %dict_find_next_result2742878.lcssa.i to i64
  %dict_value_ptr281.i = getelementptr inbounds double, ptr %dict_values_base280.i, i64 %9
  %dict_value_tags_base284.i = load ptr, ptr %dict_value_tags_slot212.i, align 8
  %dict_value_tag_ptr285.i = getelementptr inbounds i32, ptr %dict_value_tags_base284.i, i64 %9
  %dict_value.i = load double, ptr %dict_value_ptr281.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr285.i, align 4
  switch i32 %dict_value_tag.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 7, label %print_tuple.i
    i32 6, label %print_dict.i
    i32 4, label %print_string.i
  ]

print_bool.i:                                     ; preds = %dict_find_after254.i
  %bool_true.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_string.i:                                   ; preds = %dict_find_after254.i
  %string_id.i = fptoui double %dict_value.i to i32
  switch i32 %string_id.i, label %print_after.i [
    i32 0, label %print_string_0.i
    i32 1, label %print_string_1.i
  ]

print_list.i:                                     ; preds = %dict_find_after254.i
  %putchar2784.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %dict_value.i to i32
  %list_length_ptr_base297.i = load ptr, ptr @pyib_list_lengths, align 8
  %10 = sext i32 %list_len_id.i to i64
  %list_length_ptr298.i = getelementptr inbounds i32, ptr %list_length_ptr_base297.i, i64 %10
  %list_len299.i = load i32, ptr %list_length_ptr298.i, align 4
  %print_list_keep_going2888.not.i = icmp eq i32 %list_len299.i, 0
  br i1 %print_list_keep_going2888.not.i, label %print_list_after.i, label %print_list_value.peel.i

print_list_value.peel.i:                          ; preds = %print_list.i
  %list_value_base_slot_base302.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot303.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base302.peel.i, i64 %10
  %list_value_base304.peel.i = load ptr, ptr %list_value_base_slot303.peel.i, align 8
  %list_value310.peel.i = load double, ptr %list_value_base304.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value310.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len299.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %dict_find_after254.i
  %putchar2780.i = tail call i32 @putchar(i32 40)
  %list_len_id313.i = fptoui double %dict_value.i to i32
  %list_length_ptr_base314.i = load ptr, ptr @pyib_list_lengths, align 8
  %11 = sext i32 %list_len_id313.i to i64
  %list_length_ptr315.i = getelementptr inbounds i32, ptr %list_length_ptr_base314.i, i64 %11
  %list_len316.i = load i32, ptr %list_length_ptr315.i, align 4
  %cond.i = icmp eq i32 %list_len316.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_value326.peel.i

print_list_value326.peel.i:                       ; preds = %print_tuple.i
  %list_value_base_slot_base329.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot330.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base329.peel.i, i64 %11
  %list_value_base331.peel.i = load ptr, ptr %list_value_base_slot330.peel.i, align 8
  %list_value337.peel.i = load double, ptr %list_value_base331.peel.i, align 8
  %print_inline_number_call339.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value337.peel.i)
  %cond3025.i = icmp eq i32 %list_len316.i, 1
  br i1 %cond3025.i, label %print_tuple_single_comma.i, label %print_list_body319.i

print_dict.i:                                     ; preds = %dict_find_after254.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id343.i = fptoui double %dict_value.i to i32
  %dict_length_ptr_base344.i = load ptr, ptr @pyib_dict_lengths, align 8
  %12 = sext i32 %dict_len_id343.i to i64
  %dict_length_ptr345.i = getelementptr inbounds i32, ptr %dict_length_ptr_base344.i, i64 %12
  %dict_len346.i = load i32, ptr %dict_length_ptr345.i, align 4
  %print_dict_keep_going2884.not.i = icmp eq i32 %dict_len346.i, 0
  br i1 %print_dict_keep_going2884.not.i, label %print_dict_after.i, label %print_dict_value.peel.i

print_dict_value.peel.i:                          ; preds = %print_dict.i
  %dict_key_values_slot_base348.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot349.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base348.peel.i, i64 %12
  %dict_key_values_base350.peel.i = load ptr, ptr %dict_key_values_slot349.peel.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base350.peel.i, align 8
  %dict_values_slot_base356.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot357.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base356.peel.i, i64 %12
  %dict_values_base358.peel.i = load ptr, ptr %dict_values_slot357.peel.i, align 8
  %print_dict_value360.peel.i = load double, ptr %dict_values_base358.peel.i, align 8
  %print_inline_number_call365.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call366.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value360.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len346.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_number.i:                                   ; preds = %dict_find_after254.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_dict_after.i, %print_tuple_close.i, %print_list_after.i, %print_string_1.i, %print_string_0.i, %print_false.i, %print_true.i, %print_number.i, %print_string.i
  %dict_length_ptr_base401.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr402.i = getelementptr inbounds i32, ptr %dict_length_ptr_base401.i, i64 %3
  %dict_len403.i = load i32, ptr %dict_length_ptr402.i, align 4
  %dict_find_keep_going4102892.not.i = icmp eq i32 %dict_len403.i, 0
  br i1 %dict_find_keep_going4102892.not.i, label %dict_find_after408.i, label %dict_find_body407.lr.ph.i

dict_find_body407.lr.ph.i:                        ; preds = %print_after.i
  %dict_key_values_slot_base414.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot415.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base414.i, i64 %3
  %dict_key_values_base416.i = load ptr, ptr %dict_key_values_slot415.i, align 8
  %dict_key_tags_slot_base419.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot420.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base419.i, i64 %3
  %dict_key_tags_base421.i = load ptr, ptr %dict_key_tags_slot420.i, align 8
  br label %dict_find_body407.i

print_true.i:                                     ; preds = %print_bool.i
  %puts2788.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts2787.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after.i

print_string_0.i:                                 ; preds = %print_string.i
  %puts2778.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after.i

print_string_1.i:                                 ; preds = %print_string.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_value.peel.i, %print_list_body.i
  %storemerge27852889.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_value.peel.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base302.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot303.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base302.i, i64 %10
  %list_value_base304.i = load ptr, ptr %list_value_base_slot303.i, align 8
  %13 = sext i32 %storemerge27852889.i to i64
  %list_value_ptr305.i = getelementptr inbounds double, ptr %list_value_base304.i, i64 %13
  %list_value310.i = load double, ptr %list_value_ptr305.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value310.i)
  %print_list_next.i = add nuw i32 %storemerge27852889.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len299.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_value.peel.i, %print_list.i
  %puts2786.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after.i

print_list_body319.i:                             ; preds = %print_list_value326.peel.i, %print_list_body319.i
  %storemerge27812887.i = phi i32 [ %print_list_next341.i, %print_list_body319.i ], [ 1, %print_list_value326.peel.i ]
  %print_list_comma_call327.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base329.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot330.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base329.i, i64 %11
  %list_value_base331.i = load ptr, ptr %list_value_base_slot330.i, align 8
  %14 = sext i32 %storemerge27812887.i to i64
  %list_value_ptr332.i = getelementptr inbounds double, ptr %list_value_base331.i, i64 %14
  %list_value337.i = load double, ptr %list_value_ptr332.i, align 8
  %print_inline_number_call339.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value337.i)
  %print_list_next341.i = add nuw i32 %storemerge27812887.i, 1
  %print_list_keep_going322.i = icmp ult i32 %print_list_next341.i, %list_len316.i
  br i1 %print_list_keep_going322.i, label %print_list_body319.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_value326.peel.i
  %putchar2782.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body319.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts2783.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_value.peel.i, %print_dict_body.i
  %storemerge2885.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_value.peel.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_slot_base348.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot349.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base348.i, i64 %12
  %dict_key_values_base350.i = load ptr, ptr %dict_key_values_slot349.i, align 8
  %15 = sext i32 %storemerge2885.i to i64
  %dict_key_value_ptr351.i = getelementptr inbounds double, ptr %dict_key_values_base350.i, i64 %15
  %print_dict_key.i = load double, ptr %dict_key_value_ptr351.i, align 8
  %dict_values_slot_base356.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot357.i = getelementptr inbounds ptr, ptr %dict_values_slot_base356.i, i64 %12
  %dict_values_base358.i = load ptr, ptr %dict_values_slot357.i, align 8
  %dict_value_ptr359.i = getelementptr inbounds double, ptr %dict_values_base358.i, i64 %15
  %print_dict_value360.i = load double, ptr %dict_value_ptr359.i, align 8
  %print_inline_number_call365.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call366.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value360.i)
  %print_dict_next.i = add nuw i32 %storemerge2885.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len346.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !3

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_value.peel.i, %print_dict.i
  %puts2779.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after.i

dict_find_body407.i:                              ; preds = %dict_find_body407.i, %dict_find_body407.lr.ph.i
  %dict_find_next43028902894.i = phi i32 [ 0, %dict_find_body407.lr.ph.i ], [ %dict_find_next430.i, %dict_find_body407.i ]
  %dict_find_next_result42828912893.i = phi i32 [ -1, %dict_find_body407.lr.ph.i ], [ %dict_find_next_result428.i, %dict_find_body407.i ]
  %dict_find_not_found_yet413.i = icmp eq i32 %dict_find_next_result42828912893.i, -1
  %16 = sext i32 %dict_find_next43028902894.i to i64
  %dict_key_value_ptr417.i = getelementptr inbounds double, ptr %dict_key_values_base416.i, i64 %16
  %dict_key_value418.i = load double, ptr %dict_key_value_ptr417.i, align 8
  %dict_key_tag_ptr422.i = getelementptr inbounds i32, ptr %dict_key_tags_base421.i, i64 %16
  %dict_key_tag423.i = load i32, ptr %dict_key_tag_ptr422.i, align 4
  %value_tag_eq424.i = icmp eq i32 %dict_key_tag423.i, 0
  %value_eq425.i = fcmp oeq double %dict_key_value418.i, 2.000000e+00
  %runtime_eq426.i = and i1 %value_eq425.i, %value_tag_eq424.i
  %dict_find_should_store427.i = and i1 %dict_find_not_found_yet413.i, %runtime_eq426.i
  %dict_find_next_result428.i = select i1 %dict_find_should_store427.i, i32 %dict_find_next43028902894.i, i32 %dict_find_next_result42828912893.i
  %dict_find_next430.i = add nuw i32 %dict_find_next43028902894.i, 1
  %dict_find_keep_going410.i = icmp ult i32 %dict_find_next430.i, %dict_len403.i
  br i1 %dict_find_keep_going410.i, label %dict_find_body407.i, label %dict_find_after408.i

dict_find_after408.i:                             ; preds = %dict_find_body407.i, %print_after.i
  %dict_find_next_result4282891.lcssa.i = phi i32 [ -1, %print_after.i ], [ %dict_find_next_result428.i, %dict_find_body407.i ]
  %dict_values_slot_base432.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot433.i = getelementptr inbounds ptr, ptr %dict_values_slot_base432.i, i64 %3
  %dict_values_base434.i = load ptr, ptr %dict_values_slot433.i, align 8
  %17 = sext i32 %dict_find_next_result4282891.lcssa.i to i64
  %dict_value_ptr435.i = getelementptr inbounds double, ptr %dict_values_base434.i, i64 %17
  %dict_value_tags_slot_base436.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot437.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base436.i, i64 %3
  %dict_value_tags_base438.i = load ptr, ptr %dict_value_tags_slot437.i, align 8
  %dict_value_tag_ptr439.i = getelementptr inbounds i32, ptr %dict_value_tags_base438.i, i64 %17
  %dict_value440.i = load double, ptr %dict_value_ptr435.i, align 8
  %dict_value_tag441.i = load i32, ptr %dict_value_tag_ptr439.i, align 4
  switch i32 %dict_value_tag441.i, label %print_number457.i [
    i32 1, label %print_bool452.i
    i32 5, label %print_list454.i
    i32 7, label %print_tuple455.i
    i32 6, label %print_dict456.i
    i32 4, label %print_string453.i
  ]

print_bool452.i:                                  ; preds = %dict_find_after408.i
  %bool_true468.i = fcmp ueq double %dict_value440.i, 0.000000e+00
  br i1 %bool_true468.i, label %print_false470.i, label %print_true469.i

print_string453.i:                                ; preds = %dict_find_after408.i
  %string_id473.i = fptoui double %dict_value440.i to i32
  switch i32 %string_id473.i, label %print_after458.i [
    i32 0, label %print_string_0475.i
    i32 1, label %print_string_1476.i
  ]

print_list454.i:                                  ; preds = %dict_find_after408.i
  %putchar2798.i = tail call i32 @putchar(i32 91)
  %list_len_id480.i = fptoui double %dict_value440.i to i32
  %list_length_ptr_base481.i = load ptr, ptr @pyib_list_lengths, align 8
  %18 = sext i32 %list_len_id480.i to i64
  %list_length_ptr482.i = getelementptr inbounds i32, ptr %list_length_ptr_base481.i, i64 %18
  %list_len483.i = load i32, ptr %list_length_ptr482.i, align 4
  %print_list_keep_going4892901.not.i = icmp eq i32 %list_len483.i, 0
  br i1 %print_list_keep_going4892901.not.i, label %print_list_after487.i, label %print_list_value493.peel.i

print_list_value493.peel.i:                       ; preds = %print_list454.i
  %list_value_base_slot_base496.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot497.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base496.peel.i, i64 %18
  %list_value_base498.peel.i = load ptr, ptr %list_value_base_slot497.peel.i, align 8
  %list_value504.peel.i = load double, ptr %list_value_base498.peel.i, align 8
  %print_inline_number_call506.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value504.peel.i)
  %print_list_keep_going489.peel.not.i = icmp eq i32 %list_len483.i, 1
  br i1 %print_list_keep_going489.peel.not.i, label %print_list_after487.i, label %print_list_body486.i

print_tuple455.i:                                 ; preds = %dict_find_after408.i
  %putchar2794.i = tail call i32 @putchar(i32 40)
  %list_len_id511.i = fptoui double %dict_value440.i to i32
  %list_length_ptr_base512.i = load ptr, ptr @pyib_list_lengths, align 8
  %19 = sext i32 %list_len_id511.i to i64
  %list_length_ptr513.i = getelementptr inbounds i32, ptr %list_length_ptr_base512.i, i64 %19
  %list_len514.i = load i32, ptr %list_length_ptr513.i, align 4
  %cond3026.i = icmp eq i32 %list_len514.i, 0
  br i1 %cond3026.i, label %print_tuple_close541.i, label %print_list_value524.peel.i

print_list_value524.peel.i:                       ; preds = %print_tuple455.i
  %list_value_base_slot_base527.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot528.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base527.peel.i, i64 %19
  %list_value_base529.peel.i = load ptr, ptr %list_value_base_slot528.peel.i, align 8
  %list_value535.peel.i = load double, ptr %list_value_base529.peel.i, align 8
  %print_inline_number_call537.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value535.peel.i)
  %cond3027.i = icmp eq i32 %list_len514.i, 1
  br i1 %cond3027.i, label %print_tuple_single_comma540.i, label %print_list_body517.i

print_dict456.i:                                  ; preds = %dict_find_after408.i
  %putchar2791.i = tail call i32 @putchar(i32 123)
  %dict_len_id546.i = fptoui double %dict_value440.i to i32
  %dict_length_ptr_base547.i = load ptr, ptr @pyib_dict_lengths, align 8
  %20 = sext i32 %dict_len_id546.i to i64
  %dict_length_ptr548.i = getelementptr inbounds i32, ptr %dict_length_ptr_base547.i, i64 %20
  %dict_len549.i = load i32, ptr %dict_length_ptr548.i, align 4
  %print_dict_keep_going5562897.not.i = icmp eq i32 %dict_len549.i, 0
  br i1 %print_dict_keep_going5562897.not.i, label %print_dict_after554.i, label %print_dict_value560.peel.i

print_dict_value560.peel.i:                       ; preds = %print_dict456.i
  %dict_key_values_slot_base562.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot563.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base562.peel.i, i64 %20
  %dict_key_values_base564.peel.i = load ptr, ptr %dict_key_values_slot563.peel.i, align 8
  %print_dict_key566.peel.i = load double, ptr %dict_key_values_base564.peel.i, align 8
  %dict_values_slot_base572.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot573.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base572.peel.i, i64 %20
  %dict_values_base574.peel.i = load ptr, ptr %dict_values_slot573.peel.i, align 8
  %print_dict_value576.peel.i = load double, ptr %dict_values_base574.peel.i, align 8
  %print_inline_number_call582.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key566.peel.i)
  %print_dict_colon583.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call584.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value576.peel.i)
  %print_dict_keep_going556.peel.not.i = icmp eq i32 %dict_len549.i, 1
  br i1 %print_dict_keep_going556.peel.not.i, label %print_dict_after554.i, label %print_dict_body553.i

print_number457.i:                                ; preds = %dict_find_after408.i
  %print_number_call588.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value440.i)
  br label %print_after458.i

print_after458.i:                                 ; preds = %print_dict_after554.i, %print_tuple_close541.i, %print_list_after487.i, %print_string_1476.i, %print_string_0475.i, %print_false470.i, %print_true469.i, %print_number457.i, %print_string453.i
  %dict_length_ptr_base632.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr633.i = getelementptr inbounds i32, ptr %dict_length_ptr_base632.i, i64 %3
  %dict_len634.i = load i32, ptr %dict_length_ptr633.i, align 4
  %dict_find_keep_going6412905.not.i = icmp eq i32 %dict_len634.i, 0
  br i1 %dict_find_keep_going6412905.not.i, label %dict_find_after639.i, label %dict_find_body638.lr.ph.i

dict_find_body638.lr.ph.i:                        ; preds = %print_after458.i
  %dict_key_values_slot_base645.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot646.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base645.i, i64 %3
  %dict_key_values_base647.i = load ptr, ptr %dict_key_values_slot646.i, align 8
  %dict_key_tags_slot_base650.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot651.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base650.i, i64 %3
  %dict_key_tags_base652.i = load ptr, ptr %dict_key_tags_slot651.i, align 8
  br label %dict_find_body638.i

print_true469.i:                                  ; preds = %print_bool452.i
  %puts2802.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after458.i

print_false470.i:                                 ; preds = %print_bool452.i
  %puts2801.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after458.i

print_string_0475.i:                              ; preds = %print_string453.i
  %puts2790.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after458.i

print_string_1476.i:                              ; preds = %print_string453.i
  %puts2789.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after458.i

print_list_body486.i:                             ; preds = %print_list_value493.peel.i, %print_list_body486.i
  %storemerge27992902.i = phi i32 [ %print_list_next508.i, %print_list_body486.i ], [ 1, %print_list_value493.peel.i ]
  %print_list_comma_call494.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base496.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot497.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base496.i, i64 %18
  %list_value_base498.i = load ptr, ptr %list_value_base_slot497.i, align 8
  %21 = sext i32 %storemerge27992902.i to i64
  %list_value_ptr499.i = getelementptr inbounds double, ptr %list_value_base498.i, i64 %21
  %list_value504.i = load double, ptr %list_value_ptr499.i, align 8
  %print_inline_number_call506.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value504.i)
  %print_list_next508.i = add nuw i32 %storemerge27992902.i, 1
  %print_list_keep_going489.i = icmp ult i32 %print_list_next508.i, %list_len483.i
  br i1 %print_list_keep_going489.i, label %print_list_body486.i, label %print_list_after487.i, !llvm.loop !4

print_list_after487.i:                            ; preds = %print_list_body486.i, %print_list_value493.peel.i, %print_list454.i
  %puts2800.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after458.i

print_list_body517.i:                             ; preds = %print_list_value524.peel.i, %print_list_body517.i
  %storemerge27952900.i = phi i32 [ %print_list_next539.i, %print_list_body517.i ], [ 1, %print_list_value524.peel.i ]
  %print_list_comma_call525.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base527.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot528.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base527.i, i64 %19
  %list_value_base529.i = load ptr, ptr %list_value_base_slot528.i, align 8
  %22 = sext i32 %storemerge27952900.i to i64
  %list_value_ptr530.i = getelementptr inbounds double, ptr %list_value_base529.i, i64 %22
  %list_value535.i = load double, ptr %list_value_ptr530.i, align 8
  %print_inline_number_call537.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value535.i)
  %print_list_next539.i = add nuw i32 %storemerge27952900.i, 1
  %print_list_keep_going520.i = icmp ult i32 %print_list_next539.i, %list_len514.i
  br i1 %print_list_keep_going520.i, label %print_list_body517.i, label %print_tuple_close541.i, !llvm.loop !5

print_tuple_single_comma540.i:                    ; preds = %print_list_value524.peel.i
  %putchar2796.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close541.i

print_tuple_close541.i:                           ; preds = %print_list_body517.i, %print_tuple_single_comma540.i, %print_tuple455.i
  %puts2797.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after458.i

print_dict_body553.i:                             ; preds = %print_dict_value560.peel.i, %print_dict_body553.i
  %storemerge27922898.i = phi i32 [ %print_dict_next586.i, %print_dict_body553.i ], [ 1, %print_dict_value560.peel.i ]
  %print_dict_comma_call561.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_slot_base562.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot563.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base562.i, i64 %20
  %dict_key_values_base564.i = load ptr, ptr %dict_key_values_slot563.i, align 8
  %23 = sext i32 %storemerge27922898.i to i64
  %dict_key_value_ptr565.i = getelementptr inbounds double, ptr %dict_key_values_base564.i, i64 %23
  %print_dict_key566.i = load double, ptr %dict_key_value_ptr565.i, align 8
  %dict_values_slot_base572.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot573.i = getelementptr inbounds ptr, ptr %dict_values_slot_base572.i, i64 %20
  %dict_values_base574.i = load ptr, ptr %dict_values_slot573.i, align 8
  %dict_value_ptr575.i = getelementptr inbounds double, ptr %dict_values_base574.i, i64 %23
  %print_dict_value576.i = load double, ptr %dict_value_ptr575.i, align 8
  %print_inline_number_call582.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key566.i)
  %print_dict_colon583.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call584.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value576.i)
  %print_dict_next586.i = add nuw i32 %storemerge27922898.i, 1
  %print_dict_keep_going556.i = icmp ult i32 %print_dict_next586.i, %dict_len549.i
  br i1 %print_dict_keep_going556.i, label %print_dict_body553.i, label %print_dict_after554.i, !llvm.loop !6

print_dict_after554.i:                            ; preds = %print_dict_body553.i, %print_dict_value560.peel.i, %print_dict456.i
  %puts2793.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after458.i

dict_find_body638.i:                              ; preds = %dict_find_body638.i, %dict_find_body638.lr.ph.i
  %dict_find_next66129032907.i = phi i32 [ 0, %dict_find_body638.lr.ph.i ], [ %dict_find_next661.i, %dict_find_body638.i ]
  %dict_find_next_result65929042906.i = phi i32 [ -1, %dict_find_body638.lr.ph.i ], [ %dict_find_next_result659.i, %dict_find_body638.i ]
  %dict_find_not_found_yet644.i = icmp eq i32 %dict_find_next_result65929042906.i, -1
  %24 = sext i32 %dict_find_next66129032907.i to i64
  %dict_key_value_ptr648.i = getelementptr inbounds double, ptr %dict_key_values_base647.i, i64 %24
  %dict_key_value649.i = load double, ptr %dict_key_value_ptr648.i, align 8
  %dict_key_tag_ptr653.i = getelementptr inbounds i32, ptr %dict_key_tags_base652.i, i64 %24
  %dict_key_tag654.i = load i32, ptr %dict_key_tag_ptr653.i, align 4
  %value_tag_eq655.i = icmp eq i32 %dict_key_tag654.i, 0
  %value_eq656.i = fcmp oeq double %dict_key_value649.i, 2.000000e+00
  %runtime_eq657.i = and i1 %value_eq656.i, %value_tag_eq655.i
  %dict_find_should_store658.i = and i1 %dict_find_not_found_yet644.i, %runtime_eq657.i
  %dict_find_next_result659.i = select i1 %dict_find_should_store658.i, i32 %dict_find_next66129032907.i, i32 %dict_find_next_result65929042906.i
  %dict_find_next661.i = add nuw i32 %dict_find_next66129032907.i, 1
  %dict_find_keep_going641.i = icmp ult i32 %dict_find_next661.i, %dict_len634.i
  br i1 %dict_find_keep_going641.i, label %dict_find_body638.i, label %dict_find_after639.i

dict_find_after639.i:                             ; preds = %dict_find_body638.i, %print_after458.i
  %dict_find_next_result6592904.lcssa.i = phi i32 [ -1, %print_after458.i ], [ %dict_find_next_result659.i, %dict_find_body638.i ]
  %dict_not_found663.i = icmp eq i32 %dict_find_next_result6592904.lcssa.i, -1
  %dict_capacity_ptr_base664.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr665.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base664.i, i64 %3
  %dict_capacity666.i = load i32, ptr %dict_capacity_ptr665.i, align 4
  %dict_needs_growth667.not.i = icmp ult i32 %dict_len634.i, %dict_capacity666.i
  br i1 %dict_needs_growth667.not.i, label %dict_grow_after669.i, label %dict_grow668.i

dict_grow668.i:                                   ; preds = %dict_find_after639.i
  %dict_capacity_doubled670.i = shl i32 %dict_capacity666.i, 1
  %dict_value_bytes671.i = shl i32 %dict_capacity666.i, 4
  %dict_tag_bytes672.i = shl i32 %dict_capacity666.i, 3
  %dict_key_values_slot_base673.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot674.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base673.i, i64 %3
  %dict_key_tags_slot_base675.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot676.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base675.i, i64 %3
  %dict_values_slot_base677.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot678.i = getelementptr inbounds ptr, ptr %dict_values_slot_base677.i, i64 %3
  %dict_value_tags_slot_base679.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot680.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base679.i, i64 %3
  %dict_key_values681.i = load ptr, ptr %dict_key_values_slot674.i, align 8
  %dict_key_values682.i = tail call ptr @realloc(ptr %dict_key_values681.i, i32 %dict_value_bytes671.i)
  store ptr %dict_key_values682.i, ptr %dict_key_values_slot674.i, align 8
  %dict_key_tags683.i = load ptr, ptr %dict_key_tags_slot676.i, align 8
  %dict_key_tags684.i = tail call ptr @realloc(ptr %dict_key_tags683.i, i32 %dict_tag_bytes672.i)
  store ptr %dict_key_tags684.i, ptr %dict_key_tags_slot676.i, align 8
  %dict_values685.i = load ptr, ptr %dict_values_slot678.i, align 8
  %dict_values686.i = tail call ptr @realloc(ptr %dict_values685.i, i32 %dict_value_bytes671.i)
  store ptr %dict_values686.i, ptr %dict_values_slot678.i, align 8
  %dict_value_tags687.i = load ptr, ptr %dict_value_tags_slot680.i, align 8
  %dict_value_tags688.i = tail call ptr @realloc(ptr %dict_value_tags687.i, i32 %dict_tag_bytes672.i)
  store ptr %dict_value_tags688.i, ptr %dict_value_tags_slot680.i, align 8
  store i32 %dict_capacity_doubled670.i, ptr %dict_capacity_ptr665.i, align 4
  br label %dict_grow_after669.i

dict_grow_after669.i:                             ; preds = %dict_grow668.i, %dict_find_after639.i
  %dict_store_index689.i = select i1 %dict_not_found663.i, i32 %dict_len634.i, i32 %dict_find_next_result6592904.lcssa.i
  %dict_key_values_slot_base690.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot691.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base690.i, i64 %3
  %dict_key_values_base692.i = load ptr, ptr %dict_key_values_slot691.i, align 8
  %25 = sext i32 %dict_store_index689.i to i64
  %dict_key_value_ptr693.i = getelementptr inbounds double, ptr %dict_key_values_base692.i, i64 %25
  store double 2.000000e+00, ptr %dict_key_value_ptr693.i, align 8
  %dict_key_tags_slot_base694.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot695.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base694.i, i64 %3
  %dict_key_tags_base696.i = load ptr, ptr %dict_key_tags_slot695.i, align 8
  %dict_key_tag_ptr697.i = getelementptr inbounds i32, ptr %dict_key_tags_base696.i, i64 %25
  store i32 0, ptr %dict_key_tag_ptr697.i, align 4
  %dict_values_slot_base698.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot699.i = getelementptr inbounds ptr, ptr %dict_values_slot_base698.i, i64 %3
  %dict_values_base700.i = load ptr, ptr %dict_values_slot699.i, align 8
  %dict_value_ptr701.i = getelementptr inbounds double, ptr %dict_values_base700.i, i64 %25
  store double 9.900000e+01, ptr %dict_value_ptr701.i, align 8
  %dict_value_tags_slot_base702.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot703.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base702.i, i64 %3
  %dict_value_tags_base704.i = load ptr, ptr %dict_value_tags_slot703.i, align 8
  %dict_value_tag_ptr705.i = getelementptr inbounds i32, ptr %dict_value_tags_base704.i, i64 %25
  store i32 0, ptr %dict_value_tag_ptr705.i, align 4
  %dict_len_inc706.i = zext i1 %dict_not_found663.i to i32
  %dict_next_len707.i = add i32 %dict_len634.i, %dict_len_inc706.i
  store i32 %dict_next_len707.i, ptr %dict_length_ptr633.i, align 4
  %dict_length_ptr_base732.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr733.i = getelementptr inbounds i32, ptr %dict_length_ptr_base732.i, i64 %3
  %dict_len734.i = load i32, ptr %dict_length_ptr733.i, align 4
  %dict_find_keep_going7412912.not.i = icmp eq i32 %dict_len734.i, 0
  br i1 %dict_find_keep_going7412912.not.i, label %dict_find_after739.i, label %dict_find_body738.lr.ph.i

dict_find_body738.lr.ph.i:                        ; preds = %dict_grow_after669.i
  %dict_key_values_base747.i = load ptr, ptr %dict_key_values_slot691.i, align 8
  %dict_key_tags_base752.i = load ptr, ptr %dict_key_tags_slot695.i, align 8
  br label %dict_find_body738.i

dict_find_body738.i:                              ; preds = %dict_find_body738.i, %dict_find_body738.lr.ph.i
  %dict_find_next76129102914.i = phi i32 [ 0, %dict_find_body738.lr.ph.i ], [ %dict_find_next761.i, %dict_find_body738.i ]
  %dict_find_next_result75929112913.i = phi i32 [ -1, %dict_find_body738.lr.ph.i ], [ %dict_find_next_result759.i, %dict_find_body738.i ]
  %dict_find_not_found_yet744.i = icmp eq i32 %dict_find_next_result75929112913.i, -1
  %26 = sext i32 %dict_find_next76129102914.i to i64
  %dict_key_value_ptr748.i = getelementptr inbounds double, ptr %dict_key_values_base747.i, i64 %26
  %dict_key_value749.i = load double, ptr %dict_key_value_ptr748.i, align 8
  %dict_key_tag_ptr753.i = getelementptr inbounds i32, ptr %dict_key_tags_base752.i, i64 %26
  %dict_key_tag754.i = load i32, ptr %dict_key_tag_ptr753.i, align 4
  %value_tag_eq755.i = icmp eq i32 %dict_key_tag754.i, 0
  %value_eq756.i = fcmp oeq double %dict_key_value749.i, 1.000000e+00
  %runtime_eq757.i = and i1 %value_eq756.i, %value_tag_eq755.i
  %dict_find_should_store758.i = and i1 %dict_find_not_found_yet744.i, %runtime_eq757.i
  %dict_find_next_result759.i = select i1 %dict_find_should_store758.i, i32 %dict_find_next76129102914.i, i32 %dict_find_next_result75929112913.i
  %dict_find_next761.i = add nuw i32 %dict_find_next76129102914.i, 1
  %dict_find_keep_going741.i = icmp ult i32 %dict_find_next761.i, %dict_len734.i
  br i1 %dict_find_keep_going741.i, label %dict_find_body738.i, label %dict_find_after739.i

dict_find_after739.i:                             ; preds = %dict_find_body738.i, %dict_grow_after669.i
  %dict_find_next_result7592911.lcssa.i = phi i32 [ -1, %dict_grow_after669.i ], [ %dict_find_next_result759.i, %dict_find_body738.i ]
  %dict_values_base765.i = load ptr, ptr %dict_values_slot699.i, align 8
  %27 = sext i32 %dict_find_next_result7592911.lcssa.i to i64
  %dict_value_ptr766.i = getelementptr inbounds double, ptr %dict_values_base765.i, i64 %27
  %dict_value771.i = load double, ptr %dict_value_ptr766.i, align 8
  br i1 %dict_find_keep_going7412912.not.i, label %dict_find_after808.i, label %dict_find_body807.lr.ph.i

dict_find_body807.lr.ph.i:                        ; preds = %dict_find_after739.i
  %dict_key_values_base816.i = load ptr, ptr %dict_key_values_slot691.i, align 8
  %dict_key_tags_base821.i = load ptr, ptr %dict_key_tags_slot695.i, align 8
  br label %dict_find_body807.i

dict_find_body807.i:                              ; preds = %dict_find_body807.i, %dict_find_body807.lr.ph.i
  %dict_find_next83029172921.i = phi i32 [ 0, %dict_find_body807.lr.ph.i ], [ %dict_find_next830.i, %dict_find_body807.i ]
  %dict_find_next_result82829182920.i = phi i32 [ -1, %dict_find_body807.lr.ph.i ], [ %dict_find_next_result828.i, %dict_find_body807.i ]
  %dict_find_not_found_yet813.i = icmp eq i32 %dict_find_next_result82829182920.i, -1
  %28 = sext i32 %dict_find_next83029172921.i to i64
  %dict_key_value_ptr817.i = getelementptr inbounds double, ptr %dict_key_values_base816.i, i64 %28
  %dict_key_value818.i = load double, ptr %dict_key_value_ptr817.i, align 8
  %dict_key_tag_ptr822.i = getelementptr inbounds i32, ptr %dict_key_tags_base821.i, i64 %28
  %dict_key_tag823.i = load i32, ptr %dict_key_tag_ptr822.i, align 4
  %value_tag_eq824.i = icmp eq i32 %dict_key_tag823.i, 0
  %value_eq825.i = fcmp oeq double %dict_key_value818.i, 2.000000e+00
  %runtime_eq826.i = and i1 %value_eq825.i, %value_tag_eq824.i
  %dict_find_should_store827.i = and i1 %dict_find_not_found_yet813.i, %runtime_eq826.i
  %dict_find_next_result828.i = select i1 %dict_find_should_store827.i, i32 %dict_find_next83029172921.i, i32 %dict_find_next_result82829182920.i
  %dict_find_next830.i = add nuw i32 %dict_find_next83029172921.i, 1
  %dict_find_keep_going810.i = icmp ult i32 %dict_find_next830.i, %dict_len734.i
  br i1 %dict_find_keep_going810.i, label %dict_find_body807.i, label %dict_find_after808.i

dict_find_after808.i:                             ; preds = %dict_find_body807.i, %dict_find_after739.i
  %dict_find_next_result8282918.lcssa.i = phi i32 [ -1, %dict_find_after739.i ], [ %dict_find_next_result828.i, %dict_find_body807.i ]
  %29 = sext i32 %dict_find_next_result8282918.lcssa.i to i64
  %dict_value_ptr835.i = getelementptr inbounds double, ptr %dict_values_base765.i, i64 %29
  %dict_value840.i = load double, ptr %dict_value_ptr835.i, align 8
  %fadd.i = fadd double %dict_value771.i, %dict_value840.i
  br i1 %dict_find_keep_going7412912.not.i, label %dict_find_after898.i, label %dict_find_body897.lr.ph.i

dict_find_body897.lr.ph.i:                        ; preds = %dict_find_after808.i
  %dict_key_values_base906.i = load ptr, ptr %dict_key_values_slot691.i, align 8
  %dict_key_tags_base911.i = load ptr, ptr %dict_key_tags_slot695.i, align 8
  br label %dict_find_body897.i

dict_find_body897.i:                              ; preds = %dict_find_body897.i, %dict_find_body897.lr.ph.i
  %dict_find_next92029242928.i = phi i32 [ 0, %dict_find_body897.lr.ph.i ], [ %dict_find_next920.i, %dict_find_body897.i ]
  %dict_find_next_result91829252927.i = phi i32 [ -1, %dict_find_body897.lr.ph.i ], [ %dict_find_next_result918.i, %dict_find_body897.i ]
  %dict_find_not_found_yet903.i = icmp eq i32 %dict_find_next_result91829252927.i, -1
  %30 = sext i32 %dict_find_next92029242928.i to i64
  %dict_key_value_ptr907.i = getelementptr inbounds double, ptr %dict_key_values_base906.i, i64 %30
  %dict_key_value908.i = load double, ptr %dict_key_value_ptr907.i, align 8
  %dict_key_tag_ptr912.i = getelementptr inbounds i32, ptr %dict_key_tags_base911.i, i64 %30
  %dict_key_tag913.i = load i32, ptr %dict_key_tag_ptr912.i, align 4
  %value_tag_eq914.i = icmp eq i32 %dict_key_tag913.i, 0
  %value_eq915.i = fcmp oeq double %dict_key_value908.i, 3.000000e+00
  %runtime_eq916.i = and i1 %value_eq915.i, %value_tag_eq914.i
  %dict_find_should_store917.i = and i1 %dict_find_not_found_yet903.i, %runtime_eq916.i
  %dict_find_next_result918.i = select i1 %dict_find_should_store917.i, i32 %dict_find_next92029242928.i, i32 %dict_find_next_result91829252927.i
  %dict_find_next920.i = add nuw i32 %dict_find_next92029242928.i, 1
  %dict_find_keep_going900.i = icmp ult i32 %dict_find_next920.i, %dict_len734.i
  br i1 %dict_find_keep_going900.i, label %dict_find_body897.i, label %dict_find_after898.i

dict_find_after898.i:                             ; preds = %dict_find_body897.i, %dict_find_after808.i
  %dict_find_next_result9182925.lcssa.i = phi i32 [ -1, %dict_find_after808.i ], [ %dict_find_next_result918.i, %dict_find_body897.i ]
  %dict_not_found922.i = icmp eq i32 %dict_find_next_result9182925.lcssa.i, -1
  %dict_capacity_ptr_base923.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr924.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base923.i, i64 %3
  %dict_capacity925.i = load i32, ptr %dict_capacity_ptr924.i, align 4
  %dict_needs_growth926.not.i = icmp ult i32 %dict_len734.i, %dict_capacity925.i
  br i1 %dict_needs_growth926.not.i, label %dict_grow_after928.i, label %dict_grow927.i

dict_grow927.i:                                   ; preds = %dict_find_after898.i
  %dict_capacity_doubled929.i = shl i32 %dict_capacity925.i, 1
  %dict_value_bytes930.i = shl i32 %dict_capacity925.i, 4
  %dict_tag_bytes931.i = shl i32 %dict_capacity925.i, 3
  %dict_key_values940.i = load ptr, ptr %dict_key_values_slot691.i, align 8
  %dict_key_values941.i = tail call ptr @realloc(ptr %dict_key_values940.i, i32 %dict_value_bytes930.i)
  store ptr %dict_key_values941.i, ptr %dict_key_values_slot691.i, align 8
  %dict_key_tags942.i = load ptr, ptr %dict_key_tags_slot695.i, align 8
  %dict_key_tags943.i = tail call ptr @realloc(ptr %dict_key_tags942.i, i32 %dict_tag_bytes931.i)
  store ptr %dict_key_tags943.i, ptr %dict_key_tags_slot695.i, align 8
  %dict_values944.i = load ptr, ptr %dict_values_slot699.i, align 8
  %dict_values945.i = tail call ptr @realloc(ptr %dict_values944.i, i32 %dict_value_bytes930.i)
  store ptr %dict_values945.i, ptr %dict_values_slot699.i, align 8
  %dict_value_tags946.i = load ptr, ptr %dict_value_tags_slot703.i, align 8
  %dict_value_tags947.i = tail call ptr @realloc(ptr %dict_value_tags946.i, i32 %dict_tag_bytes931.i)
  store ptr %dict_value_tags947.i, ptr %dict_value_tags_slot703.i, align 8
  store i32 %dict_capacity_doubled929.i, ptr %dict_capacity_ptr924.i, align 4
  br label %dict_grow_after928.i

dict_grow_after928.i:                             ; preds = %dict_grow927.i, %dict_find_after898.i
  %dict_store_index948.i = select i1 %dict_not_found922.i, i32 %dict_len734.i, i32 %dict_find_next_result9182925.lcssa.i
  %dict_key_values_slot_base949.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot950.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base949.i, i64 %3
  %dict_key_values_base951.i = load ptr, ptr %dict_key_values_slot950.i, align 8
  %31 = sext i32 %dict_store_index948.i to i64
  %dict_key_value_ptr952.i = getelementptr inbounds double, ptr %dict_key_values_base951.i, i64 %31
  store double 3.000000e+00, ptr %dict_key_value_ptr952.i, align 8
  %dict_key_tags_slot_base953.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot954.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base953.i, i64 %3
  %dict_key_tags_base955.i = load ptr, ptr %dict_key_tags_slot954.i, align 8
  %dict_key_tag_ptr956.i = getelementptr inbounds i32, ptr %dict_key_tags_base955.i, i64 %31
  store i32 0, ptr %dict_key_tag_ptr956.i, align 4
  %dict_values_slot_base957.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot958.i = getelementptr inbounds ptr, ptr %dict_values_slot_base957.i, i64 %3
  %dict_values_base959.i = load ptr, ptr %dict_values_slot958.i, align 8
  %dict_value_ptr960.i = getelementptr inbounds double, ptr %dict_values_base959.i, i64 %31
  store double %fadd.i, ptr %dict_value_ptr960.i, align 8
  %dict_value_tags_slot_base961.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot962.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base961.i, i64 %3
  %dict_value_tags_base963.i = load ptr, ptr %dict_value_tags_slot962.i, align 8
  %dict_value_tag_ptr964.i = getelementptr inbounds i32, ptr %dict_value_tags_base963.i, i64 %31
  store i32 0, ptr %dict_value_tag_ptr964.i, align 4
  %dict_len_inc965.i = zext i1 %dict_not_found922.i to i32
  %dict_next_len966.i = add i32 %dict_len734.i, %dict_len_inc965.i
  store i32 %dict_next_len966.i, ptr %dict_length_ptr733.i, align 4
  %dict_length_ptr_base991.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr992.i = getelementptr inbounds i32, ptr %dict_length_ptr_base991.i, i64 %3
  %dict_len993.i = load i32, ptr %dict_length_ptr992.i, align 4
  %dict_find_keep_going10002933.not.i = icmp eq i32 %dict_len993.i, 0
  br i1 %dict_find_keep_going10002933.not.i, label %dict_find_after998.i, label %dict_find_body997.lr.ph.i

dict_find_body997.lr.ph.i:                        ; preds = %dict_grow_after928.i
  %dict_key_values_base1006.i = load ptr, ptr %dict_key_values_slot950.i, align 8
  %dict_key_tags_base1011.i = load ptr, ptr %dict_key_tags_slot954.i, align 8
  br label %dict_find_body997.i

dict_find_body997.i:                              ; preds = %dict_find_body997.i, %dict_find_body997.lr.ph.i
  %dict_find_next102029312935.i = phi i32 [ 0, %dict_find_body997.lr.ph.i ], [ %dict_find_next1020.i, %dict_find_body997.i ]
  %dict_find_next_result101829322934.i = phi i32 [ -1, %dict_find_body997.lr.ph.i ], [ %dict_find_next_result1018.i, %dict_find_body997.i ]
  %dict_find_not_found_yet1003.i = icmp eq i32 %dict_find_next_result101829322934.i, -1
  %32 = sext i32 %dict_find_next102029312935.i to i64
  %dict_key_value_ptr1007.i = getelementptr inbounds double, ptr %dict_key_values_base1006.i, i64 %32
  %dict_key_value1008.i = load double, ptr %dict_key_value_ptr1007.i, align 8
  %dict_key_tag_ptr1012.i = getelementptr inbounds i32, ptr %dict_key_tags_base1011.i, i64 %32
  %dict_key_tag1013.i = load i32, ptr %dict_key_tag_ptr1012.i, align 4
  %value_tag_eq1014.i = icmp eq i32 %dict_key_tag1013.i, 0
  %value_eq1015.i = fcmp oeq double %dict_key_value1008.i, 2.000000e+00
  %runtime_eq1016.i = and i1 %value_eq1015.i, %value_tag_eq1014.i
  %dict_find_should_store1017.i = and i1 %dict_find_not_found_yet1003.i, %runtime_eq1016.i
  %dict_find_next_result1018.i = select i1 %dict_find_should_store1017.i, i32 %dict_find_next102029312935.i, i32 %dict_find_next_result101829322934.i
  %dict_find_next1020.i = add nuw i32 %dict_find_next102029312935.i, 1
  %dict_find_keep_going1000.i = icmp ult i32 %dict_find_next1020.i, %dict_len993.i
  br i1 %dict_find_keep_going1000.i, label %dict_find_body997.i, label %dict_find_after998.i

dict_find_after998.i:                             ; preds = %dict_find_body997.i, %dict_grow_after928.i
  %dict_find_next_result10182932.lcssa.i = phi i32 [ -1, %dict_grow_after928.i ], [ %dict_find_next_result1018.i, %dict_find_body997.i ]
  %dict_values_base1024.i = load ptr, ptr %dict_values_slot958.i, align 8
  %33 = sext i32 %dict_find_next_result10182932.lcssa.i to i64
  %dict_value_ptr1025.i = getelementptr inbounds double, ptr %dict_values_base1024.i, i64 %33
  %dict_value_tags_base1028.i = load ptr, ptr %dict_value_tags_slot962.i, align 8
  %dict_value_tag_ptr1029.i = getelementptr inbounds i32, ptr %dict_value_tags_base1028.i, i64 %33
  %dict_value1030.i = load double, ptr %dict_value_ptr1025.i, align 8
  %dict_value_tag1031.i = load i32, ptr %dict_value_tag_ptr1029.i, align 4
  switch i32 %dict_value_tag1031.i, label %print_number1047.i [
    i32 1, label %print_bool1042.i
    i32 5, label %print_list1044.i
    i32 7, label %print_tuple1045.i
    i32 6, label %print_dict1046.i
    i32 4, label %print_string1043.i
  ]

print_bool1042.i:                                 ; preds = %dict_find_after998.i
  %bool_true1058.i = fcmp ueq double %dict_value1030.i, 0.000000e+00
  br i1 %bool_true1058.i, label %print_false1060.i, label %print_true1059.i

print_string1043.i:                               ; preds = %dict_find_after998.i
  %string_id1063.i = fptoui double %dict_value1030.i to i32
  switch i32 %string_id1063.i, label %print_after1048.i [
    i32 0, label %print_string_01065.i
    i32 1, label %print_string_11066.i
  ]

print_list1044.i:                                 ; preds = %dict_find_after998.i
  %putchar2812.i = tail call i32 @putchar(i32 91)
  %list_len_id1070.i = fptoui double %dict_value1030.i to i32
  %list_length_ptr_base1071.i = load ptr, ptr @pyib_list_lengths, align 8
  %34 = sext i32 %list_len_id1070.i to i64
  %list_length_ptr1072.i = getelementptr inbounds i32, ptr %list_length_ptr_base1071.i, i64 %34
  %list_len1073.i = load i32, ptr %list_length_ptr1072.i, align 4
  %print_list_keep_going10792942.not.i = icmp eq i32 %list_len1073.i, 0
  br i1 %print_list_keep_going10792942.not.i, label %print_list_after1077.i, label %print_list_value1083.peel.i

print_list_value1083.peel.i:                      ; preds = %print_list1044.i
  %list_value_base_slot_base1086.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1087.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1086.peel.i, i64 %34
  %list_value_base1088.peel.i = load ptr, ptr %list_value_base_slot1087.peel.i, align 8
  %list_value1094.peel.i = load double, ptr %list_value_base1088.peel.i, align 8
  %print_inline_number_call1096.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1094.peel.i)
  %print_list_keep_going1079.peel.not.i = icmp eq i32 %list_len1073.i, 1
  br i1 %print_list_keep_going1079.peel.not.i, label %print_list_after1077.i, label %print_list_body1076.i

print_tuple1045.i:                                ; preds = %dict_find_after998.i
  %putchar2808.i = tail call i32 @putchar(i32 40)
  %list_len_id1101.i = fptoui double %dict_value1030.i to i32
  %list_length_ptr_base1102.i = load ptr, ptr @pyib_list_lengths, align 8
  %35 = sext i32 %list_len_id1101.i to i64
  %list_length_ptr1103.i = getelementptr inbounds i32, ptr %list_length_ptr_base1102.i, i64 %35
  %list_len1104.i = load i32, ptr %list_length_ptr1103.i, align 4
  %cond3028.i = icmp eq i32 %list_len1104.i, 0
  br i1 %cond3028.i, label %print_tuple_close1131.i, label %print_list_value1114.peel.i

print_list_value1114.peel.i:                      ; preds = %print_tuple1045.i
  %list_value_base_slot_base1117.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1118.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1117.peel.i, i64 %35
  %list_value_base1119.peel.i = load ptr, ptr %list_value_base_slot1118.peel.i, align 8
  %list_value1125.peel.i = load double, ptr %list_value_base1119.peel.i, align 8
  %print_inline_number_call1127.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1125.peel.i)
  %cond3029.i = icmp eq i32 %list_len1104.i, 1
  br i1 %cond3029.i, label %print_tuple_single_comma1130.i, label %print_list_body1107.i

print_dict1046.i:                                 ; preds = %dict_find_after998.i
  %putchar2805.i = tail call i32 @putchar(i32 123)
  %dict_len_id1136.i = fptoui double %dict_value1030.i to i32
  %dict_length_ptr_base1137.i = load ptr, ptr @pyib_dict_lengths, align 8
  %36 = sext i32 %dict_len_id1136.i to i64
  %dict_length_ptr1138.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1137.i, i64 %36
  %dict_len1139.i = load i32, ptr %dict_length_ptr1138.i, align 4
  %print_dict_keep_going11462938.not.i = icmp eq i32 %dict_len1139.i, 0
  br i1 %print_dict_keep_going11462938.not.i, label %print_dict_after1144.i, label %print_dict_value1150.peel.i

print_dict_value1150.peel.i:                      ; preds = %print_dict1046.i
  %dict_key_values_slot_base1152.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1153.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1152.peel.i, i64 %36
  %dict_key_values_base1154.peel.i = load ptr, ptr %dict_key_values_slot1153.peel.i, align 8
  %print_dict_key1156.peel.i = load double, ptr %dict_key_values_base1154.peel.i, align 8
  %dict_values_slot_base1162.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1163.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1162.peel.i, i64 %36
  %dict_values_base1164.peel.i = load ptr, ptr %dict_values_slot1163.peel.i, align 8
  %print_dict_value1166.peel.i = load double, ptr %dict_values_base1164.peel.i, align 8
  %print_inline_number_call1172.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1156.peel.i)
  %print_dict_colon1173.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1174.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1166.peel.i)
  %print_dict_keep_going1146.peel.not.i = icmp eq i32 %dict_len1139.i, 1
  br i1 %print_dict_keep_going1146.peel.not.i, label %print_dict_after1144.i, label %print_dict_body1143.i

print_number1047.i:                               ; preds = %dict_find_after998.i
  %print_number_call1178.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value1030.i)
  br label %print_after1048.i

print_after1048.i:                                ; preds = %print_dict_after1144.i, %print_tuple_close1131.i, %print_list_after1077.i, %print_string_11066.i, %print_string_01065.i, %print_false1060.i, %print_true1059.i, %print_number1047.i, %print_string1043.i
  %dict_length_ptr_base1213.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1214.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1213.i, i64 %3
  %dict_len1215.i = load i32, ptr %dict_length_ptr1214.i, align 4
  %dict_find_keep_going12222946.not.i = icmp eq i32 %dict_len1215.i, 0
  br i1 %dict_find_keep_going12222946.not.i, label %dict_find_after1220.i, label %dict_find_body1219.lr.ph.i

dict_find_body1219.lr.ph.i:                       ; preds = %print_after1048.i
  %dict_key_values_slot_base1226.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1227.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1226.i, i64 %3
  %dict_key_values_base1228.i = load ptr, ptr %dict_key_values_slot1227.i, align 8
  %dict_key_tags_slot_base1231.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1232.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1231.i, i64 %3
  %dict_key_tags_base1233.i = load ptr, ptr %dict_key_tags_slot1232.i, align 8
  br label %dict_find_body1219.i

print_true1059.i:                                 ; preds = %print_bool1042.i
  %puts2816.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after1048.i

print_false1060.i:                                ; preds = %print_bool1042.i
  %puts2815.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after1048.i

print_string_01065.i:                             ; preds = %print_string1043.i
  %puts2804.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after1048.i

print_string_11066.i:                             ; preds = %print_string1043.i
  %puts2803.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after1048.i

print_list_body1076.i:                            ; preds = %print_list_value1083.peel.i, %print_list_body1076.i
  %storemerge28132943.i = phi i32 [ %print_list_next1098.i, %print_list_body1076.i ], [ 1, %print_list_value1083.peel.i ]
  %print_list_comma_call1084.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base1086.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1087.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1086.i, i64 %34
  %list_value_base1088.i = load ptr, ptr %list_value_base_slot1087.i, align 8
  %37 = sext i32 %storemerge28132943.i to i64
  %list_value_ptr1089.i = getelementptr inbounds double, ptr %list_value_base1088.i, i64 %37
  %list_value1094.i = load double, ptr %list_value_ptr1089.i, align 8
  %print_inline_number_call1096.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1094.i)
  %print_list_next1098.i = add nuw i32 %storemerge28132943.i, 1
  %print_list_keep_going1079.i = icmp ult i32 %print_list_next1098.i, %list_len1073.i
  br i1 %print_list_keep_going1079.i, label %print_list_body1076.i, label %print_list_after1077.i, !llvm.loop !7

print_list_after1077.i:                           ; preds = %print_list_body1076.i, %print_list_value1083.peel.i, %print_list1044.i
  %puts2814.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after1048.i

print_list_body1107.i:                            ; preds = %print_list_value1114.peel.i, %print_list_body1107.i
  %storemerge28092941.i = phi i32 [ %print_list_next1129.i, %print_list_body1107.i ], [ 1, %print_list_value1114.peel.i ]
  %print_list_comma_call1115.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base1117.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1118.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1117.i, i64 %35
  %list_value_base1119.i = load ptr, ptr %list_value_base_slot1118.i, align 8
  %38 = sext i32 %storemerge28092941.i to i64
  %list_value_ptr1120.i = getelementptr inbounds double, ptr %list_value_base1119.i, i64 %38
  %list_value1125.i = load double, ptr %list_value_ptr1120.i, align 8
  %print_inline_number_call1127.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1125.i)
  %print_list_next1129.i = add nuw i32 %storemerge28092941.i, 1
  %print_list_keep_going1110.i = icmp ult i32 %print_list_next1129.i, %list_len1104.i
  br i1 %print_list_keep_going1110.i, label %print_list_body1107.i, label %print_tuple_close1131.i, !llvm.loop !8

print_tuple_single_comma1130.i:                   ; preds = %print_list_value1114.peel.i
  %putchar2810.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1131.i

print_tuple_close1131.i:                          ; preds = %print_list_body1107.i, %print_tuple_single_comma1130.i, %print_tuple1045.i
  %puts2811.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after1048.i

print_dict_body1143.i:                            ; preds = %print_dict_value1150.peel.i, %print_dict_body1143.i
  %storemerge28062939.i = phi i32 [ %print_dict_next1176.i, %print_dict_body1143.i ], [ 1, %print_dict_value1150.peel.i ]
  %print_dict_comma_call1151.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_slot_base1152.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1153.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1152.i, i64 %36
  %dict_key_values_base1154.i = load ptr, ptr %dict_key_values_slot1153.i, align 8
  %39 = sext i32 %storemerge28062939.i to i64
  %dict_key_value_ptr1155.i = getelementptr inbounds double, ptr %dict_key_values_base1154.i, i64 %39
  %print_dict_key1156.i = load double, ptr %dict_key_value_ptr1155.i, align 8
  %dict_values_slot_base1162.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1163.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1162.i, i64 %36
  %dict_values_base1164.i = load ptr, ptr %dict_values_slot1163.i, align 8
  %dict_value_ptr1165.i = getelementptr inbounds double, ptr %dict_values_base1164.i, i64 %39
  %print_dict_value1166.i = load double, ptr %dict_value_ptr1165.i, align 8
  %print_inline_number_call1172.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1156.i)
  %print_dict_colon1173.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1174.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1166.i)
  %print_dict_next1176.i = add nuw i32 %storemerge28062939.i, 1
  %print_dict_keep_going1146.i = icmp ult i32 %print_dict_next1176.i, %dict_len1139.i
  br i1 %print_dict_keep_going1146.i, label %print_dict_body1143.i, label %print_dict_after1144.i, !llvm.loop !9

print_dict_after1144.i:                           ; preds = %print_dict_body1143.i, %print_dict_value1150.peel.i, %print_dict1046.i
  %puts2807.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after1048.i

dict_find_body1219.i:                             ; preds = %dict_find_body1219.i, %dict_find_body1219.lr.ph.i
  %dict_find_next124229442948.i = phi i32 [ 0, %dict_find_body1219.lr.ph.i ], [ %dict_find_next1242.i, %dict_find_body1219.i ]
  %dict_find_next_result124029452947.i = phi i32 [ -1, %dict_find_body1219.lr.ph.i ], [ %dict_find_next_result1240.i, %dict_find_body1219.i ]
  %dict_find_not_found_yet1225.i = icmp eq i32 %dict_find_next_result124029452947.i, -1
  %40 = sext i32 %dict_find_next124229442948.i to i64
  %dict_key_value_ptr1229.i = getelementptr inbounds double, ptr %dict_key_values_base1228.i, i64 %40
  %dict_key_value1230.i = load double, ptr %dict_key_value_ptr1229.i, align 8
  %dict_key_tag_ptr1234.i = getelementptr inbounds i32, ptr %dict_key_tags_base1233.i, i64 %40
  %dict_key_tag1235.i = load i32, ptr %dict_key_tag_ptr1234.i, align 4
  %value_tag_eq1236.i = icmp eq i32 %dict_key_tag1235.i, 0
  %value_eq1237.i = fcmp oeq double %dict_key_value1230.i, 3.000000e+00
  %runtime_eq1238.i = and i1 %value_eq1237.i, %value_tag_eq1236.i
  %dict_find_should_store1239.i = and i1 %dict_find_not_found_yet1225.i, %runtime_eq1238.i
  %dict_find_next_result1240.i = select i1 %dict_find_should_store1239.i, i32 %dict_find_next124229442948.i, i32 %dict_find_next_result124029452947.i
  %dict_find_next1242.i = add nuw i32 %dict_find_next124229442948.i, 1
  %dict_find_keep_going1222.i = icmp ult i32 %dict_find_next1242.i, %dict_len1215.i
  br i1 %dict_find_keep_going1222.i, label %dict_find_body1219.i, label %dict_find_after1220.i

dict_find_after1220.i:                            ; preds = %dict_find_body1219.i, %print_after1048.i
  %dict_find_next_result12402945.lcssa.i = phi i32 [ -1, %print_after1048.i ], [ %dict_find_next_result1240.i, %dict_find_body1219.i ]
  %dict_values_slot_base1244.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1245.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1244.i, i64 %3
  %dict_values_base1246.i = load ptr, ptr %dict_values_slot1245.i, align 8
  %41 = sext i32 %dict_find_next_result12402945.lcssa.i to i64
  %dict_value_ptr1247.i = getelementptr inbounds double, ptr %dict_values_base1246.i, i64 %41
  %dict_value_tags_slot_base1248.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1249.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1248.i, i64 %3
  %dict_value_tags_base1250.i = load ptr, ptr %dict_value_tags_slot1249.i, align 8
  %dict_value_tag_ptr1251.i = getelementptr inbounds i32, ptr %dict_value_tags_base1250.i, i64 %41
  %dict_value1252.i = load double, ptr %dict_value_ptr1247.i, align 8
  %dict_value_tag1253.i = load i32, ptr %dict_value_tag_ptr1251.i, align 4
  switch i32 %dict_value_tag1253.i, label %print_number1269.i [
    i32 1, label %print_bool1264.i
    i32 5, label %print_list1266.i
    i32 7, label %print_tuple1267.i
    i32 6, label %print_dict1268.i
    i32 4, label %print_string1265.i
  ]

print_bool1264.i:                                 ; preds = %dict_find_after1220.i
  %bool_true1280.i = fcmp ueq double %dict_value1252.i, 0.000000e+00
  br i1 %bool_true1280.i, label %print_false1282.i, label %print_true1281.i

print_string1265.i:                               ; preds = %dict_find_after1220.i
  %string_id1285.i = fptoui double %dict_value1252.i to i32
  switch i32 %string_id1285.i, label %print_after1270.i [
    i32 0, label %print_string_01287.i
    i32 1, label %print_string_11288.i
  ]

print_list1266.i:                                 ; preds = %dict_find_after1220.i
  %putchar2826.i = tail call i32 @putchar(i32 91)
  %list_len_id1292.i = fptoui double %dict_value1252.i to i32
  %list_length_ptr_base1293.i = load ptr, ptr @pyib_list_lengths, align 8
  %42 = sext i32 %list_len_id1292.i to i64
  %list_length_ptr1294.i = getelementptr inbounds i32, ptr %list_length_ptr_base1293.i, i64 %42
  %list_len1295.i = load i32, ptr %list_length_ptr1294.i, align 4
  %print_list_keep_going13012955.not.i = icmp eq i32 %list_len1295.i, 0
  br i1 %print_list_keep_going13012955.not.i, label %print_list_after1299.i, label %print_list_value1305.peel.i

print_list_value1305.peel.i:                      ; preds = %print_list1266.i
  %list_value_base_slot_base1308.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1309.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1308.peel.i, i64 %42
  %list_value_base1310.peel.i = load ptr, ptr %list_value_base_slot1309.peel.i, align 8
  %list_value1316.peel.i = load double, ptr %list_value_base1310.peel.i, align 8
  %print_inline_number_call1318.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1316.peel.i)
  %print_list_keep_going1301.peel.not.i = icmp eq i32 %list_len1295.i, 1
  br i1 %print_list_keep_going1301.peel.not.i, label %print_list_after1299.i, label %print_list_body1298.i

print_tuple1267.i:                                ; preds = %dict_find_after1220.i
  %putchar2822.i = tail call i32 @putchar(i32 40)
  %list_len_id1323.i = fptoui double %dict_value1252.i to i32
  %list_length_ptr_base1324.i = load ptr, ptr @pyib_list_lengths, align 8
  %43 = sext i32 %list_len_id1323.i to i64
  %list_length_ptr1325.i = getelementptr inbounds i32, ptr %list_length_ptr_base1324.i, i64 %43
  %list_len1326.i = load i32, ptr %list_length_ptr1325.i, align 4
  %cond3030.i = icmp eq i32 %list_len1326.i, 0
  br i1 %cond3030.i, label %print_tuple_close1353.i, label %print_list_value1336.peel.i

print_list_value1336.peel.i:                      ; preds = %print_tuple1267.i
  %list_value_base_slot_base1339.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1340.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1339.peel.i, i64 %43
  %list_value_base1341.peel.i = load ptr, ptr %list_value_base_slot1340.peel.i, align 8
  %list_value1347.peel.i = load double, ptr %list_value_base1341.peel.i, align 8
  %print_inline_number_call1349.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1347.peel.i)
  %cond3031.i = icmp eq i32 %list_len1326.i, 1
  br i1 %cond3031.i, label %print_tuple_single_comma1352.i, label %print_list_body1329.i

print_dict1268.i:                                 ; preds = %dict_find_after1220.i
  %putchar2819.i = tail call i32 @putchar(i32 123)
  %dict_len_id1358.i = fptoui double %dict_value1252.i to i32
  %dict_length_ptr_base1359.i = load ptr, ptr @pyib_dict_lengths, align 8
  %44 = sext i32 %dict_len_id1358.i to i64
  %dict_length_ptr1360.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1359.i, i64 %44
  %dict_len1361.i = load i32, ptr %dict_length_ptr1360.i, align 4
  %print_dict_keep_going13682951.not.i = icmp eq i32 %dict_len1361.i, 0
  br i1 %print_dict_keep_going13682951.not.i, label %print_dict_after1366.i, label %print_dict_value1372.peel.i

print_dict_value1372.peel.i:                      ; preds = %print_dict1268.i
  %dict_key_values_slot_base1374.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1375.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1374.peel.i, i64 %44
  %dict_key_values_base1376.peel.i = load ptr, ptr %dict_key_values_slot1375.peel.i, align 8
  %print_dict_key1378.peel.i = load double, ptr %dict_key_values_base1376.peel.i, align 8
  %dict_values_slot_base1384.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1385.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1384.peel.i, i64 %44
  %dict_values_base1386.peel.i = load ptr, ptr %dict_values_slot1385.peel.i, align 8
  %print_dict_value1388.peel.i = load double, ptr %dict_values_base1386.peel.i, align 8
  %print_inline_number_call1394.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1378.peel.i)
  %print_dict_colon1395.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1396.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1388.peel.i)
  %print_dict_keep_going1368.peel.not.i = icmp eq i32 %dict_len1361.i, 1
  br i1 %print_dict_keep_going1368.peel.not.i, label %print_dict_after1366.i, label %print_dict_body1365.i

print_number1269.i:                               ; preds = %dict_find_after1220.i
  %print_number_call1400.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value1252.i)
  br label %print_after1270.i

print_after1270.i:                                ; preds = %print_dict_after1366.i, %print_tuple_close1353.i, %print_list_after1299.i, %print_string_11288.i, %print_string_01287.i, %print_false1282.i, %print_true1281.i, %print_number1269.i, %print_string1265.i
  %dict_length_ptr_base1424.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1425.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1424.i, i64 %3
  %dict_len1426.i = load i32, ptr %dict_length_ptr1425.i, align 4
  %len_f64.i = uitofp i32 %dict_len1426.i to double
  %print_number_call1573.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %len_f64.i)
  %putchar2831.i = tail call i32 @putchar(i32 123)
  %dict_length_ptr_base1691.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1692.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1691.i, i64 %3
  %dict_len1693.i = load i32, ptr %dict_length_ptr1692.i, align 4
  %print_dict_keep_going17002957.not.i = icmp eq i32 %dict_len1693.i, 0
  br i1 %print_dict_keep_going17002957.not.i, label %print_dict_after1698.i, label %print_dict_value1704.peel.i

print_dict_value1704.peel.i:                      ; preds = %print_after1270.i
  %dict_key_values_slot_base1706.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1707.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1706.peel.i, i64 %3
  %dict_key_values_base1708.peel.i = load ptr, ptr %dict_key_values_slot1707.peel.i, align 8
  %print_dict_key1710.peel.i = load double, ptr %dict_key_values_base1708.peel.i, align 8
  %dict_values_slot_base1716.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1717.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1716.peel.i, i64 %3
  %dict_values_base1718.peel.i = load ptr, ptr %dict_values_slot1717.peel.i, align 8
  %print_dict_value1720.peel.i = load double, ptr %dict_values_base1718.peel.i, align 8
  %print_inline_number_call1726.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1710.peel.i)
  %print_dict_colon1727.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1728.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1720.peel.i)
  %print_dict_keep_going1700.peel.not.i = icmp eq i32 %dict_len1693.i, 1
  br i1 %print_dict_keep_going1700.peel.not.i, label %print_dict_after1698.i, label %print_dict_body1697.i

print_true1281.i:                                 ; preds = %print_bool1264.i
  %puts2830.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after1270.i

print_false1282.i:                                ; preds = %print_bool1264.i
  %puts2829.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after1270.i

print_string_01287.i:                             ; preds = %print_string1265.i
  %puts2818.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after1270.i

print_string_11288.i:                             ; preds = %print_string1265.i
  %puts2817.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after1270.i

print_list_body1298.i:                            ; preds = %print_list_value1305.peel.i, %print_list_body1298.i
  %storemerge28272956.i = phi i32 [ %print_list_next1320.i, %print_list_body1298.i ], [ 1, %print_list_value1305.peel.i ]
  %print_list_comma_call1306.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base1308.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1309.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1308.i, i64 %42
  %list_value_base1310.i = load ptr, ptr %list_value_base_slot1309.i, align 8
  %45 = sext i32 %storemerge28272956.i to i64
  %list_value_ptr1311.i = getelementptr inbounds double, ptr %list_value_base1310.i, i64 %45
  %list_value1316.i = load double, ptr %list_value_ptr1311.i, align 8
  %print_inline_number_call1318.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1316.i)
  %print_list_next1320.i = add nuw i32 %storemerge28272956.i, 1
  %print_list_keep_going1301.i = icmp ult i32 %print_list_next1320.i, %list_len1295.i
  br i1 %print_list_keep_going1301.i, label %print_list_body1298.i, label %print_list_after1299.i, !llvm.loop !10

print_list_after1299.i:                           ; preds = %print_list_body1298.i, %print_list_value1305.peel.i, %print_list1266.i
  %puts2828.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after1270.i

print_list_body1329.i:                            ; preds = %print_list_value1336.peel.i, %print_list_body1329.i
  %storemerge28232954.i = phi i32 [ %print_list_next1351.i, %print_list_body1329.i ], [ 1, %print_list_value1336.peel.i ]
  %print_list_comma_call1337.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base1339.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1340.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1339.i, i64 %43
  %list_value_base1341.i = load ptr, ptr %list_value_base_slot1340.i, align 8
  %46 = sext i32 %storemerge28232954.i to i64
  %list_value_ptr1342.i = getelementptr inbounds double, ptr %list_value_base1341.i, i64 %46
  %list_value1347.i = load double, ptr %list_value_ptr1342.i, align 8
  %print_inline_number_call1349.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1347.i)
  %print_list_next1351.i = add nuw i32 %storemerge28232954.i, 1
  %print_list_keep_going1332.i = icmp ult i32 %print_list_next1351.i, %list_len1326.i
  br i1 %print_list_keep_going1332.i, label %print_list_body1329.i, label %print_tuple_close1353.i, !llvm.loop !11

print_tuple_single_comma1352.i:                   ; preds = %print_list_value1336.peel.i
  %putchar2824.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1353.i

print_tuple_close1353.i:                          ; preds = %print_list_body1329.i, %print_tuple_single_comma1352.i, %print_tuple1267.i
  %puts2825.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after1270.i

print_dict_body1365.i:                            ; preds = %print_dict_value1372.peel.i, %print_dict_body1365.i
  %storemerge28202952.i = phi i32 [ %print_dict_next1398.i, %print_dict_body1365.i ], [ 1, %print_dict_value1372.peel.i ]
  %print_dict_comma_call1373.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_slot_base1374.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1375.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1374.i, i64 %44
  %dict_key_values_base1376.i = load ptr, ptr %dict_key_values_slot1375.i, align 8
  %47 = sext i32 %storemerge28202952.i to i64
  %dict_key_value_ptr1377.i = getelementptr inbounds double, ptr %dict_key_values_base1376.i, i64 %47
  %print_dict_key1378.i = load double, ptr %dict_key_value_ptr1377.i, align 8
  %dict_values_slot_base1384.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1385.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1384.i, i64 %44
  %dict_values_base1386.i = load ptr, ptr %dict_values_slot1385.i, align 8
  %dict_value_ptr1387.i = getelementptr inbounds double, ptr %dict_values_base1386.i, i64 %47
  %print_dict_value1388.i = load double, ptr %dict_value_ptr1387.i, align 8
  %print_inline_number_call1394.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1378.i)
  %print_dict_colon1395.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1396.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1388.i)
  %print_dict_next1398.i = add nuw i32 %storemerge28202952.i, 1
  %print_dict_keep_going1368.i = icmp ult i32 %print_dict_next1398.i, %dict_len1361.i
  br i1 %print_dict_keep_going1368.i, label %print_dict_body1365.i, label %print_dict_after1366.i, !llvm.loop !12

print_dict_after1366.i:                           ; preds = %print_dict_body1365.i, %print_dict_value1372.peel.i, %print_dict1268.i
  %puts2821.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after1270.i

print_dict_body1697.i:                            ; preds = %print_dict_value1704.peel.i, %print_dict_body1697.i
  %storemerge28322958.i = phi i32 [ %print_dict_next1730.i, %print_dict_body1697.i ], [ 1, %print_dict_value1704.peel.i ]
  %print_dict_comma_call1705.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_slot_base1706.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1707.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1706.i, i64 %3
  %dict_key_values_base1708.i = load ptr, ptr %dict_key_values_slot1707.i, align 8
  %48 = sext i32 %storemerge28322958.i to i64
  %dict_key_value_ptr1709.i = getelementptr inbounds double, ptr %dict_key_values_base1708.i, i64 %48
  %print_dict_key1710.i = load double, ptr %dict_key_value_ptr1709.i, align 8
  %dict_values_slot_base1716.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1717.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1716.i, i64 %3
  %dict_values_base1718.i = load ptr, ptr %dict_values_slot1717.i, align 8
  %dict_value_ptr1719.i = getelementptr inbounds double, ptr %dict_values_base1718.i, i64 %48
  %print_dict_value1720.i = load double, ptr %dict_value_ptr1719.i, align 8
  %print_inline_number_call1726.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1710.i)
  %print_dict_colon1727.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1728.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1720.i)
  %print_dict_next1730.i = add nuw i32 %storemerge28322958.i, 1
  %print_dict_keep_going1700.i = icmp ult i32 %print_dict_next1730.i, %dict_len1693.i
  br i1 %print_dict_keep_going1700.i, label %print_dict_body1697.i, label %print_dict_after1698.i, !llvm.loop !13

print_dict_after1698.i:                           ; preds = %print_dict_body1697.i, %print_dict_value1704.peel.i, %print_after1270.i
  %puts2833.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  %list_id1751.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1752.i = add i32 %list_id1751.i, 1
  store i32 %next_list_id1752.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1753.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1754.not.i = icmp ult i32 %list_id1751.i, %list_table_capacity1753.i
  br i1 %list_table_needs_growth1754.not.i, label %list_table_grow_after1756.i, label %list_table_grow1755.i

list_table_grow1755.i:                            ; preds = %print_dict_after1698.i
  %list_table_is_empty1757.i = icmp eq i32 %list_table_capacity1753.i, 0
  %list_table_doubled1758.i = shl i32 %list_table_capacity1753.i, 1
  %list_table_new_capacity1759.i = select i1 %list_table_is_empty1757.i, i32 256, i32 %list_table_doubled1758.i
  %list_table_ptr_bytes1760.i = shl i32 %list_table_new_capacity1759.i, 3
  %list_table_i32_bytes1761.i = shl i32 %list_table_new_capacity1759.i, 2
  %list_table_old1762.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1763.i = tail call ptr @realloc(ptr %list_table_old1762.i, i32 %list_table_ptr_bytes1760.i)
  store ptr %list_table_new1763.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1764.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1765.i = tail call ptr @realloc(ptr %list_table_old1764.i, i32 %list_table_ptr_bytes1760.i)
  store ptr %list_table_new1765.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1766.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1767.i = tail call ptr @realloc(ptr %list_table_old1766.i, i32 %list_table_i32_bytes1761.i)
  store ptr %list_table_new1767.i, ptr @pyib_list_lengths, align 8
  %list_table_old1768.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1769.i = tail call ptr @realloc(ptr %list_table_old1768.i, i32 %list_table_i32_bytes1761.i)
  store ptr %list_table_new1769.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1759.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1756.i

list_table_grow_after1756.i:                      ; preds = %list_table_grow1755.i, %print_dict_after1698.i
  %list_length_ptr_base1770.i = load ptr, ptr @pyib_list_lengths, align 8
  %49 = sext i32 %list_id1751.i to i64
  %list_length_ptr1771.i = getelementptr inbounds i32, ptr %list_length_ptr_base1770.i, i64 %49
  store i32 0, ptr %list_length_ptr1771.i, align 4
  %list_capacity_ptr_base1772.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1773.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1772.i, i64 %49
  store i32 8, ptr %list_capacity_ptr1773.i, align 4
  %list_values_alloc1774.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1775.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1776.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1777.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1776.i, i64 %49
  %list_tag_base_slot_base1778.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1779.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1778.i, i64 %49
  store ptr %list_values_alloc1774.i, ptr %list_value_base_slot1777.i, align 8
  store ptr %list_tags_alloc1775.i, ptr %list_tag_base_slot1779.i, align 8
  %list_length_ptr_base1782.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1783.i = getelementptr inbounds i32, ptr %list_length_ptr_base1782.i, i64 %49
  %list_len1784.i = load i32, ptr %list_length_ptr1783.i, align 4
  %list_capacity_ptr_base1786.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1787.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1786.i, i64 %49
  %list_capacity1788.i = load i32, ptr %list_capacity_ptr1787.i, align 4
  %list_needs_growth1789.not.i = icmp ult i32 %list_len1784.i, %list_capacity1788.i
  br i1 %list_needs_growth1789.not.i, label %list_grow_after1791.i, label %list_grow1790.i

list_grow1790.i:                                  ; preds = %list_table_grow_after1756.i
  %list_capacity_doubled1792.i = shl i32 %list_capacity1788.i, 1
  %list_required_capacity1793.i = add i32 %list_len1784.i, 1
  %list_new_capacity1795.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1792.i, i32 %list_required_capacity1793.i)
  %list_value_bytes1796.i = shl i32 %list_new_capacity1795.i, 3
  %list_tag_bytes1797.i = shl i32 %list_new_capacity1795.i, 2
  %old_list_values1802.i = load ptr, ptr %list_value_base_slot1777.i, align 8
  %new_list_values1804.i = tail call ptr @realloc(ptr %old_list_values1802.i, i32 %list_value_bytes1796.i)
  %new_list_tags1805.i = tail call ptr @realloc(ptr %list_tags_alloc1775.i, i32 %list_tag_bytes1797.i)
  store ptr %new_list_values1804.i, ptr %list_value_base_slot1777.i, align 8
  store ptr %new_list_tags1805.i, ptr %list_tag_base_slot1779.i, align 8
  store i32 %list_new_capacity1795.i, ptr %list_capacity_ptr1787.i, align 4
  br label %list_grow_after1791.i

list_grow_after1791.i:                            ; preds = %list_grow1790.i, %list_table_grow_after1756.i
  %list_value_base_slot_base1807.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1808.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1807.i, i64 %49
  %list_value_base1809.i = load ptr, ptr %list_value_base_slot1808.i, align 8
  %50 = sext i32 %list_len1784.i to i64
  %list_value_ptr1810.i = getelementptr inbounds double, ptr %list_value_base1809.i, i64 %50
  %list_tag_base_slot_base1811.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1812.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1811.i, i64 %49
  %list_tag_base1813.i = load ptr, ptr %list_tag_base_slot1812.i, align 8
  %list_tag_ptr1814.i = getelementptr inbounds i32, ptr %list_tag_base1813.i, i64 %50
  store double 0.000000e+00, ptr %list_value_ptr1810.i, align 8
  store i32 4, ptr %list_tag_ptr1814.i, align 4
  %list_len_inc1815.i = add i32 %list_len1784.i, 1
  store i32 %list_len_inc1815.i, ptr %list_length_ptr1783.i, align 4
  %list_length_ptr_base1817.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1818.i = getelementptr inbounds i32, ptr %list_length_ptr_base1817.i, i64 %49
  %list_len1819.i = load i32, ptr %list_length_ptr1818.i, align 4
  %list_capacity_ptr_base1821.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1822.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1821.i, i64 %49
  %list_capacity1823.i = load i32, ptr %list_capacity_ptr1822.i, align 4
  %list_needs_growth1824.not.i = icmp ult i32 %list_len1819.i, %list_capacity1823.i
  br i1 %list_needs_growth1824.not.i, label %list_grow_after1826.i, label %list_grow1825.i

list_grow1825.i:                                  ; preds = %list_grow_after1791.i
  %list_capacity_doubled1827.i = shl i32 %list_capacity1823.i, 1
  %list_required_capacity1828.i = add i32 %list_len1819.i, 1
  %list_new_capacity1830.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1827.i, i32 %list_required_capacity1828.i)
  %list_value_bytes1831.i = shl i32 %list_new_capacity1830.i, 3
  %list_tag_bytes1832.i = shl i32 %list_new_capacity1830.i, 2
  %old_list_values1837.i = load ptr, ptr %list_value_base_slot1808.i, align 8
  %old_list_tags1838.i = load ptr, ptr %list_tag_base_slot1812.i, align 8
  %new_list_values1839.i = tail call ptr @realloc(ptr %old_list_values1837.i, i32 %list_value_bytes1831.i)
  %new_list_tags1840.i = tail call ptr @realloc(ptr %old_list_tags1838.i, i32 %list_tag_bytes1832.i)
  store ptr %new_list_values1839.i, ptr %list_value_base_slot1808.i, align 8
  store ptr %new_list_tags1840.i, ptr %list_tag_base_slot1812.i, align 8
  store i32 %list_new_capacity1830.i, ptr %list_capacity_ptr1822.i, align 4
  br label %list_grow_after1826.i

list_grow_after1826.i:                            ; preds = %list_grow1825.i, %list_grow_after1791.i
  %list_value_base_slot_base1842.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1843.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1842.i, i64 %49
  %list_value_base1844.i = load ptr, ptr %list_value_base_slot1843.i, align 8
  %51 = sext i32 %list_len1819.i to i64
  %list_value_ptr1845.i = getelementptr inbounds double, ptr %list_value_base1844.i, i64 %51
  %list_tag_base_slot_base1846.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1847.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1846.i, i64 %49
  %list_tag_base1848.i = load ptr, ptr %list_tag_base_slot1847.i, align 8
  %list_tag_ptr1849.i = getelementptr inbounds i32, ptr %list_tag_base1848.i, i64 %51
  store double 1.000000e+00, ptr %list_value_ptr1845.i, align 8
  store i32 4, ptr %list_tag_ptr1849.i, align 4
  %list_len_inc1850.i = add i32 %list_len1819.i, 1
  store i32 %list_len_inc1850.i, ptr %list_length_ptr1818.i, align 4
  %dict_id1873.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id1874.i = add i32 %dict_id1873.i, 1
  store i32 %next_dict_id1874.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity1875.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth1876.not.i = icmp ult i32 %dict_id1873.i, %dict_table_capacity1875.i
  br i1 %dict_table_needs_growth1876.not.i, label %dict_table_grow_after1878.i, label %dict_table_grow1877.i

dict_table_grow1877.i:                            ; preds = %list_grow_after1826.i
  %dict_table_is_empty1879.i = icmp eq i32 %dict_table_capacity1875.i, 0
  %dict_table_doubled1880.i = shl i32 %dict_table_capacity1875.i, 1
  %dict_table_new_capacity1881.i = select i1 %dict_table_is_empty1879.i, i32 256, i32 %dict_table_doubled1880.i
  %dict_table_ptr_bytes1882.i = shl i32 %dict_table_new_capacity1881.i, 3
  %dict_table_i32_bytes1883.i = shl i32 %dict_table_new_capacity1881.i, 2
  %dict_table_old1884.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new1885.i = tail call ptr @realloc(ptr %dict_table_old1884.i, i32 %dict_table_ptr_bytes1882.i)
  store ptr %dict_table_new1885.i, ptr @pyib_dict_key_values, align 8
  %dict_table_old1886.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1887.i = tail call ptr @realloc(ptr %dict_table_old1886.i, i32 %dict_table_ptr_bytes1882.i)
  store ptr %dict_table_new1887.i, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1888.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1889.i = tail call ptr @realloc(ptr %dict_table_old1888.i, i32 %dict_table_ptr_bytes1882.i)
  store ptr %dict_table_new1889.i, ptr @pyib_dict_values, align 8
  %dict_table_old1890.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1891.i = tail call ptr @realloc(ptr %dict_table_old1890.i, i32 %dict_table_ptr_bytes1882.i)
  store ptr %dict_table_new1891.i, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1892.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1893.i = tail call ptr @realloc(ptr %dict_table_old1892.i, i32 %dict_table_i32_bytes1883.i)
  store ptr %dict_table_new1893.i, ptr @pyib_dict_lengths, align 8
  %dict_table_old1894.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1895.i = tail call ptr @realloc(ptr %dict_table_old1894.i, i32 %dict_table_i32_bytes1883.i)
  store ptr %dict_table_new1895.i, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity1881.i, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after1878.i

dict_table_grow_after1878.i:                      ; preds = %dict_table_grow1877.i, %list_grow_after1826.i
  %dict_length_ptr_base1896.i = load ptr, ptr @pyib_dict_lengths, align 8
  %52 = sext i32 %dict_id1873.i to i64
  %dict_length_ptr1897.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1896.i, i64 %52
  store i32 0, ptr %dict_length_ptr1897.i, align 4
  %dict_capacity_ptr_base1898.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1899.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1898.i, i64 %52
  store i32 8, ptr %dict_capacity_ptr1899.i, align 4
  %dict_key_values_alloc1900.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc1901.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc1902.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc1903.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1904.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1905.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1904.i, i64 %52
  store ptr %dict_key_values_alloc1900.i, ptr %dict_key_values_slot1905.i, align 8
  %dict_key_tags_slot_base1906.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1907.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1906.i, i64 %52
  store ptr %dict_key_tags_alloc1901.i, ptr %dict_key_tags_slot1907.i, align 8
  %dict_values_slot_base1908.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1909.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1908.i, i64 %52
  store ptr %dict_values_alloc1902.i, ptr %dict_values_slot1909.i, align 8
  %dict_value_tags_slot_base1910.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1911.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1910.i, i64 %52
  store ptr %dict_value_tags_alloc1903.i, ptr %dict_value_tags_slot1911.i, align 8
  %list_value_base_slot_base1914.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1915.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1914.i, i64 %49
  %list_value_base1916.i = load ptr, ptr %list_value_base_slot1915.i, align 8
  %list_tag_base_slot_base1918.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1919.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1918.i, i64 %49
  %list_tag_base1920.i = load ptr, ptr %list_tag_base_slot1919.i, align 8
  %list_value1922.i = load double, ptr %list_value_base1916.i, align 8
  %list_tag1923.i = load i32, ptr %list_tag_base1920.i, align 4
  %dict_length_ptr_base1925.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1926.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1925.i, i64 %52
  %dict_len1927.i = load i32, ptr %dict_length_ptr1926.i, align 4
  %dict_find_keep_going19342961.not.i = icmp eq i32 %dict_len1927.i, 0
  br i1 %dict_find_keep_going19342961.not.i, label %dict_find_after1932.i, label %dict_find_body1931.lr.ph.i

dict_find_body1931.lr.ph.i:                       ; preds = %dict_table_grow_after1878.i
  %dict_key_values_base1940.i = load ptr, ptr %dict_key_values_slot1905.i, align 8
  %dict_key_tags_base1945.i = load ptr, ptr %dict_key_tags_slot1907.i, align 8
  br label %dict_find_body1931.i

dict_find_body1931.i:                             ; preds = %dict_find_body1931.i, %dict_find_body1931.lr.ph.i
  %dict_find_next195429592963.i = phi i32 [ 0, %dict_find_body1931.lr.ph.i ], [ %dict_find_next1954.i, %dict_find_body1931.i ]
  %dict_find_next_result195229602962.i = phi i32 [ -1, %dict_find_body1931.lr.ph.i ], [ %dict_find_next_result1952.i, %dict_find_body1931.i ]
  %dict_find_not_found_yet1937.i = icmp eq i32 %dict_find_next_result195229602962.i, -1
  %53 = sext i32 %dict_find_next195429592963.i to i64
  %dict_key_value_ptr1941.i = getelementptr inbounds double, ptr %dict_key_values_base1940.i, i64 %53
  %dict_key_value1942.i = load double, ptr %dict_key_value_ptr1941.i, align 8
  %dict_key_tag_ptr1946.i = getelementptr inbounds i32, ptr %dict_key_tags_base1945.i, i64 %53
  %dict_key_tag1947.i = load i32, ptr %dict_key_tag_ptr1946.i, align 4
  %value_tag_eq1948.i = icmp eq i32 %dict_key_tag1947.i, %list_tag1923.i
  %value_eq1949.i = fcmp oeq double %dict_key_value1942.i, %list_value1922.i
  %runtime_eq1950.i = and i1 %value_eq1949.i, %value_tag_eq1948.i
  %dict_find_should_store1951.i = and i1 %dict_find_not_found_yet1937.i, %runtime_eq1950.i
  %dict_find_next_result1952.i = select i1 %dict_find_should_store1951.i, i32 %dict_find_next195429592963.i, i32 %dict_find_next_result195229602962.i
  %dict_find_next1954.i = add nuw i32 %dict_find_next195429592963.i, 1
  %dict_find_keep_going1934.i = icmp ult i32 %dict_find_next1954.i, %dict_len1927.i
  br i1 %dict_find_keep_going1934.i, label %dict_find_body1931.i, label %dict_find_after1932.i

dict_find_after1932.i:                            ; preds = %dict_find_body1931.i, %dict_table_grow_after1878.i
  %dict_find_next_result19522960.lcssa.i = phi i32 [ -1, %dict_table_grow_after1878.i ], [ %dict_find_next_result1952.i, %dict_find_body1931.i ]
  %dict_not_found1956.i = icmp eq i32 %dict_find_next_result19522960.lcssa.i, -1
  %dict_capacity_ptr_base1957.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1958.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1957.i, i64 %52
  %dict_capacity1959.i = load i32, ptr %dict_capacity_ptr1958.i, align 4
  %dict_needs_growth1960.not.i = icmp ult i32 %dict_len1927.i, %dict_capacity1959.i
  br i1 %dict_needs_growth1960.not.i, label %dict_grow_after1962.i, label %dict_grow1961.i

dict_grow1961.i:                                  ; preds = %dict_find_after1932.i
  %dict_capacity_doubled1963.i = shl i32 %dict_capacity1959.i, 1
  %dict_value_bytes1964.i = shl i32 %dict_capacity1959.i, 4
  %dict_tag_bytes1965.i = shl i32 %dict_capacity1959.i, 3
  %dict_key_values1974.i = load ptr, ptr %dict_key_values_slot1905.i, align 8
  %dict_key_values1975.i = tail call ptr @realloc(ptr %dict_key_values1974.i, i32 %dict_value_bytes1964.i)
  store ptr %dict_key_values1975.i, ptr %dict_key_values_slot1905.i, align 8
  %dict_key_tags1976.i = load ptr, ptr %dict_key_tags_slot1907.i, align 8
  %dict_key_tags1977.i = tail call ptr @realloc(ptr %dict_key_tags1976.i, i32 %dict_tag_bytes1965.i)
  store ptr %dict_key_tags1977.i, ptr %dict_key_tags_slot1907.i, align 8
  %dict_values1978.i = load ptr, ptr %dict_values_slot1909.i, align 8
  %dict_values1979.i = tail call ptr @realloc(ptr %dict_values1978.i, i32 %dict_value_bytes1964.i)
  store ptr %dict_values1979.i, ptr %dict_values_slot1909.i, align 8
  %dict_value_tags1980.i = load ptr, ptr %dict_value_tags_slot1911.i, align 8
  %dict_value_tags1981.i = tail call ptr @realloc(ptr %dict_value_tags1980.i, i32 %dict_tag_bytes1965.i)
  store ptr %dict_value_tags1981.i, ptr %dict_value_tags_slot1911.i, align 8
  store i32 %dict_capacity_doubled1963.i, ptr %dict_capacity_ptr1958.i, align 4
  br label %dict_grow_after1962.i

dict_grow_after1962.i:                            ; preds = %dict_grow1961.i, %dict_find_after1932.i
  %dict_store_index1982.i = select i1 %dict_not_found1956.i, i32 %dict_len1927.i, i32 %dict_find_next_result19522960.lcssa.i
  %dict_key_values_slot_base1983.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1984.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1983.i, i64 %52
  %dict_key_values_base1985.i = load ptr, ptr %dict_key_values_slot1984.i, align 8
  %54 = sext i32 %dict_store_index1982.i to i64
  %dict_key_value_ptr1986.i = getelementptr inbounds double, ptr %dict_key_values_base1985.i, i64 %54
  store double %list_value1922.i, ptr %dict_key_value_ptr1986.i, align 8
  %dict_key_tags_slot_base1987.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1988.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1987.i, i64 %52
  %dict_key_tags_base1989.i = load ptr, ptr %dict_key_tags_slot1988.i, align 8
  %dict_key_tag_ptr1990.i = getelementptr inbounds i32, ptr %dict_key_tags_base1989.i, i64 %54
  store i32 %list_tag1923.i, ptr %dict_key_tag_ptr1990.i, align 4
  %dict_values_slot_base1991.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1992.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1991.i, i64 %52
  %dict_values_base1993.i = load ptr, ptr %dict_values_slot1992.i, align 8
  %dict_value_ptr1994.i = getelementptr inbounds double, ptr %dict_values_base1993.i, i64 %54
  store double 4.000000e+00, ptr %dict_value_ptr1994.i, align 8
  %dict_value_tags_slot_base1995.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1996.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1995.i, i64 %52
  %dict_value_tags_base1997.i = load ptr, ptr %dict_value_tags_slot1996.i, align 8
  %dict_value_tag_ptr1998.i = getelementptr inbounds i32, ptr %dict_value_tags_base1997.i, i64 %54
  store i32 0, ptr %dict_value_tag_ptr1998.i, align 4
  %dict_len_inc1999.i = zext i1 %dict_not_found1956.i to i32
  %dict_next_len2000.i = add i32 %dict_len1927.i, %dict_len_inc1999.i
  store i32 %dict_next_len2000.i, ptr %dict_length_ptr1926.i, align 4
  %list_value_base_slot_base2002.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2003.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2002.i, i64 %49
  %list_value_base2004.i = load ptr, ptr %list_value_base_slot2003.i, align 8
  %list_value_ptr2005.i = getelementptr inbounds nuw i8, ptr %list_value_base2004.i, i64 8
  %list_tag_base_slot_base2006.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2007.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2006.i, i64 %49
  %list_tag_base2008.i = load ptr, ptr %list_tag_base_slot2007.i, align 8
  %list_tag_ptr2009.i = getelementptr inbounds nuw i8, ptr %list_tag_base2008.i, i64 4
  %list_value2010.i = load double, ptr %list_value_ptr2005.i, align 8
  %list_tag2011.i = load i32, ptr %list_tag_ptr2009.i, align 4
  %dict_length_ptr_base2013.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2014.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2013.i, i64 %52
  %dict_len2015.i = load i32, ptr %dict_length_ptr2014.i, align 4
  %dict_find_keep_going20222968.not.i = icmp eq i32 %dict_len2015.i, 0
  br i1 %dict_find_keep_going20222968.not.i, label %dict_find_after2020.i, label %dict_find_body2019.lr.ph.i

dict_find_body2019.lr.ph.i:                       ; preds = %dict_grow_after1962.i
  %dict_key_values_base2028.i = load ptr, ptr %dict_key_values_slot1984.i, align 8
  %dict_key_tags_base2033.i = load ptr, ptr %dict_key_tags_slot1988.i, align 8
  br label %dict_find_body2019.i

dict_find_body2019.i:                             ; preds = %dict_find_body2019.i, %dict_find_body2019.lr.ph.i
  %dict_find_next204229662970.i = phi i32 [ 0, %dict_find_body2019.lr.ph.i ], [ %dict_find_next2042.i, %dict_find_body2019.i ]
  %dict_find_next_result204029672969.i = phi i32 [ -1, %dict_find_body2019.lr.ph.i ], [ %dict_find_next_result2040.i, %dict_find_body2019.i ]
  %dict_find_not_found_yet2025.i = icmp eq i32 %dict_find_next_result204029672969.i, -1
  %55 = sext i32 %dict_find_next204229662970.i to i64
  %dict_key_value_ptr2029.i = getelementptr inbounds double, ptr %dict_key_values_base2028.i, i64 %55
  %dict_key_value2030.i = load double, ptr %dict_key_value_ptr2029.i, align 8
  %dict_key_tag_ptr2034.i = getelementptr inbounds i32, ptr %dict_key_tags_base2033.i, i64 %55
  %dict_key_tag2035.i = load i32, ptr %dict_key_tag_ptr2034.i, align 4
  %value_tag_eq2036.i = icmp eq i32 %dict_key_tag2035.i, %list_tag2011.i
  %value_eq2037.i = fcmp oeq double %dict_key_value2030.i, %list_value2010.i
  %runtime_eq2038.i = and i1 %value_eq2037.i, %value_tag_eq2036.i
  %dict_find_should_store2039.i = and i1 %dict_find_not_found_yet2025.i, %runtime_eq2038.i
  %dict_find_next_result2040.i = select i1 %dict_find_should_store2039.i, i32 %dict_find_next204229662970.i, i32 %dict_find_next_result204029672969.i
  %dict_find_next2042.i = add nuw i32 %dict_find_next204229662970.i, 1
  %dict_find_keep_going2022.i = icmp ult i32 %dict_find_next2042.i, %dict_len2015.i
  br i1 %dict_find_keep_going2022.i, label %dict_find_body2019.i, label %dict_find_after2020.i

dict_find_after2020.i:                            ; preds = %dict_find_body2019.i, %dict_grow_after1962.i
  %dict_find_next_result20402967.lcssa.i = phi i32 [ -1, %dict_grow_after1962.i ], [ %dict_find_next_result2040.i, %dict_find_body2019.i ]
  %dict_not_found2044.i = icmp eq i32 %dict_find_next_result20402967.lcssa.i, -1
  %dict_capacity_ptr_base2045.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2046.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2045.i, i64 %52
  %dict_capacity2047.i = load i32, ptr %dict_capacity_ptr2046.i, align 4
  %dict_needs_growth2048.not.i = icmp ult i32 %dict_len2015.i, %dict_capacity2047.i
  br i1 %dict_needs_growth2048.not.i, label %dict_grow_after2050.i, label %dict_grow2049.i

dict_grow2049.i:                                  ; preds = %dict_find_after2020.i
  %dict_capacity_doubled2051.i = shl i32 %dict_capacity2047.i, 1
  %dict_value_bytes2052.i = shl i32 %dict_capacity2047.i, 4
  %dict_tag_bytes2053.i = shl i32 %dict_capacity2047.i, 3
  %dict_key_values2062.i = load ptr, ptr %dict_key_values_slot1984.i, align 8
  %dict_key_values2063.i = tail call ptr @realloc(ptr %dict_key_values2062.i, i32 %dict_value_bytes2052.i)
  store ptr %dict_key_values2063.i, ptr %dict_key_values_slot1984.i, align 8
  %dict_key_tags2064.i = load ptr, ptr %dict_key_tags_slot1988.i, align 8
  %dict_key_tags2065.i = tail call ptr @realloc(ptr %dict_key_tags2064.i, i32 %dict_tag_bytes2053.i)
  store ptr %dict_key_tags2065.i, ptr %dict_key_tags_slot1988.i, align 8
  %dict_values2066.i = load ptr, ptr %dict_values_slot1992.i, align 8
  %dict_values2067.i = tail call ptr @realloc(ptr %dict_values2066.i, i32 %dict_value_bytes2052.i)
  store ptr %dict_values2067.i, ptr %dict_values_slot1992.i, align 8
  %dict_value_tags2068.i = load ptr, ptr %dict_value_tags_slot1996.i, align 8
  %dict_value_tags2069.i = tail call ptr @realloc(ptr %dict_value_tags2068.i, i32 %dict_tag_bytes2053.i)
  store ptr %dict_value_tags2069.i, ptr %dict_value_tags_slot1996.i, align 8
  store i32 %dict_capacity_doubled2051.i, ptr %dict_capacity_ptr2046.i, align 4
  br label %dict_grow_after2050.i

dict_grow_after2050.i:                            ; preds = %dict_grow2049.i, %dict_find_after2020.i
  %dict_store_index2070.i = select i1 %dict_not_found2044.i, i32 %dict_len2015.i, i32 %dict_find_next_result20402967.lcssa.i
  %dict_key_values_slot_base2071.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2072.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2071.i, i64 %52
  %dict_key_values_base2073.i = load ptr, ptr %dict_key_values_slot2072.i, align 8
  %56 = sext i32 %dict_store_index2070.i to i64
  %dict_key_value_ptr2074.i = getelementptr inbounds double, ptr %dict_key_values_base2073.i, i64 %56
  store double %list_value2010.i, ptr %dict_key_value_ptr2074.i, align 8
  %dict_key_tags_slot_base2075.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2076.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2075.i, i64 %52
  %dict_key_tags_base2077.i = load ptr, ptr %dict_key_tags_slot2076.i, align 8
  %dict_key_tag_ptr2078.i = getelementptr inbounds i32, ptr %dict_key_tags_base2077.i, i64 %56
  store i32 %list_tag2011.i, ptr %dict_key_tag_ptr2078.i, align 4
  %dict_values_slot_base2079.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2080.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2079.i, i64 %52
  %dict_values_base2081.i = load ptr, ptr %dict_values_slot2080.i, align 8
  %dict_value_ptr2082.i = getelementptr inbounds double, ptr %dict_values_base2081.i, i64 %56
  store double 5.000000e+00, ptr %dict_value_ptr2082.i, align 8
  %dict_value_tags_slot_base2083.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2084.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2083.i, i64 %52
  %dict_value_tags_base2085.i = load ptr, ptr %dict_value_tags_slot2084.i, align 8
  %dict_value_tag_ptr2086.i = getelementptr inbounds i32, ptr %dict_value_tags_base2085.i, i64 %56
  store i32 0, ptr %dict_value_tag_ptr2086.i, align 4
  %dict_len_inc2087.i = zext i1 %dict_not_found2044.i to i32
  %dict_next_len2088.i = add i32 %dict_len2015.i, %dict_len_inc2087.i
  store i32 %dict_next_len2088.i, ptr %dict_length_ptr2014.i, align 4
  %dict_length_ptr_base2123.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2124.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2123.i, i64 %52
  %dict_len2125.i = load i32, ptr %dict_length_ptr2124.i, align 4
  %dict_find_keep_going21322975.not.i = icmp eq i32 %dict_len2125.i, 0
  br i1 %dict_find_keep_going21322975.not.i, label %dict_find_after2130.i, label %dict_find_body2129.lr.ph.i

dict_find_body2129.lr.ph.i:                       ; preds = %dict_grow_after2050.i
  %dict_key_values_base2138.i = load ptr, ptr %dict_key_values_slot2072.i, align 8
  %dict_key_tags_base2143.i = load ptr, ptr %dict_key_tags_slot2076.i, align 8
  br label %dict_find_body2129.i

dict_find_body2129.i:                             ; preds = %dict_find_body2129.i, %dict_find_body2129.lr.ph.i
  %dict_find_next215229732977.i = phi i32 [ 0, %dict_find_body2129.lr.ph.i ], [ %dict_find_next2152.i, %dict_find_body2129.i ]
  %dict_find_next_result215029742976.i = phi i32 [ -1, %dict_find_body2129.lr.ph.i ], [ %dict_find_next_result2150.i, %dict_find_body2129.i ]
  %dict_find_not_found_yet2135.i = icmp eq i32 %dict_find_next_result215029742976.i, -1
  %57 = sext i32 %dict_find_next215229732977.i to i64
  %dict_key_value_ptr2139.i = getelementptr inbounds double, ptr %dict_key_values_base2138.i, i64 %57
  %dict_key_value2140.i = load double, ptr %dict_key_value_ptr2139.i, align 8
  %dict_key_tag_ptr2144.i = getelementptr inbounds i32, ptr %dict_key_tags_base2143.i, i64 %57
  %dict_key_tag2145.i = load i32, ptr %dict_key_tag_ptr2144.i, align 4
  %value_tag_eq2146.i = icmp eq i32 %dict_key_tag2145.i, 4
  %value_eq2147.i = fcmp oeq double %dict_key_value2140.i, 0.000000e+00
  %runtime_eq2148.i = and i1 %value_eq2147.i, %value_tag_eq2146.i
  %dict_find_should_store2149.i = and i1 %dict_find_not_found_yet2135.i, %runtime_eq2148.i
  %dict_find_next_result2150.i = select i1 %dict_find_should_store2149.i, i32 %dict_find_next215229732977.i, i32 %dict_find_next_result215029742976.i
  %dict_find_next2152.i = add nuw i32 %dict_find_next215229732977.i, 1
  %dict_find_keep_going2132.i = icmp ult i32 %dict_find_next2152.i, %dict_len2125.i
  br i1 %dict_find_keep_going2132.i, label %dict_find_body2129.i, label %dict_find_after2130.i

dict_find_after2130.i:                            ; preds = %dict_find_body2129.i, %dict_grow_after2050.i
  %dict_find_next_result21502974.lcssa.i = phi i32 [ -1, %dict_grow_after2050.i ], [ %dict_find_next_result2150.i, %dict_find_body2129.i ]
  %dict_values_base2156.i = load ptr, ptr %dict_values_slot2080.i, align 8
  %58 = sext i32 %dict_find_next_result21502974.lcssa.i to i64
  %dict_value_ptr2157.i = getelementptr inbounds double, ptr %dict_values_base2156.i, i64 %58
  %dict_value_tags_base2160.i = load ptr, ptr %dict_value_tags_slot2084.i, align 8
  %dict_value_tag_ptr2161.i = getelementptr inbounds i32, ptr %dict_value_tags_base2160.i, i64 %58
  %dict_value2162.i = load double, ptr %dict_value_ptr2157.i, align 8
  %dict_value_tag2163.i = load i32, ptr %dict_value_tag_ptr2161.i, align 4
  switch i32 %dict_value_tag2163.i, label %print_number2179.i [
    i32 1, label %print_bool2174.i
    i32 5, label %print_list2176.i
    i32 7, label %print_tuple2177.i
    i32 6, label %print_dict2178.i
    i32 4, label %print_string2175.i
  ]

print_bool2174.i:                                 ; preds = %dict_find_after2130.i
  %bool_true2190.i = fcmp ueq double %dict_value2162.i, 0.000000e+00
  br i1 %bool_true2190.i, label %print_false2192.i, label %print_true2191.i

print_string2175.i:                               ; preds = %dict_find_after2130.i
  %string_id2195.i = fptoui double %dict_value2162.i to i32
  switch i32 %string_id2195.i, label %print_after2180.i [
    i32 0, label %print_string_02197.i
    i32 1, label %print_string_12198.i
  ]

print_list2176.i:                                 ; preds = %dict_find_after2130.i
  %putchar2843.i = tail call i32 @putchar(i32 91)
  %list_len_id2202.i = fptoui double %dict_value2162.i to i32
  %list_length_ptr_base2203.i = load ptr, ptr @pyib_list_lengths, align 8
  %59 = sext i32 %list_len_id2202.i to i64
  %list_length_ptr2204.i = getelementptr inbounds i32, ptr %list_length_ptr_base2203.i, i64 %59
  %list_len2205.i = load i32, ptr %list_length_ptr2204.i, align 4
  %print_list_keep_going22112984.not.i = icmp eq i32 %list_len2205.i, 0
  br i1 %print_list_keep_going22112984.not.i, label %print_list_after2209.i, label %print_list_value2215.peel.i

print_list_value2215.peel.i:                      ; preds = %print_list2176.i
  %list_value_base_slot_base2218.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2219.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2218.peel.i, i64 %59
  %list_value_base2220.peel.i = load ptr, ptr %list_value_base_slot2219.peel.i, align 8
  %list_value2226.peel.i = load double, ptr %list_value_base2220.peel.i, align 8
  %print_inline_number_call2228.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2226.peel.i)
  %print_list_keep_going2211.peel.not.i = icmp eq i32 %list_len2205.i, 1
  br i1 %print_list_keep_going2211.peel.not.i, label %print_list_after2209.i, label %print_list_body2208.i

print_tuple2177.i:                                ; preds = %dict_find_after2130.i
  %putchar2839.i = tail call i32 @putchar(i32 40)
  %list_len_id2233.i = fptoui double %dict_value2162.i to i32
  %list_length_ptr_base2234.i = load ptr, ptr @pyib_list_lengths, align 8
  %60 = sext i32 %list_len_id2233.i to i64
  %list_length_ptr2235.i = getelementptr inbounds i32, ptr %list_length_ptr_base2234.i, i64 %60
  %list_len2236.i = load i32, ptr %list_length_ptr2235.i, align 4
  %cond3032.i = icmp eq i32 %list_len2236.i, 0
  br i1 %cond3032.i, label %print_tuple_close2263.i, label %print_list_value2246.peel.i

print_list_value2246.peel.i:                      ; preds = %print_tuple2177.i
  %list_value_base_slot_base2249.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2250.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2249.peel.i, i64 %60
  %list_value_base2251.peel.i = load ptr, ptr %list_value_base_slot2250.peel.i, align 8
  %list_value2257.peel.i = load double, ptr %list_value_base2251.peel.i, align 8
  %print_inline_number_call2259.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2257.peel.i)
  %cond3033.i = icmp eq i32 %list_len2236.i, 1
  br i1 %cond3033.i, label %print_tuple_single_comma2262.i, label %print_list_body2239.i

print_dict2178.i:                                 ; preds = %dict_find_after2130.i
  %putchar2836.i = tail call i32 @putchar(i32 123)
  %dict_len_id2268.i = fptoui double %dict_value2162.i to i32
  %dict_length_ptr_base2269.i = load ptr, ptr @pyib_dict_lengths, align 8
  %61 = sext i32 %dict_len_id2268.i to i64
  %dict_length_ptr2270.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2269.i, i64 %61
  %dict_len2271.i = load i32, ptr %dict_length_ptr2270.i, align 4
  %print_dict_keep_going22782980.not.i = icmp eq i32 %dict_len2271.i, 0
  br i1 %print_dict_keep_going22782980.not.i, label %print_dict_after2276.i, label %print_dict_value2282.peel.i

print_dict_value2282.peel.i:                      ; preds = %print_dict2178.i
  %dict_key_values_slot_base2284.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2285.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2284.peel.i, i64 %61
  %dict_key_values_base2286.peel.i = load ptr, ptr %dict_key_values_slot2285.peel.i, align 8
  %print_dict_key2288.peel.i = load double, ptr %dict_key_values_base2286.peel.i, align 8
  %dict_values_slot_base2294.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2295.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2294.peel.i, i64 %61
  %dict_values_base2296.peel.i = load ptr, ptr %dict_values_slot2295.peel.i, align 8
  %print_dict_value2298.peel.i = load double, ptr %dict_values_base2296.peel.i, align 8
  %print_inline_number_call2304.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key2288.peel.i)
  %print_dict_colon2305.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call2306.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value2298.peel.i)
  %print_dict_keep_going2278.peel.not.i = icmp eq i32 %dict_len2271.i, 1
  br i1 %print_dict_keep_going2278.peel.not.i, label %print_dict_after2276.i, label %print_dict_body2275.i

print_number2179.i:                               ; preds = %dict_find_after2130.i
  %print_number_call2310.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value2162.i)
  br label %print_after2180.i

print_after2180.i:                                ; preds = %print_dict_after2276.i, %print_tuple_close2263.i, %print_list_after2209.i, %print_string_12198.i, %print_string_02197.i, %print_false2192.i, %print_true2191.i, %print_number2179.i, %print_string2175.i
  %dict_length_ptr_base2354.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2355.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2354.i, i64 %52
  %dict_len2356.i = load i32, ptr %dict_length_ptr2355.i, align 4
  %dict_find_keep_going23632988.not.i = icmp eq i32 %dict_len2356.i, 0
  br i1 %dict_find_keep_going23632988.not.i, label %dict_find_after2361.i, label %dict_find_body2360.lr.ph.i

dict_find_body2360.lr.ph.i:                       ; preds = %print_after2180.i
  %dict_key_values_slot_base2367.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2368.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2367.i, i64 %52
  %dict_key_values_base2369.i = load ptr, ptr %dict_key_values_slot2368.i, align 8
  %dict_key_tags_slot_base2372.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2373.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2372.i, i64 %52
  %dict_key_tags_base2374.i = load ptr, ptr %dict_key_tags_slot2373.i, align 8
  br label %dict_find_body2360.i

print_true2191.i:                                 ; preds = %print_bool2174.i
  %puts2847.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after2180.i

print_false2192.i:                                ; preds = %print_bool2174.i
  %puts2846.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after2180.i

print_string_02197.i:                             ; preds = %print_string2175.i
  %puts2835.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after2180.i

print_string_12198.i:                             ; preds = %print_string2175.i
  %puts2834.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after2180.i

print_list_body2208.i:                            ; preds = %print_list_value2215.peel.i, %print_list_body2208.i
  %storemerge28442985.i = phi i32 [ %print_list_next2230.i, %print_list_body2208.i ], [ 1, %print_list_value2215.peel.i ]
  %print_list_comma_call2216.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base2218.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2219.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2218.i, i64 %59
  %list_value_base2220.i = load ptr, ptr %list_value_base_slot2219.i, align 8
  %62 = sext i32 %storemerge28442985.i to i64
  %list_value_ptr2221.i = getelementptr inbounds double, ptr %list_value_base2220.i, i64 %62
  %list_value2226.i = load double, ptr %list_value_ptr2221.i, align 8
  %print_inline_number_call2228.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2226.i)
  %print_list_next2230.i = add nuw i32 %storemerge28442985.i, 1
  %print_list_keep_going2211.i = icmp ult i32 %print_list_next2230.i, %list_len2205.i
  br i1 %print_list_keep_going2211.i, label %print_list_body2208.i, label %print_list_after2209.i, !llvm.loop !14

print_list_after2209.i:                           ; preds = %print_list_body2208.i, %print_list_value2215.peel.i, %print_list2176.i
  %puts2845.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after2180.i

print_list_body2239.i:                            ; preds = %print_list_value2246.peel.i, %print_list_body2239.i
  %storemerge28402983.i = phi i32 [ %print_list_next2261.i, %print_list_body2239.i ], [ 1, %print_list_value2246.peel.i ]
  %print_list_comma_call2247.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base2249.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2250.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2249.i, i64 %60
  %list_value_base2251.i = load ptr, ptr %list_value_base_slot2250.i, align 8
  %63 = sext i32 %storemerge28402983.i to i64
  %list_value_ptr2252.i = getelementptr inbounds double, ptr %list_value_base2251.i, i64 %63
  %list_value2257.i = load double, ptr %list_value_ptr2252.i, align 8
  %print_inline_number_call2259.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2257.i)
  %print_list_next2261.i = add nuw i32 %storemerge28402983.i, 1
  %print_list_keep_going2242.i = icmp ult i32 %print_list_next2261.i, %list_len2236.i
  br i1 %print_list_keep_going2242.i, label %print_list_body2239.i, label %print_tuple_close2263.i, !llvm.loop !15

print_tuple_single_comma2262.i:                   ; preds = %print_list_value2246.peel.i
  %putchar2841.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2263.i

print_tuple_close2263.i:                          ; preds = %print_list_body2239.i, %print_tuple_single_comma2262.i, %print_tuple2177.i
  %puts2842.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after2180.i

print_dict_body2275.i:                            ; preds = %print_dict_value2282.peel.i, %print_dict_body2275.i
  %storemerge28372981.i = phi i32 [ %print_dict_next2308.i, %print_dict_body2275.i ], [ 1, %print_dict_value2282.peel.i ]
  %print_dict_comma_call2283.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_slot_base2284.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2285.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2284.i, i64 %61
  %dict_key_values_base2286.i = load ptr, ptr %dict_key_values_slot2285.i, align 8
  %64 = sext i32 %storemerge28372981.i to i64
  %dict_key_value_ptr2287.i = getelementptr inbounds double, ptr %dict_key_values_base2286.i, i64 %64
  %print_dict_key2288.i = load double, ptr %dict_key_value_ptr2287.i, align 8
  %dict_values_slot_base2294.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2295.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2294.i, i64 %61
  %dict_values_base2296.i = load ptr, ptr %dict_values_slot2295.i, align 8
  %dict_value_ptr2297.i = getelementptr inbounds double, ptr %dict_values_base2296.i, i64 %64
  %print_dict_value2298.i = load double, ptr %dict_value_ptr2297.i, align 8
  %print_inline_number_call2304.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key2288.i)
  %print_dict_colon2305.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call2306.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value2298.i)
  %print_dict_next2308.i = add nuw i32 %storemerge28372981.i, 1
  %print_dict_keep_going2278.i = icmp ult i32 %print_dict_next2308.i, %dict_len2271.i
  br i1 %print_dict_keep_going2278.i, label %print_dict_body2275.i, label %print_dict_after2276.i, !llvm.loop !16

print_dict_after2276.i:                           ; preds = %print_dict_body2275.i, %print_dict_value2282.peel.i, %print_dict2178.i
  %puts2838.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after2180.i

dict_find_body2360.i:                             ; preds = %dict_find_body2360.i, %dict_find_body2360.lr.ph.i
  %dict_find_next238329862990.i = phi i32 [ 0, %dict_find_body2360.lr.ph.i ], [ %dict_find_next2383.i, %dict_find_body2360.i ]
  %dict_find_next_result238129872989.i = phi i32 [ -1, %dict_find_body2360.lr.ph.i ], [ %dict_find_next_result2381.i, %dict_find_body2360.i ]
  %dict_find_not_found_yet2366.i = icmp eq i32 %dict_find_next_result238129872989.i, -1
  %65 = sext i32 %dict_find_next238329862990.i to i64
  %dict_key_value_ptr2370.i = getelementptr inbounds double, ptr %dict_key_values_base2369.i, i64 %65
  %dict_key_value2371.i = load double, ptr %dict_key_value_ptr2370.i, align 8
  %dict_key_tag_ptr2375.i = getelementptr inbounds i32, ptr %dict_key_tags_base2374.i, i64 %65
  %dict_key_tag2376.i = load i32, ptr %dict_key_tag_ptr2375.i, align 4
  %value_tag_eq2377.i = icmp eq i32 %dict_key_tag2376.i, 4
  %value_eq2378.i = fcmp oeq double %dict_key_value2371.i, 1.000000e+00
  %runtime_eq2379.i = and i1 %value_eq2378.i, %value_tag_eq2377.i
  %dict_find_should_store2380.i = and i1 %dict_find_not_found_yet2366.i, %runtime_eq2379.i
  %dict_find_next_result2381.i = select i1 %dict_find_should_store2380.i, i32 %dict_find_next238329862990.i, i32 %dict_find_next_result238129872989.i
  %dict_find_next2383.i = add nuw i32 %dict_find_next238329862990.i, 1
  %dict_find_keep_going2363.i = icmp ult i32 %dict_find_next2383.i, %dict_len2356.i
  br i1 %dict_find_keep_going2363.i, label %dict_find_body2360.i, label %dict_find_after2361.i

dict_find_after2361.i:                            ; preds = %dict_find_body2360.i, %print_after2180.i
  %dict_find_next_result23812987.lcssa.i = phi i32 [ -1, %print_after2180.i ], [ %dict_find_next_result2381.i, %dict_find_body2360.i ]
  %dict_not_found2385.i = icmp eq i32 %dict_find_next_result23812987.lcssa.i, -1
  %dict_capacity_ptr_base2386.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2387.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2386.i, i64 %52
  %dict_capacity2388.i = load i32, ptr %dict_capacity_ptr2387.i, align 4
  %dict_needs_growth2389.not.i = icmp ult i32 %dict_len2356.i, %dict_capacity2388.i
  br i1 %dict_needs_growth2389.not.i, label %dict_grow_after2391.i, label %dict_grow2390.i

dict_grow2390.i:                                  ; preds = %dict_find_after2361.i
  %dict_capacity_doubled2392.i = shl i32 %dict_capacity2388.i, 1
  %dict_value_bytes2393.i = shl i32 %dict_capacity2388.i, 4
  %dict_tag_bytes2394.i = shl i32 %dict_capacity2388.i, 3
  %dict_key_values_slot_base2395.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2396.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2395.i, i64 %52
  %dict_key_tags_slot_base2397.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2398.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2397.i, i64 %52
  %dict_values_slot_base2399.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2400.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2399.i, i64 %52
  %dict_value_tags_slot_base2401.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2402.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2401.i, i64 %52
  %dict_key_values2403.i = load ptr, ptr %dict_key_values_slot2396.i, align 8
  %dict_key_values2404.i = tail call ptr @realloc(ptr %dict_key_values2403.i, i32 %dict_value_bytes2393.i)
  store ptr %dict_key_values2404.i, ptr %dict_key_values_slot2396.i, align 8
  %dict_key_tags2405.i = load ptr, ptr %dict_key_tags_slot2398.i, align 8
  %dict_key_tags2406.i = tail call ptr @realloc(ptr %dict_key_tags2405.i, i32 %dict_tag_bytes2394.i)
  store ptr %dict_key_tags2406.i, ptr %dict_key_tags_slot2398.i, align 8
  %dict_values2407.i = load ptr, ptr %dict_values_slot2400.i, align 8
  %dict_values2408.i = tail call ptr @realloc(ptr %dict_values2407.i, i32 %dict_value_bytes2393.i)
  store ptr %dict_values2408.i, ptr %dict_values_slot2400.i, align 8
  %dict_value_tags2409.i = load ptr, ptr %dict_value_tags_slot2402.i, align 8
  %dict_value_tags2410.i = tail call ptr @realloc(ptr %dict_value_tags2409.i, i32 %dict_tag_bytes2394.i)
  store ptr %dict_value_tags2410.i, ptr %dict_value_tags_slot2402.i, align 8
  store i32 %dict_capacity_doubled2392.i, ptr %dict_capacity_ptr2387.i, align 4
  br label %dict_grow_after2391.i

dict_grow_after2391.i:                            ; preds = %dict_grow2390.i, %dict_find_after2361.i
  %dict_store_index2411.i = select i1 %dict_not_found2385.i, i32 %dict_len2356.i, i32 %dict_find_next_result23812987.lcssa.i
  %dict_key_values_slot_base2412.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2413.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2412.i, i64 %52
  %dict_key_values_base2414.i = load ptr, ptr %dict_key_values_slot2413.i, align 8
  %66 = sext i32 %dict_store_index2411.i to i64
  %dict_key_value_ptr2415.i = getelementptr inbounds double, ptr %dict_key_values_base2414.i, i64 %66
  store double 1.000000e+00, ptr %dict_key_value_ptr2415.i, align 8
  %dict_key_tags_slot_base2416.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2417.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2416.i, i64 %52
  %dict_key_tags_base2418.i = load ptr, ptr %dict_key_tags_slot2417.i, align 8
  %dict_key_tag_ptr2419.i = getelementptr inbounds i32, ptr %dict_key_tags_base2418.i, i64 %66
  store i32 4, ptr %dict_key_tag_ptr2419.i, align 4
  %dict_values_slot_base2420.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2421.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2420.i, i64 %52
  %dict_values_base2422.i = load ptr, ptr %dict_values_slot2421.i, align 8
  %dict_value_ptr2423.i = getelementptr inbounds double, ptr %dict_values_base2422.i, i64 %66
  store double 8.000000e+00, ptr %dict_value_ptr2423.i, align 8
  %dict_value_tags_slot_base2424.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2425.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2424.i, i64 %52
  %dict_value_tags_base2426.i = load ptr, ptr %dict_value_tags_slot2425.i, align 8
  %dict_value_tag_ptr2427.i = getelementptr inbounds i32, ptr %dict_value_tags_base2426.i, i64 %66
  store i32 0, ptr %dict_value_tag_ptr2427.i, align 4
  %dict_len_inc2428.i = zext i1 %dict_not_found2385.i to i32
  %dict_next_len2429.i = add i32 %dict_len2356.i, %dict_len_inc2428.i
  store i32 %dict_next_len2429.i, ptr %dict_length_ptr2355.i, align 4
  %dict_length_ptr_base2454.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2455.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2454.i, i64 %52
  %dict_len2456.i = load i32, ptr %dict_length_ptr2455.i, align 4
  %dict_find_keep_going24632995.not.i = icmp eq i32 %dict_len2456.i, 0
  br i1 %dict_find_keep_going24632995.not.i, label %dict_find_after2461.i, label %dict_find_body2460.lr.ph.i

dict_find_body2460.lr.ph.i:                       ; preds = %dict_grow_after2391.i
  %dict_key_values_base2469.i = load ptr, ptr %dict_key_values_slot2413.i, align 8
  %dict_key_tags_base2474.i = load ptr, ptr %dict_key_tags_slot2417.i, align 8
  br label %dict_find_body2460.i

dict_find_body2460.i:                             ; preds = %dict_find_body2460.i, %dict_find_body2460.lr.ph.i
  %dict_find_next248329932997.i = phi i32 [ 0, %dict_find_body2460.lr.ph.i ], [ %dict_find_next2483.i, %dict_find_body2460.i ]
  %dict_find_next_result248129942996.i = phi i32 [ -1, %dict_find_body2460.lr.ph.i ], [ %dict_find_next_result2481.i, %dict_find_body2460.i ]
  %dict_find_not_found_yet2466.i = icmp eq i32 %dict_find_next_result248129942996.i, -1
  %67 = sext i32 %dict_find_next248329932997.i to i64
  %dict_key_value_ptr2470.i = getelementptr inbounds double, ptr %dict_key_values_base2469.i, i64 %67
  %dict_key_value2471.i = load double, ptr %dict_key_value_ptr2470.i, align 8
  %dict_key_tag_ptr2475.i = getelementptr inbounds i32, ptr %dict_key_tags_base2474.i, i64 %67
  %dict_key_tag2476.i = load i32, ptr %dict_key_tag_ptr2475.i, align 4
  %value_tag_eq2477.i = icmp eq i32 %dict_key_tag2476.i, 4
  %value_eq2478.i = fcmp oeq double %dict_key_value2471.i, 1.000000e+00
  %runtime_eq2479.i = and i1 %value_eq2478.i, %value_tag_eq2477.i
  %dict_find_should_store2480.i = and i1 %dict_find_not_found_yet2466.i, %runtime_eq2479.i
  %dict_find_next_result2481.i = select i1 %dict_find_should_store2480.i, i32 %dict_find_next248329932997.i, i32 %dict_find_next_result248129942996.i
  %dict_find_next2483.i = add nuw i32 %dict_find_next248329932997.i, 1
  %dict_find_keep_going2463.i = icmp ult i32 %dict_find_next2483.i, %dict_len2456.i
  br i1 %dict_find_keep_going2463.i, label %dict_find_body2460.i, label %dict_find_after2461.i

dict_find_after2461.i:                            ; preds = %dict_find_body2460.i, %dict_grow_after2391.i
  %dict_find_next_result24812994.lcssa.i = phi i32 [ -1, %dict_grow_after2391.i ], [ %dict_find_next_result2481.i, %dict_find_body2460.i ]
  %dict_values_base2487.i = load ptr, ptr %dict_values_slot2421.i, align 8
  %68 = sext i32 %dict_find_next_result24812994.lcssa.i to i64
  %dict_value_ptr2488.i = getelementptr inbounds double, ptr %dict_values_base2487.i, i64 %68
  %dict_value_tags_base2491.i = load ptr, ptr %dict_value_tags_slot2425.i, align 8
  %dict_value_tag_ptr2492.i = getelementptr inbounds i32, ptr %dict_value_tags_base2491.i, i64 %68
  %dict_value2493.i = load double, ptr %dict_value_ptr2488.i, align 8
  %dict_value_tag2494.i = load i32, ptr %dict_value_tag_ptr2492.i, align 4
  switch i32 %dict_value_tag2494.i, label %print_number2510.i [
    i32 1, label %print_bool2505.i
    i32 5, label %print_list2507.i
    i32 7, label %print_tuple2508.i
    i32 6, label %print_dict2509.i
    i32 4, label %print_string2506.i
  ]

print_bool2505.i:                                 ; preds = %dict_find_after2461.i
  %bool_true2521.i = fcmp ueq double %dict_value2493.i, 0.000000e+00
  br i1 %bool_true2521.i, label %print_false2523.i, label %print_true2522.i

print_string2506.i:                               ; preds = %dict_find_after2461.i
  %string_id2526.i = fptoui double %dict_value2493.i to i32
  switch i32 %string_id2526.i, label %py_main.exit [
    i32 0, label %print_string_02528.i
    i32 1, label %print_string_12529.i
  ]

print_list2507.i:                                 ; preds = %dict_find_after2461.i
  %putchar2857.i = tail call i32 @putchar(i32 91)
  %list_len_id2533.i = fptoui double %dict_value2493.i to i32
  %list_length_ptr_base2534.i = load ptr, ptr @pyib_list_lengths, align 8
  %69 = sext i32 %list_len_id2533.i to i64
  %list_length_ptr2535.i = getelementptr inbounds i32, ptr %list_length_ptr_base2534.i, i64 %69
  %list_len2536.i = load i32, ptr %list_length_ptr2535.i, align 4
  %print_list_keep_going25423004.not.i = icmp eq i32 %list_len2536.i, 0
  br i1 %print_list_keep_going25423004.not.i, label %print_list_after2540.i, label %print_list_value2546.peel.i

print_list_value2546.peel.i:                      ; preds = %print_list2507.i
  %list_value_base_slot_base2549.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2550.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2549.peel.i, i64 %69
  %list_value_base2551.peel.i = load ptr, ptr %list_value_base_slot2550.peel.i, align 8
  %list_value2557.peel.i = load double, ptr %list_value_base2551.peel.i, align 8
  %print_inline_number_call2559.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2557.peel.i)
  %print_list_keep_going2542.peel.not.i = icmp eq i32 %list_len2536.i, 1
  br i1 %print_list_keep_going2542.peel.not.i, label %print_list_after2540.i, label %print_list_body2539.i

print_tuple2508.i:                                ; preds = %dict_find_after2461.i
  %putchar2853.i = tail call i32 @putchar(i32 40)
  %list_len_id2564.i = fptoui double %dict_value2493.i to i32
  %list_length_ptr_base2565.i = load ptr, ptr @pyib_list_lengths, align 8
  %70 = sext i32 %list_len_id2564.i to i64
  %list_length_ptr2566.i = getelementptr inbounds i32, ptr %list_length_ptr_base2565.i, i64 %70
  %list_len2567.i = load i32, ptr %list_length_ptr2566.i, align 4
  %cond3034.i = icmp eq i32 %list_len2567.i, 0
  br i1 %cond3034.i, label %print_tuple_close2594.i, label %print_list_value2577.peel.i

print_list_value2577.peel.i:                      ; preds = %print_tuple2508.i
  %list_value_base_slot_base2580.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2581.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2580.peel.i, i64 %70
  %list_value_base2582.peel.i = load ptr, ptr %list_value_base_slot2581.peel.i, align 8
  %list_value2588.peel.i = load double, ptr %list_value_base2582.peel.i, align 8
  %print_inline_number_call2590.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2588.peel.i)
  %cond3035.i = icmp eq i32 %list_len2567.i, 1
  br i1 %cond3035.i, label %print_tuple_single_comma2593.i, label %print_list_body2570.i

print_dict2509.i:                                 ; preds = %dict_find_after2461.i
  %putchar2850.i = tail call i32 @putchar(i32 123)
  %dict_len_id2599.i = fptoui double %dict_value2493.i to i32
  %dict_length_ptr_base2600.i = load ptr, ptr @pyib_dict_lengths, align 8
  %71 = sext i32 %dict_len_id2599.i to i64
  %dict_length_ptr2601.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2600.i, i64 %71
  %dict_len2602.i = load i32, ptr %dict_length_ptr2601.i, align 4
  %print_dict_keep_going26093000.not.i = icmp eq i32 %dict_len2602.i, 0
  br i1 %print_dict_keep_going26093000.not.i, label %print_dict_after2607.i, label %print_dict_value2613.peel.i

print_dict_value2613.peel.i:                      ; preds = %print_dict2509.i
  %dict_key_values_slot_base2615.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2616.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2615.peel.i, i64 %71
  %dict_key_values_base2617.peel.i = load ptr, ptr %dict_key_values_slot2616.peel.i, align 8
  %print_dict_key2619.peel.i = load double, ptr %dict_key_values_base2617.peel.i, align 8
  %dict_values_slot_base2625.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2626.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2625.peel.i, i64 %71
  %dict_values_base2627.peel.i = load ptr, ptr %dict_values_slot2626.peel.i, align 8
  %print_dict_value2629.peel.i = load double, ptr %dict_values_base2627.peel.i, align 8
  %print_inline_number_call2635.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key2619.peel.i)
  %print_dict_colon2636.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call2637.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value2629.peel.i)
  %print_dict_keep_going2609.peel.not.i = icmp eq i32 %dict_len2602.i, 1
  br i1 %print_dict_keep_going2609.peel.not.i, label %print_dict_after2607.i, label %print_dict_body2606.i

print_number2510.i:                               ; preds = %dict_find_after2461.i
  %print_number_call2641.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value2493.i)
  br label %py_main.exit

print_true2522.i:                                 ; preds = %print_bool2505.i
  %puts2861.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %py_main.exit

print_false2523.i:                                ; preds = %print_bool2505.i
  %puts2860.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %py_main.exit

print_string_02528.i:                             ; preds = %print_string2506.i
  %puts2849.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %py_main.exit

print_string_12529.i:                             ; preds = %print_string2506.i
  %puts2848.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %py_main.exit

print_list_body2539.i:                            ; preds = %print_list_value2546.peel.i, %print_list_body2539.i
  %storemerge28583005.i = phi i32 [ %print_list_next2561.i, %print_list_body2539.i ], [ 1, %print_list_value2546.peel.i ]
  %print_list_comma_call2547.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base2549.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2550.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2549.i, i64 %69
  %list_value_base2551.i = load ptr, ptr %list_value_base_slot2550.i, align 8
  %72 = sext i32 %storemerge28583005.i to i64
  %list_value_ptr2552.i = getelementptr inbounds double, ptr %list_value_base2551.i, i64 %72
  %list_value2557.i = load double, ptr %list_value_ptr2552.i, align 8
  %print_inline_number_call2559.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2557.i)
  %print_list_next2561.i = add nuw i32 %storemerge28583005.i, 1
  %print_list_keep_going2542.i = icmp ult i32 %print_list_next2561.i, %list_len2536.i
  br i1 %print_list_keep_going2542.i, label %print_list_body2539.i, label %print_list_after2540.i, !llvm.loop !17

print_list_after2540.i:                           ; preds = %print_list_body2539.i, %print_list_value2546.peel.i, %print_list2507.i
  %puts2859.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %py_main.exit

print_list_body2570.i:                            ; preds = %print_list_value2577.peel.i, %print_list_body2570.i
  %storemerge28543003.i = phi i32 [ %print_list_next2592.i, %print_list_body2570.i ], [ 1, %print_list_value2577.peel.i ]
  %print_list_comma_call2578.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base_slot_base2580.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2581.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2580.i, i64 %70
  %list_value_base2582.i = load ptr, ptr %list_value_base_slot2581.i, align 8
  %73 = sext i32 %storemerge28543003.i to i64
  %list_value_ptr2583.i = getelementptr inbounds double, ptr %list_value_base2582.i, i64 %73
  %list_value2588.i = load double, ptr %list_value_ptr2583.i, align 8
  %print_inline_number_call2590.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2588.i)
  %print_list_next2592.i = add nuw i32 %storemerge28543003.i, 1
  %print_list_keep_going2573.i = icmp ult i32 %print_list_next2592.i, %list_len2567.i
  br i1 %print_list_keep_going2573.i, label %print_list_body2570.i, label %print_tuple_close2594.i, !llvm.loop !18

print_tuple_single_comma2593.i:                   ; preds = %print_list_value2577.peel.i
  %putchar2855.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2594.i

print_tuple_close2594.i:                          ; preds = %print_list_body2570.i, %print_tuple_single_comma2593.i, %print_tuple2508.i
  %puts2856.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %py_main.exit

print_dict_body2606.i:                            ; preds = %print_dict_value2613.peel.i, %print_dict_body2606.i
  %storemerge28513001.i = phi i32 [ %print_dict_next2639.i, %print_dict_body2606.i ], [ 1, %print_dict_value2613.peel.i ]
  %print_dict_comma_call2614.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_slot_base2615.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2616.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2615.i, i64 %71
  %dict_key_values_base2617.i = load ptr, ptr %dict_key_values_slot2616.i, align 8
  %74 = sext i32 %storemerge28513001.i to i64
  %dict_key_value_ptr2618.i = getelementptr inbounds double, ptr %dict_key_values_base2617.i, i64 %74
  %print_dict_key2619.i = load double, ptr %dict_key_value_ptr2618.i, align 8
  %dict_values_slot_base2625.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2626.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2625.i, i64 %71
  %dict_values_base2627.i = load ptr, ptr %dict_values_slot2626.i, align 8
  %dict_value_ptr2628.i = getelementptr inbounds double, ptr %dict_values_base2627.i, i64 %74
  %print_dict_value2629.i = load double, ptr %dict_value_ptr2628.i, align 8
  %print_inline_number_call2635.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key2619.i)
  %print_dict_colon2636.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call2637.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value2629.i)
  %print_dict_next2639.i = add nuw i32 %storemerge28513001.i, 1
  %print_dict_keep_going2609.i = icmp ult i32 %print_dict_next2639.i, %dict_len2602.i
  br i1 %print_dict_keep_going2609.i, label %print_dict_body2606.i, label %print_dict_after2607.i, !llvm.loop !19

print_dict_after2607.i:                           ; preds = %print_dict_body2606.i, %print_dict_value2613.peel.i, %print_dict2509.i
  %puts2852.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_string2506.i, %print_number2510.i, %print_true2522.i, %print_false2523.i, %print_string_02528.i, %print_string_12529.i, %print_list_after2540.i, %print_tuple_close2594.i, %print_dict_after2607.i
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
!10 = distinct !{!10, !1}
!11 = distinct !{!11, !1}
!12 = distinct !{!12, !1}
!13 = distinct !{!13, !1}
!14 = distinct !{!14, !1}
!15 = distinct !{!15, !1}
!16 = distinct !{!16, !1}
!17 = distinct !{!17, !1}
!18 = distinct !{!18, !1}
!19 = distinct !{!19, !1}
