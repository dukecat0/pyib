; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@list_comma.266 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.267 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.294 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.321 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.324 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.325 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.328 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.330 = private unnamed_addr constant [2 x i8] c")\00", align 1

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
  %list_len.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

b320.i:                                           ; preds = %for302_yield.i, %list_grow_after2244.i
  %total_ptr.0.lcssa.i = phi double [ 0.000000e+00, %list_grow_after2244.i ], [ %fadd2335.i, %for302_yield.i ]
  %print_number_call2479.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %total_ptr.0.lcssa.i)
  %list_id2502.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2503.i = add i32 %list_id2502.i, 1
  store i32 %next_list_id2503.i, ptr @pyib_next_list_id, align 4
  %1 = sext i32 %list_id2502.i to i64
  %list_length_ptr2504.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %1
  store i32 0, ptr %list_length_ptr2504.i, align 4
  %list_capacity_ptr2505.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %1
  store i32 8, ptr %list_capacity_ptr2505.i, align 4
  %list_values_alloc2506.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2507.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot2508.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %1
  %list_tag_base_slot2509.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %1
  store ptr %list_values_alloc2506.i, ptr %list_value_base_slot2508.i, align 8
  store ptr %list_tags_alloc2507.i, ptr %list_tag_base_slot2509.i, align 8
  %list_len2512.i = load i32, ptr %list_length_ptr.i, align 4
  %list_copy_keep_going3832.not.i = icmp eq i32 %list_len2512.i, 0
  br i1 %list_copy_keep_going3832.not.i, label %list_copy_after.i, label %list_copy_body.i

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
  %2 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %2
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %2
  store double 1.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr.i, align 4
  %list_capacity12.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth13.not.i = icmp ult i32 %list_len_inc.i, %list_capacity12.i
  br i1 %list_needs_growth13.not.i, label %list_grow_after15.i, label %list_grow14.i

list_grow14.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled16.i = shl i32 %list_capacity12.i, 1
  %list_required_capacity17.i = add i32 %list_len.i, 2
  %list_new_capacity19.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled16.i, i32 %list_required_capacity17.i)
  %list_value_bytes20.i = shl i32 %list_new_capacity19.i, 3
  %list_tag_bytes21.i = shl i32 %list_new_capacity19.i, 2
  %new_list_values26.i = tail call ptr @realloc(ptr %list_value_base.i, i32 %list_value_bytes20.i)
  %new_list_tags27.i = tail call ptr @realloc(ptr %list_tag_base.i, i32 %list_tag_bytes21.i)
  store ptr %new_list_values26.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags27.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity19.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after15.i

list_grow_after15.i:                              ; preds = %list_grow14.i, %list_grow_after.i
  %list_value_base30.i = load ptr, ptr %list_value_base_slot.i, align 8
  %3 = sext i32 %list_len_inc.i to i64
  %list_value_ptr31.i = getelementptr inbounds double, ptr %list_value_base30.i, i64 %3
  %list_tag_base33.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr34.i = getelementptr inbounds i32, ptr %list_tag_base33.i, i64 %3
  store double 2.000000e+00, ptr %list_value_ptr31.i, align 8
  store i32 0, ptr %list_tag_ptr34.i, align 4
  %list_len_inc35.i = add i32 %list_len.i, 2
  store i32 %list_len_inc35.i, ptr %list_length_ptr.i, align 4
  %list_capacity41.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth42.not.i = icmp ult i32 %list_len_inc35.i, %list_capacity41.i
  br i1 %list_needs_growth42.not.i, label %list_grow_after44.i, label %list_grow43.i

list_grow43.i:                                    ; preds = %list_grow_after15.i
  %list_capacity_doubled45.i = shl i32 %list_capacity41.i, 1
  %list_required_capacity46.i = add i32 %list_len.i, 3
  %list_new_capacity48.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled45.i, i32 %list_required_capacity46.i)
  %list_value_bytes49.i = shl i32 %list_new_capacity48.i, 3
  %list_tag_bytes50.i = shl i32 %list_new_capacity48.i, 2
  %new_list_values55.i = tail call ptr @realloc(ptr %list_value_base30.i, i32 %list_value_bytes49.i)
  %new_list_tags56.i = tail call ptr @realloc(ptr %list_tag_base33.i, i32 %list_tag_bytes50.i)
  store ptr %new_list_values55.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags56.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity48.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after44.i

list_grow_after44.i:                              ; preds = %list_grow43.i, %list_grow_after15.i
  %list_value_base59.i = load ptr, ptr %list_value_base_slot.i, align 8
  %4 = sext i32 %list_len_inc35.i to i64
  %list_value_ptr60.i = getelementptr inbounds double, ptr %list_value_base59.i, i64 %4
  %list_tag_base62.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr63.i = getelementptr inbounds i32, ptr %list_tag_base62.i, i64 %4
  store double 3.000000e+00, ptr %list_value_ptr60.i, align 8
  store i32 0, ptr %list_tag_ptr63.i, align 4
  %list_len_inc64.i = add i32 %list_len.i, 3
  store i32 %list_len_inc64.i, ptr %list_length_ptr.i, align 4
  %putchar.i = tail call i32 @putchar(i32 40)
  %list_len89.i = load i32, ptr %list_length_ptr.i, align 4
  %cond.i = icmp eq i32 %list_len89.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_body92.lr.ph.i

print_list_body92.lr.ph.i:                        ; preds = %list_grow_after44.i
  %list_value_base103.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value108.peel.i = load double, ptr %list_value_base103.peel.i, align 8
  %print_inline_number_call110.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value108.peel.i)
  %cond3863.i = icmp eq i32 %list_len89.i, 1
  br i1 %cond3863.i, label %print_tuple_single_comma.i, label %print_list_body92.i

print_list_body92.i:                              ; preds = %print_list_body92.lr.ph.i, %print_list_body92.i
  %storemerge3796.i = phi i32 [ %print_list_next112.i, %print_list_body92.i ], [ 1, %print_list_body92.lr.ph.i ]
  %print_list_comma_call100.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base103.i = load ptr, ptr %list_value_base_slot.i, align 8
  %5 = sext i32 %storemerge3796.i to i64
  %list_value_ptr104.i = getelementptr inbounds double, ptr %list_value_base103.i, i64 %5
  %list_value108.i = load double, ptr %list_value_ptr104.i, align 8
  %print_inline_number_call110.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value108.i)
  %print_list_next112.i = add nuw i32 %storemerge3796.i, 1
  %print_list_keep_going95.i = icmp ult i32 %print_list_next112.i, %list_len89.i
  br i1 %print_list_keep_going95.i, label %print_list_body92.i, label %print_tuple_close.i, !llvm.loop !0

print_tuple_single_comma.i:                       ; preds = %print_list_body92.lr.ph.i
  %putchar3690.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body92.i, %print_tuple_single_comma.i, %list_grow_after44.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  %list_value_base152.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base155.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_value157.i = load double, ptr %list_value_base152.i, align 8
  %list_tag158.i = load i32, ptr %list_tag_base155.i, align 4
  switch i32 %list_tag158.i, label %print_number174.i [
    i32 1, label %print_bool169.i
    i32 5, label %print_list171.i
    i32 7, label %print_tuple172.i
    i32 6, label %print_dict173.i
    i32 4, label %print_after175.i
  ]

print_bool169.i:                                  ; preds = %print_tuple_close.i
  %bool_true185.i = fcmp ueq double %list_value157.i, 0.000000e+00
  br i1 %bool_true185.i, label %print_false187.i, label %print_true186.i

print_list171.i:                                  ; preds = %print_tuple_close.i
  %putchar3698.i = tail call i32 @putchar(i32 91)
  %list_len_id193.i = fptoui double %list_value157.i to i32
  %6 = sext i32 %list_len_id193.i to i64
  %list_length_ptr194.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %6
  %list_len195.i = load i32, ptr %list_length_ptr194.i, align 4
  %print_list_keep_going2013799.not.i = icmp eq i32 %list_len195.i, 0
  br i1 %print_list_keep_going2013799.not.i, label %print_list_after199.i, label %print_list_body198.lr.ph.i

print_list_body198.lr.ph.i:                       ; preds = %print_list171.i
  %list_value_base_slot208.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_value_base209.peel.i = load ptr, ptr %list_value_base_slot208.i, align 8
  %list_value214.peel.i = load double, ptr %list_value_base209.peel.i, align 8
  %print_inline_number_call216.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value214.peel.i)
  %print_list_keep_going201.peel.not.i = icmp eq i32 %list_len195.i, 1
  br i1 %print_list_keep_going201.peel.not.i, label %print_list_after199.i, label %print_list_body198.i

print_tuple172.i:                                 ; preds = %print_tuple_close.i
  %putchar3694.i = tail call i32 @putchar(i32 40)
  %list_len_id221.i = fptoui double %list_value157.i to i32
  %7 = sext i32 %list_len_id221.i to i64
  %list_length_ptr222.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %7
  %list_len223.i = load i32, ptr %list_length_ptr222.i, align 4
  %cond3864.i = icmp eq i32 %list_len223.i, 0
  br i1 %cond3864.i, label %print_tuple_close248.i, label %print_list_body226.lr.ph.i

print_list_body226.lr.ph.i:                       ; preds = %print_tuple172.i
  %list_value_base_slot236.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %7
  %list_value_base237.peel.i = load ptr, ptr %list_value_base_slot236.i, align 8
  %list_value242.peel.i = load double, ptr %list_value_base237.peel.i, align 8
  %print_inline_number_call244.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value242.peel.i)
  %cond3865.i = icmp eq i32 %list_len223.i, 1
  br i1 %cond3865.i, label %print_tuple_single_comma247.i, label %print_list_body226.i

print_dict173.i:                                  ; preds = %print_tuple_close.i
  %putchar3691.i = tail call i32 @putchar(i32 123)
  %puts3693.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.321)
  br label %print_after175.i

print_number174.i:                                ; preds = %print_tuple_close.i
  %print_number_call290.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value157.i)
  br label %print_after175.i

print_after175.i:                                 ; preds = %print_tuple_close248.i, %print_list_after199.i, %print_false187.i, %print_true186.i, %print_number174.i, %print_dict173.i, %print_tuple_close.i
  %list_value_base326.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr327.i = getelementptr inbounds double, ptr %list_value_base326.i, i64 2
  %list_tag_base329.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr330.i = getelementptr inbounds i32, ptr %list_tag_base329.i, i64 2
  %list_value331.i = load double, ptr %list_value_ptr327.i, align 8
  %list_tag332.i = load i32, ptr %list_tag_ptr330.i, align 4
  switch i32 %list_tag332.i, label %print_number348.i [
    i32 1, label %print_bool343.i
    i32 5, label %print_list345.i
    i32 7, label %print_tuple346.i
    i32 6, label %print_dict347.i
    i32 4, label %print_after349.i
  ]

print_true186.i:                                  ; preds = %print_bool169.i
  %puts3702.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.325)
  br label %print_after175.i

print_false187.i:                                 ; preds = %print_bool169.i
  %puts3701.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after175.i

print_list_body198.i:                             ; preds = %print_list_body198.lr.ph.i, %print_list_body198.i
  %storemerge36993800.i = phi i32 [ %print_list_next218.i, %print_list_body198.i ], [ 1, %print_list_body198.lr.ph.i ]
  %print_list_comma_call206.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base209.i = load ptr, ptr %list_value_base_slot208.i, align 8
  %8 = sext i32 %storemerge36993800.i to i64
  %list_value_ptr210.i = getelementptr inbounds double, ptr %list_value_base209.i, i64 %8
  %list_value214.i = load double, ptr %list_value_ptr210.i, align 8
  %print_inline_number_call216.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value214.i)
  %print_list_next218.i = add nuw i32 %storemerge36993800.i, 1
  %print_list_keep_going201.i = icmp ult i32 %print_list_next218.i, %list_len195.i
  br i1 %print_list_keep_going201.i, label %print_list_body198.i, label %print_list_after199.i, !llvm.loop !2

print_list_after199.i:                            ; preds = %print_list_body198.i, %print_list_body198.lr.ph.i, %print_list171.i
  %puts3700.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.328)
  br label %print_after175.i

print_list_body226.i:                             ; preds = %print_list_body226.lr.ph.i, %print_list_body226.i
  %storemerge36953798.i = phi i32 [ %print_list_next246.i, %print_list_body226.i ], [ 1, %print_list_body226.lr.ph.i ]
  %print_list_comma_call234.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base237.i = load ptr, ptr %list_value_base_slot236.i, align 8
  %9 = sext i32 %storemerge36953798.i to i64
  %list_value_ptr238.i = getelementptr inbounds double, ptr %list_value_base237.i, i64 %9
  %list_value242.i = load double, ptr %list_value_ptr238.i, align 8
  %print_inline_number_call244.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value242.i)
  %print_list_next246.i = add nuw i32 %storemerge36953798.i, 1
  %print_list_keep_going229.i = icmp ult i32 %print_list_next246.i, %list_len223.i
  br i1 %print_list_keep_going229.i, label %print_list_body226.i, label %print_tuple_close248.i, !llvm.loop !3

print_tuple_single_comma247.i:                    ; preds = %print_list_body226.lr.ph.i
  %putchar3696.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close248.i

print_tuple_close248.i:                           ; preds = %print_list_body226.i, %print_tuple_single_comma247.i, %print_tuple172.i
  %puts3697.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  br label %print_after175.i

print_bool343.i:                                  ; preds = %print_after175.i
  %bool_true359.i = fcmp ueq double %list_value331.i, 0.000000e+00
  br i1 %bool_true359.i, label %print_false361.i, label %print_true360.i

print_list345.i:                                  ; preds = %print_after175.i
  %putchar3710.i = tail call i32 @putchar(i32 91)
  %list_len_id367.i = fptoui double %list_value331.i to i32
  %10 = sext i32 %list_len_id367.i to i64
  %list_length_ptr368.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %10
  %list_len369.i = load i32, ptr %list_length_ptr368.i, align 4
  %print_list_keep_going3753803.not.i = icmp eq i32 %list_len369.i, 0
  br i1 %print_list_keep_going3753803.not.i, label %print_list_after373.i, label %print_list_body372.lr.ph.i

print_list_body372.lr.ph.i:                       ; preds = %print_list345.i
  %list_value_base_slot382.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %10
  %list_value_base383.peel.i = load ptr, ptr %list_value_base_slot382.i, align 8
  %list_value388.peel.i = load double, ptr %list_value_base383.peel.i, align 8
  %print_inline_number_call390.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value388.peel.i)
  %print_list_keep_going375.peel.not.i = icmp eq i32 %list_len369.i, 1
  br i1 %print_list_keep_going375.peel.not.i, label %print_list_after373.i, label %print_list_body372.i

print_tuple346.i:                                 ; preds = %print_after175.i
  %putchar3706.i = tail call i32 @putchar(i32 40)
  %list_len_id395.i = fptoui double %list_value331.i to i32
  %11 = sext i32 %list_len_id395.i to i64
  %list_length_ptr396.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %11
  %list_len397.i = load i32, ptr %list_length_ptr396.i, align 4
  %cond3866.i = icmp eq i32 %list_len397.i, 0
  br i1 %cond3866.i, label %print_tuple_close422.i, label %print_list_body400.lr.ph.i

print_list_body400.lr.ph.i:                       ; preds = %print_tuple346.i
  %list_value_base_slot410.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %11
  %list_value_base411.peel.i = load ptr, ptr %list_value_base_slot410.i, align 8
  %list_value416.peel.i = load double, ptr %list_value_base411.peel.i, align 8
  %print_inline_number_call418.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value416.peel.i)
  %cond3867.i = icmp eq i32 %list_len397.i, 1
  br i1 %cond3867.i, label %print_tuple_single_comma421.i, label %print_list_body400.i

print_dict347.i:                                  ; preds = %print_after175.i
  %putchar3703.i = tail call i32 @putchar(i32 123)
  %puts3705.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.321)
  br label %print_after349.i

print_number348.i:                                ; preds = %print_after175.i
  %print_number_call464.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value331.i)
  br label %print_after349.i

print_after349.i:                                 ; preds = %print_tuple_close422.i, %print_list_after373.i, %print_false361.i, %print_true360.i, %print_number348.i, %print_dict347.i, %print_after175.i
  %list_len489.i = load i32, ptr %list_length_ptr.i, align 4
  %len_f64.i = uitofp i32 %list_len489.i to double
  %print_number_call621.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %len_f64.i)
  %list_value_base657.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value662.i = load double, ptr %list_value_base657.i, align 8
  %fadd.i = fadd double %list_value662.i, 1.000000e+01
  %list_value_ptr714.i = getelementptr inbounds double, ptr %list_value_base657.i, i64 1
  %list_value718.i = load double, ptr %list_value_ptr714.i, align 8
  %fmul.i = fmul double %list_value718.i, 2.000000e+00
  %list_id756.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id757.i = add i32 %list_id756.i, 1
  store i32 %next_list_id757.i, ptr @pyib_next_list_id, align 4
  %12 = sext i32 %list_id756.i to i64
  %list_length_ptr758.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %12
  store i32 0, ptr %list_length_ptr758.i, align 4
  %list_capacity_ptr759.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %12
  store i32 8, ptr %list_capacity_ptr759.i, align 4
  %list_values_alloc760.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc761.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot762.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %12
  %list_tag_base_slot763.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %12
  store ptr %list_values_alloc760.i, ptr %list_value_base_slot762.i, align 8
  store ptr %list_tags_alloc761.i, ptr %list_tag_base_slot763.i, align 8
  %list_len766.i = load i32, ptr %list_length_ptr758.i, align 4
  %list_capacity769.i = load i32, ptr %list_capacity_ptr759.i, align 4
  %list_needs_growth770.not.i = icmp ult i32 %list_len766.i, %list_capacity769.i
  br i1 %list_needs_growth770.not.i, label %list_grow_after772.i, label %list_grow771.i

print_true360.i:                                  ; preds = %print_bool343.i
  %puts3714.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.325)
  br label %print_after349.i

print_false361.i:                                 ; preds = %print_bool343.i
  %puts3713.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after349.i

print_list_body372.i:                             ; preds = %print_list_body372.lr.ph.i, %print_list_body372.i
  %storemerge37113804.i = phi i32 [ %print_list_next392.i, %print_list_body372.i ], [ 1, %print_list_body372.lr.ph.i ]
  %print_list_comma_call380.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base383.i = load ptr, ptr %list_value_base_slot382.i, align 8
  %13 = sext i32 %storemerge37113804.i to i64
  %list_value_ptr384.i = getelementptr inbounds double, ptr %list_value_base383.i, i64 %13
  %list_value388.i = load double, ptr %list_value_ptr384.i, align 8
  %print_inline_number_call390.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value388.i)
  %print_list_next392.i = add nuw i32 %storemerge37113804.i, 1
  %print_list_keep_going375.i = icmp ult i32 %print_list_next392.i, %list_len369.i
  br i1 %print_list_keep_going375.i, label %print_list_body372.i, label %print_list_after373.i, !llvm.loop !4

print_list_after373.i:                            ; preds = %print_list_body372.i, %print_list_body372.lr.ph.i, %print_list345.i
  %puts3712.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.328)
  br label %print_after349.i

print_list_body400.i:                             ; preds = %print_list_body400.lr.ph.i, %print_list_body400.i
  %storemerge37073802.i = phi i32 [ %print_list_next420.i, %print_list_body400.i ], [ 1, %print_list_body400.lr.ph.i ]
  %print_list_comma_call408.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base411.i = load ptr, ptr %list_value_base_slot410.i, align 8
  %14 = sext i32 %storemerge37073802.i to i64
  %list_value_ptr412.i = getelementptr inbounds double, ptr %list_value_base411.i, i64 %14
  %list_value416.i = load double, ptr %list_value_ptr412.i, align 8
  %print_inline_number_call418.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value416.i)
  %print_list_next420.i = add nuw i32 %storemerge37073802.i, 1
  %print_list_keep_going403.i = icmp ult i32 %print_list_next420.i, %list_len397.i
  br i1 %print_list_keep_going403.i, label %print_list_body400.i, label %print_tuple_close422.i, !llvm.loop !5

print_tuple_single_comma421.i:                    ; preds = %print_list_body400.lr.ph.i
  %putchar3708.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close422.i

print_tuple_close422.i:                           ; preds = %print_list_body400.i, %print_tuple_single_comma421.i, %print_tuple346.i
  %puts3709.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  br label %print_after349.i

list_grow771.i:                                   ; preds = %print_after349.i
  %list_capacity_doubled773.i = shl i32 %list_capacity769.i, 1
  %list_required_capacity774.i = add i32 %list_len766.i, 1
  %list_new_capacity776.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled773.i, i32 %list_required_capacity774.i)
  %list_value_bytes777.i = shl i32 %list_new_capacity776.i, 3
  %list_tag_bytes778.i = shl i32 %list_new_capacity776.i, 2
  %new_list_values783.i = tail call ptr @realloc(ptr %list_values_alloc760.i, i32 %list_value_bytes777.i)
  %new_list_tags784.i = tail call ptr @realloc(ptr %list_tags_alloc761.i, i32 %list_tag_bytes778.i)
  store ptr %new_list_values783.i, ptr %list_value_base_slot762.i, align 8
  store ptr %new_list_tags784.i, ptr %list_tag_base_slot763.i, align 8
  store i32 %list_new_capacity776.i, ptr %list_capacity_ptr759.i, align 4
  br label %list_grow_after772.i

list_grow_after772.i:                             ; preds = %list_grow771.i, %print_after349.i
  %list_value_base787.i = load ptr, ptr %list_value_base_slot762.i, align 8
  %15 = sext i32 %list_len766.i to i64
  %list_value_ptr788.i = getelementptr inbounds double, ptr %list_value_base787.i, i64 %15
  %list_tag_base790.i = load ptr, ptr %list_tag_base_slot763.i, align 8
  %list_tag_ptr791.i = getelementptr inbounds i32, ptr %list_tag_base790.i, i64 %15
  store double %fadd.i, ptr %list_value_ptr788.i, align 8
  store i32 0, ptr %list_tag_ptr791.i, align 4
  %list_len_inc792.i = add i32 %list_len766.i, 1
  store i32 %list_len_inc792.i, ptr %list_length_ptr758.i, align 4
  %list_capacity798.i = load i32, ptr %list_capacity_ptr759.i, align 4
  %list_needs_growth799.not.i = icmp ult i32 %list_len_inc792.i, %list_capacity798.i
  br i1 %list_needs_growth799.not.i, label %list_grow_after801.i, label %list_grow800.i

list_grow800.i:                                   ; preds = %list_grow_after772.i
  %list_capacity_doubled802.i = shl i32 %list_capacity798.i, 1
  %list_required_capacity803.i = add i32 %list_len766.i, 2
  %list_new_capacity805.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled802.i, i32 %list_required_capacity803.i)
  %list_value_bytes806.i = shl i32 %list_new_capacity805.i, 3
  %list_tag_bytes807.i = shl i32 %list_new_capacity805.i, 2
  %new_list_values812.i = tail call ptr @realloc(ptr %list_value_base787.i, i32 %list_value_bytes806.i)
  %new_list_tags813.i = tail call ptr @realloc(ptr %list_tag_base790.i, i32 %list_tag_bytes807.i)
  store ptr %new_list_values812.i, ptr %list_value_base_slot762.i, align 8
  store ptr %new_list_tags813.i, ptr %list_tag_base_slot763.i, align 8
  store i32 %list_new_capacity805.i, ptr %list_capacity_ptr759.i, align 4
  br label %list_grow_after801.i

list_grow_after801.i:                             ; preds = %list_grow800.i, %list_grow_after772.i
  %list_value_base816.i = load ptr, ptr %list_value_base_slot762.i, align 8
  %16 = sext i32 %list_len_inc792.i to i64
  %list_value_ptr817.i = getelementptr inbounds double, ptr %list_value_base816.i, i64 %16
  %list_tag_base819.i = load ptr, ptr %list_tag_base_slot763.i, align 8
  %list_tag_ptr820.i = getelementptr inbounds i32, ptr %list_tag_base819.i, i64 %16
  store double %fmul.i, ptr %list_value_ptr817.i, align 8
  store i32 0, ptr %list_tag_ptr820.i, align 4
  %list_len_inc821.i = add i32 %list_len766.i, 2
  store i32 %list_len_inc821.i, ptr %list_length_ptr758.i, align 4
  %putchar3715.i = tail call i32 @putchar(i32 40)
  %list_len898.i = load i32, ptr %list_length_ptr758.i, align 4
  %cond3868.i = icmp eq i32 %list_len898.i, 0
  br i1 %cond3868.i, label %print_tuple_close923.i, label %print_list_body901.lr.ph.i

print_list_body901.lr.ph.i:                       ; preds = %list_grow_after801.i
  %list_value_base912.peel.i = load ptr, ptr %list_value_base_slot762.i, align 8
  %list_value917.peel.i = load double, ptr %list_value_base912.peel.i, align 8
  %print_inline_number_call919.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value917.peel.i)
  %cond3869.i = icmp eq i32 %list_len898.i, 1
  br i1 %cond3869.i, label %print_tuple_single_comma922.i, label %print_list_body901.i

print_list_body901.i:                             ; preds = %print_list_body901.lr.ph.i, %print_list_body901.i
  %storemerge37163806.i = phi i32 [ %print_list_next921.i, %print_list_body901.i ], [ 1, %print_list_body901.lr.ph.i ]
  %print_list_comma_call909.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base912.i = load ptr, ptr %list_value_base_slot762.i, align 8
  %17 = sext i32 %storemerge37163806.i to i64
  %list_value_ptr913.i = getelementptr inbounds double, ptr %list_value_base912.i, i64 %17
  %list_value917.i = load double, ptr %list_value_ptr913.i, align 8
  %print_inline_number_call919.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value917.i)
  %print_list_next921.i = add nuw i32 %storemerge37163806.i, 1
  %print_list_keep_going904.i = icmp ult i32 %print_list_next921.i, %list_len898.i
  br i1 %print_list_keep_going904.i, label %print_list_body901.i, label %print_tuple_close923.i, !llvm.loop !6

print_tuple_single_comma922.i:                    ; preds = %print_list_body901.lr.ph.i
  %putchar3717.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close923.i

print_tuple_close923.i:                           ; preds = %print_list_body901.i, %print_tuple_single_comma922.i, %list_grow_after801.i
  %puts3718.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  %list_value_base990.i = load ptr, ptr %list_value_base_slot762.i, align 8
  %list_value_ptr991.i = getelementptr inbounds double, ptr %list_value_base990.i, i64 1
  %list_tag_base993.i = load ptr, ptr %list_tag_base_slot763.i, align 8
  %list_tag_ptr994.i = getelementptr inbounds i32, ptr %list_tag_base993.i, i64 1
  %list_value995.i = load double, ptr %list_value_ptr991.i, align 8
  %list_tag996.i = load i32, ptr %list_tag_ptr994.i, align 4
  %list_value1008.i = load double, ptr %list_value_base990.i, align 8
  %list_tag1009.i = load i32, ptr %list_tag_base993.i, align 4
  switch i32 %list_tag1009.i, label %print_number1043.i [
    i32 1, label %print_bool1038.i
    i32 5, label %print_list1040.i
    i32 7, label %print_tuple1041.i
    i32 6, label %print_dict1042.i
    i32 4, label %print_after1044.i
  ]

print_bool1038.i:                                 ; preds = %print_tuple_close923.i
  %bool_true1054.i = fcmp ueq double %list_value1008.i, 0.000000e+00
  br i1 %bool_true1054.i, label %print_false1056.i, label %print_true1055.i

print_list1040.i:                                 ; preds = %print_tuple_close923.i
  %putchar3726.i = tail call i32 @putchar(i32 91)
  %list_len_id1062.i = fptoui double %list_value1008.i to i32
  %18 = sext i32 %list_len_id1062.i to i64
  %list_length_ptr1063.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %18
  %list_len1064.i = load i32, ptr %list_length_ptr1063.i, align 4
  %print_list_keep_going10703809.not.i = icmp eq i32 %list_len1064.i, 0
  br i1 %print_list_keep_going10703809.not.i, label %print_list_after1068.i, label %print_list_body1067.lr.ph.i

print_list_body1067.lr.ph.i:                      ; preds = %print_list1040.i
  %list_value_base_slot1077.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %18
  %list_value_base1078.peel.i = load ptr, ptr %list_value_base_slot1077.i, align 8
  %list_value1083.peel.i = load double, ptr %list_value_base1078.peel.i, align 8
  %print_inline_number_call1085.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1083.peel.i)
  %print_list_keep_going1070.peel.not.i = icmp eq i32 %list_len1064.i, 1
  br i1 %print_list_keep_going1070.peel.not.i, label %print_list_after1068.i, label %print_list_body1067.i

print_tuple1041.i:                                ; preds = %print_tuple_close923.i
  %putchar3722.i = tail call i32 @putchar(i32 40)
  %list_len_id1090.i = fptoui double %list_value1008.i to i32
  %19 = sext i32 %list_len_id1090.i to i64
  %list_length_ptr1091.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %19
  %list_len1092.i = load i32, ptr %list_length_ptr1091.i, align 4
  %cond3870.i = icmp eq i32 %list_len1092.i, 0
  br i1 %cond3870.i, label %print_tuple_close1117.i, label %print_list_body1095.lr.ph.i

print_list_body1095.lr.ph.i:                      ; preds = %print_tuple1041.i
  %list_value_base_slot1105.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %19
  %list_value_base1106.peel.i = load ptr, ptr %list_value_base_slot1105.i, align 8
  %list_value1111.peel.i = load double, ptr %list_value_base1106.peel.i, align 8
  %print_inline_number_call1113.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1111.peel.i)
  %cond3871.i = icmp eq i32 %list_len1092.i, 1
  br i1 %cond3871.i, label %print_tuple_single_comma1116.i, label %print_list_body1095.i

print_dict1042.i:                                 ; preds = %print_tuple_close923.i
  %putchar3719.i = tail call i32 @putchar(i32 123)
  %puts3721.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.321)
  br label %print_after1044.i

print_number1043.i:                               ; preds = %print_tuple_close923.i
  %print_number_call1159.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value1008.i)
  br label %print_after1044.i

print_after1044.i:                                ; preds = %print_tuple_close1117.i, %print_list_after1068.i, %print_false1056.i, %print_true1055.i, %print_number1043.i, %print_dict1042.i, %print_tuple_close923.i
  switch i32 %list_tag996.i, label %print_number1187.i [
    i32 1, label %print_bool1182.i
    i32 5, label %print_list1184.i
    i32 7, label %print_tuple1185.i
    i32 6, label %print_dict1186.i
    i32 4, label %print_after1376.i
  ]

print_true1055.i:                                 ; preds = %print_bool1038.i
  %puts3730.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.325)
  br label %print_after1044.i

print_false1056.i:                                ; preds = %print_bool1038.i
  %puts3729.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after1044.i

print_list_body1067.i:                            ; preds = %print_list_body1067.lr.ph.i, %print_list_body1067.i
  %storemerge37273810.i = phi i32 [ %print_list_next1087.i, %print_list_body1067.i ], [ 1, %print_list_body1067.lr.ph.i ]
  %print_list_comma_call1075.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base1078.i = load ptr, ptr %list_value_base_slot1077.i, align 8
  %20 = sext i32 %storemerge37273810.i to i64
  %list_value_ptr1079.i = getelementptr inbounds double, ptr %list_value_base1078.i, i64 %20
  %list_value1083.i = load double, ptr %list_value_ptr1079.i, align 8
  %print_inline_number_call1085.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1083.i)
  %print_list_next1087.i = add nuw i32 %storemerge37273810.i, 1
  %print_list_keep_going1070.i = icmp ult i32 %print_list_next1087.i, %list_len1064.i
  br i1 %print_list_keep_going1070.i, label %print_list_body1067.i, label %print_list_after1068.i, !llvm.loop !7

print_list_after1068.i:                           ; preds = %print_list_body1067.i, %print_list_body1067.lr.ph.i, %print_list1040.i
  %puts3728.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.328)
  br label %print_after1044.i

print_list_body1095.i:                            ; preds = %print_list_body1095.lr.ph.i, %print_list_body1095.i
  %storemerge37233808.i = phi i32 [ %print_list_next1115.i, %print_list_body1095.i ], [ 1, %print_list_body1095.lr.ph.i ]
  %print_list_comma_call1103.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base1106.i = load ptr, ptr %list_value_base_slot1105.i, align 8
  %21 = sext i32 %storemerge37233808.i to i64
  %list_value_ptr1107.i = getelementptr inbounds double, ptr %list_value_base1106.i, i64 %21
  %list_value1111.i = load double, ptr %list_value_ptr1107.i, align 8
  %print_inline_number_call1113.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1111.i)
  %print_list_next1115.i = add nuw i32 %storemerge37233808.i, 1
  %print_list_keep_going1098.i = icmp ult i32 %print_list_next1115.i, %list_len1092.i
  br i1 %print_list_keep_going1098.i, label %print_list_body1095.i, label %print_tuple_close1117.i, !llvm.loop !8

print_tuple_single_comma1116.i:                   ; preds = %print_list_body1095.lr.ph.i
  %putchar3724.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1117.i

print_tuple_close1117.i:                          ; preds = %print_list_body1095.i, %print_tuple_single_comma1116.i, %print_tuple1041.i
  %puts3725.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  br label %print_after1044.i

print_bool1182.i:                                 ; preds = %print_after1044.i
  %bool_true1198.i = fcmp ueq double %list_value995.i, 0.000000e+00
  br i1 %bool_true1198.i, label %print_false1200.i, label %print_true1199.i

print_list1184.i:                                 ; preds = %print_after1044.i
  %putchar3738.i = tail call i32 @putchar(i32 91)
  %list_len_id1206.i = fptoui double %list_value995.i to i32
  %22 = sext i32 %list_len_id1206.i to i64
  %list_length_ptr1207.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %22
  %list_len1208.i = load i32, ptr %list_length_ptr1207.i, align 4
  %print_list_keep_going12143813.not.i = icmp eq i32 %list_len1208.i, 0
  br i1 %print_list_keep_going12143813.not.i, label %print_list_after1212.i, label %print_list_body1211.lr.ph.i

print_list_body1211.lr.ph.i:                      ; preds = %print_list1184.i
  %list_value_base_slot1221.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %22
  %list_value_base1222.peel.i = load ptr, ptr %list_value_base_slot1221.i, align 8
  %list_value1227.peel.i = load double, ptr %list_value_base1222.peel.i, align 8
  %print_inline_number_call1229.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1227.peel.i)
  %print_list_keep_going1214.peel.not.i = icmp eq i32 %list_len1208.i, 1
  br i1 %print_list_keep_going1214.peel.not.i, label %print_list_after1212.i, label %print_list_body1211.i

print_tuple1185.i:                                ; preds = %print_after1044.i
  %putchar3734.i = tail call i32 @putchar(i32 40)
  %list_len_id1234.i = fptoui double %list_value995.i to i32
  %23 = sext i32 %list_len_id1234.i to i64
  %list_length_ptr1235.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %23
  %list_len1236.i = load i32, ptr %list_length_ptr1235.i, align 4
  %cond3872.i = icmp eq i32 %list_len1236.i, 0
  br i1 %cond3872.i, label %print_tuple_close1261.i, label %print_list_body1239.lr.ph.i

print_list_body1239.lr.ph.i:                      ; preds = %print_tuple1185.i
  %list_value_base_slot1249.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %23
  %list_value_base1250.peel.i = load ptr, ptr %list_value_base_slot1249.i, align 8
  %list_value1255.peel.i = load double, ptr %list_value_base1250.peel.i, align 8
  %print_inline_number_call1257.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1255.peel.i)
  %cond3873.i = icmp eq i32 %list_len1236.i, 1
  br i1 %cond3873.i, label %print_tuple_single_comma1260.i, label %print_list_body1239.i

print_dict1186.i:                                 ; preds = %print_after1044.i
  %putchar3731.i = tail call i32 @putchar(i32 123)
  %puts3733.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.321)
  br label %print_after1188.i

print_number1187.i:                               ; preds = %print_after1044.i
  %print_number_call1303.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value995.i)
  br label %print_after1188.i

print_after1188.i:                                ; preds = %print_tuple_close1261.i, %print_list_after1212.i, %print_false1200.i, %print_true1199.i, %print_number1187.i, %print_dict1186.i
  switch i32 %list_tag996.i, label %print_number1375.i [
    i32 1, label %print_bool1370.i
    i32 5, label %print_list1372.i
    i32 7, label %print_tuple1373.i
    i32 6, label %print_dict1374.i
    i32 4, label %print_after1376.i
  ]

print_true1199.i:                                 ; preds = %print_bool1182.i
  %puts3742.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.325)
  br label %print_after1188.i

print_false1200.i:                                ; preds = %print_bool1182.i
  %puts3741.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after1188.i

print_list_body1211.i:                            ; preds = %print_list_body1211.lr.ph.i, %print_list_body1211.i
  %storemerge37393814.i = phi i32 [ %print_list_next1231.i, %print_list_body1211.i ], [ 1, %print_list_body1211.lr.ph.i ]
  %print_list_comma_call1219.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base1222.i = load ptr, ptr %list_value_base_slot1221.i, align 8
  %24 = sext i32 %storemerge37393814.i to i64
  %list_value_ptr1223.i = getelementptr inbounds double, ptr %list_value_base1222.i, i64 %24
  %list_value1227.i = load double, ptr %list_value_ptr1223.i, align 8
  %print_inline_number_call1229.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1227.i)
  %print_list_next1231.i = add nuw i32 %storemerge37393814.i, 1
  %print_list_keep_going1214.i = icmp ult i32 %print_list_next1231.i, %list_len1208.i
  br i1 %print_list_keep_going1214.i, label %print_list_body1211.i, label %print_list_after1212.i, !llvm.loop !9

print_list_after1212.i:                           ; preds = %print_list_body1211.i, %print_list_body1211.lr.ph.i, %print_list1184.i
  %puts3740.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.328)
  br label %print_after1188.i

print_list_body1239.i:                            ; preds = %print_list_body1239.lr.ph.i, %print_list_body1239.i
  %storemerge37353812.i = phi i32 [ %print_list_next1259.i, %print_list_body1239.i ], [ 1, %print_list_body1239.lr.ph.i ]
  %print_list_comma_call1247.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base1250.i = load ptr, ptr %list_value_base_slot1249.i, align 8
  %25 = sext i32 %storemerge37353812.i to i64
  %list_value_ptr1251.i = getelementptr inbounds double, ptr %list_value_base1250.i, i64 %25
  %list_value1255.i = load double, ptr %list_value_ptr1251.i, align 8
  %print_inline_number_call1257.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1255.i)
  %print_list_next1259.i = add nuw i32 %storemerge37353812.i, 1
  %print_list_keep_going1242.i = icmp ult i32 %print_list_next1259.i, %list_len1236.i
  br i1 %print_list_keep_going1242.i, label %print_list_body1239.i, label %print_tuple_close1261.i, !llvm.loop !10

print_tuple_single_comma1260.i:                   ; preds = %print_list_body1239.lr.ph.i
  %putchar3736.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1261.i

print_tuple_close1261.i:                          ; preds = %print_list_body1239.i, %print_tuple_single_comma1260.i, %print_tuple1185.i
  %puts3737.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  br label %print_after1188.i

print_bool1370.i:                                 ; preds = %print_after1188.i
  %bool_true1386.i = fcmp ueq double %list_value995.i, 0.000000e+00
  br i1 %bool_true1386.i, label %print_false1388.i, label %print_true1387.i

print_list1372.i:                                 ; preds = %print_after1188.i
  %putchar3750.i = tail call i32 @putchar(i32 91)
  %list_len_id1394.i = fptoui double %list_value995.i to i32
  %26 = sext i32 %list_len_id1394.i to i64
  %list_length_ptr1395.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %26
  %list_len1396.i = load i32, ptr %list_length_ptr1395.i, align 4
  %print_list_keep_going14023817.not.i = icmp eq i32 %list_len1396.i, 0
  br i1 %print_list_keep_going14023817.not.i, label %print_list_after1400.i, label %print_list_body1399.lr.ph.i

print_list_body1399.lr.ph.i:                      ; preds = %print_list1372.i
  %list_value_base_slot1409.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %26
  %list_value_base1410.peel.i = load ptr, ptr %list_value_base_slot1409.i, align 8
  %list_value1415.peel.i = load double, ptr %list_value_base1410.peel.i, align 8
  %print_inline_number_call1417.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1415.peel.i)
  %print_list_keep_going1402.peel.not.i = icmp eq i32 %list_len1396.i, 1
  br i1 %print_list_keep_going1402.peel.not.i, label %print_list_after1400.i, label %print_list_body1399.i

print_tuple1373.i:                                ; preds = %print_after1188.i
  %putchar3746.i = tail call i32 @putchar(i32 40)
  %list_len_id1422.i = fptoui double %list_value995.i to i32
  %27 = sext i32 %list_len_id1422.i to i64
  %list_length_ptr1423.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %27
  %list_len1424.i = load i32, ptr %list_length_ptr1423.i, align 4
  %cond3874.i = icmp eq i32 %list_len1424.i, 0
  br i1 %cond3874.i, label %print_tuple_close1449.i, label %print_list_body1427.lr.ph.i

print_list_body1427.lr.ph.i:                      ; preds = %print_tuple1373.i
  %list_value_base_slot1437.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %27
  %list_value_base1438.peel.i = load ptr, ptr %list_value_base_slot1437.i, align 8
  %list_value1443.peel.i = load double, ptr %list_value_base1438.peel.i, align 8
  %print_inline_number_call1445.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1443.peel.i)
  %cond3875.i = icmp eq i32 %list_len1424.i, 1
  br i1 %cond3875.i, label %print_tuple_single_comma1448.i, label %print_list_body1427.i

print_dict1374.i:                                 ; preds = %print_after1188.i
  %putchar3743.i = tail call i32 @putchar(i32 123)
  %puts3745.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.321)
  br label %print_after1376.i

print_number1375.i:                               ; preds = %print_after1188.i
  %print_number_call1491.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value995.i)
  br label %print_after1376.i

print_after1376.i:                                ; preds = %print_tuple_close1449.i, %print_list_after1400.i, %print_false1388.i, %print_true1387.i, %print_number1375.i, %print_dict1374.i, %print_after1188.i, %print_after1044.i
  switch i32 %list_tag1009.i, label %print_number1519.i [
    i32 1, label %print_bool1514.i
    i32 5, label %print_list1516.i
    i32 7, label %print_tuple1517.i
    i32 6, label %print_dict1518.i
    i32 4, label %print_after1520.i
  ]

print_true1387.i:                                 ; preds = %print_bool1370.i
  %puts3754.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.325)
  br label %print_after1376.i

print_false1388.i:                                ; preds = %print_bool1370.i
  %puts3753.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after1376.i

print_list_body1399.i:                            ; preds = %print_list_body1399.lr.ph.i, %print_list_body1399.i
  %storemerge37513818.i = phi i32 [ %print_list_next1419.i, %print_list_body1399.i ], [ 1, %print_list_body1399.lr.ph.i ]
  %print_list_comma_call1407.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base1410.i = load ptr, ptr %list_value_base_slot1409.i, align 8
  %28 = sext i32 %storemerge37513818.i to i64
  %list_value_ptr1411.i = getelementptr inbounds double, ptr %list_value_base1410.i, i64 %28
  %list_value1415.i = load double, ptr %list_value_ptr1411.i, align 8
  %print_inline_number_call1417.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1415.i)
  %print_list_next1419.i = add nuw i32 %storemerge37513818.i, 1
  %print_list_keep_going1402.i = icmp ult i32 %print_list_next1419.i, %list_len1396.i
  br i1 %print_list_keep_going1402.i, label %print_list_body1399.i, label %print_list_after1400.i, !llvm.loop !11

print_list_after1400.i:                           ; preds = %print_list_body1399.i, %print_list_body1399.lr.ph.i, %print_list1372.i
  %puts3752.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.328)
  br label %print_after1376.i

print_list_body1427.i:                            ; preds = %print_list_body1427.lr.ph.i, %print_list_body1427.i
  %storemerge37473816.i = phi i32 [ %print_list_next1447.i, %print_list_body1427.i ], [ 1, %print_list_body1427.lr.ph.i ]
  %print_list_comma_call1435.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base1438.i = load ptr, ptr %list_value_base_slot1437.i, align 8
  %29 = sext i32 %storemerge37473816.i to i64
  %list_value_ptr1439.i = getelementptr inbounds double, ptr %list_value_base1438.i, i64 %29
  %list_value1443.i = load double, ptr %list_value_ptr1439.i, align 8
  %print_inline_number_call1445.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1443.i)
  %print_list_next1447.i = add nuw i32 %storemerge37473816.i, 1
  %print_list_keep_going1430.i = icmp ult i32 %print_list_next1447.i, %list_len1424.i
  br i1 %print_list_keep_going1430.i, label %print_list_body1427.i, label %print_tuple_close1449.i, !llvm.loop !12

print_tuple_single_comma1448.i:                   ; preds = %print_list_body1427.lr.ph.i
  %putchar3748.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1449.i

print_tuple_close1449.i:                          ; preds = %print_list_body1427.i, %print_tuple_single_comma1448.i, %print_tuple1373.i
  %puts3749.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  br label %print_after1376.i

print_bool1514.i:                                 ; preds = %print_after1376.i
  %bool_true1530.i = fcmp ueq double %list_value1008.i, 0.000000e+00
  br i1 %bool_true1530.i, label %print_false1532.i, label %print_true1531.i

print_list1516.i:                                 ; preds = %print_after1376.i
  %putchar3762.i = tail call i32 @putchar(i32 91)
  %list_len_id1538.i = fptoui double %list_value1008.i to i32
  %30 = sext i32 %list_len_id1538.i to i64
  %list_length_ptr1539.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %30
  %list_len1540.i = load i32, ptr %list_length_ptr1539.i, align 4
  %print_list_keep_going15463821.not.i = icmp eq i32 %list_len1540.i, 0
  br i1 %print_list_keep_going15463821.not.i, label %print_list_after1544.i, label %print_list_body1543.lr.ph.i

print_list_body1543.lr.ph.i:                      ; preds = %print_list1516.i
  %list_value_base_slot1553.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %30
  %list_value_base1554.peel.i = load ptr, ptr %list_value_base_slot1553.i, align 8
  %list_value1559.peel.i = load double, ptr %list_value_base1554.peel.i, align 8
  %print_inline_number_call1561.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1559.peel.i)
  %print_list_keep_going1546.peel.not.i = icmp eq i32 %list_len1540.i, 1
  br i1 %print_list_keep_going1546.peel.not.i, label %print_list_after1544.i, label %print_list_body1543.i

print_tuple1517.i:                                ; preds = %print_after1376.i
  %putchar3758.i = tail call i32 @putchar(i32 40)
  %list_len_id1566.i = fptoui double %list_value1008.i to i32
  %31 = sext i32 %list_len_id1566.i to i64
  %list_length_ptr1567.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %31
  %list_len1568.i = load i32, ptr %list_length_ptr1567.i, align 4
  %cond3876.i = icmp eq i32 %list_len1568.i, 0
  br i1 %cond3876.i, label %print_tuple_close1593.i, label %print_list_body1571.lr.ph.i

print_list_body1571.lr.ph.i:                      ; preds = %print_tuple1517.i
  %list_value_base_slot1581.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_value_base1582.peel.i = load ptr, ptr %list_value_base_slot1581.i, align 8
  %list_value1587.peel.i = load double, ptr %list_value_base1582.peel.i, align 8
  %print_inline_number_call1589.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1587.peel.i)
  %cond3877.i = icmp eq i32 %list_len1568.i, 1
  br i1 %cond3877.i, label %print_tuple_single_comma1592.i, label %print_list_body1571.i

print_dict1518.i:                                 ; preds = %print_after1376.i
  %putchar3755.i = tail call i32 @putchar(i32 123)
  %puts3757.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.321)
  br label %print_after1520.i

print_number1519.i:                               ; preds = %print_after1376.i
  %print_number_call1635.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value1008.i)
  br label %print_after1520.i

print_after1520.i:                                ; preds = %print_tuple_close1593.i, %print_list_after1544.i, %print_false1532.i, %print_true1531.i, %print_number1519.i, %print_dict1518.i, %print_after1376.i
  %list_id1646.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1647.i = add i32 %list_id1646.i, 1
  store i32 %next_list_id1647.i, ptr @pyib_next_list_id, align 4
  %32 = sext i32 %list_id1646.i to i64
  %list_length_ptr1648.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %32
  store i32 0, ptr %list_length_ptr1648.i, align 4
  %list_capacity_ptr1649.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %32
  store i32 8, ptr %list_capacity_ptr1649.i, align 4
  %list_values_alloc1650.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1651.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot1652.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %32
  %list_tag_base_slot1653.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %32
  store ptr %list_values_alloc1650.i, ptr %list_value_base_slot1652.i, align 8
  store ptr %list_tags_alloc1651.i, ptr %list_tag_base_slot1653.i, align 8
  %list_len1657.i = load i32, ptr %list_length_ptr1648.i, align 4
  %list_capacity1660.i = load i32, ptr %list_capacity_ptr1649.i, align 4
  %list_needs_growth1661.not.i = icmp ult i32 %list_len1657.i, %list_capacity1660.i
  br i1 %list_needs_growth1661.not.i, label %list_grow_after1663.i, label %list_grow1662.i

print_true1531.i:                                 ; preds = %print_bool1514.i
  %puts3766.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.325)
  br label %print_after1520.i

print_false1532.i:                                ; preds = %print_bool1514.i
  %puts3765.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after1520.i

print_list_body1543.i:                            ; preds = %print_list_body1543.lr.ph.i, %print_list_body1543.i
  %storemerge37633822.i = phi i32 [ %print_list_next1563.i, %print_list_body1543.i ], [ 1, %print_list_body1543.lr.ph.i ]
  %print_list_comma_call1551.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base1554.i = load ptr, ptr %list_value_base_slot1553.i, align 8
  %33 = sext i32 %storemerge37633822.i to i64
  %list_value_ptr1555.i = getelementptr inbounds double, ptr %list_value_base1554.i, i64 %33
  %list_value1559.i = load double, ptr %list_value_ptr1555.i, align 8
  %print_inline_number_call1561.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1559.i)
  %print_list_next1563.i = add nuw i32 %storemerge37633822.i, 1
  %print_list_keep_going1546.i = icmp ult i32 %print_list_next1563.i, %list_len1540.i
  br i1 %print_list_keep_going1546.i, label %print_list_body1543.i, label %print_list_after1544.i, !llvm.loop !13

print_list_after1544.i:                           ; preds = %print_list_body1543.i, %print_list_body1543.lr.ph.i, %print_list1516.i
  %puts3764.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.328)
  br label %print_after1520.i

print_list_body1571.i:                            ; preds = %print_list_body1571.lr.ph.i, %print_list_body1571.i
  %storemerge37593820.i = phi i32 [ %print_list_next1591.i, %print_list_body1571.i ], [ 1, %print_list_body1571.lr.ph.i ]
  %print_list_comma_call1579.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base1582.i = load ptr, ptr %list_value_base_slot1581.i, align 8
  %34 = sext i32 %storemerge37593820.i to i64
  %list_value_ptr1583.i = getelementptr inbounds double, ptr %list_value_base1582.i, i64 %34
  %list_value1587.i = load double, ptr %list_value_ptr1583.i, align 8
  %print_inline_number_call1589.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1587.i)
  %print_list_next1591.i = add nuw i32 %storemerge37593820.i, 1
  %print_list_keep_going1574.i = icmp ult i32 %print_list_next1591.i, %list_len1568.i
  br i1 %print_list_keep_going1574.i, label %print_list_body1571.i, label %print_tuple_close1593.i, !llvm.loop !14

print_tuple_single_comma1592.i:                   ; preds = %print_list_body1571.lr.ph.i
  %putchar3760.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1593.i

print_tuple_close1593.i:                          ; preds = %print_list_body1571.i, %print_tuple_single_comma1592.i, %print_tuple1517.i
  %puts3761.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  br label %print_after1520.i

list_grow1662.i:                                  ; preds = %print_after1520.i
  %list_capacity_doubled1664.i = shl i32 %list_capacity1660.i, 1
  %list_required_capacity1665.i = add i32 %list_len1657.i, 1
  %list_new_capacity1667.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1664.i, i32 %list_required_capacity1665.i)
  %list_value_bytes1668.i = shl i32 %list_new_capacity1667.i, 3
  %list_tag_bytes1669.i = shl i32 %list_new_capacity1667.i, 2
  %new_list_values1674.i = tail call ptr @realloc(ptr %list_values_alloc1650.i, i32 %list_value_bytes1668.i)
  %new_list_tags1675.i = tail call ptr @realloc(ptr %list_tags_alloc1651.i, i32 %list_tag_bytes1669.i)
  store ptr %new_list_values1674.i, ptr %list_value_base_slot1652.i, align 8
  store ptr %new_list_tags1675.i, ptr %list_tag_base_slot1653.i, align 8
  store i32 %list_new_capacity1667.i, ptr %list_capacity_ptr1649.i, align 4
  br label %list_grow_after1663.i

list_grow_after1663.i:                            ; preds = %list_grow1662.i, %print_after1520.i
  %list_value_base1678.i = load ptr, ptr %list_value_base_slot1652.i, align 8
  %35 = sext i32 %list_len1657.i to i64
  %list_value_ptr1679.i = getelementptr inbounds double, ptr %list_value_base1678.i, i64 %35
  %list_tag_base1681.i = load ptr, ptr %list_tag_base_slot1653.i, align 8
  %list_tag_ptr1682.i = getelementptr inbounds i32, ptr %list_tag_base1681.i, i64 %35
  store double 7.000000e+00, ptr %list_value_ptr1679.i, align 8
  store i32 0, ptr %list_tag_ptr1682.i, align 4
  %list_len_inc1683.i = add i32 %list_len1657.i, 1
  store i32 %list_len_inc1683.i, ptr %list_length_ptr1648.i, align 4
  %putchar3767.i = tail call i32 @putchar(i32 40)
  %list_len1760.i = load i32, ptr %list_length_ptr1648.i, align 4
  %cond3878.i = icmp eq i32 %list_len1760.i, 0
  br i1 %cond3878.i, label %print_tuple_close1785.i, label %print_list_body1763.lr.ph.i

print_list_body1763.lr.ph.i:                      ; preds = %list_grow_after1663.i
  %list_value_base1774.peel.i = load ptr, ptr %list_value_base_slot1652.i, align 8
  %list_value1779.peel.i = load double, ptr %list_value_base1774.peel.i, align 8
  %print_inline_number_call1781.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1779.peel.i)
  %cond3879.i = icmp eq i32 %list_len1760.i, 1
  br i1 %cond3879.i, label %print_tuple_single_comma1784.i, label %print_list_body1763.i

print_list_body1763.i:                            ; preds = %print_list_body1763.lr.ph.i, %print_list_body1763.i
  %storemerge37683824.i = phi i32 [ %print_list_next1783.i, %print_list_body1763.i ], [ 1, %print_list_body1763.lr.ph.i ]
  %print_list_comma_call1771.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base1774.i = load ptr, ptr %list_value_base_slot1652.i, align 8
  %36 = sext i32 %storemerge37683824.i to i64
  %list_value_ptr1775.i = getelementptr inbounds double, ptr %list_value_base1774.i, i64 %36
  %list_value1779.i = load double, ptr %list_value_ptr1775.i, align 8
  %print_inline_number_call1781.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1779.i)
  %print_list_next1783.i = add nuw i32 %storemerge37683824.i, 1
  %print_list_keep_going1766.i = icmp ult i32 %print_list_next1783.i, %list_len1760.i
  br i1 %print_list_keep_going1766.i, label %print_list_body1763.i, label %print_tuple_close1785.i, !llvm.loop !15

print_tuple_single_comma1784.i:                   ; preds = %print_list_body1763.lr.ph.i
  %putchar3769.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1785.i

print_tuple_close1785.i:                          ; preds = %print_list_body1763.i, %print_tuple_single_comma1784.i, %list_grow_after1663.i
  %puts3770.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  %list_id1838.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1839.i = add i32 %list_id1838.i, 1
  store i32 %next_list_id1839.i, ptr @pyib_next_list_id, align 4
  %37 = sext i32 %list_id1838.i to i64
  %list_length_ptr1840.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %37
  store i32 0, ptr %list_length_ptr1840.i, align 4
  %list_capacity_ptr1841.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %37
  store i32 8, ptr %list_capacity_ptr1841.i, align 4
  %list_values_alloc1842.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1843.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot1844.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %37
  %list_tag_base_slot1845.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %37
  store ptr %list_values_alloc1842.i, ptr %list_value_base_slot1844.i, align 8
  store ptr %list_tags_alloc1843.i, ptr %list_tag_base_slot1845.i, align 8
  %putchar3771.i = tail call i32 @putchar(i32 40)
  %list_len1923.i = load i32, ptr %list_length_ptr1840.i, align 4
  %cond3880.i = icmp eq i32 %list_len1923.i, 0
  br i1 %cond3880.i, label %print_tuple_close1948.i, label %print_list_body1926.lr.ph.i

print_list_body1926.lr.ph.i:                      ; preds = %print_tuple_close1785.i
  %list_value_base1937.peel.i = load ptr, ptr %list_value_base_slot1844.i, align 8
  %list_value1942.peel.i = load double, ptr %list_value_base1937.peel.i, align 8
  %print_inline_number_call1944.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1942.peel.i)
  %cond3881.i = icmp eq i32 %list_len1923.i, 1
  br i1 %cond3881.i, label %print_tuple_single_comma1947.i, label %print_list_body1926.i

print_list_body1926.i:                            ; preds = %print_list_body1926.lr.ph.i, %print_list_body1926.i
  %storemerge37723826.i = phi i32 [ %print_list_next1946.i, %print_list_body1926.i ], [ 1, %print_list_body1926.lr.ph.i ]
  %print_list_comma_call1934.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base1937.i = load ptr, ptr %list_value_base_slot1844.i, align 8
  %38 = sext i32 %storemerge37723826.i to i64
  %list_value_ptr1938.i = getelementptr inbounds double, ptr %list_value_base1937.i, i64 %38
  %list_value1942.i = load double, ptr %list_value_ptr1938.i, align 8
  %print_inline_number_call1944.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1942.i)
  %print_list_next1946.i = add nuw i32 %storemerge37723826.i, 1
  %print_list_keep_going1929.i = icmp ult i32 %print_list_next1946.i, %list_len1923.i
  br i1 %print_list_keep_going1929.i, label %print_list_body1926.i, label %print_tuple_close1948.i, !llvm.loop !16

print_tuple_single_comma1947.i:                   ; preds = %print_list_body1926.lr.ph.i
  %putchar3773.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1948.i

print_tuple_close1948.i:                          ; preds = %print_list_body1926.i, %print_tuple_single_comma1947.i, %print_tuple_close1785.i
  %puts3774.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  %list_len2015.i = load i32, ptr %list_length_ptr1840.i, align 4
  %len_f642016.i = uitofp i32 %list_len2015.i to double
  %print_number_call2148.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %len_f642016.i)
  %list_id2169.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2170.i = add i32 %list_id2169.i, 1
  store i32 %next_list_id2170.i, ptr @pyib_next_list_id, align 4
  %39 = sext i32 %list_id2169.i to i64
  %list_length_ptr2171.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %39
  store i32 0, ptr %list_length_ptr2171.i, align 4
  %list_capacity_ptr2172.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %39
  store i32 8, ptr %list_capacity_ptr2172.i, align 4
  %list_values_alloc2173.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2174.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot2175.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %39
  %list_tag_base_slot2176.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %39
  store ptr %list_values_alloc2173.i, ptr %list_value_base_slot2175.i, align 8
  store ptr %list_tags_alloc2174.i, ptr %list_tag_base_slot2176.i, align 8
  %list_len2180.i = load i32, ptr %list_length_ptr2171.i, align 4
  %list_capacity2183.i = load i32, ptr %list_capacity_ptr2172.i, align 4
  %list_needs_growth2184.not.i = icmp ult i32 %list_len2180.i, %list_capacity2183.i
  br i1 %list_needs_growth2184.not.i, label %list_grow_after2186.i, label %list_grow2185.i

list_grow2185.i:                                  ; preds = %print_tuple_close1948.i
  %list_capacity_doubled2187.i = shl i32 %list_capacity2183.i, 1
  %list_required_capacity2188.i = add i32 %list_len2180.i, 1
  %list_new_capacity2190.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2187.i, i32 %list_required_capacity2188.i)
  %list_value_bytes2191.i = shl i32 %list_new_capacity2190.i, 3
  %list_tag_bytes2192.i = shl i32 %list_new_capacity2190.i, 2
  %new_list_values2197.i = tail call ptr @realloc(ptr %list_values_alloc2173.i, i32 %list_value_bytes2191.i)
  %new_list_tags2198.i = tail call ptr @realloc(ptr %list_tags_alloc2174.i, i32 %list_tag_bytes2192.i)
  store ptr %new_list_values2197.i, ptr %list_value_base_slot2175.i, align 8
  store ptr %new_list_tags2198.i, ptr %list_tag_base_slot2176.i, align 8
  store i32 %list_new_capacity2190.i, ptr %list_capacity_ptr2172.i, align 4
  br label %list_grow_after2186.i

list_grow_after2186.i:                            ; preds = %list_grow2185.i, %print_tuple_close1948.i
  %list_value_base2201.i = load ptr, ptr %list_value_base_slot2175.i, align 8
  %40 = sext i32 %list_len2180.i to i64
  %list_value_ptr2202.i = getelementptr inbounds double, ptr %list_value_base2201.i, i64 %40
  %list_tag_base2204.i = load ptr, ptr %list_tag_base_slot2176.i, align 8
  %list_tag_ptr2205.i = getelementptr inbounds i32, ptr %list_tag_base2204.i, i64 %40
  store double 4.000000e+00, ptr %list_value_ptr2202.i, align 8
  store i32 0, ptr %list_tag_ptr2205.i, align 4
  %list_len_inc2206.i = add i32 %list_len2180.i, 1
  store i32 %list_len_inc2206.i, ptr %list_length_ptr2171.i, align 4
  %list_capacity2212.i = load i32, ptr %list_capacity_ptr2172.i, align 4
  %list_needs_growth2213.not.i = icmp ult i32 %list_len_inc2206.i, %list_capacity2212.i
  br i1 %list_needs_growth2213.not.i, label %list_grow_after2215.i, label %list_grow2214.i

list_grow2214.i:                                  ; preds = %list_grow_after2186.i
  %list_capacity_doubled2216.i = shl i32 %list_capacity2212.i, 1
  %list_required_capacity2217.i = add i32 %list_len2180.i, 2
  %list_new_capacity2219.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2216.i, i32 %list_required_capacity2217.i)
  %list_value_bytes2220.i = shl i32 %list_new_capacity2219.i, 3
  %list_tag_bytes2221.i = shl i32 %list_new_capacity2219.i, 2
  %new_list_values2226.i = tail call ptr @realloc(ptr %list_value_base2201.i, i32 %list_value_bytes2220.i)
  %new_list_tags2227.i = tail call ptr @realloc(ptr %list_tag_base2204.i, i32 %list_tag_bytes2221.i)
  store ptr %new_list_values2226.i, ptr %list_value_base_slot2175.i, align 8
  store ptr %new_list_tags2227.i, ptr %list_tag_base_slot2176.i, align 8
  store i32 %list_new_capacity2219.i, ptr %list_capacity_ptr2172.i, align 4
  br label %list_grow_after2215.i

list_grow_after2215.i:                            ; preds = %list_grow2214.i, %list_grow_after2186.i
  %list_value_base2230.i = load ptr, ptr %list_value_base_slot2175.i, align 8
  %41 = sext i32 %list_len_inc2206.i to i64
  %list_value_ptr2231.i = getelementptr inbounds double, ptr %list_value_base2230.i, i64 %41
  %list_tag_base2233.i = load ptr, ptr %list_tag_base_slot2176.i, align 8
  %list_tag_ptr2234.i = getelementptr inbounds i32, ptr %list_tag_base2233.i, i64 %41
  store double 5.000000e+00, ptr %list_value_ptr2231.i, align 8
  store i32 0, ptr %list_tag_ptr2234.i, align 4
  %list_len_inc2235.i = add i32 %list_len2180.i, 2
  store i32 %list_len_inc2235.i, ptr %list_length_ptr2171.i, align 4
  %list_capacity2241.i = load i32, ptr %list_capacity_ptr2172.i, align 4
  %list_needs_growth2242.not.i = icmp ult i32 %list_len_inc2235.i, %list_capacity2241.i
  br i1 %list_needs_growth2242.not.i, label %list_grow_after2244.i, label %list_grow2243.i

list_grow2243.i:                                  ; preds = %list_grow_after2215.i
  %list_capacity_doubled2245.i = shl i32 %list_capacity2241.i, 1
  %list_required_capacity2246.i = add i32 %list_len2180.i, 3
  %list_new_capacity2248.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2245.i, i32 %list_required_capacity2246.i)
  %list_value_bytes2249.i = shl i32 %list_new_capacity2248.i, 3
  %list_tag_bytes2250.i = shl i32 %list_new_capacity2248.i, 2
  %new_list_values2255.i = tail call ptr @realloc(ptr %list_value_base2230.i, i32 %list_value_bytes2249.i)
  %new_list_tags2256.i = tail call ptr @realloc(ptr %list_tag_base2233.i, i32 %list_tag_bytes2250.i)
  store ptr %new_list_values2255.i, ptr %list_value_base_slot2175.i, align 8
  store ptr %new_list_tags2256.i, ptr %list_tag_base_slot2176.i, align 8
  store i32 %list_new_capacity2248.i, ptr %list_capacity_ptr2172.i, align 4
  br label %list_grow_after2244.i

list_grow_after2244.i:                            ; preds = %list_grow2243.i, %list_grow_after2215.i
  %list_value_base2259.i = load ptr, ptr %list_value_base_slot2175.i, align 8
  %42 = sext i32 %list_len_inc2235.i to i64
  %list_value_ptr2260.i = getelementptr inbounds double, ptr %list_value_base2259.i, i64 %42
  %list_tag_base2262.i = load ptr, ptr %list_tag_base_slot2176.i, align 8
  %list_tag_ptr2263.i = getelementptr inbounds i32, ptr %list_tag_base2262.i, i64 %42
  store double 6.000000e+00, ptr %list_value_ptr2260.i, align 8
  store i32 0, ptr %list_tag_ptr2263.i, align 4
  %list_len_inc2264.i = add i32 %list_len2180.i, 3
  store i32 %list_len_inc2264.i, ptr %list_length_ptr2171.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len_inc2264.i to double
  %iter_has_next3828.not.i = icmp eq i32 %list_len_inc2264.i, 0
  br i1 %iter_has_next3828.not.i, label %b320.i, label %for302_yield.i

for302_yield.i:                                   ; preds = %list_grow_after2244.i, %for302_yield.i
  %total_ptr.03830.i = phi double [ %fadd2335.i, %for302_yield.i ], [ 0.000000e+00, %list_grow_after2244.i ]
  %iter_next38273829.i = phi double [ %iter_next.i, %for302_yield.i ], [ 0.000000e+00, %list_grow_after2244.i ]
  %iter_next.i = fadd double %iter_next38273829.i, 1.000000e+00
  %list_iter_index.i = fptoui double %iter_next38273829.i to i32
  %43 = sext i32 %list_iter_index.i to i64
  %list_value_ptr2295.i = getelementptr inbounds double, ptr %list_value_base2259.i, i64 %43
  %list_value2299.i = load double, ptr %list_value_ptr2295.i, align 8
  %fadd2335.i = fadd double %total_ptr.03830.i, %list_value2299.i
  %iter_has_next.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next.i, label %for302_yield.i, label %b320.i

list_copy_body.i:                                 ; preds = %b320.i, %list_grow_after2531.i
  %storemerge37753833.i = phi i32 [ %list_copy_next.i, %list_grow_after2531.i ], [ 0, %b320.i ]
  %list_value_base2516.i = load ptr, ptr %list_value_base_slot.i, align 8
  %44 = sext i32 %storemerge37753833.i to i64
  %list_value_ptr2517.i = getelementptr inbounds double, ptr %list_value_base2516.i, i64 %44
  %list_tag_base2519.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr2520.i = getelementptr inbounds i32, ptr %list_tag_base2519.i, i64 %44
  %list_value2521.i = load double, ptr %list_value_ptr2517.i, align 8
  %list_tag2522.i = load i32, ptr %list_tag_ptr2520.i, align 4
  %list_len2525.i = load i32, ptr %list_length_ptr2504.i, align 4
  %list_capacity2528.i = load i32, ptr %list_capacity_ptr2505.i, align 4
  %list_needs_growth2529.not.i = icmp ult i32 %list_len2525.i, %list_capacity2528.i
  br i1 %list_needs_growth2529.not.i, label %list_grow_after2531.i, label %list_grow2530.i

list_copy_after.i:                                ; preds = %list_grow_after2531.i, %b320.i
  %putchar3776.i = tail call i32 @putchar(i32 91)
  %list_len2600.i = load i32, ptr %list_length_ptr2504.i, align 4
  %print_list_keep_going26063834.not.i = icmp eq i32 %list_len2600.i, 0
  br i1 %print_list_keep_going26063834.not.i, label %print_list_after2604.i, label %print_list_body2603.lr.ph.i

print_list_body2603.lr.ph.i:                      ; preds = %list_copy_after.i
  %list_value_base2614.peel.i = load ptr, ptr %list_value_base_slot2508.i, align 8
  %list_value2619.peel.i = load double, ptr %list_value_base2614.peel.i, align 8
  %print_inline_number_call2621.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value2619.peel.i)
  %print_list_keep_going2606.peel.not.i = icmp eq i32 %list_len2600.i, 1
  br i1 %print_list_keep_going2606.peel.not.i, label %print_list_after2604.i, label %print_list_body2603.i

list_grow2530.i:                                  ; preds = %list_copy_body.i
  %list_capacity_doubled2532.i = shl i32 %list_capacity2528.i, 1
  %list_required_capacity2533.i = add i32 %list_len2525.i, 1
  %list_new_capacity2535.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2532.i, i32 %list_required_capacity2533.i)
  %list_value_bytes2536.i = shl i32 %list_new_capacity2535.i, 3
  %list_tag_bytes2537.i = shl i32 %list_new_capacity2535.i, 2
  %old_list_values2540.i = load ptr, ptr %list_value_base_slot2508.i, align 8
  %old_list_tags2541.i = load ptr, ptr %list_tag_base_slot2509.i, align 8
  %new_list_values2542.i = tail call ptr @realloc(ptr %old_list_values2540.i, i32 %list_value_bytes2536.i)
  %new_list_tags2543.i = tail call ptr @realloc(ptr %old_list_tags2541.i, i32 %list_tag_bytes2537.i)
  store ptr %new_list_values2542.i, ptr %list_value_base_slot2508.i, align 8
  store ptr %new_list_tags2543.i, ptr %list_tag_base_slot2509.i, align 8
  store i32 %list_new_capacity2535.i, ptr %list_capacity_ptr2505.i, align 4
  br label %list_grow_after2531.i

list_grow_after2531.i:                            ; preds = %list_grow2530.i, %list_copy_body.i
  %list_value_base2546.i = load ptr, ptr %list_value_base_slot2508.i, align 8
  %45 = sext i32 %list_len2525.i to i64
  %list_value_ptr2547.i = getelementptr inbounds double, ptr %list_value_base2546.i, i64 %45
  %list_tag_base2549.i = load ptr, ptr %list_tag_base_slot2509.i, align 8
  %list_tag_ptr2550.i = getelementptr inbounds i32, ptr %list_tag_base2549.i, i64 %45
  store double %list_value2521.i, ptr %list_value_ptr2547.i, align 8
  store i32 %list_tag2522.i, ptr %list_tag_ptr2550.i, align 4
  %list_len_inc2551.i = add i32 %list_len2525.i, 1
  store i32 %list_len_inc2551.i, ptr %list_length_ptr2504.i, align 4
  %list_copy_next.i = add nuw i32 %storemerge37753833.i, 1
  %list_copy_keep_going.i = icmp ult i32 %list_copy_next.i, %list_len2512.i
  br i1 %list_copy_keep_going.i, label %list_copy_body.i, label %list_copy_after.i

print_list_body2603.i:                            ; preds = %print_list_body2603.lr.ph.i, %print_list_body2603.i
  %storemerge37773835.i = phi i32 [ %print_list_next2623.i, %print_list_body2603.i ], [ 1, %print_list_body2603.lr.ph.i ]
  %print_list_comma_call2611.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base2614.i = load ptr, ptr %list_value_base_slot2508.i, align 8
  %46 = sext i32 %storemerge37773835.i to i64
  %list_value_ptr2615.i = getelementptr inbounds double, ptr %list_value_base2614.i, i64 %46
  %list_value2619.i = load double, ptr %list_value_ptr2615.i, align 8
  %print_inline_number_call2621.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value2619.i)
  %print_list_next2623.i = add nuw i32 %storemerge37773835.i, 1
  %print_list_keep_going2606.i = icmp ult i32 %print_list_next2623.i, %list_len2600.i
  br i1 %print_list_keep_going2606.i, label %print_list_body2603.i, label %print_list_after2604.i, !llvm.loop !17

print_list_after2604.i:                           ; preds = %print_list_body2603.i, %print_list_body2603.lr.ph.i, %list_copy_after.i
  %puts3778.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.328)
  %list_id2706.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2707.i = add i32 %list_id2706.i, 1
  store i32 %next_list_id2707.i, ptr @pyib_next_list_id, align 4
  %47 = sext i32 %list_id2706.i to i64
  %list_length_ptr2708.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %47
  store i32 0, ptr %list_length_ptr2708.i, align 4
  %list_capacity_ptr2709.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %47
  store i32 8, ptr %list_capacity_ptr2709.i, align 4
  %list_values_alloc2710.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2711.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot2712.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %47
  %list_tag_base_slot2713.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %47
  store ptr %list_values_alloc2710.i, ptr %list_value_base_slot2712.i, align 8
  store ptr %list_tags_alloc2711.i, ptr %list_tag_base_slot2713.i, align 8
  %list_id2719.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2720.i = add i32 %list_id2719.i, 1
  store i32 %next_list_id2720.i, ptr @pyib_next_list_id, align 4
  %48 = sext i32 %list_id2719.i to i64
  %list_length_ptr2721.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %48
  store i32 0, ptr %list_length_ptr2721.i, align 4
  %list_capacity_ptr2722.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %48
  store i32 8, ptr %list_capacity_ptr2722.i, align 4
  %list_values_alloc2723.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2724.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot2725.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %48
  %list_tag_base_slot2726.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %48
  store ptr %list_values_alloc2723.i, ptr %list_value_base_slot2725.i, align 8
  store ptr %list_tags_alloc2724.i, ptr %list_tag_base_slot2726.i, align 8
  %list_len2730.i = load i32, ptr %list_length_ptr2721.i, align 4
  %list_capacity2733.i = load i32, ptr %list_capacity_ptr2722.i, align 4
  %list_needs_growth2734.not.i = icmp ult i32 %list_len2730.i, %list_capacity2733.i
  br i1 %list_needs_growth2734.not.i, label %list_grow_after2736.i, label %list_grow2735.i

list_grow2735.i:                                  ; preds = %print_list_after2604.i
  %list_capacity_doubled2737.i = shl i32 %list_capacity2733.i, 1
  %list_required_capacity2738.i = add i32 %list_len2730.i, 1
  %list_new_capacity2740.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2737.i, i32 %list_required_capacity2738.i)
  %list_value_bytes2741.i = shl i32 %list_new_capacity2740.i, 3
  %list_tag_bytes2742.i = shl i32 %list_new_capacity2740.i, 2
  %new_list_values2747.i = tail call ptr @realloc(ptr %list_values_alloc2723.i, i32 %list_value_bytes2741.i)
  %new_list_tags2748.i = tail call ptr @realloc(ptr %list_tags_alloc2724.i, i32 %list_tag_bytes2742.i)
  store ptr %new_list_values2747.i, ptr %list_value_base_slot2725.i, align 8
  store ptr %new_list_tags2748.i, ptr %list_tag_base_slot2726.i, align 8
  store i32 %list_new_capacity2740.i, ptr %list_capacity_ptr2722.i, align 4
  br label %list_grow_after2736.i

list_grow_after2736.i:                            ; preds = %list_grow2735.i, %print_list_after2604.i
  %list_value_base2751.i = load ptr, ptr %list_value_base_slot2725.i, align 8
  %49 = sext i32 %list_len2730.i to i64
  %list_value_ptr2752.i = getelementptr inbounds double, ptr %list_value_base2751.i, i64 %49
  %list_tag_base2754.i = load ptr, ptr %list_tag_base_slot2726.i, align 8
  %list_tag_ptr2755.i = getelementptr inbounds i32, ptr %list_tag_base2754.i, i64 %49
  store double 9.000000e+00, ptr %list_value_ptr2752.i, align 8
  store i32 0, ptr %list_tag_ptr2755.i, align 4
  %list_len_inc2756.i = add i32 %list_len2730.i, 1
  store i32 %list_len_inc2756.i, ptr %list_length_ptr2721.i, align 4
  %list_capacity2762.i = load i32, ptr %list_capacity_ptr2722.i, align 4
  %list_needs_growth2763.not.i = icmp ult i32 %list_len_inc2756.i, %list_capacity2762.i
  br i1 %list_needs_growth2763.not.i, label %list_grow_after2765.i, label %list_grow2764.i

list_grow2764.i:                                  ; preds = %list_grow_after2736.i
  %list_capacity_doubled2766.i = shl i32 %list_capacity2762.i, 1
  %list_required_capacity2767.i = add i32 %list_len2730.i, 2
  %list_new_capacity2769.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2766.i, i32 %list_required_capacity2767.i)
  %list_value_bytes2770.i = shl i32 %list_new_capacity2769.i, 3
  %list_tag_bytes2771.i = shl i32 %list_new_capacity2769.i, 2
  %new_list_values2776.i = tail call ptr @realloc(ptr %list_value_base2751.i, i32 %list_value_bytes2770.i)
  %new_list_tags2777.i = tail call ptr @realloc(ptr %list_tag_base2754.i, i32 %list_tag_bytes2771.i)
  store ptr %new_list_values2776.i, ptr %list_value_base_slot2725.i, align 8
  store ptr %new_list_tags2777.i, ptr %list_tag_base_slot2726.i, align 8
  store i32 %list_new_capacity2769.i, ptr %list_capacity_ptr2722.i, align 4
  br label %list_grow_after2765.i

list_grow_after2765.i:                            ; preds = %list_grow2764.i, %list_grow_after2736.i
  %list_value_base2780.i = load ptr, ptr %list_value_base_slot2725.i, align 8
  %50 = sext i32 %list_len_inc2756.i to i64
  %list_value_ptr2781.i = getelementptr inbounds double, ptr %list_value_base2780.i, i64 %50
  %list_tag_base2783.i = load ptr, ptr %list_tag_base_slot2726.i, align 8
  %list_tag_ptr2784.i = getelementptr inbounds i32, ptr %list_tag_base2783.i, i64 %50
  store double 8.000000e+00, ptr %list_value_ptr2781.i, align 8
  store i32 0, ptr %list_tag_ptr2784.i, align 4
  %list_len_inc2785.i = add i32 %list_len2730.i, 2
  store i32 %list_len_inc2785.i, ptr %list_length_ptr2721.i, align 4
  %list_capacity2791.i = load i32, ptr %list_capacity_ptr2722.i, align 4
  %list_needs_growth2792.not.i = icmp ult i32 %list_len_inc2785.i, %list_capacity2791.i
  br i1 %list_needs_growth2792.not.i, label %list_grow_after2794.i, label %list_grow2793.i

list_grow2793.i:                                  ; preds = %list_grow_after2765.i
  %list_capacity_doubled2795.i = shl i32 %list_capacity2791.i, 1
  %list_required_capacity2796.i = add i32 %list_len2730.i, 3
  %list_new_capacity2798.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2795.i, i32 %list_required_capacity2796.i)
  %list_value_bytes2799.i = shl i32 %list_new_capacity2798.i, 3
  %list_tag_bytes2800.i = shl i32 %list_new_capacity2798.i, 2
  %new_list_values2805.i = tail call ptr @realloc(ptr %list_value_base2780.i, i32 %list_value_bytes2799.i)
  %new_list_tags2806.i = tail call ptr @realloc(ptr %list_tag_base2783.i, i32 %list_tag_bytes2800.i)
  store ptr %new_list_values2805.i, ptr %list_value_base_slot2725.i, align 8
  store ptr %new_list_tags2806.i, ptr %list_tag_base_slot2726.i, align 8
  store i32 %list_new_capacity2798.i, ptr %list_capacity_ptr2722.i, align 4
  br label %list_grow_after2794.i

list_grow_after2794.i:                            ; preds = %list_grow2793.i, %list_grow_after2765.i
  %list_value_base2809.i = load ptr, ptr %list_value_base_slot2725.i, align 8
  %51 = sext i32 %list_len_inc2785.i to i64
  %list_value_ptr2810.i = getelementptr inbounds double, ptr %list_value_base2809.i, i64 %51
  %list_tag_base2812.i = load ptr, ptr %list_tag_base_slot2726.i, align 8
  %list_tag_ptr2813.i = getelementptr inbounds i32, ptr %list_tag_base2812.i, i64 %51
  store double 7.000000e+00, ptr %list_value_ptr2810.i, align 8
  store i32 0, ptr %list_tag_ptr2813.i, align 4
  %list_len_inc2814.i = add i32 %list_len2730.i, 3
  store i32 %list_len_inc2814.i, ptr %list_length_ptr2721.i, align 4
  %list_extend_keep_going3836.not.i = icmp eq i32 %list_len_inc2814.i, 0
  br i1 %list_extend_keep_going3836.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after2794.i, %list_grow_after2852.i
  %storemerge37793837.i = phi i32 [ %list_extend_next.i, %list_grow_after2852.i ], [ 0, %list_grow_after2794.i ]
  %list_value_base2837.i = load ptr, ptr %list_value_base_slot2725.i, align 8
  %52 = sext i32 %storemerge37793837.i to i64
  %list_value_ptr2838.i = getelementptr inbounds double, ptr %list_value_base2837.i, i64 %52
  %list_tag_base2840.i = load ptr, ptr %list_tag_base_slot2726.i, align 8
  %list_tag_ptr2841.i = getelementptr inbounds i32, ptr %list_tag_base2840.i, i64 %52
  %list_value2842.i = load double, ptr %list_value_ptr2838.i, align 8
  %list_tag2843.i = load i32, ptr %list_tag_ptr2841.i, align 4
  %list_len2846.i = load i32, ptr %list_length_ptr2708.i, align 4
  %list_capacity2849.i = load i32, ptr %list_capacity_ptr2709.i, align 4
  %list_needs_growth2850.not.i = icmp ult i32 %list_len2846.i, %list_capacity2849.i
  br i1 %list_needs_growth2850.not.i, label %list_grow_after2852.i, label %list_grow2851.i

list_extend_after.i:                              ; preds = %list_grow_after2852.i, %list_grow_after2794.i
  %list_id2883.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2884.i = add i32 %list_id2883.i, 1
  store i32 %next_list_id2884.i, ptr @pyib_next_list_id, align 4
  %53 = sext i32 %list_id2883.i to i64
  %list_length_ptr2885.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %53
  store i32 0, ptr %list_length_ptr2885.i, align 4
  %list_capacity_ptr2886.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %53
  store i32 8, ptr %list_capacity_ptr2886.i, align 4
  %list_values_alloc2887.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2888.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot2889.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %53
  %list_tag_base_slot2890.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %53
  store ptr %list_values_alloc2887.i, ptr %list_value_base_slot2889.i, align 8
  store ptr %list_tags_alloc2888.i, ptr %list_tag_base_slot2890.i, align 8
  %list_len2894.i = load i32, ptr %list_length_ptr2708.i, align 4
  %list_copy_keep_going29003838.not.i = icmp eq i32 %list_len2894.i, 0
  br i1 %list_copy_keep_going29003838.not.i, label %list_copy_after2898.i, label %list_copy_body2897.i

list_grow2851.i:                                  ; preds = %list_extend_body.i
  %list_capacity_doubled2853.i = shl i32 %list_capacity2849.i, 1
  %list_required_capacity2854.i = add i32 %list_len2846.i, 1
  %list_new_capacity2856.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2853.i, i32 %list_required_capacity2854.i)
  %list_value_bytes2857.i = shl i32 %list_new_capacity2856.i, 3
  %list_tag_bytes2858.i = shl i32 %list_new_capacity2856.i, 2
  %old_list_values2861.i = load ptr, ptr %list_value_base_slot2712.i, align 8
  %old_list_tags2862.i = load ptr, ptr %list_tag_base_slot2713.i, align 8
  %new_list_values2863.i = tail call ptr @realloc(ptr %old_list_values2861.i, i32 %list_value_bytes2857.i)
  %new_list_tags2864.i = tail call ptr @realloc(ptr %old_list_tags2862.i, i32 %list_tag_bytes2858.i)
  store ptr %new_list_values2863.i, ptr %list_value_base_slot2712.i, align 8
  store ptr %new_list_tags2864.i, ptr %list_tag_base_slot2713.i, align 8
  store i32 %list_new_capacity2856.i, ptr %list_capacity_ptr2709.i, align 4
  br label %list_grow_after2852.i

list_grow_after2852.i:                            ; preds = %list_grow2851.i, %list_extend_body.i
  %list_value_base2867.i = load ptr, ptr %list_value_base_slot2712.i, align 8
  %54 = sext i32 %list_len2846.i to i64
  %list_value_ptr2868.i = getelementptr inbounds double, ptr %list_value_base2867.i, i64 %54
  %list_tag_base2870.i = load ptr, ptr %list_tag_base_slot2713.i, align 8
  %list_tag_ptr2871.i = getelementptr inbounds i32, ptr %list_tag_base2870.i, i64 %54
  store double %list_value2842.i, ptr %list_value_ptr2868.i, align 8
  store i32 %list_tag2843.i, ptr %list_tag_ptr2871.i, align 4
  %list_len_inc2872.i = add i32 %list_len2846.i, 1
  store i32 %list_len_inc2872.i, ptr %list_length_ptr2708.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge37793837.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len_inc2814.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_copy_body2897.i:                             ; preds = %list_extend_after.i, %list_grow_after2919.i
  %storemerge37803839.i = phi i32 [ %list_copy_next2941.i, %list_grow_after2919.i ], [ 0, %list_extend_after.i ]
  %list_value_base2904.i = load ptr, ptr %list_value_base_slot2712.i, align 8
  %55 = sext i32 %storemerge37803839.i to i64
  %list_value_ptr2905.i = getelementptr inbounds double, ptr %list_value_base2904.i, i64 %55
  %list_tag_base2907.i = load ptr, ptr %list_tag_base_slot2713.i, align 8
  %list_tag_ptr2908.i = getelementptr inbounds i32, ptr %list_tag_base2907.i, i64 %55
  %list_value2909.i = load double, ptr %list_value_ptr2905.i, align 8
  %list_tag2910.i = load i32, ptr %list_tag_ptr2908.i, align 4
  %list_len2913.i = load i32, ptr %list_length_ptr2885.i, align 4
  %list_capacity2916.i = load i32, ptr %list_capacity_ptr2886.i, align 4
  %list_needs_growth2917.not.i = icmp ult i32 %list_len2913.i, %list_capacity2916.i
  br i1 %list_needs_growth2917.not.i, label %list_grow_after2919.i, label %list_grow2918.i

list_copy_after2898.i:                            ; preds = %list_grow_after2919.i, %list_extend_after.i
  %putchar3781.i = tail call i32 @putchar(i32 40)
  %list_len3018.i = load i32, ptr %list_length_ptr2885.i, align 4
  %cond3882.i = icmp eq i32 %list_len3018.i, 0
  br i1 %cond3882.i, label %print_tuple_close3043.i, label %print_list_body3021.lr.ph.i

print_list_body3021.lr.ph.i:                      ; preds = %list_copy_after2898.i
  %list_value_base3032.peel.i = load ptr, ptr %list_value_base_slot2889.i, align 8
  %list_value3037.peel.i = load double, ptr %list_value_base3032.peel.i, align 8
  %print_inline_number_call3039.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value3037.peel.i)
  %cond3883.i = icmp eq i32 %list_len3018.i, 1
  br i1 %cond3883.i, label %print_tuple_single_comma3042.i, label %print_list_body3021.i

list_grow2918.i:                                  ; preds = %list_copy_body2897.i
  %list_capacity_doubled2920.i = shl i32 %list_capacity2916.i, 1
  %list_required_capacity2921.i = add i32 %list_len2913.i, 1
  %list_new_capacity2923.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2920.i, i32 %list_required_capacity2921.i)
  %list_value_bytes2924.i = shl i32 %list_new_capacity2923.i, 3
  %list_tag_bytes2925.i = shl i32 %list_new_capacity2923.i, 2
  %old_list_values2928.i = load ptr, ptr %list_value_base_slot2889.i, align 8
  %old_list_tags2929.i = load ptr, ptr %list_tag_base_slot2890.i, align 8
  %new_list_values2930.i = tail call ptr @realloc(ptr %old_list_values2928.i, i32 %list_value_bytes2924.i)
  %new_list_tags2931.i = tail call ptr @realloc(ptr %old_list_tags2929.i, i32 %list_tag_bytes2925.i)
  store ptr %new_list_values2930.i, ptr %list_value_base_slot2889.i, align 8
  store ptr %new_list_tags2931.i, ptr %list_tag_base_slot2890.i, align 8
  store i32 %list_new_capacity2923.i, ptr %list_capacity_ptr2886.i, align 4
  br label %list_grow_after2919.i

list_grow_after2919.i:                            ; preds = %list_grow2918.i, %list_copy_body2897.i
  %list_value_base2934.i = load ptr, ptr %list_value_base_slot2889.i, align 8
  %56 = sext i32 %list_len2913.i to i64
  %list_value_ptr2935.i = getelementptr inbounds double, ptr %list_value_base2934.i, i64 %56
  %list_tag_base2937.i = load ptr, ptr %list_tag_base_slot2890.i, align 8
  %list_tag_ptr2938.i = getelementptr inbounds i32, ptr %list_tag_base2937.i, i64 %56
  store double %list_value2909.i, ptr %list_value_ptr2935.i, align 8
  store i32 %list_tag2910.i, ptr %list_tag_ptr2938.i, align 4
  %list_len_inc2939.i = add i32 %list_len2913.i, 1
  store i32 %list_len_inc2939.i, ptr %list_length_ptr2885.i, align 4
  %list_copy_next2941.i = add nuw i32 %storemerge37803839.i, 1
  %list_copy_keep_going2900.i = icmp ult i32 %list_copy_next2941.i, %list_len2894.i
  br i1 %list_copy_keep_going2900.i, label %list_copy_body2897.i, label %list_copy_after2898.i

print_list_body3021.i:                            ; preds = %print_list_body3021.lr.ph.i, %print_list_body3021.i
  %storemerge37823841.i = phi i32 [ %print_list_next3041.i, %print_list_body3021.i ], [ 1, %print_list_body3021.lr.ph.i ]
  %print_list_comma_call3029.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base3032.i = load ptr, ptr %list_value_base_slot2889.i, align 8
  %57 = sext i32 %storemerge37823841.i to i64
  %list_value_ptr3033.i = getelementptr inbounds double, ptr %list_value_base3032.i, i64 %57
  %list_value3037.i = load double, ptr %list_value_ptr3033.i, align 8
  %print_inline_number_call3039.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value3037.i)
  %print_list_next3041.i = add nuw i32 %storemerge37823841.i, 1
  %print_list_keep_going3024.i = icmp ult i32 %print_list_next3041.i, %list_len3018.i
  br i1 %print_list_keep_going3024.i, label %print_list_body3021.i, label %print_tuple_close3043.i, !llvm.loop !18

print_tuple_single_comma3042.i:                   ; preds = %print_list_body3021.lr.ph.i
  %putchar3783.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3043.i

print_tuple_close3043.i:                          ; preds = %print_list_body3021.i, %print_tuple_single_comma3042.i, %list_copy_after2898.i
  %puts3784.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  %list_id.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i.i = add i32 %list_id.i.i, 1
  store i32 %next_list_id.i.i, ptr @pyib_next_list_id, align 4
  %58 = sext i32 %list_id.i.i to i64
  %list_length_ptr.i.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %58
  store i32 0, ptr %list_length_ptr.i.i, align 4
  %list_capacity_ptr.i.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %58
  store i32 8, ptr %list_capacity_ptr.i.i, align 4
  %list_values_alloc.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot.i.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %58
  %list_tag_base_slot.i.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %58
  store ptr %list_values_alloc.i.i, ptr %list_value_base_slot.i.i, align 8
  store ptr %list_tags_alloc.i.i, ptr %list_tag_base_slot.i.i, align 8
  %list_len.i.i = load i32, ptr %list_length_ptr.i.i, align 4
  %list_capacity.i.i = load i32, ptr %list_capacity_ptr.i.i, align 4
  %list_needs_growth.not.i.i = icmp ult i32 %list_len.i.i, %list_capacity.i.i
  br i1 %list_needs_growth.not.i.i, label %list_grow_after.i.i, label %list_grow.i.i

list_grow.i.i:                                    ; preds = %print_tuple_close3043.i
  %list_capacity_doubled.i.i = shl i32 %list_capacity.i.i, 1
  %list_required_capacity.i.i = add i32 %list_len.i.i, 1
  %list_new_capacity.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i.i, i32 %list_required_capacity.i.i)
  %list_value_bytes.i.i = shl i32 %list_new_capacity.i.i, 3
  %list_tag_bytes.i.i = shl i32 %list_new_capacity.i.i, 2
  %new_list_values.i.i = tail call ptr @realloc(ptr %list_values_alloc.i.i, i32 %list_value_bytes.i.i)
  %new_list_tags.i.i = tail call ptr @realloc(ptr %list_tags_alloc.i.i, i32 %list_tag_bytes.i.i)
  store ptr %new_list_values.i.i, ptr %list_value_base_slot.i.i, align 8
  store ptr %new_list_tags.i.i, ptr %list_tag_base_slot.i.i, align 8
  store i32 %list_new_capacity.i.i, ptr %list_capacity_ptr.i.i, align 4
  br label %list_grow_after.i.i

list_grow_after.i.i:                              ; preds = %list_grow.i.i, %print_tuple_close3043.i
  %list_value_base.i.i = load ptr, ptr %list_value_base_slot.i.i, align 8
  %59 = sext i32 %list_len.i.i to i64
  %list_value_ptr.i.i = getelementptr inbounds double, ptr %list_value_base.i.i, i64 %59
  %list_tag_base.i.i = load ptr, ptr %list_tag_base_slot.i.i, align 8
  %list_tag_ptr.i.i = getelementptr inbounds i32, ptr %list_tag_base.i.i, i64 %59
  store double 1.100000e+01, ptr %list_value_ptr.i.i, align 8
  store i32 0, ptr %list_tag_ptr.i.i, align 4
  %list_len_inc.i.i = add i32 %list_len.i.i, 1
  store i32 %list_len_inc.i.i, ptr %list_length_ptr.i.i, align 4
  %list_capacity67.i.i = load i32, ptr %list_capacity_ptr.i.i, align 4
  %list_needs_growth68.not.i.i = icmp ult i32 %list_len_inc.i.i, %list_capacity67.i.i
  br i1 %list_needs_growth68.not.i.i, label %py_fn_make_pair.exit.i, label %list_grow69.i.i

list_grow69.i.i:                                  ; preds = %list_grow_after.i.i
  %list_capacity_doubled71.i.i = shl i32 %list_capacity67.i.i, 1
  %list_required_capacity72.i.i = add i32 %list_len.i.i, 2
  %list_new_capacity74.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled71.i.i, i32 %list_required_capacity72.i.i)
  %list_value_bytes75.i.i = shl i32 %list_new_capacity74.i.i, 3
  %list_tag_bytes76.i.i = shl i32 %list_new_capacity74.i.i, 2
  %new_list_values81.i.i = tail call ptr @realloc(ptr %list_value_base.i.i, i32 %list_value_bytes75.i.i)
  %new_list_tags82.i.i = tail call ptr @realloc(ptr %list_tag_base.i.i, i32 %list_tag_bytes76.i.i)
  store ptr %new_list_values81.i.i, ptr %list_value_base_slot.i.i, align 8
  store ptr %new_list_tags82.i.i, ptr %list_tag_base_slot.i.i, align 8
  store i32 %list_new_capacity74.i.i, ptr %list_capacity_ptr.i.i, align 4
  br label %py_fn_make_pair.exit.i

py_fn_make_pair.exit.i:                           ; preds = %list_grow69.i.i, %list_grow_after.i.i
  %list_value_base85.i.i = load ptr, ptr %list_value_base_slot.i.i, align 8
  %60 = sext i32 %list_len_inc.i.i to i64
  %list_value_ptr86.i.i = getelementptr inbounds double, ptr %list_value_base85.i.i, i64 %60
  %list_tag_base88.i.i = load ptr, ptr %list_tag_base_slot.i.i, align 8
  %list_tag_ptr89.i.i = getelementptr inbounds i32, ptr %list_tag_base88.i.i, i64 %60
  store double 2.100000e+01, ptr %list_value_ptr86.i.i, align 8
  store i32 0, ptr %list_tag_ptr89.i.i, align 4
  %list_len_inc90.i.i = add i32 %list_len.i.i, 2
  store i32 %list_len_inc90.i.i, ptr %list_length_ptr.i.i, align 4
  %putchar3785.i = tail call i32 @putchar(i32 40)
  %list_len3212.i = load i32, ptr %list_length_ptr.i.i, align 4
  %cond3884.i = icmp eq i32 %list_len3212.i, 0
  br i1 %cond3884.i, label %py_main.exit, label %print_list_body3215.lr.ph.i

print_list_body3215.lr.ph.i:                      ; preds = %py_fn_make_pair.exit.i
  %list_value_base3226.peel.i = load ptr, ptr %list_value_base_slot.i.i, align 8
  %list_value3231.peel.i = load double, ptr %list_value_base3226.peel.i, align 8
  %print_inline_number_call3233.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value3231.peel.i)
  %cond3885.i = icmp eq i32 %list_len3212.i, 1
  br i1 %cond3885.i, label %print_tuple_single_comma3236.i, label %print_list_body3215.i

print_list_body3215.i:                            ; preds = %print_list_body3215.lr.ph.i, %print_list_body3215.i
  %storemerge37863843.i = phi i32 [ %print_list_next3235.i, %print_list_body3215.i ], [ 1, %print_list_body3215.lr.ph.i ]
  %print_list_comma_call3223.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base3226.i = load ptr, ptr %list_value_base_slot.i.i, align 8
  %61 = sext i32 %storemerge37863843.i to i64
  %list_value_ptr3227.i = getelementptr inbounds double, ptr %list_value_base3226.i, i64 %61
  %list_value3231.i = load double, ptr %list_value_ptr3227.i, align 8
  %print_inline_number_call3233.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value3231.i)
  %print_list_next3235.i = add nuw i32 %storemerge37863843.i, 1
  %print_list_keep_going3218.i = icmp ult i32 %print_list_next3235.i, %list_len3212.i
  br i1 %print_list_keep_going3218.i, label %print_list_body3215.i, label %py_main.exit, !llvm.loop !19

print_tuple_single_comma3236.i:                   ; preds = %print_list_body3215.lr.ph.i
  %putchar3787.i = tail call i32 @putchar(i32 44)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_list_body3215.i, %py_fn_make_pair.exit.i, %print_tuple_single_comma3236.i
  %puts3788.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.330)
  %list_value_base3304.i = load ptr, ptr %list_value_base_slot.i.i, align 8
  %list_value_ptr3305.i = getelementptr inbounds double, ptr %list_value_base3304.i, i64 1
  %list_value3309.i = load double, ptr %list_value_ptr3305.i, align 8
  %list_value3322.i = load double, ptr %list_value_base3304.i, align 8
  %fadd3364.i = fadd double %list_value3309.i, %list_value3322.i
  %print_number_call3496.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %fadd3364.i)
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
