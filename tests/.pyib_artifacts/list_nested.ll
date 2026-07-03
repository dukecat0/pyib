; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@list_comma.19 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.20 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.28 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.36 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.37 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.38 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.39 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  %list_id_f64.i = uitofp i32 %list_id.i to double
  %list_len.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

b90.i:                                            ; preds = %list_grow_after825.i, %print_after532.i
  %list_len870.i = load i32, ptr %list_length_ptr626.i, align 4
  %list_iter_len_f64871.i = uitofp i32 %list_len870.i to double
  %iter_has_next8861170.not.i = icmp eq i32 %list_len870.i, 0
  br i1 %iter_has_next8861170.not.i, label %b108.i, label %for94_yield.i

b108.i:                                           ; preds = %print_after937.i, %b90.i
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going1173.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going1173.not.i, label %py_main.exit, label %list_free_body.i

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
  %list_length_ptr74.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %3
  store i32 0, ptr %list_length_ptr74.i, align 4
  %list_capacity_ptr75.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %3
  store i32 8, ptr %list_capacity_ptr75.i, align 4
  %list_values_alloc76.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc77.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot78.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %3
  %list_tag_base_slot79.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %3
  store ptr %list_values_alloc76.i, ptr %list_value_base_slot78.i, align 8
  store ptr %list_tags_alloc77.i, ptr %list_tag_base_slot79.i, align 8
  %list_id_f6480.i = uitofp i32 %list_id72.i to double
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
  %list_length_ptr165.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %6
  store i32 0, ptr %list_length_ptr165.i, align 4
  %list_capacity_ptr166.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %6
  store i32 8, ptr %list_capacity_ptr166.i, align 4
  %list_values_alloc167.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc168.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot169.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_tag_base_slot170.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %6
  store ptr %list_values_alloc167.i, ptr %list_value_base_slot169.i, align 8
  store ptr %list_tags_alloc168.i, ptr %list_tag_base_slot170.i, align 8
  %list_id_f64171.i = uitofp i32 %list_id163.i to double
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
  %list_length_ptr254.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %9
  store i32 0, ptr %list_length_ptr254.i, align 4
  %list_capacity_ptr255.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %9
  store i32 8, ptr %list_capacity_ptr255.i, align 4
  %list_values_alloc256.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc257.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot258.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %9
  %list_tag_base_slot259.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %9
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
  store double %list_id_f64.i, ptr %list_value_ptr285.i, align 8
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
  store double %list_id_f6480.i, ptr %list_value_ptr314.i, align 8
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
  store double %list_id_f64171.i, ptr %list_value_ptr343.i, align 8
  store i32 5, ptr %list_tag_ptr346.i, align 4
  %list_len_inc347.i = add i32 %list_len263.i, 3
  store i32 %list_len_inc347.i, ptr %list_length_ptr254.i, align 4
  %list_value.i = load double, ptr %list_value_base342.i, align 8
  %list_load_id405.i = fptoui double %list_value.i to i32
  %13 = sext i32 %list_load_id405.i to i64
  %list_value_base_slot406.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %13
  %list_value_base407.i = load ptr, ptr %list_value_base_slot406.i, align 8
  %list_value_ptr408.i = getelementptr inbounds nuw i8, ptr %list_value_base407.i, i64 8
  %list_tag_base_slot409.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %13
  %list_tag_base410.i = load ptr, ptr %list_tag_base_slot409.i, align 8
  %list_tag_ptr411.i = getelementptr inbounds nuw i8, ptr %list_tag_base410.i, i64 4
  %list_value412.i = load double, ptr %list_value_ptr408.i, align 8
  %list_tag413.i = load i32, ptr %list_tag_ptr411.i, align 4
  switch i32 %list_tag413.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 6, label %print_dict.i
    i32 4, label %print_after.i
  ]

print_bool.i:                                     ; preds = %list_grow_after327.i
  %bool_true.i = fcmp ueq double %list_value412.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_list.i:                                     ; preds = %list_grow_after327.i
  %putchar1133.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %list_value412.i to i32
  %14 = sext i32 %list_len_id.i to i64
  %list_length_ptr424.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %14
  %list_len425.i = load i32, ptr %list_length_ptr424.i, align 4
  %print_list_keep_going1160.not.i = icmp eq i32 %list_len425.i, 0
  br i1 %print_list_keep_going1160.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot428.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %14
  %list_value_base429.peel.i = load ptr, ptr %list_value_base_slot428.i, align 8
  %list_value434.peel.i = load double, ptr %list_value_base429.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value434.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len425.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_dict.i:                                     ; preds = %list_grow_after327.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after.i

print_number.i:                                   ; preds = %list_grow_after327.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value412.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %print_dict.i, %list_grow_after327.i
  %list_value_base475.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %list_value_ptr476.i = getelementptr inbounds nuw i8, ptr %list_value_base475.i, i64 16
  %list_value480.i = load double, ptr %list_value_ptr476.i, align 8
  %list_load_id506.i = fptoui double %list_value480.i to i32
  %15 = sext i32 %list_load_id506.i to i64
  %list_value_base_slot507.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %15
  %list_value_base508.i = load ptr, ptr %list_value_base_slot507.i, align 8
  %list_tag_base_slot510.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %15
  %list_tag_base511.i = load ptr, ptr %list_tag_base_slot510.i, align 8
  %list_value513.i = load double, ptr %list_value_base508.i, align 8
  %list_tag514.i = load i32, ptr %list_tag_base511.i, align 4
  switch i32 %list_tag514.i, label %print_number531.i [
    i32 1, label %print_bool527.i
    i32 5, label %print_list529.i
    i32 6, label %print_dict530.i
    i32 4, label %print_after532.i
  ]

print_true.i:                                     ; preds = %print_bool.i
  %puts1136.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts1135.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge1161.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.19)
  %list_value_base429.i = load ptr, ptr %list_value_base_slot428.i, align 8
  %16 = sext i32 %storemerge1161.i to i64
  %list_value_ptr430.i = getelementptr inbounds double, ptr %list_value_base429.i, i64 %16
  %list_value434.i = load double, ptr %list_value_ptr430.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value434.i)
  %print_list_next.i = add nuw i32 %storemerge1161.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len425.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts1134.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after.i

print_bool527.i:                                  ; preds = %print_after.i
  %bool_true540.i = fcmp ueq double %list_value513.i, 0.000000e+00
  br i1 %bool_true540.i, label %print_false542.i, label %print_true541.i

print_list529.i:                                  ; preds = %print_after.i
  %putchar1140.i = tail call i32 @putchar(i32 91)
  %list_len_id548.i = fptoui double %list_value513.i to i32
  %17 = sext i32 %list_len_id548.i to i64
  %list_length_ptr549.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %17
  %list_len550.i = load i32, ptr %list_length_ptr549.i, align 4
  %print_list_keep_going5561162.not.i = icmp eq i32 %list_len550.i, 0
  br i1 %print_list_keep_going5561162.not.i, label %print_list_after554.i, label %print_list_body553.lr.ph.i

print_list_body553.lr.ph.i:                       ; preds = %print_list529.i
  %list_value_base_slot563.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %17
  %list_value_base564.peel.i = load ptr, ptr %list_value_base_slot563.i, align 8
  %list_value569.peel.i = load double, ptr %list_value_base564.peel.i, align 8
  %print_inline_number_call571.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value569.peel.i)
  %print_list_keep_going556.peel.not.i = icmp eq i32 %list_len550.i, 1
  br i1 %print_list_keep_going556.peel.not.i, label %print_list_after554.i, label %print_list_body553.i

print_dict530.i:                                  ; preds = %print_after.i
  %putchar1137.i = tail call i32 @putchar(i32 123)
  %puts1139.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after532.i

print_number531.i:                                ; preds = %print_after.i
  %print_number_call613.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value513.i)
  br label %print_after532.i

print_after532.i:                                 ; preds = %print_list_after554.i, %print_false542.i, %print_true541.i, %print_number531.i, %print_dict530.i, %print_after.i
  %list_id624.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id625.i = add i32 %list_id624.i, 1
  store i32 %next_list_id625.i, ptr @pyib_next_list_id, align 4
  %18 = sext i32 %list_id624.i to i64
  %list_length_ptr626.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %18
  store i32 0, ptr %list_length_ptr626.i, align 4
  %list_capacity_ptr627.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %18
  store i32 8, ptr %list_capacity_ptr627.i, align 4
  %list_values_alloc628.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc629.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot630.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %18
  %list_tag_base_slot631.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %18
  store ptr %list_values_alloc628.i, ptr %list_value_base_slot630.i, align 8
  store ptr %list_tags_alloc629.i, ptr %list_tag_base_slot631.i, align 8
  %list_len657.i = load i32, ptr %list_length_ptr254.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len657.i to double
  %iter_has_next1165.not.i = icmp eq i32 %list_len657.i, 0
  br i1 %iter_has_next1165.not.i, label %b90.i, label %for62_yield.i

print_true541.i:                                  ; preds = %print_bool527.i
  %puts1144.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after532.i

print_false542.i:                                 ; preds = %print_bool527.i
  %puts1143.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after532.i

print_list_body553.i:                             ; preds = %print_list_body553.lr.ph.i, %print_list_body553.i
  %storemerge11411163.i = phi i32 [ %print_list_next573.i, %print_list_body553.i ], [ 1, %print_list_body553.lr.ph.i ]
  %print_list_comma_call561.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.19)
  %list_value_base564.i = load ptr, ptr %list_value_base_slot563.i, align 8
  %19 = sext i32 %storemerge11411163.i to i64
  %list_value_ptr565.i = getelementptr inbounds double, ptr %list_value_base564.i, i64 %19
  %list_value569.i = load double, ptr %list_value_ptr565.i, align 8
  %print_inline_number_call571.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value569.i)
  %print_list_next573.i = add nuw i32 %storemerge11411163.i, 1
  %print_list_keep_going556.i = icmp ult i32 %print_list_next573.i, %list_len550.i
  br i1 %print_list_keep_going556.i, label %print_list_body553.i, label %print_list_after554.i, !llvm.loop !2

print_list_after554.i:                            ; preds = %print_list_body553.i, %print_list_body553.lr.ph.i, %print_list529.i
  %puts1142.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after532.i

for62_yield.i:                                    ; preds = %print_after532.i, %list_grow_after825.i
  %iter_next11641166.i = phi double [ %iter_next.i, %list_grow_after825.i ], [ 0.000000e+00, %print_after532.i ]
  %iter_next.i = fadd double %iter_next11641166.i, 1.000000e+00
  %list_iter_index.i = fptoui double %iter_next11641166.i to i32
  %list_value_base674.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %20 = sext i32 %list_iter_index.i to i64
  %list_value_ptr675.i = getelementptr inbounds double, ptr %list_value_base674.i, i64 %20
  %list_value679.i = load double, ptr %list_value_ptr675.i, align 8
  %list_load_id733.i = fptoui double %list_value679.i to i32
  %21 = sext i32 %list_load_id733.i to i64
  %list_value_base_slot734.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %21
  %list_value_base735.i = load ptr, ptr %list_value_base_slot734.i, align 8
  %list_value740.i = load double, ptr %list_value_base735.i, align 8
  %list_value_ptr777.i = getelementptr inbounds nuw i8, ptr %list_value_base735.i, i64 8
  %list_value781.i = load double, ptr %list_value_ptr777.i, align 8
  %fadd.i = fadd double %list_value740.i, %list_value781.i
  %list_len819.i = load i32, ptr %list_length_ptr626.i, align 4
  %list_capacity822.i = load i32, ptr %list_capacity_ptr627.i, align 4
  %list_needs_growth823.not.i = icmp ult i32 %list_len819.i, %list_capacity822.i
  br i1 %list_needs_growth823.not.i, label %list_grow_after825.i, label %list_grow824.i

list_grow824.i:                                   ; preds = %for62_yield.i
  %list_capacity_doubled826.i = shl i32 %list_capacity822.i, 1
  %list_required_capacity827.i = add i32 %list_len819.i, 1
  %list_new_capacity829.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled826.i, i32 %list_required_capacity827.i)
  %list_value_bytes830.i = shl i32 %list_new_capacity829.i, 3
  %list_tag_bytes831.i = shl i32 %list_new_capacity829.i, 2
  %old_list_values834.i = load ptr, ptr %list_value_base_slot630.i, align 8
  %old_list_tags835.i = load ptr, ptr %list_tag_base_slot631.i, align 8
  %new_list_values836.i = tail call ptr @realloc(ptr %old_list_values834.i, i32 %list_value_bytes830.i)
  %new_list_tags837.i = tail call ptr @realloc(ptr %old_list_tags835.i, i32 %list_tag_bytes831.i)
  store ptr %new_list_values836.i, ptr %list_value_base_slot630.i, align 8
  store ptr %new_list_tags837.i, ptr %list_tag_base_slot631.i, align 8
  store i32 %list_new_capacity829.i, ptr %list_capacity_ptr627.i, align 4
  br label %list_grow_after825.i

list_grow_after825.i:                             ; preds = %list_grow824.i, %for62_yield.i
  %list_value_base840.i = load ptr, ptr %list_value_base_slot630.i, align 8
  %22 = sext i32 %list_len819.i to i64
  %list_value_ptr841.i = getelementptr inbounds double, ptr %list_value_base840.i, i64 %22
  %list_tag_base843.i = load ptr, ptr %list_tag_base_slot631.i, align 8
  %list_tag_ptr844.i = getelementptr inbounds i32, ptr %list_tag_base843.i, i64 %22
  store double %fadd.i, ptr %list_value_ptr841.i, align 8
  store i32 0, ptr %list_tag_ptr844.i, align 4
  %list_len_inc845.i = add i32 %list_len819.i, 1
  store i32 %list_len_inc845.i, ptr %list_length_ptr626.i, align 4
  %iter_has_next.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next.i, label %for62_yield.i, label %b90.i

for94_yield.i:                                    ; preds = %b90.i, %print_after937.i
  %iter_next88711691171.i = phi double [ %iter_next887.i, %print_after937.i ], [ 0.000000e+00, %b90.i ]
  %iter_next887.i = fadd double %iter_next88711691171.i, 1.000000e+00
  %list_iter_index898.i = fptoui double %iter_next88711691171.i to i32
  %list_value_base901.i = load ptr, ptr %list_value_base_slot630.i, align 8
  %23 = sext i32 %list_iter_index898.i to i64
  %list_value_ptr902.i = getelementptr inbounds double, ptr %list_value_base901.i, i64 %23
  %list_tag_base904.i = load ptr, ptr %list_tag_base_slot631.i, align 8
  %list_tag_ptr905.i = getelementptr inbounds i32, ptr %list_tag_base904.i, i64 %23
  %list_value906.i = load double, ptr %list_value_ptr902.i, align 8
  %list_tag907.i = load i32, ptr %list_tag_ptr905.i, align 4
  switch i32 %list_tag907.i, label %print_number936.i [
    i32 1, label %print_bool932.i
    i32 5, label %print_list934.i
    i32 6, label %print_dict935.i
    i32 4, label %print_after937.i
  ]

print_bool932.i:                                  ; preds = %for94_yield.i
  %bool_true945.i = fcmp ueq double %list_value906.i, 0.000000e+00
  br i1 %bool_true945.i, label %print_false947.i, label %print_true946.i

print_list934.i:                                  ; preds = %for94_yield.i
  %putchar1151.i = tail call i32 @putchar(i32 91)
  %list_len_id953.i = fptoui double %list_value906.i to i32
  %24 = sext i32 %list_len_id953.i to i64
  %list_length_ptr954.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %24
  %list_len955.i = load i32, ptr %list_length_ptr954.i, align 4
  %print_list_keep_going9611167.not.i = icmp eq i32 %list_len955.i, 0
  br i1 %print_list_keep_going9611167.not.i, label %print_list_after959.i, label %print_list_body958.lr.ph.i

print_list_body958.lr.ph.i:                       ; preds = %print_list934.i
  %list_value_base_slot968.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %24
  %list_value_base969.peel.i = load ptr, ptr %list_value_base_slot968.i, align 8
  %list_value974.peel.i = load double, ptr %list_value_base969.peel.i, align 8
  %print_inline_number_call976.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value974.peel.i)
  %print_list_keep_going961.peel.not.i = icmp eq i32 %list_len955.i, 1
  br i1 %print_list_keep_going961.peel.not.i, label %print_list_after959.i, label %print_list_body958.i

print_dict935.i:                                  ; preds = %for94_yield.i
  %putchar1148.i = tail call i32 @putchar(i32 123)
  %puts1150.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after937.i

print_number936.i:                                ; preds = %for94_yield.i
  %print_number_call1018.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value906.i)
  br label %print_after937.i

print_after937.i:                                 ; preds = %print_list_after959.i, %print_false947.i, %print_true946.i, %print_number936.i, %print_dict935.i, %for94_yield.i
  %iter_has_next886.i = fcmp olt double %iter_next887.i, %list_iter_len_f64871.i
  br i1 %iter_has_next886.i, label %for94_yield.i, label %b108.i

print_true946.i:                                  ; preds = %print_bool932.i
  %puts1155.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after937.i

print_false947.i:                                 ; preds = %print_bool932.i
  %puts1154.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after937.i

print_list_body958.i:                             ; preds = %print_list_body958.lr.ph.i, %print_list_body958.i
  %storemerge11521168.i = phi i32 [ %print_list_next978.i, %print_list_body958.i ], [ 1, %print_list_body958.lr.ph.i ]
  %print_list_comma_call966.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.19)
  %list_value_base969.i = load ptr, ptr %list_value_base_slot968.i, align 8
  %25 = sext i32 %storemerge11521168.i to i64
  %list_value_ptr970.i = getelementptr inbounds double, ptr %list_value_base969.i, i64 %25
  %list_value974.i = load double, ptr %list_value_ptr970.i, align 8
  %print_inline_number_call976.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.20, double %list_value974.i)
  %print_list_next978.i = add nuw i32 %storemerge11521168.i, 1
  %print_list_keep_going961.i = icmp ult i32 %print_list_next978.i, %list_len955.i
  br i1 %print_list_keep_going961.i, label %print_list_body958.i, label %print_list_after959.i, !llvm.loop !3

print_list_after959.i:                            ; preds = %print_list_body958.i, %print_list_body958.lr.ph.i, %print_list934.i
  %puts1153.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after937.i

list_free_body.i:                                 ; preds = %b108.i, %list_free_body.i
  %storemerge11451174.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %b108.i ]
  %26 = sext i32 %storemerge11451174.i to i64
  %list_value_base_slot1040.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %26
  %list_value_base1041.i = load ptr, ptr %list_value_base_slot1040.i, align 8
  %list_tag_base_slot1042.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %26
  %list_tag_base1043.i = load ptr, ptr %list_tag_base_slot1042.i, align 8
  tail call void @free(ptr %list_value_base1041.i)
  tail call void @free(ptr %list_tag_base1043.i)
  %list_free_next.i = add nuw i32 %storemerge11451174.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %list_free_body.i, %b108.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
