; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@list_comma.32 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.33 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.42 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.52 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.53 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.54 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.55 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.56 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  store double 1.000000e+01, ptr %list_value_ptr.i, align 8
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
  store double 2.000000e+01, ptr %list_value_ptr40.i, align 8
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
  store double 3.000000e+01, ptr %list_value_ptr69.i, align 8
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
  store double 4.000000e+01, ptr %list_value_ptr98.i, align 8
  store i32 0, ptr %list_tag_ptr101.i, align 4
  %list_len_inc102.i = add i32 %list_len.i, 4
  store i32 %list_len_inc102.i, ptr %list_length_ptr4.i, align 4
  %list_extend_keep_going885.not.i = icmp eq i32 %list_len_inc102.i, 0
  br i1 %list_extend_keep_going885.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after82.i, %list_grow_after131.i
  %storemerge886.i = phi i32 [ %list_extend_next.i, %list_grow_after131.i ], [ 0, %list_grow_after82.i ]
  %list_value_base118.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %6 = sext i32 %storemerge886.i to i64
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
  %list_value_base184.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base187.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_value189.i = load double, ptr %list_value_base184.i, align 8
  %list_tag190.i = load i32, ptr %list_tag_base187.i, align 4
  switch i32 %list_tag190.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 7, label %print_tuple.i
    i32 6, label %print_dict.i
    i32 4, label %print_after.i
  ]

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
  %list_extend_next.i = add nuw i32 %storemerge886.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len_inc102.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

print_bool.i:                                     ; preds = %list_extend_after.i
  %bool_true.i = fcmp ueq double %list_value189.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_list.i:                                     ; preds = %list_extend_after.i
  %putchar852.i = tail call i32 @putchar(i32 91)
  %list_len_id201.i = fptoui double %list_value189.i to i32
  %8 = sext i32 %list_len_id201.i to i64
  %list_length_ptr202.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %8
  %list_len203.i = load i32, ptr %list_length_ptr202.i, align 4
  %print_list_keep_going889.not.i = icmp eq i32 %list_len203.i, 0
  br i1 %print_list_keep_going889.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot206.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %8
  %list_value_base207.peel.i = load ptr, ptr %list_value_base_slot206.i, align 8
  %list_value212.peel.i = load double, ptr %list_value_base207.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value212.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len203.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %list_extend_after.i
  %putchar848.i = tail call i32 @putchar(i32 40)
  %list_len_id215.i = fptoui double %list_value189.i to i32
  %9 = sext i32 %list_len_id215.i to i64
  %list_length_ptr216.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %9
  %list_len217.i = load i32, ptr %list_length_ptr216.i, align 4
  %cond.i = icmp eq i32 %list_len217.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_body220.lr.ph.i

print_list_body220.lr.ph.i:                       ; preds = %print_tuple.i
  %list_value_base_slot230.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %9
  %list_value_base231.peel.i = load ptr, ptr %list_value_base_slot230.i, align 8
  %list_value236.peel.i = load double, ptr %list_value_base231.peel.i, align 8
  %print_inline_number_call238.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value236.peel.i)
  %cond908.i = icmp eq i32 %list_len217.i, 1
  br i1 %cond908.i, label %print_tuple_single_comma.i, label %print_list_body220.i

print_dict.i:                                     ; preds = %list_extend_after.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after.i

print_number.i:                                   ; preds = %list_extend_after.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value189.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_tuple_close.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %print_dict.i, %list_extend_after.i
  %list_value_base281.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr282.i = getelementptr inbounds double, ptr %list_value_base281.i, i64 2
  %list_tag_base284.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr285.i = getelementptr inbounds i32, ptr %list_tag_base284.i, i64 2
  %list_value286.i = load double, ptr %list_value_ptr282.i, align 8
  %list_tag287.i = load i32, ptr %list_tag_ptr285.i, align 4
  switch i32 %list_tag287.i, label %print_number303.i [
    i32 1, label %print_bool298.i
    i32 5, label %print_list300.i
    i32 7, label %print_tuple301.i
    i32 6, label %print_dict302.i
    i32 4, label %print_after304.i
  ]

print_true.i:                                     ; preds = %print_bool.i
  %puts856.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts855.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.55)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge853890.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base207.i = load ptr, ptr %list_value_base_slot206.i, align 8
  %10 = sext i32 %storemerge853890.i to i64
  %list_value_ptr208.i = getelementptr inbounds double, ptr %list_value_base207.i, i64 %10
  %list_value212.i = load double, ptr %list_value_ptr208.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value212.i)
  %print_list_next.i = add nuw i32 %storemerge853890.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len203.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts854.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.54)
  br label %print_after.i

print_list_body220.i:                             ; preds = %print_list_body220.lr.ph.i, %print_list_body220.i
  %storemerge849888.i = phi i32 [ %print_list_next240.i, %print_list_body220.i ], [ 1, %print_list_body220.lr.ph.i ]
  %print_list_comma_call228.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base231.i = load ptr, ptr %list_value_base_slot230.i, align 8
  %11 = sext i32 %storemerge849888.i to i64
  %list_value_ptr232.i = getelementptr inbounds double, ptr %list_value_base231.i, i64 %11
  %list_value236.i = load double, ptr %list_value_ptr232.i, align 8
  %print_inline_number_call238.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value236.i)
  %print_list_next240.i = add nuw i32 %storemerge849888.i, 1
  %print_list_keep_going223.i = icmp ult i32 %print_list_next240.i, %list_len217.i
  br i1 %print_list_keep_going223.i, label %print_list_body220.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_body220.lr.ph.i
  %putchar850.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body220.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts851.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after.i

print_bool298.i:                                  ; preds = %print_after.i
  %bool_true314.i = fcmp ueq double %list_value286.i, 0.000000e+00
  br i1 %bool_true314.i, label %print_false316.i, label %print_true315.i

print_list300.i:                                  ; preds = %print_after.i
  %putchar864.i = tail call i32 @putchar(i32 91)
  %list_len_id322.i = fptoui double %list_value286.i to i32
  %12 = sext i32 %list_len_id322.i to i64
  %list_length_ptr323.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %12
  %list_len324.i = load i32, ptr %list_length_ptr323.i, align 4
  %print_list_keep_going330893.not.i = icmp eq i32 %list_len324.i, 0
  br i1 %print_list_keep_going330893.not.i, label %print_list_after328.i, label %print_list_body327.lr.ph.i

print_list_body327.lr.ph.i:                       ; preds = %print_list300.i
  %list_value_base_slot337.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %12
  %list_value_base338.peel.i = load ptr, ptr %list_value_base_slot337.i, align 8
  %list_value343.peel.i = load double, ptr %list_value_base338.peel.i, align 8
  %print_inline_number_call345.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value343.peel.i)
  %print_list_keep_going330.peel.not.i = icmp eq i32 %list_len324.i, 1
  br i1 %print_list_keep_going330.peel.not.i, label %print_list_after328.i, label %print_list_body327.i

print_tuple301.i:                                 ; preds = %print_after.i
  %putchar860.i = tail call i32 @putchar(i32 40)
  %list_len_id350.i = fptoui double %list_value286.i to i32
  %13 = sext i32 %list_len_id350.i to i64
  %list_length_ptr351.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %13
  %list_len352.i = load i32, ptr %list_length_ptr351.i, align 4
  %cond909.i = icmp eq i32 %list_len352.i, 0
  br i1 %cond909.i, label %print_tuple_close377.i, label %print_list_body355.lr.ph.i

print_list_body355.lr.ph.i:                       ; preds = %print_tuple301.i
  %list_value_base_slot365.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %13
  %list_value_base366.peel.i = load ptr, ptr %list_value_base_slot365.i, align 8
  %list_value371.peel.i = load double, ptr %list_value_base366.peel.i, align 8
  %print_inline_number_call373.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value371.peel.i)
  %cond910.i = icmp eq i32 %list_len352.i, 1
  br i1 %cond910.i, label %print_tuple_single_comma376.i, label %print_list_body355.i

print_dict302.i:                                  ; preds = %print_after.i
  %putchar857.i = tail call i32 @putchar(i32 123)
  %puts859.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after304.i

print_number303.i:                                ; preds = %print_after.i
  %print_number_call419.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value286.i)
  br label %print_after304.i

print_after304.i:                                 ; preds = %print_tuple_close377.i, %print_list_after328.i, %print_false316.i, %print_true315.i, %print_number303.i, %print_dict302.i, %print_after.i
  %list_value_base464.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr465.i = getelementptr inbounds double, ptr %list_value_base464.i, i64 1
  %list_tag_base467.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr468.i = getelementptr inbounds i32, ptr %list_tag_base467.i, i64 1
  store double 9.900000e+01, ptr %list_value_ptr465.i, align 8
  store i32 0, ptr %list_tag_ptr468.i, align 4
  %list_value499.i = load double, ptr %list_value_base464.i, align 8
  %list_value535.i = load double, ptr %list_value_ptr465.i, align 8
  %fadd.i = fadd double %list_value499.i, %list_value535.i
  %list_value_ptr589.i = getelementptr inbounds double, ptr %list_value_base464.i, i64 3
  %list_tag_ptr592.i = getelementptr inbounds i32, ptr %list_tag_base467.i, i64 3
  store double %fadd.i, ptr %list_value_ptr589.i, align 8
  store i32 0, ptr %list_tag_ptr592.i, align 4
  %list_len607.i = load i32, ptr %list_length_ptr.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len607.i to double
  %iter_has_next900.not.i = icmp eq i32 %list_len607.i, 0
  br i1 %iter_has_next900.not.i, label %py_main.exit, label %for96_yield.i

print_true315.i:                                  ; preds = %print_bool298.i
  %puts868.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after304.i

print_false316.i:                                 ; preds = %print_bool298.i
  %puts867.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.55)
  br label %print_after304.i

print_list_body327.i:                             ; preds = %print_list_body327.lr.ph.i, %print_list_body327.i
  %storemerge865894.i = phi i32 [ %print_list_next347.i, %print_list_body327.i ], [ 1, %print_list_body327.lr.ph.i ]
  %print_list_comma_call335.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base338.i = load ptr, ptr %list_value_base_slot337.i, align 8
  %14 = sext i32 %storemerge865894.i to i64
  %list_value_ptr339.i = getelementptr inbounds double, ptr %list_value_base338.i, i64 %14
  %list_value343.i = load double, ptr %list_value_ptr339.i, align 8
  %print_inline_number_call345.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value343.i)
  %print_list_next347.i = add nuw i32 %storemerge865894.i, 1
  %print_list_keep_going330.i = icmp ult i32 %print_list_next347.i, %list_len324.i
  br i1 %print_list_keep_going330.i, label %print_list_body327.i, label %print_list_after328.i, !llvm.loop !3

print_list_after328.i:                            ; preds = %print_list_body327.i, %print_list_body327.lr.ph.i, %print_list300.i
  %puts866.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.54)
  br label %print_after304.i

print_list_body355.i:                             ; preds = %print_list_body355.lr.ph.i, %print_list_body355.i
  %storemerge861892.i = phi i32 [ %print_list_next375.i, %print_list_body355.i ], [ 1, %print_list_body355.lr.ph.i ]
  %print_list_comma_call363.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base366.i = load ptr, ptr %list_value_base_slot365.i, align 8
  %15 = sext i32 %storemerge861892.i to i64
  %list_value_ptr367.i = getelementptr inbounds double, ptr %list_value_base366.i, i64 %15
  %list_value371.i = load double, ptr %list_value_ptr367.i, align 8
  %print_inline_number_call373.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value371.i)
  %print_list_next375.i = add nuw i32 %storemerge861892.i, 1
  %print_list_keep_going358.i = icmp ult i32 %print_list_next375.i, %list_len352.i
  br i1 %print_list_keep_going358.i, label %print_list_body355.i, label %print_tuple_close377.i, !llvm.loop !4

print_tuple_single_comma376.i:                    ; preds = %print_list_body355.lr.ph.i
  %putchar862.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close377.i

print_tuple_close377.i:                           ; preds = %print_list_body355.i, %print_tuple_single_comma376.i, %print_tuple301.i
  %puts863.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after304.i

for96_yield.i:                                    ; preds = %print_after304.i, %print_after659.i
  %iter_next899901.i = phi double [ %iter_next.i, %print_after659.i ], [ 0.000000e+00, %print_after304.i ]
  %iter_next.i = fadd double %iter_next899901.i, 1.000000e+00
  %list_iter_index.i = fptoui double %iter_next899901.i to i32
  %list_value_base624.i = load ptr, ptr %list_value_base_slot.i, align 8
  %16 = sext i32 %list_iter_index.i to i64
  %list_value_ptr625.i = getelementptr inbounds double, ptr %list_value_base624.i, i64 %16
  %list_tag_base627.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr628.i = getelementptr inbounds i32, ptr %list_tag_base627.i, i64 %16
  %list_value629.i = load double, ptr %list_value_ptr625.i, align 8
  %list_tag630.i = load i32, ptr %list_tag_ptr628.i, align 4
  switch i32 %list_tag630.i, label %print_number658.i [
    i32 1, label %print_bool653.i
    i32 5, label %print_list655.i
    i32 7, label %print_tuple656.i
    i32 6, label %print_dict657.i
    i32 4, label %print_after659.i
  ]

print_bool653.i:                                  ; preds = %for96_yield.i
  %bool_true669.i = fcmp ueq double %list_value629.i, 0.000000e+00
  br i1 %bool_true669.i, label %print_false671.i, label %print_true670.i

print_list655.i:                                  ; preds = %for96_yield.i
  %putchar878.i = tail call i32 @putchar(i32 91)
  %list_len_id677.i = fptoui double %list_value629.i to i32
  %17 = sext i32 %list_len_id677.i to i64
  %list_length_ptr678.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %17
  %list_len679.i = load i32, ptr %list_length_ptr678.i, align 4
  %print_list_keep_going685897.not.i = icmp eq i32 %list_len679.i, 0
  br i1 %print_list_keep_going685897.not.i, label %print_list_after683.i, label %print_list_body682.lr.ph.i

print_list_body682.lr.ph.i:                       ; preds = %print_list655.i
  %list_value_base_slot692.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %17
  %list_value_base693.peel.i = load ptr, ptr %list_value_base_slot692.i, align 8
  %list_value698.peel.i = load double, ptr %list_value_base693.peel.i, align 8
  %print_inline_number_call700.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value698.peel.i)
  %print_list_keep_going685.peel.not.i = icmp eq i32 %list_len679.i, 1
  br i1 %print_list_keep_going685.peel.not.i, label %print_list_after683.i, label %print_list_body682.i

print_tuple656.i:                                 ; preds = %for96_yield.i
  %putchar874.i = tail call i32 @putchar(i32 40)
  %list_len_id705.i = fptoui double %list_value629.i to i32
  %18 = sext i32 %list_len_id705.i to i64
  %list_length_ptr706.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %18
  %list_len707.i = load i32, ptr %list_length_ptr706.i, align 4
  %cond911.i = icmp eq i32 %list_len707.i, 0
  br i1 %cond911.i, label %print_tuple_close732.i, label %print_list_body710.lr.ph.i

print_list_body710.lr.ph.i:                       ; preds = %print_tuple656.i
  %list_value_base_slot720.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %18
  %list_value_base721.peel.i = load ptr, ptr %list_value_base_slot720.i, align 8
  %list_value726.peel.i = load double, ptr %list_value_base721.peel.i, align 8
  %print_inline_number_call728.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value726.peel.i)
  %cond912.i = icmp eq i32 %list_len707.i, 1
  br i1 %cond912.i, label %print_tuple_single_comma731.i, label %print_list_body710.i

print_dict657.i:                                  ; preds = %for96_yield.i
  %putchar871.i = tail call i32 @putchar(i32 123)
  %puts873.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after659.i

print_number658.i:                                ; preds = %for96_yield.i
  %print_number_call774.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value629.i)
  br label %print_after659.i

print_after659.i:                                 ; preds = %print_tuple_close732.i, %print_list_after683.i, %print_false671.i, %print_true670.i, %print_number658.i, %print_dict657.i, %for96_yield.i
  %iter_has_next.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next.i, label %for96_yield.i, label %py_main.exit

print_true670.i:                                  ; preds = %print_bool653.i
  %puts882.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after659.i

print_false671.i:                                 ; preds = %print_bool653.i
  %puts881.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.55)
  br label %print_after659.i

print_list_body682.i:                             ; preds = %print_list_body682.lr.ph.i, %print_list_body682.i
  %storemerge879898.i = phi i32 [ %print_list_next702.i, %print_list_body682.i ], [ 1, %print_list_body682.lr.ph.i ]
  %print_list_comma_call690.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base693.i = load ptr, ptr %list_value_base_slot692.i, align 8
  %19 = sext i32 %storemerge879898.i to i64
  %list_value_ptr694.i = getelementptr inbounds double, ptr %list_value_base693.i, i64 %19
  %list_value698.i = load double, ptr %list_value_ptr694.i, align 8
  %print_inline_number_call700.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value698.i)
  %print_list_next702.i = add nuw i32 %storemerge879898.i, 1
  %print_list_keep_going685.i = icmp ult i32 %print_list_next702.i, %list_len679.i
  br i1 %print_list_keep_going685.i, label %print_list_body682.i, label %print_list_after683.i, !llvm.loop !5

print_list_after683.i:                            ; preds = %print_list_body682.i, %print_list_body682.lr.ph.i, %print_list655.i
  %puts880.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.54)
  br label %print_after659.i

print_list_body710.i:                             ; preds = %print_list_body710.lr.ph.i, %print_list_body710.i
  %storemerge875896.i = phi i32 [ %print_list_next730.i, %print_list_body710.i ], [ 1, %print_list_body710.lr.ph.i ]
  %print_list_comma_call718.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base721.i = load ptr, ptr %list_value_base_slot720.i, align 8
  %20 = sext i32 %storemerge875896.i to i64
  %list_value_ptr722.i = getelementptr inbounds double, ptr %list_value_base721.i, i64 %20
  %list_value726.i = load double, ptr %list_value_ptr722.i, align 8
  %print_inline_number_call728.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value726.i)
  %print_list_next730.i = add nuw i32 %storemerge875896.i, 1
  %print_list_keep_going713.i = icmp ult i32 %print_list_next730.i, %list_len707.i
  br i1 %print_list_keep_going713.i, label %print_list_body710.i, label %print_tuple_close732.i, !llvm.loop !6

print_tuple_single_comma731.i:                    ; preds = %print_list_body710.lr.ph.i
  %putchar876.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close732.i

print_tuple_close732.i:                           ; preds = %print_list_body710.i, %print_tuple_single_comma731.i, %print_tuple656.i
  %puts877.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after659.i

py_main.exit:                                     ; preds = %print_after659.i, %print_after304.i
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
