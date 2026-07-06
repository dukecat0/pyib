; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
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
  %0 = sext i32 %list_id.i to i64
  %list_length_ptr.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %0
  store i32 0, ptr %list_length_ptr.i, align 4
  %list_capacity_ptr.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %0
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_tag_base_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  store ptr %list_values_alloc.i, ptr %list_value_base_slot.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_base_slot.i, align 8
  %list_id2.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3.i = add i32 %list_id2.i, 1
  store i32 %next_list_id3.i, ptr @pyib_next_list_id, align 4
  %1 = sext i32 %list_id2.i to i64
  %list_length_ptr4.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %1
  store i32 0, ptr %list_length_ptr4.i, align 4
  %list_capacity_ptr5.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %1
  store i32 8, ptr %list_capacity_ptr5.i, align 4
  %list_values_alloc6.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc7.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot8.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %1
  %list_tag_base_slot9.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %1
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
  %new_list_values35.i = tail call ptr @realloc(ptr %list_value_base.i, i32 %list_value_bytes29.i)
  %new_list_tags36.i = tail call ptr @realloc(ptr %list_tag_base.i, i32 %list_tag_bytes30.i)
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
  %new_list_values64.i = tail call ptr @realloc(ptr %list_value_base39.i, i32 %list_value_bytes58.i)
  %new_list_tags65.i = tail call ptr @realloc(ptr %list_tag_base42.i, i32 %list_tag_bytes59.i)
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
  %new_list_values93.i = tail call ptr @realloc(ptr %list_value_base68.i, i32 %list_value_bytes87.i)
  %new_list_tags94.i = tail call ptr @realloc(ptr %list_tag_base71.i, i32 %list_tag_bytes88.i)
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
  %list_extend_keep_going1624.not.i = icmp eq i32 %list_len_inc102.i, 0
  br i1 %list_extend_keep_going1624.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after82.i, %list_grow_after131.i
  %storemerge1625.i = phi i32 [ %list_extend_next.i, %list_grow_after131.i ], [ 0, %list_grow_after82.i ]
  %list_value_base118.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %6 = sext i32 %storemerge1625.i to i64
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
  %list_len174.i = load i32, ptr %list_length_ptr.i, align 4
  %len_f64.i = uitofp i32 %list_len174.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double %len_f64.i)
  %list_len254.i = load i32, ptr %list_length_ptr.i, align 4
  %list_sum_keep_going1628.not.i = icmp eq i32 %list_len254.i, 0
  br i1 %list_sum_keep_going1628.not.i, label %list_sum_after.i, label %list_sum_body.lr.ph.i

list_sum_body.lr.ph.i:                            ; preds = %list_extend_after.i
  %list_value_base258.i = load ptr, ptr %list_value_base_slot.i, align 8
  %xtraiter = and i32 %list_len254.i, 3
  %7 = icmp ult i32 %list_len254.i, 4
  br i1 %7, label %list_sum_after.i.loopexit.unr-lcssa, label %list_sum_body.lr.ph.i.new

list_sum_body.lr.ph.i.new:                        ; preds = %list_sum_body.lr.ph.i
  %unroll_iter = and i32 %list_len254.i, -4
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
  %8 = sext i32 %list_len125.i to i64
  %list_value_ptr147.i = getelementptr inbounds double, ptr %list_value_base146.i, i64 %8
  %list_tag_base149.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr150.i = getelementptr inbounds i32, ptr %list_tag_base149.i, i64 %8
  store double %list_value.i, ptr %list_value_ptr147.i, align 8
  store i32 %list_tag.i, ptr %list_tag_ptr150.i, align 4
  %list_len_inc151.i = add i32 %list_len125.i, 1
  store i32 %list_len_inc151.i, ptr %list_length_ptr.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge1625.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len_inc102.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i.new
  %list_sum_next26616261630.i = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %list_sum_next266.i.3, %list_sum_body.i ]
  %list_sum_next16271629.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i.new ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %niter = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %niter.next.3, %list_sum_body.i ]
  %9 = sext i32 %list_sum_next26616261630.i to i64
  %list_value_ptr259.i = getelementptr inbounds double, ptr %list_value_base258.i, i64 %9
  %list_value263.i = load double, ptr %list_value_ptr259.i, align 8
  %list_sum_next.i = fadd double %list_sum_next16271629.i, %list_value263.i
  %list_sum_next266.i = or disjoint i32 %list_sum_next26616261630.i, 1
  %10 = sext i32 %list_sum_next266.i to i64
  %list_value_ptr259.i.1 = getelementptr inbounds double, ptr %list_value_base258.i, i64 %10
  %list_value263.i.1 = load double, ptr %list_value_ptr259.i.1, align 8
  %list_sum_next.i.1 = fadd double %list_sum_next.i, %list_value263.i.1
  %list_sum_next266.i.1 = or disjoint i32 %list_sum_next26616261630.i, 2
  %11 = sext i32 %list_sum_next266.i.1 to i64
  %list_value_ptr259.i.2 = getelementptr inbounds double, ptr %list_value_base258.i, i64 %11
  %list_value263.i.2 = load double, ptr %list_value_ptr259.i.2, align 8
  %list_sum_next.i.2 = fadd double %list_sum_next.i.1, %list_value263.i.2
  %list_sum_next266.i.2 = or disjoint i32 %list_sum_next26616261630.i, 3
  %12 = sext i32 %list_sum_next266.i.2 to i64
  %list_value_ptr259.i.3 = getelementptr inbounds double, ptr %list_value_base258.i, i64 %12
  %list_value263.i.3 = load double, ptr %list_value_ptr259.i.3, align 8
  %list_sum_next.i.3 = fadd double %list_sum_next.i.2, %list_value263.i.3
  %list_sum_next266.i.3 = add nuw i32 %list_sum_next26616261630.i, 4
  %niter.next.3 = add i32 %niter, 4
  %niter.ncmp.3.not = icmp eq i32 %niter.next.3, %unroll_iter
  br i1 %niter.ncmp.3.not, label %list_sum_after.i.loopexit.unr-lcssa, label %list_sum_body.i

list_sum_after.i.loopexit.unr-lcssa:              ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next.i.lcssa.ph = phi double [ undef, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %list_sum_next26616261630.i.unr = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next266.i.3, %list_sum_body.i ]
  %list_sum_next16271629.i.unr = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %list_sum_after.i, label %list_sum_body.i.epil

list_sum_body.i.epil:                             ; preds = %list_sum_after.i.loopexit.unr-lcssa, %list_sum_body.i.epil
  %list_sum_next26616261630.i.epil = phi i32 [ %list_sum_next266.i.epil, %list_sum_body.i.epil ], [ %list_sum_next26616261630.i.unr, %list_sum_after.i.loopexit.unr-lcssa ]
  %list_sum_next16271629.i.epil = phi double [ %list_sum_next.i.epil, %list_sum_body.i.epil ], [ %list_sum_next16271629.i.unr, %list_sum_after.i.loopexit.unr-lcssa ]
  %epil.iter = phi i32 [ %epil.iter.next, %list_sum_body.i.epil ], [ 0, %list_sum_after.i.loopexit.unr-lcssa ]
  %13 = sext i32 %list_sum_next26616261630.i.epil to i64
  %list_value_ptr259.i.epil = getelementptr inbounds double, ptr %list_value_base258.i, i64 %13
  %list_value263.i.epil = load double, ptr %list_value_ptr259.i.epil, align 8
  %list_sum_next.i.epil = fadd double %list_sum_next16271629.i.epil, %list_value263.i.epil
  %list_sum_next266.i.epil = add nuw i32 %list_sum_next26616261630.i.epil, 1
  %epil.iter.next = add i32 %epil.iter, 1
  %epil.iter.cmp.not = icmp eq i32 %epil.iter.next, %xtraiter
  br i1 %epil.iter.cmp.not, label %list_sum_after.i, label %list_sum_body.i.epil, !llvm.loop !0

list_sum_after.i:                                 ; preds = %list_sum_after.i.loopexit.unr-lcssa, %list_sum_body.i.epil, %list_extend_after.i
  %list_sum_next1627.lcssa.i = phi double [ 0.000000e+00, %list_extend_after.i ], [ %list_sum_next.i.lcssa.ph, %list_sum_after.i.loopexit.unr-lcssa ], [ %list_sum_next.i.epil, %list_sum_body.i.epil ]
  %print_number_call400.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double %list_sum_next1627.lcssa.i)
  %list_len425.i = load i32, ptr %list_length_ptr.i, align 4
  %list_value_base428.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value433.i = load double, ptr %list_value_base428.i, align 8
  %list_min_max_keep_going1633.i = icmp ugt i32 %list_len425.i, 1
  br i1 %list_min_max_keep_going1633.i, label %list_min_max_body.i.preheader, label %list_min_max_after.i

list_min_max_body.i.preheader:                    ; preds = %list_sum_after.i
  %14 = add i32 %list_len425.i, -1
  %xtraiter2 = and i32 %14, 1
  %15 = icmp eq i32 %list_len425.i, 2
  br i1 %15, label %list_min_max_after.i.loopexit.unr-lcssa, label %list_min_max_body.i.preheader.new

list_min_max_body.i.preheader.new:                ; preds = %list_min_max_body.i.preheader
  %unroll_iter6 = and i32 %14, -2
  br label %list_min_max_body.i

list_min_max_body.i:                              ; preds = %list_min_max_body.i, %list_min_max_body.i.preheader.new
  %storemerge16221635.i = phi i32 [ 1, %list_min_max_body.i.preheader.new ], [ %list_min_max_next446.i.1, %list_min_max_body.i ]
  %list_min_max_next16321634.i = phi double [ %list_value433.i, %list_min_max_body.i.preheader.new ], [ %list_min_max_next.i.1, %list_min_max_body.i ]
  %niter7 = phi i32 [ 0, %list_min_max_body.i.preheader.new ], [ %niter7.next.1, %list_min_max_body.i ]
  %16 = sext i32 %storemerge16221635.i to i64
  %list_value_ptr439.i = getelementptr inbounds double, ptr %list_value_base428.i, i64 %16
  %list_value443.i = load double, ptr %list_value_ptr439.i, align 8
  %list_min_max_cmp.i = fcmp olt double %list_value443.i, %list_min_max_next16321634.i
  %list_min_max_next.i = select i1 %list_min_max_cmp.i, double %list_value443.i, double %list_min_max_next16321634.i
  %list_min_max_next446.i = add nuw i32 %storemerge16221635.i, 1
  %17 = sext i32 %list_min_max_next446.i to i64
  %list_value_ptr439.i.1 = getelementptr inbounds double, ptr %list_value_base428.i, i64 %17
  %list_value443.i.1 = load double, ptr %list_value_ptr439.i.1, align 8
  %list_min_max_cmp.i.1 = fcmp olt double %list_value443.i.1, %list_min_max_next.i
  %list_min_max_next.i.1 = select i1 %list_min_max_cmp.i.1, double %list_value443.i.1, double %list_min_max_next.i
  %list_min_max_next446.i.1 = add nuw i32 %storemerge16221635.i, 2
  %niter7.next.1 = add i32 %niter7, 2
  %niter7.ncmp.1.not = icmp eq i32 %niter7.next.1, %unroll_iter6
  br i1 %niter7.ncmp.1.not, label %list_min_max_after.i.loopexit.unr-lcssa, label %list_min_max_body.i

list_min_max_after.i.loopexit.unr-lcssa:          ; preds = %list_min_max_body.i, %list_min_max_body.i.preheader
  %list_min_max_next.i.lcssa.ph = phi double [ undef, %list_min_max_body.i.preheader ], [ %list_min_max_next.i.1, %list_min_max_body.i ]
  %storemerge16221635.i.unr = phi i32 [ 1, %list_min_max_body.i.preheader ], [ %list_min_max_next446.i.1, %list_min_max_body.i ]
  %list_min_max_next16321634.i.unr = phi double [ %list_value433.i, %list_min_max_body.i.preheader ], [ %list_min_max_next.i.1, %list_min_max_body.i ]
  %lcmp.mod4.not = icmp eq i32 %xtraiter2, 0
  br i1 %lcmp.mod4.not, label %list_min_max_after.i, label %list_min_max_body.i.epil

list_min_max_body.i.epil:                         ; preds = %list_min_max_after.i.loopexit.unr-lcssa
  %18 = sext i32 %storemerge16221635.i.unr to i64
  %list_value_ptr439.i.epil = getelementptr inbounds double, ptr %list_value_base428.i, i64 %18
  %list_value443.i.epil = load double, ptr %list_value_ptr439.i.epil, align 8
  %list_min_max_cmp.i.epil = fcmp olt double %list_value443.i.epil, %list_min_max_next16321634.i.unr
  %list_min_max_next.i.epil = select i1 %list_min_max_cmp.i.epil, double %list_value443.i.epil, double %list_min_max_next16321634.i.unr
  br label %list_min_max_after.i

list_min_max_after.i:                             ; preds = %list_min_max_body.i.epil, %list_min_max_after.i.loopexit.unr-lcssa, %list_sum_after.i
  %list_min_max_next1632.lcssa.i = phi double [ %list_value433.i, %list_sum_after.i ], [ %list_min_max_next.i.lcssa.ph, %list_min_max_after.i.loopexit.unr-lcssa ], [ %list_min_max_next.i.epil, %list_min_max_body.i.epil ]
  %print_number_call580.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double %list_min_max_next1632.lcssa.i)
  %list_len605.i = load i32, ptr %list_length_ptr.i, align 4
  %list_value_base609.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value614.i = load double, ptr %list_value_base609.i, align 8
  %list_min_max_keep_going6211638.i = icmp ugt i32 %list_len605.i, 1
  br i1 %list_min_max_keep_going6211638.i, label %list_min_max_body618.i.preheader, label %py_main.exit

list_min_max_body618.i.preheader:                 ; preds = %list_min_max_after.i
  %19 = add i32 %list_len605.i, -1
  %xtraiter8 = and i32 %19, 1
  %20 = icmp eq i32 %list_len605.i, 2
  br i1 %20, label %py_main.exit.loopexit.unr-lcssa, label %list_min_max_body618.i.preheader.new

list_min_max_body618.i.preheader.new:             ; preds = %list_min_max_body618.i.preheader
  %unroll_iter12 = and i32 %19, -2
  br label %list_min_max_body618.i

list_min_max_body618.i:                           ; preds = %list_min_max_body618.i, %list_min_max_body618.i.preheader.new
  %storemerge16231640.i = phi i32 [ 1, %list_min_max_body618.i.preheader.new ], [ %list_min_max_next636.i.1, %list_min_max_body618.i ]
  %list_min_max_next63416371639.i = phi double [ %list_value614.i, %list_min_max_body618.i.preheader.new ], [ %list_min_max_next634.i.1, %list_min_max_body618.i ]
  %niter13 = phi i32 [ 0, %list_min_max_body618.i.preheader.new ], [ %niter13.next.1, %list_min_max_body618.i ]
  %21 = sext i32 %storemerge16231640.i to i64
  %list_value_ptr626.i = getelementptr inbounds double, ptr %list_value_base609.i, i64 %21
  %list_value630.i = load double, ptr %list_value_ptr626.i, align 8
  %list_min_max_cmp633.i = fcmp ogt double %list_value630.i, %list_min_max_next63416371639.i
  %list_min_max_next634.i = select i1 %list_min_max_cmp633.i, double %list_value630.i, double %list_min_max_next63416371639.i
  %list_min_max_next636.i = add nuw i32 %storemerge16231640.i, 1
  %22 = sext i32 %list_min_max_next636.i to i64
  %list_value_ptr626.i.1 = getelementptr inbounds double, ptr %list_value_base609.i, i64 %22
  %list_value630.i.1 = load double, ptr %list_value_ptr626.i.1, align 8
  %list_min_max_cmp633.i.1 = fcmp ogt double %list_value630.i.1, %list_min_max_next634.i
  %list_min_max_next634.i.1 = select i1 %list_min_max_cmp633.i.1, double %list_value630.i.1, double %list_min_max_next634.i
  %list_min_max_next636.i.1 = add nuw i32 %storemerge16231640.i, 2
  %niter13.next.1 = add i32 %niter13, 2
  %niter13.ncmp.1.not = icmp eq i32 %niter13.next.1, %unroll_iter12
  br i1 %niter13.ncmp.1.not, label %py_main.exit.loopexit.unr-lcssa, label %list_min_max_body618.i

py_main.exit.loopexit.unr-lcssa:                  ; preds = %list_min_max_body618.i, %list_min_max_body618.i.preheader
  %list_min_max_next634.i.lcssa.ph = phi double [ undef, %list_min_max_body618.i.preheader ], [ %list_min_max_next634.i.1, %list_min_max_body618.i ]
  %storemerge16231640.i.unr = phi i32 [ 1, %list_min_max_body618.i.preheader ], [ %list_min_max_next636.i.1, %list_min_max_body618.i ]
  %list_min_max_next63416371639.i.unr = phi double [ %list_value614.i, %list_min_max_body618.i.preheader ], [ %list_min_max_next634.i.1, %list_min_max_body618.i ]
  %lcmp.mod10.not = icmp eq i32 %xtraiter8, 0
  br i1 %lcmp.mod10.not, label %py_main.exit, label %list_min_max_body618.i.epil

list_min_max_body618.i.epil:                      ; preds = %py_main.exit.loopexit.unr-lcssa
  %23 = sext i32 %storemerge16231640.i.unr to i64
  %list_value_ptr626.i.epil = getelementptr inbounds double, ptr %list_value_base609.i, i64 %23
  %list_value630.i.epil = load double, ptr %list_value_ptr626.i.epil, align 8
  %list_min_max_cmp633.i.epil = fcmp ogt double %list_value630.i.epil, %list_min_max_next63416371639.i.unr
  %list_min_max_next634.i.epil = select i1 %list_min_max_cmp633.i.epil, double %list_value630.i.epil, double %list_min_max_next63416371639.i.unr
  br label %py_main.exit

py_main.exit:                                     ; preds = %list_min_max_body618.i.epil, %py_main.exit.loopexit.unr-lcssa, %list_min_max_after.i
  %list_min_max_next6341637.lcssa.i = phi double [ %list_value614.i, %list_min_max_after.i ], [ %list_min_max_next634.i.lcssa.ph, %py_main.exit.loopexit.unr-lcssa ], [ %list_min_max_next634.i.epil, %list_min_max_body618.i.epil ]
  %print_number_call771.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double %list_min_max_next6341637.lcssa.i)
  %print_number_call925.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double 1.200000e+01)
  %print_number_call1079.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double 4.000000e+00)
  %print_number_call1233.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double 6.500000e+00)
  %print_number_call1387.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double 1.230000e+02)
  %print_number_call1541.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.158, double 5.000000e+00)
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.unroll.disable"}
