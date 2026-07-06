; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@list_comma.32 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.33 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.42 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.52 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.53 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.54 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.55 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.56 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  %seq_id_f64.i = uitofp i32 %list_id.i to double
  %list_len.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

b148.i:                                           ; preds = %list_grow_after898.i, %print_after565.i
  %list_len943.i = load i32, ptr %list_length_ptr693.i, align 4
  %list_iter_len_f64944.i = uitofp i32 %list_len943.i to double
  %iter_has_next9611280.not.i = icmp eq i32 %list_len943.i, 0
  br i1 %iter_has_next9611280.not.i, label %py_main.exit, label %for154_yield.i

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
  %list_capacity24.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth25.not.i = icmp ult i32 %list_len_inc.i, %list_capacity24.i
  br i1 %list_needs_growth25.not.i, label %list_grow_after27.i, label %list_grow26.i

list_grow26.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled28.i = shl i32 %list_capacity24.i, 1
  %list_required_capacity29.i = add i32 %list_len.i, 2
  %list_new_capacity31.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled28.i, i32 %list_required_capacity29.i)
  %list_value_bytes32.i = shl i32 %list_new_capacity31.i, 3
  %list_tag_bytes33.i = shl i32 %list_new_capacity31.i, 2
  %new_list_values38.i = tail call ptr @realloc(ptr %list_value_base.i, i32 %list_value_bytes32.i)
  %new_list_tags39.i = tail call ptr @realloc(ptr %list_tag_base.i, i32 %list_tag_bytes33.i)
  store ptr %new_list_values38.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags39.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity31.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after27.i

list_grow_after27.i:                              ; preds = %list_grow26.i, %list_grow_after.i
  %list_value_base42.i = load ptr, ptr %list_value_base_slot.i, align 8
  %2 = sext i32 %list_len_inc.i to i64
  %list_value_ptr43.i = getelementptr inbounds double, ptr %list_value_base42.i, i64 %2
  %list_tag_base45.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr46.i = getelementptr inbounds i32, ptr %list_tag_base45.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr43.i, align 8
  store i32 0, ptr %list_tag_ptr46.i, align 4
  %list_len_inc47.i = add i32 %list_len.i, 2
  store i32 %list_len_inc47.i, ptr %list_length_ptr.i, align 4
  %list_id72.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id73.i = add i32 %list_id72.i, 1
  store i32 %next_list_id73.i, ptr @pyib_next_list_id, align 4
  %3 = sext i32 %list_id72.i to i64
  %list_length_ptr74.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %3
  store i32 0, ptr %list_length_ptr74.i, align 4
  %list_capacity_ptr75.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %3
  store i32 8, ptr %list_capacity_ptr75.i, align 4
  %list_values_alloc76.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc77.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot78.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %3
  %list_tag_base_slot79.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %3
  store ptr %list_values_alloc76.i, ptr %list_value_base_slot78.i, align 8
  store ptr %list_tags_alloc77.i, ptr %list_tag_base_slot79.i, align 8
  %seq_id_f6480.i = uitofp i32 %list_id72.i to double
  %list_len83.i = load i32, ptr %list_length_ptr74.i, align 4
  %list_capacity86.i = load i32, ptr %list_capacity_ptr75.i, align 4
  %list_needs_growth87.not.i = icmp ult i32 %list_len83.i, %list_capacity86.i
  br i1 %list_needs_growth87.not.i, label %list_grow_after89.i, label %list_grow88.i

list_grow88.i:                                    ; preds = %list_grow_after27.i
  %list_capacity_doubled90.i = shl i32 %list_capacity86.i, 1
  %list_required_capacity91.i = add i32 %list_len83.i, 1
  %list_new_capacity93.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled90.i, i32 %list_required_capacity91.i)
  %list_value_bytes94.i = shl i32 %list_new_capacity93.i, 3
  %list_tag_bytes95.i = shl i32 %list_new_capacity93.i, 2
  %new_list_values100.i = tail call ptr @realloc(ptr %list_values_alloc76.i, i32 %list_value_bytes94.i)
  %new_list_tags101.i = tail call ptr @realloc(ptr %list_tags_alloc77.i, i32 %list_tag_bytes95.i)
  store ptr %new_list_values100.i, ptr %list_value_base_slot78.i, align 8
  store ptr %new_list_tags101.i, ptr %list_tag_base_slot79.i, align 8
  store i32 %list_new_capacity93.i, ptr %list_capacity_ptr75.i, align 4
  br label %list_grow_after89.i

list_grow_after89.i:                              ; preds = %list_grow88.i, %list_grow_after27.i
  %list_value_base104.i = load ptr, ptr %list_value_base_slot78.i, align 8
  %4 = sext i32 %list_len83.i to i64
  %list_value_ptr105.i = getelementptr inbounds double, ptr %list_value_base104.i, i64 %4
  %list_tag_base107.i = load ptr, ptr %list_tag_base_slot79.i, align 8
  %list_tag_ptr108.i = getelementptr inbounds i32, ptr %list_tag_base107.i, i64 %4
  store double 3.000000e+00, ptr %list_value_ptr105.i, align 8
  store i32 0, ptr %list_tag_ptr108.i, align 4
  %list_len_inc109.i = add i32 %list_len83.i, 1
  store i32 %list_len_inc109.i, ptr %list_length_ptr74.i, align 4
  %list_capacity115.i = load i32, ptr %list_capacity_ptr75.i, align 4
  %list_needs_growth116.not.i = icmp ult i32 %list_len_inc109.i, %list_capacity115.i
  br i1 %list_needs_growth116.not.i, label %list_grow_after118.i, label %list_grow117.i

list_grow117.i:                                   ; preds = %list_grow_after89.i
  %list_capacity_doubled119.i = shl i32 %list_capacity115.i, 1
  %list_required_capacity120.i = add i32 %list_len83.i, 2
  %list_new_capacity122.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled119.i, i32 %list_required_capacity120.i)
  %list_value_bytes123.i = shl i32 %list_new_capacity122.i, 3
  %list_tag_bytes124.i = shl i32 %list_new_capacity122.i, 2
  %new_list_values129.i = tail call ptr @realloc(ptr %list_value_base104.i, i32 %list_value_bytes123.i)
  %new_list_tags130.i = tail call ptr @realloc(ptr %list_tag_base107.i, i32 %list_tag_bytes124.i)
  store ptr %new_list_values129.i, ptr %list_value_base_slot78.i, align 8
  store ptr %new_list_tags130.i, ptr %list_tag_base_slot79.i, align 8
  store i32 %list_new_capacity122.i, ptr %list_capacity_ptr75.i, align 4
  br label %list_grow_after118.i

list_grow_after118.i:                             ; preds = %list_grow117.i, %list_grow_after89.i
  %list_value_base133.i = load ptr, ptr %list_value_base_slot78.i, align 8
  %5 = sext i32 %list_len_inc109.i to i64
  %list_value_ptr134.i = getelementptr inbounds double, ptr %list_value_base133.i, i64 %5
  %list_tag_base136.i = load ptr, ptr %list_tag_base_slot79.i, align 8
  %list_tag_ptr137.i = getelementptr inbounds i32, ptr %list_tag_base136.i, i64 %5
  store double 4.000000e+00, ptr %list_value_ptr134.i, align 8
  store i32 0, ptr %list_tag_ptr137.i, align 4
  %list_len_inc138.i = add i32 %list_len83.i, 2
  store i32 %list_len_inc138.i, ptr %list_length_ptr74.i, align 4
  %list_id163.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id164.i = add i32 %list_id163.i, 1
  store i32 %next_list_id164.i, ptr @pyib_next_list_id, align 4
  %6 = sext i32 %list_id163.i to i64
  %list_length_ptr165.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %6
  store i32 0, ptr %list_length_ptr165.i, align 4
  %list_capacity_ptr166.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %6
  store i32 8, ptr %list_capacity_ptr166.i, align 4
  %list_values_alloc167.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc168.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot169.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_tag_base_slot170.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %6
  store ptr %list_values_alloc167.i, ptr %list_value_base_slot169.i, align 8
  store ptr %list_tags_alloc168.i, ptr %list_tag_base_slot170.i, align 8
  %seq_id_f64171.i = uitofp i32 %list_id163.i to double
  %list_len174.i = load i32, ptr %list_length_ptr165.i, align 4
  %list_capacity177.i = load i32, ptr %list_capacity_ptr166.i, align 4
  %list_needs_growth178.not.i = icmp ult i32 %list_len174.i, %list_capacity177.i
  br i1 %list_needs_growth178.not.i, label %list_grow_after180.i, label %list_grow179.i

list_grow179.i:                                   ; preds = %list_grow_after118.i
  %list_capacity_doubled181.i = shl i32 %list_capacity177.i, 1
  %list_required_capacity182.i = add i32 %list_len174.i, 1
  %list_new_capacity184.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled181.i, i32 %list_required_capacity182.i)
  %list_value_bytes185.i = shl i32 %list_new_capacity184.i, 3
  %list_tag_bytes186.i = shl i32 %list_new_capacity184.i, 2
  %new_list_values191.i = tail call ptr @realloc(ptr %list_values_alloc167.i, i32 %list_value_bytes185.i)
  %new_list_tags192.i = tail call ptr @realloc(ptr %list_tags_alloc168.i, i32 %list_tag_bytes186.i)
  store ptr %new_list_values191.i, ptr %list_value_base_slot169.i, align 8
  store ptr %new_list_tags192.i, ptr %list_tag_base_slot170.i, align 8
  store i32 %list_new_capacity184.i, ptr %list_capacity_ptr166.i, align 4
  br label %list_grow_after180.i

list_grow_after180.i:                             ; preds = %list_grow179.i, %list_grow_after118.i
  %list_value_base195.i = load ptr, ptr %list_value_base_slot169.i, align 8
  %7 = sext i32 %list_len174.i to i64
  %list_value_ptr196.i = getelementptr inbounds double, ptr %list_value_base195.i, i64 %7
  %list_tag_base198.i = load ptr, ptr %list_tag_base_slot170.i, align 8
  %list_tag_ptr199.i = getelementptr inbounds i32, ptr %list_tag_base198.i, i64 %7
  store double 5.000000e+00, ptr %list_value_ptr196.i, align 8
  store i32 0, ptr %list_tag_ptr199.i, align 4
  %list_len_inc200.i = add i32 %list_len174.i, 1
  store i32 %list_len_inc200.i, ptr %list_length_ptr165.i, align 4
  %list_capacity206.i = load i32, ptr %list_capacity_ptr166.i, align 4
  %list_needs_growth207.not.i = icmp ult i32 %list_len_inc200.i, %list_capacity206.i
  br i1 %list_needs_growth207.not.i, label %list_grow_after209.i, label %list_grow208.i

list_grow208.i:                                   ; preds = %list_grow_after180.i
  %list_capacity_doubled210.i = shl i32 %list_capacity206.i, 1
  %list_required_capacity211.i = add i32 %list_len174.i, 2
  %list_new_capacity213.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled210.i, i32 %list_required_capacity211.i)
  %list_value_bytes214.i = shl i32 %list_new_capacity213.i, 3
  %list_tag_bytes215.i = shl i32 %list_new_capacity213.i, 2
  %new_list_values220.i = tail call ptr @realloc(ptr %list_value_base195.i, i32 %list_value_bytes214.i)
  %new_list_tags221.i = tail call ptr @realloc(ptr %list_tag_base198.i, i32 %list_tag_bytes215.i)
  store ptr %new_list_values220.i, ptr %list_value_base_slot169.i, align 8
  store ptr %new_list_tags221.i, ptr %list_tag_base_slot170.i, align 8
  store i32 %list_new_capacity213.i, ptr %list_capacity_ptr166.i, align 4
  br label %list_grow_after209.i

list_grow_after209.i:                             ; preds = %list_grow208.i, %list_grow_after180.i
  %list_value_base224.i = load ptr, ptr %list_value_base_slot169.i, align 8
  %8 = sext i32 %list_len_inc200.i to i64
  %list_value_ptr225.i = getelementptr inbounds double, ptr %list_value_base224.i, i64 %8
  %list_tag_base227.i = load ptr, ptr %list_tag_base_slot170.i, align 8
  %list_tag_ptr228.i = getelementptr inbounds i32, ptr %list_tag_base227.i, i64 %8
  store double 6.000000e+00, ptr %list_value_ptr225.i, align 8
  store i32 0, ptr %list_tag_ptr228.i, align 4
  %list_len_inc229.i = add i32 %list_len174.i, 2
  store i32 %list_len_inc229.i, ptr %list_length_ptr165.i, align 4
  %list_id252.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id253.i = add i32 %list_id252.i, 1
  store i32 %next_list_id253.i, ptr @pyib_next_list_id, align 4
  %9 = sext i32 %list_id252.i to i64
  %list_length_ptr254.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %9
  store i32 0, ptr %list_length_ptr254.i, align 4
  %list_capacity_ptr255.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %9
  store i32 8, ptr %list_capacity_ptr255.i, align 4
  %list_values_alloc256.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc257.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot258.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %9
  %list_tag_base_slot259.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %9
  store ptr %list_values_alloc256.i, ptr %list_value_base_slot258.i, align 8
  store ptr %list_tags_alloc257.i, ptr %list_tag_base_slot259.i, align 8
  %list_len263.i = load i32, ptr %list_length_ptr254.i, align 4
  %list_capacity266.i = load i32, ptr %list_capacity_ptr255.i, align 4
  %list_needs_growth267.not.i = icmp ult i32 %list_len263.i, %list_capacity266.i
  br i1 %list_needs_growth267.not.i, label %list_grow_after269.i, label %list_grow268.i

list_grow268.i:                                   ; preds = %list_grow_after209.i
  %list_capacity_doubled270.i = shl i32 %list_capacity266.i, 1
  %list_required_capacity271.i = add i32 %list_len263.i, 1
  %list_new_capacity273.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled270.i, i32 %list_required_capacity271.i)
  %list_value_bytes274.i = shl i32 %list_new_capacity273.i, 3
  %list_tag_bytes275.i = shl i32 %list_new_capacity273.i, 2
  %new_list_values280.i = tail call ptr @realloc(ptr %list_values_alloc256.i, i32 %list_value_bytes274.i)
  %new_list_tags281.i = tail call ptr @realloc(ptr %list_tags_alloc257.i, i32 %list_tag_bytes275.i)
  store ptr %new_list_values280.i, ptr %list_value_base_slot258.i, align 8
  store ptr %new_list_tags281.i, ptr %list_tag_base_slot259.i, align 8
  store i32 %list_new_capacity273.i, ptr %list_capacity_ptr255.i, align 4
  br label %list_grow_after269.i

list_grow_after269.i:                             ; preds = %list_grow268.i, %list_grow_after209.i
  %list_value_base284.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %10 = sext i32 %list_len263.i to i64
  %list_value_ptr285.i = getelementptr inbounds double, ptr %list_value_base284.i, i64 %10
  %list_tag_base287.i = load ptr, ptr %list_tag_base_slot259.i, align 8
  %list_tag_ptr288.i = getelementptr inbounds i32, ptr %list_tag_base287.i, i64 %10
  store double %seq_id_f64.i, ptr %list_value_ptr285.i, align 8
  store i32 5, ptr %list_tag_ptr288.i, align 4
  %list_len_inc289.i = add i32 %list_len263.i, 1
  store i32 %list_len_inc289.i, ptr %list_length_ptr254.i, align 4
  %list_capacity295.i = load i32, ptr %list_capacity_ptr255.i, align 4
  %list_needs_growth296.not.i = icmp ult i32 %list_len_inc289.i, %list_capacity295.i
  br i1 %list_needs_growth296.not.i, label %list_grow_after298.i, label %list_grow297.i

list_grow297.i:                                   ; preds = %list_grow_after269.i
  %list_capacity_doubled299.i = shl i32 %list_capacity295.i, 1
  %list_required_capacity300.i = add i32 %list_len263.i, 2
  %list_new_capacity302.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled299.i, i32 %list_required_capacity300.i)
  %list_value_bytes303.i = shl i32 %list_new_capacity302.i, 3
  %list_tag_bytes304.i = shl i32 %list_new_capacity302.i, 2
  %new_list_values309.i = tail call ptr @realloc(ptr %list_value_base284.i, i32 %list_value_bytes303.i)
  %new_list_tags310.i = tail call ptr @realloc(ptr %list_tag_base287.i, i32 %list_tag_bytes304.i)
  store ptr %new_list_values309.i, ptr %list_value_base_slot258.i, align 8
  store ptr %new_list_tags310.i, ptr %list_tag_base_slot259.i, align 8
  store i32 %list_new_capacity302.i, ptr %list_capacity_ptr255.i, align 4
  br label %list_grow_after298.i

list_grow_after298.i:                             ; preds = %list_grow297.i, %list_grow_after269.i
  %list_value_base313.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %11 = sext i32 %list_len_inc289.i to i64
  %list_value_ptr314.i = getelementptr inbounds double, ptr %list_value_base313.i, i64 %11
  %list_tag_base316.i = load ptr, ptr %list_tag_base_slot259.i, align 8
  %list_tag_ptr317.i = getelementptr inbounds i32, ptr %list_tag_base316.i, i64 %11
  store double %seq_id_f6480.i, ptr %list_value_ptr314.i, align 8
  store i32 5, ptr %list_tag_ptr317.i, align 4
  %list_len_inc318.i = add i32 %list_len263.i, 2
  store i32 %list_len_inc318.i, ptr %list_length_ptr254.i, align 4
  %list_capacity324.i = load i32, ptr %list_capacity_ptr255.i, align 4
  %list_needs_growth325.not.i = icmp ult i32 %list_len_inc318.i, %list_capacity324.i
  br i1 %list_needs_growth325.not.i, label %list_grow_after327.i, label %list_grow326.i

list_grow326.i:                                   ; preds = %list_grow_after298.i
  %list_capacity_doubled328.i = shl i32 %list_capacity324.i, 1
  %list_required_capacity329.i = add i32 %list_len263.i, 3
  %list_new_capacity331.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled328.i, i32 %list_required_capacity329.i)
  %list_value_bytes332.i = shl i32 %list_new_capacity331.i, 3
  %list_tag_bytes333.i = shl i32 %list_new_capacity331.i, 2
  %new_list_values338.i = tail call ptr @realloc(ptr %list_value_base313.i, i32 %list_value_bytes332.i)
  %new_list_tags339.i = tail call ptr @realloc(ptr %list_tag_base316.i, i32 %list_tag_bytes333.i)
  store ptr %new_list_values338.i, ptr %list_value_base_slot258.i, align 8
  store ptr %new_list_tags339.i, ptr %list_tag_base_slot259.i, align 8
  store i32 %list_new_capacity331.i, ptr %list_capacity_ptr255.i, align 4
  br label %list_grow_after327.i

list_grow_after327.i:                             ; preds = %list_grow326.i, %list_grow_after298.i
  %list_value_base342.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %12 = sext i32 %list_len_inc318.i to i64
  %list_value_ptr343.i = getelementptr inbounds double, ptr %list_value_base342.i, i64 %12
  %list_tag_base345.i = load ptr, ptr %list_tag_base_slot259.i, align 8
  %list_tag_ptr346.i = getelementptr inbounds i32, ptr %list_tag_base345.i, i64 %12
  store double %seq_id_f64171.i, ptr %list_value_ptr343.i, align 8
  store i32 5, ptr %list_tag_ptr346.i, align 4
  %list_len_inc347.i = add i32 %list_len263.i, 3
  store i32 %list_len_inc347.i, ptr %list_length_ptr254.i, align 4
  %list_value.i = load double, ptr %list_value_base342.i, align 8
  %list_load_id406.i = fptoui double %list_value.i to i32
  %13 = sext i32 %list_load_id406.i to i64
  %list_value_base_slot407.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %13
  %list_value_base408.i = load ptr, ptr %list_value_base_slot407.i, align 8
  %list_value_ptr409.i = getelementptr inbounds double, ptr %list_value_base408.i, i64 1
  %list_tag_base_slot410.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %13
  %list_tag_base411.i = load ptr, ptr %list_tag_base_slot410.i, align 8
  %list_tag_ptr412.i = getelementptr inbounds i32, ptr %list_tag_base411.i, i64 1
  %list_value413.i = load double, ptr %list_value_ptr409.i, align 8
  %list_tag414.i = load i32, ptr %list_tag_ptr412.i, align 4
  switch i32 %list_tag414.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 7, label %print_tuple.i
    i32 6, label %print_dict.i
    i32 4, label %print_after.i
  ]

print_bool.i:                                     ; preds = %list_grow_after327.i
  %bool_true.i = fcmp ueq double %list_value413.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_list.i:                                     ; preds = %list_grow_after327.i
  %putchar1229.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %list_value413.i to i32
  %14 = sext i32 %list_len_id.i to i64
  %list_length_ptr425.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %14
  %list_len426.i = load i32, ptr %list_length_ptr425.i, align 4
  %print_list_keep_going1266.not.i = icmp eq i32 %list_len426.i, 0
  br i1 %print_list_keep_going1266.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot429.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %14
  %list_value_base430.peel.i = load ptr, ptr %list_value_base_slot429.i, align 8
  %list_value435.peel.i = load double, ptr %list_value_base430.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value435.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len426.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %list_grow_after327.i
  %putchar1226.i = tail call i32 @putchar(i32 40)
  %list_len_id438.i = fptoui double %list_value413.i to i32
  %15 = sext i32 %list_len_id438.i to i64
  %list_length_ptr439.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %15
  %list_len440.i = load i32, ptr %list_length_ptr439.i, align 4
  %cond.i = icmp eq i32 %list_len440.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_body443.lr.ph.i

print_list_body443.lr.ph.i:                       ; preds = %print_tuple.i
  %list_value_base_slot453.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %15
  %list_value_base454.peel.i = load ptr, ptr %list_value_base_slot453.i, align 8
  %list_value459.peel.i = load double, ptr %list_value_base454.peel.i, align 8
  %print_inline_number_call461.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value459.peel.i)
  %cond1289.i = icmp eq i32 %list_len440.i, 1
  br i1 %cond1289.i, label %print_tuple_single_comma.i, label %print_list_body443.i

print_dict.i:                                     ; preds = %list_grow_after327.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after.i

print_number.i:                                   ; preds = %list_grow_after327.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value413.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_tuple_close.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %print_dict.i, %list_grow_after327.i
  %list_value_base504.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %list_value_ptr505.i = getelementptr inbounds double, ptr %list_value_base504.i, i64 2
  %list_value509.i = load double, ptr %list_value_ptr505.i, align 8
  %list_load_id538.i = fptoui double %list_value509.i to i32
  %16 = sext i32 %list_load_id538.i to i64
  %list_value_base_slot539.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %16
  %list_value_base540.i = load ptr, ptr %list_value_base_slot539.i, align 8
  %list_tag_base_slot542.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %16
  %list_tag_base543.i = load ptr, ptr %list_tag_base_slot542.i, align 8
  %list_value545.i = load double, ptr %list_value_base540.i, align 8
  %list_tag546.i = load i32, ptr %list_tag_base543.i, align 4
  switch i32 %list_tag546.i, label %print_number564.i [
    i32 1, label %print_bool559.i
    i32 5, label %print_list561.i
    i32 7, label %print_tuple562.i
    i32 6, label %print_dict563.i
    i32 4, label %print_after565.i
  ]

print_true.i:                                     ; preds = %print_bool.i
  %puts1233.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts1232.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.55)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge12301267.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base430.i = load ptr, ptr %list_value_base_slot429.i, align 8
  %17 = sext i32 %storemerge12301267.i to i64
  %list_value_ptr431.i = getelementptr inbounds double, ptr %list_value_base430.i, i64 %17
  %list_value435.i = load double, ptr %list_value_ptr431.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value435.i)
  %print_list_next.i = add nuw i32 %storemerge12301267.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len426.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts1231.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.54)
  br label %print_after.i

print_list_body443.i:                             ; preds = %print_list_body443.lr.ph.i, %print_list_body443.i
  %storemerge1265.i = phi i32 [ %print_list_next463.i, %print_list_body443.i ], [ 1, %print_list_body443.lr.ph.i ]
  %print_list_comma_call451.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base454.i = load ptr, ptr %list_value_base_slot453.i, align 8
  %18 = sext i32 %storemerge1265.i to i64
  %list_value_ptr455.i = getelementptr inbounds double, ptr %list_value_base454.i, i64 %18
  %list_value459.i = load double, ptr %list_value_ptr455.i, align 8
  %print_inline_number_call461.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value459.i)
  %print_list_next463.i = add nuw i32 %storemerge1265.i, 1
  %print_list_keep_going446.i = icmp ult i32 %print_list_next463.i, %list_len440.i
  br i1 %print_list_keep_going446.i, label %print_list_body443.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_body443.lr.ph.i
  %putchar1227.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body443.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts1228.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after.i

print_bool559.i:                                  ; preds = %print_after.i
  %bool_true575.i = fcmp ueq double %list_value545.i, 0.000000e+00
  br i1 %bool_true575.i, label %print_false577.i, label %print_true576.i

print_list561.i:                                  ; preds = %print_after.i
  %putchar1241.i = tail call i32 @putchar(i32 91)
  %list_len_id583.i = fptoui double %list_value545.i to i32
  %19 = sext i32 %list_len_id583.i to i64
  %list_length_ptr584.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %19
  %list_len585.i = load i32, ptr %list_length_ptr584.i, align 4
  %print_list_keep_going5911270.not.i = icmp eq i32 %list_len585.i, 0
  br i1 %print_list_keep_going5911270.not.i, label %print_list_after589.i, label %print_list_body588.lr.ph.i

print_list_body588.lr.ph.i:                       ; preds = %print_list561.i
  %list_value_base_slot598.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %19
  %list_value_base599.peel.i = load ptr, ptr %list_value_base_slot598.i, align 8
  %list_value604.peel.i = load double, ptr %list_value_base599.peel.i, align 8
  %print_inline_number_call606.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value604.peel.i)
  %print_list_keep_going591.peel.not.i = icmp eq i32 %list_len585.i, 1
  br i1 %print_list_keep_going591.peel.not.i, label %print_list_after589.i, label %print_list_body588.i

print_tuple562.i:                                 ; preds = %print_after.i
  %putchar1237.i = tail call i32 @putchar(i32 40)
  %list_len_id611.i = fptoui double %list_value545.i to i32
  %20 = sext i32 %list_len_id611.i to i64
  %list_length_ptr612.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %20
  %list_len613.i = load i32, ptr %list_length_ptr612.i, align 4
  %cond1290.i = icmp eq i32 %list_len613.i, 0
  br i1 %cond1290.i, label %print_tuple_close638.i, label %print_list_body616.lr.ph.i

print_list_body616.lr.ph.i:                       ; preds = %print_tuple562.i
  %list_value_base_slot626.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %20
  %list_value_base627.peel.i = load ptr, ptr %list_value_base_slot626.i, align 8
  %list_value632.peel.i = load double, ptr %list_value_base627.peel.i, align 8
  %print_inline_number_call634.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value632.peel.i)
  %cond1291.i = icmp eq i32 %list_len613.i, 1
  br i1 %cond1291.i, label %print_tuple_single_comma637.i, label %print_list_body616.i

print_dict563.i:                                  ; preds = %print_after.i
  %putchar1234.i = tail call i32 @putchar(i32 123)
  %puts1236.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after565.i

print_number564.i:                                ; preds = %print_after.i
  %print_number_call680.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value545.i)
  br label %print_after565.i

print_after565.i:                                 ; preds = %print_tuple_close638.i, %print_list_after589.i, %print_false577.i, %print_true576.i, %print_number564.i, %print_dict563.i, %print_after.i
  %list_id691.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id692.i = add i32 %list_id691.i, 1
  store i32 %next_list_id692.i, ptr @pyib_next_list_id, align 4
  %21 = sext i32 %list_id691.i to i64
  %list_length_ptr693.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %21
  store i32 0, ptr %list_length_ptr693.i, align 4
  %list_capacity_ptr694.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %21
  store i32 8, ptr %list_capacity_ptr694.i, align 4
  %list_values_alloc695.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc696.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot697.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %21
  %list_tag_base_slot698.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %21
  store ptr %list_values_alloc695.i, ptr %list_value_base_slot697.i, align 8
  store ptr %list_tags_alloc696.i, ptr %list_tag_base_slot698.i, align 8
  %list_len724.i = load i32, ptr %list_length_ptr254.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len724.i to double
  %iter_has_next1273.not.i = icmp eq i32 %list_len724.i, 0
  br i1 %iter_has_next1273.not.i, label %b148.i, label %for88_yield.i

print_true576.i:                                  ; preds = %print_bool559.i
  %puts1245.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after565.i

print_false577.i:                                 ; preds = %print_bool559.i
  %puts1244.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.55)
  br label %print_after565.i

print_list_body588.i:                             ; preds = %print_list_body588.lr.ph.i, %print_list_body588.i
  %storemerge12421271.i = phi i32 [ %print_list_next608.i, %print_list_body588.i ], [ 1, %print_list_body588.lr.ph.i ]
  %print_list_comma_call596.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base599.i = load ptr, ptr %list_value_base_slot598.i, align 8
  %22 = sext i32 %storemerge12421271.i to i64
  %list_value_ptr600.i = getelementptr inbounds double, ptr %list_value_base599.i, i64 %22
  %list_value604.i = load double, ptr %list_value_ptr600.i, align 8
  %print_inline_number_call606.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value604.i)
  %print_list_next608.i = add nuw i32 %storemerge12421271.i, 1
  %print_list_keep_going591.i = icmp ult i32 %print_list_next608.i, %list_len585.i
  br i1 %print_list_keep_going591.i, label %print_list_body588.i, label %print_list_after589.i, !llvm.loop !3

print_list_after589.i:                            ; preds = %print_list_body588.i, %print_list_body588.lr.ph.i, %print_list561.i
  %puts1243.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.54)
  br label %print_after565.i

print_list_body616.i:                             ; preds = %print_list_body616.lr.ph.i, %print_list_body616.i
  %storemerge12381269.i = phi i32 [ %print_list_next636.i, %print_list_body616.i ], [ 1, %print_list_body616.lr.ph.i ]
  %print_list_comma_call624.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base627.i = load ptr, ptr %list_value_base_slot626.i, align 8
  %23 = sext i32 %storemerge12381269.i to i64
  %list_value_ptr628.i = getelementptr inbounds double, ptr %list_value_base627.i, i64 %23
  %list_value632.i = load double, ptr %list_value_ptr628.i, align 8
  %print_inline_number_call634.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value632.i)
  %print_list_next636.i = add nuw i32 %storemerge12381269.i, 1
  %print_list_keep_going619.i = icmp ult i32 %print_list_next636.i, %list_len613.i
  br i1 %print_list_keep_going619.i, label %print_list_body616.i, label %print_tuple_close638.i, !llvm.loop !4

print_tuple_single_comma637.i:                    ; preds = %print_list_body616.lr.ph.i
  %putchar1239.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close638.i

print_tuple_close638.i:                           ; preds = %print_list_body616.i, %print_tuple_single_comma637.i, %print_tuple562.i
  %puts1240.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after565.i

for88_yield.i:                                    ; preds = %print_after565.i, %list_grow_after898.i
  %iter_next12721274.i = phi double [ %iter_next.i, %list_grow_after898.i ], [ 0.000000e+00, %print_after565.i ]
  %iter_next.i = fadd double %iter_next12721274.i, 1.000000e+00
  %list_iter_index.i = fptoui double %iter_next12721274.i to i32
  %list_value_base741.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %24 = sext i32 %list_iter_index.i to i64
  %list_value_ptr742.i = getelementptr inbounds double, ptr %list_value_base741.i, i64 %24
  %list_value746.i = load double, ptr %list_value_ptr742.i, align 8
  %list_load_id803.i = fptoui double %list_value746.i to i32
  %25 = sext i32 %list_load_id803.i to i64
  %list_value_base_slot804.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %25
  %list_value_base805.i = load ptr, ptr %list_value_base_slot804.i, align 8
  %list_value810.i = load double, ptr %list_value_base805.i, align 8
  %list_value_ptr850.i = getelementptr inbounds double, ptr %list_value_base805.i, i64 1
  %list_value854.i = load double, ptr %list_value_ptr850.i, align 8
  %fadd.i = fadd double %list_value810.i, %list_value854.i
  %list_len892.i = load i32, ptr %list_length_ptr693.i, align 4
  %list_capacity895.i = load i32, ptr %list_capacity_ptr694.i, align 4
  %list_needs_growth896.not.i = icmp ult i32 %list_len892.i, %list_capacity895.i
  br i1 %list_needs_growth896.not.i, label %list_grow_after898.i, label %list_grow897.i

list_grow897.i:                                   ; preds = %for88_yield.i
  %list_capacity_doubled899.i = shl i32 %list_capacity895.i, 1
  %list_required_capacity900.i = add i32 %list_len892.i, 1
  %list_new_capacity902.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled899.i, i32 %list_required_capacity900.i)
  %list_value_bytes903.i = shl i32 %list_new_capacity902.i, 3
  %list_tag_bytes904.i = shl i32 %list_new_capacity902.i, 2
  %old_list_values907.i = load ptr, ptr %list_value_base_slot697.i, align 8
  %old_list_tags908.i = load ptr, ptr %list_tag_base_slot698.i, align 8
  %new_list_values909.i = tail call ptr @realloc(ptr %old_list_values907.i, i32 %list_value_bytes903.i)
  %new_list_tags910.i = tail call ptr @realloc(ptr %old_list_tags908.i, i32 %list_tag_bytes904.i)
  store ptr %new_list_values909.i, ptr %list_value_base_slot697.i, align 8
  store ptr %new_list_tags910.i, ptr %list_tag_base_slot698.i, align 8
  store i32 %list_new_capacity902.i, ptr %list_capacity_ptr694.i, align 4
  br label %list_grow_after898.i

list_grow_after898.i:                             ; preds = %list_grow897.i, %for88_yield.i
  %list_value_base913.i = load ptr, ptr %list_value_base_slot697.i, align 8
  %26 = sext i32 %list_len892.i to i64
  %list_value_ptr914.i = getelementptr inbounds double, ptr %list_value_base913.i, i64 %26
  %list_tag_base916.i = load ptr, ptr %list_tag_base_slot698.i, align 8
  %list_tag_ptr917.i = getelementptr inbounds i32, ptr %list_tag_base916.i, i64 %26
  store double %fadd.i, ptr %list_value_ptr914.i, align 8
  store i32 0, ptr %list_tag_ptr917.i, align 4
  %list_len_inc918.i = add i32 %list_len892.i, 1
  store i32 %list_len_inc918.i, ptr %list_length_ptr693.i, align 4
  %iter_has_next.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next.i, label %for88_yield.i, label %b148.i

for154_yield.i:                                   ; preds = %b148.i, %print_after1013.i
  %iter_next96212791281.i = phi double [ %iter_next962.i, %print_after1013.i ], [ 0.000000e+00, %b148.i ]
  %iter_next962.i = fadd double %iter_next96212791281.i, 1.000000e+00
  %list_iter_index973.i = fptoui double %iter_next96212791281.i to i32
  %list_value_base976.i = load ptr, ptr %list_value_base_slot697.i, align 8
  %27 = sext i32 %list_iter_index973.i to i64
  %list_value_ptr977.i = getelementptr inbounds double, ptr %list_value_base976.i, i64 %27
  %list_tag_base979.i = load ptr, ptr %list_tag_base_slot698.i, align 8
  %list_tag_ptr980.i = getelementptr inbounds i32, ptr %list_tag_base979.i, i64 %27
  %list_value981.i = load double, ptr %list_value_ptr977.i, align 8
  %list_tag982.i = load i32, ptr %list_tag_ptr980.i, align 4
  switch i32 %list_tag982.i, label %print_number1012.i [
    i32 1, label %print_bool1007.i
    i32 5, label %print_list1009.i
    i32 7, label %print_tuple1010.i
    i32 6, label %print_dict1011.i
    i32 4, label %print_after1013.i
  ]

print_bool1007.i:                                 ; preds = %for154_yield.i
  %bool_true1023.i = fcmp ueq double %list_value981.i, 0.000000e+00
  br i1 %bool_true1023.i, label %print_false1025.i, label %print_true1024.i

print_list1009.i:                                 ; preds = %for154_yield.i
  %putchar1255.i = tail call i32 @putchar(i32 91)
  %list_len_id1031.i = fptoui double %list_value981.i to i32
  %28 = sext i32 %list_len_id1031.i to i64
  %list_length_ptr1032.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %28
  %list_len1033.i = load i32, ptr %list_length_ptr1032.i, align 4
  %print_list_keep_going10391277.not.i = icmp eq i32 %list_len1033.i, 0
  br i1 %print_list_keep_going10391277.not.i, label %print_list_after1037.i, label %print_list_body1036.lr.ph.i

print_list_body1036.lr.ph.i:                      ; preds = %print_list1009.i
  %list_value_base_slot1046.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %28
  %list_value_base1047.peel.i = load ptr, ptr %list_value_base_slot1046.i, align 8
  %list_value1052.peel.i = load double, ptr %list_value_base1047.peel.i, align 8
  %print_inline_number_call1054.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value1052.peel.i)
  %print_list_keep_going1039.peel.not.i = icmp eq i32 %list_len1033.i, 1
  br i1 %print_list_keep_going1039.peel.not.i, label %print_list_after1037.i, label %print_list_body1036.i

print_tuple1010.i:                                ; preds = %for154_yield.i
  %putchar1251.i = tail call i32 @putchar(i32 40)
  %list_len_id1059.i = fptoui double %list_value981.i to i32
  %29 = sext i32 %list_len_id1059.i to i64
  %list_length_ptr1060.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %29
  %list_len1061.i = load i32, ptr %list_length_ptr1060.i, align 4
  %cond1292.i = icmp eq i32 %list_len1061.i, 0
  br i1 %cond1292.i, label %print_tuple_close1086.i, label %print_list_body1064.lr.ph.i

print_list_body1064.lr.ph.i:                      ; preds = %print_tuple1010.i
  %list_value_base_slot1074.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %29
  %list_value_base1075.peel.i = load ptr, ptr %list_value_base_slot1074.i, align 8
  %list_value1080.peel.i = load double, ptr %list_value_base1075.peel.i, align 8
  %print_inline_number_call1082.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value1080.peel.i)
  %cond1293.i = icmp eq i32 %list_len1061.i, 1
  br i1 %cond1293.i, label %print_tuple_single_comma1085.i, label %print_list_body1064.i

print_dict1011.i:                                 ; preds = %for154_yield.i
  %putchar1248.i = tail call i32 @putchar(i32 123)
  %puts1250.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after1013.i

print_number1012.i:                               ; preds = %for154_yield.i
  %print_number_call1128.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value981.i)
  br label %print_after1013.i

print_after1013.i:                                ; preds = %print_tuple_close1086.i, %print_list_after1037.i, %print_false1025.i, %print_true1024.i, %print_number1012.i, %print_dict1011.i, %for154_yield.i
  %iter_has_next961.i = fcmp olt double %iter_next962.i, %list_iter_len_f64944.i
  br i1 %iter_has_next961.i, label %for154_yield.i, label %py_main.exit

print_true1024.i:                                 ; preds = %print_bool1007.i
  %puts1259.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after1013.i

print_false1025.i:                                ; preds = %print_bool1007.i
  %puts1258.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.55)
  br label %print_after1013.i

print_list_body1036.i:                            ; preds = %print_list_body1036.lr.ph.i, %print_list_body1036.i
  %storemerge12561278.i = phi i32 [ %print_list_next1056.i, %print_list_body1036.i ], [ 1, %print_list_body1036.lr.ph.i ]
  %print_list_comma_call1044.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base1047.i = load ptr, ptr %list_value_base_slot1046.i, align 8
  %30 = sext i32 %storemerge12561278.i to i64
  %list_value_ptr1048.i = getelementptr inbounds double, ptr %list_value_base1047.i, i64 %30
  %list_value1052.i = load double, ptr %list_value_ptr1048.i, align 8
  %print_inline_number_call1054.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value1052.i)
  %print_list_next1056.i = add nuw i32 %storemerge12561278.i, 1
  %print_list_keep_going1039.i = icmp ult i32 %print_list_next1056.i, %list_len1033.i
  br i1 %print_list_keep_going1039.i, label %print_list_body1036.i, label %print_list_after1037.i, !llvm.loop !5

print_list_after1037.i:                           ; preds = %print_list_body1036.i, %print_list_body1036.lr.ph.i, %print_list1009.i
  %puts1257.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.54)
  br label %print_after1013.i

print_list_body1064.i:                            ; preds = %print_list_body1064.lr.ph.i, %print_list_body1064.i
  %storemerge12521276.i = phi i32 [ %print_list_next1084.i, %print_list_body1064.i ], [ 1, %print_list_body1064.lr.ph.i ]
  %print_list_comma_call1072.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base1075.i = load ptr, ptr %list_value_base_slot1074.i, align 8
  %31 = sext i32 %storemerge12521276.i to i64
  %list_value_ptr1076.i = getelementptr inbounds double, ptr %list_value_base1075.i, i64 %31
  %list_value1080.i = load double, ptr %list_value_ptr1076.i, align 8
  %print_inline_number_call1082.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value1080.i)
  %print_list_next1084.i = add nuw i32 %storemerge12521276.i, 1
  %print_list_keep_going1067.i = icmp ult i32 %print_list_next1084.i, %list_len1061.i
  br i1 %print_list_keep_going1067.i, label %print_list_body1064.i, label %print_tuple_close1086.i, !llvm.loop !6

print_tuple_single_comma1085.i:                   ; preds = %print_list_body1064.lr.ph.i
  %putchar1253.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1086.i

print_tuple_close1086.i:                          ; preds = %print_list_body1064.i, %print_tuple_single_comma1085.i, %print_tuple1010.i
  %puts1254.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after1013.i

py_main.exit:                                     ; preds = %print_after1013.i, %b148.i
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
