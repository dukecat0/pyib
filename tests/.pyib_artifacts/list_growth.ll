; ModuleID = 'pyib'
source_filename = "pyib"

@dict_comma.49 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.51 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.52 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.67 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.79 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.80 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.81 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.82 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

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
  br label %for12_yield.i

b28.i:                                            ; preds = %list_grow_after.i
  store i32 45, ptr %list_lengths.i, align 4
  store ptr %list_value_base89974.i, ptr %list_value_ptrs.i, align 8
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double 4.500000e+01)
  %list_value185.i = load double, ptr %list_value_base89974.i, align 8
  %list_tag186.i = load i32, ptr %list_tag_base92976.i, align 4
  switch i32 %list_tag186.i, label %print_number201.i [
    i32 1, label %print_bool197.i
    i32 5, label %print_list199.i
    i32 6, label %print_dict200.i
    i32 4, label %print_after202.i
  ]

for12_yield.i:                                    ; preds = %list_grow_after.i, %entry
  %iter12_current.0981.int.i = phi i32 [ 0, %entry ], [ %iter_next.int.i, %list_grow_after.i ]
  %list_capacities.sroa.0.0980.i = phi i32 [ 8, %entry ], [ %list_capacities.sroa.0.1.i, %list_grow_after.i ]
  %list_value_base89973978.i = phi ptr [ %list_values_alloc.i, %entry ], [ %list_value_base89974.i, %list_grow_after.i ]
  %list_tag_base92975977.i = phi ptr [ %list_tags_alloc.i, %entry ], [ %list_tag_base92976.i, %list_grow_after.i ]
  %indvar.conv.i = uitofp nneg i32 %iter12_current.0981.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter12_current.0981.int.i, 1
  %list_needs_growth.not.i = icmp ult i32 %iter12_current.0981.int.i, %list_capacities.sroa.0.0980.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %for12_yield.i
  %list_capacity_doubled.i = shl i32 %list_capacities.sroa.0.0980.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %iter_next.int.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %new_list_values.i = tail call ptr @realloc(ptr %list_value_base89973978.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tag_base92975977.i, i32 %list_tag_bytes.i)
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %for12_yield.i
  %list_tag_base92976.i = phi ptr [ %list_tag_base92975977.i, %for12_yield.i ], [ %new_list_tags.i, %list_grow.i ]
  %list_value_base89974.i = phi ptr [ %list_value_base89973978.i, %for12_yield.i ], [ %new_list_values.i, %list_grow.i ]
  %list_capacities.sroa.0.1.i = phi i32 [ %list_capacities.sroa.0.0980.i, %for12_yield.i ], [ %list_new_capacity.i, %list_grow.i ]
  %0 = zext nneg i32 %iter12_current.0981.int.i to i64
  %list_value_ptr90.i = getelementptr inbounds nuw double, ptr %list_value_base89974.i, i64 %0
  %list_tag_ptr93.i = getelementptr inbounds nuw i32, ptr %list_tag_base92976.i, i64 %0
  store double %indvar.conv.i, ptr %list_value_ptr90.i, align 8
  store i32 0, ptr %list_tag_ptr93.i, align 4
  %iter_has_next.i = icmp samesign ult i32 %iter12_current.0981.int.i, 44
  br i1 %iter_has_next.i, label %for12_yield.i, label %b28.i

print_bool197.i:                                  ; preds = %b28.i
  %bool_true210.i = fcmp ueq double %list_value185.i, 0.000000e+00
  br i1 %bool_true210.i, label %print_false212.i, label %print_true211.i

print_list199.i:                                  ; preds = %b28.i
  %putchar940.i = tail call i32 @putchar(i32 91)
  %list_len_id218.i = fptoui double %list_value185.i to i32
  %1 = sext i32 %list_len_id218.i to i64
  %list_length_ptr219.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %1
  %list_len220.i = load i32, ptr %list_length_ptr219.i, align 4
  %print_list_keep_going226984.not.i = icmp eq i32 %list_len220.i, 0
  br i1 %print_list_keep_going226984.not.i, label %print_list_after224.i, label %print_list_body223.lr.ph.i

print_list_body223.lr.ph.i:                       ; preds = %print_list199.i
  %list_value_base_slot233.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %1
  %list_value_base234.peel.i = load ptr, ptr %list_value_base_slot233.i, align 8
  %list_value239.peel.i = load double, ptr %list_value_base234.peel.i, align 8
  %print_inline_number_call241.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value239.peel.i)
  %print_list_keep_going226.peel.not.i = icmp eq i32 %list_len220.i, 1
  br i1 %print_list_keep_going226.peel.not.i, label %print_list_after224.i, label %print_list_body223.i

print_dict200.i:                                  ; preds = %b28.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id246.i = fptoui double %list_value185.i to i32
  %2 = sext i32 %dict_len_id246.i to i64
  %dict_length_ptr247.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %2
  %dict_len248.i = load i32, ptr %dict_length_ptr247.i, align 4
  %print_dict_keep_going255982.not.i = icmp eq i32 %dict_len248.i, 0
  br i1 %print_dict_keep_going255982.not.i, label %print_dict_after253.i, label %print_dict_body252.lr.ph.i

print_dict_body252.lr.ph.i:                       ; preds = %print_dict200.i
  %dict_key_values_slot261.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %2
  %dict_values_slot269.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %2
  %dict_key_values_base262.peel.i = load ptr, ptr %dict_key_values_slot261.i, align 8
  %print_dict_key264.peel.i = load double, ptr %dict_key_values_base262.peel.i, align 8
  %dict_values_base270.peel.i = load ptr, ptr %dict_values_slot269.i, align 8
  %print_dict_value272.peel.i = load double, ptr %dict_values_base270.peel.i, align 8
  %print_inline_number_call277.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key264.peel.i)
  %print_dict_colon278.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call279.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value272.peel.i)
  %print_dict_keep_going255.peel.not.i = icmp eq i32 %dict_len248.i, 1
  br i1 %print_dict_keep_going255.peel.not.i, label %print_dict_after253.i, label %print_dict_body252.i

print_number201.i:                                ; preds = %b28.i
  %print_number_call283.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value185.i)
  br label %print_after202.i

print_after202.i:                                 ; preds = %print_dict_after253.i, %print_list_after224.i, %print_false212.i, %print_true211.i, %print_number201.i, %b28.i
  %list_value_ptr320.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 248
  %list_tag_ptr323.i = getelementptr inbounds nuw i8, ptr %list_tag_base92976.i, i64 124
  %list_value324.i = load double, ptr %list_value_ptr320.i, align 8
  %list_tag325.i = load i32, ptr %list_tag_ptr323.i, align 4
  switch i32 %list_tag325.i, label %print_number340.i [
    i32 1, label %print_bool336.i
    i32 5, label %print_list338.i
    i32 6, label %print_dict339.i
    i32 4, label %print_after341.i
  ]

print_true211.i:                                  ; preds = %print_bool197.i
  %puts944.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after202.i

print_false212.i:                                 ; preds = %print_bool197.i
  %puts943.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after202.i

print_list_body223.i:                             ; preds = %print_list_body223.lr.ph.i, %print_list_body223.i
  %storemerge941985.i = phi i32 [ %print_list_next243.i, %print_list_body223.i ], [ 1, %print_list_body223.lr.ph.i ]
  %print_list_comma_call231.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %3 = sext i32 %storemerge941985.i to i64
  %list_value_ptr235.i = getelementptr inbounds double, ptr %list_value_base234.peel.i, i64 %3
  %list_value239.i = load double, ptr %list_value_ptr235.i, align 8
  %print_inline_number_call241.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value239.i)
  %print_list_next243.i = add nuw i32 %storemerge941985.i, 1
  %print_list_keep_going226.i = icmp ult i32 %print_list_next243.i, %list_len220.i
  br i1 %print_list_keep_going226.i, label %print_list_body223.i, label %print_list_after224.i, !llvm.loop !0

print_list_after224.i:                            ; preds = %print_list_body223.i, %print_list_body223.lr.ph.i, %print_list199.i
  %puts942.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after202.i

print_dict_body252.i:                             ; preds = %print_dict_body252.lr.ph.i, %print_dict_body252.i
  %storemerge983.i = phi i32 [ %print_dict_next281.i, %print_dict_body252.i ], [ 1, %print_dict_body252.lr.ph.i ]
  %print_dict_comma_call260.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %4 = sext i32 %storemerge983.i to i64
  %dict_key_value_ptr263.i = getelementptr inbounds double, ptr %dict_key_values_base262.peel.i, i64 %4
  %print_dict_key264.i = load double, ptr %dict_key_value_ptr263.i, align 8
  %dict_value_ptr271.i = getelementptr inbounds double, ptr %dict_values_base270.peel.i, i64 %4
  %print_dict_value272.i = load double, ptr %dict_value_ptr271.i, align 8
  %print_inline_number_call277.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key264.i)
  %print_dict_colon278.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call279.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value272.i)
  %print_dict_next281.i = add nuw i32 %storemerge983.i, 1
  %print_dict_keep_going255.i = icmp ult i32 %print_dict_next281.i, %dict_len248.i
  br i1 %print_dict_keep_going255.i, label %print_dict_body252.i, label %print_dict_after253.i, !llvm.loop !2

print_dict_after253.i:                            ; preds = %print_dict_body252.i, %print_dict_body252.lr.ph.i, %print_dict200.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after202.i

print_bool336.i:                                  ; preds = %print_after202.i
  %bool_true349.i = fcmp ueq double %list_value324.i, 0.000000e+00
  br i1 %bool_true349.i, label %print_false351.i, label %print_true350.i

print_list338.i:                                  ; preds = %print_after202.i
  %putchar948.i = tail call i32 @putchar(i32 91)
  %list_len_id357.i = fptoui double %list_value324.i to i32
  %5 = sext i32 %list_len_id357.i to i64
  %list_length_ptr358.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %5
  %list_len359.i = load i32, ptr %list_length_ptr358.i, align 4
  %print_list_keep_going365988.not.i = icmp eq i32 %list_len359.i, 0
  br i1 %print_list_keep_going365988.not.i, label %print_list_after363.i, label %print_list_body362.lr.ph.i

print_list_body362.lr.ph.i:                       ; preds = %print_list338.i
  %list_value_base_slot372.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %5
  %list_value_base373.peel.i = load ptr, ptr %list_value_base_slot372.i, align 8
  %list_value378.peel.i = load double, ptr %list_value_base373.peel.i, align 8
  %print_inline_number_call380.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value378.peel.i)
  %print_list_keep_going365.peel.not.i = icmp eq i32 %list_len359.i, 1
  br i1 %print_list_keep_going365.peel.not.i, label %print_list_after363.i, label %print_list_body362.i

print_dict339.i:                                  ; preds = %print_after202.i
  %putchar945.i = tail call i32 @putchar(i32 123)
  %dict_len_id385.i = fptoui double %list_value324.i to i32
  %6 = sext i32 %dict_len_id385.i to i64
  %dict_length_ptr386.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %6
  %dict_len387.i = load i32, ptr %dict_length_ptr386.i, align 4
  %print_dict_keep_going394986.not.i = icmp eq i32 %dict_len387.i, 0
  br i1 %print_dict_keep_going394986.not.i, label %print_dict_after392.i, label %print_dict_body391.lr.ph.i

print_dict_body391.lr.ph.i:                       ; preds = %print_dict339.i
  %dict_key_values_slot400.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %6
  %dict_values_slot408.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %6
  %dict_key_values_base401.peel.i = load ptr, ptr %dict_key_values_slot400.i, align 8
  %print_dict_key403.peel.i = load double, ptr %dict_key_values_base401.peel.i, align 8
  %dict_values_base409.peel.i = load ptr, ptr %dict_values_slot408.i, align 8
  %print_dict_value411.peel.i = load double, ptr %dict_values_base409.peel.i, align 8
  %print_inline_number_call416.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key403.peel.i)
  %print_dict_colon417.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call418.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value411.peel.i)
  %print_dict_keep_going394.peel.not.i = icmp eq i32 %dict_len387.i, 1
  br i1 %print_dict_keep_going394.peel.not.i, label %print_dict_after392.i, label %print_dict_body391.i

print_number340.i:                                ; preds = %print_after202.i
  %print_number_call422.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value324.i)
  br label %print_after341.i

print_after341.i:                                 ; preds = %print_dict_after392.i, %print_list_after363.i, %print_false351.i, %print_true350.i, %print_number340.i, %print_after202.i
  %list_value_ptr459.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 256
  %list_tag_ptr462.i = getelementptr inbounds nuw i8, ptr %list_tag_base92976.i, i64 128
  %list_value463.i = load double, ptr %list_value_ptr459.i, align 8
  %list_tag464.i = load i32, ptr %list_tag_ptr462.i, align 4
  switch i32 %list_tag464.i, label %print_number479.i [
    i32 1, label %print_bool475.i
    i32 5, label %print_list477.i
    i32 6, label %print_dict478.i
    i32 4, label %print_after480.i
  ]

print_true350.i:                                  ; preds = %print_bool336.i
  %puts952.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after341.i

print_false351.i:                                 ; preds = %print_bool336.i
  %puts951.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after341.i

print_list_body362.i:                             ; preds = %print_list_body362.lr.ph.i, %print_list_body362.i
  %storemerge949989.i = phi i32 [ %print_list_next382.i, %print_list_body362.i ], [ 1, %print_list_body362.lr.ph.i ]
  %print_list_comma_call370.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %7 = sext i32 %storemerge949989.i to i64
  %list_value_ptr374.i = getelementptr inbounds double, ptr %list_value_base373.peel.i, i64 %7
  %list_value378.i = load double, ptr %list_value_ptr374.i, align 8
  %print_inline_number_call380.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value378.i)
  %print_list_next382.i = add nuw i32 %storemerge949989.i, 1
  %print_list_keep_going365.i = icmp ult i32 %print_list_next382.i, %list_len359.i
  br i1 %print_list_keep_going365.i, label %print_list_body362.i, label %print_list_after363.i, !llvm.loop !3

print_list_after363.i:                            ; preds = %print_list_body362.i, %print_list_body362.lr.ph.i, %print_list338.i
  %puts950.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after341.i

print_dict_body391.i:                             ; preds = %print_dict_body391.lr.ph.i, %print_dict_body391.i
  %storemerge946987.i = phi i32 [ %print_dict_next420.i, %print_dict_body391.i ], [ 1, %print_dict_body391.lr.ph.i ]
  %print_dict_comma_call399.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %8 = sext i32 %storemerge946987.i to i64
  %dict_key_value_ptr402.i = getelementptr inbounds double, ptr %dict_key_values_base401.peel.i, i64 %8
  %print_dict_key403.i = load double, ptr %dict_key_value_ptr402.i, align 8
  %dict_value_ptr410.i = getelementptr inbounds double, ptr %dict_values_base409.peel.i, i64 %8
  %print_dict_value411.i = load double, ptr %dict_value_ptr410.i, align 8
  %print_inline_number_call416.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key403.i)
  %print_dict_colon417.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call418.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value411.i)
  %print_dict_next420.i = add nuw i32 %storemerge946987.i, 1
  %print_dict_keep_going394.i = icmp ult i32 %print_dict_next420.i, %dict_len387.i
  br i1 %print_dict_keep_going394.i, label %print_dict_body391.i, label %print_dict_after392.i, !llvm.loop !4

print_dict_after392.i:                            ; preds = %print_dict_body391.i, %print_dict_body391.lr.ph.i, %print_dict339.i
  %puts947.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after341.i

print_bool475.i:                                  ; preds = %print_after341.i
  %bool_true488.i = fcmp ueq double %list_value463.i, 0.000000e+00
  br i1 %bool_true488.i, label %print_false490.i, label %print_true489.i

print_list477.i:                                  ; preds = %print_after341.i
  %putchar956.i = tail call i32 @putchar(i32 91)
  %list_len_id496.i = fptoui double %list_value463.i to i32
  %9 = sext i32 %list_len_id496.i to i64
  %list_length_ptr497.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %9
  %list_len498.i = load i32, ptr %list_length_ptr497.i, align 4
  %print_list_keep_going504992.not.i = icmp eq i32 %list_len498.i, 0
  br i1 %print_list_keep_going504992.not.i, label %print_list_after502.i, label %print_list_body501.lr.ph.i

print_list_body501.lr.ph.i:                       ; preds = %print_list477.i
  %list_value_base_slot511.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %9
  %list_value_base512.peel.i = load ptr, ptr %list_value_base_slot511.i, align 8
  %list_value517.peel.i = load double, ptr %list_value_base512.peel.i, align 8
  %print_inline_number_call519.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value517.peel.i)
  %print_list_keep_going504.peel.not.i = icmp eq i32 %list_len498.i, 1
  br i1 %print_list_keep_going504.peel.not.i, label %print_list_after502.i, label %print_list_body501.i

print_dict478.i:                                  ; preds = %print_after341.i
  %putchar953.i = tail call i32 @putchar(i32 123)
  %dict_len_id524.i = fptoui double %list_value463.i to i32
  %10 = sext i32 %dict_len_id524.i to i64
  %dict_length_ptr525.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %10
  %dict_len526.i = load i32, ptr %dict_length_ptr525.i, align 4
  %print_dict_keep_going533990.not.i = icmp eq i32 %dict_len526.i, 0
  br i1 %print_dict_keep_going533990.not.i, label %print_dict_after531.i, label %print_dict_body530.lr.ph.i

print_dict_body530.lr.ph.i:                       ; preds = %print_dict478.i
  %dict_key_values_slot539.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %10
  %dict_values_slot547.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %10
  %dict_key_values_base540.peel.i = load ptr, ptr %dict_key_values_slot539.i, align 8
  %print_dict_key542.peel.i = load double, ptr %dict_key_values_base540.peel.i, align 8
  %dict_values_base548.peel.i = load ptr, ptr %dict_values_slot547.i, align 8
  %print_dict_value550.peel.i = load double, ptr %dict_values_base548.peel.i, align 8
  %print_inline_number_call555.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key542.peel.i)
  %print_dict_colon556.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call557.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value550.peel.i)
  %print_dict_keep_going533.peel.not.i = icmp eq i32 %dict_len526.i, 1
  br i1 %print_dict_keep_going533.peel.not.i, label %print_dict_after531.i, label %print_dict_body530.i

print_number479.i:                                ; preds = %print_after341.i
  %print_number_call561.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value463.i)
  br label %print_after480.i

print_after480.i:                                 ; preds = %print_dict_after531.i, %print_list_after502.i, %print_false490.i, %print_true489.i, %print_number479.i, %print_after341.i
  %list_value_ptr598.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 352
  %list_tag_ptr601.i = getelementptr inbounds nuw i8, ptr %list_tag_base92976.i, i64 176
  %list_value602.i = load double, ptr %list_value_ptr598.i, align 8
  %list_tag603.i = load i32, ptr %list_tag_ptr601.i, align 4
  switch i32 %list_tag603.i, label %print_number618.i [
    i32 1, label %print_bool614.i
    i32 5, label %print_list616.i
    i32 6, label %print_dict617.i
    i32 4, label %py_main.exit
  ]

print_true489.i:                                  ; preds = %print_bool475.i
  %puts960.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after480.i

print_false490.i:                                 ; preds = %print_bool475.i
  %puts959.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after480.i

print_list_body501.i:                             ; preds = %print_list_body501.lr.ph.i, %print_list_body501.i
  %storemerge957993.i = phi i32 [ %print_list_next521.i, %print_list_body501.i ], [ 1, %print_list_body501.lr.ph.i ]
  %print_list_comma_call509.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %11 = sext i32 %storemerge957993.i to i64
  %list_value_ptr513.i = getelementptr inbounds double, ptr %list_value_base512.peel.i, i64 %11
  %list_value517.i = load double, ptr %list_value_ptr513.i, align 8
  %print_inline_number_call519.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value517.i)
  %print_list_next521.i = add nuw i32 %storemerge957993.i, 1
  %print_list_keep_going504.i = icmp ult i32 %print_list_next521.i, %list_len498.i
  br i1 %print_list_keep_going504.i, label %print_list_body501.i, label %print_list_after502.i, !llvm.loop !5

print_list_after502.i:                            ; preds = %print_list_body501.i, %print_list_body501.lr.ph.i, %print_list477.i
  %puts958.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after480.i

print_dict_body530.i:                             ; preds = %print_dict_body530.lr.ph.i, %print_dict_body530.i
  %storemerge954991.i = phi i32 [ %print_dict_next559.i, %print_dict_body530.i ], [ 1, %print_dict_body530.lr.ph.i ]
  %print_dict_comma_call538.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %12 = sext i32 %storemerge954991.i to i64
  %dict_key_value_ptr541.i = getelementptr inbounds double, ptr %dict_key_values_base540.peel.i, i64 %12
  %print_dict_key542.i = load double, ptr %dict_key_value_ptr541.i, align 8
  %dict_value_ptr549.i = getelementptr inbounds double, ptr %dict_values_base548.peel.i, i64 %12
  %print_dict_value550.i = load double, ptr %dict_value_ptr549.i, align 8
  %print_inline_number_call555.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key542.i)
  %print_dict_colon556.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call557.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value550.i)
  %print_dict_next559.i = add nuw i32 %storemerge954991.i, 1
  %print_dict_keep_going533.i = icmp ult i32 %print_dict_next559.i, %dict_len526.i
  br i1 %print_dict_keep_going533.i, label %print_dict_body530.i, label %print_dict_after531.i, !llvm.loop !6

print_dict_after531.i:                            ; preds = %print_dict_body530.i, %print_dict_body530.lr.ph.i, %print_dict478.i
  %puts955.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after480.i

print_bool614.i:                                  ; preds = %print_after480.i
  %bool_true627.i = fcmp ueq double %list_value602.i, 0.000000e+00
  br i1 %bool_true627.i, label %print_false629.i, label %print_true628.i

print_list616.i:                                  ; preds = %print_after480.i
  %putchar964.i = tail call i32 @putchar(i32 91)
  %list_len_id635.i = fptoui double %list_value602.i to i32
  %13 = sext i32 %list_len_id635.i to i64
  %list_length_ptr636.i = getelementptr inbounds [16 x i32], ptr %list_lengths.i, i64 0, i64 %13
  %list_len637.i = load i32, ptr %list_length_ptr636.i, align 4
  %print_list_keep_going643996.not.i = icmp eq i32 %list_len637.i, 0
  br i1 %print_list_keep_going643996.not.i, label %print_list_after641.i, label %print_list_body640.lr.ph.i

print_list_body640.lr.ph.i:                       ; preds = %print_list616.i
  %list_value_base_slot650.i = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs.i, i64 0, i64 %13
  %list_value_base651.peel.i = load ptr, ptr %list_value_base_slot650.i, align 8
  %list_value656.peel.i = load double, ptr %list_value_base651.peel.i, align 8
  %print_inline_number_call658.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value656.peel.i)
  %print_list_keep_going643.peel.not.i = icmp eq i32 %list_len637.i, 1
  br i1 %print_list_keep_going643.peel.not.i, label %print_list_after641.i, label %print_list_body640.i

print_dict617.i:                                  ; preds = %print_after480.i
  %putchar961.i = tail call i32 @putchar(i32 123)
  %dict_len_id663.i = fptoui double %list_value602.i to i32
  %14 = sext i32 %dict_len_id663.i to i64
  %dict_length_ptr664.i = getelementptr inbounds [16 x i32], ptr %dict_lengths.i, i64 0, i64 %14
  %dict_len665.i = load i32, ptr %dict_length_ptr664.i, align 4
  %print_dict_keep_going672994.not.i = icmp eq i32 %dict_len665.i, 0
  br i1 %print_dict_keep_going672994.not.i, label %print_dict_after670.i, label %print_dict_body669.lr.ph.i

print_dict_body669.lr.ph.i:                       ; preds = %print_dict617.i
  %dict_key_values_slot678.i = getelementptr inbounds [16 x ptr], ptr %dict_key_values.i, i64 0, i64 %14
  %dict_values_slot686.i = getelementptr inbounds [16 x ptr], ptr %dict_values.i, i64 0, i64 %14
  %dict_key_values_base679.peel.i = load ptr, ptr %dict_key_values_slot678.i, align 8
  %print_dict_key681.peel.i = load double, ptr %dict_key_values_base679.peel.i, align 8
  %dict_values_base687.peel.i = load ptr, ptr %dict_values_slot686.i, align 8
  %print_dict_value689.peel.i = load double, ptr %dict_values_base687.peel.i, align 8
  %print_inline_number_call694.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key681.peel.i)
  %print_dict_colon695.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call696.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value689.peel.i)
  %print_dict_keep_going672.peel.not.i = icmp eq i32 %dict_len665.i, 1
  br i1 %print_dict_keep_going672.peel.not.i, label %print_dict_after670.i, label %print_dict_body669.i

print_number618.i:                                ; preds = %print_after480.i
  %print_number_call700.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value602.i)
  br label %py_main.exit

print_true628.i:                                  ; preds = %print_bool614.i
  %puts968.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %py_main.exit

print_false629.i:                                 ; preds = %print_bool614.i
  %puts967.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %py_main.exit

print_list_body640.i:                             ; preds = %print_list_body640.lr.ph.i, %print_list_body640.i
  %storemerge965997.i = phi i32 [ %print_list_next660.i, %print_list_body640.i ], [ 1, %print_list_body640.lr.ph.i ]
  %print_list_comma_call648.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %15 = sext i32 %storemerge965997.i to i64
  %list_value_ptr652.i = getelementptr inbounds double, ptr %list_value_base651.peel.i, i64 %15
  %list_value656.i = load double, ptr %list_value_ptr652.i, align 8
  %print_inline_number_call658.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value656.i)
  %print_list_next660.i = add nuw i32 %storemerge965997.i, 1
  %print_list_keep_going643.i = icmp ult i32 %print_list_next660.i, %list_len637.i
  br i1 %print_list_keep_going643.i, label %print_list_body640.i, label %print_list_after641.i, !llvm.loop !7

print_list_after641.i:                            ; preds = %print_list_body640.i, %print_list_body640.lr.ph.i, %print_list616.i
  %puts966.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %py_main.exit

print_dict_body669.i:                             ; preds = %print_dict_body669.lr.ph.i, %print_dict_body669.i
  %storemerge962995.i = phi i32 [ %print_dict_next698.i, %print_dict_body669.i ], [ 1, %print_dict_body669.lr.ph.i ]
  %print_dict_comma_call677.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %16 = sext i32 %storemerge962995.i to i64
  %dict_key_value_ptr680.i = getelementptr inbounds double, ptr %dict_key_values_base679.peel.i, i64 %16
  %print_dict_key681.i = load double, ptr %dict_key_value_ptr680.i, align 8
  %dict_value_ptr688.i = getelementptr inbounds double, ptr %dict_values_base687.peel.i, i64 %16
  %print_dict_value689.i = load double, ptr %dict_value_ptr688.i, align 8
  %print_inline_number_call694.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key681.i)
  %print_dict_colon695.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call696.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value689.i)
  %print_dict_next698.i = add nuw i32 %storemerge962995.i, 1
  %print_dict_keep_going672.i = icmp ult i32 %print_dict_next698.i, %dict_len665.i
  br i1 %print_dict_keep_going672.i, label %print_dict_body669.i, label %print_dict_after670.i, !llvm.loop !8

print_dict_after670.i:                            ; preds = %print_dict_body669.i, %print_dict_body669.lr.ph.i, %print_dict617.i
  %puts963.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_after480.i, %print_number618.i, %print_true628.i, %print_false629.i, %print_list_after641.i, %print_dict_after670.i
  %list_value734.44.i = load double, ptr %list_value_ptr598.i, align 8
  %list_value_ptr730.43.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 344
  %list_value734.43.i = load double, ptr %list_value_ptr730.43.i, align 8
  %list_value_ptr730.42.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 336
  %list_value734.42.i = load double, ptr %list_value_ptr730.42.i, align 8
  %list_value_ptr730.41.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 328
  %list_value734.41.i = load double, ptr %list_value_ptr730.41.i, align 8
  %list_value_ptr730.40.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 320
  %list_value734.40.i = load double, ptr %list_value_ptr730.40.i, align 8
  %list_value_ptr730.39.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 312
  %list_value734.39.i = load double, ptr %list_value_ptr730.39.i, align 8
  %list_value_ptr730.38.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 304
  %list_value734.38.i = load double, ptr %list_value_ptr730.38.i, align 8
  %list_value_ptr730.37.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 296
  %list_value734.37.i = load double, ptr %list_value_ptr730.37.i, align 8
  %list_value_ptr730.36.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 288
  %list_value734.36.i = load double, ptr %list_value_ptr730.36.i, align 8
  %list_value_ptr730.35.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 280
  %list_value734.35.i = load double, ptr %list_value_ptr730.35.i, align 8
  %list_value_ptr730.34.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 272
  %list_value734.34.i = load double, ptr %list_value_ptr730.34.i, align 8
  %list_value_ptr730.33.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 264
  %list_value734.33.i = load double, ptr %list_value_ptr730.33.i, align 8
  %list_value734.32.i = load double, ptr %list_value_ptr459.i, align 8
  %list_value734.31.i = load double, ptr %list_value_ptr320.i, align 8
  %list_value_ptr730.30.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 240
  %list_value734.30.i = load double, ptr %list_value_ptr730.30.i, align 8
  %list_value_ptr730.29.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 232
  %list_value734.29.i = load double, ptr %list_value_ptr730.29.i, align 8
  %list_value_ptr730.28.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 224
  %list_value734.28.i = load double, ptr %list_value_ptr730.28.i, align 8
  %list_value_ptr730.27.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 216
  %list_value734.27.i = load double, ptr %list_value_ptr730.27.i, align 8
  %list_value_ptr730.26.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 208
  %list_value734.26.i = load double, ptr %list_value_ptr730.26.i, align 8
  %list_value_ptr730.25.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 200
  %list_value734.25.i = load double, ptr %list_value_ptr730.25.i, align 8
  %list_value_ptr730.24.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 192
  %list_value734.24.i = load double, ptr %list_value_ptr730.24.i, align 8
  %list_value_ptr730.23.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 184
  %list_value734.23.i = load double, ptr %list_value_ptr730.23.i, align 8
  %list_value_ptr730.22.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 176
  %list_value734.22.i = load double, ptr %list_value_ptr730.22.i, align 8
  %list_value_ptr730.21.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 168
  %list_value734.21.i = load double, ptr %list_value_ptr730.21.i, align 8
  %list_value_ptr730.20.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 160
  %list_value734.20.i = load double, ptr %list_value_ptr730.20.i, align 8
  %list_value_ptr730.19.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 152
  %list_value734.19.i = load double, ptr %list_value_ptr730.19.i, align 8
  %list_value_ptr730.18.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 144
  %list_value734.18.i = load double, ptr %list_value_ptr730.18.i, align 8
  %list_value_ptr730.17.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 136
  %list_value734.17.i = load double, ptr %list_value_ptr730.17.i, align 8
  %list_value_ptr730.16.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 128
  %list_value734.16.i = load double, ptr %list_value_ptr730.16.i, align 8
  %list_value_ptr730.15.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 120
  %list_value734.15.i = load double, ptr %list_value_ptr730.15.i, align 8
  %list_value_ptr730.14.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 112
  %list_value734.14.i = load double, ptr %list_value_ptr730.14.i, align 8
  %list_value_ptr730.13.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 104
  %list_value734.13.i = load double, ptr %list_value_ptr730.13.i, align 8
  %list_value_ptr730.12.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 96
  %list_value734.12.i = load double, ptr %list_value_ptr730.12.i, align 8
  %list_value_ptr730.11.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 88
  %list_value734.11.i = load double, ptr %list_value_ptr730.11.i, align 8
  %list_value_ptr730.10.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 80
  %list_value734.10.i = load double, ptr %list_value_ptr730.10.i, align 8
  %list_value_ptr730.9.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 72
  %list_value734.9.i = load double, ptr %list_value_ptr730.9.i, align 8
  %list_value_ptr730.8.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 64
  %list_value734.8.i = load double, ptr %list_value_ptr730.8.i, align 8
  %list_value_ptr730.7.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 56
  %list_value734.7.i = load double, ptr %list_value_ptr730.7.i, align 8
  %list_value_ptr730.6.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 48
  %list_value734.6.i = load double, ptr %list_value_ptr730.6.i, align 8
  %list_value_ptr730.5.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 40
  %list_value734.5.i = load double, ptr %list_value_ptr730.5.i, align 8
  %list_value_ptr730.4.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 32
  %list_value734.4.i = load double, ptr %list_value_ptr730.4.i, align 8
  %list_value_ptr730.3.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 24
  %list_value734.3.i = load double, ptr %list_value_ptr730.3.i, align 8
  %list_value_ptr730.2.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 16
  %list_value734.2.i = load double, ptr %list_value_ptr730.2.i, align 8
  %list_value_ptr730.1.i = getelementptr inbounds nuw i8, ptr %list_value_base89974.i, i64 8
  %list_value734.1.i = load double, ptr %list_value_ptr730.1.i, align 8
  %list_value734.i = load double, ptr %list_value_base89974.i, align 8
  %list_sum_next.i = fadd double %list_value734.i, 0.000000e+00
  %list_sum_next.1.i = fadd double %list_value734.1.i, %list_sum_next.i
  %list_sum_next.2.i = fadd double %list_value734.2.i, %list_sum_next.1.i
  %list_sum_next.3.i = fadd double %list_value734.3.i, %list_sum_next.2.i
  %list_sum_next.4.i = fadd double %list_value734.4.i, %list_sum_next.3.i
  %list_sum_next.5.i = fadd double %list_value734.5.i, %list_sum_next.4.i
  %list_sum_next.6.i = fadd double %list_value734.6.i, %list_sum_next.5.i
  %list_sum_next.7.i = fadd double %list_value734.7.i, %list_sum_next.6.i
  %list_sum_next.8.i = fadd double %list_value734.8.i, %list_sum_next.7.i
  %list_sum_next.9.i = fadd double %list_value734.9.i, %list_sum_next.8.i
  %list_sum_next.10.i = fadd double %list_value734.10.i, %list_sum_next.9.i
  %list_sum_next.11.i = fadd double %list_value734.11.i, %list_sum_next.10.i
  %list_sum_next.12.i = fadd double %list_value734.12.i, %list_sum_next.11.i
  %list_sum_next.13.i = fadd double %list_value734.13.i, %list_sum_next.12.i
  %list_sum_next.14.i = fadd double %list_value734.14.i, %list_sum_next.13.i
  %list_sum_next.15.i = fadd double %list_value734.15.i, %list_sum_next.14.i
  %list_sum_next.16.i = fadd double %list_value734.16.i, %list_sum_next.15.i
  %list_sum_next.17.i = fadd double %list_value734.17.i, %list_sum_next.16.i
  %list_sum_next.18.i = fadd double %list_value734.18.i, %list_sum_next.17.i
  %list_sum_next.19.i = fadd double %list_value734.19.i, %list_sum_next.18.i
  %list_sum_next.20.i = fadd double %list_value734.20.i, %list_sum_next.19.i
  %list_sum_next.21.i = fadd double %list_value734.21.i, %list_sum_next.20.i
  %list_sum_next.22.i = fadd double %list_value734.22.i, %list_sum_next.21.i
  %list_sum_next.23.i = fadd double %list_value734.23.i, %list_sum_next.22.i
  %list_sum_next.24.i = fadd double %list_value734.24.i, %list_sum_next.23.i
  %list_sum_next.25.i = fadd double %list_value734.25.i, %list_sum_next.24.i
  %list_sum_next.26.i = fadd double %list_value734.26.i, %list_sum_next.25.i
  %list_sum_next.27.i = fadd double %list_value734.27.i, %list_sum_next.26.i
  %list_sum_next.28.i = fadd double %list_value734.28.i, %list_sum_next.27.i
  %list_sum_next.29.i = fadd double %list_value734.29.i, %list_sum_next.28.i
  %list_sum_next.30.i = fadd double %list_value734.30.i, %list_sum_next.29.i
  %list_sum_next.31.i = fadd double %list_value734.31.i, %list_sum_next.30.i
  %list_sum_next.32.i = fadd double %list_value734.32.i, %list_sum_next.31.i
  %list_sum_next.33.i = fadd double %list_value734.33.i, %list_sum_next.32.i
  %list_sum_next.34.i = fadd double %list_value734.34.i, %list_sum_next.33.i
  %list_sum_next.35.i = fadd double %list_value734.35.i, %list_sum_next.34.i
  %list_sum_next.36.i = fadd double %list_value734.36.i, %list_sum_next.35.i
  %list_sum_next.37.i = fadd double %list_value734.37.i, %list_sum_next.36.i
  %list_sum_next.38.i = fadd double %list_value734.38.i, %list_sum_next.37.i
  %list_sum_next.39.i = fadd double %list_value734.39.i, %list_sum_next.38.i
  %list_sum_next.40.i = fadd double %list_value734.40.i, %list_sum_next.39.i
  %list_sum_next.41.i = fadd double %list_value734.41.i, %list_sum_next.40.i
  %list_sum_next.42.i = fadd double %list_value734.42.i, %list_sum_next.41.i
  %list_sum_next.43.i = fadd double %list_value734.43.i, %list_sum_next.42.i
  %list_sum_next.44.i = fadd double %list_value734.44.i, %list_sum_next.43.i
  %print_number_call834.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_sum_next.44.i)
  tail call void @free(ptr %list_value_base89974.i)
  tail call void @free(ptr %list_tag_base92976.i)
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

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr nocapture) #3

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr nocapture) #3

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
!7 = distinct !{!7, !1}
!8 = distinct !{!8, !1}
