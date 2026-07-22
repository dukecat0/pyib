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
@dict_comma.134 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.136 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.137 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.139 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [2 x i8] c"a\00", align 1
@str_data_1 = private unnamed_addr constant [2 x i8] c"b\00", align 1
@str.165 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.166 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.167 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.168 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.169 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 32)
  %string_lengths_alloc = tail call ptr @malloc(i32 16)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 1, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 1, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str.169, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 4, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 24
  store ptr @str.168, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 12
  store i32 5, ptr %string_init_len_slot6, align 4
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
  %dict_find_keep_going2852.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going2852.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %dict_table_grow_after.i
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next28502854.i = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i, %dict_find_body.i ]
  %dict_find_next_result28512853.i = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result28512853.i, -1
  %4 = sext i32 %dict_find_next28502854.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %4
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %4
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, %list_tag.i
  %value_eq.i = fcmp oeq double %dict_key_value.i, %list_value.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next28502854.i, i32 %dict_find_next_result28512853.i
  %dict_find_next.i = add nuw i32 %dict_find_next28502854.i, 1
  %dict_find_keep_going.i = icmp ult i32 %dict_find_next.i, %dict_len.i
  br i1 %dict_find_keep_going.i, label %dict_find_body.i, label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i, %dict_table_grow_after.i
  %dict_find_next_result2851.lcssa.i = phi i32 [ -1, %dict_table_grow_after.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result2851.lcssa.i, -1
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
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result2851.lcssa.i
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
  %dict_find_keep_going1502858.not.i = icmp eq i32 %dict_len143.i, 0
  br i1 %dict_find_keep_going1502858.not.i, label %dict_find_after148.i, label %dict_find_body147.lr.ph.i

dict_find_body147.lr.ph.i:                        ; preds = %dict_grow_after.i
  %dict_key_values_base156.i = load ptr, ptr %dict_key_values_slot118.i, align 8
  %dict_key_tags_base161.i = load ptr, ptr %dict_key_tags_slot122.i, align 8
  br label %dict_find_body147.i

dict_find_body147.i:                              ; preds = %dict_find_body147.i, %dict_find_body147.lr.ph.i
  %dict_find_next17028562860.i = phi i32 [ 0, %dict_find_body147.lr.ph.i ], [ %dict_find_next170.i, %dict_find_body147.i ]
  %dict_find_next_result16828572859.i = phi i32 [ -1, %dict_find_body147.lr.ph.i ], [ %dict_find_next_result168.i, %dict_find_body147.i ]
  %dict_find_not_found_yet153.i = icmp eq i32 %dict_find_next_result16828572859.i, -1
  %6 = sext i32 %dict_find_next17028562860.i to i64
  %dict_key_value_ptr157.i = getelementptr inbounds double, ptr %dict_key_values_base156.i, i64 %6
  %dict_key_value158.i = load double, ptr %dict_key_value_ptr157.i, align 8
  %dict_key_tag_ptr162.i = getelementptr inbounds i32, ptr %dict_key_tags_base161.i, i64 %6
  %dict_key_tag163.i = load i32, ptr %dict_key_tag_ptr162.i, align 4
  %value_tag_eq164.i = icmp eq i32 %dict_key_tag163.i, %list_tag139.i
  %value_eq165.i = fcmp oeq double %dict_key_value158.i, %list_value138.i
  %runtime_eq166.i = and i1 %value_eq165.i, %value_tag_eq164.i
  %dict_find_should_store167.i = and i1 %dict_find_not_found_yet153.i, %runtime_eq166.i
  %dict_find_next_result168.i = select i1 %dict_find_should_store167.i, i32 %dict_find_next17028562860.i, i32 %dict_find_next_result16828572859.i
  %dict_find_next170.i = add nuw i32 %dict_find_next17028562860.i, 1
  %dict_find_keep_going150.i = icmp ult i32 %dict_find_next170.i, %dict_len143.i
  br i1 %dict_find_keep_going150.i, label %dict_find_body147.i, label %dict_find_after148.i

dict_find_after148.i:                             ; preds = %dict_find_body147.i, %dict_grow_after.i
  %dict_find_next_result1682857.lcssa.i = phi i32 [ -1, %dict_grow_after.i ], [ %dict_find_next_result168.i, %dict_find_body147.i ]
  %dict_not_found172.i = icmp eq i32 %dict_find_next_result1682857.lcssa.i, -1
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
  %dict_store_index198.i = select i1 %dict_not_found172.i, i32 %dict_len143.i, i32 %dict_find_next_result1682857.lcssa.i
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
  %dict_find_keep_going2562865.not.i = icmp eq i32 %dict_len249.i, 0
  br i1 %dict_find_keep_going2562865.not.i, label %dict_find_after254.i, label %dict_find_body253.lr.ph.i

dict_find_body253.lr.ph.i:                        ; preds = %dict_grow_after178.i
  %dict_key_values_base262.i = load ptr, ptr %dict_key_values_slot200.i, align 8
  %dict_key_tags_base267.i = load ptr, ptr %dict_key_tags_slot204.i, align 8
  br label %dict_find_body253.i

dict_find_body253.i:                              ; preds = %dict_find_body253.i, %dict_find_body253.lr.ph.i
  %dict_find_next27628632867.i = phi i32 [ 0, %dict_find_body253.lr.ph.i ], [ %dict_find_next276.i, %dict_find_body253.i ]
  %dict_find_next_result27428642866.i = phi i32 [ -1, %dict_find_body253.lr.ph.i ], [ %dict_find_next_result274.i, %dict_find_body253.i ]
  %dict_find_not_found_yet259.i = icmp eq i32 %dict_find_next_result27428642866.i, -1
  %8 = sext i32 %dict_find_next27628632867.i to i64
  %dict_key_value_ptr263.i = getelementptr inbounds double, ptr %dict_key_values_base262.i, i64 %8
  %dict_key_value264.i = load double, ptr %dict_key_value_ptr263.i, align 8
  %dict_key_tag_ptr268.i = getelementptr inbounds i32, ptr %dict_key_tags_base267.i, i64 %8
  %dict_key_tag269.i = load i32, ptr %dict_key_tag_ptr268.i, align 4
  %value_tag_eq270.i = icmp eq i32 %dict_key_tag269.i, 0
  %value_eq271.i = fcmp oeq double %dict_key_value264.i, 1.000000e+00
  %runtime_eq272.i = and i1 %value_eq271.i, %value_tag_eq270.i
  %dict_find_should_store273.i = and i1 %dict_find_not_found_yet259.i, %runtime_eq272.i
  %dict_find_next_result274.i = select i1 %dict_find_should_store273.i, i32 %dict_find_next27628632867.i, i32 %dict_find_next_result27428642866.i
  %dict_find_next276.i = add nuw i32 %dict_find_next27628632867.i, 1
  %dict_find_keep_going256.i = icmp ult i32 %dict_find_next276.i, %dict_len249.i
  br i1 %dict_find_keep_going256.i, label %dict_find_body253.i, label %dict_find_after254.i

dict_find_after254.i:                             ; preds = %dict_find_body253.i, %dict_grow_after178.i
  %dict_find_next_result2742864.lcssa.i = phi i32 [ -1, %dict_grow_after178.i ], [ %dict_find_next_result274.i, %dict_find_body253.i ]
  %dict_values_base280.i = load ptr, ptr %dict_values_slot208.i, align 8
  %9 = sext i32 %dict_find_next_result2742864.lcssa.i to i64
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
  %string_ptrs_base.i = load ptr, ptr @pyib_string_ptrs, align 8
  %10 = sext i32 %string_id.i to i64
  %string_ptr_slot.i = getelementptr inbounds ptr, ptr %string_ptrs_base.i, i64 %10
  %string_ptr.i = load ptr, ptr %string_ptr_slot.i, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr.i)
  br label %print_after.i

print_list.i:                                     ; preds = %dict_find_after254.i
  %putchar2775.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %dict_value.i to i32
  %list_length_ptr_base296.i = load ptr, ptr @pyib_list_lengths, align 8
  %11 = sext i32 %list_len_id.i to i64
  %list_length_ptr297.i = getelementptr inbounds i32, ptr %list_length_ptr_base296.i, i64 %11
  %list_len298.i = load i32, ptr %list_length_ptr297.i, align 4
  %print_list_keep_going2874.not.i = icmp eq i32 %list_len298.i, 0
  br i1 %print_list_keep_going2874.not.i, label %print_list_after.i, label %print_list_value.peel.i

print_list_value.peel.i:                          ; preds = %print_list.i
  %list_value_base_slot_base301.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot302.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base301.peel.i, i64 %11
  %list_value_base303.peel.i = load ptr, ptr %list_value_base_slot302.peel.i, align 8
  %list_value309.peel.i = load double, ptr %list_value_base303.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value309.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len298.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %dict_find_after254.i
  %putchar2771.i = tail call i32 @putchar(i32 40)
  %list_len_id312.i = fptoui double %dict_value.i to i32
  %list_length_ptr_base313.i = load ptr, ptr @pyib_list_lengths, align 8
  %12 = sext i32 %list_len_id312.i to i64
  %list_length_ptr314.i = getelementptr inbounds i32, ptr %list_length_ptr_base313.i, i64 %12
  %list_len315.i = load i32, ptr %list_length_ptr314.i, align 4
  %cond.i = icmp eq i32 %list_len315.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_value325.peel.i

print_list_value325.peel.i:                       ; preds = %print_tuple.i
  %list_value_base_slot_base328.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot329.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base328.peel.i, i64 %12
  %list_value_base330.peel.i = load ptr, ptr %list_value_base_slot329.peel.i, align 8
  %list_value336.peel.i = load double, ptr %list_value_base330.peel.i, align 8
  %print_inline_number_call338.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value336.peel.i)
  %cond3011.i = icmp eq i32 %list_len315.i, 1
  br i1 %cond3011.i, label %print_tuple_single_comma.i, label %print_list_body318.i

print_dict.i:                                     ; preds = %dict_find_after254.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id342.i = fptoui double %dict_value.i to i32
  %dict_length_ptr_base343.i = load ptr, ptr @pyib_dict_lengths, align 8
  %13 = sext i32 %dict_len_id342.i to i64
  %dict_length_ptr344.i = getelementptr inbounds i32, ptr %dict_length_ptr_base343.i, i64 %13
  %dict_len345.i = load i32, ptr %dict_length_ptr344.i, align 4
  %print_dict_keep_going2870.not.i = icmp eq i32 %dict_len345.i, 0
  br i1 %print_dict_keep_going2870.not.i, label %print_dict_after.i, label %print_dict_value.peel.i

print_dict_value.peel.i:                          ; preds = %print_dict.i
  %dict_key_values_slot_base347.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot348.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base347.peel.i, i64 %13
  %dict_key_values_base349.peel.i = load ptr, ptr %dict_key_values_slot348.peel.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base349.peel.i, align 8
  %dict_values_slot_base355.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot356.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base355.peel.i, i64 %13
  %dict_values_base357.peel.i = load ptr, ptr %dict_values_slot356.peel.i, align 8
  %print_dict_value359.peel.i = load double, ptr %dict_values_base357.peel.i, align 8
  %print_inline_number_call364.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call365.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value359.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len345.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_number.i:                                   ; preds = %dict_find_after254.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.139, double %dict_value.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_dict_after.i, %print_tuple_close.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %print_string.i
  %dict_length_ptr_base400.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr401.i = getelementptr inbounds i32, ptr %dict_length_ptr_base400.i, i64 %3
  %dict_len402.i = load i32, ptr %dict_length_ptr401.i, align 4
  %dict_find_keep_going4092878.not.i = icmp eq i32 %dict_len402.i, 0
  br i1 %dict_find_keep_going4092878.not.i, label %dict_find_after407.i, label %dict_find_body406.lr.ph.i

dict_find_body406.lr.ph.i:                        ; preds = %print_after.i
  %dict_key_values_slot_base413.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot414.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base413.i, i64 %3
  %dict_key_values_base415.i = load ptr, ptr %dict_key_values_slot414.i, align 8
  %dict_key_tags_slot_base418.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot419.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base418.i, i64 %3
  %dict_key_tags_base420.i = load ptr, ptr %dict_key_tags_slot419.i, align 8
  br label %dict_find_body406.i

print_true.i:                                     ; preds = %print_bool.i
  %puts2779.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.169)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts2778.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.168)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_value.peel.i, %print_list_body.i
  %storemerge27762875.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_value.peel.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base301.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot302.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base301.i, i64 %11
  %list_value_base303.i = load ptr, ptr %list_value_base_slot302.i, align 8
  %14 = sext i32 %storemerge27762875.i to i64
  %list_value_ptr304.i = getelementptr inbounds double, ptr %list_value_base303.i, i64 %14
  %list_value309.i = load double, ptr %list_value_ptr304.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value309.i)
  %print_list_next.i = add nuw i32 %storemerge27762875.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len298.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_value.peel.i, %print_list.i
  %puts2777.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.167)
  br label %print_after.i

print_list_body318.i:                             ; preds = %print_list_value325.peel.i, %print_list_body318.i
  %storemerge27722873.i = phi i32 [ %print_list_next340.i, %print_list_body318.i ], [ 1, %print_list_value325.peel.i ]
  %print_list_comma_call326.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base328.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot329.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base328.i, i64 %12
  %list_value_base330.i = load ptr, ptr %list_value_base_slot329.i, align 8
  %15 = sext i32 %storemerge27722873.i to i64
  %list_value_ptr331.i = getelementptr inbounds double, ptr %list_value_base330.i, i64 %15
  %list_value336.i = load double, ptr %list_value_ptr331.i, align 8
  %print_inline_number_call338.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value336.i)
  %print_list_next340.i = add nuw i32 %storemerge27722873.i, 1
  %print_list_keep_going321.i = icmp ult i32 %print_list_next340.i, %list_len315.i
  br i1 %print_list_keep_going321.i, label %print_list_body318.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_value325.peel.i
  %putchar2773.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body318.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts2774.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.166)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_value.peel.i, %print_dict_body.i
  %storemerge2871.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_value.peel.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %dict_key_values_slot_base347.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot348.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base347.i, i64 %13
  %dict_key_values_base349.i = load ptr, ptr %dict_key_values_slot348.i, align 8
  %16 = sext i32 %storemerge2871.i to i64
  %dict_key_value_ptr350.i = getelementptr inbounds double, ptr %dict_key_values_base349.i, i64 %16
  %print_dict_key.i = load double, ptr %dict_key_value_ptr350.i, align 8
  %dict_values_slot_base355.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot356.i = getelementptr inbounds ptr, ptr %dict_values_slot_base355.i, i64 %13
  %dict_values_base357.i = load ptr, ptr %dict_values_slot356.i, align 8
  %dict_value_ptr358.i = getelementptr inbounds double, ptr %dict_values_base357.i, i64 %16
  %print_dict_value359.i = load double, ptr %dict_value_ptr358.i, align 8
  %print_inline_number_call364.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call365.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value359.i)
  %print_dict_next.i = add nuw i32 %storemerge2871.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len345.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !3

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_value.peel.i, %print_dict.i
  %puts2770.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.165)
  br label %print_after.i

dict_find_body406.i:                              ; preds = %dict_find_body406.i, %dict_find_body406.lr.ph.i
  %dict_find_next42928762880.i = phi i32 [ 0, %dict_find_body406.lr.ph.i ], [ %dict_find_next429.i, %dict_find_body406.i ]
  %dict_find_next_result42728772879.i = phi i32 [ -1, %dict_find_body406.lr.ph.i ], [ %dict_find_next_result427.i, %dict_find_body406.i ]
  %dict_find_not_found_yet412.i = icmp eq i32 %dict_find_next_result42728772879.i, -1
  %17 = sext i32 %dict_find_next42928762880.i to i64
  %dict_key_value_ptr416.i = getelementptr inbounds double, ptr %dict_key_values_base415.i, i64 %17
  %dict_key_value417.i = load double, ptr %dict_key_value_ptr416.i, align 8
  %dict_key_tag_ptr421.i = getelementptr inbounds i32, ptr %dict_key_tags_base420.i, i64 %17
  %dict_key_tag422.i = load i32, ptr %dict_key_tag_ptr421.i, align 4
  %value_tag_eq423.i = icmp eq i32 %dict_key_tag422.i, 0
  %value_eq424.i = fcmp oeq double %dict_key_value417.i, 2.000000e+00
  %runtime_eq425.i = and i1 %value_eq424.i, %value_tag_eq423.i
  %dict_find_should_store426.i = and i1 %dict_find_not_found_yet412.i, %runtime_eq425.i
  %dict_find_next_result427.i = select i1 %dict_find_should_store426.i, i32 %dict_find_next42928762880.i, i32 %dict_find_next_result42728772879.i
  %dict_find_next429.i = add nuw i32 %dict_find_next42928762880.i, 1
  %dict_find_keep_going409.i = icmp ult i32 %dict_find_next429.i, %dict_len402.i
  br i1 %dict_find_keep_going409.i, label %dict_find_body406.i, label %dict_find_after407.i

dict_find_after407.i:                             ; preds = %dict_find_body406.i, %print_after.i
  %dict_find_next_result4272877.lcssa.i = phi i32 [ -1, %print_after.i ], [ %dict_find_next_result427.i, %dict_find_body406.i ]
  %dict_values_slot_base431.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot432.i = getelementptr inbounds ptr, ptr %dict_values_slot_base431.i, i64 %3
  %dict_values_base433.i = load ptr, ptr %dict_values_slot432.i, align 8
  %18 = sext i32 %dict_find_next_result4272877.lcssa.i to i64
  %dict_value_ptr434.i = getelementptr inbounds double, ptr %dict_values_base433.i, i64 %18
  %dict_value_tags_slot_base435.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot436.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base435.i, i64 %3
  %dict_value_tags_base437.i = load ptr, ptr %dict_value_tags_slot436.i, align 8
  %dict_value_tag_ptr438.i = getelementptr inbounds i32, ptr %dict_value_tags_base437.i, i64 %18
  %dict_value439.i = load double, ptr %dict_value_ptr434.i, align 8
  %dict_value_tag440.i = load i32, ptr %dict_value_tag_ptr438.i, align 4
  switch i32 %dict_value_tag440.i, label %print_number456.i [
    i32 1, label %print_bool451.i
    i32 5, label %print_list453.i
    i32 7, label %print_tuple454.i
    i32 6, label %print_dict455.i
    i32 4, label %print_string452.i
  ]

print_bool451.i:                                  ; preds = %dict_find_after407.i
  %bool_true467.i = fcmp ueq double %dict_value439.i, 0.000000e+00
  br i1 %bool_true467.i, label %print_false469.i, label %print_true468.i

print_string452.i:                                ; preds = %dict_find_after407.i
  %string_id472.i = fptoui double %dict_value439.i to i32
  %string_ptrs_base473.i = load ptr, ptr @pyib_string_ptrs, align 8
  %19 = sext i32 %string_id472.i to i64
  %string_ptr_slot474.i = getelementptr inbounds ptr, ptr %string_ptrs_base473.i, i64 %19
  %string_ptr475.i = load ptr, ptr %string_ptr_slot474.i, align 8
  %puts2780.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr475.i)
  br label %print_after457.i

print_list453.i:                                  ; preds = %dict_find_after407.i
  %putchar2788.i = tail call i32 @putchar(i32 91)
  %list_len_id478.i = fptoui double %dict_value439.i to i32
  %list_length_ptr_base479.i = load ptr, ptr @pyib_list_lengths, align 8
  %20 = sext i32 %list_len_id478.i to i64
  %list_length_ptr480.i = getelementptr inbounds i32, ptr %list_length_ptr_base479.i, i64 %20
  %list_len481.i = load i32, ptr %list_length_ptr480.i, align 4
  %print_list_keep_going4872887.not.i = icmp eq i32 %list_len481.i, 0
  br i1 %print_list_keep_going4872887.not.i, label %print_list_after485.i, label %print_list_value491.peel.i

print_list_value491.peel.i:                       ; preds = %print_list453.i
  %list_value_base_slot_base494.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot495.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base494.peel.i, i64 %20
  %list_value_base496.peel.i = load ptr, ptr %list_value_base_slot495.peel.i, align 8
  %list_value502.peel.i = load double, ptr %list_value_base496.peel.i, align 8
  %print_inline_number_call504.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value502.peel.i)
  %print_list_keep_going487.peel.not.i = icmp eq i32 %list_len481.i, 1
  br i1 %print_list_keep_going487.peel.not.i, label %print_list_after485.i, label %print_list_body484.i

print_tuple454.i:                                 ; preds = %dict_find_after407.i
  %putchar2784.i = tail call i32 @putchar(i32 40)
  %list_len_id509.i = fptoui double %dict_value439.i to i32
  %list_length_ptr_base510.i = load ptr, ptr @pyib_list_lengths, align 8
  %21 = sext i32 %list_len_id509.i to i64
  %list_length_ptr511.i = getelementptr inbounds i32, ptr %list_length_ptr_base510.i, i64 %21
  %list_len512.i = load i32, ptr %list_length_ptr511.i, align 4
  %cond3012.i = icmp eq i32 %list_len512.i, 0
  br i1 %cond3012.i, label %print_tuple_close539.i, label %print_list_value522.peel.i

print_list_value522.peel.i:                       ; preds = %print_tuple454.i
  %list_value_base_slot_base525.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot526.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base525.peel.i, i64 %21
  %list_value_base527.peel.i = load ptr, ptr %list_value_base_slot526.peel.i, align 8
  %list_value533.peel.i = load double, ptr %list_value_base527.peel.i, align 8
  %print_inline_number_call535.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value533.peel.i)
  %cond3013.i = icmp eq i32 %list_len512.i, 1
  br i1 %cond3013.i, label %print_tuple_single_comma538.i, label %print_list_body515.i

print_dict455.i:                                  ; preds = %dict_find_after407.i
  %putchar2781.i = tail call i32 @putchar(i32 123)
  %dict_len_id544.i = fptoui double %dict_value439.i to i32
  %dict_length_ptr_base545.i = load ptr, ptr @pyib_dict_lengths, align 8
  %22 = sext i32 %dict_len_id544.i to i64
  %dict_length_ptr546.i = getelementptr inbounds i32, ptr %dict_length_ptr_base545.i, i64 %22
  %dict_len547.i = load i32, ptr %dict_length_ptr546.i, align 4
  %print_dict_keep_going5542883.not.i = icmp eq i32 %dict_len547.i, 0
  br i1 %print_dict_keep_going5542883.not.i, label %print_dict_after552.i, label %print_dict_value558.peel.i

print_dict_value558.peel.i:                       ; preds = %print_dict455.i
  %dict_key_values_slot_base560.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot561.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base560.peel.i, i64 %22
  %dict_key_values_base562.peel.i = load ptr, ptr %dict_key_values_slot561.peel.i, align 8
  %print_dict_key564.peel.i = load double, ptr %dict_key_values_base562.peel.i, align 8
  %dict_values_slot_base570.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot571.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base570.peel.i, i64 %22
  %dict_values_base572.peel.i = load ptr, ptr %dict_values_slot571.peel.i, align 8
  %print_dict_value574.peel.i = load double, ptr %dict_values_base572.peel.i, align 8
  %print_inline_number_call580.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key564.peel.i)
  %print_dict_colon581.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call582.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value574.peel.i)
  %print_dict_keep_going554.peel.not.i = icmp eq i32 %dict_len547.i, 1
  br i1 %print_dict_keep_going554.peel.not.i, label %print_dict_after552.i, label %print_dict_body551.i

print_number456.i:                                ; preds = %dict_find_after407.i
  %print_number_call586.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.139, double %dict_value439.i)
  br label %print_after457.i

print_after457.i:                                 ; preds = %print_dict_after552.i, %print_tuple_close539.i, %print_list_after485.i, %print_false469.i, %print_true468.i, %print_number456.i, %print_string452.i
  %dict_length_ptr_base630.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr631.i = getelementptr inbounds i32, ptr %dict_length_ptr_base630.i, i64 %3
  %dict_len632.i = load i32, ptr %dict_length_ptr631.i, align 4
  %dict_find_keep_going6392891.not.i = icmp eq i32 %dict_len632.i, 0
  br i1 %dict_find_keep_going6392891.not.i, label %dict_find_after637.i, label %dict_find_body636.lr.ph.i

dict_find_body636.lr.ph.i:                        ; preds = %print_after457.i
  %dict_key_values_slot_base643.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot644.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base643.i, i64 %3
  %dict_key_values_base645.i = load ptr, ptr %dict_key_values_slot644.i, align 8
  %dict_key_tags_slot_base648.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot649.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base648.i, i64 %3
  %dict_key_tags_base650.i = load ptr, ptr %dict_key_tags_slot649.i, align 8
  br label %dict_find_body636.i

print_true468.i:                                  ; preds = %print_bool451.i
  %puts2792.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.169)
  br label %print_after457.i

print_false469.i:                                 ; preds = %print_bool451.i
  %puts2791.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.168)
  br label %print_after457.i

print_list_body484.i:                             ; preds = %print_list_value491.peel.i, %print_list_body484.i
  %storemerge27892888.i = phi i32 [ %print_list_next506.i, %print_list_body484.i ], [ 1, %print_list_value491.peel.i ]
  %print_list_comma_call492.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base494.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot495.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base494.i, i64 %20
  %list_value_base496.i = load ptr, ptr %list_value_base_slot495.i, align 8
  %23 = sext i32 %storemerge27892888.i to i64
  %list_value_ptr497.i = getelementptr inbounds double, ptr %list_value_base496.i, i64 %23
  %list_value502.i = load double, ptr %list_value_ptr497.i, align 8
  %print_inline_number_call504.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value502.i)
  %print_list_next506.i = add nuw i32 %storemerge27892888.i, 1
  %print_list_keep_going487.i = icmp ult i32 %print_list_next506.i, %list_len481.i
  br i1 %print_list_keep_going487.i, label %print_list_body484.i, label %print_list_after485.i, !llvm.loop !4

print_list_after485.i:                            ; preds = %print_list_body484.i, %print_list_value491.peel.i, %print_list453.i
  %puts2790.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.167)
  br label %print_after457.i

print_list_body515.i:                             ; preds = %print_list_value522.peel.i, %print_list_body515.i
  %storemerge27852886.i = phi i32 [ %print_list_next537.i, %print_list_body515.i ], [ 1, %print_list_value522.peel.i ]
  %print_list_comma_call523.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base525.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot526.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base525.i, i64 %21
  %list_value_base527.i = load ptr, ptr %list_value_base_slot526.i, align 8
  %24 = sext i32 %storemerge27852886.i to i64
  %list_value_ptr528.i = getelementptr inbounds double, ptr %list_value_base527.i, i64 %24
  %list_value533.i = load double, ptr %list_value_ptr528.i, align 8
  %print_inline_number_call535.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value533.i)
  %print_list_next537.i = add nuw i32 %storemerge27852886.i, 1
  %print_list_keep_going518.i = icmp ult i32 %print_list_next537.i, %list_len512.i
  br i1 %print_list_keep_going518.i, label %print_list_body515.i, label %print_tuple_close539.i, !llvm.loop !5

print_tuple_single_comma538.i:                    ; preds = %print_list_value522.peel.i
  %putchar2786.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close539.i

print_tuple_close539.i:                           ; preds = %print_list_body515.i, %print_tuple_single_comma538.i, %print_tuple454.i
  %puts2787.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.166)
  br label %print_after457.i

print_dict_body551.i:                             ; preds = %print_dict_value558.peel.i, %print_dict_body551.i
  %storemerge27822884.i = phi i32 [ %print_dict_next584.i, %print_dict_body551.i ], [ 1, %print_dict_value558.peel.i ]
  %print_dict_comma_call559.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %dict_key_values_slot_base560.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot561.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base560.i, i64 %22
  %dict_key_values_base562.i = load ptr, ptr %dict_key_values_slot561.i, align 8
  %25 = sext i32 %storemerge27822884.i to i64
  %dict_key_value_ptr563.i = getelementptr inbounds double, ptr %dict_key_values_base562.i, i64 %25
  %print_dict_key564.i = load double, ptr %dict_key_value_ptr563.i, align 8
  %dict_values_slot_base570.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot571.i = getelementptr inbounds ptr, ptr %dict_values_slot_base570.i, i64 %22
  %dict_values_base572.i = load ptr, ptr %dict_values_slot571.i, align 8
  %dict_value_ptr573.i = getelementptr inbounds double, ptr %dict_values_base572.i, i64 %25
  %print_dict_value574.i = load double, ptr %dict_value_ptr573.i, align 8
  %print_inline_number_call580.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key564.i)
  %print_dict_colon581.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call582.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value574.i)
  %print_dict_next584.i = add nuw i32 %storemerge27822884.i, 1
  %print_dict_keep_going554.i = icmp ult i32 %print_dict_next584.i, %dict_len547.i
  br i1 %print_dict_keep_going554.i, label %print_dict_body551.i, label %print_dict_after552.i, !llvm.loop !6

print_dict_after552.i:                            ; preds = %print_dict_body551.i, %print_dict_value558.peel.i, %print_dict455.i
  %puts2783.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.165)
  br label %print_after457.i

dict_find_body636.i:                              ; preds = %dict_find_body636.i, %dict_find_body636.lr.ph.i
  %dict_find_next65928892893.i = phi i32 [ 0, %dict_find_body636.lr.ph.i ], [ %dict_find_next659.i, %dict_find_body636.i ]
  %dict_find_next_result65728902892.i = phi i32 [ -1, %dict_find_body636.lr.ph.i ], [ %dict_find_next_result657.i, %dict_find_body636.i ]
  %dict_find_not_found_yet642.i = icmp eq i32 %dict_find_next_result65728902892.i, -1
  %26 = sext i32 %dict_find_next65928892893.i to i64
  %dict_key_value_ptr646.i = getelementptr inbounds double, ptr %dict_key_values_base645.i, i64 %26
  %dict_key_value647.i = load double, ptr %dict_key_value_ptr646.i, align 8
  %dict_key_tag_ptr651.i = getelementptr inbounds i32, ptr %dict_key_tags_base650.i, i64 %26
  %dict_key_tag652.i = load i32, ptr %dict_key_tag_ptr651.i, align 4
  %value_tag_eq653.i = icmp eq i32 %dict_key_tag652.i, 0
  %value_eq654.i = fcmp oeq double %dict_key_value647.i, 2.000000e+00
  %runtime_eq655.i = and i1 %value_eq654.i, %value_tag_eq653.i
  %dict_find_should_store656.i = and i1 %dict_find_not_found_yet642.i, %runtime_eq655.i
  %dict_find_next_result657.i = select i1 %dict_find_should_store656.i, i32 %dict_find_next65928892893.i, i32 %dict_find_next_result65728902892.i
  %dict_find_next659.i = add nuw i32 %dict_find_next65928892893.i, 1
  %dict_find_keep_going639.i = icmp ult i32 %dict_find_next659.i, %dict_len632.i
  br i1 %dict_find_keep_going639.i, label %dict_find_body636.i, label %dict_find_after637.i

dict_find_after637.i:                             ; preds = %dict_find_body636.i, %print_after457.i
  %dict_find_next_result6572890.lcssa.i = phi i32 [ -1, %print_after457.i ], [ %dict_find_next_result657.i, %dict_find_body636.i ]
  %dict_not_found661.i = icmp eq i32 %dict_find_next_result6572890.lcssa.i, -1
  %dict_capacity_ptr_base662.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr663.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base662.i, i64 %3
  %dict_capacity664.i = load i32, ptr %dict_capacity_ptr663.i, align 4
  %dict_needs_growth665.not.i = icmp ult i32 %dict_len632.i, %dict_capacity664.i
  br i1 %dict_needs_growth665.not.i, label %dict_grow_after667.i, label %dict_grow666.i

dict_grow666.i:                                   ; preds = %dict_find_after637.i
  %dict_capacity_doubled668.i = shl i32 %dict_capacity664.i, 1
  %dict_value_bytes669.i = shl i32 %dict_capacity664.i, 4
  %dict_tag_bytes670.i = shl i32 %dict_capacity664.i, 3
  %dict_key_values_slot_base671.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot672.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base671.i, i64 %3
  %dict_key_tags_slot_base673.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot674.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base673.i, i64 %3
  %dict_values_slot_base675.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot676.i = getelementptr inbounds ptr, ptr %dict_values_slot_base675.i, i64 %3
  %dict_value_tags_slot_base677.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot678.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base677.i, i64 %3
  %dict_key_values679.i = load ptr, ptr %dict_key_values_slot672.i, align 8
  %dict_key_values680.i = tail call ptr @realloc(ptr %dict_key_values679.i, i32 %dict_value_bytes669.i)
  store ptr %dict_key_values680.i, ptr %dict_key_values_slot672.i, align 8
  %dict_key_tags681.i = load ptr, ptr %dict_key_tags_slot674.i, align 8
  %dict_key_tags682.i = tail call ptr @realloc(ptr %dict_key_tags681.i, i32 %dict_tag_bytes670.i)
  store ptr %dict_key_tags682.i, ptr %dict_key_tags_slot674.i, align 8
  %dict_values683.i = load ptr, ptr %dict_values_slot676.i, align 8
  %dict_values684.i = tail call ptr @realloc(ptr %dict_values683.i, i32 %dict_value_bytes669.i)
  store ptr %dict_values684.i, ptr %dict_values_slot676.i, align 8
  %dict_value_tags685.i = load ptr, ptr %dict_value_tags_slot678.i, align 8
  %dict_value_tags686.i = tail call ptr @realloc(ptr %dict_value_tags685.i, i32 %dict_tag_bytes670.i)
  store ptr %dict_value_tags686.i, ptr %dict_value_tags_slot678.i, align 8
  store i32 %dict_capacity_doubled668.i, ptr %dict_capacity_ptr663.i, align 4
  br label %dict_grow_after667.i

dict_grow_after667.i:                             ; preds = %dict_grow666.i, %dict_find_after637.i
  %dict_store_index687.i = select i1 %dict_not_found661.i, i32 %dict_len632.i, i32 %dict_find_next_result6572890.lcssa.i
  %dict_key_values_slot_base688.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot689.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base688.i, i64 %3
  %dict_key_values_base690.i = load ptr, ptr %dict_key_values_slot689.i, align 8
  %27 = sext i32 %dict_store_index687.i to i64
  %dict_key_value_ptr691.i = getelementptr inbounds double, ptr %dict_key_values_base690.i, i64 %27
  store double 2.000000e+00, ptr %dict_key_value_ptr691.i, align 8
  %dict_key_tags_slot_base692.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot693.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base692.i, i64 %3
  %dict_key_tags_base694.i = load ptr, ptr %dict_key_tags_slot693.i, align 8
  %dict_key_tag_ptr695.i = getelementptr inbounds i32, ptr %dict_key_tags_base694.i, i64 %27
  store i32 0, ptr %dict_key_tag_ptr695.i, align 4
  %dict_values_slot_base696.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot697.i = getelementptr inbounds ptr, ptr %dict_values_slot_base696.i, i64 %3
  %dict_values_base698.i = load ptr, ptr %dict_values_slot697.i, align 8
  %dict_value_ptr699.i = getelementptr inbounds double, ptr %dict_values_base698.i, i64 %27
  store double 9.900000e+01, ptr %dict_value_ptr699.i, align 8
  %dict_value_tags_slot_base700.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot701.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base700.i, i64 %3
  %dict_value_tags_base702.i = load ptr, ptr %dict_value_tags_slot701.i, align 8
  %dict_value_tag_ptr703.i = getelementptr inbounds i32, ptr %dict_value_tags_base702.i, i64 %27
  store i32 0, ptr %dict_value_tag_ptr703.i, align 4
  %dict_len_inc704.i = zext i1 %dict_not_found661.i to i32
  %dict_next_len705.i = add i32 %dict_len632.i, %dict_len_inc704.i
  store i32 %dict_next_len705.i, ptr %dict_length_ptr631.i, align 4
  %dict_length_ptr_base730.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr731.i = getelementptr inbounds i32, ptr %dict_length_ptr_base730.i, i64 %3
  %dict_len732.i = load i32, ptr %dict_length_ptr731.i, align 4
  %dict_find_keep_going7392898.not.i = icmp eq i32 %dict_len732.i, 0
  br i1 %dict_find_keep_going7392898.not.i, label %dict_find_after737.i, label %dict_find_body736.lr.ph.i

dict_find_body736.lr.ph.i:                        ; preds = %dict_grow_after667.i
  %dict_key_values_base745.i = load ptr, ptr %dict_key_values_slot689.i, align 8
  %dict_key_tags_base750.i = load ptr, ptr %dict_key_tags_slot693.i, align 8
  br label %dict_find_body736.i

dict_find_body736.i:                              ; preds = %dict_find_body736.i, %dict_find_body736.lr.ph.i
  %dict_find_next75928962900.i = phi i32 [ 0, %dict_find_body736.lr.ph.i ], [ %dict_find_next759.i, %dict_find_body736.i ]
  %dict_find_next_result75728972899.i = phi i32 [ -1, %dict_find_body736.lr.ph.i ], [ %dict_find_next_result757.i, %dict_find_body736.i ]
  %dict_find_not_found_yet742.i = icmp eq i32 %dict_find_next_result75728972899.i, -1
  %28 = sext i32 %dict_find_next75928962900.i to i64
  %dict_key_value_ptr746.i = getelementptr inbounds double, ptr %dict_key_values_base745.i, i64 %28
  %dict_key_value747.i = load double, ptr %dict_key_value_ptr746.i, align 8
  %dict_key_tag_ptr751.i = getelementptr inbounds i32, ptr %dict_key_tags_base750.i, i64 %28
  %dict_key_tag752.i = load i32, ptr %dict_key_tag_ptr751.i, align 4
  %value_tag_eq753.i = icmp eq i32 %dict_key_tag752.i, 0
  %value_eq754.i = fcmp oeq double %dict_key_value747.i, 1.000000e+00
  %runtime_eq755.i = and i1 %value_eq754.i, %value_tag_eq753.i
  %dict_find_should_store756.i = and i1 %dict_find_not_found_yet742.i, %runtime_eq755.i
  %dict_find_next_result757.i = select i1 %dict_find_should_store756.i, i32 %dict_find_next75928962900.i, i32 %dict_find_next_result75728972899.i
  %dict_find_next759.i = add nuw i32 %dict_find_next75928962900.i, 1
  %dict_find_keep_going739.i = icmp ult i32 %dict_find_next759.i, %dict_len732.i
  br i1 %dict_find_keep_going739.i, label %dict_find_body736.i, label %dict_find_after737.i

dict_find_after737.i:                             ; preds = %dict_find_body736.i, %dict_grow_after667.i
  %dict_find_next_result7572897.lcssa.i = phi i32 [ -1, %dict_grow_after667.i ], [ %dict_find_next_result757.i, %dict_find_body736.i ]
  %dict_values_base763.i = load ptr, ptr %dict_values_slot697.i, align 8
  %29 = sext i32 %dict_find_next_result7572897.lcssa.i to i64
  %dict_value_ptr764.i = getelementptr inbounds double, ptr %dict_values_base763.i, i64 %29
  %dict_value769.i = load double, ptr %dict_value_ptr764.i, align 8
  br i1 %dict_find_keep_going7392898.not.i, label %dict_find_after806.i, label %dict_find_body805.lr.ph.i

dict_find_body805.lr.ph.i:                        ; preds = %dict_find_after737.i
  %dict_key_values_base814.i = load ptr, ptr %dict_key_values_slot689.i, align 8
  %dict_key_tags_base819.i = load ptr, ptr %dict_key_tags_slot693.i, align 8
  br label %dict_find_body805.i

dict_find_body805.i:                              ; preds = %dict_find_body805.i, %dict_find_body805.lr.ph.i
  %dict_find_next82829032907.i = phi i32 [ 0, %dict_find_body805.lr.ph.i ], [ %dict_find_next828.i, %dict_find_body805.i ]
  %dict_find_next_result82629042906.i = phi i32 [ -1, %dict_find_body805.lr.ph.i ], [ %dict_find_next_result826.i, %dict_find_body805.i ]
  %dict_find_not_found_yet811.i = icmp eq i32 %dict_find_next_result82629042906.i, -1
  %30 = sext i32 %dict_find_next82829032907.i to i64
  %dict_key_value_ptr815.i = getelementptr inbounds double, ptr %dict_key_values_base814.i, i64 %30
  %dict_key_value816.i = load double, ptr %dict_key_value_ptr815.i, align 8
  %dict_key_tag_ptr820.i = getelementptr inbounds i32, ptr %dict_key_tags_base819.i, i64 %30
  %dict_key_tag821.i = load i32, ptr %dict_key_tag_ptr820.i, align 4
  %value_tag_eq822.i = icmp eq i32 %dict_key_tag821.i, 0
  %value_eq823.i = fcmp oeq double %dict_key_value816.i, 2.000000e+00
  %runtime_eq824.i = and i1 %value_eq823.i, %value_tag_eq822.i
  %dict_find_should_store825.i = and i1 %dict_find_not_found_yet811.i, %runtime_eq824.i
  %dict_find_next_result826.i = select i1 %dict_find_should_store825.i, i32 %dict_find_next82829032907.i, i32 %dict_find_next_result82629042906.i
  %dict_find_next828.i = add nuw i32 %dict_find_next82829032907.i, 1
  %dict_find_keep_going808.i = icmp ult i32 %dict_find_next828.i, %dict_len732.i
  br i1 %dict_find_keep_going808.i, label %dict_find_body805.i, label %dict_find_after806.i

dict_find_after806.i:                             ; preds = %dict_find_body805.i, %dict_find_after737.i
  %dict_find_next_result8262904.lcssa.i = phi i32 [ -1, %dict_find_after737.i ], [ %dict_find_next_result826.i, %dict_find_body805.i ]
  %31 = sext i32 %dict_find_next_result8262904.lcssa.i to i64
  %dict_value_ptr833.i = getelementptr inbounds double, ptr %dict_values_base763.i, i64 %31
  %dict_value838.i = load double, ptr %dict_value_ptr833.i, align 8
  %fadd.i = fadd double %dict_value769.i, %dict_value838.i
  br i1 %dict_find_keep_going7392898.not.i, label %dict_find_after896.i, label %dict_find_body895.lr.ph.i

dict_find_body895.lr.ph.i:                        ; preds = %dict_find_after806.i
  %dict_key_values_base904.i = load ptr, ptr %dict_key_values_slot689.i, align 8
  %dict_key_tags_base909.i = load ptr, ptr %dict_key_tags_slot693.i, align 8
  br label %dict_find_body895.i

dict_find_body895.i:                              ; preds = %dict_find_body895.i, %dict_find_body895.lr.ph.i
  %dict_find_next91829102914.i = phi i32 [ 0, %dict_find_body895.lr.ph.i ], [ %dict_find_next918.i, %dict_find_body895.i ]
  %dict_find_next_result91629112913.i = phi i32 [ -1, %dict_find_body895.lr.ph.i ], [ %dict_find_next_result916.i, %dict_find_body895.i ]
  %dict_find_not_found_yet901.i = icmp eq i32 %dict_find_next_result91629112913.i, -1
  %32 = sext i32 %dict_find_next91829102914.i to i64
  %dict_key_value_ptr905.i = getelementptr inbounds double, ptr %dict_key_values_base904.i, i64 %32
  %dict_key_value906.i = load double, ptr %dict_key_value_ptr905.i, align 8
  %dict_key_tag_ptr910.i = getelementptr inbounds i32, ptr %dict_key_tags_base909.i, i64 %32
  %dict_key_tag911.i = load i32, ptr %dict_key_tag_ptr910.i, align 4
  %value_tag_eq912.i = icmp eq i32 %dict_key_tag911.i, 0
  %value_eq913.i = fcmp oeq double %dict_key_value906.i, 3.000000e+00
  %runtime_eq914.i = and i1 %value_eq913.i, %value_tag_eq912.i
  %dict_find_should_store915.i = and i1 %dict_find_not_found_yet901.i, %runtime_eq914.i
  %dict_find_next_result916.i = select i1 %dict_find_should_store915.i, i32 %dict_find_next91829102914.i, i32 %dict_find_next_result91629112913.i
  %dict_find_next918.i = add nuw i32 %dict_find_next91829102914.i, 1
  %dict_find_keep_going898.i = icmp ult i32 %dict_find_next918.i, %dict_len732.i
  br i1 %dict_find_keep_going898.i, label %dict_find_body895.i, label %dict_find_after896.i

dict_find_after896.i:                             ; preds = %dict_find_body895.i, %dict_find_after806.i
  %dict_find_next_result9162911.lcssa.i = phi i32 [ -1, %dict_find_after806.i ], [ %dict_find_next_result916.i, %dict_find_body895.i ]
  %dict_not_found920.i = icmp eq i32 %dict_find_next_result9162911.lcssa.i, -1
  %dict_capacity_ptr_base921.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr922.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base921.i, i64 %3
  %dict_capacity923.i = load i32, ptr %dict_capacity_ptr922.i, align 4
  %dict_needs_growth924.not.i = icmp ult i32 %dict_len732.i, %dict_capacity923.i
  br i1 %dict_needs_growth924.not.i, label %dict_grow_after926.i, label %dict_grow925.i

dict_grow925.i:                                   ; preds = %dict_find_after896.i
  %dict_capacity_doubled927.i = shl i32 %dict_capacity923.i, 1
  %dict_value_bytes928.i = shl i32 %dict_capacity923.i, 4
  %dict_tag_bytes929.i = shl i32 %dict_capacity923.i, 3
  %dict_key_values938.i = load ptr, ptr %dict_key_values_slot689.i, align 8
  %dict_key_values939.i = tail call ptr @realloc(ptr %dict_key_values938.i, i32 %dict_value_bytes928.i)
  store ptr %dict_key_values939.i, ptr %dict_key_values_slot689.i, align 8
  %dict_key_tags940.i = load ptr, ptr %dict_key_tags_slot693.i, align 8
  %dict_key_tags941.i = tail call ptr @realloc(ptr %dict_key_tags940.i, i32 %dict_tag_bytes929.i)
  store ptr %dict_key_tags941.i, ptr %dict_key_tags_slot693.i, align 8
  %dict_values942.i = load ptr, ptr %dict_values_slot697.i, align 8
  %dict_values943.i = tail call ptr @realloc(ptr %dict_values942.i, i32 %dict_value_bytes928.i)
  store ptr %dict_values943.i, ptr %dict_values_slot697.i, align 8
  %dict_value_tags944.i = load ptr, ptr %dict_value_tags_slot701.i, align 8
  %dict_value_tags945.i = tail call ptr @realloc(ptr %dict_value_tags944.i, i32 %dict_tag_bytes929.i)
  store ptr %dict_value_tags945.i, ptr %dict_value_tags_slot701.i, align 8
  store i32 %dict_capacity_doubled927.i, ptr %dict_capacity_ptr922.i, align 4
  br label %dict_grow_after926.i

dict_grow_after926.i:                             ; preds = %dict_grow925.i, %dict_find_after896.i
  %dict_store_index946.i = select i1 %dict_not_found920.i, i32 %dict_len732.i, i32 %dict_find_next_result9162911.lcssa.i
  %dict_key_values_slot_base947.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot948.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base947.i, i64 %3
  %dict_key_values_base949.i = load ptr, ptr %dict_key_values_slot948.i, align 8
  %33 = sext i32 %dict_store_index946.i to i64
  %dict_key_value_ptr950.i = getelementptr inbounds double, ptr %dict_key_values_base949.i, i64 %33
  store double 3.000000e+00, ptr %dict_key_value_ptr950.i, align 8
  %dict_key_tags_slot_base951.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot952.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base951.i, i64 %3
  %dict_key_tags_base953.i = load ptr, ptr %dict_key_tags_slot952.i, align 8
  %dict_key_tag_ptr954.i = getelementptr inbounds i32, ptr %dict_key_tags_base953.i, i64 %33
  store i32 0, ptr %dict_key_tag_ptr954.i, align 4
  %dict_values_slot_base955.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot956.i = getelementptr inbounds ptr, ptr %dict_values_slot_base955.i, i64 %3
  %dict_values_base957.i = load ptr, ptr %dict_values_slot956.i, align 8
  %dict_value_ptr958.i = getelementptr inbounds double, ptr %dict_values_base957.i, i64 %33
  store double %fadd.i, ptr %dict_value_ptr958.i, align 8
  %dict_value_tags_slot_base959.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot960.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base959.i, i64 %3
  %dict_value_tags_base961.i = load ptr, ptr %dict_value_tags_slot960.i, align 8
  %dict_value_tag_ptr962.i = getelementptr inbounds i32, ptr %dict_value_tags_base961.i, i64 %33
  store i32 0, ptr %dict_value_tag_ptr962.i, align 4
  %dict_len_inc963.i = zext i1 %dict_not_found920.i to i32
  %dict_next_len964.i = add i32 %dict_len732.i, %dict_len_inc963.i
  store i32 %dict_next_len964.i, ptr %dict_length_ptr731.i, align 4
  %dict_length_ptr_base989.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr990.i = getelementptr inbounds i32, ptr %dict_length_ptr_base989.i, i64 %3
  %dict_len991.i = load i32, ptr %dict_length_ptr990.i, align 4
  %dict_find_keep_going9982919.not.i = icmp eq i32 %dict_len991.i, 0
  br i1 %dict_find_keep_going9982919.not.i, label %dict_find_after996.i, label %dict_find_body995.lr.ph.i

dict_find_body995.lr.ph.i:                        ; preds = %dict_grow_after926.i
  %dict_key_values_base1004.i = load ptr, ptr %dict_key_values_slot948.i, align 8
  %dict_key_tags_base1009.i = load ptr, ptr %dict_key_tags_slot952.i, align 8
  br label %dict_find_body995.i

dict_find_body995.i:                              ; preds = %dict_find_body995.i, %dict_find_body995.lr.ph.i
  %dict_find_next101829172921.i = phi i32 [ 0, %dict_find_body995.lr.ph.i ], [ %dict_find_next1018.i, %dict_find_body995.i ]
  %dict_find_next_result101629182920.i = phi i32 [ -1, %dict_find_body995.lr.ph.i ], [ %dict_find_next_result1016.i, %dict_find_body995.i ]
  %dict_find_not_found_yet1001.i = icmp eq i32 %dict_find_next_result101629182920.i, -1
  %34 = sext i32 %dict_find_next101829172921.i to i64
  %dict_key_value_ptr1005.i = getelementptr inbounds double, ptr %dict_key_values_base1004.i, i64 %34
  %dict_key_value1006.i = load double, ptr %dict_key_value_ptr1005.i, align 8
  %dict_key_tag_ptr1010.i = getelementptr inbounds i32, ptr %dict_key_tags_base1009.i, i64 %34
  %dict_key_tag1011.i = load i32, ptr %dict_key_tag_ptr1010.i, align 4
  %value_tag_eq1012.i = icmp eq i32 %dict_key_tag1011.i, 0
  %value_eq1013.i = fcmp oeq double %dict_key_value1006.i, 2.000000e+00
  %runtime_eq1014.i = and i1 %value_eq1013.i, %value_tag_eq1012.i
  %dict_find_should_store1015.i = and i1 %dict_find_not_found_yet1001.i, %runtime_eq1014.i
  %dict_find_next_result1016.i = select i1 %dict_find_should_store1015.i, i32 %dict_find_next101829172921.i, i32 %dict_find_next_result101629182920.i
  %dict_find_next1018.i = add nuw i32 %dict_find_next101829172921.i, 1
  %dict_find_keep_going998.i = icmp ult i32 %dict_find_next1018.i, %dict_len991.i
  br i1 %dict_find_keep_going998.i, label %dict_find_body995.i, label %dict_find_after996.i

dict_find_after996.i:                             ; preds = %dict_find_body995.i, %dict_grow_after926.i
  %dict_find_next_result10162918.lcssa.i = phi i32 [ -1, %dict_grow_after926.i ], [ %dict_find_next_result1016.i, %dict_find_body995.i ]
  %dict_values_base1022.i = load ptr, ptr %dict_values_slot956.i, align 8
  %35 = sext i32 %dict_find_next_result10162918.lcssa.i to i64
  %dict_value_ptr1023.i = getelementptr inbounds double, ptr %dict_values_base1022.i, i64 %35
  %dict_value_tags_base1026.i = load ptr, ptr %dict_value_tags_slot960.i, align 8
  %dict_value_tag_ptr1027.i = getelementptr inbounds i32, ptr %dict_value_tags_base1026.i, i64 %35
  %dict_value1028.i = load double, ptr %dict_value_ptr1023.i, align 8
  %dict_value_tag1029.i = load i32, ptr %dict_value_tag_ptr1027.i, align 4
  switch i32 %dict_value_tag1029.i, label %print_number1045.i [
    i32 1, label %print_bool1040.i
    i32 5, label %print_list1042.i
    i32 7, label %print_tuple1043.i
    i32 6, label %print_dict1044.i
    i32 4, label %print_string1041.i
  ]

print_bool1040.i:                                 ; preds = %dict_find_after996.i
  %bool_true1056.i = fcmp ueq double %dict_value1028.i, 0.000000e+00
  br i1 %bool_true1056.i, label %print_false1058.i, label %print_true1057.i

print_string1041.i:                               ; preds = %dict_find_after996.i
  %string_id1061.i = fptoui double %dict_value1028.i to i32
  %string_ptrs_base1062.i = load ptr, ptr @pyib_string_ptrs, align 8
  %36 = sext i32 %string_id1061.i to i64
  %string_ptr_slot1063.i = getelementptr inbounds ptr, ptr %string_ptrs_base1062.i, i64 %36
  %string_ptr1064.i = load ptr, ptr %string_ptr_slot1063.i, align 8
  %puts2793.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1064.i)
  br label %print_after1046.i

print_list1042.i:                                 ; preds = %dict_find_after996.i
  %putchar2801.i = tail call i32 @putchar(i32 91)
  %list_len_id1067.i = fptoui double %dict_value1028.i to i32
  %list_length_ptr_base1068.i = load ptr, ptr @pyib_list_lengths, align 8
  %37 = sext i32 %list_len_id1067.i to i64
  %list_length_ptr1069.i = getelementptr inbounds i32, ptr %list_length_ptr_base1068.i, i64 %37
  %list_len1070.i = load i32, ptr %list_length_ptr1069.i, align 4
  %print_list_keep_going10762928.not.i = icmp eq i32 %list_len1070.i, 0
  br i1 %print_list_keep_going10762928.not.i, label %print_list_after1074.i, label %print_list_value1080.peel.i

print_list_value1080.peel.i:                      ; preds = %print_list1042.i
  %list_value_base_slot_base1083.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1084.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1083.peel.i, i64 %37
  %list_value_base1085.peel.i = load ptr, ptr %list_value_base_slot1084.peel.i, align 8
  %list_value1091.peel.i = load double, ptr %list_value_base1085.peel.i, align 8
  %print_inline_number_call1093.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value1091.peel.i)
  %print_list_keep_going1076.peel.not.i = icmp eq i32 %list_len1070.i, 1
  br i1 %print_list_keep_going1076.peel.not.i, label %print_list_after1074.i, label %print_list_body1073.i

print_tuple1043.i:                                ; preds = %dict_find_after996.i
  %putchar2797.i = tail call i32 @putchar(i32 40)
  %list_len_id1098.i = fptoui double %dict_value1028.i to i32
  %list_length_ptr_base1099.i = load ptr, ptr @pyib_list_lengths, align 8
  %38 = sext i32 %list_len_id1098.i to i64
  %list_length_ptr1100.i = getelementptr inbounds i32, ptr %list_length_ptr_base1099.i, i64 %38
  %list_len1101.i = load i32, ptr %list_length_ptr1100.i, align 4
  %cond3014.i = icmp eq i32 %list_len1101.i, 0
  br i1 %cond3014.i, label %print_tuple_close1128.i, label %print_list_value1111.peel.i

print_list_value1111.peel.i:                      ; preds = %print_tuple1043.i
  %list_value_base_slot_base1114.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1115.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1114.peel.i, i64 %38
  %list_value_base1116.peel.i = load ptr, ptr %list_value_base_slot1115.peel.i, align 8
  %list_value1122.peel.i = load double, ptr %list_value_base1116.peel.i, align 8
  %print_inline_number_call1124.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value1122.peel.i)
  %cond3015.i = icmp eq i32 %list_len1101.i, 1
  br i1 %cond3015.i, label %print_tuple_single_comma1127.i, label %print_list_body1104.i

print_dict1044.i:                                 ; preds = %dict_find_after996.i
  %putchar2794.i = tail call i32 @putchar(i32 123)
  %dict_len_id1133.i = fptoui double %dict_value1028.i to i32
  %dict_length_ptr_base1134.i = load ptr, ptr @pyib_dict_lengths, align 8
  %39 = sext i32 %dict_len_id1133.i to i64
  %dict_length_ptr1135.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1134.i, i64 %39
  %dict_len1136.i = load i32, ptr %dict_length_ptr1135.i, align 4
  %print_dict_keep_going11432924.not.i = icmp eq i32 %dict_len1136.i, 0
  br i1 %print_dict_keep_going11432924.not.i, label %print_dict_after1141.i, label %print_dict_value1147.peel.i

print_dict_value1147.peel.i:                      ; preds = %print_dict1044.i
  %dict_key_values_slot_base1149.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1150.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1149.peel.i, i64 %39
  %dict_key_values_base1151.peel.i = load ptr, ptr %dict_key_values_slot1150.peel.i, align 8
  %print_dict_key1153.peel.i = load double, ptr %dict_key_values_base1151.peel.i, align 8
  %dict_values_slot_base1159.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1160.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1159.peel.i, i64 %39
  %dict_values_base1161.peel.i = load ptr, ptr %dict_values_slot1160.peel.i, align 8
  %print_dict_value1163.peel.i = load double, ptr %dict_values_base1161.peel.i, align 8
  %print_inline_number_call1169.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key1153.peel.i)
  %print_dict_colon1170.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call1171.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value1163.peel.i)
  %print_dict_keep_going1143.peel.not.i = icmp eq i32 %dict_len1136.i, 1
  br i1 %print_dict_keep_going1143.peel.not.i, label %print_dict_after1141.i, label %print_dict_body1140.i

print_number1045.i:                               ; preds = %dict_find_after996.i
  %print_number_call1175.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.139, double %dict_value1028.i)
  br label %print_after1046.i

print_after1046.i:                                ; preds = %print_dict_after1141.i, %print_tuple_close1128.i, %print_list_after1074.i, %print_false1058.i, %print_true1057.i, %print_number1045.i, %print_string1041.i
  %dict_length_ptr_base1210.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1211.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1210.i, i64 %3
  %dict_len1212.i = load i32, ptr %dict_length_ptr1211.i, align 4
  %dict_find_keep_going12192932.not.i = icmp eq i32 %dict_len1212.i, 0
  br i1 %dict_find_keep_going12192932.not.i, label %dict_find_after1217.i, label %dict_find_body1216.lr.ph.i

dict_find_body1216.lr.ph.i:                       ; preds = %print_after1046.i
  %dict_key_values_slot_base1223.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1224.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1223.i, i64 %3
  %dict_key_values_base1225.i = load ptr, ptr %dict_key_values_slot1224.i, align 8
  %dict_key_tags_slot_base1228.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1229.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1228.i, i64 %3
  %dict_key_tags_base1230.i = load ptr, ptr %dict_key_tags_slot1229.i, align 8
  br label %dict_find_body1216.i

print_true1057.i:                                 ; preds = %print_bool1040.i
  %puts2805.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.169)
  br label %print_after1046.i

print_false1058.i:                                ; preds = %print_bool1040.i
  %puts2804.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.168)
  br label %print_after1046.i

print_list_body1073.i:                            ; preds = %print_list_value1080.peel.i, %print_list_body1073.i
  %storemerge28022929.i = phi i32 [ %print_list_next1095.i, %print_list_body1073.i ], [ 1, %print_list_value1080.peel.i ]
  %print_list_comma_call1081.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base1083.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1084.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1083.i, i64 %37
  %list_value_base1085.i = load ptr, ptr %list_value_base_slot1084.i, align 8
  %40 = sext i32 %storemerge28022929.i to i64
  %list_value_ptr1086.i = getelementptr inbounds double, ptr %list_value_base1085.i, i64 %40
  %list_value1091.i = load double, ptr %list_value_ptr1086.i, align 8
  %print_inline_number_call1093.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value1091.i)
  %print_list_next1095.i = add nuw i32 %storemerge28022929.i, 1
  %print_list_keep_going1076.i = icmp ult i32 %print_list_next1095.i, %list_len1070.i
  br i1 %print_list_keep_going1076.i, label %print_list_body1073.i, label %print_list_after1074.i, !llvm.loop !7

print_list_after1074.i:                           ; preds = %print_list_body1073.i, %print_list_value1080.peel.i, %print_list1042.i
  %puts2803.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.167)
  br label %print_after1046.i

print_list_body1104.i:                            ; preds = %print_list_value1111.peel.i, %print_list_body1104.i
  %storemerge27982927.i = phi i32 [ %print_list_next1126.i, %print_list_body1104.i ], [ 1, %print_list_value1111.peel.i ]
  %print_list_comma_call1112.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base1114.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1115.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1114.i, i64 %38
  %list_value_base1116.i = load ptr, ptr %list_value_base_slot1115.i, align 8
  %41 = sext i32 %storemerge27982927.i to i64
  %list_value_ptr1117.i = getelementptr inbounds double, ptr %list_value_base1116.i, i64 %41
  %list_value1122.i = load double, ptr %list_value_ptr1117.i, align 8
  %print_inline_number_call1124.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value1122.i)
  %print_list_next1126.i = add nuw i32 %storemerge27982927.i, 1
  %print_list_keep_going1107.i = icmp ult i32 %print_list_next1126.i, %list_len1101.i
  br i1 %print_list_keep_going1107.i, label %print_list_body1104.i, label %print_tuple_close1128.i, !llvm.loop !8

print_tuple_single_comma1127.i:                   ; preds = %print_list_value1111.peel.i
  %putchar2799.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1128.i

print_tuple_close1128.i:                          ; preds = %print_list_body1104.i, %print_tuple_single_comma1127.i, %print_tuple1043.i
  %puts2800.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.166)
  br label %print_after1046.i

print_dict_body1140.i:                            ; preds = %print_dict_value1147.peel.i, %print_dict_body1140.i
  %storemerge27952925.i = phi i32 [ %print_dict_next1173.i, %print_dict_body1140.i ], [ 1, %print_dict_value1147.peel.i ]
  %print_dict_comma_call1148.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %dict_key_values_slot_base1149.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1150.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1149.i, i64 %39
  %dict_key_values_base1151.i = load ptr, ptr %dict_key_values_slot1150.i, align 8
  %42 = sext i32 %storemerge27952925.i to i64
  %dict_key_value_ptr1152.i = getelementptr inbounds double, ptr %dict_key_values_base1151.i, i64 %42
  %print_dict_key1153.i = load double, ptr %dict_key_value_ptr1152.i, align 8
  %dict_values_slot_base1159.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1160.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1159.i, i64 %39
  %dict_values_base1161.i = load ptr, ptr %dict_values_slot1160.i, align 8
  %dict_value_ptr1162.i = getelementptr inbounds double, ptr %dict_values_base1161.i, i64 %42
  %print_dict_value1163.i = load double, ptr %dict_value_ptr1162.i, align 8
  %print_inline_number_call1169.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key1153.i)
  %print_dict_colon1170.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call1171.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value1163.i)
  %print_dict_next1173.i = add nuw i32 %storemerge27952925.i, 1
  %print_dict_keep_going1143.i = icmp ult i32 %print_dict_next1173.i, %dict_len1136.i
  br i1 %print_dict_keep_going1143.i, label %print_dict_body1140.i, label %print_dict_after1141.i, !llvm.loop !9

print_dict_after1141.i:                           ; preds = %print_dict_body1140.i, %print_dict_value1147.peel.i, %print_dict1044.i
  %puts2796.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.165)
  br label %print_after1046.i

dict_find_body1216.i:                             ; preds = %dict_find_body1216.i, %dict_find_body1216.lr.ph.i
  %dict_find_next123929302934.i = phi i32 [ 0, %dict_find_body1216.lr.ph.i ], [ %dict_find_next1239.i, %dict_find_body1216.i ]
  %dict_find_next_result123729312933.i = phi i32 [ -1, %dict_find_body1216.lr.ph.i ], [ %dict_find_next_result1237.i, %dict_find_body1216.i ]
  %dict_find_not_found_yet1222.i = icmp eq i32 %dict_find_next_result123729312933.i, -1
  %43 = sext i32 %dict_find_next123929302934.i to i64
  %dict_key_value_ptr1226.i = getelementptr inbounds double, ptr %dict_key_values_base1225.i, i64 %43
  %dict_key_value1227.i = load double, ptr %dict_key_value_ptr1226.i, align 8
  %dict_key_tag_ptr1231.i = getelementptr inbounds i32, ptr %dict_key_tags_base1230.i, i64 %43
  %dict_key_tag1232.i = load i32, ptr %dict_key_tag_ptr1231.i, align 4
  %value_tag_eq1233.i = icmp eq i32 %dict_key_tag1232.i, 0
  %value_eq1234.i = fcmp oeq double %dict_key_value1227.i, 3.000000e+00
  %runtime_eq1235.i = and i1 %value_eq1234.i, %value_tag_eq1233.i
  %dict_find_should_store1236.i = and i1 %dict_find_not_found_yet1222.i, %runtime_eq1235.i
  %dict_find_next_result1237.i = select i1 %dict_find_should_store1236.i, i32 %dict_find_next123929302934.i, i32 %dict_find_next_result123729312933.i
  %dict_find_next1239.i = add nuw i32 %dict_find_next123929302934.i, 1
  %dict_find_keep_going1219.i = icmp ult i32 %dict_find_next1239.i, %dict_len1212.i
  br i1 %dict_find_keep_going1219.i, label %dict_find_body1216.i, label %dict_find_after1217.i

dict_find_after1217.i:                            ; preds = %dict_find_body1216.i, %print_after1046.i
  %dict_find_next_result12372931.lcssa.i = phi i32 [ -1, %print_after1046.i ], [ %dict_find_next_result1237.i, %dict_find_body1216.i ]
  %dict_values_slot_base1241.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1242.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1241.i, i64 %3
  %dict_values_base1243.i = load ptr, ptr %dict_values_slot1242.i, align 8
  %44 = sext i32 %dict_find_next_result12372931.lcssa.i to i64
  %dict_value_ptr1244.i = getelementptr inbounds double, ptr %dict_values_base1243.i, i64 %44
  %dict_value_tags_slot_base1245.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1246.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1245.i, i64 %3
  %dict_value_tags_base1247.i = load ptr, ptr %dict_value_tags_slot1246.i, align 8
  %dict_value_tag_ptr1248.i = getelementptr inbounds i32, ptr %dict_value_tags_base1247.i, i64 %44
  %dict_value1249.i = load double, ptr %dict_value_ptr1244.i, align 8
  %dict_value_tag1250.i = load i32, ptr %dict_value_tag_ptr1248.i, align 4
  switch i32 %dict_value_tag1250.i, label %print_number1266.i [
    i32 1, label %print_bool1261.i
    i32 5, label %print_list1263.i
    i32 7, label %print_tuple1264.i
    i32 6, label %print_dict1265.i
    i32 4, label %print_string1262.i
  ]

print_bool1261.i:                                 ; preds = %dict_find_after1217.i
  %bool_true1277.i = fcmp ueq double %dict_value1249.i, 0.000000e+00
  br i1 %bool_true1277.i, label %print_false1279.i, label %print_true1278.i

print_string1262.i:                               ; preds = %dict_find_after1217.i
  %string_id1282.i = fptoui double %dict_value1249.i to i32
  %string_ptrs_base1283.i = load ptr, ptr @pyib_string_ptrs, align 8
  %45 = sext i32 %string_id1282.i to i64
  %string_ptr_slot1284.i = getelementptr inbounds ptr, ptr %string_ptrs_base1283.i, i64 %45
  %string_ptr1285.i = load ptr, ptr %string_ptr_slot1284.i, align 8
  %puts2806.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1285.i)
  br label %print_after1267.i

print_list1263.i:                                 ; preds = %dict_find_after1217.i
  %putchar2814.i = tail call i32 @putchar(i32 91)
  %list_len_id1288.i = fptoui double %dict_value1249.i to i32
  %list_length_ptr_base1289.i = load ptr, ptr @pyib_list_lengths, align 8
  %46 = sext i32 %list_len_id1288.i to i64
  %list_length_ptr1290.i = getelementptr inbounds i32, ptr %list_length_ptr_base1289.i, i64 %46
  %list_len1291.i = load i32, ptr %list_length_ptr1290.i, align 4
  %print_list_keep_going12972941.not.i = icmp eq i32 %list_len1291.i, 0
  br i1 %print_list_keep_going12972941.not.i, label %print_list_after1295.i, label %print_list_value1301.peel.i

print_list_value1301.peel.i:                      ; preds = %print_list1263.i
  %list_value_base_slot_base1304.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1305.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1304.peel.i, i64 %46
  %list_value_base1306.peel.i = load ptr, ptr %list_value_base_slot1305.peel.i, align 8
  %list_value1312.peel.i = load double, ptr %list_value_base1306.peel.i, align 8
  %print_inline_number_call1314.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value1312.peel.i)
  %print_list_keep_going1297.peel.not.i = icmp eq i32 %list_len1291.i, 1
  br i1 %print_list_keep_going1297.peel.not.i, label %print_list_after1295.i, label %print_list_body1294.i

print_tuple1264.i:                                ; preds = %dict_find_after1217.i
  %putchar2810.i = tail call i32 @putchar(i32 40)
  %list_len_id1319.i = fptoui double %dict_value1249.i to i32
  %list_length_ptr_base1320.i = load ptr, ptr @pyib_list_lengths, align 8
  %47 = sext i32 %list_len_id1319.i to i64
  %list_length_ptr1321.i = getelementptr inbounds i32, ptr %list_length_ptr_base1320.i, i64 %47
  %list_len1322.i = load i32, ptr %list_length_ptr1321.i, align 4
  %cond3016.i = icmp eq i32 %list_len1322.i, 0
  br i1 %cond3016.i, label %print_tuple_close1349.i, label %print_list_value1332.peel.i

print_list_value1332.peel.i:                      ; preds = %print_tuple1264.i
  %list_value_base_slot_base1335.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1336.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1335.peel.i, i64 %47
  %list_value_base1337.peel.i = load ptr, ptr %list_value_base_slot1336.peel.i, align 8
  %list_value1343.peel.i = load double, ptr %list_value_base1337.peel.i, align 8
  %print_inline_number_call1345.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value1343.peel.i)
  %cond3017.i = icmp eq i32 %list_len1322.i, 1
  br i1 %cond3017.i, label %print_tuple_single_comma1348.i, label %print_list_body1325.i

print_dict1265.i:                                 ; preds = %dict_find_after1217.i
  %putchar2807.i = tail call i32 @putchar(i32 123)
  %dict_len_id1354.i = fptoui double %dict_value1249.i to i32
  %dict_length_ptr_base1355.i = load ptr, ptr @pyib_dict_lengths, align 8
  %48 = sext i32 %dict_len_id1354.i to i64
  %dict_length_ptr1356.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1355.i, i64 %48
  %dict_len1357.i = load i32, ptr %dict_length_ptr1356.i, align 4
  %print_dict_keep_going13642937.not.i = icmp eq i32 %dict_len1357.i, 0
  br i1 %print_dict_keep_going13642937.not.i, label %print_dict_after1362.i, label %print_dict_value1368.peel.i

print_dict_value1368.peel.i:                      ; preds = %print_dict1265.i
  %dict_key_values_slot_base1370.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1371.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1370.peel.i, i64 %48
  %dict_key_values_base1372.peel.i = load ptr, ptr %dict_key_values_slot1371.peel.i, align 8
  %print_dict_key1374.peel.i = load double, ptr %dict_key_values_base1372.peel.i, align 8
  %dict_values_slot_base1380.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1381.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1380.peel.i, i64 %48
  %dict_values_base1382.peel.i = load ptr, ptr %dict_values_slot1381.peel.i, align 8
  %print_dict_value1384.peel.i = load double, ptr %dict_values_base1382.peel.i, align 8
  %print_inline_number_call1390.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key1374.peel.i)
  %print_dict_colon1391.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call1392.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value1384.peel.i)
  %print_dict_keep_going1364.peel.not.i = icmp eq i32 %dict_len1357.i, 1
  br i1 %print_dict_keep_going1364.peel.not.i, label %print_dict_after1362.i, label %print_dict_body1361.i

print_number1266.i:                               ; preds = %dict_find_after1217.i
  %print_number_call1396.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.139, double %dict_value1249.i)
  br label %print_after1267.i

print_after1267.i:                                ; preds = %print_dict_after1362.i, %print_tuple_close1349.i, %print_list_after1295.i, %print_false1279.i, %print_true1278.i, %print_number1266.i, %print_string1262.i
  %dict_length_ptr_base1420.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1421.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1420.i, i64 %3
  %dict_len1422.i = load i32, ptr %dict_length_ptr1421.i, align 4
  %len_f64.i = uitofp i32 %dict_len1422.i to double
  %print_number_call1568.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.139, double %len_f64.i)
  %putchar2819.i = tail call i32 @putchar(i32 123)
  %dict_length_ptr_base1685.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1686.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1685.i, i64 %3
  %dict_len1687.i = load i32, ptr %dict_length_ptr1686.i, align 4
  %print_dict_keep_going16942943.not.i = icmp eq i32 %dict_len1687.i, 0
  br i1 %print_dict_keep_going16942943.not.i, label %print_dict_after1692.i, label %print_dict_value1698.peel.i

print_dict_value1698.peel.i:                      ; preds = %print_after1267.i
  %dict_key_values_slot_base1700.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1701.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1700.peel.i, i64 %3
  %dict_key_values_base1702.peel.i = load ptr, ptr %dict_key_values_slot1701.peel.i, align 8
  %print_dict_key1704.peel.i = load double, ptr %dict_key_values_base1702.peel.i, align 8
  %dict_values_slot_base1710.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1711.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1710.peel.i, i64 %3
  %dict_values_base1712.peel.i = load ptr, ptr %dict_values_slot1711.peel.i, align 8
  %print_dict_value1714.peel.i = load double, ptr %dict_values_base1712.peel.i, align 8
  %print_inline_number_call1720.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key1704.peel.i)
  %print_dict_colon1721.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call1722.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value1714.peel.i)
  %print_dict_keep_going1694.peel.not.i = icmp eq i32 %dict_len1687.i, 1
  br i1 %print_dict_keep_going1694.peel.not.i, label %print_dict_after1692.i, label %print_dict_body1691.i

print_true1278.i:                                 ; preds = %print_bool1261.i
  %puts2818.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.169)
  br label %print_after1267.i

print_false1279.i:                                ; preds = %print_bool1261.i
  %puts2817.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.168)
  br label %print_after1267.i

print_list_body1294.i:                            ; preds = %print_list_value1301.peel.i, %print_list_body1294.i
  %storemerge28152942.i = phi i32 [ %print_list_next1316.i, %print_list_body1294.i ], [ 1, %print_list_value1301.peel.i ]
  %print_list_comma_call1302.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base1304.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1305.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1304.i, i64 %46
  %list_value_base1306.i = load ptr, ptr %list_value_base_slot1305.i, align 8
  %49 = sext i32 %storemerge28152942.i to i64
  %list_value_ptr1307.i = getelementptr inbounds double, ptr %list_value_base1306.i, i64 %49
  %list_value1312.i = load double, ptr %list_value_ptr1307.i, align 8
  %print_inline_number_call1314.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value1312.i)
  %print_list_next1316.i = add nuw i32 %storemerge28152942.i, 1
  %print_list_keep_going1297.i = icmp ult i32 %print_list_next1316.i, %list_len1291.i
  br i1 %print_list_keep_going1297.i, label %print_list_body1294.i, label %print_list_after1295.i, !llvm.loop !10

print_list_after1295.i:                           ; preds = %print_list_body1294.i, %print_list_value1301.peel.i, %print_list1263.i
  %puts2816.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.167)
  br label %print_after1267.i

print_list_body1325.i:                            ; preds = %print_list_value1332.peel.i, %print_list_body1325.i
  %storemerge28112940.i = phi i32 [ %print_list_next1347.i, %print_list_body1325.i ], [ 1, %print_list_value1332.peel.i ]
  %print_list_comma_call1333.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base1335.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1336.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1335.i, i64 %47
  %list_value_base1337.i = load ptr, ptr %list_value_base_slot1336.i, align 8
  %50 = sext i32 %storemerge28112940.i to i64
  %list_value_ptr1338.i = getelementptr inbounds double, ptr %list_value_base1337.i, i64 %50
  %list_value1343.i = load double, ptr %list_value_ptr1338.i, align 8
  %print_inline_number_call1345.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value1343.i)
  %print_list_next1347.i = add nuw i32 %storemerge28112940.i, 1
  %print_list_keep_going1328.i = icmp ult i32 %print_list_next1347.i, %list_len1322.i
  br i1 %print_list_keep_going1328.i, label %print_list_body1325.i, label %print_tuple_close1349.i, !llvm.loop !11

print_tuple_single_comma1348.i:                   ; preds = %print_list_value1332.peel.i
  %putchar2812.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1349.i

print_tuple_close1349.i:                          ; preds = %print_list_body1325.i, %print_tuple_single_comma1348.i, %print_tuple1264.i
  %puts2813.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.166)
  br label %print_after1267.i

print_dict_body1361.i:                            ; preds = %print_dict_value1368.peel.i, %print_dict_body1361.i
  %storemerge28082938.i = phi i32 [ %print_dict_next1394.i, %print_dict_body1361.i ], [ 1, %print_dict_value1368.peel.i ]
  %print_dict_comma_call1369.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %dict_key_values_slot_base1370.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1371.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1370.i, i64 %48
  %dict_key_values_base1372.i = load ptr, ptr %dict_key_values_slot1371.i, align 8
  %51 = sext i32 %storemerge28082938.i to i64
  %dict_key_value_ptr1373.i = getelementptr inbounds double, ptr %dict_key_values_base1372.i, i64 %51
  %print_dict_key1374.i = load double, ptr %dict_key_value_ptr1373.i, align 8
  %dict_values_slot_base1380.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1381.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1380.i, i64 %48
  %dict_values_base1382.i = load ptr, ptr %dict_values_slot1381.i, align 8
  %dict_value_ptr1383.i = getelementptr inbounds double, ptr %dict_values_base1382.i, i64 %51
  %print_dict_value1384.i = load double, ptr %dict_value_ptr1383.i, align 8
  %print_inline_number_call1390.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key1374.i)
  %print_dict_colon1391.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call1392.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value1384.i)
  %print_dict_next1394.i = add nuw i32 %storemerge28082938.i, 1
  %print_dict_keep_going1364.i = icmp ult i32 %print_dict_next1394.i, %dict_len1357.i
  br i1 %print_dict_keep_going1364.i, label %print_dict_body1361.i, label %print_dict_after1362.i, !llvm.loop !12

print_dict_after1362.i:                           ; preds = %print_dict_body1361.i, %print_dict_value1368.peel.i, %print_dict1265.i
  %puts2809.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.165)
  br label %print_after1267.i

print_dict_body1691.i:                            ; preds = %print_dict_value1698.peel.i, %print_dict_body1691.i
  %storemerge28202944.i = phi i32 [ %print_dict_next1724.i, %print_dict_body1691.i ], [ 1, %print_dict_value1698.peel.i ]
  %print_dict_comma_call1699.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %dict_key_values_slot_base1700.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1701.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1700.i, i64 %3
  %dict_key_values_base1702.i = load ptr, ptr %dict_key_values_slot1701.i, align 8
  %52 = sext i32 %storemerge28202944.i to i64
  %dict_key_value_ptr1703.i = getelementptr inbounds double, ptr %dict_key_values_base1702.i, i64 %52
  %print_dict_key1704.i = load double, ptr %dict_key_value_ptr1703.i, align 8
  %dict_values_slot_base1710.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1711.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1710.i, i64 %3
  %dict_values_base1712.i = load ptr, ptr %dict_values_slot1711.i, align 8
  %dict_value_ptr1713.i = getelementptr inbounds double, ptr %dict_values_base1712.i, i64 %52
  %print_dict_value1714.i = load double, ptr %dict_value_ptr1713.i, align 8
  %print_inline_number_call1720.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key1704.i)
  %print_dict_colon1721.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call1722.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value1714.i)
  %print_dict_next1724.i = add nuw i32 %storemerge28202944.i, 1
  %print_dict_keep_going1694.i = icmp ult i32 %print_dict_next1724.i, %dict_len1687.i
  br i1 %print_dict_keep_going1694.i, label %print_dict_body1691.i, label %print_dict_after1692.i, !llvm.loop !13

print_dict_after1692.i:                           ; preds = %print_dict_body1691.i, %print_dict_value1698.peel.i, %print_after1267.i
  %puts2821.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.165)
  %list_id1745.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1746.i = add i32 %list_id1745.i, 1
  store i32 %next_list_id1746.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1747.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1748.not.i = icmp ult i32 %list_id1745.i, %list_table_capacity1747.i
  br i1 %list_table_needs_growth1748.not.i, label %list_table_grow_after1750.i, label %list_table_grow1749.i

list_table_grow1749.i:                            ; preds = %print_dict_after1692.i
  %list_table_is_empty1751.i = icmp eq i32 %list_table_capacity1747.i, 0
  %list_table_doubled1752.i = shl i32 %list_table_capacity1747.i, 1
  %list_table_new_capacity1753.i = select i1 %list_table_is_empty1751.i, i32 256, i32 %list_table_doubled1752.i
  %list_table_ptr_bytes1754.i = shl i32 %list_table_new_capacity1753.i, 3
  %list_table_i32_bytes1755.i = shl i32 %list_table_new_capacity1753.i, 2
  %list_table_old1756.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1757.i = tail call ptr @realloc(ptr %list_table_old1756.i, i32 %list_table_ptr_bytes1754.i)
  store ptr %list_table_new1757.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1758.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1759.i = tail call ptr @realloc(ptr %list_table_old1758.i, i32 %list_table_ptr_bytes1754.i)
  store ptr %list_table_new1759.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1760.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1761.i = tail call ptr @realloc(ptr %list_table_old1760.i, i32 %list_table_i32_bytes1755.i)
  store ptr %list_table_new1761.i, ptr @pyib_list_lengths, align 8
  %list_table_old1762.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1763.i = tail call ptr @realloc(ptr %list_table_old1762.i, i32 %list_table_i32_bytes1755.i)
  store ptr %list_table_new1763.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1753.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1750.i

list_table_grow_after1750.i:                      ; preds = %list_table_grow1749.i, %print_dict_after1692.i
  %list_length_ptr_base1764.i = load ptr, ptr @pyib_list_lengths, align 8
  %53 = sext i32 %list_id1745.i to i64
  %list_length_ptr1765.i = getelementptr inbounds i32, ptr %list_length_ptr_base1764.i, i64 %53
  store i32 0, ptr %list_length_ptr1765.i, align 4
  %list_capacity_ptr_base1766.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1767.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1766.i, i64 %53
  store i32 8, ptr %list_capacity_ptr1767.i, align 4
  %list_values_alloc1768.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1769.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1770.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1771.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1770.i, i64 %53
  %list_tag_base_slot_base1772.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1773.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1772.i, i64 %53
  store ptr %list_values_alloc1768.i, ptr %list_value_base_slot1771.i, align 8
  store ptr %list_tags_alloc1769.i, ptr %list_tag_base_slot1773.i, align 8
  %list_length_ptr_base1776.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1777.i = getelementptr inbounds i32, ptr %list_length_ptr_base1776.i, i64 %53
  %list_len1778.i = load i32, ptr %list_length_ptr1777.i, align 4
  %list_capacity_ptr_base1780.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1781.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1780.i, i64 %53
  %list_capacity1782.i = load i32, ptr %list_capacity_ptr1781.i, align 4
  %list_needs_growth1783.not.i = icmp ult i32 %list_len1778.i, %list_capacity1782.i
  br i1 %list_needs_growth1783.not.i, label %list_grow_after1785.i, label %list_grow1784.i

list_grow1784.i:                                  ; preds = %list_table_grow_after1750.i
  %list_capacity_doubled1786.i = shl i32 %list_capacity1782.i, 1
  %list_required_capacity1787.i = add i32 %list_len1778.i, 1
  %list_new_capacity1789.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1786.i, i32 %list_required_capacity1787.i)
  %list_value_bytes1790.i = shl i32 %list_new_capacity1789.i, 3
  %list_tag_bytes1791.i = shl i32 %list_new_capacity1789.i, 2
  %old_list_values1796.i = load ptr, ptr %list_value_base_slot1771.i, align 8
  %new_list_values1798.i = tail call ptr @realloc(ptr %old_list_values1796.i, i32 %list_value_bytes1790.i)
  %new_list_tags1799.i = tail call ptr @realloc(ptr %list_tags_alloc1769.i, i32 %list_tag_bytes1791.i)
  store ptr %new_list_values1798.i, ptr %list_value_base_slot1771.i, align 8
  store ptr %new_list_tags1799.i, ptr %list_tag_base_slot1773.i, align 8
  store i32 %list_new_capacity1789.i, ptr %list_capacity_ptr1781.i, align 4
  br label %list_grow_after1785.i

list_grow_after1785.i:                            ; preds = %list_grow1784.i, %list_table_grow_after1750.i
  %list_value_base_slot_base1801.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1802.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1801.i, i64 %53
  %list_value_base1803.i = load ptr, ptr %list_value_base_slot1802.i, align 8
  %54 = sext i32 %list_len1778.i to i64
  %list_value_ptr1804.i = getelementptr inbounds double, ptr %list_value_base1803.i, i64 %54
  %list_tag_base_slot_base1805.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1806.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1805.i, i64 %53
  %list_tag_base1807.i = load ptr, ptr %list_tag_base_slot1806.i, align 8
  %list_tag_ptr1808.i = getelementptr inbounds i32, ptr %list_tag_base1807.i, i64 %54
  store double 0.000000e+00, ptr %list_value_ptr1804.i, align 8
  store i32 4, ptr %list_tag_ptr1808.i, align 4
  %list_len_inc1809.i = add i32 %list_len1778.i, 1
  store i32 %list_len_inc1809.i, ptr %list_length_ptr1777.i, align 4
  %list_length_ptr_base1811.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1812.i = getelementptr inbounds i32, ptr %list_length_ptr_base1811.i, i64 %53
  %list_len1813.i = load i32, ptr %list_length_ptr1812.i, align 4
  %list_capacity_ptr_base1815.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1816.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1815.i, i64 %53
  %list_capacity1817.i = load i32, ptr %list_capacity_ptr1816.i, align 4
  %list_needs_growth1818.not.i = icmp ult i32 %list_len1813.i, %list_capacity1817.i
  br i1 %list_needs_growth1818.not.i, label %list_grow_after1820.i, label %list_grow1819.i

list_grow1819.i:                                  ; preds = %list_grow_after1785.i
  %list_capacity_doubled1821.i = shl i32 %list_capacity1817.i, 1
  %list_required_capacity1822.i = add i32 %list_len1813.i, 1
  %list_new_capacity1824.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1821.i, i32 %list_required_capacity1822.i)
  %list_value_bytes1825.i = shl i32 %list_new_capacity1824.i, 3
  %list_tag_bytes1826.i = shl i32 %list_new_capacity1824.i, 2
  %old_list_values1831.i = load ptr, ptr %list_value_base_slot1802.i, align 8
  %old_list_tags1832.i = load ptr, ptr %list_tag_base_slot1806.i, align 8
  %new_list_values1833.i = tail call ptr @realloc(ptr %old_list_values1831.i, i32 %list_value_bytes1825.i)
  %new_list_tags1834.i = tail call ptr @realloc(ptr %old_list_tags1832.i, i32 %list_tag_bytes1826.i)
  store ptr %new_list_values1833.i, ptr %list_value_base_slot1802.i, align 8
  store ptr %new_list_tags1834.i, ptr %list_tag_base_slot1806.i, align 8
  store i32 %list_new_capacity1824.i, ptr %list_capacity_ptr1816.i, align 4
  br label %list_grow_after1820.i

list_grow_after1820.i:                            ; preds = %list_grow1819.i, %list_grow_after1785.i
  %list_value_base_slot_base1836.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1837.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1836.i, i64 %53
  %list_value_base1838.i = load ptr, ptr %list_value_base_slot1837.i, align 8
  %55 = sext i32 %list_len1813.i to i64
  %list_value_ptr1839.i = getelementptr inbounds double, ptr %list_value_base1838.i, i64 %55
  %list_tag_base_slot_base1840.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1841.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1840.i, i64 %53
  %list_tag_base1842.i = load ptr, ptr %list_tag_base_slot1841.i, align 8
  %list_tag_ptr1843.i = getelementptr inbounds i32, ptr %list_tag_base1842.i, i64 %55
  store double 1.000000e+00, ptr %list_value_ptr1839.i, align 8
  store i32 4, ptr %list_tag_ptr1843.i, align 4
  %list_len_inc1844.i = add i32 %list_len1813.i, 1
  store i32 %list_len_inc1844.i, ptr %list_length_ptr1812.i, align 4
  %dict_id1867.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id1868.i = add i32 %dict_id1867.i, 1
  store i32 %next_dict_id1868.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity1869.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth1870.not.i = icmp ult i32 %dict_id1867.i, %dict_table_capacity1869.i
  br i1 %dict_table_needs_growth1870.not.i, label %dict_table_grow_after1872.i, label %dict_table_grow1871.i

dict_table_grow1871.i:                            ; preds = %list_grow_after1820.i
  %dict_table_is_empty1873.i = icmp eq i32 %dict_table_capacity1869.i, 0
  %dict_table_doubled1874.i = shl i32 %dict_table_capacity1869.i, 1
  %dict_table_new_capacity1875.i = select i1 %dict_table_is_empty1873.i, i32 256, i32 %dict_table_doubled1874.i
  %dict_table_ptr_bytes1876.i = shl i32 %dict_table_new_capacity1875.i, 3
  %dict_table_i32_bytes1877.i = shl i32 %dict_table_new_capacity1875.i, 2
  %dict_table_old1878.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new1879.i = tail call ptr @realloc(ptr %dict_table_old1878.i, i32 %dict_table_ptr_bytes1876.i)
  store ptr %dict_table_new1879.i, ptr @pyib_dict_key_values, align 8
  %dict_table_old1880.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1881.i = tail call ptr @realloc(ptr %dict_table_old1880.i, i32 %dict_table_ptr_bytes1876.i)
  store ptr %dict_table_new1881.i, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1882.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1883.i = tail call ptr @realloc(ptr %dict_table_old1882.i, i32 %dict_table_ptr_bytes1876.i)
  store ptr %dict_table_new1883.i, ptr @pyib_dict_values, align 8
  %dict_table_old1884.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1885.i = tail call ptr @realloc(ptr %dict_table_old1884.i, i32 %dict_table_ptr_bytes1876.i)
  store ptr %dict_table_new1885.i, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1886.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1887.i = tail call ptr @realloc(ptr %dict_table_old1886.i, i32 %dict_table_i32_bytes1877.i)
  store ptr %dict_table_new1887.i, ptr @pyib_dict_lengths, align 8
  %dict_table_old1888.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1889.i = tail call ptr @realloc(ptr %dict_table_old1888.i, i32 %dict_table_i32_bytes1877.i)
  store ptr %dict_table_new1889.i, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity1875.i, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after1872.i

dict_table_grow_after1872.i:                      ; preds = %dict_table_grow1871.i, %list_grow_after1820.i
  %dict_length_ptr_base1890.i = load ptr, ptr @pyib_dict_lengths, align 8
  %56 = sext i32 %dict_id1867.i to i64
  %dict_length_ptr1891.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1890.i, i64 %56
  store i32 0, ptr %dict_length_ptr1891.i, align 4
  %dict_capacity_ptr_base1892.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1893.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1892.i, i64 %56
  store i32 8, ptr %dict_capacity_ptr1893.i, align 4
  %dict_key_values_alloc1894.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc1895.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc1896.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc1897.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1898.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1899.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1898.i, i64 %56
  store ptr %dict_key_values_alloc1894.i, ptr %dict_key_values_slot1899.i, align 8
  %dict_key_tags_slot_base1900.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1901.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1900.i, i64 %56
  store ptr %dict_key_tags_alloc1895.i, ptr %dict_key_tags_slot1901.i, align 8
  %dict_values_slot_base1902.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1903.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1902.i, i64 %56
  store ptr %dict_values_alloc1896.i, ptr %dict_values_slot1903.i, align 8
  %dict_value_tags_slot_base1904.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1905.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1904.i, i64 %56
  store ptr %dict_value_tags_alloc1897.i, ptr %dict_value_tags_slot1905.i, align 8
  %list_value_base_slot_base1908.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1909.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1908.i, i64 %53
  %list_value_base1910.i = load ptr, ptr %list_value_base_slot1909.i, align 8
  %list_tag_base_slot_base1912.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1913.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1912.i, i64 %53
  %list_tag_base1914.i = load ptr, ptr %list_tag_base_slot1913.i, align 8
  %list_value1916.i = load double, ptr %list_value_base1910.i, align 8
  %list_tag1917.i = load i32, ptr %list_tag_base1914.i, align 4
  %dict_length_ptr_base1919.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1920.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1919.i, i64 %56
  %dict_len1921.i = load i32, ptr %dict_length_ptr1920.i, align 4
  %dict_find_keep_going19282947.not.i = icmp eq i32 %dict_len1921.i, 0
  br i1 %dict_find_keep_going19282947.not.i, label %dict_find_after1926.i, label %dict_find_body1925.lr.ph.i

dict_find_body1925.lr.ph.i:                       ; preds = %dict_table_grow_after1872.i
  %dict_key_values_base1934.i = load ptr, ptr %dict_key_values_slot1899.i, align 8
  %dict_key_tags_base1939.i = load ptr, ptr %dict_key_tags_slot1901.i, align 8
  br label %dict_find_body1925.i

dict_find_body1925.i:                             ; preds = %dict_find_body1925.i, %dict_find_body1925.lr.ph.i
  %dict_find_next194829452949.i = phi i32 [ 0, %dict_find_body1925.lr.ph.i ], [ %dict_find_next1948.i, %dict_find_body1925.i ]
  %dict_find_next_result194629462948.i = phi i32 [ -1, %dict_find_body1925.lr.ph.i ], [ %dict_find_next_result1946.i, %dict_find_body1925.i ]
  %dict_find_not_found_yet1931.i = icmp eq i32 %dict_find_next_result194629462948.i, -1
  %57 = sext i32 %dict_find_next194829452949.i to i64
  %dict_key_value_ptr1935.i = getelementptr inbounds double, ptr %dict_key_values_base1934.i, i64 %57
  %dict_key_value1936.i = load double, ptr %dict_key_value_ptr1935.i, align 8
  %dict_key_tag_ptr1940.i = getelementptr inbounds i32, ptr %dict_key_tags_base1939.i, i64 %57
  %dict_key_tag1941.i = load i32, ptr %dict_key_tag_ptr1940.i, align 4
  %value_tag_eq1942.i = icmp eq i32 %dict_key_tag1941.i, %list_tag1917.i
  %value_eq1943.i = fcmp oeq double %dict_key_value1936.i, %list_value1916.i
  %runtime_eq1944.i = and i1 %value_eq1943.i, %value_tag_eq1942.i
  %dict_find_should_store1945.i = and i1 %dict_find_not_found_yet1931.i, %runtime_eq1944.i
  %dict_find_next_result1946.i = select i1 %dict_find_should_store1945.i, i32 %dict_find_next194829452949.i, i32 %dict_find_next_result194629462948.i
  %dict_find_next1948.i = add nuw i32 %dict_find_next194829452949.i, 1
  %dict_find_keep_going1928.i = icmp ult i32 %dict_find_next1948.i, %dict_len1921.i
  br i1 %dict_find_keep_going1928.i, label %dict_find_body1925.i, label %dict_find_after1926.i

dict_find_after1926.i:                            ; preds = %dict_find_body1925.i, %dict_table_grow_after1872.i
  %dict_find_next_result19462946.lcssa.i = phi i32 [ -1, %dict_table_grow_after1872.i ], [ %dict_find_next_result1946.i, %dict_find_body1925.i ]
  %dict_not_found1950.i = icmp eq i32 %dict_find_next_result19462946.lcssa.i, -1
  %dict_capacity_ptr_base1951.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1952.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1951.i, i64 %56
  %dict_capacity1953.i = load i32, ptr %dict_capacity_ptr1952.i, align 4
  %dict_needs_growth1954.not.i = icmp ult i32 %dict_len1921.i, %dict_capacity1953.i
  br i1 %dict_needs_growth1954.not.i, label %dict_grow_after1956.i, label %dict_grow1955.i

dict_grow1955.i:                                  ; preds = %dict_find_after1926.i
  %dict_capacity_doubled1957.i = shl i32 %dict_capacity1953.i, 1
  %dict_value_bytes1958.i = shl i32 %dict_capacity1953.i, 4
  %dict_tag_bytes1959.i = shl i32 %dict_capacity1953.i, 3
  %dict_key_values1968.i = load ptr, ptr %dict_key_values_slot1899.i, align 8
  %dict_key_values1969.i = tail call ptr @realloc(ptr %dict_key_values1968.i, i32 %dict_value_bytes1958.i)
  store ptr %dict_key_values1969.i, ptr %dict_key_values_slot1899.i, align 8
  %dict_key_tags1970.i = load ptr, ptr %dict_key_tags_slot1901.i, align 8
  %dict_key_tags1971.i = tail call ptr @realloc(ptr %dict_key_tags1970.i, i32 %dict_tag_bytes1959.i)
  store ptr %dict_key_tags1971.i, ptr %dict_key_tags_slot1901.i, align 8
  %dict_values1972.i = load ptr, ptr %dict_values_slot1903.i, align 8
  %dict_values1973.i = tail call ptr @realloc(ptr %dict_values1972.i, i32 %dict_value_bytes1958.i)
  store ptr %dict_values1973.i, ptr %dict_values_slot1903.i, align 8
  %dict_value_tags1974.i = load ptr, ptr %dict_value_tags_slot1905.i, align 8
  %dict_value_tags1975.i = tail call ptr @realloc(ptr %dict_value_tags1974.i, i32 %dict_tag_bytes1959.i)
  store ptr %dict_value_tags1975.i, ptr %dict_value_tags_slot1905.i, align 8
  store i32 %dict_capacity_doubled1957.i, ptr %dict_capacity_ptr1952.i, align 4
  br label %dict_grow_after1956.i

dict_grow_after1956.i:                            ; preds = %dict_grow1955.i, %dict_find_after1926.i
  %dict_store_index1976.i = select i1 %dict_not_found1950.i, i32 %dict_len1921.i, i32 %dict_find_next_result19462946.lcssa.i
  %dict_key_values_slot_base1977.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1978.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1977.i, i64 %56
  %dict_key_values_base1979.i = load ptr, ptr %dict_key_values_slot1978.i, align 8
  %58 = sext i32 %dict_store_index1976.i to i64
  %dict_key_value_ptr1980.i = getelementptr inbounds double, ptr %dict_key_values_base1979.i, i64 %58
  store double %list_value1916.i, ptr %dict_key_value_ptr1980.i, align 8
  %dict_key_tags_slot_base1981.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1982.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1981.i, i64 %56
  %dict_key_tags_base1983.i = load ptr, ptr %dict_key_tags_slot1982.i, align 8
  %dict_key_tag_ptr1984.i = getelementptr inbounds i32, ptr %dict_key_tags_base1983.i, i64 %58
  store i32 %list_tag1917.i, ptr %dict_key_tag_ptr1984.i, align 4
  %dict_values_slot_base1985.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1986.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1985.i, i64 %56
  %dict_values_base1987.i = load ptr, ptr %dict_values_slot1986.i, align 8
  %dict_value_ptr1988.i = getelementptr inbounds double, ptr %dict_values_base1987.i, i64 %58
  store double 4.000000e+00, ptr %dict_value_ptr1988.i, align 8
  %dict_value_tags_slot_base1989.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1990.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1989.i, i64 %56
  %dict_value_tags_base1991.i = load ptr, ptr %dict_value_tags_slot1990.i, align 8
  %dict_value_tag_ptr1992.i = getelementptr inbounds i32, ptr %dict_value_tags_base1991.i, i64 %58
  store i32 0, ptr %dict_value_tag_ptr1992.i, align 4
  %dict_len_inc1993.i = zext i1 %dict_not_found1950.i to i32
  %dict_next_len1994.i = add i32 %dict_len1921.i, %dict_len_inc1993.i
  store i32 %dict_next_len1994.i, ptr %dict_length_ptr1920.i, align 4
  %list_value_base_slot_base1996.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1997.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1996.i, i64 %53
  %list_value_base1998.i = load ptr, ptr %list_value_base_slot1997.i, align 8
  %list_value_ptr1999.i = getelementptr inbounds nuw i8, ptr %list_value_base1998.i, i64 8
  %list_tag_base_slot_base2000.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2001.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2000.i, i64 %53
  %list_tag_base2002.i = load ptr, ptr %list_tag_base_slot2001.i, align 8
  %list_tag_ptr2003.i = getelementptr inbounds nuw i8, ptr %list_tag_base2002.i, i64 4
  %list_value2004.i = load double, ptr %list_value_ptr1999.i, align 8
  %list_tag2005.i = load i32, ptr %list_tag_ptr2003.i, align 4
  %dict_length_ptr_base2007.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2008.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2007.i, i64 %56
  %dict_len2009.i = load i32, ptr %dict_length_ptr2008.i, align 4
  %dict_find_keep_going20162954.not.i = icmp eq i32 %dict_len2009.i, 0
  br i1 %dict_find_keep_going20162954.not.i, label %dict_find_after2014.i, label %dict_find_body2013.lr.ph.i

dict_find_body2013.lr.ph.i:                       ; preds = %dict_grow_after1956.i
  %dict_key_values_base2022.i = load ptr, ptr %dict_key_values_slot1978.i, align 8
  %dict_key_tags_base2027.i = load ptr, ptr %dict_key_tags_slot1982.i, align 8
  br label %dict_find_body2013.i

dict_find_body2013.i:                             ; preds = %dict_find_body2013.i, %dict_find_body2013.lr.ph.i
  %dict_find_next203629522956.i = phi i32 [ 0, %dict_find_body2013.lr.ph.i ], [ %dict_find_next2036.i, %dict_find_body2013.i ]
  %dict_find_next_result203429532955.i = phi i32 [ -1, %dict_find_body2013.lr.ph.i ], [ %dict_find_next_result2034.i, %dict_find_body2013.i ]
  %dict_find_not_found_yet2019.i = icmp eq i32 %dict_find_next_result203429532955.i, -1
  %59 = sext i32 %dict_find_next203629522956.i to i64
  %dict_key_value_ptr2023.i = getelementptr inbounds double, ptr %dict_key_values_base2022.i, i64 %59
  %dict_key_value2024.i = load double, ptr %dict_key_value_ptr2023.i, align 8
  %dict_key_tag_ptr2028.i = getelementptr inbounds i32, ptr %dict_key_tags_base2027.i, i64 %59
  %dict_key_tag2029.i = load i32, ptr %dict_key_tag_ptr2028.i, align 4
  %value_tag_eq2030.i = icmp eq i32 %dict_key_tag2029.i, %list_tag2005.i
  %value_eq2031.i = fcmp oeq double %dict_key_value2024.i, %list_value2004.i
  %runtime_eq2032.i = and i1 %value_eq2031.i, %value_tag_eq2030.i
  %dict_find_should_store2033.i = and i1 %dict_find_not_found_yet2019.i, %runtime_eq2032.i
  %dict_find_next_result2034.i = select i1 %dict_find_should_store2033.i, i32 %dict_find_next203629522956.i, i32 %dict_find_next_result203429532955.i
  %dict_find_next2036.i = add nuw i32 %dict_find_next203629522956.i, 1
  %dict_find_keep_going2016.i = icmp ult i32 %dict_find_next2036.i, %dict_len2009.i
  br i1 %dict_find_keep_going2016.i, label %dict_find_body2013.i, label %dict_find_after2014.i

dict_find_after2014.i:                            ; preds = %dict_find_body2013.i, %dict_grow_after1956.i
  %dict_find_next_result20342953.lcssa.i = phi i32 [ -1, %dict_grow_after1956.i ], [ %dict_find_next_result2034.i, %dict_find_body2013.i ]
  %dict_not_found2038.i = icmp eq i32 %dict_find_next_result20342953.lcssa.i, -1
  %dict_capacity_ptr_base2039.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2040.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2039.i, i64 %56
  %dict_capacity2041.i = load i32, ptr %dict_capacity_ptr2040.i, align 4
  %dict_needs_growth2042.not.i = icmp ult i32 %dict_len2009.i, %dict_capacity2041.i
  br i1 %dict_needs_growth2042.not.i, label %dict_grow_after2044.i, label %dict_grow2043.i

dict_grow2043.i:                                  ; preds = %dict_find_after2014.i
  %dict_capacity_doubled2045.i = shl i32 %dict_capacity2041.i, 1
  %dict_value_bytes2046.i = shl i32 %dict_capacity2041.i, 4
  %dict_tag_bytes2047.i = shl i32 %dict_capacity2041.i, 3
  %dict_key_values2056.i = load ptr, ptr %dict_key_values_slot1978.i, align 8
  %dict_key_values2057.i = tail call ptr @realloc(ptr %dict_key_values2056.i, i32 %dict_value_bytes2046.i)
  store ptr %dict_key_values2057.i, ptr %dict_key_values_slot1978.i, align 8
  %dict_key_tags2058.i = load ptr, ptr %dict_key_tags_slot1982.i, align 8
  %dict_key_tags2059.i = tail call ptr @realloc(ptr %dict_key_tags2058.i, i32 %dict_tag_bytes2047.i)
  store ptr %dict_key_tags2059.i, ptr %dict_key_tags_slot1982.i, align 8
  %dict_values2060.i = load ptr, ptr %dict_values_slot1986.i, align 8
  %dict_values2061.i = tail call ptr @realloc(ptr %dict_values2060.i, i32 %dict_value_bytes2046.i)
  store ptr %dict_values2061.i, ptr %dict_values_slot1986.i, align 8
  %dict_value_tags2062.i = load ptr, ptr %dict_value_tags_slot1990.i, align 8
  %dict_value_tags2063.i = tail call ptr @realloc(ptr %dict_value_tags2062.i, i32 %dict_tag_bytes2047.i)
  store ptr %dict_value_tags2063.i, ptr %dict_value_tags_slot1990.i, align 8
  store i32 %dict_capacity_doubled2045.i, ptr %dict_capacity_ptr2040.i, align 4
  br label %dict_grow_after2044.i

dict_grow_after2044.i:                            ; preds = %dict_grow2043.i, %dict_find_after2014.i
  %dict_store_index2064.i = select i1 %dict_not_found2038.i, i32 %dict_len2009.i, i32 %dict_find_next_result20342953.lcssa.i
  %dict_key_values_slot_base2065.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2066.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2065.i, i64 %56
  %dict_key_values_base2067.i = load ptr, ptr %dict_key_values_slot2066.i, align 8
  %60 = sext i32 %dict_store_index2064.i to i64
  %dict_key_value_ptr2068.i = getelementptr inbounds double, ptr %dict_key_values_base2067.i, i64 %60
  store double %list_value2004.i, ptr %dict_key_value_ptr2068.i, align 8
  %dict_key_tags_slot_base2069.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2070.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2069.i, i64 %56
  %dict_key_tags_base2071.i = load ptr, ptr %dict_key_tags_slot2070.i, align 8
  %dict_key_tag_ptr2072.i = getelementptr inbounds i32, ptr %dict_key_tags_base2071.i, i64 %60
  store i32 %list_tag2005.i, ptr %dict_key_tag_ptr2072.i, align 4
  %dict_values_slot_base2073.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2074.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2073.i, i64 %56
  %dict_values_base2075.i = load ptr, ptr %dict_values_slot2074.i, align 8
  %dict_value_ptr2076.i = getelementptr inbounds double, ptr %dict_values_base2075.i, i64 %60
  store double 5.000000e+00, ptr %dict_value_ptr2076.i, align 8
  %dict_value_tags_slot_base2077.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2078.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2077.i, i64 %56
  %dict_value_tags_base2079.i = load ptr, ptr %dict_value_tags_slot2078.i, align 8
  %dict_value_tag_ptr2080.i = getelementptr inbounds i32, ptr %dict_value_tags_base2079.i, i64 %60
  store i32 0, ptr %dict_value_tag_ptr2080.i, align 4
  %dict_len_inc2081.i = zext i1 %dict_not_found2038.i to i32
  %dict_next_len2082.i = add i32 %dict_len2009.i, %dict_len_inc2081.i
  store i32 %dict_next_len2082.i, ptr %dict_length_ptr2008.i, align 4
  %dict_length_ptr_base2117.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2118.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2117.i, i64 %56
  %dict_len2119.i = load i32, ptr %dict_length_ptr2118.i, align 4
  %dict_find_keep_going21262961.not.i = icmp eq i32 %dict_len2119.i, 0
  br i1 %dict_find_keep_going21262961.not.i, label %dict_find_after2124.i, label %dict_find_body2123.lr.ph.i

dict_find_body2123.lr.ph.i:                       ; preds = %dict_grow_after2044.i
  %dict_key_values_base2132.i = load ptr, ptr %dict_key_values_slot2066.i, align 8
  %dict_key_tags_base2137.i = load ptr, ptr %dict_key_tags_slot2070.i, align 8
  br label %dict_find_body2123.i

dict_find_body2123.i:                             ; preds = %dict_find_body2123.i, %dict_find_body2123.lr.ph.i
  %dict_find_next214629592963.i = phi i32 [ 0, %dict_find_body2123.lr.ph.i ], [ %dict_find_next2146.i, %dict_find_body2123.i ]
  %dict_find_next_result214429602962.i = phi i32 [ -1, %dict_find_body2123.lr.ph.i ], [ %dict_find_next_result2144.i, %dict_find_body2123.i ]
  %dict_find_not_found_yet2129.i = icmp eq i32 %dict_find_next_result214429602962.i, -1
  %61 = sext i32 %dict_find_next214629592963.i to i64
  %dict_key_value_ptr2133.i = getelementptr inbounds double, ptr %dict_key_values_base2132.i, i64 %61
  %dict_key_value2134.i = load double, ptr %dict_key_value_ptr2133.i, align 8
  %dict_key_tag_ptr2138.i = getelementptr inbounds i32, ptr %dict_key_tags_base2137.i, i64 %61
  %dict_key_tag2139.i = load i32, ptr %dict_key_tag_ptr2138.i, align 4
  %value_tag_eq2140.i = icmp eq i32 %dict_key_tag2139.i, 4
  %value_eq2141.i = fcmp oeq double %dict_key_value2134.i, 0.000000e+00
  %runtime_eq2142.i = and i1 %value_eq2141.i, %value_tag_eq2140.i
  %dict_find_should_store2143.i = and i1 %dict_find_not_found_yet2129.i, %runtime_eq2142.i
  %dict_find_next_result2144.i = select i1 %dict_find_should_store2143.i, i32 %dict_find_next214629592963.i, i32 %dict_find_next_result214429602962.i
  %dict_find_next2146.i = add nuw i32 %dict_find_next214629592963.i, 1
  %dict_find_keep_going2126.i = icmp ult i32 %dict_find_next2146.i, %dict_len2119.i
  br i1 %dict_find_keep_going2126.i, label %dict_find_body2123.i, label %dict_find_after2124.i

dict_find_after2124.i:                            ; preds = %dict_find_body2123.i, %dict_grow_after2044.i
  %dict_find_next_result21442960.lcssa.i = phi i32 [ -1, %dict_grow_after2044.i ], [ %dict_find_next_result2144.i, %dict_find_body2123.i ]
  %dict_values_base2150.i = load ptr, ptr %dict_values_slot2074.i, align 8
  %62 = sext i32 %dict_find_next_result21442960.lcssa.i to i64
  %dict_value_ptr2151.i = getelementptr inbounds double, ptr %dict_values_base2150.i, i64 %62
  %dict_value_tags_base2154.i = load ptr, ptr %dict_value_tags_slot2078.i, align 8
  %dict_value_tag_ptr2155.i = getelementptr inbounds i32, ptr %dict_value_tags_base2154.i, i64 %62
  %dict_value2156.i = load double, ptr %dict_value_ptr2151.i, align 8
  %dict_value_tag2157.i = load i32, ptr %dict_value_tag_ptr2155.i, align 4
  switch i32 %dict_value_tag2157.i, label %print_number2173.i [
    i32 1, label %print_bool2168.i
    i32 5, label %print_list2170.i
    i32 7, label %print_tuple2171.i
    i32 6, label %print_dict2172.i
    i32 4, label %print_string2169.i
  ]

print_bool2168.i:                                 ; preds = %dict_find_after2124.i
  %bool_true2184.i = fcmp ueq double %dict_value2156.i, 0.000000e+00
  br i1 %bool_true2184.i, label %print_false2186.i, label %print_true2185.i

print_string2169.i:                               ; preds = %dict_find_after2124.i
  %string_id2189.i = fptoui double %dict_value2156.i to i32
  %string_ptrs_base2190.i = load ptr, ptr @pyib_string_ptrs, align 8
  %63 = sext i32 %string_id2189.i to i64
  %string_ptr_slot2191.i = getelementptr inbounds ptr, ptr %string_ptrs_base2190.i, i64 %63
  %string_ptr2192.i = load ptr, ptr %string_ptr_slot2191.i, align 8
  %puts2822.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2192.i)
  br label %print_after2174.i

print_list2170.i:                                 ; preds = %dict_find_after2124.i
  %putchar2830.i = tail call i32 @putchar(i32 91)
  %list_len_id2195.i = fptoui double %dict_value2156.i to i32
  %list_length_ptr_base2196.i = load ptr, ptr @pyib_list_lengths, align 8
  %64 = sext i32 %list_len_id2195.i to i64
  %list_length_ptr2197.i = getelementptr inbounds i32, ptr %list_length_ptr_base2196.i, i64 %64
  %list_len2198.i = load i32, ptr %list_length_ptr2197.i, align 4
  %print_list_keep_going22042970.not.i = icmp eq i32 %list_len2198.i, 0
  br i1 %print_list_keep_going22042970.not.i, label %print_list_after2202.i, label %print_list_value2208.peel.i

print_list_value2208.peel.i:                      ; preds = %print_list2170.i
  %list_value_base_slot_base2211.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2212.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2211.peel.i, i64 %64
  %list_value_base2213.peel.i = load ptr, ptr %list_value_base_slot2212.peel.i, align 8
  %list_value2219.peel.i = load double, ptr %list_value_base2213.peel.i, align 8
  %print_inline_number_call2221.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value2219.peel.i)
  %print_list_keep_going2204.peel.not.i = icmp eq i32 %list_len2198.i, 1
  br i1 %print_list_keep_going2204.peel.not.i, label %print_list_after2202.i, label %print_list_body2201.i

print_tuple2171.i:                                ; preds = %dict_find_after2124.i
  %putchar2826.i = tail call i32 @putchar(i32 40)
  %list_len_id2226.i = fptoui double %dict_value2156.i to i32
  %list_length_ptr_base2227.i = load ptr, ptr @pyib_list_lengths, align 8
  %65 = sext i32 %list_len_id2226.i to i64
  %list_length_ptr2228.i = getelementptr inbounds i32, ptr %list_length_ptr_base2227.i, i64 %65
  %list_len2229.i = load i32, ptr %list_length_ptr2228.i, align 4
  %cond3018.i = icmp eq i32 %list_len2229.i, 0
  br i1 %cond3018.i, label %print_tuple_close2256.i, label %print_list_value2239.peel.i

print_list_value2239.peel.i:                      ; preds = %print_tuple2171.i
  %list_value_base_slot_base2242.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2243.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2242.peel.i, i64 %65
  %list_value_base2244.peel.i = load ptr, ptr %list_value_base_slot2243.peel.i, align 8
  %list_value2250.peel.i = load double, ptr %list_value_base2244.peel.i, align 8
  %print_inline_number_call2252.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value2250.peel.i)
  %cond3019.i = icmp eq i32 %list_len2229.i, 1
  br i1 %cond3019.i, label %print_tuple_single_comma2255.i, label %print_list_body2232.i

print_dict2172.i:                                 ; preds = %dict_find_after2124.i
  %putchar2823.i = tail call i32 @putchar(i32 123)
  %dict_len_id2261.i = fptoui double %dict_value2156.i to i32
  %dict_length_ptr_base2262.i = load ptr, ptr @pyib_dict_lengths, align 8
  %66 = sext i32 %dict_len_id2261.i to i64
  %dict_length_ptr2263.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2262.i, i64 %66
  %dict_len2264.i = load i32, ptr %dict_length_ptr2263.i, align 4
  %print_dict_keep_going22712966.not.i = icmp eq i32 %dict_len2264.i, 0
  br i1 %print_dict_keep_going22712966.not.i, label %print_dict_after2269.i, label %print_dict_value2275.peel.i

print_dict_value2275.peel.i:                      ; preds = %print_dict2172.i
  %dict_key_values_slot_base2277.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2278.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2277.peel.i, i64 %66
  %dict_key_values_base2279.peel.i = load ptr, ptr %dict_key_values_slot2278.peel.i, align 8
  %print_dict_key2281.peel.i = load double, ptr %dict_key_values_base2279.peel.i, align 8
  %dict_values_slot_base2287.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2288.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2287.peel.i, i64 %66
  %dict_values_base2289.peel.i = load ptr, ptr %dict_values_slot2288.peel.i, align 8
  %print_dict_value2291.peel.i = load double, ptr %dict_values_base2289.peel.i, align 8
  %print_inline_number_call2297.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key2281.peel.i)
  %print_dict_colon2298.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call2299.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value2291.peel.i)
  %print_dict_keep_going2271.peel.not.i = icmp eq i32 %dict_len2264.i, 1
  br i1 %print_dict_keep_going2271.peel.not.i, label %print_dict_after2269.i, label %print_dict_body2268.i

print_number2173.i:                               ; preds = %dict_find_after2124.i
  %print_number_call2303.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.139, double %dict_value2156.i)
  br label %print_after2174.i

print_after2174.i:                                ; preds = %print_dict_after2269.i, %print_tuple_close2256.i, %print_list_after2202.i, %print_false2186.i, %print_true2185.i, %print_number2173.i, %print_string2169.i
  %dict_length_ptr_base2347.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2348.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2347.i, i64 %56
  %dict_len2349.i = load i32, ptr %dict_length_ptr2348.i, align 4
  %dict_find_keep_going23562974.not.i = icmp eq i32 %dict_len2349.i, 0
  br i1 %dict_find_keep_going23562974.not.i, label %dict_find_after2354.i, label %dict_find_body2353.lr.ph.i

dict_find_body2353.lr.ph.i:                       ; preds = %print_after2174.i
  %dict_key_values_slot_base2360.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2361.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2360.i, i64 %56
  %dict_key_values_base2362.i = load ptr, ptr %dict_key_values_slot2361.i, align 8
  %dict_key_tags_slot_base2365.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2366.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2365.i, i64 %56
  %dict_key_tags_base2367.i = load ptr, ptr %dict_key_tags_slot2366.i, align 8
  br label %dict_find_body2353.i

print_true2185.i:                                 ; preds = %print_bool2168.i
  %puts2834.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.169)
  br label %print_after2174.i

print_false2186.i:                                ; preds = %print_bool2168.i
  %puts2833.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.168)
  br label %print_after2174.i

print_list_body2201.i:                            ; preds = %print_list_value2208.peel.i, %print_list_body2201.i
  %storemerge28312971.i = phi i32 [ %print_list_next2223.i, %print_list_body2201.i ], [ 1, %print_list_value2208.peel.i ]
  %print_list_comma_call2209.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base2211.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2212.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2211.i, i64 %64
  %list_value_base2213.i = load ptr, ptr %list_value_base_slot2212.i, align 8
  %67 = sext i32 %storemerge28312971.i to i64
  %list_value_ptr2214.i = getelementptr inbounds double, ptr %list_value_base2213.i, i64 %67
  %list_value2219.i = load double, ptr %list_value_ptr2214.i, align 8
  %print_inline_number_call2221.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value2219.i)
  %print_list_next2223.i = add nuw i32 %storemerge28312971.i, 1
  %print_list_keep_going2204.i = icmp ult i32 %print_list_next2223.i, %list_len2198.i
  br i1 %print_list_keep_going2204.i, label %print_list_body2201.i, label %print_list_after2202.i, !llvm.loop !14

print_list_after2202.i:                           ; preds = %print_list_body2201.i, %print_list_value2208.peel.i, %print_list2170.i
  %puts2832.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.167)
  br label %print_after2174.i

print_list_body2232.i:                            ; preds = %print_list_value2239.peel.i, %print_list_body2232.i
  %storemerge28272969.i = phi i32 [ %print_list_next2254.i, %print_list_body2232.i ], [ 1, %print_list_value2239.peel.i ]
  %print_list_comma_call2240.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base2242.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2243.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2242.i, i64 %65
  %list_value_base2244.i = load ptr, ptr %list_value_base_slot2243.i, align 8
  %68 = sext i32 %storemerge28272969.i to i64
  %list_value_ptr2245.i = getelementptr inbounds double, ptr %list_value_base2244.i, i64 %68
  %list_value2250.i = load double, ptr %list_value_ptr2245.i, align 8
  %print_inline_number_call2252.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value2250.i)
  %print_list_next2254.i = add nuw i32 %storemerge28272969.i, 1
  %print_list_keep_going2235.i = icmp ult i32 %print_list_next2254.i, %list_len2229.i
  br i1 %print_list_keep_going2235.i, label %print_list_body2232.i, label %print_tuple_close2256.i, !llvm.loop !15

print_tuple_single_comma2255.i:                   ; preds = %print_list_value2239.peel.i
  %putchar2828.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2256.i

print_tuple_close2256.i:                          ; preds = %print_list_body2232.i, %print_tuple_single_comma2255.i, %print_tuple2171.i
  %puts2829.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.166)
  br label %print_after2174.i

print_dict_body2268.i:                            ; preds = %print_dict_value2275.peel.i, %print_dict_body2268.i
  %storemerge28242967.i = phi i32 [ %print_dict_next2301.i, %print_dict_body2268.i ], [ 1, %print_dict_value2275.peel.i ]
  %print_dict_comma_call2276.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %dict_key_values_slot_base2277.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2278.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2277.i, i64 %66
  %dict_key_values_base2279.i = load ptr, ptr %dict_key_values_slot2278.i, align 8
  %69 = sext i32 %storemerge28242967.i to i64
  %dict_key_value_ptr2280.i = getelementptr inbounds double, ptr %dict_key_values_base2279.i, i64 %69
  %print_dict_key2281.i = load double, ptr %dict_key_value_ptr2280.i, align 8
  %dict_values_slot_base2287.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2288.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2287.i, i64 %66
  %dict_values_base2289.i = load ptr, ptr %dict_values_slot2288.i, align 8
  %dict_value_ptr2290.i = getelementptr inbounds double, ptr %dict_values_base2289.i, i64 %69
  %print_dict_value2291.i = load double, ptr %dict_value_ptr2290.i, align 8
  %print_inline_number_call2297.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key2281.i)
  %print_dict_colon2298.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call2299.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value2291.i)
  %print_dict_next2301.i = add nuw i32 %storemerge28242967.i, 1
  %print_dict_keep_going2271.i = icmp ult i32 %print_dict_next2301.i, %dict_len2264.i
  br i1 %print_dict_keep_going2271.i, label %print_dict_body2268.i, label %print_dict_after2269.i, !llvm.loop !16

print_dict_after2269.i:                           ; preds = %print_dict_body2268.i, %print_dict_value2275.peel.i, %print_dict2172.i
  %puts2825.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.165)
  br label %print_after2174.i

dict_find_body2353.i:                             ; preds = %dict_find_body2353.i, %dict_find_body2353.lr.ph.i
  %dict_find_next237629722976.i = phi i32 [ 0, %dict_find_body2353.lr.ph.i ], [ %dict_find_next2376.i, %dict_find_body2353.i ]
  %dict_find_next_result237429732975.i = phi i32 [ -1, %dict_find_body2353.lr.ph.i ], [ %dict_find_next_result2374.i, %dict_find_body2353.i ]
  %dict_find_not_found_yet2359.i = icmp eq i32 %dict_find_next_result237429732975.i, -1
  %70 = sext i32 %dict_find_next237629722976.i to i64
  %dict_key_value_ptr2363.i = getelementptr inbounds double, ptr %dict_key_values_base2362.i, i64 %70
  %dict_key_value2364.i = load double, ptr %dict_key_value_ptr2363.i, align 8
  %dict_key_tag_ptr2368.i = getelementptr inbounds i32, ptr %dict_key_tags_base2367.i, i64 %70
  %dict_key_tag2369.i = load i32, ptr %dict_key_tag_ptr2368.i, align 4
  %value_tag_eq2370.i = icmp eq i32 %dict_key_tag2369.i, 4
  %value_eq2371.i = fcmp oeq double %dict_key_value2364.i, 1.000000e+00
  %runtime_eq2372.i = and i1 %value_eq2371.i, %value_tag_eq2370.i
  %dict_find_should_store2373.i = and i1 %dict_find_not_found_yet2359.i, %runtime_eq2372.i
  %dict_find_next_result2374.i = select i1 %dict_find_should_store2373.i, i32 %dict_find_next237629722976.i, i32 %dict_find_next_result237429732975.i
  %dict_find_next2376.i = add nuw i32 %dict_find_next237629722976.i, 1
  %dict_find_keep_going2356.i = icmp ult i32 %dict_find_next2376.i, %dict_len2349.i
  br i1 %dict_find_keep_going2356.i, label %dict_find_body2353.i, label %dict_find_after2354.i

dict_find_after2354.i:                            ; preds = %dict_find_body2353.i, %print_after2174.i
  %dict_find_next_result23742973.lcssa.i = phi i32 [ -1, %print_after2174.i ], [ %dict_find_next_result2374.i, %dict_find_body2353.i ]
  %dict_not_found2378.i = icmp eq i32 %dict_find_next_result23742973.lcssa.i, -1
  %dict_capacity_ptr_base2379.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2380.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2379.i, i64 %56
  %dict_capacity2381.i = load i32, ptr %dict_capacity_ptr2380.i, align 4
  %dict_needs_growth2382.not.i = icmp ult i32 %dict_len2349.i, %dict_capacity2381.i
  br i1 %dict_needs_growth2382.not.i, label %dict_grow_after2384.i, label %dict_grow2383.i

dict_grow2383.i:                                  ; preds = %dict_find_after2354.i
  %dict_capacity_doubled2385.i = shl i32 %dict_capacity2381.i, 1
  %dict_value_bytes2386.i = shl i32 %dict_capacity2381.i, 4
  %dict_tag_bytes2387.i = shl i32 %dict_capacity2381.i, 3
  %dict_key_values_slot_base2388.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2389.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2388.i, i64 %56
  %dict_key_tags_slot_base2390.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2391.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2390.i, i64 %56
  %dict_values_slot_base2392.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2393.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2392.i, i64 %56
  %dict_value_tags_slot_base2394.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2395.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2394.i, i64 %56
  %dict_key_values2396.i = load ptr, ptr %dict_key_values_slot2389.i, align 8
  %dict_key_values2397.i = tail call ptr @realloc(ptr %dict_key_values2396.i, i32 %dict_value_bytes2386.i)
  store ptr %dict_key_values2397.i, ptr %dict_key_values_slot2389.i, align 8
  %dict_key_tags2398.i = load ptr, ptr %dict_key_tags_slot2391.i, align 8
  %dict_key_tags2399.i = tail call ptr @realloc(ptr %dict_key_tags2398.i, i32 %dict_tag_bytes2387.i)
  store ptr %dict_key_tags2399.i, ptr %dict_key_tags_slot2391.i, align 8
  %dict_values2400.i = load ptr, ptr %dict_values_slot2393.i, align 8
  %dict_values2401.i = tail call ptr @realloc(ptr %dict_values2400.i, i32 %dict_value_bytes2386.i)
  store ptr %dict_values2401.i, ptr %dict_values_slot2393.i, align 8
  %dict_value_tags2402.i = load ptr, ptr %dict_value_tags_slot2395.i, align 8
  %dict_value_tags2403.i = tail call ptr @realloc(ptr %dict_value_tags2402.i, i32 %dict_tag_bytes2387.i)
  store ptr %dict_value_tags2403.i, ptr %dict_value_tags_slot2395.i, align 8
  store i32 %dict_capacity_doubled2385.i, ptr %dict_capacity_ptr2380.i, align 4
  br label %dict_grow_after2384.i

dict_grow_after2384.i:                            ; preds = %dict_grow2383.i, %dict_find_after2354.i
  %dict_store_index2404.i = select i1 %dict_not_found2378.i, i32 %dict_len2349.i, i32 %dict_find_next_result23742973.lcssa.i
  %dict_key_values_slot_base2405.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2406.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2405.i, i64 %56
  %dict_key_values_base2407.i = load ptr, ptr %dict_key_values_slot2406.i, align 8
  %71 = sext i32 %dict_store_index2404.i to i64
  %dict_key_value_ptr2408.i = getelementptr inbounds double, ptr %dict_key_values_base2407.i, i64 %71
  store double 1.000000e+00, ptr %dict_key_value_ptr2408.i, align 8
  %dict_key_tags_slot_base2409.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2410.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2409.i, i64 %56
  %dict_key_tags_base2411.i = load ptr, ptr %dict_key_tags_slot2410.i, align 8
  %dict_key_tag_ptr2412.i = getelementptr inbounds i32, ptr %dict_key_tags_base2411.i, i64 %71
  store i32 4, ptr %dict_key_tag_ptr2412.i, align 4
  %dict_values_slot_base2413.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2414.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2413.i, i64 %56
  %dict_values_base2415.i = load ptr, ptr %dict_values_slot2414.i, align 8
  %dict_value_ptr2416.i = getelementptr inbounds double, ptr %dict_values_base2415.i, i64 %71
  store double 8.000000e+00, ptr %dict_value_ptr2416.i, align 8
  %dict_value_tags_slot_base2417.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2418.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2417.i, i64 %56
  %dict_value_tags_base2419.i = load ptr, ptr %dict_value_tags_slot2418.i, align 8
  %dict_value_tag_ptr2420.i = getelementptr inbounds i32, ptr %dict_value_tags_base2419.i, i64 %71
  store i32 0, ptr %dict_value_tag_ptr2420.i, align 4
  %dict_len_inc2421.i = zext i1 %dict_not_found2378.i to i32
  %dict_next_len2422.i = add i32 %dict_len2349.i, %dict_len_inc2421.i
  store i32 %dict_next_len2422.i, ptr %dict_length_ptr2348.i, align 4
  %dict_length_ptr_base2447.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2448.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2447.i, i64 %56
  %dict_len2449.i = load i32, ptr %dict_length_ptr2448.i, align 4
  %dict_find_keep_going24562981.not.i = icmp eq i32 %dict_len2449.i, 0
  br i1 %dict_find_keep_going24562981.not.i, label %dict_find_after2454.i, label %dict_find_body2453.lr.ph.i

dict_find_body2453.lr.ph.i:                       ; preds = %dict_grow_after2384.i
  %dict_key_values_base2462.i = load ptr, ptr %dict_key_values_slot2406.i, align 8
  %dict_key_tags_base2467.i = load ptr, ptr %dict_key_tags_slot2410.i, align 8
  br label %dict_find_body2453.i

dict_find_body2453.i:                             ; preds = %dict_find_body2453.i, %dict_find_body2453.lr.ph.i
  %dict_find_next247629792983.i = phi i32 [ 0, %dict_find_body2453.lr.ph.i ], [ %dict_find_next2476.i, %dict_find_body2453.i ]
  %dict_find_next_result247429802982.i = phi i32 [ -1, %dict_find_body2453.lr.ph.i ], [ %dict_find_next_result2474.i, %dict_find_body2453.i ]
  %dict_find_not_found_yet2459.i = icmp eq i32 %dict_find_next_result247429802982.i, -1
  %72 = sext i32 %dict_find_next247629792983.i to i64
  %dict_key_value_ptr2463.i = getelementptr inbounds double, ptr %dict_key_values_base2462.i, i64 %72
  %dict_key_value2464.i = load double, ptr %dict_key_value_ptr2463.i, align 8
  %dict_key_tag_ptr2468.i = getelementptr inbounds i32, ptr %dict_key_tags_base2467.i, i64 %72
  %dict_key_tag2469.i = load i32, ptr %dict_key_tag_ptr2468.i, align 4
  %value_tag_eq2470.i = icmp eq i32 %dict_key_tag2469.i, 4
  %value_eq2471.i = fcmp oeq double %dict_key_value2464.i, 1.000000e+00
  %runtime_eq2472.i = and i1 %value_eq2471.i, %value_tag_eq2470.i
  %dict_find_should_store2473.i = and i1 %dict_find_not_found_yet2459.i, %runtime_eq2472.i
  %dict_find_next_result2474.i = select i1 %dict_find_should_store2473.i, i32 %dict_find_next247629792983.i, i32 %dict_find_next_result247429802982.i
  %dict_find_next2476.i = add nuw i32 %dict_find_next247629792983.i, 1
  %dict_find_keep_going2456.i = icmp ult i32 %dict_find_next2476.i, %dict_len2449.i
  br i1 %dict_find_keep_going2456.i, label %dict_find_body2453.i, label %dict_find_after2454.i

dict_find_after2454.i:                            ; preds = %dict_find_body2453.i, %dict_grow_after2384.i
  %dict_find_next_result24742980.lcssa.i = phi i32 [ -1, %dict_grow_after2384.i ], [ %dict_find_next_result2474.i, %dict_find_body2453.i ]
  %dict_values_base2480.i = load ptr, ptr %dict_values_slot2414.i, align 8
  %73 = sext i32 %dict_find_next_result24742980.lcssa.i to i64
  %dict_value_ptr2481.i = getelementptr inbounds double, ptr %dict_values_base2480.i, i64 %73
  %dict_value_tags_base2484.i = load ptr, ptr %dict_value_tags_slot2418.i, align 8
  %dict_value_tag_ptr2485.i = getelementptr inbounds i32, ptr %dict_value_tags_base2484.i, i64 %73
  %dict_value2486.i = load double, ptr %dict_value_ptr2481.i, align 8
  %dict_value_tag2487.i = load i32, ptr %dict_value_tag_ptr2485.i, align 4
  switch i32 %dict_value_tag2487.i, label %print_number2503.i [
    i32 1, label %print_bool2498.i
    i32 5, label %print_list2500.i
    i32 7, label %print_tuple2501.i
    i32 6, label %print_dict2502.i
    i32 4, label %print_string2499.i
  ]

print_bool2498.i:                                 ; preds = %dict_find_after2454.i
  %bool_true2514.i = fcmp ueq double %dict_value2486.i, 0.000000e+00
  br i1 %bool_true2514.i, label %print_false2516.i, label %print_true2515.i

print_string2499.i:                               ; preds = %dict_find_after2454.i
  %string_id2519.i = fptoui double %dict_value2486.i to i32
  %string_ptrs_base2520.i = load ptr, ptr @pyib_string_ptrs, align 8
  %74 = sext i32 %string_id2519.i to i64
  %string_ptr_slot2521.i = getelementptr inbounds ptr, ptr %string_ptrs_base2520.i, i64 %74
  %string_ptr2522.i = load ptr, ptr %string_ptr_slot2521.i, align 8
  %puts2835.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2522.i)
  br label %py_main.exit

print_list2500.i:                                 ; preds = %dict_find_after2454.i
  %putchar2843.i = tail call i32 @putchar(i32 91)
  %list_len_id2525.i = fptoui double %dict_value2486.i to i32
  %list_length_ptr_base2526.i = load ptr, ptr @pyib_list_lengths, align 8
  %75 = sext i32 %list_len_id2525.i to i64
  %list_length_ptr2527.i = getelementptr inbounds i32, ptr %list_length_ptr_base2526.i, i64 %75
  %list_len2528.i = load i32, ptr %list_length_ptr2527.i, align 4
  %print_list_keep_going25342990.not.i = icmp eq i32 %list_len2528.i, 0
  br i1 %print_list_keep_going25342990.not.i, label %print_list_after2532.i, label %print_list_value2538.peel.i

print_list_value2538.peel.i:                      ; preds = %print_list2500.i
  %list_value_base_slot_base2541.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2542.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2541.peel.i, i64 %75
  %list_value_base2543.peel.i = load ptr, ptr %list_value_base_slot2542.peel.i, align 8
  %list_value2549.peel.i = load double, ptr %list_value_base2543.peel.i, align 8
  %print_inline_number_call2551.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value2549.peel.i)
  %print_list_keep_going2534.peel.not.i = icmp eq i32 %list_len2528.i, 1
  br i1 %print_list_keep_going2534.peel.not.i, label %print_list_after2532.i, label %print_list_body2531.i

print_tuple2501.i:                                ; preds = %dict_find_after2454.i
  %putchar2839.i = tail call i32 @putchar(i32 40)
  %list_len_id2556.i = fptoui double %dict_value2486.i to i32
  %list_length_ptr_base2557.i = load ptr, ptr @pyib_list_lengths, align 8
  %76 = sext i32 %list_len_id2556.i to i64
  %list_length_ptr2558.i = getelementptr inbounds i32, ptr %list_length_ptr_base2557.i, i64 %76
  %list_len2559.i = load i32, ptr %list_length_ptr2558.i, align 4
  %cond3020.i = icmp eq i32 %list_len2559.i, 0
  br i1 %cond3020.i, label %print_tuple_close2586.i, label %print_list_value2569.peel.i

print_list_value2569.peel.i:                      ; preds = %print_tuple2501.i
  %list_value_base_slot_base2572.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2573.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2572.peel.i, i64 %76
  %list_value_base2574.peel.i = load ptr, ptr %list_value_base_slot2573.peel.i, align 8
  %list_value2580.peel.i = load double, ptr %list_value_base2574.peel.i, align 8
  %print_inline_number_call2582.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value2580.peel.i)
  %cond3021.i = icmp eq i32 %list_len2559.i, 1
  br i1 %cond3021.i, label %print_tuple_single_comma2585.i, label %print_list_body2562.i

print_dict2502.i:                                 ; preds = %dict_find_after2454.i
  %putchar2836.i = tail call i32 @putchar(i32 123)
  %dict_len_id2591.i = fptoui double %dict_value2486.i to i32
  %dict_length_ptr_base2592.i = load ptr, ptr @pyib_dict_lengths, align 8
  %77 = sext i32 %dict_len_id2591.i to i64
  %dict_length_ptr2593.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2592.i, i64 %77
  %dict_len2594.i = load i32, ptr %dict_length_ptr2593.i, align 4
  %print_dict_keep_going26012986.not.i = icmp eq i32 %dict_len2594.i, 0
  br i1 %print_dict_keep_going26012986.not.i, label %print_dict_after2599.i, label %print_dict_value2605.peel.i

print_dict_value2605.peel.i:                      ; preds = %print_dict2502.i
  %dict_key_values_slot_base2607.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2608.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2607.peel.i, i64 %77
  %dict_key_values_base2609.peel.i = load ptr, ptr %dict_key_values_slot2608.peel.i, align 8
  %print_dict_key2611.peel.i = load double, ptr %dict_key_values_base2609.peel.i, align 8
  %dict_values_slot_base2617.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2618.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2617.peel.i, i64 %77
  %dict_values_base2619.peel.i = load ptr, ptr %dict_values_slot2618.peel.i, align 8
  %print_dict_value2621.peel.i = load double, ptr %dict_values_base2619.peel.i, align 8
  %print_inline_number_call2627.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key2611.peel.i)
  %print_dict_colon2628.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call2629.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value2621.peel.i)
  %print_dict_keep_going2601.peel.not.i = icmp eq i32 %dict_len2594.i, 1
  br i1 %print_dict_keep_going2601.peel.not.i, label %print_dict_after2599.i, label %print_dict_body2598.i

print_number2503.i:                               ; preds = %dict_find_after2454.i
  %print_number_call2633.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.139, double %dict_value2486.i)
  br label %py_main.exit

print_true2515.i:                                 ; preds = %print_bool2498.i
  %puts2847.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.169)
  br label %py_main.exit

print_false2516.i:                                ; preds = %print_bool2498.i
  %puts2846.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.168)
  br label %py_main.exit

print_list_body2531.i:                            ; preds = %print_list_value2538.peel.i, %print_list_body2531.i
  %storemerge28442991.i = phi i32 [ %print_list_next2553.i, %print_list_body2531.i ], [ 1, %print_list_value2538.peel.i ]
  %print_list_comma_call2539.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base2541.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2542.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2541.i, i64 %75
  %list_value_base2543.i = load ptr, ptr %list_value_base_slot2542.i, align 8
  %78 = sext i32 %storemerge28442991.i to i64
  %list_value_ptr2544.i = getelementptr inbounds double, ptr %list_value_base2543.i, i64 %78
  %list_value2549.i = load double, ptr %list_value_ptr2544.i, align 8
  %print_inline_number_call2551.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value2549.i)
  %print_list_next2553.i = add nuw i32 %storemerge28442991.i, 1
  %print_list_keep_going2534.i = icmp ult i32 %print_list_next2553.i, %list_len2528.i
  br i1 %print_list_keep_going2534.i, label %print_list_body2531.i, label %print_list_after2532.i, !llvm.loop !17

print_list_after2532.i:                           ; preds = %print_list_body2531.i, %print_list_value2538.peel.i, %print_list2500.i
  %puts2845.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.167)
  br label %py_main.exit

print_list_body2562.i:                            ; preds = %print_list_value2569.peel.i, %print_list_body2562.i
  %storemerge28402989.i = phi i32 [ %print_list_next2584.i, %print_list_body2562.i ], [ 1, %print_list_value2569.peel.i ]
  %print_list_comma_call2570.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %list_value_base_slot_base2572.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2573.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2572.i, i64 %76
  %list_value_base2574.i = load ptr, ptr %list_value_base_slot2573.i, align 8
  %79 = sext i32 %storemerge28402989.i to i64
  %list_value_ptr2575.i = getelementptr inbounds double, ptr %list_value_base2574.i, i64 %79
  %list_value2580.i = load double, ptr %list_value_ptr2575.i, align 8
  %print_inline_number_call2582.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %list_value2580.i)
  %print_list_next2584.i = add nuw i32 %storemerge28402989.i, 1
  %print_list_keep_going2565.i = icmp ult i32 %print_list_next2584.i, %list_len2559.i
  br i1 %print_list_keep_going2565.i, label %print_list_body2562.i, label %print_tuple_close2586.i, !llvm.loop !18

print_tuple_single_comma2585.i:                   ; preds = %print_list_value2569.peel.i
  %putchar2841.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2586.i

print_tuple_close2586.i:                          ; preds = %print_list_body2562.i, %print_tuple_single_comma2585.i, %print_tuple2501.i
  %puts2842.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.166)
  br label %py_main.exit

print_dict_body2598.i:                            ; preds = %print_dict_value2605.peel.i, %print_dict_body2598.i
  %storemerge28372987.i = phi i32 [ %print_dict_next2631.i, %print_dict_body2598.i ], [ 1, %print_dict_value2605.peel.i ]
  %print_dict_comma_call2606.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.134)
  %dict_key_values_slot_base2607.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2608.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2607.i, i64 %77
  %dict_key_values_base2609.i = load ptr, ptr %dict_key_values_slot2608.i, align 8
  %80 = sext i32 %storemerge28372987.i to i64
  %dict_key_value_ptr2610.i = getelementptr inbounds double, ptr %dict_key_values_base2609.i, i64 %80
  %print_dict_key2611.i = load double, ptr %dict_key_value_ptr2610.i, align 8
  %dict_values_slot_base2617.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2618.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2617.i, i64 %77
  %dict_values_base2619.i = load ptr, ptr %dict_values_slot2618.i, align 8
  %dict_value_ptr2620.i = getelementptr inbounds double, ptr %dict_values_base2619.i, i64 %80
  %print_dict_value2621.i = load double, ptr %dict_value_ptr2620.i, align 8
  %print_inline_number_call2627.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_key2611.i)
  %print_dict_colon2628.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.136)
  %print_inline_number_call2629.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.137, double %print_dict_value2621.i)
  %print_dict_next2631.i = add nuw i32 %storemerge28372987.i, 1
  %print_dict_keep_going2601.i = icmp ult i32 %print_dict_next2631.i, %dict_len2594.i
  br i1 %print_dict_keep_going2601.i, label %print_dict_body2598.i, label %print_dict_after2599.i, !llvm.loop !19

print_dict_after2599.i:                           ; preds = %print_dict_body2598.i, %print_dict_value2605.peel.i, %print_dict2502.i
  %puts2838.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.165)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_string2499.i, %print_number2503.i, %print_true2515.i, %print_false2516.i, %print_list_after2532.i, %print_tuple_close2586.i, %print_dict_after2599.i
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
