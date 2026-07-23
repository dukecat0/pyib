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
@dict_comma.140 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.142 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.143 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.146 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [2 x i8] c"a\00", align 1
@str_data_1 = private unnamed_addr constant [2 x i8] c"b\00", align 1
@str.177 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.178 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.179 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.180 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.181 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.182 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 1, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 2
  store ptr @str.182, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 2
  store i32 4, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 3
  store ptr @str.181, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 3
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
  %dict_find_keep_going2886.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going2886.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %dict_table_grow_after.i
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter = and i32 %dict_len.i, 1
  %4 = icmp eq i32 %dict_len.i, 1
  br i1 %4, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.lr.ph.i.new

dict_find_body.lr.ph.i.new:                       ; preds = %dict_find_body.lr.ph.i
  %unroll_iter = and i32 %dict_len.i, -2
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i.new
  %dict_find_next28842888.i = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result28852887.i = phi i32 [ -1, %dict_find_body.lr.ph.i.new ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %niter = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %niter.next.1, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result28852887.i, -1
  %5 = sext i32 %dict_find_next28842888.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %5
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %5
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, %list_tag.i
  %value_eq.i = fcmp oeq double %dict_key_value.i, %list_value.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next28842888.i, i32 %dict_find_next_result28852887.i
  %dict_find_next.i = or disjoint i32 %dict_find_next28842888.i, 1
  %dict_find_not_found_yet.i.1 = icmp eq i32 %dict_find_next_result.i, -1
  %6 = sext i32 %dict_find_next.i to i64
  %dict_key_value_ptr.i.1 = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %6
  %dict_key_value.i.1 = load double, ptr %dict_key_value_ptr.i.1, align 8
  %dict_key_tag_ptr.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %6
  %dict_key_tag.i.1 = load i32, ptr %dict_key_tag_ptr.i.1, align 4
  %value_tag_eq.i.1 = icmp eq i32 %dict_key_tag.i.1, %list_tag.i
  %value_eq.i.1 = fcmp oeq double %dict_key_value.i.1, %list_value.i
  %runtime_eq.i.1 = and i1 %value_eq.i.1, %value_tag_eq.i.1
  %dict_find_should_store.i.1 = and i1 %dict_find_not_found_yet.i.1, %runtime_eq.i.1
  %dict_find_next_result.i.1 = select i1 %dict_find_should_store.i.1, i32 %dict_find_next.i, i32 %dict_find_next_result.i
  %dict_find_next.i.1 = add nuw i32 %dict_find_next28842888.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i

dict_find_after.i.loopexit.unr-lcssa:             ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next_result.i.lcssa.ph = phi i32 [ undef, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %dict_find_next28842888.i.unr = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result28852887.i.unr = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after.i, label %dict_find_body.i.epil

dict_find_body.i.epil:                            ; preds = %dict_find_after.i.loopexit.unr-lcssa
  %dict_find_not_found_yet.i.epil = icmp eq i32 %dict_find_next_result28852887.i.unr, -1
  %7 = sext i32 %dict_find_next28842888.i.unr to i64
  %dict_key_value_ptr.i.epil = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %7
  %dict_key_value.i.epil = load double, ptr %dict_key_value_ptr.i.epil, align 8
  %dict_key_tag_ptr.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %7
  %dict_key_tag.i.epil = load i32, ptr %dict_key_tag_ptr.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %dict_key_tag.i.epil, %list_tag.i
  %value_eq.i.epil = fcmp oeq double %dict_key_value.i.epil, %list_value.i
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %dict_find_should_store.i.epil = and i1 %dict_find_not_found_yet.i.epil, %runtime_eq.i.epil
  %dict_find_next_result.i.epil = select i1 %dict_find_should_store.i.epil, i32 %dict_find_next28842888.i.unr, i32 %dict_find_next_result28852887.i.unr
  br label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i.epil, %dict_find_after.i.loopexit.unr-lcssa, %dict_table_grow_after.i
  %dict_find_next_result2885.lcssa.i = phi i32 [ -1, %dict_table_grow_after.i ], [ %dict_find_next_result.i.lcssa.ph, %dict_find_after.i.loopexit.unr-lcssa ], [ %dict_find_next_result.i.epil, %dict_find_body.i.epil ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result2885.lcssa.i, -1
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
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result2885.lcssa.i
  %dict_key_values_slot_base117.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot118.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base117.i, i64 %3
  %dict_key_values_base119.i = load ptr, ptr %dict_key_values_slot118.i, align 8
  %8 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr120.i = getelementptr inbounds double, ptr %dict_key_values_base119.i, i64 %8
  store double %list_value.i, ptr %dict_key_value_ptr120.i, align 8
  %dict_key_tags_slot_base121.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot122.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base121.i, i64 %3
  %dict_key_tags_base123.i = load ptr, ptr %dict_key_tags_slot122.i, align 8
  %dict_key_tag_ptr124.i = getelementptr inbounds i32, ptr %dict_key_tags_base123.i, i64 %8
  store i32 %list_tag.i, ptr %dict_key_tag_ptr124.i, align 4
  %dict_values_slot_base125.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot126.i = getelementptr inbounds ptr, ptr %dict_values_slot_base125.i, i64 %3
  %dict_values_base.i = load ptr, ptr %dict_values_slot126.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %8
  store double 1.000000e+01, ptr %dict_value_ptr.i, align 8
  %dict_value_tags_slot_base127.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot128.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base127.i, i64 %3
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot128.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %8
  store i32 0, ptr %dict_value_tag_ptr.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr95.i, align 4
  %list_value_base_slot_base130.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot131.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base130.i, i64 %0
  %list_value_base132.i = load ptr, ptr %list_value_base_slot131.i, align 8
  %list_value_ptr133.i = getelementptr inbounds double, ptr %list_value_base132.i, i64 1
  %list_tag_base_slot_base134.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot135.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base134.i, i64 %0
  %list_tag_base136.i = load ptr, ptr %list_tag_base_slot135.i, align 8
  %list_tag_ptr137.i = getelementptr inbounds i32, ptr %list_tag_base136.i, i64 1
  %list_value138.i = load double, ptr %list_value_ptr133.i, align 8
  %list_tag139.i = load i32, ptr %list_tag_ptr137.i, align 4
  %dict_length_ptr_base141.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr142.i = getelementptr inbounds i32, ptr %dict_length_ptr_base141.i, i64 %3
  %dict_len143.i = load i32, ptr %dict_length_ptr142.i, align 4
  %dict_find_keep_going1502892.not.i = icmp eq i32 %dict_len143.i, 0
  br i1 %dict_find_keep_going1502892.not.i, label %dict_find_after148.i, label %dict_find_body147.lr.ph.i

dict_find_body147.lr.ph.i:                        ; preds = %dict_grow_after.i
  %dict_key_values_base156.i = load ptr, ptr %dict_key_values_slot118.i, align 8
  %dict_key_tags_base161.i = load ptr, ptr %dict_key_tags_slot122.i, align 8
  %xtraiter8 = and i32 %dict_len143.i, 1
  %9 = icmp eq i32 %dict_len143.i, 1
  br i1 %9, label %dict_find_after148.i.loopexit.unr-lcssa, label %dict_find_body147.lr.ph.i.new

dict_find_body147.lr.ph.i.new:                    ; preds = %dict_find_body147.lr.ph.i
  %unroll_iter11 = and i32 %dict_len143.i, -2
  br label %dict_find_body147.i

dict_find_body147.i:                              ; preds = %dict_find_body147.i, %dict_find_body147.lr.ph.i.new
  %dict_find_next17028902894.i = phi i32 [ 0, %dict_find_body147.lr.ph.i.new ], [ %dict_find_next170.i.1, %dict_find_body147.i ]
  %dict_find_next_result16828912893.i = phi i32 [ -1, %dict_find_body147.lr.ph.i.new ], [ %dict_find_next_result168.i.1, %dict_find_body147.i ]
  %niter12 = phi i32 [ 0, %dict_find_body147.lr.ph.i.new ], [ %niter12.next.1, %dict_find_body147.i ]
  %dict_find_not_found_yet153.i = icmp eq i32 %dict_find_next_result16828912893.i, -1
  %10 = sext i32 %dict_find_next17028902894.i to i64
  %dict_key_value_ptr157.i = getelementptr inbounds double, ptr %dict_key_values_base156.i, i64 %10
  %dict_key_value158.i = load double, ptr %dict_key_value_ptr157.i, align 8
  %dict_key_tag_ptr162.i = getelementptr inbounds i32, ptr %dict_key_tags_base161.i, i64 %10
  %dict_key_tag163.i = load i32, ptr %dict_key_tag_ptr162.i, align 4
  %value_tag_eq164.i = icmp eq i32 %dict_key_tag163.i, %list_tag139.i
  %value_eq165.i = fcmp oeq double %dict_key_value158.i, %list_value138.i
  %runtime_eq166.i = and i1 %value_eq165.i, %value_tag_eq164.i
  %dict_find_should_store167.i = and i1 %dict_find_not_found_yet153.i, %runtime_eq166.i
  %dict_find_next_result168.i = select i1 %dict_find_should_store167.i, i32 %dict_find_next17028902894.i, i32 %dict_find_next_result16828912893.i
  %dict_find_next170.i = or disjoint i32 %dict_find_next17028902894.i, 1
  %dict_find_not_found_yet153.i.1 = icmp eq i32 %dict_find_next_result168.i, -1
  %11 = sext i32 %dict_find_next170.i to i64
  %dict_key_value_ptr157.i.1 = getelementptr inbounds double, ptr %dict_key_values_base156.i, i64 %11
  %dict_key_value158.i.1 = load double, ptr %dict_key_value_ptr157.i.1, align 8
  %dict_key_tag_ptr162.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base161.i, i64 %11
  %dict_key_tag163.i.1 = load i32, ptr %dict_key_tag_ptr162.i.1, align 4
  %value_tag_eq164.i.1 = icmp eq i32 %dict_key_tag163.i.1, %list_tag139.i
  %value_eq165.i.1 = fcmp oeq double %dict_key_value158.i.1, %list_value138.i
  %runtime_eq166.i.1 = and i1 %value_eq165.i.1, %value_tag_eq164.i.1
  %dict_find_should_store167.i.1 = and i1 %dict_find_not_found_yet153.i.1, %runtime_eq166.i.1
  %dict_find_next_result168.i.1 = select i1 %dict_find_should_store167.i.1, i32 %dict_find_next170.i, i32 %dict_find_next_result168.i
  %dict_find_next170.i.1 = add nuw i32 %dict_find_next17028902894.i, 2
  %niter12.next.1 = add i32 %niter12, 2
  %niter12.ncmp.1.not = icmp eq i32 %niter12.next.1, %unroll_iter11
  br i1 %niter12.ncmp.1.not, label %dict_find_after148.i.loopexit.unr-lcssa, label %dict_find_body147.i

dict_find_after148.i.loopexit.unr-lcssa:          ; preds = %dict_find_body147.i, %dict_find_body147.lr.ph.i
  %dict_find_next_result168.i.lcssa.ph = phi i32 [ undef, %dict_find_body147.lr.ph.i ], [ %dict_find_next_result168.i.1, %dict_find_body147.i ]
  %dict_find_next17028902894.i.unr = phi i32 [ 0, %dict_find_body147.lr.ph.i ], [ %dict_find_next170.i.1, %dict_find_body147.i ]
  %dict_find_next_result16828912893.i.unr = phi i32 [ -1, %dict_find_body147.lr.ph.i ], [ %dict_find_next_result168.i.1, %dict_find_body147.i ]
  %lcmp.mod9.not = icmp eq i32 %xtraiter8, 0
  br i1 %lcmp.mod9.not, label %dict_find_after148.i, label %dict_find_body147.i.epil

dict_find_body147.i.epil:                         ; preds = %dict_find_after148.i.loopexit.unr-lcssa
  %dict_find_not_found_yet153.i.epil = icmp eq i32 %dict_find_next_result16828912893.i.unr, -1
  %12 = sext i32 %dict_find_next17028902894.i.unr to i64
  %dict_key_value_ptr157.i.epil = getelementptr inbounds double, ptr %dict_key_values_base156.i, i64 %12
  %dict_key_value158.i.epil = load double, ptr %dict_key_value_ptr157.i.epil, align 8
  %dict_key_tag_ptr162.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base161.i, i64 %12
  %dict_key_tag163.i.epil = load i32, ptr %dict_key_tag_ptr162.i.epil, align 4
  %value_tag_eq164.i.epil = icmp eq i32 %dict_key_tag163.i.epil, %list_tag139.i
  %value_eq165.i.epil = fcmp oeq double %dict_key_value158.i.epil, %list_value138.i
  %runtime_eq166.i.epil = and i1 %value_eq165.i.epil, %value_tag_eq164.i.epil
  %dict_find_should_store167.i.epil = and i1 %dict_find_not_found_yet153.i.epil, %runtime_eq166.i.epil
  %dict_find_next_result168.i.epil = select i1 %dict_find_should_store167.i.epil, i32 %dict_find_next17028902894.i.unr, i32 %dict_find_next_result16828912893.i.unr
  br label %dict_find_after148.i

dict_find_after148.i:                             ; preds = %dict_find_body147.i.epil, %dict_find_after148.i.loopexit.unr-lcssa, %dict_grow_after.i
  %dict_find_next_result1682891.lcssa.i = phi i32 [ -1, %dict_grow_after.i ], [ %dict_find_next_result168.i.lcssa.ph, %dict_find_after148.i.loopexit.unr-lcssa ], [ %dict_find_next_result168.i.epil, %dict_find_body147.i.epil ]
  %dict_not_found172.i = icmp eq i32 %dict_find_next_result1682891.lcssa.i, -1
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
  %dict_store_index198.i = select i1 %dict_not_found172.i, i32 %dict_len143.i, i32 %dict_find_next_result1682891.lcssa.i
  %dict_key_values_slot_base199.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot200.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base199.i, i64 %3
  %dict_key_values_base201.i = load ptr, ptr %dict_key_values_slot200.i, align 8
  %13 = sext i32 %dict_store_index198.i to i64
  %dict_key_value_ptr202.i = getelementptr inbounds double, ptr %dict_key_values_base201.i, i64 %13
  store double %list_value138.i, ptr %dict_key_value_ptr202.i, align 8
  %dict_key_tags_slot_base203.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot204.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base203.i, i64 %3
  %dict_key_tags_base205.i = load ptr, ptr %dict_key_tags_slot204.i, align 8
  %dict_key_tag_ptr206.i = getelementptr inbounds i32, ptr %dict_key_tags_base205.i, i64 %13
  store i32 %list_tag139.i, ptr %dict_key_tag_ptr206.i, align 4
  %dict_values_slot_base207.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot208.i = getelementptr inbounds ptr, ptr %dict_values_slot_base207.i, i64 %3
  %dict_values_base209.i = load ptr, ptr %dict_values_slot208.i, align 8
  %dict_value_ptr210.i = getelementptr inbounds double, ptr %dict_values_base209.i, i64 %13
  store double 2.000000e+01, ptr %dict_value_ptr210.i, align 8
  %dict_value_tags_slot_base211.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot212.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base211.i, i64 %3
  %dict_value_tags_base213.i = load ptr, ptr %dict_value_tags_slot212.i, align 8
  %dict_value_tag_ptr214.i = getelementptr inbounds i32, ptr %dict_value_tags_base213.i, i64 %13
  store i32 0, ptr %dict_value_tag_ptr214.i, align 4
  %dict_len_inc215.i = zext i1 %dict_not_found172.i to i32
  %dict_next_len216.i = add i32 %dict_len143.i, %dict_len_inc215.i
  store i32 %dict_next_len216.i, ptr %dict_length_ptr142.i, align 4
  %dict_length_ptr_base247.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr248.i = getelementptr inbounds i32, ptr %dict_length_ptr_base247.i, i64 %3
  %dict_len249.i = load i32, ptr %dict_length_ptr248.i, align 4
  %dict_find_keep_going2562899.not.i = icmp eq i32 %dict_len249.i, 0
  br i1 %dict_find_keep_going2562899.not.i, label %dict_find_after254.i, label %dict_find_body253.lr.ph.i

dict_find_body253.lr.ph.i:                        ; preds = %dict_grow_after178.i
  %dict_key_values_base262.i = load ptr, ptr %dict_key_values_slot200.i, align 8
  %dict_key_tags_base267.i = load ptr, ptr %dict_key_tags_slot204.i, align 8
  %xtraiter13 = and i32 %dict_len249.i, 1
  %14 = icmp eq i32 %dict_len249.i, 1
  br i1 %14, label %dict_find_after254.i.loopexit.unr-lcssa, label %dict_find_body253.lr.ph.i.new

dict_find_body253.lr.ph.i.new:                    ; preds = %dict_find_body253.lr.ph.i
  %unroll_iter16 = and i32 %dict_len249.i, -2
  br label %dict_find_body253.i

dict_find_body253.i:                              ; preds = %dict_find_body253.i, %dict_find_body253.lr.ph.i.new
  %dict_find_next27628972901.i = phi i32 [ 0, %dict_find_body253.lr.ph.i.new ], [ %dict_find_next276.i.1, %dict_find_body253.i ]
  %dict_find_next_result27428982900.i = phi i32 [ -1, %dict_find_body253.lr.ph.i.new ], [ %dict_find_next_result274.i.1, %dict_find_body253.i ]
  %niter17 = phi i32 [ 0, %dict_find_body253.lr.ph.i.new ], [ %niter17.next.1, %dict_find_body253.i ]
  %dict_find_not_found_yet259.i = icmp eq i32 %dict_find_next_result27428982900.i, -1
  %15 = sext i32 %dict_find_next27628972901.i to i64
  %dict_key_value_ptr263.i = getelementptr inbounds double, ptr %dict_key_values_base262.i, i64 %15
  %dict_key_value264.i = load double, ptr %dict_key_value_ptr263.i, align 8
  %dict_key_tag_ptr268.i = getelementptr inbounds i32, ptr %dict_key_tags_base267.i, i64 %15
  %dict_key_tag269.i = load i32, ptr %dict_key_tag_ptr268.i, align 4
  %value_tag_eq270.i = icmp eq i32 %dict_key_tag269.i, 0
  %value_eq271.i = fcmp oeq double %dict_key_value264.i, 1.000000e+00
  %runtime_eq272.i = and i1 %value_eq271.i, %value_tag_eq270.i
  %dict_find_should_store273.i = and i1 %dict_find_not_found_yet259.i, %runtime_eq272.i
  %dict_find_next_result274.i = select i1 %dict_find_should_store273.i, i32 %dict_find_next27628972901.i, i32 %dict_find_next_result27428982900.i
  %dict_find_next276.i = or disjoint i32 %dict_find_next27628972901.i, 1
  %dict_find_not_found_yet259.i.1 = icmp eq i32 %dict_find_next_result274.i, -1
  %16 = sext i32 %dict_find_next276.i to i64
  %dict_key_value_ptr263.i.1 = getelementptr inbounds double, ptr %dict_key_values_base262.i, i64 %16
  %dict_key_value264.i.1 = load double, ptr %dict_key_value_ptr263.i.1, align 8
  %dict_key_tag_ptr268.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base267.i, i64 %16
  %dict_key_tag269.i.1 = load i32, ptr %dict_key_tag_ptr268.i.1, align 4
  %value_tag_eq270.i.1 = icmp eq i32 %dict_key_tag269.i.1, 0
  %value_eq271.i.1 = fcmp oeq double %dict_key_value264.i.1, 1.000000e+00
  %runtime_eq272.i.1 = and i1 %value_eq271.i.1, %value_tag_eq270.i.1
  %dict_find_should_store273.i.1 = and i1 %dict_find_not_found_yet259.i.1, %runtime_eq272.i.1
  %dict_find_next_result274.i.1 = select i1 %dict_find_should_store273.i.1, i32 %dict_find_next276.i, i32 %dict_find_next_result274.i
  %dict_find_next276.i.1 = add nuw i32 %dict_find_next27628972901.i, 2
  %niter17.next.1 = add i32 %niter17, 2
  %niter17.ncmp.1.not = icmp eq i32 %niter17.next.1, %unroll_iter16
  br i1 %niter17.ncmp.1.not, label %dict_find_after254.i.loopexit.unr-lcssa, label %dict_find_body253.i

dict_find_after254.i.loopexit.unr-lcssa:          ; preds = %dict_find_body253.i, %dict_find_body253.lr.ph.i
  %dict_find_next_result274.i.lcssa.ph = phi i32 [ undef, %dict_find_body253.lr.ph.i ], [ %dict_find_next_result274.i.1, %dict_find_body253.i ]
  %dict_find_next27628972901.i.unr = phi i32 [ 0, %dict_find_body253.lr.ph.i ], [ %dict_find_next276.i.1, %dict_find_body253.i ]
  %dict_find_next_result27428982900.i.unr = phi i32 [ -1, %dict_find_body253.lr.ph.i ], [ %dict_find_next_result274.i.1, %dict_find_body253.i ]
  %lcmp.mod14.not = icmp eq i32 %xtraiter13, 0
  br i1 %lcmp.mod14.not, label %dict_find_after254.i, label %dict_find_body253.i.epil

dict_find_body253.i.epil:                         ; preds = %dict_find_after254.i.loopexit.unr-lcssa
  %dict_find_not_found_yet259.i.epil = icmp eq i32 %dict_find_next_result27428982900.i.unr, -1
  %17 = sext i32 %dict_find_next27628972901.i.unr to i64
  %dict_key_value_ptr263.i.epil = getelementptr inbounds double, ptr %dict_key_values_base262.i, i64 %17
  %dict_key_value264.i.epil = load double, ptr %dict_key_value_ptr263.i.epil, align 8
  %dict_key_tag_ptr268.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base267.i, i64 %17
  %dict_key_tag269.i.epil = load i32, ptr %dict_key_tag_ptr268.i.epil, align 4
  %value_tag_eq270.i.epil = icmp eq i32 %dict_key_tag269.i.epil, 0
  %value_eq271.i.epil = fcmp oeq double %dict_key_value264.i.epil, 1.000000e+00
  %runtime_eq272.i.epil = and i1 %value_eq271.i.epil, %value_tag_eq270.i.epil
  %dict_find_should_store273.i.epil = and i1 %dict_find_not_found_yet259.i.epil, %runtime_eq272.i.epil
  %dict_find_next_result274.i.epil = select i1 %dict_find_should_store273.i.epil, i32 %dict_find_next27628972901.i.unr, i32 %dict_find_next_result27428982900.i.unr
  br label %dict_find_after254.i

dict_find_after254.i:                             ; preds = %dict_find_body253.i.epil, %dict_find_after254.i.loopexit.unr-lcssa, %dict_grow_after178.i
  %dict_find_next_result2742898.lcssa.i = phi i32 [ -1, %dict_grow_after178.i ], [ %dict_find_next_result274.i.lcssa.ph, %dict_find_after254.i.loopexit.unr-lcssa ], [ %dict_find_next_result274.i.epil, %dict_find_body253.i.epil ]
  %dict_values_base280.i = load ptr, ptr %dict_values_slot208.i, align 8
  %18 = sext i32 %dict_find_next_result2742898.lcssa.i to i64
  %dict_value_ptr281.i = getelementptr inbounds double, ptr %dict_values_base280.i, i64 %18
  %dict_value_tags_base284.i = load ptr, ptr %dict_value_tags_slot212.i, align 8
  %dict_value_tag_ptr285.i = getelementptr inbounds i32, ptr %dict_value_tags_base284.i, i64 %18
  %dict_value.i = load double, ptr %dict_value_ptr281.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr285.i, align 4
  switch i32 %dict_value_tag.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 7, label %print_tuple.i
    i32 6, label %print_dict.i
    i32 4, label %print_string.i
    i32 10, label %print_none.i
  ]

print_bool.i:                                     ; preds = %dict_find_after254.i
  %bool_true.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_string.i:                                   ; preds = %dict_find_after254.i
  %string_id.i = fptoui double %dict_value.i to i32
  %string_ptrs_base.i = load ptr, ptr @pyib_string_ptrs, align 8
  %19 = sext i32 %string_id.i to i64
  %string_ptr_slot.i = getelementptr inbounds ptr, ptr %string_ptrs_base.i, i64 %19
  %string_ptr.i = load ptr, ptr %string_ptr_slot.i, align 8
  %puts2798.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr.i)
  br label %print_after.i

print_list.i:                                     ; preds = %dict_find_after254.i
  %putchar2804.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %dict_value.i to i32
  %list_length_ptr_base296.i = load ptr, ptr @pyib_list_lengths, align 8
  %20 = sext i32 %list_len_id.i to i64
  %list_length_ptr297.i = getelementptr inbounds i32, ptr %list_length_ptr_base296.i, i64 %20
  %list_len298.i = load i32, ptr %list_length_ptr297.i, align 4
  %print_list_keep_going2908.not.i = icmp eq i32 %list_len298.i, 0
  br i1 %print_list_keep_going2908.not.i, label %print_list_after.i, label %print_list_value.peel.i

print_list_value.peel.i:                          ; preds = %print_list.i
  %list_value_base_slot_base301.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot302.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base301.peel.i, i64 %20
  %list_value_base303.peel.i = load ptr, ptr %list_value_base_slot302.peel.i, align 8
  %list_value309.peel.i = load double, ptr %list_value_base303.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value309.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len298.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %dict_find_after254.i
  %putchar2800.i = tail call i32 @putchar(i32 40)
  %list_len_id312.i = fptoui double %dict_value.i to i32
  %list_length_ptr_base313.i = load ptr, ptr @pyib_list_lengths, align 8
  %21 = sext i32 %list_len_id312.i to i64
  %list_length_ptr314.i = getelementptr inbounds i32, ptr %list_length_ptr_base313.i, i64 %21
  %list_len315.i = load i32, ptr %list_length_ptr314.i, align 4
  %cond.i = icmp eq i32 %list_len315.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_value325.peel.i

print_list_value325.peel.i:                       ; preds = %print_tuple.i
  %list_value_base_slot_base328.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot329.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base328.peel.i, i64 %21
  %list_value_base330.peel.i = load ptr, ptr %list_value_base_slot329.peel.i, align 8
  %list_value336.peel.i = load double, ptr %list_value_base330.peel.i, align 8
  %print_inline_number_call338.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value336.peel.i)
  %cond3045.i = icmp eq i32 %list_len315.i, 1
  br i1 %cond3045.i, label %print_tuple_single_comma.i, label %print_list_body318.i

print_dict.i:                                     ; preds = %dict_find_after254.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id342.i = fptoui double %dict_value.i to i32
  %dict_length_ptr_base343.i = load ptr, ptr @pyib_dict_lengths, align 8
  %22 = sext i32 %dict_len_id342.i to i64
  %dict_length_ptr344.i = getelementptr inbounds i32, ptr %dict_length_ptr_base343.i, i64 %22
  %dict_len345.i = load i32, ptr %dict_length_ptr344.i, align 4
  %print_dict_keep_going2904.not.i = icmp eq i32 %dict_len345.i, 0
  br i1 %print_dict_keep_going2904.not.i, label %print_dict_after.i, label %print_dict_value.peel.i

print_dict_value.peel.i:                          ; preds = %print_dict.i
  %dict_key_values_slot_base347.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot348.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base347.peel.i, i64 %22
  %dict_key_values_base349.peel.i = load ptr, ptr %dict_key_values_slot348.peel.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base349.peel.i, align 8
  %dict_values_slot_base355.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot356.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base355.peel.i, i64 %22
  %dict_values_base357.peel.i = load ptr, ptr %dict_values_slot356.peel.i, align 8
  %print_dict_value359.peel.i = load double, ptr %dict_values_base357.peel.i, align 8
  %print_inline_number_call364.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call365.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value359.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len345.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_none.i:                                     ; preds = %dict_find_after254.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.177)
  br label %print_after.i

print_number.i:                                   ; preds = %dict_find_after254.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_dict_after.i, %print_tuple_close.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %print_none.i, %print_string.i
  %dict_length_ptr_base400.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr401.i = getelementptr inbounds i32, ptr %dict_length_ptr_base400.i, i64 %3
  %dict_len402.i = load i32, ptr %dict_length_ptr401.i, align 4
  %dict_find_keep_going4092912.not.i = icmp eq i32 %dict_len402.i, 0
  br i1 %dict_find_keep_going4092912.not.i, label %dict_find_after407.i, label %dict_find_body406.lr.ph.i

dict_find_body406.lr.ph.i:                        ; preds = %print_after.i
  %dict_key_values_slot_base413.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot414.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base413.i, i64 %3
  %dict_key_values_base415.i = load ptr, ptr %dict_key_values_slot414.i, align 8
  %dict_key_tags_slot_base418.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot419.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base418.i, i64 %3
  %dict_key_tags_base420.i = load ptr, ptr %dict_key_tags_slot419.i, align 8
  %xtraiter18 = and i32 %dict_len402.i, 1
  %23 = icmp eq i32 %dict_len402.i, 1
  br i1 %23, label %dict_find_after407.i.loopexit.unr-lcssa, label %dict_find_body406.lr.ph.i.new

dict_find_body406.lr.ph.i.new:                    ; preds = %dict_find_body406.lr.ph.i
  %unroll_iter21 = and i32 %dict_len402.i, -2
  br label %dict_find_body406.i

print_true.i:                                     ; preds = %print_bool.i
  %puts2808.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts2807.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.181)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_value.peel.i, %print_list_body.i
  %storemerge28052909.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_value.peel.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base301.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot302.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base301.i, i64 %20
  %list_value_base303.i = load ptr, ptr %list_value_base_slot302.i, align 8
  %24 = sext i32 %storemerge28052909.i to i64
  %list_value_ptr304.i = getelementptr inbounds double, ptr %list_value_base303.i, i64 %24
  %list_value309.i = load double, ptr %list_value_ptr304.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value309.i)
  %print_list_next.i = add nuw i32 %storemerge28052909.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len298.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_value.peel.i, %print_list.i
  %puts2806.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.180)
  br label %print_after.i

print_list_body318.i:                             ; preds = %print_list_value325.peel.i, %print_list_body318.i
  %storemerge28012907.i = phi i32 [ %print_list_next340.i, %print_list_body318.i ], [ 1, %print_list_value325.peel.i ]
  %print_list_comma_call326.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base328.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot329.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base328.i, i64 %21
  %list_value_base330.i = load ptr, ptr %list_value_base_slot329.i, align 8
  %25 = sext i32 %storemerge28012907.i to i64
  %list_value_ptr331.i = getelementptr inbounds double, ptr %list_value_base330.i, i64 %25
  %list_value336.i = load double, ptr %list_value_ptr331.i, align 8
  %print_inline_number_call338.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value336.i)
  %print_list_next340.i = add nuw i32 %storemerge28012907.i, 1
  %print_list_keep_going321.i = icmp ult i32 %print_list_next340.i, %list_len315.i
  br i1 %print_list_keep_going321.i, label %print_list_body318.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_value325.peel.i
  %putchar2802.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body318.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts2803.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.179)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_value.peel.i, %print_dict_body.i
  %storemerge2905.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_value.peel.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %dict_key_values_slot_base347.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot348.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base347.i, i64 %22
  %dict_key_values_base349.i = load ptr, ptr %dict_key_values_slot348.i, align 8
  %26 = sext i32 %storemerge2905.i to i64
  %dict_key_value_ptr350.i = getelementptr inbounds double, ptr %dict_key_values_base349.i, i64 %26
  %print_dict_key.i = load double, ptr %dict_key_value_ptr350.i, align 8
  %dict_values_slot_base355.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot356.i = getelementptr inbounds ptr, ptr %dict_values_slot_base355.i, i64 %22
  %dict_values_base357.i = load ptr, ptr %dict_values_slot356.i, align 8
  %dict_value_ptr358.i = getelementptr inbounds double, ptr %dict_values_base357.i, i64 %26
  %print_dict_value359.i = load double, ptr %dict_value_ptr358.i, align 8
  %print_inline_number_call364.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call365.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value359.i)
  %print_dict_next.i = add nuw i32 %storemerge2905.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len345.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !3

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_value.peel.i, %print_dict.i
  %puts2799.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.178)
  br label %print_after.i

dict_find_body406.i:                              ; preds = %dict_find_body406.i, %dict_find_body406.lr.ph.i.new
  %dict_find_next42929102914.i = phi i32 [ 0, %dict_find_body406.lr.ph.i.new ], [ %dict_find_next429.i.1, %dict_find_body406.i ]
  %dict_find_next_result42729112913.i = phi i32 [ -1, %dict_find_body406.lr.ph.i.new ], [ %dict_find_next_result427.i.1, %dict_find_body406.i ]
  %niter22 = phi i32 [ 0, %dict_find_body406.lr.ph.i.new ], [ %niter22.next.1, %dict_find_body406.i ]
  %dict_find_not_found_yet412.i = icmp eq i32 %dict_find_next_result42729112913.i, -1
  %27 = sext i32 %dict_find_next42929102914.i to i64
  %dict_key_value_ptr416.i = getelementptr inbounds double, ptr %dict_key_values_base415.i, i64 %27
  %dict_key_value417.i = load double, ptr %dict_key_value_ptr416.i, align 8
  %dict_key_tag_ptr421.i = getelementptr inbounds i32, ptr %dict_key_tags_base420.i, i64 %27
  %dict_key_tag422.i = load i32, ptr %dict_key_tag_ptr421.i, align 4
  %value_tag_eq423.i = icmp eq i32 %dict_key_tag422.i, 0
  %value_eq424.i = fcmp oeq double %dict_key_value417.i, 2.000000e+00
  %runtime_eq425.i = and i1 %value_eq424.i, %value_tag_eq423.i
  %dict_find_should_store426.i = and i1 %dict_find_not_found_yet412.i, %runtime_eq425.i
  %dict_find_next_result427.i = select i1 %dict_find_should_store426.i, i32 %dict_find_next42929102914.i, i32 %dict_find_next_result42729112913.i
  %dict_find_next429.i = or disjoint i32 %dict_find_next42929102914.i, 1
  %dict_find_not_found_yet412.i.1 = icmp eq i32 %dict_find_next_result427.i, -1
  %28 = sext i32 %dict_find_next429.i to i64
  %dict_key_value_ptr416.i.1 = getelementptr inbounds double, ptr %dict_key_values_base415.i, i64 %28
  %dict_key_value417.i.1 = load double, ptr %dict_key_value_ptr416.i.1, align 8
  %dict_key_tag_ptr421.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base420.i, i64 %28
  %dict_key_tag422.i.1 = load i32, ptr %dict_key_tag_ptr421.i.1, align 4
  %value_tag_eq423.i.1 = icmp eq i32 %dict_key_tag422.i.1, 0
  %value_eq424.i.1 = fcmp oeq double %dict_key_value417.i.1, 2.000000e+00
  %runtime_eq425.i.1 = and i1 %value_eq424.i.1, %value_tag_eq423.i.1
  %dict_find_should_store426.i.1 = and i1 %dict_find_not_found_yet412.i.1, %runtime_eq425.i.1
  %dict_find_next_result427.i.1 = select i1 %dict_find_should_store426.i.1, i32 %dict_find_next429.i, i32 %dict_find_next_result427.i
  %dict_find_next429.i.1 = add nuw i32 %dict_find_next42929102914.i, 2
  %niter22.next.1 = add i32 %niter22, 2
  %niter22.ncmp.1.not = icmp eq i32 %niter22.next.1, %unroll_iter21
  br i1 %niter22.ncmp.1.not, label %dict_find_after407.i.loopexit.unr-lcssa, label %dict_find_body406.i

dict_find_after407.i.loopexit.unr-lcssa:          ; preds = %dict_find_body406.i, %dict_find_body406.lr.ph.i
  %dict_find_next_result427.i.lcssa.ph = phi i32 [ undef, %dict_find_body406.lr.ph.i ], [ %dict_find_next_result427.i.1, %dict_find_body406.i ]
  %dict_find_next42929102914.i.unr = phi i32 [ 0, %dict_find_body406.lr.ph.i ], [ %dict_find_next429.i.1, %dict_find_body406.i ]
  %dict_find_next_result42729112913.i.unr = phi i32 [ -1, %dict_find_body406.lr.ph.i ], [ %dict_find_next_result427.i.1, %dict_find_body406.i ]
  %lcmp.mod19.not = icmp eq i32 %xtraiter18, 0
  br i1 %lcmp.mod19.not, label %dict_find_after407.i, label %dict_find_body406.i.epil

dict_find_body406.i.epil:                         ; preds = %dict_find_after407.i.loopexit.unr-lcssa
  %dict_find_not_found_yet412.i.epil = icmp eq i32 %dict_find_next_result42729112913.i.unr, -1
  %29 = sext i32 %dict_find_next42929102914.i.unr to i64
  %dict_key_value_ptr416.i.epil = getelementptr inbounds double, ptr %dict_key_values_base415.i, i64 %29
  %dict_key_value417.i.epil = load double, ptr %dict_key_value_ptr416.i.epil, align 8
  %dict_key_tag_ptr421.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base420.i, i64 %29
  %dict_key_tag422.i.epil = load i32, ptr %dict_key_tag_ptr421.i.epil, align 4
  %value_tag_eq423.i.epil = icmp eq i32 %dict_key_tag422.i.epil, 0
  %value_eq424.i.epil = fcmp oeq double %dict_key_value417.i.epil, 2.000000e+00
  %runtime_eq425.i.epil = and i1 %value_eq424.i.epil, %value_tag_eq423.i.epil
  %dict_find_should_store426.i.epil = and i1 %dict_find_not_found_yet412.i.epil, %runtime_eq425.i.epil
  %dict_find_next_result427.i.epil = select i1 %dict_find_should_store426.i.epil, i32 %dict_find_next42929102914.i.unr, i32 %dict_find_next_result42729112913.i.unr
  br label %dict_find_after407.i

dict_find_after407.i:                             ; preds = %dict_find_body406.i.epil, %dict_find_after407.i.loopexit.unr-lcssa, %print_after.i
  %dict_find_next_result4272911.lcssa.i = phi i32 [ -1, %print_after.i ], [ %dict_find_next_result427.i.lcssa.ph, %dict_find_after407.i.loopexit.unr-lcssa ], [ %dict_find_next_result427.i.epil, %dict_find_body406.i.epil ]
  %dict_values_slot_base431.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot432.i = getelementptr inbounds ptr, ptr %dict_values_slot_base431.i, i64 %3
  %dict_values_base433.i = load ptr, ptr %dict_values_slot432.i, align 8
  %30 = sext i32 %dict_find_next_result4272911.lcssa.i to i64
  %dict_value_ptr434.i = getelementptr inbounds double, ptr %dict_values_base433.i, i64 %30
  %dict_value_tags_slot_base435.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot436.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base435.i, i64 %3
  %dict_value_tags_base437.i = load ptr, ptr %dict_value_tags_slot436.i, align 8
  %dict_value_tag_ptr438.i = getelementptr inbounds i32, ptr %dict_value_tags_base437.i, i64 %30
  %dict_value439.i = load double, ptr %dict_value_ptr434.i, align 8
  %dict_value_tag440.i = load i32, ptr %dict_value_tag_ptr438.i, align 4
  switch i32 %dict_value_tag440.i, label %print_number457.i [
    i32 1, label %print_bool451.i
    i32 5, label %print_list453.i
    i32 7, label %print_tuple454.i
    i32 6, label %print_dict455.i
    i32 4, label %print_string452.i
    i32 10, label %print_none456.i
  ]

print_bool451.i:                                  ; preds = %dict_find_after407.i
  %bool_true470.i = fcmp ueq double %dict_value439.i, 0.000000e+00
  br i1 %bool_true470.i, label %print_false472.i, label %print_true471.i

print_string452.i:                                ; preds = %dict_find_after407.i
  %string_id475.i = fptoui double %dict_value439.i to i32
  %string_ptrs_base476.i = load ptr, ptr @pyib_string_ptrs, align 8
  %31 = sext i32 %string_id475.i to i64
  %string_ptr_slot477.i = getelementptr inbounds ptr, ptr %string_ptrs_base476.i, i64 %31
  %string_ptr478.i = load ptr, ptr %string_ptr_slot477.i, align 8
  %puts2810.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr478.i)
  br label %print_after458.i

print_list453.i:                                  ; preds = %dict_find_after407.i
  %putchar2818.i = tail call i32 @putchar(i32 91)
  %list_len_id481.i = fptoui double %dict_value439.i to i32
  %list_length_ptr_base482.i = load ptr, ptr @pyib_list_lengths, align 8
  %32 = sext i32 %list_len_id481.i to i64
  %list_length_ptr483.i = getelementptr inbounds i32, ptr %list_length_ptr_base482.i, i64 %32
  %list_len484.i = load i32, ptr %list_length_ptr483.i, align 4
  %print_list_keep_going4902921.not.i = icmp eq i32 %list_len484.i, 0
  br i1 %print_list_keep_going4902921.not.i, label %print_list_after488.i, label %print_list_value494.peel.i

print_list_value494.peel.i:                       ; preds = %print_list453.i
  %list_value_base_slot_base497.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot498.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base497.peel.i, i64 %32
  %list_value_base499.peel.i = load ptr, ptr %list_value_base_slot498.peel.i, align 8
  %list_value505.peel.i = load double, ptr %list_value_base499.peel.i, align 8
  %print_inline_number_call507.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value505.peel.i)
  %print_list_keep_going490.peel.not.i = icmp eq i32 %list_len484.i, 1
  br i1 %print_list_keep_going490.peel.not.i, label %print_list_after488.i, label %print_list_body487.i

print_tuple454.i:                                 ; preds = %dict_find_after407.i
  %putchar2814.i = tail call i32 @putchar(i32 40)
  %list_len_id512.i = fptoui double %dict_value439.i to i32
  %list_length_ptr_base513.i = load ptr, ptr @pyib_list_lengths, align 8
  %33 = sext i32 %list_len_id512.i to i64
  %list_length_ptr514.i = getelementptr inbounds i32, ptr %list_length_ptr_base513.i, i64 %33
  %list_len515.i = load i32, ptr %list_length_ptr514.i, align 4
  %cond3046.i = icmp eq i32 %list_len515.i, 0
  br i1 %cond3046.i, label %print_tuple_close542.i, label %print_list_value525.peel.i

print_list_value525.peel.i:                       ; preds = %print_tuple454.i
  %list_value_base_slot_base528.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot529.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base528.peel.i, i64 %33
  %list_value_base530.peel.i = load ptr, ptr %list_value_base_slot529.peel.i, align 8
  %list_value536.peel.i = load double, ptr %list_value_base530.peel.i, align 8
  %print_inline_number_call538.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value536.peel.i)
  %cond3047.i = icmp eq i32 %list_len515.i, 1
  br i1 %cond3047.i, label %print_tuple_single_comma541.i, label %print_list_body518.i

print_dict455.i:                                  ; preds = %dict_find_after407.i
  %putchar2811.i = tail call i32 @putchar(i32 123)
  %dict_len_id547.i = fptoui double %dict_value439.i to i32
  %dict_length_ptr_base548.i = load ptr, ptr @pyib_dict_lengths, align 8
  %34 = sext i32 %dict_len_id547.i to i64
  %dict_length_ptr549.i = getelementptr inbounds i32, ptr %dict_length_ptr_base548.i, i64 %34
  %dict_len550.i = load i32, ptr %dict_length_ptr549.i, align 4
  %print_dict_keep_going5572917.not.i = icmp eq i32 %dict_len550.i, 0
  br i1 %print_dict_keep_going5572917.not.i, label %print_dict_after555.i, label %print_dict_value561.peel.i

print_dict_value561.peel.i:                       ; preds = %print_dict455.i
  %dict_key_values_slot_base563.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot564.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base563.peel.i, i64 %34
  %dict_key_values_base565.peel.i = load ptr, ptr %dict_key_values_slot564.peel.i, align 8
  %print_dict_key567.peel.i = load double, ptr %dict_key_values_base565.peel.i, align 8
  %dict_values_slot_base573.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot574.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base573.peel.i, i64 %34
  %dict_values_base575.peel.i = load ptr, ptr %dict_values_slot574.peel.i, align 8
  %print_dict_value577.peel.i = load double, ptr %dict_values_base575.peel.i, align 8
  %print_inline_number_call583.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key567.peel.i)
  %print_dict_colon584.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call585.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value577.peel.i)
  %print_dict_keep_going557.peel.not.i = icmp eq i32 %dict_len550.i, 1
  br i1 %print_dict_keep_going557.peel.not.i, label %print_dict_after555.i, label %print_dict_body554.i

print_none456.i:                                  ; preds = %dict_find_after407.i
  %puts2809.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.177)
  br label %print_after458.i

print_number457.i:                                ; preds = %dict_find_after407.i
  %print_number_call590.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value439.i)
  br label %print_after458.i

print_after458.i:                                 ; preds = %print_dict_after555.i, %print_tuple_close542.i, %print_list_after488.i, %print_false472.i, %print_true471.i, %print_number457.i, %print_none456.i, %print_string452.i
  %dict_length_ptr_base634.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr635.i = getelementptr inbounds i32, ptr %dict_length_ptr_base634.i, i64 %3
  %dict_len636.i = load i32, ptr %dict_length_ptr635.i, align 4
  %dict_find_keep_going6432925.not.i = icmp eq i32 %dict_len636.i, 0
  br i1 %dict_find_keep_going6432925.not.i, label %dict_find_after641.i, label %dict_find_body640.lr.ph.i

dict_find_body640.lr.ph.i:                        ; preds = %print_after458.i
  %dict_key_values_slot_base647.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot648.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base647.i, i64 %3
  %dict_key_values_base649.i = load ptr, ptr %dict_key_values_slot648.i, align 8
  %dict_key_tags_slot_base652.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot653.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base652.i, i64 %3
  %dict_key_tags_base654.i = load ptr, ptr %dict_key_tags_slot653.i, align 8
  %xtraiter23 = and i32 %dict_len636.i, 1
  %35 = icmp eq i32 %dict_len636.i, 1
  br i1 %35, label %dict_find_after641.i.loopexit.unr-lcssa, label %dict_find_body640.lr.ph.i.new

dict_find_body640.lr.ph.i.new:                    ; preds = %dict_find_body640.lr.ph.i
  %unroll_iter26 = and i32 %dict_len636.i, -2
  br label %dict_find_body640.i

print_true471.i:                                  ; preds = %print_bool451.i
  %puts2822.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after458.i

print_false472.i:                                 ; preds = %print_bool451.i
  %puts2821.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.181)
  br label %print_after458.i

print_list_body487.i:                             ; preds = %print_list_value494.peel.i, %print_list_body487.i
  %storemerge28192922.i = phi i32 [ %print_list_next509.i, %print_list_body487.i ], [ 1, %print_list_value494.peel.i ]
  %print_list_comma_call495.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base497.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot498.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base497.i, i64 %32
  %list_value_base499.i = load ptr, ptr %list_value_base_slot498.i, align 8
  %36 = sext i32 %storemerge28192922.i to i64
  %list_value_ptr500.i = getelementptr inbounds double, ptr %list_value_base499.i, i64 %36
  %list_value505.i = load double, ptr %list_value_ptr500.i, align 8
  %print_inline_number_call507.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value505.i)
  %print_list_next509.i = add nuw i32 %storemerge28192922.i, 1
  %print_list_keep_going490.i = icmp ult i32 %print_list_next509.i, %list_len484.i
  br i1 %print_list_keep_going490.i, label %print_list_body487.i, label %print_list_after488.i, !llvm.loop !4

print_list_after488.i:                            ; preds = %print_list_body487.i, %print_list_value494.peel.i, %print_list453.i
  %puts2820.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.180)
  br label %print_after458.i

print_list_body518.i:                             ; preds = %print_list_value525.peel.i, %print_list_body518.i
  %storemerge28152920.i = phi i32 [ %print_list_next540.i, %print_list_body518.i ], [ 1, %print_list_value525.peel.i ]
  %print_list_comma_call526.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base528.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot529.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base528.i, i64 %33
  %list_value_base530.i = load ptr, ptr %list_value_base_slot529.i, align 8
  %37 = sext i32 %storemerge28152920.i to i64
  %list_value_ptr531.i = getelementptr inbounds double, ptr %list_value_base530.i, i64 %37
  %list_value536.i = load double, ptr %list_value_ptr531.i, align 8
  %print_inline_number_call538.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value536.i)
  %print_list_next540.i = add nuw i32 %storemerge28152920.i, 1
  %print_list_keep_going521.i = icmp ult i32 %print_list_next540.i, %list_len515.i
  br i1 %print_list_keep_going521.i, label %print_list_body518.i, label %print_tuple_close542.i, !llvm.loop !5

print_tuple_single_comma541.i:                    ; preds = %print_list_value525.peel.i
  %putchar2816.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close542.i

print_tuple_close542.i:                           ; preds = %print_list_body518.i, %print_tuple_single_comma541.i, %print_tuple454.i
  %puts2817.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.179)
  br label %print_after458.i

print_dict_body554.i:                             ; preds = %print_dict_value561.peel.i, %print_dict_body554.i
  %storemerge28122918.i = phi i32 [ %print_dict_next587.i, %print_dict_body554.i ], [ 1, %print_dict_value561.peel.i ]
  %print_dict_comma_call562.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %dict_key_values_slot_base563.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot564.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base563.i, i64 %34
  %dict_key_values_base565.i = load ptr, ptr %dict_key_values_slot564.i, align 8
  %38 = sext i32 %storemerge28122918.i to i64
  %dict_key_value_ptr566.i = getelementptr inbounds double, ptr %dict_key_values_base565.i, i64 %38
  %print_dict_key567.i = load double, ptr %dict_key_value_ptr566.i, align 8
  %dict_values_slot_base573.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot574.i = getelementptr inbounds ptr, ptr %dict_values_slot_base573.i, i64 %34
  %dict_values_base575.i = load ptr, ptr %dict_values_slot574.i, align 8
  %dict_value_ptr576.i = getelementptr inbounds double, ptr %dict_values_base575.i, i64 %38
  %print_dict_value577.i = load double, ptr %dict_value_ptr576.i, align 8
  %print_inline_number_call583.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key567.i)
  %print_dict_colon584.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call585.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value577.i)
  %print_dict_next587.i = add nuw i32 %storemerge28122918.i, 1
  %print_dict_keep_going557.i = icmp ult i32 %print_dict_next587.i, %dict_len550.i
  br i1 %print_dict_keep_going557.i, label %print_dict_body554.i, label %print_dict_after555.i, !llvm.loop !6

print_dict_after555.i:                            ; preds = %print_dict_body554.i, %print_dict_value561.peel.i, %print_dict455.i
  %puts2813.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.178)
  br label %print_after458.i

dict_find_body640.i:                              ; preds = %dict_find_body640.i, %dict_find_body640.lr.ph.i.new
  %dict_find_next66329232927.i = phi i32 [ 0, %dict_find_body640.lr.ph.i.new ], [ %dict_find_next663.i.1, %dict_find_body640.i ]
  %dict_find_next_result66129242926.i = phi i32 [ -1, %dict_find_body640.lr.ph.i.new ], [ %dict_find_next_result661.i.1, %dict_find_body640.i ]
  %niter27 = phi i32 [ 0, %dict_find_body640.lr.ph.i.new ], [ %niter27.next.1, %dict_find_body640.i ]
  %dict_find_not_found_yet646.i = icmp eq i32 %dict_find_next_result66129242926.i, -1
  %39 = sext i32 %dict_find_next66329232927.i to i64
  %dict_key_value_ptr650.i = getelementptr inbounds double, ptr %dict_key_values_base649.i, i64 %39
  %dict_key_value651.i = load double, ptr %dict_key_value_ptr650.i, align 8
  %dict_key_tag_ptr655.i = getelementptr inbounds i32, ptr %dict_key_tags_base654.i, i64 %39
  %dict_key_tag656.i = load i32, ptr %dict_key_tag_ptr655.i, align 4
  %value_tag_eq657.i = icmp eq i32 %dict_key_tag656.i, 0
  %value_eq658.i = fcmp oeq double %dict_key_value651.i, 2.000000e+00
  %runtime_eq659.i = and i1 %value_eq658.i, %value_tag_eq657.i
  %dict_find_should_store660.i = and i1 %dict_find_not_found_yet646.i, %runtime_eq659.i
  %dict_find_next_result661.i = select i1 %dict_find_should_store660.i, i32 %dict_find_next66329232927.i, i32 %dict_find_next_result66129242926.i
  %dict_find_next663.i = or disjoint i32 %dict_find_next66329232927.i, 1
  %dict_find_not_found_yet646.i.1 = icmp eq i32 %dict_find_next_result661.i, -1
  %40 = sext i32 %dict_find_next663.i to i64
  %dict_key_value_ptr650.i.1 = getelementptr inbounds double, ptr %dict_key_values_base649.i, i64 %40
  %dict_key_value651.i.1 = load double, ptr %dict_key_value_ptr650.i.1, align 8
  %dict_key_tag_ptr655.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base654.i, i64 %40
  %dict_key_tag656.i.1 = load i32, ptr %dict_key_tag_ptr655.i.1, align 4
  %value_tag_eq657.i.1 = icmp eq i32 %dict_key_tag656.i.1, 0
  %value_eq658.i.1 = fcmp oeq double %dict_key_value651.i.1, 2.000000e+00
  %runtime_eq659.i.1 = and i1 %value_eq658.i.1, %value_tag_eq657.i.1
  %dict_find_should_store660.i.1 = and i1 %dict_find_not_found_yet646.i.1, %runtime_eq659.i.1
  %dict_find_next_result661.i.1 = select i1 %dict_find_should_store660.i.1, i32 %dict_find_next663.i, i32 %dict_find_next_result661.i
  %dict_find_next663.i.1 = add nuw i32 %dict_find_next66329232927.i, 2
  %niter27.next.1 = add i32 %niter27, 2
  %niter27.ncmp.1.not = icmp eq i32 %niter27.next.1, %unroll_iter26
  br i1 %niter27.ncmp.1.not, label %dict_find_after641.i.loopexit.unr-lcssa, label %dict_find_body640.i

dict_find_after641.i.loopexit.unr-lcssa:          ; preds = %dict_find_body640.i, %dict_find_body640.lr.ph.i
  %dict_find_next_result661.i.lcssa.ph = phi i32 [ undef, %dict_find_body640.lr.ph.i ], [ %dict_find_next_result661.i.1, %dict_find_body640.i ]
  %dict_find_next66329232927.i.unr = phi i32 [ 0, %dict_find_body640.lr.ph.i ], [ %dict_find_next663.i.1, %dict_find_body640.i ]
  %dict_find_next_result66129242926.i.unr = phi i32 [ -1, %dict_find_body640.lr.ph.i ], [ %dict_find_next_result661.i.1, %dict_find_body640.i ]
  %lcmp.mod24.not = icmp eq i32 %xtraiter23, 0
  br i1 %lcmp.mod24.not, label %dict_find_after641.i, label %dict_find_body640.i.epil

dict_find_body640.i.epil:                         ; preds = %dict_find_after641.i.loopexit.unr-lcssa
  %dict_find_not_found_yet646.i.epil = icmp eq i32 %dict_find_next_result66129242926.i.unr, -1
  %41 = sext i32 %dict_find_next66329232927.i.unr to i64
  %dict_key_value_ptr650.i.epil = getelementptr inbounds double, ptr %dict_key_values_base649.i, i64 %41
  %dict_key_value651.i.epil = load double, ptr %dict_key_value_ptr650.i.epil, align 8
  %dict_key_tag_ptr655.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base654.i, i64 %41
  %dict_key_tag656.i.epil = load i32, ptr %dict_key_tag_ptr655.i.epil, align 4
  %value_tag_eq657.i.epil = icmp eq i32 %dict_key_tag656.i.epil, 0
  %value_eq658.i.epil = fcmp oeq double %dict_key_value651.i.epil, 2.000000e+00
  %runtime_eq659.i.epil = and i1 %value_eq658.i.epil, %value_tag_eq657.i.epil
  %dict_find_should_store660.i.epil = and i1 %dict_find_not_found_yet646.i.epil, %runtime_eq659.i.epil
  %dict_find_next_result661.i.epil = select i1 %dict_find_should_store660.i.epil, i32 %dict_find_next66329232927.i.unr, i32 %dict_find_next_result66129242926.i.unr
  br label %dict_find_after641.i

dict_find_after641.i:                             ; preds = %dict_find_body640.i.epil, %dict_find_after641.i.loopexit.unr-lcssa, %print_after458.i
  %dict_find_next_result6612924.lcssa.i = phi i32 [ -1, %print_after458.i ], [ %dict_find_next_result661.i.lcssa.ph, %dict_find_after641.i.loopexit.unr-lcssa ], [ %dict_find_next_result661.i.epil, %dict_find_body640.i.epil ]
  %dict_not_found665.i = icmp eq i32 %dict_find_next_result6612924.lcssa.i, -1
  %dict_capacity_ptr_base666.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr667.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base666.i, i64 %3
  %dict_capacity668.i = load i32, ptr %dict_capacity_ptr667.i, align 4
  %dict_needs_growth669.not.i = icmp ult i32 %dict_len636.i, %dict_capacity668.i
  br i1 %dict_needs_growth669.not.i, label %dict_grow_after671.i, label %dict_grow670.i

dict_grow670.i:                                   ; preds = %dict_find_after641.i
  %dict_capacity_doubled672.i = shl i32 %dict_capacity668.i, 1
  %dict_value_bytes673.i = shl i32 %dict_capacity668.i, 4
  %dict_tag_bytes674.i = shl i32 %dict_capacity668.i, 3
  %dict_key_values_slot_base675.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot676.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base675.i, i64 %3
  %dict_key_tags_slot_base677.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot678.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base677.i, i64 %3
  %dict_values_slot_base679.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot680.i = getelementptr inbounds ptr, ptr %dict_values_slot_base679.i, i64 %3
  %dict_value_tags_slot_base681.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot682.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base681.i, i64 %3
  %dict_key_values683.i = load ptr, ptr %dict_key_values_slot676.i, align 8
  %dict_key_values684.i = tail call ptr @realloc(ptr %dict_key_values683.i, i32 %dict_value_bytes673.i)
  store ptr %dict_key_values684.i, ptr %dict_key_values_slot676.i, align 8
  %dict_key_tags685.i = load ptr, ptr %dict_key_tags_slot678.i, align 8
  %dict_key_tags686.i = tail call ptr @realloc(ptr %dict_key_tags685.i, i32 %dict_tag_bytes674.i)
  store ptr %dict_key_tags686.i, ptr %dict_key_tags_slot678.i, align 8
  %dict_values687.i = load ptr, ptr %dict_values_slot680.i, align 8
  %dict_values688.i = tail call ptr @realloc(ptr %dict_values687.i, i32 %dict_value_bytes673.i)
  store ptr %dict_values688.i, ptr %dict_values_slot680.i, align 8
  %dict_value_tags689.i = load ptr, ptr %dict_value_tags_slot682.i, align 8
  %dict_value_tags690.i = tail call ptr @realloc(ptr %dict_value_tags689.i, i32 %dict_tag_bytes674.i)
  store ptr %dict_value_tags690.i, ptr %dict_value_tags_slot682.i, align 8
  store i32 %dict_capacity_doubled672.i, ptr %dict_capacity_ptr667.i, align 4
  br label %dict_grow_after671.i

dict_grow_after671.i:                             ; preds = %dict_grow670.i, %dict_find_after641.i
  %dict_store_index691.i = select i1 %dict_not_found665.i, i32 %dict_len636.i, i32 %dict_find_next_result6612924.lcssa.i
  %dict_key_values_slot_base692.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot693.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base692.i, i64 %3
  %dict_key_values_base694.i = load ptr, ptr %dict_key_values_slot693.i, align 8
  %42 = sext i32 %dict_store_index691.i to i64
  %dict_key_value_ptr695.i = getelementptr inbounds double, ptr %dict_key_values_base694.i, i64 %42
  store double 2.000000e+00, ptr %dict_key_value_ptr695.i, align 8
  %dict_key_tags_slot_base696.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot697.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base696.i, i64 %3
  %dict_key_tags_base698.i = load ptr, ptr %dict_key_tags_slot697.i, align 8
  %dict_key_tag_ptr699.i = getelementptr inbounds i32, ptr %dict_key_tags_base698.i, i64 %42
  store i32 0, ptr %dict_key_tag_ptr699.i, align 4
  %dict_values_slot_base700.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot701.i = getelementptr inbounds ptr, ptr %dict_values_slot_base700.i, i64 %3
  %dict_values_base702.i = load ptr, ptr %dict_values_slot701.i, align 8
  %dict_value_ptr703.i = getelementptr inbounds double, ptr %dict_values_base702.i, i64 %42
  store double 9.900000e+01, ptr %dict_value_ptr703.i, align 8
  %dict_value_tags_slot_base704.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot705.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base704.i, i64 %3
  %dict_value_tags_base706.i = load ptr, ptr %dict_value_tags_slot705.i, align 8
  %dict_value_tag_ptr707.i = getelementptr inbounds i32, ptr %dict_value_tags_base706.i, i64 %42
  store i32 0, ptr %dict_value_tag_ptr707.i, align 4
  %dict_len_inc708.i = zext i1 %dict_not_found665.i to i32
  %dict_next_len709.i = add i32 %dict_len636.i, %dict_len_inc708.i
  store i32 %dict_next_len709.i, ptr %dict_length_ptr635.i, align 4
  %dict_length_ptr_base734.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr735.i = getelementptr inbounds i32, ptr %dict_length_ptr_base734.i, i64 %3
  %dict_len736.i = load i32, ptr %dict_length_ptr735.i, align 4
  %dict_find_keep_going7432932.not.i = icmp eq i32 %dict_len736.i, 0
  br i1 %dict_find_keep_going7432932.not.i, label %dict_find_after741.i, label %dict_find_body740.lr.ph.i

dict_find_body740.lr.ph.i:                        ; preds = %dict_grow_after671.i
  %dict_key_values_base749.i = load ptr, ptr %dict_key_values_slot693.i, align 8
  %dict_key_tags_base754.i = load ptr, ptr %dict_key_tags_slot697.i, align 8
  %xtraiter28 = and i32 %dict_len736.i, 1
  %43 = icmp eq i32 %dict_len736.i, 1
  br i1 %43, label %dict_find_after741.i.loopexit.unr-lcssa, label %dict_find_body740.lr.ph.i.new

dict_find_body740.lr.ph.i.new:                    ; preds = %dict_find_body740.lr.ph.i
  %unroll_iter31 = and i32 %dict_len736.i, -2
  br label %dict_find_body740.i

dict_find_body740.i:                              ; preds = %dict_find_body740.i, %dict_find_body740.lr.ph.i.new
  %dict_find_next76329302934.i = phi i32 [ 0, %dict_find_body740.lr.ph.i.new ], [ %dict_find_next763.i.1, %dict_find_body740.i ]
  %dict_find_next_result76129312933.i = phi i32 [ -1, %dict_find_body740.lr.ph.i.new ], [ %dict_find_next_result761.i.1, %dict_find_body740.i ]
  %niter32 = phi i32 [ 0, %dict_find_body740.lr.ph.i.new ], [ %niter32.next.1, %dict_find_body740.i ]
  %dict_find_not_found_yet746.i = icmp eq i32 %dict_find_next_result76129312933.i, -1
  %44 = sext i32 %dict_find_next76329302934.i to i64
  %dict_key_value_ptr750.i = getelementptr inbounds double, ptr %dict_key_values_base749.i, i64 %44
  %dict_key_value751.i = load double, ptr %dict_key_value_ptr750.i, align 8
  %dict_key_tag_ptr755.i = getelementptr inbounds i32, ptr %dict_key_tags_base754.i, i64 %44
  %dict_key_tag756.i = load i32, ptr %dict_key_tag_ptr755.i, align 4
  %value_tag_eq757.i = icmp eq i32 %dict_key_tag756.i, 0
  %value_eq758.i = fcmp oeq double %dict_key_value751.i, 1.000000e+00
  %runtime_eq759.i = and i1 %value_eq758.i, %value_tag_eq757.i
  %dict_find_should_store760.i = and i1 %dict_find_not_found_yet746.i, %runtime_eq759.i
  %dict_find_next_result761.i = select i1 %dict_find_should_store760.i, i32 %dict_find_next76329302934.i, i32 %dict_find_next_result76129312933.i
  %dict_find_next763.i = or disjoint i32 %dict_find_next76329302934.i, 1
  %dict_find_not_found_yet746.i.1 = icmp eq i32 %dict_find_next_result761.i, -1
  %45 = sext i32 %dict_find_next763.i to i64
  %dict_key_value_ptr750.i.1 = getelementptr inbounds double, ptr %dict_key_values_base749.i, i64 %45
  %dict_key_value751.i.1 = load double, ptr %dict_key_value_ptr750.i.1, align 8
  %dict_key_tag_ptr755.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base754.i, i64 %45
  %dict_key_tag756.i.1 = load i32, ptr %dict_key_tag_ptr755.i.1, align 4
  %value_tag_eq757.i.1 = icmp eq i32 %dict_key_tag756.i.1, 0
  %value_eq758.i.1 = fcmp oeq double %dict_key_value751.i.1, 1.000000e+00
  %runtime_eq759.i.1 = and i1 %value_eq758.i.1, %value_tag_eq757.i.1
  %dict_find_should_store760.i.1 = and i1 %dict_find_not_found_yet746.i.1, %runtime_eq759.i.1
  %dict_find_next_result761.i.1 = select i1 %dict_find_should_store760.i.1, i32 %dict_find_next763.i, i32 %dict_find_next_result761.i
  %dict_find_next763.i.1 = add nuw i32 %dict_find_next76329302934.i, 2
  %niter32.next.1 = add i32 %niter32, 2
  %niter32.ncmp.1.not = icmp eq i32 %niter32.next.1, %unroll_iter31
  br i1 %niter32.ncmp.1.not, label %dict_find_after741.i.loopexit.unr-lcssa, label %dict_find_body740.i

dict_find_after741.i.loopexit.unr-lcssa:          ; preds = %dict_find_body740.i, %dict_find_body740.lr.ph.i
  %dict_find_next_result761.i.lcssa.ph = phi i32 [ undef, %dict_find_body740.lr.ph.i ], [ %dict_find_next_result761.i.1, %dict_find_body740.i ]
  %dict_find_next76329302934.i.unr = phi i32 [ 0, %dict_find_body740.lr.ph.i ], [ %dict_find_next763.i.1, %dict_find_body740.i ]
  %dict_find_next_result76129312933.i.unr = phi i32 [ -1, %dict_find_body740.lr.ph.i ], [ %dict_find_next_result761.i.1, %dict_find_body740.i ]
  %lcmp.mod29.not = icmp eq i32 %xtraiter28, 0
  br i1 %lcmp.mod29.not, label %dict_find_after741.i, label %dict_find_body740.i.epil

dict_find_body740.i.epil:                         ; preds = %dict_find_after741.i.loopexit.unr-lcssa
  %dict_find_not_found_yet746.i.epil = icmp eq i32 %dict_find_next_result76129312933.i.unr, -1
  %46 = sext i32 %dict_find_next76329302934.i.unr to i64
  %dict_key_value_ptr750.i.epil = getelementptr inbounds double, ptr %dict_key_values_base749.i, i64 %46
  %dict_key_value751.i.epil = load double, ptr %dict_key_value_ptr750.i.epil, align 8
  %dict_key_tag_ptr755.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base754.i, i64 %46
  %dict_key_tag756.i.epil = load i32, ptr %dict_key_tag_ptr755.i.epil, align 4
  %value_tag_eq757.i.epil = icmp eq i32 %dict_key_tag756.i.epil, 0
  %value_eq758.i.epil = fcmp oeq double %dict_key_value751.i.epil, 1.000000e+00
  %runtime_eq759.i.epil = and i1 %value_eq758.i.epil, %value_tag_eq757.i.epil
  %dict_find_should_store760.i.epil = and i1 %dict_find_not_found_yet746.i.epil, %runtime_eq759.i.epil
  %dict_find_next_result761.i.epil = select i1 %dict_find_should_store760.i.epil, i32 %dict_find_next76329302934.i.unr, i32 %dict_find_next_result76129312933.i.unr
  br label %dict_find_after741.i

dict_find_after741.i:                             ; preds = %dict_find_body740.i.epil, %dict_find_after741.i.loopexit.unr-lcssa, %dict_grow_after671.i
  %dict_find_next_result7612931.lcssa.i = phi i32 [ -1, %dict_grow_after671.i ], [ %dict_find_next_result761.i.lcssa.ph, %dict_find_after741.i.loopexit.unr-lcssa ], [ %dict_find_next_result761.i.epil, %dict_find_body740.i.epil ]
  %dict_values_base767.i = load ptr, ptr %dict_values_slot701.i, align 8
  %47 = sext i32 %dict_find_next_result7612931.lcssa.i to i64
  %dict_value_ptr768.i = getelementptr inbounds double, ptr %dict_values_base767.i, i64 %47
  %dict_value773.i = load double, ptr %dict_value_ptr768.i, align 8
  br i1 %dict_find_keep_going7432932.not.i, label %dict_find_after810.i, label %dict_find_body809.lr.ph.i

dict_find_body809.lr.ph.i:                        ; preds = %dict_find_after741.i
  %dict_key_values_base818.i = load ptr, ptr %dict_key_values_slot693.i, align 8
  %dict_key_tags_base823.i = load ptr, ptr %dict_key_tags_slot697.i, align 8
  %xtraiter33 = and i32 %dict_len736.i, 1
  %48 = icmp eq i32 %dict_len736.i, 1
  br i1 %48, label %dict_find_after810.i.loopexit.unr-lcssa, label %dict_find_body809.lr.ph.i.new

dict_find_body809.lr.ph.i.new:                    ; preds = %dict_find_body809.lr.ph.i
  %unroll_iter36 = and i32 %dict_len736.i, -2
  br label %dict_find_body809.i

dict_find_body809.i:                              ; preds = %dict_find_body809.i, %dict_find_body809.lr.ph.i.new
  %dict_find_next83229372941.i = phi i32 [ 0, %dict_find_body809.lr.ph.i.new ], [ %dict_find_next832.i.1, %dict_find_body809.i ]
  %dict_find_next_result83029382940.i = phi i32 [ -1, %dict_find_body809.lr.ph.i.new ], [ %dict_find_next_result830.i.1, %dict_find_body809.i ]
  %niter37 = phi i32 [ 0, %dict_find_body809.lr.ph.i.new ], [ %niter37.next.1, %dict_find_body809.i ]
  %dict_find_not_found_yet815.i = icmp eq i32 %dict_find_next_result83029382940.i, -1
  %49 = sext i32 %dict_find_next83229372941.i to i64
  %dict_key_value_ptr819.i = getelementptr inbounds double, ptr %dict_key_values_base818.i, i64 %49
  %dict_key_value820.i = load double, ptr %dict_key_value_ptr819.i, align 8
  %dict_key_tag_ptr824.i = getelementptr inbounds i32, ptr %dict_key_tags_base823.i, i64 %49
  %dict_key_tag825.i = load i32, ptr %dict_key_tag_ptr824.i, align 4
  %value_tag_eq826.i = icmp eq i32 %dict_key_tag825.i, 0
  %value_eq827.i = fcmp oeq double %dict_key_value820.i, 2.000000e+00
  %runtime_eq828.i = and i1 %value_eq827.i, %value_tag_eq826.i
  %dict_find_should_store829.i = and i1 %dict_find_not_found_yet815.i, %runtime_eq828.i
  %dict_find_next_result830.i = select i1 %dict_find_should_store829.i, i32 %dict_find_next83229372941.i, i32 %dict_find_next_result83029382940.i
  %dict_find_next832.i = or disjoint i32 %dict_find_next83229372941.i, 1
  %dict_find_not_found_yet815.i.1 = icmp eq i32 %dict_find_next_result830.i, -1
  %50 = sext i32 %dict_find_next832.i to i64
  %dict_key_value_ptr819.i.1 = getelementptr inbounds double, ptr %dict_key_values_base818.i, i64 %50
  %dict_key_value820.i.1 = load double, ptr %dict_key_value_ptr819.i.1, align 8
  %dict_key_tag_ptr824.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base823.i, i64 %50
  %dict_key_tag825.i.1 = load i32, ptr %dict_key_tag_ptr824.i.1, align 4
  %value_tag_eq826.i.1 = icmp eq i32 %dict_key_tag825.i.1, 0
  %value_eq827.i.1 = fcmp oeq double %dict_key_value820.i.1, 2.000000e+00
  %runtime_eq828.i.1 = and i1 %value_eq827.i.1, %value_tag_eq826.i.1
  %dict_find_should_store829.i.1 = and i1 %dict_find_not_found_yet815.i.1, %runtime_eq828.i.1
  %dict_find_next_result830.i.1 = select i1 %dict_find_should_store829.i.1, i32 %dict_find_next832.i, i32 %dict_find_next_result830.i
  %dict_find_next832.i.1 = add nuw i32 %dict_find_next83229372941.i, 2
  %niter37.next.1 = add i32 %niter37, 2
  %niter37.ncmp.1.not = icmp eq i32 %niter37.next.1, %unroll_iter36
  br i1 %niter37.ncmp.1.not, label %dict_find_after810.i.loopexit.unr-lcssa, label %dict_find_body809.i

dict_find_after810.i.loopexit.unr-lcssa:          ; preds = %dict_find_body809.i, %dict_find_body809.lr.ph.i
  %dict_find_next_result830.i.lcssa.ph = phi i32 [ undef, %dict_find_body809.lr.ph.i ], [ %dict_find_next_result830.i.1, %dict_find_body809.i ]
  %dict_find_next83229372941.i.unr = phi i32 [ 0, %dict_find_body809.lr.ph.i ], [ %dict_find_next832.i.1, %dict_find_body809.i ]
  %dict_find_next_result83029382940.i.unr = phi i32 [ -1, %dict_find_body809.lr.ph.i ], [ %dict_find_next_result830.i.1, %dict_find_body809.i ]
  %lcmp.mod34.not = icmp eq i32 %xtraiter33, 0
  br i1 %lcmp.mod34.not, label %dict_find_after810.i, label %dict_find_body809.i.epil

dict_find_body809.i.epil:                         ; preds = %dict_find_after810.i.loopexit.unr-lcssa
  %dict_find_not_found_yet815.i.epil = icmp eq i32 %dict_find_next_result83029382940.i.unr, -1
  %51 = sext i32 %dict_find_next83229372941.i.unr to i64
  %dict_key_value_ptr819.i.epil = getelementptr inbounds double, ptr %dict_key_values_base818.i, i64 %51
  %dict_key_value820.i.epil = load double, ptr %dict_key_value_ptr819.i.epil, align 8
  %dict_key_tag_ptr824.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base823.i, i64 %51
  %dict_key_tag825.i.epil = load i32, ptr %dict_key_tag_ptr824.i.epil, align 4
  %value_tag_eq826.i.epil = icmp eq i32 %dict_key_tag825.i.epil, 0
  %value_eq827.i.epil = fcmp oeq double %dict_key_value820.i.epil, 2.000000e+00
  %runtime_eq828.i.epil = and i1 %value_eq827.i.epil, %value_tag_eq826.i.epil
  %dict_find_should_store829.i.epil = and i1 %dict_find_not_found_yet815.i.epil, %runtime_eq828.i.epil
  %dict_find_next_result830.i.epil = select i1 %dict_find_should_store829.i.epil, i32 %dict_find_next83229372941.i.unr, i32 %dict_find_next_result83029382940.i.unr
  br label %dict_find_after810.i

dict_find_after810.i:                             ; preds = %dict_find_body809.i.epil, %dict_find_after810.i.loopexit.unr-lcssa, %dict_find_after741.i
  %dict_find_next_result8302938.lcssa.i = phi i32 [ -1, %dict_find_after741.i ], [ %dict_find_next_result830.i.lcssa.ph, %dict_find_after810.i.loopexit.unr-lcssa ], [ %dict_find_next_result830.i.epil, %dict_find_body809.i.epil ]
  %52 = sext i32 %dict_find_next_result8302938.lcssa.i to i64
  %dict_value_ptr837.i = getelementptr inbounds double, ptr %dict_values_base767.i, i64 %52
  %dict_value842.i = load double, ptr %dict_value_ptr837.i, align 8
  %fadd.i = fadd double %dict_value773.i, %dict_value842.i
  br i1 %dict_find_keep_going7432932.not.i, label %dict_find_after900.i, label %dict_find_body899.lr.ph.i

dict_find_body899.lr.ph.i:                        ; preds = %dict_find_after810.i
  %dict_key_values_base908.i = load ptr, ptr %dict_key_values_slot693.i, align 8
  %dict_key_tags_base913.i = load ptr, ptr %dict_key_tags_slot697.i, align 8
  %xtraiter38 = and i32 %dict_len736.i, 1
  %53 = icmp eq i32 %dict_len736.i, 1
  br i1 %53, label %dict_find_after900.i.loopexit.unr-lcssa, label %dict_find_body899.lr.ph.i.new

dict_find_body899.lr.ph.i.new:                    ; preds = %dict_find_body899.lr.ph.i
  %unroll_iter41 = and i32 %dict_len736.i, -2
  br label %dict_find_body899.i

dict_find_body899.i:                              ; preds = %dict_find_body899.i, %dict_find_body899.lr.ph.i.new
  %dict_find_next92229442948.i = phi i32 [ 0, %dict_find_body899.lr.ph.i.new ], [ %dict_find_next922.i.1, %dict_find_body899.i ]
  %dict_find_next_result92029452947.i = phi i32 [ -1, %dict_find_body899.lr.ph.i.new ], [ %dict_find_next_result920.i.1, %dict_find_body899.i ]
  %niter42 = phi i32 [ 0, %dict_find_body899.lr.ph.i.new ], [ %niter42.next.1, %dict_find_body899.i ]
  %dict_find_not_found_yet905.i = icmp eq i32 %dict_find_next_result92029452947.i, -1
  %54 = sext i32 %dict_find_next92229442948.i to i64
  %dict_key_value_ptr909.i = getelementptr inbounds double, ptr %dict_key_values_base908.i, i64 %54
  %dict_key_value910.i = load double, ptr %dict_key_value_ptr909.i, align 8
  %dict_key_tag_ptr914.i = getelementptr inbounds i32, ptr %dict_key_tags_base913.i, i64 %54
  %dict_key_tag915.i = load i32, ptr %dict_key_tag_ptr914.i, align 4
  %value_tag_eq916.i = icmp eq i32 %dict_key_tag915.i, 0
  %value_eq917.i = fcmp oeq double %dict_key_value910.i, 3.000000e+00
  %runtime_eq918.i = and i1 %value_eq917.i, %value_tag_eq916.i
  %dict_find_should_store919.i = and i1 %dict_find_not_found_yet905.i, %runtime_eq918.i
  %dict_find_next_result920.i = select i1 %dict_find_should_store919.i, i32 %dict_find_next92229442948.i, i32 %dict_find_next_result92029452947.i
  %dict_find_next922.i = or disjoint i32 %dict_find_next92229442948.i, 1
  %dict_find_not_found_yet905.i.1 = icmp eq i32 %dict_find_next_result920.i, -1
  %55 = sext i32 %dict_find_next922.i to i64
  %dict_key_value_ptr909.i.1 = getelementptr inbounds double, ptr %dict_key_values_base908.i, i64 %55
  %dict_key_value910.i.1 = load double, ptr %dict_key_value_ptr909.i.1, align 8
  %dict_key_tag_ptr914.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base913.i, i64 %55
  %dict_key_tag915.i.1 = load i32, ptr %dict_key_tag_ptr914.i.1, align 4
  %value_tag_eq916.i.1 = icmp eq i32 %dict_key_tag915.i.1, 0
  %value_eq917.i.1 = fcmp oeq double %dict_key_value910.i.1, 3.000000e+00
  %runtime_eq918.i.1 = and i1 %value_eq917.i.1, %value_tag_eq916.i.1
  %dict_find_should_store919.i.1 = and i1 %dict_find_not_found_yet905.i.1, %runtime_eq918.i.1
  %dict_find_next_result920.i.1 = select i1 %dict_find_should_store919.i.1, i32 %dict_find_next922.i, i32 %dict_find_next_result920.i
  %dict_find_next922.i.1 = add nuw i32 %dict_find_next92229442948.i, 2
  %niter42.next.1 = add i32 %niter42, 2
  %niter42.ncmp.1.not = icmp eq i32 %niter42.next.1, %unroll_iter41
  br i1 %niter42.ncmp.1.not, label %dict_find_after900.i.loopexit.unr-lcssa, label %dict_find_body899.i

dict_find_after900.i.loopexit.unr-lcssa:          ; preds = %dict_find_body899.i, %dict_find_body899.lr.ph.i
  %dict_find_next_result920.i.lcssa.ph = phi i32 [ undef, %dict_find_body899.lr.ph.i ], [ %dict_find_next_result920.i.1, %dict_find_body899.i ]
  %dict_find_next92229442948.i.unr = phi i32 [ 0, %dict_find_body899.lr.ph.i ], [ %dict_find_next922.i.1, %dict_find_body899.i ]
  %dict_find_next_result92029452947.i.unr = phi i32 [ -1, %dict_find_body899.lr.ph.i ], [ %dict_find_next_result920.i.1, %dict_find_body899.i ]
  %lcmp.mod39.not = icmp eq i32 %xtraiter38, 0
  br i1 %lcmp.mod39.not, label %dict_find_after900.i, label %dict_find_body899.i.epil

dict_find_body899.i.epil:                         ; preds = %dict_find_after900.i.loopexit.unr-lcssa
  %dict_find_not_found_yet905.i.epil = icmp eq i32 %dict_find_next_result92029452947.i.unr, -1
  %56 = sext i32 %dict_find_next92229442948.i.unr to i64
  %dict_key_value_ptr909.i.epil = getelementptr inbounds double, ptr %dict_key_values_base908.i, i64 %56
  %dict_key_value910.i.epil = load double, ptr %dict_key_value_ptr909.i.epil, align 8
  %dict_key_tag_ptr914.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base913.i, i64 %56
  %dict_key_tag915.i.epil = load i32, ptr %dict_key_tag_ptr914.i.epil, align 4
  %value_tag_eq916.i.epil = icmp eq i32 %dict_key_tag915.i.epil, 0
  %value_eq917.i.epil = fcmp oeq double %dict_key_value910.i.epil, 3.000000e+00
  %runtime_eq918.i.epil = and i1 %value_eq917.i.epil, %value_tag_eq916.i.epil
  %dict_find_should_store919.i.epil = and i1 %dict_find_not_found_yet905.i.epil, %runtime_eq918.i.epil
  %dict_find_next_result920.i.epil = select i1 %dict_find_should_store919.i.epil, i32 %dict_find_next92229442948.i.unr, i32 %dict_find_next_result92029452947.i.unr
  br label %dict_find_after900.i

dict_find_after900.i:                             ; preds = %dict_find_body899.i.epil, %dict_find_after900.i.loopexit.unr-lcssa, %dict_find_after810.i
  %dict_find_next_result9202945.lcssa.i = phi i32 [ -1, %dict_find_after810.i ], [ %dict_find_next_result920.i.lcssa.ph, %dict_find_after900.i.loopexit.unr-lcssa ], [ %dict_find_next_result920.i.epil, %dict_find_body899.i.epil ]
  %dict_not_found924.i = icmp eq i32 %dict_find_next_result9202945.lcssa.i, -1
  %dict_capacity_ptr_base925.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr926.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base925.i, i64 %3
  %dict_capacity927.i = load i32, ptr %dict_capacity_ptr926.i, align 4
  %dict_needs_growth928.not.i = icmp ult i32 %dict_len736.i, %dict_capacity927.i
  br i1 %dict_needs_growth928.not.i, label %dict_grow_after930.i, label %dict_grow929.i

dict_grow929.i:                                   ; preds = %dict_find_after900.i
  %dict_capacity_doubled931.i = shl i32 %dict_capacity927.i, 1
  %dict_value_bytes932.i = shl i32 %dict_capacity927.i, 4
  %dict_tag_bytes933.i = shl i32 %dict_capacity927.i, 3
  %dict_key_values942.i = load ptr, ptr %dict_key_values_slot693.i, align 8
  %dict_key_values943.i = tail call ptr @realloc(ptr %dict_key_values942.i, i32 %dict_value_bytes932.i)
  store ptr %dict_key_values943.i, ptr %dict_key_values_slot693.i, align 8
  %dict_key_tags944.i = load ptr, ptr %dict_key_tags_slot697.i, align 8
  %dict_key_tags945.i = tail call ptr @realloc(ptr %dict_key_tags944.i, i32 %dict_tag_bytes933.i)
  store ptr %dict_key_tags945.i, ptr %dict_key_tags_slot697.i, align 8
  %dict_values946.i = load ptr, ptr %dict_values_slot701.i, align 8
  %dict_values947.i = tail call ptr @realloc(ptr %dict_values946.i, i32 %dict_value_bytes932.i)
  store ptr %dict_values947.i, ptr %dict_values_slot701.i, align 8
  %dict_value_tags948.i = load ptr, ptr %dict_value_tags_slot705.i, align 8
  %dict_value_tags949.i = tail call ptr @realloc(ptr %dict_value_tags948.i, i32 %dict_tag_bytes933.i)
  store ptr %dict_value_tags949.i, ptr %dict_value_tags_slot705.i, align 8
  store i32 %dict_capacity_doubled931.i, ptr %dict_capacity_ptr926.i, align 4
  br label %dict_grow_after930.i

dict_grow_after930.i:                             ; preds = %dict_grow929.i, %dict_find_after900.i
  %dict_store_index950.i = select i1 %dict_not_found924.i, i32 %dict_len736.i, i32 %dict_find_next_result9202945.lcssa.i
  %dict_key_values_slot_base951.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot952.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base951.i, i64 %3
  %dict_key_values_base953.i = load ptr, ptr %dict_key_values_slot952.i, align 8
  %57 = sext i32 %dict_store_index950.i to i64
  %dict_key_value_ptr954.i = getelementptr inbounds double, ptr %dict_key_values_base953.i, i64 %57
  store double 3.000000e+00, ptr %dict_key_value_ptr954.i, align 8
  %dict_key_tags_slot_base955.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot956.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base955.i, i64 %3
  %dict_key_tags_base957.i = load ptr, ptr %dict_key_tags_slot956.i, align 8
  %dict_key_tag_ptr958.i = getelementptr inbounds i32, ptr %dict_key_tags_base957.i, i64 %57
  store i32 0, ptr %dict_key_tag_ptr958.i, align 4
  %dict_values_slot_base959.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot960.i = getelementptr inbounds ptr, ptr %dict_values_slot_base959.i, i64 %3
  %dict_values_base961.i = load ptr, ptr %dict_values_slot960.i, align 8
  %dict_value_ptr962.i = getelementptr inbounds double, ptr %dict_values_base961.i, i64 %57
  store double %fadd.i, ptr %dict_value_ptr962.i, align 8
  %dict_value_tags_slot_base963.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot964.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base963.i, i64 %3
  %dict_value_tags_base965.i = load ptr, ptr %dict_value_tags_slot964.i, align 8
  %dict_value_tag_ptr966.i = getelementptr inbounds i32, ptr %dict_value_tags_base965.i, i64 %57
  store i32 0, ptr %dict_value_tag_ptr966.i, align 4
  %dict_len_inc967.i = zext i1 %dict_not_found924.i to i32
  %dict_next_len968.i = add i32 %dict_len736.i, %dict_len_inc967.i
  store i32 %dict_next_len968.i, ptr %dict_length_ptr735.i, align 4
  %dict_length_ptr_base993.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr994.i = getelementptr inbounds i32, ptr %dict_length_ptr_base993.i, i64 %3
  %dict_len995.i = load i32, ptr %dict_length_ptr994.i, align 4
  %dict_find_keep_going10022953.not.i = icmp eq i32 %dict_len995.i, 0
  br i1 %dict_find_keep_going10022953.not.i, label %dict_find_after1000.i, label %dict_find_body999.lr.ph.i

dict_find_body999.lr.ph.i:                        ; preds = %dict_grow_after930.i
  %dict_key_values_base1008.i = load ptr, ptr %dict_key_values_slot952.i, align 8
  %dict_key_tags_base1013.i = load ptr, ptr %dict_key_tags_slot956.i, align 8
  %xtraiter43 = and i32 %dict_len995.i, 1
  %58 = icmp eq i32 %dict_len995.i, 1
  br i1 %58, label %dict_find_after1000.i.loopexit.unr-lcssa, label %dict_find_body999.lr.ph.i.new

dict_find_body999.lr.ph.i.new:                    ; preds = %dict_find_body999.lr.ph.i
  %unroll_iter46 = and i32 %dict_len995.i, -2
  br label %dict_find_body999.i

dict_find_body999.i:                              ; preds = %dict_find_body999.i, %dict_find_body999.lr.ph.i.new
  %dict_find_next102229512955.i = phi i32 [ 0, %dict_find_body999.lr.ph.i.new ], [ %dict_find_next1022.i.1, %dict_find_body999.i ]
  %dict_find_next_result102029522954.i = phi i32 [ -1, %dict_find_body999.lr.ph.i.new ], [ %dict_find_next_result1020.i.1, %dict_find_body999.i ]
  %niter47 = phi i32 [ 0, %dict_find_body999.lr.ph.i.new ], [ %niter47.next.1, %dict_find_body999.i ]
  %dict_find_not_found_yet1005.i = icmp eq i32 %dict_find_next_result102029522954.i, -1
  %59 = sext i32 %dict_find_next102229512955.i to i64
  %dict_key_value_ptr1009.i = getelementptr inbounds double, ptr %dict_key_values_base1008.i, i64 %59
  %dict_key_value1010.i = load double, ptr %dict_key_value_ptr1009.i, align 8
  %dict_key_tag_ptr1014.i = getelementptr inbounds i32, ptr %dict_key_tags_base1013.i, i64 %59
  %dict_key_tag1015.i = load i32, ptr %dict_key_tag_ptr1014.i, align 4
  %value_tag_eq1016.i = icmp eq i32 %dict_key_tag1015.i, 0
  %value_eq1017.i = fcmp oeq double %dict_key_value1010.i, 2.000000e+00
  %runtime_eq1018.i = and i1 %value_eq1017.i, %value_tag_eq1016.i
  %dict_find_should_store1019.i = and i1 %dict_find_not_found_yet1005.i, %runtime_eq1018.i
  %dict_find_next_result1020.i = select i1 %dict_find_should_store1019.i, i32 %dict_find_next102229512955.i, i32 %dict_find_next_result102029522954.i
  %dict_find_next1022.i = or disjoint i32 %dict_find_next102229512955.i, 1
  %dict_find_not_found_yet1005.i.1 = icmp eq i32 %dict_find_next_result1020.i, -1
  %60 = sext i32 %dict_find_next1022.i to i64
  %dict_key_value_ptr1009.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1008.i, i64 %60
  %dict_key_value1010.i.1 = load double, ptr %dict_key_value_ptr1009.i.1, align 8
  %dict_key_tag_ptr1014.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1013.i, i64 %60
  %dict_key_tag1015.i.1 = load i32, ptr %dict_key_tag_ptr1014.i.1, align 4
  %value_tag_eq1016.i.1 = icmp eq i32 %dict_key_tag1015.i.1, 0
  %value_eq1017.i.1 = fcmp oeq double %dict_key_value1010.i.1, 2.000000e+00
  %runtime_eq1018.i.1 = and i1 %value_eq1017.i.1, %value_tag_eq1016.i.1
  %dict_find_should_store1019.i.1 = and i1 %dict_find_not_found_yet1005.i.1, %runtime_eq1018.i.1
  %dict_find_next_result1020.i.1 = select i1 %dict_find_should_store1019.i.1, i32 %dict_find_next1022.i, i32 %dict_find_next_result1020.i
  %dict_find_next1022.i.1 = add nuw i32 %dict_find_next102229512955.i, 2
  %niter47.next.1 = add i32 %niter47, 2
  %niter47.ncmp.1.not = icmp eq i32 %niter47.next.1, %unroll_iter46
  br i1 %niter47.ncmp.1.not, label %dict_find_after1000.i.loopexit.unr-lcssa, label %dict_find_body999.i

dict_find_after1000.i.loopexit.unr-lcssa:         ; preds = %dict_find_body999.i, %dict_find_body999.lr.ph.i
  %dict_find_next_result1020.i.lcssa.ph = phi i32 [ undef, %dict_find_body999.lr.ph.i ], [ %dict_find_next_result1020.i.1, %dict_find_body999.i ]
  %dict_find_next102229512955.i.unr = phi i32 [ 0, %dict_find_body999.lr.ph.i ], [ %dict_find_next1022.i.1, %dict_find_body999.i ]
  %dict_find_next_result102029522954.i.unr = phi i32 [ -1, %dict_find_body999.lr.ph.i ], [ %dict_find_next_result1020.i.1, %dict_find_body999.i ]
  %lcmp.mod44.not = icmp eq i32 %xtraiter43, 0
  br i1 %lcmp.mod44.not, label %dict_find_after1000.i, label %dict_find_body999.i.epil

dict_find_body999.i.epil:                         ; preds = %dict_find_after1000.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1005.i.epil = icmp eq i32 %dict_find_next_result102029522954.i.unr, -1
  %61 = sext i32 %dict_find_next102229512955.i.unr to i64
  %dict_key_value_ptr1009.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1008.i, i64 %61
  %dict_key_value1010.i.epil = load double, ptr %dict_key_value_ptr1009.i.epil, align 8
  %dict_key_tag_ptr1014.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1013.i, i64 %61
  %dict_key_tag1015.i.epil = load i32, ptr %dict_key_tag_ptr1014.i.epil, align 4
  %value_tag_eq1016.i.epil = icmp eq i32 %dict_key_tag1015.i.epil, 0
  %value_eq1017.i.epil = fcmp oeq double %dict_key_value1010.i.epil, 2.000000e+00
  %runtime_eq1018.i.epil = and i1 %value_eq1017.i.epil, %value_tag_eq1016.i.epil
  %dict_find_should_store1019.i.epil = and i1 %dict_find_not_found_yet1005.i.epil, %runtime_eq1018.i.epil
  %dict_find_next_result1020.i.epil = select i1 %dict_find_should_store1019.i.epil, i32 %dict_find_next102229512955.i.unr, i32 %dict_find_next_result102029522954.i.unr
  br label %dict_find_after1000.i

dict_find_after1000.i:                            ; preds = %dict_find_body999.i.epil, %dict_find_after1000.i.loopexit.unr-lcssa, %dict_grow_after930.i
  %dict_find_next_result10202952.lcssa.i = phi i32 [ -1, %dict_grow_after930.i ], [ %dict_find_next_result1020.i.lcssa.ph, %dict_find_after1000.i.loopexit.unr-lcssa ], [ %dict_find_next_result1020.i.epil, %dict_find_body999.i.epil ]
  %dict_values_base1026.i = load ptr, ptr %dict_values_slot960.i, align 8
  %62 = sext i32 %dict_find_next_result10202952.lcssa.i to i64
  %dict_value_ptr1027.i = getelementptr inbounds double, ptr %dict_values_base1026.i, i64 %62
  %dict_value_tags_base1030.i = load ptr, ptr %dict_value_tags_slot964.i, align 8
  %dict_value_tag_ptr1031.i = getelementptr inbounds i32, ptr %dict_value_tags_base1030.i, i64 %62
  %dict_value1032.i = load double, ptr %dict_value_ptr1027.i, align 8
  %dict_value_tag1033.i = load i32, ptr %dict_value_tag_ptr1031.i, align 4
  switch i32 %dict_value_tag1033.i, label %print_number1050.i [
    i32 1, label %print_bool1044.i
    i32 5, label %print_list1046.i
    i32 7, label %print_tuple1047.i
    i32 6, label %print_dict1048.i
    i32 4, label %print_string1045.i
    i32 10, label %print_none1049.i
  ]

print_bool1044.i:                                 ; preds = %dict_find_after1000.i
  %bool_true1063.i = fcmp ueq double %dict_value1032.i, 0.000000e+00
  br i1 %bool_true1063.i, label %print_false1065.i, label %print_true1064.i

print_string1045.i:                               ; preds = %dict_find_after1000.i
  %string_id1068.i = fptoui double %dict_value1032.i to i32
  %string_ptrs_base1069.i = load ptr, ptr @pyib_string_ptrs, align 8
  %63 = sext i32 %string_id1068.i to i64
  %string_ptr_slot1070.i = getelementptr inbounds ptr, ptr %string_ptrs_base1069.i, i64 %63
  %string_ptr1071.i = load ptr, ptr %string_ptr_slot1070.i, align 8
  %puts2824.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1071.i)
  br label %print_after1051.i

print_list1046.i:                                 ; preds = %dict_find_after1000.i
  %putchar2832.i = tail call i32 @putchar(i32 91)
  %list_len_id1074.i = fptoui double %dict_value1032.i to i32
  %list_length_ptr_base1075.i = load ptr, ptr @pyib_list_lengths, align 8
  %64 = sext i32 %list_len_id1074.i to i64
  %list_length_ptr1076.i = getelementptr inbounds i32, ptr %list_length_ptr_base1075.i, i64 %64
  %list_len1077.i = load i32, ptr %list_length_ptr1076.i, align 4
  %print_list_keep_going10832962.not.i = icmp eq i32 %list_len1077.i, 0
  br i1 %print_list_keep_going10832962.not.i, label %print_list_after1081.i, label %print_list_value1087.peel.i

print_list_value1087.peel.i:                      ; preds = %print_list1046.i
  %list_value_base_slot_base1090.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1091.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1090.peel.i, i64 %64
  %list_value_base1092.peel.i = load ptr, ptr %list_value_base_slot1091.peel.i, align 8
  %list_value1098.peel.i = load double, ptr %list_value_base1092.peel.i, align 8
  %print_inline_number_call1100.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value1098.peel.i)
  %print_list_keep_going1083.peel.not.i = icmp eq i32 %list_len1077.i, 1
  br i1 %print_list_keep_going1083.peel.not.i, label %print_list_after1081.i, label %print_list_body1080.i

print_tuple1047.i:                                ; preds = %dict_find_after1000.i
  %putchar2828.i = tail call i32 @putchar(i32 40)
  %list_len_id1105.i = fptoui double %dict_value1032.i to i32
  %list_length_ptr_base1106.i = load ptr, ptr @pyib_list_lengths, align 8
  %65 = sext i32 %list_len_id1105.i to i64
  %list_length_ptr1107.i = getelementptr inbounds i32, ptr %list_length_ptr_base1106.i, i64 %65
  %list_len1108.i = load i32, ptr %list_length_ptr1107.i, align 4
  %cond3048.i = icmp eq i32 %list_len1108.i, 0
  br i1 %cond3048.i, label %print_tuple_close1135.i, label %print_list_value1118.peel.i

print_list_value1118.peel.i:                      ; preds = %print_tuple1047.i
  %list_value_base_slot_base1121.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1122.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1121.peel.i, i64 %65
  %list_value_base1123.peel.i = load ptr, ptr %list_value_base_slot1122.peel.i, align 8
  %list_value1129.peel.i = load double, ptr %list_value_base1123.peel.i, align 8
  %print_inline_number_call1131.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value1129.peel.i)
  %cond3049.i = icmp eq i32 %list_len1108.i, 1
  br i1 %cond3049.i, label %print_tuple_single_comma1134.i, label %print_list_body1111.i

print_dict1048.i:                                 ; preds = %dict_find_after1000.i
  %putchar2825.i = tail call i32 @putchar(i32 123)
  %dict_len_id1140.i = fptoui double %dict_value1032.i to i32
  %dict_length_ptr_base1141.i = load ptr, ptr @pyib_dict_lengths, align 8
  %66 = sext i32 %dict_len_id1140.i to i64
  %dict_length_ptr1142.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1141.i, i64 %66
  %dict_len1143.i = load i32, ptr %dict_length_ptr1142.i, align 4
  %print_dict_keep_going11502958.not.i = icmp eq i32 %dict_len1143.i, 0
  br i1 %print_dict_keep_going11502958.not.i, label %print_dict_after1148.i, label %print_dict_value1154.peel.i

print_dict_value1154.peel.i:                      ; preds = %print_dict1048.i
  %dict_key_values_slot_base1156.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1157.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1156.peel.i, i64 %66
  %dict_key_values_base1158.peel.i = load ptr, ptr %dict_key_values_slot1157.peel.i, align 8
  %print_dict_key1160.peel.i = load double, ptr %dict_key_values_base1158.peel.i, align 8
  %dict_values_slot_base1166.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1167.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1166.peel.i, i64 %66
  %dict_values_base1168.peel.i = load ptr, ptr %dict_values_slot1167.peel.i, align 8
  %print_dict_value1170.peel.i = load double, ptr %dict_values_base1168.peel.i, align 8
  %print_inline_number_call1176.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key1160.peel.i)
  %print_dict_colon1177.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call1178.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value1170.peel.i)
  %print_dict_keep_going1150.peel.not.i = icmp eq i32 %dict_len1143.i, 1
  br i1 %print_dict_keep_going1150.peel.not.i, label %print_dict_after1148.i, label %print_dict_body1147.i

print_none1049.i:                                 ; preds = %dict_find_after1000.i
  %puts2823.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.177)
  br label %print_after1051.i

print_number1050.i:                               ; preds = %dict_find_after1000.i
  %print_number_call1183.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value1032.i)
  br label %print_after1051.i

print_after1051.i:                                ; preds = %print_dict_after1148.i, %print_tuple_close1135.i, %print_list_after1081.i, %print_false1065.i, %print_true1064.i, %print_number1050.i, %print_none1049.i, %print_string1045.i
  %dict_length_ptr_base1218.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1219.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1218.i, i64 %3
  %dict_len1220.i = load i32, ptr %dict_length_ptr1219.i, align 4
  %dict_find_keep_going12272966.not.i = icmp eq i32 %dict_len1220.i, 0
  br i1 %dict_find_keep_going12272966.not.i, label %dict_find_after1225.i, label %dict_find_body1224.lr.ph.i

dict_find_body1224.lr.ph.i:                       ; preds = %print_after1051.i
  %dict_key_values_slot_base1231.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1232.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1231.i, i64 %3
  %dict_key_values_base1233.i = load ptr, ptr %dict_key_values_slot1232.i, align 8
  %dict_key_tags_slot_base1236.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1237.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1236.i, i64 %3
  %dict_key_tags_base1238.i = load ptr, ptr %dict_key_tags_slot1237.i, align 8
  %xtraiter48 = and i32 %dict_len1220.i, 1
  %67 = icmp eq i32 %dict_len1220.i, 1
  br i1 %67, label %dict_find_after1225.i.loopexit.unr-lcssa, label %dict_find_body1224.lr.ph.i.new

dict_find_body1224.lr.ph.i.new:                   ; preds = %dict_find_body1224.lr.ph.i
  %unroll_iter51 = and i32 %dict_len1220.i, -2
  br label %dict_find_body1224.i

print_true1064.i:                                 ; preds = %print_bool1044.i
  %puts2836.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after1051.i

print_false1065.i:                                ; preds = %print_bool1044.i
  %puts2835.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.181)
  br label %print_after1051.i

print_list_body1080.i:                            ; preds = %print_list_value1087.peel.i, %print_list_body1080.i
  %storemerge28332963.i = phi i32 [ %print_list_next1102.i, %print_list_body1080.i ], [ 1, %print_list_value1087.peel.i ]
  %print_list_comma_call1088.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base1090.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1091.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1090.i, i64 %64
  %list_value_base1092.i = load ptr, ptr %list_value_base_slot1091.i, align 8
  %68 = sext i32 %storemerge28332963.i to i64
  %list_value_ptr1093.i = getelementptr inbounds double, ptr %list_value_base1092.i, i64 %68
  %list_value1098.i = load double, ptr %list_value_ptr1093.i, align 8
  %print_inline_number_call1100.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value1098.i)
  %print_list_next1102.i = add nuw i32 %storemerge28332963.i, 1
  %print_list_keep_going1083.i = icmp ult i32 %print_list_next1102.i, %list_len1077.i
  br i1 %print_list_keep_going1083.i, label %print_list_body1080.i, label %print_list_after1081.i, !llvm.loop !7

print_list_after1081.i:                           ; preds = %print_list_body1080.i, %print_list_value1087.peel.i, %print_list1046.i
  %puts2834.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.180)
  br label %print_after1051.i

print_list_body1111.i:                            ; preds = %print_list_value1118.peel.i, %print_list_body1111.i
  %storemerge28292961.i = phi i32 [ %print_list_next1133.i, %print_list_body1111.i ], [ 1, %print_list_value1118.peel.i ]
  %print_list_comma_call1119.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base1121.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1122.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1121.i, i64 %65
  %list_value_base1123.i = load ptr, ptr %list_value_base_slot1122.i, align 8
  %69 = sext i32 %storemerge28292961.i to i64
  %list_value_ptr1124.i = getelementptr inbounds double, ptr %list_value_base1123.i, i64 %69
  %list_value1129.i = load double, ptr %list_value_ptr1124.i, align 8
  %print_inline_number_call1131.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value1129.i)
  %print_list_next1133.i = add nuw i32 %storemerge28292961.i, 1
  %print_list_keep_going1114.i = icmp ult i32 %print_list_next1133.i, %list_len1108.i
  br i1 %print_list_keep_going1114.i, label %print_list_body1111.i, label %print_tuple_close1135.i, !llvm.loop !8

print_tuple_single_comma1134.i:                   ; preds = %print_list_value1118.peel.i
  %putchar2830.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1135.i

print_tuple_close1135.i:                          ; preds = %print_list_body1111.i, %print_tuple_single_comma1134.i, %print_tuple1047.i
  %puts2831.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.179)
  br label %print_after1051.i

print_dict_body1147.i:                            ; preds = %print_dict_value1154.peel.i, %print_dict_body1147.i
  %storemerge28262959.i = phi i32 [ %print_dict_next1180.i, %print_dict_body1147.i ], [ 1, %print_dict_value1154.peel.i ]
  %print_dict_comma_call1155.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %dict_key_values_slot_base1156.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1157.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1156.i, i64 %66
  %dict_key_values_base1158.i = load ptr, ptr %dict_key_values_slot1157.i, align 8
  %70 = sext i32 %storemerge28262959.i to i64
  %dict_key_value_ptr1159.i = getelementptr inbounds double, ptr %dict_key_values_base1158.i, i64 %70
  %print_dict_key1160.i = load double, ptr %dict_key_value_ptr1159.i, align 8
  %dict_values_slot_base1166.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1167.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1166.i, i64 %66
  %dict_values_base1168.i = load ptr, ptr %dict_values_slot1167.i, align 8
  %dict_value_ptr1169.i = getelementptr inbounds double, ptr %dict_values_base1168.i, i64 %70
  %print_dict_value1170.i = load double, ptr %dict_value_ptr1169.i, align 8
  %print_inline_number_call1176.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key1160.i)
  %print_dict_colon1177.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call1178.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value1170.i)
  %print_dict_next1180.i = add nuw i32 %storemerge28262959.i, 1
  %print_dict_keep_going1150.i = icmp ult i32 %print_dict_next1180.i, %dict_len1143.i
  br i1 %print_dict_keep_going1150.i, label %print_dict_body1147.i, label %print_dict_after1148.i, !llvm.loop !9

print_dict_after1148.i:                           ; preds = %print_dict_body1147.i, %print_dict_value1154.peel.i, %print_dict1048.i
  %puts2827.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.178)
  br label %print_after1051.i

dict_find_body1224.i:                             ; preds = %dict_find_body1224.i, %dict_find_body1224.lr.ph.i.new
  %dict_find_next124729642968.i = phi i32 [ 0, %dict_find_body1224.lr.ph.i.new ], [ %dict_find_next1247.i.1, %dict_find_body1224.i ]
  %dict_find_next_result124529652967.i = phi i32 [ -1, %dict_find_body1224.lr.ph.i.new ], [ %dict_find_next_result1245.i.1, %dict_find_body1224.i ]
  %niter52 = phi i32 [ 0, %dict_find_body1224.lr.ph.i.new ], [ %niter52.next.1, %dict_find_body1224.i ]
  %dict_find_not_found_yet1230.i = icmp eq i32 %dict_find_next_result124529652967.i, -1
  %71 = sext i32 %dict_find_next124729642968.i to i64
  %dict_key_value_ptr1234.i = getelementptr inbounds double, ptr %dict_key_values_base1233.i, i64 %71
  %dict_key_value1235.i = load double, ptr %dict_key_value_ptr1234.i, align 8
  %dict_key_tag_ptr1239.i = getelementptr inbounds i32, ptr %dict_key_tags_base1238.i, i64 %71
  %dict_key_tag1240.i = load i32, ptr %dict_key_tag_ptr1239.i, align 4
  %value_tag_eq1241.i = icmp eq i32 %dict_key_tag1240.i, 0
  %value_eq1242.i = fcmp oeq double %dict_key_value1235.i, 3.000000e+00
  %runtime_eq1243.i = and i1 %value_eq1242.i, %value_tag_eq1241.i
  %dict_find_should_store1244.i = and i1 %dict_find_not_found_yet1230.i, %runtime_eq1243.i
  %dict_find_next_result1245.i = select i1 %dict_find_should_store1244.i, i32 %dict_find_next124729642968.i, i32 %dict_find_next_result124529652967.i
  %dict_find_next1247.i = or disjoint i32 %dict_find_next124729642968.i, 1
  %dict_find_not_found_yet1230.i.1 = icmp eq i32 %dict_find_next_result1245.i, -1
  %72 = sext i32 %dict_find_next1247.i to i64
  %dict_key_value_ptr1234.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1233.i, i64 %72
  %dict_key_value1235.i.1 = load double, ptr %dict_key_value_ptr1234.i.1, align 8
  %dict_key_tag_ptr1239.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1238.i, i64 %72
  %dict_key_tag1240.i.1 = load i32, ptr %dict_key_tag_ptr1239.i.1, align 4
  %value_tag_eq1241.i.1 = icmp eq i32 %dict_key_tag1240.i.1, 0
  %value_eq1242.i.1 = fcmp oeq double %dict_key_value1235.i.1, 3.000000e+00
  %runtime_eq1243.i.1 = and i1 %value_eq1242.i.1, %value_tag_eq1241.i.1
  %dict_find_should_store1244.i.1 = and i1 %dict_find_not_found_yet1230.i.1, %runtime_eq1243.i.1
  %dict_find_next_result1245.i.1 = select i1 %dict_find_should_store1244.i.1, i32 %dict_find_next1247.i, i32 %dict_find_next_result1245.i
  %dict_find_next1247.i.1 = add nuw i32 %dict_find_next124729642968.i, 2
  %niter52.next.1 = add i32 %niter52, 2
  %niter52.ncmp.1.not = icmp eq i32 %niter52.next.1, %unroll_iter51
  br i1 %niter52.ncmp.1.not, label %dict_find_after1225.i.loopexit.unr-lcssa, label %dict_find_body1224.i

dict_find_after1225.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1224.i, %dict_find_body1224.lr.ph.i
  %dict_find_next_result1245.i.lcssa.ph = phi i32 [ undef, %dict_find_body1224.lr.ph.i ], [ %dict_find_next_result1245.i.1, %dict_find_body1224.i ]
  %dict_find_next124729642968.i.unr = phi i32 [ 0, %dict_find_body1224.lr.ph.i ], [ %dict_find_next1247.i.1, %dict_find_body1224.i ]
  %dict_find_next_result124529652967.i.unr = phi i32 [ -1, %dict_find_body1224.lr.ph.i ], [ %dict_find_next_result1245.i.1, %dict_find_body1224.i ]
  %lcmp.mod49.not = icmp eq i32 %xtraiter48, 0
  br i1 %lcmp.mod49.not, label %dict_find_after1225.i, label %dict_find_body1224.i.epil

dict_find_body1224.i.epil:                        ; preds = %dict_find_after1225.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1230.i.epil = icmp eq i32 %dict_find_next_result124529652967.i.unr, -1
  %73 = sext i32 %dict_find_next124729642968.i.unr to i64
  %dict_key_value_ptr1234.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1233.i, i64 %73
  %dict_key_value1235.i.epil = load double, ptr %dict_key_value_ptr1234.i.epil, align 8
  %dict_key_tag_ptr1239.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1238.i, i64 %73
  %dict_key_tag1240.i.epil = load i32, ptr %dict_key_tag_ptr1239.i.epil, align 4
  %value_tag_eq1241.i.epil = icmp eq i32 %dict_key_tag1240.i.epil, 0
  %value_eq1242.i.epil = fcmp oeq double %dict_key_value1235.i.epil, 3.000000e+00
  %runtime_eq1243.i.epil = and i1 %value_eq1242.i.epil, %value_tag_eq1241.i.epil
  %dict_find_should_store1244.i.epil = and i1 %dict_find_not_found_yet1230.i.epil, %runtime_eq1243.i.epil
  %dict_find_next_result1245.i.epil = select i1 %dict_find_should_store1244.i.epil, i32 %dict_find_next124729642968.i.unr, i32 %dict_find_next_result124529652967.i.unr
  br label %dict_find_after1225.i

dict_find_after1225.i:                            ; preds = %dict_find_body1224.i.epil, %dict_find_after1225.i.loopexit.unr-lcssa, %print_after1051.i
  %dict_find_next_result12452965.lcssa.i = phi i32 [ -1, %print_after1051.i ], [ %dict_find_next_result1245.i.lcssa.ph, %dict_find_after1225.i.loopexit.unr-lcssa ], [ %dict_find_next_result1245.i.epil, %dict_find_body1224.i.epil ]
  %dict_values_slot_base1249.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1250.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1249.i, i64 %3
  %dict_values_base1251.i = load ptr, ptr %dict_values_slot1250.i, align 8
  %74 = sext i32 %dict_find_next_result12452965.lcssa.i to i64
  %dict_value_ptr1252.i = getelementptr inbounds double, ptr %dict_values_base1251.i, i64 %74
  %dict_value_tags_slot_base1253.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1254.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1253.i, i64 %3
  %dict_value_tags_base1255.i = load ptr, ptr %dict_value_tags_slot1254.i, align 8
  %dict_value_tag_ptr1256.i = getelementptr inbounds i32, ptr %dict_value_tags_base1255.i, i64 %74
  %dict_value1257.i = load double, ptr %dict_value_ptr1252.i, align 8
  %dict_value_tag1258.i = load i32, ptr %dict_value_tag_ptr1256.i, align 4
  switch i32 %dict_value_tag1258.i, label %print_number1275.i [
    i32 1, label %print_bool1269.i
    i32 5, label %print_list1271.i
    i32 7, label %print_tuple1272.i
    i32 6, label %print_dict1273.i
    i32 4, label %print_string1270.i
    i32 10, label %print_none1274.i
  ]

print_bool1269.i:                                 ; preds = %dict_find_after1225.i
  %bool_true1288.i = fcmp ueq double %dict_value1257.i, 0.000000e+00
  br i1 %bool_true1288.i, label %print_false1290.i, label %print_true1289.i

print_string1270.i:                               ; preds = %dict_find_after1225.i
  %string_id1293.i = fptoui double %dict_value1257.i to i32
  %string_ptrs_base1294.i = load ptr, ptr @pyib_string_ptrs, align 8
  %75 = sext i32 %string_id1293.i to i64
  %string_ptr_slot1295.i = getelementptr inbounds ptr, ptr %string_ptrs_base1294.i, i64 %75
  %string_ptr1296.i = load ptr, ptr %string_ptr_slot1295.i, align 8
  %puts2838.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1296.i)
  br label %print_after1276.i

print_list1271.i:                                 ; preds = %dict_find_after1225.i
  %putchar2846.i = tail call i32 @putchar(i32 91)
  %list_len_id1299.i = fptoui double %dict_value1257.i to i32
  %list_length_ptr_base1300.i = load ptr, ptr @pyib_list_lengths, align 8
  %76 = sext i32 %list_len_id1299.i to i64
  %list_length_ptr1301.i = getelementptr inbounds i32, ptr %list_length_ptr_base1300.i, i64 %76
  %list_len1302.i = load i32, ptr %list_length_ptr1301.i, align 4
  %print_list_keep_going13082975.not.i = icmp eq i32 %list_len1302.i, 0
  br i1 %print_list_keep_going13082975.not.i, label %print_list_after1306.i, label %print_list_value1312.peel.i

print_list_value1312.peel.i:                      ; preds = %print_list1271.i
  %list_value_base_slot_base1315.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1316.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1315.peel.i, i64 %76
  %list_value_base1317.peel.i = load ptr, ptr %list_value_base_slot1316.peel.i, align 8
  %list_value1323.peel.i = load double, ptr %list_value_base1317.peel.i, align 8
  %print_inline_number_call1325.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value1323.peel.i)
  %print_list_keep_going1308.peel.not.i = icmp eq i32 %list_len1302.i, 1
  br i1 %print_list_keep_going1308.peel.not.i, label %print_list_after1306.i, label %print_list_body1305.i

print_tuple1272.i:                                ; preds = %dict_find_after1225.i
  %putchar2842.i = tail call i32 @putchar(i32 40)
  %list_len_id1330.i = fptoui double %dict_value1257.i to i32
  %list_length_ptr_base1331.i = load ptr, ptr @pyib_list_lengths, align 8
  %77 = sext i32 %list_len_id1330.i to i64
  %list_length_ptr1332.i = getelementptr inbounds i32, ptr %list_length_ptr_base1331.i, i64 %77
  %list_len1333.i = load i32, ptr %list_length_ptr1332.i, align 4
  %cond3050.i = icmp eq i32 %list_len1333.i, 0
  br i1 %cond3050.i, label %print_tuple_close1360.i, label %print_list_value1343.peel.i

print_list_value1343.peel.i:                      ; preds = %print_tuple1272.i
  %list_value_base_slot_base1346.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1347.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1346.peel.i, i64 %77
  %list_value_base1348.peel.i = load ptr, ptr %list_value_base_slot1347.peel.i, align 8
  %list_value1354.peel.i = load double, ptr %list_value_base1348.peel.i, align 8
  %print_inline_number_call1356.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value1354.peel.i)
  %cond3051.i = icmp eq i32 %list_len1333.i, 1
  br i1 %cond3051.i, label %print_tuple_single_comma1359.i, label %print_list_body1336.i

print_dict1273.i:                                 ; preds = %dict_find_after1225.i
  %putchar2839.i = tail call i32 @putchar(i32 123)
  %dict_len_id1365.i = fptoui double %dict_value1257.i to i32
  %dict_length_ptr_base1366.i = load ptr, ptr @pyib_dict_lengths, align 8
  %78 = sext i32 %dict_len_id1365.i to i64
  %dict_length_ptr1367.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1366.i, i64 %78
  %dict_len1368.i = load i32, ptr %dict_length_ptr1367.i, align 4
  %print_dict_keep_going13752971.not.i = icmp eq i32 %dict_len1368.i, 0
  br i1 %print_dict_keep_going13752971.not.i, label %print_dict_after1373.i, label %print_dict_value1379.peel.i

print_dict_value1379.peel.i:                      ; preds = %print_dict1273.i
  %dict_key_values_slot_base1381.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1382.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1381.peel.i, i64 %78
  %dict_key_values_base1383.peel.i = load ptr, ptr %dict_key_values_slot1382.peel.i, align 8
  %print_dict_key1385.peel.i = load double, ptr %dict_key_values_base1383.peel.i, align 8
  %dict_values_slot_base1391.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1392.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1391.peel.i, i64 %78
  %dict_values_base1393.peel.i = load ptr, ptr %dict_values_slot1392.peel.i, align 8
  %print_dict_value1395.peel.i = load double, ptr %dict_values_base1393.peel.i, align 8
  %print_inline_number_call1401.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key1385.peel.i)
  %print_dict_colon1402.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call1403.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value1395.peel.i)
  %print_dict_keep_going1375.peel.not.i = icmp eq i32 %dict_len1368.i, 1
  br i1 %print_dict_keep_going1375.peel.not.i, label %print_dict_after1373.i, label %print_dict_body1372.i

print_none1274.i:                                 ; preds = %dict_find_after1225.i
  %puts2837.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.177)
  br label %print_after1276.i

print_number1275.i:                               ; preds = %dict_find_after1225.i
  %print_number_call1408.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value1257.i)
  br label %print_after1276.i

print_after1276.i:                                ; preds = %print_dict_after1373.i, %print_tuple_close1360.i, %print_list_after1306.i, %print_false1290.i, %print_true1289.i, %print_number1275.i, %print_none1274.i, %print_string1270.i
  %dict_length_ptr_base1432.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1433.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1432.i, i64 %3
  %dict_len1434.i = load i32, ptr %dict_length_ptr1433.i, align 4
  %len_f64.i = uitofp i32 %dict_len1434.i to double
  %print_number_call1584.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %len_f64.i)
  %putchar2851.i = tail call i32 @putchar(i32 123)
  %dict_length_ptr_base1704.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1705.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1704.i, i64 %3
  %dict_len1706.i = load i32, ptr %dict_length_ptr1705.i, align 4
  %print_dict_keep_going17132977.not.i = icmp eq i32 %dict_len1706.i, 0
  br i1 %print_dict_keep_going17132977.not.i, label %print_dict_after1711.i, label %print_dict_value1717.peel.i

print_dict_value1717.peel.i:                      ; preds = %print_after1276.i
  %dict_key_values_slot_base1719.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1720.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1719.peel.i, i64 %3
  %dict_key_values_base1721.peel.i = load ptr, ptr %dict_key_values_slot1720.peel.i, align 8
  %print_dict_key1723.peel.i = load double, ptr %dict_key_values_base1721.peel.i, align 8
  %dict_values_slot_base1729.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1730.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1729.peel.i, i64 %3
  %dict_values_base1731.peel.i = load ptr, ptr %dict_values_slot1730.peel.i, align 8
  %print_dict_value1733.peel.i = load double, ptr %dict_values_base1731.peel.i, align 8
  %print_inline_number_call1739.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key1723.peel.i)
  %print_dict_colon1740.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call1741.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value1733.peel.i)
  %print_dict_keep_going1713.peel.not.i = icmp eq i32 %dict_len1706.i, 1
  br i1 %print_dict_keep_going1713.peel.not.i, label %print_dict_after1711.i, label %print_dict_body1710.i

print_true1289.i:                                 ; preds = %print_bool1269.i
  %puts2850.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after1276.i

print_false1290.i:                                ; preds = %print_bool1269.i
  %puts2849.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.181)
  br label %print_after1276.i

print_list_body1305.i:                            ; preds = %print_list_value1312.peel.i, %print_list_body1305.i
  %storemerge28472976.i = phi i32 [ %print_list_next1327.i, %print_list_body1305.i ], [ 1, %print_list_value1312.peel.i ]
  %print_list_comma_call1313.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base1315.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1316.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1315.i, i64 %76
  %list_value_base1317.i = load ptr, ptr %list_value_base_slot1316.i, align 8
  %79 = sext i32 %storemerge28472976.i to i64
  %list_value_ptr1318.i = getelementptr inbounds double, ptr %list_value_base1317.i, i64 %79
  %list_value1323.i = load double, ptr %list_value_ptr1318.i, align 8
  %print_inline_number_call1325.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value1323.i)
  %print_list_next1327.i = add nuw i32 %storemerge28472976.i, 1
  %print_list_keep_going1308.i = icmp ult i32 %print_list_next1327.i, %list_len1302.i
  br i1 %print_list_keep_going1308.i, label %print_list_body1305.i, label %print_list_after1306.i, !llvm.loop !10

print_list_after1306.i:                           ; preds = %print_list_body1305.i, %print_list_value1312.peel.i, %print_list1271.i
  %puts2848.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.180)
  br label %print_after1276.i

print_list_body1336.i:                            ; preds = %print_list_value1343.peel.i, %print_list_body1336.i
  %storemerge28432974.i = phi i32 [ %print_list_next1358.i, %print_list_body1336.i ], [ 1, %print_list_value1343.peel.i ]
  %print_list_comma_call1344.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base1346.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1347.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1346.i, i64 %77
  %list_value_base1348.i = load ptr, ptr %list_value_base_slot1347.i, align 8
  %80 = sext i32 %storemerge28432974.i to i64
  %list_value_ptr1349.i = getelementptr inbounds double, ptr %list_value_base1348.i, i64 %80
  %list_value1354.i = load double, ptr %list_value_ptr1349.i, align 8
  %print_inline_number_call1356.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value1354.i)
  %print_list_next1358.i = add nuw i32 %storemerge28432974.i, 1
  %print_list_keep_going1339.i = icmp ult i32 %print_list_next1358.i, %list_len1333.i
  br i1 %print_list_keep_going1339.i, label %print_list_body1336.i, label %print_tuple_close1360.i, !llvm.loop !11

print_tuple_single_comma1359.i:                   ; preds = %print_list_value1343.peel.i
  %putchar2844.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1360.i

print_tuple_close1360.i:                          ; preds = %print_list_body1336.i, %print_tuple_single_comma1359.i, %print_tuple1272.i
  %puts2845.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.179)
  br label %print_after1276.i

print_dict_body1372.i:                            ; preds = %print_dict_value1379.peel.i, %print_dict_body1372.i
  %storemerge28402972.i = phi i32 [ %print_dict_next1405.i, %print_dict_body1372.i ], [ 1, %print_dict_value1379.peel.i ]
  %print_dict_comma_call1380.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %dict_key_values_slot_base1381.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1382.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1381.i, i64 %78
  %dict_key_values_base1383.i = load ptr, ptr %dict_key_values_slot1382.i, align 8
  %81 = sext i32 %storemerge28402972.i to i64
  %dict_key_value_ptr1384.i = getelementptr inbounds double, ptr %dict_key_values_base1383.i, i64 %81
  %print_dict_key1385.i = load double, ptr %dict_key_value_ptr1384.i, align 8
  %dict_values_slot_base1391.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1392.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1391.i, i64 %78
  %dict_values_base1393.i = load ptr, ptr %dict_values_slot1392.i, align 8
  %dict_value_ptr1394.i = getelementptr inbounds double, ptr %dict_values_base1393.i, i64 %81
  %print_dict_value1395.i = load double, ptr %dict_value_ptr1394.i, align 8
  %print_inline_number_call1401.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key1385.i)
  %print_dict_colon1402.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call1403.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value1395.i)
  %print_dict_next1405.i = add nuw i32 %storemerge28402972.i, 1
  %print_dict_keep_going1375.i = icmp ult i32 %print_dict_next1405.i, %dict_len1368.i
  br i1 %print_dict_keep_going1375.i, label %print_dict_body1372.i, label %print_dict_after1373.i, !llvm.loop !12

print_dict_after1373.i:                           ; preds = %print_dict_body1372.i, %print_dict_value1379.peel.i, %print_dict1273.i
  %puts2841.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.178)
  br label %print_after1276.i

print_dict_body1710.i:                            ; preds = %print_dict_value1717.peel.i, %print_dict_body1710.i
  %storemerge28522978.i = phi i32 [ %print_dict_next1743.i, %print_dict_body1710.i ], [ 1, %print_dict_value1717.peel.i ]
  %print_dict_comma_call1718.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %dict_key_values_slot_base1719.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1720.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1719.i, i64 %3
  %dict_key_values_base1721.i = load ptr, ptr %dict_key_values_slot1720.i, align 8
  %82 = sext i32 %storemerge28522978.i to i64
  %dict_key_value_ptr1722.i = getelementptr inbounds double, ptr %dict_key_values_base1721.i, i64 %82
  %print_dict_key1723.i = load double, ptr %dict_key_value_ptr1722.i, align 8
  %dict_values_slot_base1729.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1730.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1729.i, i64 %3
  %dict_values_base1731.i = load ptr, ptr %dict_values_slot1730.i, align 8
  %dict_value_ptr1732.i = getelementptr inbounds double, ptr %dict_values_base1731.i, i64 %82
  %print_dict_value1733.i = load double, ptr %dict_value_ptr1732.i, align 8
  %print_inline_number_call1739.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key1723.i)
  %print_dict_colon1740.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call1741.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value1733.i)
  %print_dict_next1743.i = add nuw i32 %storemerge28522978.i, 1
  %print_dict_keep_going1713.i = icmp ult i32 %print_dict_next1743.i, %dict_len1706.i
  br i1 %print_dict_keep_going1713.i, label %print_dict_body1710.i, label %print_dict_after1711.i, !llvm.loop !13

print_dict_after1711.i:                           ; preds = %print_dict_body1710.i, %print_dict_value1717.peel.i, %print_after1276.i
  %puts2853.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.178)
  %list_id1765.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1766.i = add i32 %list_id1765.i, 1
  store i32 %next_list_id1766.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1767.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1768.not.i = icmp ult i32 %list_id1765.i, %list_table_capacity1767.i
  br i1 %list_table_needs_growth1768.not.i, label %list_table_grow_after1770.i, label %list_table_grow1769.i

list_table_grow1769.i:                            ; preds = %print_dict_after1711.i
  %list_table_is_empty1771.i = icmp eq i32 %list_table_capacity1767.i, 0
  %list_table_doubled1772.i = shl i32 %list_table_capacity1767.i, 1
  %list_table_new_capacity1773.i = select i1 %list_table_is_empty1771.i, i32 256, i32 %list_table_doubled1772.i
  %list_table_ptr_bytes1774.i = shl i32 %list_table_new_capacity1773.i, 3
  %list_table_i32_bytes1775.i = shl i32 %list_table_new_capacity1773.i, 2
  %list_table_old1776.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1777.i = tail call ptr @realloc(ptr %list_table_old1776.i, i32 %list_table_ptr_bytes1774.i)
  store ptr %list_table_new1777.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1778.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1779.i = tail call ptr @realloc(ptr %list_table_old1778.i, i32 %list_table_ptr_bytes1774.i)
  store ptr %list_table_new1779.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1780.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1781.i = tail call ptr @realloc(ptr %list_table_old1780.i, i32 %list_table_i32_bytes1775.i)
  store ptr %list_table_new1781.i, ptr @pyib_list_lengths, align 8
  %list_table_old1782.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1783.i = tail call ptr @realloc(ptr %list_table_old1782.i, i32 %list_table_i32_bytes1775.i)
  store ptr %list_table_new1783.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1773.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1770.i

list_table_grow_after1770.i:                      ; preds = %list_table_grow1769.i, %print_dict_after1711.i
  %list_length_ptr_base1784.i = load ptr, ptr @pyib_list_lengths, align 8
  %83 = sext i32 %list_id1765.i to i64
  %list_length_ptr1785.i = getelementptr inbounds i32, ptr %list_length_ptr_base1784.i, i64 %83
  store i32 0, ptr %list_length_ptr1785.i, align 4
  %list_capacity_ptr_base1786.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1787.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1786.i, i64 %83
  store i32 8, ptr %list_capacity_ptr1787.i, align 4
  %list_values_alloc1788.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1789.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1790.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1791.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1790.i, i64 %83
  %list_tag_base_slot_base1792.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1793.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1792.i, i64 %83
  store ptr %list_values_alloc1788.i, ptr %list_value_base_slot1791.i, align 8
  store ptr %list_tags_alloc1789.i, ptr %list_tag_base_slot1793.i, align 8
  %list_length_ptr_base1796.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1797.i = getelementptr inbounds i32, ptr %list_length_ptr_base1796.i, i64 %83
  %list_len1798.i = load i32, ptr %list_length_ptr1797.i, align 4
  %list_capacity_ptr_base1800.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1801.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1800.i, i64 %83
  %list_capacity1802.i = load i32, ptr %list_capacity_ptr1801.i, align 4
  %list_needs_growth1803.not.i = icmp ult i32 %list_len1798.i, %list_capacity1802.i
  br i1 %list_needs_growth1803.not.i, label %list_grow_after1805.i, label %list_grow1804.i

list_grow1804.i:                                  ; preds = %list_table_grow_after1770.i
  %list_capacity_doubled1806.i = shl i32 %list_capacity1802.i, 1
  %list_required_capacity1807.i = add i32 %list_len1798.i, 1
  %list_new_capacity1809.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1806.i, i32 %list_required_capacity1807.i)
  %list_value_bytes1810.i = shl i32 %list_new_capacity1809.i, 3
  %list_tag_bytes1811.i = shl i32 %list_new_capacity1809.i, 2
  %old_list_values1816.i = load ptr, ptr %list_value_base_slot1791.i, align 8
  %new_list_values1818.i = tail call ptr @realloc(ptr %old_list_values1816.i, i32 %list_value_bytes1810.i)
  %new_list_tags1819.i = tail call ptr @realloc(ptr %list_tags_alloc1789.i, i32 %list_tag_bytes1811.i)
  store ptr %new_list_values1818.i, ptr %list_value_base_slot1791.i, align 8
  store ptr %new_list_tags1819.i, ptr %list_tag_base_slot1793.i, align 8
  store i32 %list_new_capacity1809.i, ptr %list_capacity_ptr1801.i, align 4
  br label %list_grow_after1805.i

list_grow_after1805.i:                            ; preds = %list_grow1804.i, %list_table_grow_after1770.i
  %list_value_base_slot_base1821.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1822.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1821.i, i64 %83
  %list_value_base1823.i = load ptr, ptr %list_value_base_slot1822.i, align 8
  %84 = sext i32 %list_len1798.i to i64
  %list_value_ptr1824.i = getelementptr inbounds double, ptr %list_value_base1823.i, i64 %84
  %list_tag_base_slot_base1825.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1826.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1825.i, i64 %83
  %list_tag_base1827.i = load ptr, ptr %list_tag_base_slot1826.i, align 8
  %list_tag_ptr1828.i = getelementptr inbounds i32, ptr %list_tag_base1827.i, i64 %84
  store double 0.000000e+00, ptr %list_value_ptr1824.i, align 8
  store i32 4, ptr %list_tag_ptr1828.i, align 4
  %list_len_inc1829.i = add i32 %list_len1798.i, 1
  store i32 %list_len_inc1829.i, ptr %list_length_ptr1797.i, align 4
  %list_length_ptr_base1831.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1832.i = getelementptr inbounds i32, ptr %list_length_ptr_base1831.i, i64 %83
  %list_len1833.i = load i32, ptr %list_length_ptr1832.i, align 4
  %list_capacity_ptr_base1835.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1836.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1835.i, i64 %83
  %list_capacity1837.i = load i32, ptr %list_capacity_ptr1836.i, align 4
  %list_needs_growth1838.not.i = icmp ult i32 %list_len1833.i, %list_capacity1837.i
  br i1 %list_needs_growth1838.not.i, label %list_grow_after1840.i, label %list_grow1839.i

list_grow1839.i:                                  ; preds = %list_grow_after1805.i
  %list_capacity_doubled1841.i = shl i32 %list_capacity1837.i, 1
  %list_required_capacity1842.i = add i32 %list_len1833.i, 1
  %list_new_capacity1844.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1841.i, i32 %list_required_capacity1842.i)
  %list_value_bytes1845.i = shl i32 %list_new_capacity1844.i, 3
  %list_tag_bytes1846.i = shl i32 %list_new_capacity1844.i, 2
  %old_list_values1851.i = load ptr, ptr %list_value_base_slot1822.i, align 8
  %old_list_tags1852.i = load ptr, ptr %list_tag_base_slot1826.i, align 8
  %new_list_values1853.i = tail call ptr @realloc(ptr %old_list_values1851.i, i32 %list_value_bytes1845.i)
  %new_list_tags1854.i = tail call ptr @realloc(ptr %old_list_tags1852.i, i32 %list_tag_bytes1846.i)
  store ptr %new_list_values1853.i, ptr %list_value_base_slot1822.i, align 8
  store ptr %new_list_tags1854.i, ptr %list_tag_base_slot1826.i, align 8
  store i32 %list_new_capacity1844.i, ptr %list_capacity_ptr1836.i, align 4
  br label %list_grow_after1840.i

list_grow_after1840.i:                            ; preds = %list_grow1839.i, %list_grow_after1805.i
  %list_value_base_slot_base1856.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1857.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1856.i, i64 %83
  %list_value_base1858.i = load ptr, ptr %list_value_base_slot1857.i, align 8
  %85 = sext i32 %list_len1833.i to i64
  %list_value_ptr1859.i = getelementptr inbounds double, ptr %list_value_base1858.i, i64 %85
  %list_tag_base_slot_base1860.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1861.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1860.i, i64 %83
  %list_tag_base1862.i = load ptr, ptr %list_tag_base_slot1861.i, align 8
  %list_tag_ptr1863.i = getelementptr inbounds i32, ptr %list_tag_base1862.i, i64 %85
  store double 1.000000e+00, ptr %list_value_ptr1859.i, align 8
  store i32 4, ptr %list_tag_ptr1863.i, align 4
  %list_len_inc1864.i = add i32 %list_len1833.i, 1
  store i32 %list_len_inc1864.i, ptr %list_length_ptr1832.i, align 4
  %dict_id1887.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id1888.i = add i32 %dict_id1887.i, 1
  store i32 %next_dict_id1888.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity1889.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth1890.not.i = icmp ult i32 %dict_id1887.i, %dict_table_capacity1889.i
  br i1 %dict_table_needs_growth1890.not.i, label %dict_table_grow_after1892.i, label %dict_table_grow1891.i

dict_table_grow1891.i:                            ; preds = %list_grow_after1840.i
  %dict_table_is_empty1893.i = icmp eq i32 %dict_table_capacity1889.i, 0
  %dict_table_doubled1894.i = shl i32 %dict_table_capacity1889.i, 1
  %dict_table_new_capacity1895.i = select i1 %dict_table_is_empty1893.i, i32 256, i32 %dict_table_doubled1894.i
  %dict_table_ptr_bytes1896.i = shl i32 %dict_table_new_capacity1895.i, 3
  %dict_table_i32_bytes1897.i = shl i32 %dict_table_new_capacity1895.i, 2
  %dict_table_old1898.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new1899.i = tail call ptr @realloc(ptr %dict_table_old1898.i, i32 %dict_table_ptr_bytes1896.i)
  store ptr %dict_table_new1899.i, ptr @pyib_dict_key_values, align 8
  %dict_table_old1900.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1901.i = tail call ptr @realloc(ptr %dict_table_old1900.i, i32 %dict_table_ptr_bytes1896.i)
  store ptr %dict_table_new1901.i, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1902.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1903.i = tail call ptr @realloc(ptr %dict_table_old1902.i, i32 %dict_table_ptr_bytes1896.i)
  store ptr %dict_table_new1903.i, ptr @pyib_dict_values, align 8
  %dict_table_old1904.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1905.i = tail call ptr @realloc(ptr %dict_table_old1904.i, i32 %dict_table_ptr_bytes1896.i)
  store ptr %dict_table_new1905.i, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1906.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1907.i = tail call ptr @realloc(ptr %dict_table_old1906.i, i32 %dict_table_i32_bytes1897.i)
  store ptr %dict_table_new1907.i, ptr @pyib_dict_lengths, align 8
  %dict_table_old1908.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1909.i = tail call ptr @realloc(ptr %dict_table_old1908.i, i32 %dict_table_i32_bytes1897.i)
  store ptr %dict_table_new1909.i, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity1895.i, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after1892.i

dict_table_grow_after1892.i:                      ; preds = %dict_table_grow1891.i, %list_grow_after1840.i
  %dict_length_ptr_base1910.i = load ptr, ptr @pyib_dict_lengths, align 8
  %86 = sext i32 %dict_id1887.i to i64
  %dict_length_ptr1911.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1910.i, i64 %86
  store i32 0, ptr %dict_length_ptr1911.i, align 4
  %dict_capacity_ptr_base1912.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1913.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1912.i, i64 %86
  store i32 8, ptr %dict_capacity_ptr1913.i, align 4
  %dict_key_values_alloc1914.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc1915.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc1916.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc1917.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1918.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1919.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1918.i, i64 %86
  store ptr %dict_key_values_alloc1914.i, ptr %dict_key_values_slot1919.i, align 8
  %dict_key_tags_slot_base1920.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1921.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1920.i, i64 %86
  store ptr %dict_key_tags_alloc1915.i, ptr %dict_key_tags_slot1921.i, align 8
  %dict_values_slot_base1922.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1923.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1922.i, i64 %86
  store ptr %dict_values_alloc1916.i, ptr %dict_values_slot1923.i, align 8
  %dict_value_tags_slot_base1924.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1925.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1924.i, i64 %86
  store ptr %dict_value_tags_alloc1917.i, ptr %dict_value_tags_slot1925.i, align 8
  %list_value_base_slot_base1928.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1929.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1928.i, i64 %83
  %list_value_base1930.i = load ptr, ptr %list_value_base_slot1929.i, align 8
  %list_tag_base_slot_base1932.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1933.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1932.i, i64 %83
  %list_tag_base1934.i = load ptr, ptr %list_tag_base_slot1933.i, align 8
  %list_value1936.i = load double, ptr %list_value_base1930.i, align 8
  %list_tag1937.i = load i32, ptr %list_tag_base1934.i, align 4
  %dict_length_ptr_base1939.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1940.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1939.i, i64 %86
  %dict_len1941.i = load i32, ptr %dict_length_ptr1940.i, align 4
  %dict_find_keep_going19482981.not.i = icmp eq i32 %dict_len1941.i, 0
  br i1 %dict_find_keep_going19482981.not.i, label %dict_find_after1946.i, label %dict_find_body1945.lr.ph.i

dict_find_body1945.lr.ph.i:                       ; preds = %dict_table_grow_after1892.i
  %dict_key_values_base1954.i = load ptr, ptr %dict_key_values_slot1919.i, align 8
  %dict_key_tags_base1959.i = load ptr, ptr %dict_key_tags_slot1921.i, align 8
  %xtraiter53 = and i32 %dict_len1941.i, 1
  %87 = icmp eq i32 %dict_len1941.i, 1
  br i1 %87, label %dict_find_after1946.i.loopexit.unr-lcssa, label %dict_find_body1945.lr.ph.i.new

dict_find_body1945.lr.ph.i.new:                   ; preds = %dict_find_body1945.lr.ph.i
  %unroll_iter56 = and i32 %dict_len1941.i, -2
  br label %dict_find_body1945.i

dict_find_body1945.i:                             ; preds = %dict_find_body1945.i, %dict_find_body1945.lr.ph.i.new
  %dict_find_next196829792983.i = phi i32 [ 0, %dict_find_body1945.lr.ph.i.new ], [ %dict_find_next1968.i.1, %dict_find_body1945.i ]
  %dict_find_next_result196629802982.i = phi i32 [ -1, %dict_find_body1945.lr.ph.i.new ], [ %dict_find_next_result1966.i.1, %dict_find_body1945.i ]
  %niter57 = phi i32 [ 0, %dict_find_body1945.lr.ph.i.new ], [ %niter57.next.1, %dict_find_body1945.i ]
  %dict_find_not_found_yet1951.i = icmp eq i32 %dict_find_next_result196629802982.i, -1
  %88 = sext i32 %dict_find_next196829792983.i to i64
  %dict_key_value_ptr1955.i = getelementptr inbounds double, ptr %dict_key_values_base1954.i, i64 %88
  %dict_key_value1956.i = load double, ptr %dict_key_value_ptr1955.i, align 8
  %dict_key_tag_ptr1960.i = getelementptr inbounds i32, ptr %dict_key_tags_base1959.i, i64 %88
  %dict_key_tag1961.i = load i32, ptr %dict_key_tag_ptr1960.i, align 4
  %value_tag_eq1962.i = icmp eq i32 %dict_key_tag1961.i, %list_tag1937.i
  %value_eq1963.i = fcmp oeq double %dict_key_value1956.i, %list_value1936.i
  %runtime_eq1964.i = and i1 %value_eq1963.i, %value_tag_eq1962.i
  %dict_find_should_store1965.i = and i1 %dict_find_not_found_yet1951.i, %runtime_eq1964.i
  %dict_find_next_result1966.i = select i1 %dict_find_should_store1965.i, i32 %dict_find_next196829792983.i, i32 %dict_find_next_result196629802982.i
  %dict_find_next1968.i = or disjoint i32 %dict_find_next196829792983.i, 1
  %dict_find_not_found_yet1951.i.1 = icmp eq i32 %dict_find_next_result1966.i, -1
  %89 = sext i32 %dict_find_next1968.i to i64
  %dict_key_value_ptr1955.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1954.i, i64 %89
  %dict_key_value1956.i.1 = load double, ptr %dict_key_value_ptr1955.i.1, align 8
  %dict_key_tag_ptr1960.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1959.i, i64 %89
  %dict_key_tag1961.i.1 = load i32, ptr %dict_key_tag_ptr1960.i.1, align 4
  %value_tag_eq1962.i.1 = icmp eq i32 %dict_key_tag1961.i.1, %list_tag1937.i
  %value_eq1963.i.1 = fcmp oeq double %dict_key_value1956.i.1, %list_value1936.i
  %runtime_eq1964.i.1 = and i1 %value_eq1963.i.1, %value_tag_eq1962.i.1
  %dict_find_should_store1965.i.1 = and i1 %dict_find_not_found_yet1951.i.1, %runtime_eq1964.i.1
  %dict_find_next_result1966.i.1 = select i1 %dict_find_should_store1965.i.1, i32 %dict_find_next1968.i, i32 %dict_find_next_result1966.i
  %dict_find_next1968.i.1 = add nuw i32 %dict_find_next196829792983.i, 2
  %niter57.next.1 = add i32 %niter57, 2
  %niter57.ncmp.1.not = icmp eq i32 %niter57.next.1, %unroll_iter56
  br i1 %niter57.ncmp.1.not, label %dict_find_after1946.i.loopexit.unr-lcssa, label %dict_find_body1945.i

dict_find_after1946.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1945.i, %dict_find_body1945.lr.ph.i
  %dict_find_next_result1966.i.lcssa.ph = phi i32 [ undef, %dict_find_body1945.lr.ph.i ], [ %dict_find_next_result1966.i.1, %dict_find_body1945.i ]
  %dict_find_next196829792983.i.unr = phi i32 [ 0, %dict_find_body1945.lr.ph.i ], [ %dict_find_next1968.i.1, %dict_find_body1945.i ]
  %dict_find_next_result196629802982.i.unr = phi i32 [ -1, %dict_find_body1945.lr.ph.i ], [ %dict_find_next_result1966.i.1, %dict_find_body1945.i ]
  %lcmp.mod54.not = icmp eq i32 %xtraiter53, 0
  br i1 %lcmp.mod54.not, label %dict_find_after1946.i, label %dict_find_body1945.i.epil

dict_find_body1945.i.epil:                        ; preds = %dict_find_after1946.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1951.i.epil = icmp eq i32 %dict_find_next_result196629802982.i.unr, -1
  %90 = sext i32 %dict_find_next196829792983.i.unr to i64
  %dict_key_value_ptr1955.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1954.i, i64 %90
  %dict_key_value1956.i.epil = load double, ptr %dict_key_value_ptr1955.i.epil, align 8
  %dict_key_tag_ptr1960.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1959.i, i64 %90
  %dict_key_tag1961.i.epil = load i32, ptr %dict_key_tag_ptr1960.i.epil, align 4
  %value_tag_eq1962.i.epil = icmp eq i32 %dict_key_tag1961.i.epil, %list_tag1937.i
  %value_eq1963.i.epil = fcmp oeq double %dict_key_value1956.i.epil, %list_value1936.i
  %runtime_eq1964.i.epil = and i1 %value_eq1963.i.epil, %value_tag_eq1962.i.epil
  %dict_find_should_store1965.i.epil = and i1 %dict_find_not_found_yet1951.i.epil, %runtime_eq1964.i.epil
  %dict_find_next_result1966.i.epil = select i1 %dict_find_should_store1965.i.epil, i32 %dict_find_next196829792983.i.unr, i32 %dict_find_next_result196629802982.i.unr
  br label %dict_find_after1946.i

dict_find_after1946.i:                            ; preds = %dict_find_body1945.i.epil, %dict_find_after1946.i.loopexit.unr-lcssa, %dict_table_grow_after1892.i
  %dict_find_next_result19662980.lcssa.i = phi i32 [ -1, %dict_table_grow_after1892.i ], [ %dict_find_next_result1966.i.lcssa.ph, %dict_find_after1946.i.loopexit.unr-lcssa ], [ %dict_find_next_result1966.i.epil, %dict_find_body1945.i.epil ]
  %dict_not_found1970.i = icmp eq i32 %dict_find_next_result19662980.lcssa.i, -1
  %dict_capacity_ptr_base1971.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1972.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1971.i, i64 %86
  %dict_capacity1973.i = load i32, ptr %dict_capacity_ptr1972.i, align 4
  %dict_needs_growth1974.not.i = icmp ult i32 %dict_len1941.i, %dict_capacity1973.i
  br i1 %dict_needs_growth1974.not.i, label %dict_grow_after1976.i, label %dict_grow1975.i

dict_grow1975.i:                                  ; preds = %dict_find_after1946.i
  %dict_capacity_doubled1977.i = shl i32 %dict_capacity1973.i, 1
  %dict_value_bytes1978.i = shl i32 %dict_capacity1973.i, 4
  %dict_tag_bytes1979.i = shl i32 %dict_capacity1973.i, 3
  %dict_key_values1988.i = load ptr, ptr %dict_key_values_slot1919.i, align 8
  %dict_key_values1989.i = tail call ptr @realloc(ptr %dict_key_values1988.i, i32 %dict_value_bytes1978.i)
  store ptr %dict_key_values1989.i, ptr %dict_key_values_slot1919.i, align 8
  %dict_key_tags1990.i = load ptr, ptr %dict_key_tags_slot1921.i, align 8
  %dict_key_tags1991.i = tail call ptr @realloc(ptr %dict_key_tags1990.i, i32 %dict_tag_bytes1979.i)
  store ptr %dict_key_tags1991.i, ptr %dict_key_tags_slot1921.i, align 8
  %dict_values1992.i = load ptr, ptr %dict_values_slot1923.i, align 8
  %dict_values1993.i = tail call ptr @realloc(ptr %dict_values1992.i, i32 %dict_value_bytes1978.i)
  store ptr %dict_values1993.i, ptr %dict_values_slot1923.i, align 8
  %dict_value_tags1994.i = load ptr, ptr %dict_value_tags_slot1925.i, align 8
  %dict_value_tags1995.i = tail call ptr @realloc(ptr %dict_value_tags1994.i, i32 %dict_tag_bytes1979.i)
  store ptr %dict_value_tags1995.i, ptr %dict_value_tags_slot1925.i, align 8
  store i32 %dict_capacity_doubled1977.i, ptr %dict_capacity_ptr1972.i, align 4
  br label %dict_grow_after1976.i

dict_grow_after1976.i:                            ; preds = %dict_grow1975.i, %dict_find_after1946.i
  %dict_store_index1996.i = select i1 %dict_not_found1970.i, i32 %dict_len1941.i, i32 %dict_find_next_result19662980.lcssa.i
  %dict_key_values_slot_base1997.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1998.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1997.i, i64 %86
  %dict_key_values_base1999.i = load ptr, ptr %dict_key_values_slot1998.i, align 8
  %91 = sext i32 %dict_store_index1996.i to i64
  %dict_key_value_ptr2000.i = getelementptr inbounds double, ptr %dict_key_values_base1999.i, i64 %91
  store double %list_value1936.i, ptr %dict_key_value_ptr2000.i, align 8
  %dict_key_tags_slot_base2001.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2002.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2001.i, i64 %86
  %dict_key_tags_base2003.i = load ptr, ptr %dict_key_tags_slot2002.i, align 8
  %dict_key_tag_ptr2004.i = getelementptr inbounds i32, ptr %dict_key_tags_base2003.i, i64 %91
  store i32 %list_tag1937.i, ptr %dict_key_tag_ptr2004.i, align 4
  %dict_values_slot_base2005.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2006.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2005.i, i64 %86
  %dict_values_base2007.i = load ptr, ptr %dict_values_slot2006.i, align 8
  %dict_value_ptr2008.i = getelementptr inbounds double, ptr %dict_values_base2007.i, i64 %91
  store double 4.000000e+00, ptr %dict_value_ptr2008.i, align 8
  %dict_value_tags_slot_base2009.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2010.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2009.i, i64 %86
  %dict_value_tags_base2011.i = load ptr, ptr %dict_value_tags_slot2010.i, align 8
  %dict_value_tag_ptr2012.i = getelementptr inbounds i32, ptr %dict_value_tags_base2011.i, i64 %91
  store i32 0, ptr %dict_value_tag_ptr2012.i, align 4
  %dict_len_inc2013.i = zext i1 %dict_not_found1970.i to i32
  %dict_next_len2014.i = add i32 %dict_len1941.i, %dict_len_inc2013.i
  store i32 %dict_next_len2014.i, ptr %dict_length_ptr1940.i, align 4
  %list_value_base_slot_base2016.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2017.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2016.i, i64 %83
  %list_value_base2018.i = load ptr, ptr %list_value_base_slot2017.i, align 8
  %list_value_ptr2019.i = getelementptr inbounds double, ptr %list_value_base2018.i, i64 1
  %list_tag_base_slot_base2020.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2021.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2020.i, i64 %83
  %list_tag_base2022.i = load ptr, ptr %list_tag_base_slot2021.i, align 8
  %list_tag_ptr2023.i = getelementptr inbounds i32, ptr %list_tag_base2022.i, i64 1
  %list_value2024.i = load double, ptr %list_value_ptr2019.i, align 8
  %list_tag2025.i = load i32, ptr %list_tag_ptr2023.i, align 4
  %dict_length_ptr_base2027.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2028.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2027.i, i64 %86
  %dict_len2029.i = load i32, ptr %dict_length_ptr2028.i, align 4
  %dict_find_keep_going20362988.not.i = icmp eq i32 %dict_len2029.i, 0
  br i1 %dict_find_keep_going20362988.not.i, label %dict_find_after2034.i, label %dict_find_body2033.lr.ph.i

dict_find_body2033.lr.ph.i:                       ; preds = %dict_grow_after1976.i
  %dict_key_values_base2042.i = load ptr, ptr %dict_key_values_slot1998.i, align 8
  %dict_key_tags_base2047.i = load ptr, ptr %dict_key_tags_slot2002.i, align 8
  %xtraiter58 = and i32 %dict_len2029.i, 1
  %92 = icmp eq i32 %dict_len2029.i, 1
  br i1 %92, label %dict_find_after2034.i.loopexit.unr-lcssa, label %dict_find_body2033.lr.ph.i.new

dict_find_body2033.lr.ph.i.new:                   ; preds = %dict_find_body2033.lr.ph.i
  %unroll_iter61 = and i32 %dict_len2029.i, -2
  br label %dict_find_body2033.i

dict_find_body2033.i:                             ; preds = %dict_find_body2033.i, %dict_find_body2033.lr.ph.i.new
  %dict_find_next205629862990.i = phi i32 [ 0, %dict_find_body2033.lr.ph.i.new ], [ %dict_find_next2056.i.1, %dict_find_body2033.i ]
  %dict_find_next_result205429872989.i = phi i32 [ -1, %dict_find_body2033.lr.ph.i.new ], [ %dict_find_next_result2054.i.1, %dict_find_body2033.i ]
  %niter62 = phi i32 [ 0, %dict_find_body2033.lr.ph.i.new ], [ %niter62.next.1, %dict_find_body2033.i ]
  %dict_find_not_found_yet2039.i = icmp eq i32 %dict_find_next_result205429872989.i, -1
  %93 = sext i32 %dict_find_next205629862990.i to i64
  %dict_key_value_ptr2043.i = getelementptr inbounds double, ptr %dict_key_values_base2042.i, i64 %93
  %dict_key_value2044.i = load double, ptr %dict_key_value_ptr2043.i, align 8
  %dict_key_tag_ptr2048.i = getelementptr inbounds i32, ptr %dict_key_tags_base2047.i, i64 %93
  %dict_key_tag2049.i = load i32, ptr %dict_key_tag_ptr2048.i, align 4
  %value_tag_eq2050.i = icmp eq i32 %dict_key_tag2049.i, %list_tag2025.i
  %value_eq2051.i = fcmp oeq double %dict_key_value2044.i, %list_value2024.i
  %runtime_eq2052.i = and i1 %value_eq2051.i, %value_tag_eq2050.i
  %dict_find_should_store2053.i = and i1 %dict_find_not_found_yet2039.i, %runtime_eq2052.i
  %dict_find_next_result2054.i = select i1 %dict_find_should_store2053.i, i32 %dict_find_next205629862990.i, i32 %dict_find_next_result205429872989.i
  %dict_find_next2056.i = or disjoint i32 %dict_find_next205629862990.i, 1
  %dict_find_not_found_yet2039.i.1 = icmp eq i32 %dict_find_next_result2054.i, -1
  %94 = sext i32 %dict_find_next2056.i to i64
  %dict_key_value_ptr2043.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2042.i, i64 %94
  %dict_key_value2044.i.1 = load double, ptr %dict_key_value_ptr2043.i.1, align 8
  %dict_key_tag_ptr2048.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2047.i, i64 %94
  %dict_key_tag2049.i.1 = load i32, ptr %dict_key_tag_ptr2048.i.1, align 4
  %value_tag_eq2050.i.1 = icmp eq i32 %dict_key_tag2049.i.1, %list_tag2025.i
  %value_eq2051.i.1 = fcmp oeq double %dict_key_value2044.i.1, %list_value2024.i
  %runtime_eq2052.i.1 = and i1 %value_eq2051.i.1, %value_tag_eq2050.i.1
  %dict_find_should_store2053.i.1 = and i1 %dict_find_not_found_yet2039.i.1, %runtime_eq2052.i.1
  %dict_find_next_result2054.i.1 = select i1 %dict_find_should_store2053.i.1, i32 %dict_find_next2056.i, i32 %dict_find_next_result2054.i
  %dict_find_next2056.i.1 = add nuw i32 %dict_find_next205629862990.i, 2
  %niter62.next.1 = add i32 %niter62, 2
  %niter62.ncmp.1.not = icmp eq i32 %niter62.next.1, %unroll_iter61
  br i1 %niter62.ncmp.1.not, label %dict_find_after2034.i.loopexit.unr-lcssa, label %dict_find_body2033.i

dict_find_after2034.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2033.i, %dict_find_body2033.lr.ph.i
  %dict_find_next_result2054.i.lcssa.ph = phi i32 [ undef, %dict_find_body2033.lr.ph.i ], [ %dict_find_next_result2054.i.1, %dict_find_body2033.i ]
  %dict_find_next205629862990.i.unr = phi i32 [ 0, %dict_find_body2033.lr.ph.i ], [ %dict_find_next2056.i.1, %dict_find_body2033.i ]
  %dict_find_next_result205429872989.i.unr = phi i32 [ -1, %dict_find_body2033.lr.ph.i ], [ %dict_find_next_result2054.i.1, %dict_find_body2033.i ]
  %lcmp.mod59.not = icmp eq i32 %xtraiter58, 0
  br i1 %lcmp.mod59.not, label %dict_find_after2034.i, label %dict_find_body2033.i.epil

dict_find_body2033.i.epil:                        ; preds = %dict_find_after2034.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2039.i.epil = icmp eq i32 %dict_find_next_result205429872989.i.unr, -1
  %95 = sext i32 %dict_find_next205629862990.i.unr to i64
  %dict_key_value_ptr2043.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2042.i, i64 %95
  %dict_key_value2044.i.epil = load double, ptr %dict_key_value_ptr2043.i.epil, align 8
  %dict_key_tag_ptr2048.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2047.i, i64 %95
  %dict_key_tag2049.i.epil = load i32, ptr %dict_key_tag_ptr2048.i.epil, align 4
  %value_tag_eq2050.i.epil = icmp eq i32 %dict_key_tag2049.i.epil, %list_tag2025.i
  %value_eq2051.i.epil = fcmp oeq double %dict_key_value2044.i.epil, %list_value2024.i
  %runtime_eq2052.i.epil = and i1 %value_eq2051.i.epil, %value_tag_eq2050.i.epil
  %dict_find_should_store2053.i.epil = and i1 %dict_find_not_found_yet2039.i.epil, %runtime_eq2052.i.epil
  %dict_find_next_result2054.i.epil = select i1 %dict_find_should_store2053.i.epil, i32 %dict_find_next205629862990.i.unr, i32 %dict_find_next_result205429872989.i.unr
  br label %dict_find_after2034.i

dict_find_after2034.i:                            ; preds = %dict_find_body2033.i.epil, %dict_find_after2034.i.loopexit.unr-lcssa, %dict_grow_after1976.i
  %dict_find_next_result20542987.lcssa.i = phi i32 [ -1, %dict_grow_after1976.i ], [ %dict_find_next_result2054.i.lcssa.ph, %dict_find_after2034.i.loopexit.unr-lcssa ], [ %dict_find_next_result2054.i.epil, %dict_find_body2033.i.epil ]
  %dict_not_found2058.i = icmp eq i32 %dict_find_next_result20542987.lcssa.i, -1
  %dict_capacity_ptr_base2059.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2060.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2059.i, i64 %86
  %dict_capacity2061.i = load i32, ptr %dict_capacity_ptr2060.i, align 4
  %dict_needs_growth2062.not.i = icmp ult i32 %dict_len2029.i, %dict_capacity2061.i
  br i1 %dict_needs_growth2062.not.i, label %dict_grow_after2064.i, label %dict_grow2063.i

dict_grow2063.i:                                  ; preds = %dict_find_after2034.i
  %dict_capacity_doubled2065.i = shl i32 %dict_capacity2061.i, 1
  %dict_value_bytes2066.i = shl i32 %dict_capacity2061.i, 4
  %dict_tag_bytes2067.i = shl i32 %dict_capacity2061.i, 3
  %dict_key_values2076.i = load ptr, ptr %dict_key_values_slot1998.i, align 8
  %dict_key_values2077.i = tail call ptr @realloc(ptr %dict_key_values2076.i, i32 %dict_value_bytes2066.i)
  store ptr %dict_key_values2077.i, ptr %dict_key_values_slot1998.i, align 8
  %dict_key_tags2078.i = load ptr, ptr %dict_key_tags_slot2002.i, align 8
  %dict_key_tags2079.i = tail call ptr @realloc(ptr %dict_key_tags2078.i, i32 %dict_tag_bytes2067.i)
  store ptr %dict_key_tags2079.i, ptr %dict_key_tags_slot2002.i, align 8
  %dict_values2080.i = load ptr, ptr %dict_values_slot2006.i, align 8
  %dict_values2081.i = tail call ptr @realloc(ptr %dict_values2080.i, i32 %dict_value_bytes2066.i)
  store ptr %dict_values2081.i, ptr %dict_values_slot2006.i, align 8
  %dict_value_tags2082.i = load ptr, ptr %dict_value_tags_slot2010.i, align 8
  %dict_value_tags2083.i = tail call ptr @realloc(ptr %dict_value_tags2082.i, i32 %dict_tag_bytes2067.i)
  store ptr %dict_value_tags2083.i, ptr %dict_value_tags_slot2010.i, align 8
  store i32 %dict_capacity_doubled2065.i, ptr %dict_capacity_ptr2060.i, align 4
  br label %dict_grow_after2064.i

dict_grow_after2064.i:                            ; preds = %dict_grow2063.i, %dict_find_after2034.i
  %dict_store_index2084.i = select i1 %dict_not_found2058.i, i32 %dict_len2029.i, i32 %dict_find_next_result20542987.lcssa.i
  %dict_key_values_slot_base2085.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2086.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2085.i, i64 %86
  %dict_key_values_base2087.i = load ptr, ptr %dict_key_values_slot2086.i, align 8
  %96 = sext i32 %dict_store_index2084.i to i64
  %dict_key_value_ptr2088.i = getelementptr inbounds double, ptr %dict_key_values_base2087.i, i64 %96
  store double %list_value2024.i, ptr %dict_key_value_ptr2088.i, align 8
  %dict_key_tags_slot_base2089.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2090.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2089.i, i64 %86
  %dict_key_tags_base2091.i = load ptr, ptr %dict_key_tags_slot2090.i, align 8
  %dict_key_tag_ptr2092.i = getelementptr inbounds i32, ptr %dict_key_tags_base2091.i, i64 %96
  store i32 %list_tag2025.i, ptr %dict_key_tag_ptr2092.i, align 4
  %dict_values_slot_base2093.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2094.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2093.i, i64 %86
  %dict_values_base2095.i = load ptr, ptr %dict_values_slot2094.i, align 8
  %dict_value_ptr2096.i = getelementptr inbounds double, ptr %dict_values_base2095.i, i64 %96
  store double 5.000000e+00, ptr %dict_value_ptr2096.i, align 8
  %dict_value_tags_slot_base2097.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2098.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2097.i, i64 %86
  %dict_value_tags_base2099.i = load ptr, ptr %dict_value_tags_slot2098.i, align 8
  %dict_value_tag_ptr2100.i = getelementptr inbounds i32, ptr %dict_value_tags_base2099.i, i64 %96
  store i32 0, ptr %dict_value_tag_ptr2100.i, align 4
  %dict_len_inc2101.i = zext i1 %dict_not_found2058.i to i32
  %dict_next_len2102.i = add i32 %dict_len2029.i, %dict_len_inc2101.i
  store i32 %dict_next_len2102.i, ptr %dict_length_ptr2028.i, align 4
  %dict_length_ptr_base2137.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2138.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2137.i, i64 %86
  %dict_len2139.i = load i32, ptr %dict_length_ptr2138.i, align 4
  %dict_find_keep_going21462995.not.i = icmp eq i32 %dict_len2139.i, 0
  br i1 %dict_find_keep_going21462995.not.i, label %dict_find_after2144.i, label %dict_find_body2143.lr.ph.i

dict_find_body2143.lr.ph.i:                       ; preds = %dict_grow_after2064.i
  %dict_key_values_base2152.i = load ptr, ptr %dict_key_values_slot2086.i, align 8
  %dict_key_tags_base2157.i = load ptr, ptr %dict_key_tags_slot2090.i, align 8
  %xtraiter63 = and i32 %dict_len2139.i, 1
  %97 = icmp eq i32 %dict_len2139.i, 1
  br i1 %97, label %dict_find_after2144.i.loopexit.unr-lcssa, label %dict_find_body2143.lr.ph.i.new

dict_find_body2143.lr.ph.i.new:                   ; preds = %dict_find_body2143.lr.ph.i
  %unroll_iter66 = and i32 %dict_len2139.i, -2
  br label %dict_find_body2143.i

dict_find_body2143.i:                             ; preds = %dict_find_body2143.i, %dict_find_body2143.lr.ph.i.new
  %dict_find_next216629932997.i = phi i32 [ 0, %dict_find_body2143.lr.ph.i.new ], [ %dict_find_next2166.i.1, %dict_find_body2143.i ]
  %dict_find_next_result216429942996.i = phi i32 [ -1, %dict_find_body2143.lr.ph.i.new ], [ %dict_find_next_result2164.i.1, %dict_find_body2143.i ]
  %niter67 = phi i32 [ 0, %dict_find_body2143.lr.ph.i.new ], [ %niter67.next.1, %dict_find_body2143.i ]
  %dict_find_not_found_yet2149.i = icmp eq i32 %dict_find_next_result216429942996.i, -1
  %98 = sext i32 %dict_find_next216629932997.i to i64
  %dict_key_value_ptr2153.i = getelementptr inbounds double, ptr %dict_key_values_base2152.i, i64 %98
  %dict_key_value2154.i = load double, ptr %dict_key_value_ptr2153.i, align 8
  %dict_key_tag_ptr2158.i = getelementptr inbounds i32, ptr %dict_key_tags_base2157.i, i64 %98
  %dict_key_tag2159.i = load i32, ptr %dict_key_tag_ptr2158.i, align 4
  %value_tag_eq2160.i = icmp eq i32 %dict_key_tag2159.i, 4
  %value_eq2161.i = fcmp oeq double %dict_key_value2154.i, 0.000000e+00
  %runtime_eq2162.i = and i1 %value_eq2161.i, %value_tag_eq2160.i
  %dict_find_should_store2163.i = and i1 %dict_find_not_found_yet2149.i, %runtime_eq2162.i
  %dict_find_next_result2164.i = select i1 %dict_find_should_store2163.i, i32 %dict_find_next216629932997.i, i32 %dict_find_next_result216429942996.i
  %dict_find_next2166.i = or disjoint i32 %dict_find_next216629932997.i, 1
  %dict_find_not_found_yet2149.i.1 = icmp eq i32 %dict_find_next_result2164.i, -1
  %99 = sext i32 %dict_find_next2166.i to i64
  %dict_key_value_ptr2153.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2152.i, i64 %99
  %dict_key_value2154.i.1 = load double, ptr %dict_key_value_ptr2153.i.1, align 8
  %dict_key_tag_ptr2158.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2157.i, i64 %99
  %dict_key_tag2159.i.1 = load i32, ptr %dict_key_tag_ptr2158.i.1, align 4
  %value_tag_eq2160.i.1 = icmp eq i32 %dict_key_tag2159.i.1, 4
  %value_eq2161.i.1 = fcmp oeq double %dict_key_value2154.i.1, 0.000000e+00
  %runtime_eq2162.i.1 = and i1 %value_eq2161.i.1, %value_tag_eq2160.i.1
  %dict_find_should_store2163.i.1 = and i1 %dict_find_not_found_yet2149.i.1, %runtime_eq2162.i.1
  %dict_find_next_result2164.i.1 = select i1 %dict_find_should_store2163.i.1, i32 %dict_find_next2166.i, i32 %dict_find_next_result2164.i
  %dict_find_next2166.i.1 = add nuw i32 %dict_find_next216629932997.i, 2
  %niter67.next.1 = add i32 %niter67, 2
  %niter67.ncmp.1.not = icmp eq i32 %niter67.next.1, %unroll_iter66
  br i1 %niter67.ncmp.1.not, label %dict_find_after2144.i.loopexit.unr-lcssa, label %dict_find_body2143.i

dict_find_after2144.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2143.i, %dict_find_body2143.lr.ph.i
  %dict_find_next_result2164.i.lcssa.ph = phi i32 [ undef, %dict_find_body2143.lr.ph.i ], [ %dict_find_next_result2164.i.1, %dict_find_body2143.i ]
  %dict_find_next216629932997.i.unr = phi i32 [ 0, %dict_find_body2143.lr.ph.i ], [ %dict_find_next2166.i.1, %dict_find_body2143.i ]
  %dict_find_next_result216429942996.i.unr = phi i32 [ -1, %dict_find_body2143.lr.ph.i ], [ %dict_find_next_result2164.i.1, %dict_find_body2143.i ]
  %lcmp.mod64.not = icmp eq i32 %xtraiter63, 0
  br i1 %lcmp.mod64.not, label %dict_find_after2144.i, label %dict_find_body2143.i.epil

dict_find_body2143.i.epil:                        ; preds = %dict_find_after2144.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2149.i.epil = icmp eq i32 %dict_find_next_result216429942996.i.unr, -1
  %100 = sext i32 %dict_find_next216629932997.i.unr to i64
  %dict_key_value_ptr2153.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2152.i, i64 %100
  %dict_key_value2154.i.epil = load double, ptr %dict_key_value_ptr2153.i.epil, align 8
  %dict_key_tag_ptr2158.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2157.i, i64 %100
  %dict_key_tag2159.i.epil = load i32, ptr %dict_key_tag_ptr2158.i.epil, align 4
  %value_tag_eq2160.i.epil = icmp eq i32 %dict_key_tag2159.i.epil, 4
  %value_eq2161.i.epil = fcmp oeq double %dict_key_value2154.i.epil, 0.000000e+00
  %runtime_eq2162.i.epil = and i1 %value_eq2161.i.epil, %value_tag_eq2160.i.epil
  %dict_find_should_store2163.i.epil = and i1 %dict_find_not_found_yet2149.i.epil, %runtime_eq2162.i.epil
  %dict_find_next_result2164.i.epil = select i1 %dict_find_should_store2163.i.epil, i32 %dict_find_next216629932997.i.unr, i32 %dict_find_next_result216429942996.i.unr
  br label %dict_find_after2144.i

dict_find_after2144.i:                            ; preds = %dict_find_body2143.i.epil, %dict_find_after2144.i.loopexit.unr-lcssa, %dict_grow_after2064.i
  %dict_find_next_result21642994.lcssa.i = phi i32 [ -1, %dict_grow_after2064.i ], [ %dict_find_next_result2164.i.lcssa.ph, %dict_find_after2144.i.loopexit.unr-lcssa ], [ %dict_find_next_result2164.i.epil, %dict_find_body2143.i.epil ]
  %dict_values_base2170.i = load ptr, ptr %dict_values_slot2094.i, align 8
  %101 = sext i32 %dict_find_next_result21642994.lcssa.i to i64
  %dict_value_ptr2171.i = getelementptr inbounds double, ptr %dict_values_base2170.i, i64 %101
  %dict_value_tags_base2174.i = load ptr, ptr %dict_value_tags_slot2098.i, align 8
  %dict_value_tag_ptr2175.i = getelementptr inbounds i32, ptr %dict_value_tags_base2174.i, i64 %101
  %dict_value2176.i = load double, ptr %dict_value_ptr2171.i, align 8
  %dict_value_tag2177.i = load i32, ptr %dict_value_tag_ptr2175.i, align 4
  switch i32 %dict_value_tag2177.i, label %print_number2194.i [
    i32 1, label %print_bool2188.i
    i32 5, label %print_list2190.i
    i32 7, label %print_tuple2191.i
    i32 6, label %print_dict2192.i
    i32 4, label %print_string2189.i
    i32 10, label %print_none2193.i
  ]

print_bool2188.i:                                 ; preds = %dict_find_after2144.i
  %bool_true2207.i = fcmp ueq double %dict_value2176.i, 0.000000e+00
  br i1 %bool_true2207.i, label %print_false2209.i, label %print_true2208.i

print_string2189.i:                               ; preds = %dict_find_after2144.i
  %string_id2212.i = fptoui double %dict_value2176.i to i32
  %string_ptrs_base2213.i = load ptr, ptr @pyib_string_ptrs, align 8
  %102 = sext i32 %string_id2212.i to i64
  %string_ptr_slot2214.i = getelementptr inbounds ptr, ptr %string_ptrs_base2213.i, i64 %102
  %string_ptr2215.i = load ptr, ptr %string_ptr_slot2214.i, align 8
  %puts2855.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2215.i)
  br label %print_after2195.i

print_list2190.i:                                 ; preds = %dict_find_after2144.i
  %putchar2863.i = tail call i32 @putchar(i32 91)
  %list_len_id2218.i = fptoui double %dict_value2176.i to i32
  %list_length_ptr_base2219.i = load ptr, ptr @pyib_list_lengths, align 8
  %103 = sext i32 %list_len_id2218.i to i64
  %list_length_ptr2220.i = getelementptr inbounds i32, ptr %list_length_ptr_base2219.i, i64 %103
  %list_len2221.i = load i32, ptr %list_length_ptr2220.i, align 4
  %print_list_keep_going22273004.not.i = icmp eq i32 %list_len2221.i, 0
  br i1 %print_list_keep_going22273004.not.i, label %print_list_after2225.i, label %print_list_value2231.peel.i

print_list_value2231.peel.i:                      ; preds = %print_list2190.i
  %list_value_base_slot_base2234.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2235.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2234.peel.i, i64 %103
  %list_value_base2236.peel.i = load ptr, ptr %list_value_base_slot2235.peel.i, align 8
  %list_value2242.peel.i = load double, ptr %list_value_base2236.peel.i, align 8
  %print_inline_number_call2244.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value2242.peel.i)
  %print_list_keep_going2227.peel.not.i = icmp eq i32 %list_len2221.i, 1
  br i1 %print_list_keep_going2227.peel.not.i, label %print_list_after2225.i, label %print_list_body2224.i

print_tuple2191.i:                                ; preds = %dict_find_after2144.i
  %putchar2859.i = tail call i32 @putchar(i32 40)
  %list_len_id2249.i = fptoui double %dict_value2176.i to i32
  %list_length_ptr_base2250.i = load ptr, ptr @pyib_list_lengths, align 8
  %104 = sext i32 %list_len_id2249.i to i64
  %list_length_ptr2251.i = getelementptr inbounds i32, ptr %list_length_ptr_base2250.i, i64 %104
  %list_len2252.i = load i32, ptr %list_length_ptr2251.i, align 4
  %cond3052.i = icmp eq i32 %list_len2252.i, 0
  br i1 %cond3052.i, label %print_tuple_close2279.i, label %print_list_value2262.peel.i

print_list_value2262.peel.i:                      ; preds = %print_tuple2191.i
  %list_value_base_slot_base2265.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2266.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2265.peel.i, i64 %104
  %list_value_base2267.peel.i = load ptr, ptr %list_value_base_slot2266.peel.i, align 8
  %list_value2273.peel.i = load double, ptr %list_value_base2267.peel.i, align 8
  %print_inline_number_call2275.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value2273.peel.i)
  %cond3053.i = icmp eq i32 %list_len2252.i, 1
  br i1 %cond3053.i, label %print_tuple_single_comma2278.i, label %print_list_body2255.i

print_dict2192.i:                                 ; preds = %dict_find_after2144.i
  %putchar2856.i = tail call i32 @putchar(i32 123)
  %dict_len_id2284.i = fptoui double %dict_value2176.i to i32
  %dict_length_ptr_base2285.i = load ptr, ptr @pyib_dict_lengths, align 8
  %105 = sext i32 %dict_len_id2284.i to i64
  %dict_length_ptr2286.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2285.i, i64 %105
  %dict_len2287.i = load i32, ptr %dict_length_ptr2286.i, align 4
  %print_dict_keep_going22943000.not.i = icmp eq i32 %dict_len2287.i, 0
  br i1 %print_dict_keep_going22943000.not.i, label %print_dict_after2292.i, label %print_dict_value2298.peel.i

print_dict_value2298.peel.i:                      ; preds = %print_dict2192.i
  %dict_key_values_slot_base2300.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2301.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2300.peel.i, i64 %105
  %dict_key_values_base2302.peel.i = load ptr, ptr %dict_key_values_slot2301.peel.i, align 8
  %print_dict_key2304.peel.i = load double, ptr %dict_key_values_base2302.peel.i, align 8
  %dict_values_slot_base2310.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2311.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2310.peel.i, i64 %105
  %dict_values_base2312.peel.i = load ptr, ptr %dict_values_slot2311.peel.i, align 8
  %print_dict_value2314.peel.i = load double, ptr %dict_values_base2312.peel.i, align 8
  %print_inline_number_call2320.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key2304.peel.i)
  %print_dict_colon2321.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call2322.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value2314.peel.i)
  %print_dict_keep_going2294.peel.not.i = icmp eq i32 %dict_len2287.i, 1
  br i1 %print_dict_keep_going2294.peel.not.i, label %print_dict_after2292.i, label %print_dict_body2291.i

print_none2193.i:                                 ; preds = %dict_find_after2144.i
  %puts2854.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.177)
  br label %print_after2195.i

print_number2194.i:                               ; preds = %dict_find_after2144.i
  %print_number_call2327.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value2176.i)
  br label %print_after2195.i

print_after2195.i:                                ; preds = %print_dict_after2292.i, %print_tuple_close2279.i, %print_list_after2225.i, %print_false2209.i, %print_true2208.i, %print_number2194.i, %print_none2193.i, %print_string2189.i
  %dict_length_ptr_base2371.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2372.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2371.i, i64 %86
  %dict_len2373.i = load i32, ptr %dict_length_ptr2372.i, align 4
  %dict_find_keep_going23803008.not.i = icmp eq i32 %dict_len2373.i, 0
  br i1 %dict_find_keep_going23803008.not.i, label %dict_find_after2378.i, label %dict_find_body2377.lr.ph.i

dict_find_body2377.lr.ph.i:                       ; preds = %print_after2195.i
  %dict_key_values_slot_base2384.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2385.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2384.i, i64 %86
  %dict_key_values_base2386.i = load ptr, ptr %dict_key_values_slot2385.i, align 8
  %dict_key_tags_slot_base2389.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2390.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2389.i, i64 %86
  %dict_key_tags_base2391.i = load ptr, ptr %dict_key_tags_slot2390.i, align 8
  %xtraiter68 = and i32 %dict_len2373.i, 1
  %106 = icmp eq i32 %dict_len2373.i, 1
  br i1 %106, label %dict_find_after2378.i.loopexit.unr-lcssa, label %dict_find_body2377.lr.ph.i.new

dict_find_body2377.lr.ph.i.new:                   ; preds = %dict_find_body2377.lr.ph.i
  %unroll_iter71 = and i32 %dict_len2373.i, -2
  br label %dict_find_body2377.i

print_true2208.i:                                 ; preds = %print_bool2188.i
  %puts2867.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after2195.i

print_false2209.i:                                ; preds = %print_bool2188.i
  %puts2866.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.181)
  br label %print_after2195.i

print_list_body2224.i:                            ; preds = %print_list_value2231.peel.i, %print_list_body2224.i
  %storemerge28643005.i = phi i32 [ %print_list_next2246.i, %print_list_body2224.i ], [ 1, %print_list_value2231.peel.i ]
  %print_list_comma_call2232.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base2234.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2235.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2234.i, i64 %103
  %list_value_base2236.i = load ptr, ptr %list_value_base_slot2235.i, align 8
  %107 = sext i32 %storemerge28643005.i to i64
  %list_value_ptr2237.i = getelementptr inbounds double, ptr %list_value_base2236.i, i64 %107
  %list_value2242.i = load double, ptr %list_value_ptr2237.i, align 8
  %print_inline_number_call2244.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value2242.i)
  %print_list_next2246.i = add nuw i32 %storemerge28643005.i, 1
  %print_list_keep_going2227.i = icmp ult i32 %print_list_next2246.i, %list_len2221.i
  br i1 %print_list_keep_going2227.i, label %print_list_body2224.i, label %print_list_after2225.i, !llvm.loop !14

print_list_after2225.i:                           ; preds = %print_list_body2224.i, %print_list_value2231.peel.i, %print_list2190.i
  %puts2865.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.180)
  br label %print_after2195.i

print_list_body2255.i:                            ; preds = %print_list_value2262.peel.i, %print_list_body2255.i
  %storemerge28603003.i = phi i32 [ %print_list_next2277.i, %print_list_body2255.i ], [ 1, %print_list_value2262.peel.i ]
  %print_list_comma_call2263.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base2265.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2266.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2265.i, i64 %104
  %list_value_base2267.i = load ptr, ptr %list_value_base_slot2266.i, align 8
  %108 = sext i32 %storemerge28603003.i to i64
  %list_value_ptr2268.i = getelementptr inbounds double, ptr %list_value_base2267.i, i64 %108
  %list_value2273.i = load double, ptr %list_value_ptr2268.i, align 8
  %print_inline_number_call2275.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value2273.i)
  %print_list_next2277.i = add nuw i32 %storemerge28603003.i, 1
  %print_list_keep_going2258.i = icmp ult i32 %print_list_next2277.i, %list_len2252.i
  br i1 %print_list_keep_going2258.i, label %print_list_body2255.i, label %print_tuple_close2279.i, !llvm.loop !15

print_tuple_single_comma2278.i:                   ; preds = %print_list_value2262.peel.i
  %putchar2861.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2279.i

print_tuple_close2279.i:                          ; preds = %print_list_body2255.i, %print_tuple_single_comma2278.i, %print_tuple2191.i
  %puts2862.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.179)
  br label %print_after2195.i

print_dict_body2291.i:                            ; preds = %print_dict_value2298.peel.i, %print_dict_body2291.i
  %storemerge28573001.i = phi i32 [ %print_dict_next2324.i, %print_dict_body2291.i ], [ 1, %print_dict_value2298.peel.i ]
  %print_dict_comma_call2299.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %dict_key_values_slot_base2300.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2301.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2300.i, i64 %105
  %dict_key_values_base2302.i = load ptr, ptr %dict_key_values_slot2301.i, align 8
  %109 = sext i32 %storemerge28573001.i to i64
  %dict_key_value_ptr2303.i = getelementptr inbounds double, ptr %dict_key_values_base2302.i, i64 %109
  %print_dict_key2304.i = load double, ptr %dict_key_value_ptr2303.i, align 8
  %dict_values_slot_base2310.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2311.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2310.i, i64 %105
  %dict_values_base2312.i = load ptr, ptr %dict_values_slot2311.i, align 8
  %dict_value_ptr2313.i = getelementptr inbounds double, ptr %dict_values_base2312.i, i64 %109
  %print_dict_value2314.i = load double, ptr %dict_value_ptr2313.i, align 8
  %print_inline_number_call2320.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key2304.i)
  %print_dict_colon2321.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call2322.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value2314.i)
  %print_dict_next2324.i = add nuw i32 %storemerge28573001.i, 1
  %print_dict_keep_going2294.i = icmp ult i32 %print_dict_next2324.i, %dict_len2287.i
  br i1 %print_dict_keep_going2294.i, label %print_dict_body2291.i, label %print_dict_after2292.i, !llvm.loop !16

print_dict_after2292.i:                           ; preds = %print_dict_body2291.i, %print_dict_value2298.peel.i, %print_dict2192.i
  %puts2858.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.178)
  br label %print_after2195.i

dict_find_body2377.i:                             ; preds = %dict_find_body2377.i, %dict_find_body2377.lr.ph.i.new
  %dict_find_next240030063010.i = phi i32 [ 0, %dict_find_body2377.lr.ph.i.new ], [ %dict_find_next2400.i.1, %dict_find_body2377.i ]
  %dict_find_next_result239830073009.i = phi i32 [ -1, %dict_find_body2377.lr.ph.i.new ], [ %dict_find_next_result2398.i.1, %dict_find_body2377.i ]
  %niter72 = phi i32 [ 0, %dict_find_body2377.lr.ph.i.new ], [ %niter72.next.1, %dict_find_body2377.i ]
  %dict_find_not_found_yet2383.i = icmp eq i32 %dict_find_next_result239830073009.i, -1
  %110 = sext i32 %dict_find_next240030063010.i to i64
  %dict_key_value_ptr2387.i = getelementptr inbounds double, ptr %dict_key_values_base2386.i, i64 %110
  %dict_key_value2388.i = load double, ptr %dict_key_value_ptr2387.i, align 8
  %dict_key_tag_ptr2392.i = getelementptr inbounds i32, ptr %dict_key_tags_base2391.i, i64 %110
  %dict_key_tag2393.i = load i32, ptr %dict_key_tag_ptr2392.i, align 4
  %value_tag_eq2394.i = icmp eq i32 %dict_key_tag2393.i, 4
  %value_eq2395.i = fcmp oeq double %dict_key_value2388.i, 1.000000e+00
  %runtime_eq2396.i = and i1 %value_eq2395.i, %value_tag_eq2394.i
  %dict_find_should_store2397.i = and i1 %dict_find_not_found_yet2383.i, %runtime_eq2396.i
  %dict_find_next_result2398.i = select i1 %dict_find_should_store2397.i, i32 %dict_find_next240030063010.i, i32 %dict_find_next_result239830073009.i
  %dict_find_next2400.i = or disjoint i32 %dict_find_next240030063010.i, 1
  %dict_find_not_found_yet2383.i.1 = icmp eq i32 %dict_find_next_result2398.i, -1
  %111 = sext i32 %dict_find_next2400.i to i64
  %dict_key_value_ptr2387.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2386.i, i64 %111
  %dict_key_value2388.i.1 = load double, ptr %dict_key_value_ptr2387.i.1, align 8
  %dict_key_tag_ptr2392.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2391.i, i64 %111
  %dict_key_tag2393.i.1 = load i32, ptr %dict_key_tag_ptr2392.i.1, align 4
  %value_tag_eq2394.i.1 = icmp eq i32 %dict_key_tag2393.i.1, 4
  %value_eq2395.i.1 = fcmp oeq double %dict_key_value2388.i.1, 1.000000e+00
  %runtime_eq2396.i.1 = and i1 %value_eq2395.i.1, %value_tag_eq2394.i.1
  %dict_find_should_store2397.i.1 = and i1 %dict_find_not_found_yet2383.i.1, %runtime_eq2396.i.1
  %dict_find_next_result2398.i.1 = select i1 %dict_find_should_store2397.i.1, i32 %dict_find_next2400.i, i32 %dict_find_next_result2398.i
  %dict_find_next2400.i.1 = add nuw i32 %dict_find_next240030063010.i, 2
  %niter72.next.1 = add i32 %niter72, 2
  %niter72.ncmp.1.not = icmp eq i32 %niter72.next.1, %unroll_iter71
  br i1 %niter72.ncmp.1.not, label %dict_find_after2378.i.loopexit.unr-lcssa, label %dict_find_body2377.i

dict_find_after2378.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2377.i, %dict_find_body2377.lr.ph.i
  %dict_find_next_result2398.i.lcssa.ph = phi i32 [ undef, %dict_find_body2377.lr.ph.i ], [ %dict_find_next_result2398.i.1, %dict_find_body2377.i ]
  %dict_find_next240030063010.i.unr = phi i32 [ 0, %dict_find_body2377.lr.ph.i ], [ %dict_find_next2400.i.1, %dict_find_body2377.i ]
  %dict_find_next_result239830073009.i.unr = phi i32 [ -1, %dict_find_body2377.lr.ph.i ], [ %dict_find_next_result2398.i.1, %dict_find_body2377.i ]
  %lcmp.mod69.not = icmp eq i32 %xtraiter68, 0
  br i1 %lcmp.mod69.not, label %dict_find_after2378.i, label %dict_find_body2377.i.epil

dict_find_body2377.i.epil:                        ; preds = %dict_find_after2378.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2383.i.epil = icmp eq i32 %dict_find_next_result239830073009.i.unr, -1
  %112 = sext i32 %dict_find_next240030063010.i.unr to i64
  %dict_key_value_ptr2387.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2386.i, i64 %112
  %dict_key_value2388.i.epil = load double, ptr %dict_key_value_ptr2387.i.epil, align 8
  %dict_key_tag_ptr2392.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2391.i, i64 %112
  %dict_key_tag2393.i.epil = load i32, ptr %dict_key_tag_ptr2392.i.epil, align 4
  %value_tag_eq2394.i.epil = icmp eq i32 %dict_key_tag2393.i.epil, 4
  %value_eq2395.i.epil = fcmp oeq double %dict_key_value2388.i.epil, 1.000000e+00
  %runtime_eq2396.i.epil = and i1 %value_eq2395.i.epil, %value_tag_eq2394.i.epil
  %dict_find_should_store2397.i.epil = and i1 %dict_find_not_found_yet2383.i.epil, %runtime_eq2396.i.epil
  %dict_find_next_result2398.i.epil = select i1 %dict_find_should_store2397.i.epil, i32 %dict_find_next240030063010.i.unr, i32 %dict_find_next_result239830073009.i.unr
  br label %dict_find_after2378.i

dict_find_after2378.i:                            ; preds = %dict_find_body2377.i.epil, %dict_find_after2378.i.loopexit.unr-lcssa, %print_after2195.i
  %dict_find_next_result23983007.lcssa.i = phi i32 [ -1, %print_after2195.i ], [ %dict_find_next_result2398.i.lcssa.ph, %dict_find_after2378.i.loopexit.unr-lcssa ], [ %dict_find_next_result2398.i.epil, %dict_find_body2377.i.epil ]
  %dict_not_found2402.i = icmp eq i32 %dict_find_next_result23983007.lcssa.i, -1
  %dict_capacity_ptr_base2403.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2404.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2403.i, i64 %86
  %dict_capacity2405.i = load i32, ptr %dict_capacity_ptr2404.i, align 4
  %dict_needs_growth2406.not.i = icmp ult i32 %dict_len2373.i, %dict_capacity2405.i
  br i1 %dict_needs_growth2406.not.i, label %dict_grow_after2408.i, label %dict_grow2407.i

dict_grow2407.i:                                  ; preds = %dict_find_after2378.i
  %dict_capacity_doubled2409.i = shl i32 %dict_capacity2405.i, 1
  %dict_value_bytes2410.i = shl i32 %dict_capacity2405.i, 4
  %dict_tag_bytes2411.i = shl i32 %dict_capacity2405.i, 3
  %dict_key_values_slot_base2412.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2413.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2412.i, i64 %86
  %dict_key_tags_slot_base2414.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2415.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2414.i, i64 %86
  %dict_values_slot_base2416.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2417.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2416.i, i64 %86
  %dict_value_tags_slot_base2418.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2419.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2418.i, i64 %86
  %dict_key_values2420.i = load ptr, ptr %dict_key_values_slot2413.i, align 8
  %dict_key_values2421.i = tail call ptr @realloc(ptr %dict_key_values2420.i, i32 %dict_value_bytes2410.i)
  store ptr %dict_key_values2421.i, ptr %dict_key_values_slot2413.i, align 8
  %dict_key_tags2422.i = load ptr, ptr %dict_key_tags_slot2415.i, align 8
  %dict_key_tags2423.i = tail call ptr @realloc(ptr %dict_key_tags2422.i, i32 %dict_tag_bytes2411.i)
  store ptr %dict_key_tags2423.i, ptr %dict_key_tags_slot2415.i, align 8
  %dict_values2424.i = load ptr, ptr %dict_values_slot2417.i, align 8
  %dict_values2425.i = tail call ptr @realloc(ptr %dict_values2424.i, i32 %dict_value_bytes2410.i)
  store ptr %dict_values2425.i, ptr %dict_values_slot2417.i, align 8
  %dict_value_tags2426.i = load ptr, ptr %dict_value_tags_slot2419.i, align 8
  %dict_value_tags2427.i = tail call ptr @realloc(ptr %dict_value_tags2426.i, i32 %dict_tag_bytes2411.i)
  store ptr %dict_value_tags2427.i, ptr %dict_value_tags_slot2419.i, align 8
  store i32 %dict_capacity_doubled2409.i, ptr %dict_capacity_ptr2404.i, align 4
  br label %dict_grow_after2408.i

dict_grow_after2408.i:                            ; preds = %dict_grow2407.i, %dict_find_after2378.i
  %dict_store_index2428.i = select i1 %dict_not_found2402.i, i32 %dict_len2373.i, i32 %dict_find_next_result23983007.lcssa.i
  %dict_key_values_slot_base2429.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2430.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2429.i, i64 %86
  %dict_key_values_base2431.i = load ptr, ptr %dict_key_values_slot2430.i, align 8
  %113 = sext i32 %dict_store_index2428.i to i64
  %dict_key_value_ptr2432.i = getelementptr inbounds double, ptr %dict_key_values_base2431.i, i64 %113
  store double 1.000000e+00, ptr %dict_key_value_ptr2432.i, align 8
  %dict_key_tags_slot_base2433.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2434.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2433.i, i64 %86
  %dict_key_tags_base2435.i = load ptr, ptr %dict_key_tags_slot2434.i, align 8
  %dict_key_tag_ptr2436.i = getelementptr inbounds i32, ptr %dict_key_tags_base2435.i, i64 %113
  store i32 4, ptr %dict_key_tag_ptr2436.i, align 4
  %dict_values_slot_base2437.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2438.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2437.i, i64 %86
  %dict_values_base2439.i = load ptr, ptr %dict_values_slot2438.i, align 8
  %dict_value_ptr2440.i = getelementptr inbounds double, ptr %dict_values_base2439.i, i64 %113
  store double 8.000000e+00, ptr %dict_value_ptr2440.i, align 8
  %dict_value_tags_slot_base2441.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2442.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2441.i, i64 %86
  %dict_value_tags_base2443.i = load ptr, ptr %dict_value_tags_slot2442.i, align 8
  %dict_value_tag_ptr2444.i = getelementptr inbounds i32, ptr %dict_value_tags_base2443.i, i64 %113
  store i32 0, ptr %dict_value_tag_ptr2444.i, align 4
  %dict_len_inc2445.i = zext i1 %dict_not_found2402.i to i32
  %dict_next_len2446.i = add i32 %dict_len2373.i, %dict_len_inc2445.i
  store i32 %dict_next_len2446.i, ptr %dict_length_ptr2372.i, align 4
  %dict_length_ptr_base2471.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2472.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2471.i, i64 %86
  %dict_len2473.i = load i32, ptr %dict_length_ptr2472.i, align 4
  %dict_find_keep_going24803015.not.i = icmp eq i32 %dict_len2473.i, 0
  br i1 %dict_find_keep_going24803015.not.i, label %dict_find_after2478.i, label %dict_find_body2477.lr.ph.i

dict_find_body2477.lr.ph.i:                       ; preds = %dict_grow_after2408.i
  %dict_key_values_base2486.i = load ptr, ptr %dict_key_values_slot2430.i, align 8
  %dict_key_tags_base2491.i = load ptr, ptr %dict_key_tags_slot2434.i, align 8
  %xtraiter73 = and i32 %dict_len2473.i, 1
  %114 = icmp eq i32 %dict_len2473.i, 1
  br i1 %114, label %dict_find_after2478.i.loopexit.unr-lcssa, label %dict_find_body2477.lr.ph.i.new

dict_find_body2477.lr.ph.i.new:                   ; preds = %dict_find_body2477.lr.ph.i
  %unroll_iter76 = and i32 %dict_len2473.i, -2
  br label %dict_find_body2477.i

dict_find_body2477.i:                             ; preds = %dict_find_body2477.i, %dict_find_body2477.lr.ph.i.new
  %dict_find_next250030133017.i = phi i32 [ 0, %dict_find_body2477.lr.ph.i.new ], [ %dict_find_next2500.i.1, %dict_find_body2477.i ]
  %dict_find_next_result249830143016.i = phi i32 [ -1, %dict_find_body2477.lr.ph.i.new ], [ %dict_find_next_result2498.i.1, %dict_find_body2477.i ]
  %niter77 = phi i32 [ 0, %dict_find_body2477.lr.ph.i.new ], [ %niter77.next.1, %dict_find_body2477.i ]
  %dict_find_not_found_yet2483.i = icmp eq i32 %dict_find_next_result249830143016.i, -1
  %115 = sext i32 %dict_find_next250030133017.i to i64
  %dict_key_value_ptr2487.i = getelementptr inbounds double, ptr %dict_key_values_base2486.i, i64 %115
  %dict_key_value2488.i = load double, ptr %dict_key_value_ptr2487.i, align 8
  %dict_key_tag_ptr2492.i = getelementptr inbounds i32, ptr %dict_key_tags_base2491.i, i64 %115
  %dict_key_tag2493.i = load i32, ptr %dict_key_tag_ptr2492.i, align 4
  %value_tag_eq2494.i = icmp eq i32 %dict_key_tag2493.i, 4
  %value_eq2495.i = fcmp oeq double %dict_key_value2488.i, 1.000000e+00
  %runtime_eq2496.i = and i1 %value_eq2495.i, %value_tag_eq2494.i
  %dict_find_should_store2497.i = and i1 %dict_find_not_found_yet2483.i, %runtime_eq2496.i
  %dict_find_next_result2498.i = select i1 %dict_find_should_store2497.i, i32 %dict_find_next250030133017.i, i32 %dict_find_next_result249830143016.i
  %dict_find_next2500.i = or disjoint i32 %dict_find_next250030133017.i, 1
  %dict_find_not_found_yet2483.i.1 = icmp eq i32 %dict_find_next_result2498.i, -1
  %116 = sext i32 %dict_find_next2500.i to i64
  %dict_key_value_ptr2487.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2486.i, i64 %116
  %dict_key_value2488.i.1 = load double, ptr %dict_key_value_ptr2487.i.1, align 8
  %dict_key_tag_ptr2492.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2491.i, i64 %116
  %dict_key_tag2493.i.1 = load i32, ptr %dict_key_tag_ptr2492.i.1, align 4
  %value_tag_eq2494.i.1 = icmp eq i32 %dict_key_tag2493.i.1, 4
  %value_eq2495.i.1 = fcmp oeq double %dict_key_value2488.i.1, 1.000000e+00
  %runtime_eq2496.i.1 = and i1 %value_eq2495.i.1, %value_tag_eq2494.i.1
  %dict_find_should_store2497.i.1 = and i1 %dict_find_not_found_yet2483.i.1, %runtime_eq2496.i.1
  %dict_find_next_result2498.i.1 = select i1 %dict_find_should_store2497.i.1, i32 %dict_find_next2500.i, i32 %dict_find_next_result2498.i
  %dict_find_next2500.i.1 = add nuw i32 %dict_find_next250030133017.i, 2
  %niter77.next.1 = add i32 %niter77, 2
  %niter77.ncmp.1.not = icmp eq i32 %niter77.next.1, %unroll_iter76
  br i1 %niter77.ncmp.1.not, label %dict_find_after2478.i.loopexit.unr-lcssa, label %dict_find_body2477.i

dict_find_after2478.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2477.i, %dict_find_body2477.lr.ph.i
  %dict_find_next_result2498.i.lcssa.ph = phi i32 [ undef, %dict_find_body2477.lr.ph.i ], [ %dict_find_next_result2498.i.1, %dict_find_body2477.i ]
  %dict_find_next250030133017.i.unr = phi i32 [ 0, %dict_find_body2477.lr.ph.i ], [ %dict_find_next2500.i.1, %dict_find_body2477.i ]
  %dict_find_next_result249830143016.i.unr = phi i32 [ -1, %dict_find_body2477.lr.ph.i ], [ %dict_find_next_result2498.i.1, %dict_find_body2477.i ]
  %lcmp.mod74.not = icmp eq i32 %xtraiter73, 0
  br i1 %lcmp.mod74.not, label %dict_find_after2478.i, label %dict_find_body2477.i.epil

dict_find_body2477.i.epil:                        ; preds = %dict_find_after2478.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2483.i.epil = icmp eq i32 %dict_find_next_result249830143016.i.unr, -1
  %117 = sext i32 %dict_find_next250030133017.i.unr to i64
  %dict_key_value_ptr2487.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2486.i, i64 %117
  %dict_key_value2488.i.epil = load double, ptr %dict_key_value_ptr2487.i.epil, align 8
  %dict_key_tag_ptr2492.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2491.i, i64 %117
  %dict_key_tag2493.i.epil = load i32, ptr %dict_key_tag_ptr2492.i.epil, align 4
  %value_tag_eq2494.i.epil = icmp eq i32 %dict_key_tag2493.i.epil, 4
  %value_eq2495.i.epil = fcmp oeq double %dict_key_value2488.i.epil, 1.000000e+00
  %runtime_eq2496.i.epil = and i1 %value_eq2495.i.epil, %value_tag_eq2494.i.epil
  %dict_find_should_store2497.i.epil = and i1 %dict_find_not_found_yet2483.i.epil, %runtime_eq2496.i.epil
  %dict_find_next_result2498.i.epil = select i1 %dict_find_should_store2497.i.epil, i32 %dict_find_next250030133017.i.unr, i32 %dict_find_next_result249830143016.i.unr
  br label %dict_find_after2478.i

dict_find_after2478.i:                            ; preds = %dict_find_body2477.i.epil, %dict_find_after2478.i.loopexit.unr-lcssa, %dict_grow_after2408.i
  %dict_find_next_result24983014.lcssa.i = phi i32 [ -1, %dict_grow_after2408.i ], [ %dict_find_next_result2498.i.lcssa.ph, %dict_find_after2478.i.loopexit.unr-lcssa ], [ %dict_find_next_result2498.i.epil, %dict_find_body2477.i.epil ]
  %dict_values_base2504.i = load ptr, ptr %dict_values_slot2438.i, align 8
  %118 = sext i32 %dict_find_next_result24983014.lcssa.i to i64
  %dict_value_ptr2505.i = getelementptr inbounds double, ptr %dict_values_base2504.i, i64 %118
  %dict_value_tags_base2508.i = load ptr, ptr %dict_value_tags_slot2442.i, align 8
  %dict_value_tag_ptr2509.i = getelementptr inbounds i32, ptr %dict_value_tags_base2508.i, i64 %118
  %dict_value2510.i = load double, ptr %dict_value_ptr2505.i, align 8
  %dict_value_tag2511.i = load i32, ptr %dict_value_tag_ptr2509.i, align 4
  switch i32 %dict_value_tag2511.i, label %print_number2528.i [
    i32 1, label %print_bool2522.i
    i32 5, label %print_list2524.i
    i32 7, label %print_tuple2525.i
    i32 6, label %print_dict2526.i
    i32 4, label %print_string2523.i
    i32 10, label %print_none2527.i
  ]

print_bool2522.i:                                 ; preds = %dict_find_after2478.i
  %bool_true2541.i = fcmp ueq double %dict_value2510.i, 0.000000e+00
  br i1 %bool_true2541.i, label %print_false2543.i, label %print_true2542.i

print_string2523.i:                               ; preds = %dict_find_after2478.i
  %string_id2546.i = fptoui double %dict_value2510.i to i32
  %string_ptrs_base2547.i = load ptr, ptr @pyib_string_ptrs, align 8
  %119 = sext i32 %string_id2546.i to i64
  %string_ptr_slot2548.i = getelementptr inbounds ptr, ptr %string_ptrs_base2547.i, i64 %119
  %string_ptr2549.i = load ptr, ptr %string_ptr_slot2548.i, align 8
  %puts2869.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2549.i)
  br label %py_main.exit

print_list2524.i:                                 ; preds = %dict_find_after2478.i
  %putchar2877.i = tail call i32 @putchar(i32 91)
  %list_len_id2552.i = fptoui double %dict_value2510.i to i32
  %list_length_ptr_base2553.i = load ptr, ptr @pyib_list_lengths, align 8
  %120 = sext i32 %list_len_id2552.i to i64
  %list_length_ptr2554.i = getelementptr inbounds i32, ptr %list_length_ptr_base2553.i, i64 %120
  %list_len2555.i = load i32, ptr %list_length_ptr2554.i, align 4
  %print_list_keep_going25613024.not.i = icmp eq i32 %list_len2555.i, 0
  br i1 %print_list_keep_going25613024.not.i, label %print_list_after2559.i, label %print_list_value2565.peel.i

print_list_value2565.peel.i:                      ; preds = %print_list2524.i
  %list_value_base_slot_base2568.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2569.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2568.peel.i, i64 %120
  %list_value_base2570.peel.i = load ptr, ptr %list_value_base_slot2569.peel.i, align 8
  %list_value2576.peel.i = load double, ptr %list_value_base2570.peel.i, align 8
  %print_inline_number_call2578.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value2576.peel.i)
  %print_list_keep_going2561.peel.not.i = icmp eq i32 %list_len2555.i, 1
  br i1 %print_list_keep_going2561.peel.not.i, label %print_list_after2559.i, label %print_list_body2558.i

print_tuple2525.i:                                ; preds = %dict_find_after2478.i
  %putchar2873.i = tail call i32 @putchar(i32 40)
  %list_len_id2583.i = fptoui double %dict_value2510.i to i32
  %list_length_ptr_base2584.i = load ptr, ptr @pyib_list_lengths, align 8
  %121 = sext i32 %list_len_id2583.i to i64
  %list_length_ptr2585.i = getelementptr inbounds i32, ptr %list_length_ptr_base2584.i, i64 %121
  %list_len2586.i = load i32, ptr %list_length_ptr2585.i, align 4
  %cond3054.i = icmp eq i32 %list_len2586.i, 0
  br i1 %cond3054.i, label %print_tuple_close2613.i, label %print_list_value2596.peel.i

print_list_value2596.peel.i:                      ; preds = %print_tuple2525.i
  %list_value_base_slot_base2599.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2600.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2599.peel.i, i64 %121
  %list_value_base2601.peel.i = load ptr, ptr %list_value_base_slot2600.peel.i, align 8
  %list_value2607.peel.i = load double, ptr %list_value_base2601.peel.i, align 8
  %print_inline_number_call2609.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value2607.peel.i)
  %cond3055.i = icmp eq i32 %list_len2586.i, 1
  br i1 %cond3055.i, label %print_tuple_single_comma2612.i, label %print_list_body2589.i

print_dict2526.i:                                 ; preds = %dict_find_after2478.i
  %putchar2870.i = tail call i32 @putchar(i32 123)
  %dict_len_id2618.i = fptoui double %dict_value2510.i to i32
  %dict_length_ptr_base2619.i = load ptr, ptr @pyib_dict_lengths, align 8
  %122 = sext i32 %dict_len_id2618.i to i64
  %dict_length_ptr2620.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2619.i, i64 %122
  %dict_len2621.i = load i32, ptr %dict_length_ptr2620.i, align 4
  %print_dict_keep_going26283020.not.i = icmp eq i32 %dict_len2621.i, 0
  br i1 %print_dict_keep_going26283020.not.i, label %print_dict_after2626.i, label %print_dict_value2632.peel.i

print_dict_value2632.peel.i:                      ; preds = %print_dict2526.i
  %dict_key_values_slot_base2634.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2635.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2634.peel.i, i64 %122
  %dict_key_values_base2636.peel.i = load ptr, ptr %dict_key_values_slot2635.peel.i, align 8
  %print_dict_key2638.peel.i = load double, ptr %dict_key_values_base2636.peel.i, align 8
  %dict_values_slot_base2644.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2645.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2644.peel.i, i64 %122
  %dict_values_base2646.peel.i = load ptr, ptr %dict_values_slot2645.peel.i, align 8
  %print_dict_value2648.peel.i = load double, ptr %dict_values_base2646.peel.i, align 8
  %print_inline_number_call2654.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key2638.peel.i)
  %print_dict_colon2655.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call2656.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value2648.peel.i)
  %print_dict_keep_going2628.peel.not.i = icmp eq i32 %dict_len2621.i, 1
  br i1 %print_dict_keep_going2628.peel.not.i, label %print_dict_after2626.i, label %print_dict_body2625.i

print_none2527.i:                                 ; preds = %dict_find_after2478.i
  %puts2868.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.177)
  br label %py_main.exit

print_number2528.i:                               ; preds = %dict_find_after2478.i
  %print_number_call2661.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value2510.i)
  br label %py_main.exit

print_true2542.i:                                 ; preds = %print_bool2522.i
  %puts2881.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %py_main.exit

print_false2543.i:                                ; preds = %print_bool2522.i
  %puts2880.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.181)
  br label %py_main.exit

print_list_body2558.i:                            ; preds = %print_list_value2565.peel.i, %print_list_body2558.i
  %storemerge28783025.i = phi i32 [ %print_list_next2580.i, %print_list_body2558.i ], [ 1, %print_list_value2565.peel.i ]
  %print_list_comma_call2566.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base2568.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2569.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2568.i, i64 %120
  %list_value_base2570.i = load ptr, ptr %list_value_base_slot2569.i, align 8
  %123 = sext i32 %storemerge28783025.i to i64
  %list_value_ptr2571.i = getelementptr inbounds double, ptr %list_value_base2570.i, i64 %123
  %list_value2576.i = load double, ptr %list_value_ptr2571.i, align 8
  %print_inline_number_call2578.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value2576.i)
  %print_list_next2580.i = add nuw i32 %storemerge28783025.i, 1
  %print_list_keep_going2561.i = icmp ult i32 %print_list_next2580.i, %list_len2555.i
  br i1 %print_list_keep_going2561.i, label %print_list_body2558.i, label %print_list_after2559.i, !llvm.loop !17

print_list_after2559.i:                           ; preds = %print_list_body2558.i, %print_list_value2565.peel.i, %print_list2524.i
  %puts2879.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.180)
  br label %py_main.exit

print_list_body2589.i:                            ; preds = %print_list_value2596.peel.i, %print_list_body2589.i
  %storemerge28743023.i = phi i32 [ %print_list_next2611.i, %print_list_body2589.i ], [ 1, %print_list_value2596.peel.i ]
  %print_list_comma_call2597.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %list_value_base_slot_base2599.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2600.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2599.i, i64 %121
  %list_value_base2601.i = load ptr, ptr %list_value_base_slot2600.i, align 8
  %124 = sext i32 %storemerge28743023.i to i64
  %list_value_ptr2602.i = getelementptr inbounds double, ptr %list_value_base2601.i, i64 %124
  %list_value2607.i = load double, ptr %list_value_ptr2602.i, align 8
  %print_inline_number_call2609.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %list_value2607.i)
  %print_list_next2611.i = add nuw i32 %storemerge28743023.i, 1
  %print_list_keep_going2592.i = icmp ult i32 %print_list_next2611.i, %list_len2586.i
  br i1 %print_list_keep_going2592.i, label %print_list_body2589.i, label %print_tuple_close2613.i, !llvm.loop !18

print_tuple_single_comma2612.i:                   ; preds = %print_list_value2596.peel.i
  %putchar2875.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2613.i

print_tuple_close2613.i:                          ; preds = %print_list_body2589.i, %print_tuple_single_comma2612.i, %print_tuple2525.i
  %puts2876.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.179)
  br label %py_main.exit

print_dict_body2625.i:                            ; preds = %print_dict_value2632.peel.i, %print_dict_body2625.i
  %storemerge28713021.i = phi i32 [ %print_dict_next2658.i, %print_dict_body2625.i ], [ 1, %print_dict_value2632.peel.i ]
  %print_dict_comma_call2633.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.140)
  %dict_key_values_slot_base2634.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2635.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2634.i, i64 %122
  %dict_key_values_base2636.i = load ptr, ptr %dict_key_values_slot2635.i, align 8
  %125 = sext i32 %storemerge28713021.i to i64
  %dict_key_value_ptr2637.i = getelementptr inbounds double, ptr %dict_key_values_base2636.i, i64 %125
  %print_dict_key2638.i = load double, ptr %dict_key_value_ptr2637.i, align 8
  %dict_values_slot_base2644.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2645.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2644.i, i64 %122
  %dict_values_base2646.i = load ptr, ptr %dict_values_slot2645.i, align 8
  %dict_value_ptr2647.i = getelementptr inbounds double, ptr %dict_values_base2646.i, i64 %125
  %print_dict_value2648.i = load double, ptr %dict_value_ptr2647.i, align 8
  %print_inline_number_call2654.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_key2638.i)
  %print_dict_colon2655.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.142)
  %print_inline_number_call2656.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.143, double %print_dict_value2648.i)
  %print_dict_next2658.i = add nuw i32 %storemerge28713021.i, 1
  %print_dict_keep_going2628.i = icmp ult i32 %print_dict_next2658.i, %dict_len2621.i
  br i1 %print_dict_keep_going2628.i, label %print_dict_body2625.i, label %print_dict_after2626.i, !llvm.loop !19

print_dict_after2626.i:                           ; preds = %print_dict_body2625.i, %print_dict_value2632.peel.i, %print_dict2526.i
  %puts2872.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.178)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_string2523.i, %print_none2527.i, %print_number2528.i, %print_true2542.i, %print_false2543.i, %print_list_after2559.i, %print_tuple_close2613.i, %print_dict_after2626.i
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
