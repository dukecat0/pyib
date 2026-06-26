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
@dict_colon.12 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print.15 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.32 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.33 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str.42 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.44 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.45 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.47 = private unnamed_addr constant [2 x i8] c"]\00", align 1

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
  %list_capacity86.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth87.not.i = icmp ult i32 %list_len_inc.i, %list_capacity86.i
  br i1 %list_needs_growth87.not.i, label %list_grow_after89.i, label %list_grow88.i

list_grow88.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled90.i = shl i32 %list_capacity86.i, 1
  %list_required_capacity91.i = add i32 %list_len.i, 2
  %list_new_capacity93.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled90.i, i32 %list_required_capacity91.i)
  %list_value_bytes94.i = shl i32 %list_new_capacity93.i, 3
  %list_tag_bytes95.i = shl i32 %list_new_capacity93.i, 2
  %old_list_values98.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags99.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values100.i = tail call ptr @realloc(ptr %old_list_values98.i, i32 %list_value_bytes94.i)
  %new_list_tags101.i = tail call ptr @realloc(ptr %old_list_tags99.i, i32 %list_tag_bytes95.i)
  store ptr %new_list_values100.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags101.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity93.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after89.i

list_grow_after89.i:                              ; preds = %list_grow88.i, %list_grow_after.i
  %list_value_base104.i = load ptr, ptr %list_value_base_slot.i, align 8
  %2 = sext i32 %list_len_inc.i to i64
  %list_value_ptr105.i = getelementptr inbounds double, ptr %list_value_base104.i, i64 %2
  %list_tag_base107.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr108.i = getelementptr inbounds i32, ptr %list_tag_base107.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr105.i, align 8
  store i32 0, ptr %list_tag_ptr108.i, align 4
  %list_len_inc109.i = add i32 %list_len.i, 2
  store i32 %list_len_inc109.i, ptr %list_length_ptr.i, align 4
  %list_capacity157.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth158.not.i = icmp ult i32 %list_len_inc109.i, %list_capacity157.i
  br i1 %list_needs_growth158.not.i, label %list_grow_after160.i, label %list_grow159.i

list_grow159.i:                                   ; preds = %list_grow_after89.i
  %list_capacity_doubled161.i = shl i32 %list_capacity157.i, 1
  %list_required_capacity162.i = add i32 %list_len.i, 3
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

list_grow_after160.i:                             ; preds = %list_grow159.i, %list_grow_after89.i
  %list_value_base175.i = load ptr, ptr %list_value_base_slot.i, align 8
  %3 = sext i32 %list_len_inc109.i to i64
  %list_value_ptr176.i = getelementptr inbounds double, ptr %list_value_base175.i, i64 %3
  %list_tag_base178.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr179.i = getelementptr inbounds i32, ptr %list_tag_base178.i, i64 %3
  store double 3.000000e+00, ptr %list_value_ptr176.i, align 8
  store i32 0, ptr %list_tag_ptr179.i, align 4
  %list_len_inc180.i = add i32 %list_len.i, 3
  store i32 %list_len_inc180.i, ptr %list_length_ptr.i, align 4
  %putchar.i = tail call i32 @putchar(i32 91)
  %list_len204.i = load i32, ptr %list_length_ptr.i, align 4
  %print_list_keep_going851.not.i = icmp eq i32 %list_len204.i, 0
  br i1 %print_list_keep_going851.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %list_grow_after160.i
  %list_value_base207.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value.peel.i = load double, ptr %list_value_base207.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len204.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge852.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base207.i = load ptr, ptr %list_value_base_slot.i, align 8
  %4 = sext i32 %storemerge852.i to i64
  %list_value_ptr208.i = getelementptr inbounds double, ptr %list_value_base207.i, i64 %4
  %list_value.i = load double, ptr %list_value_ptr208.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value.i)
  %print_list_next.i = add nuw i32 %storemerge852.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len204.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %list_grow_after160.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.47)
  %list_len249.i = load i32, ptr %list_length_ptr.i, align 4
  %pop_index.i = add i32 %list_len249.i, -1
  %list_value_base252.i = load ptr, ptr %list_value_base_slot.i, align 8
  %5 = sext i32 %pop_index.i to i64
  %list_value_ptr253.i = getelementptr inbounds double, ptr %list_value_base252.i, i64 %5
  %list_tag_base255.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr256.i = getelementptr inbounds i32, ptr %list_tag_base255.i, i64 %5
  %list_value257.i = load double, ptr %list_value_ptr253.i, align 8
  %list_tag258.i = load i32, ptr %list_tag_ptr256.i, align 4
  store i32 %pop_index.i, ptr %list_length_ptr.i, align 4
  switch i32 %list_tag258.i, label %print_number285.i [
    i32 1, label %print_bool281.i
    i32 5, label %print_list283.i
    i32 6, label %print_dict284.i
    i32 4, label %print_after286.i
  ]

print_bool281.i:                                  ; preds = %print_list_after.i
  %bool_true294.i = fcmp ueq double %list_value257.i, 0.000000e+00
  br i1 %bool_true294.i, label %print_false296.i, label %print_true295.i

print_list283.i:                                  ; preds = %print_list_after.i
  %putchar838.i = tail call i32 @putchar(i32 91)
  %list_len_id302.i = fptoui double %list_value257.i to i32
  %6 = sext i32 %list_len_id302.i to i64
  %list_length_ptr303.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %6
  %list_len304.i = load i32, ptr %list_length_ptr303.i, align 4
  %print_list_keep_going310855.not.i = icmp eq i32 %list_len304.i, 0
  br i1 %print_list_keep_going310855.not.i, label %print_list_after308.i, label %print_list_body307.lr.ph.i

print_list_body307.lr.ph.i:                       ; preds = %print_list283.i
  %list_value_base_slot317.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_value_base318.peel.i = load ptr, ptr %list_value_base_slot317.i, align 8
  %list_value323.peel.i = load double, ptr %list_value_base318.peel.i, align 8
  %print_inline_number_call325.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value323.peel.i)
  %print_list_keep_going310.peel.not.i = icmp eq i32 %list_len304.i, 1
  br i1 %print_list_keep_going310.peel.not.i, label %print_list_after308.i, label %print_list_body307.i

print_dict284.i:                                  ; preds = %print_list_after.i
  %putchar835.i = tail call i32 @putchar(i32 123)
  %dict_len_id330.i = fptoui double %list_value257.i to i32
  %7 = sext i32 %dict_len_id330.i to i64
  %dict_length_ptr331.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %7
  %dict_len332.i = load i32, ptr %dict_length_ptr331.i, align 4
  %print_dict_keep_going339853.not.i = icmp eq i32 %dict_len332.i, 0
  br i1 %print_dict_keep_going339853.not.i, label %print_dict_after337.i, label %print_dict_body336.lr.ph.i

print_dict_body336.lr.ph.i:                       ; preds = %print_dict284.i
  %dict_key_values_slot345.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %7
  %dict_values_slot353.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %7
  %dict_key_values_base346.peel.i = load ptr, ptr %dict_key_values_slot345.i, align 8
  %print_dict_key348.peel.i = load double, ptr %dict_key_values_base346.peel.i, align 8
  %dict_values_base354.peel.i = load ptr, ptr %dict_values_slot353.i, align 8
  %print_dict_value356.peel.i = load double, ptr %dict_values_base354.peel.i, align 8
  %print_inline_number_call361.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %print_dict_key348.peel.i)
  %print_dict_colon362.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.12)
  %print_inline_number_call363.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %print_dict_value356.peel.i)
  %print_dict_keep_going339.peel.not.i = icmp eq i32 %dict_len332.i, 1
  br i1 %print_dict_keep_going339.peel.not.i, label %print_dict_after337.i, label %print_dict_body336.i

print_number285.i:                                ; preds = %print_list_after.i
  %print_number_call367.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.15, double %list_value257.i)
  br label %print_after286.i

print_after286.i:                                 ; preds = %print_dict_after337.i, %print_list_after308.i, %print_false296.i, %print_true295.i, %print_number285.i, %print_list_after.i
  %putchar843.i = tail call i32 @putchar(i32 91)
  %list_len413.i = load i32, ptr %list_length_ptr.i, align 4
  %print_list_keep_going419857.not.i = icmp eq i32 %list_len413.i, 0
  br i1 %print_list_keep_going419857.not.i, label %print_list_after417.i, label %print_list_body416.lr.ph.i

print_list_body416.lr.ph.i:                       ; preds = %print_after286.i
  %list_value_base427.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value432.peel.i = load double, ptr %list_value_base427.peel.i, align 8
  %print_inline_number_call434.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value432.peel.i)
  %print_list_keep_going419.peel.not.i = icmp eq i32 %list_len413.i, 1
  br i1 %print_list_keep_going419.peel.not.i, label %print_list_after417.i, label %print_list_body416.i

print_true295.i:                                  ; preds = %print_bool281.i
  %puts842.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.45)
  br label %print_after286.i

print_false296.i:                                 ; preds = %print_bool281.i
  %puts841.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.44)
  br label %print_after286.i

print_list_body307.i:                             ; preds = %print_list_body307.lr.ph.i, %print_list_body307.i
  %storemerge839856.i = phi i32 [ %print_list_next327.i, %print_list_body307.i ], [ 1, %print_list_body307.lr.ph.i ]
  %print_list_comma_call315.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base318.i = load ptr, ptr %list_value_base_slot317.i, align 8
  %8 = sext i32 %storemerge839856.i to i64
  %list_value_ptr319.i = getelementptr inbounds double, ptr %list_value_base318.i, i64 %8
  %list_value323.i = load double, ptr %list_value_ptr319.i, align 8
  %print_inline_number_call325.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value323.i)
  %print_list_next327.i = add nuw i32 %storemerge839856.i, 1
  %print_list_keep_going310.i = icmp ult i32 %print_list_next327.i, %list_len304.i
  br i1 %print_list_keep_going310.i, label %print_list_body307.i, label %print_list_after308.i, !llvm.loop !2

print_list_after308.i:                            ; preds = %print_list_body307.i, %print_list_body307.lr.ph.i, %print_list283.i
  %puts840.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.47)
  br label %print_after286.i

print_dict_body336.i:                             ; preds = %print_dict_body336.lr.ph.i, %print_dict_body336.i
  %storemerge836854.i = phi i32 [ %print_dict_next365.i, %print_dict_body336.i ], [ 1, %print_dict_body336.lr.ph.i ]
  %print_dict_comma_call344.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %dict_key_values_base346.i = load ptr, ptr %dict_key_values_slot345.i, align 8
  %9 = sext i32 %storemerge836854.i to i64
  %dict_key_value_ptr347.i = getelementptr inbounds double, ptr %dict_key_values_base346.i, i64 %9
  %print_dict_key348.i = load double, ptr %dict_key_value_ptr347.i, align 8
  %dict_values_base354.i = load ptr, ptr %dict_values_slot353.i, align 8
  %dict_value_ptr355.i = getelementptr inbounds double, ptr %dict_values_base354.i, i64 %9
  %print_dict_value356.i = load double, ptr %dict_value_ptr355.i, align 8
  %print_inline_number_call361.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %print_dict_key348.i)
  %print_dict_colon362.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.12)
  %print_inline_number_call363.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %print_dict_value356.i)
  %print_dict_next365.i = add nuw i32 %storemerge836854.i, 1
  %print_dict_keep_going339.i = icmp ult i32 %print_dict_next365.i, %dict_len332.i
  br i1 %print_dict_keep_going339.i, label %print_dict_body336.i, label %print_dict_after337.i, !llvm.loop !3

print_dict_after337.i:                            ; preds = %print_dict_body336.i, %print_dict_body336.lr.ph.i, %print_dict284.i
  %puts837.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.42)
  br label %print_after286.i

print_list_body416.i:                             ; preds = %print_list_body416.lr.ph.i, %print_list_body416.i
  %storemerge844858.i = phi i32 [ %print_list_next436.i, %print_list_body416.i ], [ 1, %print_list_body416.lr.ph.i ]
  %print_list_comma_call424.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base427.i = load ptr, ptr %list_value_base_slot.i, align 8
  %10 = sext i32 %storemerge844858.i to i64
  %list_value_ptr428.i = getelementptr inbounds double, ptr %list_value_base427.i, i64 %10
  %list_value432.i = load double, ptr %list_value_ptr428.i, align 8
  %print_inline_number_call434.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value432.i)
  %print_list_next436.i = add nuw i32 %storemerge844858.i, 1
  %print_list_keep_going419.i = icmp ult i32 %print_list_next436.i, %list_len413.i
  br i1 %print_list_keep_going419.i, label %print_list_body416.i, label %print_list_after417.i, !llvm.loop !4

print_list_after417.i:                            ; preds = %print_list_body416.i, %print_list_body416.lr.ph.i, %print_after286.i
  %puts845.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.47)
  %list_len521.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity524.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth525.not.i = icmp ult i32 %list_len521.i, %list_capacity524.i
  br i1 %list_needs_growth525.not.i, label %list_grow_after527.i, label %list_grow526.i

list_grow526.i:                                   ; preds = %print_list_after417.i
  %list_capacity_doubled528.i = shl i32 %list_capacity524.i, 1
  %list_required_capacity529.i = add i32 %list_len521.i, 1
  %list_new_capacity531.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled528.i, i32 %list_required_capacity529.i)
  %list_value_bytes532.i = shl i32 %list_new_capacity531.i, 3
  %list_tag_bytes533.i = shl i32 %list_new_capacity531.i, 2
  %old_list_values536.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags537.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values538.i = tail call ptr @realloc(ptr %old_list_values536.i, i32 %list_value_bytes532.i)
  %new_list_tags539.i = tail call ptr @realloc(ptr %old_list_tags537.i, i32 %list_tag_bytes533.i)
  store ptr %new_list_values538.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags539.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity531.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after527.i

list_grow_after527.i:                             ; preds = %list_grow526.i, %print_list_after417.i
  %list_value_base542.i = load ptr, ptr %list_value_base_slot.i, align 8
  %11 = sext i32 %list_len521.i to i64
  %list_value_ptr543.i = getelementptr inbounds double, ptr %list_value_base542.i, i64 %11
  %list_tag_base545.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr546.i = getelementptr inbounds i32, ptr %list_tag_base545.i, i64 %11
  store double 7.000000e+00, ptr %list_value_ptr543.i, align 8
  store i32 0, ptr %list_tag_ptr546.i, align 4
  %list_len_inc547.i = add i32 %list_len521.i, 1
  store i32 %list_len_inc547.i, ptr %list_length_ptr.i, align 4
  %list_capacity595.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth596.not.i = icmp ult i32 %list_len_inc547.i, %list_capacity595.i
  br i1 %list_needs_growth596.not.i, label %list_grow_after598.i, label %list_grow597.i

list_grow597.i:                                   ; preds = %list_grow_after527.i
  %list_capacity_doubled599.i = shl i32 %list_capacity595.i, 1
  %list_required_capacity600.i = add i32 %list_len521.i, 2
  %list_new_capacity602.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled599.i, i32 %list_required_capacity600.i)
  %list_value_bytes603.i = shl i32 %list_new_capacity602.i, 3
  %list_tag_bytes604.i = shl i32 %list_new_capacity602.i, 2
  %old_list_values607.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags608.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values609.i = tail call ptr @realloc(ptr %old_list_values607.i, i32 %list_value_bytes603.i)
  %new_list_tags610.i = tail call ptr @realloc(ptr %old_list_tags608.i, i32 %list_tag_bytes604.i)
  store ptr %new_list_values609.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags610.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity602.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after598.i

list_grow_after598.i:                             ; preds = %list_grow597.i, %list_grow_after527.i
  %list_value_base613.i = load ptr, ptr %list_value_base_slot.i, align 8
  %12 = sext i32 %list_len_inc547.i to i64
  %list_value_ptr614.i = getelementptr inbounds double, ptr %list_value_base613.i, i64 %12
  %list_tag_base616.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr617.i = getelementptr inbounds i32, ptr %list_tag_base616.i, i64 %12
  store double 8.000000e+00, ptr %list_value_ptr614.i, align 8
  store i32 0, ptr %list_tag_ptr617.i, align 4
  %list_len_inc618.i = add i32 %list_len521.i, 2
  store i32 %list_len_inc618.i, ptr %list_length_ptr.i, align 4
  %putchar846.i = tail call i32 @putchar(i32 91)
  %list_len664.i = load i32, ptr %list_length_ptr.i, align 4
  %print_list_keep_going670859.not.i = icmp eq i32 %list_len664.i, 0
  br i1 %print_list_keep_going670859.not.i, label %print_list_after668.i, label %print_list_body667.lr.ph.i

print_list_body667.lr.ph.i:                       ; preds = %list_grow_after598.i
  %list_value_base678.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value683.peel.i = load double, ptr %list_value_base678.peel.i, align 8
  %print_inline_number_call685.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value683.peel.i)
  %print_list_keep_going670.peel.not.i = icmp eq i32 %list_len664.i, 1
  br i1 %print_list_keep_going670.peel.not.i, label %print_list_after668.i, label %print_list_body667.i

print_list_body667.i:                             ; preds = %print_list_body667.lr.ph.i, %print_list_body667.i
  %storemerge847860.i = phi i32 [ %print_list_next687.i, %print_list_body667.i ], [ 1, %print_list_body667.lr.ph.i ]
  %print_list_comma_call675.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base678.i = load ptr, ptr %list_value_base_slot.i, align 8
  %13 = sext i32 %storemerge847860.i to i64
  %list_value_ptr679.i = getelementptr inbounds double, ptr %list_value_base678.i, i64 %13
  %list_value683.i = load double, ptr %list_value_ptr679.i, align 8
  %print_inline_number_call685.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value683.i)
  %print_list_next687.i = add nuw i32 %storemerge847860.i, 1
  %print_list_keep_going670.i = icmp ult i32 %print_list_next687.i, %list_len664.i
  br i1 %print_list_keep_going670.i, label %print_list_body667.i, label %print_list_after668.i, !llvm.loop !5

print_list_after668.i:                            ; preds = %print_list_body667.i, %print_list_body667.lr.ph.i, %list_grow_after598.i
  %puts848.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.47)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going861.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going861.not.i, label %list_free_after.i, label %list_free_body.i

list_free_body.i:                                 ; preds = %print_list_after668.i, %list_free_body.i
  %storemerge849862.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %print_list_after668.i ]
  %14 = sext i32 %storemerge849862.i to i64
  %list_value_base_slot749.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %14
  %list_value_base750.i = load ptr, ptr %list_value_base_slot749.i, align 8
  %list_tag_base_slot751.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %14
  %list_tag_base752.i = load ptr, ptr %list_tag_base_slot751.i, align 8
  tail call void @free(ptr %list_value_base750.i)
  tail call void @free(ptr %list_tag_base752.i)
  %list_free_next.i = add nuw i32 %storemerge849862.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %print_list_after668.i
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going863.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going863.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge850864.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %15 = sext i32 %storemerge850864.i to i64
  %dict_key_values_slot754.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %15
  %dict_key_values_base755.i = load ptr, ptr %dict_key_values_slot754.i, align 8
  %dict_key_tags_slot756.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %15
  %dict_key_tags_base757.i = load ptr, ptr %dict_key_tags_slot756.i, align 8
  %dict_values_slot758.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %15
  %dict_values_base759.i = load ptr, ptr %dict_values_slot758.i, align 8
  %dict_value_tags_slot760.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %15
  %dict_value_tags_base761.i = load ptr, ptr %dict_value_tags_slot760.i, align 8
  tail call void @free(ptr %dict_key_values_base755.i)
  tail call void @free(ptr %dict_key_tags_base757.i)
  tail call void @free(ptr %dict_values_base759.i)
  tail call void @free(ptr %dict_value_tags_base761.i)
  %dict_free_next.i = add nuw i32 %storemerge850864.i, 1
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
