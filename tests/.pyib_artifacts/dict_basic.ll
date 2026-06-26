; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_tag_ptrs = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_lengths = local_unnamed_addr global [16 x i32] zeroinitializer
@pyib_list_capacities = local_unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_list_id = local_unnamed_addr global i32 0
@pyib_dict_key_values = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_key_tags = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_values = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_value_tags = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_lengths = local_unnamed_addr global [16 x i32] zeroinitializer
@pyib_dict_capacities = local_unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_dict_id = local_unnamed_addr global i32 0
@dict_comma.102 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.104 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.105 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.107 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.138 = private unnamed_addr constant [2 x i8] c"b\00", align 1
@str.139 = private unnamed_addr constant [2 x i8] c"a\00", align 1
@str.140 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.141 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.142 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.143 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

; Function Attrs: mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite)
declare void @free(ptr allocptr nocapture noundef) local_unnamed_addr #1

define noundef i32 @main() local_unnamed_addr {
entry:
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %0 = sext i32 %list_id.i to i64
  %list_length_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %0
  store i32 0, ptr %list_length_ptr.i, align 4
  %list_capacity_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %0
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_tag_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  store ptr %list_values_alloc.i, ptr %list_value_base_slot.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_base_slot.i, align 8
  %list_len.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %entry
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %new_list_values.i = tail call ptr @realloc(ptr %list_values_alloc.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %entry
  %list_value_base.i = load ptr, ptr %list_value_base_slot.i, align 8
  %1 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %1
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %1
  store double 1.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr.i, align 4
  %list_capacity17.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth18.not.i = icmp ult i32 %list_len_inc.i, %list_capacity17.i
  br i1 %list_needs_growth18.not.i, label %list_grow_after20.i, label %list_grow19.i

list_grow19.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled21.i = shl i32 %list_capacity17.i, 1
  %list_required_capacity22.i = add i32 %list_len.i, 2
  %list_new_capacity24.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled21.i, i32 %list_required_capacity22.i)
  %list_value_bytes25.i = shl i32 %list_new_capacity24.i, 3
  %list_tag_bytes26.i = shl i32 %list_new_capacity24.i, 2
  %old_list_values29.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags30.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values31.i = tail call ptr @realloc(ptr %old_list_values29.i, i32 %list_value_bytes25.i)
  %new_list_tags32.i = tail call ptr @realloc(ptr %old_list_tags30.i, i32 %list_tag_bytes26.i)
  store ptr %new_list_values31.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags32.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity24.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after20.i

list_grow_after20.i:                              ; preds = %list_grow19.i, %list_grow_after.i
  %list_value_base35.i = load ptr, ptr %list_value_base_slot.i, align 8
  %2 = sext i32 %list_len_inc.i to i64
  %list_value_ptr36.i = getelementptr inbounds double, ptr %list_value_base35.i, i64 %2
  %list_tag_base38.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr39.i = getelementptr inbounds i32, ptr %list_tag_base38.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr36.i, align 8
  store i32 0, ptr %list_tag_ptr39.i, align 4
  %list_len_inc40.i = add i32 %list_len.i, 2
  store i32 %list_len_inc40.i, ptr %list_length_ptr.i, align 4
  %dict_id.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id.i = add i32 %dict_id.i, 1
  store i32 %next_dict_id.i, ptr @pyib_next_dict_id, align 4
  %3 = sext i32 %dict_id.i to i64
  %dict_length_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %3
  store i32 0, ptr %dict_length_ptr.i, align 4
  %dict_capacity_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_capacities, i64 0, i64 %3
  store i32 8, ptr %dict_capacity_ptr.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %3
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %3
  store ptr %dict_key_tags_alloc.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %3
  store ptr %dict_values_alloc.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %3
  store ptr %dict_value_tags_alloc.i, ptr %dict_value_tags_slot.i, align 8
  %list_value_base59.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base62.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_value.i = load double, ptr %list_value_base59.i, align 8
  %list_tag.i = load i32, ptr %list_tag_base62.i, align 4
  %dict_len.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going2276.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going2276.not.i, label %dict_find_after.i, label %dict_find_body.i

dict_find_body.i:                                 ; preds = %list_grow_after20.i, %dict_find_body.i
  %dict_find_next22742278.i = phi i32 [ %dict_find_next.i, %dict_find_body.i ], [ 0, %list_grow_after20.i ]
  %dict_find_next_result22752277.i = phi i32 [ %dict_find_next_result.i, %dict_find_body.i ], [ -1, %list_grow_after20.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result22752277.i, -1
  %4 = sext i32 %dict_find_next22742278.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_alloc.i, i64 %4
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc.i, i64 %4
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, %list_tag.i
  %value_eq.i = fcmp oeq double %dict_key_value.i, %list_value.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next22742278.i, i32 %dict_find_next_result22752277.i
  %dict_find_next.i = add nuw i32 %dict_find_next22742278.i, 1
  %dict_find_keep_going.i = icmp ult i32 %dict_find_next.i, %dict_len.i
  br i1 %dict_find_keep_going.i, label %dict_find_body.i, label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i, %list_grow_after20.i
  %dict_find_next_result2275.lcssa.i = phi i32 [ -1, %list_grow_after20.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result2275.lcssa.i, -1
  %dict_capacity.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth.not.i = icmp ult i32 %dict_len.i, %dict_capacity.i
  br i1 %dict_needs_growth.not.i, label %dict_grow_after.i, label %dict_grow.i

dict_grow.i:                                      ; preds = %dict_find_after.i
  %dict_capacity_doubled.i = shl i32 %dict_capacity.i, 1
  %dict_value_bytes.i = shl i32 %dict_capacity.i, 4
  %dict_tag_bytes.i = shl i32 %dict_capacity.i, 3
  %dict_key_values75.i = tail call ptr @realloc(ptr %dict_key_values_alloc.i, i32 %dict_value_bytes.i)
  store ptr %dict_key_values75.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags76.i = tail call ptr @realloc(ptr %dict_key_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_key_tags76.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values77.i = tail call ptr @realloc(ptr %dict_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_values77.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags78.i = tail call ptr @realloc(ptr %dict_value_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_value_tags78.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after.i

dict_grow_after.i:                                ; preds = %dict_grow.i, %dict_find_after.i
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result2275.lcssa.i
  %dict_key_values_base80.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %5 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr81.i = getelementptr inbounds double, ptr %dict_key_values_base80.i, i64 %5
  store double %list_value.i, ptr %dict_key_value_ptr81.i, align 8
  %dict_key_tags_base83.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr84.i = getelementptr inbounds i32, ptr %dict_key_tags_base83.i, i64 %5
  store i32 %list_tag.i, ptr %dict_key_tag_ptr84.i, align 4
  %dict_values_base.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %5
  store double 1.000000e+01, ptr %dict_value_ptr.i, align 8
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %5
  store i32 0, ptr %dict_value_tag_ptr.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr.i, align 4
  %list_value_base89.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr90.i = getelementptr inbounds nuw i8, ptr %list_value_base89.i, i64 8
  %list_tag_base92.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr93.i = getelementptr inbounds nuw i8, ptr %list_tag_base92.i, i64 4
  %list_value94.i = load double, ptr %list_value_ptr90.i, align 8
  %list_tag95.i = load i32, ptr %list_tag_ptr93.i, align 4
  %dict_find_keep_going1052282.not.i = icmp eq i32 %dict_next_len.i, 0
  br i1 %dict_find_keep_going1052282.not.i, label %dict_find_after103.i, label %dict_find_body102.lr.ph.i

dict_find_body102.lr.ph.i:                        ; preds = %dict_grow_after.i
  %dict_key_values_base110.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base114.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body102.i

dict_find_body102.i:                              ; preds = %dict_find_body102.i, %dict_find_body102.lr.ph.i
  %dict_find_next12322802284.i = phi i32 [ 0, %dict_find_body102.lr.ph.i ], [ %dict_find_next123.i, %dict_find_body102.i ]
  %dict_find_next_result12122812283.i = phi i32 [ -1, %dict_find_body102.lr.ph.i ], [ %dict_find_next_result121.i, %dict_find_body102.i ]
  %dict_find_not_found_yet108.i = icmp eq i32 %dict_find_next_result12122812283.i, -1
  %6 = sext i32 %dict_find_next12322802284.i to i64
  %dict_key_value_ptr111.i = getelementptr inbounds double, ptr %dict_key_values_base110.i, i64 %6
  %dict_key_value112.i = load double, ptr %dict_key_value_ptr111.i, align 8
  %dict_key_tag_ptr115.i = getelementptr inbounds i32, ptr %dict_key_tags_base114.i, i64 %6
  %dict_key_tag116.i = load i32, ptr %dict_key_tag_ptr115.i, align 4
  %value_tag_eq117.i = icmp eq i32 %dict_key_tag116.i, %list_tag95.i
  %value_eq118.i = fcmp oeq double %dict_key_value112.i, %list_value94.i
  %runtime_eq119.i = and i1 %value_eq118.i, %value_tag_eq117.i
  %dict_find_should_store120.i = and i1 %dict_find_not_found_yet108.i, %runtime_eq119.i
  %dict_find_next_result121.i = select i1 %dict_find_should_store120.i, i32 %dict_find_next12322802284.i, i32 %dict_find_next_result12122812283.i
  %dict_find_next123.i = add nuw i32 %dict_find_next12322802284.i, 1
  %dict_find_keep_going105.i = icmp ult i32 %dict_find_next123.i, %dict_next_len.i
  br i1 %dict_find_keep_going105.i, label %dict_find_body102.i, label %dict_find_after103.i

dict_find_after103.i:                             ; preds = %dict_find_body102.i, %dict_grow_after.i
  %dict_find_next_result1212281.lcssa.i = phi i32 [ -1, %dict_grow_after.i ], [ %dict_find_next_result121.i, %dict_find_body102.i ]
  %dict_not_found125.i = icmp eq i32 %dict_find_next_result1212281.lcssa.i, -1
  %dict_capacity127.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth128.not.i = icmp ult i32 %dict_next_len.i, %dict_capacity127.i
  br i1 %dict_needs_growth128.not.i, label %dict_grow_after130.i, label %dict_grow129.i

dict_grow129.i:                                   ; preds = %dict_find_after103.i
  %dict_capacity_doubled131.i = shl i32 %dict_capacity127.i, 1
  %dict_value_bytes132.i = shl i32 %dict_capacity127.i, 4
  %dict_tag_bytes133.i = shl i32 %dict_capacity127.i, 3
  %dict_key_values138.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_values139.i = tail call ptr @realloc(ptr %dict_key_values138.i, i32 %dict_value_bytes132.i)
  store ptr %dict_key_values139.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags140.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags141.i = tail call ptr @realloc(ptr %dict_key_tags140.i, i32 %dict_tag_bytes133.i)
  store ptr %dict_key_tags141.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values142.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values143.i = tail call ptr @realloc(ptr %dict_values142.i, i32 %dict_value_bytes132.i)
  store ptr %dict_values143.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags144.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags145.i = tail call ptr @realloc(ptr %dict_value_tags144.i, i32 %dict_tag_bytes133.i)
  store ptr %dict_value_tags145.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled131.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after130.i

dict_grow_after130.i:                             ; preds = %dict_grow129.i, %dict_find_after103.i
  %dict_store_index146.i = select i1 %dict_not_found125.i, i32 %dict_next_len.i, i32 %dict_find_next_result1212281.lcssa.i
  %dict_key_values_base148.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %7 = sext i32 %dict_store_index146.i to i64
  %dict_key_value_ptr149.i = getelementptr inbounds double, ptr %dict_key_values_base148.i, i64 %7
  store double %list_value94.i, ptr %dict_key_value_ptr149.i, align 8
  %dict_key_tags_base151.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr152.i = getelementptr inbounds i32, ptr %dict_key_tags_base151.i, i64 %7
  store i32 %list_tag95.i, ptr %dict_key_tag_ptr152.i, align 4
  %dict_values_base154.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr155.i = getelementptr inbounds double, ptr %dict_values_base154.i, i64 %7
  store double 2.000000e+01, ptr %dict_value_ptr155.i, align 8
  %dict_value_tags_base157.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr158.i = getelementptr inbounds i32, ptr %dict_value_tags_base157.i, i64 %7
  store i32 0, ptr %dict_value_tag_ptr158.i, align 4
  %dict_len_inc159.i = zext i1 %dict_not_found125.i to i32
  %dict_next_len160.i = add i32 %dict_next_len.i, %dict_len_inc159.i
  store i32 %dict_next_len160.i, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going1992289.not.i = icmp eq i32 %dict_next_len160.i, 0
  br i1 %dict_find_keep_going1992289.not.i, label %dict_find_after197.i, label %dict_find_body196.lr.ph.i

dict_find_body196.lr.ph.i:                        ; preds = %dict_grow_after130.i
  %dict_key_values_base204.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base208.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body196.i

dict_find_body196.i:                              ; preds = %dict_find_body196.i, %dict_find_body196.lr.ph.i
  %dict_find_next21722872291.i = phi i32 [ 0, %dict_find_body196.lr.ph.i ], [ %dict_find_next217.i, %dict_find_body196.i ]
  %dict_find_next_result21522882290.i = phi i32 [ -1, %dict_find_body196.lr.ph.i ], [ %dict_find_next_result215.i, %dict_find_body196.i ]
  %dict_find_not_found_yet202.i = icmp eq i32 %dict_find_next_result21522882290.i, -1
  %8 = sext i32 %dict_find_next21722872291.i to i64
  %dict_key_value_ptr205.i = getelementptr inbounds double, ptr %dict_key_values_base204.i, i64 %8
  %dict_key_value206.i = load double, ptr %dict_key_value_ptr205.i, align 8
  %dict_key_tag_ptr209.i = getelementptr inbounds i32, ptr %dict_key_tags_base208.i, i64 %8
  %dict_key_tag210.i = load i32, ptr %dict_key_tag_ptr209.i, align 4
  %value_tag_eq211.i = icmp eq i32 %dict_key_tag210.i, 0
  %value_eq212.i = fcmp oeq double %dict_key_value206.i, 1.000000e+00
  %runtime_eq213.i = and i1 %value_eq212.i, %value_tag_eq211.i
  %dict_find_should_store214.i = and i1 %dict_find_not_found_yet202.i, %runtime_eq213.i
  %dict_find_next_result215.i = select i1 %dict_find_should_store214.i, i32 %dict_find_next21722872291.i, i32 %dict_find_next_result21522882290.i
  %dict_find_next217.i = add nuw i32 %dict_find_next21722872291.i, 1
  %dict_find_keep_going199.i = icmp ult i32 %dict_find_next217.i, %dict_next_len160.i
  br i1 %dict_find_keep_going199.i, label %dict_find_body196.i, label %dict_find_after197.i

dict_find_after197.i:                             ; preds = %dict_find_body196.i, %dict_grow_after130.i
  %dict_find_next_result2152288.lcssa.i = phi i32 [ -1, %dict_grow_after130.i ], [ %dict_find_next_result215.i, %dict_find_body196.i ]
  %dict_values_base220.i = load ptr, ptr %dict_values_slot.i, align 8
  %9 = sext i32 %dict_find_next_result2152288.lcssa.i to i64
  %dict_value_ptr221.i = getelementptr inbounds double, ptr %dict_values_base220.i, i64 %9
  %dict_value_tags_base223.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr224.i = getelementptr inbounds i32, ptr %dict_value_tags_base223.i, i64 %9
  %dict_value.i = load double, ptr %dict_value_ptr221.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr224.i, align 4
  switch i32 %dict_value_tag.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 6, label %print_dict.i
    i32 4, label %print_string.i
  ]

print_bool.i:                                     ; preds = %dict_find_after197.i
  %bool_true.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_string.i:                                   ; preds = %dict_find_after197.i
  %string_id.i = fptoui double %dict_value.i to i32
  switch i32 %string_id.i, label %print_after.i [
    i32 0, label %print_string_0.i
    i32 1, label %print_string_1.i
  ]

print_list.i:                                     ; preds = %dict_find_after197.i
  %putchar2212.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %dict_value.i to i32
  %10 = sext i32 %list_len_id.i to i64
  %list_length_ptr236.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %10
  %list_len237.i = load i32, ptr %list_length_ptr236.i, align 4
  %print_list_keep_going2296.not.i = icmp eq i32 %list_len237.i, 0
  br i1 %print_list_keep_going2296.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot240.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %10
  %list_value_base241.peel.i = load ptr, ptr %list_value_base_slot240.i, align 8
  %list_value246.peel.i = load double, ptr %list_value_base241.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value246.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len237.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_dict.i:                                     ; preds = %dict_find_after197.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id248.i = fptoui double %dict_value.i to i32
  %11 = sext i32 %dict_len_id248.i to i64
  %dict_length_ptr249.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %11
  %dict_len250.i = load i32, ptr %dict_length_ptr249.i, align 4
  %print_dict_keep_going2294.not.i = icmp eq i32 %dict_len250.i, 0
  br i1 %print_dict_keep_going2294.not.i, label %print_dict_after.i, label %print_dict_body.lr.ph.i

print_dict_body.lr.ph.i:                          ; preds = %print_dict.i
  %dict_key_values_slot252.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %11
  %dict_values_slot258.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %11
  %dict_key_values_base253.peel.i = load ptr, ptr %dict_key_values_slot252.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base253.peel.i, align 8
  %dict_values_base259.peel.i = load ptr, ptr %dict_values_slot258.i, align 8
  %print_dict_value261.peel.i = load double, ptr %dict_values_base259.peel.i, align 8
  %print_inline_number_call265.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call266.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value261.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len250.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_number.i:                                   ; preds = %dict_find_after197.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_dict_after.i, %print_list_after.i, %print_string_1.i, %print_string_0.i, %print_false.i, %print_true.i, %print_number.i, %print_string.i
  %dict_len302.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going3092300.not.i = icmp eq i32 %dict_len302.i, 0
  br i1 %dict_find_keep_going3092300.not.i, label %dict_find_after307.i, label %dict_find_body306.lr.ph.i

dict_find_body306.lr.ph.i:                        ; preds = %print_after.i
  %dict_key_values_base314.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base318.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body306.i

print_true.i:                                     ; preds = %print_bool.i
  %puts2216.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts2215.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after.i

print_string_0.i:                                 ; preds = %print_string.i
  %puts2210.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after.i

print_string_1.i:                                 ; preds = %print_string.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge22132297.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base241.i = load ptr, ptr %list_value_base_slot240.i, align 8
  %12 = sext i32 %storemerge22132297.i to i64
  %list_value_ptr242.i = getelementptr inbounds double, ptr %list_value_base241.i, i64 %12
  %list_value246.i = load double, ptr %list_value_ptr242.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value246.i)
  %print_list_next.i = add nuw i32 %storemerge22132297.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len237.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts2214.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_body.lr.ph.i, %print_dict_body.i
  %storemerge2295.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_body.lr.ph.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base253.i = load ptr, ptr %dict_key_values_slot252.i, align 8
  %13 = sext i32 %storemerge2295.i to i64
  %dict_key_value_ptr254.i = getelementptr inbounds double, ptr %dict_key_values_base253.i, i64 %13
  %print_dict_key.i = load double, ptr %dict_key_value_ptr254.i, align 8
  %dict_values_base259.i = load ptr, ptr %dict_values_slot258.i, align 8
  %dict_value_ptr260.i = getelementptr inbounds double, ptr %dict_values_base259.i, i64 %13
  %print_dict_value261.i = load double, ptr %dict_value_ptr260.i, align 8
  %print_inline_number_call265.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call266.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value261.i)
  %print_dict_next.i = add nuw i32 %storemerge2295.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len250.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !2

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_body.lr.ph.i, %print_dict.i
  %puts2211.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after.i

dict_find_body306.i:                              ; preds = %dict_find_body306.i, %dict_find_body306.lr.ph.i
  %dict_find_next32722982302.i = phi i32 [ 0, %dict_find_body306.lr.ph.i ], [ %dict_find_next327.i, %dict_find_body306.i ]
  %dict_find_next_result32522992301.i = phi i32 [ -1, %dict_find_body306.lr.ph.i ], [ %dict_find_next_result325.i, %dict_find_body306.i ]
  %dict_find_not_found_yet312.i = icmp eq i32 %dict_find_next_result32522992301.i, -1
  %14 = sext i32 %dict_find_next32722982302.i to i64
  %dict_key_value_ptr315.i = getelementptr inbounds double, ptr %dict_key_values_base314.i, i64 %14
  %dict_key_value316.i = load double, ptr %dict_key_value_ptr315.i, align 8
  %dict_key_tag_ptr319.i = getelementptr inbounds i32, ptr %dict_key_tags_base318.i, i64 %14
  %dict_key_tag320.i = load i32, ptr %dict_key_tag_ptr319.i, align 4
  %value_tag_eq321.i = icmp eq i32 %dict_key_tag320.i, 0
  %value_eq322.i = fcmp oeq double %dict_key_value316.i, 2.000000e+00
  %runtime_eq323.i = and i1 %value_eq322.i, %value_tag_eq321.i
  %dict_find_should_store324.i = and i1 %dict_find_not_found_yet312.i, %runtime_eq323.i
  %dict_find_next_result325.i = select i1 %dict_find_should_store324.i, i32 %dict_find_next32722982302.i, i32 %dict_find_next_result32522992301.i
  %dict_find_next327.i = add nuw i32 %dict_find_next32722982302.i, 1
  %dict_find_keep_going309.i = icmp ult i32 %dict_find_next327.i, %dict_len302.i
  br i1 %dict_find_keep_going309.i, label %dict_find_body306.i, label %dict_find_after307.i

dict_find_after307.i:                             ; preds = %dict_find_body306.i, %print_after.i
  %dict_find_next_result3252299.lcssa.i = phi i32 [ -1, %print_after.i ], [ %dict_find_next_result325.i, %dict_find_body306.i ]
  %dict_values_base330.i = load ptr, ptr %dict_values_slot.i, align 8
  %15 = sext i32 %dict_find_next_result3252299.lcssa.i to i64
  %dict_value_ptr331.i = getelementptr inbounds double, ptr %dict_values_base330.i, i64 %15
  %dict_value_tags_base333.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr334.i = getelementptr inbounds i32, ptr %dict_value_tags_base333.i, i64 %15
  %dict_value335.i = load double, ptr %dict_value_ptr331.i, align 8
  %dict_value_tag336.i = load i32, ptr %dict_value_tag_ptr334.i, align 4
  switch i32 %dict_value_tag336.i, label %print_number351.i [
    i32 1, label %print_bool347.i
    i32 5, label %print_list349.i
    i32 6, label %print_dict350.i
    i32 4, label %print_string348.i
  ]

print_bool347.i:                                  ; preds = %dict_find_after307.i
  %bool_true360.i = fcmp ueq double %dict_value335.i, 0.000000e+00
  br i1 %bool_true360.i, label %print_false362.i, label %print_true361.i

print_string348.i:                                ; preds = %dict_find_after307.i
  %string_id365.i = fptoui double %dict_value335.i to i32
  switch i32 %string_id365.i, label %print_after352.i [
    i32 0, label %print_string_0367.i
    i32 1, label %print_string_1368.i
  ]

print_list349.i:                                  ; preds = %dict_find_after307.i
  %putchar2222.i = tail call i32 @putchar(i32 91)
  %list_len_id372.i = fptoui double %dict_value335.i to i32
  %16 = sext i32 %list_len_id372.i to i64
  %list_length_ptr373.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %16
  %list_len374.i = load i32, ptr %list_length_ptr373.i, align 4
  %print_list_keep_going3802307.not.i = icmp eq i32 %list_len374.i, 0
  br i1 %print_list_keep_going3802307.not.i, label %print_list_after378.i, label %print_list_body377.lr.ph.i

print_list_body377.lr.ph.i:                       ; preds = %print_list349.i
  %list_value_base_slot387.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %16
  %list_value_base388.peel.i = load ptr, ptr %list_value_base_slot387.i, align 8
  %list_value393.peel.i = load double, ptr %list_value_base388.peel.i, align 8
  %print_inline_number_call395.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value393.peel.i)
  %print_list_keep_going380.peel.not.i = icmp eq i32 %list_len374.i, 1
  br i1 %print_list_keep_going380.peel.not.i, label %print_list_after378.i, label %print_list_body377.i

print_dict350.i:                                  ; preds = %dict_find_after307.i
  %putchar2219.i = tail call i32 @putchar(i32 123)
  %dict_len_id400.i = fptoui double %dict_value335.i to i32
  %17 = sext i32 %dict_len_id400.i to i64
  %dict_length_ptr401.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %17
  %dict_len402.i = load i32, ptr %dict_length_ptr401.i, align 4
  %print_dict_keep_going4092305.not.i = icmp eq i32 %dict_len402.i, 0
  br i1 %print_dict_keep_going4092305.not.i, label %print_dict_after407.i, label %print_dict_body406.lr.ph.i

print_dict_body406.lr.ph.i:                       ; preds = %print_dict350.i
  %dict_key_values_slot415.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %17
  %dict_values_slot423.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %17
  %dict_key_values_base416.peel.i = load ptr, ptr %dict_key_values_slot415.i, align 8
  %print_dict_key418.peel.i = load double, ptr %dict_key_values_base416.peel.i, align 8
  %dict_values_base424.peel.i = load ptr, ptr %dict_values_slot423.i, align 8
  %print_dict_value426.peel.i = load double, ptr %dict_values_base424.peel.i, align 8
  %print_inline_number_call431.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key418.peel.i)
  %print_dict_colon432.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call433.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value426.peel.i)
  %print_dict_keep_going409.peel.not.i = icmp eq i32 %dict_len402.i, 1
  br i1 %print_dict_keep_going409.peel.not.i, label %print_dict_after407.i, label %print_dict_body406.i

print_number351.i:                                ; preds = %dict_find_after307.i
  %print_number_call437.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value335.i)
  br label %print_after352.i

print_after352.i:                                 ; preds = %print_dict_after407.i, %print_list_after378.i, %print_string_1368.i, %print_string_0367.i, %print_false362.i, %print_true361.i, %print_number351.i, %print_string348.i
  %dict_len482.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going4892311.not.i = icmp eq i32 %dict_len482.i, 0
  br i1 %dict_find_keep_going4892311.not.i, label %dict_find_after487.i, label %dict_find_body486.lr.ph.i

dict_find_body486.lr.ph.i:                        ; preds = %print_after352.i
  %dict_key_values_base494.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base498.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body486.i

print_true361.i:                                  ; preds = %print_bool347.i
  %puts2226.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after352.i

print_false362.i:                                 ; preds = %print_bool347.i
  %puts2225.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after352.i

print_string_0367.i:                              ; preds = %print_string348.i
  %puts2218.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after352.i

print_string_1368.i:                              ; preds = %print_string348.i
  %puts2217.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after352.i

print_list_body377.i:                             ; preds = %print_list_body377.lr.ph.i, %print_list_body377.i
  %storemerge22232308.i = phi i32 [ %print_list_next397.i, %print_list_body377.i ], [ 1, %print_list_body377.lr.ph.i ]
  %print_list_comma_call385.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base388.i = load ptr, ptr %list_value_base_slot387.i, align 8
  %18 = sext i32 %storemerge22232308.i to i64
  %list_value_ptr389.i = getelementptr inbounds double, ptr %list_value_base388.i, i64 %18
  %list_value393.i = load double, ptr %list_value_ptr389.i, align 8
  %print_inline_number_call395.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value393.i)
  %print_list_next397.i = add nuw i32 %storemerge22232308.i, 1
  %print_list_keep_going380.i = icmp ult i32 %print_list_next397.i, %list_len374.i
  br i1 %print_list_keep_going380.i, label %print_list_body377.i, label %print_list_after378.i, !llvm.loop !3

print_list_after378.i:                            ; preds = %print_list_body377.i, %print_list_body377.lr.ph.i, %print_list349.i
  %puts2224.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after352.i

print_dict_body406.i:                             ; preds = %print_dict_body406.lr.ph.i, %print_dict_body406.i
  %storemerge22202306.i = phi i32 [ %print_dict_next435.i, %print_dict_body406.i ], [ 1, %print_dict_body406.lr.ph.i ]
  %print_dict_comma_call414.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base416.i = load ptr, ptr %dict_key_values_slot415.i, align 8
  %19 = sext i32 %storemerge22202306.i to i64
  %dict_key_value_ptr417.i = getelementptr inbounds double, ptr %dict_key_values_base416.i, i64 %19
  %print_dict_key418.i = load double, ptr %dict_key_value_ptr417.i, align 8
  %dict_values_base424.i = load ptr, ptr %dict_values_slot423.i, align 8
  %dict_value_ptr425.i = getelementptr inbounds double, ptr %dict_values_base424.i, i64 %19
  %print_dict_value426.i = load double, ptr %dict_value_ptr425.i, align 8
  %print_inline_number_call431.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key418.i)
  %print_dict_colon432.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call433.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value426.i)
  %print_dict_next435.i = add nuw i32 %storemerge22202306.i, 1
  %print_dict_keep_going409.i = icmp ult i32 %print_dict_next435.i, %dict_len402.i
  br i1 %print_dict_keep_going409.i, label %print_dict_body406.i, label %print_dict_after407.i, !llvm.loop !4

print_dict_after407.i:                            ; preds = %print_dict_body406.i, %print_dict_body406.lr.ph.i, %print_dict350.i
  %puts2221.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after352.i

dict_find_body486.i:                              ; preds = %dict_find_body486.i, %dict_find_body486.lr.ph.i
  %dict_find_next50723092313.i = phi i32 [ 0, %dict_find_body486.lr.ph.i ], [ %dict_find_next507.i, %dict_find_body486.i ]
  %dict_find_next_result50523102312.i = phi i32 [ -1, %dict_find_body486.lr.ph.i ], [ %dict_find_next_result505.i, %dict_find_body486.i ]
  %dict_find_not_found_yet492.i = icmp eq i32 %dict_find_next_result50523102312.i, -1
  %20 = sext i32 %dict_find_next50723092313.i to i64
  %dict_key_value_ptr495.i = getelementptr inbounds double, ptr %dict_key_values_base494.i, i64 %20
  %dict_key_value496.i = load double, ptr %dict_key_value_ptr495.i, align 8
  %dict_key_tag_ptr499.i = getelementptr inbounds i32, ptr %dict_key_tags_base498.i, i64 %20
  %dict_key_tag500.i = load i32, ptr %dict_key_tag_ptr499.i, align 4
  %value_tag_eq501.i = icmp eq i32 %dict_key_tag500.i, 0
  %value_eq502.i = fcmp oeq double %dict_key_value496.i, 2.000000e+00
  %runtime_eq503.i = and i1 %value_eq502.i, %value_tag_eq501.i
  %dict_find_should_store504.i = and i1 %dict_find_not_found_yet492.i, %runtime_eq503.i
  %dict_find_next_result505.i = select i1 %dict_find_should_store504.i, i32 %dict_find_next50723092313.i, i32 %dict_find_next_result50523102312.i
  %dict_find_next507.i = add nuw i32 %dict_find_next50723092313.i, 1
  %dict_find_keep_going489.i = icmp ult i32 %dict_find_next507.i, %dict_len482.i
  br i1 %dict_find_keep_going489.i, label %dict_find_body486.i, label %dict_find_after487.i

dict_find_after487.i:                             ; preds = %dict_find_body486.i, %print_after352.i
  %dict_find_next_result5052310.lcssa.i = phi i32 [ -1, %print_after352.i ], [ %dict_find_next_result505.i, %dict_find_body486.i ]
  %dict_not_found509.i = icmp eq i32 %dict_find_next_result5052310.lcssa.i, -1
  %dict_capacity511.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth512.not.i = icmp ult i32 %dict_len482.i, %dict_capacity511.i
  br i1 %dict_needs_growth512.not.i, label %dict_grow_after514.i, label %dict_grow513.i

dict_grow513.i:                                   ; preds = %dict_find_after487.i
  %dict_capacity_doubled515.i = shl i32 %dict_capacity511.i, 1
  %dict_value_bytes516.i = shl i32 %dict_capacity511.i, 4
  %dict_tag_bytes517.i = shl i32 %dict_capacity511.i, 3
  %dict_key_values522.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_values523.i = tail call ptr @realloc(ptr %dict_key_values522.i, i32 %dict_value_bytes516.i)
  store ptr %dict_key_values523.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags524.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags525.i = tail call ptr @realloc(ptr %dict_key_tags524.i, i32 %dict_tag_bytes517.i)
  store ptr %dict_key_tags525.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values526.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values527.i = tail call ptr @realloc(ptr %dict_values526.i, i32 %dict_value_bytes516.i)
  store ptr %dict_values527.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags528.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags529.i = tail call ptr @realloc(ptr %dict_value_tags528.i, i32 %dict_tag_bytes517.i)
  store ptr %dict_value_tags529.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled515.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after514.i

dict_grow_after514.i:                             ; preds = %dict_grow513.i, %dict_find_after487.i
  %dict_store_index530.i = select i1 %dict_not_found509.i, i32 %dict_len482.i, i32 %dict_find_next_result5052310.lcssa.i
  %dict_key_values_base532.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %21 = sext i32 %dict_store_index530.i to i64
  %dict_key_value_ptr533.i = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %21
  store double 2.000000e+00, ptr %dict_key_value_ptr533.i, align 8
  %dict_key_tags_base535.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr536.i = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %21
  store i32 0, ptr %dict_key_tag_ptr536.i, align 4
  %dict_values_base538.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr539.i = getelementptr inbounds double, ptr %dict_values_base538.i, i64 %21
  store double 9.900000e+01, ptr %dict_value_ptr539.i, align 8
  %dict_value_tags_base541.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr542.i = getelementptr inbounds i32, ptr %dict_value_tags_base541.i, i64 %21
  store i32 0, ptr %dict_value_tag_ptr542.i, align 4
  %dict_len_inc543.i = zext i1 %dict_not_found509.i to i32
  %dict_next_len544.i = add i32 %dict_len482.i, %dict_len_inc543.i
  store i32 %dict_next_len544.i, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going5772318.not.i = icmp eq i32 %dict_next_len544.i, 0
  br i1 %dict_find_keep_going5772318.not.i, label %dict_find_after575.i, label %dict_find_body574.lr.ph.i

dict_find_body574.lr.ph.i:                        ; preds = %dict_grow_after514.i
  %dict_key_values_base582.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base586.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body574.i

dict_find_body574.i:                              ; preds = %dict_find_body574.i, %dict_find_body574.lr.ph.i
  %dict_find_next59523162320.i = phi i32 [ 0, %dict_find_body574.lr.ph.i ], [ %dict_find_next595.i, %dict_find_body574.i ]
  %dict_find_next_result59323172319.i = phi i32 [ -1, %dict_find_body574.lr.ph.i ], [ %dict_find_next_result593.i, %dict_find_body574.i ]
  %dict_find_not_found_yet580.i = icmp eq i32 %dict_find_next_result59323172319.i, -1
  %22 = sext i32 %dict_find_next59523162320.i to i64
  %dict_key_value_ptr583.i = getelementptr inbounds double, ptr %dict_key_values_base582.i, i64 %22
  %dict_key_value584.i = load double, ptr %dict_key_value_ptr583.i, align 8
  %dict_key_tag_ptr587.i = getelementptr inbounds i32, ptr %dict_key_tags_base586.i, i64 %22
  %dict_key_tag588.i = load i32, ptr %dict_key_tag_ptr587.i, align 4
  %value_tag_eq589.i = icmp eq i32 %dict_key_tag588.i, 0
  %value_eq590.i = fcmp oeq double %dict_key_value584.i, 1.000000e+00
  %runtime_eq591.i = and i1 %value_eq590.i, %value_tag_eq589.i
  %dict_find_should_store592.i = and i1 %dict_find_not_found_yet580.i, %runtime_eq591.i
  %dict_find_next_result593.i = select i1 %dict_find_should_store592.i, i32 %dict_find_next59523162320.i, i32 %dict_find_next_result59323172319.i
  %dict_find_next595.i = add nuw i32 %dict_find_next59523162320.i, 1
  %dict_find_keep_going577.i = icmp ult i32 %dict_find_next595.i, %dict_next_len544.i
  br i1 %dict_find_keep_going577.i, label %dict_find_body574.i, label %dict_find_after575.i

dict_find_after575.i:                             ; preds = %dict_find_body574.i, %dict_grow_after514.i
  %dict_find_next_result5932317.lcssa.i = phi i32 [ -1, %dict_grow_after514.i ], [ %dict_find_next_result593.i, %dict_find_body574.i ]
  %dict_values_base598.i = load ptr, ptr %dict_values_slot.i, align 8
  %23 = sext i32 %dict_find_next_result5932317.lcssa.i to i64
  %dict_value_ptr599.i = getelementptr inbounds double, ptr %dict_values_base598.i, i64 %23
  %dict_value603.i = load double, ptr %dict_value_ptr599.i, align 8
  br i1 %dict_find_keep_going5772318.not.i, label %dict_find_after639.i, label %dict_find_body638.lr.ph.i

dict_find_body638.lr.ph.i:                        ; preds = %dict_find_after575.i
  %dict_key_values_base646.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base650.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body638.i

dict_find_body638.i:                              ; preds = %dict_find_body638.i, %dict_find_body638.lr.ph.i
  %dict_find_next65923232327.i = phi i32 [ 0, %dict_find_body638.lr.ph.i ], [ %dict_find_next659.i, %dict_find_body638.i ]
  %dict_find_next_result65723242326.i = phi i32 [ -1, %dict_find_body638.lr.ph.i ], [ %dict_find_next_result657.i, %dict_find_body638.i ]
  %dict_find_not_found_yet644.i = icmp eq i32 %dict_find_next_result65723242326.i, -1
  %24 = sext i32 %dict_find_next65923232327.i to i64
  %dict_key_value_ptr647.i = getelementptr inbounds double, ptr %dict_key_values_base646.i, i64 %24
  %dict_key_value648.i = load double, ptr %dict_key_value_ptr647.i, align 8
  %dict_key_tag_ptr651.i = getelementptr inbounds i32, ptr %dict_key_tags_base650.i, i64 %24
  %dict_key_tag652.i = load i32, ptr %dict_key_tag_ptr651.i, align 4
  %value_tag_eq653.i = icmp eq i32 %dict_key_tag652.i, 0
  %value_eq654.i = fcmp oeq double %dict_key_value648.i, 2.000000e+00
  %runtime_eq655.i = and i1 %value_eq654.i, %value_tag_eq653.i
  %dict_find_should_store656.i = and i1 %dict_find_not_found_yet644.i, %runtime_eq655.i
  %dict_find_next_result657.i = select i1 %dict_find_should_store656.i, i32 %dict_find_next65923232327.i, i32 %dict_find_next_result65723242326.i
  %dict_find_next659.i = add nuw i32 %dict_find_next65923232327.i, 1
  %dict_find_keep_going641.i = icmp ult i32 %dict_find_next659.i, %dict_next_len544.i
  br i1 %dict_find_keep_going641.i, label %dict_find_body638.i, label %dict_find_after639.i

dict_find_after639.i:                             ; preds = %dict_find_body638.i, %dict_find_after575.i
  %dict_find_next_result6572324.lcssa.i = phi i32 [ -1, %dict_find_after575.i ], [ %dict_find_next_result657.i, %dict_find_body638.i ]
  %25 = sext i32 %dict_find_next_result6572324.lcssa.i to i64
  %dict_value_ptr663.i = getelementptr inbounds double, ptr %dict_values_base598.i, i64 %25
  %dict_value667.i = load double, ptr %dict_value_ptr663.i, align 8
  %fadd.i = fadd double %dict_value603.i, %dict_value667.i
  br i1 %dict_find_keep_going5772318.not.i, label %dict_find_after724.i, label %dict_find_body723.lr.ph.i

dict_find_body723.lr.ph.i:                        ; preds = %dict_find_after639.i
  %dict_key_values_base731.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base735.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body723.i

dict_find_body723.i:                              ; preds = %dict_find_body723.i, %dict_find_body723.lr.ph.i
  %dict_find_next74423302334.i = phi i32 [ 0, %dict_find_body723.lr.ph.i ], [ %dict_find_next744.i, %dict_find_body723.i ]
  %dict_find_next_result74223312333.i = phi i32 [ -1, %dict_find_body723.lr.ph.i ], [ %dict_find_next_result742.i, %dict_find_body723.i ]
  %dict_find_not_found_yet729.i = icmp eq i32 %dict_find_next_result74223312333.i, -1
  %26 = sext i32 %dict_find_next74423302334.i to i64
  %dict_key_value_ptr732.i = getelementptr inbounds double, ptr %dict_key_values_base731.i, i64 %26
  %dict_key_value733.i = load double, ptr %dict_key_value_ptr732.i, align 8
  %dict_key_tag_ptr736.i = getelementptr inbounds i32, ptr %dict_key_tags_base735.i, i64 %26
  %dict_key_tag737.i = load i32, ptr %dict_key_tag_ptr736.i, align 4
  %value_tag_eq738.i = icmp eq i32 %dict_key_tag737.i, 0
  %value_eq739.i = fcmp oeq double %dict_key_value733.i, 3.000000e+00
  %runtime_eq740.i = and i1 %value_eq739.i, %value_tag_eq738.i
  %dict_find_should_store741.i = and i1 %dict_find_not_found_yet729.i, %runtime_eq740.i
  %dict_find_next_result742.i = select i1 %dict_find_should_store741.i, i32 %dict_find_next74423302334.i, i32 %dict_find_next_result74223312333.i
  %dict_find_next744.i = add nuw i32 %dict_find_next74423302334.i, 1
  %dict_find_keep_going726.i = icmp ult i32 %dict_find_next744.i, %dict_next_len544.i
  br i1 %dict_find_keep_going726.i, label %dict_find_body723.i, label %dict_find_after724.i

dict_find_after724.i:                             ; preds = %dict_find_body723.i, %dict_find_after639.i
  %dict_find_next_result7422331.lcssa.i = phi i32 [ -1, %dict_find_after639.i ], [ %dict_find_next_result742.i, %dict_find_body723.i ]
  %dict_not_found746.i = icmp eq i32 %dict_find_next_result7422331.lcssa.i, -1
  %dict_capacity748.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth749.not.i = icmp ult i32 %dict_next_len544.i, %dict_capacity748.i
  br i1 %dict_needs_growth749.not.i, label %dict_grow_after751.i, label %dict_grow750.i

dict_grow750.i:                                   ; preds = %dict_find_after724.i
  %dict_capacity_doubled752.i = shl i32 %dict_capacity748.i, 1
  %dict_value_bytes753.i = shl i32 %dict_capacity748.i, 4
  %dict_tag_bytes754.i = shl i32 %dict_capacity748.i, 3
  %dict_key_values759.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_values760.i = tail call ptr @realloc(ptr %dict_key_values759.i, i32 %dict_value_bytes753.i)
  store ptr %dict_key_values760.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags761.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags762.i = tail call ptr @realloc(ptr %dict_key_tags761.i, i32 %dict_tag_bytes754.i)
  store ptr %dict_key_tags762.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values763.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values764.i = tail call ptr @realloc(ptr %dict_values763.i, i32 %dict_value_bytes753.i)
  store ptr %dict_values764.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags765.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags766.i = tail call ptr @realloc(ptr %dict_value_tags765.i, i32 %dict_tag_bytes754.i)
  store ptr %dict_value_tags766.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled752.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after751.i

dict_grow_after751.i:                             ; preds = %dict_grow750.i, %dict_find_after724.i
  %dict_store_index767.i = select i1 %dict_not_found746.i, i32 %dict_next_len544.i, i32 %dict_find_next_result7422331.lcssa.i
  %dict_key_values_base769.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %27 = sext i32 %dict_store_index767.i to i64
  %dict_key_value_ptr770.i = getelementptr inbounds double, ptr %dict_key_values_base769.i, i64 %27
  store double 3.000000e+00, ptr %dict_key_value_ptr770.i, align 8
  %dict_key_tags_base772.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr773.i = getelementptr inbounds i32, ptr %dict_key_tags_base772.i, i64 %27
  store i32 0, ptr %dict_key_tag_ptr773.i, align 4
  %dict_values_base775.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr776.i = getelementptr inbounds double, ptr %dict_values_base775.i, i64 %27
  store double %fadd.i, ptr %dict_value_ptr776.i, align 8
  %dict_value_tags_base778.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr779.i = getelementptr inbounds i32, ptr %dict_value_tags_base778.i, i64 %27
  store i32 0, ptr %dict_value_tag_ptr779.i, align 4
  %dict_len_inc780.i = zext i1 %dict_not_found746.i to i32
  %dict_next_len781.i = add i32 %dict_next_len544.i, %dict_len_inc780.i
  store i32 %dict_next_len781.i, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going8142339.not.i = icmp eq i32 %dict_next_len781.i, 0
  br i1 %dict_find_keep_going8142339.not.i, label %dict_find_after812.i, label %dict_find_body811.lr.ph.i

dict_find_body811.lr.ph.i:                        ; preds = %dict_grow_after751.i
  %dict_key_values_base819.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base823.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body811.i

dict_find_body811.i:                              ; preds = %dict_find_body811.i, %dict_find_body811.lr.ph.i
  %dict_find_next83223372341.i = phi i32 [ 0, %dict_find_body811.lr.ph.i ], [ %dict_find_next832.i, %dict_find_body811.i ]
  %dict_find_next_result83023382340.i = phi i32 [ -1, %dict_find_body811.lr.ph.i ], [ %dict_find_next_result830.i, %dict_find_body811.i ]
  %dict_find_not_found_yet817.i = icmp eq i32 %dict_find_next_result83023382340.i, -1
  %28 = sext i32 %dict_find_next83223372341.i to i64
  %dict_key_value_ptr820.i = getelementptr inbounds double, ptr %dict_key_values_base819.i, i64 %28
  %dict_key_value821.i = load double, ptr %dict_key_value_ptr820.i, align 8
  %dict_key_tag_ptr824.i = getelementptr inbounds i32, ptr %dict_key_tags_base823.i, i64 %28
  %dict_key_tag825.i = load i32, ptr %dict_key_tag_ptr824.i, align 4
  %value_tag_eq826.i = icmp eq i32 %dict_key_tag825.i, 0
  %value_eq827.i = fcmp oeq double %dict_key_value821.i, 2.000000e+00
  %runtime_eq828.i = and i1 %value_eq827.i, %value_tag_eq826.i
  %dict_find_should_store829.i = and i1 %dict_find_not_found_yet817.i, %runtime_eq828.i
  %dict_find_next_result830.i = select i1 %dict_find_should_store829.i, i32 %dict_find_next83223372341.i, i32 %dict_find_next_result83023382340.i
  %dict_find_next832.i = add nuw i32 %dict_find_next83223372341.i, 1
  %dict_find_keep_going814.i = icmp ult i32 %dict_find_next832.i, %dict_next_len781.i
  br i1 %dict_find_keep_going814.i, label %dict_find_body811.i, label %dict_find_after812.i

dict_find_after812.i:                             ; preds = %dict_find_body811.i, %dict_grow_after751.i
  %dict_find_next_result8302338.lcssa.i = phi i32 [ -1, %dict_grow_after751.i ], [ %dict_find_next_result830.i, %dict_find_body811.i ]
  %dict_values_base835.i = load ptr, ptr %dict_values_slot.i, align 8
  %29 = sext i32 %dict_find_next_result8302338.lcssa.i to i64
  %dict_value_ptr836.i = getelementptr inbounds double, ptr %dict_values_base835.i, i64 %29
  %dict_value_tags_base838.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr839.i = getelementptr inbounds i32, ptr %dict_value_tags_base838.i, i64 %29
  %dict_value840.i = load double, ptr %dict_value_ptr836.i, align 8
  %dict_value_tag841.i = load i32, ptr %dict_value_tag_ptr839.i, align 4
  switch i32 %dict_value_tag841.i, label %print_number856.i [
    i32 1, label %print_bool852.i
    i32 5, label %print_list854.i
    i32 6, label %print_dict855.i
    i32 4, label %print_string853.i
  ]

print_bool852.i:                                  ; preds = %dict_find_after812.i
  %bool_true865.i = fcmp ueq double %dict_value840.i, 0.000000e+00
  br i1 %bool_true865.i, label %print_false867.i, label %print_true866.i

print_string853.i:                                ; preds = %dict_find_after812.i
  %string_id870.i = fptoui double %dict_value840.i to i32
  switch i32 %string_id870.i, label %print_after857.i [
    i32 0, label %print_string_0872.i
    i32 1, label %print_string_1873.i
  ]

print_list854.i:                                  ; preds = %dict_find_after812.i
  %putchar2232.i = tail call i32 @putchar(i32 91)
  %list_len_id877.i = fptoui double %dict_value840.i to i32
  %30 = sext i32 %list_len_id877.i to i64
  %list_length_ptr878.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %30
  %list_len879.i = load i32, ptr %list_length_ptr878.i, align 4
  %print_list_keep_going8852346.not.i = icmp eq i32 %list_len879.i, 0
  br i1 %print_list_keep_going8852346.not.i, label %print_list_after883.i, label %print_list_body882.lr.ph.i

print_list_body882.lr.ph.i:                       ; preds = %print_list854.i
  %list_value_base_slot892.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %30
  %list_value_base893.peel.i = load ptr, ptr %list_value_base_slot892.i, align 8
  %list_value898.peel.i = load double, ptr %list_value_base893.peel.i, align 8
  %print_inline_number_call900.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value898.peel.i)
  %print_list_keep_going885.peel.not.i = icmp eq i32 %list_len879.i, 1
  br i1 %print_list_keep_going885.peel.not.i, label %print_list_after883.i, label %print_list_body882.i

print_dict855.i:                                  ; preds = %dict_find_after812.i
  %putchar2229.i = tail call i32 @putchar(i32 123)
  %dict_len_id905.i = fptoui double %dict_value840.i to i32
  %31 = sext i32 %dict_len_id905.i to i64
  %dict_length_ptr906.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %31
  %dict_len907.i = load i32, ptr %dict_length_ptr906.i, align 4
  %print_dict_keep_going9142344.not.i = icmp eq i32 %dict_len907.i, 0
  br i1 %print_dict_keep_going9142344.not.i, label %print_dict_after912.i, label %print_dict_body911.lr.ph.i

print_dict_body911.lr.ph.i:                       ; preds = %print_dict855.i
  %dict_key_values_slot920.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %31
  %dict_values_slot928.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %31
  %dict_key_values_base921.peel.i = load ptr, ptr %dict_key_values_slot920.i, align 8
  %print_dict_key923.peel.i = load double, ptr %dict_key_values_base921.peel.i, align 8
  %dict_values_base929.peel.i = load ptr, ptr %dict_values_slot928.i, align 8
  %print_dict_value931.peel.i = load double, ptr %dict_values_base929.peel.i, align 8
  %print_inline_number_call936.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key923.peel.i)
  %print_dict_colon937.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call938.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value931.peel.i)
  %print_dict_keep_going914.peel.not.i = icmp eq i32 %dict_len907.i, 1
  br i1 %print_dict_keep_going914.peel.not.i, label %print_dict_after912.i, label %print_dict_body911.i

print_number856.i:                                ; preds = %dict_find_after812.i
  %print_number_call942.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value840.i)
  br label %print_after857.i

print_after857.i:                                 ; preds = %print_dict_after912.i, %print_list_after883.i, %print_string_1873.i, %print_string_0872.i, %print_false867.i, %print_true866.i, %print_number856.i, %print_string853.i
  %dict_len978.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going9852350.not.i = icmp eq i32 %dict_len978.i, 0
  br i1 %dict_find_keep_going9852350.not.i, label %dict_find_after983.i, label %dict_find_body982.lr.ph.i

dict_find_body982.lr.ph.i:                        ; preds = %print_after857.i
  %dict_key_values_base990.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base994.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body982.i

print_true866.i:                                  ; preds = %print_bool852.i
  %puts2236.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after857.i

print_false867.i:                                 ; preds = %print_bool852.i
  %puts2235.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after857.i

print_string_0872.i:                              ; preds = %print_string853.i
  %puts2228.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after857.i

print_string_1873.i:                              ; preds = %print_string853.i
  %puts2227.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after857.i

print_list_body882.i:                             ; preds = %print_list_body882.lr.ph.i, %print_list_body882.i
  %storemerge22332347.i = phi i32 [ %print_list_next902.i, %print_list_body882.i ], [ 1, %print_list_body882.lr.ph.i ]
  %print_list_comma_call890.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base893.i = load ptr, ptr %list_value_base_slot892.i, align 8
  %32 = sext i32 %storemerge22332347.i to i64
  %list_value_ptr894.i = getelementptr inbounds double, ptr %list_value_base893.i, i64 %32
  %list_value898.i = load double, ptr %list_value_ptr894.i, align 8
  %print_inline_number_call900.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value898.i)
  %print_list_next902.i = add nuw i32 %storemerge22332347.i, 1
  %print_list_keep_going885.i = icmp ult i32 %print_list_next902.i, %list_len879.i
  br i1 %print_list_keep_going885.i, label %print_list_body882.i, label %print_list_after883.i, !llvm.loop !5

print_list_after883.i:                            ; preds = %print_list_body882.i, %print_list_body882.lr.ph.i, %print_list854.i
  %puts2234.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after857.i

print_dict_body911.i:                             ; preds = %print_dict_body911.lr.ph.i, %print_dict_body911.i
  %storemerge22302345.i = phi i32 [ %print_dict_next940.i, %print_dict_body911.i ], [ 1, %print_dict_body911.lr.ph.i ]
  %print_dict_comma_call919.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base921.i = load ptr, ptr %dict_key_values_slot920.i, align 8
  %33 = sext i32 %storemerge22302345.i to i64
  %dict_key_value_ptr922.i = getelementptr inbounds double, ptr %dict_key_values_base921.i, i64 %33
  %print_dict_key923.i = load double, ptr %dict_key_value_ptr922.i, align 8
  %dict_values_base929.i = load ptr, ptr %dict_values_slot928.i, align 8
  %dict_value_ptr930.i = getelementptr inbounds double, ptr %dict_values_base929.i, i64 %33
  %print_dict_value931.i = load double, ptr %dict_value_ptr930.i, align 8
  %print_inline_number_call936.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key923.i)
  %print_dict_colon937.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call938.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value931.i)
  %print_dict_next940.i = add nuw i32 %storemerge22302345.i, 1
  %print_dict_keep_going914.i = icmp ult i32 %print_dict_next940.i, %dict_len907.i
  br i1 %print_dict_keep_going914.i, label %print_dict_body911.i, label %print_dict_after912.i, !llvm.loop !6

print_dict_after912.i:                            ; preds = %print_dict_body911.i, %print_dict_body911.lr.ph.i, %print_dict855.i
  %puts2231.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after857.i

dict_find_body982.i:                              ; preds = %dict_find_body982.i, %dict_find_body982.lr.ph.i
  %dict_find_next100323482352.i = phi i32 [ 0, %dict_find_body982.lr.ph.i ], [ %dict_find_next1003.i, %dict_find_body982.i ]
  %dict_find_next_result100123492351.i = phi i32 [ -1, %dict_find_body982.lr.ph.i ], [ %dict_find_next_result1001.i, %dict_find_body982.i ]
  %dict_find_not_found_yet988.i = icmp eq i32 %dict_find_next_result100123492351.i, -1
  %34 = sext i32 %dict_find_next100323482352.i to i64
  %dict_key_value_ptr991.i = getelementptr inbounds double, ptr %dict_key_values_base990.i, i64 %34
  %dict_key_value992.i = load double, ptr %dict_key_value_ptr991.i, align 8
  %dict_key_tag_ptr995.i = getelementptr inbounds i32, ptr %dict_key_tags_base994.i, i64 %34
  %dict_key_tag996.i = load i32, ptr %dict_key_tag_ptr995.i, align 4
  %value_tag_eq997.i = icmp eq i32 %dict_key_tag996.i, 0
  %value_eq998.i = fcmp oeq double %dict_key_value992.i, 3.000000e+00
  %runtime_eq999.i = and i1 %value_eq998.i, %value_tag_eq997.i
  %dict_find_should_store1000.i = and i1 %dict_find_not_found_yet988.i, %runtime_eq999.i
  %dict_find_next_result1001.i = select i1 %dict_find_should_store1000.i, i32 %dict_find_next100323482352.i, i32 %dict_find_next_result100123492351.i
  %dict_find_next1003.i = add nuw i32 %dict_find_next100323482352.i, 1
  %dict_find_keep_going985.i = icmp ult i32 %dict_find_next1003.i, %dict_len978.i
  br i1 %dict_find_keep_going985.i, label %dict_find_body982.i, label %dict_find_after983.i

dict_find_after983.i:                             ; preds = %dict_find_body982.i, %print_after857.i
  %dict_find_next_result10012349.lcssa.i = phi i32 [ -1, %print_after857.i ], [ %dict_find_next_result1001.i, %dict_find_body982.i ]
  %dict_values_base1006.i = load ptr, ptr %dict_values_slot.i, align 8
  %35 = sext i32 %dict_find_next_result10012349.lcssa.i to i64
  %dict_value_ptr1007.i = getelementptr inbounds double, ptr %dict_values_base1006.i, i64 %35
  %dict_value_tags_base1009.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr1010.i = getelementptr inbounds i32, ptr %dict_value_tags_base1009.i, i64 %35
  %dict_value1011.i = load double, ptr %dict_value_ptr1007.i, align 8
  %dict_value_tag1012.i = load i32, ptr %dict_value_tag_ptr1010.i, align 4
  switch i32 %dict_value_tag1012.i, label %print_number1027.i [
    i32 1, label %print_bool1023.i
    i32 5, label %print_list1025.i
    i32 6, label %print_dict1026.i
    i32 4, label %print_string1024.i
  ]

print_bool1023.i:                                 ; preds = %dict_find_after983.i
  %bool_true1036.i = fcmp ueq double %dict_value1011.i, 0.000000e+00
  br i1 %bool_true1036.i, label %print_false1038.i, label %print_true1037.i

print_string1024.i:                               ; preds = %dict_find_after983.i
  %string_id1041.i = fptoui double %dict_value1011.i to i32
  switch i32 %string_id1041.i, label %print_after1028.i [
    i32 0, label %print_string_01043.i
    i32 1, label %print_string_11044.i
  ]

print_list1025.i:                                 ; preds = %dict_find_after983.i
  %putchar2242.i = tail call i32 @putchar(i32 91)
  %list_len_id1048.i = fptoui double %dict_value1011.i to i32
  %36 = sext i32 %list_len_id1048.i to i64
  %list_length_ptr1049.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %36
  %list_len1050.i = load i32, ptr %list_length_ptr1049.i, align 4
  %print_list_keep_going10562357.not.i = icmp eq i32 %list_len1050.i, 0
  br i1 %print_list_keep_going10562357.not.i, label %print_list_after1054.i, label %print_list_body1053.lr.ph.i

print_list_body1053.lr.ph.i:                      ; preds = %print_list1025.i
  %list_value_base_slot1063.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %36
  %list_value_base1064.peel.i = load ptr, ptr %list_value_base_slot1063.i, align 8
  %list_value1069.peel.i = load double, ptr %list_value_base1064.peel.i, align 8
  %print_inline_number_call1071.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1069.peel.i)
  %print_list_keep_going1056.peel.not.i = icmp eq i32 %list_len1050.i, 1
  br i1 %print_list_keep_going1056.peel.not.i, label %print_list_after1054.i, label %print_list_body1053.i

print_dict1026.i:                                 ; preds = %dict_find_after983.i
  %putchar2239.i = tail call i32 @putchar(i32 123)
  %dict_len_id1076.i = fptoui double %dict_value1011.i to i32
  %37 = sext i32 %dict_len_id1076.i to i64
  %dict_length_ptr1077.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %37
  %dict_len1078.i = load i32, ptr %dict_length_ptr1077.i, align 4
  %print_dict_keep_going10852355.not.i = icmp eq i32 %dict_len1078.i, 0
  br i1 %print_dict_keep_going10852355.not.i, label %print_dict_after1083.i, label %print_dict_body1082.lr.ph.i

print_dict_body1082.lr.ph.i:                      ; preds = %print_dict1026.i
  %dict_key_values_slot1091.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %37
  %dict_values_slot1099.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %37
  %dict_key_values_base1092.peel.i = load ptr, ptr %dict_key_values_slot1091.i, align 8
  %print_dict_key1094.peel.i = load double, ptr %dict_key_values_base1092.peel.i, align 8
  %dict_values_base1100.peel.i = load ptr, ptr %dict_values_slot1099.i, align 8
  %print_dict_value1102.peel.i = load double, ptr %dict_values_base1100.peel.i, align 8
  %print_inline_number_call1107.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1094.peel.i)
  %print_dict_colon1108.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1109.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1102.peel.i)
  %print_dict_keep_going1085.peel.not.i = icmp eq i32 %dict_len1078.i, 1
  br i1 %print_dict_keep_going1085.peel.not.i, label %print_dict_after1083.i, label %print_dict_body1082.i

print_number1027.i:                               ; preds = %dict_find_after983.i
  %print_number_call1113.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value1011.i)
  br label %print_after1028.i

print_after1028.i:                                ; preds = %print_dict_after1083.i, %print_list_after1054.i, %print_string_11044.i, %print_string_01043.i, %print_false1038.i, %print_true1037.i, %print_number1027.i, %print_string1024.i
  %dict_len1138.i = load i32, ptr %dict_length_ptr.i, align 4
  %len_f64.i = uitofp i32 %dict_len1138.i to double
  %print_number_call1239.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %len_f64.i)
  %putchar2247.i = tail call i32 @putchar(i32 123)
  %dict_len1317.i = load i32, ptr %dict_length_ptr.i, align 4
  %print_dict_keep_going13242359.not.i = icmp eq i32 %dict_len1317.i, 0
  br i1 %print_dict_keep_going13242359.not.i, label %print_dict_after1322.i, label %print_dict_body1321.lr.ph.i

print_dict_body1321.lr.ph.i:                      ; preds = %print_after1028.i
  %dict_key_values_base1331.peel.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %print_dict_key1333.peel.i = load double, ptr %dict_key_values_base1331.peel.i, align 8
  %dict_values_base1339.peel.i = load ptr, ptr %dict_values_slot.i, align 8
  %print_dict_value1341.peel.i = load double, ptr %dict_values_base1339.peel.i, align 8
  %print_inline_number_call1346.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1333.peel.i)
  %print_dict_colon1347.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1348.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1341.peel.i)
  %print_dict_keep_going1324.peel.not.i = icmp eq i32 %dict_len1317.i, 1
  br i1 %print_dict_keep_going1324.peel.not.i, label %print_dict_after1322.i, label %print_dict_body1321.i

print_true1037.i:                                 ; preds = %print_bool1023.i
  %puts2246.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after1028.i

print_false1038.i:                                ; preds = %print_bool1023.i
  %puts2245.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after1028.i

print_string_01043.i:                             ; preds = %print_string1024.i
  %puts2238.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after1028.i

print_string_11044.i:                             ; preds = %print_string1024.i
  %puts2237.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after1028.i

print_list_body1053.i:                            ; preds = %print_list_body1053.lr.ph.i, %print_list_body1053.i
  %storemerge22432358.i = phi i32 [ %print_list_next1073.i, %print_list_body1053.i ], [ 1, %print_list_body1053.lr.ph.i ]
  %print_list_comma_call1061.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base1064.i = load ptr, ptr %list_value_base_slot1063.i, align 8
  %38 = sext i32 %storemerge22432358.i to i64
  %list_value_ptr1065.i = getelementptr inbounds double, ptr %list_value_base1064.i, i64 %38
  %list_value1069.i = load double, ptr %list_value_ptr1065.i, align 8
  %print_inline_number_call1071.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1069.i)
  %print_list_next1073.i = add nuw i32 %storemerge22432358.i, 1
  %print_list_keep_going1056.i = icmp ult i32 %print_list_next1073.i, %list_len1050.i
  br i1 %print_list_keep_going1056.i, label %print_list_body1053.i, label %print_list_after1054.i, !llvm.loop !7

print_list_after1054.i:                           ; preds = %print_list_body1053.i, %print_list_body1053.lr.ph.i, %print_list1025.i
  %puts2244.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after1028.i

print_dict_body1082.i:                            ; preds = %print_dict_body1082.lr.ph.i, %print_dict_body1082.i
  %storemerge22402356.i = phi i32 [ %print_dict_next1111.i, %print_dict_body1082.i ], [ 1, %print_dict_body1082.lr.ph.i ]
  %print_dict_comma_call1090.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base1092.i = load ptr, ptr %dict_key_values_slot1091.i, align 8
  %39 = sext i32 %storemerge22402356.i to i64
  %dict_key_value_ptr1093.i = getelementptr inbounds double, ptr %dict_key_values_base1092.i, i64 %39
  %print_dict_key1094.i = load double, ptr %dict_key_value_ptr1093.i, align 8
  %dict_values_base1100.i = load ptr, ptr %dict_values_slot1099.i, align 8
  %dict_value_ptr1101.i = getelementptr inbounds double, ptr %dict_values_base1100.i, i64 %39
  %print_dict_value1102.i = load double, ptr %dict_value_ptr1101.i, align 8
  %print_inline_number_call1107.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1094.i)
  %print_dict_colon1108.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1109.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1102.i)
  %print_dict_next1111.i = add nuw i32 %storemerge22402356.i, 1
  %print_dict_keep_going1085.i = icmp ult i32 %print_dict_next1111.i, %dict_len1078.i
  br i1 %print_dict_keep_going1085.i, label %print_dict_body1082.i, label %print_dict_after1083.i, !llvm.loop !8

print_dict_after1083.i:                           ; preds = %print_dict_body1082.i, %print_dict_body1082.lr.ph.i, %print_dict1026.i
  %puts2241.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after1028.i

print_dict_body1321.i:                            ; preds = %print_dict_body1321.lr.ph.i, %print_dict_body1321.i
  %storemerge22482360.i = phi i32 [ %print_dict_next1350.i, %print_dict_body1321.i ], [ 1, %print_dict_body1321.lr.ph.i ]
  %print_dict_comma_call1329.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base1331.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %40 = sext i32 %storemerge22482360.i to i64
  %dict_key_value_ptr1332.i = getelementptr inbounds double, ptr %dict_key_values_base1331.i, i64 %40
  %print_dict_key1333.i = load double, ptr %dict_key_value_ptr1332.i, align 8
  %dict_values_base1339.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr1340.i = getelementptr inbounds double, ptr %dict_values_base1339.i, i64 %40
  %print_dict_value1341.i = load double, ptr %dict_value_ptr1340.i, align 8
  %print_inline_number_call1346.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1333.i)
  %print_dict_colon1347.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1348.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1341.i)
  %print_dict_next1350.i = add nuw i32 %storemerge22482360.i, 1
  %print_dict_keep_going1324.i = icmp ult i32 %print_dict_next1350.i, %dict_len1317.i
  br i1 %print_dict_keep_going1324.i, label %print_dict_body1321.i, label %print_dict_after1322.i, !llvm.loop !9

print_dict_after1322.i:                           ; preds = %print_dict_body1321.i, %print_dict_body1321.lr.ph.i, %print_after1028.i
  %puts2249.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  %list_id1371.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1372.i = add i32 %list_id1371.i, 1
  store i32 %next_list_id1372.i, ptr @pyib_next_list_id, align 4
  %41 = sext i32 %list_id1371.i to i64
  %list_length_ptr1373.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %41
  store i32 0, ptr %list_length_ptr1373.i, align 4
  %list_capacity_ptr1374.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %41
  store i32 8, ptr %list_capacity_ptr1374.i, align 4
  %list_values_alloc1375.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1376.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot1377.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %41
  %list_tag_base_slot1378.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %41
  store ptr %list_values_alloc1375.i, ptr %list_value_base_slot1377.i, align 8
  store ptr %list_tags_alloc1376.i, ptr %list_tag_base_slot1378.i, align 8
  %list_len1382.i = load i32, ptr %list_length_ptr1373.i, align 4
  %list_capacity1385.i = load i32, ptr %list_capacity_ptr1374.i, align 4
  %list_needs_growth1386.not.i = icmp ult i32 %list_len1382.i, %list_capacity1385.i
  br i1 %list_needs_growth1386.not.i, label %list_grow_after1388.i, label %list_grow1387.i

list_grow1387.i:                                  ; preds = %print_dict_after1322.i
  %list_capacity_doubled1389.i = shl i32 %list_capacity1385.i, 1
  %list_required_capacity1390.i = add i32 %list_len1382.i, 1
  %list_new_capacity1392.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1389.i, i32 %list_required_capacity1390.i)
  %list_value_bytes1393.i = shl i32 %list_new_capacity1392.i, 3
  %list_tag_bytes1394.i = shl i32 %list_new_capacity1392.i, 2
  %new_list_values1399.i = tail call ptr @realloc(ptr %list_values_alloc1375.i, i32 %list_value_bytes1393.i)
  %new_list_tags1400.i = tail call ptr @realloc(ptr %list_tags_alloc1376.i, i32 %list_tag_bytes1394.i)
  store ptr %new_list_values1399.i, ptr %list_value_base_slot1377.i, align 8
  store ptr %new_list_tags1400.i, ptr %list_tag_base_slot1378.i, align 8
  store i32 %list_new_capacity1392.i, ptr %list_capacity_ptr1374.i, align 4
  br label %list_grow_after1388.i

list_grow_after1388.i:                            ; preds = %list_grow1387.i, %print_dict_after1322.i
  %list_value_base1403.i = load ptr, ptr %list_value_base_slot1377.i, align 8
  %42 = sext i32 %list_len1382.i to i64
  %list_value_ptr1404.i = getelementptr inbounds double, ptr %list_value_base1403.i, i64 %42
  %list_tag_base1406.i = load ptr, ptr %list_tag_base_slot1378.i, align 8
  %list_tag_ptr1407.i = getelementptr inbounds i32, ptr %list_tag_base1406.i, i64 %42
  store double 0.000000e+00, ptr %list_value_ptr1404.i, align 8
  store i32 4, ptr %list_tag_ptr1407.i, align 4
  %list_len_inc1408.i = add i32 %list_len1382.i, 1
  store i32 %list_len_inc1408.i, ptr %list_length_ptr1373.i, align 4
  %list_capacity1414.i = load i32, ptr %list_capacity_ptr1374.i, align 4
  %list_needs_growth1415.not.i = icmp ult i32 %list_len_inc1408.i, %list_capacity1414.i
  br i1 %list_needs_growth1415.not.i, label %list_grow_after1417.i, label %list_grow1416.i

list_grow1416.i:                                  ; preds = %list_grow_after1388.i
  %list_capacity_doubled1418.i = shl i32 %list_capacity1414.i, 1
  %list_required_capacity1419.i = add i32 %list_len1382.i, 2
  %list_new_capacity1421.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1418.i, i32 %list_required_capacity1419.i)
  %list_value_bytes1422.i = shl i32 %list_new_capacity1421.i, 3
  %list_tag_bytes1423.i = shl i32 %list_new_capacity1421.i, 2
  %old_list_values1426.i = load ptr, ptr %list_value_base_slot1377.i, align 8
  %old_list_tags1427.i = load ptr, ptr %list_tag_base_slot1378.i, align 8
  %new_list_values1428.i = tail call ptr @realloc(ptr %old_list_values1426.i, i32 %list_value_bytes1422.i)
  %new_list_tags1429.i = tail call ptr @realloc(ptr %old_list_tags1427.i, i32 %list_tag_bytes1423.i)
  store ptr %new_list_values1428.i, ptr %list_value_base_slot1377.i, align 8
  store ptr %new_list_tags1429.i, ptr %list_tag_base_slot1378.i, align 8
  store i32 %list_new_capacity1421.i, ptr %list_capacity_ptr1374.i, align 4
  br label %list_grow_after1417.i

list_grow_after1417.i:                            ; preds = %list_grow1416.i, %list_grow_after1388.i
  %list_value_base1432.i = load ptr, ptr %list_value_base_slot1377.i, align 8
  %43 = sext i32 %list_len_inc1408.i to i64
  %list_value_ptr1433.i = getelementptr inbounds double, ptr %list_value_base1432.i, i64 %43
  %list_tag_base1435.i = load ptr, ptr %list_tag_base_slot1378.i, align 8
  %list_tag_ptr1436.i = getelementptr inbounds i32, ptr %list_tag_base1435.i, i64 %43
  store double 1.000000e+00, ptr %list_value_ptr1433.i, align 8
  store i32 4, ptr %list_tag_ptr1436.i, align 4
  %list_len_inc1437.i = add i32 %list_len1382.i, 2
  store i32 %list_len_inc1437.i, ptr %list_length_ptr1373.i, align 4
  %dict_id1460.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id1461.i = add i32 %dict_id1460.i, 1
  store i32 %next_dict_id1461.i, ptr @pyib_next_dict_id, align 4
  %44 = sext i32 %dict_id1460.i to i64
  %dict_length_ptr1462.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %44
  store i32 0, ptr %dict_length_ptr1462.i, align 4
  %dict_capacity_ptr1463.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_capacities, i64 0, i64 %44
  store i32 8, ptr %dict_capacity_ptr1463.i, align 4
  %dict_key_values_alloc1464.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc1465.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc1466.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc1467.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot1468.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %44
  store ptr %dict_key_values_alloc1464.i, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags_slot1469.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %44
  store ptr %dict_key_tags_alloc1465.i, ptr %dict_key_tags_slot1469.i, align 8
  %dict_values_slot1470.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %44
  store ptr %dict_values_alloc1466.i, ptr %dict_values_slot1470.i, align 8
  %dict_value_tags_slot1471.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %44
  store ptr %dict_value_tags_alloc1467.i, ptr %dict_value_tags_slot1471.i, align 8
  %list_value_base1475.i = load ptr, ptr %list_value_base_slot1377.i, align 8
  %list_tag_base1478.i = load ptr, ptr %list_tag_base_slot1378.i, align 8
  %list_value1480.i = load double, ptr %list_value_base1475.i, align 8
  %list_tag1481.i = load i32, ptr %list_tag_base1478.i, align 4
  %dict_len1484.i = load i32, ptr %dict_length_ptr1462.i, align 4
  %dict_find_keep_going14912363.not.i = icmp eq i32 %dict_len1484.i, 0
  br i1 %dict_find_keep_going14912363.not.i, label %dict_find_after1489.i, label %dict_find_body1488.i

dict_find_body1488.i:                             ; preds = %list_grow_after1417.i, %dict_find_body1488.i
  %dict_find_next150923612365.i = phi i32 [ %dict_find_next1509.i, %dict_find_body1488.i ], [ 0, %list_grow_after1417.i ]
  %dict_find_next_result150723622364.i = phi i32 [ %dict_find_next_result1507.i, %dict_find_body1488.i ], [ -1, %list_grow_after1417.i ]
  %dict_find_not_found_yet1494.i = icmp eq i32 %dict_find_next_result150723622364.i, -1
  %45 = sext i32 %dict_find_next150923612365.i to i64
  %dict_key_value_ptr1497.i = getelementptr inbounds double, ptr %dict_key_values_alloc1464.i, i64 %45
  %dict_key_value1498.i = load double, ptr %dict_key_value_ptr1497.i, align 8
  %dict_key_tag_ptr1501.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc1465.i, i64 %45
  %dict_key_tag1502.i = load i32, ptr %dict_key_tag_ptr1501.i, align 4
  %value_tag_eq1503.i = icmp eq i32 %dict_key_tag1502.i, %list_tag1481.i
  %value_eq1504.i = fcmp oeq double %dict_key_value1498.i, %list_value1480.i
  %runtime_eq1505.i = and i1 %value_eq1504.i, %value_tag_eq1503.i
  %dict_find_should_store1506.i = and i1 %dict_find_not_found_yet1494.i, %runtime_eq1505.i
  %dict_find_next_result1507.i = select i1 %dict_find_should_store1506.i, i32 %dict_find_next150923612365.i, i32 %dict_find_next_result150723622364.i
  %dict_find_next1509.i = add nuw i32 %dict_find_next150923612365.i, 1
  %dict_find_keep_going1491.i = icmp ult i32 %dict_find_next1509.i, %dict_len1484.i
  br i1 %dict_find_keep_going1491.i, label %dict_find_body1488.i, label %dict_find_after1489.i

dict_find_after1489.i:                            ; preds = %dict_find_body1488.i, %list_grow_after1417.i
  %dict_find_next_result15072362.lcssa.i = phi i32 [ -1, %list_grow_after1417.i ], [ %dict_find_next_result1507.i, %dict_find_body1488.i ]
  %dict_not_found1511.i = icmp eq i32 %dict_find_next_result15072362.lcssa.i, -1
  %dict_capacity1513.i = load i32, ptr %dict_capacity_ptr1463.i, align 4
  %dict_needs_growth1514.not.i = icmp ult i32 %dict_len1484.i, %dict_capacity1513.i
  br i1 %dict_needs_growth1514.not.i, label %dict_grow_after1516.i, label %dict_grow1515.i

dict_grow1515.i:                                  ; preds = %dict_find_after1489.i
  %dict_capacity_doubled1517.i = shl i32 %dict_capacity1513.i, 1
  %dict_value_bytes1518.i = shl i32 %dict_capacity1513.i, 4
  %dict_tag_bytes1519.i = shl i32 %dict_capacity1513.i, 3
  %dict_key_values1525.i = tail call ptr @realloc(ptr %dict_key_values_alloc1464.i, i32 %dict_value_bytes1518.i)
  store ptr %dict_key_values1525.i, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags1526.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tags1527.i = tail call ptr @realloc(ptr %dict_key_tags1526.i, i32 %dict_tag_bytes1519.i)
  store ptr %dict_key_tags1527.i, ptr %dict_key_tags_slot1469.i, align 8
  %dict_values1528.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_values1529.i = tail call ptr @realloc(ptr %dict_values1528.i, i32 %dict_value_bytes1518.i)
  store ptr %dict_values1529.i, ptr %dict_values_slot1470.i, align 8
  %dict_value_tags1530.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tags1531.i = tail call ptr @realloc(ptr %dict_value_tags1530.i, i32 %dict_tag_bytes1519.i)
  store ptr %dict_value_tags1531.i, ptr %dict_value_tags_slot1471.i, align 8
  store i32 %dict_capacity_doubled1517.i, ptr %dict_capacity_ptr1463.i, align 4
  br label %dict_grow_after1516.i

dict_grow_after1516.i:                            ; preds = %dict_grow1515.i, %dict_find_after1489.i
  %dict_store_index1532.i = select i1 %dict_not_found1511.i, i32 %dict_len1484.i, i32 %dict_find_next_result15072362.lcssa.i
  %dict_key_values_base1534.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %46 = sext i32 %dict_store_index1532.i to i64
  %dict_key_value_ptr1535.i = getelementptr inbounds double, ptr %dict_key_values_base1534.i, i64 %46
  store double %list_value1480.i, ptr %dict_key_value_ptr1535.i, align 8
  %dict_key_tags_base1537.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tag_ptr1538.i = getelementptr inbounds i32, ptr %dict_key_tags_base1537.i, i64 %46
  store i32 %list_tag1481.i, ptr %dict_key_tag_ptr1538.i, align 4
  %dict_values_base1540.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_value_ptr1541.i = getelementptr inbounds double, ptr %dict_values_base1540.i, i64 %46
  store double 4.000000e+00, ptr %dict_value_ptr1541.i, align 8
  %dict_value_tags_base1543.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tag_ptr1544.i = getelementptr inbounds i32, ptr %dict_value_tags_base1543.i, i64 %46
  store i32 0, ptr %dict_value_tag_ptr1544.i, align 4
  %dict_len_inc1545.i = zext i1 %dict_not_found1511.i to i32
  %dict_next_len1546.i = add i32 %dict_len1484.i, %dict_len_inc1545.i
  store i32 %dict_next_len1546.i, ptr %dict_length_ptr1462.i, align 4
  %list_value_base1549.i = load ptr, ptr %list_value_base_slot1377.i, align 8
  %list_value_ptr1550.i = getelementptr inbounds nuw i8, ptr %list_value_base1549.i, i64 8
  %list_tag_base1552.i = load ptr, ptr %list_tag_base_slot1378.i, align 8
  %list_tag_ptr1553.i = getelementptr inbounds nuw i8, ptr %list_tag_base1552.i, i64 4
  %list_value1554.i = load double, ptr %list_value_ptr1550.i, align 8
  %list_tag1555.i = load i32, ptr %list_tag_ptr1553.i, align 4
  %dict_find_keep_going15652370.not.i = icmp eq i32 %dict_next_len1546.i, 0
  br i1 %dict_find_keep_going15652370.not.i, label %dict_find_after1563.i, label %dict_find_body1562.lr.ph.i

dict_find_body1562.lr.ph.i:                       ; preds = %dict_grow_after1516.i
  %dict_key_values_base1570.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags_base1574.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  br label %dict_find_body1562.i

dict_find_body1562.i:                             ; preds = %dict_find_body1562.i, %dict_find_body1562.lr.ph.i
  %dict_find_next158323682372.i = phi i32 [ 0, %dict_find_body1562.lr.ph.i ], [ %dict_find_next1583.i, %dict_find_body1562.i ]
  %dict_find_next_result158123692371.i = phi i32 [ -1, %dict_find_body1562.lr.ph.i ], [ %dict_find_next_result1581.i, %dict_find_body1562.i ]
  %dict_find_not_found_yet1568.i = icmp eq i32 %dict_find_next_result158123692371.i, -1
  %47 = sext i32 %dict_find_next158323682372.i to i64
  %dict_key_value_ptr1571.i = getelementptr inbounds double, ptr %dict_key_values_base1570.i, i64 %47
  %dict_key_value1572.i = load double, ptr %dict_key_value_ptr1571.i, align 8
  %dict_key_tag_ptr1575.i = getelementptr inbounds i32, ptr %dict_key_tags_base1574.i, i64 %47
  %dict_key_tag1576.i = load i32, ptr %dict_key_tag_ptr1575.i, align 4
  %value_tag_eq1577.i = icmp eq i32 %dict_key_tag1576.i, %list_tag1555.i
  %value_eq1578.i = fcmp oeq double %dict_key_value1572.i, %list_value1554.i
  %runtime_eq1579.i = and i1 %value_eq1578.i, %value_tag_eq1577.i
  %dict_find_should_store1580.i = and i1 %dict_find_not_found_yet1568.i, %runtime_eq1579.i
  %dict_find_next_result1581.i = select i1 %dict_find_should_store1580.i, i32 %dict_find_next158323682372.i, i32 %dict_find_next_result158123692371.i
  %dict_find_next1583.i = add nuw i32 %dict_find_next158323682372.i, 1
  %dict_find_keep_going1565.i = icmp ult i32 %dict_find_next1583.i, %dict_next_len1546.i
  br i1 %dict_find_keep_going1565.i, label %dict_find_body1562.i, label %dict_find_after1563.i

dict_find_after1563.i:                            ; preds = %dict_find_body1562.i, %dict_grow_after1516.i
  %dict_find_next_result15812369.lcssa.i = phi i32 [ -1, %dict_grow_after1516.i ], [ %dict_find_next_result1581.i, %dict_find_body1562.i ]
  %dict_not_found1585.i = icmp eq i32 %dict_find_next_result15812369.lcssa.i, -1
  %dict_capacity1587.i = load i32, ptr %dict_capacity_ptr1463.i, align 4
  %dict_needs_growth1588.not.i = icmp ult i32 %dict_next_len1546.i, %dict_capacity1587.i
  br i1 %dict_needs_growth1588.not.i, label %dict_grow_after1590.i, label %dict_grow1589.i

dict_grow1589.i:                                  ; preds = %dict_find_after1563.i
  %dict_capacity_doubled1591.i = shl i32 %dict_capacity1587.i, 1
  %dict_value_bytes1592.i = shl i32 %dict_capacity1587.i, 4
  %dict_tag_bytes1593.i = shl i32 %dict_capacity1587.i, 3
  %dict_key_values1598.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_values1599.i = tail call ptr @realloc(ptr %dict_key_values1598.i, i32 %dict_value_bytes1592.i)
  store ptr %dict_key_values1599.i, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags1600.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tags1601.i = tail call ptr @realloc(ptr %dict_key_tags1600.i, i32 %dict_tag_bytes1593.i)
  store ptr %dict_key_tags1601.i, ptr %dict_key_tags_slot1469.i, align 8
  %dict_values1602.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_values1603.i = tail call ptr @realloc(ptr %dict_values1602.i, i32 %dict_value_bytes1592.i)
  store ptr %dict_values1603.i, ptr %dict_values_slot1470.i, align 8
  %dict_value_tags1604.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tags1605.i = tail call ptr @realloc(ptr %dict_value_tags1604.i, i32 %dict_tag_bytes1593.i)
  store ptr %dict_value_tags1605.i, ptr %dict_value_tags_slot1471.i, align 8
  store i32 %dict_capacity_doubled1591.i, ptr %dict_capacity_ptr1463.i, align 4
  br label %dict_grow_after1590.i

dict_grow_after1590.i:                            ; preds = %dict_grow1589.i, %dict_find_after1563.i
  %dict_store_index1606.i = select i1 %dict_not_found1585.i, i32 %dict_next_len1546.i, i32 %dict_find_next_result15812369.lcssa.i
  %dict_key_values_base1608.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %48 = sext i32 %dict_store_index1606.i to i64
  %dict_key_value_ptr1609.i = getelementptr inbounds double, ptr %dict_key_values_base1608.i, i64 %48
  store double %list_value1554.i, ptr %dict_key_value_ptr1609.i, align 8
  %dict_key_tags_base1611.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tag_ptr1612.i = getelementptr inbounds i32, ptr %dict_key_tags_base1611.i, i64 %48
  store i32 %list_tag1555.i, ptr %dict_key_tag_ptr1612.i, align 4
  %dict_values_base1614.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_value_ptr1615.i = getelementptr inbounds double, ptr %dict_values_base1614.i, i64 %48
  store double 5.000000e+00, ptr %dict_value_ptr1615.i, align 8
  %dict_value_tags_base1617.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tag_ptr1618.i = getelementptr inbounds i32, ptr %dict_value_tags_base1617.i, i64 %48
  store i32 0, ptr %dict_value_tag_ptr1618.i, align 4
  %dict_len_inc1619.i = zext i1 %dict_not_found1585.i to i32
  %dict_next_len1620.i = add i32 %dict_next_len1546.i, %dict_len_inc1619.i
  store i32 %dict_next_len1620.i, ptr %dict_length_ptr1462.i, align 4
  %dict_find_keep_going16632377.not.i = icmp eq i32 %dict_next_len1620.i, 0
  br i1 %dict_find_keep_going16632377.not.i, label %dict_find_after1661.i, label %dict_find_body1660.lr.ph.i

dict_find_body1660.lr.ph.i:                       ; preds = %dict_grow_after1590.i
  %dict_key_values_base1668.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags_base1672.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  br label %dict_find_body1660.i

dict_find_body1660.i:                             ; preds = %dict_find_body1660.i, %dict_find_body1660.lr.ph.i
  %dict_find_next168123752379.i = phi i32 [ 0, %dict_find_body1660.lr.ph.i ], [ %dict_find_next1681.i, %dict_find_body1660.i ]
  %dict_find_next_result167923762378.i = phi i32 [ -1, %dict_find_body1660.lr.ph.i ], [ %dict_find_next_result1679.i, %dict_find_body1660.i ]
  %dict_find_not_found_yet1666.i = icmp eq i32 %dict_find_next_result167923762378.i, -1
  %49 = sext i32 %dict_find_next168123752379.i to i64
  %dict_key_value_ptr1669.i = getelementptr inbounds double, ptr %dict_key_values_base1668.i, i64 %49
  %dict_key_value1670.i = load double, ptr %dict_key_value_ptr1669.i, align 8
  %dict_key_tag_ptr1673.i = getelementptr inbounds i32, ptr %dict_key_tags_base1672.i, i64 %49
  %dict_key_tag1674.i = load i32, ptr %dict_key_tag_ptr1673.i, align 4
  %value_tag_eq1675.i = icmp eq i32 %dict_key_tag1674.i, 4
  %value_eq1676.i = fcmp oeq double %dict_key_value1670.i, 0.000000e+00
  %runtime_eq1677.i = and i1 %value_eq1676.i, %value_tag_eq1675.i
  %dict_find_should_store1678.i = and i1 %dict_find_not_found_yet1666.i, %runtime_eq1677.i
  %dict_find_next_result1679.i = select i1 %dict_find_should_store1678.i, i32 %dict_find_next168123752379.i, i32 %dict_find_next_result167923762378.i
  %dict_find_next1681.i = add nuw i32 %dict_find_next168123752379.i, 1
  %dict_find_keep_going1663.i = icmp ult i32 %dict_find_next1681.i, %dict_next_len1620.i
  br i1 %dict_find_keep_going1663.i, label %dict_find_body1660.i, label %dict_find_after1661.i

dict_find_after1661.i:                            ; preds = %dict_find_body1660.i, %dict_grow_after1590.i
  %dict_find_next_result16792376.lcssa.i = phi i32 [ -1, %dict_grow_after1590.i ], [ %dict_find_next_result1679.i, %dict_find_body1660.i ]
  %dict_values_base1684.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %50 = sext i32 %dict_find_next_result16792376.lcssa.i to i64
  %dict_value_ptr1685.i = getelementptr inbounds double, ptr %dict_values_base1684.i, i64 %50
  %dict_value_tags_base1687.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tag_ptr1688.i = getelementptr inbounds i32, ptr %dict_value_tags_base1687.i, i64 %50
  %dict_value1689.i = load double, ptr %dict_value_ptr1685.i, align 8
  %dict_value_tag1690.i = load i32, ptr %dict_value_tag_ptr1688.i, align 4
  switch i32 %dict_value_tag1690.i, label %print_number1705.i [
    i32 1, label %print_bool1701.i
    i32 5, label %print_list1703.i
    i32 6, label %print_dict1704.i
    i32 4, label %print_string1702.i
  ]

print_bool1701.i:                                 ; preds = %dict_find_after1661.i
  %bool_true1714.i = fcmp ueq double %dict_value1689.i, 0.000000e+00
  br i1 %bool_true1714.i, label %print_false1716.i, label %print_true1715.i

print_string1702.i:                               ; preds = %dict_find_after1661.i
  %string_id1719.i = fptoui double %dict_value1689.i to i32
  switch i32 %string_id1719.i, label %print_after1706.i [
    i32 0, label %print_string_01721.i
    i32 1, label %print_string_11722.i
  ]

print_list1703.i:                                 ; preds = %dict_find_after1661.i
  %putchar2255.i = tail call i32 @putchar(i32 91)
  %list_len_id1726.i = fptoui double %dict_value1689.i to i32
  %51 = sext i32 %list_len_id1726.i to i64
  %list_length_ptr1727.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %51
  %list_len1728.i = load i32, ptr %list_length_ptr1727.i, align 4
  %print_list_keep_going17342384.not.i = icmp eq i32 %list_len1728.i, 0
  br i1 %print_list_keep_going17342384.not.i, label %print_list_after1732.i, label %print_list_body1731.lr.ph.i

print_list_body1731.lr.ph.i:                      ; preds = %print_list1703.i
  %list_value_base_slot1741.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %51
  %list_value_base1742.peel.i = load ptr, ptr %list_value_base_slot1741.i, align 8
  %list_value1747.peel.i = load double, ptr %list_value_base1742.peel.i, align 8
  %print_inline_number_call1749.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1747.peel.i)
  %print_list_keep_going1734.peel.not.i = icmp eq i32 %list_len1728.i, 1
  br i1 %print_list_keep_going1734.peel.not.i, label %print_list_after1732.i, label %print_list_body1731.i

print_dict1704.i:                                 ; preds = %dict_find_after1661.i
  %putchar2252.i = tail call i32 @putchar(i32 123)
  %dict_len_id1754.i = fptoui double %dict_value1689.i to i32
  %52 = sext i32 %dict_len_id1754.i to i64
  %dict_length_ptr1755.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %52
  %dict_len1756.i = load i32, ptr %dict_length_ptr1755.i, align 4
  %print_dict_keep_going17632382.not.i = icmp eq i32 %dict_len1756.i, 0
  br i1 %print_dict_keep_going17632382.not.i, label %print_dict_after1761.i, label %print_dict_body1760.lr.ph.i

print_dict_body1760.lr.ph.i:                      ; preds = %print_dict1704.i
  %dict_key_values_slot1769.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %52
  %dict_values_slot1777.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %52
  %dict_key_values_base1770.peel.i = load ptr, ptr %dict_key_values_slot1769.i, align 8
  %print_dict_key1772.peel.i = load double, ptr %dict_key_values_base1770.peel.i, align 8
  %dict_values_base1778.peel.i = load ptr, ptr %dict_values_slot1777.i, align 8
  %print_dict_value1780.peel.i = load double, ptr %dict_values_base1778.peel.i, align 8
  %print_inline_number_call1785.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1772.peel.i)
  %print_dict_colon1786.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1787.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1780.peel.i)
  %print_dict_keep_going1763.peel.not.i = icmp eq i32 %dict_len1756.i, 1
  br i1 %print_dict_keep_going1763.peel.not.i, label %print_dict_after1761.i, label %print_dict_body1760.i

print_number1705.i:                               ; preds = %dict_find_after1661.i
  %print_number_call1791.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value1689.i)
  br label %print_after1706.i

print_after1706.i:                                ; preds = %print_dict_after1761.i, %print_list_after1732.i, %print_string_11722.i, %print_string_01721.i, %print_false1716.i, %print_true1715.i, %print_number1705.i, %print_string1702.i
  %dict_len1836.i = load i32, ptr %dict_length_ptr1462.i, align 4
  %dict_find_keep_going18432388.not.i = icmp eq i32 %dict_len1836.i, 0
  br i1 %dict_find_keep_going18432388.not.i, label %dict_find_after1841.i, label %dict_find_body1840.lr.ph.i

dict_find_body1840.lr.ph.i:                       ; preds = %print_after1706.i
  %dict_key_values_base1848.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags_base1852.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  br label %dict_find_body1840.i

print_true1715.i:                                 ; preds = %print_bool1701.i
  %puts2259.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after1706.i

print_false1716.i:                                ; preds = %print_bool1701.i
  %puts2258.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after1706.i

print_string_01721.i:                             ; preds = %print_string1702.i
  %puts2251.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after1706.i

print_string_11722.i:                             ; preds = %print_string1702.i
  %puts2250.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after1706.i

print_list_body1731.i:                            ; preds = %print_list_body1731.lr.ph.i, %print_list_body1731.i
  %storemerge22562385.i = phi i32 [ %print_list_next1751.i, %print_list_body1731.i ], [ 1, %print_list_body1731.lr.ph.i ]
  %print_list_comma_call1739.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base1742.i = load ptr, ptr %list_value_base_slot1741.i, align 8
  %53 = sext i32 %storemerge22562385.i to i64
  %list_value_ptr1743.i = getelementptr inbounds double, ptr %list_value_base1742.i, i64 %53
  %list_value1747.i = load double, ptr %list_value_ptr1743.i, align 8
  %print_inline_number_call1749.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1747.i)
  %print_list_next1751.i = add nuw i32 %storemerge22562385.i, 1
  %print_list_keep_going1734.i = icmp ult i32 %print_list_next1751.i, %list_len1728.i
  br i1 %print_list_keep_going1734.i, label %print_list_body1731.i, label %print_list_after1732.i, !llvm.loop !10

print_list_after1732.i:                           ; preds = %print_list_body1731.i, %print_list_body1731.lr.ph.i, %print_list1703.i
  %puts2257.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after1706.i

print_dict_body1760.i:                            ; preds = %print_dict_body1760.lr.ph.i, %print_dict_body1760.i
  %storemerge22532383.i = phi i32 [ %print_dict_next1789.i, %print_dict_body1760.i ], [ 1, %print_dict_body1760.lr.ph.i ]
  %print_dict_comma_call1768.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base1770.i = load ptr, ptr %dict_key_values_slot1769.i, align 8
  %54 = sext i32 %storemerge22532383.i to i64
  %dict_key_value_ptr1771.i = getelementptr inbounds double, ptr %dict_key_values_base1770.i, i64 %54
  %print_dict_key1772.i = load double, ptr %dict_key_value_ptr1771.i, align 8
  %dict_values_base1778.i = load ptr, ptr %dict_values_slot1777.i, align 8
  %dict_value_ptr1779.i = getelementptr inbounds double, ptr %dict_values_base1778.i, i64 %54
  %print_dict_value1780.i = load double, ptr %dict_value_ptr1779.i, align 8
  %print_inline_number_call1785.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1772.i)
  %print_dict_colon1786.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1787.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1780.i)
  %print_dict_next1789.i = add nuw i32 %storemerge22532383.i, 1
  %print_dict_keep_going1763.i = icmp ult i32 %print_dict_next1789.i, %dict_len1756.i
  br i1 %print_dict_keep_going1763.i, label %print_dict_body1760.i, label %print_dict_after1761.i, !llvm.loop !11

print_dict_after1761.i:                           ; preds = %print_dict_body1760.i, %print_dict_body1760.lr.ph.i, %print_dict1704.i
  %puts2254.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after1706.i

dict_find_body1840.i:                             ; preds = %dict_find_body1840.i, %dict_find_body1840.lr.ph.i
  %dict_find_next186123862390.i = phi i32 [ 0, %dict_find_body1840.lr.ph.i ], [ %dict_find_next1861.i, %dict_find_body1840.i ]
  %dict_find_next_result185923872389.i = phi i32 [ -1, %dict_find_body1840.lr.ph.i ], [ %dict_find_next_result1859.i, %dict_find_body1840.i ]
  %dict_find_not_found_yet1846.i = icmp eq i32 %dict_find_next_result185923872389.i, -1
  %55 = sext i32 %dict_find_next186123862390.i to i64
  %dict_key_value_ptr1849.i = getelementptr inbounds double, ptr %dict_key_values_base1848.i, i64 %55
  %dict_key_value1850.i = load double, ptr %dict_key_value_ptr1849.i, align 8
  %dict_key_tag_ptr1853.i = getelementptr inbounds i32, ptr %dict_key_tags_base1852.i, i64 %55
  %dict_key_tag1854.i = load i32, ptr %dict_key_tag_ptr1853.i, align 4
  %value_tag_eq1855.i = icmp eq i32 %dict_key_tag1854.i, 4
  %value_eq1856.i = fcmp oeq double %dict_key_value1850.i, 1.000000e+00
  %runtime_eq1857.i = and i1 %value_eq1856.i, %value_tag_eq1855.i
  %dict_find_should_store1858.i = and i1 %dict_find_not_found_yet1846.i, %runtime_eq1857.i
  %dict_find_next_result1859.i = select i1 %dict_find_should_store1858.i, i32 %dict_find_next186123862390.i, i32 %dict_find_next_result185923872389.i
  %dict_find_next1861.i = add nuw i32 %dict_find_next186123862390.i, 1
  %dict_find_keep_going1843.i = icmp ult i32 %dict_find_next1861.i, %dict_len1836.i
  br i1 %dict_find_keep_going1843.i, label %dict_find_body1840.i, label %dict_find_after1841.i

dict_find_after1841.i:                            ; preds = %dict_find_body1840.i, %print_after1706.i
  %dict_find_next_result18592387.lcssa.i = phi i32 [ -1, %print_after1706.i ], [ %dict_find_next_result1859.i, %dict_find_body1840.i ]
  %dict_not_found1863.i = icmp eq i32 %dict_find_next_result18592387.lcssa.i, -1
  %dict_capacity1865.i = load i32, ptr %dict_capacity_ptr1463.i, align 4
  %dict_needs_growth1866.not.i = icmp ult i32 %dict_len1836.i, %dict_capacity1865.i
  br i1 %dict_needs_growth1866.not.i, label %dict_grow_after1868.i, label %dict_grow1867.i

dict_grow1867.i:                                  ; preds = %dict_find_after1841.i
  %dict_capacity_doubled1869.i = shl i32 %dict_capacity1865.i, 1
  %dict_value_bytes1870.i = shl i32 %dict_capacity1865.i, 4
  %dict_tag_bytes1871.i = shl i32 %dict_capacity1865.i, 3
  %dict_key_values1876.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_values1877.i = tail call ptr @realloc(ptr %dict_key_values1876.i, i32 %dict_value_bytes1870.i)
  store ptr %dict_key_values1877.i, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags1878.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tags1879.i = tail call ptr @realloc(ptr %dict_key_tags1878.i, i32 %dict_tag_bytes1871.i)
  store ptr %dict_key_tags1879.i, ptr %dict_key_tags_slot1469.i, align 8
  %dict_values1880.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_values1881.i = tail call ptr @realloc(ptr %dict_values1880.i, i32 %dict_value_bytes1870.i)
  store ptr %dict_values1881.i, ptr %dict_values_slot1470.i, align 8
  %dict_value_tags1882.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tags1883.i = tail call ptr @realloc(ptr %dict_value_tags1882.i, i32 %dict_tag_bytes1871.i)
  store ptr %dict_value_tags1883.i, ptr %dict_value_tags_slot1471.i, align 8
  store i32 %dict_capacity_doubled1869.i, ptr %dict_capacity_ptr1463.i, align 4
  br label %dict_grow_after1868.i

dict_grow_after1868.i:                            ; preds = %dict_grow1867.i, %dict_find_after1841.i
  %dict_store_index1884.i = select i1 %dict_not_found1863.i, i32 %dict_len1836.i, i32 %dict_find_next_result18592387.lcssa.i
  %dict_key_values_base1886.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %56 = sext i32 %dict_store_index1884.i to i64
  %dict_key_value_ptr1887.i = getelementptr inbounds double, ptr %dict_key_values_base1886.i, i64 %56
  store double 1.000000e+00, ptr %dict_key_value_ptr1887.i, align 8
  %dict_key_tags_base1889.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tag_ptr1890.i = getelementptr inbounds i32, ptr %dict_key_tags_base1889.i, i64 %56
  store i32 4, ptr %dict_key_tag_ptr1890.i, align 4
  %dict_values_base1892.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_value_ptr1893.i = getelementptr inbounds double, ptr %dict_values_base1892.i, i64 %56
  store double 8.000000e+00, ptr %dict_value_ptr1893.i, align 8
  %dict_value_tags_base1895.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tag_ptr1896.i = getelementptr inbounds i32, ptr %dict_value_tags_base1895.i, i64 %56
  store i32 0, ptr %dict_value_tag_ptr1896.i, align 4
  %dict_len_inc1897.i = zext i1 %dict_not_found1863.i to i32
  %dict_next_len1898.i = add i32 %dict_len1836.i, %dict_len_inc1897.i
  store i32 %dict_next_len1898.i, ptr %dict_length_ptr1462.i, align 4
  %dict_find_keep_going19312395.not.i = icmp eq i32 %dict_next_len1898.i, 0
  br i1 %dict_find_keep_going19312395.not.i, label %dict_find_after1929.i, label %dict_find_body1928.lr.ph.i

dict_find_body1928.lr.ph.i:                       ; preds = %dict_grow_after1868.i
  %dict_key_values_base1936.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags_base1940.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  br label %dict_find_body1928.i

dict_find_body1928.i:                             ; preds = %dict_find_body1928.i, %dict_find_body1928.lr.ph.i
  %dict_find_next194923932397.i = phi i32 [ 0, %dict_find_body1928.lr.ph.i ], [ %dict_find_next1949.i, %dict_find_body1928.i ]
  %dict_find_next_result194723942396.i = phi i32 [ -1, %dict_find_body1928.lr.ph.i ], [ %dict_find_next_result1947.i, %dict_find_body1928.i ]
  %dict_find_not_found_yet1934.i = icmp eq i32 %dict_find_next_result194723942396.i, -1
  %57 = sext i32 %dict_find_next194923932397.i to i64
  %dict_key_value_ptr1937.i = getelementptr inbounds double, ptr %dict_key_values_base1936.i, i64 %57
  %dict_key_value1938.i = load double, ptr %dict_key_value_ptr1937.i, align 8
  %dict_key_tag_ptr1941.i = getelementptr inbounds i32, ptr %dict_key_tags_base1940.i, i64 %57
  %dict_key_tag1942.i = load i32, ptr %dict_key_tag_ptr1941.i, align 4
  %value_tag_eq1943.i = icmp eq i32 %dict_key_tag1942.i, 4
  %value_eq1944.i = fcmp oeq double %dict_key_value1938.i, 1.000000e+00
  %runtime_eq1945.i = and i1 %value_eq1944.i, %value_tag_eq1943.i
  %dict_find_should_store1946.i = and i1 %dict_find_not_found_yet1934.i, %runtime_eq1945.i
  %dict_find_next_result1947.i = select i1 %dict_find_should_store1946.i, i32 %dict_find_next194923932397.i, i32 %dict_find_next_result194723942396.i
  %dict_find_next1949.i = add nuw i32 %dict_find_next194923932397.i, 1
  %dict_find_keep_going1931.i = icmp ult i32 %dict_find_next1949.i, %dict_next_len1898.i
  br i1 %dict_find_keep_going1931.i, label %dict_find_body1928.i, label %dict_find_after1929.i

dict_find_after1929.i:                            ; preds = %dict_find_body1928.i, %dict_grow_after1868.i
  %dict_find_next_result19472394.lcssa.i = phi i32 [ -1, %dict_grow_after1868.i ], [ %dict_find_next_result1947.i, %dict_find_body1928.i ]
  %dict_values_base1952.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %58 = sext i32 %dict_find_next_result19472394.lcssa.i to i64
  %dict_value_ptr1953.i = getelementptr inbounds double, ptr %dict_values_base1952.i, i64 %58
  %dict_value_tags_base1955.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tag_ptr1956.i = getelementptr inbounds i32, ptr %dict_value_tags_base1955.i, i64 %58
  %dict_value1957.i = load double, ptr %dict_value_ptr1953.i, align 8
  %dict_value_tag1958.i = load i32, ptr %dict_value_tag_ptr1956.i, align 4
  switch i32 %dict_value_tag1958.i, label %print_number1973.i [
    i32 1, label %print_bool1969.i
    i32 5, label %print_list1971.i
    i32 6, label %print_dict1972.i
    i32 4, label %print_string1970.i
  ]

print_bool1969.i:                                 ; preds = %dict_find_after1929.i
  %bool_true1982.i = fcmp ueq double %dict_value1957.i, 0.000000e+00
  br i1 %bool_true1982.i, label %print_false1984.i, label %print_true1983.i

print_string1970.i:                               ; preds = %dict_find_after1929.i
  %string_id1987.i = fptoui double %dict_value1957.i to i32
  switch i32 %string_id1987.i, label %print_after1974.i [
    i32 0, label %print_string_01989.i
    i32 1, label %print_string_11990.i
  ]

print_list1971.i:                                 ; preds = %dict_find_after1929.i
  %putchar2265.i = tail call i32 @putchar(i32 91)
  %list_len_id1994.i = fptoui double %dict_value1957.i to i32
  %59 = sext i32 %list_len_id1994.i to i64
  %list_length_ptr1995.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %59
  %list_len1996.i = load i32, ptr %list_length_ptr1995.i, align 4
  %print_list_keep_going20022402.not.i = icmp eq i32 %list_len1996.i, 0
  br i1 %print_list_keep_going20022402.not.i, label %print_list_after2000.i, label %print_list_body1999.lr.ph.i

print_list_body1999.lr.ph.i:                      ; preds = %print_list1971.i
  %list_value_base_slot2009.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %59
  %list_value_base2010.peel.i = load ptr, ptr %list_value_base_slot2009.i, align 8
  %list_value2015.peel.i = load double, ptr %list_value_base2010.peel.i, align 8
  %print_inline_number_call2017.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value2015.peel.i)
  %print_list_keep_going2002.peel.not.i = icmp eq i32 %list_len1996.i, 1
  br i1 %print_list_keep_going2002.peel.not.i, label %print_list_after2000.i, label %print_list_body1999.i

print_dict1972.i:                                 ; preds = %dict_find_after1929.i
  %putchar2262.i = tail call i32 @putchar(i32 123)
  %dict_len_id2022.i = fptoui double %dict_value1957.i to i32
  %60 = sext i32 %dict_len_id2022.i to i64
  %dict_length_ptr2023.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %60
  %dict_len2024.i = load i32, ptr %dict_length_ptr2023.i, align 4
  %print_dict_keep_going20312400.not.i = icmp eq i32 %dict_len2024.i, 0
  br i1 %print_dict_keep_going20312400.not.i, label %print_dict_after2029.i, label %print_dict_body2028.lr.ph.i

print_dict_body2028.lr.ph.i:                      ; preds = %print_dict1972.i
  %dict_key_values_slot2037.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %60
  %dict_values_slot2045.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %60
  %dict_key_values_base2038.peel.i = load ptr, ptr %dict_key_values_slot2037.i, align 8
  %print_dict_key2040.peel.i = load double, ptr %dict_key_values_base2038.peel.i, align 8
  %dict_values_base2046.peel.i = load ptr, ptr %dict_values_slot2045.i, align 8
  %print_dict_value2048.peel.i = load double, ptr %dict_values_base2046.peel.i, align 8
  %print_inline_number_call2053.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key2040.peel.i)
  %print_dict_colon2054.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call2055.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value2048.peel.i)
  %print_dict_keep_going2031.peel.not.i = icmp eq i32 %dict_len2024.i, 1
  br i1 %print_dict_keep_going2031.peel.not.i, label %print_dict_after2029.i, label %print_dict_body2028.i

print_number1973.i:                               ; preds = %dict_find_after1929.i
  %print_number_call2059.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value1957.i)
  br label %print_after1974.i

print_after1974.i:                                ; preds = %print_dict_after2029.i, %print_list_after2000.i, %print_string_11990.i, %print_string_01989.i, %print_false1984.i, %print_true1983.i, %print_number1973.i, %print_string1970.i
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going2404.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going2404.not.i, label %list_free_after.i, label %list_free_body.i

print_true1983.i:                                 ; preds = %print_bool1969.i
  %puts2269.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after1974.i

print_false1984.i:                                ; preds = %print_bool1969.i
  %puts2268.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after1974.i

print_string_01989.i:                             ; preds = %print_string1970.i
  %puts2261.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after1974.i

print_string_11990.i:                             ; preds = %print_string1970.i
  %puts2260.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after1974.i

print_list_body1999.i:                            ; preds = %print_list_body1999.lr.ph.i, %print_list_body1999.i
  %storemerge22662403.i = phi i32 [ %print_list_next2019.i, %print_list_body1999.i ], [ 1, %print_list_body1999.lr.ph.i ]
  %print_list_comma_call2007.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base2010.i = load ptr, ptr %list_value_base_slot2009.i, align 8
  %61 = sext i32 %storemerge22662403.i to i64
  %list_value_ptr2011.i = getelementptr inbounds double, ptr %list_value_base2010.i, i64 %61
  %list_value2015.i = load double, ptr %list_value_ptr2011.i, align 8
  %print_inline_number_call2017.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value2015.i)
  %print_list_next2019.i = add nuw i32 %storemerge22662403.i, 1
  %print_list_keep_going2002.i = icmp ult i32 %print_list_next2019.i, %list_len1996.i
  br i1 %print_list_keep_going2002.i, label %print_list_body1999.i, label %print_list_after2000.i, !llvm.loop !12

print_list_after2000.i:                           ; preds = %print_list_body1999.i, %print_list_body1999.lr.ph.i, %print_list1971.i
  %puts2267.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after1974.i

print_dict_body2028.i:                            ; preds = %print_dict_body2028.lr.ph.i, %print_dict_body2028.i
  %storemerge22632401.i = phi i32 [ %print_dict_next2057.i, %print_dict_body2028.i ], [ 1, %print_dict_body2028.lr.ph.i ]
  %print_dict_comma_call2036.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base2038.i = load ptr, ptr %dict_key_values_slot2037.i, align 8
  %62 = sext i32 %storemerge22632401.i to i64
  %dict_key_value_ptr2039.i = getelementptr inbounds double, ptr %dict_key_values_base2038.i, i64 %62
  %print_dict_key2040.i = load double, ptr %dict_key_value_ptr2039.i, align 8
  %dict_values_base2046.i = load ptr, ptr %dict_values_slot2045.i, align 8
  %dict_value_ptr2047.i = getelementptr inbounds double, ptr %dict_values_base2046.i, i64 %62
  %print_dict_value2048.i = load double, ptr %dict_value_ptr2047.i, align 8
  %print_inline_number_call2053.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key2040.i)
  %print_dict_colon2054.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call2055.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value2048.i)
  %print_dict_next2057.i = add nuw i32 %storemerge22632401.i, 1
  %print_dict_keep_going2031.i = icmp ult i32 %print_dict_next2057.i, %dict_len2024.i
  br i1 %print_dict_keep_going2031.i, label %print_dict_body2028.i, label %print_dict_after2029.i, !llvm.loop !13

print_dict_after2029.i:                           ; preds = %print_dict_body2028.i, %print_dict_body2028.lr.ph.i, %print_dict1972.i
  %puts2264.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after1974.i

list_free_body.i:                                 ; preds = %print_after1974.i, %list_free_body.i
  %storemerge22702405.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %print_after1974.i ]
  %63 = sext i32 %storemerge22702405.i to i64
  %list_value_base_slot2081.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %63
  %list_value_base2082.i = load ptr, ptr %list_value_base_slot2081.i, align 8
  %list_tag_base_slot2083.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %63
  %list_tag_base2084.i = load ptr, ptr %list_tag_base_slot2083.i, align 8
  tail call void @free(ptr %list_value_base2082.i)
  tail call void @free(ptr %list_tag_base2084.i)
  %list_free_next.i = add nuw i32 %storemerge22702405.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %print_after1974.i
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going2406.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going2406.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge22712407.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %64 = sext i32 %storemerge22712407.i to i64
  %dict_key_values_slot2086.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %64
  %dict_key_values_base2087.i = load ptr, ptr %dict_key_values_slot2086.i, align 8
  %dict_key_tags_slot2088.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %64
  %dict_key_tags_base2089.i = load ptr, ptr %dict_key_tags_slot2088.i, align 8
  %dict_values_slot2090.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %64
  %dict_values_base2091.i = load ptr, ptr %dict_values_slot2090.i, align 8
  %dict_value_tags_slot2092.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %64
  %dict_value_tags_base2093.i = load ptr, ptr %dict_value_tags_slot2092.i, align 8
  tail call void @free(ptr %dict_key_values_base2087.i)
  tail call void @free(ptr %dict_key_tags_base2089.i)
  tail call void @free(ptr %dict_values_base2091.i)
  tail call void @free(ptr %dict_value_tags_base2093.i)
  %dict_free_next.i = add nuw i32 %storemerge22712407.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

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
