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

b90.i:                                            ; preds = %list_grow_after966.i, %print_after591.i
  %list_len1011.i = load i32, ptr %list_length_ptr685.i, align 4
  %list_iter_len_f641012.i = uitofp i32 %list_len1011.i to double
  %iter_has_next10271364.not.i = icmp eq i32 %list_len1011.i, 0
  br i1 %iter_has_next10271364.not.i, label %b108.i, label %for94_yield.i

b108.i:                                           ; preds = %print_after1078.i, %b90.i
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going1367.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going1367.not.i, label %list_free_after.i, label %list_free_body.i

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
  %old_list_values36.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags37.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values38.i = tail call ptr @realloc(ptr %old_list_values36.i, i32 %list_value_bytes32.i)
  %new_list_tags39.i = tail call ptr @realloc(ptr %old_list_tags37.i, i32 %list_tag_bytes33.i)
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
  %old_list_values127.i = load ptr, ptr %list_value_base_slot78.i, align 8
  %old_list_tags128.i = load ptr, ptr %list_tag_base_slot79.i, align 8
  %new_list_values129.i = tail call ptr @realloc(ptr %old_list_values127.i, i32 %list_value_bytes123.i)
  %new_list_tags130.i = tail call ptr @realloc(ptr %old_list_tags128.i, i32 %list_tag_bytes124.i)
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
  %old_list_values218.i = load ptr, ptr %list_value_base_slot169.i, align 8
  %old_list_tags219.i = load ptr, ptr %list_tag_base_slot170.i, align 8
  %new_list_values220.i = tail call ptr @realloc(ptr %old_list_values218.i, i32 %list_value_bytes214.i)
  %new_list_tags221.i = tail call ptr @realloc(ptr %old_list_tags219.i, i32 %list_tag_bytes215.i)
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
  %old_list_values307.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %old_list_tags308.i = load ptr, ptr %list_tag_base_slot259.i, align 8
  %new_list_values309.i = tail call ptr @realloc(ptr %old_list_values307.i, i32 %list_value_bytes303.i)
  %new_list_tags310.i = tail call ptr @realloc(ptr %old_list_tags308.i, i32 %list_tag_bytes304.i)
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
  %old_list_values336.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %old_list_tags337.i = load ptr, ptr %list_tag_base_slot259.i, align 8
  %new_list_values338.i = tail call ptr @realloc(ptr %old_list_values336.i, i32 %list_value_bytes332.i)
  %new_list_tags339.i = tail call ptr @realloc(ptr %old_list_tags337.i, i32 %list_tag_bytes333.i)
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
  %list_value_base379.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %list_tag_base382.i = load ptr, ptr %list_tag_base_slot259.i, align 8
  %list_value.i = load double, ptr %list_value_base379.i, align 8
  %list_tag.i = load i32, ptr %list_tag_base382.i, align 4
  %subscr_is_dict.i = icmp eq i32 %list_tag.i, 6
  %dict_load_id.i = fptoui double %list_value.i to i32
  %13 = sext i32 %dict_load_id.i to i64
  br i1 %subscr_is_dict.i, label %subscr_dict.i, label %subscr_list.i

subscr_dict.i:                                    ; preds = %list_grow_after327.i
  %dict_length_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %13
  %dict_len.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going1322.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going1322.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %subscr_dict.i
  %dict_key_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %13
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %13
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body.i

subscr_list.i:                                    ; preds = %list_grow_after327.i
  %list_value_base_slot409.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %13
  %list_value_base410.i = load ptr, ptr %list_value_base_slot409.i, align 8
  %list_value_ptr411.i = getelementptr inbounds nuw i8, ptr %list_value_base410.i, i64 8
  %list_tag_base_slot412.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %13
  %list_tag_base413.i = load ptr, ptr %list_tag_base_slot412.i, align 8
  %list_tag_ptr414.i = getelementptr inbounds nuw i8, ptr %list_tag_base413.i, i64 4
  br label %subscr_after.i

subscr_after.i:                                   ; preds = %dict_find_after.i, %subscr_list.i
  %storemerge1283.in.i = phi ptr [ %list_value_ptr411.i, %subscr_list.i ], [ %dict_value_ptr.i, %dict_find_after.i ]
  %storemerge.in.i = phi ptr [ %list_tag_ptr414.i, %subscr_list.i ], [ %dict_value_tag_ptr.i, %dict_find_after.i ]
  %storemerge.i = load i32, ptr %storemerge.in.i, align 4
  %storemerge1283.i = load double, ptr %storemerge1283.in.i, align 8
  switch i32 %storemerge.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 6, label %print_dict.i
    i32 4, label %print_after.i
  ]

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next13201324.i = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i, %dict_find_body.i ]
  %dict_find_next_result13211323.i = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result13211323.i, -1
  %14 = sext i32 %dict_find_next13201324.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %14
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %14
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, 0
  %value_eq.i = fcmp oeq double %dict_key_value.i, 1.000000e+00
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next13201324.i, i32 %dict_find_next_result13211323.i
  %dict_find_next.i = add nuw i32 %dict_find_next13201324.i, 1
  %dict_find_keep_going.i = icmp ult i32 %dict_find_next.i, %dict_len.i
  br i1 %dict_find_keep_going.i, label %dict_find_body.i, label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i, %subscr_dict.i
  %dict_find_next_result1321.lcssa.i = phi i32 [ -1, %subscr_dict.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %13
  %dict_values_base.i = load ptr, ptr %dict_values_slot.i, align 8
  %15 = sext i32 %dict_find_next_result1321.lcssa.i to i64
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %15
  %dict_value_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %13
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %15
  br label %subscr_after.i

print_bool.i:                                     ; preds = %subscr_after.i
  %bool_true.i = fcmp ueq double %storemerge1283.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_list.i:                                     ; preds = %subscr_after.i
  %putchar1285.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %storemerge1283.i to i32
  %16 = sext i32 %list_len_id.i to i64
  %list_length_ptr427.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %16
  %list_len428.i = load i32, ptr %list_length_ptr427.i, align 4
  %print_list_keep_going1328.not.i = icmp eq i32 %list_len428.i, 0
  br i1 %print_list_keep_going1328.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot431.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %16
  %list_value_base432.peel.i = load ptr, ptr %list_value_base_slot431.i, align 8
  %list_value437.peel.i = load double, ptr %list_value_base432.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value437.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len428.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_dict.i:                                     ; preds = %subscr_after.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id439.i = fptoui double %storemerge1283.i to i32
  %17 = sext i32 %dict_len_id439.i to i64
  %dict_length_ptr440.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %17
  %dict_len441.i = load i32, ptr %dict_length_ptr440.i, align 4
  %print_dict_keep_going1326.not.i = icmp eq i32 %dict_len441.i, 0
  br i1 %print_dict_keep_going1326.not.i, label %print_dict_after.i, label %print_dict_body.lr.ph.i

print_dict_body.lr.ph.i:                          ; preds = %print_dict.i
  %dict_key_values_slot443.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %17
  %dict_values_slot449.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %17
  %dict_key_values_base444.peel.i = load ptr, ptr %dict_key_values_slot443.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base444.peel.i, align 8
  %dict_values_base450.peel.i = load ptr, ptr %dict_values_slot449.i, align 8
  %print_dict_value452.peel.i = load double, ptr %dict_values_base450.peel.i, align 8
  %print_inline_number_call456.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call457.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value452.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len441.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_number.i:                                   ; preds = %subscr_after.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %storemerge1283.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_dict_after.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %subscr_after.i
  %list_value_base493.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %list_value_ptr494.i = getelementptr inbounds nuw i8, ptr %list_value_base493.i, i64 16
  %list_tag_base496.i = load ptr, ptr %list_tag_base_slot259.i, align 8
  %list_tag_ptr497.i = getelementptr inbounds nuw i8, ptr %list_tag_base496.i, i64 8
  %list_value498.i = load double, ptr %list_value_ptr494.i, align 8
  %list_tag499.i = load i32, ptr %list_tag_ptr497.i, align 4
  %subscr_is_dict525.i = icmp eq i32 %list_tag499.i, 6
  %dict_load_id526.i = fptoui double %list_value498.i to i32
  %18 = sext i32 %dict_load_id526.i to i64
  br i1 %subscr_is_dict525.i, label %subscr_dict520.i, label %subscr_list521.i

print_true.i:                                     ; preds = %print_bool.i
  %puts1289.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts1288.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge12861329.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %list_value_base432.i = load ptr, ptr %list_value_base_slot431.i, align 8
  %19 = sext i32 %storemerge12861329.i to i64
  %list_value_ptr433.i = getelementptr inbounds double, ptr %list_value_base432.i, i64 %19
  %list_value437.i = load double, ptr %list_value_ptr433.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value437.i)
  %print_list_next.i = add nuw i32 %storemerge12861329.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len428.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts1287.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_body.lr.ph.i, %print_dict_body.i
  %storemerge12841327.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_body.lr.ph.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %dict_key_values_base444.i = load ptr, ptr %dict_key_values_slot443.i, align 8
  %20 = sext i32 %storemerge12841327.i to i64
  %dict_key_value_ptr445.i = getelementptr inbounds double, ptr %dict_key_values_base444.i, i64 %20
  %print_dict_key.i = load double, ptr %dict_key_value_ptr445.i, align 8
  %dict_values_base450.i = load ptr, ptr %dict_values_slot449.i, align 8
  %dict_value_ptr451.i = getelementptr inbounds double, ptr %dict_values_base450.i, i64 %20
  %print_dict_value452.i = load double, ptr %dict_value_ptr451.i, align 8
  %print_inline_number_call456.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call457.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value452.i)
  %print_dict_next.i = add nuw i32 %storemerge12841327.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len441.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !2

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_body.lr.ph.i, %print_dict.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after.i

subscr_dict520.i:                                 ; preds = %print_after.i
  %dict_length_ptr528.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %18
  %dict_len529.i = load i32, ptr %dict_length_ptr528.i, align 4
  %dict_find_keep_going5361332.not.i = icmp eq i32 %dict_len529.i, 0
  br i1 %dict_find_keep_going5361332.not.i, label %dict_find_after534.i, label %dict_find_body533.lr.ph.i

dict_find_body533.lr.ph.i:                        ; preds = %subscr_dict520.i
  %dict_key_values_slot540.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %18
  %dict_key_values_base541.i = load ptr, ptr %dict_key_values_slot540.i, align 8
  %dict_key_tags_slot544.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %18
  %dict_key_tags_base545.i = load ptr, ptr %dict_key_tags_slot544.i, align 8
  br label %dict_find_body533.i

subscr_list521.i:                                 ; preds = %print_after.i
  %list_value_base_slot566.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %18
  %list_value_base567.i = load ptr, ptr %list_value_base_slot566.i, align 8
  %list_tag_base_slot569.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %18
  %list_tag_base570.i = load ptr, ptr %list_tag_base_slot569.i, align 8
  br label %subscr_after522.i

subscr_after522.i:                                ; preds = %dict_find_after534.i, %subscr_list521.i
  %storemerge1291.in.i = phi ptr [ %list_value_base567.i, %subscr_list521.i ], [ %dict_value_ptr558.i, %dict_find_after534.i ]
  %storemerge1290.in.i = phi ptr [ %list_tag_base570.i, %subscr_list521.i ], [ %dict_value_tag_ptr561.i, %dict_find_after534.i ]
  %storemerge1290.i = load i32, ptr %storemerge1290.in.i, align 4
  %storemerge1291.i = load double, ptr %storemerge1291.in.i, align 8
  switch i32 %storemerge1290.i, label %print_number590.i [
    i32 1, label %print_bool586.i
    i32 5, label %print_list588.i
    i32 6, label %print_dict589.i
    i32 4, label %print_after591.i
  ]

dict_find_body533.i:                              ; preds = %dict_find_body533.i, %dict_find_body533.lr.ph.i
  %dict_find_next55413301334.i = phi i32 [ 0, %dict_find_body533.lr.ph.i ], [ %dict_find_next554.i, %dict_find_body533.i ]
  %dict_find_next_result55213311333.i = phi i32 [ -1, %dict_find_body533.lr.ph.i ], [ %dict_find_next_result552.i, %dict_find_body533.i ]
  %dict_find_not_found_yet539.i = icmp eq i32 %dict_find_next_result55213311333.i, -1
  %21 = sext i32 %dict_find_next55413301334.i to i64
  %dict_key_value_ptr542.i = getelementptr inbounds double, ptr %dict_key_values_base541.i, i64 %21
  %dict_key_value543.i = load double, ptr %dict_key_value_ptr542.i, align 8
  %dict_key_tag_ptr546.i = getelementptr inbounds i32, ptr %dict_key_tags_base545.i, i64 %21
  %dict_key_tag547.i = load i32, ptr %dict_key_tag_ptr546.i, align 4
  %value_tag_eq548.i = icmp eq i32 %dict_key_tag547.i, 0
  %value_eq549.i = fcmp oeq double %dict_key_value543.i, 0.000000e+00
  %runtime_eq550.i = and i1 %value_eq549.i, %value_tag_eq548.i
  %dict_find_should_store551.i = and i1 %dict_find_not_found_yet539.i, %runtime_eq550.i
  %dict_find_next_result552.i = select i1 %dict_find_should_store551.i, i32 %dict_find_next55413301334.i, i32 %dict_find_next_result55213311333.i
  %dict_find_next554.i = add nuw i32 %dict_find_next55413301334.i, 1
  %dict_find_keep_going536.i = icmp ult i32 %dict_find_next554.i, %dict_len529.i
  br i1 %dict_find_keep_going536.i, label %dict_find_body533.i, label %dict_find_after534.i

dict_find_after534.i:                             ; preds = %dict_find_body533.i, %subscr_dict520.i
  %dict_find_next_result5521331.lcssa.i = phi i32 [ -1, %subscr_dict520.i ], [ %dict_find_next_result552.i, %dict_find_body533.i ]
  %dict_values_slot556.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %18
  %dict_values_base557.i = load ptr, ptr %dict_values_slot556.i, align 8
  %22 = sext i32 %dict_find_next_result5521331.lcssa.i to i64
  %dict_value_ptr558.i = getelementptr inbounds double, ptr %dict_values_base557.i, i64 %22
  %dict_value_tags_slot559.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %18
  %dict_value_tags_base560.i = load ptr, ptr %dict_value_tags_slot559.i, align 8
  %dict_value_tag_ptr561.i = getelementptr inbounds i32, ptr %dict_value_tags_base560.i, i64 %22
  br label %subscr_after522.i

print_bool586.i:                                  ; preds = %subscr_after522.i
  %bool_true599.i = fcmp ueq double %storemerge1291.i, 0.000000e+00
  br i1 %bool_true599.i, label %print_false601.i, label %print_true600.i

print_list588.i:                                  ; preds = %subscr_after522.i
  %putchar1295.i = tail call i32 @putchar(i32 91)
  %list_len_id607.i = fptoui double %storemerge1291.i to i32
  %23 = sext i32 %list_len_id607.i to i64
  %list_length_ptr608.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %23
  %list_len609.i = load i32, ptr %list_length_ptr608.i, align 4
  %print_list_keep_going6151339.not.i = icmp eq i32 %list_len609.i, 0
  br i1 %print_list_keep_going6151339.not.i, label %print_list_after613.i, label %print_list_body612.lr.ph.i

print_list_body612.lr.ph.i:                       ; preds = %print_list588.i
  %list_value_base_slot622.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %23
  %list_value_base623.peel.i = load ptr, ptr %list_value_base_slot622.i, align 8
  %list_value628.peel.i = load double, ptr %list_value_base623.peel.i, align 8
  %print_inline_number_call630.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value628.peel.i)
  %print_list_keep_going615.peel.not.i = icmp eq i32 %list_len609.i, 1
  br i1 %print_list_keep_going615.peel.not.i, label %print_list_after613.i, label %print_list_body612.i

print_dict589.i:                                  ; preds = %subscr_after522.i
  %putchar1292.i = tail call i32 @putchar(i32 123)
  %dict_len_id635.i = fptoui double %storemerge1291.i to i32
  %24 = sext i32 %dict_len_id635.i to i64
  %dict_length_ptr636.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %24
  %dict_len637.i = load i32, ptr %dict_length_ptr636.i, align 4
  %print_dict_keep_going6441337.not.i = icmp eq i32 %dict_len637.i, 0
  br i1 %print_dict_keep_going6441337.not.i, label %print_dict_after642.i, label %print_dict_body641.lr.ph.i

print_dict_body641.lr.ph.i:                       ; preds = %print_dict589.i
  %dict_key_values_slot650.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %24
  %dict_values_slot658.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %24
  %dict_key_values_base651.peel.i = load ptr, ptr %dict_key_values_slot650.i, align 8
  %print_dict_key653.peel.i = load double, ptr %dict_key_values_base651.peel.i, align 8
  %dict_values_base659.peel.i = load ptr, ptr %dict_values_slot658.i, align 8
  %print_dict_value661.peel.i = load double, ptr %dict_values_base659.peel.i, align 8
  %print_inline_number_call666.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key653.peel.i)
  %print_dict_colon667.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call668.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value661.peel.i)
  %print_dict_keep_going644.peel.not.i = icmp eq i32 %dict_len637.i, 1
  br i1 %print_dict_keep_going644.peel.not.i, label %print_dict_after642.i, label %print_dict_body641.i

print_number590.i:                                ; preds = %subscr_after522.i
  %print_number_call672.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %storemerge1291.i)
  br label %print_after591.i

print_after591.i:                                 ; preds = %print_dict_after642.i, %print_list_after613.i, %print_false601.i, %print_true600.i, %print_number590.i, %subscr_after522.i
  %list_id683.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id684.i = add i32 %list_id683.i, 1
  store i32 %next_list_id684.i, ptr @pyib_next_list_id, align 4
  %25 = sext i32 %list_id683.i to i64
  %list_length_ptr685.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %25
  store i32 0, ptr %list_length_ptr685.i, align 4
  %list_capacity_ptr686.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %25
  store i32 8, ptr %list_capacity_ptr686.i, align 4
  %list_values_alloc687.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc688.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot689.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %25
  %list_tag_base_slot690.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %25
  store ptr %list_values_alloc687.i, ptr %list_value_base_slot689.i, align 8
  store ptr %list_tags_alloc688.i, ptr %list_tag_base_slot690.i, align 8
  %list_len716.i = load i32, ptr %list_length_ptr254.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len716.i to double
  %iter_has_next1356.not.i = icmp eq i32 %list_len716.i, 0
  br i1 %iter_has_next1356.not.i, label %b90.i, label %for62_yield.i

print_true600.i:                                  ; preds = %print_bool586.i
  %puts1299.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after591.i

print_false601.i:                                 ; preds = %print_bool586.i
  %puts1298.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after591.i

print_list_body612.i:                             ; preds = %print_list_body612.lr.ph.i, %print_list_body612.i
  %storemerge12961340.i = phi i32 [ %print_list_next632.i, %print_list_body612.i ], [ 1, %print_list_body612.lr.ph.i ]
  %print_list_comma_call620.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %list_value_base623.i = load ptr, ptr %list_value_base_slot622.i, align 8
  %26 = sext i32 %storemerge12961340.i to i64
  %list_value_ptr624.i = getelementptr inbounds double, ptr %list_value_base623.i, i64 %26
  %list_value628.i = load double, ptr %list_value_ptr624.i, align 8
  %print_inline_number_call630.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value628.i)
  %print_list_next632.i = add nuw i32 %storemerge12961340.i, 1
  %print_list_keep_going615.i = icmp ult i32 %print_list_next632.i, %list_len609.i
  br i1 %print_list_keep_going615.i, label %print_list_body612.i, label %print_list_after613.i, !llvm.loop !3

print_list_after613.i:                            ; preds = %print_list_body612.i, %print_list_body612.lr.ph.i, %print_list588.i
  %puts1297.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after591.i

print_dict_body641.i:                             ; preds = %print_dict_body641.lr.ph.i, %print_dict_body641.i
  %storemerge12931338.i = phi i32 [ %print_dict_next670.i, %print_dict_body641.i ], [ 1, %print_dict_body641.lr.ph.i ]
  %print_dict_comma_call649.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %dict_key_values_base651.i = load ptr, ptr %dict_key_values_slot650.i, align 8
  %27 = sext i32 %storemerge12931338.i to i64
  %dict_key_value_ptr652.i = getelementptr inbounds double, ptr %dict_key_values_base651.i, i64 %27
  %print_dict_key653.i = load double, ptr %dict_key_value_ptr652.i, align 8
  %dict_values_base659.i = load ptr, ptr %dict_values_slot658.i, align 8
  %dict_value_ptr660.i = getelementptr inbounds double, ptr %dict_values_base659.i, i64 %27
  %print_dict_value661.i = load double, ptr %dict_value_ptr660.i, align 8
  %print_inline_number_call666.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key653.i)
  %print_dict_colon667.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call668.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value661.i)
  %print_dict_next670.i = add nuw i32 %storemerge12931338.i, 1
  %print_dict_keep_going644.i = icmp ult i32 %print_dict_next670.i, %dict_len637.i
  br i1 %print_dict_keep_going644.i, label %print_dict_body641.i, label %print_dict_after642.i, !llvm.loop !4

print_dict_after642.i:                            ; preds = %print_dict_body641.i, %print_dict_body641.lr.ph.i, %print_dict589.i
  %puts1294.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after591.i

for62_yield.i:                                    ; preds = %print_after591.i, %list_grow_after966.i
  %iter_next13551357.i = phi double [ %iter_next.i, %list_grow_after966.i ], [ 0.000000e+00, %print_after591.i ]
  %iter_next.i = fadd double %iter_next13551357.i, 1.000000e+00
  %list_iter_index.i = fptoui double %iter_next13551357.i to i32
  %list_value_base733.i = load ptr, ptr %list_value_base_slot258.i, align 8
  %28 = sext i32 %list_iter_index.i to i64
  %list_value_ptr734.i = getelementptr inbounds double, ptr %list_value_base733.i, i64 %28
  %list_tag_base736.i = load ptr, ptr %list_tag_base_slot259.i, align 8
  %list_tag_ptr737.i = getelementptr inbounds i32, ptr %list_tag_base736.i, i64 %28
  %list_value738.i = load double, ptr %list_value_ptr734.i, align 8
  %list_tag739.i = load i32, ptr %list_tag_ptr737.i, align 4
  %subscr_is_dict793.i = icmp eq i32 %list_tag739.i, 6
  %dict_load_id794.i = fptoui double %list_value738.i to i32
  %29 = sext i32 %dict_load_id794.i to i64
  br i1 %subscr_is_dict793.i, label %subscr_dict788.i, label %subscr_list789.i

subscr_dict788.i:                                 ; preds = %for62_yield.i
  %dict_length_ptr796.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %29
  %dict_len797.i = load i32, ptr %dict_length_ptr796.i, align 4
  %dict_find_keep_going8041343.not.i = icmp eq i32 %dict_len797.i, 0
  br i1 %dict_find_keep_going8041343.not.i, label %dict_find_after802.i, label %dict_find_body801.lr.ph.i

dict_find_body801.lr.ph.i:                        ; preds = %subscr_dict788.i
  %dict_key_values_slot808.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %29
  %dict_key_values_base809.i = load ptr, ptr %dict_key_values_slot808.i, align 8
  %dict_key_tags_slot812.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %29
  %dict_key_tags_base813.i = load ptr, ptr %dict_key_tags_slot812.i, align 8
  br label %dict_find_body801.i

subscr_list789.i:                                 ; preds = %for62_yield.i
  %list_value_base_slot834.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %29
  %list_value_base835.i = load ptr, ptr %list_value_base_slot834.i, align 8
  br label %subscr_after790.i

subscr_after790.i:                                ; preds = %dict_find_after802.i, %subscr_list789.i
  %storemerge1315.in.i = phi ptr [ %list_value_base835.i, %subscr_list789.i ], [ %dict_value_ptr826.i, %dict_find_after802.i ]
  %storemerge1315.i = load double, ptr %storemerge1315.in.i, align 8
  %dict_load_id876.i = fptoui double %list_value738.i to i32
  %30 = sext i32 %dict_load_id876.i to i64
  br i1 %subscr_is_dict793.i, label %subscr_dict870.i, label %subscr_list871.i

dict_find_body801.i:                              ; preds = %dict_find_body801.i, %dict_find_body801.lr.ph.i
  %dict_find_next82213411345.i = phi i32 [ 0, %dict_find_body801.lr.ph.i ], [ %dict_find_next822.i, %dict_find_body801.i ]
  %dict_find_next_result82013421344.i = phi i32 [ -1, %dict_find_body801.lr.ph.i ], [ %dict_find_next_result820.i, %dict_find_body801.i ]
  %dict_find_not_found_yet807.i = icmp eq i32 %dict_find_next_result82013421344.i, -1
  %31 = sext i32 %dict_find_next82213411345.i to i64
  %dict_key_value_ptr810.i = getelementptr inbounds double, ptr %dict_key_values_base809.i, i64 %31
  %dict_key_value811.i = load double, ptr %dict_key_value_ptr810.i, align 8
  %dict_key_tag_ptr814.i = getelementptr inbounds i32, ptr %dict_key_tags_base813.i, i64 %31
  %dict_key_tag815.i = load i32, ptr %dict_key_tag_ptr814.i, align 4
  %value_tag_eq816.i = icmp eq i32 %dict_key_tag815.i, 0
  %value_eq817.i = fcmp oeq double %dict_key_value811.i, 0.000000e+00
  %runtime_eq818.i = and i1 %value_eq817.i, %value_tag_eq816.i
  %dict_find_should_store819.i = and i1 %dict_find_not_found_yet807.i, %runtime_eq818.i
  %dict_find_next_result820.i = select i1 %dict_find_should_store819.i, i32 %dict_find_next82213411345.i, i32 %dict_find_next_result82013421344.i
  %dict_find_next822.i = add nuw i32 %dict_find_next82213411345.i, 1
  %dict_find_keep_going804.i = icmp ult i32 %dict_find_next822.i, %dict_len797.i
  br i1 %dict_find_keep_going804.i, label %dict_find_body801.i, label %dict_find_after802.i

dict_find_after802.i:                             ; preds = %dict_find_body801.i, %subscr_dict788.i
  %dict_find_next_result8201342.lcssa.i = phi i32 [ -1, %subscr_dict788.i ], [ %dict_find_next_result820.i, %dict_find_body801.i ]
  %dict_values_slot824.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %29
  %dict_values_base825.i = load ptr, ptr %dict_values_slot824.i, align 8
  %32 = sext i32 %dict_find_next_result8201342.lcssa.i to i64
  %dict_value_ptr826.i = getelementptr inbounds double, ptr %dict_values_base825.i, i64 %32
  br label %subscr_after790.i

subscr_dict870.i:                                 ; preds = %subscr_after790.i
  %dict_length_ptr878.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %30
  %dict_len879.i = load i32, ptr %dict_length_ptr878.i, align 4
  %dict_find_keep_going8861350.not.i = icmp eq i32 %dict_len879.i, 0
  br i1 %dict_find_keep_going8861350.not.i, label %dict_find_after884.i, label %dict_find_body883.lr.ph.i

dict_find_body883.lr.ph.i:                        ; preds = %subscr_dict870.i
  %dict_key_values_slot890.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %30
  %dict_key_values_base891.i = load ptr, ptr %dict_key_values_slot890.i, align 8
  %dict_key_tags_slot894.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %30
  %dict_key_tags_base895.i = load ptr, ptr %dict_key_tags_slot894.i, align 8
  br label %dict_find_body883.i

subscr_list871.i:                                 ; preds = %subscr_after790.i
  %list_value_base_slot916.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %30
  %list_value_base917.i = load ptr, ptr %list_value_base_slot916.i, align 8
  %list_value_ptr918.i = getelementptr inbounds nuw i8, ptr %list_value_base917.i, i64 8
  br label %subscr_after872.i

subscr_after872.i:                                ; preds = %dict_find_after884.i, %subscr_list871.i
  %storemerge1317.in.i = phi ptr [ %list_value_ptr918.i, %subscr_list871.i ], [ %dict_value_ptr908.i, %dict_find_after884.i ]
  %storemerge1317.i = load double, ptr %storemerge1317.in.i, align 8
  %fadd.i = fadd double %storemerge1315.i, %storemerge1317.i
  %list_len960.i = load i32, ptr %list_length_ptr685.i, align 4
  %list_capacity963.i = load i32, ptr %list_capacity_ptr686.i, align 4
  %list_needs_growth964.not.i = icmp ult i32 %list_len960.i, %list_capacity963.i
  br i1 %list_needs_growth964.not.i, label %list_grow_after966.i, label %list_grow965.i

dict_find_body883.i:                              ; preds = %dict_find_body883.i, %dict_find_body883.lr.ph.i
  %dict_find_next90413481352.i = phi i32 [ 0, %dict_find_body883.lr.ph.i ], [ %dict_find_next904.i, %dict_find_body883.i ]
  %dict_find_next_result90213491351.i = phi i32 [ -1, %dict_find_body883.lr.ph.i ], [ %dict_find_next_result902.i, %dict_find_body883.i ]
  %dict_find_not_found_yet889.i = icmp eq i32 %dict_find_next_result90213491351.i, -1
  %33 = sext i32 %dict_find_next90413481352.i to i64
  %dict_key_value_ptr892.i = getelementptr inbounds double, ptr %dict_key_values_base891.i, i64 %33
  %dict_key_value893.i = load double, ptr %dict_key_value_ptr892.i, align 8
  %dict_key_tag_ptr896.i = getelementptr inbounds i32, ptr %dict_key_tags_base895.i, i64 %33
  %dict_key_tag897.i = load i32, ptr %dict_key_tag_ptr896.i, align 4
  %value_tag_eq898.i = icmp eq i32 %dict_key_tag897.i, 0
  %value_eq899.i = fcmp oeq double %dict_key_value893.i, 1.000000e+00
  %runtime_eq900.i = and i1 %value_eq899.i, %value_tag_eq898.i
  %dict_find_should_store901.i = and i1 %dict_find_not_found_yet889.i, %runtime_eq900.i
  %dict_find_next_result902.i = select i1 %dict_find_should_store901.i, i32 %dict_find_next90413481352.i, i32 %dict_find_next_result90213491351.i
  %dict_find_next904.i = add nuw i32 %dict_find_next90413481352.i, 1
  %dict_find_keep_going886.i = icmp ult i32 %dict_find_next904.i, %dict_len879.i
  br i1 %dict_find_keep_going886.i, label %dict_find_body883.i, label %dict_find_after884.i

dict_find_after884.i:                             ; preds = %dict_find_body883.i, %subscr_dict870.i
  %dict_find_next_result9021349.lcssa.i = phi i32 [ -1, %subscr_dict870.i ], [ %dict_find_next_result902.i, %dict_find_body883.i ]
  %dict_values_slot906.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %30
  %dict_values_base907.i = load ptr, ptr %dict_values_slot906.i, align 8
  %34 = sext i32 %dict_find_next_result9021349.lcssa.i to i64
  %dict_value_ptr908.i = getelementptr inbounds double, ptr %dict_values_base907.i, i64 %34
  br label %subscr_after872.i

list_grow965.i:                                   ; preds = %subscr_after872.i
  %list_capacity_doubled967.i = shl i32 %list_capacity963.i, 1
  %list_required_capacity968.i = add i32 %list_len960.i, 1
  %list_new_capacity970.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled967.i, i32 %list_required_capacity968.i)
  %list_value_bytes971.i = shl i32 %list_new_capacity970.i, 3
  %list_tag_bytes972.i = shl i32 %list_new_capacity970.i, 2
  %old_list_values975.i = load ptr, ptr %list_value_base_slot689.i, align 8
  %old_list_tags976.i = load ptr, ptr %list_tag_base_slot690.i, align 8
  %new_list_values977.i = tail call ptr @realloc(ptr %old_list_values975.i, i32 %list_value_bytes971.i)
  %new_list_tags978.i = tail call ptr @realloc(ptr %old_list_tags976.i, i32 %list_tag_bytes972.i)
  store ptr %new_list_values977.i, ptr %list_value_base_slot689.i, align 8
  store ptr %new_list_tags978.i, ptr %list_tag_base_slot690.i, align 8
  store i32 %list_new_capacity970.i, ptr %list_capacity_ptr686.i, align 4
  br label %list_grow_after966.i

list_grow_after966.i:                             ; preds = %list_grow965.i, %subscr_after872.i
  %list_value_base981.i = load ptr, ptr %list_value_base_slot689.i, align 8
  %35 = sext i32 %list_len960.i to i64
  %list_value_ptr982.i = getelementptr inbounds double, ptr %list_value_base981.i, i64 %35
  %list_tag_base984.i = load ptr, ptr %list_tag_base_slot690.i, align 8
  %list_tag_ptr985.i = getelementptr inbounds i32, ptr %list_tag_base984.i, i64 %35
  store double %fadd.i, ptr %list_value_ptr982.i, align 8
  store i32 0, ptr %list_tag_ptr985.i, align 4
  %list_len_inc986.i = add i32 %list_len960.i, 1
  store i32 %list_len_inc986.i, ptr %list_length_ptr685.i, align 4
  %iter_has_next.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next.i, label %for62_yield.i, label %b90.i

for94_yield.i:                                    ; preds = %b90.i, %print_after1078.i
  %iter_next102813631365.i = phi double [ %iter_next1028.i, %print_after1078.i ], [ 0.000000e+00, %b90.i ]
  %iter_next1028.i = fadd double %iter_next102813631365.i, 1.000000e+00
  %list_iter_index1039.i = fptoui double %iter_next102813631365.i to i32
  %list_value_base1042.i = load ptr, ptr %list_value_base_slot689.i, align 8
  %36 = sext i32 %list_iter_index1039.i to i64
  %list_value_ptr1043.i = getelementptr inbounds double, ptr %list_value_base1042.i, i64 %36
  %list_tag_base1045.i = load ptr, ptr %list_tag_base_slot690.i, align 8
  %list_tag_ptr1046.i = getelementptr inbounds i32, ptr %list_tag_base1045.i, i64 %36
  %list_value1047.i = load double, ptr %list_value_ptr1043.i, align 8
  %list_tag1048.i = load i32, ptr %list_tag_ptr1046.i, align 4
  switch i32 %list_tag1048.i, label %print_number1077.i [
    i32 1, label %print_bool1073.i
    i32 5, label %print_list1075.i
    i32 6, label %print_dict1076.i
    i32 4, label %print_after1078.i
  ]

print_bool1073.i:                                 ; preds = %for94_yield.i
  %bool_true1086.i = fcmp ueq double %list_value1047.i, 0.000000e+00
  br i1 %bool_true1086.i, label %print_false1088.i, label %print_true1087.i

print_list1075.i:                                 ; preds = %for94_yield.i
  %putchar1307.i = tail call i32 @putchar(i32 91)
  %list_len_id1094.i = fptoui double %list_value1047.i to i32
  %37 = sext i32 %list_len_id1094.i to i64
  %list_length_ptr1095.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %37
  %list_len1096.i = load i32, ptr %list_length_ptr1095.i, align 4
  %print_list_keep_going11021361.not.i = icmp eq i32 %list_len1096.i, 0
  br i1 %print_list_keep_going11021361.not.i, label %print_list_after1100.i, label %print_list_body1099.lr.ph.i

print_list_body1099.lr.ph.i:                      ; preds = %print_list1075.i
  %list_value_base_slot1109.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %37
  %list_value_base1110.peel.i = load ptr, ptr %list_value_base_slot1109.i, align 8
  %list_value1115.peel.i = load double, ptr %list_value_base1110.peel.i, align 8
  %print_inline_number_call1117.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value1115.peel.i)
  %print_list_keep_going1102.peel.not.i = icmp eq i32 %list_len1096.i, 1
  br i1 %print_list_keep_going1102.peel.not.i, label %print_list_after1100.i, label %print_list_body1099.i

print_dict1076.i:                                 ; preds = %for94_yield.i
  %putchar1304.i = tail call i32 @putchar(i32 123)
  %dict_len_id1122.i = fptoui double %list_value1047.i to i32
  %38 = sext i32 %dict_len_id1122.i to i64
  %dict_length_ptr1123.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %38
  %dict_len1124.i = load i32, ptr %dict_length_ptr1123.i, align 4
  %print_dict_keep_going11311359.not.i = icmp eq i32 %dict_len1124.i, 0
  br i1 %print_dict_keep_going11311359.not.i, label %print_dict_after1129.i, label %print_dict_body1128.lr.ph.i

print_dict_body1128.lr.ph.i:                      ; preds = %print_dict1076.i
  %dict_key_values_slot1137.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %38
  %dict_values_slot1145.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %38
  %dict_key_values_base1138.peel.i = load ptr, ptr %dict_key_values_slot1137.i, align 8
  %print_dict_key1140.peel.i = load double, ptr %dict_key_values_base1138.peel.i, align 8
  %dict_values_base1146.peel.i = load ptr, ptr %dict_values_slot1145.i, align 8
  %print_dict_value1148.peel.i = load double, ptr %dict_values_base1146.peel.i, align 8
  %print_inline_number_call1153.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key1140.peel.i)
  %print_dict_colon1154.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call1155.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value1148.peel.i)
  %print_dict_keep_going1131.peel.not.i = icmp eq i32 %dict_len1124.i, 1
  br i1 %print_dict_keep_going1131.peel.not.i, label %print_dict_after1129.i, label %print_dict_body1128.i

print_number1077.i:                               ; preds = %for94_yield.i
  %print_number_call1159.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.28, double %list_value1047.i)
  br label %print_after1078.i

print_after1078.i:                                ; preds = %print_dict_after1129.i, %print_list_after1100.i, %print_false1088.i, %print_true1087.i, %print_number1077.i, %for94_yield.i
  %iter_has_next1027.i = fcmp olt double %iter_next1028.i, %list_iter_len_f641012.i
  br i1 %iter_has_next1027.i, label %for94_yield.i, label %b108.i

print_true1087.i:                                 ; preds = %print_bool1073.i
  %puts1311.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.39)
  br label %print_after1078.i

print_false1088.i:                                ; preds = %print_bool1073.i
  %puts1310.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.38)
  br label %print_after1078.i

print_list_body1099.i:                            ; preds = %print_list_body1099.lr.ph.i, %print_list_body1099.i
  %storemerge13081362.i = phi i32 [ %print_list_next1119.i, %print_list_body1099.i ], [ 1, %print_list_body1099.lr.ph.i ]
  %print_list_comma_call1107.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %list_value_base1110.i = load ptr, ptr %list_value_base_slot1109.i, align 8
  %39 = sext i32 %storemerge13081362.i to i64
  %list_value_ptr1111.i = getelementptr inbounds double, ptr %list_value_base1110.i, i64 %39
  %list_value1115.i = load double, ptr %list_value_ptr1111.i, align 8
  %print_inline_number_call1117.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %list_value1115.i)
  %print_list_next1119.i = add nuw i32 %storemerge13081362.i, 1
  %print_list_keep_going1102.i = icmp ult i32 %print_list_next1119.i, %list_len1096.i
  br i1 %print_list_keep_going1102.i, label %print_list_body1099.i, label %print_list_after1100.i, !llvm.loop !5

print_list_after1100.i:                           ; preds = %print_list_body1099.i, %print_list_body1099.lr.ph.i, %print_list1075.i
  %puts1309.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.37)
  br label %print_after1078.i

print_dict_body1128.i:                            ; preds = %print_dict_body1128.lr.ph.i, %print_dict_body1128.i
  %storemerge13051360.i = phi i32 [ %print_dict_next1157.i, %print_dict_body1128.i ], [ 1, %print_dict_body1128.lr.ph.i ]
  %print_dict_comma_call1136.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.23)
  %dict_key_values_base1138.i = load ptr, ptr %dict_key_values_slot1137.i, align 8
  %40 = sext i32 %storemerge13051360.i to i64
  %dict_key_value_ptr1139.i = getelementptr inbounds double, ptr %dict_key_values_base1138.i, i64 %40
  %print_dict_key1140.i = load double, ptr %dict_key_value_ptr1139.i, align 8
  %dict_values_base1146.i = load ptr, ptr %dict_values_slot1145.i, align 8
  %dict_value_ptr1147.i = getelementptr inbounds double, ptr %dict_values_base1146.i, i64 %40
  %print_dict_value1148.i = load double, ptr %dict_value_ptr1147.i, align 8
  %print_inline_number_call1153.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_key1140.i)
  %print_dict_colon1154.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.25)
  %print_inline_number_call1155.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.26, double %print_dict_value1148.i)
  %print_dict_next1157.i = add nuw i32 %storemerge13051360.i, 1
  %print_dict_keep_going1131.i = icmp ult i32 %print_dict_next1157.i, %dict_len1124.i
  br i1 %print_dict_keep_going1131.i, label %print_dict_body1128.i, label %print_dict_after1129.i, !llvm.loop !6

print_dict_after1129.i:                           ; preds = %print_dict_body1128.i, %print_dict_body1128.lr.ph.i, %print_dict1076.i
  %puts1306.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.36)
  br label %print_after1078.i

list_free_body.i:                                 ; preds = %b108.i, %list_free_body.i
  %storemerge13001368.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %b108.i ]
  %41 = sext i32 %storemerge13001368.i to i64
  %list_value_base_slot1181.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %41
  %list_value_base1182.i = load ptr, ptr %list_value_base_slot1181.i, align 8
  %list_tag_base_slot1183.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %41
  %list_tag_base1184.i = load ptr, ptr %list_tag_base_slot1183.i, align 8
  tail call void @free(ptr %list_value_base1182.i)
  tail call void @free(ptr %list_tag_base1184.i)
  %list_free_next.i = add nuw i32 %storemerge13001368.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %b108.i
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going1369.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going1369.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge13011370.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %42 = sext i32 %storemerge13011370.i to i64
  %dict_key_values_slot1186.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %42
  %dict_key_values_base1187.i = load ptr, ptr %dict_key_values_slot1186.i, align 8
  %dict_key_tags_slot1188.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %42
  %dict_key_tags_base1189.i = load ptr, ptr %dict_key_tags_slot1188.i, align 8
  %dict_values_slot1190.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %42
  %dict_values_base1191.i = load ptr, ptr %dict_values_slot1190.i, align 8
  %dict_value_tags_slot1192.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %42
  %dict_value_tags_base1193.i = load ptr, ptr %dict_value_tags_slot1192.i, align 8
  tail call void @free(ptr %dict_key_values_base1187.i)
  tail call void @free(ptr %dict_key_tags_base1189.i)
  tail call void @free(ptr %dict_values_base1191.i)
  tail call void @free(ptr %dict_value_tags_base1193.i)
  %dict_free_next.i = add nuw i32 %storemerge13011370.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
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
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
