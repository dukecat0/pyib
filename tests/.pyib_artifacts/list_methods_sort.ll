; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@fmt_print.24 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.64 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.65 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str.88 = private unnamed_addr constant [2 x i8] c"]\00", align 1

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
  %list_extend_keep_going1280.not.i = icmp eq i32 %list_len_inc131.i, 0
  br i1 %list_extend_keep_going1280.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after111.i, %list_grow_after160.i
  %storemerge1281.i = phi i32 [ %list_extend_next.i, %list_grow_after160.i ], [ 0, %list_grow_after111.i ]
  %list_value_base147.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %7 = sext i32 %storemerge1281.i to i64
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
  %list_count_keep_going1284.not.i = icmp eq i32 %list_len223.i, 0
  br i1 %list_count_keep_going1284.not.i, label %list_count_after.i, label %list_count_body.lr.ph.i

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
  %list_extend_next.i = add nuw i32 %storemerge1281.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len_inc131.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_count_body.i:                                ; preds = %list_count_body.i, %list_count_body.lr.ph.i.new
  %list_count_next23512821286.i = phi i32 [ 0, %list_count_body.lr.ph.i.new ], [ %list_count_next235.i.1, %list_count_body.i ]
  %list_count_next12831285.i = phi double [ 0.000000e+00, %list_count_body.lr.ph.i.new ], [ %list_count_next.i.1, %list_count_body.i ]
  %niter = phi i32 [ 0, %list_count_body.lr.ph.i.new ], [ %niter.next.1, %list_count_body.i ]
  %10 = sext i32 %list_count_next23512821286.i to i64
  %list_value_ptr228.i = getelementptr inbounds double, ptr %list_value_base227.i, i64 %10
  %list_tag_ptr231.i = getelementptr inbounds i32, ptr %list_tag_base230.i, i64 %10
  %list_value232.i = load double, ptr %list_value_ptr228.i, align 8
  %list_tag233.i = load i32, ptr %list_tag_ptr231.i, align 4
  %value_tag_eq.i = icmp eq i32 %list_tag233.i, 0
  %value_eq.i = fcmp oeq double %list_value232.i, 1.000000e+00
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %list_count_addend.i = uitofp i1 %runtime_eq.i to double
  %list_count_next.i = fadd double %list_count_next12831285.i, %list_count_addend.i
  %list_count_next235.i = or disjoint i32 %list_count_next23512821286.i, 1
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
  %list_count_next235.i.1 = add nuw i32 %list_count_next23512821286.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %list_count_after.i.loopexit.unr-lcssa, label %list_count_body.i

list_count_after.i.loopexit.unr-lcssa:            ; preds = %list_count_body.i, %list_count_body.lr.ph.i
  %list_count_next.i.lcssa.ph = phi double [ undef, %list_count_body.lr.ph.i ], [ %list_count_next.i.1, %list_count_body.i ]
  %list_count_next23512821286.i.unr = phi i32 [ 0, %list_count_body.lr.ph.i ], [ %list_count_next235.i.1, %list_count_body.i ]
  %list_count_next12831285.i.unr = phi double [ 0.000000e+00, %list_count_body.lr.ph.i ], [ %list_count_next.i.1, %list_count_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %list_count_after.i, label %list_count_body.i.epil

list_count_body.i.epil:                           ; preds = %list_count_after.i.loopexit.unr-lcssa
  %12 = sext i32 %list_count_next23512821286.i.unr to i64
  %list_value_ptr228.i.epil = getelementptr inbounds double, ptr %list_value_base227.i, i64 %12
  %list_tag_ptr231.i.epil = getelementptr inbounds i32, ptr %list_tag_base230.i, i64 %12
  %list_value232.i.epil = load double, ptr %list_value_ptr228.i.epil, align 8
  %list_tag233.i.epil = load i32, ptr %list_tag_ptr231.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %list_tag233.i.epil, 0
  %value_eq.i.epil = fcmp oeq double %list_value232.i.epil, 1.000000e+00
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %list_count_addend.i.epil = uitofp i1 %runtime_eq.i.epil to double
  %list_count_next.i.epil = fadd double %list_count_next12831285.i.unr, %list_count_addend.i.epil
  br label %list_count_after.i

list_count_after.i:                               ; preds = %list_count_body.i.epil, %list_count_after.i.loopexit.unr-lcssa, %list_extend_after.i
  %list_count_next1283.lcssa.i = phi double [ 0.000000e+00, %list_extend_after.i ], [ %list_count_next.i.lcssa.ph, %list_count_after.i.loopexit.unr-lcssa ], [ %list_count_next.i.epil, %list_count_body.i.epil ]
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.24, double %list_count_next1283.lcssa.i)
  %list_len335.i = load i32, ptr %list_length_ptr.i, align 4
  %list_index_keep_going1290.not.i = icmp eq i32 %list_len335.i, 0
  br i1 %list_index_keep_going1290.not.i, label %list_index_after.i, label %list_index_body.lr.ph.i

list_index_body.lr.ph.i:                          ; preds = %list_count_after.i
  %list_value_base339.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base342.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %xtraiter5 = and i32 %list_len335.i, 1
  %13 = icmp eq i32 %list_len335.i, 1
  br i1 %13, label %list_index_after.i.loopexit.unr-lcssa, label %list_index_body.lr.ph.i.new

list_index_body.lr.ph.i.new:                      ; preds = %list_index_body.lr.ph.i
  %unroll_iter8 = and i32 %list_len335.i, -2
  br label %list_index_body.i

list_index_body.i:                                ; preds = %list_index_body.i, %list_index_body.lr.ph.i.new
  %list_index_next12881292.i = phi i32 [ 0, %list_index_body.lr.ph.i.new ], [ %list_index_next.i.1, %list_index_body.i ]
  %list_index_next_result12891291.i = phi i32 [ -1, %list_index_body.lr.ph.i.new ], [ %list_index_next_result.i.1, %list_index_body.i ]
  %niter9 = phi i32 [ 0, %list_index_body.lr.ph.i.new ], [ %niter9.next.1, %list_index_body.i ]
  %list_index_not_found.i = icmp eq i32 %list_index_next_result12891291.i, -1
  %14 = sext i32 %list_index_next12881292.i to i64
  %list_value_ptr340.i = getelementptr inbounds double, ptr %list_value_base339.i, i64 %14
  %list_tag_ptr343.i = getelementptr inbounds i32, ptr %list_tag_base342.i, i64 %14
  %list_value344.i = load double, ptr %list_value_ptr340.i, align 8
  %list_tag345.i = load i32, ptr %list_tag_ptr343.i, align 4
  %value_tag_eq346.i = icmp eq i32 %list_tag345.i, 0
  %value_eq347.i = fcmp oeq double %list_value344.i, 3.000000e+00
  %runtime_eq348.i = and i1 %value_eq347.i, %value_tag_eq346.i
  %list_index_should_store.i = and i1 %list_index_not_found.i, %runtime_eq348.i
  %list_index_next_result.i = select i1 %list_index_should_store.i, i32 %list_index_next12881292.i, i32 %list_index_next_result12891291.i
  %list_index_next.i = or disjoint i32 %list_index_next12881292.i, 1
  %list_index_not_found.i.1 = icmp eq i32 %list_index_next_result.i, -1
  %15 = sext i32 %list_index_next.i to i64
  %list_value_ptr340.i.1 = getelementptr inbounds double, ptr %list_value_base339.i, i64 %15
  %list_tag_ptr343.i.1 = getelementptr inbounds i32, ptr %list_tag_base342.i, i64 %15
  %list_value344.i.1 = load double, ptr %list_value_ptr340.i.1, align 8
  %list_tag345.i.1 = load i32, ptr %list_tag_ptr343.i.1, align 4
  %value_tag_eq346.i.1 = icmp eq i32 %list_tag345.i.1, 0
  %value_eq347.i.1 = fcmp oeq double %list_value344.i.1, 3.000000e+00
  %runtime_eq348.i.1 = and i1 %value_eq347.i.1, %value_tag_eq346.i.1
  %list_index_should_store.i.1 = and i1 %list_index_not_found.i.1, %runtime_eq348.i.1
  %list_index_next_result.i.1 = select i1 %list_index_should_store.i.1, i32 %list_index_next.i, i32 %list_index_next_result.i
  %list_index_next.i.1 = add nuw i32 %list_index_next12881292.i, 2
  %niter9.next.1 = add i32 %niter9, 2
  %niter9.ncmp.1.not = icmp eq i32 %niter9.next.1, %unroll_iter8
  br i1 %niter9.ncmp.1.not, label %list_index_after.i.loopexit.unr-lcssa, label %list_index_body.i

list_index_after.i.loopexit.unr-lcssa:            ; preds = %list_index_body.i, %list_index_body.lr.ph.i
  %list_index_next_result.i.lcssa.ph = phi i32 [ undef, %list_index_body.lr.ph.i ], [ %list_index_next_result.i.1, %list_index_body.i ]
  %list_index_next12881292.i.unr = phi i32 [ 0, %list_index_body.lr.ph.i ], [ %list_index_next.i.1, %list_index_body.i ]
  %list_index_next_result12891291.i.unr = phi i32 [ -1, %list_index_body.lr.ph.i ], [ %list_index_next_result.i.1, %list_index_body.i ]
  %lcmp.mod6.not = icmp eq i32 %xtraiter5, 0
  br i1 %lcmp.mod6.not, label %list_index_after.i, label %list_index_body.i.epil

list_index_body.i.epil:                           ; preds = %list_index_after.i.loopexit.unr-lcssa
  %list_index_not_found.i.epil = icmp eq i32 %list_index_next_result12891291.i.unr, -1
  %16 = sext i32 %list_index_next12881292.i.unr to i64
  %list_value_ptr340.i.epil = getelementptr inbounds double, ptr %list_value_base339.i, i64 %16
  %list_tag_ptr343.i.epil = getelementptr inbounds i32, ptr %list_tag_base342.i, i64 %16
  %list_value344.i.epil = load double, ptr %list_value_ptr340.i.epil, align 8
  %list_tag345.i.epil = load i32, ptr %list_tag_ptr343.i.epil, align 4
  %value_tag_eq346.i.epil = icmp eq i32 %list_tag345.i.epil, 0
  %value_eq347.i.epil = fcmp oeq double %list_value344.i.epil, 3.000000e+00
  %runtime_eq348.i.epil = and i1 %value_eq347.i.epil, %value_tag_eq346.i.epil
  %list_index_should_store.i.epil = and i1 %list_index_not_found.i.epil, %runtime_eq348.i.epil
  %list_index_next_result.i.epil = select i1 %list_index_should_store.i.epil, i32 %list_index_next12881292.i.unr, i32 %list_index_next_result12891291.i.unr
  br label %list_index_after.i

list_index_after.i:                               ; preds = %list_index_body.i.epil, %list_index_after.i.loopexit.unr-lcssa, %list_count_after.i
  %list_index_next_result1289.lcssa.i = phi i32 [ -1, %list_count_after.i ], [ %list_index_next_result.i.lcssa.ph, %list_index_after.i.loopexit.unr-lcssa ], [ %list_index_next_result.i.epil, %list_index_body.i.epil ]
  %list_index_result_f64.i = sitofp i32 %list_index_next_result1289.lcssa.i to double
  %print_number_call482.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.24, double %list_index_result_f64.i)
  %list_len517.i = load i32, ptr %list_length_ptr.i, align 4
  %list_sort_outer_keep_going1296.not.i = icmp eq i32 %list_len517.i, 0
  br i1 %list_sort_outer_keep_going1296.not.i, label %print_list575.i, label %list_sort_inner_cond.preheader.i.preheader

list_sort_inner_cond.preheader.i.preheader:       ; preds = %list_index_after.i
  %sort_next_in_bounds.i1.not = icmp eq i32 %list_len517.i, 1
  br label %list_sort_inner_cond.preheader.i

list_sort_inner_cond.preheader.i:                 ; preds = %list_sort_inner_cond.preheader.i.preheader, %list_sort_inner_after.i
  %storemerge12491297.i = phi i32 [ %list_sort_outer_next.i, %list_sort_inner_after.i ], [ 0, %list_sort_inner_cond.preheader.i.preheader ]
  br i1 %sort_next_in_bounds.i1.not, label %list_sort_inner_after.i, label %list_sort_compare.i.preheader

list_sort_compare.i.preheader:                    ; preds = %list_sort_inner_cond.preheader.i
  %list_value_base520.i = load ptr, ptr %list_value_base_slot.i, align 8
  br label %list_sort_compare.i

list_sort_inner_after.i:                          ; preds = %list_sort_after_compare.i, %list_sort_inner_cond.preheader.i
  %list_sort_outer_next.i = add nuw i32 %storemerge12491297.i, 1
  %list_sort_outer_keep_going.i = icmp ult i32 %list_sort_outer_next.i, %list_len517.i
  br i1 %list_sort_outer_keep_going.i, label %list_sort_inner_cond.preheader.i, label %print_list575.i

list_sort_compare.i:                              ; preds = %list_sort_compare.i.preheader, %list_sort_after_compare.i
  %list_sort_j_next.i3 = phi i32 [ %list_sort_j_next.i, %list_sort_after_compare.i ], [ 1, %list_sort_compare.i.preheader ]
  %storemerge12791295.i2 = phi i32 [ %list_sort_j_next.i3, %list_sort_after_compare.i ], [ 0, %list_sort_compare.i.preheader ]
  %17 = sext i32 %storemerge12791295.i2 to i64
  %list_value_ptr521.i = getelementptr inbounds double, ptr %list_value_base520.i, i64 %17
  %list_value525.i = load double, ptr %list_value_ptr521.i, align 8
  %18 = sext i32 %list_sort_j_next.i3 to i64
  %list_value_ptr530.i = getelementptr inbounds double, ptr %list_value_base520.i, i64 %18
  %list_value534.i = load double, ptr %list_value_ptr530.i, align 8
  %list_sort_swap.i = fcmp ogt double %list_value525.i, %list_value534.i
  br i1 %list_sort_swap.i, label %list_sort_swap536.i, label %list_sort_after_compare.i

list_sort_after_compare.i:                        ; preds = %list_sort_swap536.i, %list_sort_compare.i
  %list_sort_j_next.i = add nuw i32 %list_sort_j_next.i3, 1
  %sort_next_in_bounds.i = icmp ult i32 %list_sort_j_next.i, %list_len517.i
  br i1 %sort_next_in_bounds.i, label %list_sort_compare.i, label %list_sort_inner_after.i

list_sort_swap536.i:                              ; preds = %list_sort_compare.i
  %list_tag_base523.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr533.i = getelementptr inbounds i32, ptr %list_tag_base523.i, i64 %18
  %list_tag535.i = load i32, ptr %list_tag_ptr533.i, align 4
  %list_tag_ptr524.i = getelementptr inbounds i32, ptr %list_tag_base523.i, i64 %17
  %list_tag526.i = load i32, ptr %list_tag_ptr524.i, align 4
  store double %list_value534.i, ptr %list_value_ptr521.i, align 8
  store i32 %list_tag535.i, ptr %list_tag_ptr524.i, align 4
  store double %list_value525.i, ptr %list_value_ptr530.i, align 8
  store i32 %list_tag526.i, ptr %list_tag_ptr533.i, align 4
  br label %list_sort_after_compare.i

print_list575.i:                                  ; preds = %list_sort_inner_after.i, %list_index_after.i
  %putchar1255.i = tail call i32 @putchar(i32 91)
  %list_len599.i = load i32, ptr %list_length_ptr.i, align 4
  %print_list_keep_going6051298.not.i = icmp eq i32 %list_len599.i, 0
  br i1 %print_list_keep_going6051298.not.i, label %print_list_after603.i, label %print_list_body602.lr.ph.i

print_list_body602.lr.ph.i:                       ; preds = %print_list575.i
  %list_value_base613.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value618.peel.i = load double, ptr %list_value_base613.peel.i, align 8
  %print_inline_number_call620.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.65, double %list_value618.peel.i)
  %print_list_keep_going605.peel.not.i = icmp eq i32 %list_len599.i, 1
  br i1 %print_list_keep_going605.peel.not.i, label %print_list_after603.i, label %print_list_body602.i

print_list_body602.i:                             ; preds = %print_list_body602.lr.ph.i, %print_list_body602.i
  %storemerge12561299.i = phi i32 [ %print_list_next622.i, %print_list_body602.i ], [ 1, %print_list_body602.lr.ph.i ]
  %print_list_comma_call610.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.64)
  %list_value_base613.i = load ptr, ptr %list_value_base_slot.i, align 8
  %19 = sext i32 %storemerge12561299.i to i64
  %list_value_ptr614.i = getelementptr inbounds double, ptr %list_value_base613.i, i64 %19
  %list_value618.i = load double, ptr %list_value_ptr614.i, align 8
  %print_inline_number_call620.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.65, double %list_value618.i)
  %print_list_next622.i = add nuw i32 %storemerge12561299.i, 1
  %print_list_keep_going605.i = icmp ult i32 %print_list_next622.i, %list_len599.i
  br i1 %print_list_keep_going605.i, label %print_list_body602.i, label %print_list_after603.i, !llvm.loop !0

print_list_after603.i:                            ; preds = %print_list_body602.i, %print_list_body602.lr.ph.i, %print_list575.i
  %puts1257.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.88)
  %list_len729.i = load i32, ptr %list_length_ptr.i, align 4
  %list_reverse_half1260.i = lshr i32 %list_len729.i, 1
  %list_reverse_keep_going1300.not.i = icmp ult i32 %list_len729.i, 2
  br i1 %list_reverse_keep_going1300.not.i, label %print_list787.i, label %list_reverse_body.lr.ph.i

list_reverse_body.lr.ph.i:                        ; preds = %print_list_after603.i
  %list_value_base733.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base736.i = load ptr, ptr %list_tag_base_slot.i, align 8
  br label %list_reverse_body.i

list_reverse_body.i:                              ; preds = %list_reverse_body.i, %list_reverse_body.lr.ph.i
  %storemerge12611301.i = phi i32 [ 0, %list_reverse_body.lr.ph.i ], [ %list_reverse_next.i, %list_reverse_body.i ]
  %20 = xor i32 %storemerge12611301.i, -1
  %list_reverse_opposite.i = add i32 %list_len729.i, %20
  %21 = zext nneg i32 %storemerge12611301.i to i64
  %list_value_ptr734.i = getelementptr inbounds double, ptr %list_value_base733.i, i64 %21
  %list_tag_ptr737.i = getelementptr inbounds i32, ptr %list_tag_base736.i, i64 %21
  %list_value738.i = load double, ptr %list_value_ptr734.i, align 8
  %list_tag739.i = load i32, ptr %list_tag_ptr737.i, align 4
  %22 = sext i32 %list_reverse_opposite.i to i64
  %list_value_ptr743.i = getelementptr inbounds double, ptr %list_value_base733.i, i64 %22
  %list_tag_ptr746.i = getelementptr inbounds i32, ptr %list_tag_base736.i, i64 %22
  %list_value747.i = load double, ptr %list_value_ptr743.i, align 8
  %list_tag748.i = load i32, ptr %list_tag_ptr746.i, align 4
  store double %list_value747.i, ptr %list_value_ptr734.i, align 8
  store i32 %list_tag748.i, ptr %list_tag_ptr737.i, align 4
  store double %list_value738.i, ptr %list_value_ptr743.i, align 8
  store i32 %list_tag739.i, ptr %list_tag_ptr746.i, align 4
  %list_reverse_next.i = add nuw nsw i32 %storemerge12611301.i, 1
  %list_reverse_keep_going.i = icmp ult i32 %list_reverse_next.i, %list_reverse_half1260.i
  br i1 %list_reverse_keep_going.i, label %list_reverse_body.i, label %print_list787.i

print_list787.i:                                  ; preds = %list_reverse_body.i, %print_list_after603.i
  %putchar1269.i = tail call i32 @putchar(i32 91)
  %list_len811.i = load i32, ptr %list_length_ptr.i, align 4
  %print_list_keep_going8171302.not.i = icmp eq i32 %list_len811.i, 0
  br i1 %print_list_keep_going8171302.not.i, label %print_list_after815.i, label %print_list_body814.lr.ph.i

print_list_body814.lr.ph.i:                       ; preds = %print_list787.i
  %list_value_base825.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value830.peel.i = load double, ptr %list_value_base825.peel.i, align 8
  %print_inline_number_call832.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.65, double %list_value830.peel.i)
  %print_list_keep_going817.peel.not.i = icmp eq i32 %list_len811.i, 1
  br i1 %print_list_keep_going817.peel.not.i, label %print_list_after815.i, label %print_list_body814.i

print_list_body814.i:                             ; preds = %print_list_body814.lr.ph.i, %print_list_body814.i
  %storemerge12701303.i = phi i32 [ %print_list_next834.i, %print_list_body814.i ], [ 1, %print_list_body814.lr.ph.i ]
  %print_list_comma_call822.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.64)
  %list_value_base825.i = load ptr, ptr %list_value_base_slot.i, align 8
  %23 = sext i32 %storemerge12701303.i to i64
  %list_value_ptr826.i = getelementptr inbounds double, ptr %list_value_base825.i, i64 %23
  %list_value830.i = load double, ptr %list_value_ptr826.i, align 8
  %print_inline_number_call832.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.65, double %list_value830.i)
  %print_list_next834.i = add nuw i32 %storemerge12701303.i, 1
  %print_list_keep_going817.i = icmp ult i32 %print_list_next834.i, %list_len811.i
  br i1 %print_list_keep_going817.i, label %print_list_body814.i, label %print_list_after815.i, !llvm.loop !2

print_list_after815.i:                            ; preds = %print_list_body814.i, %print_list_body814.lr.ph.i, %print_list787.i
  %puts1271.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.88)
  %list_id929.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id930.i = add i32 %list_id929.i, 1
  store i32 %next_list_id930.i, ptr @pyib_next_list_id, align 4
  %24 = sext i32 %list_id929.i to i64
  %list_length_ptr931.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %24
  store i32 0, ptr %list_length_ptr931.i, align 4
  %list_capacity_ptr932.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %24
  store i32 8, ptr %list_capacity_ptr932.i, align 4
  %list_values_alloc933.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc934.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot935.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %24
  %list_tag_base_slot936.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %24
  store ptr %list_values_alloc933.i, ptr %list_value_base_slot935.i, align 8
  store ptr %list_tags_alloc934.i, ptr %list_tag_base_slot936.i, align 8
  %list_len939.i = load i32, ptr %list_length_ptr.i, align 4
  %list_copy_keep_going1304.not.i = icmp eq i32 %list_len939.i, 0
  br i1 %list_copy_keep_going1304.not.i, label %list_copy_after.i, label %list_copy_body.i

list_copy_body.i:                                 ; preds = %print_list_after815.i, %list_grow_after958.i
  %storemerge12741305.i = phi i32 [ %list_copy_next.i, %list_grow_after958.i ], [ 0, %print_list_after815.i ]
  %25 = xor i32 %storemerge12741305.i, -1
  %copy_reverse_index.i = add i32 %list_len939.i, %25
  %list_value_base943.i = load ptr, ptr %list_value_base_slot.i, align 8
  %26 = sext i32 %copy_reverse_index.i to i64
  %list_value_ptr944.i = getelementptr inbounds double, ptr %list_value_base943.i, i64 %26
  %list_tag_base946.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr947.i = getelementptr inbounds i32, ptr %list_tag_base946.i, i64 %26
  %list_value948.i = load double, ptr %list_value_ptr944.i, align 8
  %list_tag949.i = load i32, ptr %list_tag_ptr947.i, align 4
  %list_len952.i = load i32, ptr %list_length_ptr931.i, align 4
  %list_capacity955.i = load i32, ptr %list_capacity_ptr932.i, align 4
  %list_needs_growth956.not.i = icmp ult i32 %list_len952.i, %list_capacity955.i
  br i1 %list_needs_growth956.not.i, label %list_grow_after958.i, label %list_grow957.i

list_copy_after.i:                                ; preds = %list_grow_after958.i, %print_list_after815.i
  %list_id989.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id990.i = add i32 %list_id989.i, 1
  store i32 %next_list_id990.i, ptr @pyib_next_list_id, align 4
  %27 = sext i32 %list_id989.i to i64
  %list_length_ptr991.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %27
  store i32 0, ptr %list_length_ptr991.i, align 4
  %list_capacity_ptr992.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %27
  store i32 8, ptr %list_capacity_ptr992.i, align 4
  %list_values_alloc993.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc994.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot995.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %27
  %list_tag_base_slot996.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %27
  store ptr %list_values_alloc993.i, ptr %list_value_base_slot995.i, align 8
  store ptr %list_tags_alloc994.i, ptr %list_tag_base_slot996.i, align 8
  %list_len1000.i = load i32, ptr %list_length_ptr931.i, align 4
  %list_copy_keep_going10061306.not.i = icmp eq i32 %list_len1000.i, 0
  br i1 %list_copy_keep_going10061306.not.i, label %list_copy_after1004.i, label %list_copy_body1003.i

list_grow957.i:                                   ; preds = %list_copy_body.i
  %list_capacity_doubled959.i = shl i32 %list_capacity955.i, 1
  %list_required_capacity960.i = add i32 %list_len952.i, 1
  %list_new_capacity962.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled959.i, i32 %list_required_capacity960.i)
  %list_value_bytes963.i = shl i32 %list_new_capacity962.i, 3
  %list_tag_bytes964.i = shl i32 %list_new_capacity962.i, 2
  %old_list_values967.i = load ptr, ptr %list_value_base_slot935.i, align 8
  %old_list_tags968.i = load ptr, ptr %list_tag_base_slot936.i, align 8
  %new_list_values969.i = tail call ptr @realloc(ptr %old_list_values967.i, i32 %list_value_bytes963.i)
  %new_list_tags970.i = tail call ptr @realloc(ptr %old_list_tags968.i, i32 %list_tag_bytes964.i)
  store ptr %new_list_values969.i, ptr %list_value_base_slot935.i, align 8
  store ptr %new_list_tags970.i, ptr %list_tag_base_slot936.i, align 8
  store i32 %list_new_capacity962.i, ptr %list_capacity_ptr932.i, align 4
  br label %list_grow_after958.i

list_grow_after958.i:                             ; preds = %list_grow957.i, %list_copy_body.i
  %list_value_base973.i = load ptr, ptr %list_value_base_slot935.i, align 8
  %28 = sext i32 %list_len952.i to i64
  %list_value_ptr974.i = getelementptr inbounds double, ptr %list_value_base973.i, i64 %28
  %list_tag_base976.i = load ptr, ptr %list_tag_base_slot936.i, align 8
  %list_tag_ptr977.i = getelementptr inbounds i32, ptr %list_tag_base976.i, i64 %28
  store double %list_value948.i, ptr %list_value_ptr974.i, align 8
  store i32 %list_tag949.i, ptr %list_tag_ptr977.i, align 4
  %list_len_inc978.i = add i32 %list_len952.i, 1
  store i32 %list_len_inc978.i, ptr %list_length_ptr931.i, align 4
  %list_copy_next.i = add nuw i32 %storemerge12741305.i, 1
  %list_copy_keep_going.i = icmp ult i32 %list_copy_next.i, %list_len939.i
  br i1 %list_copy_keep_going.i, label %list_copy_body.i, label %list_copy_after.i

list_copy_body1003.i:                             ; preds = %list_copy_after.i, %list_grow_after1025.i
  %storemerge12751307.i = phi i32 [ %list_copy_next1047.i, %list_grow_after1025.i ], [ 0, %list_copy_after.i ]
  %list_value_base1010.i = load ptr, ptr %list_value_base_slot935.i, align 8
  %29 = sext i32 %storemerge12751307.i to i64
  %list_value_ptr1011.i = getelementptr inbounds double, ptr %list_value_base1010.i, i64 %29
  %list_tag_base1013.i = load ptr, ptr %list_tag_base_slot936.i, align 8
  %list_tag_ptr1014.i = getelementptr inbounds i32, ptr %list_tag_base1013.i, i64 %29
  %list_value1015.i = load double, ptr %list_value_ptr1011.i, align 8
  %list_tag1016.i = load i32, ptr %list_tag_ptr1014.i, align 4
  %list_len1019.i = load i32, ptr %list_length_ptr991.i, align 4
  %list_capacity1022.i = load i32, ptr %list_capacity_ptr992.i, align 4
  %list_needs_growth1023.not.i = icmp ult i32 %list_len1019.i, %list_capacity1022.i
  br i1 %list_needs_growth1023.not.i, label %list_grow_after1025.i, label %list_grow1024.i

list_copy_after1004.i:                            ; preds = %list_grow_after1025.i, %list_copy_after.i
  %putchar1276.i = tail call i32 @putchar(i32 91)
  %list_len1084.i = load i32, ptr %list_length_ptr991.i, align 4
  %print_list_keep_going10901308.not.i = icmp eq i32 %list_len1084.i, 0
  br i1 %print_list_keep_going10901308.not.i, label %py_main.exit, label %print_list_body1087.lr.ph.i

print_list_body1087.lr.ph.i:                      ; preds = %list_copy_after1004.i
  %list_value_base1098.peel.i = load ptr, ptr %list_value_base_slot995.i, align 8
  %list_value1103.peel.i = load double, ptr %list_value_base1098.peel.i, align 8
  %print_inline_number_call1105.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.65, double %list_value1103.peel.i)
  %print_list_keep_going1090.peel.not.i = icmp eq i32 %list_len1084.i, 1
  br i1 %print_list_keep_going1090.peel.not.i, label %py_main.exit, label %print_list_body1087.i

list_grow1024.i:                                  ; preds = %list_copy_body1003.i
  %list_capacity_doubled1026.i = shl i32 %list_capacity1022.i, 1
  %list_required_capacity1027.i = add i32 %list_len1019.i, 1
  %list_new_capacity1029.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1026.i, i32 %list_required_capacity1027.i)
  %list_value_bytes1030.i = shl i32 %list_new_capacity1029.i, 3
  %list_tag_bytes1031.i = shl i32 %list_new_capacity1029.i, 2
  %old_list_values1034.i = load ptr, ptr %list_value_base_slot995.i, align 8
  %old_list_tags1035.i = load ptr, ptr %list_tag_base_slot996.i, align 8
  %new_list_values1036.i = tail call ptr @realloc(ptr %old_list_values1034.i, i32 %list_value_bytes1030.i)
  %new_list_tags1037.i = tail call ptr @realloc(ptr %old_list_tags1035.i, i32 %list_tag_bytes1031.i)
  store ptr %new_list_values1036.i, ptr %list_value_base_slot995.i, align 8
  store ptr %new_list_tags1037.i, ptr %list_tag_base_slot996.i, align 8
  store i32 %list_new_capacity1029.i, ptr %list_capacity_ptr992.i, align 4
  br label %list_grow_after1025.i

list_grow_after1025.i:                            ; preds = %list_grow1024.i, %list_copy_body1003.i
  %list_value_base1040.i = load ptr, ptr %list_value_base_slot995.i, align 8
  %30 = sext i32 %list_len1019.i to i64
  %list_value_ptr1041.i = getelementptr inbounds double, ptr %list_value_base1040.i, i64 %30
  %list_tag_base1043.i = load ptr, ptr %list_tag_base_slot996.i, align 8
  %list_tag_ptr1044.i = getelementptr inbounds i32, ptr %list_tag_base1043.i, i64 %30
  store double %list_value1015.i, ptr %list_value_ptr1041.i, align 8
  store i32 %list_tag1016.i, ptr %list_tag_ptr1044.i, align 4
  %list_len_inc1045.i = add i32 %list_len1019.i, 1
  store i32 %list_len_inc1045.i, ptr %list_length_ptr991.i, align 4
  %list_copy_next1047.i = add nuw i32 %storemerge12751307.i, 1
  %list_copy_keep_going1006.i = icmp ult i32 %list_copy_next1047.i, %list_len1000.i
  br i1 %list_copy_keep_going1006.i, label %list_copy_body1003.i, label %list_copy_after1004.i

print_list_body1087.i:                            ; preds = %print_list_body1087.lr.ph.i, %print_list_body1087.i
  %storemerge12771309.i = phi i32 [ %print_list_next1107.i, %print_list_body1087.i ], [ 1, %print_list_body1087.lr.ph.i ]
  %print_list_comma_call1095.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.64)
  %list_value_base1098.i = load ptr, ptr %list_value_base_slot995.i, align 8
  %31 = sext i32 %storemerge12771309.i to i64
  %list_value_ptr1099.i = getelementptr inbounds double, ptr %list_value_base1098.i, i64 %31
  %list_value1103.i = load double, ptr %list_value_ptr1099.i, align 8
  %print_inline_number_call1105.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.65, double %list_value1103.i)
  %print_list_next1107.i = add nuw i32 %storemerge12771309.i, 1
  %print_list_keep_going1090.i = icmp ult i32 %print_list_next1107.i, %list_len1084.i
  br i1 %print_list_keep_going1090.i, label %print_list_body1087.i, label %py_main.exit, !llvm.loop !3

py_main.exit:                                     ; preds = %print_list_body1087.i, %list_copy_after1004.i, %print_list_body1087.lr.ph.i
  %puts1278.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.88)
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
