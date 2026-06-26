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
  br label %for12_yield.i

b28.i:                                            ; preds = %list_grow_after.i
  %len_f64.i = uitofp i32 %list_len_inc.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %len_f64.i)
  %list_value_base179.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base182.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_value184.i = load double, ptr %list_value_base179.i, align 8
  %list_tag185.i = load i32, ptr %list_tag_base182.i, align 4
  switch i32 %list_tag185.i, label %print_number200.i [
    i32 1, label %print_bool196.i
    i32 5, label %print_list198.i
    i32 6, label %print_dict199.i
    i32 4, label %print_after201.i
  ]

for12_yield.i:                                    ; preds = %list_grow_after.i, %entry
  %iter12_current.0971.int.i = phi i32 [ 0, %entry ], [ %iter_next.int.i, %list_grow_after.i ]
  %indvar.conv.i = uitofp nneg i32 %iter12_current.0971.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter12_current.0971.int.i, 1
  %list_len83.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len83.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %for12_yield.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len83.i, 1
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

list_grow_after.i:                                ; preds = %list_grow.i, %for12_yield.i
  %list_value_base88.i = load ptr, ptr %list_value_base_slot.i, align 8
  %1 = sext i32 %list_len83.i to i64
  %list_value_ptr89.i = getelementptr inbounds double, ptr %list_value_base88.i, i64 %1
  %list_tag_base91.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr92.i = getelementptr inbounds i32, ptr %list_tag_base91.i, i64 %1
  store double %indvar.conv.i, ptr %list_value_ptr89.i, align 8
  store i32 0, ptr %list_tag_ptr92.i, align 4
  %list_len_inc.i = add i32 %list_len83.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr.i, align 4
  %iter_has_next.i = icmp samesign ult i32 %iter12_current.0971.int.i, 44
  br i1 %iter_has_next.i, label %for12_yield.i, label %b28.i

print_bool196.i:                                  ; preds = %b28.i
  %bool_true209.i = fcmp ueq double %list_value184.i, 0.000000e+00
  br i1 %bool_true209.i, label %print_false211.i, label %print_true210.i

print_list198.i:                                  ; preds = %b28.i
  %putchar938.i = tail call i32 @putchar(i32 91)
  %list_len_id217.i = fptoui double %list_value184.i to i32
  %2 = sext i32 %list_len_id217.i to i64
  %list_length_ptr218.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %2
  %list_len219.i = load i32, ptr %list_length_ptr218.i, align 4
  %print_list_keep_going225974.not.i = icmp eq i32 %list_len219.i, 0
  br i1 %print_list_keep_going225974.not.i, label %print_list_after223.i, label %print_list_body222.lr.ph.i

print_list_body222.lr.ph.i:                       ; preds = %print_list198.i
  %list_value_base_slot232.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %2
  %list_value_base233.peel.i = load ptr, ptr %list_value_base_slot232.i, align 8
  %list_value238.peel.i = load double, ptr %list_value_base233.peel.i, align 8
  %print_inline_number_call240.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value238.peel.i)
  %print_list_keep_going225.peel.not.i = icmp eq i32 %list_len219.i, 1
  br i1 %print_list_keep_going225.peel.not.i, label %print_list_after223.i, label %print_list_body222.i

print_dict199.i:                                  ; preds = %b28.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id245.i = fptoui double %list_value184.i to i32
  %3 = sext i32 %dict_len_id245.i to i64
  %dict_length_ptr246.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %3
  %dict_len247.i = load i32, ptr %dict_length_ptr246.i, align 4
  %print_dict_keep_going254972.not.i = icmp eq i32 %dict_len247.i, 0
  br i1 %print_dict_keep_going254972.not.i, label %print_dict_after252.i, label %print_dict_body251.lr.ph.i

print_dict_body251.lr.ph.i:                       ; preds = %print_dict199.i
  %dict_key_values_slot260.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %3
  %dict_values_slot268.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %3
  %dict_key_values_base261.peel.i = load ptr, ptr %dict_key_values_slot260.i, align 8
  %print_dict_key263.peel.i = load double, ptr %dict_key_values_base261.peel.i, align 8
  %dict_values_base269.peel.i = load ptr, ptr %dict_values_slot268.i, align 8
  %print_dict_value271.peel.i = load double, ptr %dict_values_base269.peel.i, align 8
  %print_inline_number_call276.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key263.peel.i)
  %print_dict_colon277.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call278.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value271.peel.i)
  %print_dict_keep_going254.peel.not.i = icmp eq i32 %dict_len247.i, 1
  br i1 %print_dict_keep_going254.peel.not.i, label %print_dict_after252.i, label %print_dict_body251.i

print_number200.i:                                ; preds = %b28.i
  %print_number_call282.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value184.i)
  br label %print_after201.i

print_after201.i:                                 ; preds = %print_dict_after252.i, %print_list_after223.i, %print_false211.i, %print_true210.i, %print_number200.i, %b28.i
  %list_value_base318.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr319.i = getelementptr inbounds nuw i8, ptr %list_value_base318.i, i64 248
  %list_tag_base321.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr322.i = getelementptr inbounds nuw i8, ptr %list_tag_base321.i, i64 124
  %list_value323.i = load double, ptr %list_value_ptr319.i, align 8
  %list_tag324.i = load i32, ptr %list_tag_ptr322.i, align 4
  switch i32 %list_tag324.i, label %print_number339.i [
    i32 1, label %print_bool335.i
    i32 5, label %print_list337.i
    i32 6, label %print_dict338.i
    i32 4, label %print_after340.i
  ]

print_true210.i:                                  ; preds = %print_bool196.i
  %puts942.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after201.i

print_false211.i:                                 ; preds = %print_bool196.i
  %puts941.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after201.i

print_list_body222.i:                             ; preds = %print_list_body222.lr.ph.i, %print_list_body222.i
  %storemerge939975.i = phi i32 [ %print_list_next242.i, %print_list_body222.i ], [ 1, %print_list_body222.lr.ph.i ]
  %print_list_comma_call230.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base233.i = load ptr, ptr %list_value_base_slot232.i, align 8
  %4 = sext i32 %storemerge939975.i to i64
  %list_value_ptr234.i = getelementptr inbounds double, ptr %list_value_base233.i, i64 %4
  %list_value238.i = load double, ptr %list_value_ptr234.i, align 8
  %print_inline_number_call240.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value238.i)
  %print_list_next242.i = add nuw i32 %storemerge939975.i, 1
  %print_list_keep_going225.i = icmp ult i32 %print_list_next242.i, %list_len219.i
  br i1 %print_list_keep_going225.i, label %print_list_body222.i, label %print_list_after223.i, !llvm.loop !0

print_list_after223.i:                            ; preds = %print_list_body222.i, %print_list_body222.lr.ph.i, %print_list198.i
  %puts940.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after201.i

print_dict_body251.i:                             ; preds = %print_dict_body251.lr.ph.i, %print_dict_body251.i
  %storemerge973.i = phi i32 [ %print_dict_next280.i, %print_dict_body251.i ], [ 1, %print_dict_body251.lr.ph.i ]
  %print_dict_comma_call259.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base261.i = load ptr, ptr %dict_key_values_slot260.i, align 8
  %5 = sext i32 %storemerge973.i to i64
  %dict_key_value_ptr262.i = getelementptr inbounds double, ptr %dict_key_values_base261.i, i64 %5
  %print_dict_key263.i = load double, ptr %dict_key_value_ptr262.i, align 8
  %dict_values_base269.i = load ptr, ptr %dict_values_slot268.i, align 8
  %dict_value_ptr270.i = getelementptr inbounds double, ptr %dict_values_base269.i, i64 %5
  %print_dict_value271.i = load double, ptr %dict_value_ptr270.i, align 8
  %print_inline_number_call276.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key263.i)
  %print_dict_colon277.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call278.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value271.i)
  %print_dict_next280.i = add nuw i32 %storemerge973.i, 1
  %print_dict_keep_going254.i = icmp ult i32 %print_dict_next280.i, %dict_len247.i
  br i1 %print_dict_keep_going254.i, label %print_dict_body251.i, label %print_dict_after252.i, !llvm.loop !2

print_dict_after252.i:                            ; preds = %print_dict_body251.i, %print_dict_body251.lr.ph.i, %print_dict199.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after201.i

print_bool335.i:                                  ; preds = %print_after201.i
  %bool_true348.i = fcmp ueq double %list_value323.i, 0.000000e+00
  br i1 %bool_true348.i, label %print_false350.i, label %print_true349.i

print_list337.i:                                  ; preds = %print_after201.i
  %putchar946.i = tail call i32 @putchar(i32 91)
  %list_len_id356.i = fptoui double %list_value323.i to i32
  %6 = sext i32 %list_len_id356.i to i64
  %list_length_ptr357.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %6
  %list_len358.i = load i32, ptr %list_length_ptr357.i, align 4
  %print_list_keep_going364978.not.i = icmp eq i32 %list_len358.i, 0
  br i1 %print_list_keep_going364978.not.i, label %print_list_after362.i, label %print_list_body361.lr.ph.i

print_list_body361.lr.ph.i:                       ; preds = %print_list337.i
  %list_value_base_slot371.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_value_base372.peel.i = load ptr, ptr %list_value_base_slot371.i, align 8
  %list_value377.peel.i = load double, ptr %list_value_base372.peel.i, align 8
  %print_inline_number_call379.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value377.peel.i)
  %print_list_keep_going364.peel.not.i = icmp eq i32 %list_len358.i, 1
  br i1 %print_list_keep_going364.peel.not.i, label %print_list_after362.i, label %print_list_body361.i

print_dict338.i:                                  ; preds = %print_after201.i
  %putchar943.i = tail call i32 @putchar(i32 123)
  %dict_len_id384.i = fptoui double %list_value323.i to i32
  %7 = sext i32 %dict_len_id384.i to i64
  %dict_length_ptr385.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %7
  %dict_len386.i = load i32, ptr %dict_length_ptr385.i, align 4
  %print_dict_keep_going393976.not.i = icmp eq i32 %dict_len386.i, 0
  br i1 %print_dict_keep_going393976.not.i, label %print_dict_after391.i, label %print_dict_body390.lr.ph.i

print_dict_body390.lr.ph.i:                       ; preds = %print_dict338.i
  %dict_key_values_slot399.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %7
  %dict_values_slot407.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %7
  %dict_key_values_base400.peel.i = load ptr, ptr %dict_key_values_slot399.i, align 8
  %print_dict_key402.peel.i = load double, ptr %dict_key_values_base400.peel.i, align 8
  %dict_values_base408.peel.i = load ptr, ptr %dict_values_slot407.i, align 8
  %print_dict_value410.peel.i = load double, ptr %dict_values_base408.peel.i, align 8
  %print_inline_number_call415.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key402.peel.i)
  %print_dict_colon416.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call417.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value410.peel.i)
  %print_dict_keep_going393.peel.not.i = icmp eq i32 %dict_len386.i, 1
  br i1 %print_dict_keep_going393.peel.not.i, label %print_dict_after391.i, label %print_dict_body390.i

print_number339.i:                                ; preds = %print_after201.i
  %print_number_call421.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value323.i)
  br label %print_after340.i

print_after340.i:                                 ; preds = %print_dict_after391.i, %print_list_after362.i, %print_false350.i, %print_true349.i, %print_number339.i, %print_after201.i
  %list_value_base457.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr458.i = getelementptr inbounds nuw i8, ptr %list_value_base457.i, i64 256
  %list_tag_base460.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr461.i = getelementptr inbounds nuw i8, ptr %list_tag_base460.i, i64 128
  %list_value462.i = load double, ptr %list_value_ptr458.i, align 8
  %list_tag463.i = load i32, ptr %list_tag_ptr461.i, align 4
  switch i32 %list_tag463.i, label %print_number478.i [
    i32 1, label %print_bool474.i
    i32 5, label %print_list476.i
    i32 6, label %print_dict477.i
    i32 4, label %print_after479.i
  ]

print_true349.i:                                  ; preds = %print_bool335.i
  %puts950.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after340.i

print_false350.i:                                 ; preds = %print_bool335.i
  %puts949.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after340.i

print_list_body361.i:                             ; preds = %print_list_body361.lr.ph.i, %print_list_body361.i
  %storemerge947979.i = phi i32 [ %print_list_next381.i, %print_list_body361.i ], [ 1, %print_list_body361.lr.ph.i ]
  %print_list_comma_call369.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base372.i = load ptr, ptr %list_value_base_slot371.i, align 8
  %8 = sext i32 %storemerge947979.i to i64
  %list_value_ptr373.i = getelementptr inbounds double, ptr %list_value_base372.i, i64 %8
  %list_value377.i = load double, ptr %list_value_ptr373.i, align 8
  %print_inline_number_call379.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value377.i)
  %print_list_next381.i = add nuw i32 %storemerge947979.i, 1
  %print_list_keep_going364.i = icmp ult i32 %print_list_next381.i, %list_len358.i
  br i1 %print_list_keep_going364.i, label %print_list_body361.i, label %print_list_after362.i, !llvm.loop !3

print_list_after362.i:                            ; preds = %print_list_body361.i, %print_list_body361.lr.ph.i, %print_list337.i
  %puts948.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after340.i

print_dict_body390.i:                             ; preds = %print_dict_body390.lr.ph.i, %print_dict_body390.i
  %storemerge944977.i = phi i32 [ %print_dict_next419.i, %print_dict_body390.i ], [ 1, %print_dict_body390.lr.ph.i ]
  %print_dict_comma_call398.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base400.i = load ptr, ptr %dict_key_values_slot399.i, align 8
  %9 = sext i32 %storemerge944977.i to i64
  %dict_key_value_ptr401.i = getelementptr inbounds double, ptr %dict_key_values_base400.i, i64 %9
  %print_dict_key402.i = load double, ptr %dict_key_value_ptr401.i, align 8
  %dict_values_base408.i = load ptr, ptr %dict_values_slot407.i, align 8
  %dict_value_ptr409.i = getelementptr inbounds double, ptr %dict_values_base408.i, i64 %9
  %print_dict_value410.i = load double, ptr %dict_value_ptr409.i, align 8
  %print_inline_number_call415.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key402.i)
  %print_dict_colon416.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call417.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value410.i)
  %print_dict_next419.i = add nuw i32 %storemerge944977.i, 1
  %print_dict_keep_going393.i = icmp ult i32 %print_dict_next419.i, %dict_len386.i
  br i1 %print_dict_keep_going393.i, label %print_dict_body390.i, label %print_dict_after391.i, !llvm.loop !4

print_dict_after391.i:                            ; preds = %print_dict_body390.i, %print_dict_body390.lr.ph.i, %print_dict338.i
  %puts945.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after340.i

print_bool474.i:                                  ; preds = %print_after340.i
  %bool_true487.i = fcmp ueq double %list_value462.i, 0.000000e+00
  br i1 %bool_true487.i, label %print_false489.i, label %print_true488.i

print_list476.i:                                  ; preds = %print_after340.i
  %putchar954.i = tail call i32 @putchar(i32 91)
  %list_len_id495.i = fptoui double %list_value462.i to i32
  %10 = sext i32 %list_len_id495.i to i64
  %list_length_ptr496.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %10
  %list_len497.i = load i32, ptr %list_length_ptr496.i, align 4
  %print_list_keep_going503982.not.i = icmp eq i32 %list_len497.i, 0
  br i1 %print_list_keep_going503982.not.i, label %print_list_after501.i, label %print_list_body500.lr.ph.i

print_list_body500.lr.ph.i:                       ; preds = %print_list476.i
  %list_value_base_slot510.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %10
  %list_value_base511.peel.i = load ptr, ptr %list_value_base_slot510.i, align 8
  %list_value516.peel.i = load double, ptr %list_value_base511.peel.i, align 8
  %print_inline_number_call518.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value516.peel.i)
  %print_list_keep_going503.peel.not.i = icmp eq i32 %list_len497.i, 1
  br i1 %print_list_keep_going503.peel.not.i, label %print_list_after501.i, label %print_list_body500.i

print_dict477.i:                                  ; preds = %print_after340.i
  %putchar951.i = tail call i32 @putchar(i32 123)
  %dict_len_id523.i = fptoui double %list_value462.i to i32
  %11 = sext i32 %dict_len_id523.i to i64
  %dict_length_ptr524.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %11
  %dict_len525.i = load i32, ptr %dict_length_ptr524.i, align 4
  %print_dict_keep_going532980.not.i = icmp eq i32 %dict_len525.i, 0
  br i1 %print_dict_keep_going532980.not.i, label %print_dict_after530.i, label %print_dict_body529.lr.ph.i

print_dict_body529.lr.ph.i:                       ; preds = %print_dict477.i
  %dict_key_values_slot538.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %11
  %dict_values_slot546.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %11
  %dict_key_values_base539.peel.i = load ptr, ptr %dict_key_values_slot538.i, align 8
  %print_dict_key541.peel.i = load double, ptr %dict_key_values_base539.peel.i, align 8
  %dict_values_base547.peel.i = load ptr, ptr %dict_values_slot546.i, align 8
  %print_dict_value549.peel.i = load double, ptr %dict_values_base547.peel.i, align 8
  %print_inline_number_call554.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key541.peel.i)
  %print_dict_colon555.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call556.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value549.peel.i)
  %print_dict_keep_going532.peel.not.i = icmp eq i32 %dict_len525.i, 1
  br i1 %print_dict_keep_going532.peel.not.i, label %print_dict_after530.i, label %print_dict_body529.i

print_number478.i:                                ; preds = %print_after340.i
  %print_number_call560.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value462.i)
  br label %print_after479.i

print_after479.i:                                 ; preds = %print_dict_after530.i, %print_list_after501.i, %print_false489.i, %print_true488.i, %print_number478.i, %print_after340.i
  %list_value_base596.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr597.i = getelementptr inbounds nuw i8, ptr %list_value_base596.i, i64 352
  %list_tag_base599.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr600.i = getelementptr inbounds nuw i8, ptr %list_tag_base599.i, i64 176
  %list_value601.i = load double, ptr %list_value_ptr597.i, align 8
  %list_tag602.i = load i32, ptr %list_tag_ptr600.i, align 4
  switch i32 %list_tag602.i, label %print_number617.i [
    i32 1, label %print_bool613.i
    i32 5, label %print_list615.i
    i32 6, label %print_dict616.i
    i32 4, label %print_after618.i
  ]

print_true488.i:                                  ; preds = %print_bool474.i
  %puts958.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after479.i

print_false489.i:                                 ; preds = %print_bool474.i
  %puts957.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after479.i

print_list_body500.i:                             ; preds = %print_list_body500.lr.ph.i, %print_list_body500.i
  %storemerge955983.i = phi i32 [ %print_list_next520.i, %print_list_body500.i ], [ 1, %print_list_body500.lr.ph.i ]
  %print_list_comma_call508.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base511.i = load ptr, ptr %list_value_base_slot510.i, align 8
  %12 = sext i32 %storemerge955983.i to i64
  %list_value_ptr512.i = getelementptr inbounds double, ptr %list_value_base511.i, i64 %12
  %list_value516.i = load double, ptr %list_value_ptr512.i, align 8
  %print_inline_number_call518.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value516.i)
  %print_list_next520.i = add nuw i32 %storemerge955983.i, 1
  %print_list_keep_going503.i = icmp ult i32 %print_list_next520.i, %list_len497.i
  br i1 %print_list_keep_going503.i, label %print_list_body500.i, label %print_list_after501.i, !llvm.loop !5

print_list_after501.i:                            ; preds = %print_list_body500.i, %print_list_body500.lr.ph.i, %print_list476.i
  %puts956.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after479.i

print_dict_body529.i:                             ; preds = %print_dict_body529.lr.ph.i, %print_dict_body529.i
  %storemerge952981.i = phi i32 [ %print_dict_next558.i, %print_dict_body529.i ], [ 1, %print_dict_body529.lr.ph.i ]
  %print_dict_comma_call537.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base539.i = load ptr, ptr %dict_key_values_slot538.i, align 8
  %13 = sext i32 %storemerge952981.i to i64
  %dict_key_value_ptr540.i = getelementptr inbounds double, ptr %dict_key_values_base539.i, i64 %13
  %print_dict_key541.i = load double, ptr %dict_key_value_ptr540.i, align 8
  %dict_values_base547.i = load ptr, ptr %dict_values_slot546.i, align 8
  %dict_value_ptr548.i = getelementptr inbounds double, ptr %dict_values_base547.i, i64 %13
  %print_dict_value549.i = load double, ptr %dict_value_ptr548.i, align 8
  %print_inline_number_call554.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key541.i)
  %print_dict_colon555.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call556.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value549.i)
  %print_dict_next558.i = add nuw i32 %storemerge952981.i, 1
  %print_dict_keep_going532.i = icmp ult i32 %print_dict_next558.i, %dict_len525.i
  br i1 %print_dict_keep_going532.i, label %print_dict_body529.i, label %print_dict_after530.i, !llvm.loop !6

print_dict_after530.i:                            ; preds = %print_dict_body529.i, %print_dict_body529.lr.ph.i, %print_dict477.i
  %puts953.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after479.i

print_bool613.i:                                  ; preds = %print_after479.i
  %bool_true626.i = fcmp ueq double %list_value601.i, 0.000000e+00
  br i1 %bool_true626.i, label %print_false628.i, label %print_true627.i

print_list615.i:                                  ; preds = %print_after479.i
  %putchar962.i = tail call i32 @putchar(i32 91)
  %list_len_id634.i = fptoui double %list_value601.i to i32
  %14 = sext i32 %list_len_id634.i to i64
  %list_length_ptr635.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %14
  %list_len636.i = load i32, ptr %list_length_ptr635.i, align 4
  %print_list_keep_going642986.not.i = icmp eq i32 %list_len636.i, 0
  br i1 %print_list_keep_going642986.not.i, label %print_list_after640.i, label %print_list_body639.lr.ph.i

print_list_body639.lr.ph.i:                       ; preds = %print_list615.i
  %list_value_base_slot649.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %14
  %list_value_base650.peel.i = load ptr, ptr %list_value_base_slot649.i, align 8
  %list_value655.peel.i = load double, ptr %list_value_base650.peel.i, align 8
  %print_inline_number_call657.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value655.peel.i)
  %print_list_keep_going642.peel.not.i = icmp eq i32 %list_len636.i, 1
  br i1 %print_list_keep_going642.peel.not.i, label %print_list_after640.i, label %print_list_body639.i

print_dict616.i:                                  ; preds = %print_after479.i
  %putchar959.i = tail call i32 @putchar(i32 123)
  %dict_len_id662.i = fptoui double %list_value601.i to i32
  %15 = sext i32 %dict_len_id662.i to i64
  %dict_length_ptr663.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %15
  %dict_len664.i = load i32, ptr %dict_length_ptr663.i, align 4
  %print_dict_keep_going671984.not.i = icmp eq i32 %dict_len664.i, 0
  br i1 %print_dict_keep_going671984.not.i, label %print_dict_after669.i, label %print_dict_body668.lr.ph.i

print_dict_body668.lr.ph.i:                       ; preds = %print_dict616.i
  %dict_key_values_slot677.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %15
  %dict_values_slot685.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %15
  %dict_key_values_base678.peel.i = load ptr, ptr %dict_key_values_slot677.i, align 8
  %print_dict_key680.peel.i = load double, ptr %dict_key_values_base678.peel.i, align 8
  %dict_values_base686.peel.i = load ptr, ptr %dict_values_slot685.i, align 8
  %print_dict_value688.peel.i = load double, ptr %dict_values_base686.peel.i, align 8
  %print_inline_number_call693.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key680.peel.i)
  %print_dict_colon694.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call695.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value688.peel.i)
  %print_dict_keep_going671.peel.not.i = icmp eq i32 %dict_len664.i, 1
  br i1 %print_dict_keep_going671.peel.not.i, label %print_dict_after669.i, label %print_dict_body668.i

print_number617.i:                                ; preds = %print_after479.i
  %print_number_call699.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value601.i)
  br label %print_after618.i

print_after618.i:                                 ; preds = %print_dict_after669.i, %print_list_after640.i, %print_false628.i, %print_true627.i, %print_number617.i, %print_after479.i
  %list_len724.i = load i32, ptr %list_length_ptr.i, align 4
  %list_sum_keep_going990.not.i = icmp eq i32 %list_len724.i, 0
  br i1 %list_sum_keep_going990.not.i, label %list_sum_after.i, label %list_sum_body.lr.ph.i

list_sum_body.lr.ph.i:                            ; preds = %print_after618.i
  %list_value_base728.i = load ptr, ptr %list_value_base_slot.i, align 8
  br label %list_sum_body.i

print_true627.i:                                  ; preds = %print_bool613.i
  %puts966.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after618.i

print_false628.i:                                 ; preds = %print_bool613.i
  %puts965.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after618.i

print_list_body639.i:                             ; preds = %print_list_body639.lr.ph.i, %print_list_body639.i
  %storemerge963987.i = phi i32 [ %print_list_next659.i, %print_list_body639.i ], [ 1, %print_list_body639.lr.ph.i ]
  %print_list_comma_call647.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base650.i = load ptr, ptr %list_value_base_slot649.i, align 8
  %16 = sext i32 %storemerge963987.i to i64
  %list_value_ptr651.i = getelementptr inbounds double, ptr %list_value_base650.i, i64 %16
  %list_value655.i = load double, ptr %list_value_ptr651.i, align 8
  %print_inline_number_call657.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value655.i)
  %print_list_next659.i = add nuw i32 %storemerge963987.i, 1
  %print_list_keep_going642.i = icmp ult i32 %print_list_next659.i, %list_len636.i
  br i1 %print_list_keep_going642.i, label %print_list_body639.i, label %print_list_after640.i, !llvm.loop !7

print_list_after640.i:                            ; preds = %print_list_body639.i, %print_list_body639.lr.ph.i, %print_list615.i
  %puts964.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after618.i

print_dict_body668.i:                             ; preds = %print_dict_body668.lr.ph.i, %print_dict_body668.i
  %storemerge960985.i = phi i32 [ %print_dict_next697.i, %print_dict_body668.i ], [ 1, %print_dict_body668.lr.ph.i ]
  %print_dict_comma_call676.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base678.i = load ptr, ptr %dict_key_values_slot677.i, align 8
  %17 = sext i32 %storemerge960985.i to i64
  %dict_key_value_ptr679.i = getelementptr inbounds double, ptr %dict_key_values_base678.i, i64 %17
  %print_dict_key680.i = load double, ptr %dict_key_value_ptr679.i, align 8
  %dict_values_base686.i = load ptr, ptr %dict_values_slot685.i, align 8
  %dict_value_ptr687.i = getelementptr inbounds double, ptr %dict_values_base686.i, i64 %17
  %print_dict_value688.i = load double, ptr %dict_value_ptr687.i, align 8
  %print_inline_number_call693.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key680.i)
  %print_dict_colon694.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call695.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value688.i)
  %print_dict_next697.i = add nuw i32 %storemerge960985.i, 1
  %print_dict_keep_going671.i = icmp ult i32 %print_dict_next697.i, %dict_len664.i
  br i1 %print_dict_keep_going671.i, label %print_dict_body668.i, label %print_dict_after669.i, !llvm.loop !8

print_dict_after669.i:                            ; preds = %print_dict_body668.i, %print_dict_body668.lr.ph.i, %print_dict616.i
  %puts961.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after618.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next736988992.i = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next736.i, %list_sum_body.i ]
  %list_sum_next989991.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i, %list_sum_body.i ]
  %18 = sext i32 %list_sum_next736988992.i to i64
  %list_value_ptr729.i = getelementptr inbounds double, ptr %list_value_base728.i, i64 %18
  %list_value733.i = load double, ptr %list_value_ptr729.i, align 8
  %list_sum_next.i = fadd double %list_sum_next989991.i, %list_value733.i
  %list_sum_next736.i = add nuw i32 %list_sum_next736988992.i, 1
  %list_sum_keep_going.i = icmp ult i32 %list_sum_next736.i, %list_len724.i
  br i1 %list_sum_keep_going.i, label %list_sum_body.i, label %list_sum_after.i

list_sum_after.i:                                 ; preds = %list_sum_body.i, %print_after618.i
  %list_sum_next989.lcssa.i = phi double [ 0.000000e+00, %print_after618.i ], [ %list_sum_next.i, %list_sum_body.i ]
  %print_number_call833.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_sum_next989.lcssa.i)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going994.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going994.not.i, label %list_free_after.i, label %list_free_body.i

list_free_body.i:                                 ; preds = %list_sum_after.i, %list_free_body.i
  %storemerge967995.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %list_sum_after.i ]
  %19 = sext i32 %storemerge967995.i to i64
  %list_value_base_slot855.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %19
  %list_value_base856.i = load ptr, ptr %list_value_base_slot855.i, align 8
  %list_tag_base_slot857.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %19
  %list_tag_base858.i = load ptr, ptr %list_tag_base_slot857.i, align 8
  tail call void @free(ptr %list_value_base856.i)
  tail call void @free(ptr %list_tag_base858.i)
  %list_free_next.i = add nuw i32 %storemerge967995.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %list_sum_after.i
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going996.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going996.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge968997.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %20 = sext i32 %storemerge968997.i to i64
  %dict_key_values_slot860.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %20
  %dict_key_values_base861.i = load ptr, ptr %dict_key_values_slot860.i, align 8
  %dict_key_tags_slot862.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %20
  %dict_key_tags_base863.i = load ptr, ptr %dict_key_tags_slot862.i, align 8
  %dict_values_slot864.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %20
  %dict_values_base865.i = load ptr, ptr %dict_values_slot864.i, align 8
  %dict_value_tags_slot866.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %20
  %dict_value_tags_base867.i = load ptr, ptr %dict_value_tags_slot866.i, align 8
  tail call void @free(ptr %dict_key_values_base861.i)
  tail call void @free(ptr %dict_key_tags_base863.i)
  tail call void @free(ptr %dict_values_base865.i)
  tail call void @free(ptr %dict_value_tags_base867.i)
  %dict_free_next.i = add nuw i32 %storemerge968997.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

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
!7 = distinct !{!7, !1}
!8 = distinct !{!8, !1}
