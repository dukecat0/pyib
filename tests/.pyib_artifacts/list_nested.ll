; ModuleID = 'pyib'
source_filename = "pyib"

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

; Function Attrs: mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite)
declare void @free(ptr allocptr nocapture noundef) local_unnamed_addr #1

define noundef i32 @main() local_unnamed_addr {
entry:
  %list_value_ptrs.i = alloca [16 x ptr], align 8
  %list_tag_ptrs.i = alloca [16 x ptr], align 8
  %list_lengths.i = alloca [16 x i32], align 4
  %dict_key_values.i = alloca [16 x ptr], align 8
  %dict_values.i = alloca [16 x ptr], align 8
  %dict_lengths.i = alloca [16 x i32], align 4
  call void @llvm.lifetime.start.p0(i64 128, ptr nonnull %list_value_ptrs.i)
  call void @llvm.lifetime.start.p0(i64 128, ptr nonnull %list_tag_ptrs.i)
  call void @llvm.lifetime.start.p0(i64 64, ptr nonnull %list_lengths.i)
  call void @llvm.lifetime.start.p0(i64 128, ptr nonnull %dict_key_values.i)
  call void @llvm.lifetime.start.p0(i64 128, ptr nonnull %dict_values.i)
  call void @llvm.lifetime.start.p0(i64 64, ptr nonnull %dict_lengths.i)
  store i32 0, ptr %list_lengths.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  store ptr %list_values_alloc.i, ptr %list_value_ptrs.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_ptrs.i, align 8
  store double 1.000000e+00, ptr %list_values_alloc.i, align 8
  store i32 0, ptr %list_tags_alloc.i, align 4
  store i32 1, ptr %list_lengths.i, align 4
  %list_value_ptr44.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr47.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  store double 2.000000e+00, ptr %list_value_ptr44.i, align 8
  store i32 0, ptr %list_tag_ptr47.i, align 4
  store i32 2, ptr %list_lengths.i, align 4
  %list_length_ptr75.i = getelementptr inbounds nuw i8, ptr %list_lengths.i, i64 4
  store i32 0, ptr %list_length_ptr75.i, align 4
  %list_values_alloc77.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc78.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot79.i = getelementptr inbounds nuw i8, ptr %list_value_ptrs.i, i64 8
  %list_tag_base_slot80.i = getelementptr inbounds nuw i8, ptr %list_tag_ptrs.i, i64 8
  store ptr %list_values_alloc77.i, ptr %list_value_base_slot79.i, align 8
  store ptr %list_tags_alloc78.i, ptr %list_tag_base_slot80.i, align 8
  store double 3.000000e+00, ptr %list_values_alloc77.i, align 8
  store i32 0, ptr %list_tags_alloc78.i, align 4
  store i32 1, ptr %list_length_ptr75.i, align 4
  %list_value_ptr135.i = getelementptr inbounds nuw i8, ptr %list_values_alloc77.i, i64 8
  %list_tag_ptr138.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc78.i, i64 4
  store double 4.000000e+00, ptr %list_value_ptr135.i, align 8
  store i32 0, ptr %list_tag_ptr138.i, align 4
  store i32 2, ptr %list_length_ptr75.i, align 4
  %list_length_ptr166.i = getelementptr inbounds nuw i8, ptr %list_lengths.i, i64 8
  store i32 0, ptr %list_length_ptr166.i, align 4
  %list_values_alloc168.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc169.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot170.i = getelementptr inbounds nuw i8, ptr %list_value_ptrs.i, i64 16
  %list_tag_base_slot171.i = getelementptr inbounds nuw i8, ptr %list_tag_ptrs.i, i64 16
  store ptr %list_values_alloc168.i, ptr %list_value_base_slot170.i, align 8
  store ptr %list_tags_alloc169.i, ptr %list_tag_base_slot171.i, align 8
  store double 5.000000e+00, ptr %list_values_alloc168.i, align 8
  store i32 0, ptr %list_tags_alloc169.i, align 4
  store i32 1, ptr %list_length_ptr166.i, align 4
  %list_value_ptr226.i = getelementptr inbounds nuw i8, ptr %list_values_alloc168.i, i64 8
  %list_tag_ptr229.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc169.i, i64 4
  store double 6.000000e+00, ptr %list_value_ptr226.i, align 8
  store i32 0, ptr %list_tag_ptr229.i, align 4
  store i32 2, ptr %list_length_ptr166.i, align 4
  %list_length_ptr255.i = getelementptr inbounds nuw i8, ptr %list_lengths.i, i64 12
  store i32 0, ptr %list_length_ptr255.i, align 4
  %list_values_alloc257.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc258.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot259.i = getelementptr inbounds nuw i8, ptr %list_value_ptrs.i, i64 24
  %list_tag_base_slot260.i = getelementptr inbounds nuw i8, ptr %list_tag_ptrs.i, i64 24
  store ptr %list_values_alloc257.i, ptr %list_value_base_slot259.i, align 8
  store ptr %list_tags_alloc258.i, ptr %list_tag_base_slot260.i, align 8
  store double 0.000000e+00, ptr %list_values_alloc257.i, align 8
  store i32 5, ptr %list_tags_alloc258.i, align 4
  store i32 1, ptr %list_length_ptr255.i, align 4
  %list_value_ptr315.i = getelementptr inbounds nuw i8, ptr %list_values_alloc257.i, i64 8
  %list_tag_ptr318.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc258.i, i64 4
  store double 1.000000e+00, ptr %list_value_ptr315.i, align 8
  store i32 5, ptr %list_tag_ptr318.i, align 4
  store i32 2, ptr %list_length_ptr255.i, align 4
  %list_value_ptr344.i = getelementptr inbounds nuw i8, ptr %list_values_alloc257.i, i64 16
  %list_tag_ptr347.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc258.i, i64 8
  store double 2.000000e+00, ptr %list_value_ptr344.i, align 8
  store i32 5, ptr %list_tag_ptr347.i, align 4
  store i32 3, ptr %list_length_ptr255.i, align 4
  %list_value.i = load double, ptr %list_values_alloc257.i, align 8
  %list_load_id406.i = fptoui double %list_value.i to i32
  %0 = sext i32 %list_load_id406.i to i64
  %list_value_base_slot407.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %0
  %list_value_base408.i = load ptr, ptr %list_value_base_slot407.i, align 8
  %list_value_ptr409.i = getelementptr inbounds nuw i8, ptr %list_value_base408.i, i64 8
  %list_tag_base_slot410.i = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs.i, i64 0, i64 %0
  %list_tag_base411.i = load ptr, ptr %list_tag_base_slot410.i, align 8
  %list_tag_ptr412.i = getelementptr inbounds nuw i8, ptr %list_tag_base411.i, i64 4
  %list_value413.i = load double, ptr %list_value_ptr409.i, align 8
  %list_tag414.i = load i32, ptr %list_tag_ptr412.i, align 4
  switch i32 %list_tag414.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 6, label %print_dict.i
    i32 4, label %print_after.i
  ]

print_bool.i:                                     ; preds = %entry
  %bool_true.i = fcmp ueq double %list_value413.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_list.i:                                     ; preds = %entry
  %putchar1133.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %list_value413.i to i32
  %1 = sext i32 %list_len_id.i to i64
  %list_length_ptr425.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %1
  %list_len426.i = load i32, ptr %list_length_ptr425.i, align 4
  %print_list_keep_going1163.not.i = icmp eq i32 %list_len426.i, 0
  br i1 %print_list_keep_going1163.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot429.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %1
  %list_value_base430.peel.i = load ptr, ptr %list_value_base_slot429.i, align 8
  %list_value435.peel.i = load double, ptr %list_value_base430.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value435.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len426.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_dict.i:                                     ; preds = %entry
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id.i = fptoui double %list_value413.i to i32
  %2 = sext i32 %dict_len_id.i to i64
  %dict_length_ptr.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %2
  %dict_len.i = load i32, ptr %dict_length_ptr.i, align 4
  %print_dict_keep_going1161.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %print_dict_keep_going1161.not.i, label %print_dict_after.i, label %print_dict_body.lr.ph.i

print_dict_body.lr.ph.i:                          ; preds = %print_dict.i
  %dict_key_values_slot.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %2
  %dict_values_slot.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %2
  %dict_key_values_base.peel.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base.peel.i, align 8
  %dict_values_base.peel.i = load ptr, ptr %dict_values_slot.i, align 8
  %print_dict_value438.peel.i = load double, ptr %dict_values_base.peel.i, align 8
  %print_inline_number_call439.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call440.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value438.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_number.i:                                   ; preds = %entry
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value413.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_dict_after.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %entry
  %list_value481.i = load double, ptr %list_value_ptr344.i, align 8
  %list_load_id504.i = fptoui double %list_value481.i to i32
  %3 = sext i32 %list_load_id504.i to i64
  %list_value_base_slot505.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %3
  %list_value_base506.i = load ptr, ptr %list_value_base_slot505.i, align 8
  %list_tag_base_slot508.i = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs.i, i64 0, i64 %3
  %list_tag_base509.i = load ptr, ptr %list_tag_base_slot508.i, align 8
  %list_value511.i = load double, ptr %list_value_base506.i, align 8
  %list_tag512.i = load i32, ptr %list_tag_base509.i, align 4
  switch i32 %list_tag512.i, label %print_number527.i [
    i32 1, label %print_bool523.i
    i32 5, label %print_list525.i
    i32 6, label %print_dict526.i
    i32 4, label %print_after528.i
  ]

print_true.i:                                     ; preds = %print_bool.i
  %puts1137.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts1136.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge11341164.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %4 = sext i32 %storemerge11341164.i to i64
  %list_value_ptr431.i = getelementptr inbounds double, ptr %list_value_base430.peel.i, i64 %4
  %list_value435.i = load double, ptr %list_value_ptr431.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value435.i)
  %print_list_next.i = add nuw i32 %storemerge11341164.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len426.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts1135.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_body.lr.ph.i, %print_dict_body.i
  %storemerge1162.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_body.lr.ph.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %5 = sext i32 %storemerge1162.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.peel.i, i64 %5
  %print_dict_key.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.peel.i, i64 %5
  %print_dict_value438.i = load double, ptr %dict_value_ptr.i, align 8
  %print_inline_number_call439.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call440.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value438.i)
  %print_dict_next.i = add nuw i32 %storemerge1162.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !2

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_body.lr.ph.i, %print_dict.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after.i

print_bool523.i:                                  ; preds = %print_after.i
  %bool_true536.i = fcmp ueq double %list_value511.i, 0.000000e+00
  br i1 %bool_true536.i, label %print_false538.i, label %print_true537.i

print_list525.i:                                  ; preds = %print_after.i
  %putchar1141.i = tail call i32 @putchar(i32 91)
  %list_len_id544.i = fptoui double %list_value511.i to i32
  %6 = sext i32 %list_len_id544.i to i64
  %list_length_ptr545.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %6
  %list_len546.i = load i32, ptr %list_length_ptr545.i, align 4
  %print_list_keep_going5521167.not.i = icmp eq i32 %list_len546.i, 0
  br i1 %print_list_keep_going5521167.not.i, label %print_list_after550.i, label %print_list_body549.lr.ph.i

print_list_body549.lr.ph.i:                       ; preds = %print_list525.i
  %list_value_base_slot559.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %6
  %list_value_base560.peel.i = load ptr, ptr %list_value_base_slot559.i, align 8
  %list_value565.peel.i = load double, ptr %list_value_base560.peel.i, align 8
  %print_inline_number_call567.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value565.peel.i)
  %print_list_keep_going552.peel.not.i = icmp eq i32 %list_len546.i, 1
  br i1 %print_list_keep_going552.peel.not.i, label %print_list_after550.i, label %print_list_body549.i

print_dict526.i:                                  ; preds = %print_after.i
  %putchar1138.i = tail call i32 @putchar(i32 123)
  %dict_len_id572.i = fptoui double %list_value511.i to i32
  %7 = sext i32 %dict_len_id572.i to i64
  %dict_length_ptr573.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %7
  %dict_len574.i = load i32, ptr %dict_length_ptr573.i, align 4
  %print_dict_keep_going5811165.not.i = icmp eq i32 %dict_len574.i, 0
  br i1 %print_dict_keep_going5811165.not.i, label %print_dict_after579.i, label %print_dict_body578.lr.ph.i

print_dict_body578.lr.ph.i:                       ; preds = %print_dict526.i
  %dict_key_values_slot587.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %7
  %dict_values_slot595.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %7
  %dict_key_values_base588.peel.i = load ptr, ptr %dict_key_values_slot587.i, align 8
  %print_dict_key590.peel.i = load double, ptr %dict_key_values_base588.peel.i, align 8
  %dict_values_base596.peel.i = load ptr, ptr %dict_values_slot595.i, align 8
  %print_dict_value598.peel.i = load double, ptr %dict_values_base596.peel.i, align 8
  %print_inline_number_call603.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key590.peel.i)
  %print_dict_colon604.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call605.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value598.peel.i)
  %print_dict_keep_going581.peel.not.i = icmp eq i32 %dict_len574.i, 1
  br i1 %print_dict_keep_going581.peel.not.i, label %print_dict_after579.i, label %print_dict_body578.i

print_number527.i:                                ; preds = %print_after.i
  %print_number_call609.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value511.i)
  br label %print_after528.i

print_after528.i:                                 ; preds = %print_dict_after579.i, %print_list_after550.i, %print_false538.i, %print_true537.i, %print_number527.i, %print_after.i
  %list_length_ptr622.i = getelementptr inbounds nuw i8, ptr %list_lengths.i, i64 16
  store i32 0, ptr %list_length_ptr622.i, align 4
  %list_values_alloc624.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc625.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot626.i = getelementptr inbounds nuw i8, ptr %list_value_ptrs.i, i64 32
  %list_tag_base_slot627.i = getelementptr inbounds nuw i8, ptr %list_tag_ptrs.i, i64 32
  store ptr %list_values_alloc624.i, ptr %list_value_base_slot626.i, align 8
  store ptr %list_tags_alloc625.i, ptr %list_tag_base_slot627.i, align 8
  %list_value_base670.i = load ptr, ptr %list_value_base_slot259.i, align 8
  %list_value675.i = load double, ptr %list_value_base670.i, align 8
  %list_load_id726.i = fptoui double %list_value675.i to i32
  %8 = sext i32 %list_load_id726.i to i64
  %list_value_base_slot727.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %8
  %list_value_base728.i = load ptr, ptr %list_value_base_slot727.i, align 8
  %list_value733.i = load double, ptr %list_value_base728.i, align 8
  %list_value_ptr765.i = getelementptr inbounds nuw i8, ptr %list_value_base728.i, i64 8
  %list_value769.i = load double, ptr %list_value_ptr765.i, align 8
  %fadd.i = fadd double %list_value733.i, %list_value769.i
  store double %fadd.i, ptr %list_values_alloc624.i, align 8
  store i32 0, ptr %list_tags_alloc625.i, align 4
  %list_value_ptr671.1.i = getelementptr inbounds nuw i8, ptr %list_value_base670.i, i64 8
  %list_value675.1.i = load double, ptr %list_value_ptr671.1.i, align 8
  %list_load_id726.1.i = fptoui double %list_value675.1.i to i32
  %9 = sext i32 %list_load_id726.1.i to i64
  %list_value_base_slot727.1.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %9
  %list_value_base728.1.i = load ptr, ptr %list_value_base_slot727.1.i, align 8
  %list_value733.1.i = load double, ptr %list_value_base728.1.i, align 8
  %list_value_ptr765.1.i = getelementptr inbounds nuw i8, ptr %list_value_base728.1.i, i64 8
  %list_value769.1.i = load double, ptr %list_value_ptr765.1.i, align 8
  %fadd.1.i = fadd double %list_value733.1.i, %list_value769.1.i
  %list_value_ptr827.1.i = getelementptr inbounds nuw i8, ptr %list_values_alloc624.i, i64 8
  %list_tag_ptr830.1.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc625.i, i64 4
  store double %fadd.1.i, ptr %list_value_ptr827.1.i, align 8
  store i32 0, ptr %list_tag_ptr830.1.i, align 4
  %list_value_ptr671.2.i = getelementptr inbounds nuw i8, ptr %list_value_base670.i, i64 16
  %list_value675.2.i = load double, ptr %list_value_ptr671.2.i, align 8
  %list_load_id726.2.i = fptoui double %list_value675.2.i to i32
  %10 = sext i32 %list_load_id726.2.i to i64
  %list_value_base_slot727.2.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %10
  %list_value_base728.2.i = load ptr, ptr %list_value_base_slot727.2.i, align 8
  %list_value733.2.i = load double, ptr %list_value_base728.2.i, align 8
  %list_value_ptr765.2.i = getelementptr inbounds nuw i8, ptr %list_value_base728.2.i, i64 8
  %list_value769.2.i = load double, ptr %list_value_ptr765.2.i, align 8
  %fadd.2.i = fadd double %list_value733.2.i, %list_value769.2.i
  %list_value_ptr827.2.i = getelementptr inbounds nuw i8, ptr %list_values_alloc624.i, i64 16
  %list_tag_ptr830.2.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc625.i, i64 8
  store double %fadd.2.i, ptr %list_value_ptr827.2.i, align 8
  store i32 0, ptr %list_tag_ptr830.2.i, align 4
  store i32 3, ptr %list_length_ptr622.i, align 4
  store ptr %list_tags_alloc625.i, ptr %list_tag_base_slot627.i, align 8
  %list_value_base887.i = load ptr, ptr %list_value_base_slot626.i, align 8
  br label %for94_yield.i

print_true537.i:                                  ; preds = %print_bool523.i
  %puts1145.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after528.i

print_false538.i:                                 ; preds = %print_bool523.i
  %puts1144.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after528.i

print_list_body549.i:                             ; preds = %print_list_body549.lr.ph.i, %print_list_body549.i
  %storemerge11421168.i = phi i32 [ %print_list_next569.i, %print_list_body549.i ], [ 1, %print_list_body549.lr.ph.i ]
  %print_list_comma_call557.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %11 = sext i32 %storemerge11421168.i to i64
  %list_value_ptr561.i = getelementptr inbounds double, ptr %list_value_base560.peel.i, i64 %11
  %list_value565.i = load double, ptr %list_value_ptr561.i, align 8
  %print_inline_number_call567.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value565.i)
  %print_list_next569.i = add nuw i32 %storemerge11421168.i, 1
  %print_list_keep_going552.i = icmp ult i32 %print_list_next569.i, %list_len546.i
  br i1 %print_list_keep_going552.i, label %print_list_body549.i, label %print_list_after550.i, !llvm.loop !3

print_list_after550.i:                            ; preds = %print_list_body549.i, %print_list_body549.lr.ph.i, %print_list525.i
  %puts1143.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after528.i

print_dict_body578.i:                             ; preds = %print_dict_body578.lr.ph.i, %print_dict_body578.i
  %storemerge11391166.i = phi i32 [ %print_dict_next607.i, %print_dict_body578.i ], [ 1, %print_dict_body578.lr.ph.i ]
  %print_dict_comma_call586.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %12 = sext i32 %storemerge11391166.i to i64
  %dict_key_value_ptr589.i = getelementptr inbounds double, ptr %dict_key_values_base588.peel.i, i64 %12
  %print_dict_key590.i = load double, ptr %dict_key_value_ptr589.i, align 8
  %dict_value_ptr597.i = getelementptr inbounds double, ptr %dict_values_base596.peel.i, i64 %12
  %print_dict_value598.i = load double, ptr %dict_value_ptr597.i, align 8
  %print_inline_number_call603.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key590.i)
  %print_dict_colon604.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call605.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value598.i)
  %print_dict_next607.i = add nuw i32 %storemerge11391166.i, 1
  %print_dict_keep_going581.i = icmp ult i32 %print_dict_next607.i, %dict_len574.i
  br i1 %print_dict_keep_going581.i, label %print_dict_body578.i, label %print_dict_after579.i, !llvm.loop !4

print_dict_after579.i:                            ; preds = %print_dict_body578.i, %print_dict_body578.lr.ph.i, %print_dict526.i
  %puts1140.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after528.i

for94_yield.i:                                    ; preds = %print_after923.i, %print_after528.i
  %iter_next87311901192.i.int = phi i32 [ 0, %print_after528.i ], [ %iter_next873.i.int, %print_after923.i ]
  %iter_next873.i.int = add nuw nsw i32 %iter_next87311901192.i.int, 1
  %13 = zext nneg i32 %iter_next87311901192.i.int to i64
  %list_value_ptr888.i = getelementptr inbounds nuw double, ptr %list_value_base887.i, i64 %13
  %list_tag_ptr891.i = getelementptr inbounds nuw i32, ptr %list_tags_alloc625.i, i64 %13
  %list_value892.i = load double, ptr %list_value_ptr888.i, align 8
  %list_tag893.i = load i32, ptr %list_tag_ptr891.i, align 4
  switch i32 %list_tag893.i, label %print_number922.i [
    i32 1, label %print_bool918.i
    i32 5, label %print_list920.i
    i32 6, label %print_dict921.i
    i32 4, label %print_after923.i
  ]

print_bool918.i:                                  ; preds = %for94_yield.i
  %bool_true931.i = fcmp ueq double %list_value892.i, 0.000000e+00
  br i1 %bool_true931.i, label %print_false933.i, label %print_true932.i

print_list920.i:                                  ; preds = %for94_yield.i
  %putchar1152.i = tail call i32 @putchar(i32 91)
  %list_len_id939.i = fptoui double %list_value892.i to i32
  %14 = sext i32 %list_len_id939.i to i64
  %list_length_ptr940.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %14
  %list_len941.i = load i32, ptr %list_length_ptr940.i, align 4
  %print_list_keep_going9471188.not.i = icmp eq i32 %list_len941.i, 0
  br i1 %print_list_keep_going9471188.not.i, label %print_list_after945.i, label %print_list_body944.lr.ph.i

print_list_body944.lr.ph.i:                       ; preds = %print_list920.i
  %list_value_base_slot954.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %14
  %list_value_base955.peel.i = load ptr, ptr %list_value_base_slot954.i, align 8
  %list_value960.peel.i = load double, ptr %list_value_base955.peel.i, align 8
  %print_inline_number_call962.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value960.peel.i)
  %print_list_keep_going947.peel.not.i = icmp eq i32 %list_len941.i, 1
  br i1 %print_list_keep_going947.peel.not.i, label %print_list_after945.i, label %print_list_body944.i

print_dict921.i:                                  ; preds = %for94_yield.i
  %putchar1149.i = tail call i32 @putchar(i32 123)
  %dict_len_id967.i = fptoui double %list_value892.i to i32
  %15 = sext i32 %dict_len_id967.i to i64
  %dict_length_ptr968.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %15
  %dict_len969.i = load i32, ptr %dict_length_ptr968.i, align 4
  %print_dict_keep_going9761186.not.i = icmp eq i32 %dict_len969.i, 0
  br i1 %print_dict_keep_going9761186.not.i, label %print_dict_after974.i, label %print_dict_body973.lr.ph.i

print_dict_body973.lr.ph.i:                       ; preds = %print_dict921.i
  %dict_key_values_slot982.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %15
  %dict_values_slot990.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %15
  %dict_key_values_base983.peel.i = load ptr, ptr %dict_key_values_slot982.i, align 8
  %print_dict_key985.peel.i = load double, ptr %dict_key_values_base983.peel.i, align 8
  %dict_values_base991.peel.i = load ptr, ptr %dict_values_slot990.i, align 8
  %print_dict_value993.peel.i = load double, ptr %dict_values_base991.peel.i, align 8
  %print_inline_number_call998.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key985.peel.i)
  %print_dict_colon999.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call1000.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value993.peel.i)
  %print_dict_keep_going976.peel.not.i = icmp eq i32 %dict_len969.i, 1
  br i1 %print_dict_keep_going976.peel.not.i, label %print_dict_after974.i, label %print_dict_body973.i

print_number922.i:                                ; preds = %for94_yield.i
  %print_number_call1004.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value892.i)
  br label %print_after923.i

print_after923.i:                                 ; preds = %print_dict_after974.i, %print_list_after945.i, %print_false933.i, %print_true932.i, %print_number922.i, %for94_yield.i
  %iter_has_next872.i = icmp samesign ult i32 %iter_next87311901192.i.int, 2
  br i1 %iter_has_next872.i, label %for94_yield.i, label %py_main.exit

print_true932.i:                                  ; preds = %print_bool918.i
  %puts1156.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after923.i

print_false933.i:                                 ; preds = %print_bool918.i
  %puts1155.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after923.i

print_list_body944.i:                             ; preds = %print_list_body944.lr.ph.i, %print_list_body944.i
  %storemerge11531189.i = phi i32 [ %print_list_next964.i, %print_list_body944.i ], [ 1, %print_list_body944.lr.ph.i ]
  %print_list_comma_call952.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %16 = sext i32 %storemerge11531189.i to i64
  %list_value_ptr956.i = getelementptr inbounds double, ptr %list_value_base955.peel.i, i64 %16
  %list_value960.i = load double, ptr %list_value_ptr956.i, align 8
  %print_inline_number_call962.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value960.i)
  %print_list_next964.i = add nuw i32 %storemerge11531189.i, 1
  %print_list_keep_going947.i = icmp ult i32 %print_list_next964.i, %list_len941.i
  br i1 %print_list_keep_going947.i, label %print_list_body944.i, label %print_list_after945.i, !llvm.loop !5

print_list_after945.i:                            ; preds = %print_list_body944.i, %print_list_body944.lr.ph.i, %print_list920.i
  %puts1154.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after923.i

print_dict_body973.i:                             ; preds = %print_dict_body973.lr.ph.i, %print_dict_body973.i
  %storemerge11501187.i = phi i32 [ %print_dict_next1002.i, %print_dict_body973.i ], [ 1, %print_dict_body973.lr.ph.i ]
  %print_dict_comma_call981.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %17 = sext i32 %storemerge11501187.i to i64
  %dict_key_value_ptr984.i = getelementptr inbounds double, ptr %dict_key_values_base983.peel.i, i64 %17
  %print_dict_key985.i = load double, ptr %dict_key_value_ptr984.i, align 8
  %dict_value_ptr992.i = getelementptr inbounds double, ptr %dict_values_base991.peel.i, i64 %17
  %print_dict_value993.i = load double, ptr %dict_value_ptr992.i, align 8
  %print_inline_number_call998.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key985.i)
  %print_dict_colon999.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call1000.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value993.i)
  %print_dict_next1002.i = add nuw i32 %storemerge11501187.i, 1
  %print_dict_keep_going976.i = icmp ult i32 %print_dict_next1002.i, %dict_len969.i
  br i1 %print_dict_keep_going976.i, label %print_dict_body973.i, label %print_dict_after974.i, !llvm.loop !6

print_dict_after974.i:                            ; preds = %print_dict_body973.i, %print_dict_body973.lr.ph.i, %print_dict921.i
  %puts1151.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after923.i

py_main.exit:                                     ; preds = %print_after923.i
  %list_value_base1027.i = load ptr, ptr %list_value_ptrs.i, align 8
  %list_tag_base1029.i = load ptr, ptr %list_tag_ptrs.i, align 8
  tail call void @free(ptr %list_value_base1027.i)
  tail call void @free(ptr %list_tag_base1029.i)
  %list_value_base1027.1.i = load ptr, ptr %list_value_base_slot79.i, align 8
  %list_tag_base1029.1.i = load ptr, ptr %list_tag_base_slot80.i, align 8
  tail call void @free(ptr %list_value_base1027.1.i)
  tail call void @free(ptr %list_tag_base1029.1.i)
  %list_value_base1027.2.i = load ptr, ptr %list_value_base_slot170.i, align 8
  %list_tag_base1029.2.i = load ptr, ptr %list_tag_base_slot171.i, align 8
  tail call void @free(ptr %list_value_base1027.2.i)
  tail call void @free(ptr %list_tag_base1029.2.i)
  %list_value_base1027.3.i = load ptr, ptr %list_value_base_slot259.i, align 8
  %list_tag_base1029.3.i = load ptr, ptr %list_tag_base_slot260.i, align 8
  tail call void @free(ptr %list_value_base1027.3.i)
  tail call void @free(ptr %list_tag_base1029.3.i)
  %list_value_base1027.4.i = load ptr, ptr %list_value_base_slot626.i, align 8
  tail call void @free(ptr %list_value_base1027.4.i)
  tail call void @free(ptr %list_tags_alloc625.i)
  call void @llvm.lifetime.end.p0(i64 128, ptr nonnull %list_value_ptrs.i)
  call void @llvm.lifetime.end.p0(i64 128, ptr nonnull %list_tag_ptrs.i)
  call void @llvm.lifetime.end.p0(i64 64, ptr nonnull %list_lengths.i)
  call void @llvm.lifetime.end.p0(i64 128, ptr nonnull %dict_key_values.i)
  call void @llvm.lifetime.end.p0(i64 128, ptr nonnull %dict_values.i)
  call void @llvm.lifetime.end.p0(i64 64, ptr nonnull %dict_lengths.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr nocapture) #2

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr nocapture) #2

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
