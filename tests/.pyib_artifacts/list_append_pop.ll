; ModuleID = 'pyib'
source_filename = "pyib"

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
  store double 1.000000e+00, ptr %list_values_alloc.i, align 8
  store i32 0, ptr %list_tags_alloc.i, align 4
  store i32 1, ptr %list_lengths.i, align 4
  %list_value_ptr106.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr109.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  store double 2.000000e+00, ptr %list_value_ptr106.i, align 8
  store i32 0, ptr %list_tag_ptr109.i, align 4
  store i32 2, ptr %list_lengths.i, align 4
  %list_value_ptr177.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_tag_ptr180.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 8
  store double 3.000000e+00, ptr %list_value_ptr177.i, align 8
  store i32 0, ptr %list_tag_ptr180.i, align 4
  store i32 3, ptr %list_lengths.i, align 4
  %putchar.i = tail call i32 @putchar(i32 91)
  %list_value.i = load double, ptr %list_values_alloc.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value.i)
  %print_list_comma_call.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value.1.i = load double, ptr %list_value_ptr106.i, align 8
  %print_inline_number_call.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value.1.i)
  %print_list_comma_call.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value.2.i = load double, ptr %list_value_ptr177.i, align 8
  %print_inline_number_call.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value.2.i)
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.47)
  %list_value258.i = load double, ptr %list_value_ptr177.i, align 8
  %list_tag259.i = load i32, ptr %list_tag_ptr180.i, align 4
  store i32 2, ptr %list_lengths.i, align 4
  switch i32 %list_tag259.i, label %print_number286.i [
    i32 1, label %print_bool282.i
    i32 5, label %print_list284.i
    i32 6, label %print_dict285.i
    i32 4, label %py_main.exit
  ]

print_bool282.i:                                  ; preds = %entry
  %bool_true295.i = fcmp ueq double %list_value258.i, 0.000000e+00
  br i1 %bool_true295.i, label %print_false297.i, label %print_true296.i

print_list284.i:                                  ; preds = %entry
  %putchar840.i = tail call i32 @putchar(i32 91)
  %list_len_id303.i = fptoui double %list_value258.i to i32
  %0 = sext i32 %list_len_id303.i to i64
  %list_length_ptr304.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %0
  %list_len305.i = load i32, ptr %list_length_ptr304.i, align 4
  %print_list_keep_going311859.not.i = icmp eq i32 %list_len305.i, 0
  br i1 %print_list_keep_going311859.not.i, label %print_list_after309.i, label %print_list_body308.lr.ph.i

print_list_body308.lr.ph.i:                       ; preds = %print_list284.i
  %list_value_base_slot318.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %0
  %list_value_base319.peel.i = load ptr, ptr %list_value_base_slot318.i, align 8
  %list_value324.peel.i = load double, ptr %list_value_base319.peel.i, align 8
  %print_inline_number_call326.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value324.peel.i)
  %print_list_keep_going311.peel.not.i = icmp eq i32 %list_len305.i, 1
  br i1 %print_list_keep_going311.peel.not.i, label %print_list_after309.i, label %print_list_body308.i

print_dict285.i:                                  ; preds = %entry
  %putchar837.i = tail call i32 @putchar(i32 123)
  %dict_len_id331.i = fptoui double %list_value258.i to i32
  %1 = sext i32 %dict_len_id331.i to i64
  %dict_length_ptr332.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %1
  %dict_len333.i = load i32, ptr %dict_length_ptr332.i, align 4
  %print_dict_keep_going340857.not.i = icmp eq i32 %dict_len333.i, 0
  br i1 %print_dict_keep_going340857.not.i, label %print_dict_after338.i, label %print_dict_body337.lr.ph.i

print_dict_body337.lr.ph.i:                       ; preds = %print_dict285.i
  %dict_key_values_slot346.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %1
  %dict_values_slot354.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %1
  %dict_key_values_base347.peel.i = load ptr, ptr %dict_key_values_slot346.i, align 8
  %print_dict_key349.peel.i = load double, ptr %dict_key_values_base347.peel.i, align 8
  %dict_values_base355.peel.i = load ptr, ptr %dict_values_slot354.i, align 8
  %print_dict_value357.peel.i = load double, ptr %dict_values_base355.peel.i, align 8
  %print_inline_number_call362.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %print_dict_key349.peel.i)
  %print_dict_colon363.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.12)
  %print_inline_number_call364.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %print_dict_value357.peel.i)
  %print_dict_keep_going340.peel.not.i = icmp eq i32 %dict_len333.i, 1
  br i1 %print_dict_keep_going340.peel.not.i, label %print_dict_after338.i, label %print_dict_body337.i

print_number286.i:                                ; preds = %entry
  %print_number_call368.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.15, double %list_value258.i)
  br label %py_main.exit

print_true296.i:                                  ; preds = %print_bool282.i
  %puts844.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.45)
  br label %py_main.exit

print_false297.i:                                 ; preds = %print_bool282.i
  %puts843.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.44)
  br label %py_main.exit

print_list_body308.i:                             ; preds = %print_list_body308.lr.ph.i, %print_list_body308.i
  %storemerge841860.i = phi i32 [ %print_list_next328.i, %print_list_body308.i ], [ 1, %print_list_body308.lr.ph.i ]
  %print_list_comma_call316.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %2 = sext i32 %storemerge841860.i to i64
  %list_value_ptr320.i = getelementptr inbounds double, ptr %list_value_base319.peel.i, i64 %2
  %list_value324.i = load double, ptr %list_value_ptr320.i, align 8
  %print_inline_number_call326.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value324.i)
  %print_list_next328.i = add nuw i32 %storemerge841860.i, 1
  %print_list_keep_going311.i = icmp ult i32 %print_list_next328.i, %list_len305.i
  br i1 %print_list_keep_going311.i, label %print_list_body308.i, label %print_list_after309.i, !llvm.loop !0

print_list_after309.i:                            ; preds = %print_list_body308.i, %print_list_body308.lr.ph.i, %print_list284.i
  %puts842.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.47)
  br label %py_main.exit

print_dict_body337.i:                             ; preds = %print_dict_body337.lr.ph.i, %print_dict_body337.i
  %storemerge838858.i = phi i32 [ %print_dict_next366.i, %print_dict_body337.i ], [ 1, %print_dict_body337.lr.ph.i ]
  %print_dict_comma_call345.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %3 = sext i32 %storemerge838858.i to i64
  %dict_key_value_ptr348.i = getelementptr inbounds double, ptr %dict_key_values_base347.peel.i, i64 %3
  %print_dict_key349.i = load double, ptr %dict_key_value_ptr348.i, align 8
  %dict_value_ptr356.i = getelementptr inbounds double, ptr %dict_values_base355.peel.i, i64 %3
  %print_dict_value357.i = load double, ptr %dict_value_ptr356.i, align 8
  %print_inline_number_call362.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %print_dict_key349.i)
  %print_dict_colon363.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.12)
  %print_inline_number_call364.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %print_dict_value357.i)
  %print_dict_next366.i = add nuw i32 %storemerge838858.i, 1
  %print_dict_keep_going340.i = icmp ult i32 %print_dict_next366.i, %dict_len333.i
  br i1 %print_dict_keep_going340.i, label %print_dict_body337.i, label %print_dict_after338.i, !llvm.loop !2

print_dict_after338.i:                            ; preds = %print_dict_body337.i, %print_dict_body337.lr.ph.i, %print_dict285.i
  %puts839.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.42)
  br label %py_main.exit

py_main.exit:                                     ; preds = %entry, %print_number286.i, %print_true296.i, %print_false297.i, %print_list_after309.i, %print_dict_after338.i
  %putchar845.i = tail call i32 @putchar(i32 91)
  %list_value433.i = load double, ptr %list_values_alloc.i, align 8
  %print_inline_number_call435.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value433.i)
  %print_list_comma_call425.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value433.1.i = load double, ptr %list_value_ptr106.i, align 8
  %print_inline_number_call435.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value433.1.i)
  %puts847.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.47)
  %list_value_base543.i = load ptr, ptr %list_value_ptrs.i, align 8
  %list_value_ptr544.i = getelementptr inbounds nuw i8, ptr %list_value_base543.i, i64 16
  store double 7.000000e+00, ptr %list_value_ptr544.i, align 8
  store i32 0, ptr %list_tag_ptr180.i, align 4
  store i32 3, ptr %list_lengths.i, align 4
  %list_value_ptr615.i = getelementptr inbounds nuw i8, ptr %list_value_base543.i, i64 24
  %list_tag_ptr618.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 12
  store double 8.000000e+00, ptr %list_value_ptr615.i, align 8
  store i32 0, ptr %list_tag_ptr618.i, align 4
  store i32 4, ptr %list_lengths.i, align 4
  %putchar848.i = tail call i32 @putchar(i32 91)
  %list_value684.i = load double, ptr %list_value_base543.i, align 8
  %print_inline_number_call686.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value684.i)
  %print_list_comma_call676.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_ptr680.1.i = getelementptr inbounds nuw i8, ptr %list_value_base543.i, i64 8
  %list_value684.1.i = load double, ptr %list_value_ptr680.1.i, align 8
  %print_inline_number_call686.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value684.1.i)
  %print_list_comma_call676.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value684.2.i = load double, ptr %list_value_ptr544.i, align 8
  %print_inline_number_call686.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value684.2.i)
  %print_list_comma_call676.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value684.3.i = load double, ptr %list_value_ptr615.i, align 8
  %print_inline_number_call686.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value684.3.i)
  %puts850.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.47)
  tail call void @free(ptr %list_value_base543.i)
  tail call void @free(ptr %list_tags_alloc.i)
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
