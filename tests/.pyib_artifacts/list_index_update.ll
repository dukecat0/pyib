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
  %list_lengths.i = alloca [16 x i32], align 4
  %dict_key_values.i = alloca [16 x ptr], align 8
  %dict_values.i = alloca [16 x ptr], align 8
  %dict_lengths.i = alloca [16 x i32], align 4
  call void @llvm.lifetime.start.p0(i64 128, ptr nonnull %list_value_ptrs.i)
  call void @llvm.lifetime.start.p0(i64 64, ptr nonnull %list_lengths.i)
  call void @llvm.lifetime.start.p0(i64 128, ptr nonnull %dict_key_values.i)
  call void @llvm.lifetime.start.p0(i64 128, ptr nonnull %dict_values.i)
  call void @llvm.lifetime.start.p0(i64 64, ptr nonnull %dict_lengths.i)
  store i32 0, ptr %list_lengths.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  store ptr %list_values_alloc.i, ptr %list_value_ptrs.i, align 8
  %list_length_ptr5.i = getelementptr inbounds nuw i8, ptr %list_lengths.i, i64 4
  store i32 0, ptr %list_length_ptr5.i, align 4
  %list_values_alloc7.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc8.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot9.i = getelementptr inbounds nuw i8, ptr %list_value_ptrs.i, i64 8
  store ptr %list_values_alloc7.i, ptr %list_value_base_slot9.i, align 8
  store double 1.000000e+01, ptr %list_values_alloc7.i, align 8
  store i32 0, ptr %list_tags_alloc8.i, align 4
  store i32 1, ptr %list_length_ptr5.i, align 4
  %list_value_ptr41.i = getelementptr inbounds nuw i8, ptr %list_values_alloc7.i, i64 8
  %list_tag_ptr44.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc8.i, i64 4
  store double 2.000000e+01, ptr %list_value_ptr41.i, align 8
  store i32 0, ptr %list_tag_ptr44.i, align 4
  store i32 2, ptr %list_length_ptr5.i, align 4
  %list_value_ptr70.i = getelementptr inbounds nuw i8, ptr %list_values_alloc7.i, i64 16
  %list_tag_ptr73.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc8.i, i64 8
  store double 3.000000e+01, ptr %list_value_ptr70.i, align 8
  store i32 0, ptr %list_tag_ptr73.i, align 4
  store i32 3, ptr %list_length_ptr5.i, align 4
  %list_value_ptr99.i = getelementptr inbounds nuw i8, ptr %list_values_alloc7.i, i64 24
  %list_tag_ptr102.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc8.i, i64 12
  store double 4.000000e+01, ptr %list_value_ptr99.i, align 8
  store i32 0, ptr %list_tag_ptr102.i, align 4
  store i32 4, ptr %list_length_ptr5.i, align 4
  %list_value.i = load double, ptr %list_values_alloc7.i, align 8
  %list_tag.i = load i32, ptr %list_tags_alloc8.i, align 4
  store double %list_value.i, ptr %list_values_alloc.i, align 8
  store i32 %list_tag.i, ptr %list_tags_alloc.i, align 4
  %list_value.1.i = load double, ptr %list_value_ptr41.i, align 8
  %list_tag.1.i = load i32, ptr %list_tag_ptr44.i, align 4
  %list_value_ptr148.1.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr151.1.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  store double %list_value.1.i, ptr %list_value_ptr148.1.i, align 8
  store i32 %list_tag.1.i, ptr %list_tag_ptr151.1.i, align 4
  %list_value.2.i = load double, ptr %list_value_ptr70.i, align 8
  %list_tag.2.i = load i32, ptr %list_tag_ptr73.i, align 4
  %list_value_ptr148.2.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_tag_ptr151.2.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 8
  store double %list_value.2.i, ptr %list_value_ptr148.2.i, align 8
  store i32 %list_tag.2.i, ptr %list_tag_ptr151.2.i, align 4
  %list_value.3.i = load double, ptr %list_value_ptr99.i, align 8
  %list_tag.3.i = load i32, ptr %list_tag_ptr102.i, align 4
  %list_value_ptr148.3.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_tag_ptr151.3.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 12
  store double %list_value.3.i, ptr %list_value_ptr148.3.i, align 8
  store i32 %list_tag.3.i, ptr %list_tag_ptr151.3.i, align 4
  store i32 4, ptr %list_lengths.i, align 4
  store ptr %list_values_alloc.i, ptr %list_value_ptrs.i, align 8
  %list_value190.i = load double, ptr %list_values_alloc.i, align 8
  %list_tag191.i = load i32, ptr %list_tags_alloc.i, align 4
  switch i32 %list_tag191.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 6, label %print_dict.i
    i32 4, label %print_after.i
  ]

print_bool.i:                                     ; preds = %entry
  %bool_true.i = fcmp ueq double %list_value190.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_list.i:                                     ; preds = %entry
  %putchar779.i = tail call i32 @putchar(i32 91)
  %list_len_id202.i = fptoui double %list_value190.i to i32
  %0 = sext i32 %list_len_id202.i to i64
  %list_length_ptr203.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %0
  %list_len204.i = load i32, ptr %list_length_ptr203.i, align 4
  %print_list_keep_going819.not.i = icmp eq i32 %list_len204.i, 0
  br i1 %print_list_keep_going819.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot207.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %0
  %list_value_base208.peel.i = load ptr, ptr %list_value_base_slot207.i, align 8
  %list_value213.peel.i = load double, ptr %list_value_base208.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value213.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len204.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_dict.i:                                     ; preds = %entry
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id.i = fptoui double %list_value190.i to i32
  %1 = sext i32 %dict_len_id.i to i64
  %dict_length_ptr.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %1
  %dict_len.i = load i32, ptr %dict_length_ptr.i, align 4
  %print_dict_keep_going817.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %print_dict_keep_going817.not.i, label %print_dict_after.i, label %print_dict_body.lr.ph.i

print_dict_body.lr.ph.i:                          ; preds = %print_dict.i
  %dict_key_values_slot.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %1
  %dict_values_slot.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %1
  %dict_key_values_base.peel.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base.peel.i, align 8
  %dict_values_base.peel.i = load ptr, ptr %dict_values_slot.i, align 8
  %print_dict_value216.peel.i = load double, ptr %dict_values_base.peel.i, align 8
  %print_inline_number_call217.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call218.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value216.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_number.i:                                   ; preds = %entry
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value190.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_dict_after.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %entry
  %list_value_ptr255.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_tag_ptr258.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 8
  %list_value259.i = load double, ptr %list_value_ptr255.i, align 8
  %list_tag260.i = load i32, ptr %list_tag_ptr258.i, align 4
  switch i32 %list_tag260.i, label %print_number275.i [
    i32 1, label %print_bool271.i
    i32 5, label %print_list273.i
    i32 6, label %print_dict274.i
    i32 4, label %print_after276.i
  ]

print_true.i:                                     ; preds = %print_bool.i
  %puts783.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts782.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge780820.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %2 = sext i32 %storemerge780820.i to i64
  %list_value_ptr209.i = getelementptr inbounds double, ptr %list_value_base208.peel.i, i64 %2
  %list_value213.i = load double, ptr %list_value_ptr209.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value213.i)
  %print_list_next.i = add nuw i32 %storemerge780820.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len204.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts781.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_body.lr.ph.i, %print_dict_body.i
  %storemerge778818.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_body.lr.ph.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %3 = sext i32 %storemerge778818.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.peel.i, i64 %3
  %print_dict_key.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.peel.i, i64 %3
  %print_dict_value216.i = load double, ptr %dict_value_ptr.i, align 8
  %print_inline_number_call217.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call218.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value216.i)
  %print_dict_next.i = add nuw i32 %storemerge778818.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !2

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_body.lr.ph.i, %print_dict.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after.i

print_bool271.i:                                  ; preds = %print_after.i
  %bool_true284.i = fcmp ueq double %list_value259.i, 0.000000e+00
  br i1 %bool_true284.i, label %print_false286.i, label %print_true285.i

print_list273.i:                                  ; preds = %print_after.i
  %putchar787.i = tail call i32 @putchar(i32 91)
  %list_len_id292.i = fptoui double %list_value259.i to i32
  %4 = sext i32 %list_len_id292.i to i64
  %list_length_ptr293.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %4
  %list_len294.i = load i32, ptr %list_length_ptr293.i, align 4
  %print_list_keep_going300823.not.i = icmp eq i32 %list_len294.i, 0
  br i1 %print_list_keep_going300823.not.i, label %print_list_after298.i, label %print_list_body297.lr.ph.i

print_list_body297.lr.ph.i:                       ; preds = %print_list273.i
  %list_value_base_slot307.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %4
  %list_value_base308.peel.i = load ptr, ptr %list_value_base_slot307.i, align 8
  %list_value313.peel.i = load double, ptr %list_value_base308.peel.i, align 8
  %print_inline_number_call315.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value313.peel.i)
  %print_list_keep_going300.peel.not.i = icmp eq i32 %list_len294.i, 1
  br i1 %print_list_keep_going300.peel.not.i, label %print_list_after298.i, label %print_list_body297.i

print_dict274.i:                                  ; preds = %print_after.i
  %putchar784.i = tail call i32 @putchar(i32 123)
  %dict_len_id320.i = fptoui double %list_value259.i to i32
  %5 = sext i32 %dict_len_id320.i to i64
  %dict_length_ptr321.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %5
  %dict_len322.i = load i32, ptr %dict_length_ptr321.i, align 4
  %print_dict_keep_going329821.not.i = icmp eq i32 %dict_len322.i, 0
  br i1 %print_dict_keep_going329821.not.i, label %print_dict_after327.i, label %print_dict_body326.lr.ph.i

print_dict_body326.lr.ph.i:                       ; preds = %print_dict274.i
  %dict_key_values_slot335.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %5
  %dict_values_slot343.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %5
  %dict_key_values_base336.peel.i = load ptr, ptr %dict_key_values_slot335.i, align 8
  %print_dict_key338.peel.i = load double, ptr %dict_key_values_base336.peel.i, align 8
  %dict_values_base344.peel.i = load ptr, ptr %dict_values_slot343.i, align 8
  %print_dict_value346.peel.i = load double, ptr %dict_values_base344.peel.i, align 8
  %print_inline_number_call351.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key338.peel.i)
  %print_dict_colon352.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call353.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value346.peel.i)
  %print_dict_keep_going329.peel.not.i = icmp eq i32 %dict_len322.i, 1
  br i1 %print_dict_keep_going329.peel.not.i, label %print_dict_after327.i, label %print_dict_body326.i

print_number275.i:                                ; preds = %print_after.i
  %print_number_call357.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value259.i)
  br label %print_after276.i

print_after276.i:                                 ; preds = %print_dict_after327.i, %print_list_after298.i, %print_false286.i, %print_true285.i, %print_number275.i, %print_after.i
  %list_value_ptr403.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr406.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  store double 9.900000e+01, ptr %list_value_ptr403.i, align 8
  store i32 0, ptr %list_tag_ptr406.i, align 4
  %list_value437.i = load double, ptr %list_values_alloc.i, align 8
  %list_value473.i = load double, ptr %list_value_ptr403.i, align 8
  %fadd.i = fadd double %list_value437.i, %list_value473.i
  store double %fadd.i, ptr %list_value_ptr148.3.i, align 8
  store i32 0, ptr %list_tag_ptr151.3.i, align 4
  br label %for64_yield.i

print_true285.i:                                  ; preds = %print_bool271.i
  %puts791.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after276.i

print_false286.i:                                 ; preds = %print_bool271.i
  %puts790.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after276.i

print_list_body297.i:                             ; preds = %print_list_body297.lr.ph.i, %print_list_body297.i
  %storemerge788824.i = phi i32 [ %print_list_next317.i, %print_list_body297.i ], [ 1, %print_list_body297.lr.ph.i ]
  %print_list_comma_call305.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %6 = sext i32 %storemerge788824.i to i64
  %list_value_ptr309.i = getelementptr inbounds double, ptr %list_value_base308.peel.i, i64 %6
  %list_value313.i = load double, ptr %list_value_ptr309.i, align 8
  %print_inline_number_call315.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value313.i)
  %print_list_next317.i = add nuw i32 %storemerge788824.i, 1
  %print_list_keep_going300.i = icmp ult i32 %print_list_next317.i, %list_len294.i
  br i1 %print_list_keep_going300.i, label %print_list_body297.i, label %print_list_after298.i, !llvm.loop !3

print_list_after298.i:                            ; preds = %print_list_body297.i, %print_list_body297.lr.ph.i, %print_list273.i
  %puts789.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after276.i

print_dict_body326.i:                             ; preds = %print_dict_body326.lr.ph.i, %print_dict_body326.i
  %storemerge785822.i = phi i32 [ %print_dict_next355.i, %print_dict_body326.i ], [ 1, %print_dict_body326.lr.ph.i ]
  %print_dict_comma_call334.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %7 = sext i32 %storemerge785822.i to i64
  %dict_key_value_ptr337.i = getelementptr inbounds double, ptr %dict_key_values_base336.peel.i, i64 %7
  %print_dict_key338.i = load double, ptr %dict_key_value_ptr337.i, align 8
  %dict_value_ptr345.i = getelementptr inbounds double, ptr %dict_values_base344.peel.i, i64 %7
  %print_dict_value346.i = load double, ptr %dict_value_ptr345.i, align 8
  %print_inline_number_call351.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key338.i)
  %print_dict_colon352.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call353.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value346.i)
  %print_dict_next355.i = add nuw i32 %storemerge785822.i, 1
  %print_dict_keep_going329.i = icmp ult i32 %print_dict_next355.i, %dict_len322.i
  br i1 %print_dict_keep_going329.i, label %print_dict_body326.i, label %print_dict_after327.i, !llvm.loop !4

print_dict_after327.i:                            ; preds = %print_dict_body326.i, %print_dict_body326.lr.ph.i, %print_dict274.i
  %puts786.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after276.i

for64_yield.i:                                    ; preds = %print_after276.i, %print_after596.i
  %iter_next829831.i.int = phi i32 [ 0, %print_after276.i ], [ %iter_next.i.int, %print_after596.i ]
  %iter_next.i.int = add nuw nsw i32 %iter_next829831.i.int, 1
  %8 = zext nneg i32 %iter_next829831.i.int to i64
  %list_value_ptr563.i = getelementptr inbounds nuw double, ptr %list_values_alloc.i, i64 %8
  %list_tag_ptr566.i = getelementptr inbounds nuw i32, ptr %list_tags_alloc.i, i64 %8
  %list_value567.i = load double, ptr %list_value_ptr563.i, align 8
  %list_tag568.i = load i32, ptr %list_tag_ptr566.i, align 4
  switch i32 %list_tag568.i, label %print_number595.i [
    i32 1, label %print_bool591.i
    i32 5, label %print_list593.i
    i32 6, label %print_dict594.i
    i32 4, label %print_after596.i
  ]

print_bool591.i:                                  ; preds = %for64_yield.i
  %bool_true604.i = fcmp ueq double %list_value567.i, 0.000000e+00
  br i1 %bool_true604.i, label %print_false606.i, label %print_true605.i

print_list593.i:                                  ; preds = %for64_yield.i
  %putchar798.i = tail call i32 @putchar(i32 91)
  %list_len_id612.i = fptoui double %list_value567.i to i32
  %9 = sext i32 %list_len_id612.i to i64
  %list_length_ptr613.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %9
  %list_len614.i = load i32, ptr %list_length_ptr613.i, align 4
  %print_list_keep_going620827.not.i = icmp eq i32 %list_len614.i, 0
  br i1 %print_list_keep_going620827.not.i, label %print_list_after618.i, label %print_list_body617.lr.ph.i

print_list_body617.lr.ph.i:                       ; preds = %print_list593.i
  %list_value_base_slot627.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %9
  %list_value_base628.peel.i = load ptr, ptr %list_value_base_slot627.i, align 8
  %list_value633.peel.i = load double, ptr %list_value_base628.peel.i, align 8
  %print_inline_number_call635.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value633.peel.i)
  %print_list_keep_going620.peel.not.i = icmp eq i32 %list_len614.i, 1
  br i1 %print_list_keep_going620.peel.not.i, label %print_list_after618.i, label %print_list_body617.i

print_dict594.i:                                  ; preds = %for64_yield.i
  %putchar795.i = tail call i32 @putchar(i32 123)
  %dict_len_id640.i = fptoui double %list_value567.i to i32
  %10 = sext i32 %dict_len_id640.i to i64
  %dict_length_ptr641.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %10
  %dict_len642.i = load i32, ptr %dict_length_ptr641.i, align 4
  %print_dict_keep_going649825.not.i = icmp eq i32 %dict_len642.i, 0
  br i1 %print_dict_keep_going649825.not.i, label %print_dict_after647.i, label %print_dict_body646.lr.ph.i

print_dict_body646.lr.ph.i:                       ; preds = %print_dict594.i
  %dict_key_values_slot655.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %10
  %dict_values_slot663.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %10
  %dict_key_values_base656.peel.i = load ptr, ptr %dict_key_values_slot655.i, align 8
  %print_dict_key658.peel.i = load double, ptr %dict_key_values_base656.peel.i, align 8
  %dict_values_base664.peel.i = load ptr, ptr %dict_values_slot663.i, align 8
  %print_dict_value666.peel.i = load double, ptr %dict_values_base664.peel.i, align 8
  %print_inline_number_call671.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key658.peel.i)
  %print_dict_colon672.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call673.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value666.peel.i)
  %print_dict_keep_going649.peel.not.i = icmp eq i32 %dict_len642.i, 1
  br i1 %print_dict_keep_going649.peel.not.i, label %print_dict_after647.i, label %print_dict_body646.i

print_number595.i:                                ; preds = %for64_yield.i
  %print_number_call677.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value567.i)
  br label %print_after596.i

print_after596.i:                                 ; preds = %print_dict_after647.i, %print_list_after618.i, %print_false606.i, %print_true605.i, %print_number595.i, %for64_yield.i
  %iter_has_next.i = icmp samesign ult i32 %iter_next829831.i.int, 3
  br i1 %iter_has_next.i, label %for64_yield.i, label %py_main.exit

print_true605.i:                                  ; preds = %print_bool591.i
  %puts802.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after596.i

print_false606.i:                                 ; preds = %print_bool591.i
  %puts801.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after596.i

print_list_body617.i:                             ; preds = %print_list_body617.lr.ph.i, %print_list_body617.i
  %storemerge799828.i = phi i32 [ %print_list_next637.i, %print_list_body617.i ], [ 1, %print_list_body617.lr.ph.i ]
  %print_list_comma_call625.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %11 = sext i32 %storemerge799828.i to i64
  %list_value_ptr629.i = getelementptr inbounds double, ptr %list_value_base628.peel.i, i64 %11
  %list_value633.i = load double, ptr %list_value_ptr629.i, align 8
  %print_inline_number_call635.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value633.i)
  %print_list_next637.i = add nuw i32 %storemerge799828.i, 1
  %print_list_keep_going620.i = icmp ult i32 %print_list_next637.i, %list_len614.i
  br i1 %print_list_keep_going620.i, label %print_list_body617.i, label %print_list_after618.i, !llvm.loop !5

print_list_after618.i:                            ; preds = %print_list_body617.i, %print_list_body617.lr.ph.i, %print_list593.i
  %puts800.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after596.i

print_dict_body646.i:                             ; preds = %print_dict_body646.lr.ph.i, %print_dict_body646.i
  %storemerge796826.i = phi i32 [ %print_dict_next675.i, %print_dict_body646.i ], [ 1, %print_dict_body646.lr.ph.i ]
  %print_dict_comma_call654.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %12 = sext i32 %storemerge796826.i to i64
  %dict_key_value_ptr657.i = getelementptr inbounds double, ptr %dict_key_values_base656.peel.i, i64 %12
  %print_dict_key658.i = load double, ptr %dict_key_value_ptr657.i, align 8
  %dict_value_ptr665.i = getelementptr inbounds double, ptr %dict_values_base664.peel.i, i64 %12
  %print_dict_value666.i = load double, ptr %dict_value_ptr665.i, align 8
  %print_inline_number_call671.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key658.i)
  %print_dict_colon672.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call673.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value666.i)
  %print_dict_next675.i = add nuw i32 %storemerge796826.i, 1
  %print_dict_keep_going649.i = icmp ult i32 %print_dict_next675.i, %dict_len642.i
  br i1 %print_dict_keep_going649.i, label %print_dict_body646.i, label %print_dict_after647.i, !llvm.loop !6

print_dict_after647.i:                            ; preds = %print_dict_body646.i, %print_dict_body646.lr.ph.i, %print_dict594.i
  %puts797.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after596.i

py_main.exit:                                     ; preds = %print_after596.i
  %list_value_base700.i = load ptr, ptr %list_value_ptrs.i, align 8
  tail call void @free(ptr %list_value_base700.i)
  tail call void @free(ptr %list_tags_alloc.i)
  %list_value_base700.1.i = load ptr, ptr %list_value_base_slot9.i, align 8
  tail call void @free(ptr %list_value_base700.1.i)
  tail call void @free(ptr %list_tags_alloc8.i)
  call void @llvm.lifetime.end.p0(i64 128, ptr nonnull %list_value_ptrs.i)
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
