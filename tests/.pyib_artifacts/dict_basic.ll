; ModuleID = 'pyib'
source_filename = "pyib"

@dict_comma.102 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.104 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.105 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.107 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.138 = private unnamed_addr constant [2 x i8] c"b\00", align 1
@str.139 = private unnamed_addr constant [2 x i8] c"a\00", align 1
@str.140 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.141 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.142 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.143 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  %list_value_ptr37.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr40.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  store double 2.000000e+00, ptr %list_value_ptr37.i, align 8
  store i32 0, ptr %list_tag_ptr40.i, align 4
  store i32 2, ptr %list_lengths.i, align 4
  store i32 0, ptr %dict_lengths.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values.i, align 8
  store ptr %dict_values_alloc.i, ptr %dict_values.i, align 8
  %list_value.i = load double, ptr %list_values_alloc.i, align 8
  %list_tag.i = load i32, ptr %list_tags_alloc.i, align 4
  store double %list_value.i, ptr %dict_key_values_alloc.i, align 8
  store i32 %list_tag.i, ptr %dict_key_tags_alloc.i, align 4
  store double 1.000000e+01, ptr %dict_values_alloc.i, align 8
  store i32 0, ptr %dict_value_tags_alloc.i, align 4
  store i32 1, ptr %dict_lengths.i, align 4
  %list_value100.i = load double, ptr %list_value_ptr37.i, align 8
  %list_tag101.i = load i32, ptr %list_tag_ptr40.i, align 4
  %dict_key_value118.i = load double, ptr %dict_key_values_alloc.i, align 8
  %dict_key_tag122.i = load i32, ptr %dict_key_tags_alloc.i, align 4
  %value_tag_eq123.i = icmp ne i32 %dict_key_tag122.i, %list_tag101.i
  %value_eq124.i = fcmp une double %dict_key_value118.i, %list_value100.i
  %runtime_eq125.not.i = or i1 %value_eq124.i, %value_tag_eq123.i
  %0 = zext i1 %runtime_eq125.not.i to i64
  %dict_key_value_ptr155.i = getelementptr inbounds nuw double, ptr %dict_key_values_alloc.i, i64 %0
  store double %list_value100.i, ptr %dict_key_value_ptr155.i, align 8
  %dict_key_tag_ptr158.i = getelementptr inbounds nuw i32, ptr %dict_key_tags_alloc.i, i64 %0
  store i32 %list_tag101.i, ptr %dict_key_tag_ptr158.i, align 4
  %dict_value_ptr161.i = getelementptr inbounds nuw double, ptr %dict_values_alloc.i, i64 %0
  store double 2.000000e+01, ptr %dict_value_ptr161.i, align 8
  %dict_value_tag_ptr164.i = getelementptr inbounds nuw i32, ptr %dict_value_tags_alloc.i, i64 %0
  store i32 0, ptr %dict_value_tag_ptr164.i, align 4
  %dict_next_len166.i = select i1 %runtime_eq125.not.i, i32 2, i32 1
  store i32 %dict_next_len166.i, ptr %dict_lengths.i, align 4
  %dict_key_value212.i = load double, ptr %dict_key_values_alloc.i, align 8
  %dict_key_tag216.i = load i32, ptr %dict_key_tags_alloc.i, align 4
  %value_tag_eq217.i = icmp ne i32 %dict_key_tag216.i, 0
  %value_eq218.i = fcmp une double %dict_key_value212.i, 1.000000e+00
  %runtime_eq219.i.not = or i1 %value_eq218.i, %value_tag_eq217.i
  %dict_find_next_result221.i = sext i1 %runtime_eq219.i.not to i32
  br i1 %runtime_eq125.not.i, label %dict_find_body202.i.1, label %dict_find_after203.i

dict_find_body202.i.1:                            ; preds = %entry
  %dict_key_value_ptr211.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_alloc.i, i64 8
  %dict_key_value212.i.1 = load double, ptr %dict_key_value_ptr211.i.1, align 8
  %dict_key_tag_ptr215.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 4
  %dict_key_tag216.i.1 = load i32, ptr %dict_key_tag_ptr215.i.1, align 4
  %value_tag_eq217.i.1 = icmp eq i32 %dict_key_tag216.i.1, 0
  %value_eq218.i.1 = fcmp oeq double %dict_key_value212.i.1, 1.000000e+00
  %runtime_eq219.i.1 = and i1 %value_eq218.i.1, %value_tag_eq217.i.1
  %dict_find_should_store220.i.1 = and i1 %runtime_eq219.i.not, %runtime_eq219.i.1
  %dict_find_next_result221.i.1 = select i1 %dict_find_should_store220.i.1, i32 1, i32 %dict_find_next_result221.i
  br label %dict_find_after203.i

dict_find_after203.i:                             ; preds = %dict_find_body202.i.1, %entry
  %dict_find_next_result221.i.lcssa = phi i32 [ %dict_find_next_result221.i, %entry ], [ %dict_find_next_result221.i.1, %dict_find_body202.i.1 ]
  %1 = sext i32 %dict_find_next_result221.i.lcssa to i64
  %dict_value_ptr227.i = getelementptr inbounds double, ptr %dict_values_alloc.i, i64 %1
  %dict_value_tag_ptr230.i = getelementptr inbounds i32, ptr %dict_value_tags_alloc.i, i64 %1
  %dict_value.i = load double, ptr %dict_value_ptr227.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr230.i, align 4
  switch i32 %dict_value_tag.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 6, label %print_dict.i
    i32 4, label %print_string.i
  ]

print_bool.i:                                     ; preds = %dict_find_after203.i
  %bool_true.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_string.i:                                   ; preds = %dict_find_after203.i
  %string_id.i = fptoui double %dict_value.i to i32
  switch i32 %string_id.i, label %dict_find_body312.i [
    i32 0, label %print_string_0.i
    i32 1, label %print_string_1.i
  ]

print_list.i:                                     ; preds = %dict_find_after203.i
  %putchar2222.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %dict_value.i to i32
  %2 = sext i32 %list_len_id.i to i64
  %list_length_ptr242.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %2
  %list_len243.i = load i32, ptr %list_length_ptr242.i, align 4
  %print_list_keep_going2303.not.i = icmp eq i32 %list_len243.i, 0
  br i1 %print_list_keep_going2303.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot246.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %2
  %list_value_base247.peel.i = load ptr, ptr %list_value_base_slot246.i, align 8
  %list_value252.peel.i = load double, ptr %list_value_base247.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value252.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len243.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_dict.i:                                     ; preds = %dict_find_after203.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id254.i = fptoui double %dict_value.i to i32
  %3 = sext i32 %dict_len_id254.i to i64
  %dict_length_ptr255.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %3
  %dict_len256.i = load i32, ptr %dict_length_ptr255.i, align 4
  %print_dict_keep_going2301.not.i = icmp eq i32 %dict_len256.i, 0
  br i1 %print_dict_keep_going2301.not.i, label %print_dict_after.i, label %print_dict_body.lr.ph.i

print_dict_body.lr.ph.i:                          ; preds = %print_dict.i
  %dict_key_values_slot258.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %3
  %dict_values_slot264.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %3
  %dict_key_values_base259.peel.i = load ptr, ptr %dict_key_values_slot258.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base259.peel.i, align 8
  %dict_values_base265.peel.i = load ptr, ptr %dict_values_slot264.i, align 8
  %print_dict_value267.peel.i = load double, ptr %dict_values_base265.peel.i, align 8
  %print_inline_number_call271.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call272.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value267.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len256.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_number.i:                                   ; preds = %dict_find_after203.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value.i)
  br label %dict_find_body312.i

print_true.i:                                     ; preds = %print_bool.i
  %puts2226.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %dict_find_body312.i

print_false.i:                                    ; preds = %print_bool.i
  %puts2225.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %dict_find_body312.i

print_string_0.i:                                 ; preds = %print_string.i
  %puts2220.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %dict_find_body312.i

print_string_1.i:                                 ; preds = %print_string.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %dict_find_body312.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge22232304.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %4 = sext i32 %storemerge22232304.i to i64
  %list_value_ptr248.i = getelementptr inbounds double, ptr %list_value_base247.peel.i, i64 %4
  %list_value252.i = load double, ptr %list_value_ptr248.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value252.i)
  %print_list_next.i = add nuw i32 %storemerge22232304.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len243.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts2224.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %dict_find_body312.i

print_dict_body.i:                                ; preds = %print_dict_body.lr.ph.i, %print_dict_body.i
  %storemerge2302.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_body.lr.ph.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %5 = sext i32 %storemerge2302.i to i64
  %dict_key_value_ptr260.i = getelementptr inbounds double, ptr %dict_key_values_base259.peel.i, i64 %5
  %print_dict_key.i = load double, ptr %dict_key_value_ptr260.i, align 8
  %dict_value_ptr266.i = getelementptr inbounds double, ptr %dict_values_base265.peel.i, i64 %5
  %print_dict_value267.i = load double, ptr %dict_value_ptr266.i, align 8
  %print_inline_number_call271.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call272.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value267.i)
  %print_dict_next.i = add nuw i32 %storemerge2302.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len256.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !2

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_body.lr.ph.i, %print_dict.i
  %puts2221.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %dict_find_body312.i

dict_find_body312.i:                              ; preds = %print_string.i, %print_number.i, %print_true.i, %print_false.i, %print_string_0.i, %print_string_1.i, %print_list_after.i, %print_dict_after.i
  %dict_key_value322.i = load double, ptr %dict_key_values_alloc.i, align 8
  %dict_key_tag326.i = load i32, ptr %dict_key_tags_alloc.i, align 4
  %value_tag_eq327.i = icmp ne i32 %dict_key_tag326.i, 0
  %value_eq328.i = fcmp une double %dict_key_value322.i, 2.000000e+00
  %runtime_eq329.i.not = or i1 %value_eq328.i, %value_tag_eq327.i
  %dict_find_next_result331.i = sext i1 %runtime_eq329.i.not to i32
  br i1 %runtime_eq125.not.i, label %dict_find_body312.i.1, label %dict_find_after313.i

dict_find_body312.i.1:                            ; preds = %dict_find_body312.i
  %dict_key_value_ptr321.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_alloc.i, i64 8
  %dict_key_value322.i.1 = load double, ptr %dict_key_value_ptr321.i.1, align 8
  %dict_key_tag_ptr325.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 4
  %dict_key_tag326.i.1 = load i32, ptr %dict_key_tag_ptr325.i.1, align 4
  %value_tag_eq327.i.1 = icmp eq i32 %dict_key_tag326.i.1, 0
  %value_eq328.i.1 = fcmp oeq double %dict_key_value322.i.1, 2.000000e+00
  %runtime_eq329.i.1 = and i1 %value_eq328.i.1, %value_tag_eq327.i.1
  %dict_find_should_store330.i.1 = and i1 %runtime_eq329.i.not, %runtime_eq329.i.1
  %dict_find_next_result331.i.1 = select i1 %dict_find_should_store330.i.1, i32 1, i32 %dict_find_next_result331.i
  br label %dict_find_after313.i

dict_find_after313.i:                             ; preds = %dict_find_body312.i.1, %dict_find_body312.i
  %dict_find_next_result331.i.lcssa = phi i32 [ %dict_find_next_result331.i, %dict_find_body312.i ], [ %dict_find_next_result331.i.1, %dict_find_body312.i.1 ]
  %6 = sext i32 %dict_find_next_result331.i.lcssa to i64
  %dict_value_ptr337.i = getelementptr inbounds double, ptr %dict_values_alloc.i, i64 %6
  %dict_value_tag_ptr340.i = getelementptr inbounds i32, ptr %dict_value_tags_alloc.i, i64 %6
  %dict_value341.i = load double, ptr %dict_value_ptr337.i, align 8
  %dict_value_tag342.i = load i32, ptr %dict_value_tag_ptr340.i, align 4
  switch i32 %dict_value_tag342.i, label %print_number357.i [
    i32 1, label %print_bool353.i
    i32 5, label %print_list355.i
    i32 6, label %print_dict356.i
    i32 4, label %print_string354.i
  ]

print_bool353.i:                                  ; preds = %dict_find_after313.i
  %bool_true366.i = fcmp ueq double %dict_value341.i, 0.000000e+00
  br i1 %bool_true366.i, label %print_false368.i, label %print_true367.i

print_string354.i:                                ; preds = %dict_find_after313.i
  %string_id371.i = fptoui double %dict_value341.i to i32
  switch i32 %string_id371.i, label %dict_find_body492.i [
    i32 0, label %print_string_0373.i
    i32 1, label %print_string_1374.i
  ]

print_list355.i:                                  ; preds = %dict_find_after313.i
  %putchar2232.i = tail call i32 @putchar(i32 91)
  %list_len_id378.i = fptoui double %dict_value341.i to i32
  %7 = sext i32 %list_len_id378.i to i64
  %list_length_ptr379.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %7
  %list_len380.i = load i32, ptr %list_length_ptr379.i, align 4
  %print_list_keep_going3862314.not.i = icmp eq i32 %list_len380.i, 0
  br i1 %print_list_keep_going3862314.not.i, label %print_list_after384.i, label %print_list_body383.lr.ph.i

print_list_body383.lr.ph.i:                       ; preds = %print_list355.i
  %list_value_base_slot393.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %7
  %list_value_base394.peel.i = load ptr, ptr %list_value_base_slot393.i, align 8
  %list_value399.peel.i = load double, ptr %list_value_base394.peel.i, align 8
  %print_inline_number_call401.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value399.peel.i)
  %print_list_keep_going386.peel.not.i = icmp eq i32 %list_len380.i, 1
  br i1 %print_list_keep_going386.peel.not.i, label %print_list_after384.i, label %print_list_body383.i

print_dict356.i:                                  ; preds = %dict_find_after313.i
  %putchar2229.i = tail call i32 @putchar(i32 123)
  %dict_len_id406.i = fptoui double %dict_value341.i to i32
  %8 = sext i32 %dict_len_id406.i to i64
  %dict_length_ptr407.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %8
  %dict_len408.i = load i32, ptr %dict_length_ptr407.i, align 4
  %print_dict_keep_going4152312.not.i = icmp eq i32 %dict_len408.i, 0
  br i1 %print_dict_keep_going4152312.not.i, label %print_dict_after413.i, label %print_dict_body412.lr.ph.i

print_dict_body412.lr.ph.i:                       ; preds = %print_dict356.i
  %dict_key_values_slot421.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %8
  %dict_values_slot429.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %8
  %dict_key_values_base422.peel.i = load ptr, ptr %dict_key_values_slot421.i, align 8
  %print_dict_key424.peel.i = load double, ptr %dict_key_values_base422.peel.i, align 8
  %dict_values_base430.peel.i = load ptr, ptr %dict_values_slot429.i, align 8
  %print_dict_value432.peel.i = load double, ptr %dict_values_base430.peel.i, align 8
  %print_inline_number_call437.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key424.peel.i)
  %print_dict_colon438.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call439.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value432.peel.i)
  %print_dict_keep_going415.peel.not.i = icmp eq i32 %dict_len408.i, 1
  br i1 %print_dict_keep_going415.peel.not.i, label %print_dict_after413.i, label %print_dict_body412.i

print_number357.i:                                ; preds = %dict_find_after313.i
  %print_number_call443.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value341.i)
  br label %dict_find_body492.i

print_true367.i:                                  ; preds = %print_bool353.i
  %puts2236.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %dict_find_body492.i

print_false368.i:                                 ; preds = %print_bool353.i
  %puts2235.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %dict_find_body492.i

print_string_0373.i:                              ; preds = %print_string354.i
  %puts2228.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %dict_find_body492.i

print_string_1374.i:                              ; preds = %print_string354.i
  %puts2227.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %dict_find_body492.i

print_list_body383.i:                             ; preds = %print_list_body383.lr.ph.i, %print_list_body383.i
  %storemerge22332315.i = phi i32 [ %print_list_next403.i, %print_list_body383.i ], [ 1, %print_list_body383.lr.ph.i ]
  %print_list_comma_call391.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %9 = sext i32 %storemerge22332315.i to i64
  %list_value_ptr395.i = getelementptr inbounds double, ptr %list_value_base394.peel.i, i64 %9
  %list_value399.i = load double, ptr %list_value_ptr395.i, align 8
  %print_inline_number_call401.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value399.i)
  %print_list_next403.i = add nuw i32 %storemerge22332315.i, 1
  %print_list_keep_going386.i = icmp ult i32 %print_list_next403.i, %list_len380.i
  br i1 %print_list_keep_going386.i, label %print_list_body383.i, label %print_list_after384.i, !llvm.loop !3

print_list_after384.i:                            ; preds = %print_list_body383.i, %print_list_body383.lr.ph.i, %print_list355.i
  %puts2234.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %dict_find_body492.i

print_dict_body412.i:                             ; preds = %print_dict_body412.lr.ph.i, %print_dict_body412.i
  %storemerge22302313.i = phi i32 [ %print_dict_next441.i, %print_dict_body412.i ], [ 1, %print_dict_body412.lr.ph.i ]
  %print_dict_comma_call420.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %10 = sext i32 %storemerge22302313.i to i64
  %dict_key_value_ptr423.i = getelementptr inbounds double, ptr %dict_key_values_base422.peel.i, i64 %10
  %print_dict_key424.i = load double, ptr %dict_key_value_ptr423.i, align 8
  %dict_value_ptr431.i = getelementptr inbounds double, ptr %dict_values_base430.peel.i, i64 %10
  %print_dict_value432.i = load double, ptr %dict_value_ptr431.i, align 8
  %print_inline_number_call437.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key424.i)
  %print_dict_colon438.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call439.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value432.i)
  %print_dict_next441.i = add nuw i32 %storemerge22302313.i, 1
  %print_dict_keep_going415.i = icmp ult i32 %print_dict_next441.i, %dict_len408.i
  br i1 %print_dict_keep_going415.i, label %print_dict_body412.i, label %print_dict_after413.i, !llvm.loop !4

print_dict_after413.i:                            ; preds = %print_dict_body412.i, %print_dict_body412.lr.ph.i, %print_dict356.i
  %puts2231.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %dict_find_body492.i

dict_find_body492.i:                              ; preds = %print_string354.i, %print_number357.i, %print_true367.i, %print_false368.i, %print_string_0373.i, %print_string_1374.i, %print_list_after384.i, %print_dict_after413.i
  %dict_key_value502.i = load double, ptr %dict_key_values_alloc.i, align 8
  %dict_key_tag506.i = load i32, ptr %dict_key_tags_alloc.i, align 4
  %value_tag_eq507.i = icmp ne i32 %dict_key_tag506.i, 0
  %value_eq508.i = fcmp une double %dict_key_value502.i, 2.000000e+00
  %runtime_eq509.i.not = or i1 %value_eq508.i, %value_tag_eq507.i
  %dict_find_next_result511.i = sext i1 %runtime_eq509.i.not to i32
  br i1 %runtime_eq125.not.i, label %dict_find_body492.i.1, label %dict_find_after493.i

dict_find_body492.i.1:                            ; preds = %dict_find_body492.i
  %dict_key_value_ptr501.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_alloc.i, i64 8
  %dict_key_value502.i.1 = load double, ptr %dict_key_value_ptr501.i.1, align 8
  %dict_key_tag_ptr505.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 4
  %dict_key_tag506.i.1 = load i32, ptr %dict_key_tag_ptr505.i.1, align 4
  %value_tag_eq507.i.1 = icmp eq i32 %dict_key_tag506.i.1, 0
  %value_eq508.i.1 = fcmp oeq double %dict_key_value502.i.1, 2.000000e+00
  %runtime_eq509.i.1 = and i1 %value_eq508.i.1, %value_tag_eq507.i.1
  %dict_find_should_store510.i.1 = and i1 %runtime_eq509.i.not, %runtime_eq509.i.1
  %dict_find_next_result511.i.1 = select i1 %dict_find_should_store510.i.1, i32 1, i32 %dict_find_next_result511.i
  br label %dict_find_after493.i

dict_find_after493.i:                             ; preds = %dict_find_body492.i.1, %dict_find_body492.i
  %dict_find_next_result511.i.lcssa = phi i32 [ %dict_find_next_result511.i, %dict_find_body492.i ], [ %dict_find_next_result511.i.1, %dict_find_body492.i.1 ]
  %dict_not_found515.i = icmp eq i32 %dict_find_next_result511.i.lcssa, -1
  %dict_store_index536.i = select i1 %dict_not_found515.i, i32 %dict_next_len166.i, i32 %dict_find_next_result511.i.lcssa
  %dict_key_values_base538.i = load ptr, ptr %dict_key_values.i, align 8
  %11 = sext i32 %dict_store_index536.i to i64
  %dict_key_value_ptr539.i = getelementptr inbounds double, ptr %dict_key_values_base538.i, i64 %11
  store double 2.000000e+00, ptr %dict_key_value_ptr539.i, align 8
  %dict_key_tag_ptr542.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc.i, i64 %11
  store i32 0, ptr %dict_key_tag_ptr542.i, align 4
  %dict_values_base544.i = load ptr, ptr %dict_values.i, align 8
  %dict_value_ptr545.i = getelementptr inbounds double, ptr %dict_values_base544.i, i64 %11
  store double 9.900000e+01, ptr %dict_value_ptr545.i, align 8
  %dict_value_tag_ptr548.i = getelementptr inbounds i32, ptr %dict_value_tags_alloc.i, i64 %11
  store i32 0, ptr %dict_value_tag_ptr548.i, align 4
  %dict_len_inc549.i = zext i1 %dict_not_found515.i to i32
  %dict_next_len550.i = add nuw nsw i32 %dict_next_len166.i, %dict_len_inc549.i
  store i32 %dict_next_len550.i, ptr %dict_lengths.i, align 4
  %dict_key_value590.i = load double, ptr %dict_key_values_base538.i, align 8
  %dict_key_tag594.i = load i32, ptr %dict_key_tags_alloc.i, align 4
  %value_tag_eq595.i = icmp ne i32 %dict_key_tag594.i, 0
  %value_eq596.i = fcmp une double %dict_key_value590.i, 1.000000e+00
  %runtime_eq597.i.not = or i1 %value_eq596.i, %value_tag_eq595.i
  %dict_find_next_result599.i = sext i1 %runtime_eq597.i.not to i32
  %dict_find_keep_going583.i = icmp samesign ugt i32 %dict_next_len550.i, 1
  br i1 %dict_find_keep_going583.i, label %dict_find_body580.i.1, label %dict_find_after581.i

dict_find_body580.i.1:                            ; preds = %dict_find_after493.i
  %dict_key_value_ptr589.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 8
  %dict_key_value590.i.1 = load double, ptr %dict_key_value_ptr589.i.1, align 8
  %dict_key_tag_ptr593.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 4
  %dict_key_tag594.i.1 = load i32, ptr %dict_key_tag_ptr593.i.1, align 4
  %value_tag_eq595.i.1 = icmp eq i32 %dict_key_tag594.i.1, 0
  %value_eq596.i.1 = fcmp oeq double %dict_key_value590.i.1, 1.000000e+00
  %runtime_eq597.i.1 = and i1 %value_eq596.i.1, %value_tag_eq595.i.1
  %dict_find_should_store598.i.1 = and i1 %runtime_eq597.i.not, %runtime_eq597.i.1
  %dict_find_next_result599.i.1 = select i1 %dict_find_should_store598.i.1, i32 1, i32 %dict_find_next_result599.i
  %dict_find_keep_going583.i.1.not = icmp eq i32 %dict_next_len550.i, 2
  br i1 %dict_find_keep_going583.i.1.not, label %dict_find_after581.i, label %dict_find_body580.i.2

dict_find_body580.i.2:                            ; preds = %dict_find_body580.i.1
  %dict_find_not_found_yet586.i.2 = xor i1 %dict_find_should_store598.i.1, %runtime_eq597.i.not
  %dict_key_value_ptr589.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 16
  %dict_key_value590.i.2 = load double, ptr %dict_key_value_ptr589.i.2, align 8
  %dict_key_tag_ptr593.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 8
  %dict_key_tag594.i.2 = load i32, ptr %dict_key_tag_ptr593.i.2, align 4
  %value_tag_eq595.i.2 = icmp eq i32 %dict_key_tag594.i.2, 0
  %value_eq596.i.2 = fcmp oeq double %dict_key_value590.i.2, 1.000000e+00
  %runtime_eq597.i.2 = and i1 %value_eq596.i.2, %value_tag_eq595.i.2
  %dict_find_should_store598.i.2 = and i1 %dict_find_not_found_yet586.i.2, %runtime_eq597.i.2
  %dict_find_next_result599.i.2 = select i1 %dict_find_should_store598.i.2, i32 2, i32 %dict_find_next_result599.i.1
  %dict_find_keep_going583.i.2 = icmp samesign ugt i32 %dict_next_len550.i, 3
  br i1 %dict_find_keep_going583.i.2, label %dict_find_body580.i.3, label %dict_find_after581.i

dict_find_body580.i.3:                            ; preds = %dict_find_body580.i.2
  %dict_find_not_found_yet586.i.3 = icmp eq i32 %dict_find_next_result599.i.2, -1
  %dict_key_value_ptr589.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 24
  %dict_key_value590.i.3 = load double, ptr %dict_key_value_ptr589.i.3, align 8
  %dict_key_tag_ptr593.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 12
  %dict_key_tag594.i.3 = load i32, ptr %dict_key_tag_ptr593.i.3, align 4
  %value_tag_eq595.i.3 = icmp eq i32 %dict_key_tag594.i.3, 0
  %value_eq596.i.3 = fcmp oeq double %dict_key_value590.i.3, 1.000000e+00
  %runtime_eq597.i.3 = and i1 %value_eq596.i.3, %value_tag_eq595.i.3
  %dict_find_should_store598.i.3 = and i1 %dict_find_not_found_yet586.i.3, %runtime_eq597.i.3
  %dict_find_next_result599.i.3 = select i1 %dict_find_should_store598.i.3, i32 3, i32 %dict_find_next_result599.i.2
  br label %dict_find_after581.i

dict_find_after581.i:                             ; preds = %dict_find_body580.i.3, %dict_find_body580.i.2, %dict_find_body580.i.1, %dict_find_after493.i
  %dict_find_next_result599.i.lcssa = phi i32 [ %dict_find_next_result599.i, %dict_find_after493.i ], [ %dict_find_next_result599.i.1, %dict_find_body580.i.1 ], [ %dict_find_next_result599.i.2, %dict_find_body580.i.2 ], [ %dict_find_next_result599.i.3, %dict_find_body580.i.3 ]
  %12 = sext i32 %dict_find_next_result599.i.lcssa to i64
  %dict_value_ptr605.i = getelementptr inbounds double, ptr %dict_values_base544.i, i64 %12
  %dict_value609.i = load double, ptr %dict_value_ptr605.i, align 8
  %dict_key_value654.i = load double, ptr %dict_key_values_base538.i, align 8
  %dict_key_tag658.i = load i32, ptr %dict_key_tags_alloc.i, align 4
  %value_tag_eq659.i = icmp ne i32 %dict_key_tag658.i, 0
  %value_eq660.i = fcmp une double %dict_key_value654.i, 2.000000e+00
  %runtime_eq661.i.not = or i1 %value_eq660.i, %value_tag_eq659.i
  %dict_find_next_result663.i = sext i1 %runtime_eq661.i.not to i32
  %dict_find_keep_going647.i = icmp samesign ugt i32 %dict_next_len550.i, 1
  br i1 %dict_find_keep_going647.i, label %dict_find_body644.i.1, label %dict_find_after645.i

dict_find_body644.i.1:                            ; preds = %dict_find_after581.i
  %dict_key_value_ptr653.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 8
  %dict_key_value654.i.1 = load double, ptr %dict_key_value_ptr653.i.1, align 8
  %dict_key_tag_ptr657.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 4
  %dict_key_tag658.i.1 = load i32, ptr %dict_key_tag_ptr657.i.1, align 4
  %value_tag_eq659.i.1 = icmp eq i32 %dict_key_tag658.i.1, 0
  %value_eq660.i.1 = fcmp oeq double %dict_key_value654.i.1, 2.000000e+00
  %runtime_eq661.i.1 = and i1 %value_eq660.i.1, %value_tag_eq659.i.1
  %dict_find_should_store662.i.1 = and i1 %runtime_eq661.i.not, %runtime_eq661.i.1
  %dict_find_next_result663.i.1 = select i1 %dict_find_should_store662.i.1, i32 1, i32 %dict_find_next_result663.i
  %dict_find_keep_going647.i.1.not = icmp eq i32 %dict_next_len550.i, 2
  br i1 %dict_find_keep_going647.i.1.not, label %dict_find_after645.i, label %dict_find_body644.i.2

dict_find_body644.i.2:                            ; preds = %dict_find_body644.i.1
  %dict_find_not_found_yet650.i.2 = xor i1 %dict_find_should_store662.i.1, %runtime_eq661.i.not
  %dict_key_value_ptr653.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 16
  %dict_key_value654.i.2 = load double, ptr %dict_key_value_ptr653.i.2, align 8
  %dict_key_tag_ptr657.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 8
  %dict_key_tag658.i.2 = load i32, ptr %dict_key_tag_ptr657.i.2, align 4
  %value_tag_eq659.i.2 = icmp eq i32 %dict_key_tag658.i.2, 0
  %value_eq660.i.2 = fcmp oeq double %dict_key_value654.i.2, 2.000000e+00
  %runtime_eq661.i.2 = and i1 %value_eq660.i.2, %value_tag_eq659.i.2
  %dict_find_should_store662.i.2 = and i1 %dict_find_not_found_yet650.i.2, %runtime_eq661.i.2
  %dict_find_next_result663.i.2 = select i1 %dict_find_should_store662.i.2, i32 2, i32 %dict_find_next_result663.i.1
  %dict_find_keep_going647.i.2 = icmp samesign ugt i32 %dict_next_len550.i, 3
  br i1 %dict_find_keep_going647.i.2, label %dict_find_body644.i.3, label %dict_find_after645.i

dict_find_body644.i.3:                            ; preds = %dict_find_body644.i.2
  %dict_find_not_found_yet650.i.3 = icmp eq i32 %dict_find_next_result663.i.2, -1
  %dict_key_value_ptr653.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 24
  %dict_key_value654.i.3 = load double, ptr %dict_key_value_ptr653.i.3, align 8
  %dict_key_tag_ptr657.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 12
  %dict_key_tag658.i.3 = load i32, ptr %dict_key_tag_ptr657.i.3, align 4
  %value_tag_eq659.i.3 = icmp eq i32 %dict_key_tag658.i.3, 0
  %value_eq660.i.3 = fcmp oeq double %dict_key_value654.i.3, 2.000000e+00
  %runtime_eq661.i.3 = and i1 %value_eq660.i.3, %value_tag_eq659.i.3
  %dict_find_should_store662.i.3 = and i1 %dict_find_not_found_yet650.i.3, %runtime_eq661.i.3
  %dict_find_next_result663.i.3 = select i1 %dict_find_should_store662.i.3, i32 3, i32 %dict_find_next_result663.i.2
  br label %dict_find_after645.i

dict_find_after645.i:                             ; preds = %dict_find_body644.i.3, %dict_find_body644.i.2, %dict_find_body644.i.1, %dict_find_after581.i
  %dict_find_next_result663.i.lcssa = phi i32 [ %dict_find_next_result663.i, %dict_find_after581.i ], [ %dict_find_next_result663.i.1, %dict_find_body644.i.1 ], [ %dict_find_next_result663.i.2, %dict_find_body644.i.2 ], [ %dict_find_next_result663.i.3, %dict_find_body644.i.3 ]
  %13 = sext i32 %dict_find_next_result663.i.lcssa to i64
  %dict_value_ptr669.i = getelementptr inbounds double, ptr %dict_values_base544.i, i64 %13
  %dict_value673.i = load double, ptr %dict_value_ptr669.i, align 8
  %dict_key_value739.i = load double, ptr %dict_key_values_base538.i, align 8
  %dict_key_tag743.i = load i32, ptr %dict_key_tags_alloc.i, align 4
  %value_tag_eq744.i = icmp ne i32 %dict_key_tag743.i, 0
  %value_eq745.i = fcmp une double %dict_key_value739.i, 3.000000e+00
  %runtime_eq746.i.not = or i1 %value_eq745.i, %value_tag_eq744.i
  %dict_find_next_result748.i = sext i1 %runtime_eq746.i.not to i32
  %dict_find_keep_going732.i = icmp samesign ugt i32 %dict_next_len550.i, 1
  br i1 %dict_find_keep_going732.i, label %dict_find_body729.i.1, label %dict_find_after730.i

dict_find_body729.i.1:                            ; preds = %dict_find_after645.i
  %dict_key_value_ptr738.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 8
  %dict_key_value739.i.1 = load double, ptr %dict_key_value_ptr738.i.1, align 8
  %dict_key_tag_ptr742.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 4
  %dict_key_tag743.i.1 = load i32, ptr %dict_key_tag_ptr742.i.1, align 4
  %value_tag_eq744.i.1 = icmp eq i32 %dict_key_tag743.i.1, 0
  %value_eq745.i.1 = fcmp oeq double %dict_key_value739.i.1, 3.000000e+00
  %runtime_eq746.i.1 = and i1 %value_eq745.i.1, %value_tag_eq744.i.1
  %dict_find_should_store747.i.1 = and i1 %runtime_eq746.i.not, %runtime_eq746.i.1
  %dict_find_next_result748.i.1 = select i1 %dict_find_should_store747.i.1, i32 1, i32 %dict_find_next_result748.i
  %dict_find_keep_going732.i.1.not = icmp eq i32 %dict_next_len550.i, 2
  br i1 %dict_find_keep_going732.i.1.not, label %dict_find_after730.i, label %dict_find_body729.i.2

dict_find_body729.i.2:                            ; preds = %dict_find_body729.i.1
  %dict_find_not_found_yet735.i.2 = xor i1 %dict_find_should_store747.i.1, %runtime_eq746.i.not
  %dict_key_value_ptr738.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 16
  %dict_key_value739.i.2 = load double, ptr %dict_key_value_ptr738.i.2, align 8
  %dict_key_tag_ptr742.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 8
  %dict_key_tag743.i.2 = load i32, ptr %dict_key_tag_ptr742.i.2, align 4
  %value_tag_eq744.i.2 = icmp eq i32 %dict_key_tag743.i.2, 0
  %value_eq745.i.2 = fcmp oeq double %dict_key_value739.i.2, 3.000000e+00
  %runtime_eq746.i.2 = and i1 %value_eq745.i.2, %value_tag_eq744.i.2
  %dict_find_should_store747.i.2 = and i1 %dict_find_not_found_yet735.i.2, %runtime_eq746.i.2
  %dict_find_next_result748.i.2 = select i1 %dict_find_should_store747.i.2, i32 2, i32 %dict_find_next_result748.i.1
  %dict_find_keep_going732.i.2 = icmp samesign ugt i32 %dict_next_len550.i, 3
  br i1 %dict_find_keep_going732.i.2, label %dict_find_body729.i.3, label %dict_find_after730.i

dict_find_body729.i.3:                            ; preds = %dict_find_body729.i.2
  %dict_find_not_found_yet735.i.3 = icmp eq i32 %dict_find_next_result748.i.2, -1
  %dict_key_value_ptr738.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 24
  %dict_key_value739.i.3 = load double, ptr %dict_key_value_ptr738.i.3, align 8
  %dict_key_tag_ptr742.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 12
  %dict_key_tag743.i.3 = load i32, ptr %dict_key_tag_ptr742.i.3, align 4
  %value_tag_eq744.i.3 = icmp eq i32 %dict_key_tag743.i.3, 0
  %value_eq745.i.3 = fcmp oeq double %dict_key_value739.i.3, 3.000000e+00
  %runtime_eq746.i.3 = and i1 %value_eq745.i.3, %value_tag_eq744.i.3
  %dict_find_should_store747.i.3 = and i1 %dict_find_not_found_yet735.i.3, %runtime_eq746.i.3
  %dict_find_next_result748.i.3 = select i1 %dict_find_should_store747.i.3, i32 3, i32 %dict_find_next_result748.i.2
  br label %dict_find_after730.i

dict_find_after730.i:                             ; preds = %dict_find_body729.i.3, %dict_find_body729.i.2, %dict_find_body729.i.1, %dict_find_after645.i
  %dict_find_next_result748.i.lcssa = phi i32 [ %dict_find_next_result748.i, %dict_find_after645.i ], [ %dict_find_next_result748.i.1, %dict_find_body729.i.1 ], [ %dict_find_next_result748.i.2, %dict_find_body729.i.2 ], [ %dict_find_next_result748.i.3, %dict_find_body729.i.3 ]
  %fadd.i = fadd double %dict_value609.i, %dict_value673.i
  %dict_not_found752.i = icmp eq i32 %dict_find_next_result748.i.lcssa, -1
  %dict_store_index773.i = select i1 %dict_not_found752.i, i32 %dict_next_len550.i, i32 %dict_find_next_result748.i.lcssa
  %14 = sext i32 %dict_store_index773.i to i64
  %dict_key_value_ptr776.i = getelementptr inbounds double, ptr %dict_key_values_base538.i, i64 %14
  store double 3.000000e+00, ptr %dict_key_value_ptr776.i, align 8
  %dict_key_tag_ptr779.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc.i, i64 %14
  store i32 0, ptr %dict_key_tag_ptr779.i, align 4
  %dict_value_ptr782.i = getelementptr inbounds double, ptr %dict_values_base544.i, i64 %14
  store double %fadd.i, ptr %dict_value_ptr782.i, align 8
  %dict_value_tag_ptr785.i = getelementptr inbounds i32, ptr %dict_value_tags_alloc.i, i64 %14
  store i32 0, ptr %dict_value_tag_ptr785.i, align 4
  %dict_len_inc786.i = zext i1 %dict_not_found752.i to i32
  %dict_next_len787.i = add nuw nsw i32 %dict_next_len550.i, %dict_len_inc786.i
  store i32 %dict_next_len787.i, ptr %dict_lengths.i, align 4
  %dict_key_value827.i = load double, ptr %dict_key_values_base538.i, align 8
  %dict_key_tag831.i = load i32, ptr %dict_key_tags_alloc.i, align 4
  %value_tag_eq832.i = icmp ne i32 %dict_key_tag831.i, 0
  %value_eq833.i = fcmp une double %dict_key_value827.i, 2.000000e+00
  %runtime_eq834.i.not = or i1 %value_eq833.i, %value_tag_eq832.i
  %dict_find_next_result836.i = sext i1 %runtime_eq834.i.not to i32
  %dict_find_keep_going820.i = icmp samesign ugt i32 %dict_next_len787.i, 1
  br i1 %dict_find_keep_going820.i, label %dict_find_body817.i.1, label %dict_find_after818.i

dict_find_body817.i.1:                            ; preds = %dict_find_after730.i
  %dict_key_value_ptr826.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 8
  %dict_key_value827.i.1 = load double, ptr %dict_key_value_ptr826.i.1, align 8
  %dict_key_tag_ptr830.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 4
  %dict_key_tag831.i.1 = load i32, ptr %dict_key_tag_ptr830.i.1, align 4
  %value_tag_eq832.i.1 = icmp eq i32 %dict_key_tag831.i.1, 0
  %value_eq833.i.1 = fcmp oeq double %dict_key_value827.i.1, 2.000000e+00
  %runtime_eq834.i.1 = and i1 %value_eq833.i.1, %value_tag_eq832.i.1
  %dict_find_should_store835.i.1 = and i1 %runtime_eq834.i.not, %runtime_eq834.i.1
  %dict_find_next_result836.i.1 = select i1 %dict_find_should_store835.i.1, i32 1, i32 %dict_find_next_result836.i
  %dict_find_keep_going820.i.1.not = icmp eq i32 %dict_next_len787.i, 2
  br i1 %dict_find_keep_going820.i.1.not, label %dict_find_after818.i, label %dict_find_body817.i.2

dict_find_body817.i.2:                            ; preds = %dict_find_body817.i.1
  %dict_find_not_found_yet823.i.2 = xor i1 %dict_find_should_store835.i.1, %runtime_eq834.i.not
  %dict_key_value_ptr826.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 16
  %dict_key_value827.i.2 = load double, ptr %dict_key_value_ptr826.i.2, align 8
  %dict_key_tag_ptr830.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 8
  %dict_key_tag831.i.2 = load i32, ptr %dict_key_tag_ptr830.i.2, align 4
  %value_tag_eq832.i.2 = icmp eq i32 %dict_key_tag831.i.2, 0
  %value_eq833.i.2 = fcmp oeq double %dict_key_value827.i.2, 2.000000e+00
  %runtime_eq834.i.2 = and i1 %value_eq833.i.2, %value_tag_eq832.i.2
  %dict_find_should_store835.i.2 = and i1 %dict_find_not_found_yet823.i.2, %runtime_eq834.i.2
  %dict_find_next_result836.i.2 = select i1 %dict_find_should_store835.i.2, i32 2, i32 %dict_find_next_result836.i.1
  %dict_find_keep_going820.i.2 = icmp samesign ugt i32 %dict_next_len787.i, 3
  br i1 %dict_find_keep_going820.i.2, label %dict_find_body817.i.3, label %dict_find_after818.i

dict_find_body817.i.3:                            ; preds = %dict_find_body817.i.2
  %dict_find_not_found_yet823.i.3 = icmp eq i32 %dict_find_next_result836.i.2, -1
  %dict_key_value_ptr826.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 24
  %dict_key_value827.i.3 = load double, ptr %dict_key_value_ptr826.i.3, align 8
  %dict_key_tag_ptr830.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 12
  %dict_key_tag831.i.3 = load i32, ptr %dict_key_tag_ptr830.i.3, align 4
  %value_tag_eq832.i.3 = icmp eq i32 %dict_key_tag831.i.3, 0
  %value_eq833.i.3 = fcmp oeq double %dict_key_value827.i.3, 2.000000e+00
  %runtime_eq834.i.3 = and i1 %value_eq833.i.3, %value_tag_eq832.i.3
  %dict_find_should_store835.i.3 = and i1 %dict_find_not_found_yet823.i.3, %runtime_eq834.i.3
  %dict_find_next_result836.i.3 = select i1 %dict_find_should_store835.i.3, i32 3, i32 %dict_find_next_result836.i.2
  %dict_find_keep_going820.i.3.not = icmp eq i32 %dict_next_len787.i, 4
  br i1 %dict_find_keep_going820.i.3.not, label %dict_find_after818.i, label %dict_find_body817.i.4

dict_find_body817.i.4:                            ; preds = %dict_find_body817.i.3
  %dict_find_not_found_yet823.i.4 = icmp eq i32 %dict_find_next_result836.i.3, -1
  %dict_key_value_ptr826.i.4 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 32
  %dict_key_value827.i.4 = load double, ptr %dict_key_value_ptr826.i.4, align 8
  %dict_key_tag_ptr830.i.4 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 16
  %dict_key_tag831.i.4 = load i32, ptr %dict_key_tag_ptr830.i.4, align 4
  %value_tag_eq832.i.4 = icmp eq i32 %dict_key_tag831.i.4, 0
  %value_eq833.i.4 = fcmp oeq double %dict_key_value827.i.4, 2.000000e+00
  %runtime_eq834.i.4 = and i1 %value_eq833.i.4, %value_tag_eq832.i.4
  %dict_find_should_store835.i.4 = and i1 %dict_find_not_found_yet823.i.4, %runtime_eq834.i.4
  %dict_find_next_result836.i.4 = select i1 %dict_find_should_store835.i.4, i32 4, i32 %dict_find_next_result836.i.3
  br label %dict_find_after818.i

dict_find_after818.i:                             ; preds = %dict_find_body817.i.4, %dict_find_body817.i.3, %dict_find_body817.i.2, %dict_find_body817.i.1, %dict_find_after730.i
  %dict_find_next_result836.i.lcssa = phi i32 [ %dict_find_next_result836.i, %dict_find_after730.i ], [ %dict_find_next_result836.i.1, %dict_find_body817.i.1 ], [ %dict_find_next_result836.i.2, %dict_find_body817.i.2 ], [ %dict_find_next_result836.i.3, %dict_find_body817.i.3 ], [ %dict_find_next_result836.i.4, %dict_find_body817.i.4 ]
  %15 = sext i32 %dict_find_next_result836.i.lcssa to i64
  %dict_value_ptr842.i = getelementptr inbounds double, ptr %dict_values_base544.i, i64 %15
  %dict_value_tag_ptr845.i = getelementptr inbounds i32, ptr %dict_value_tags_alloc.i, i64 %15
  %dict_value846.i = load double, ptr %dict_value_ptr842.i, align 8
  %dict_value_tag847.i = load i32, ptr %dict_value_tag_ptr845.i, align 4
  switch i32 %dict_value_tag847.i, label %print_number862.i [
    i32 1, label %print_bool858.i
    i32 5, label %print_list860.i
    i32 6, label %print_dict861.i
    i32 4, label %print_string859.i
  ]

print_bool858.i:                                  ; preds = %dict_find_after818.i
  %bool_true871.i = fcmp ueq double %dict_value846.i, 0.000000e+00
  br i1 %bool_true871.i, label %print_false873.i, label %print_true872.i

print_string859.i:                                ; preds = %dict_find_after818.i
  %string_id876.i = fptoui double %dict_value846.i to i32
  switch i32 %string_id876.i, label %dict_find_body988.i [
    i32 0, label %print_string_0878.i
    i32 1, label %print_string_1879.i
  ]

print_list860.i:                                  ; preds = %dict_find_after818.i
  %putchar2242.i = tail call i32 @putchar(i32 91)
  %list_len_id883.i = fptoui double %dict_value846.i to i32
  %16 = sext i32 %list_len_id883.i to i64
  %list_length_ptr884.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %16
  %list_len885.i = load i32, ptr %list_length_ptr884.i, align 4
  %print_list_keep_going8912353.not.i = icmp eq i32 %list_len885.i, 0
  br i1 %print_list_keep_going8912353.not.i, label %print_list_after889.i, label %print_list_body888.lr.ph.i

print_list_body888.lr.ph.i:                       ; preds = %print_list860.i
  %list_value_base_slot898.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %16
  %list_value_base899.peel.i = load ptr, ptr %list_value_base_slot898.i, align 8
  %list_value904.peel.i = load double, ptr %list_value_base899.peel.i, align 8
  %print_inline_number_call906.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value904.peel.i)
  %print_list_keep_going891.peel.not.i = icmp eq i32 %list_len885.i, 1
  br i1 %print_list_keep_going891.peel.not.i, label %print_list_after889.i, label %print_list_body888.i

print_dict861.i:                                  ; preds = %dict_find_after818.i
  %putchar2239.i = tail call i32 @putchar(i32 123)
  %dict_len_id911.i = fptoui double %dict_value846.i to i32
  %17 = sext i32 %dict_len_id911.i to i64
  %dict_length_ptr912.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %17
  %dict_len913.i = load i32, ptr %dict_length_ptr912.i, align 4
  %print_dict_keep_going9202351.not.i = icmp eq i32 %dict_len913.i, 0
  br i1 %print_dict_keep_going9202351.not.i, label %print_dict_after918.i, label %print_dict_body917.lr.ph.i

print_dict_body917.lr.ph.i:                       ; preds = %print_dict861.i
  %dict_key_values_slot926.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %17
  %dict_values_slot934.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %17
  %dict_key_values_base927.peel.i = load ptr, ptr %dict_key_values_slot926.i, align 8
  %print_dict_key929.peel.i = load double, ptr %dict_key_values_base927.peel.i, align 8
  %dict_values_base935.peel.i = load ptr, ptr %dict_values_slot934.i, align 8
  %print_dict_value937.peel.i = load double, ptr %dict_values_base935.peel.i, align 8
  %print_inline_number_call942.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key929.peel.i)
  %print_dict_colon943.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call944.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value937.peel.i)
  %print_dict_keep_going920.peel.not.i = icmp eq i32 %dict_len913.i, 1
  br i1 %print_dict_keep_going920.peel.not.i, label %print_dict_after918.i, label %print_dict_body917.i

print_number862.i:                                ; preds = %dict_find_after818.i
  %print_number_call948.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value846.i)
  br label %dict_find_body988.i

print_true872.i:                                  ; preds = %print_bool858.i
  %puts2246.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %dict_find_body988.i

print_false873.i:                                 ; preds = %print_bool858.i
  %puts2245.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %dict_find_body988.i

print_string_0878.i:                              ; preds = %print_string859.i
  %puts2238.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %dict_find_body988.i

print_string_1879.i:                              ; preds = %print_string859.i
  %puts2237.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %dict_find_body988.i

print_list_body888.i:                             ; preds = %print_list_body888.lr.ph.i, %print_list_body888.i
  %storemerge22432354.i = phi i32 [ %print_list_next908.i, %print_list_body888.i ], [ 1, %print_list_body888.lr.ph.i ]
  %print_list_comma_call896.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %18 = sext i32 %storemerge22432354.i to i64
  %list_value_ptr900.i = getelementptr inbounds double, ptr %list_value_base899.peel.i, i64 %18
  %list_value904.i = load double, ptr %list_value_ptr900.i, align 8
  %print_inline_number_call906.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value904.i)
  %print_list_next908.i = add nuw i32 %storemerge22432354.i, 1
  %print_list_keep_going891.i = icmp ult i32 %print_list_next908.i, %list_len885.i
  br i1 %print_list_keep_going891.i, label %print_list_body888.i, label %print_list_after889.i, !llvm.loop !5

print_list_after889.i:                            ; preds = %print_list_body888.i, %print_list_body888.lr.ph.i, %print_list860.i
  %puts2244.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %dict_find_body988.i

print_dict_body917.i:                             ; preds = %print_dict_body917.lr.ph.i, %print_dict_body917.i
  %storemerge22402352.i = phi i32 [ %print_dict_next946.i, %print_dict_body917.i ], [ 1, %print_dict_body917.lr.ph.i ]
  %print_dict_comma_call925.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %19 = sext i32 %storemerge22402352.i to i64
  %dict_key_value_ptr928.i = getelementptr inbounds double, ptr %dict_key_values_base927.peel.i, i64 %19
  %print_dict_key929.i = load double, ptr %dict_key_value_ptr928.i, align 8
  %dict_value_ptr936.i = getelementptr inbounds double, ptr %dict_values_base935.peel.i, i64 %19
  %print_dict_value937.i = load double, ptr %dict_value_ptr936.i, align 8
  %print_inline_number_call942.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key929.i)
  %print_dict_colon943.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call944.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value937.i)
  %print_dict_next946.i = add nuw i32 %storemerge22402352.i, 1
  %print_dict_keep_going920.i = icmp ult i32 %print_dict_next946.i, %dict_len913.i
  br i1 %print_dict_keep_going920.i, label %print_dict_body917.i, label %print_dict_after918.i, !llvm.loop !6

print_dict_after918.i:                            ; preds = %print_dict_body917.i, %print_dict_body917.lr.ph.i, %print_dict861.i
  %puts2241.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %dict_find_body988.i

dict_find_body988.i:                              ; preds = %print_string859.i, %print_number862.i, %print_true872.i, %print_false873.i, %print_string_0878.i, %print_string_1879.i, %print_list_after889.i, %print_dict_after918.i
  %dict_key_value998.i = load double, ptr %dict_key_values_base538.i, align 8
  %dict_key_tag1002.i = load i32, ptr %dict_key_tags_alloc.i, align 4
  %value_tag_eq1003.i = icmp ne i32 %dict_key_tag1002.i, 0
  %value_eq1004.i = fcmp une double %dict_key_value998.i, 3.000000e+00
  %runtime_eq1005.i.not = or i1 %value_eq1004.i, %value_tag_eq1003.i
  %dict_find_next_result1007.i = sext i1 %runtime_eq1005.i.not to i32
  %dict_find_keep_going991.i = icmp samesign ugt i32 %dict_next_len787.i, 1
  br i1 %dict_find_keep_going991.i, label %dict_find_body988.i.1, label %dict_find_after989.i

dict_find_body988.i.1:                            ; preds = %dict_find_body988.i
  %dict_key_value_ptr997.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 8
  %dict_key_value998.i.1 = load double, ptr %dict_key_value_ptr997.i.1, align 8
  %dict_key_tag_ptr1001.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 4
  %dict_key_tag1002.i.1 = load i32, ptr %dict_key_tag_ptr1001.i.1, align 4
  %value_tag_eq1003.i.1 = icmp eq i32 %dict_key_tag1002.i.1, 0
  %value_eq1004.i.1 = fcmp oeq double %dict_key_value998.i.1, 3.000000e+00
  %runtime_eq1005.i.1 = and i1 %value_eq1004.i.1, %value_tag_eq1003.i.1
  %dict_find_should_store1006.i.1 = and i1 %runtime_eq1005.i.not, %runtime_eq1005.i.1
  %dict_find_next_result1007.i.1 = select i1 %dict_find_should_store1006.i.1, i32 1, i32 %dict_find_next_result1007.i
  %dict_find_keep_going991.i.1.not = icmp eq i32 %dict_next_len787.i, 2
  br i1 %dict_find_keep_going991.i.1.not, label %dict_find_after989.i, label %dict_find_body988.i.2

dict_find_body988.i.2:                            ; preds = %dict_find_body988.i.1
  %dict_find_not_found_yet994.i.2 = xor i1 %dict_find_should_store1006.i.1, %runtime_eq1005.i.not
  %dict_key_value_ptr997.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 16
  %dict_key_value998.i.2 = load double, ptr %dict_key_value_ptr997.i.2, align 8
  %dict_key_tag_ptr1001.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 8
  %dict_key_tag1002.i.2 = load i32, ptr %dict_key_tag_ptr1001.i.2, align 4
  %value_tag_eq1003.i.2 = icmp eq i32 %dict_key_tag1002.i.2, 0
  %value_eq1004.i.2 = fcmp oeq double %dict_key_value998.i.2, 3.000000e+00
  %runtime_eq1005.i.2 = and i1 %value_eq1004.i.2, %value_tag_eq1003.i.2
  %dict_find_should_store1006.i.2 = and i1 %dict_find_not_found_yet994.i.2, %runtime_eq1005.i.2
  %dict_find_next_result1007.i.2 = select i1 %dict_find_should_store1006.i.2, i32 2, i32 %dict_find_next_result1007.i.1
  %dict_find_keep_going991.i.2 = icmp samesign ugt i32 %dict_next_len787.i, 3
  br i1 %dict_find_keep_going991.i.2, label %dict_find_body988.i.3, label %dict_find_after989.i

dict_find_body988.i.3:                            ; preds = %dict_find_body988.i.2
  %dict_find_not_found_yet994.i.3 = icmp eq i32 %dict_find_next_result1007.i.2, -1
  %dict_key_value_ptr997.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 24
  %dict_key_value998.i.3 = load double, ptr %dict_key_value_ptr997.i.3, align 8
  %dict_key_tag_ptr1001.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 12
  %dict_key_tag1002.i.3 = load i32, ptr %dict_key_tag_ptr1001.i.3, align 4
  %value_tag_eq1003.i.3 = icmp eq i32 %dict_key_tag1002.i.3, 0
  %value_eq1004.i.3 = fcmp oeq double %dict_key_value998.i.3, 3.000000e+00
  %runtime_eq1005.i.3 = and i1 %value_eq1004.i.3, %value_tag_eq1003.i.3
  %dict_find_should_store1006.i.3 = and i1 %dict_find_not_found_yet994.i.3, %runtime_eq1005.i.3
  %dict_find_next_result1007.i.3 = select i1 %dict_find_should_store1006.i.3, i32 3, i32 %dict_find_next_result1007.i.2
  %dict_find_keep_going991.i.3.not = icmp eq i32 %dict_next_len787.i, 4
  br i1 %dict_find_keep_going991.i.3.not, label %dict_find_after989.i, label %dict_find_body988.i.4

dict_find_body988.i.4:                            ; preds = %dict_find_body988.i.3
  %dict_find_not_found_yet994.i.4 = icmp eq i32 %dict_find_next_result1007.i.3, -1
  %dict_key_value_ptr997.i.4 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 32
  %dict_key_value998.i.4 = load double, ptr %dict_key_value_ptr997.i.4, align 8
  %dict_key_tag_ptr1001.i.4 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc.i, i64 16
  %dict_key_tag1002.i.4 = load i32, ptr %dict_key_tag_ptr1001.i.4, align 4
  %value_tag_eq1003.i.4 = icmp eq i32 %dict_key_tag1002.i.4, 0
  %value_eq1004.i.4 = fcmp oeq double %dict_key_value998.i.4, 3.000000e+00
  %runtime_eq1005.i.4 = and i1 %value_eq1004.i.4, %value_tag_eq1003.i.4
  %dict_find_should_store1006.i.4 = and i1 %dict_find_not_found_yet994.i.4, %runtime_eq1005.i.4
  %dict_find_next_result1007.i.4 = select i1 %dict_find_should_store1006.i.4, i32 4, i32 %dict_find_next_result1007.i.3
  br label %dict_find_after989.i

dict_find_after989.i:                             ; preds = %dict_find_body988.i.4, %dict_find_body988.i.3, %dict_find_body988.i.2, %dict_find_body988.i.1, %dict_find_body988.i
  %dict_find_next_result1007.i.lcssa = phi i32 [ %dict_find_next_result1007.i, %dict_find_body988.i ], [ %dict_find_next_result1007.i.1, %dict_find_body988.i.1 ], [ %dict_find_next_result1007.i.2, %dict_find_body988.i.2 ], [ %dict_find_next_result1007.i.3, %dict_find_body988.i.3 ], [ %dict_find_next_result1007.i.4, %dict_find_body988.i.4 ]
  %20 = sext i32 %dict_find_next_result1007.i.lcssa to i64
  %dict_value_ptr1013.i = getelementptr inbounds double, ptr %dict_values_base544.i, i64 %20
  %dict_value_tag_ptr1016.i = getelementptr inbounds i32, ptr %dict_value_tags_alloc.i, i64 %20
  %dict_value1017.i = load double, ptr %dict_value_ptr1013.i, align 8
  %dict_value_tag1018.i = load i32, ptr %dict_value_tag_ptr1016.i, align 4
  switch i32 %dict_value_tag1018.i, label %print_number1033.i [
    i32 1, label %print_bool1029.i
    i32 5, label %print_list1031.i
    i32 6, label %print_dict1032.i
    i32 4, label %print_string1030.i
  ]

print_bool1029.i:                                 ; preds = %dict_find_after989.i
  %bool_true1042.i = fcmp ueq double %dict_value1017.i, 0.000000e+00
  br i1 %bool_true1042.i, label %print_false1044.i, label %print_true1043.i

print_string1030.i:                               ; preds = %dict_find_after989.i
  %string_id1047.i = fptoui double %dict_value1017.i to i32
  switch i32 %string_id1047.i, label %print_after1034.i [
    i32 0, label %print_string_01049.i
    i32 1, label %print_string_11050.i
  ]

print_list1031.i:                                 ; preds = %dict_find_after989.i
  %putchar2252.i = tail call i32 @putchar(i32 91)
  %list_len_id1054.i = fptoui double %dict_value1017.i to i32
  %21 = sext i32 %list_len_id1054.i to i64
  %list_length_ptr1055.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %21
  %list_len1056.i = load i32, ptr %list_length_ptr1055.i, align 4
  %print_list_keep_going10622364.not.i = icmp eq i32 %list_len1056.i, 0
  br i1 %print_list_keep_going10622364.not.i, label %print_list_after1060.i, label %print_list_body1059.lr.ph.i

print_list_body1059.lr.ph.i:                      ; preds = %print_list1031.i
  %list_value_base_slot1069.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %21
  %list_value_base1070.peel.i = load ptr, ptr %list_value_base_slot1069.i, align 8
  %list_value1075.peel.i = load double, ptr %list_value_base1070.peel.i, align 8
  %print_inline_number_call1077.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1075.peel.i)
  %print_list_keep_going1062.peel.not.i = icmp eq i32 %list_len1056.i, 1
  br i1 %print_list_keep_going1062.peel.not.i, label %print_list_after1060.i, label %print_list_body1059.i

print_dict1032.i:                                 ; preds = %dict_find_after989.i
  %putchar2249.i = tail call i32 @putchar(i32 123)
  %dict_len_id1082.i = fptoui double %dict_value1017.i to i32
  %22 = sext i32 %dict_len_id1082.i to i64
  %dict_length_ptr1083.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %22
  %dict_len1084.i = load i32, ptr %dict_length_ptr1083.i, align 4
  %print_dict_keep_going10912362.not.i = icmp eq i32 %dict_len1084.i, 0
  br i1 %print_dict_keep_going10912362.not.i, label %print_dict_after1089.i, label %print_dict_body1088.lr.ph.i

print_dict_body1088.lr.ph.i:                      ; preds = %print_dict1032.i
  %dict_key_values_slot1097.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %22
  %dict_values_slot1105.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %22
  %dict_key_values_base1098.peel.i = load ptr, ptr %dict_key_values_slot1097.i, align 8
  %print_dict_key1100.peel.i = load double, ptr %dict_key_values_base1098.peel.i, align 8
  %dict_values_base1106.peel.i = load ptr, ptr %dict_values_slot1105.i, align 8
  %print_dict_value1108.peel.i = load double, ptr %dict_values_base1106.peel.i, align 8
  %print_inline_number_call1113.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1100.peel.i)
  %print_dict_colon1114.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1115.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1108.peel.i)
  %print_dict_keep_going1091.peel.not.i = icmp eq i32 %dict_len1084.i, 1
  br i1 %print_dict_keep_going1091.peel.not.i, label %print_dict_after1089.i, label %print_dict_body1088.i

print_number1033.i:                               ; preds = %dict_find_after989.i
  %print_number_call1119.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value1017.i)
  br label %print_after1034.i

print_after1034.i:                                ; preds = %print_dict_after1089.i, %print_list_after1060.i, %print_string_11050.i, %print_string_01049.i, %print_false1044.i, %print_true1043.i, %print_number1033.i, %print_string1030.i
  %len_f64.i = uitofp nneg i32 %dict_next_len787.i to double
  %print_number_call1245.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %len_f64.i)
  %putchar2257.i = tail call i32 @putchar(i32 123)
  %print_dict_key1339.peel.i = load double, ptr %dict_key_values_base538.i, align 8
  %print_dict_value1347.peel.i = load double, ptr %dict_values_base544.i, align 8
  %print_inline_number_call1352.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1339.peel.i)
  %print_dict_colon1353.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1354.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1347.peel.i)
  %print_dict_keep_going1330.peel.i = icmp samesign ugt i32 %dict_next_len787.i, 1
  br i1 %print_dict_keep_going1330.peel.i, label %print_dict_body1327.i, label %print_dict_after1328.i

print_true1043.i:                                 ; preds = %print_bool1029.i
  %puts2256.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after1034.i

print_false1044.i:                                ; preds = %print_bool1029.i
  %puts2255.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after1034.i

print_string_01049.i:                             ; preds = %print_string1030.i
  %puts2248.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after1034.i

print_string_11050.i:                             ; preds = %print_string1030.i
  %puts2247.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after1034.i

print_list_body1059.i:                            ; preds = %print_list_body1059.lr.ph.i, %print_list_body1059.i
  %storemerge22532365.i = phi i32 [ %print_list_next1079.i, %print_list_body1059.i ], [ 1, %print_list_body1059.lr.ph.i ]
  %print_list_comma_call1067.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %23 = sext i32 %storemerge22532365.i to i64
  %list_value_ptr1071.i = getelementptr inbounds double, ptr %list_value_base1070.peel.i, i64 %23
  %list_value1075.i = load double, ptr %list_value_ptr1071.i, align 8
  %print_inline_number_call1077.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1075.i)
  %print_list_next1079.i = add nuw i32 %storemerge22532365.i, 1
  %print_list_keep_going1062.i = icmp ult i32 %print_list_next1079.i, %list_len1056.i
  br i1 %print_list_keep_going1062.i, label %print_list_body1059.i, label %print_list_after1060.i, !llvm.loop !7

print_list_after1060.i:                           ; preds = %print_list_body1059.i, %print_list_body1059.lr.ph.i, %print_list1031.i
  %puts2254.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after1034.i

print_dict_body1088.i:                            ; preds = %print_dict_body1088.lr.ph.i, %print_dict_body1088.i
  %storemerge22502363.i = phi i32 [ %print_dict_next1117.i, %print_dict_body1088.i ], [ 1, %print_dict_body1088.lr.ph.i ]
  %print_dict_comma_call1096.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %24 = sext i32 %storemerge22502363.i to i64
  %dict_key_value_ptr1099.i = getelementptr inbounds double, ptr %dict_key_values_base1098.peel.i, i64 %24
  %print_dict_key1100.i = load double, ptr %dict_key_value_ptr1099.i, align 8
  %dict_value_ptr1107.i = getelementptr inbounds double, ptr %dict_values_base1106.peel.i, i64 %24
  %print_dict_value1108.i = load double, ptr %dict_value_ptr1107.i, align 8
  %print_inline_number_call1113.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1100.i)
  %print_dict_colon1114.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1115.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1108.i)
  %print_dict_next1117.i = add nuw i32 %storemerge22502363.i, 1
  %print_dict_keep_going1091.i = icmp ult i32 %print_dict_next1117.i, %dict_len1084.i
  br i1 %print_dict_keep_going1091.i, label %print_dict_body1088.i, label %print_dict_after1089.i, !llvm.loop !8

print_dict_after1089.i:                           ; preds = %print_dict_body1088.i, %print_dict_body1088.lr.ph.i, %print_dict1032.i
  %puts2251.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after1034.i

print_dict_body1327.i:                            ; preds = %print_after1034.i
  %print_dict_comma_call1335.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_value_ptr1338.i = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 8
  %print_dict_key1339.i = load double, ptr %dict_key_value_ptr1338.i, align 8
  %dict_value_ptr1346.i = getelementptr inbounds nuw i8, ptr %dict_values_base544.i, i64 8
  %print_dict_value1347.i = load double, ptr %dict_value_ptr1346.i, align 8
  %print_inline_number_call1352.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1339.i)
  %print_dict_colon1353.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1354.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1347.i)
  %print_dict_keep_going1330.i.not = icmp eq i32 %dict_next_len787.i, 2
  br i1 %print_dict_keep_going1330.i.not, label %print_dict_after1328.i, label %print_dict_body1327.i.1, !llvm.loop !9

print_dict_body1327.i.1:                          ; preds = %print_dict_body1327.i
  %print_dict_comma_call1335.i.1 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_value_ptr1338.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 16
  %print_dict_key1339.i.1 = load double, ptr %dict_key_value_ptr1338.i.1, align 8
  %dict_value_ptr1346.i.1 = getelementptr inbounds nuw i8, ptr %dict_values_base544.i, i64 16
  %print_dict_value1347.i.1 = load double, ptr %dict_value_ptr1346.i.1, align 8
  %print_inline_number_call1352.i.1 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1339.i.1)
  %print_dict_colon1353.i.1 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1354.i.1 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1347.i.1)
  %print_dict_keep_going1330.i.1 = icmp samesign ugt i32 %dict_next_len787.i, 3
  br i1 %print_dict_keep_going1330.i.1, label %print_dict_body1327.i.2, label %print_dict_after1328.i, !llvm.loop !9

print_dict_body1327.i.2:                          ; preds = %print_dict_body1327.i.1
  %print_dict_comma_call1335.i.2 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_value_ptr1338.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 24
  %print_dict_key1339.i.2 = load double, ptr %dict_key_value_ptr1338.i.2, align 8
  %dict_value_ptr1346.i.2 = getelementptr inbounds nuw i8, ptr %dict_values_base544.i, i64 24
  %print_dict_value1347.i.2 = load double, ptr %dict_value_ptr1346.i.2, align 8
  %print_inline_number_call1352.i.2 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1339.i.2)
  %print_dict_colon1353.i.2 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1354.i.2 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1347.i.2)
  %print_dict_keep_going1330.i.2.not = icmp eq i32 %dict_next_len787.i, 4
  br i1 %print_dict_keep_going1330.i.2.not, label %print_dict_after1328.i, label %print_dict_body1327.i.3, !llvm.loop !9

print_dict_body1327.i.3:                          ; preds = %print_dict_body1327.i.2
  %print_dict_comma_call1335.i.3 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_value_ptr1338.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_values_base538.i, i64 32
  %print_dict_key1339.i.3 = load double, ptr %dict_key_value_ptr1338.i.3, align 8
  %dict_value_ptr1346.i.3 = getelementptr inbounds nuw i8, ptr %dict_values_base544.i, i64 32
  %print_dict_value1347.i.3 = load double, ptr %dict_value_ptr1346.i.3, align 8
  %print_inline_number_call1352.i.3 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1339.i.3)
  %print_dict_colon1353.i.3 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1354.i.3 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1347.i.3)
  br label %print_dict_after1328.i

print_dict_after1328.i:                           ; preds = %print_dict_body1327.i, %print_dict_body1327.i.1, %print_dict_body1327.i.2, %print_dict_body1327.i.3, %print_after1034.i
  %puts2259.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  %list_length_ptr1379.i = getelementptr inbounds nuw i8, ptr %list_lengths.i, i64 4
  store i32 0, ptr %list_length_ptr1379.i, align 4
  %list_values_alloc1381.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1382.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot1383.i = getelementptr inbounds nuw i8, ptr %list_value_ptrs.i, i64 8
  store ptr %list_values_alloc1381.i, ptr %list_value_base_slot1383.i, align 8
  store double 0.000000e+00, ptr %list_values_alloc1381.i, align 8
  store i32 4, ptr %list_tags_alloc1382.i, align 4
  store i32 1, ptr %list_length_ptr1379.i, align 4
  %list_value_ptr1439.i = getelementptr inbounds nuw i8, ptr %list_values_alloc1381.i, i64 8
  %list_tag_ptr1442.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc1382.i, i64 4
  store double 1.000000e+00, ptr %list_value_ptr1439.i, align 8
  store i32 4, ptr %list_tag_ptr1442.i, align 4
  store i32 2, ptr %list_length_ptr1379.i, align 4
  %dict_length_ptr1468.i = getelementptr inbounds nuw i8, ptr %dict_lengths.i, i64 4
  store i32 0, ptr %dict_length_ptr1468.i, align 4
  %dict_key_values_alloc1470.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc1471.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc1472.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc1473.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot1474.i = getelementptr inbounds nuw i8, ptr %dict_key_values.i, i64 8
  store ptr %dict_key_values_alloc1470.i, ptr %dict_key_values_slot1474.i, align 8
  %dict_values_slot1476.i = getelementptr inbounds nuw i8, ptr %dict_values.i, i64 8
  store ptr %dict_values_alloc1472.i, ptr %dict_values_slot1476.i, align 8
  %list_value1486.i = load double, ptr %list_values_alloc1381.i, align 8
  %list_tag1487.i = load i32, ptr %list_tags_alloc1382.i, align 4
  store double %list_value1486.i, ptr %dict_key_values_alloc1470.i, align 8
  store i32 %list_tag1487.i, ptr %dict_key_tags_alloc1471.i, align 4
  store double 4.000000e+00, ptr %dict_values_alloc1472.i, align 8
  store i32 0, ptr %dict_value_tags_alloc1473.i, align 4
  store i32 1, ptr %dict_length_ptr1468.i, align 4
  %list_value1560.i = load double, ptr %list_value_ptr1439.i, align 8
  %list_tag1561.i = load i32, ptr %list_tag_ptr1442.i, align 4
  %dict_key_value1578.i = load double, ptr %dict_key_values_alloc1470.i, align 8
  %dict_key_tag1582.i = load i32, ptr %dict_key_tags_alloc1471.i, align 4
  %value_tag_eq1583.i = icmp ne i32 %dict_key_tag1582.i, %list_tag1561.i
  %value_eq1584.i = fcmp une double %dict_key_value1578.i, %list_value1560.i
  %runtime_eq1585.not.i = or i1 %value_eq1584.i, %value_tag_eq1583.i
  %25 = zext i1 %runtime_eq1585.not.i to i64
  %dict_key_value_ptr1615.i = getelementptr inbounds nuw double, ptr %dict_key_values_alloc1470.i, i64 %25
  store double %list_value1560.i, ptr %dict_key_value_ptr1615.i, align 8
  %dict_key_tag_ptr1618.i = getelementptr inbounds nuw i32, ptr %dict_key_tags_alloc1471.i, i64 %25
  store i32 %list_tag1561.i, ptr %dict_key_tag_ptr1618.i, align 4
  %dict_value_ptr1621.i = getelementptr inbounds nuw double, ptr %dict_values_alloc1472.i, i64 %25
  store double 5.000000e+00, ptr %dict_value_ptr1621.i, align 8
  %dict_value_tag_ptr1624.i = getelementptr inbounds nuw i32, ptr %dict_value_tags_alloc1473.i, i64 %25
  store i32 0, ptr %dict_value_tag_ptr1624.i, align 4
  %dict_next_len1626.i = select i1 %runtime_eq1585.not.i, i32 2, i32 1
  store i32 %dict_next_len1626.i, ptr %dict_length_ptr1468.i, align 4
  %dict_key_value1676.i = load double, ptr %dict_key_values_alloc1470.i, align 8
  %dict_key_tag1680.i = load i32, ptr %dict_key_tags_alloc1471.i, align 4
  %value_tag_eq1681.i = icmp ne i32 %dict_key_tag1680.i, 4
  %value_eq1682.i = fcmp une double %dict_key_value1676.i, 0.000000e+00
  %runtime_eq1683.i.not = or i1 %value_eq1682.i, %value_tag_eq1681.i
  %dict_find_next_result1685.i = sext i1 %runtime_eq1683.i.not to i32
  br i1 %runtime_eq1585.not.i, label %dict_find_body1666.i.1, label %dict_find_after1667.i

dict_find_body1666.i.1:                           ; preds = %print_dict_after1328.i
  %dict_key_value_ptr1675.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_alloc1470.i, i64 8
  %dict_key_value1676.i.1 = load double, ptr %dict_key_value_ptr1675.i.1, align 8
  %dict_key_tag_ptr1679.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc1471.i, i64 4
  %dict_key_tag1680.i.1 = load i32, ptr %dict_key_tag_ptr1679.i.1, align 4
  %value_tag_eq1681.i.1 = icmp eq i32 %dict_key_tag1680.i.1, 4
  %value_eq1682.i.1 = fcmp oeq double %dict_key_value1676.i.1, 0.000000e+00
  %runtime_eq1683.i.1 = and i1 %value_eq1682.i.1, %value_tag_eq1681.i.1
  %dict_find_should_store1684.i.1 = and i1 %runtime_eq1683.i.not, %runtime_eq1683.i.1
  %dict_find_next_result1685.i.1 = select i1 %dict_find_should_store1684.i.1, i32 1, i32 %dict_find_next_result1685.i
  br label %dict_find_after1667.i

dict_find_after1667.i:                            ; preds = %dict_find_body1666.i.1, %print_dict_after1328.i
  %dict_find_next_result1685.i.lcssa = phi i32 [ %dict_find_next_result1685.i, %print_dict_after1328.i ], [ %dict_find_next_result1685.i.1, %dict_find_body1666.i.1 ]
  %26 = sext i32 %dict_find_next_result1685.i.lcssa to i64
  %dict_value_ptr1691.i = getelementptr inbounds double, ptr %dict_values_alloc1472.i, i64 %26
  %dict_value_tag_ptr1694.i = getelementptr inbounds i32, ptr %dict_value_tags_alloc1473.i, i64 %26
  %dict_value1695.i = load double, ptr %dict_value_ptr1691.i, align 8
  %dict_value_tag1696.i = load i32, ptr %dict_value_tag_ptr1694.i, align 4
  switch i32 %dict_value_tag1696.i, label %print_number1711.i [
    i32 1, label %print_bool1707.i
    i32 5, label %print_list1709.i
    i32 6, label %print_dict1710.i
    i32 4, label %print_string1708.i
  ]

print_bool1707.i:                                 ; preds = %dict_find_after1667.i
  %bool_true1720.i = fcmp ueq double %dict_value1695.i, 0.000000e+00
  br i1 %bool_true1720.i, label %print_false1722.i, label %print_true1721.i

print_string1708.i:                               ; preds = %dict_find_after1667.i
  %string_id1725.i = fptoui double %dict_value1695.i to i32
  switch i32 %string_id1725.i, label %dict_find_body1846.i [
    i32 0, label %print_string_01727.i
    i32 1, label %print_string_11728.i
  ]

print_list1709.i:                                 ; preds = %dict_find_after1667.i
  %putchar2265.i = tail call i32 @putchar(i32 91)
  %list_len_id1732.i = fptoui double %dict_value1695.i to i32
  %27 = sext i32 %list_len_id1732.i to i64
  %list_length_ptr1733.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %27
  %list_len1734.i = load i32, ptr %list_length_ptr1733.i, align 4
  %print_list_keep_going17402382.not.i = icmp eq i32 %list_len1734.i, 0
  br i1 %print_list_keep_going17402382.not.i, label %print_list_after1738.i, label %print_list_body1737.lr.ph.i

print_list_body1737.lr.ph.i:                      ; preds = %print_list1709.i
  %list_value_base_slot1747.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %27
  %list_value_base1748.peel.i = load ptr, ptr %list_value_base_slot1747.i, align 8
  %list_value1753.peel.i = load double, ptr %list_value_base1748.peel.i, align 8
  %print_inline_number_call1755.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1753.peel.i)
  %print_list_keep_going1740.peel.not.i = icmp eq i32 %list_len1734.i, 1
  br i1 %print_list_keep_going1740.peel.not.i, label %print_list_after1738.i, label %print_list_body1737.i

print_dict1710.i:                                 ; preds = %dict_find_after1667.i
  %putchar2262.i = tail call i32 @putchar(i32 123)
  %dict_len_id1760.i = fptoui double %dict_value1695.i to i32
  %28 = sext i32 %dict_len_id1760.i to i64
  %dict_length_ptr1761.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %28
  %dict_len1762.i = load i32, ptr %dict_length_ptr1761.i, align 4
  %print_dict_keep_going17692380.not.i = icmp eq i32 %dict_len1762.i, 0
  br i1 %print_dict_keep_going17692380.not.i, label %print_dict_after1767.i, label %print_dict_body1766.lr.ph.i

print_dict_body1766.lr.ph.i:                      ; preds = %print_dict1710.i
  %dict_key_values_slot1775.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %28
  %dict_values_slot1783.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %28
  %dict_key_values_base1776.peel.i = load ptr, ptr %dict_key_values_slot1775.i, align 8
  %print_dict_key1778.peel.i = load double, ptr %dict_key_values_base1776.peel.i, align 8
  %dict_values_base1784.peel.i = load ptr, ptr %dict_values_slot1783.i, align 8
  %print_dict_value1786.peel.i = load double, ptr %dict_values_base1784.peel.i, align 8
  %print_inline_number_call1791.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1778.peel.i)
  %print_dict_colon1792.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1793.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1786.peel.i)
  %print_dict_keep_going1769.peel.not.i = icmp eq i32 %dict_len1762.i, 1
  br i1 %print_dict_keep_going1769.peel.not.i, label %print_dict_after1767.i, label %print_dict_body1766.i

print_number1711.i:                               ; preds = %dict_find_after1667.i
  %print_number_call1797.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value1695.i)
  br label %dict_find_body1846.i

print_true1721.i:                                 ; preds = %print_bool1707.i
  %puts2269.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %dict_find_body1846.i

print_false1722.i:                                ; preds = %print_bool1707.i
  %puts2268.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %dict_find_body1846.i

print_string_01727.i:                             ; preds = %print_string1708.i
  %puts2261.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %dict_find_body1846.i

print_string_11728.i:                             ; preds = %print_string1708.i
  %puts2260.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %dict_find_body1846.i

print_list_body1737.i:                            ; preds = %print_list_body1737.lr.ph.i, %print_list_body1737.i
  %storemerge22662383.i = phi i32 [ %print_list_next1757.i, %print_list_body1737.i ], [ 1, %print_list_body1737.lr.ph.i ]
  %print_list_comma_call1745.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %29 = sext i32 %storemerge22662383.i to i64
  %list_value_ptr1749.i = getelementptr inbounds double, ptr %list_value_base1748.peel.i, i64 %29
  %list_value1753.i = load double, ptr %list_value_ptr1749.i, align 8
  %print_inline_number_call1755.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1753.i)
  %print_list_next1757.i = add nuw i32 %storemerge22662383.i, 1
  %print_list_keep_going1740.i = icmp ult i32 %print_list_next1757.i, %list_len1734.i
  br i1 %print_list_keep_going1740.i, label %print_list_body1737.i, label %print_list_after1738.i, !llvm.loop !10

print_list_after1738.i:                           ; preds = %print_list_body1737.i, %print_list_body1737.lr.ph.i, %print_list1709.i
  %puts2267.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %dict_find_body1846.i

print_dict_body1766.i:                            ; preds = %print_dict_body1766.lr.ph.i, %print_dict_body1766.i
  %storemerge22632381.i = phi i32 [ %print_dict_next1795.i, %print_dict_body1766.i ], [ 1, %print_dict_body1766.lr.ph.i ]
  %print_dict_comma_call1774.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %30 = sext i32 %storemerge22632381.i to i64
  %dict_key_value_ptr1777.i = getelementptr inbounds double, ptr %dict_key_values_base1776.peel.i, i64 %30
  %print_dict_key1778.i = load double, ptr %dict_key_value_ptr1777.i, align 8
  %dict_value_ptr1785.i = getelementptr inbounds double, ptr %dict_values_base1784.peel.i, i64 %30
  %print_dict_value1786.i = load double, ptr %dict_value_ptr1785.i, align 8
  %print_inline_number_call1791.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1778.i)
  %print_dict_colon1792.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1793.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1786.i)
  %print_dict_next1795.i = add nuw i32 %storemerge22632381.i, 1
  %print_dict_keep_going1769.i = icmp ult i32 %print_dict_next1795.i, %dict_len1762.i
  br i1 %print_dict_keep_going1769.i, label %print_dict_body1766.i, label %print_dict_after1767.i, !llvm.loop !11

print_dict_after1767.i:                           ; preds = %print_dict_body1766.i, %print_dict_body1766.lr.ph.i, %print_dict1710.i
  %puts2264.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %dict_find_body1846.i

dict_find_body1846.i:                             ; preds = %print_string1708.i, %print_number1711.i, %print_true1721.i, %print_false1722.i, %print_string_01727.i, %print_string_11728.i, %print_list_after1738.i, %print_dict_after1767.i
  %dict_key_value1856.i = load double, ptr %dict_key_values_alloc1470.i, align 8
  %dict_key_tag1860.i = load i32, ptr %dict_key_tags_alloc1471.i, align 4
  %value_tag_eq1861.i = icmp ne i32 %dict_key_tag1860.i, 4
  %value_eq1862.i = fcmp une double %dict_key_value1856.i, 1.000000e+00
  %runtime_eq1863.i.not = or i1 %value_eq1862.i, %value_tag_eq1861.i
  %dict_find_next_result1865.i = sext i1 %runtime_eq1863.i.not to i32
  br i1 %runtime_eq1585.not.i, label %dict_find_body1846.i.1, label %dict_find_after1847.i

dict_find_body1846.i.1:                           ; preds = %dict_find_body1846.i
  %dict_key_value_ptr1855.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_alloc1470.i, i64 8
  %dict_key_value1856.i.1 = load double, ptr %dict_key_value_ptr1855.i.1, align 8
  %dict_key_tag_ptr1859.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc1471.i, i64 4
  %dict_key_tag1860.i.1 = load i32, ptr %dict_key_tag_ptr1859.i.1, align 4
  %value_tag_eq1861.i.1 = icmp eq i32 %dict_key_tag1860.i.1, 4
  %value_eq1862.i.1 = fcmp oeq double %dict_key_value1856.i.1, 1.000000e+00
  %runtime_eq1863.i.1 = and i1 %value_eq1862.i.1, %value_tag_eq1861.i.1
  %dict_find_should_store1864.i.1 = and i1 %runtime_eq1863.i.not, %runtime_eq1863.i.1
  %dict_find_next_result1865.i.1 = select i1 %dict_find_should_store1864.i.1, i32 1, i32 %dict_find_next_result1865.i
  br label %dict_find_after1847.i

dict_find_after1847.i:                            ; preds = %dict_find_body1846.i.1, %dict_find_body1846.i
  %dict_find_next_result1865.i.lcssa = phi i32 [ %dict_find_next_result1865.i, %dict_find_body1846.i ], [ %dict_find_next_result1865.i.1, %dict_find_body1846.i.1 ]
  %dict_not_found1869.i = icmp eq i32 %dict_find_next_result1865.i.lcssa, -1
  %dict_store_index1890.i = select i1 %dict_not_found1869.i, i32 %dict_next_len1626.i, i32 %dict_find_next_result1865.i.lcssa
  %dict_key_values_base1892.i = load ptr, ptr %dict_key_values_slot1474.i, align 8
  %31 = sext i32 %dict_store_index1890.i to i64
  %dict_key_value_ptr1893.i = getelementptr inbounds double, ptr %dict_key_values_base1892.i, i64 %31
  store double 1.000000e+00, ptr %dict_key_value_ptr1893.i, align 8
  %dict_key_tag_ptr1896.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc1471.i, i64 %31
  store i32 4, ptr %dict_key_tag_ptr1896.i, align 4
  %dict_values_base1898.i = load ptr, ptr %dict_values_slot1476.i, align 8
  %dict_value_ptr1899.i = getelementptr inbounds double, ptr %dict_values_base1898.i, i64 %31
  store double 8.000000e+00, ptr %dict_value_ptr1899.i, align 8
  %dict_value_tag_ptr1902.i = getelementptr inbounds i32, ptr %dict_value_tags_alloc1473.i, i64 %31
  store i32 0, ptr %dict_value_tag_ptr1902.i, align 4
  %dict_len_inc1903.i = zext i1 %dict_not_found1869.i to i32
  %dict_next_len1904.i = add nuw nsw i32 %dict_next_len1626.i, %dict_len_inc1903.i
  store i32 %dict_next_len1904.i, ptr %dict_length_ptr1468.i, align 4
  %dict_key_value1944.i = load double, ptr %dict_key_values_base1892.i, align 8
  %dict_key_tag1948.i = load i32, ptr %dict_key_tags_alloc1471.i, align 4
  %value_tag_eq1949.i = icmp ne i32 %dict_key_tag1948.i, 4
  %value_eq1950.i = fcmp une double %dict_key_value1944.i, 1.000000e+00
  %runtime_eq1951.i.not = or i1 %value_eq1950.i, %value_tag_eq1949.i
  %dict_find_next_result1953.i = sext i1 %runtime_eq1951.i.not to i32
  %dict_find_keep_going1937.i = icmp samesign ugt i32 %dict_next_len1904.i, 1
  br i1 %dict_find_keep_going1937.i, label %dict_find_body1934.i.1, label %dict_find_after1935.i

dict_find_body1934.i.1:                           ; preds = %dict_find_after1847.i
  %dict_key_value_ptr1943.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_values_base1892.i, i64 8
  %dict_key_value1944.i.1 = load double, ptr %dict_key_value_ptr1943.i.1, align 8
  %dict_key_tag_ptr1947.i.1 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc1471.i, i64 4
  %dict_key_tag1948.i.1 = load i32, ptr %dict_key_tag_ptr1947.i.1, align 4
  %value_tag_eq1949.i.1 = icmp eq i32 %dict_key_tag1948.i.1, 4
  %value_eq1950.i.1 = fcmp oeq double %dict_key_value1944.i.1, 1.000000e+00
  %runtime_eq1951.i.1 = and i1 %value_eq1950.i.1, %value_tag_eq1949.i.1
  %dict_find_should_store1952.i.1 = and i1 %runtime_eq1951.i.not, %runtime_eq1951.i.1
  %dict_find_next_result1953.i.1 = select i1 %dict_find_should_store1952.i.1, i32 1, i32 %dict_find_next_result1953.i
  %dict_find_keep_going1937.i.1.not = icmp eq i32 %dict_next_len1904.i, 2
  br i1 %dict_find_keep_going1937.i.1.not, label %dict_find_after1935.i, label %dict_find_body1934.i.2

dict_find_body1934.i.2:                           ; preds = %dict_find_body1934.i.1
  %dict_find_not_found_yet1940.i.2 = xor i1 %dict_find_should_store1952.i.1, %runtime_eq1951.i.not
  %dict_key_value_ptr1943.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_values_base1892.i, i64 16
  %dict_key_value1944.i.2 = load double, ptr %dict_key_value_ptr1943.i.2, align 8
  %dict_key_tag_ptr1947.i.2 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc1471.i, i64 8
  %dict_key_tag1948.i.2 = load i32, ptr %dict_key_tag_ptr1947.i.2, align 4
  %value_tag_eq1949.i.2 = icmp eq i32 %dict_key_tag1948.i.2, 4
  %value_eq1950.i.2 = fcmp oeq double %dict_key_value1944.i.2, 1.000000e+00
  %runtime_eq1951.i.2 = and i1 %value_eq1950.i.2, %value_tag_eq1949.i.2
  %dict_find_should_store1952.i.2 = and i1 %dict_find_not_found_yet1940.i.2, %runtime_eq1951.i.2
  %dict_find_next_result1953.i.2 = select i1 %dict_find_should_store1952.i.2, i32 2, i32 %dict_find_next_result1953.i.1
  %dict_find_keep_going1937.i.2 = icmp samesign ugt i32 %dict_next_len1904.i, 3
  br i1 %dict_find_keep_going1937.i.2, label %dict_find_body1934.i.3, label %dict_find_after1935.i

dict_find_body1934.i.3:                           ; preds = %dict_find_body1934.i.2
  %dict_find_not_found_yet1940.i.3 = icmp eq i32 %dict_find_next_result1953.i.2, -1
  %dict_key_value_ptr1943.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_values_base1892.i, i64 24
  %dict_key_value1944.i.3 = load double, ptr %dict_key_value_ptr1943.i.3, align 8
  %dict_key_tag_ptr1947.i.3 = getelementptr inbounds nuw i8, ptr %dict_key_tags_alloc1471.i, i64 12
  %dict_key_tag1948.i.3 = load i32, ptr %dict_key_tag_ptr1947.i.3, align 4
  %value_tag_eq1949.i.3 = icmp eq i32 %dict_key_tag1948.i.3, 4
  %value_eq1950.i.3 = fcmp oeq double %dict_key_value1944.i.3, 1.000000e+00
  %runtime_eq1951.i.3 = and i1 %value_eq1950.i.3, %value_tag_eq1949.i.3
  %dict_find_should_store1952.i.3 = and i1 %dict_find_not_found_yet1940.i.3, %runtime_eq1951.i.3
  %dict_find_next_result1953.i.3 = select i1 %dict_find_should_store1952.i.3, i32 3, i32 %dict_find_next_result1953.i.2
  br label %dict_find_after1935.i

dict_find_after1935.i:                            ; preds = %dict_find_body1934.i.3, %dict_find_body1934.i.2, %dict_find_body1934.i.1, %dict_find_after1847.i
  %dict_find_next_result1953.i.lcssa = phi i32 [ %dict_find_next_result1953.i, %dict_find_after1847.i ], [ %dict_find_next_result1953.i.1, %dict_find_body1934.i.1 ], [ %dict_find_next_result1953.i.2, %dict_find_body1934.i.2 ], [ %dict_find_next_result1953.i.3, %dict_find_body1934.i.3 ]
  %32 = sext i32 %dict_find_next_result1953.i.lcssa to i64
  %dict_value_ptr1959.i = getelementptr inbounds double, ptr %dict_values_base1898.i, i64 %32
  %dict_value_tag_ptr1962.i = getelementptr inbounds i32, ptr %dict_value_tags_alloc1473.i, i64 %32
  %dict_value1963.i = load double, ptr %dict_value_ptr1959.i, align 8
  %dict_value_tag1964.i = load i32, ptr %dict_value_tag_ptr1962.i, align 4
  switch i32 %dict_value_tag1964.i, label %print_number1979.i [
    i32 1, label %print_bool1975.i
    i32 5, label %print_list1977.i
    i32 6, label %print_dict1978.i
    i32 4, label %print_string1976.i
  ]

print_bool1975.i:                                 ; preds = %dict_find_after1935.i
  %bool_true1988.i = fcmp ueq double %dict_value1963.i, 0.000000e+00
  br i1 %bool_true1988.i, label %print_false1990.i, label %print_true1989.i

print_string1976.i:                               ; preds = %dict_find_after1935.i
  %string_id1993.i = fptoui double %dict_value1963.i to i32
  switch i32 %string_id1993.i, label %py_main.exit [
    i32 0, label %print_string_01995.i
    i32 1, label %print_string_11996.i
  ]

print_list1977.i:                                 ; preds = %dict_find_after1935.i
  %putchar2275.i = tail call i32 @putchar(i32 91)
  %list_len_id2000.i = fptoui double %dict_value1963.i to i32
  %33 = sext i32 %list_len_id2000.i to i64
  %list_length_ptr2001.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %33
  %list_len2002.i = load i32, ptr %list_length_ptr2001.i, align 4
  %print_list_keep_going20082400.not.i = icmp eq i32 %list_len2002.i, 0
  br i1 %print_list_keep_going20082400.not.i, label %print_list_after2006.i, label %print_list_body2005.lr.ph.i

print_list_body2005.lr.ph.i:                      ; preds = %print_list1977.i
  %list_value_base_slot2015.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %33
  %list_value_base2016.peel.i = load ptr, ptr %list_value_base_slot2015.i, align 8
  %list_value2021.peel.i = load double, ptr %list_value_base2016.peel.i, align 8
  %print_inline_number_call2023.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value2021.peel.i)
  %print_list_keep_going2008.peel.not.i = icmp eq i32 %list_len2002.i, 1
  br i1 %print_list_keep_going2008.peel.not.i, label %print_list_after2006.i, label %print_list_body2005.i

print_dict1978.i:                                 ; preds = %dict_find_after1935.i
  %putchar2272.i = tail call i32 @putchar(i32 123)
  %dict_len_id2028.i = fptoui double %dict_value1963.i to i32
  %34 = sext i32 %dict_len_id2028.i to i64
  %dict_length_ptr2029.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %34
  %dict_len2030.i = load i32, ptr %dict_length_ptr2029.i, align 4
  %print_dict_keep_going20372398.not.i = icmp eq i32 %dict_len2030.i, 0
  br i1 %print_dict_keep_going20372398.not.i, label %print_dict_after2035.i, label %print_dict_body2034.lr.ph.i

print_dict_body2034.lr.ph.i:                      ; preds = %print_dict1978.i
  %dict_key_values_slot2043.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %34
  %dict_values_slot2051.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %34
  %dict_key_values_base2044.peel.i = load ptr, ptr %dict_key_values_slot2043.i, align 8
  %print_dict_key2046.peel.i = load double, ptr %dict_key_values_base2044.peel.i, align 8
  %dict_values_base2052.peel.i = load ptr, ptr %dict_values_slot2051.i, align 8
  %print_dict_value2054.peel.i = load double, ptr %dict_values_base2052.peel.i, align 8
  %print_inline_number_call2059.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key2046.peel.i)
  %print_dict_colon2060.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call2061.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value2054.peel.i)
  %print_dict_keep_going2037.peel.not.i = icmp eq i32 %dict_len2030.i, 1
  br i1 %print_dict_keep_going2037.peel.not.i, label %print_dict_after2035.i, label %print_dict_body2034.i

print_number1979.i:                               ; preds = %dict_find_after1935.i
  %print_number_call2065.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value1963.i)
  br label %py_main.exit

print_true1989.i:                                 ; preds = %print_bool1975.i
  %puts2279.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %py_main.exit

print_false1990.i:                                ; preds = %print_bool1975.i
  %puts2278.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %py_main.exit

print_string_01995.i:                             ; preds = %print_string1976.i
  %puts2271.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %py_main.exit

print_string_11996.i:                             ; preds = %print_string1976.i
  %puts2270.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %py_main.exit

print_list_body2005.i:                            ; preds = %print_list_body2005.lr.ph.i, %print_list_body2005.i
  %storemerge22762401.i = phi i32 [ %print_list_next2025.i, %print_list_body2005.i ], [ 1, %print_list_body2005.lr.ph.i ]
  %print_list_comma_call2013.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %35 = sext i32 %storemerge22762401.i to i64
  %list_value_ptr2017.i = getelementptr inbounds double, ptr %list_value_base2016.peel.i, i64 %35
  %list_value2021.i = load double, ptr %list_value_ptr2017.i, align 8
  %print_inline_number_call2023.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value2021.i)
  %print_list_next2025.i = add nuw i32 %storemerge22762401.i, 1
  %print_list_keep_going2008.i = icmp ult i32 %print_list_next2025.i, %list_len2002.i
  br i1 %print_list_keep_going2008.i, label %print_list_body2005.i, label %print_list_after2006.i, !llvm.loop !12

print_list_after2006.i:                           ; preds = %print_list_body2005.i, %print_list_body2005.lr.ph.i, %print_list1977.i
  %puts2277.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %py_main.exit

print_dict_body2034.i:                            ; preds = %print_dict_body2034.lr.ph.i, %print_dict_body2034.i
  %storemerge22732399.i = phi i32 [ %print_dict_next2063.i, %print_dict_body2034.i ], [ 1, %print_dict_body2034.lr.ph.i ]
  %print_dict_comma_call2042.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %36 = sext i32 %storemerge22732399.i to i64
  %dict_key_value_ptr2045.i = getelementptr inbounds double, ptr %dict_key_values_base2044.peel.i, i64 %36
  %print_dict_key2046.i = load double, ptr %dict_key_value_ptr2045.i, align 8
  %dict_value_ptr2053.i = getelementptr inbounds double, ptr %dict_values_base2052.peel.i, i64 %36
  %print_dict_value2054.i = load double, ptr %dict_value_ptr2053.i, align 8
  %print_inline_number_call2059.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key2046.i)
  %print_dict_colon2060.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call2061.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value2054.i)
  %print_dict_next2063.i = add nuw i32 %storemerge22732399.i, 1
  %print_dict_keep_going2037.i = icmp ult i32 %print_dict_next2063.i, %dict_len2030.i
  br i1 %print_dict_keep_going2037.i, label %print_dict_body2034.i, label %print_dict_after2035.i, !llvm.loop !13

print_dict_after2035.i:                           ; preds = %print_dict_body2034.i, %print_dict_body2034.lr.ph.i, %print_dict1978.i
  %puts2274.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_string1976.i, %print_number1979.i, %print_true1989.i, %print_false1990.i, %print_string_01995.i, %print_string_11996.i, %print_list_after2006.i, %print_dict_after2035.i
  %list_value_base2088.i = load ptr, ptr %list_value_ptrs.i, align 8
  tail call void @free(ptr %list_value_base2088.i)
  tail call void @free(ptr %list_tags_alloc.i)
  %list_value_base2088.1.i = load ptr, ptr %list_value_base_slot1383.i, align 8
  tail call void @free(ptr %list_value_base2088.1.i)
  tail call void @free(ptr %list_tags_alloc1382.i)
  %dict_key_values_base2093.i = load ptr, ptr %dict_key_values.i, align 8
  %dict_values_base2097.i = load ptr, ptr %dict_values.i, align 8
  tail call void @free(ptr %dict_key_values_base2093.i)
  tail call void @free(ptr %dict_key_tags_alloc.i)
  tail call void @free(ptr %dict_values_base2097.i)
  tail call void @free(ptr %dict_value_tags_alloc.i)
  tail call void @free(ptr %dict_key_values_base1892.i)
  tail call void @free(ptr %dict_key_tags_alloc1471.i)
  tail call void @free(ptr %dict_values_base1898.i)
  tail call void @free(ptr %dict_value_tags_alloc1473.i)
  call void @llvm.lifetime.end.p0(i64 128, ptr nonnull %list_value_ptrs.i)
  call void @llvm.lifetime.end.p0(i64 64, ptr nonnull %list_lengths.i)
  call void @llvm.lifetime.end.p0(i64 128, ptr nonnull %dict_key_values.i)
  call void @llvm.lifetime.end.p0(i64 128, ptr nonnull %dict_values.i)
  call void @llvm.lifetime.end.p0(i64 64, ptr nonnull %dict_lengths.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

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
!7 = distinct !{!7, !1}
!8 = distinct !{!8, !1}
!9 = distinct !{!9, !1}
!10 = distinct !{!10, !1}
!11 = distinct !{!11, !1}
!12 = distinct !{!12, !1}
!13 = distinct !{!13, !1}
