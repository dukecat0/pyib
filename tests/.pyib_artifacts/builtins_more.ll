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
@fmt_print.114 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  %list_id2.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3.i = add i32 %list_id2.i, 1
  store i32 %next_list_id3.i, ptr @pyib_next_list_id, align 4
  %1 = sext i32 %list_id2.i to i64
  %list_length_ptr4.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %1
  store i32 0, ptr %list_length_ptr4.i, align 4
  %list_capacity_ptr5.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %1
  store i32 8, ptr %list_capacity_ptr5.i, align 4
  %list_values_alloc6.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc7.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot8.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %1
  %list_tag_base_slot9.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %1
  store ptr %list_values_alloc6.i, ptr %list_value_base_slot8.i, align 8
  store ptr %list_tags_alloc7.i, ptr %list_tag_base_slot9.i, align 8
  %list_len.i = load i32, ptr %list_length_ptr4.i, align 4
  %list_capacity.i = load i32, ptr %list_capacity_ptr5.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %entry
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %new_list_values.i = tail call ptr @realloc(ptr %list_values_alloc6.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc7.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot8.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot9.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr5.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %entry
  %list_value_base.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %2 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %2
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %2
  store double 3.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr4.i, align 4
  %list_capacity21.i = load i32, ptr %list_capacity_ptr5.i, align 4
  %list_needs_growth22.not.i = icmp ult i32 %list_len_inc.i, %list_capacity21.i
  br i1 %list_needs_growth22.not.i, label %list_grow_after24.i, label %list_grow23.i

list_grow23.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled25.i = shl i32 %list_capacity21.i, 1
  %list_required_capacity26.i = add i32 %list_len.i, 2
  %list_new_capacity28.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled25.i, i32 %list_required_capacity26.i)
  %list_value_bytes29.i = shl i32 %list_new_capacity28.i, 3
  %list_tag_bytes30.i = shl i32 %list_new_capacity28.i, 2
  %old_list_values33.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %old_list_tags34.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %new_list_values35.i = tail call ptr @realloc(ptr %old_list_values33.i, i32 %list_value_bytes29.i)
  %new_list_tags36.i = tail call ptr @realloc(ptr %old_list_tags34.i, i32 %list_tag_bytes30.i)
  store ptr %new_list_values35.i, ptr %list_value_base_slot8.i, align 8
  store ptr %new_list_tags36.i, ptr %list_tag_base_slot9.i, align 8
  store i32 %list_new_capacity28.i, ptr %list_capacity_ptr5.i, align 4
  br label %list_grow_after24.i

list_grow_after24.i:                              ; preds = %list_grow23.i, %list_grow_after.i
  %list_value_base39.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %3 = sext i32 %list_len_inc.i to i64
  %list_value_ptr40.i = getelementptr inbounds double, ptr %list_value_base39.i, i64 %3
  %list_tag_base42.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr43.i = getelementptr inbounds i32, ptr %list_tag_base42.i, i64 %3
  store double -7.000000e+00, ptr %list_value_ptr40.i, align 8
  store i32 0, ptr %list_tag_ptr43.i, align 4
  %list_len_inc44.i = add i32 %list_len.i, 2
  store i32 %list_len_inc44.i, ptr %list_length_ptr4.i, align 4
  %list_capacity50.i = load i32, ptr %list_capacity_ptr5.i, align 4
  %list_needs_growth51.not.i = icmp ult i32 %list_len_inc44.i, %list_capacity50.i
  br i1 %list_needs_growth51.not.i, label %list_grow_after53.i, label %list_grow52.i

list_grow52.i:                                    ; preds = %list_grow_after24.i
  %list_capacity_doubled54.i = shl i32 %list_capacity50.i, 1
  %list_required_capacity55.i = add i32 %list_len.i, 3
  %list_new_capacity57.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled54.i, i32 %list_required_capacity55.i)
  %list_value_bytes58.i = shl i32 %list_new_capacity57.i, 3
  %list_tag_bytes59.i = shl i32 %list_new_capacity57.i, 2
  %old_list_values62.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %old_list_tags63.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %new_list_values64.i = tail call ptr @realloc(ptr %old_list_values62.i, i32 %list_value_bytes58.i)
  %new_list_tags65.i = tail call ptr @realloc(ptr %old_list_tags63.i, i32 %list_tag_bytes59.i)
  store ptr %new_list_values64.i, ptr %list_value_base_slot8.i, align 8
  store ptr %new_list_tags65.i, ptr %list_tag_base_slot9.i, align 8
  store i32 %list_new_capacity57.i, ptr %list_capacity_ptr5.i, align 4
  br label %list_grow_after53.i

list_grow_after53.i:                              ; preds = %list_grow52.i, %list_grow_after24.i
  %list_value_base68.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %4 = sext i32 %list_len_inc44.i to i64
  %list_value_ptr69.i = getelementptr inbounds double, ptr %list_value_base68.i, i64 %4
  %list_tag_base71.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr72.i = getelementptr inbounds i32, ptr %list_tag_base71.i, i64 %4
  store double 2.000000e+00, ptr %list_value_ptr69.i, align 8
  store i32 0, ptr %list_tag_ptr72.i, align 4
  %list_len_inc73.i = add i32 %list_len.i, 3
  store i32 %list_len_inc73.i, ptr %list_length_ptr4.i, align 4
  %list_capacity79.i = load i32, ptr %list_capacity_ptr5.i, align 4
  %list_needs_growth80.not.i = icmp ult i32 %list_len_inc73.i, %list_capacity79.i
  br i1 %list_needs_growth80.not.i, label %list_grow_after82.i, label %list_grow81.i

list_grow81.i:                                    ; preds = %list_grow_after53.i
  %list_capacity_doubled83.i = shl i32 %list_capacity79.i, 1
  %list_required_capacity84.i = add i32 %list_len.i, 4
  %list_new_capacity86.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled83.i, i32 %list_required_capacity84.i)
  %list_value_bytes87.i = shl i32 %list_new_capacity86.i, 3
  %list_tag_bytes88.i = shl i32 %list_new_capacity86.i, 2
  %old_list_values91.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %old_list_tags92.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %new_list_values93.i = tail call ptr @realloc(ptr %old_list_values91.i, i32 %list_value_bytes87.i)
  %new_list_tags94.i = tail call ptr @realloc(ptr %old_list_tags92.i, i32 %list_tag_bytes88.i)
  store ptr %new_list_values93.i, ptr %list_value_base_slot8.i, align 8
  store ptr %new_list_tags94.i, ptr %list_tag_base_slot9.i, align 8
  store i32 %list_new_capacity86.i, ptr %list_capacity_ptr5.i, align 4
  br label %list_grow_after82.i

list_grow_after82.i:                              ; preds = %list_grow81.i, %list_grow_after53.i
  %list_value_base97.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %5 = sext i32 %list_len_inc73.i to i64
  %list_value_ptr98.i = getelementptr inbounds double, ptr %list_value_base97.i, i64 %5
  %list_tag_base100.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr101.i = getelementptr inbounds i32, ptr %list_tag_base100.i, i64 %5
  store double 9.000000e+00, ptr %list_value_ptr98.i, align 8
  store i32 0, ptr %list_tag_ptr101.i, align 4
  %list_len_inc102.i = add i32 %list_len.i, 4
  store i32 %list_len_inc102.i, ptr %list_length_ptr4.i, align 4
  %list_extend_keep_going1348.not.i = icmp eq i32 %list_len_inc102.i, 0
  br i1 %list_extend_keep_going1348.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after82.i, %list_grow_after131.i
  %storemerge1349.i = phi i32 [ %list_extend_next.i, %list_grow_after131.i ], [ 0, %list_grow_after82.i ]
  %list_value_base118.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %6 = sext i32 %storemerge1349.i to i64
  %list_value_ptr119.i = getelementptr inbounds double, ptr %list_value_base118.i, i64 %6
  %list_tag_base121.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr122.i = getelementptr inbounds i32, ptr %list_tag_base121.i, i64 %6
  %list_value.i = load double, ptr %list_value_ptr119.i, align 8
  %list_tag.i = load i32, ptr %list_tag_ptr122.i, align 4
  %list_len125.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity128.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth129.not.i = icmp ult i32 %list_len125.i, %list_capacity128.i
  br i1 %list_needs_growth129.not.i, label %list_grow_after131.i, label %list_grow130.i

list_extend_after.i:                              ; preds = %list_grow_after131.i, %list_grow_after82.i
  %storemerge1343.i = load i32, ptr %list_length_ptr.i, align 4
  %len_f64.i = uitofp i32 %storemerge1343.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %len_f64.i)
  %list_len229.i = load i32, ptr %list_length_ptr.i, align 4
  %list_sum_keep_going1352.not.i = icmp eq i32 %list_len229.i, 0
  br i1 %list_sum_keep_going1352.not.i, label %list_sum_after.i, label %list_sum_body.lr.ph.i

list_sum_body.lr.ph.i:                            ; preds = %list_extend_after.i
  %list_value_base233.i = load ptr, ptr %list_value_base_slot.i, align 8
  br label %list_sum_body.i

list_grow130.i:                                   ; preds = %list_extend_body.i
  %list_capacity_doubled132.i = shl i32 %list_capacity128.i, 1
  %list_required_capacity133.i = add i32 %list_len125.i, 1
  %list_new_capacity135.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled132.i, i32 %list_required_capacity133.i)
  %list_value_bytes136.i = shl i32 %list_new_capacity135.i, 3
  %list_tag_bytes137.i = shl i32 %list_new_capacity135.i, 2
  %old_list_values140.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags141.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values142.i = tail call ptr @realloc(ptr %old_list_values140.i, i32 %list_value_bytes136.i)
  %new_list_tags143.i = tail call ptr @realloc(ptr %old_list_tags141.i, i32 %list_tag_bytes137.i)
  store ptr %new_list_values142.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags143.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity135.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after131.i

list_grow_after131.i:                             ; preds = %list_grow130.i, %list_extend_body.i
  %list_value_base146.i = load ptr, ptr %list_value_base_slot.i, align 8
  %7 = sext i32 %list_len125.i to i64
  %list_value_ptr147.i = getelementptr inbounds double, ptr %list_value_base146.i, i64 %7
  %list_tag_base149.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr150.i = getelementptr inbounds i32, ptr %list_tag_base149.i, i64 %7
  store double %list_value.i, ptr %list_value_ptr147.i, align 8
  store i32 %list_tag.i, ptr %list_tag_ptr150.i, align 4
  %list_len_inc151.i = add i32 %list_len125.i, 1
  store i32 %list_len_inc151.i, ptr %list_length_ptr.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge1349.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len_inc102.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next24113501354.i = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next241.i, %list_sum_body.i ]
  %list_sum_next13511353.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i, %list_sum_body.i ]
  %8 = sext i32 %list_sum_next24113501354.i to i64
  %list_value_ptr234.i = getelementptr inbounds double, ptr %list_value_base233.i, i64 %8
  %list_value238.i = load double, ptr %list_value_ptr234.i, align 8
  %list_sum_next.i = fadd double %list_sum_next13511353.i, %list_value238.i
  %list_sum_next241.i = add nuw i32 %list_sum_next24113501354.i, 1
  %list_sum_keep_going.i = icmp ult i32 %list_sum_next241.i, %list_len229.i
  br i1 %list_sum_keep_going.i, label %list_sum_body.i, label %list_sum_after.i

list_sum_after.i:                                 ; preds = %list_sum_body.i, %list_extend_after.i
  %list_sum_next1351.lcssa.i = phi double [ 0.000000e+00, %list_extend_after.i ], [ %list_sum_next.i, %list_sum_body.i ]
  %print_number_call340.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %list_sum_next1351.lcssa.i)
  %list_len365.i = load i32, ptr %list_length_ptr.i, align 4
  %list_value_base368.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value373.i = load double, ptr %list_value_base368.i, align 8
  %list_min_max_keep_going1357.i = icmp ugt i32 %list_len365.i, 1
  br i1 %list_min_max_keep_going1357.i, label %list_min_max_body.i, label %list_min_max_after.i

list_min_max_body.i:                              ; preds = %list_sum_after.i, %list_min_max_body.i
  %storemerge13441359.i = phi i32 [ %list_min_max_next386.i, %list_min_max_body.i ], [ 1, %list_sum_after.i ]
  %list_min_max_next13561358.i = phi double [ %list_min_max_next.i, %list_min_max_body.i ], [ %list_value373.i, %list_sum_after.i ]
  %9 = sext i32 %storemerge13441359.i to i64
  %list_value_ptr379.i = getelementptr inbounds double, ptr %list_value_base368.i, i64 %9
  %list_value383.i = load double, ptr %list_value_ptr379.i, align 8
  %list_min_max_cmp.i = fcmp olt double %list_value383.i, %list_min_max_next13561358.i
  %list_min_max_next.i = select i1 %list_min_max_cmp.i, double %list_value383.i, double %list_min_max_next13561358.i
  %list_min_max_next386.i = add nuw i32 %storemerge13441359.i, 1
  %list_min_max_keep_going.i = icmp ult i32 %list_min_max_next386.i, %list_len365.i
  br i1 %list_min_max_keep_going.i, label %list_min_max_body.i, label %list_min_max_after.i

list_min_max_after.i:                             ; preds = %list_min_max_body.i, %list_sum_after.i
  %list_min_max_next1356.lcssa.i = phi double [ %list_value373.i, %list_sum_after.i ], [ %list_min_max_next.i, %list_min_max_body.i ]
  %print_number_call485.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %list_min_max_next1356.lcssa.i)
  %list_len510.i = load i32, ptr %list_length_ptr.i, align 4
  %list_value_base514.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value519.i = load double, ptr %list_value_base514.i, align 8
  %list_min_max_keep_going5261362.i = icmp ugt i32 %list_len510.i, 1
  br i1 %list_min_max_keep_going5261362.i, label %list_min_max_body523.i, label %list_min_max_after524.i

list_min_max_body523.i:                           ; preds = %list_min_max_after.i, %list_min_max_body523.i
  %storemerge13451364.i = phi i32 [ %list_min_max_next541.i, %list_min_max_body523.i ], [ 1, %list_min_max_after.i ]
  %list_min_max_next53913611363.i = phi double [ %list_min_max_next539.i, %list_min_max_body523.i ], [ %list_value519.i, %list_min_max_after.i ]
  %10 = sext i32 %storemerge13451364.i to i64
  %list_value_ptr531.i = getelementptr inbounds double, ptr %list_value_base514.i, i64 %10
  %list_value535.i = load double, ptr %list_value_ptr531.i, align 8
  %list_min_max_cmp538.i = fcmp ogt double %list_value535.i, %list_min_max_next53913611363.i
  %list_min_max_next539.i = select i1 %list_min_max_cmp538.i, double %list_value535.i, double %list_min_max_next53913611363.i
  %list_min_max_next541.i = add nuw i32 %storemerge13451364.i, 1
  %list_min_max_keep_going526.i = icmp ult i32 %list_min_max_next541.i, %list_len510.i
  br i1 %list_min_max_keep_going526.i, label %list_min_max_body523.i, label %list_min_max_after524.i

list_min_max_after524.i:                          ; preds = %list_min_max_body523.i, %list_min_max_after.i
  %list_min_max_next5391361.lcssa.i = phi double [ %list_value519.i, %list_min_max_after.i ], [ %list_min_max_next539.i, %list_min_max_body523.i ]
  %print_number_call641.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %list_min_max_next5391361.lcssa.i)
  %print_number_call760.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 1.200000e+01)
  %print_number_call879.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 4.000000e+00)
  %print_number_call998.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 6.500000e+00)
  %print_number_call1117.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 1.230000e+02)
  %print_number_call1236.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 5.000000e+00)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going1366.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going1366.not.i, label %list_free_after.i, label %list_free_body.i

list_free_body.i:                                 ; preds = %list_min_max_after524.i, %list_free_body.i
  %storemerge13461367.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %list_min_max_after524.i ]
  %11 = sext i32 %storemerge13461367.i to i64
  %list_value_base_slot1258.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %11
  %list_value_base1259.i = load ptr, ptr %list_value_base_slot1258.i, align 8
  %list_tag_base_slot1260.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %11
  %list_tag_base1261.i = load ptr, ptr %list_tag_base_slot1260.i, align 8
  tail call void @free(ptr %list_value_base1259.i)
  tail call void @free(ptr %list_tag_base1261.i)
  %list_free_next.i = add nuw i32 %storemerge13461367.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %list_min_max_after524.i
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going1368.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going1368.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge13471369.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %12 = sext i32 %storemerge13471369.i to i64
  %dict_key_values_slot1263.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %12
  %dict_key_values_base1264.i = load ptr, ptr %dict_key_values_slot1263.i, align 8
  %dict_key_tags_slot1265.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %12
  %dict_key_tags_base1266.i = load ptr, ptr %dict_key_tags_slot1265.i, align 8
  %dict_values_slot1267.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %12
  %dict_values_base1268.i = load ptr, ptr %dict_values_slot1267.i, align 8
  %dict_value_tags_slot1269.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %12
  %dict_value_tags_base1270.i = load ptr, ptr %dict_value_tags_slot1269.i, align 8
  tail call void @free(ptr %dict_key_values_base1264.i)
  tail call void @free(ptr %dict_key_tags_base1266.i)
  tail call void @free(ptr %dict_values_base1268.i)
  tail call void @free(ptr %dict_value_tags_base1270.i)
  %dict_free_next.i = add nuw i32 %storemerge13471369.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
