; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@fmt_print.15 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.45 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.46 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str.62 = private unnamed_addr constant [2 x i8] c"]\00", align 1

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
  store double 4.000000e+00, ptr %list_value_ptr.i, align 8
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
  store double 1.000000e+00, ptr %list_value_ptr40.i, align 8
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
  store double 3.000000e+00, ptr %list_value_ptr69.i, align 8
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
  store double 1.000000e+00, ptr %list_value_ptr98.i, align 8
  store i32 0, ptr %list_tag_ptr101.i, align 4
  %list_len_inc102.i = add i32 %list_len.i, 4
  store i32 %list_len_inc102.i, ptr %list_length_ptr4.i, align 4
  %list_capacity108.i = load i32, ptr %list_capacity_ptr5.i, align 4
  %list_needs_growth109.not.i = icmp ult i32 %list_len_inc102.i, %list_capacity108.i
  br i1 %list_needs_growth109.not.i, label %list_grow_after111.i, label %list_grow110.i

list_grow110.i:                                   ; preds = %list_grow_after82.i
  %list_capacity_doubled112.i = shl i32 %list_capacity108.i, 1
  %list_required_capacity113.i = add i32 %list_len.i, 5
  %list_new_capacity115.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled112.i, i32 %list_required_capacity113.i)
  %list_value_bytes116.i = shl i32 %list_new_capacity115.i, 3
  %list_tag_bytes117.i = shl i32 %list_new_capacity115.i, 2
  %new_list_values122.i = tail call ptr @realloc(ptr %list_value_base97.i, i32 %list_value_bytes116.i)
  %new_list_tags123.i = tail call ptr @realloc(ptr %list_tag_base100.i, i32 %list_tag_bytes117.i)
  store ptr %new_list_values122.i, ptr %list_value_base_slot8.i, align 8
  store ptr %new_list_tags123.i, ptr %list_tag_base_slot9.i, align 8
  store i32 %list_new_capacity115.i, ptr %list_capacity_ptr5.i, align 4
  br label %list_grow_after111.i

list_grow_after111.i:                             ; preds = %list_grow110.i, %list_grow_after82.i
  %list_value_base126.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %6 = sext i32 %list_len_inc102.i to i64
  %list_value_ptr127.i = getelementptr inbounds double, ptr %list_value_base126.i, i64 %6
  %list_tag_base129.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr130.i = getelementptr inbounds i32, ptr %list_tag_base129.i, i64 %6
  store double 2.000000e+00, ptr %list_value_ptr127.i, align 8
  store i32 0, ptr %list_tag_ptr130.i, align 4
  %list_len_inc131.i = add i32 %list_len.i, 5
  store i32 %list_len_inc131.i, ptr %list_length_ptr4.i, align 4
  %list_extend_keep_going1104.not.i = icmp eq i32 %list_len_inc131.i, 0
  br i1 %list_extend_keep_going1104.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after111.i, %list_grow_after160.i
  %storemerge1105.i = phi i32 [ %list_extend_next.i, %list_grow_after160.i ], [ 0, %list_grow_after111.i ]
  %list_value_base147.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %7 = sext i32 %storemerge1105.i to i64
  %list_value_ptr148.i = getelementptr inbounds double, ptr %list_value_base147.i, i64 %7
  %list_tag_base150.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr151.i = getelementptr inbounds i32, ptr %list_tag_base150.i, i64 %7
  %list_value.i = load double, ptr %list_value_ptr148.i, align 8
  %list_tag.i = load i32, ptr %list_tag_ptr151.i, align 4
  %list_len154.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity157.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth158.not.i = icmp ult i32 %list_len154.i, %list_capacity157.i
  br i1 %list_needs_growth158.not.i, label %list_grow_after160.i, label %list_grow159.i

list_extend_after.i:                              ; preds = %list_grow_after160.i, %list_grow_after111.i
  %list_len223.i = load i32, ptr %list_length_ptr.i, align 4
  %list_count_keep_going1108.not.i = icmp eq i32 %list_len223.i, 0
  br i1 %list_count_keep_going1108.not.i, label %list_count_after.i, label %list_count_body.lr.ph.i

list_count_body.lr.ph.i:                          ; preds = %list_extend_after.i
  %list_value_base227.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base230.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %xtraiter = and i32 %list_len223.i, 1
  %8 = icmp eq i32 %list_len223.i, 1
  br i1 %8, label %list_count_after.i.loopexit.unr-lcssa, label %list_count_body.lr.ph.i.new

list_count_body.lr.ph.i.new:                      ; preds = %list_count_body.lr.ph.i
  %unroll_iter = and i32 %list_len223.i, -2
  br label %list_count_body.i

list_grow159.i:                                   ; preds = %list_extend_body.i
  %list_capacity_doubled161.i = shl i32 %list_capacity157.i, 1
  %list_required_capacity162.i = add i32 %list_len154.i, 1
  %list_new_capacity164.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled161.i, i32 %list_required_capacity162.i)
  %list_value_bytes165.i = shl i32 %list_new_capacity164.i, 3
  %list_tag_bytes166.i = shl i32 %list_new_capacity164.i, 2
  %old_list_values169.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags170.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values171.i = tail call ptr @realloc(ptr %old_list_values169.i, i32 %list_value_bytes165.i)
  %new_list_tags172.i = tail call ptr @realloc(ptr %old_list_tags170.i, i32 %list_tag_bytes166.i)
  store ptr %new_list_values171.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags172.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity164.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after160.i

list_grow_after160.i:                             ; preds = %list_grow159.i, %list_extend_body.i
  %list_value_base175.i = load ptr, ptr %list_value_base_slot.i, align 8
  %9 = sext i32 %list_len154.i to i64
  %list_value_ptr176.i = getelementptr inbounds double, ptr %list_value_base175.i, i64 %9
  %list_tag_base178.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr179.i = getelementptr inbounds i32, ptr %list_tag_base178.i, i64 %9
  store double %list_value.i, ptr %list_value_ptr176.i, align 8
  store i32 %list_tag.i, ptr %list_tag_ptr179.i, align 4
  %list_len_inc180.i = add i32 %list_len154.i, 1
  store i32 %list_len_inc180.i, ptr %list_length_ptr.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge1105.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len_inc131.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_count_body.i:                                ; preds = %list_count_body.i, %list_count_body.lr.ph.i.new
  %list_count_next23511061110.i = phi i32 [ 0, %list_count_body.lr.ph.i.new ], [ %list_count_next235.i.1, %list_count_body.i ]
  %list_count_next11071109.i = phi double [ 0.000000e+00, %list_count_body.lr.ph.i.new ], [ %list_count_next.i.1, %list_count_body.i ]
  %niter = phi i32 [ 0, %list_count_body.lr.ph.i.new ], [ %niter.next.1, %list_count_body.i ]
  %10 = sext i32 %list_count_next23511061110.i to i64
  %list_value_ptr228.i = getelementptr inbounds double, ptr %list_value_base227.i, i64 %10
  %list_tag_ptr231.i = getelementptr inbounds i32, ptr %list_tag_base230.i, i64 %10
  %list_value232.i = load double, ptr %list_value_ptr228.i, align 8
  %list_tag233.i = load i32, ptr %list_tag_ptr231.i, align 4
  %value_tag_eq.i = icmp eq i32 %list_tag233.i, 0
  %value_eq.i = fcmp oeq double %list_value232.i, 1.000000e+00
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %list_count_addend.i = uitofp i1 %runtime_eq.i to double
  %list_count_next.i = fadd double %list_count_next11071109.i, %list_count_addend.i
  %list_count_next235.i = or disjoint i32 %list_count_next23511061110.i, 1
  %11 = sext i32 %list_count_next235.i to i64
  %list_value_ptr228.i.1 = getelementptr inbounds double, ptr %list_value_base227.i, i64 %11
  %list_tag_ptr231.i.1 = getelementptr inbounds i32, ptr %list_tag_base230.i, i64 %11
  %list_value232.i.1 = load double, ptr %list_value_ptr228.i.1, align 8
  %list_tag233.i.1 = load i32, ptr %list_tag_ptr231.i.1, align 4
  %value_tag_eq.i.1 = icmp eq i32 %list_tag233.i.1, 0
  %value_eq.i.1 = fcmp oeq double %list_value232.i.1, 1.000000e+00
  %runtime_eq.i.1 = and i1 %value_eq.i.1, %value_tag_eq.i.1
  %list_count_addend.i.1 = uitofp i1 %runtime_eq.i.1 to double
  %list_count_next.i.1 = fadd double %list_count_next.i, %list_count_addend.i.1
  %list_count_next235.i.1 = add nuw i32 %list_count_next23511061110.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %list_count_after.i.loopexit.unr-lcssa, label %list_count_body.i

list_count_after.i.loopexit.unr-lcssa:            ; preds = %list_count_body.i, %list_count_body.lr.ph.i
  %list_count_next.i.lcssa.ph = phi double [ undef, %list_count_body.lr.ph.i ], [ %list_count_next.i.1, %list_count_body.i ]
  %list_count_next23511061110.i.unr = phi i32 [ 0, %list_count_body.lr.ph.i ], [ %list_count_next235.i.1, %list_count_body.i ]
  %list_count_next11071109.i.unr = phi double [ 0.000000e+00, %list_count_body.lr.ph.i ], [ %list_count_next.i.1, %list_count_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %list_count_after.i, label %list_count_body.i.epil

list_count_body.i.epil:                           ; preds = %list_count_after.i.loopexit.unr-lcssa
  %12 = sext i32 %list_count_next23511061110.i.unr to i64
  %list_value_ptr228.i.epil = getelementptr inbounds double, ptr %list_value_base227.i, i64 %12
  %list_tag_ptr231.i.epil = getelementptr inbounds i32, ptr %list_tag_base230.i, i64 %12
  %list_value232.i.epil = load double, ptr %list_value_ptr228.i.epil, align 8
  %list_tag233.i.epil = load i32, ptr %list_tag_ptr231.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %list_tag233.i.epil, 0
  %value_eq.i.epil = fcmp oeq double %list_value232.i.epil, 1.000000e+00
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %list_count_addend.i.epil = uitofp i1 %runtime_eq.i.epil to double
  %list_count_next.i.epil = fadd double %list_count_next11071109.i.unr, %list_count_addend.i.epil
  br label %list_count_after.i

list_count_after.i:                               ; preds = %list_count_body.i.epil, %list_count_after.i.loopexit.unr-lcssa, %list_extend_after.i
  %list_count_next1107.lcssa.i = phi double [ 0.000000e+00, %list_extend_after.i ], [ %list_count_next.i.lcssa.ph, %list_count_after.i.loopexit.unr-lcssa ], [ %list_count_next.i.epil, %list_count_body.i.epil ]
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.15, double %list_count_next1107.lcssa.i)
  %list_len307.i = load i32, ptr %list_length_ptr.i, align 4
  %list_index_keep_going1114.not.i = icmp eq i32 %list_len307.i, 0
  br i1 %list_index_keep_going1114.not.i, label %list_index_after.i, label %list_index_body.lr.ph.i

list_index_body.lr.ph.i:                          ; preds = %list_count_after.i
  %list_value_base311.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base314.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %xtraiter5 = and i32 %list_len307.i, 1
  %13 = icmp eq i32 %list_len307.i, 1
  br i1 %13, label %list_index_after.i.loopexit.unr-lcssa, label %list_index_body.lr.ph.i.new

list_index_body.lr.ph.i.new:                      ; preds = %list_index_body.lr.ph.i
  %unroll_iter8 = and i32 %list_len307.i, -2
  br label %list_index_body.i

list_index_body.i:                                ; preds = %list_index_body.i, %list_index_body.lr.ph.i.new
  %list_index_next11121116.i = phi i32 [ 0, %list_index_body.lr.ph.i.new ], [ %list_index_next.i.1, %list_index_body.i ]
  %list_index_next_result11131115.i = phi i32 [ -1, %list_index_body.lr.ph.i.new ], [ %list_index_next_result.i.1, %list_index_body.i ]
  %niter9 = phi i32 [ 0, %list_index_body.lr.ph.i.new ], [ %niter9.next.1, %list_index_body.i ]
  %list_index_not_found.i = icmp eq i32 %list_index_next_result11131115.i, -1
  %14 = sext i32 %list_index_next11121116.i to i64
  %list_value_ptr312.i = getelementptr inbounds double, ptr %list_value_base311.i, i64 %14
  %list_tag_ptr315.i = getelementptr inbounds i32, ptr %list_tag_base314.i, i64 %14
  %list_value316.i = load double, ptr %list_value_ptr312.i, align 8
  %list_tag317.i = load i32, ptr %list_tag_ptr315.i, align 4
  %value_tag_eq318.i = icmp eq i32 %list_tag317.i, 0
  %value_eq319.i = fcmp oeq double %list_value316.i, 3.000000e+00
  %runtime_eq320.i = and i1 %value_eq319.i, %value_tag_eq318.i
  %list_index_should_store.i = and i1 %list_index_not_found.i, %runtime_eq320.i
  %list_index_next_result.i = select i1 %list_index_should_store.i, i32 %list_index_next11121116.i, i32 %list_index_next_result11131115.i
  %list_index_next.i = or disjoint i32 %list_index_next11121116.i, 1
  %list_index_not_found.i.1 = icmp eq i32 %list_index_next_result.i, -1
  %15 = sext i32 %list_index_next.i to i64
  %list_value_ptr312.i.1 = getelementptr inbounds double, ptr %list_value_base311.i, i64 %15
  %list_tag_ptr315.i.1 = getelementptr inbounds i32, ptr %list_tag_base314.i, i64 %15
  %list_value316.i.1 = load double, ptr %list_value_ptr312.i.1, align 8
  %list_tag317.i.1 = load i32, ptr %list_tag_ptr315.i.1, align 4
  %value_tag_eq318.i.1 = icmp eq i32 %list_tag317.i.1, 0
  %value_eq319.i.1 = fcmp oeq double %list_value316.i.1, 3.000000e+00
  %runtime_eq320.i.1 = and i1 %value_eq319.i.1, %value_tag_eq318.i.1
  %list_index_should_store.i.1 = and i1 %list_index_not_found.i.1, %runtime_eq320.i.1
  %list_index_next_result.i.1 = select i1 %list_index_should_store.i.1, i32 %list_index_next.i, i32 %list_index_next_result.i
  %list_index_next.i.1 = add nuw i32 %list_index_next11121116.i, 2
  %niter9.next.1 = add i32 %niter9, 2
  %niter9.ncmp.1.not = icmp eq i32 %niter9.next.1, %unroll_iter8
  br i1 %niter9.ncmp.1.not, label %list_index_after.i.loopexit.unr-lcssa, label %list_index_body.i

list_index_after.i.loopexit.unr-lcssa:            ; preds = %list_index_body.i, %list_index_body.lr.ph.i
  %list_index_next_result.i.lcssa.ph = phi i32 [ undef, %list_index_body.lr.ph.i ], [ %list_index_next_result.i.1, %list_index_body.i ]
  %list_index_next11121116.i.unr = phi i32 [ 0, %list_index_body.lr.ph.i ], [ %list_index_next.i.1, %list_index_body.i ]
  %list_index_next_result11131115.i.unr = phi i32 [ -1, %list_index_body.lr.ph.i ], [ %list_index_next_result.i.1, %list_index_body.i ]
  %lcmp.mod6.not = icmp eq i32 %xtraiter5, 0
  br i1 %lcmp.mod6.not, label %list_index_after.i, label %list_index_body.i.epil

list_index_body.i.epil:                           ; preds = %list_index_after.i.loopexit.unr-lcssa
  %list_index_not_found.i.epil = icmp eq i32 %list_index_next_result11131115.i.unr, -1
  %16 = sext i32 %list_index_next11121116.i.unr to i64
  %list_value_ptr312.i.epil = getelementptr inbounds double, ptr %list_value_base311.i, i64 %16
  %list_tag_ptr315.i.epil = getelementptr inbounds i32, ptr %list_tag_base314.i, i64 %16
  %list_value316.i.epil = load double, ptr %list_value_ptr312.i.epil, align 8
  %list_tag317.i.epil = load i32, ptr %list_tag_ptr315.i.epil, align 4
  %value_tag_eq318.i.epil = icmp eq i32 %list_tag317.i.epil, 0
  %value_eq319.i.epil = fcmp oeq double %list_value316.i.epil, 3.000000e+00
  %runtime_eq320.i.epil = and i1 %value_eq319.i.epil, %value_tag_eq318.i.epil
  %list_index_should_store.i.epil = and i1 %list_index_not_found.i.epil, %runtime_eq320.i.epil
  %list_index_next_result.i.epil = select i1 %list_index_should_store.i.epil, i32 %list_index_next11121116.i.unr, i32 %list_index_next_result11131115.i.unr
  br label %list_index_after.i

list_index_after.i:                               ; preds = %list_index_body.i.epil, %list_index_after.i.loopexit.unr-lcssa, %list_count_after.i
  %list_index_next_result1113.lcssa.i = phi i32 [ -1, %list_count_after.i ], [ %list_index_next_result.i.lcssa.ph, %list_index_after.i.loopexit.unr-lcssa ], [ %list_index_next_result.i.epil, %list_index_body.i.epil ]
  %list_index_result_f64.i = sitofp i32 %list_index_next_result1113.lcssa.i to double
  %print_number_call419.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.15, double %list_index_result_f64.i)
  %list_len454.i = load i32, ptr %list_length_ptr.i, align 4
  %list_sort_outer_keep_going1120.not.i = icmp eq i32 %list_len454.i, 0
  br i1 %list_sort_outer_keep_going1120.not.i, label %print_list512.i, label %list_sort_inner_cond.preheader.i.preheader

list_sort_inner_cond.preheader.i.preheader:       ; preds = %list_index_after.i
  %sort_next_in_bounds.i1.not = icmp eq i32 %list_len454.i, 1
  br label %list_sort_inner_cond.preheader.i

list_sort_inner_cond.preheader.i:                 ; preds = %list_sort_inner_cond.preheader.i.preheader, %list_sort_inner_after.i
  %storemerge10811121.i = phi i32 [ %list_sort_outer_next.i, %list_sort_inner_after.i ], [ 0, %list_sort_inner_cond.preheader.i.preheader ]
  br i1 %sort_next_in_bounds.i1.not, label %list_sort_inner_after.i, label %list_sort_compare.i.preheader

list_sort_compare.i.preheader:                    ; preds = %list_sort_inner_cond.preheader.i
  %list_value_base457.i = load ptr, ptr %list_value_base_slot.i, align 8
  br label %list_sort_compare.i

list_sort_inner_after.i:                          ; preds = %list_sort_after_compare.i, %list_sort_inner_cond.preheader.i
  %list_sort_outer_next.i = add nuw i32 %storemerge10811121.i, 1
  %list_sort_outer_keep_going.i = icmp ult i32 %list_sort_outer_next.i, %list_len454.i
  br i1 %list_sort_outer_keep_going.i, label %list_sort_inner_cond.preheader.i, label %print_list512.i

list_sort_compare.i:                              ; preds = %list_sort_compare.i.preheader, %list_sort_after_compare.i
  %list_sort_j_next.i3 = phi i32 [ %list_sort_j_next.i, %list_sort_after_compare.i ], [ 1, %list_sort_compare.i.preheader ]
  %storemerge11031119.i2 = phi i32 [ %list_sort_j_next.i3, %list_sort_after_compare.i ], [ 0, %list_sort_compare.i.preheader ]
  %17 = sext i32 %storemerge11031119.i2 to i64
  %list_value_ptr458.i = getelementptr inbounds double, ptr %list_value_base457.i, i64 %17
  %list_value462.i = load double, ptr %list_value_ptr458.i, align 8
  %18 = sext i32 %list_sort_j_next.i3 to i64
  %list_value_ptr467.i = getelementptr inbounds double, ptr %list_value_base457.i, i64 %18
  %list_value471.i = load double, ptr %list_value_ptr467.i, align 8
  %list_sort_swap.i = fcmp ogt double %list_value462.i, %list_value471.i
  br i1 %list_sort_swap.i, label %list_sort_swap473.i, label %list_sort_after_compare.i

list_sort_after_compare.i:                        ; preds = %list_sort_swap473.i, %list_sort_compare.i
  %list_sort_j_next.i = add nuw i32 %list_sort_j_next.i3, 1
  %sort_next_in_bounds.i = icmp ult i32 %list_sort_j_next.i, %list_len454.i
  br i1 %sort_next_in_bounds.i, label %list_sort_compare.i, label %list_sort_inner_after.i

list_sort_swap473.i:                              ; preds = %list_sort_compare.i
  %list_tag_base460.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr470.i = getelementptr inbounds i32, ptr %list_tag_base460.i, i64 %18
  %list_tag472.i = load i32, ptr %list_tag_ptr470.i, align 4
  %list_tag_ptr461.i = getelementptr inbounds i32, ptr %list_tag_base460.i, i64 %17
  %list_tag463.i = load i32, ptr %list_tag_ptr461.i, align 4
  store double %list_value471.i, ptr %list_value_ptr458.i, align 8
  store i32 %list_tag472.i, ptr %list_tag_ptr461.i, align 4
  store double %list_value462.i, ptr %list_value_ptr467.i, align 8
  store i32 %list_tag463.i, ptr %list_tag_ptr470.i, align 4
  br label %list_sort_after_compare.i

print_list512.i:                                  ; preds = %list_sort_inner_after.i, %list_index_after.i
  %putchar1083.i = tail call i32 @putchar(i32 91)
  %list_len533.i = load i32, ptr %list_length_ptr.i, align 4
  %print_list_keep_going5391122.not.i = icmp eq i32 %list_len533.i, 0
  br i1 %print_list_keep_going5391122.not.i, label %print_list_after537.i, label %print_list_body536.lr.ph.i

print_list_body536.lr.ph.i:                       ; preds = %print_list512.i
  %list_value_base547.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value552.peel.i = load double, ptr %list_value_base547.peel.i, align 8
  %print_inline_number_call554.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value552.peel.i)
  %print_list_keep_going539.peel.not.i = icmp eq i32 %list_len533.i, 1
  br i1 %print_list_keep_going539.peel.not.i, label %print_list_after537.i, label %print_list_body536.i

print_list_body536.i:                             ; preds = %print_list_body536.lr.ph.i, %print_list_body536.i
  %storemerge10841123.i = phi i32 [ %print_list_next556.i, %print_list_body536.i ], [ 1, %print_list_body536.lr.ph.i ]
  %print_list_comma_call544.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_base547.i = load ptr, ptr %list_value_base_slot.i, align 8
  %19 = sext i32 %storemerge10841123.i to i64
  %list_value_ptr548.i = getelementptr inbounds double, ptr %list_value_base547.i, i64 %19
  %list_value552.i = load double, ptr %list_value_ptr548.i, align 8
  %print_inline_number_call554.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value552.i)
  %print_list_next556.i = add nuw i32 %storemerge10841123.i, 1
  %print_list_keep_going539.i = icmp ult i32 %print_list_next556.i, %list_len533.i
  br i1 %print_list_keep_going539.i, label %print_list_body536.i, label %print_list_after537.i, !llvm.loop !0

print_list_after537.i:                            ; preds = %print_list_body536.i, %print_list_body536.lr.ph.i, %print_list512.i
  %puts1085.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.62)
  %list_len631.i = load i32, ptr %list_length_ptr.i, align 4
  %list_reverse_half1088.i = lshr i32 %list_len631.i, 1
  %list_reverse_keep_going1124.not.i = icmp ult i32 %list_len631.i, 2
  br i1 %list_reverse_keep_going1124.not.i, label %print_list689.i, label %list_reverse_body.lr.ph.i

list_reverse_body.lr.ph.i:                        ; preds = %print_list_after537.i
  %list_value_base635.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base638.i = load ptr, ptr %list_tag_base_slot.i, align 8
  br label %list_reverse_body.i

list_reverse_body.i:                              ; preds = %list_reverse_body.i, %list_reverse_body.lr.ph.i
  %storemerge10891125.i = phi i32 [ 0, %list_reverse_body.lr.ph.i ], [ %list_reverse_next.i, %list_reverse_body.i ]
  %20 = xor i32 %storemerge10891125.i, -1
  %list_reverse_opposite.i = add i32 %list_len631.i, %20
  %21 = zext nneg i32 %storemerge10891125.i to i64
  %list_value_ptr636.i = getelementptr inbounds double, ptr %list_value_base635.i, i64 %21
  %list_tag_ptr639.i = getelementptr inbounds i32, ptr %list_tag_base638.i, i64 %21
  %list_value640.i = load double, ptr %list_value_ptr636.i, align 8
  %list_tag641.i = load i32, ptr %list_tag_ptr639.i, align 4
  %22 = sext i32 %list_reverse_opposite.i to i64
  %list_value_ptr645.i = getelementptr inbounds double, ptr %list_value_base635.i, i64 %22
  %list_tag_ptr648.i = getelementptr inbounds i32, ptr %list_tag_base638.i, i64 %22
  %list_value649.i = load double, ptr %list_value_ptr645.i, align 8
  %list_tag650.i = load i32, ptr %list_tag_ptr648.i, align 4
  store double %list_value649.i, ptr %list_value_ptr636.i, align 8
  store i32 %list_tag650.i, ptr %list_tag_ptr639.i, align 4
  store double %list_value640.i, ptr %list_value_ptr645.i, align 8
  store i32 %list_tag641.i, ptr %list_tag_ptr648.i, align 4
  %list_reverse_next.i = add nuw nsw i32 %storemerge10891125.i, 1
  %list_reverse_keep_going.i = icmp ult i32 %list_reverse_next.i, %list_reverse_half1088.i
  br i1 %list_reverse_keep_going.i, label %list_reverse_body.i, label %print_list689.i

print_list689.i:                                  ; preds = %list_reverse_body.i, %print_list_after537.i
  %putchar1093.i = tail call i32 @putchar(i32 91)
  %list_len710.i = load i32, ptr %list_length_ptr.i, align 4
  %print_list_keep_going7161126.not.i = icmp eq i32 %list_len710.i, 0
  br i1 %print_list_keep_going7161126.not.i, label %print_list_after714.i, label %print_list_body713.lr.ph.i

print_list_body713.lr.ph.i:                       ; preds = %print_list689.i
  %list_value_base724.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value729.peel.i = load double, ptr %list_value_base724.peel.i, align 8
  %print_inline_number_call731.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value729.peel.i)
  %print_list_keep_going716.peel.not.i = icmp eq i32 %list_len710.i, 1
  br i1 %print_list_keep_going716.peel.not.i, label %print_list_after714.i, label %print_list_body713.i

print_list_body713.i:                             ; preds = %print_list_body713.lr.ph.i, %print_list_body713.i
  %storemerge10941127.i = phi i32 [ %print_list_next733.i, %print_list_body713.i ], [ 1, %print_list_body713.lr.ph.i ]
  %print_list_comma_call721.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_base724.i = load ptr, ptr %list_value_base_slot.i, align 8
  %23 = sext i32 %storemerge10941127.i to i64
  %list_value_ptr725.i = getelementptr inbounds double, ptr %list_value_base724.i, i64 %23
  %list_value729.i = load double, ptr %list_value_ptr725.i, align 8
  %print_inline_number_call731.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value729.i)
  %print_list_next733.i = add nuw i32 %storemerge10941127.i, 1
  %print_list_keep_going716.i = icmp ult i32 %print_list_next733.i, %list_len710.i
  br i1 %print_list_keep_going716.i, label %print_list_body713.i, label %print_list_after714.i, !llvm.loop !2

print_list_after714.i:                            ; preds = %print_list_body713.i, %print_list_body713.lr.ph.i, %print_list689.i
  %puts1095.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.62)
  %list_id796.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id797.i = add i32 %list_id796.i, 1
  store i32 %next_list_id797.i, ptr @pyib_next_list_id, align 4
  %24 = sext i32 %list_id796.i to i64
  %list_length_ptr798.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %24
  store i32 0, ptr %list_length_ptr798.i, align 4
  %list_capacity_ptr799.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %24
  store i32 8, ptr %list_capacity_ptr799.i, align 4
  %list_values_alloc800.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc801.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot802.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %24
  %list_tag_base_slot803.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %24
  store ptr %list_values_alloc800.i, ptr %list_value_base_slot802.i, align 8
  store ptr %list_tags_alloc801.i, ptr %list_tag_base_slot803.i, align 8
  %list_len806.i = load i32, ptr %list_length_ptr.i, align 4
  %list_copy_keep_going1128.not.i = icmp eq i32 %list_len806.i, 0
  br i1 %list_copy_keep_going1128.not.i, label %list_copy_after.i, label %list_copy_body.i

list_copy_body.i:                                 ; preds = %print_list_after714.i, %list_grow_after825.i
  %storemerge10981129.i = phi i32 [ %list_copy_next.i, %list_grow_after825.i ], [ 0, %print_list_after714.i ]
  %25 = xor i32 %storemerge10981129.i, -1
  %copy_reverse_index.i = add i32 %list_len806.i, %25
  %list_value_base810.i = load ptr, ptr %list_value_base_slot.i, align 8
  %26 = sext i32 %copy_reverse_index.i to i64
  %list_value_ptr811.i = getelementptr inbounds double, ptr %list_value_base810.i, i64 %26
  %list_tag_base813.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr814.i = getelementptr inbounds i32, ptr %list_tag_base813.i, i64 %26
  %list_value815.i = load double, ptr %list_value_ptr811.i, align 8
  %list_tag816.i = load i32, ptr %list_tag_ptr814.i, align 4
  %list_len819.i = load i32, ptr %list_length_ptr798.i, align 4
  %list_capacity822.i = load i32, ptr %list_capacity_ptr799.i, align 4
  %list_needs_growth823.not.i = icmp ult i32 %list_len819.i, %list_capacity822.i
  br i1 %list_needs_growth823.not.i, label %list_grow_after825.i, label %list_grow824.i

list_copy_after.i:                                ; preds = %list_grow_after825.i, %print_list_after714.i
  %list_id856.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id857.i = add i32 %list_id856.i, 1
  store i32 %next_list_id857.i, ptr @pyib_next_list_id, align 4
  %27 = sext i32 %list_id856.i to i64
  %list_length_ptr858.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %27
  store i32 0, ptr %list_length_ptr858.i, align 4
  %list_capacity_ptr859.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %27
  store i32 8, ptr %list_capacity_ptr859.i, align 4
  %list_values_alloc860.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc861.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot862.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %27
  %list_tag_base_slot863.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %27
  store ptr %list_values_alloc860.i, ptr %list_value_base_slot862.i, align 8
  store ptr %list_tags_alloc861.i, ptr %list_tag_base_slot863.i, align 8
  %list_len867.i = load i32, ptr %list_length_ptr798.i, align 4
  %list_copy_keep_going8731130.not.i = icmp eq i32 %list_len867.i, 0
  br i1 %list_copy_keep_going8731130.not.i, label %list_copy_after871.i, label %list_copy_body870.i

list_grow824.i:                                   ; preds = %list_copy_body.i
  %list_capacity_doubled826.i = shl i32 %list_capacity822.i, 1
  %list_required_capacity827.i = add i32 %list_len819.i, 1
  %list_new_capacity829.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled826.i, i32 %list_required_capacity827.i)
  %list_value_bytes830.i = shl i32 %list_new_capacity829.i, 3
  %list_tag_bytes831.i = shl i32 %list_new_capacity829.i, 2
  %old_list_values834.i = load ptr, ptr %list_value_base_slot802.i, align 8
  %old_list_tags835.i = load ptr, ptr %list_tag_base_slot803.i, align 8
  %new_list_values836.i = tail call ptr @realloc(ptr %old_list_values834.i, i32 %list_value_bytes830.i)
  %new_list_tags837.i = tail call ptr @realloc(ptr %old_list_tags835.i, i32 %list_tag_bytes831.i)
  store ptr %new_list_values836.i, ptr %list_value_base_slot802.i, align 8
  store ptr %new_list_tags837.i, ptr %list_tag_base_slot803.i, align 8
  store i32 %list_new_capacity829.i, ptr %list_capacity_ptr799.i, align 4
  br label %list_grow_after825.i

list_grow_after825.i:                             ; preds = %list_grow824.i, %list_copy_body.i
  %list_value_base840.i = load ptr, ptr %list_value_base_slot802.i, align 8
  %28 = sext i32 %list_len819.i to i64
  %list_value_ptr841.i = getelementptr inbounds double, ptr %list_value_base840.i, i64 %28
  %list_tag_base843.i = load ptr, ptr %list_tag_base_slot803.i, align 8
  %list_tag_ptr844.i = getelementptr inbounds i32, ptr %list_tag_base843.i, i64 %28
  store double %list_value815.i, ptr %list_value_ptr841.i, align 8
  store i32 %list_tag816.i, ptr %list_tag_ptr844.i, align 4
  %list_len_inc845.i = add i32 %list_len819.i, 1
  store i32 %list_len_inc845.i, ptr %list_length_ptr798.i, align 4
  %list_copy_next.i = add nuw i32 %storemerge10981129.i, 1
  %list_copy_keep_going.i = icmp ult i32 %list_copy_next.i, %list_len806.i
  br i1 %list_copy_keep_going.i, label %list_copy_body.i, label %list_copy_after.i

list_copy_body870.i:                              ; preds = %list_copy_after.i, %list_grow_after892.i
  %storemerge10991131.i = phi i32 [ %list_copy_next914.i, %list_grow_after892.i ], [ 0, %list_copy_after.i ]
  %list_value_base877.i = load ptr, ptr %list_value_base_slot802.i, align 8
  %29 = sext i32 %storemerge10991131.i to i64
  %list_value_ptr878.i = getelementptr inbounds double, ptr %list_value_base877.i, i64 %29
  %list_tag_base880.i = load ptr, ptr %list_tag_base_slot803.i, align 8
  %list_tag_ptr881.i = getelementptr inbounds i32, ptr %list_tag_base880.i, i64 %29
  %list_value882.i = load double, ptr %list_value_ptr878.i, align 8
  %list_tag883.i = load i32, ptr %list_tag_ptr881.i, align 4
  %list_len886.i = load i32, ptr %list_length_ptr858.i, align 4
  %list_capacity889.i = load i32, ptr %list_capacity_ptr859.i, align 4
  %list_needs_growth890.not.i = icmp ult i32 %list_len886.i, %list_capacity889.i
  br i1 %list_needs_growth890.not.i, label %list_grow_after892.i, label %list_grow891.i

list_copy_after871.i:                             ; preds = %list_grow_after892.i, %list_copy_after.i
  %putchar1100.i = tail call i32 @putchar(i32 91)
  %list_len948.i = load i32, ptr %list_length_ptr858.i, align 4
  %print_list_keep_going9541132.not.i = icmp eq i32 %list_len948.i, 0
  br i1 %print_list_keep_going9541132.not.i, label %py_main.exit, label %print_list_body951.lr.ph.i

print_list_body951.lr.ph.i:                       ; preds = %list_copy_after871.i
  %list_value_base962.peel.i = load ptr, ptr %list_value_base_slot862.i, align 8
  %list_value967.peel.i = load double, ptr %list_value_base962.peel.i, align 8
  %print_inline_number_call969.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value967.peel.i)
  %print_list_keep_going954.peel.not.i = icmp eq i32 %list_len948.i, 1
  br i1 %print_list_keep_going954.peel.not.i, label %py_main.exit, label %print_list_body951.i

list_grow891.i:                                   ; preds = %list_copy_body870.i
  %list_capacity_doubled893.i = shl i32 %list_capacity889.i, 1
  %list_required_capacity894.i = add i32 %list_len886.i, 1
  %list_new_capacity896.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled893.i, i32 %list_required_capacity894.i)
  %list_value_bytes897.i = shl i32 %list_new_capacity896.i, 3
  %list_tag_bytes898.i = shl i32 %list_new_capacity896.i, 2
  %old_list_values901.i = load ptr, ptr %list_value_base_slot862.i, align 8
  %old_list_tags902.i = load ptr, ptr %list_tag_base_slot863.i, align 8
  %new_list_values903.i = tail call ptr @realloc(ptr %old_list_values901.i, i32 %list_value_bytes897.i)
  %new_list_tags904.i = tail call ptr @realloc(ptr %old_list_tags902.i, i32 %list_tag_bytes898.i)
  store ptr %new_list_values903.i, ptr %list_value_base_slot862.i, align 8
  store ptr %new_list_tags904.i, ptr %list_tag_base_slot863.i, align 8
  store i32 %list_new_capacity896.i, ptr %list_capacity_ptr859.i, align 4
  br label %list_grow_after892.i

list_grow_after892.i:                             ; preds = %list_grow891.i, %list_copy_body870.i
  %list_value_base907.i = load ptr, ptr %list_value_base_slot862.i, align 8
  %30 = sext i32 %list_len886.i to i64
  %list_value_ptr908.i = getelementptr inbounds double, ptr %list_value_base907.i, i64 %30
  %list_tag_base910.i = load ptr, ptr %list_tag_base_slot863.i, align 8
  %list_tag_ptr911.i = getelementptr inbounds i32, ptr %list_tag_base910.i, i64 %30
  store double %list_value882.i, ptr %list_value_ptr908.i, align 8
  store i32 %list_tag883.i, ptr %list_tag_ptr911.i, align 4
  %list_len_inc912.i = add i32 %list_len886.i, 1
  store i32 %list_len_inc912.i, ptr %list_length_ptr858.i, align 4
  %list_copy_next914.i = add nuw i32 %storemerge10991131.i, 1
  %list_copy_keep_going873.i = icmp ult i32 %list_copy_next914.i, %list_len867.i
  br i1 %list_copy_keep_going873.i, label %list_copy_body870.i, label %list_copy_after871.i

print_list_body951.i:                             ; preds = %print_list_body951.lr.ph.i, %print_list_body951.i
  %storemerge11011133.i = phi i32 [ %print_list_next971.i, %print_list_body951.i ], [ 1, %print_list_body951.lr.ph.i ]
  %print_list_comma_call959.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_base962.i = load ptr, ptr %list_value_base_slot862.i, align 8
  %31 = sext i32 %storemerge11011133.i to i64
  %list_value_ptr963.i = getelementptr inbounds double, ptr %list_value_base962.i, i64 %31
  %list_value967.i = load double, ptr %list_value_ptr963.i, align 8
  %print_inline_number_call969.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value967.i)
  %print_list_next971.i = add nuw i32 %storemerge11011133.i, 1
  %print_list_keep_going954.i = icmp ult i32 %print_list_next971.i, %list_len948.i
  br i1 %print_list_keep_going954.i, label %print_list_body951.i, label %py_main.exit, !llvm.loop !3

py_main.exit:                                     ; preds = %print_list_body951.i, %list_copy_after871.i, %print_list_body951.lr.ph.i
  %puts1102.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.62)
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
