; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@list_comma.68 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.69 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.96 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.111 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.112 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.113 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.114 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.115 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  br label %for22_yield.i

b64.i:                                            ; preds = %list_grow_after.i
  %len_f64.i = uitofp i32 %list_len_inc.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %len_f64.i)
  %list_value_base195.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base198.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_value200.i = load double, ptr %list_value_base195.i, align 8
  %list_tag201.i = load i32, ptr %list_tag_base198.i, align 4
  switch i32 %list_tag201.i, label %print_number217.i [
    i32 1, label %print_bool212.i
    i32 5, label %print_list214.i
    i32 7, label %print_tuple215.i
    i32 6, label %print_dict216.i
    i32 4, label %print_after218.i
  ]

for22_yield.i:                                    ; preds = %list_grow_after.i, %entry
  %iter22_current.01147.int.i = phi i32 [ 0, %entry ], [ %iter_next.int.i, %list_grow_after.i ]
  %indvar.conv.i = sitofp i32 %iter22_current.01147.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter22_current.01147.int.i, 1
  %list_len.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %for22_yield.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %old_list_values.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values.i = tail call ptr @realloc(ptr %old_list_values.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %old_list_tags.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %for22_yield.i
  %list_value_base.i = load ptr, ptr %list_value_base_slot.i, align 8
  %1 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %1
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %1
  store double %indvar.conv.i, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr.i, align 4
  %iter_has_next.i = icmp ult i32 %iter22_current.01147.int.i, 44
  br i1 %iter_has_next.i, label %for22_yield.i, label %b64.i

print_bool212.i:                                  ; preds = %b64.i
  %bool_true228.i = fcmp ueq double %list_value200.i, 0.000000e+00
  br i1 %bool_true228.i, label %print_false230.i, label %print_true229.i

print_list214.i:                                  ; preds = %b64.i
  %putchar1106.i = tail call i32 @putchar(i32 91)
  %list_len_id236.i = fptoui double %list_value200.i to i32
  %2 = sext i32 %list_len_id236.i to i64
  %list_length_ptr237.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %2
  %list_len238.i = load i32, ptr %list_length_ptr237.i, align 4
  %print_list_keep_going2441150.not.i = icmp eq i32 %list_len238.i, 0
  br i1 %print_list_keep_going2441150.not.i, label %print_list_after242.i, label %print_list_body241.lr.ph.i

print_list_body241.lr.ph.i:                       ; preds = %print_list214.i
  %list_value_base_slot251.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %2
  %list_value_base252.peel.i = load ptr, ptr %list_value_base_slot251.i, align 8
  %list_value257.peel.i = load double, ptr %list_value_base252.peel.i, align 8
  %print_inline_number_call259.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value257.peel.i)
  %print_list_keep_going244.peel.not.i = icmp eq i32 %list_len238.i, 1
  br i1 %print_list_keep_going244.peel.not.i, label %print_list_after242.i, label %print_list_body241.i

print_tuple215.i:                                 ; preds = %b64.i
  %putchar1103.i = tail call i32 @putchar(i32 40)
  %list_len_id264.i = fptoui double %list_value200.i to i32
  %3 = sext i32 %list_len_id264.i to i64
  %list_length_ptr265.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %3
  %list_len266.i = load i32, ptr %list_length_ptr265.i, align 4
  %cond.i = icmp eq i32 %list_len266.i, 0
  br i1 %cond.i, label %print_tuple_close291.i, label %print_list_body269.lr.ph.i

print_list_body269.lr.ph.i:                       ; preds = %print_tuple215.i
  %list_value_base_slot279.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %3
  %list_value_base280.peel.i = load ptr, ptr %list_value_base_slot279.i, align 8
  %list_value285.peel.i = load double, ptr %list_value_base280.peel.i, align 8
  %print_inline_number_call287.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value285.peel.i)
  %cond1179.i = icmp eq i32 %list_len266.i, 1
  br i1 %cond1179.i, label %print_tuple_single_comma290.i, label %print_list_body269.i

print_dict216.i:                                  ; preds = %b64.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.111)
  br label %print_after218.i

print_number217.i:                                ; preds = %b64.i
  %print_number_call333.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %list_value200.i)
  br label %print_after218.i

print_after218.i:                                 ; preds = %print_tuple_close291.i, %print_list_after242.i, %print_false230.i, %print_true229.i, %print_number217.i, %print_dict216.i, %b64.i
  %list_value_base369.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr370.i = getelementptr inbounds double, ptr %list_value_base369.i, i64 31
  %list_tag_base372.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr373.i = getelementptr inbounds i32, ptr %list_tag_base372.i, i64 31
  %list_value374.i = load double, ptr %list_value_ptr370.i, align 8
  %list_tag375.i = load i32, ptr %list_tag_ptr373.i, align 4
  switch i32 %list_tag375.i, label %print_number391.i [
    i32 1, label %print_bool386.i
    i32 5, label %print_list388.i
    i32 7, label %print_tuple389.i
    i32 6, label %print_dict390.i
    i32 4, label %print_after392.i
  ]

print_true229.i:                                  ; preds = %print_bool212.i
  %puts1110.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.115)
  br label %print_after218.i

print_false230.i:                                 ; preds = %print_bool212.i
  %puts1109.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.114)
  br label %print_after218.i

print_list_body241.i:                             ; preds = %print_list_body241.lr.ph.i, %print_list_body241.i
  %storemerge11071151.i = phi i32 [ %print_list_next261.i, %print_list_body241.i ], [ 1, %print_list_body241.lr.ph.i ]
  %print_list_comma_call249.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base252.i = load ptr, ptr %list_value_base_slot251.i, align 8
  %4 = sext i32 %storemerge11071151.i to i64
  %list_value_ptr253.i = getelementptr inbounds double, ptr %list_value_base252.i, i64 %4
  %list_value257.i = load double, ptr %list_value_ptr253.i, align 8
  %print_inline_number_call259.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value257.i)
  %print_list_next261.i = add nuw i32 %storemerge11071151.i, 1
  %print_list_keep_going244.i = icmp ult i32 %print_list_next261.i, %list_len238.i
  br i1 %print_list_keep_going244.i, label %print_list_body241.i, label %print_list_after242.i, !llvm.loop !0

print_list_after242.i:                            ; preds = %print_list_body241.i, %print_list_body241.lr.ph.i, %print_list214.i
  %puts1108.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.113)
  br label %print_after218.i

print_list_body269.i:                             ; preds = %print_list_body269.lr.ph.i, %print_list_body269.i
  %storemerge1149.i = phi i32 [ %print_list_next289.i, %print_list_body269.i ], [ 1, %print_list_body269.lr.ph.i ]
  %print_list_comma_call277.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base280.i = load ptr, ptr %list_value_base_slot279.i, align 8
  %5 = sext i32 %storemerge1149.i to i64
  %list_value_ptr281.i = getelementptr inbounds double, ptr %list_value_base280.i, i64 %5
  %list_value285.i = load double, ptr %list_value_ptr281.i, align 8
  %print_inline_number_call287.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value285.i)
  %print_list_next289.i = add nuw i32 %storemerge1149.i, 1
  %print_list_keep_going272.i = icmp ult i32 %print_list_next289.i, %list_len266.i
  br i1 %print_list_keep_going272.i, label %print_list_body269.i, label %print_tuple_close291.i, !llvm.loop !2

print_tuple_single_comma290.i:                    ; preds = %print_list_body269.lr.ph.i
  %putchar1104.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close291.i

print_tuple_close291.i:                           ; preds = %print_list_body269.i, %print_tuple_single_comma290.i, %print_tuple215.i
  %puts1105.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.112)
  br label %print_after218.i

print_bool386.i:                                  ; preds = %print_after218.i
  %bool_true402.i = fcmp ueq double %list_value374.i, 0.000000e+00
  br i1 %bool_true402.i, label %print_false404.i, label %print_true403.i

print_list388.i:                                  ; preds = %print_after218.i
  %putchar1118.i = tail call i32 @putchar(i32 91)
  %list_len_id410.i = fptoui double %list_value374.i to i32
  %6 = sext i32 %list_len_id410.i to i64
  %list_length_ptr411.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %6
  %list_len412.i = load i32, ptr %list_length_ptr411.i, align 4
  %print_list_keep_going4181154.not.i = icmp eq i32 %list_len412.i, 0
  br i1 %print_list_keep_going4181154.not.i, label %print_list_after416.i, label %print_list_body415.lr.ph.i

print_list_body415.lr.ph.i:                       ; preds = %print_list388.i
  %list_value_base_slot425.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_value_base426.peel.i = load ptr, ptr %list_value_base_slot425.i, align 8
  %list_value431.peel.i = load double, ptr %list_value_base426.peel.i, align 8
  %print_inline_number_call433.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value431.peel.i)
  %print_list_keep_going418.peel.not.i = icmp eq i32 %list_len412.i, 1
  br i1 %print_list_keep_going418.peel.not.i, label %print_list_after416.i, label %print_list_body415.i

print_tuple389.i:                                 ; preds = %print_after218.i
  %putchar1114.i = tail call i32 @putchar(i32 40)
  %list_len_id438.i = fptoui double %list_value374.i to i32
  %7 = sext i32 %list_len_id438.i to i64
  %list_length_ptr439.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %7
  %list_len440.i = load i32, ptr %list_length_ptr439.i, align 4
  %cond1180.i = icmp eq i32 %list_len440.i, 0
  br i1 %cond1180.i, label %print_tuple_close465.i, label %print_list_body443.lr.ph.i

print_list_body443.lr.ph.i:                       ; preds = %print_tuple389.i
  %list_value_base_slot453.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %7
  %list_value_base454.peel.i = load ptr, ptr %list_value_base_slot453.i, align 8
  %list_value459.peel.i = load double, ptr %list_value_base454.peel.i, align 8
  %print_inline_number_call461.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value459.peel.i)
  %cond1181.i = icmp eq i32 %list_len440.i, 1
  br i1 %cond1181.i, label %print_tuple_single_comma464.i, label %print_list_body443.i

print_dict390.i:                                  ; preds = %print_after218.i
  %putchar1111.i = tail call i32 @putchar(i32 123)
  %puts1113.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.111)
  br label %print_after392.i

print_number391.i:                                ; preds = %print_after218.i
  %print_number_call507.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %list_value374.i)
  br label %print_after392.i

print_after392.i:                                 ; preds = %print_tuple_close465.i, %print_list_after416.i, %print_false404.i, %print_true403.i, %print_number391.i, %print_dict390.i, %print_after218.i
  %list_value_base543.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr544.i = getelementptr inbounds double, ptr %list_value_base543.i, i64 32
  %list_tag_base546.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr547.i = getelementptr inbounds i32, ptr %list_tag_base546.i, i64 32
  %list_value548.i = load double, ptr %list_value_ptr544.i, align 8
  %list_tag549.i = load i32, ptr %list_tag_ptr547.i, align 4
  switch i32 %list_tag549.i, label %print_number565.i [
    i32 1, label %print_bool560.i
    i32 5, label %print_list562.i
    i32 7, label %print_tuple563.i
    i32 6, label %print_dict564.i
    i32 4, label %print_after566.i
  ]

print_true403.i:                                  ; preds = %print_bool386.i
  %puts1122.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.115)
  br label %print_after392.i

print_false404.i:                                 ; preds = %print_bool386.i
  %puts1121.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.114)
  br label %print_after392.i

print_list_body415.i:                             ; preds = %print_list_body415.lr.ph.i, %print_list_body415.i
  %storemerge11191155.i = phi i32 [ %print_list_next435.i, %print_list_body415.i ], [ 1, %print_list_body415.lr.ph.i ]
  %print_list_comma_call423.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base426.i = load ptr, ptr %list_value_base_slot425.i, align 8
  %8 = sext i32 %storemerge11191155.i to i64
  %list_value_ptr427.i = getelementptr inbounds double, ptr %list_value_base426.i, i64 %8
  %list_value431.i = load double, ptr %list_value_ptr427.i, align 8
  %print_inline_number_call433.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value431.i)
  %print_list_next435.i = add nuw i32 %storemerge11191155.i, 1
  %print_list_keep_going418.i = icmp ult i32 %print_list_next435.i, %list_len412.i
  br i1 %print_list_keep_going418.i, label %print_list_body415.i, label %print_list_after416.i, !llvm.loop !3

print_list_after416.i:                            ; preds = %print_list_body415.i, %print_list_body415.lr.ph.i, %print_list388.i
  %puts1120.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.113)
  br label %print_after392.i

print_list_body443.i:                             ; preds = %print_list_body443.lr.ph.i, %print_list_body443.i
  %storemerge11151153.i = phi i32 [ %print_list_next463.i, %print_list_body443.i ], [ 1, %print_list_body443.lr.ph.i ]
  %print_list_comma_call451.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base454.i = load ptr, ptr %list_value_base_slot453.i, align 8
  %9 = sext i32 %storemerge11151153.i to i64
  %list_value_ptr455.i = getelementptr inbounds double, ptr %list_value_base454.i, i64 %9
  %list_value459.i = load double, ptr %list_value_ptr455.i, align 8
  %print_inline_number_call461.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value459.i)
  %print_list_next463.i = add nuw i32 %storemerge11151153.i, 1
  %print_list_keep_going446.i = icmp ult i32 %print_list_next463.i, %list_len440.i
  br i1 %print_list_keep_going446.i, label %print_list_body443.i, label %print_tuple_close465.i, !llvm.loop !4

print_tuple_single_comma464.i:                    ; preds = %print_list_body443.lr.ph.i
  %putchar1116.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close465.i

print_tuple_close465.i:                           ; preds = %print_list_body443.i, %print_tuple_single_comma464.i, %print_tuple389.i
  %puts1117.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.112)
  br label %print_after392.i

print_bool560.i:                                  ; preds = %print_after392.i
  %bool_true576.i = fcmp ueq double %list_value548.i, 0.000000e+00
  br i1 %bool_true576.i, label %print_false578.i, label %print_true577.i

print_list562.i:                                  ; preds = %print_after392.i
  %putchar1130.i = tail call i32 @putchar(i32 91)
  %list_len_id584.i = fptoui double %list_value548.i to i32
  %10 = sext i32 %list_len_id584.i to i64
  %list_length_ptr585.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %10
  %list_len586.i = load i32, ptr %list_length_ptr585.i, align 4
  %print_list_keep_going5921158.not.i = icmp eq i32 %list_len586.i, 0
  br i1 %print_list_keep_going5921158.not.i, label %print_list_after590.i, label %print_list_body589.lr.ph.i

print_list_body589.lr.ph.i:                       ; preds = %print_list562.i
  %list_value_base_slot599.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %10
  %list_value_base600.peel.i = load ptr, ptr %list_value_base_slot599.i, align 8
  %list_value605.peel.i = load double, ptr %list_value_base600.peel.i, align 8
  %print_inline_number_call607.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value605.peel.i)
  %print_list_keep_going592.peel.not.i = icmp eq i32 %list_len586.i, 1
  br i1 %print_list_keep_going592.peel.not.i, label %print_list_after590.i, label %print_list_body589.i

print_tuple563.i:                                 ; preds = %print_after392.i
  %putchar1126.i = tail call i32 @putchar(i32 40)
  %list_len_id612.i = fptoui double %list_value548.i to i32
  %11 = sext i32 %list_len_id612.i to i64
  %list_length_ptr613.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %11
  %list_len614.i = load i32, ptr %list_length_ptr613.i, align 4
  %cond1182.i = icmp eq i32 %list_len614.i, 0
  br i1 %cond1182.i, label %print_tuple_close639.i, label %print_list_body617.lr.ph.i

print_list_body617.lr.ph.i:                       ; preds = %print_tuple563.i
  %list_value_base_slot627.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %11
  %list_value_base628.peel.i = load ptr, ptr %list_value_base_slot627.i, align 8
  %list_value633.peel.i = load double, ptr %list_value_base628.peel.i, align 8
  %print_inline_number_call635.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value633.peel.i)
  %cond1183.i = icmp eq i32 %list_len614.i, 1
  br i1 %cond1183.i, label %print_tuple_single_comma638.i, label %print_list_body617.i

print_dict564.i:                                  ; preds = %print_after392.i
  %putchar1123.i = tail call i32 @putchar(i32 123)
  %puts1125.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.111)
  br label %print_after566.i

print_number565.i:                                ; preds = %print_after392.i
  %print_number_call681.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %list_value548.i)
  br label %print_after566.i

print_after566.i:                                 ; preds = %print_tuple_close639.i, %print_list_after590.i, %print_false578.i, %print_true577.i, %print_number565.i, %print_dict564.i, %print_after392.i
  %list_value_base717.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr718.i = getelementptr inbounds double, ptr %list_value_base717.i, i64 44
  %list_tag_base720.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr721.i = getelementptr inbounds i32, ptr %list_tag_base720.i, i64 44
  %list_value722.i = load double, ptr %list_value_ptr718.i, align 8
  %list_tag723.i = load i32, ptr %list_tag_ptr721.i, align 4
  switch i32 %list_tag723.i, label %print_number739.i [
    i32 1, label %print_bool734.i
    i32 5, label %print_list736.i
    i32 7, label %print_tuple737.i
    i32 6, label %print_dict738.i
    i32 4, label %print_after740.i
  ]

print_true577.i:                                  ; preds = %print_bool560.i
  %puts1134.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.115)
  br label %print_after566.i

print_false578.i:                                 ; preds = %print_bool560.i
  %puts1133.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.114)
  br label %print_after566.i

print_list_body589.i:                             ; preds = %print_list_body589.lr.ph.i, %print_list_body589.i
  %storemerge11311159.i = phi i32 [ %print_list_next609.i, %print_list_body589.i ], [ 1, %print_list_body589.lr.ph.i ]
  %print_list_comma_call597.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base600.i = load ptr, ptr %list_value_base_slot599.i, align 8
  %12 = sext i32 %storemerge11311159.i to i64
  %list_value_ptr601.i = getelementptr inbounds double, ptr %list_value_base600.i, i64 %12
  %list_value605.i = load double, ptr %list_value_ptr601.i, align 8
  %print_inline_number_call607.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value605.i)
  %print_list_next609.i = add nuw i32 %storemerge11311159.i, 1
  %print_list_keep_going592.i = icmp ult i32 %print_list_next609.i, %list_len586.i
  br i1 %print_list_keep_going592.i, label %print_list_body589.i, label %print_list_after590.i, !llvm.loop !5

print_list_after590.i:                            ; preds = %print_list_body589.i, %print_list_body589.lr.ph.i, %print_list562.i
  %puts1132.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.113)
  br label %print_after566.i

print_list_body617.i:                             ; preds = %print_list_body617.lr.ph.i, %print_list_body617.i
  %storemerge11271157.i = phi i32 [ %print_list_next637.i, %print_list_body617.i ], [ 1, %print_list_body617.lr.ph.i ]
  %print_list_comma_call625.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base628.i = load ptr, ptr %list_value_base_slot627.i, align 8
  %13 = sext i32 %storemerge11271157.i to i64
  %list_value_ptr629.i = getelementptr inbounds double, ptr %list_value_base628.i, i64 %13
  %list_value633.i = load double, ptr %list_value_ptr629.i, align 8
  %print_inline_number_call635.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value633.i)
  %print_list_next637.i = add nuw i32 %storemerge11271157.i, 1
  %print_list_keep_going620.i = icmp ult i32 %print_list_next637.i, %list_len614.i
  br i1 %print_list_keep_going620.i, label %print_list_body617.i, label %print_tuple_close639.i, !llvm.loop !6

print_tuple_single_comma638.i:                    ; preds = %print_list_body617.lr.ph.i
  %putchar1128.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close639.i

print_tuple_close639.i:                           ; preds = %print_list_body617.i, %print_tuple_single_comma638.i, %print_tuple563.i
  %puts1129.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.112)
  br label %print_after566.i

print_bool734.i:                                  ; preds = %print_after566.i
  %bool_true750.i = fcmp ueq double %list_value722.i, 0.000000e+00
  br i1 %bool_true750.i, label %print_false752.i, label %print_true751.i

print_list736.i:                                  ; preds = %print_after566.i
  %putchar1142.i = tail call i32 @putchar(i32 91)
  %list_len_id758.i = fptoui double %list_value722.i to i32
  %14 = sext i32 %list_len_id758.i to i64
  %list_length_ptr759.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %14
  %list_len760.i = load i32, ptr %list_length_ptr759.i, align 4
  %print_list_keep_going7661162.not.i = icmp eq i32 %list_len760.i, 0
  br i1 %print_list_keep_going7661162.not.i, label %print_list_after764.i, label %print_list_body763.lr.ph.i

print_list_body763.lr.ph.i:                       ; preds = %print_list736.i
  %list_value_base_slot773.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %14
  %list_value_base774.peel.i = load ptr, ptr %list_value_base_slot773.i, align 8
  %list_value779.peel.i = load double, ptr %list_value_base774.peel.i, align 8
  %print_inline_number_call781.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value779.peel.i)
  %print_list_keep_going766.peel.not.i = icmp eq i32 %list_len760.i, 1
  br i1 %print_list_keep_going766.peel.not.i, label %print_list_after764.i, label %print_list_body763.i

print_tuple737.i:                                 ; preds = %print_after566.i
  %putchar1138.i = tail call i32 @putchar(i32 40)
  %list_len_id786.i = fptoui double %list_value722.i to i32
  %15 = sext i32 %list_len_id786.i to i64
  %list_length_ptr787.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %15
  %list_len788.i = load i32, ptr %list_length_ptr787.i, align 4
  %cond1184.i = icmp eq i32 %list_len788.i, 0
  br i1 %cond1184.i, label %print_tuple_close813.i, label %print_list_body791.lr.ph.i

print_list_body791.lr.ph.i:                       ; preds = %print_tuple737.i
  %list_value_base_slot801.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %15
  %list_value_base802.peel.i = load ptr, ptr %list_value_base_slot801.i, align 8
  %list_value807.peel.i = load double, ptr %list_value_base802.peel.i, align 8
  %print_inline_number_call809.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value807.peel.i)
  %cond1185.i = icmp eq i32 %list_len788.i, 1
  br i1 %cond1185.i, label %print_tuple_single_comma812.i, label %print_list_body791.i

print_dict738.i:                                  ; preds = %print_after566.i
  %putchar1135.i = tail call i32 @putchar(i32 123)
  %puts1137.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.111)
  br label %print_after740.i

print_number739.i:                                ; preds = %print_after566.i
  %print_number_call855.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %list_value722.i)
  br label %print_after740.i

print_after740.i:                                 ; preds = %print_tuple_close813.i, %print_list_after764.i, %print_false752.i, %print_true751.i, %print_number739.i, %print_dict738.i, %print_after566.i
  %list_len880.i = load i32, ptr %list_length_ptr.i, align 4
  %list_sum_keep_going1166.not.i = icmp eq i32 %list_len880.i, 0
  br i1 %list_sum_keep_going1166.not.i, label %py_main.exit, label %list_sum_body.lr.ph.i

list_sum_body.lr.ph.i:                            ; preds = %print_after740.i
  %list_value_base884.i = load ptr, ptr %list_value_base_slot.i, align 8
  %xtraiter = and i32 %list_len880.i, 3
  %16 = icmp ult i32 %list_len880.i, 4
  br i1 %16, label %py_main.exit.loopexit.unr-lcssa, label %list_sum_body.lr.ph.i.new

list_sum_body.lr.ph.i.new:                        ; preds = %list_sum_body.lr.ph.i
  %unroll_iter = and i32 %list_len880.i, -4
  br label %list_sum_body.i

print_true751.i:                                  ; preds = %print_bool734.i
  %puts1146.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.115)
  br label %print_after740.i

print_false752.i:                                 ; preds = %print_bool734.i
  %puts1145.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.114)
  br label %print_after740.i

print_list_body763.i:                             ; preds = %print_list_body763.lr.ph.i, %print_list_body763.i
  %storemerge11431163.i = phi i32 [ %print_list_next783.i, %print_list_body763.i ], [ 1, %print_list_body763.lr.ph.i ]
  %print_list_comma_call771.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base774.i = load ptr, ptr %list_value_base_slot773.i, align 8
  %17 = sext i32 %storemerge11431163.i to i64
  %list_value_ptr775.i = getelementptr inbounds double, ptr %list_value_base774.i, i64 %17
  %list_value779.i = load double, ptr %list_value_ptr775.i, align 8
  %print_inline_number_call781.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value779.i)
  %print_list_next783.i = add nuw i32 %storemerge11431163.i, 1
  %print_list_keep_going766.i = icmp ult i32 %print_list_next783.i, %list_len760.i
  br i1 %print_list_keep_going766.i, label %print_list_body763.i, label %print_list_after764.i, !llvm.loop !7

print_list_after764.i:                            ; preds = %print_list_body763.i, %print_list_body763.lr.ph.i, %print_list736.i
  %puts1144.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.113)
  br label %print_after740.i

print_list_body791.i:                             ; preds = %print_list_body791.lr.ph.i, %print_list_body791.i
  %storemerge11391161.i = phi i32 [ %print_list_next811.i, %print_list_body791.i ], [ 1, %print_list_body791.lr.ph.i ]
  %print_list_comma_call799.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base802.i = load ptr, ptr %list_value_base_slot801.i, align 8
  %18 = sext i32 %storemerge11391161.i to i64
  %list_value_ptr803.i = getelementptr inbounds double, ptr %list_value_base802.i, i64 %18
  %list_value807.i = load double, ptr %list_value_ptr803.i, align 8
  %print_inline_number_call809.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value807.i)
  %print_list_next811.i = add nuw i32 %storemerge11391161.i, 1
  %print_list_keep_going794.i = icmp ult i32 %print_list_next811.i, %list_len788.i
  br i1 %print_list_keep_going794.i, label %print_list_body791.i, label %print_tuple_close813.i, !llvm.loop !8

print_tuple_single_comma812.i:                    ; preds = %print_list_body791.lr.ph.i
  %putchar1140.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close813.i

print_tuple_close813.i:                           ; preds = %print_list_body791.i, %print_tuple_single_comma812.i, %print_tuple737.i
  %puts1141.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.112)
  br label %print_after740.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i.new
  %list_sum_next89211641168.i = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %list_sum_next892.i.3, %list_sum_body.i ]
  %list_sum_next11651167.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i.new ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %niter = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %niter.next.3, %list_sum_body.i ]
  %19 = sext i32 %list_sum_next89211641168.i to i64
  %list_value_ptr885.i = getelementptr inbounds double, ptr %list_value_base884.i, i64 %19
  %list_value889.i = load double, ptr %list_value_ptr885.i, align 8
  %list_sum_next.i = fadd double %list_sum_next11651167.i, %list_value889.i
  %list_sum_next892.i = or disjoint i32 %list_sum_next89211641168.i, 1
  %20 = sext i32 %list_sum_next892.i to i64
  %list_value_ptr885.i.1 = getelementptr inbounds double, ptr %list_value_base884.i, i64 %20
  %list_value889.i.1 = load double, ptr %list_value_ptr885.i.1, align 8
  %list_sum_next.i.1 = fadd double %list_sum_next.i, %list_value889.i.1
  %list_sum_next892.i.1 = or disjoint i32 %list_sum_next89211641168.i, 2
  %21 = sext i32 %list_sum_next892.i.1 to i64
  %list_value_ptr885.i.2 = getelementptr inbounds double, ptr %list_value_base884.i, i64 %21
  %list_value889.i.2 = load double, ptr %list_value_ptr885.i.2, align 8
  %list_sum_next.i.2 = fadd double %list_sum_next.i.1, %list_value889.i.2
  %list_sum_next892.i.2 = or disjoint i32 %list_sum_next89211641168.i, 3
  %22 = sext i32 %list_sum_next892.i.2 to i64
  %list_value_ptr885.i.3 = getelementptr inbounds double, ptr %list_value_base884.i, i64 %22
  %list_value889.i.3 = load double, ptr %list_value_ptr885.i.3, align 8
  %list_sum_next.i.3 = fadd double %list_sum_next.i.2, %list_value889.i.3
  %list_sum_next892.i.3 = add nuw i32 %list_sum_next89211641168.i, 4
  %niter.next.3 = add i32 %niter, 4
  %niter.ncmp.3.not = icmp eq i32 %niter.next.3, %unroll_iter
  br i1 %niter.ncmp.3.not, label %py_main.exit.loopexit.unr-lcssa, label %list_sum_body.i

py_main.exit.loopexit.unr-lcssa:                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next.i.lcssa.ph = phi double [ undef, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %list_sum_next89211641168.i.unr = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next892.i.3, %list_sum_body.i ]
  %list_sum_next11651167.i.unr = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %py_main.exit, label %list_sum_body.i.epil

list_sum_body.i.epil:                             ; preds = %py_main.exit.loopexit.unr-lcssa, %list_sum_body.i.epil
  %list_sum_next89211641168.i.epil = phi i32 [ %list_sum_next892.i.epil, %list_sum_body.i.epil ], [ %list_sum_next89211641168.i.unr, %py_main.exit.loopexit.unr-lcssa ]
  %list_sum_next11651167.i.epil = phi double [ %list_sum_next.i.epil, %list_sum_body.i.epil ], [ %list_sum_next11651167.i.unr, %py_main.exit.loopexit.unr-lcssa ]
  %epil.iter = phi i32 [ %epil.iter.next, %list_sum_body.i.epil ], [ 0, %py_main.exit.loopexit.unr-lcssa ]
  %23 = sext i32 %list_sum_next89211641168.i.epil to i64
  %list_value_ptr885.i.epil = getelementptr inbounds double, ptr %list_value_base884.i, i64 %23
  %list_value889.i.epil = load double, ptr %list_value_ptr885.i.epil, align 8
  %list_sum_next.i.epil = fadd double %list_sum_next11651167.i.epil, %list_value889.i.epil
  %list_sum_next892.i.epil = add nuw i32 %list_sum_next89211641168.i.epil, 1
  %epil.iter.next = add i32 %epil.iter, 1
  %epil.iter.cmp.not = icmp eq i32 %epil.iter.next, %xtraiter
  br i1 %epil.iter.cmp.not, label %py_main.exit, label %list_sum_body.i.epil, !llvm.loop !9

py_main.exit:                                     ; preds = %py_main.exit.loopexit.unr-lcssa, %list_sum_body.i.epil, %print_after740.i
  %list_sum_next1165.lcssa.i = phi double [ 0.000000e+00, %print_after740.i ], [ %list_sum_next.i.lcssa.ph, %py_main.exit.loopexit.unr-lcssa ], [ %list_sum_next.i.epil, %list_sum_body.i.epil ]
  %print_number_call1024.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %list_sum_next1165.lcssa.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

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
!9 = distinct !{!9, !10}
!10 = !{!"llvm.loop.unroll.disable"}
