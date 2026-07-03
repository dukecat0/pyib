; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@list_comma.19 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.20 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.28 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.36 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.37 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.38 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.39 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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

b78.i:                                            ; preds = %print_after611.i, %print_after280.i
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going820.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going820.not.i, label %py_main.exit, label %list_free_body.i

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
  %list_extend_keep_going809.not.i = icmp eq i32 %list_len_inc102.i, 0
  br i1 %list_extend_keep_going809.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after82.i, %list_grow_after131.i
  %storemerge810.i = phi i32 [ %list_extend_next.i, %list_grow_after131.i ], [ 0, %list_grow_after82.i ]
  %list_value_base118.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %6 = sext i32 %storemerge810.i to i64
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
  %list_extend_next.i = add nuw i32 %storemerge810.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len_inc102.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

print_bool.i:                                     ; preds = %list_extend_after.i
  %bool_true.i = fcmp ueq double %list_value189.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_list.i:                                     ; preds = %list_extend_after.i
  %putchar783.i = tail call i32 @putchar(i32 91)
  %list_len_id201.i = fptoui double %list_value189.i to i32
  %8 = sext i32 %list_len_id201.i to i64
  %list_length_ptr202.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %8
  %list_len203.i = load i32, ptr %list_length_ptr202.i, align 4
  %print_list_keep_going811.not.i = icmp eq i32 %list_len203.i, 0
  br i1 %print_list_keep_going811.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot206.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %8
  %list_value_base207.peel.i = load ptr, ptr %list_value_base_slot206.i, align 8
  %list_value212.peel.i = load double, ptr %list_value_base207.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value212.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len203.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_dict.i:                                     ; preds = %list_extend_after.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after.i

print_number.i:                                   ; preds = %list_extend_after.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value189.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %print_dict.i, %list_extend_after.i
  %list_value_base256.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr257.i = getelementptr inbounds nuw i8, ptr %list_value_base256.i, i64 16
  %list_tag_base259.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr260.i = getelementptr inbounds nuw i8, ptr %list_tag_base259.i, i64 8
  %list_value261.i = load double, ptr %list_value_ptr257.i, align 8
  %list_tag262.i = load i32, ptr %list_tag_ptr260.i, align 4
  switch i32 %list_tag262.i, label %print_number279.i [
    i32 1, label %print_bool275.i
    i32 5, label %print_list277.i
    i32 6, label %print_dict278.i
    i32 4, label %print_after280.i
  ]

print_true.i:                                     ; preds = %print_bool.i
  %puts787.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts786.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge784812.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.19)
  %list_value_base207.i = load ptr, ptr %list_value_base_slot206.i, align 8
  %9 = sext i32 %storemerge784812.i to i64
  %list_value_ptr208.i = getelementptr inbounds double, ptr %list_value_base207.i, i64 %9
  %list_value212.i = load double, ptr %list_value_ptr208.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value212.i)
  %print_list_next.i = add nuw i32 %storemerge784812.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len203.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts785.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after.i

print_bool275.i:                                  ; preds = %print_after.i
  %bool_true288.i = fcmp ueq double %list_value261.i, 0.000000e+00
  br i1 %bool_true288.i, label %print_false290.i, label %print_true289.i

print_list277.i:                                  ; preds = %print_after.i
  %putchar791.i = tail call i32 @putchar(i32 91)
  %list_len_id296.i = fptoui double %list_value261.i to i32
  %10 = sext i32 %list_len_id296.i to i64
  %list_length_ptr297.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %10
  %list_len298.i = load i32, ptr %list_length_ptr297.i, align 4
  %print_list_keep_going304813.not.i = icmp eq i32 %list_len298.i, 0
  br i1 %print_list_keep_going304813.not.i, label %print_list_after302.i, label %print_list_body301.lr.ph.i

print_list_body301.lr.ph.i:                       ; preds = %print_list277.i
  %list_value_base_slot311.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %10
  %list_value_base312.peel.i = load ptr, ptr %list_value_base_slot311.i, align 8
  %list_value317.peel.i = load double, ptr %list_value_base312.peel.i, align 8
  %print_inline_number_call319.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value317.peel.i)
  %print_list_keep_going304.peel.not.i = icmp eq i32 %list_len298.i, 1
  br i1 %print_list_keep_going304.peel.not.i, label %print_list_after302.i, label %print_list_body301.i

print_dict278.i:                                  ; preds = %print_after.i
  %putchar788.i = tail call i32 @putchar(i32 123)
  %puts790.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after280.i

print_number279.i:                                ; preds = %print_after.i
  %print_number_call361.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value261.i)
  br label %print_after280.i

print_after280.i:                                 ; preds = %print_list_after302.i, %print_false290.i, %print_true289.i, %print_number279.i, %print_dict278.i, %print_after.i
  %list_value_base406.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr407.i = getelementptr inbounds nuw i8, ptr %list_value_base406.i, i64 8
  %list_tag_base409.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr410.i = getelementptr inbounds nuw i8, ptr %list_tag_base409.i, i64 4
  store double 9.900000e+01, ptr %list_value_ptr407.i, align 8
  store i32 0, ptr %list_tag_ptr410.i, align 4
  %list_value444.i = load double, ptr %list_value_base406.i, align 8
  %list_value485.i = load double, ptr %list_value_ptr407.i, align 8
  %fadd.i = fadd double %list_value444.i, %list_value485.i
  %list_value_ptr542.i = getelementptr inbounds nuw i8, ptr %list_value_base406.i, i64 24
  %list_tag_ptr545.i = getelementptr inbounds nuw i8, ptr %list_tag_base409.i, i64 12
  store double %fadd.i, ptr %list_value_ptr542.i, align 8
  store i32 0, ptr %list_tag_ptr545.i, align 4
  %list_len560.i = load i32, ptr %list_length_ptr.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len560.i to double
  %iter_has_next818.not.i = icmp eq i32 %list_len560.i, 0
  br i1 %iter_has_next818.not.i, label %b78.i, label %for64_yield.i

print_true289.i:                                  ; preds = %print_bool275.i
  %puts795.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after280.i

print_false290.i:                                 ; preds = %print_bool275.i
  %puts794.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after280.i

print_list_body301.i:                             ; preds = %print_list_body301.lr.ph.i, %print_list_body301.i
  %storemerge792814.i = phi i32 [ %print_list_next321.i, %print_list_body301.i ], [ 1, %print_list_body301.lr.ph.i ]
  %print_list_comma_call309.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.19)
  %list_value_base312.i = load ptr, ptr %list_value_base_slot311.i, align 8
  %11 = sext i32 %storemerge792814.i to i64
  %list_value_ptr313.i = getelementptr inbounds double, ptr %list_value_base312.i, i64 %11
  %list_value317.i = load double, ptr %list_value_ptr313.i, align 8
  %print_inline_number_call319.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value317.i)
  %print_list_next321.i = add nuw i32 %storemerge792814.i, 1
  %print_list_keep_going304.i = icmp ult i32 %print_list_next321.i, %list_len298.i
  br i1 %print_list_keep_going304.i, label %print_list_body301.i, label %print_list_after302.i, !llvm.loop !2

print_list_after302.i:                            ; preds = %print_list_body301.i, %print_list_body301.lr.ph.i, %print_list277.i
  %puts793.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after280.i

for64_yield.i:                                    ; preds = %print_after280.i, %print_after611.i
  %iter_next817819.i = phi double [ %iter_next.i, %print_after611.i ], [ 0.000000e+00, %print_after280.i ]
  %iter_next.i = fadd double %iter_next817819.i, 1.000000e+00
  %list_iter_index.i = fptoui double %iter_next817819.i to i32
  %list_value_base577.i = load ptr, ptr %list_value_base_slot.i, align 8
  %12 = sext i32 %list_iter_index.i to i64
  %list_value_ptr578.i = getelementptr inbounds double, ptr %list_value_base577.i, i64 %12
  %list_tag_base580.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr581.i = getelementptr inbounds i32, ptr %list_tag_base580.i, i64 %12
  %list_value582.i = load double, ptr %list_value_ptr578.i, align 8
  %list_tag583.i = load i32, ptr %list_tag_ptr581.i, align 4
  switch i32 %list_tag583.i, label %print_number610.i [
    i32 1, label %print_bool606.i
    i32 5, label %print_list608.i
    i32 6, label %print_dict609.i
    i32 4, label %print_after611.i
  ]

print_bool606.i:                                  ; preds = %for64_yield.i
  %bool_true619.i = fcmp ueq double %list_value582.i, 0.000000e+00
  br i1 %bool_true619.i, label %print_false621.i, label %print_true620.i

print_list608.i:                                  ; preds = %for64_yield.i
  %putchar802.i = tail call i32 @putchar(i32 91)
  %list_len_id627.i = fptoui double %list_value582.i to i32
  %13 = sext i32 %list_len_id627.i to i64
  %list_length_ptr628.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %13
  %list_len629.i = load i32, ptr %list_length_ptr628.i, align 4
  %print_list_keep_going635815.not.i = icmp eq i32 %list_len629.i, 0
  br i1 %print_list_keep_going635815.not.i, label %print_list_after633.i, label %print_list_body632.lr.ph.i

print_list_body632.lr.ph.i:                       ; preds = %print_list608.i
  %list_value_base_slot642.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %13
  %list_value_base643.peel.i = load ptr, ptr %list_value_base_slot642.i, align 8
  %list_value648.peel.i = load double, ptr %list_value_base643.peel.i, align 8
  %print_inline_number_call650.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value648.peel.i)
  %print_list_keep_going635.peel.not.i = icmp eq i32 %list_len629.i, 1
  br i1 %print_list_keep_going635.peel.not.i, label %print_list_after633.i, label %print_list_body632.i

print_dict609.i:                                  ; preds = %for64_yield.i
  %putchar799.i = tail call i32 @putchar(i32 123)
  %puts801.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after611.i

print_number610.i:                                ; preds = %for64_yield.i
  %print_number_call692.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value582.i)
  br label %print_after611.i

print_after611.i:                                 ; preds = %print_list_after633.i, %print_false621.i, %print_true620.i, %print_number610.i, %print_dict609.i, %for64_yield.i
  %iter_has_next.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next.i, label %for64_yield.i, label %b78.i

print_true620.i:                                  ; preds = %print_bool606.i
  %puts806.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after611.i

print_false621.i:                                 ; preds = %print_bool606.i
  %puts805.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after611.i

print_list_body632.i:                             ; preds = %print_list_body632.lr.ph.i, %print_list_body632.i
  %storemerge803816.i = phi i32 [ %print_list_next652.i, %print_list_body632.i ], [ 1, %print_list_body632.lr.ph.i ]
  %print_list_comma_call640.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.19)
  %list_value_base643.i = load ptr, ptr %list_value_base_slot642.i, align 8
  %14 = sext i32 %storemerge803816.i to i64
  %list_value_ptr644.i = getelementptr inbounds double, ptr %list_value_base643.i, i64 %14
  %list_value648.i = load double, ptr %list_value_ptr644.i, align 8
  %print_inline_number_call650.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value648.i)
  %print_list_next652.i = add nuw i32 %storemerge803816.i, 1
  %print_list_keep_going635.i = icmp ult i32 %print_list_next652.i, %list_len629.i
  br i1 %print_list_keep_going635.i, label %print_list_body632.i, label %print_list_after633.i, !llvm.loop !3

print_list_after633.i:                            ; preds = %print_list_body632.i, %print_list_body632.lr.ph.i, %print_list608.i
  %puts804.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after611.i

list_free_body.i:                                 ; preds = %b78.i, %list_free_body.i
  %storemerge796821.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %b78.i ]
  %15 = sext i32 %storemerge796821.i to i64
  %list_value_base_slot714.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %15
  %list_value_base715.i = load ptr, ptr %list_value_base_slot714.i, align 8
  %list_tag_base_slot716.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %15
  %list_tag_base717.i = load ptr, ptr %list_tag_base_slot716.i, align 8
  tail call void @free(ptr %list_value_base715.i)
  tail call void @free(ptr %list_tag_base717.i)
  %list_free_next.i = add nuw i32 %storemerge796821.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %list_free_body.i, %b78.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
