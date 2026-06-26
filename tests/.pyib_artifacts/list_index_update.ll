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
@dict_comma.23 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.25 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.26 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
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

b78.i:                                            ; preds = %print_after868.i, %store_subscr_list.i
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going1101.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going1101.not.i, label %list_free_after.i, label %list_free_body.i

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
  store double 4.000000e+01, ptr %list_value_ptr98.i, align 8
  store i32 0, ptr %list_tag_ptr101.i, align 4
  %list_len_inc102.i = add i32 %list_len.i, 4
  store i32 %list_len_inc102.i, ptr %list_length_ptr4.i, align 4
  %list_extend_keep_going1084.not.i = icmp eq i32 %list_len_inc102.i, 0
  br i1 %list_extend_keep_going1084.not.i, label %subscr_list.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after82.i, %list_grow_after131.i
  %storemerge1085.i = phi i32 [ %list_extend_next.i, %list_grow_after131.i ], [ 0, %list_grow_after82.i ]
  %list_value_base118.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %6 = sext i32 %storemerge1085.i to i64
  %list_value_ptr119.i = getelementptr inbounds double, ptr %list_value_base118.i, i64 %6
  %list_tag_base121.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr122.i = getelementptr inbounds i32, ptr %list_tag_base121.i, i64 %6
  %list_value.i = load double, ptr %list_value_ptr119.i, align 8
  %list_tag.i = load i32, ptr %list_tag_ptr122.i, align 4
  %list_len125.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity128.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth129.not.i = icmp ult i32 %list_len125.i, %list_capacity128.i
  br i1 %list_needs_growth129.not.i, label %list_grow_after131.i, label %list_grow130.i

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
  %list_extend_next.i = add nuw i32 %storemerge1085.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len_inc102.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %subscr_list.i

subscr_list.i:                                    ; preds = %list_grow_after131.i, %list_grow_after82.i
  %list_value_base187.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base190.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %storemerge1048.i = load i32, ptr %list_tag_base190.i, align 4
  %storemerge1049.i = load double, ptr %list_value_base187.i, align 8
  switch i32 %storemerge1048.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 6, label %print_dict.i
    i32 4, label %subscr_list269.i
  ]

print_bool.i:                                     ; preds = %subscr_list.i
  %bool_true.i = fcmp ueq double %storemerge1049.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_list.i:                                     ; preds = %subscr_list.i
  %putchar1051.i = tail call i32 @putchar(i32 91)
  %list_len_id204.i = fptoui double %storemerge1049.i to i32
  %8 = sext i32 %list_len_id204.i to i64
  %list_length_ptr205.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %8
  %list_len206.i = load i32, ptr %list_length_ptr205.i, align 4
  %print_list_keep_going1088.not.i = icmp eq i32 %list_len206.i, 0
  br i1 %print_list_keep_going1088.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot209.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %8
  %list_value_base210.peel.i = load ptr, ptr %list_value_base_slot209.i, align 8
  %list_value215.peel.i = load double, ptr %list_value_base210.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value215.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len206.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_dict.i:                                     ; preds = %subscr_list.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id217.i = fptoui double %storemerge1049.i to i32
  %9 = sext i32 %dict_len_id217.i to i64
  %dict_length_ptr218.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %9
  %dict_len219.i = load i32, ptr %dict_length_ptr218.i, align 4
  %print_dict_keep_going1086.not.i = icmp eq i32 %dict_len219.i, 0
  br i1 %print_dict_keep_going1086.not.i, label %print_dict_after.i, label %print_dict_body.lr.ph.i

print_dict_body.lr.ph.i:                          ; preds = %print_dict.i
  %dict_key_values_slot221.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %9
  %dict_values_slot227.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %9
  %dict_key_values_base222.peel.i = load ptr, ptr %dict_key_values_slot221.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base222.peel.i, align 8
  %dict_values_base228.peel.i = load ptr, ptr %dict_values_slot227.i, align 8
  %print_dict_value230.peel.i = load double, ptr %dict_values_base228.peel.i, align 8
  %print_inline_number_call234.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call235.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value230.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len219.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_number.i:                                   ; preds = %subscr_list.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %storemerge1049.i)
  br label %subscr_list269.i

print_true.i:                                     ; preds = %print_bool.i
  %puts1055.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %subscr_list269.i

print_false.i:                                    ; preds = %print_bool.i
  %puts1054.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %subscr_list269.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge10521089.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %list_value_base210.i = load ptr, ptr %list_value_base_slot209.i, align 8
  %10 = sext i32 %storemerge10521089.i to i64
  %list_value_ptr211.i = getelementptr inbounds double, ptr %list_value_base210.i, i64 %10
  %list_value215.i = load double, ptr %list_value_ptr211.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value215.i)
  %print_list_next.i = add nuw i32 %storemerge10521089.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len206.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts1053.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %subscr_list269.i

print_dict_body.i:                                ; preds = %print_dict_body.lr.ph.i, %print_dict_body.i
  %storemerge10501087.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_body.lr.ph.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %dict_key_values_base222.i = load ptr, ptr %dict_key_values_slot221.i, align 8
  %11 = sext i32 %storemerge10501087.i to i64
  %dict_key_value_ptr223.i = getelementptr inbounds double, ptr %dict_key_values_base222.i, i64 %11
  %print_dict_key.i = load double, ptr %dict_key_value_ptr223.i, align 8
  %dict_values_base228.i = load ptr, ptr %dict_values_slot227.i, align 8
  %dict_value_ptr229.i = getelementptr inbounds double, ptr %dict_values_base228.i, i64 %11
  %print_dict_value230.i = load double, ptr %dict_value_ptr229.i, align 8
  %print_inline_number_call234.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call235.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value230.i)
  %print_dict_next.i = add nuw i32 %storemerge10501087.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len219.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !2

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_body.lr.ph.i, %print_dict.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %subscr_list269.i

subscr_list269.i:                                 ; preds = %print_dict_after.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %subscr_list.i
  %list_value_base315.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr316.i = getelementptr inbounds nuw i8, ptr %list_value_base315.i, i64 16
  %list_tag_base318.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr319.i = getelementptr inbounds nuw i8, ptr %list_tag_base318.i, i64 8
  %storemerge1056.i = load i32, ptr %list_tag_ptr319.i, align 4
  %storemerge1057.i = load double, ptr %list_value_ptr316.i, align 8
  switch i32 %storemerge1056.i, label %print_number338.i [
    i32 1, label %print_bool334.i
    i32 5, label %print_list336.i
    i32 6, label %print_dict337.i
    i32 4, label %store_subscr_list.i
  ]

print_bool334.i:                                  ; preds = %subscr_list269.i
  %bool_true347.i = fcmp ueq double %storemerge1057.i, 0.000000e+00
  br i1 %bool_true347.i, label %print_false349.i, label %print_true348.i

print_list336.i:                                  ; preds = %subscr_list269.i
  %putchar1061.i = tail call i32 @putchar(i32 91)
  %list_len_id355.i = fptoui double %storemerge1057.i to i32
  %12 = sext i32 %list_len_id355.i to i64
  %list_length_ptr356.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %12
  %list_len357.i = load i32, ptr %list_length_ptr356.i, align 4
  %print_list_keep_going3631092.not.i = icmp eq i32 %list_len357.i, 0
  br i1 %print_list_keep_going3631092.not.i, label %print_list_after361.i, label %print_list_body360.lr.ph.i

print_list_body360.lr.ph.i:                       ; preds = %print_list336.i
  %list_value_base_slot370.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %12
  %list_value_base371.peel.i = load ptr, ptr %list_value_base_slot370.i, align 8
  %list_value376.peel.i = load double, ptr %list_value_base371.peel.i, align 8
  %print_inline_number_call378.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value376.peel.i)
  %print_list_keep_going363.peel.not.i = icmp eq i32 %list_len357.i, 1
  br i1 %print_list_keep_going363.peel.not.i, label %print_list_after361.i, label %print_list_body360.i

print_dict337.i:                                  ; preds = %subscr_list269.i
  %putchar1058.i = tail call i32 @putchar(i32 123)
  %dict_len_id383.i = fptoui double %storemerge1057.i to i32
  %13 = sext i32 %dict_len_id383.i to i64
  %dict_length_ptr384.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %13
  %dict_len385.i = load i32, ptr %dict_length_ptr384.i, align 4
  %print_dict_keep_going3921090.not.i = icmp eq i32 %dict_len385.i, 0
  br i1 %print_dict_keep_going3921090.not.i, label %print_dict_after390.i, label %print_dict_body389.lr.ph.i

print_dict_body389.lr.ph.i:                       ; preds = %print_dict337.i
  %dict_key_values_slot398.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %13
  %dict_values_slot406.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %13
  %dict_key_values_base399.peel.i = load ptr, ptr %dict_key_values_slot398.i, align 8
  %print_dict_key401.peel.i = load double, ptr %dict_key_values_base399.peel.i, align 8
  %dict_values_base407.peel.i = load ptr, ptr %dict_values_slot406.i, align 8
  %print_dict_value409.peel.i = load double, ptr %dict_values_base407.peel.i, align 8
  %print_inline_number_call414.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key401.peel.i)
  %print_dict_colon415.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call416.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value409.peel.i)
  %print_dict_keep_going392.peel.not.i = icmp eq i32 %dict_len385.i, 1
  br i1 %print_dict_keep_going392.peel.not.i, label %print_dict_after390.i, label %print_dict_body389.i

print_number338.i:                                ; preds = %subscr_list269.i
  %print_number_call420.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %storemerge1057.i)
  br label %store_subscr_list.i

print_true348.i:                                  ; preds = %print_bool334.i
  %puts1065.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %store_subscr_list.i

print_false349.i:                                 ; preds = %print_bool334.i
  %puts1064.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %store_subscr_list.i

print_list_body360.i:                             ; preds = %print_list_body360.lr.ph.i, %print_list_body360.i
  %storemerge10621093.i = phi i32 [ %print_list_next380.i, %print_list_body360.i ], [ 1, %print_list_body360.lr.ph.i ]
  %print_list_comma_call368.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %list_value_base371.i = load ptr, ptr %list_value_base_slot370.i, align 8
  %14 = sext i32 %storemerge10621093.i to i64
  %list_value_ptr372.i = getelementptr inbounds double, ptr %list_value_base371.i, i64 %14
  %list_value376.i = load double, ptr %list_value_ptr372.i, align 8
  %print_inline_number_call378.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value376.i)
  %print_list_next380.i = add nuw i32 %storemerge10621093.i, 1
  %print_list_keep_going363.i = icmp ult i32 %print_list_next380.i, %list_len357.i
  br i1 %print_list_keep_going363.i, label %print_list_body360.i, label %print_list_after361.i, !llvm.loop !3

print_list_after361.i:                            ; preds = %print_list_body360.i, %print_list_body360.lr.ph.i, %print_list336.i
  %puts1063.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %store_subscr_list.i

print_dict_body389.i:                             ; preds = %print_dict_body389.lr.ph.i, %print_dict_body389.i
  %storemerge10591091.i = phi i32 [ %print_dict_next418.i, %print_dict_body389.i ], [ 1, %print_dict_body389.lr.ph.i ]
  %print_dict_comma_call397.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %dict_key_values_base399.i = load ptr, ptr %dict_key_values_slot398.i, align 8
  %15 = sext i32 %storemerge10591091.i to i64
  %dict_key_value_ptr400.i = getelementptr inbounds double, ptr %dict_key_values_base399.i, i64 %15
  %print_dict_key401.i = load double, ptr %dict_key_value_ptr400.i, align 8
  %dict_values_base407.i = load ptr, ptr %dict_values_slot406.i, align 8
  %dict_value_ptr408.i = getelementptr inbounds double, ptr %dict_values_base407.i, i64 %15
  %print_dict_value409.i = load double, ptr %dict_value_ptr408.i, align 8
  %print_inline_number_call414.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key401.i)
  %print_dict_colon415.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call416.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value409.i)
  %print_dict_next418.i = add nuw i32 %storemerge10591091.i, 1
  %print_dict_keep_going392.i = icmp ult i32 %print_dict_next418.i, %dict_len385.i
  br i1 %print_dict_keep_going392.i, label %print_dict_body389.i, label %print_dict_after390.i, !llvm.loop !4

print_dict_after390.i:                            ; preds = %print_dict_body389.i, %print_dict_body389.lr.ph.i, %print_dict337.i
  %puts1060.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %store_subscr_list.i

store_subscr_list.i:                              ; preds = %print_dict_after390.i, %print_list_after361.i, %print_false349.i, %print_true348.i, %print_number338.i, %subscr_list269.i
  %list_value_base513.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr514.i = getelementptr inbounds nuw i8, ptr %list_value_base513.i, i64 8
  %list_tag_base516.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr517.i = getelementptr inbounds nuw i8, ptr %list_tag_base516.i, i64 4
  store double 9.900000e+01, ptr %list_value_ptr514.i, align 8
  store i32 0, ptr %list_tag_ptr517.i, align 4
  %list_value_base587.i = load ptr, ptr %list_value_base_slot.i, align 8
  %storemerge1067.i = load double, ptr %list_value_base587.i, align 8
  %list_value_ptr670.i = getelementptr inbounds nuw i8, ptr %list_value_base587.i, i64 8
  %storemerge1069.i = load double, ptr %list_value_ptr670.i, align 8
  %fadd.i = fadd double %storemerge1067.i, %storemerge1069.i
  %list_value_ptr799.i = getelementptr inbounds nuw i8, ptr %list_value_base587.i, i64 24
  %list_tag_base801.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr802.i = getelementptr inbounds nuw i8, ptr %list_tag_base801.i, i64 12
  store double %fadd.i, ptr %list_value_ptr799.i, align 8
  store i32 0, ptr %list_tag_ptr802.i, align 4
  %list_len817.i = load i32, ptr %list_length_ptr.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len817.i to double
  %iter_has_next1099.not.i = icmp eq i32 %list_len817.i, 0
  br i1 %iter_has_next1099.not.i, label %b78.i, label %for64_yield.i

for64_yield.i:                                    ; preds = %store_subscr_list.i, %print_after868.i
  %iter_next10981100.i = phi double [ %iter_next.i, %print_after868.i ], [ 0.000000e+00, %store_subscr_list.i ]
  %iter_next.i = fadd double %iter_next10981100.i, 1.000000e+00
  %list_iter_index.i = fptoui double %iter_next10981100.i to i32
  %list_value_base834.i = load ptr, ptr %list_value_base_slot.i, align 8
  %16 = sext i32 %list_iter_index.i to i64
  %list_value_ptr835.i = getelementptr inbounds double, ptr %list_value_base834.i, i64 %16
  %list_tag_base837.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr838.i = getelementptr inbounds i32, ptr %list_tag_base837.i, i64 %16
  %list_value839.i = load double, ptr %list_value_ptr835.i, align 8
  %list_tag840.i = load i32, ptr %list_tag_ptr838.i, align 4
  switch i32 %list_tag840.i, label %print_number867.i [
    i32 1, label %print_bool863.i
    i32 5, label %print_list865.i
    i32 6, label %print_dict866.i
    i32 4, label %print_after868.i
  ]

print_bool863.i:                                  ; preds = %for64_yield.i
  %bool_true876.i = fcmp ueq double %list_value839.i, 0.000000e+00
  br i1 %bool_true876.i, label %print_false878.i, label %print_true877.i

print_list865.i:                                  ; preds = %for64_yield.i
  %putchar1077.i = tail call i32 @putchar(i32 91)
  %list_len_id884.i = fptoui double %list_value839.i to i32
  %17 = sext i32 %list_len_id884.i to i64
  %list_length_ptr885.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %17
  %list_len886.i = load i32, ptr %list_length_ptr885.i, align 4
  %print_list_keep_going8921096.not.i = icmp eq i32 %list_len886.i, 0
  br i1 %print_list_keep_going8921096.not.i, label %print_list_after890.i, label %print_list_body889.lr.ph.i

print_list_body889.lr.ph.i:                       ; preds = %print_list865.i
  %list_value_base_slot899.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %17
  %list_value_base900.peel.i = load ptr, ptr %list_value_base_slot899.i, align 8
  %list_value905.peel.i = load double, ptr %list_value_base900.peel.i, align 8
  %print_inline_number_call907.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value905.peel.i)
  %print_list_keep_going892.peel.not.i = icmp eq i32 %list_len886.i, 1
  br i1 %print_list_keep_going892.peel.not.i, label %print_list_after890.i, label %print_list_body889.i

print_dict866.i:                                  ; preds = %for64_yield.i
  %putchar1074.i = tail call i32 @putchar(i32 123)
  %dict_len_id912.i = fptoui double %list_value839.i to i32
  %18 = sext i32 %dict_len_id912.i to i64
  %dict_length_ptr913.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %18
  %dict_len914.i = load i32, ptr %dict_length_ptr913.i, align 4
  %print_dict_keep_going9211094.not.i = icmp eq i32 %dict_len914.i, 0
  br i1 %print_dict_keep_going9211094.not.i, label %print_dict_after919.i, label %print_dict_body918.lr.ph.i

print_dict_body918.lr.ph.i:                       ; preds = %print_dict866.i
  %dict_key_values_slot927.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %18
  %dict_values_slot935.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %18
  %dict_key_values_base928.peel.i = load ptr, ptr %dict_key_values_slot927.i, align 8
  %print_dict_key930.peel.i = load double, ptr %dict_key_values_base928.peel.i, align 8
  %dict_values_base936.peel.i = load ptr, ptr %dict_values_slot935.i, align 8
  %print_dict_value938.peel.i = load double, ptr %dict_values_base936.peel.i, align 8
  %print_inline_number_call943.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key930.peel.i)
  %print_dict_colon944.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call945.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value938.peel.i)
  %print_dict_keep_going921.peel.not.i = icmp eq i32 %dict_len914.i, 1
  br i1 %print_dict_keep_going921.peel.not.i, label %print_dict_after919.i, label %print_dict_body918.i

print_number867.i:                                ; preds = %for64_yield.i
  %print_number_call949.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value839.i)
  br label %print_after868.i

print_after868.i:                                 ; preds = %print_dict_after919.i, %print_list_after890.i, %print_false878.i, %print_true877.i, %print_number867.i, %for64_yield.i
  %iter_has_next.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next.i, label %for64_yield.i, label %b78.i

print_true877.i:                                  ; preds = %print_bool863.i
  %puts1081.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after868.i

print_false878.i:                                 ; preds = %print_bool863.i
  %puts1080.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after868.i

print_list_body889.i:                             ; preds = %print_list_body889.lr.ph.i, %print_list_body889.i
  %storemerge10781097.i = phi i32 [ %print_list_next909.i, %print_list_body889.i ], [ 1, %print_list_body889.lr.ph.i ]
  %print_list_comma_call897.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %list_value_base900.i = load ptr, ptr %list_value_base_slot899.i, align 8
  %19 = sext i32 %storemerge10781097.i to i64
  %list_value_ptr901.i = getelementptr inbounds double, ptr %list_value_base900.i, i64 %19
  %list_value905.i = load double, ptr %list_value_ptr901.i, align 8
  %print_inline_number_call907.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value905.i)
  %print_list_next909.i = add nuw i32 %storemerge10781097.i, 1
  %print_list_keep_going892.i = icmp ult i32 %print_list_next909.i, %list_len886.i
  br i1 %print_list_keep_going892.i, label %print_list_body889.i, label %print_list_after890.i, !llvm.loop !5

print_list_after890.i:                            ; preds = %print_list_body889.i, %print_list_body889.lr.ph.i, %print_list865.i
  %puts1079.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after868.i

print_dict_body918.i:                             ; preds = %print_dict_body918.lr.ph.i, %print_dict_body918.i
  %storemerge10751095.i = phi i32 [ %print_dict_next947.i, %print_dict_body918.i ], [ 1, %print_dict_body918.lr.ph.i ]
  %print_dict_comma_call926.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %dict_key_values_base928.i = load ptr, ptr %dict_key_values_slot927.i, align 8
  %20 = sext i32 %storemerge10751095.i to i64
  %dict_key_value_ptr929.i = getelementptr inbounds double, ptr %dict_key_values_base928.i, i64 %20
  %print_dict_key930.i = load double, ptr %dict_key_value_ptr929.i, align 8
  %dict_values_base936.i = load ptr, ptr %dict_values_slot935.i, align 8
  %dict_value_ptr937.i = getelementptr inbounds double, ptr %dict_values_base936.i, i64 %20
  %print_dict_value938.i = load double, ptr %dict_value_ptr937.i, align 8
  %print_inline_number_call943.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key930.i)
  %print_dict_colon944.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call945.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value938.i)
  %print_dict_next947.i = add nuw i32 %storemerge10751095.i, 1
  %print_dict_keep_going921.i = icmp ult i32 %print_dict_next947.i, %dict_len914.i
  br i1 %print_dict_keep_going921.i, label %print_dict_body918.i, label %print_dict_after919.i, !llvm.loop !6

print_dict_after919.i:                            ; preds = %print_dict_body918.i, %print_dict_body918.lr.ph.i, %print_dict866.i
  %puts1076.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after868.i

list_free_body.i:                                 ; preds = %b78.i, %list_free_body.i
  %storemerge10701102.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %b78.i ]
  %21 = sext i32 %storemerge10701102.i to i64
  %list_value_base_slot971.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %21
  %list_value_base972.i = load ptr, ptr %list_value_base_slot971.i, align 8
  %list_tag_base_slot973.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %21
  %list_tag_base974.i = load ptr, ptr %list_tag_base_slot973.i, align 8
  tail call void @free(ptr %list_value_base972.i)
  tail call void @free(ptr %list_tag_base974.i)
  %list_free_next.i = add nuw i32 %storemerge10701102.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %b78.i
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going1103.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going1103.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge10711104.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %22 = sext i32 %storemerge10711104.i to i64
  %dict_key_values_slot976.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %22
  %dict_key_values_base977.i = load ptr, ptr %dict_key_values_slot976.i, align 8
  %dict_key_tags_slot978.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %22
  %dict_key_tags_base979.i = load ptr, ptr %dict_key_tags_slot978.i, align 8
  %dict_values_slot980.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %22
  %dict_values_base981.i = load ptr, ptr %dict_values_slot980.i, align 8
  %dict_value_tags_slot982.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %22
  %dict_value_tags_base983.i = load ptr, ptr %dict_value_tags_slot982.i, align 8
  tail call void @free(ptr %dict_key_values_base977.i)
  tail call void @free(ptr %dict_key_tags_base979.i)
  tail call void @free(ptr %dict_values_base981.i)
  tail call void @free(ptr %dict_value_tags_base983.i)
  %dict_free_next.i = add nuw i32 %storemerge10711104.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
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
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
