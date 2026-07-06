; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@fmt_print.24 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.46 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.47 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str.61 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.62 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.64 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.65 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.67 = private unnamed_addr constant [2 x i8] c"]\00", align 1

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
  %new_list_values100.i = tail call ptr @realloc(ptr %list_value_base.i, i32 %list_value_bytes94.i)
  %new_list_tags101.i = tail call ptr @realloc(ptr %list_tag_base.i, i32 %list_tag_bytes95.i)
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
  %new_list_values171.i = tail call ptr @realloc(ptr %list_value_base104.i, i32 %list_value_bytes165.i)
  %new_list_tags172.i = tail call ptr @realloc(ptr %list_tag_base107.i, i32 %list_tag_bytes166.i)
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
  %print_list_keep_going960.not.i = icmp eq i32 %list_len204.i, 0
  br i1 %print_list_keep_going960.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %list_grow_after160.i
  %list_value_base207.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value.peel.i = load double, ptr %list_value_base207.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len204.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge961.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.46)
  %list_value_base207.i = load ptr, ptr %list_value_base_slot.i, align 8
  %4 = sext i32 %storemerge961.i to i64
  %list_value_ptr208.i = getelementptr inbounds double, ptr %list_value_base207.i, i64 %4
  %list_value.i = load double, ptr %list_value_ptr208.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value.i)
  %print_list_next.i = add nuw i32 %storemerge961.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len204.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %list_grow_after160.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  %list_len277.i = load i32, ptr %list_length_ptr.i, align 4
  %pop_index.i = add i32 %list_len277.i, -1
  %list_value_base280.i = load ptr, ptr %list_value_base_slot.i, align 8
  %5 = sext i32 %pop_index.i to i64
  %list_value_ptr281.i = getelementptr inbounds double, ptr %list_value_base280.i, i64 %5
  %list_tag_base283.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr284.i = getelementptr inbounds i32, ptr %list_tag_base283.i, i64 %5
  %list_value285.i = load double, ptr %list_value_ptr281.i, align 8
  %list_tag286.i = load i32, ptr %list_tag_ptr284.i, align 4
  store i32 %pop_index.i, ptr %list_length_ptr.i, align 4
  switch i32 %list_tag286.i, label %print_number314.i [
    i32 1, label %print_bool309.i
    i32 5, label %print_list311.i
    i32 7, label %print_tuple312.i
    i32 6, label %print_dict313.i
    i32 4, label %print_after315.i
  ]

print_bool309.i:                                  ; preds = %print_list_after.i
  %bool_true325.i = fcmp ueq double %list_value285.i, 0.000000e+00
  br i1 %bool_true325.i, label %print_false327.i, label %print_true326.i

print_list311.i:                                  ; preds = %print_list_after.i
  %putchar949.i = tail call i32 @putchar(i32 91)
  %list_len_id333.i = fptoui double %list_value285.i to i32
  %6 = sext i32 %list_len_id333.i to i64
  %list_length_ptr334.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %6
  %list_len335.i = load i32, ptr %list_length_ptr334.i, align 4
  %print_list_keep_going341964.not.i = icmp eq i32 %list_len335.i, 0
  br i1 %print_list_keep_going341964.not.i, label %print_list_after339.i, label %print_list_body338.lr.ph.i

print_list_body338.lr.ph.i:                       ; preds = %print_list311.i
  %list_value_base_slot348.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_value_base349.peel.i = load ptr, ptr %list_value_base_slot348.i, align 8
  %list_value354.peel.i = load double, ptr %list_value_base349.peel.i, align 8
  %print_inline_number_call356.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value354.peel.i)
  %print_list_keep_going341.peel.not.i = icmp eq i32 %list_len335.i, 1
  br i1 %print_list_keep_going341.peel.not.i, label %print_list_after339.i, label %print_list_body338.i

print_tuple312.i:                                 ; preds = %print_list_after.i
  %putchar945.i = tail call i32 @putchar(i32 40)
  %list_len_id361.i = fptoui double %list_value285.i to i32
  %7 = sext i32 %list_len_id361.i to i64
  %list_length_ptr362.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %7
  %list_len363.i = load i32, ptr %list_length_ptr362.i, align 4
  %cond.i = icmp eq i32 %list_len363.i, 0
  br i1 %cond.i, label %print_tuple_close388.i, label %print_list_body366.lr.ph.i

print_list_body366.lr.ph.i:                       ; preds = %print_tuple312.i
  %list_value_base_slot376.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %7
  %list_value_base377.peel.i = load ptr, ptr %list_value_base_slot376.i, align 8
  %list_value382.peel.i = load double, ptr %list_value_base377.peel.i, align 8
  %print_inline_number_call384.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value382.peel.i)
  %cond975.i = icmp eq i32 %list_len363.i, 1
  br i1 %cond975.i, label %print_tuple_single_comma387.i, label %print_list_body366.i

print_dict313.i:                                  ; preds = %print_list_after.i
  %putchar942.i = tail call i32 @putchar(i32 123)
  %puts944.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.61)
  br label %print_after315.i

print_number314.i:                                ; preds = %print_list_after.i
  %print_number_call430.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.24, double %list_value285.i)
  br label %print_after315.i

print_after315.i:                                 ; preds = %print_tuple_close388.i, %print_list_after339.i, %print_false327.i, %print_true326.i, %print_number314.i, %print_dict313.i, %print_list_after.i
  %putchar954.i = tail call i32 @putchar(i32 91)
  %list_len479.i = load i32, ptr %list_length_ptr.i, align 4
  %print_list_keep_going485966.not.i = icmp eq i32 %list_len479.i, 0
  br i1 %print_list_keep_going485966.not.i, label %print_list_after483.i, label %print_list_body482.lr.ph.i

print_list_body482.lr.ph.i:                       ; preds = %print_after315.i
  %list_value_base493.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value498.peel.i = load double, ptr %list_value_base493.peel.i, align 8
  %print_inline_number_call500.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value498.peel.i)
  %print_list_keep_going485.peel.not.i = icmp eq i32 %list_len479.i, 1
  br i1 %print_list_keep_going485.peel.not.i, label %print_list_after483.i, label %print_list_body482.i

print_true326.i:                                  ; preds = %print_bool309.i
  %puts953.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.65)
  br label %print_after315.i

print_false327.i:                                 ; preds = %print_bool309.i
  %puts952.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.64)
  br label %print_after315.i

print_list_body338.i:                             ; preds = %print_list_body338.lr.ph.i, %print_list_body338.i
  %storemerge950965.i = phi i32 [ %print_list_next358.i, %print_list_body338.i ], [ 1, %print_list_body338.lr.ph.i ]
  %print_list_comma_call346.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.46)
  %list_value_base349.i = load ptr, ptr %list_value_base_slot348.i, align 8
  %8 = sext i32 %storemerge950965.i to i64
  %list_value_ptr350.i = getelementptr inbounds double, ptr %list_value_base349.i, i64 %8
  %list_value354.i = load double, ptr %list_value_ptr350.i, align 8
  %print_inline_number_call356.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value354.i)
  %print_list_next358.i = add nuw i32 %storemerge950965.i, 1
  %print_list_keep_going341.i = icmp ult i32 %print_list_next358.i, %list_len335.i
  br i1 %print_list_keep_going341.i, label %print_list_body338.i, label %print_list_after339.i, !llvm.loop !2

print_list_after339.i:                            ; preds = %print_list_body338.i, %print_list_body338.lr.ph.i, %print_list311.i
  %puts951.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after315.i

print_list_body366.i:                             ; preds = %print_list_body366.lr.ph.i, %print_list_body366.i
  %storemerge946963.i = phi i32 [ %print_list_next386.i, %print_list_body366.i ], [ 1, %print_list_body366.lr.ph.i ]
  %print_list_comma_call374.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.46)
  %list_value_base377.i = load ptr, ptr %list_value_base_slot376.i, align 8
  %9 = sext i32 %storemerge946963.i to i64
  %list_value_ptr378.i = getelementptr inbounds double, ptr %list_value_base377.i, i64 %9
  %list_value382.i = load double, ptr %list_value_ptr378.i, align 8
  %print_inline_number_call384.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value382.i)
  %print_list_next386.i = add nuw i32 %storemerge946963.i, 1
  %print_list_keep_going369.i = icmp ult i32 %print_list_next386.i, %list_len363.i
  br i1 %print_list_keep_going369.i, label %print_list_body366.i, label %print_tuple_close388.i, !llvm.loop !3

print_tuple_single_comma387.i:                    ; preds = %print_list_body366.lr.ph.i
  %putchar947.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close388.i

print_tuple_close388.i:                           ; preds = %print_list_body366.i, %print_tuple_single_comma387.i, %print_tuple312.i
  %puts948.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.62)
  br label %print_after315.i

print_list_body482.i:                             ; preds = %print_list_body482.lr.ph.i, %print_list_body482.i
  %storemerge955967.i = phi i32 [ %print_list_next502.i, %print_list_body482.i ], [ 1, %print_list_body482.lr.ph.i ]
  %print_list_comma_call490.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.46)
  %list_value_base493.i = load ptr, ptr %list_value_base_slot.i, align 8
  %10 = sext i32 %storemerge955967.i to i64
  %list_value_ptr494.i = getelementptr inbounds double, ptr %list_value_base493.i, i64 %10
  %list_value498.i = load double, ptr %list_value_ptr494.i, align 8
  %print_inline_number_call500.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value498.i)
  %print_list_next502.i = add nuw i32 %storemerge955967.i, 1
  %print_list_keep_going485.i = icmp ult i32 %print_list_next502.i, %list_len479.i
  br i1 %print_list_keep_going485.i, label %print_list_body482.i, label %print_list_after483.i, !llvm.loop !4

print_list_after483.i:                            ; preds = %print_list_body482.i, %print_list_body482.lr.ph.i, %print_after315.i
  %puts956.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  %list_len619.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity622.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth623.not.i = icmp ult i32 %list_len619.i, %list_capacity622.i
  br i1 %list_needs_growth623.not.i, label %list_grow_after625.i, label %list_grow624.i

list_grow624.i:                                   ; preds = %print_list_after483.i
  %list_capacity_doubled626.i = shl i32 %list_capacity622.i, 1
  %list_required_capacity627.i = add i32 %list_len619.i, 1
  %list_new_capacity629.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled626.i, i32 %list_required_capacity627.i)
  %list_value_bytes630.i = shl i32 %list_new_capacity629.i, 3
  %list_tag_bytes631.i = shl i32 %list_new_capacity629.i, 2
  %old_list_values634.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags635.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values636.i = tail call ptr @realloc(ptr %old_list_values634.i, i32 %list_value_bytes630.i)
  %new_list_tags637.i = tail call ptr @realloc(ptr %old_list_tags635.i, i32 %list_tag_bytes631.i)
  store ptr %new_list_values636.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags637.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity629.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after625.i

list_grow_after625.i:                             ; preds = %list_grow624.i, %print_list_after483.i
  %list_value_base640.i = load ptr, ptr %list_value_base_slot.i, align 8
  %11 = sext i32 %list_len619.i to i64
  %list_value_ptr641.i = getelementptr inbounds double, ptr %list_value_base640.i, i64 %11
  %list_tag_base643.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr644.i = getelementptr inbounds i32, ptr %list_tag_base643.i, i64 %11
  store double 7.000000e+00, ptr %list_value_ptr641.i, align 8
  store i32 0, ptr %list_tag_ptr644.i, align 4
  %list_len_inc645.i = add i32 %list_len619.i, 1
  store i32 %list_len_inc645.i, ptr %list_length_ptr.i, align 4
  %list_capacity693.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth694.not.i = icmp ult i32 %list_len_inc645.i, %list_capacity693.i
  br i1 %list_needs_growth694.not.i, label %list_grow_after696.i, label %list_grow695.i

list_grow695.i:                                   ; preds = %list_grow_after625.i
  %list_capacity_doubled697.i = shl i32 %list_capacity693.i, 1
  %list_required_capacity698.i = add i32 %list_len619.i, 2
  %list_new_capacity700.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled697.i, i32 %list_required_capacity698.i)
  %list_value_bytes701.i = shl i32 %list_new_capacity700.i, 3
  %list_tag_bytes702.i = shl i32 %list_new_capacity700.i, 2
  %new_list_values707.i = tail call ptr @realloc(ptr %list_value_base640.i, i32 %list_value_bytes701.i)
  %new_list_tags708.i = tail call ptr @realloc(ptr %list_tag_base643.i, i32 %list_tag_bytes702.i)
  store ptr %new_list_values707.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags708.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity700.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after696.i

list_grow_after696.i:                             ; preds = %list_grow695.i, %list_grow_after625.i
  %list_value_base711.i = load ptr, ptr %list_value_base_slot.i, align 8
  %12 = sext i32 %list_len_inc645.i to i64
  %list_value_ptr712.i = getelementptr inbounds double, ptr %list_value_base711.i, i64 %12
  %list_tag_base714.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr715.i = getelementptr inbounds i32, ptr %list_tag_base714.i, i64 %12
  store double 8.000000e+00, ptr %list_value_ptr712.i, align 8
  store i32 0, ptr %list_tag_ptr715.i, align 4
  %list_len_inc716.i = add i32 %list_len619.i, 2
  store i32 %list_len_inc716.i, ptr %list_length_ptr.i, align 4
  %putchar957.i = tail call i32 @putchar(i32 91)
  %list_len765.i = load i32, ptr %list_length_ptr.i, align 4
  %print_list_keep_going771968.not.i = icmp eq i32 %list_len765.i, 0
  br i1 %print_list_keep_going771968.not.i, label %py_main.exit, label %print_list_body768.lr.ph.i

print_list_body768.lr.ph.i:                       ; preds = %list_grow_after696.i
  %list_value_base779.peel.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value784.peel.i = load double, ptr %list_value_base779.peel.i, align 8
  %print_inline_number_call786.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value784.peel.i)
  %print_list_keep_going771.peel.not.i = icmp eq i32 %list_len765.i, 1
  br i1 %print_list_keep_going771.peel.not.i, label %py_main.exit, label %print_list_body768.i

print_list_body768.i:                             ; preds = %print_list_body768.lr.ph.i, %print_list_body768.i
  %storemerge958969.i = phi i32 [ %print_list_next788.i, %print_list_body768.i ], [ 1, %print_list_body768.lr.ph.i ]
  %print_list_comma_call776.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.46)
  %list_value_base779.i = load ptr, ptr %list_value_base_slot.i, align 8
  %13 = sext i32 %storemerge958969.i to i64
  %list_value_ptr780.i = getelementptr inbounds double, ptr %list_value_base779.i, i64 %13
  %list_value784.i = load double, ptr %list_value_ptr780.i, align 8
  %print_inline_number_call786.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value784.i)
  %print_list_next788.i = add nuw i32 %storemerge958969.i, 1
  %print_list_keep_going771.i = icmp ult i32 %print_list_next788.i, %list_len765.i
  br i1 %print_list_keep_going771.i, label %print_list_body768.i, label %py_main.exit, !llvm.loop !5

py_main.exit:                                     ; preds = %print_list_body768.i, %list_grow_after696.i, %print_list_body768.lr.ph.i
  %puts959.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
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
