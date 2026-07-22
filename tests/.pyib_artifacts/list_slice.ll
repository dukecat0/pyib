; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@list_comma.590 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.591 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.600 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.660 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.661 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.662 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.663 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define internal fastcc void @py_main() unnamed_addr {
entry:
  %list_id = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id = add i32 %list_id, 1
  store i32 %next_list_id, ptr @pyib_next_list_id, align 4
  %list_table_capacity = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not = icmp ult i32 %list_id, %list_table_capacity
  br i1 %list_table_needs_growth.not, label %list_table_grow_after, label %list_table_grow

b50:                                              ; preds = %print_after718, %slice_loop_after
  %list_length_ptr_base904 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr905 = getelementptr inbounds i32, ptr %list_length_ptr_base904, i64 %17
  %list_len906 = load i32, ptr %list_length_ptr905, align 4
  %list_id936 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id937 = add i32 %list_id936, 1
  store i32 %next_list_id937, ptr @pyib_next_list_id, align 4
  %list_table_capacity938 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth939.not = icmp ult i32 %list_id936, %list_table_capacity938
  br i1 %list_table_needs_growth939.not, label %list_table_grow_after941, label %list_table_grow940

b92:                                              ; preds = %print_after1293, %slice_loop_after970
  %list_length_ptr_base1479 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1480 = getelementptr inbounds i32, ptr %list_length_ptr_base1479, i64 %17
  %list_len1481 = load i32, ptr %list_length_ptr1480, align 4
  %clamped_end_hi1510 = tail call i32 @llvm.smin.i32(i32 %list_len1481, i32 6)
  %list_id1511 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1512 = add i32 %list_id1511, 1
  store i32 %next_list_id1512, ptr @pyib_next_list_id, align 4
  %list_table_capacity1513 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1514.not = icmp ult i32 %list_id1511, %list_table_capacity1513
  br i1 %list_table_needs_growth1514.not, label %list_table_grow_after1516, label %list_table_grow1515

b134:                                             ; preds = %print_after1868, %slice_loop_after1545
  %list_length_ptr_base2054 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2055 = getelementptr inbounds i32, ptr %list_length_ptr_base2054, i64 %17
  %list_len2056 = load i32, ptr %list_length_ptr2055, align 4
  %clamped_end_hi2085 = tail call i32 @llvm.smin.i32(i32 %list_len2056, i32 7)
  %list_id2086 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2087 = add i32 %list_id2086, 1
  store i32 %next_list_id2087, ptr @pyib_next_list_id, align 4
  %list_table_capacity2088 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2089.not = icmp ult i32 %list_id2086, %list_table_capacity2088
  br i1 %list_table_needs_growth2089.not, label %list_table_grow_after2091, label %list_table_grow2090

b176:                                             ; preds = %print_after2443, %slice_loop_after2120
  %list_length_ptr_base2639 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2640 = getelementptr inbounds i32, ptr %list_length_ptr_base2639, i64 %17
  %list_len2641 = load i32, ptr %list_length_ptr2640, align 4
  %clamped_end_hi2670 = tail call i32 @llvm.smin.i32(i32 %list_len2641, i32 9)
  %list_id2671 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2672 = add i32 %list_id2671, 1
  store i32 %next_list_id2672, ptr @pyib_next_list_id, align 4
  %list_table_capacity2673 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2674.not = icmp ult i32 %list_id2671, %list_table_capacity2673
  br i1 %list_table_needs_growth2674.not, label %list_table_grow_after2676, label %list_table_grow2675

b220:                                             ; preds = %print_after3028, %slice_loop_after2705
  %list_length_ptr_base3224 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3225 = getelementptr inbounds i32, ptr %list_length_ptr_base3224, i64 %17
  %list_len3226 = load i32, ptr %list_length_ptr3225, align 4
  %list_id3256 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3257 = add i32 %list_id3256, 1
  store i32 %next_list_id3257, ptr @pyib_next_list_id, align 4
  %list_table_capacity3258 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3259.not = icmp ult i32 %list_id3256, %list_table_capacity3258
  br i1 %list_table_needs_growth3259.not, label %list_table_grow_after3261, label %list_table_grow3260

b264:                                             ; preds = %print_after3613, %slice_loop_after3290
  %list_length_ptr_base3809 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3810 = getelementptr inbounds i32, ptr %list_length_ptr_base3809, i64 %17
  %list_len3811 = load i32, ptr %list_length_ptr3810, align 4
  %len_f643812 = uitofp i32 %list_len3811 to double
  %default_start_sub3816 = fadd double %len_f643812, -1.000000e+00
  %start_negative3820 = fcmp olt double %default_start_sub3816, 0.000000e+00
  %start_plus_len3821 = select i1 %start_negative3820, double %len_f643812, double -0.000000e+00
  %adjusted_start3822 = fadd double %default_start_sub3816, %start_plus_len3821
  %actual_start3823 = fptosi double %adjusted_start3822 to i32
  %clamped_start3825 = tail call i32 @llvm.smax.i32(i32 %actual_start3823, i32 0)
  %clamped_end_hi3840 = tail call i32 @llvm.smin.i32(i32 %list_len3811, i32 -1)
  %list_id3841 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3842 = add i32 %list_id3841, 1
  store i32 %next_list_id3842, ptr @pyib_next_list_id, align 4
  %list_table_capacity3843 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3844.not = icmp ult i32 %list_id3841, %list_table_capacity3843
  br i1 %list_table_needs_growth3844.not, label %list_table_grow_after3846, label %list_table_grow3845

b310:                                             ; preds = %print_after4198, %slice_loop_after3875
  %list_length_ptr_base4394 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4395 = getelementptr inbounds i32, ptr %list_length_ptr_base4394, i64 %17
  %list_len4396 = load i32, ptr %list_length_ptr4395, align 4
  %clamped_end_hi4425 = tail call i32 @llvm.smin.i32(i32 %list_len4396, i32 2)
  %list_id4426 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4427 = add i32 %list_id4426, 1
  store i32 %next_list_id4427, ptr @pyib_next_list_id, align 4
  %list_table_capacity4428 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4429.not = icmp ult i32 %list_id4426, %list_table_capacity4428
  br i1 %list_table_needs_growth4429.not, label %list_table_grow_after4431, label %list_table_grow4430

b356:                                             ; preds = %print_after4783, %slice_loop_after4460
  %list_length_ptr_base4979 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4980 = getelementptr inbounds i32, ptr %list_length_ptr_base4979, i64 %17
  %list_len4981 = load i32, ptr %list_length_ptr4980, align 4
  %clamped_end_hi5010 = tail call i32 @llvm.smin.i32(i32 %list_len4981, i32 -1)
  %list_id5011 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id5012 = add i32 %list_id5011, 1
  store i32 %next_list_id5012, ptr @pyib_next_list_id, align 4
  %list_table_capacity5013 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth5014.not = icmp ult i32 %list_id5011, %list_table_capacity5013
  br i1 %list_table_needs_growth5014.not, label %list_table_grow_after5016, label %list_table_grow5015

b402:                                             ; preds = %print_after5368, %slice_loop_after5045
  %list_length_ptr_base5564 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5565 = getelementptr inbounds i32, ptr %list_length_ptr_base5564, i64 %17
  %list_len5566 = load i32, ptr %list_length_ptr5565, align 4
  %len_f645567 = uitofp i32 %list_len5566 to double
  %default_start_sub5571 = fadd double %len_f645567, -1.000000e+00
  %start_negative5575 = fcmp olt double %default_start_sub5571, 0.000000e+00
  %start_plus_len5576 = select i1 %start_negative5575, double %len_f645567, double -0.000000e+00
  %adjusted_start5577 = fadd double %default_start_sub5571, %start_plus_len5576
  %actual_start5578 = fptosi double %adjusted_start5577 to i32
  %clamped_start5580 = tail call i32 @llvm.smax.i32(i32 %actual_start5578, i32 0)
  %clamped_end_hi5595 = tail call i32 @llvm.smin.i32(i32 %list_len5566, i32 4)
  %list_id5596 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id5597 = add i32 %list_id5596, 1
  store i32 %next_list_id5597, ptr @pyib_next_list_id, align 4
  %list_table_capacity5598 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth5599.not = icmp ult i32 %list_id5596, %list_table_capacity5598
  br i1 %list_table_needs_growth5599.not, label %list_table_grow_after5601, label %list_table_grow5600

b448:                                             ; preds = %print_after5953, %slice_loop_after5630
  %list_length_ptr_base6139 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6140 = getelementptr inbounds i32, ptr %list_length_ptr_base6139, i64 %17
  %list_len6141 = load i32, ptr %list_length_ptr6140, align 4
  %default_start_sub61462 = add i32 %list_len6141, -1
  %start_plus_len61511 = add i32 %list_len6141, -5
  %clamped_start6155 = tail call i32 @llvm.smax.i32(i32 %start_plus_len61511, i32 0)
  %0 = tail call i32 @llvm.smax.i32(i32 %default_start_sub61462, i32 0)
  %clamped_end_hi6170 = tail call i32 @llvm.smin.i32(i32 %0, i32 %list_len6141)
  %list_id6171 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id6172 = add i32 %list_id6171, 1
  store i32 %next_list_id6172, ptr @pyib_next_list_id, align 4
  %list_table_capacity6173 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth6174.not = icmp ult i32 %list_id6171, %list_table_capacity6173
  br i1 %list_table_needs_growth6174.not, label %list_table_grow_after6176, label %list_table_grow6175

b492:                                             ; preds = %print_after6528, %slice_loop_after6205
  %list_length_ptr_base6714 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6715 = getelementptr inbounds i32, ptr %list_length_ptr_base6714, i64 %17
  %list_len6716 = load i32, ptr %list_length_ptr6715, align 4
  %start_plus_len67263 = add i32 %list_len6716, -3
  %clamped_start6730 = tail call i32 @llvm.smax.i32(i32 %start_plus_len67263, i32 0)
  %list_id6746 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id6747 = add i32 %list_id6746, 1
  store i32 %next_list_id6747, ptr @pyib_next_list_id, align 4
  %list_table_capacity6748 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth6749.not = icmp ult i32 %list_id6746, %list_table_capacity6748
  br i1 %list_table_needs_growth6749.not, label %list_table_grow_after6751, label %list_table_grow6750

b536:                                             ; preds = %print_after7103, %slice_loop_after6780
  %list_length_ptr_base7289 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7290 = getelementptr inbounds i32, ptr %list_length_ptr_base7289, i64 %17
  %list_len7291 = load i32, ptr %list_length_ptr7290, align 4
  %end_plus_len73124 = add i32 %list_len7291, -4
  %1 = tail call i32 @llvm.smax.i32(i32 %end_plus_len73124, i32 0)
  %clamped_end_hi7320 = tail call i32 @llvm.smin.i32(i32 %1, i32 %list_len7291)
  %list_id7321 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id7322 = add i32 %list_id7321, 1
  store i32 %next_list_id7322, ptr @pyib_next_list_id, align 4
  %list_table_capacity7323 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth7324.not = icmp ult i32 %list_id7321, %list_table_capacity7323
  br i1 %list_table_needs_growth7324.not, label %list_table_grow_after7326, label %list_table_grow7325

b580:                                             ; preds = %print_after7678, %slice_loop_after7355
  %list_length_ptr_base7874 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7875 = getelementptr inbounds i32, ptr %list_length_ptr_base7874, i64 %17
  %list_len7876 = load i32, ptr %list_length_ptr7875, align 4
  %start_plus_len78865 = add i32 %list_len7876, -2
  %clamped_start7890 = tail call i32 @llvm.smax.i32(i32 %start_plus_len78865, i32 0)
  %end_plus_len78976 = add i32 %list_len7876, -7
  %2 = tail call i32 @llvm.smax.i32(i32 %end_plus_len78976, i32 0)
  %clamped_end_hi7905 = tail call i32 @llvm.smin.i32(i32 %2, i32 %list_len7876)
  %list_id7906 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id7907 = add i32 %list_id7906, 1
  store i32 %next_list_id7907, ptr @pyib_next_list_id, align 4
  %list_table_capacity7908 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth7909.not = icmp ult i32 %list_id7906, %list_table_capacity7908
  br i1 %list_table_needs_growth7909.not, label %list_table_grow_after7911, label %list_table_grow7910

b626:                                             ; preds = %print_after8263, %slice_loop_after7940
  %list_length_ptr_base8449 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8450 = getelementptr inbounds i32, ptr %list_length_ptr_base8449, i64 %17
  %list_len8451 = load i32, ptr %list_length_ptr8450, align 4
  %list_id8481 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id8482 = add i32 %list_id8481, 1
  store i32 %next_list_id8482, ptr @pyib_next_list_id, align 4
  %list_table_capacity8483 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth8484.not = icmp ult i32 %list_id8481, %list_table_capacity8483
  br i1 %list_table_needs_growth8484.not, label %list_table_grow_after8486, label %list_table_grow8485

b670:                                             ; preds = %print_after8838, %slice_loop_after8515
  %list_id9056 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9057 = add i32 %list_id9056, 1
  store i32 %next_list_id9057, ptr @pyib_next_list_id, align 4
  %list_table_capacity9058 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9059.not = icmp ult i32 %list_id9056, %list_table_capacity9058
  br i1 %list_table_needs_growth9059.not, label %list_table_grow_after9061, label %list_table_grow9060

b762:                                             ; preds = %print_after10107, %slice_loop_after9784
  ret void

list_table_grow:                                  ; preds = %entry
  %list_table_is_empty = icmp eq i32 %list_table_capacity, 0
  %list_table_doubled = shl i32 %list_table_capacity, 1
  %list_table_new_capacity = select i1 %list_table_is_empty, i32 256, i32 %list_table_doubled
  %list_table_ptr_bytes = shl i32 %list_table_new_capacity, 3
  %list_table_i32_bytes = shl i32 %list_table_new_capacity, 2
  %list_table_old = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new = tail call ptr @realloc(ptr %list_table_old, i32 %list_table_ptr_bytes)
  store ptr %list_table_new, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2 = tail call ptr @realloc(ptr %list_table_old1, i32 %list_table_ptr_bytes)
  store ptr %list_table_new2, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4 = tail call ptr @realloc(ptr %list_table_old3, i32 %list_table_i32_bytes)
  store ptr %list_table_new4, ptr @pyib_list_lengths, align 8
  %list_table_old5 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6 = tail call ptr @realloc(ptr %list_table_old5, i32 %list_table_i32_bytes)
  store ptr %list_table_new6, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after

list_table_grow_after:                            ; preds = %list_table_grow, %entry
  %list_length_ptr_base = load ptr, ptr @pyib_list_lengths, align 8
  %3 = sext i32 %list_id to i64
  %list_length_ptr = getelementptr inbounds i32, ptr %list_length_ptr_base, i64 %3
  store i32 0, ptr %list_length_ptr, align 4
  %list_capacity_ptr_base = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr = getelementptr inbounds i32, ptr %list_capacity_ptr_base, i64 %3
  store i32 8, ptr %list_capacity_ptr, align 4
  %list_values_alloc = tail call ptr @malloc(i32 64)
  %list_tags_alloc = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %3
  %list_tag_base_slot_base = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot = getelementptr inbounds ptr, ptr %list_tag_base_slot_base, i64 %3
  store ptr %list_values_alloc, ptr %list_value_base_slot, align 8
  store ptr %list_tags_alloc, ptr %list_tag_base_slot, align 8
  %list_id8 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9 = add i32 %list_id8, 1
  store i32 %next_list_id9, ptr @pyib_next_list_id, align 4
  %list_table_capacity10 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth11.not = icmp ult i32 %list_id8, %list_table_capacity10
  br i1 %list_table_needs_growth11.not, label %list_table_grow_after13, label %list_table_grow12

list_table_grow12:                                ; preds = %list_table_grow_after
  %list_table_is_empty14 = icmp eq i32 %list_table_capacity10, 0
  %list_table_doubled15 = shl i32 %list_table_capacity10, 1
  %list_table_new_capacity16 = select i1 %list_table_is_empty14, i32 256, i32 %list_table_doubled15
  %list_table_ptr_bytes17 = shl i32 %list_table_new_capacity16, 3
  %list_table_i32_bytes18 = shl i32 %list_table_new_capacity16, 2
  %list_table_old19 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new20 = tail call ptr @realloc(ptr %list_table_old19, i32 %list_table_ptr_bytes17)
  store ptr %list_table_new20, ptr @pyib_list_value_ptrs, align 8
  %list_table_old21 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new22 = tail call ptr @realloc(ptr %list_table_old21, i32 %list_table_ptr_bytes17)
  store ptr %list_table_new22, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old23 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new24 = tail call ptr @realloc(ptr %list_table_old23, i32 %list_table_i32_bytes18)
  store ptr %list_table_new24, ptr @pyib_list_lengths, align 8
  %list_table_old25 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new26 = tail call ptr @realloc(ptr %list_table_old25, i32 %list_table_i32_bytes18)
  store ptr %list_table_new26, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity16, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after13

list_table_grow_after13:                          ; preds = %list_table_grow12, %list_table_grow_after
  %list_length_ptr_base27 = load ptr, ptr @pyib_list_lengths, align 8
  %4 = sext i32 %list_id8 to i64
  %list_length_ptr28 = getelementptr inbounds i32, ptr %list_length_ptr_base27, i64 %4
  store i32 0, ptr %list_length_ptr28, align 4
  %list_capacity_ptr_base29 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr30 = getelementptr inbounds i32, ptr %list_capacity_ptr_base29, i64 %4
  store i32 8, ptr %list_capacity_ptr30, align 4
  %list_values_alloc31 = tail call ptr @malloc(i32 64)
  %list_tags_alloc32 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base33 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot34 = getelementptr inbounds ptr, ptr %list_value_base_slot_base33, i64 %4
  %list_tag_base_slot_base35 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot36 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base35, i64 %4
  store ptr %list_values_alloc31, ptr %list_value_base_slot34, align 8
  store ptr %list_tags_alloc32, ptr %list_tag_base_slot36, align 8
  %list_length_ptr_base37 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr38 = getelementptr inbounds i32, ptr %list_length_ptr_base37, i64 %4
  %list_len = load i32, ptr %list_length_ptr38, align 4
  %list_capacity_ptr_base39 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr40 = getelementptr inbounds i32, ptr %list_capacity_ptr_base39, i64 %4
  %list_capacity = load i32, ptr %list_capacity_ptr40, align 4
  %list_needs_growth.not = icmp ult i32 %list_len, %list_capacity
  br i1 %list_needs_growth.not, label %list_grow_after, label %list_grow

list_grow:                                        ; preds = %list_table_grow_after13
  %list_capacity_doubled = shl i32 %list_capacity, 1
  %list_required_capacity = add i32 %list_len, 1
  %list_new_capacity = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled, i32 %list_required_capacity)
  %list_value_bytes = shl i32 %list_new_capacity, 3
  %list_tag_bytes = shl i32 %list_new_capacity, 2
  %list_value_base_slot_base41 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot42 = getelementptr inbounds ptr, ptr %list_value_base_slot_base41, i64 %4
  %list_tag_base_slot_base43 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot44 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base43, i64 %4
  %old_list_values = load ptr, ptr %list_value_base_slot42, align 8
  %old_list_tags = load ptr, ptr %list_tag_base_slot44, align 8
  %new_list_values = tail call ptr @realloc(ptr %old_list_values, i32 %list_value_bytes)
  %new_list_tags = tail call ptr @realloc(ptr %old_list_tags, i32 %list_tag_bytes)
  store ptr %new_list_values, ptr %list_value_base_slot42, align 8
  store ptr %new_list_tags, ptr %list_tag_base_slot44, align 8
  store i32 %list_new_capacity, ptr %list_capacity_ptr40, align 4
  br label %list_grow_after

list_grow_after:                                  ; preds = %list_grow, %list_table_grow_after13
  %list_value_base_slot_base45 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot46 = getelementptr inbounds ptr, ptr %list_value_base_slot_base45, i64 %4
  %list_value_base = load ptr, ptr %list_value_base_slot46, align 8
  %5 = sext i32 %list_len to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %5
  %list_tag_base_slot_base47 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot48 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base47, i64 %4
  %list_tag_base = load ptr, ptr %list_tag_base_slot48, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %5
  store double 0.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr38, align 4
  %list_length_ptr_base50 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr51 = getelementptr inbounds i32, ptr %list_length_ptr_base50, i64 %4
  %list_len52 = load i32, ptr %list_length_ptr51, align 4
  %list_capacity_ptr_base54 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr55 = getelementptr inbounds i32, ptr %list_capacity_ptr_base54, i64 %4
  %list_capacity56 = load i32, ptr %list_capacity_ptr55, align 4
  %list_needs_growth57.not = icmp ult i32 %list_len52, %list_capacity56
  br i1 %list_needs_growth57.not, label %list_grow_after59, label %list_grow58

list_grow58:                                      ; preds = %list_grow_after
  %list_capacity_doubled60 = shl i32 %list_capacity56, 1
  %list_required_capacity61 = add i32 %list_len52, 1
  %list_new_capacity63 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled60, i32 %list_required_capacity61)
  %list_value_bytes64 = shl i32 %list_new_capacity63, 3
  %list_tag_bytes65 = shl i32 %list_new_capacity63, 2
  %list_value_base_slot_base66 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot67 = getelementptr inbounds ptr, ptr %list_value_base_slot_base66, i64 %4
  %list_tag_base_slot_base68 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot69 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base68, i64 %4
  %old_list_values70 = load ptr, ptr %list_value_base_slot67, align 8
  %old_list_tags71 = load ptr, ptr %list_tag_base_slot69, align 8
  %new_list_values72 = tail call ptr @realloc(ptr %old_list_values70, i32 %list_value_bytes64)
  %new_list_tags73 = tail call ptr @realloc(ptr %old_list_tags71, i32 %list_tag_bytes65)
  store ptr %new_list_values72, ptr %list_value_base_slot67, align 8
  store ptr %new_list_tags73, ptr %list_tag_base_slot69, align 8
  store i32 %list_new_capacity63, ptr %list_capacity_ptr55, align 4
  br label %list_grow_after59

list_grow_after59:                                ; preds = %list_grow58, %list_grow_after
  %list_value_base_slot_base75 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot76 = getelementptr inbounds ptr, ptr %list_value_base_slot_base75, i64 %4
  %list_value_base77 = load ptr, ptr %list_value_base_slot76, align 8
  %6 = sext i32 %list_len52 to i64
  %list_value_ptr78 = getelementptr inbounds double, ptr %list_value_base77, i64 %6
  %list_tag_base_slot_base79 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot80 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base79, i64 %4
  %list_tag_base81 = load ptr, ptr %list_tag_base_slot80, align 8
  %list_tag_ptr82 = getelementptr inbounds i32, ptr %list_tag_base81, i64 %6
  store double 1.000000e+00, ptr %list_value_ptr78, align 8
  store i32 0, ptr %list_tag_ptr82, align 4
  %list_len_inc83 = add i32 %list_len52, 1
  store i32 %list_len_inc83, ptr %list_length_ptr51, align 4
  %list_length_ptr_base85 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr86 = getelementptr inbounds i32, ptr %list_length_ptr_base85, i64 %4
  %list_len87 = load i32, ptr %list_length_ptr86, align 4
  %list_capacity_ptr_base89 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr90 = getelementptr inbounds i32, ptr %list_capacity_ptr_base89, i64 %4
  %list_capacity91 = load i32, ptr %list_capacity_ptr90, align 4
  %list_needs_growth92.not = icmp ult i32 %list_len87, %list_capacity91
  br i1 %list_needs_growth92.not, label %list_grow_after94, label %list_grow93

list_grow93:                                      ; preds = %list_grow_after59
  %list_capacity_doubled95 = shl i32 %list_capacity91, 1
  %list_required_capacity96 = add i32 %list_len87, 1
  %list_new_capacity98 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled95, i32 %list_required_capacity96)
  %list_value_bytes99 = shl i32 %list_new_capacity98, 3
  %list_tag_bytes100 = shl i32 %list_new_capacity98, 2
  %list_value_base_slot_base101 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot102 = getelementptr inbounds ptr, ptr %list_value_base_slot_base101, i64 %4
  %list_tag_base_slot_base103 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot104 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base103, i64 %4
  %old_list_values105 = load ptr, ptr %list_value_base_slot102, align 8
  %old_list_tags106 = load ptr, ptr %list_tag_base_slot104, align 8
  %new_list_values107 = tail call ptr @realloc(ptr %old_list_values105, i32 %list_value_bytes99)
  %new_list_tags108 = tail call ptr @realloc(ptr %old_list_tags106, i32 %list_tag_bytes100)
  store ptr %new_list_values107, ptr %list_value_base_slot102, align 8
  store ptr %new_list_tags108, ptr %list_tag_base_slot104, align 8
  store i32 %list_new_capacity98, ptr %list_capacity_ptr90, align 4
  br label %list_grow_after94

list_grow_after94:                                ; preds = %list_grow93, %list_grow_after59
  %list_value_base_slot_base110 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot111 = getelementptr inbounds ptr, ptr %list_value_base_slot_base110, i64 %4
  %list_value_base112 = load ptr, ptr %list_value_base_slot111, align 8
  %7 = sext i32 %list_len87 to i64
  %list_value_ptr113 = getelementptr inbounds double, ptr %list_value_base112, i64 %7
  %list_tag_base_slot_base114 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot115 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base114, i64 %4
  %list_tag_base116 = load ptr, ptr %list_tag_base_slot115, align 8
  %list_tag_ptr117 = getelementptr inbounds i32, ptr %list_tag_base116, i64 %7
  store double 2.000000e+00, ptr %list_value_ptr113, align 8
  store i32 0, ptr %list_tag_ptr117, align 4
  %list_len_inc118 = add i32 %list_len87, 1
  store i32 %list_len_inc118, ptr %list_length_ptr86, align 4
  %list_length_ptr_base120 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr121 = getelementptr inbounds i32, ptr %list_length_ptr_base120, i64 %4
  %list_len122 = load i32, ptr %list_length_ptr121, align 4
  %list_capacity_ptr_base124 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr125 = getelementptr inbounds i32, ptr %list_capacity_ptr_base124, i64 %4
  %list_capacity126 = load i32, ptr %list_capacity_ptr125, align 4
  %list_needs_growth127.not = icmp ult i32 %list_len122, %list_capacity126
  br i1 %list_needs_growth127.not, label %list_grow_after129, label %list_grow128

list_grow128:                                     ; preds = %list_grow_after94
  %list_capacity_doubled130 = shl i32 %list_capacity126, 1
  %list_required_capacity131 = add i32 %list_len122, 1
  %list_new_capacity133 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled130, i32 %list_required_capacity131)
  %list_value_bytes134 = shl i32 %list_new_capacity133, 3
  %list_tag_bytes135 = shl i32 %list_new_capacity133, 2
  %list_value_base_slot_base136 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot137 = getelementptr inbounds ptr, ptr %list_value_base_slot_base136, i64 %4
  %list_tag_base_slot_base138 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot139 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base138, i64 %4
  %old_list_values140 = load ptr, ptr %list_value_base_slot137, align 8
  %old_list_tags141 = load ptr, ptr %list_tag_base_slot139, align 8
  %new_list_values142 = tail call ptr @realloc(ptr %old_list_values140, i32 %list_value_bytes134)
  %new_list_tags143 = tail call ptr @realloc(ptr %old_list_tags141, i32 %list_tag_bytes135)
  store ptr %new_list_values142, ptr %list_value_base_slot137, align 8
  store ptr %new_list_tags143, ptr %list_tag_base_slot139, align 8
  store i32 %list_new_capacity133, ptr %list_capacity_ptr125, align 4
  br label %list_grow_after129

list_grow_after129:                               ; preds = %list_grow128, %list_grow_after94
  %list_value_base_slot_base145 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot146 = getelementptr inbounds ptr, ptr %list_value_base_slot_base145, i64 %4
  %list_value_base147 = load ptr, ptr %list_value_base_slot146, align 8
  %8 = sext i32 %list_len122 to i64
  %list_value_ptr148 = getelementptr inbounds double, ptr %list_value_base147, i64 %8
  %list_tag_base_slot_base149 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot150 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base149, i64 %4
  %list_tag_base151 = load ptr, ptr %list_tag_base_slot150, align 8
  %list_tag_ptr152 = getelementptr inbounds i32, ptr %list_tag_base151, i64 %8
  store double 3.000000e+00, ptr %list_value_ptr148, align 8
  store i32 0, ptr %list_tag_ptr152, align 4
  %list_len_inc153 = add i32 %list_len122, 1
  store i32 %list_len_inc153, ptr %list_length_ptr121, align 4
  %list_length_ptr_base155 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr156 = getelementptr inbounds i32, ptr %list_length_ptr_base155, i64 %4
  %list_len157 = load i32, ptr %list_length_ptr156, align 4
  %list_capacity_ptr_base159 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr160 = getelementptr inbounds i32, ptr %list_capacity_ptr_base159, i64 %4
  %list_capacity161 = load i32, ptr %list_capacity_ptr160, align 4
  %list_needs_growth162.not = icmp ult i32 %list_len157, %list_capacity161
  br i1 %list_needs_growth162.not, label %list_grow_after164, label %list_grow163

list_grow163:                                     ; preds = %list_grow_after129
  %list_capacity_doubled165 = shl i32 %list_capacity161, 1
  %list_required_capacity166 = add i32 %list_len157, 1
  %list_new_capacity168 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled165, i32 %list_required_capacity166)
  %list_value_bytes169 = shl i32 %list_new_capacity168, 3
  %list_tag_bytes170 = shl i32 %list_new_capacity168, 2
  %list_value_base_slot_base171 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot172 = getelementptr inbounds ptr, ptr %list_value_base_slot_base171, i64 %4
  %list_tag_base_slot_base173 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot174 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base173, i64 %4
  %old_list_values175 = load ptr, ptr %list_value_base_slot172, align 8
  %old_list_tags176 = load ptr, ptr %list_tag_base_slot174, align 8
  %new_list_values177 = tail call ptr @realloc(ptr %old_list_values175, i32 %list_value_bytes169)
  %new_list_tags178 = tail call ptr @realloc(ptr %old_list_tags176, i32 %list_tag_bytes170)
  store ptr %new_list_values177, ptr %list_value_base_slot172, align 8
  store ptr %new_list_tags178, ptr %list_tag_base_slot174, align 8
  store i32 %list_new_capacity168, ptr %list_capacity_ptr160, align 4
  br label %list_grow_after164

list_grow_after164:                               ; preds = %list_grow163, %list_grow_after129
  %list_value_base_slot_base180 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot181 = getelementptr inbounds ptr, ptr %list_value_base_slot_base180, i64 %4
  %list_value_base182 = load ptr, ptr %list_value_base_slot181, align 8
  %9 = sext i32 %list_len157 to i64
  %list_value_ptr183 = getelementptr inbounds double, ptr %list_value_base182, i64 %9
  %list_tag_base_slot_base184 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot185 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base184, i64 %4
  %list_tag_base186 = load ptr, ptr %list_tag_base_slot185, align 8
  %list_tag_ptr187 = getelementptr inbounds i32, ptr %list_tag_base186, i64 %9
  store double 4.000000e+00, ptr %list_value_ptr183, align 8
  store i32 0, ptr %list_tag_ptr187, align 4
  %list_len_inc188 = add i32 %list_len157, 1
  store i32 %list_len_inc188, ptr %list_length_ptr156, align 4
  %list_length_ptr_base190 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr191 = getelementptr inbounds i32, ptr %list_length_ptr_base190, i64 %4
  %list_len192 = load i32, ptr %list_length_ptr191, align 4
  %list_capacity_ptr_base194 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr195 = getelementptr inbounds i32, ptr %list_capacity_ptr_base194, i64 %4
  %list_capacity196 = load i32, ptr %list_capacity_ptr195, align 4
  %list_needs_growth197.not = icmp ult i32 %list_len192, %list_capacity196
  br i1 %list_needs_growth197.not, label %list_grow_after199, label %list_grow198

list_grow198:                                     ; preds = %list_grow_after164
  %list_capacity_doubled200 = shl i32 %list_capacity196, 1
  %list_required_capacity201 = add i32 %list_len192, 1
  %list_new_capacity203 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled200, i32 %list_required_capacity201)
  %list_value_bytes204 = shl i32 %list_new_capacity203, 3
  %list_tag_bytes205 = shl i32 %list_new_capacity203, 2
  %list_value_base_slot_base206 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot207 = getelementptr inbounds ptr, ptr %list_value_base_slot_base206, i64 %4
  %list_tag_base_slot_base208 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot209 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base208, i64 %4
  %old_list_values210 = load ptr, ptr %list_value_base_slot207, align 8
  %old_list_tags211 = load ptr, ptr %list_tag_base_slot209, align 8
  %new_list_values212 = tail call ptr @realloc(ptr %old_list_values210, i32 %list_value_bytes204)
  %new_list_tags213 = tail call ptr @realloc(ptr %old_list_tags211, i32 %list_tag_bytes205)
  store ptr %new_list_values212, ptr %list_value_base_slot207, align 8
  store ptr %new_list_tags213, ptr %list_tag_base_slot209, align 8
  store i32 %list_new_capacity203, ptr %list_capacity_ptr195, align 4
  br label %list_grow_after199

list_grow_after199:                               ; preds = %list_grow198, %list_grow_after164
  %list_value_base_slot_base215 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot216 = getelementptr inbounds ptr, ptr %list_value_base_slot_base215, i64 %4
  %list_value_base217 = load ptr, ptr %list_value_base_slot216, align 8
  %10 = sext i32 %list_len192 to i64
  %list_value_ptr218 = getelementptr inbounds double, ptr %list_value_base217, i64 %10
  %list_tag_base_slot_base219 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot220 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base219, i64 %4
  %list_tag_base221 = load ptr, ptr %list_tag_base_slot220, align 8
  %list_tag_ptr222 = getelementptr inbounds i32, ptr %list_tag_base221, i64 %10
  store double 5.000000e+00, ptr %list_value_ptr218, align 8
  store i32 0, ptr %list_tag_ptr222, align 4
  %list_len_inc223 = add i32 %list_len192, 1
  store i32 %list_len_inc223, ptr %list_length_ptr191, align 4
  %list_length_ptr_base225 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr226 = getelementptr inbounds i32, ptr %list_length_ptr_base225, i64 %4
  %list_len227 = load i32, ptr %list_length_ptr226, align 4
  %list_capacity_ptr_base229 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr230 = getelementptr inbounds i32, ptr %list_capacity_ptr_base229, i64 %4
  %list_capacity231 = load i32, ptr %list_capacity_ptr230, align 4
  %list_needs_growth232.not = icmp ult i32 %list_len227, %list_capacity231
  br i1 %list_needs_growth232.not, label %list_grow_after234, label %list_grow233

list_grow233:                                     ; preds = %list_grow_after199
  %list_capacity_doubled235 = shl i32 %list_capacity231, 1
  %list_required_capacity236 = add i32 %list_len227, 1
  %list_new_capacity238 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled235, i32 %list_required_capacity236)
  %list_value_bytes239 = shl i32 %list_new_capacity238, 3
  %list_tag_bytes240 = shl i32 %list_new_capacity238, 2
  %list_value_base_slot_base241 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot242 = getelementptr inbounds ptr, ptr %list_value_base_slot_base241, i64 %4
  %list_tag_base_slot_base243 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot244 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base243, i64 %4
  %old_list_values245 = load ptr, ptr %list_value_base_slot242, align 8
  %old_list_tags246 = load ptr, ptr %list_tag_base_slot244, align 8
  %new_list_values247 = tail call ptr @realloc(ptr %old_list_values245, i32 %list_value_bytes239)
  %new_list_tags248 = tail call ptr @realloc(ptr %old_list_tags246, i32 %list_tag_bytes240)
  store ptr %new_list_values247, ptr %list_value_base_slot242, align 8
  store ptr %new_list_tags248, ptr %list_tag_base_slot244, align 8
  store i32 %list_new_capacity238, ptr %list_capacity_ptr230, align 4
  br label %list_grow_after234

list_grow_after234:                               ; preds = %list_grow233, %list_grow_after199
  %list_value_base_slot_base250 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot251 = getelementptr inbounds ptr, ptr %list_value_base_slot_base250, i64 %4
  %list_value_base252 = load ptr, ptr %list_value_base_slot251, align 8
  %11 = sext i32 %list_len227 to i64
  %list_value_ptr253 = getelementptr inbounds double, ptr %list_value_base252, i64 %11
  %list_tag_base_slot_base254 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot255 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base254, i64 %4
  %list_tag_base256 = load ptr, ptr %list_tag_base_slot255, align 8
  %list_tag_ptr257 = getelementptr inbounds i32, ptr %list_tag_base256, i64 %11
  store double 6.000000e+00, ptr %list_value_ptr253, align 8
  store i32 0, ptr %list_tag_ptr257, align 4
  %list_len_inc258 = add i32 %list_len227, 1
  store i32 %list_len_inc258, ptr %list_length_ptr226, align 4
  %list_length_ptr_base260 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr261 = getelementptr inbounds i32, ptr %list_length_ptr_base260, i64 %4
  %list_len262 = load i32, ptr %list_length_ptr261, align 4
  %list_capacity_ptr_base264 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr265 = getelementptr inbounds i32, ptr %list_capacity_ptr_base264, i64 %4
  %list_capacity266 = load i32, ptr %list_capacity_ptr265, align 4
  %list_needs_growth267.not = icmp ult i32 %list_len262, %list_capacity266
  br i1 %list_needs_growth267.not, label %list_grow_after269, label %list_grow268

list_grow268:                                     ; preds = %list_grow_after234
  %list_capacity_doubled270 = shl i32 %list_capacity266, 1
  %list_required_capacity271 = add i32 %list_len262, 1
  %list_new_capacity273 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled270, i32 %list_required_capacity271)
  %list_value_bytes274 = shl i32 %list_new_capacity273, 3
  %list_tag_bytes275 = shl i32 %list_new_capacity273, 2
  %list_value_base_slot_base276 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot277 = getelementptr inbounds ptr, ptr %list_value_base_slot_base276, i64 %4
  %list_tag_base_slot_base278 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot279 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base278, i64 %4
  %old_list_values280 = load ptr, ptr %list_value_base_slot277, align 8
  %old_list_tags281 = load ptr, ptr %list_tag_base_slot279, align 8
  %new_list_values282 = tail call ptr @realloc(ptr %old_list_values280, i32 %list_value_bytes274)
  %new_list_tags283 = tail call ptr @realloc(ptr %old_list_tags281, i32 %list_tag_bytes275)
  store ptr %new_list_values282, ptr %list_value_base_slot277, align 8
  store ptr %new_list_tags283, ptr %list_tag_base_slot279, align 8
  store i32 %list_new_capacity273, ptr %list_capacity_ptr265, align 4
  br label %list_grow_after269

list_grow_after269:                               ; preds = %list_grow268, %list_grow_after234
  %list_value_base_slot_base285 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot286 = getelementptr inbounds ptr, ptr %list_value_base_slot_base285, i64 %4
  %list_value_base287 = load ptr, ptr %list_value_base_slot286, align 8
  %12 = sext i32 %list_len262 to i64
  %list_value_ptr288 = getelementptr inbounds double, ptr %list_value_base287, i64 %12
  %list_tag_base_slot_base289 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot290 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base289, i64 %4
  %list_tag_base291 = load ptr, ptr %list_tag_base_slot290, align 8
  %list_tag_ptr292 = getelementptr inbounds i32, ptr %list_tag_base291, i64 %12
  store double 7.000000e+00, ptr %list_value_ptr288, align 8
  store i32 0, ptr %list_tag_ptr292, align 4
  %list_len_inc293 = add i32 %list_len262, 1
  store i32 %list_len_inc293, ptr %list_length_ptr261, align 4
  %list_length_ptr_base295 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr296 = getelementptr inbounds i32, ptr %list_length_ptr_base295, i64 %4
  %list_len297 = load i32, ptr %list_length_ptr296, align 4
  %list_capacity_ptr_base299 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr300 = getelementptr inbounds i32, ptr %list_capacity_ptr_base299, i64 %4
  %list_capacity301 = load i32, ptr %list_capacity_ptr300, align 4
  %list_needs_growth302.not = icmp ult i32 %list_len297, %list_capacity301
  br i1 %list_needs_growth302.not, label %list_grow_after304, label %list_grow303

list_grow303:                                     ; preds = %list_grow_after269
  %list_capacity_doubled305 = shl i32 %list_capacity301, 1
  %list_required_capacity306 = add i32 %list_len297, 1
  %list_new_capacity308 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled305, i32 %list_required_capacity306)
  %list_value_bytes309 = shl i32 %list_new_capacity308, 3
  %list_tag_bytes310 = shl i32 %list_new_capacity308, 2
  %list_value_base_slot_base311 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot312 = getelementptr inbounds ptr, ptr %list_value_base_slot_base311, i64 %4
  %list_tag_base_slot_base313 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot314 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base313, i64 %4
  %old_list_values315 = load ptr, ptr %list_value_base_slot312, align 8
  %old_list_tags316 = load ptr, ptr %list_tag_base_slot314, align 8
  %new_list_values317 = tail call ptr @realloc(ptr %old_list_values315, i32 %list_value_bytes309)
  %new_list_tags318 = tail call ptr @realloc(ptr %old_list_tags316, i32 %list_tag_bytes310)
  store ptr %new_list_values317, ptr %list_value_base_slot312, align 8
  store ptr %new_list_tags318, ptr %list_tag_base_slot314, align 8
  store i32 %list_new_capacity308, ptr %list_capacity_ptr300, align 4
  br label %list_grow_after304

list_grow_after304:                               ; preds = %list_grow303, %list_grow_after269
  %list_value_base_slot_base320 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot321 = getelementptr inbounds ptr, ptr %list_value_base_slot_base320, i64 %4
  %list_value_base322 = load ptr, ptr %list_value_base_slot321, align 8
  %13 = sext i32 %list_len297 to i64
  %list_value_ptr323 = getelementptr inbounds double, ptr %list_value_base322, i64 %13
  %list_tag_base_slot_base324 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot325 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base324, i64 %4
  %list_tag_base326 = load ptr, ptr %list_tag_base_slot325, align 8
  %list_tag_ptr327 = getelementptr inbounds i32, ptr %list_tag_base326, i64 %13
  store double 8.000000e+00, ptr %list_value_ptr323, align 8
  store i32 0, ptr %list_tag_ptr327, align 4
  %list_len_inc328 = add i32 %list_len297, 1
  store i32 %list_len_inc328, ptr %list_length_ptr296, align 4
  %list_length_ptr_base330 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr331 = getelementptr inbounds i32, ptr %list_length_ptr_base330, i64 %4
  %list_len332 = load i32, ptr %list_length_ptr331, align 4
  %list_capacity_ptr_base334 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr335 = getelementptr inbounds i32, ptr %list_capacity_ptr_base334, i64 %4
  %list_capacity336 = load i32, ptr %list_capacity_ptr335, align 4
  %list_needs_growth337.not = icmp ult i32 %list_len332, %list_capacity336
  br i1 %list_needs_growth337.not, label %list_grow_after339, label %list_grow338

list_grow338:                                     ; preds = %list_grow_after304
  %list_capacity_doubled340 = shl i32 %list_capacity336, 1
  %list_required_capacity341 = add i32 %list_len332, 1
  %list_new_capacity343 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled340, i32 %list_required_capacity341)
  %list_value_bytes344 = shl i32 %list_new_capacity343, 3
  %list_tag_bytes345 = shl i32 %list_new_capacity343, 2
  %list_value_base_slot_base346 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot347 = getelementptr inbounds ptr, ptr %list_value_base_slot_base346, i64 %4
  %list_tag_base_slot_base348 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot349 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base348, i64 %4
  %old_list_values350 = load ptr, ptr %list_value_base_slot347, align 8
  %old_list_tags351 = load ptr, ptr %list_tag_base_slot349, align 8
  %new_list_values352 = tail call ptr @realloc(ptr %old_list_values350, i32 %list_value_bytes344)
  %new_list_tags353 = tail call ptr @realloc(ptr %old_list_tags351, i32 %list_tag_bytes345)
  store ptr %new_list_values352, ptr %list_value_base_slot347, align 8
  store ptr %new_list_tags353, ptr %list_tag_base_slot349, align 8
  store i32 %list_new_capacity343, ptr %list_capacity_ptr335, align 4
  br label %list_grow_after339

list_grow_after339:                               ; preds = %list_grow338, %list_grow_after304
  %list_value_base_slot_base355 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot356 = getelementptr inbounds ptr, ptr %list_value_base_slot_base355, i64 %4
  %list_value_base357 = load ptr, ptr %list_value_base_slot356, align 8
  %14 = sext i32 %list_len332 to i64
  %list_value_ptr358 = getelementptr inbounds double, ptr %list_value_base357, i64 %14
  %list_tag_base_slot_base359 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot360 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base359, i64 %4
  %list_tag_base361 = load ptr, ptr %list_tag_base_slot360, align 8
  %list_tag_ptr362 = getelementptr inbounds i32, ptr %list_tag_base361, i64 %14
  store double 9.000000e+00, ptr %list_value_ptr358, align 8
  store i32 0, ptr %list_tag_ptr362, align 4
  %list_len_inc363 = add i32 %list_len332, 1
  store i32 %list_len_inc363, ptr %list_length_ptr331, align 4
  %list_length_ptr_base375 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr376 = getelementptr inbounds i32, ptr %list_length_ptr_base375, i64 %4
  %list_len377 = load i32, ptr %list_length_ptr376, align 4
  %list_extend_keep_going11028.not = icmp eq i32 %list_len377, 0
  br i1 %list_extend_keep_going11028.not, label %list_extend_after, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after339
  %15 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after397
  %storemerge11029 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after397 ]
  %list_value_base_slot_base379 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot380 = getelementptr inbounds ptr, ptr %list_value_base_slot_base379, i64 %4
  %list_value_base381 = load ptr, ptr %list_value_base_slot380, align 8
  %16 = sext i32 %storemerge11029 to i64
  %list_value_ptr382 = getelementptr inbounds double, ptr %list_value_base381, i64 %16
  %list_tag_base_slot_base383 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot384 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base383, i64 %4
  %list_tag_base385 = load ptr, ptr %list_tag_base_slot384, align 8
  %list_tag_ptr386 = getelementptr inbounds i32, ptr %list_tag_base385, i64 %16
  %list_value = load double, ptr %list_value_ptr382, align 8
  %list_tag = load i32, ptr %list_tag_ptr386, align 4
  %list_length_ptr_base388 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr389 = getelementptr inbounds i32, ptr %list_length_ptr_base388, i64 %15
  %list_len390 = load i32, ptr %list_length_ptr389, align 4
  %list_capacity_ptr_base392 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr393 = getelementptr inbounds i32, ptr %list_capacity_ptr_base392, i64 %15
  %list_capacity394 = load i32, ptr %list_capacity_ptr393, align 4
  %list_needs_growth395.not = icmp ult i32 %list_len390, %list_capacity394
  br i1 %list_needs_growth395.not, label %list_grow_after397, label %list_grow396

list_extend_after:                                ; preds = %list_grow_after397, %list_grow_after339
  %list_length_ptr_base473 = load ptr, ptr @pyib_list_lengths, align 8
  %17 = sext i32 %list_id to i64
  %list_length_ptr474 = getelementptr inbounds i32, ptr %list_length_ptr_base473, i64 %17
  %list_len475 = load i32, ptr %list_length_ptr474, align 4
  %list_id476 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id477 = add i32 %list_id476, 1
  store i32 %next_list_id477, ptr @pyib_next_list_id, align 4
  %list_table_capacity478 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth479.not = icmp ult i32 %list_id476, %list_table_capacity478
  br i1 %list_table_needs_growth479.not, label %list_table_grow_after481, label %list_table_grow480

list_grow396:                                     ; preds = %list_extend_body
  %list_capacity_doubled398 = shl i32 %list_capacity394, 1
  %list_required_capacity399 = add i32 %list_len390, 1
  %list_new_capacity401 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled398, i32 %list_required_capacity399)
  %list_value_bytes402 = shl i32 %list_new_capacity401, 3
  %list_tag_bytes403 = shl i32 %list_new_capacity401, 2
  %list_value_base_slot405 = getelementptr inbounds ptr, ptr %list_value_base_slot_base379, i64 %15
  %list_tag_base_slot407 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base383, i64 %15
  %old_list_values408 = load ptr, ptr %list_value_base_slot405, align 8
  %old_list_tags409 = load ptr, ptr %list_tag_base_slot407, align 8
  %new_list_values410 = tail call ptr @realloc(ptr %old_list_values408, i32 %list_value_bytes402)
  %new_list_tags411 = tail call ptr @realloc(ptr %old_list_tags409, i32 %list_tag_bytes403)
  store ptr %new_list_values410, ptr %list_value_base_slot405, align 8
  store ptr %new_list_tags411, ptr %list_tag_base_slot407, align 8
  store i32 %list_new_capacity401, ptr %list_capacity_ptr393, align 4
  br label %list_grow_after397

list_grow_after397:                               ; preds = %list_grow396, %list_extend_body
  %list_value_base_slot_base413 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot414 = getelementptr inbounds ptr, ptr %list_value_base_slot_base413, i64 %15
  %list_value_base415 = load ptr, ptr %list_value_base_slot414, align 8
  %18 = sext i32 %list_len390 to i64
  %list_value_ptr416 = getelementptr inbounds double, ptr %list_value_base415, i64 %18
  %list_tag_base_slot_base417 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot418 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base417, i64 %15
  %list_tag_base419 = load ptr, ptr %list_tag_base_slot418, align 8
  %list_tag_ptr420 = getelementptr inbounds i32, ptr %list_tag_base419, i64 %18
  store double %list_value, ptr %list_value_ptr416, align 8
  store i32 %list_tag, ptr %list_tag_ptr420, align 4
  %list_len_inc421 = add i32 %list_len390, 1
  store i32 %list_len_inc421, ptr %list_length_ptr389, align 4
  %list_extend_next = add nuw i32 %storemerge11029, 1
  %list_extend_keep_going = icmp ult i32 %list_extend_next, %list_len377
  br i1 %list_extend_keep_going, label %list_extend_body, label %list_extend_after

list_table_grow480:                               ; preds = %list_extend_after
  %list_table_is_empty482 = icmp eq i32 %list_table_capacity478, 0
  %list_table_doubled483 = shl i32 %list_table_capacity478, 1
  %list_table_new_capacity484 = select i1 %list_table_is_empty482, i32 256, i32 %list_table_doubled483
  %list_table_ptr_bytes485 = shl i32 %list_table_new_capacity484, 3
  %list_table_i32_bytes486 = shl i32 %list_table_new_capacity484, 2
  %list_table_old487 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new488 = tail call ptr @realloc(ptr %list_table_old487, i32 %list_table_ptr_bytes485)
  store ptr %list_table_new488, ptr @pyib_list_value_ptrs, align 8
  %list_table_old489 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new490 = tail call ptr @realloc(ptr %list_table_old489, i32 %list_table_ptr_bytes485)
  store ptr %list_table_new490, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old491 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new492 = tail call ptr @realloc(ptr %list_table_old491, i32 %list_table_i32_bytes486)
  store ptr %list_table_new492, ptr @pyib_list_lengths, align 8
  %list_table_old493 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new494 = tail call ptr @realloc(ptr %list_table_old493, i32 %list_table_i32_bytes486)
  store ptr %list_table_new494, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity484, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after481

list_table_grow_after481:                         ; preds = %list_table_grow480, %list_extend_after
  %list_length_ptr_base495 = load ptr, ptr @pyib_list_lengths, align 8
  %19 = sext i32 %list_id476 to i64
  %list_length_ptr496 = getelementptr inbounds i32, ptr %list_length_ptr_base495, i64 %19
  store i32 0, ptr %list_length_ptr496, align 4
  %list_capacity_ptr_base497 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr498 = getelementptr inbounds i32, ptr %list_capacity_ptr_base497, i64 %19
  store i32 8, ptr %list_capacity_ptr498, align 4
  %list_values_alloc499 = tail call ptr @malloc(i32 64)
  %list_tags_alloc500 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base501 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot502 = getelementptr inbounds ptr, ptr %list_value_base_slot_base501, i64 %19
  %list_tag_base_slot_base503 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot504 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base503, i64 %19
  store ptr %list_values_alloc499, ptr %list_value_base_slot502, align 8
  store ptr %list_tags_alloc500, ptr %list_tag_base_slot504, align 8
  %slice_in_range_pos11030 = icmp sgt i32 %list_len475, 0
  br i1 %slice_in_range_pos11030, label %slice_loop_body, label %slice_loop_after

slice_loop_body:                                  ; preds = %list_table_grow_after481, %list_grow_after526
  %storemerge1080411031 = phi i32 [ %slice_next, %list_grow_after526 ], [ 0, %list_table_grow_after481 ]
  %list_value_base_slot_base506 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot507 = getelementptr inbounds ptr, ptr %list_value_base_slot_base506, i64 %17
  %list_value_base508 = load ptr, ptr %list_value_base_slot507, align 8
  %20 = zext nneg i32 %storemerge1080411031 to i64
  %list_value_ptr509 = getelementptr inbounds nuw double, ptr %list_value_base508, i64 %20
  %list_tag_base_slot_base510 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot511 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base510, i64 %17
  %list_tag_base512 = load ptr, ptr %list_tag_base_slot511, align 8
  %list_tag_ptr513 = getelementptr inbounds nuw i32, ptr %list_tag_base512, i64 %20
  %list_value514 = load double, ptr %list_value_ptr509, align 8
  %list_tag515 = load i32, ptr %list_tag_ptr513, align 4
  %list_length_ptr_base517 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr518 = getelementptr inbounds i32, ptr %list_length_ptr_base517, i64 %19
  %list_len519 = load i32, ptr %list_length_ptr518, align 4
  %list_capacity_ptr_base521 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr522 = getelementptr inbounds i32, ptr %list_capacity_ptr_base521, i64 %19
  %list_capacity523 = load i32, ptr %list_capacity_ptr522, align 4
  %list_needs_growth524.not = icmp ult i32 %list_len519, %list_capacity523
  br i1 %list_needs_growth524.not, label %list_grow_after526, label %list_grow525

slice_loop_after:                                 ; preds = %list_grow_after526, %list_table_grow_after481
  %list_length_ptr_base574 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr575 = getelementptr inbounds i32, ptr %list_length_ptr_base574, i64 %19
  %list_len576 = load i32, ptr %list_length_ptr575, align 4
  %len_f64577 = uitofp i32 %list_len576 to double
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f64577)
  %list_length_ptr_base662 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr663 = getelementptr inbounds i32, ptr %list_length_ptr_base662, i64 %19
  %list_len664 = load i32, ptr %list_length_ptr663, align 4
  %list_iter_len_f64 = uitofp i32 %list_len664 to double
  %iter_has_next_pos11037.not = icmp eq i32 %list_len664, 0
  br i1 %iter_has_next_pos11037.not, label %b50, label %for36_yield.lr.ph

for36_yield.lr.ph:                                ; preds = %slice_loop_after
  %21 = sext i32 %list_id476 to i64
  br label %for36_yield

list_grow525:                                     ; preds = %slice_loop_body
  %list_capacity_doubled527 = shl i32 %list_capacity523, 1
  %list_required_capacity528 = add i32 %list_len519, 1
  %list_new_capacity530 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled527, i32 %list_required_capacity528)
  %list_value_bytes531 = shl i32 %list_new_capacity530, 3
  %list_tag_bytes532 = shl i32 %list_new_capacity530, 2
  %list_value_base_slot534 = getelementptr inbounds ptr, ptr %list_value_base_slot_base506, i64 %19
  %list_tag_base_slot536 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base510, i64 %19
  %old_list_values537 = load ptr, ptr %list_value_base_slot534, align 8
  %old_list_tags538 = load ptr, ptr %list_tag_base_slot536, align 8
  %new_list_values539 = tail call ptr @realloc(ptr %old_list_values537, i32 %list_value_bytes531)
  %new_list_tags540 = tail call ptr @realloc(ptr %old_list_tags538, i32 %list_tag_bytes532)
  store ptr %new_list_values539, ptr %list_value_base_slot534, align 8
  store ptr %new_list_tags540, ptr %list_tag_base_slot536, align 8
  store i32 %list_new_capacity530, ptr %list_capacity_ptr522, align 4
  br label %list_grow_after526

list_grow_after526:                               ; preds = %list_grow525, %slice_loop_body
  %list_value_base_slot_base542 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot543 = getelementptr inbounds ptr, ptr %list_value_base_slot_base542, i64 %19
  %list_value_base544 = load ptr, ptr %list_value_base_slot543, align 8
  %22 = sext i32 %list_len519 to i64
  %list_value_ptr545 = getelementptr inbounds double, ptr %list_value_base544, i64 %22
  %list_tag_base_slot_base546 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot547 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base546, i64 %19
  %list_tag_base548 = load ptr, ptr %list_tag_base_slot547, align 8
  %list_tag_ptr549 = getelementptr inbounds i32, ptr %list_tag_base548, i64 %22
  store double %list_value514, ptr %list_value_ptr545, align 8
  store i32 %list_tag515, ptr %list_tag_ptr549, align 4
  %list_len_inc550 = add i32 %list_len519, 1
  store i32 %list_len_inc550, ptr %list_length_ptr518, align 4
  %slice_next = add nuw nsw i32 %storemerge1080411031, 1
  %slice_in_range_pos = icmp slt i32 %slice_next, %list_len475
  br i1 %slice_in_range_pos, label %slice_loop_body, label %slice_loop_after

for36_yield:                                      ; preds = %for36_yield.lr.ph, %print_after718
  %iter_next1103611038 = phi double [ 0.000000e+00, %for36_yield.lr.ph ], [ %iter_next, %print_after718 ]
  %iter_next = fadd double %iter_next1103611038, 1.000000e+00
  %list_iter_index = fptoui double %iter_next1103611038 to i32
  %list_value_base_slot_base680 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot681 = getelementptr inbounds ptr, ptr %list_value_base_slot_base680, i64 %21
  %list_value_base682 = load ptr, ptr %list_value_base_slot681, align 8
  %23 = sext i32 %list_iter_index to i64
  %list_value_ptr683 = getelementptr inbounds double, ptr %list_value_base682, i64 %23
  %list_tag_base_slot_base684 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot685 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base684, i64 %21
  %list_tag_base686 = load ptr, ptr %list_tag_base_slot685, align 8
  %list_tag_ptr687 = getelementptr inbounds i32, ptr %list_tag_base686, i64 %23
  %list_value688 = load double, ptr %list_value_ptr683, align 8
  %list_tag689 = load i32, ptr %list_tag_ptr687, align 4
  switch i32 %list_tag689, label %print_number717 [
    i32 1, label %print_bool712
    i32 5, label %print_list714
    i32 7, label %print_tuple715
    i32 6, label %print_dict716
    i32 4, label %print_after718
  ]

print_bool712:                                    ; preds = %for36_yield
  %bool_true728 = fcmp ueq double %list_value688, 0.000000e+00
  br i1 %bool_true728, label %print_false730, label %print_true729

print_list714:                                    ; preds = %for36_yield
  %putchar11007 = tail call i32 @putchar(i32 91)
  %list_len_id736 = fptoui double %list_value688 to i32
  %list_length_ptr_base737 = load ptr, ptr @pyib_list_lengths, align 8
  %24 = sext i32 %list_len_id736 to i64
  %list_length_ptr738 = getelementptr inbounds i32, ptr %list_length_ptr_base737, i64 %24
  %list_len739 = load i32, ptr %list_length_ptr738, align 4
  %print_list_keep_going74511034.not = icmp eq i32 %list_len739, 0
  br i1 %print_list_keep_going74511034.not, label %print_list_after743, label %print_list_value749.peel

print_list_value749.peel:                         ; preds = %print_list714
  %list_value_base_slot_base752.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot753.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base752.peel, i64 %24
  %list_value_base754.peel = load ptr, ptr %list_value_base_slot753.peel, align 8
  %list_value760.peel = load double, ptr %list_value_base754.peel, align 8
  %print_inline_number_call762.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value760.peel)
  %print_list_keep_going745.peel.not = icmp eq i32 %list_len739, 1
  br i1 %print_list_keep_going745.peel.not, label %print_list_after743, label %print_list_body742

print_tuple715:                                   ; preds = %for36_yield
  %putchar11003 = tail call i32 @putchar(i32 40)
  %list_len_id767 = fptoui double %list_value688 to i32
  %list_length_ptr_base768 = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_len_id767 to i64
  %list_length_ptr769 = getelementptr inbounds i32, ptr %list_length_ptr_base768, i64 %25
  %list_len770 = load i32, ptr %list_length_ptr769, align 4
  %cond = icmp eq i32 %list_len770, 0
  br i1 %cond, label %print_tuple_close797, label %print_list_value780.peel

print_list_value780.peel:                         ; preds = %print_tuple715
  %list_value_base_slot_base783.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot784.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base783.peel, i64 %25
  %list_value_base785.peel = load ptr, ptr %list_value_base_slot784.peel, align 8
  %list_value791.peel = load double, ptr %list_value_base785.peel, align 8
  %print_inline_number_call793.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value791.peel)
  %cond11230 = icmp eq i32 %list_len770, 1
  br i1 %cond11230, label %print_tuple_single_comma796, label %print_list_body773

print_dict716:                                    ; preds = %for36_yield
  %putchar11002 = tail call i32 @putchar(i32 123)
  unreachable

print_number717:                                  ; preds = %for36_yield
  %print_number_call844 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value688)
  br label %print_after718

print_after718:                                   ; preds = %for36_yield, %print_number717, %print_tuple_close797, %print_list_after743, %print_false730, %print_true729
  %iter_has_next_pos = fcmp olt double %iter_next, %list_iter_len_f64
  br i1 %iter_has_next_pos, label %for36_yield, label %b50

print_true729:                                    ; preds = %print_bool712
  %puts11011 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after718

print_false730:                                   ; preds = %print_bool712
  %puts11010 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after718

print_list_body742:                               ; preds = %print_list_value749.peel, %print_list_body742
  %storemerge1100811035 = phi i32 [ %print_list_next764, %print_list_body742 ], [ 1, %print_list_value749.peel ]
  %print_list_comma_call750 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base752 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot753 = getelementptr inbounds ptr, ptr %list_value_base_slot_base752, i64 %24
  %list_value_base754 = load ptr, ptr %list_value_base_slot753, align 8
  %26 = sext i32 %storemerge1100811035 to i64
  %list_value_ptr755 = getelementptr inbounds double, ptr %list_value_base754, i64 %26
  %list_value760 = load double, ptr %list_value_ptr755, align 8
  %print_inline_number_call762 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value760)
  %print_list_next764 = add nuw i32 %storemerge1100811035, 1
  %print_list_keep_going745 = icmp ult i32 %print_list_next764, %list_len739
  br i1 %print_list_keep_going745, label %print_list_body742, label %print_list_after743, !llvm.loop !0

print_list_after743:                              ; preds = %print_list_body742, %print_list_value749.peel, %print_list714
  %puts11009 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after718

print_list_body773:                               ; preds = %print_list_value780.peel, %print_list_body773
  %storemerge1100411033 = phi i32 [ %print_list_next795, %print_list_body773 ], [ 1, %print_list_value780.peel ]
  %print_list_comma_call781 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base783 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot784 = getelementptr inbounds ptr, ptr %list_value_base_slot_base783, i64 %25
  %list_value_base785 = load ptr, ptr %list_value_base_slot784, align 8
  %27 = sext i32 %storemerge1100411033 to i64
  %list_value_ptr786 = getelementptr inbounds double, ptr %list_value_base785, i64 %27
  %list_value791 = load double, ptr %list_value_ptr786, align 8
  %print_inline_number_call793 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value791)
  %print_list_next795 = add nuw i32 %storemerge1100411033, 1
  %print_list_keep_going776 = icmp ult i32 %print_list_next795, %list_len770
  br i1 %print_list_keep_going776, label %print_list_body773, label %print_tuple_close797, !llvm.loop !2

print_tuple_single_comma796:                      ; preds = %print_list_value780.peel
  %putchar11005 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close797

print_tuple_close797:                             ; preds = %print_list_body773, %print_tuple715, %print_tuple_single_comma796
  %puts11006 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after718

list_table_grow940:                               ; preds = %b50
  %list_table_is_empty942 = icmp eq i32 %list_table_capacity938, 0
  %list_table_doubled943 = shl i32 %list_table_capacity938, 1
  %list_table_new_capacity944 = select i1 %list_table_is_empty942, i32 256, i32 %list_table_doubled943
  %list_table_ptr_bytes945 = shl i32 %list_table_new_capacity944, 3
  %list_table_i32_bytes946 = shl i32 %list_table_new_capacity944, 2
  %list_table_old947 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new948 = tail call ptr @realloc(ptr %list_table_old947, i32 %list_table_ptr_bytes945)
  store ptr %list_table_new948, ptr @pyib_list_value_ptrs, align 8
  %list_table_old949 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new950 = tail call ptr @realloc(ptr %list_table_old949, i32 %list_table_ptr_bytes945)
  store ptr %list_table_new950, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old951 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new952 = tail call ptr @realloc(ptr %list_table_old951, i32 %list_table_i32_bytes946)
  store ptr %list_table_new952, ptr @pyib_list_lengths, align 8
  %list_table_old953 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new954 = tail call ptr @realloc(ptr %list_table_old953, i32 %list_table_i32_bytes946)
  store ptr %list_table_new954, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity944, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after941

list_table_grow_after941:                         ; preds = %list_table_grow940, %b50
  %list_length_ptr_base955 = load ptr, ptr @pyib_list_lengths, align 8
  %28 = sext i32 %list_id936 to i64
  %list_length_ptr956 = getelementptr inbounds i32, ptr %list_length_ptr_base955, i64 %28
  store i32 0, ptr %list_length_ptr956, align 4
  %list_capacity_ptr_base957 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr958 = getelementptr inbounds i32, ptr %list_capacity_ptr_base957, i64 %28
  store i32 8, ptr %list_capacity_ptr958, align 4
  %list_values_alloc959 = tail call ptr @malloc(i32 64)
  %list_tags_alloc960 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base961 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot962 = getelementptr inbounds ptr, ptr %list_value_base_slot_base961, i64 %28
  %list_tag_base_slot_base963 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot964 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base963, i64 %28
  store ptr %list_values_alloc959, ptr %list_value_base_slot962, align 8
  store ptr %list_tags_alloc960, ptr %list_tag_base_slot964, align 8
  %slice_in_range_pos97211039 = icmp sgt i32 %list_len906, 3
  br i1 %slice_in_range_pos97211039, label %slice_loop_body969, label %slice_loop_after970

slice_loop_body969:                               ; preds = %list_table_grow_after941, %list_grow_after996
  %storemerge1080511040 = phi i32 [ %slice_next1021, %list_grow_after996 ], [ 3, %list_table_grow_after941 ]
  %list_value_base_slot_base976 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot977 = getelementptr inbounds ptr, ptr %list_value_base_slot_base976, i64 %17
  %list_value_base978 = load ptr, ptr %list_value_base_slot977, align 8
  %29 = zext nneg i32 %storemerge1080511040 to i64
  %list_value_ptr979 = getelementptr inbounds nuw double, ptr %list_value_base978, i64 %29
  %list_tag_base_slot_base980 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot981 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base980, i64 %17
  %list_tag_base982 = load ptr, ptr %list_tag_base_slot981, align 8
  %list_tag_ptr983 = getelementptr inbounds nuw i32, ptr %list_tag_base982, i64 %29
  %list_value984 = load double, ptr %list_value_ptr979, align 8
  %list_tag985 = load i32, ptr %list_tag_ptr983, align 4
  %list_length_ptr_base987 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr988 = getelementptr inbounds i32, ptr %list_length_ptr_base987, i64 %28
  %list_len989 = load i32, ptr %list_length_ptr988, align 4
  %list_capacity_ptr_base991 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr992 = getelementptr inbounds i32, ptr %list_capacity_ptr_base991, i64 %28
  %list_capacity993 = load i32, ptr %list_capacity_ptr992, align 4
  %list_needs_growth994.not = icmp ult i32 %list_len989, %list_capacity993
  br i1 %list_needs_growth994.not, label %list_grow_after996, label %list_grow995

slice_loop_after970:                              ; preds = %list_grow_after996, %list_table_grow_after941
  %list_length_ptr_base1045 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1046 = getelementptr inbounds i32, ptr %list_length_ptr_base1045, i64 %28
  %list_len1047 = load i32, ptr %list_length_ptr1046, align 4
  %len_f641048 = uitofp i32 %list_len1047 to double
  %print_number_call1191 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f641048)
  %list_length_ptr_base1215 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1216 = getelementptr inbounds i32, ptr %list_length_ptr_base1215, i64 %28
  %list_len1217 = load i32, ptr %list_length_ptr1216, align 4
  %list_iter_len_f641218 = uitofp i32 %list_len1217 to double
  %iter_has_next_pos123711046.not = icmp eq i32 %list_len1217, 0
  br i1 %iter_has_next_pos123711046.not, label %b92, label %for78_yield.lr.ph

for78_yield.lr.ph:                                ; preds = %slice_loop_after970
  %30 = sext i32 %list_id936 to i64
  br label %for78_yield

list_grow995:                                     ; preds = %slice_loop_body969
  %list_capacity_doubled997 = shl i32 %list_capacity993, 1
  %list_required_capacity998 = add i32 %list_len989, 1
  %list_new_capacity1000 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled997, i32 %list_required_capacity998)
  %list_value_bytes1001 = shl i32 %list_new_capacity1000, 3
  %list_tag_bytes1002 = shl i32 %list_new_capacity1000, 2
  %list_value_base_slot1004 = getelementptr inbounds ptr, ptr %list_value_base_slot_base976, i64 %28
  %list_tag_base_slot1006 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base980, i64 %28
  %old_list_values1007 = load ptr, ptr %list_value_base_slot1004, align 8
  %old_list_tags1008 = load ptr, ptr %list_tag_base_slot1006, align 8
  %new_list_values1009 = tail call ptr @realloc(ptr %old_list_values1007, i32 %list_value_bytes1001)
  %new_list_tags1010 = tail call ptr @realloc(ptr %old_list_tags1008, i32 %list_tag_bytes1002)
  store ptr %new_list_values1009, ptr %list_value_base_slot1004, align 8
  store ptr %new_list_tags1010, ptr %list_tag_base_slot1006, align 8
  store i32 %list_new_capacity1000, ptr %list_capacity_ptr992, align 4
  br label %list_grow_after996

list_grow_after996:                               ; preds = %list_grow995, %slice_loop_body969
  %list_value_base_slot_base1012 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1013 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1012, i64 %28
  %list_value_base1014 = load ptr, ptr %list_value_base_slot1013, align 8
  %31 = sext i32 %list_len989 to i64
  %list_value_ptr1015 = getelementptr inbounds double, ptr %list_value_base1014, i64 %31
  %list_tag_base_slot_base1016 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1017 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1016, i64 %28
  %list_tag_base1018 = load ptr, ptr %list_tag_base_slot1017, align 8
  %list_tag_ptr1019 = getelementptr inbounds i32, ptr %list_tag_base1018, i64 %31
  store double %list_value984, ptr %list_value_ptr1015, align 8
  store i32 %list_tag985, ptr %list_tag_ptr1019, align 4
  %list_len_inc1020 = add i32 %list_len989, 1
  store i32 %list_len_inc1020, ptr %list_length_ptr988, align 4
  %slice_next1021 = add nuw nsw i32 %storemerge1080511040, 1
  %slice_in_range_pos972 = icmp slt i32 %slice_next1021, %list_len906
  br i1 %slice_in_range_pos972, label %slice_loop_body969, label %slice_loop_after970

for78_yield:                                      ; preds = %for78_yield.lr.ph, %print_after1293
  %iter_next12401104511047 = phi double [ 0.000000e+00, %for78_yield.lr.ph ], [ %iter_next1240, %print_after1293 ]
  %iter_next1240 = fadd double %iter_next12401104511047, 1.000000e+00
  %list_iter_index1251 = fptoui double %iter_next12401104511047 to i32
  %list_value_base_slot_base1253 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1254 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1253, i64 %30
  %list_value_base1255 = load ptr, ptr %list_value_base_slot1254, align 8
  %32 = sext i32 %list_iter_index1251 to i64
  %list_value_ptr1256 = getelementptr inbounds double, ptr %list_value_base1255, i64 %32
  %list_tag_base_slot_base1257 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1258 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1257, i64 %30
  %list_tag_base1259 = load ptr, ptr %list_tag_base_slot1258, align 8
  %list_tag_ptr1260 = getelementptr inbounds i32, ptr %list_tag_base1259, i64 %32
  %list_value1261 = load double, ptr %list_value_ptr1256, align 8
  %list_tag1262 = load i32, ptr %list_tag_ptr1260, align 4
  switch i32 %list_tag1262, label %print_number1292 [
    i32 1, label %print_bool1287
    i32 5, label %print_list1289
    i32 7, label %print_tuple1290
    i32 6, label %print_dict1291
    i32 4, label %print_after1293
  ]

print_bool1287:                                   ; preds = %for78_yield
  %bool_true1303 = fcmp ueq double %list_value1261, 0.000000e+00
  br i1 %bool_true1303, label %print_false1305, label %print_true1304

print_list1289:                                   ; preds = %for78_yield
  %putchar10995 = tail call i32 @putchar(i32 91)
  %list_len_id1311 = fptoui double %list_value1261 to i32
  %list_length_ptr_base1312 = load ptr, ptr @pyib_list_lengths, align 8
  %33 = sext i32 %list_len_id1311 to i64
  %list_length_ptr1313 = getelementptr inbounds i32, ptr %list_length_ptr_base1312, i64 %33
  %list_len1314 = load i32, ptr %list_length_ptr1313, align 4
  %print_list_keep_going132011043.not = icmp eq i32 %list_len1314, 0
  br i1 %print_list_keep_going132011043.not, label %print_list_after1318, label %print_list_value1324.peel

print_list_value1324.peel:                        ; preds = %print_list1289
  %list_value_base_slot_base1327.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1328.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1327.peel, i64 %33
  %list_value_base1329.peel = load ptr, ptr %list_value_base_slot1328.peel, align 8
  %list_value1335.peel = load double, ptr %list_value_base1329.peel, align 8
  %print_inline_number_call1337.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1335.peel)
  %print_list_keep_going1320.peel.not = icmp eq i32 %list_len1314, 1
  br i1 %print_list_keep_going1320.peel.not, label %print_list_after1318, label %print_list_body1317

print_tuple1290:                                  ; preds = %for78_yield
  %putchar10991 = tail call i32 @putchar(i32 40)
  %list_len_id1342 = fptoui double %list_value1261 to i32
  %list_length_ptr_base1343 = load ptr, ptr @pyib_list_lengths, align 8
  %34 = sext i32 %list_len_id1342 to i64
  %list_length_ptr1344 = getelementptr inbounds i32, ptr %list_length_ptr_base1343, i64 %34
  %list_len1345 = load i32, ptr %list_length_ptr1344, align 4
  %cond11231 = icmp eq i32 %list_len1345, 0
  br i1 %cond11231, label %print_tuple_close1372, label %print_list_value1355.peel

print_list_value1355.peel:                        ; preds = %print_tuple1290
  %list_value_base_slot_base1358.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1359.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1358.peel, i64 %34
  %list_value_base1360.peel = load ptr, ptr %list_value_base_slot1359.peel, align 8
  %list_value1366.peel = load double, ptr %list_value_base1360.peel, align 8
  %print_inline_number_call1368.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1366.peel)
  %cond11232 = icmp eq i32 %list_len1345, 1
  br i1 %cond11232, label %print_tuple_single_comma1371, label %print_list_body1348

print_dict1291:                                   ; preds = %for78_yield
  %putchar10990 = tail call i32 @putchar(i32 123)
  unreachable

print_number1292:                                 ; preds = %for78_yield
  %print_number_call1419 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value1261)
  br label %print_after1293

print_after1293:                                  ; preds = %for78_yield, %print_number1292, %print_tuple_close1372, %print_list_after1318, %print_false1305, %print_true1304
  %iter_has_next_pos1237 = fcmp olt double %iter_next1240, %list_iter_len_f641218
  br i1 %iter_has_next_pos1237, label %for78_yield, label %b92

print_true1304:                                   ; preds = %print_bool1287
  %puts10999 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after1293

print_false1305:                                  ; preds = %print_bool1287
  %puts10998 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after1293

print_list_body1317:                              ; preds = %print_list_value1324.peel, %print_list_body1317
  %storemerge1099611044 = phi i32 [ %print_list_next1339, %print_list_body1317 ], [ 1, %print_list_value1324.peel ]
  %print_list_comma_call1325 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base1327 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1328 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1327, i64 %33
  %list_value_base1329 = load ptr, ptr %list_value_base_slot1328, align 8
  %35 = sext i32 %storemerge1099611044 to i64
  %list_value_ptr1330 = getelementptr inbounds double, ptr %list_value_base1329, i64 %35
  %list_value1335 = load double, ptr %list_value_ptr1330, align 8
  %print_inline_number_call1337 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1335)
  %print_list_next1339 = add nuw i32 %storemerge1099611044, 1
  %print_list_keep_going1320 = icmp ult i32 %print_list_next1339, %list_len1314
  br i1 %print_list_keep_going1320, label %print_list_body1317, label %print_list_after1318, !llvm.loop !3

print_list_after1318:                             ; preds = %print_list_body1317, %print_list_value1324.peel, %print_list1289
  %puts10997 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after1293

print_list_body1348:                              ; preds = %print_list_value1355.peel, %print_list_body1348
  %storemerge1099211042 = phi i32 [ %print_list_next1370, %print_list_body1348 ], [ 1, %print_list_value1355.peel ]
  %print_list_comma_call1356 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base1358 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1359 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1358, i64 %34
  %list_value_base1360 = load ptr, ptr %list_value_base_slot1359, align 8
  %36 = sext i32 %storemerge1099211042 to i64
  %list_value_ptr1361 = getelementptr inbounds double, ptr %list_value_base1360, i64 %36
  %list_value1366 = load double, ptr %list_value_ptr1361, align 8
  %print_inline_number_call1368 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1366)
  %print_list_next1370 = add nuw i32 %storemerge1099211042, 1
  %print_list_keep_going1351 = icmp ult i32 %print_list_next1370, %list_len1345
  br i1 %print_list_keep_going1351, label %print_list_body1348, label %print_tuple_close1372, !llvm.loop !4

print_tuple_single_comma1371:                     ; preds = %print_list_value1355.peel
  %putchar10993 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1372

print_tuple_close1372:                            ; preds = %print_list_body1348, %print_tuple1290, %print_tuple_single_comma1371
  %puts10994 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after1293

list_table_grow1515:                              ; preds = %b92
  %list_table_is_empty1517 = icmp eq i32 %list_table_capacity1513, 0
  %list_table_doubled1518 = shl i32 %list_table_capacity1513, 1
  %list_table_new_capacity1519 = select i1 %list_table_is_empty1517, i32 256, i32 %list_table_doubled1518
  %list_table_ptr_bytes1520 = shl i32 %list_table_new_capacity1519, 3
  %list_table_i32_bytes1521 = shl i32 %list_table_new_capacity1519, 2
  %list_table_old1522 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1523 = tail call ptr @realloc(ptr %list_table_old1522, i32 %list_table_ptr_bytes1520)
  store ptr %list_table_new1523, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1524 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1525 = tail call ptr @realloc(ptr %list_table_old1524, i32 %list_table_ptr_bytes1520)
  store ptr %list_table_new1525, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1526 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1527 = tail call ptr @realloc(ptr %list_table_old1526, i32 %list_table_i32_bytes1521)
  store ptr %list_table_new1527, ptr @pyib_list_lengths, align 8
  %list_table_old1528 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1529 = tail call ptr @realloc(ptr %list_table_old1528, i32 %list_table_i32_bytes1521)
  store ptr %list_table_new1529, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1519, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1516

list_table_grow_after1516:                        ; preds = %list_table_grow1515, %b92
  %list_length_ptr_base1530 = load ptr, ptr @pyib_list_lengths, align 8
  %37 = sext i32 %list_id1511 to i64
  %list_length_ptr1531 = getelementptr inbounds i32, ptr %list_length_ptr_base1530, i64 %37
  store i32 0, ptr %list_length_ptr1531, align 4
  %list_capacity_ptr_base1532 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1533 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1532, i64 %37
  store i32 8, ptr %list_capacity_ptr1533, align 4
  %list_values_alloc1534 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1535 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1536 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1537 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1536, i64 %37
  %list_tag_base_slot_base1538 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1539 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1538, i64 %37
  store ptr %list_values_alloc1534, ptr %list_value_base_slot1537, align 8
  store ptr %list_tags_alloc1535, ptr %list_tag_base_slot1539, align 8
  %slice_in_range_pos154711049 = icmp sgt i32 %list_len1481, 0
  br i1 %slice_in_range_pos154711049, label %slice_loop_body1544, label %slice_loop_after1545

slice_loop_body1544:                              ; preds = %list_table_grow_after1516, %list_grow_after1571
  %storemerge1080611050 = phi i32 [ %slice_next1596, %list_grow_after1571 ], [ 0, %list_table_grow_after1516 ]
  %list_value_base_slot_base1551 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1552 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1551, i64 %17
  %list_value_base1553 = load ptr, ptr %list_value_base_slot1552, align 8
  %38 = zext nneg i32 %storemerge1080611050 to i64
  %list_value_ptr1554 = getelementptr inbounds nuw double, ptr %list_value_base1553, i64 %38
  %list_tag_base_slot_base1555 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1556 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1555, i64 %17
  %list_tag_base1557 = load ptr, ptr %list_tag_base_slot1556, align 8
  %list_tag_ptr1558 = getelementptr inbounds nuw i32, ptr %list_tag_base1557, i64 %38
  %list_value1559 = load double, ptr %list_value_ptr1554, align 8
  %list_tag1560 = load i32, ptr %list_tag_ptr1558, align 4
  %list_length_ptr_base1562 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1563 = getelementptr inbounds i32, ptr %list_length_ptr_base1562, i64 %37
  %list_len1564 = load i32, ptr %list_length_ptr1563, align 4
  %list_capacity_ptr_base1566 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1567 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1566, i64 %37
  %list_capacity1568 = load i32, ptr %list_capacity_ptr1567, align 4
  %list_needs_growth1569.not = icmp ult i32 %list_len1564, %list_capacity1568
  br i1 %list_needs_growth1569.not, label %list_grow_after1571, label %list_grow1570

slice_loop_after1545:                             ; preds = %list_grow_after1571, %list_table_grow_after1516
  %list_length_ptr_base1620 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1621 = getelementptr inbounds i32, ptr %list_length_ptr_base1620, i64 %37
  %list_len1622 = load i32, ptr %list_length_ptr1621, align 4
  %len_f641623 = uitofp i32 %list_len1622 to double
  %print_number_call1766 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f641623)
  %list_length_ptr_base1790 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1791 = getelementptr inbounds i32, ptr %list_length_ptr_base1790, i64 %37
  %list_len1792 = load i32, ptr %list_length_ptr1791, align 4
  %list_iter_len_f641793 = uitofp i32 %list_len1792 to double
  %iter_has_next_pos181211056.not = icmp eq i32 %list_len1792, 0
  br i1 %iter_has_next_pos181211056.not, label %b134, label %for120_yield.lr.ph

for120_yield.lr.ph:                               ; preds = %slice_loop_after1545
  %39 = sext i32 %list_id1511 to i64
  br label %for120_yield

list_grow1570:                                    ; preds = %slice_loop_body1544
  %list_capacity_doubled1572 = shl i32 %list_capacity1568, 1
  %list_required_capacity1573 = add i32 %list_len1564, 1
  %list_new_capacity1575 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1572, i32 %list_required_capacity1573)
  %list_value_bytes1576 = shl i32 %list_new_capacity1575, 3
  %list_tag_bytes1577 = shl i32 %list_new_capacity1575, 2
  %list_value_base_slot1579 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1551, i64 %37
  %list_tag_base_slot1581 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1555, i64 %37
  %old_list_values1582 = load ptr, ptr %list_value_base_slot1579, align 8
  %old_list_tags1583 = load ptr, ptr %list_tag_base_slot1581, align 8
  %new_list_values1584 = tail call ptr @realloc(ptr %old_list_values1582, i32 %list_value_bytes1576)
  %new_list_tags1585 = tail call ptr @realloc(ptr %old_list_tags1583, i32 %list_tag_bytes1577)
  store ptr %new_list_values1584, ptr %list_value_base_slot1579, align 8
  store ptr %new_list_tags1585, ptr %list_tag_base_slot1581, align 8
  store i32 %list_new_capacity1575, ptr %list_capacity_ptr1567, align 4
  br label %list_grow_after1571

list_grow_after1571:                              ; preds = %list_grow1570, %slice_loop_body1544
  %list_value_base_slot_base1587 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1588 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1587, i64 %37
  %list_value_base1589 = load ptr, ptr %list_value_base_slot1588, align 8
  %40 = sext i32 %list_len1564 to i64
  %list_value_ptr1590 = getelementptr inbounds double, ptr %list_value_base1589, i64 %40
  %list_tag_base_slot_base1591 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1592 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1591, i64 %37
  %list_tag_base1593 = load ptr, ptr %list_tag_base_slot1592, align 8
  %list_tag_ptr1594 = getelementptr inbounds i32, ptr %list_tag_base1593, i64 %40
  store double %list_value1559, ptr %list_value_ptr1590, align 8
  store i32 %list_tag1560, ptr %list_tag_ptr1594, align 4
  %list_len_inc1595 = add i32 %list_len1564, 1
  store i32 %list_len_inc1595, ptr %list_length_ptr1563, align 4
  %slice_next1596 = add nuw nsw i32 %storemerge1080611050, 1
  %slice_in_range_pos1547 = icmp slt i32 %slice_next1596, %clamped_end_hi1510
  br i1 %slice_in_range_pos1547, label %slice_loop_body1544, label %slice_loop_after1545

for120_yield:                                     ; preds = %for120_yield.lr.ph, %print_after1868
  %iter_next18151105511057 = phi double [ 0.000000e+00, %for120_yield.lr.ph ], [ %iter_next1815, %print_after1868 ]
  %iter_next1815 = fadd double %iter_next18151105511057, 1.000000e+00
  %list_iter_index1826 = fptoui double %iter_next18151105511057 to i32
  %list_value_base_slot_base1828 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1829 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1828, i64 %39
  %list_value_base1830 = load ptr, ptr %list_value_base_slot1829, align 8
  %41 = sext i32 %list_iter_index1826 to i64
  %list_value_ptr1831 = getelementptr inbounds double, ptr %list_value_base1830, i64 %41
  %list_tag_base_slot_base1832 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1833 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1832, i64 %39
  %list_tag_base1834 = load ptr, ptr %list_tag_base_slot1833, align 8
  %list_tag_ptr1835 = getelementptr inbounds i32, ptr %list_tag_base1834, i64 %41
  %list_value1836 = load double, ptr %list_value_ptr1831, align 8
  %list_tag1837 = load i32, ptr %list_tag_ptr1835, align 4
  switch i32 %list_tag1837, label %print_number1867 [
    i32 1, label %print_bool1862
    i32 5, label %print_list1864
    i32 7, label %print_tuple1865
    i32 6, label %print_dict1866
    i32 4, label %print_after1868
  ]

print_bool1862:                                   ; preds = %for120_yield
  %bool_true1878 = fcmp ueq double %list_value1836, 0.000000e+00
  br i1 %bool_true1878, label %print_false1880, label %print_true1879

print_list1864:                                   ; preds = %for120_yield
  %putchar10983 = tail call i32 @putchar(i32 91)
  %list_len_id1886 = fptoui double %list_value1836 to i32
  %list_length_ptr_base1887 = load ptr, ptr @pyib_list_lengths, align 8
  %42 = sext i32 %list_len_id1886 to i64
  %list_length_ptr1888 = getelementptr inbounds i32, ptr %list_length_ptr_base1887, i64 %42
  %list_len1889 = load i32, ptr %list_length_ptr1888, align 4
  %print_list_keep_going189511053.not = icmp eq i32 %list_len1889, 0
  br i1 %print_list_keep_going189511053.not, label %print_list_after1893, label %print_list_value1899.peel

print_list_value1899.peel:                        ; preds = %print_list1864
  %list_value_base_slot_base1902.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1903.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1902.peel, i64 %42
  %list_value_base1904.peel = load ptr, ptr %list_value_base_slot1903.peel, align 8
  %list_value1910.peel = load double, ptr %list_value_base1904.peel, align 8
  %print_inline_number_call1912.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1910.peel)
  %print_list_keep_going1895.peel.not = icmp eq i32 %list_len1889, 1
  br i1 %print_list_keep_going1895.peel.not, label %print_list_after1893, label %print_list_body1892

print_tuple1865:                                  ; preds = %for120_yield
  %putchar10979 = tail call i32 @putchar(i32 40)
  %list_len_id1917 = fptoui double %list_value1836 to i32
  %list_length_ptr_base1918 = load ptr, ptr @pyib_list_lengths, align 8
  %43 = sext i32 %list_len_id1917 to i64
  %list_length_ptr1919 = getelementptr inbounds i32, ptr %list_length_ptr_base1918, i64 %43
  %list_len1920 = load i32, ptr %list_length_ptr1919, align 4
  %cond11233 = icmp eq i32 %list_len1920, 0
  br i1 %cond11233, label %print_tuple_close1947, label %print_list_value1930.peel

print_list_value1930.peel:                        ; preds = %print_tuple1865
  %list_value_base_slot_base1933.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1934.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1933.peel, i64 %43
  %list_value_base1935.peel = load ptr, ptr %list_value_base_slot1934.peel, align 8
  %list_value1941.peel = load double, ptr %list_value_base1935.peel, align 8
  %print_inline_number_call1943.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1941.peel)
  %cond11234 = icmp eq i32 %list_len1920, 1
  br i1 %cond11234, label %print_tuple_single_comma1946, label %print_list_body1923

print_dict1866:                                   ; preds = %for120_yield
  %putchar10978 = tail call i32 @putchar(i32 123)
  unreachable

print_number1867:                                 ; preds = %for120_yield
  %print_number_call1994 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value1836)
  br label %print_after1868

print_after1868:                                  ; preds = %for120_yield, %print_number1867, %print_tuple_close1947, %print_list_after1893, %print_false1880, %print_true1879
  %iter_has_next_pos1812 = fcmp olt double %iter_next1815, %list_iter_len_f641793
  br i1 %iter_has_next_pos1812, label %for120_yield, label %b134

print_true1879:                                   ; preds = %print_bool1862
  %puts10987 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after1868

print_false1880:                                  ; preds = %print_bool1862
  %puts10986 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after1868

print_list_body1892:                              ; preds = %print_list_value1899.peel, %print_list_body1892
  %storemerge1098411054 = phi i32 [ %print_list_next1914, %print_list_body1892 ], [ 1, %print_list_value1899.peel ]
  %print_list_comma_call1900 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base1902 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1903 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1902, i64 %42
  %list_value_base1904 = load ptr, ptr %list_value_base_slot1903, align 8
  %44 = sext i32 %storemerge1098411054 to i64
  %list_value_ptr1905 = getelementptr inbounds double, ptr %list_value_base1904, i64 %44
  %list_value1910 = load double, ptr %list_value_ptr1905, align 8
  %print_inline_number_call1912 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1910)
  %print_list_next1914 = add nuw i32 %storemerge1098411054, 1
  %print_list_keep_going1895 = icmp ult i32 %print_list_next1914, %list_len1889
  br i1 %print_list_keep_going1895, label %print_list_body1892, label %print_list_after1893, !llvm.loop !5

print_list_after1893:                             ; preds = %print_list_body1892, %print_list_value1899.peel, %print_list1864
  %puts10985 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after1868

print_list_body1923:                              ; preds = %print_list_value1930.peel, %print_list_body1923
  %storemerge1098011052 = phi i32 [ %print_list_next1945, %print_list_body1923 ], [ 1, %print_list_value1930.peel ]
  %print_list_comma_call1931 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base1933 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1934 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1933, i64 %43
  %list_value_base1935 = load ptr, ptr %list_value_base_slot1934, align 8
  %45 = sext i32 %storemerge1098011052 to i64
  %list_value_ptr1936 = getelementptr inbounds double, ptr %list_value_base1935, i64 %45
  %list_value1941 = load double, ptr %list_value_ptr1936, align 8
  %print_inline_number_call1943 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1941)
  %print_list_next1945 = add nuw i32 %storemerge1098011052, 1
  %print_list_keep_going1926 = icmp ult i32 %print_list_next1945, %list_len1920
  br i1 %print_list_keep_going1926, label %print_list_body1923, label %print_tuple_close1947, !llvm.loop !6

print_tuple_single_comma1946:                     ; preds = %print_list_value1930.peel
  %putchar10981 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1947

print_tuple_close1947:                            ; preds = %print_list_body1923, %print_tuple1865, %print_tuple_single_comma1946
  %puts10982 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after1868

list_table_grow2090:                              ; preds = %b134
  %list_table_is_empty2092 = icmp eq i32 %list_table_capacity2088, 0
  %list_table_doubled2093 = shl i32 %list_table_capacity2088, 1
  %list_table_new_capacity2094 = select i1 %list_table_is_empty2092, i32 256, i32 %list_table_doubled2093
  %list_table_ptr_bytes2095 = shl i32 %list_table_new_capacity2094, 3
  %list_table_i32_bytes2096 = shl i32 %list_table_new_capacity2094, 2
  %list_table_old2097 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2098 = tail call ptr @realloc(ptr %list_table_old2097, i32 %list_table_ptr_bytes2095)
  store ptr %list_table_new2098, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2099 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2100 = tail call ptr @realloc(ptr %list_table_old2099, i32 %list_table_ptr_bytes2095)
  store ptr %list_table_new2100, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2101 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2102 = tail call ptr @realloc(ptr %list_table_old2101, i32 %list_table_i32_bytes2096)
  store ptr %list_table_new2102, ptr @pyib_list_lengths, align 8
  %list_table_old2103 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2104 = tail call ptr @realloc(ptr %list_table_old2103, i32 %list_table_i32_bytes2096)
  store ptr %list_table_new2104, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2094, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2091

list_table_grow_after2091:                        ; preds = %list_table_grow2090, %b134
  %list_length_ptr_base2105 = load ptr, ptr @pyib_list_lengths, align 8
  %46 = sext i32 %list_id2086 to i64
  %list_length_ptr2106 = getelementptr inbounds i32, ptr %list_length_ptr_base2105, i64 %46
  store i32 0, ptr %list_length_ptr2106, align 4
  %list_capacity_ptr_base2107 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2108 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2107, i64 %46
  store i32 8, ptr %list_capacity_ptr2108, align 4
  %list_values_alloc2109 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2110 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2111 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2112 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2111, i64 %46
  %list_tag_base_slot_base2113 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2114 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2113, i64 %46
  store ptr %list_values_alloc2109, ptr %list_value_base_slot2112, align 8
  store ptr %list_tags_alloc2110, ptr %list_tag_base_slot2114, align 8
  %slice_in_range_pos212211059 = icmp sgt i32 %list_len2056, 2
  br i1 %slice_in_range_pos212211059, label %slice_loop_body2119, label %slice_loop_after2120

slice_loop_body2119:                              ; preds = %list_table_grow_after2091, %list_grow_after2146
  %storemerge1080711060 = phi i32 [ %slice_next2171, %list_grow_after2146 ], [ 2, %list_table_grow_after2091 ]
  %list_value_base_slot_base2126 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2127 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2126, i64 %17
  %list_value_base2128 = load ptr, ptr %list_value_base_slot2127, align 8
  %47 = zext nneg i32 %storemerge1080711060 to i64
  %list_value_ptr2129 = getelementptr inbounds nuw double, ptr %list_value_base2128, i64 %47
  %list_tag_base_slot_base2130 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2131 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2130, i64 %17
  %list_tag_base2132 = load ptr, ptr %list_tag_base_slot2131, align 8
  %list_tag_ptr2133 = getelementptr inbounds nuw i32, ptr %list_tag_base2132, i64 %47
  %list_value2134 = load double, ptr %list_value_ptr2129, align 8
  %list_tag2135 = load i32, ptr %list_tag_ptr2133, align 4
  %list_length_ptr_base2137 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2138 = getelementptr inbounds i32, ptr %list_length_ptr_base2137, i64 %46
  %list_len2139 = load i32, ptr %list_length_ptr2138, align 4
  %list_capacity_ptr_base2141 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2142 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2141, i64 %46
  %list_capacity2143 = load i32, ptr %list_capacity_ptr2142, align 4
  %list_needs_growth2144.not = icmp ult i32 %list_len2139, %list_capacity2143
  br i1 %list_needs_growth2144.not, label %list_grow_after2146, label %list_grow2145

slice_loop_after2120:                             ; preds = %list_grow_after2146, %list_table_grow_after2091
  %list_length_ptr_base2195 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2196 = getelementptr inbounds i32, ptr %list_length_ptr_base2195, i64 %46
  %list_len2197 = load i32, ptr %list_length_ptr2196, align 4
  %len_f642198 = uitofp i32 %list_len2197 to double
  %print_number_call2341 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f642198)
  %list_length_ptr_base2365 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2366 = getelementptr inbounds i32, ptr %list_length_ptr_base2365, i64 %46
  %list_len2367 = load i32, ptr %list_length_ptr2366, align 4
  %list_iter_len_f642368 = uitofp i32 %list_len2367 to double
  %iter_has_next_pos238711066.not = icmp eq i32 %list_len2367, 0
  br i1 %iter_has_next_pos238711066.not, label %b176, label %for162_yield.lr.ph

for162_yield.lr.ph:                               ; preds = %slice_loop_after2120
  %48 = sext i32 %list_id2086 to i64
  br label %for162_yield

list_grow2145:                                    ; preds = %slice_loop_body2119
  %list_capacity_doubled2147 = shl i32 %list_capacity2143, 1
  %list_required_capacity2148 = add i32 %list_len2139, 1
  %list_new_capacity2150 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2147, i32 %list_required_capacity2148)
  %list_value_bytes2151 = shl i32 %list_new_capacity2150, 3
  %list_tag_bytes2152 = shl i32 %list_new_capacity2150, 2
  %list_value_base_slot2154 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2126, i64 %46
  %list_tag_base_slot2156 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2130, i64 %46
  %old_list_values2157 = load ptr, ptr %list_value_base_slot2154, align 8
  %old_list_tags2158 = load ptr, ptr %list_tag_base_slot2156, align 8
  %new_list_values2159 = tail call ptr @realloc(ptr %old_list_values2157, i32 %list_value_bytes2151)
  %new_list_tags2160 = tail call ptr @realloc(ptr %old_list_tags2158, i32 %list_tag_bytes2152)
  store ptr %new_list_values2159, ptr %list_value_base_slot2154, align 8
  store ptr %new_list_tags2160, ptr %list_tag_base_slot2156, align 8
  store i32 %list_new_capacity2150, ptr %list_capacity_ptr2142, align 4
  br label %list_grow_after2146

list_grow_after2146:                              ; preds = %list_grow2145, %slice_loop_body2119
  %list_value_base_slot_base2162 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2163 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2162, i64 %46
  %list_value_base2164 = load ptr, ptr %list_value_base_slot2163, align 8
  %49 = sext i32 %list_len2139 to i64
  %list_value_ptr2165 = getelementptr inbounds double, ptr %list_value_base2164, i64 %49
  %list_tag_base_slot_base2166 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2167 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2166, i64 %46
  %list_tag_base2168 = load ptr, ptr %list_tag_base_slot2167, align 8
  %list_tag_ptr2169 = getelementptr inbounds i32, ptr %list_tag_base2168, i64 %49
  store double %list_value2134, ptr %list_value_ptr2165, align 8
  store i32 %list_tag2135, ptr %list_tag_ptr2169, align 4
  %list_len_inc2170 = add i32 %list_len2139, 1
  store i32 %list_len_inc2170, ptr %list_length_ptr2138, align 4
  %slice_next2171 = add nuw nsw i32 %storemerge1080711060, 1
  %slice_in_range_pos2122 = icmp slt i32 %slice_next2171, %clamped_end_hi2085
  br i1 %slice_in_range_pos2122, label %slice_loop_body2119, label %slice_loop_after2120

for162_yield:                                     ; preds = %for162_yield.lr.ph, %print_after2443
  %iter_next23901106511067 = phi double [ 0.000000e+00, %for162_yield.lr.ph ], [ %iter_next2390, %print_after2443 ]
  %iter_next2390 = fadd double %iter_next23901106511067, 1.000000e+00
  %list_iter_index2401 = fptoui double %iter_next23901106511067 to i32
  %list_value_base_slot_base2403 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2404 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2403, i64 %48
  %list_value_base2405 = load ptr, ptr %list_value_base_slot2404, align 8
  %50 = sext i32 %list_iter_index2401 to i64
  %list_value_ptr2406 = getelementptr inbounds double, ptr %list_value_base2405, i64 %50
  %list_tag_base_slot_base2407 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2408 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2407, i64 %48
  %list_tag_base2409 = load ptr, ptr %list_tag_base_slot2408, align 8
  %list_tag_ptr2410 = getelementptr inbounds i32, ptr %list_tag_base2409, i64 %50
  %list_value2411 = load double, ptr %list_value_ptr2406, align 8
  %list_tag2412 = load i32, ptr %list_tag_ptr2410, align 4
  switch i32 %list_tag2412, label %print_number2442 [
    i32 1, label %print_bool2437
    i32 5, label %print_list2439
    i32 7, label %print_tuple2440
    i32 6, label %print_dict2441
    i32 4, label %print_after2443
  ]

print_bool2437:                                   ; preds = %for162_yield
  %bool_true2453 = fcmp ueq double %list_value2411, 0.000000e+00
  br i1 %bool_true2453, label %print_false2455, label %print_true2454

print_list2439:                                   ; preds = %for162_yield
  %putchar10971 = tail call i32 @putchar(i32 91)
  %list_len_id2461 = fptoui double %list_value2411 to i32
  %list_length_ptr_base2462 = load ptr, ptr @pyib_list_lengths, align 8
  %51 = sext i32 %list_len_id2461 to i64
  %list_length_ptr2463 = getelementptr inbounds i32, ptr %list_length_ptr_base2462, i64 %51
  %list_len2464 = load i32, ptr %list_length_ptr2463, align 4
  %print_list_keep_going247011063.not = icmp eq i32 %list_len2464, 0
  br i1 %print_list_keep_going247011063.not, label %print_list_after2468, label %print_list_value2474.peel

print_list_value2474.peel:                        ; preds = %print_list2439
  %list_value_base_slot_base2477.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2478.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2477.peel, i64 %51
  %list_value_base2479.peel = load ptr, ptr %list_value_base_slot2478.peel, align 8
  %list_value2485.peel = load double, ptr %list_value_base2479.peel, align 8
  %print_inline_number_call2487.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2485.peel)
  %print_list_keep_going2470.peel.not = icmp eq i32 %list_len2464, 1
  br i1 %print_list_keep_going2470.peel.not, label %print_list_after2468, label %print_list_body2467

print_tuple2440:                                  ; preds = %for162_yield
  %putchar10967 = tail call i32 @putchar(i32 40)
  %list_len_id2492 = fptoui double %list_value2411 to i32
  %list_length_ptr_base2493 = load ptr, ptr @pyib_list_lengths, align 8
  %52 = sext i32 %list_len_id2492 to i64
  %list_length_ptr2494 = getelementptr inbounds i32, ptr %list_length_ptr_base2493, i64 %52
  %list_len2495 = load i32, ptr %list_length_ptr2494, align 4
  %cond11235 = icmp eq i32 %list_len2495, 0
  br i1 %cond11235, label %print_tuple_close2522, label %print_list_value2505.peel

print_list_value2505.peel:                        ; preds = %print_tuple2440
  %list_value_base_slot_base2508.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2509.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2508.peel, i64 %52
  %list_value_base2510.peel = load ptr, ptr %list_value_base_slot2509.peel, align 8
  %list_value2516.peel = load double, ptr %list_value_base2510.peel, align 8
  %print_inline_number_call2518.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2516.peel)
  %cond11236 = icmp eq i32 %list_len2495, 1
  br i1 %cond11236, label %print_tuple_single_comma2521, label %print_list_body2498

print_dict2441:                                   ; preds = %for162_yield
  %putchar10966 = tail call i32 @putchar(i32 123)
  unreachable

print_number2442:                                 ; preds = %for162_yield
  %print_number_call2569 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value2411)
  br label %print_after2443

print_after2443:                                  ; preds = %for162_yield, %print_number2442, %print_tuple_close2522, %print_list_after2468, %print_false2455, %print_true2454
  %iter_has_next_pos2387 = fcmp olt double %iter_next2390, %list_iter_len_f642368
  br i1 %iter_has_next_pos2387, label %for162_yield, label %b176

print_true2454:                                   ; preds = %print_bool2437
  %puts10975 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after2443

print_false2455:                                  ; preds = %print_bool2437
  %puts10974 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after2443

print_list_body2467:                              ; preds = %print_list_value2474.peel, %print_list_body2467
  %storemerge1097211064 = phi i32 [ %print_list_next2489, %print_list_body2467 ], [ 1, %print_list_value2474.peel ]
  %print_list_comma_call2475 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base2477 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2478 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2477, i64 %51
  %list_value_base2479 = load ptr, ptr %list_value_base_slot2478, align 8
  %53 = sext i32 %storemerge1097211064 to i64
  %list_value_ptr2480 = getelementptr inbounds double, ptr %list_value_base2479, i64 %53
  %list_value2485 = load double, ptr %list_value_ptr2480, align 8
  %print_inline_number_call2487 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2485)
  %print_list_next2489 = add nuw i32 %storemerge1097211064, 1
  %print_list_keep_going2470 = icmp ult i32 %print_list_next2489, %list_len2464
  br i1 %print_list_keep_going2470, label %print_list_body2467, label %print_list_after2468, !llvm.loop !7

print_list_after2468:                             ; preds = %print_list_body2467, %print_list_value2474.peel, %print_list2439
  %puts10973 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after2443

print_list_body2498:                              ; preds = %print_list_value2505.peel, %print_list_body2498
  %storemerge1096811062 = phi i32 [ %print_list_next2520, %print_list_body2498 ], [ 1, %print_list_value2505.peel ]
  %print_list_comma_call2506 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base2508 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2509 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2508, i64 %52
  %list_value_base2510 = load ptr, ptr %list_value_base_slot2509, align 8
  %54 = sext i32 %storemerge1096811062 to i64
  %list_value_ptr2511 = getelementptr inbounds double, ptr %list_value_base2510, i64 %54
  %list_value2516 = load double, ptr %list_value_ptr2511, align 8
  %print_inline_number_call2518 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2516)
  %print_list_next2520 = add nuw i32 %storemerge1096811062, 1
  %print_list_keep_going2501 = icmp ult i32 %print_list_next2520, %list_len2495
  br i1 %print_list_keep_going2501, label %print_list_body2498, label %print_tuple_close2522, !llvm.loop !8

print_tuple_single_comma2521:                     ; preds = %print_list_value2505.peel
  %putchar10969 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2522

print_tuple_close2522:                            ; preds = %print_list_body2498, %print_tuple2440, %print_tuple_single_comma2521
  %puts10970 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after2443

list_table_grow2675:                              ; preds = %b176
  %list_table_is_empty2677 = icmp eq i32 %list_table_capacity2673, 0
  %list_table_doubled2678 = shl i32 %list_table_capacity2673, 1
  %list_table_new_capacity2679 = select i1 %list_table_is_empty2677, i32 256, i32 %list_table_doubled2678
  %list_table_ptr_bytes2680 = shl i32 %list_table_new_capacity2679, 3
  %list_table_i32_bytes2681 = shl i32 %list_table_new_capacity2679, 2
  %list_table_old2682 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2683 = tail call ptr @realloc(ptr %list_table_old2682, i32 %list_table_ptr_bytes2680)
  store ptr %list_table_new2683, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2684 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2685 = tail call ptr @realloc(ptr %list_table_old2684, i32 %list_table_ptr_bytes2680)
  store ptr %list_table_new2685, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2686 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2687 = tail call ptr @realloc(ptr %list_table_old2686, i32 %list_table_i32_bytes2681)
  store ptr %list_table_new2687, ptr @pyib_list_lengths, align 8
  %list_table_old2688 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2689 = tail call ptr @realloc(ptr %list_table_old2688, i32 %list_table_i32_bytes2681)
  store ptr %list_table_new2689, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2679, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2676

list_table_grow_after2676:                        ; preds = %list_table_grow2675, %b176
  %list_length_ptr_base2690 = load ptr, ptr @pyib_list_lengths, align 8
  %55 = sext i32 %list_id2671 to i64
  %list_length_ptr2691 = getelementptr inbounds i32, ptr %list_length_ptr_base2690, i64 %55
  store i32 0, ptr %list_length_ptr2691, align 4
  %list_capacity_ptr_base2692 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2693 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2692, i64 %55
  store i32 8, ptr %list_capacity_ptr2693, align 4
  %list_values_alloc2694 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2695 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2696 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2697 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2696, i64 %55
  %list_tag_base_slot_base2698 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2699 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2698, i64 %55
  store ptr %list_values_alloc2694, ptr %list_value_base_slot2697, align 8
  store ptr %list_tags_alloc2695, ptr %list_tag_base_slot2699, align 8
  %slice_in_range_pos270711069 = icmp sgt i32 %list_len2641, 1
  br i1 %slice_in_range_pos270711069, label %slice_loop_body2704, label %slice_loop_after2705

slice_loop_body2704:                              ; preds = %list_table_grow_after2676, %list_grow_after2731
  %storemerge1080811070 = phi i32 [ %slice_next2756, %list_grow_after2731 ], [ 1, %list_table_grow_after2676 ]
  %list_value_base_slot_base2711 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2712 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2711, i64 %17
  %list_value_base2713 = load ptr, ptr %list_value_base_slot2712, align 8
  %56 = zext nneg i32 %storemerge1080811070 to i64
  %list_value_ptr2714 = getelementptr inbounds nuw double, ptr %list_value_base2713, i64 %56
  %list_tag_base_slot_base2715 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2716 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2715, i64 %17
  %list_tag_base2717 = load ptr, ptr %list_tag_base_slot2716, align 8
  %list_tag_ptr2718 = getelementptr inbounds nuw i32, ptr %list_tag_base2717, i64 %56
  %list_value2719 = load double, ptr %list_value_ptr2714, align 8
  %list_tag2720 = load i32, ptr %list_tag_ptr2718, align 4
  %list_length_ptr_base2722 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2723 = getelementptr inbounds i32, ptr %list_length_ptr_base2722, i64 %55
  %list_len2724 = load i32, ptr %list_length_ptr2723, align 4
  %list_capacity_ptr_base2726 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2727 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2726, i64 %55
  %list_capacity2728 = load i32, ptr %list_capacity_ptr2727, align 4
  %list_needs_growth2729.not = icmp ult i32 %list_len2724, %list_capacity2728
  br i1 %list_needs_growth2729.not, label %list_grow_after2731, label %list_grow2730

slice_loop_after2705:                             ; preds = %list_grow_after2731, %list_table_grow_after2676
  %list_length_ptr_base2780 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2781 = getelementptr inbounds i32, ptr %list_length_ptr_base2780, i64 %55
  %list_len2782 = load i32, ptr %list_length_ptr2781, align 4
  %len_f642783 = uitofp i32 %list_len2782 to double
  %print_number_call2926 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f642783)
  %list_length_ptr_base2950 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2951 = getelementptr inbounds i32, ptr %list_length_ptr_base2950, i64 %55
  %list_len2952 = load i32, ptr %list_length_ptr2951, align 4
  %list_iter_len_f642953 = uitofp i32 %list_len2952 to double
  %iter_has_next_pos297211076.not = icmp eq i32 %list_len2952, 0
  br i1 %iter_has_next_pos297211076.not, label %b220, label %for206_yield.lr.ph

for206_yield.lr.ph:                               ; preds = %slice_loop_after2705
  %57 = sext i32 %list_id2671 to i64
  br label %for206_yield

list_grow2730:                                    ; preds = %slice_loop_body2704
  %list_capacity_doubled2732 = shl i32 %list_capacity2728, 1
  %list_required_capacity2733 = add i32 %list_len2724, 1
  %list_new_capacity2735 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2732, i32 %list_required_capacity2733)
  %list_value_bytes2736 = shl i32 %list_new_capacity2735, 3
  %list_tag_bytes2737 = shl i32 %list_new_capacity2735, 2
  %list_value_base_slot2739 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2711, i64 %55
  %list_tag_base_slot2741 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2715, i64 %55
  %old_list_values2742 = load ptr, ptr %list_value_base_slot2739, align 8
  %old_list_tags2743 = load ptr, ptr %list_tag_base_slot2741, align 8
  %new_list_values2744 = tail call ptr @realloc(ptr %old_list_values2742, i32 %list_value_bytes2736)
  %new_list_tags2745 = tail call ptr @realloc(ptr %old_list_tags2743, i32 %list_tag_bytes2737)
  store ptr %new_list_values2744, ptr %list_value_base_slot2739, align 8
  store ptr %new_list_tags2745, ptr %list_tag_base_slot2741, align 8
  store i32 %list_new_capacity2735, ptr %list_capacity_ptr2727, align 4
  br label %list_grow_after2731

list_grow_after2731:                              ; preds = %list_grow2730, %slice_loop_body2704
  %list_value_base_slot_base2747 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2748 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2747, i64 %55
  %list_value_base2749 = load ptr, ptr %list_value_base_slot2748, align 8
  %58 = sext i32 %list_len2724 to i64
  %list_value_ptr2750 = getelementptr inbounds double, ptr %list_value_base2749, i64 %58
  %list_tag_base_slot_base2751 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2752 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2751, i64 %55
  %list_tag_base2753 = load ptr, ptr %list_tag_base_slot2752, align 8
  %list_tag_ptr2754 = getelementptr inbounds i32, ptr %list_tag_base2753, i64 %58
  store double %list_value2719, ptr %list_value_ptr2750, align 8
  store i32 %list_tag2720, ptr %list_tag_ptr2754, align 4
  %list_len_inc2755 = add i32 %list_len2724, 1
  store i32 %list_len_inc2755, ptr %list_length_ptr2723, align 4
  %slice_next2756 = add nuw nsw i32 %storemerge1080811070, 2
  %slice_in_range_pos2707 = icmp slt i32 %slice_next2756, %clamped_end_hi2670
  br i1 %slice_in_range_pos2707, label %slice_loop_body2704, label %slice_loop_after2705

for206_yield:                                     ; preds = %for206_yield.lr.ph, %print_after3028
  %iter_next29751107511077 = phi double [ 0.000000e+00, %for206_yield.lr.ph ], [ %iter_next2975, %print_after3028 ]
  %iter_next2975 = fadd double %iter_next29751107511077, 1.000000e+00
  %list_iter_index2986 = fptoui double %iter_next29751107511077 to i32
  %list_value_base_slot_base2988 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2989 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2988, i64 %57
  %list_value_base2990 = load ptr, ptr %list_value_base_slot2989, align 8
  %59 = sext i32 %list_iter_index2986 to i64
  %list_value_ptr2991 = getelementptr inbounds double, ptr %list_value_base2990, i64 %59
  %list_tag_base_slot_base2992 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2993 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2992, i64 %57
  %list_tag_base2994 = load ptr, ptr %list_tag_base_slot2993, align 8
  %list_tag_ptr2995 = getelementptr inbounds i32, ptr %list_tag_base2994, i64 %59
  %list_value2996 = load double, ptr %list_value_ptr2991, align 8
  %list_tag2997 = load i32, ptr %list_tag_ptr2995, align 4
  switch i32 %list_tag2997, label %print_number3027 [
    i32 1, label %print_bool3022
    i32 5, label %print_list3024
    i32 7, label %print_tuple3025
    i32 6, label %print_dict3026
    i32 4, label %print_after3028
  ]

print_bool3022:                                   ; preds = %for206_yield
  %bool_true3038 = fcmp ueq double %list_value2996, 0.000000e+00
  br i1 %bool_true3038, label %print_false3040, label %print_true3039

print_list3024:                                   ; preds = %for206_yield
  %putchar10959 = tail call i32 @putchar(i32 91)
  %list_len_id3046 = fptoui double %list_value2996 to i32
  %list_length_ptr_base3047 = load ptr, ptr @pyib_list_lengths, align 8
  %60 = sext i32 %list_len_id3046 to i64
  %list_length_ptr3048 = getelementptr inbounds i32, ptr %list_length_ptr_base3047, i64 %60
  %list_len3049 = load i32, ptr %list_length_ptr3048, align 4
  %print_list_keep_going305511073.not = icmp eq i32 %list_len3049, 0
  br i1 %print_list_keep_going305511073.not, label %print_list_after3053, label %print_list_value3059.peel

print_list_value3059.peel:                        ; preds = %print_list3024
  %list_value_base_slot_base3062.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3063.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3062.peel, i64 %60
  %list_value_base3064.peel = load ptr, ptr %list_value_base_slot3063.peel, align 8
  %list_value3070.peel = load double, ptr %list_value_base3064.peel, align 8
  %print_inline_number_call3072.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3070.peel)
  %print_list_keep_going3055.peel.not = icmp eq i32 %list_len3049, 1
  br i1 %print_list_keep_going3055.peel.not, label %print_list_after3053, label %print_list_body3052

print_tuple3025:                                  ; preds = %for206_yield
  %putchar10955 = tail call i32 @putchar(i32 40)
  %list_len_id3077 = fptoui double %list_value2996 to i32
  %list_length_ptr_base3078 = load ptr, ptr @pyib_list_lengths, align 8
  %61 = sext i32 %list_len_id3077 to i64
  %list_length_ptr3079 = getelementptr inbounds i32, ptr %list_length_ptr_base3078, i64 %61
  %list_len3080 = load i32, ptr %list_length_ptr3079, align 4
  %cond11237 = icmp eq i32 %list_len3080, 0
  br i1 %cond11237, label %print_tuple_close3107, label %print_list_value3090.peel

print_list_value3090.peel:                        ; preds = %print_tuple3025
  %list_value_base_slot_base3093.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3094.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3093.peel, i64 %61
  %list_value_base3095.peel = load ptr, ptr %list_value_base_slot3094.peel, align 8
  %list_value3101.peel = load double, ptr %list_value_base3095.peel, align 8
  %print_inline_number_call3103.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3101.peel)
  %cond11238 = icmp eq i32 %list_len3080, 1
  br i1 %cond11238, label %print_tuple_single_comma3106, label %print_list_body3083

print_dict3026:                                   ; preds = %for206_yield
  %putchar10954 = tail call i32 @putchar(i32 123)
  unreachable

print_number3027:                                 ; preds = %for206_yield
  %print_number_call3154 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value2996)
  br label %print_after3028

print_after3028:                                  ; preds = %for206_yield, %print_number3027, %print_tuple_close3107, %print_list_after3053, %print_false3040, %print_true3039
  %iter_has_next_pos2972 = fcmp olt double %iter_next2975, %list_iter_len_f642953
  br i1 %iter_has_next_pos2972, label %for206_yield, label %b220

print_true3039:                                   ; preds = %print_bool3022
  %puts10963 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after3028

print_false3040:                                  ; preds = %print_bool3022
  %puts10962 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after3028

print_list_body3052:                              ; preds = %print_list_value3059.peel, %print_list_body3052
  %storemerge1096011074 = phi i32 [ %print_list_next3074, %print_list_body3052 ], [ 1, %print_list_value3059.peel ]
  %print_list_comma_call3060 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base3062 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3063 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3062, i64 %60
  %list_value_base3064 = load ptr, ptr %list_value_base_slot3063, align 8
  %62 = sext i32 %storemerge1096011074 to i64
  %list_value_ptr3065 = getelementptr inbounds double, ptr %list_value_base3064, i64 %62
  %list_value3070 = load double, ptr %list_value_ptr3065, align 8
  %print_inline_number_call3072 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3070)
  %print_list_next3074 = add nuw i32 %storemerge1096011074, 1
  %print_list_keep_going3055 = icmp ult i32 %print_list_next3074, %list_len3049
  br i1 %print_list_keep_going3055, label %print_list_body3052, label %print_list_after3053, !llvm.loop !9

print_list_after3053:                             ; preds = %print_list_body3052, %print_list_value3059.peel, %print_list3024
  %puts10961 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after3028

print_list_body3083:                              ; preds = %print_list_value3090.peel, %print_list_body3083
  %storemerge1095611072 = phi i32 [ %print_list_next3105, %print_list_body3083 ], [ 1, %print_list_value3090.peel ]
  %print_list_comma_call3091 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base3093 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3094 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3093, i64 %61
  %list_value_base3095 = load ptr, ptr %list_value_base_slot3094, align 8
  %63 = sext i32 %storemerge1095611072 to i64
  %list_value_ptr3096 = getelementptr inbounds double, ptr %list_value_base3095, i64 %63
  %list_value3101 = load double, ptr %list_value_ptr3096, align 8
  %print_inline_number_call3103 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3101)
  %print_list_next3105 = add nuw i32 %storemerge1095611072, 1
  %print_list_keep_going3086 = icmp ult i32 %print_list_next3105, %list_len3080
  br i1 %print_list_keep_going3086, label %print_list_body3083, label %print_tuple_close3107, !llvm.loop !10

print_tuple_single_comma3106:                     ; preds = %print_list_value3090.peel
  %putchar10957 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3107

print_tuple_close3107:                            ; preds = %print_list_body3083, %print_tuple3025, %print_tuple_single_comma3106
  %puts10958 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after3028

list_table_grow3260:                              ; preds = %b220
  %list_table_is_empty3262 = icmp eq i32 %list_table_capacity3258, 0
  %list_table_doubled3263 = shl i32 %list_table_capacity3258, 1
  %list_table_new_capacity3264 = select i1 %list_table_is_empty3262, i32 256, i32 %list_table_doubled3263
  %list_table_ptr_bytes3265 = shl i32 %list_table_new_capacity3264, 3
  %list_table_i32_bytes3266 = shl i32 %list_table_new_capacity3264, 2
  %list_table_old3267 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3268 = tail call ptr @realloc(ptr %list_table_old3267, i32 %list_table_ptr_bytes3265)
  store ptr %list_table_new3268, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3269 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3270 = tail call ptr @realloc(ptr %list_table_old3269, i32 %list_table_ptr_bytes3265)
  store ptr %list_table_new3270, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3271 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3272 = tail call ptr @realloc(ptr %list_table_old3271, i32 %list_table_i32_bytes3266)
  store ptr %list_table_new3272, ptr @pyib_list_lengths, align 8
  %list_table_old3273 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3274 = tail call ptr @realloc(ptr %list_table_old3273, i32 %list_table_i32_bytes3266)
  store ptr %list_table_new3274, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3264, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3261

list_table_grow_after3261:                        ; preds = %list_table_grow3260, %b220
  %list_length_ptr_base3275 = load ptr, ptr @pyib_list_lengths, align 8
  %64 = sext i32 %list_id3256 to i64
  %list_length_ptr3276 = getelementptr inbounds i32, ptr %list_length_ptr_base3275, i64 %64
  store i32 0, ptr %list_length_ptr3276, align 4
  %list_capacity_ptr_base3277 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3278 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3277, i64 %64
  store i32 8, ptr %list_capacity_ptr3278, align 4
  %list_values_alloc3279 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3280 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3281 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3282 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3281, i64 %64
  %list_tag_base_slot_base3283 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3284 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3283, i64 %64
  store ptr %list_values_alloc3279, ptr %list_value_base_slot3282, align 8
  store ptr %list_tags_alloc3280, ptr %list_tag_base_slot3284, align 8
  %slice_in_range_pos329211079 = icmp sgt i32 %list_len3226, 0
  br i1 %slice_in_range_pos329211079, label %slice_loop_body3289, label %slice_loop_after3290

slice_loop_body3289:                              ; preds = %list_table_grow_after3261, %list_grow_after3316
  %storemerge1080911080 = phi i32 [ %slice_next3341, %list_grow_after3316 ], [ 0, %list_table_grow_after3261 ]
  %list_value_base_slot_base3296 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3297 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3296, i64 %17
  %list_value_base3298 = load ptr, ptr %list_value_base_slot3297, align 8
  %65 = sext i32 %storemerge1080911080 to i64
  %list_value_ptr3299 = getelementptr inbounds double, ptr %list_value_base3298, i64 %65
  %list_tag_base_slot_base3300 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3301 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3300, i64 %17
  %list_tag_base3302 = load ptr, ptr %list_tag_base_slot3301, align 8
  %list_tag_ptr3303 = getelementptr inbounds i32, ptr %list_tag_base3302, i64 %65
  %list_value3304 = load double, ptr %list_value_ptr3299, align 8
  %list_tag3305 = load i32, ptr %list_tag_ptr3303, align 4
  %list_length_ptr_base3307 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3308 = getelementptr inbounds i32, ptr %list_length_ptr_base3307, i64 %64
  %list_len3309 = load i32, ptr %list_length_ptr3308, align 4
  %list_capacity_ptr_base3311 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3312 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3311, i64 %64
  %list_capacity3313 = load i32, ptr %list_capacity_ptr3312, align 4
  %list_needs_growth3314.not = icmp ult i32 %list_len3309, %list_capacity3313
  br i1 %list_needs_growth3314.not, label %list_grow_after3316, label %list_grow3315

slice_loop_after3290:                             ; preds = %list_grow_after3316, %list_table_grow_after3261
  %list_length_ptr_base3365 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3366 = getelementptr inbounds i32, ptr %list_length_ptr_base3365, i64 %64
  %list_len3367 = load i32, ptr %list_length_ptr3366, align 4
  %len_f643368 = uitofp i32 %list_len3367 to double
  %print_number_call3511 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f643368)
  %list_length_ptr_base3535 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3536 = getelementptr inbounds i32, ptr %list_length_ptr_base3535, i64 %64
  %list_len3537 = load i32, ptr %list_length_ptr3536, align 4
  %list_iter_len_f643538 = uitofp i32 %list_len3537 to double
  %iter_has_next_pos355711086.not = icmp eq i32 %list_len3537, 0
  br i1 %iter_has_next_pos355711086.not, label %b264, label %for250_yield.lr.ph

for250_yield.lr.ph:                               ; preds = %slice_loop_after3290
  %66 = sext i32 %list_id3256 to i64
  br label %for250_yield

list_grow3315:                                    ; preds = %slice_loop_body3289
  %list_capacity_doubled3317 = shl i32 %list_capacity3313, 1
  %list_required_capacity3318 = add i32 %list_len3309, 1
  %list_new_capacity3320 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3317, i32 %list_required_capacity3318)
  %list_value_bytes3321 = shl i32 %list_new_capacity3320, 3
  %list_tag_bytes3322 = shl i32 %list_new_capacity3320, 2
  %list_value_base_slot3324 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3296, i64 %64
  %list_tag_base_slot3326 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3300, i64 %64
  %old_list_values3327 = load ptr, ptr %list_value_base_slot3324, align 8
  %old_list_tags3328 = load ptr, ptr %list_tag_base_slot3326, align 8
  %new_list_values3329 = tail call ptr @realloc(ptr %old_list_values3327, i32 %list_value_bytes3321)
  %new_list_tags3330 = tail call ptr @realloc(ptr %old_list_tags3328, i32 %list_tag_bytes3322)
  store ptr %new_list_values3329, ptr %list_value_base_slot3324, align 8
  store ptr %new_list_tags3330, ptr %list_tag_base_slot3326, align 8
  store i32 %list_new_capacity3320, ptr %list_capacity_ptr3312, align 4
  br label %list_grow_after3316

list_grow_after3316:                              ; preds = %list_grow3315, %slice_loop_body3289
  %list_value_base_slot_base3332 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3333 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3332, i64 %64
  %list_value_base3334 = load ptr, ptr %list_value_base_slot3333, align 8
  %67 = sext i32 %list_len3309 to i64
  %list_value_ptr3335 = getelementptr inbounds double, ptr %list_value_base3334, i64 %67
  %list_tag_base_slot_base3336 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3337 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3336, i64 %64
  %list_tag_base3338 = load ptr, ptr %list_tag_base_slot3337, align 8
  %list_tag_ptr3339 = getelementptr inbounds i32, ptr %list_tag_base3338, i64 %67
  store double %list_value3304, ptr %list_value_ptr3335, align 8
  store i32 %list_tag3305, ptr %list_tag_ptr3339, align 4
  %list_len_inc3340 = add i32 %list_len3309, 1
  store i32 %list_len_inc3340, ptr %list_length_ptr3308, align 4
  %slice_next3341 = add i32 %storemerge1080911080, 3
  %slice_in_range_pos3292 = icmp slt i32 %slice_next3341, %list_len3226
  br i1 %slice_in_range_pos3292, label %slice_loop_body3289, label %slice_loop_after3290

for250_yield:                                     ; preds = %for250_yield.lr.ph, %print_after3613
  %iter_next35601108511087 = phi double [ 0.000000e+00, %for250_yield.lr.ph ], [ %iter_next3560, %print_after3613 ]
  %iter_next3560 = fadd double %iter_next35601108511087, 1.000000e+00
  %list_iter_index3571 = fptoui double %iter_next35601108511087 to i32
  %list_value_base_slot_base3573 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3574 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3573, i64 %66
  %list_value_base3575 = load ptr, ptr %list_value_base_slot3574, align 8
  %68 = sext i32 %list_iter_index3571 to i64
  %list_value_ptr3576 = getelementptr inbounds double, ptr %list_value_base3575, i64 %68
  %list_tag_base_slot_base3577 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3578 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3577, i64 %66
  %list_tag_base3579 = load ptr, ptr %list_tag_base_slot3578, align 8
  %list_tag_ptr3580 = getelementptr inbounds i32, ptr %list_tag_base3579, i64 %68
  %list_value3581 = load double, ptr %list_value_ptr3576, align 8
  %list_tag3582 = load i32, ptr %list_tag_ptr3580, align 4
  switch i32 %list_tag3582, label %print_number3612 [
    i32 1, label %print_bool3607
    i32 5, label %print_list3609
    i32 7, label %print_tuple3610
    i32 6, label %print_dict3611
    i32 4, label %print_after3613
  ]

print_bool3607:                                   ; preds = %for250_yield
  %bool_true3623 = fcmp ueq double %list_value3581, 0.000000e+00
  br i1 %bool_true3623, label %print_false3625, label %print_true3624

print_list3609:                                   ; preds = %for250_yield
  %putchar10947 = tail call i32 @putchar(i32 91)
  %list_len_id3631 = fptoui double %list_value3581 to i32
  %list_length_ptr_base3632 = load ptr, ptr @pyib_list_lengths, align 8
  %69 = sext i32 %list_len_id3631 to i64
  %list_length_ptr3633 = getelementptr inbounds i32, ptr %list_length_ptr_base3632, i64 %69
  %list_len3634 = load i32, ptr %list_length_ptr3633, align 4
  %print_list_keep_going364011083.not = icmp eq i32 %list_len3634, 0
  br i1 %print_list_keep_going364011083.not, label %print_list_after3638, label %print_list_value3644.peel

print_list_value3644.peel:                        ; preds = %print_list3609
  %list_value_base_slot_base3647.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3648.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3647.peel, i64 %69
  %list_value_base3649.peel = load ptr, ptr %list_value_base_slot3648.peel, align 8
  %list_value3655.peel = load double, ptr %list_value_base3649.peel, align 8
  %print_inline_number_call3657.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3655.peel)
  %print_list_keep_going3640.peel.not = icmp eq i32 %list_len3634, 1
  br i1 %print_list_keep_going3640.peel.not, label %print_list_after3638, label %print_list_body3637

print_tuple3610:                                  ; preds = %for250_yield
  %putchar10943 = tail call i32 @putchar(i32 40)
  %list_len_id3662 = fptoui double %list_value3581 to i32
  %list_length_ptr_base3663 = load ptr, ptr @pyib_list_lengths, align 8
  %70 = sext i32 %list_len_id3662 to i64
  %list_length_ptr3664 = getelementptr inbounds i32, ptr %list_length_ptr_base3663, i64 %70
  %list_len3665 = load i32, ptr %list_length_ptr3664, align 4
  %cond11239 = icmp eq i32 %list_len3665, 0
  br i1 %cond11239, label %print_tuple_close3692, label %print_list_value3675.peel

print_list_value3675.peel:                        ; preds = %print_tuple3610
  %list_value_base_slot_base3678.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3679.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3678.peel, i64 %70
  %list_value_base3680.peel = load ptr, ptr %list_value_base_slot3679.peel, align 8
  %list_value3686.peel = load double, ptr %list_value_base3680.peel, align 8
  %print_inline_number_call3688.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3686.peel)
  %cond11240 = icmp eq i32 %list_len3665, 1
  br i1 %cond11240, label %print_tuple_single_comma3691, label %print_list_body3668

print_dict3611:                                   ; preds = %for250_yield
  %putchar10942 = tail call i32 @putchar(i32 123)
  unreachable

print_number3612:                                 ; preds = %for250_yield
  %print_number_call3739 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value3581)
  br label %print_after3613

print_after3613:                                  ; preds = %for250_yield, %print_number3612, %print_tuple_close3692, %print_list_after3638, %print_false3625, %print_true3624
  %iter_has_next_pos3557 = fcmp olt double %iter_next3560, %list_iter_len_f643538
  br i1 %iter_has_next_pos3557, label %for250_yield, label %b264

print_true3624:                                   ; preds = %print_bool3607
  %puts10951 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after3613

print_false3625:                                  ; preds = %print_bool3607
  %puts10950 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after3613

print_list_body3637:                              ; preds = %print_list_value3644.peel, %print_list_body3637
  %storemerge1094811084 = phi i32 [ %print_list_next3659, %print_list_body3637 ], [ 1, %print_list_value3644.peel ]
  %print_list_comma_call3645 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base3647 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3648 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3647, i64 %69
  %list_value_base3649 = load ptr, ptr %list_value_base_slot3648, align 8
  %71 = sext i32 %storemerge1094811084 to i64
  %list_value_ptr3650 = getelementptr inbounds double, ptr %list_value_base3649, i64 %71
  %list_value3655 = load double, ptr %list_value_ptr3650, align 8
  %print_inline_number_call3657 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3655)
  %print_list_next3659 = add nuw i32 %storemerge1094811084, 1
  %print_list_keep_going3640 = icmp ult i32 %print_list_next3659, %list_len3634
  br i1 %print_list_keep_going3640, label %print_list_body3637, label %print_list_after3638, !llvm.loop !11

print_list_after3638:                             ; preds = %print_list_body3637, %print_list_value3644.peel, %print_list3609
  %puts10949 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after3613

print_list_body3668:                              ; preds = %print_list_value3675.peel, %print_list_body3668
  %storemerge1094411082 = phi i32 [ %print_list_next3690, %print_list_body3668 ], [ 1, %print_list_value3675.peel ]
  %print_list_comma_call3676 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base3678 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3679 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3678, i64 %70
  %list_value_base3680 = load ptr, ptr %list_value_base_slot3679, align 8
  %72 = sext i32 %storemerge1094411082 to i64
  %list_value_ptr3681 = getelementptr inbounds double, ptr %list_value_base3680, i64 %72
  %list_value3686 = load double, ptr %list_value_ptr3681, align 8
  %print_inline_number_call3688 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3686)
  %print_list_next3690 = add nuw i32 %storemerge1094411082, 1
  %print_list_keep_going3671 = icmp ult i32 %print_list_next3690, %list_len3665
  br i1 %print_list_keep_going3671, label %print_list_body3668, label %print_tuple_close3692, !llvm.loop !12

print_tuple_single_comma3691:                     ; preds = %print_list_value3675.peel
  %putchar10945 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3692

print_tuple_close3692:                            ; preds = %print_list_body3668, %print_tuple3610, %print_tuple_single_comma3691
  %puts10946 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after3613

list_table_grow3845:                              ; preds = %b264
  %list_table_is_empty3847 = icmp eq i32 %list_table_capacity3843, 0
  %list_table_doubled3848 = shl i32 %list_table_capacity3843, 1
  %list_table_new_capacity3849 = select i1 %list_table_is_empty3847, i32 256, i32 %list_table_doubled3848
  %list_table_ptr_bytes3850 = shl i32 %list_table_new_capacity3849, 3
  %list_table_i32_bytes3851 = shl i32 %list_table_new_capacity3849, 2
  %list_table_old3852 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3853 = tail call ptr @realloc(ptr %list_table_old3852, i32 %list_table_ptr_bytes3850)
  store ptr %list_table_new3853, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3854 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3855 = tail call ptr @realloc(ptr %list_table_old3854, i32 %list_table_ptr_bytes3850)
  store ptr %list_table_new3855, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3856 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3857 = tail call ptr @realloc(ptr %list_table_old3856, i32 %list_table_i32_bytes3851)
  store ptr %list_table_new3857, ptr @pyib_list_lengths, align 8
  %list_table_old3858 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3859 = tail call ptr @realloc(ptr %list_table_old3858, i32 %list_table_i32_bytes3851)
  store ptr %list_table_new3859, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3849, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3846

list_table_grow_after3846:                        ; preds = %list_table_grow3845, %b264
  %list_length_ptr_base3860 = load ptr, ptr @pyib_list_lengths, align 8
  %73 = sext i32 %list_id3841 to i64
  %list_length_ptr3861 = getelementptr inbounds i32, ptr %list_length_ptr_base3860, i64 %73
  store i32 0, ptr %list_length_ptr3861, align 4
  %list_capacity_ptr_base3862 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3863 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3862, i64 %73
  store i32 8, ptr %list_capacity_ptr3863, align 4
  %list_values_alloc3864 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3865 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3866 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3867 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3866, i64 %73
  %list_tag_base_slot_base3868 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3869 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3868, i64 %73
  store ptr %list_values_alloc3864, ptr %list_value_base_slot3867, align 8
  store ptr %list_tags_alloc3865, ptr %list_tag_base_slot3869, align 8
  br label %slice_loop_body3874

slice_loop_body3874:                              ; preds = %list_table_grow_after3846, %list_grow_after3901
  %storemerge1081011090 = phi i32 [ %slice_next3926, %list_grow_after3901 ], [ %clamped_start3825, %list_table_grow_after3846 ]
  %list_value_base_slot_base3881 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3882 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3881, i64 %17
  %list_value_base3883 = load ptr, ptr %list_value_base_slot3882, align 8
  %74 = sext i32 %storemerge1081011090 to i64
  %list_value_ptr3884 = getelementptr inbounds double, ptr %list_value_base3883, i64 %74
  %list_tag_base_slot_base3885 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3886 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3885, i64 %17
  %list_tag_base3887 = load ptr, ptr %list_tag_base_slot3886, align 8
  %list_tag_ptr3888 = getelementptr inbounds i32, ptr %list_tag_base3887, i64 %74
  %list_value3889 = load double, ptr %list_value_ptr3884, align 8
  %list_tag3890 = load i32, ptr %list_tag_ptr3888, align 4
  %list_length_ptr_base3892 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3893 = getelementptr inbounds i32, ptr %list_length_ptr_base3892, i64 %73
  %list_len3894 = load i32, ptr %list_length_ptr3893, align 4
  %list_capacity_ptr_base3896 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3897 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3896, i64 %73
  %list_capacity3898 = load i32, ptr %list_capacity_ptr3897, align 4
  %list_needs_growth3899.not = icmp ult i32 %list_len3894, %list_capacity3898
  br i1 %list_needs_growth3899.not, label %list_grow_after3901, label %list_grow3900

slice_loop_after3875:                             ; preds = %list_grow_after3901
  %list_length_ptr_base3950 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3951 = getelementptr inbounds i32, ptr %list_length_ptr_base3950, i64 %73
  %list_len3952 = load i32, ptr %list_length_ptr3951, align 4
  %len_f643953 = uitofp i32 %list_len3952 to double
  %print_number_call4096 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f643953)
  %list_length_ptr_base4120 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4121 = getelementptr inbounds i32, ptr %list_length_ptr_base4120, i64 %73
  %list_len4122 = load i32, ptr %list_length_ptr4121, align 4
  %list_iter_len_f644123 = uitofp i32 %list_len4122 to double
  %iter_has_next_pos414211096.not = icmp eq i32 %list_len4122, 0
  br i1 %iter_has_next_pos414211096.not, label %b310, label %for294_yield.lr.ph

for294_yield.lr.ph:                               ; preds = %slice_loop_after3875
  %75 = sext i32 %list_id3841 to i64
  br label %for294_yield

list_grow3900:                                    ; preds = %slice_loop_body3874
  %list_capacity_doubled3902 = shl i32 %list_capacity3898, 1
  %list_required_capacity3903 = add i32 %list_len3894, 1
  %list_new_capacity3905 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3902, i32 %list_required_capacity3903)
  %list_value_bytes3906 = shl i32 %list_new_capacity3905, 3
  %list_tag_bytes3907 = shl i32 %list_new_capacity3905, 2
  %list_value_base_slot3909 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3881, i64 %73
  %list_tag_base_slot3911 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3885, i64 %73
  %old_list_values3912 = load ptr, ptr %list_value_base_slot3909, align 8
  %old_list_tags3913 = load ptr, ptr %list_tag_base_slot3911, align 8
  %new_list_values3914 = tail call ptr @realloc(ptr %old_list_values3912, i32 %list_value_bytes3906)
  %new_list_tags3915 = tail call ptr @realloc(ptr %old_list_tags3913, i32 %list_tag_bytes3907)
  store ptr %new_list_values3914, ptr %list_value_base_slot3909, align 8
  store ptr %new_list_tags3915, ptr %list_tag_base_slot3911, align 8
  store i32 %list_new_capacity3905, ptr %list_capacity_ptr3897, align 4
  br label %list_grow_after3901

list_grow_after3901:                              ; preds = %list_grow3900, %slice_loop_body3874
  %list_value_base_slot_base3917 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3918 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3917, i64 %73
  %list_value_base3919 = load ptr, ptr %list_value_base_slot3918, align 8
  %76 = sext i32 %list_len3894 to i64
  %list_value_ptr3920 = getelementptr inbounds double, ptr %list_value_base3919, i64 %76
  %list_tag_base_slot_base3921 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3922 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3921, i64 %73
  %list_tag_base3923 = load ptr, ptr %list_tag_base_slot3922, align 8
  %list_tag_ptr3924 = getelementptr inbounds i32, ptr %list_tag_base3923, i64 %76
  store double %list_value3889, ptr %list_value_ptr3920, align 8
  store i32 %list_tag3890, ptr %list_tag_ptr3924, align 4
  %list_len_inc3925 = add i32 %list_len3894, 1
  store i32 %list_len_inc3925, ptr %list_length_ptr3893, align 4
  %slice_next3926 = add nsw i32 %storemerge1081011090, -1
  %slice_in_range_neg3878 = icmp sgt i32 %slice_next3926, %clamped_end_hi3840
  br i1 %slice_in_range_neg3878, label %slice_loop_body3874, label %slice_loop_after3875

for294_yield:                                     ; preds = %for294_yield.lr.ph, %print_after4198
  %iter_next41451109511097 = phi double [ 0.000000e+00, %for294_yield.lr.ph ], [ %iter_next4145, %print_after4198 ]
  %iter_next4145 = fadd double %iter_next41451109511097, 1.000000e+00
  %list_iter_index4156 = fptoui double %iter_next41451109511097 to i32
  %list_value_base_slot_base4158 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4159 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4158, i64 %75
  %list_value_base4160 = load ptr, ptr %list_value_base_slot4159, align 8
  %77 = sext i32 %list_iter_index4156 to i64
  %list_value_ptr4161 = getelementptr inbounds double, ptr %list_value_base4160, i64 %77
  %list_tag_base_slot_base4162 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4163 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4162, i64 %75
  %list_tag_base4164 = load ptr, ptr %list_tag_base_slot4163, align 8
  %list_tag_ptr4165 = getelementptr inbounds i32, ptr %list_tag_base4164, i64 %77
  %list_value4166 = load double, ptr %list_value_ptr4161, align 8
  %list_tag4167 = load i32, ptr %list_tag_ptr4165, align 4
  switch i32 %list_tag4167, label %print_number4197 [
    i32 1, label %print_bool4192
    i32 5, label %print_list4194
    i32 7, label %print_tuple4195
    i32 6, label %print_dict4196
    i32 4, label %print_after4198
  ]

print_bool4192:                                   ; preds = %for294_yield
  %bool_true4208 = fcmp ueq double %list_value4166, 0.000000e+00
  br i1 %bool_true4208, label %print_false4210, label %print_true4209

print_list4194:                                   ; preds = %for294_yield
  %putchar10935 = tail call i32 @putchar(i32 91)
  %list_len_id4216 = fptoui double %list_value4166 to i32
  %list_length_ptr_base4217 = load ptr, ptr @pyib_list_lengths, align 8
  %78 = sext i32 %list_len_id4216 to i64
  %list_length_ptr4218 = getelementptr inbounds i32, ptr %list_length_ptr_base4217, i64 %78
  %list_len4219 = load i32, ptr %list_length_ptr4218, align 4
  %print_list_keep_going422511093.not = icmp eq i32 %list_len4219, 0
  br i1 %print_list_keep_going422511093.not, label %print_list_after4223, label %print_list_value4229.peel

print_list_value4229.peel:                        ; preds = %print_list4194
  %list_value_base_slot_base4232.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4233.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4232.peel, i64 %78
  %list_value_base4234.peel = load ptr, ptr %list_value_base_slot4233.peel, align 8
  %list_value4240.peel = load double, ptr %list_value_base4234.peel, align 8
  %print_inline_number_call4242.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4240.peel)
  %print_list_keep_going4225.peel.not = icmp eq i32 %list_len4219, 1
  br i1 %print_list_keep_going4225.peel.not, label %print_list_after4223, label %print_list_body4222

print_tuple4195:                                  ; preds = %for294_yield
  %putchar10931 = tail call i32 @putchar(i32 40)
  %list_len_id4247 = fptoui double %list_value4166 to i32
  %list_length_ptr_base4248 = load ptr, ptr @pyib_list_lengths, align 8
  %79 = sext i32 %list_len_id4247 to i64
  %list_length_ptr4249 = getelementptr inbounds i32, ptr %list_length_ptr_base4248, i64 %79
  %list_len4250 = load i32, ptr %list_length_ptr4249, align 4
  %cond11241 = icmp eq i32 %list_len4250, 0
  br i1 %cond11241, label %print_tuple_close4277, label %print_list_value4260.peel

print_list_value4260.peel:                        ; preds = %print_tuple4195
  %list_value_base_slot_base4263.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4264.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4263.peel, i64 %79
  %list_value_base4265.peel = load ptr, ptr %list_value_base_slot4264.peel, align 8
  %list_value4271.peel = load double, ptr %list_value_base4265.peel, align 8
  %print_inline_number_call4273.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4271.peel)
  %cond11242 = icmp eq i32 %list_len4250, 1
  br i1 %cond11242, label %print_tuple_single_comma4276, label %print_list_body4253

print_dict4196:                                   ; preds = %for294_yield
  %putchar10930 = tail call i32 @putchar(i32 123)
  unreachable

print_number4197:                                 ; preds = %for294_yield
  %print_number_call4324 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value4166)
  br label %print_after4198

print_after4198:                                  ; preds = %for294_yield, %print_number4197, %print_tuple_close4277, %print_list_after4223, %print_false4210, %print_true4209
  %iter_has_next_pos4142 = fcmp olt double %iter_next4145, %list_iter_len_f644123
  br i1 %iter_has_next_pos4142, label %for294_yield, label %b310

print_true4209:                                   ; preds = %print_bool4192
  %puts10939 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after4198

print_false4210:                                  ; preds = %print_bool4192
  %puts10938 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after4198

print_list_body4222:                              ; preds = %print_list_value4229.peel, %print_list_body4222
  %storemerge1093611094 = phi i32 [ %print_list_next4244, %print_list_body4222 ], [ 1, %print_list_value4229.peel ]
  %print_list_comma_call4230 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base4232 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4233 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4232, i64 %78
  %list_value_base4234 = load ptr, ptr %list_value_base_slot4233, align 8
  %80 = sext i32 %storemerge1093611094 to i64
  %list_value_ptr4235 = getelementptr inbounds double, ptr %list_value_base4234, i64 %80
  %list_value4240 = load double, ptr %list_value_ptr4235, align 8
  %print_inline_number_call4242 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4240)
  %print_list_next4244 = add nuw i32 %storemerge1093611094, 1
  %print_list_keep_going4225 = icmp ult i32 %print_list_next4244, %list_len4219
  br i1 %print_list_keep_going4225, label %print_list_body4222, label %print_list_after4223, !llvm.loop !13

print_list_after4223:                             ; preds = %print_list_body4222, %print_list_value4229.peel, %print_list4194
  %puts10937 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after4198

print_list_body4253:                              ; preds = %print_list_value4260.peel, %print_list_body4253
  %storemerge1093211092 = phi i32 [ %print_list_next4275, %print_list_body4253 ], [ 1, %print_list_value4260.peel ]
  %print_list_comma_call4261 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base4263 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4264 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4263, i64 %79
  %list_value_base4265 = load ptr, ptr %list_value_base_slot4264, align 8
  %81 = sext i32 %storemerge1093211092 to i64
  %list_value_ptr4266 = getelementptr inbounds double, ptr %list_value_base4265, i64 %81
  %list_value4271 = load double, ptr %list_value_ptr4266, align 8
  %print_inline_number_call4273 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4271)
  %print_list_next4275 = add nuw i32 %storemerge1093211092, 1
  %print_list_keep_going4256 = icmp ult i32 %print_list_next4275, %list_len4250
  br i1 %print_list_keep_going4256, label %print_list_body4253, label %print_tuple_close4277, !llvm.loop !14

print_tuple_single_comma4276:                     ; preds = %print_list_value4260.peel
  %putchar10933 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4277

print_tuple_close4277:                            ; preds = %print_list_body4253, %print_tuple4195, %print_tuple_single_comma4276
  %puts10934 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after4198

list_table_grow4430:                              ; preds = %b310
  %list_table_is_empty4432 = icmp eq i32 %list_table_capacity4428, 0
  %list_table_doubled4433 = shl i32 %list_table_capacity4428, 1
  %list_table_new_capacity4434 = select i1 %list_table_is_empty4432, i32 256, i32 %list_table_doubled4433
  %list_table_ptr_bytes4435 = shl i32 %list_table_new_capacity4434, 3
  %list_table_i32_bytes4436 = shl i32 %list_table_new_capacity4434, 2
  %list_table_old4437 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4438 = tail call ptr @realloc(ptr %list_table_old4437, i32 %list_table_ptr_bytes4435)
  store ptr %list_table_new4438, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4439 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4440 = tail call ptr @realloc(ptr %list_table_old4439, i32 %list_table_ptr_bytes4435)
  store ptr %list_table_new4440, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4441 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4442 = tail call ptr @realloc(ptr %list_table_old4441, i32 %list_table_i32_bytes4436)
  store ptr %list_table_new4442, ptr @pyib_list_lengths, align 8
  %list_table_old4443 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4444 = tail call ptr @realloc(ptr %list_table_old4443, i32 %list_table_i32_bytes4436)
  store ptr %list_table_new4444, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4434, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4431

list_table_grow_after4431:                        ; preds = %list_table_grow4430, %b310
  %list_length_ptr_base4445 = load ptr, ptr @pyib_list_lengths, align 8
  %82 = sext i32 %list_id4426 to i64
  %list_length_ptr4446 = getelementptr inbounds i32, ptr %list_length_ptr_base4445, i64 %82
  store i32 0, ptr %list_length_ptr4446, align 4
  %list_capacity_ptr_base4447 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4448 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4447, i64 %82
  store i32 8, ptr %list_capacity_ptr4448, align 4
  %list_values_alloc4449 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4450 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4451 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4452 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4451, i64 %82
  %list_tag_base_slot_base4453 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4454 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4453, i64 %82
  store ptr %list_values_alloc4449, ptr %list_value_base_slot4452, align 8
  store ptr %list_tags_alloc4450, ptr %list_tag_base_slot4454, align 8
  br label %slice_loop_body4459

slice_loop_body4459:                              ; preds = %list_table_grow_after4431, %list_grow_after4486
  %storemerge1081111099 = phi i32 [ 7, %list_table_grow_after4431 ], [ %slice_next4511, %list_grow_after4486 ]
  %list_value_base_slot_base4466 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4467 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4466, i64 %17
  %list_value_base4468 = load ptr, ptr %list_value_base_slot4467, align 8
  %83 = sext i32 %storemerge1081111099 to i64
  %list_value_ptr4469 = getelementptr inbounds double, ptr %list_value_base4468, i64 %83
  %list_tag_base_slot_base4470 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4471 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4470, i64 %17
  %list_tag_base4472 = load ptr, ptr %list_tag_base_slot4471, align 8
  %list_tag_ptr4473 = getelementptr inbounds i32, ptr %list_tag_base4472, i64 %83
  %list_value4474 = load double, ptr %list_value_ptr4469, align 8
  %list_tag4475 = load i32, ptr %list_tag_ptr4473, align 4
  %list_length_ptr_base4477 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4478 = getelementptr inbounds i32, ptr %list_length_ptr_base4477, i64 %82
  %list_len4479 = load i32, ptr %list_length_ptr4478, align 4
  %list_capacity_ptr_base4481 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4482 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4481, i64 %82
  %list_capacity4483 = load i32, ptr %list_capacity_ptr4482, align 4
  %list_needs_growth4484.not = icmp ult i32 %list_len4479, %list_capacity4483
  br i1 %list_needs_growth4484.not, label %list_grow_after4486, label %list_grow4485

slice_loop_after4460:                             ; preds = %list_grow_after4486
  %list_length_ptr_base4535 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4536 = getelementptr inbounds i32, ptr %list_length_ptr_base4535, i64 %82
  %list_len4537 = load i32, ptr %list_length_ptr4536, align 4
  %len_f644538 = uitofp i32 %list_len4537 to double
  %print_number_call4681 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f644538)
  %list_length_ptr_base4705 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4706 = getelementptr inbounds i32, ptr %list_length_ptr_base4705, i64 %82
  %list_len4707 = load i32, ptr %list_length_ptr4706, align 4
  %list_iter_len_f644708 = uitofp i32 %list_len4707 to double
  %iter_has_next_pos472711105.not = icmp eq i32 %list_len4707, 0
  br i1 %iter_has_next_pos472711105.not, label %b356, label %for340_yield.lr.ph

for340_yield.lr.ph:                               ; preds = %slice_loop_after4460
  %84 = sext i32 %list_id4426 to i64
  br label %for340_yield

list_grow4485:                                    ; preds = %slice_loop_body4459
  %list_capacity_doubled4487 = shl i32 %list_capacity4483, 1
  %list_required_capacity4488 = add i32 %list_len4479, 1
  %list_new_capacity4490 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4487, i32 %list_required_capacity4488)
  %list_value_bytes4491 = shl i32 %list_new_capacity4490, 3
  %list_tag_bytes4492 = shl i32 %list_new_capacity4490, 2
  %list_value_base_slot4494 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4466, i64 %82
  %list_tag_base_slot4496 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4470, i64 %82
  %old_list_values4497 = load ptr, ptr %list_value_base_slot4494, align 8
  %old_list_tags4498 = load ptr, ptr %list_tag_base_slot4496, align 8
  %new_list_values4499 = tail call ptr @realloc(ptr %old_list_values4497, i32 %list_value_bytes4491)
  %new_list_tags4500 = tail call ptr @realloc(ptr %old_list_tags4498, i32 %list_tag_bytes4492)
  store ptr %new_list_values4499, ptr %list_value_base_slot4494, align 8
  store ptr %new_list_tags4500, ptr %list_tag_base_slot4496, align 8
  store i32 %list_new_capacity4490, ptr %list_capacity_ptr4482, align 4
  br label %list_grow_after4486

list_grow_after4486:                              ; preds = %list_grow4485, %slice_loop_body4459
  %list_value_base_slot_base4502 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4503 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4502, i64 %82
  %list_value_base4504 = load ptr, ptr %list_value_base_slot4503, align 8
  %85 = sext i32 %list_len4479 to i64
  %list_value_ptr4505 = getelementptr inbounds double, ptr %list_value_base4504, i64 %85
  %list_tag_base_slot_base4506 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4507 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4506, i64 %82
  %list_tag_base4508 = load ptr, ptr %list_tag_base_slot4507, align 8
  %list_tag_ptr4509 = getelementptr inbounds i32, ptr %list_tag_base4508, i64 %85
  store double %list_value4474, ptr %list_value_ptr4505, align 8
  store i32 %list_tag4475, ptr %list_tag_ptr4509, align 4
  %list_len_inc4510 = add i32 %list_len4479, 1
  store i32 %list_len_inc4510, ptr %list_length_ptr4478, align 4
  %slice_next4511 = add nsw i32 %storemerge1081111099, -1
  %slice_in_range_neg4463 = icmp sgt i32 %slice_next4511, %clamped_end_hi4425
  br i1 %slice_in_range_neg4463, label %slice_loop_body4459, label %slice_loop_after4460

for340_yield:                                     ; preds = %for340_yield.lr.ph, %print_after4783
  %iter_next47301110411106 = phi double [ 0.000000e+00, %for340_yield.lr.ph ], [ %iter_next4730, %print_after4783 ]
  %iter_next4730 = fadd double %iter_next47301110411106, 1.000000e+00
  %list_iter_index4741 = fptoui double %iter_next47301110411106 to i32
  %list_value_base_slot_base4743 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4744 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4743, i64 %84
  %list_value_base4745 = load ptr, ptr %list_value_base_slot4744, align 8
  %86 = sext i32 %list_iter_index4741 to i64
  %list_value_ptr4746 = getelementptr inbounds double, ptr %list_value_base4745, i64 %86
  %list_tag_base_slot_base4747 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4748 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4747, i64 %84
  %list_tag_base4749 = load ptr, ptr %list_tag_base_slot4748, align 8
  %list_tag_ptr4750 = getelementptr inbounds i32, ptr %list_tag_base4749, i64 %86
  %list_value4751 = load double, ptr %list_value_ptr4746, align 8
  %list_tag4752 = load i32, ptr %list_tag_ptr4750, align 4
  switch i32 %list_tag4752, label %print_number4782 [
    i32 1, label %print_bool4777
    i32 5, label %print_list4779
    i32 7, label %print_tuple4780
    i32 6, label %print_dict4781
    i32 4, label %print_after4783
  ]

print_bool4777:                                   ; preds = %for340_yield
  %bool_true4793 = fcmp ueq double %list_value4751, 0.000000e+00
  br i1 %bool_true4793, label %print_false4795, label %print_true4794

print_list4779:                                   ; preds = %for340_yield
  %putchar10923 = tail call i32 @putchar(i32 91)
  %list_len_id4801 = fptoui double %list_value4751 to i32
  %list_length_ptr_base4802 = load ptr, ptr @pyib_list_lengths, align 8
  %87 = sext i32 %list_len_id4801 to i64
  %list_length_ptr4803 = getelementptr inbounds i32, ptr %list_length_ptr_base4802, i64 %87
  %list_len4804 = load i32, ptr %list_length_ptr4803, align 4
  %print_list_keep_going481011102.not = icmp eq i32 %list_len4804, 0
  br i1 %print_list_keep_going481011102.not, label %print_list_after4808, label %print_list_value4814.peel

print_list_value4814.peel:                        ; preds = %print_list4779
  %list_value_base_slot_base4817.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4818.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4817.peel, i64 %87
  %list_value_base4819.peel = load ptr, ptr %list_value_base_slot4818.peel, align 8
  %list_value4825.peel = load double, ptr %list_value_base4819.peel, align 8
  %print_inline_number_call4827.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4825.peel)
  %print_list_keep_going4810.peel.not = icmp eq i32 %list_len4804, 1
  br i1 %print_list_keep_going4810.peel.not, label %print_list_after4808, label %print_list_body4807

print_tuple4780:                                  ; preds = %for340_yield
  %putchar10919 = tail call i32 @putchar(i32 40)
  %list_len_id4832 = fptoui double %list_value4751 to i32
  %list_length_ptr_base4833 = load ptr, ptr @pyib_list_lengths, align 8
  %88 = sext i32 %list_len_id4832 to i64
  %list_length_ptr4834 = getelementptr inbounds i32, ptr %list_length_ptr_base4833, i64 %88
  %list_len4835 = load i32, ptr %list_length_ptr4834, align 4
  %cond11243 = icmp eq i32 %list_len4835, 0
  br i1 %cond11243, label %print_tuple_close4862, label %print_list_value4845.peel

print_list_value4845.peel:                        ; preds = %print_tuple4780
  %list_value_base_slot_base4848.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4849.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4848.peel, i64 %88
  %list_value_base4850.peel = load ptr, ptr %list_value_base_slot4849.peel, align 8
  %list_value4856.peel = load double, ptr %list_value_base4850.peel, align 8
  %print_inline_number_call4858.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4856.peel)
  %cond11244 = icmp eq i32 %list_len4835, 1
  br i1 %cond11244, label %print_tuple_single_comma4861, label %print_list_body4838

print_dict4781:                                   ; preds = %for340_yield
  %putchar10918 = tail call i32 @putchar(i32 123)
  unreachable

print_number4782:                                 ; preds = %for340_yield
  %print_number_call4909 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value4751)
  br label %print_after4783

print_after4783:                                  ; preds = %for340_yield, %print_number4782, %print_tuple_close4862, %print_list_after4808, %print_false4795, %print_true4794
  %iter_has_next_pos4727 = fcmp olt double %iter_next4730, %list_iter_len_f644708
  br i1 %iter_has_next_pos4727, label %for340_yield, label %b356

print_true4794:                                   ; preds = %print_bool4777
  %puts10927 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after4783

print_false4795:                                  ; preds = %print_bool4777
  %puts10926 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after4783

print_list_body4807:                              ; preds = %print_list_value4814.peel, %print_list_body4807
  %storemerge1092411103 = phi i32 [ %print_list_next4829, %print_list_body4807 ], [ 1, %print_list_value4814.peel ]
  %print_list_comma_call4815 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base4817 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4818 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4817, i64 %87
  %list_value_base4819 = load ptr, ptr %list_value_base_slot4818, align 8
  %89 = sext i32 %storemerge1092411103 to i64
  %list_value_ptr4820 = getelementptr inbounds double, ptr %list_value_base4819, i64 %89
  %list_value4825 = load double, ptr %list_value_ptr4820, align 8
  %print_inline_number_call4827 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4825)
  %print_list_next4829 = add nuw i32 %storemerge1092411103, 1
  %print_list_keep_going4810 = icmp ult i32 %print_list_next4829, %list_len4804
  br i1 %print_list_keep_going4810, label %print_list_body4807, label %print_list_after4808, !llvm.loop !15

print_list_after4808:                             ; preds = %print_list_body4807, %print_list_value4814.peel, %print_list4779
  %puts10925 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after4783

print_list_body4838:                              ; preds = %print_list_value4845.peel, %print_list_body4838
  %storemerge1092011101 = phi i32 [ %print_list_next4860, %print_list_body4838 ], [ 1, %print_list_value4845.peel ]
  %print_list_comma_call4846 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base4848 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4849 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4848, i64 %88
  %list_value_base4850 = load ptr, ptr %list_value_base_slot4849, align 8
  %90 = sext i32 %storemerge1092011101 to i64
  %list_value_ptr4851 = getelementptr inbounds double, ptr %list_value_base4850, i64 %90
  %list_value4856 = load double, ptr %list_value_ptr4851, align 8
  %print_inline_number_call4858 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4856)
  %print_list_next4860 = add nuw i32 %storemerge1092011101, 1
  %print_list_keep_going4841 = icmp ult i32 %print_list_next4860, %list_len4835
  br i1 %print_list_keep_going4841, label %print_list_body4838, label %print_tuple_close4862, !llvm.loop !16

print_tuple_single_comma4861:                     ; preds = %print_list_value4845.peel
  %putchar10921 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4862

print_tuple_close4862:                            ; preds = %print_list_body4838, %print_tuple4780, %print_tuple_single_comma4861
  %puts10922 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after4783

list_table_grow5015:                              ; preds = %b356
  %list_table_is_empty5017 = icmp eq i32 %list_table_capacity5013, 0
  %list_table_doubled5018 = shl i32 %list_table_capacity5013, 1
  %list_table_new_capacity5019 = select i1 %list_table_is_empty5017, i32 256, i32 %list_table_doubled5018
  %list_table_ptr_bytes5020 = shl i32 %list_table_new_capacity5019, 3
  %list_table_i32_bytes5021 = shl i32 %list_table_new_capacity5019, 2
  %list_table_old5022 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new5023 = tail call ptr @realloc(ptr %list_table_old5022, i32 %list_table_ptr_bytes5020)
  store ptr %list_table_new5023, ptr @pyib_list_value_ptrs, align 8
  %list_table_old5024 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new5025 = tail call ptr @realloc(ptr %list_table_old5024, i32 %list_table_ptr_bytes5020)
  store ptr %list_table_new5025, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old5026 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new5027 = tail call ptr @realloc(ptr %list_table_old5026, i32 %list_table_i32_bytes5021)
  store ptr %list_table_new5027, ptr @pyib_list_lengths, align 8
  %list_table_old5028 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new5029 = tail call ptr @realloc(ptr %list_table_old5028, i32 %list_table_i32_bytes5021)
  store ptr %list_table_new5029, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity5019, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after5016

list_table_grow_after5016:                        ; preds = %list_table_grow5015, %b356
  %list_length_ptr_base5030 = load ptr, ptr @pyib_list_lengths, align 8
  %91 = sext i32 %list_id5011 to i64
  %list_length_ptr5031 = getelementptr inbounds i32, ptr %list_length_ptr_base5030, i64 %91
  store i32 0, ptr %list_length_ptr5031, align 4
  %list_capacity_ptr_base5032 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5033 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5032, i64 %91
  store i32 8, ptr %list_capacity_ptr5033, align 4
  %list_values_alloc5034 = tail call ptr @malloc(i32 64)
  %list_tags_alloc5035 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base5036 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5037 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5036, i64 %91
  %list_tag_base_slot_base5038 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5039 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5038, i64 %91
  store ptr %list_values_alloc5034, ptr %list_value_base_slot5037, align 8
  store ptr %list_tags_alloc5035, ptr %list_tag_base_slot5039, align 8
  br label %slice_loop_body5044

slice_loop_body5044:                              ; preds = %list_table_grow_after5016, %list_grow_after5071
  %storemerge1081211108 = phi i32 [ 6, %list_table_grow_after5016 ], [ %slice_next5096, %list_grow_after5071 ]
  %list_value_base_slot_base5051 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5052 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5051, i64 %17
  %list_value_base5053 = load ptr, ptr %list_value_base_slot5052, align 8
  %92 = sext i32 %storemerge1081211108 to i64
  %list_value_ptr5054 = getelementptr inbounds double, ptr %list_value_base5053, i64 %92
  %list_tag_base_slot_base5055 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5056 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5055, i64 %17
  %list_tag_base5057 = load ptr, ptr %list_tag_base_slot5056, align 8
  %list_tag_ptr5058 = getelementptr inbounds i32, ptr %list_tag_base5057, i64 %92
  %list_value5059 = load double, ptr %list_value_ptr5054, align 8
  %list_tag5060 = load i32, ptr %list_tag_ptr5058, align 4
  %list_length_ptr_base5062 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5063 = getelementptr inbounds i32, ptr %list_length_ptr_base5062, i64 %91
  %list_len5064 = load i32, ptr %list_length_ptr5063, align 4
  %list_capacity_ptr_base5066 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5067 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5066, i64 %91
  %list_capacity5068 = load i32, ptr %list_capacity_ptr5067, align 4
  %list_needs_growth5069.not = icmp ult i32 %list_len5064, %list_capacity5068
  br i1 %list_needs_growth5069.not, label %list_grow_after5071, label %list_grow5070

slice_loop_after5045:                             ; preds = %list_grow_after5071
  %list_length_ptr_base5120 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5121 = getelementptr inbounds i32, ptr %list_length_ptr_base5120, i64 %91
  %list_len5122 = load i32, ptr %list_length_ptr5121, align 4
  %len_f645123 = uitofp i32 %list_len5122 to double
  %print_number_call5266 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f645123)
  %list_length_ptr_base5290 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5291 = getelementptr inbounds i32, ptr %list_length_ptr_base5290, i64 %91
  %list_len5292 = load i32, ptr %list_length_ptr5291, align 4
  %list_iter_len_f645293 = uitofp i32 %list_len5292 to double
  %iter_has_next_pos531211114.not = icmp eq i32 %list_len5292, 0
  br i1 %iter_has_next_pos531211114.not, label %b402, label %for386_yield.lr.ph

for386_yield.lr.ph:                               ; preds = %slice_loop_after5045
  %93 = sext i32 %list_id5011 to i64
  br label %for386_yield

list_grow5070:                                    ; preds = %slice_loop_body5044
  %list_capacity_doubled5072 = shl i32 %list_capacity5068, 1
  %list_required_capacity5073 = add i32 %list_len5064, 1
  %list_new_capacity5075 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled5072, i32 %list_required_capacity5073)
  %list_value_bytes5076 = shl i32 %list_new_capacity5075, 3
  %list_tag_bytes5077 = shl i32 %list_new_capacity5075, 2
  %list_value_base_slot5079 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5051, i64 %91
  %list_tag_base_slot5081 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5055, i64 %91
  %old_list_values5082 = load ptr, ptr %list_value_base_slot5079, align 8
  %old_list_tags5083 = load ptr, ptr %list_tag_base_slot5081, align 8
  %new_list_values5084 = tail call ptr @realloc(ptr %old_list_values5082, i32 %list_value_bytes5076)
  %new_list_tags5085 = tail call ptr @realloc(ptr %old_list_tags5083, i32 %list_tag_bytes5077)
  store ptr %new_list_values5084, ptr %list_value_base_slot5079, align 8
  store ptr %new_list_tags5085, ptr %list_tag_base_slot5081, align 8
  store i32 %list_new_capacity5075, ptr %list_capacity_ptr5067, align 4
  br label %list_grow_after5071

list_grow_after5071:                              ; preds = %list_grow5070, %slice_loop_body5044
  %list_value_base_slot_base5087 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5088 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5087, i64 %91
  %list_value_base5089 = load ptr, ptr %list_value_base_slot5088, align 8
  %94 = sext i32 %list_len5064 to i64
  %list_value_ptr5090 = getelementptr inbounds double, ptr %list_value_base5089, i64 %94
  %list_tag_base_slot_base5091 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5092 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5091, i64 %91
  %list_tag_base5093 = load ptr, ptr %list_tag_base_slot5092, align 8
  %list_tag_ptr5094 = getelementptr inbounds i32, ptr %list_tag_base5093, i64 %94
  store double %list_value5059, ptr %list_value_ptr5090, align 8
  store i32 %list_tag5060, ptr %list_tag_ptr5094, align 4
  %list_len_inc5095 = add i32 %list_len5064, 1
  store i32 %list_len_inc5095, ptr %list_length_ptr5063, align 4
  %slice_next5096 = add nsw i32 %storemerge1081211108, -1
  %slice_in_range_neg5048 = icmp sgt i32 %slice_next5096, %clamped_end_hi5010
  br i1 %slice_in_range_neg5048, label %slice_loop_body5044, label %slice_loop_after5045

for386_yield:                                     ; preds = %for386_yield.lr.ph, %print_after5368
  %iter_next53151111311115 = phi double [ 0.000000e+00, %for386_yield.lr.ph ], [ %iter_next5315, %print_after5368 ]
  %iter_next5315 = fadd double %iter_next53151111311115, 1.000000e+00
  %list_iter_index5326 = fptoui double %iter_next53151111311115 to i32
  %list_value_base_slot_base5328 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5329 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5328, i64 %93
  %list_value_base5330 = load ptr, ptr %list_value_base_slot5329, align 8
  %95 = sext i32 %list_iter_index5326 to i64
  %list_value_ptr5331 = getelementptr inbounds double, ptr %list_value_base5330, i64 %95
  %list_tag_base_slot_base5332 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5333 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5332, i64 %93
  %list_tag_base5334 = load ptr, ptr %list_tag_base_slot5333, align 8
  %list_tag_ptr5335 = getelementptr inbounds i32, ptr %list_tag_base5334, i64 %95
  %list_value5336 = load double, ptr %list_value_ptr5331, align 8
  %list_tag5337 = load i32, ptr %list_tag_ptr5335, align 4
  switch i32 %list_tag5337, label %print_number5367 [
    i32 1, label %print_bool5362
    i32 5, label %print_list5364
    i32 7, label %print_tuple5365
    i32 6, label %print_dict5366
    i32 4, label %print_after5368
  ]

print_bool5362:                                   ; preds = %for386_yield
  %bool_true5378 = fcmp ueq double %list_value5336, 0.000000e+00
  br i1 %bool_true5378, label %print_false5380, label %print_true5379

print_list5364:                                   ; preds = %for386_yield
  %putchar10911 = tail call i32 @putchar(i32 91)
  %list_len_id5386 = fptoui double %list_value5336 to i32
  %list_length_ptr_base5387 = load ptr, ptr @pyib_list_lengths, align 8
  %96 = sext i32 %list_len_id5386 to i64
  %list_length_ptr5388 = getelementptr inbounds i32, ptr %list_length_ptr_base5387, i64 %96
  %list_len5389 = load i32, ptr %list_length_ptr5388, align 4
  %print_list_keep_going539511111.not = icmp eq i32 %list_len5389, 0
  br i1 %print_list_keep_going539511111.not, label %print_list_after5393, label %print_list_value5399.peel

print_list_value5399.peel:                        ; preds = %print_list5364
  %list_value_base_slot_base5402.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5403.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5402.peel, i64 %96
  %list_value_base5404.peel = load ptr, ptr %list_value_base_slot5403.peel, align 8
  %list_value5410.peel = load double, ptr %list_value_base5404.peel, align 8
  %print_inline_number_call5412.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5410.peel)
  %print_list_keep_going5395.peel.not = icmp eq i32 %list_len5389, 1
  br i1 %print_list_keep_going5395.peel.not, label %print_list_after5393, label %print_list_body5392

print_tuple5365:                                  ; preds = %for386_yield
  %putchar10907 = tail call i32 @putchar(i32 40)
  %list_len_id5417 = fptoui double %list_value5336 to i32
  %list_length_ptr_base5418 = load ptr, ptr @pyib_list_lengths, align 8
  %97 = sext i32 %list_len_id5417 to i64
  %list_length_ptr5419 = getelementptr inbounds i32, ptr %list_length_ptr_base5418, i64 %97
  %list_len5420 = load i32, ptr %list_length_ptr5419, align 4
  %cond11245 = icmp eq i32 %list_len5420, 0
  br i1 %cond11245, label %print_tuple_close5447, label %print_list_value5430.peel

print_list_value5430.peel:                        ; preds = %print_tuple5365
  %list_value_base_slot_base5433.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5434.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5433.peel, i64 %97
  %list_value_base5435.peel = load ptr, ptr %list_value_base_slot5434.peel, align 8
  %list_value5441.peel = load double, ptr %list_value_base5435.peel, align 8
  %print_inline_number_call5443.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5441.peel)
  %cond11246 = icmp eq i32 %list_len5420, 1
  br i1 %cond11246, label %print_tuple_single_comma5446, label %print_list_body5423

print_dict5366:                                   ; preds = %for386_yield
  %putchar10906 = tail call i32 @putchar(i32 123)
  unreachable

print_number5367:                                 ; preds = %for386_yield
  %print_number_call5494 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value5336)
  br label %print_after5368

print_after5368:                                  ; preds = %for386_yield, %print_number5367, %print_tuple_close5447, %print_list_after5393, %print_false5380, %print_true5379
  %iter_has_next_pos5312 = fcmp olt double %iter_next5315, %list_iter_len_f645293
  br i1 %iter_has_next_pos5312, label %for386_yield, label %b402

print_true5379:                                   ; preds = %print_bool5362
  %puts10915 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after5368

print_false5380:                                  ; preds = %print_bool5362
  %puts10914 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after5368

print_list_body5392:                              ; preds = %print_list_value5399.peel, %print_list_body5392
  %storemerge1091211112 = phi i32 [ %print_list_next5414, %print_list_body5392 ], [ 1, %print_list_value5399.peel ]
  %print_list_comma_call5400 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base5402 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5403 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5402, i64 %96
  %list_value_base5404 = load ptr, ptr %list_value_base_slot5403, align 8
  %98 = sext i32 %storemerge1091211112 to i64
  %list_value_ptr5405 = getelementptr inbounds double, ptr %list_value_base5404, i64 %98
  %list_value5410 = load double, ptr %list_value_ptr5405, align 8
  %print_inline_number_call5412 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5410)
  %print_list_next5414 = add nuw i32 %storemerge1091211112, 1
  %print_list_keep_going5395 = icmp ult i32 %print_list_next5414, %list_len5389
  br i1 %print_list_keep_going5395, label %print_list_body5392, label %print_list_after5393, !llvm.loop !17

print_list_after5393:                             ; preds = %print_list_body5392, %print_list_value5399.peel, %print_list5364
  %puts10913 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after5368

print_list_body5423:                              ; preds = %print_list_value5430.peel, %print_list_body5423
  %storemerge1090811110 = phi i32 [ %print_list_next5445, %print_list_body5423 ], [ 1, %print_list_value5430.peel ]
  %print_list_comma_call5431 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base5433 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5434 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5433, i64 %97
  %list_value_base5435 = load ptr, ptr %list_value_base_slot5434, align 8
  %99 = sext i32 %storemerge1090811110 to i64
  %list_value_ptr5436 = getelementptr inbounds double, ptr %list_value_base5435, i64 %99
  %list_value5441 = load double, ptr %list_value_ptr5436, align 8
  %print_inline_number_call5443 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5441)
  %print_list_next5445 = add nuw i32 %storemerge1090811110, 1
  %print_list_keep_going5426 = icmp ult i32 %print_list_next5445, %list_len5420
  br i1 %print_list_keep_going5426, label %print_list_body5423, label %print_tuple_close5447, !llvm.loop !18

print_tuple_single_comma5446:                     ; preds = %print_list_value5430.peel
  %putchar10909 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close5447

print_tuple_close5447:                            ; preds = %print_list_body5423, %print_tuple5365, %print_tuple_single_comma5446
  %puts10910 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after5368

list_table_grow5600:                              ; preds = %b402
  %list_table_is_empty5602 = icmp eq i32 %list_table_capacity5598, 0
  %list_table_doubled5603 = shl i32 %list_table_capacity5598, 1
  %list_table_new_capacity5604 = select i1 %list_table_is_empty5602, i32 256, i32 %list_table_doubled5603
  %list_table_ptr_bytes5605 = shl i32 %list_table_new_capacity5604, 3
  %list_table_i32_bytes5606 = shl i32 %list_table_new_capacity5604, 2
  %list_table_old5607 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new5608 = tail call ptr @realloc(ptr %list_table_old5607, i32 %list_table_ptr_bytes5605)
  store ptr %list_table_new5608, ptr @pyib_list_value_ptrs, align 8
  %list_table_old5609 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new5610 = tail call ptr @realloc(ptr %list_table_old5609, i32 %list_table_ptr_bytes5605)
  store ptr %list_table_new5610, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old5611 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new5612 = tail call ptr @realloc(ptr %list_table_old5611, i32 %list_table_i32_bytes5606)
  store ptr %list_table_new5612, ptr @pyib_list_lengths, align 8
  %list_table_old5613 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new5614 = tail call ptr @realloc(ptr %list_table_old5613, i32 %list_table_i32_bytes5606)
  store ptr %list_table_new5614, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity5604, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after5601

list_table_grow_after5601:                        ; preds = %list_table_grow5600, %b402
  %list_length_ptr_base5615 = load ptr, ptr @pyib_list_lengths, align 8
  %100 = sext i32 %list_id5596 to i64
  %list_length_ptr5616 = getelementptr inbounds i32, ptr %list_length_ptr_base5615, i64 %100
  store i32 0, ptr %list_length_ptr5616, align 4
  %list_capacity_ptr_base5617 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5618 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5617, i64 %100
  store i32 8, ptr %list_capacity_ptr5618, align 4
  %list_values_alloc5619 = tail call ptr @malloc(i32 64)
  %list_tags_alloc5620 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base5621 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5622 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5621, i64 %100
  %list_tag_base_slot_base5623 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5624 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5623, i64 %100
  store ptr %list_values_alloc5619, ptr %list_value_base_slot5622, align 8
  store ptr %list_tags_alloc5620, ptr %list_tag_base_slot5624, align 8
  %slice_in_range_neg563311117 = icmp sgt i32 %clamped_start5580, %clamped_end_hi5595
  br i1 %slice_in_range_neg563311117, label %slice_loop_body5629, label %slice_loop_after5630

slice_loop_body5629:                              ; preds = %list_table_grow_after5601, %list_grow_after5656
  %storemerge1081311118 = phi i32 [ %slice_next5681, %list_grow_after5656 ], [ %clamped_start5580, %list_table_grow_after5601 ]
  %list_value_base_slot_base5636 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5637 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5636, i64 %17
  %list_value_base5638 = load ptr, ptr %list_value_base_slot5637, align 8
  %101 = sext i32 %storemerge1081311118 to i64
  %list_value_ptr5639 = getelementptr inbounds double, ptr %list_value_base5638, i64 %101
  %list_tag_base_slot_base5640 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5641 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5640, i64 %17
  %list_tag_base5642 = load ptr, ptr %list_tag_base_slot5641, align 8
  %list_tag_ptr5643 = getelementptr inbounds i32, ptr %list_tag_base5642, i64 %101
  %list_value5644 = load double, ptr %list_value_ptr5639, align 8
  %list_tag5645 = load i32, ptr %list_tag_ptr5643, align 4
  %list_length_ptr_base5647 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5648 = getelementptr inbounds i32, ptr %list_length_ptr_base5647, i64 %100
  %list_len5649 = load i32, ptr %list_length_ptr5648, align 4
  %list_capacity_ptr_base5651 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5652 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5651, i64 %100
  %list_capacity5653 = load i32, ptr %list_capacity_ptr5652, align 4
  %list_needs_growth5654.not = icmp ult i32 %list_len5649, %list_capacity5653
  br i1 %list_needs_growth5654.not, label %list_grow_after5656, label %list_grow5655

slice_loop_after5630:                             ; preds = %list_grow_after5656, %list_table_grow_after5601
  %list_length_ptr_base5705 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5706 = getelementptr inbounds i32, ptr %list_length_ptr_base5705, i64 %100
  %list_len5707 = load i32, ptr %list_length_ptr5706, align 4
  %len_f645708 = uitofp i32 %list_len5707 to double
  %print_number_call5851 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f645708)
  %list_length_ptr_base5875 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5876 = getelementptr inbounds i32, ptr %list_length_ptr_base5875, i64 %100
  %list_len5877 = load i32, ptr %list_length_ptr5876, align 4
  %list_iter_len_f645878 = uitofp i32 %list_len5877 to double
  %iter_has_next_pos589711124.not = icmp eq i32 %list_len5877, 0
  br i1 %iter_has_next_pos589711124.not, label %b448, label %for432_yield.lr.ph

for432_yield.lr.ph:                               ; preds = %slice_loop_after5630
  %102 = sext i32 %list_id5596 to i64
  br label %for432_yield

list_grow5655:                                    ; preds = %slice_loop_body5629
  %list_capacity_doubled5657 = shl i32 %list_capacity5653, 1
  %list_required_capacity5658 = add i32 %list_len5649, 1
  %list_new_capacity5660 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled5657, i32 %list_required_capacity5658)
  %list_value_bytes5661 = shl i32 %list_new_capacity5660, 3
  %list_tag_bytes5662 = shl i32 %list_new_capacity5660, 2
  %list_value_base_slot5664 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5636, i64 %100
  %list_tag_base_slot5666 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5640, i64 %100
  %old_list_values5667 = load ptr, ptr %list_value_base_slot5664, align 8
  %old_list_tags5668 = load ptr, ptr %list_tag_base_slot5666, align 8
  %new_list_values5669 = tail call ptr @realloc(ptr %old_list_values5667, i32 %list_value_bytes5661)
  %new_list_tags5670 = tail call ptr @realloc(ptr %old_list_tags5668, i32 %list_tag_bytes5662)
  store ptr %new_list_values5669, ptr %list_value_base_slot5664, align 8
  store ptr %new_list_tags5670, ptr %list_tag_base_slot5666, align 8
  store i32 %list_new_capacity5660, ptr %list_capacity_ptr5652, align 4
  br label %list_grow_after5656

list_grow_after5656:                              ; preds = %list_grow5655, %slice_loop_body5629
  %list_value_base_slot_base5672 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5673 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5672, i64 %100
  %list_value_base5674 = load ptr, ptr %list_value_base_slot5673, align 8
  %103 = sext i32 %list_len5649 to i64
  %list_value_ptr5675 = getelementptr inbounds double, ptr %list_value_base5674, i64 %103
  %list_tag_base_slot_base5676 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5677 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5676, i64 %100
  %list_tag_base5678 = load ptr, ptr %list_tag_base_slot5677, align 8
  %list_tag_ptr5679 = getelementptr inbounds i32, ptr %list_tag_base5678, i64 %103
  store double %list_value5644, ptr %list_value_ptr5675, align 8
  store i32 %list_tag5645, ptr %list_tag_ptr5679, align 4
  %list_len_inc5680 = add i32 %list_len5649, 1
  store i32 %list_len_inc5680, ptr %list_length_ptr5648, align 4
  %slice_next5681 = add nsw i32 %storemerge1081311118, -1
  %slice_in_range_neg5633 = icmp sgt i32 %slice_next5681, %clamped_end_hi5595
  br i1 %slice_in_range_neg5633, label %slice_loop_body5629, label %slice_loop_after5630

for432_yield:                                     ; preds = %for432_yield.lr.ph, %print_after5953
  %iter_next59001112311125 = phi double [ 0.000000e+00, %for432_yield.lr.ph ], [ %iter_next5900, %print_after5953 ]
  %iter_next5900 = fadd double %iter_next59001112311125, 1.000000e+00
  %list_iter_index5911 = fptoui double %iter_next59001112311125 to i32
  %list_value_base_slot_base5913 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5914 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5913, i64 %102
  %list_value_base5915 = load ptr, ptr %list_value_base_slot5914, align 8
  %104 = sext i32 %list_iter_index5911 to i64
  %list_value_ptr5916 = getelementptr inbounds double, ptr %list_value_base5915, i64 %104
  %list_tag_base_slot_base5917 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5918 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5917, i64 %102
  %list_tag_base5919 = load ptr, ptr %list_tag_base_slot5918, align 8
  %list_tag_ptr5920 = getelementptr inbounds i32, ptr %list_tag_base5919, i64 %104
  %list_value5921 = load double, ptr %list_value_ptr5916, align 8
  %list_tag5922 = load i32, ptr %list_tag_ptr5920, align 4
  switch i32 %list_tag5922, label %print_number5952 [
    i32 1, label %print_bool5947
    i32 5, label %print_list5949
    i32 7, label %print_tuple5950
    i32 6, label %print_dict5951
    i32 4, label %print_after5953
  ]

print_bool5947:                                   ; preds = %for432_yield
  %bool_true5963 = fcmp ueq double %list_value5921, 0.000000e+00
  br i1 %bool_true5963, label %print_false5965, label %print_true5964

print_list5949:                                   ; preds = %for432_yield
  %putchar10899 = tail call i32 @putchar(i32 91)
  %list_len_id5971 = fptoui double %list_value5921 to i32
  %list_length_ptr_base5972 = load ptr, ptr @pyib_list_lengths, align 8
  %105 = sext i32 %list_len_id5971 to i64
  %list_length_ptr5973 = getelementptr inbounds i32, ptr %list_length_ptr_base5972, i64 %105
  %list_len5974 = load i32, ptr %list_length_ptr5973, align 4
  %print_list_keep_going598011121.not = icmp eq i32 %list_len5974, 0
  br i1 %print_list_keep_going598011121.not, label %print_list_after5978, label %print_list_value5984.peel

print_list_value5984.peel:                        ; preds = %print_list5949
  %list_value_base_slot_base5987.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5988.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5987.peel, i64 %105
  %list_value_base5989.peel = load ptr, ptr %list_value_base_slot5988.peel, align 8
  %list_value5995.peel = load double, ptr %list_value_base5989.peel, align 8
  %print_inline_number_call5997.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5995.peel)
  %print_list_keep_going5980.peel.not = icmp eq i32 %list_len5974, 1
  br i1 %print_list_keep_going5980.peel.not, label %print_list_after5978, label %print_list_body5977

print_tuple5950:                                  ; preds = %for432_yield
  %putchar10895 = tail call i32 @putchar(i32 40)
  %list_len_id6002 = fptoui double %list_value5921 to i32
  %list_length_ptr_base6003 = load ptr, ptr @pyib_list_lengths, align 8
  %106 = sext i32 %list_len_id6002 to i64
  %list_length_ptr6004 = getelementptr inbounds i32, ptr %list_length_ptr_base6003, i64 %106
  %list_len6005 = load i32, ptr %list_length_ptr6004, align 4
  %cond11247 = icmp eq i32 %list_len6005, 0
  br i1 %cond11247, label %print_tuple_close6032, label %print_list_value6015.peel

print_list_value6015.peel:                        ; preds = %print_tuple5950
  %list_value_base_slot_base6018.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6019.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6018.peel, i64 %106
  %list_value_base6020.peel = load ptr, ptr %list_value_base_slot6019.peel, align 8
  %list_value6026.peel = load double, ptr %list_value_base6020.peel, align 8
  %print_inline_number_call6028.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6026.peel)
  %cond11248 = icmp eq i32 %list_len6005, 1
  br i1 %cond11248, label %print_tuple_single_comma6031, label %print_list_body6008

print_dict5951:                                   ; preds = %for432_yield
  %putchar10894 = tail call i32 @putchar(i32 123)
  unreachable

print_number5952:                                 ; preds = %for432_yield
  %print_number_call6079 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value5921)
  br label %print_after5953

print_after5953:                                  ; preds = %for432_yield, %print_number5952, %print_tuple_close6032, %print_list_after5978, %print_false5965, %print_true5964
  %iter_has_next_pos5897 = fcmp olt double %iter_next5900, %list_iter_len_f645878
  br i1 %iter_has_next_pos5897, label %for432_yield, label %b448

print_true5964:                                   ; preds = %print_bool5947
  %puts10903 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after5953

print_false5965:                                  ; preds = %print_bool5947
  %puts10902 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after5953

print_list_body5977:                              ; preds = %print_list_value5984.peel, %print_list_body5977
  %storemerge1090011122 = phi i32 [ %print_list_next5999, %print_list_body5977 ], [ 1, %print_list_value5984.peel ]
  %print_list_comma_call5985 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base5987 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5988 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5987, i64 %105
  %list_value_base5989 = load ptr, ptr %list_value_base_slot5988, align 8
  %107 = sext i32 %storemerge1090011122 to i64
  %list_value_ptr5990 = getelementptr inbounds double, ptr %list_value_base5989, i64 %107
  %list_value5995 = load double, ptr %list_value_ptr5990, align 8
  %print_inline_number_call5997 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5995)
  %print_list_next5999 = add nuw i32 %storemerge1090011122, 1
  %print_list_keep_going5980 = icmp ult i32 %print_list_next5999, %list_len5974
  br i1 %print_list_keep_going5980, label %print_list_body5977, label %print_list_after5978, !llvm.loop !19

print_list_after5978:                             ; preds = %print_list_body5977, %print_list_value5984.peel, %print_list5949
  %puts10901 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after5953

print_list_body6008:                              ; preds = %print_list_value6015.peel, %print_list_body6008
  %storemerge1089611120 = phi i32 [ %print_list_next6030, %print_list_body6008 ], [ 1, %print_list_value6015.peel ]
  %print_list_comma_call6016 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base6018 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6019 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6018, i64 %106
  %list_value_base6020 = load ptr, ptr %list_value_base_slot6019, align 8
  %108 = sext i32 %storemerge1089611120 to i64
  %list_value_ptr6021 = getelementptr inbounds double, ptr %list_value_base6020, i64 %108
  %list_value6026 = load double, ptr %list_value_ptr6021, align 8
  %print_inline_number_call6028 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6026)
  %print_list_next6030 = add nuw i32 %storemerge1089611120, 1
  %print_list_keep_going6011 = icmp ult i32 %print_list_next6030, %list_len6005
  br i1 %print_list_keep_going6011, label %print_list_body6008, label %print_tuple_close6032, !llvm.loop !20

print_tuple_single_comma6031:                     ; preds = %print_list_value6015.peel
  %putchar10897 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close6032

print_tuple_close6032:                            ; preds = %print_list_body6008, %print_tuple5950, %print_tuple_single_comma6031
  %puts10898 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after5953

list_table_grow6175:                              ; preds = %b448
  %list_table_is_empty6177 = icmp eq i32 %list_table_capacity6173, 0
  %list_table_doubled6178 = shl i32 %list_table_capacity6173, 1
  %list_table_new_capacity6179 = select i1 %list_table_is_empty6177, i32 256, i32 %list_table_doubled6178
  %list_table_ptr_bytes6180 = shl i32 %list_table_new_capacity6179, 3
  %list_table_i32_bytes6181 = shl i32 %list_table_new_capacity6179, 2
  %list_table_old6182 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new6183 = tail call ptr @realloc(ptr %list_table_old6182, i32 %list_table_ptr_bytes6180)
  store ptr %list_table_new6183, ptr @pyib_list_value_ptrs, align 8
  %list_table_old6184 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new6185 = tail call ptr @realloc(ptr %list_table_old6184, i32 %list_table_ptr_bytes6180)
  store ptr %list_table_new6185, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old6186 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new6187 = tail call ptr @realloc(ptr %list_table_old6186, i32 %list_table_i32_bytes6181)
  store ptr %list_table_new6187, ptr @pyib_list_lengths, align 8
  %list_table_old6188 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6189 = tail call ptr @realloc(ptr %list_table_old6188, i32 %list_table_i32_bytes6181)
  store ptr %list_table_new6189, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity6179, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after6176

list_table_grow_after6176:                        ; preds = %list_table_grow6175, %b448
  %list_length_ptr_base6190 = load ptr, ptr @pyib_list_lengths, align 8
  %109 = sext i32 %list_id6171 to i64
  %list_length_ptr6191 = getelementptr inbounds i32, ptr %list_length_ptr_base6190, i64 %109
  store i32 0, ptr %list_length_ptr6191, align 4
  %list_capacity_ptr_base6192 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6193 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6192, i64 %109
  store i32 8, ptr %list_capacity_ptr6193, align 4
  %list_values_alloc6194 = tail call ptr @malloc(i32 64)
  %list_tags_alloc6195 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base6196 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6197 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6196, i64 %109
  %list_tag_base_slot_base6198 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6199 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6198, i64 %109
  store ptr %list_values_alloc6194, ptr %list_value_base_slot6197, align 8
  store ptr %list_tags_alloc6195, ptr %list_tag_base_slot6199, align 8
  %slice_in_range_pos620711127 = icmp slt i32 %clamped_start6155, %clamped_end_hi6170
  br i1 %slice_in_range_pos620711127, label %slice_loop_body6204, label %slice_loop_after6205

slice_loop_body6204:                              ; preds = %list_table_grow_after6176, %list_grow_after6231
  %storemerge1081411128 = phi i32 [ %slice_next6256, %list_grow_after6231 ], [ %clamped_start6155, %list_table_grow_after6176 ]
  %list_value_base_slot_base6211 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6212 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6211, i64 %17
  %list_value_base6213 = load ptr, ptr %list_value_base_slot6212, align 8
  %110 = zext nneg i32 %storemerge1081411128 to i64
  %list_value_ptr6214 = getelementptr inbounds nuw double, ptr %list_value_base6213, i64 %110
  %list_tag_base_slot_base6215 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6216 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6215, i64 %17
  %list_tag_base6217 = load ptr, ptr %list_tag_base_slot6216, align 8
  %list_tag_ptr6218 = getelementptr inbounds nuw i32, ptr %list_tag_base6217, i64 %110
  %list_value6219 = load double, ptr %list_value_ptr6214, align 8
  %list_tag6220 = load i32, ptr %list_tag_ptr6218, align 4
  %list_length_ptr_base6222 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6223 = getelementptr inbounds i32, ptr %list_length_ptr_base6222, i64 %109
  %list_len6224 = load i32, ptr %list_length_ptr6223, align 4
  %list_capacity_ptr_base6226 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6227 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6226, i64 %109
  %list_capacity6228 = load i32, ptr %list_capacity_ptr6227, align 4
  %list_needs_growth6229.not = icmp ult i32 %list_len6224, %list_capacity6228
  br i1 %list_needs_growth6229.not, label %list_grow_after6231, label %list_grow6230

slice_loop_after6205:                             ; preds = %list_grow_after6231, %list_table_grow_after6176
  %list_length_ptr_base6280 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6281 = getelementptr inbounds i32, ptr %list_length_ptr_base6280, i64 %109
  %list_len6282 = load i32, ptr %list_length_ptr6281, align 4
  %len_f646283 = uitofp i32 %list_len6282 to double
  %print_number_call6426 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f646283)
  %list_length_ptr_base6450 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6451 = getelementptr inbounds i32, ptr %list_length_ptr_base6450, i64 %109
  %list_len6452 = load i32, ptr %list_length_ptr6451, align 4
  %list_iter_len_f646453 = uitofp i32 %list_len6452 to double
  %iter_has_next_pos647211134.not = icmp eq i32 %list_len6452, 0
  br i1 %iter_has_next_pos647211134.not, label %b492, label %for476_yield.lr.ph

for476_yield.lr.ph:                               ; preds = %slice_loop_after6205
  %111 = sext i32 %list_id6171 to i64
  br label %for476_yield

list_grow6230:                                    ; preds = %slice_loop_body6204
  %list_capacity_doubled6232 = shl i32 %list_capacity6228, 1
  %list_required_capacity6233 = add i32 %list_len6224, 1
  %list_new_capacity6235 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled6232, i32 %list_required_capacity6233)
  %list_value_bytes6236 = shl i32 %list_new_capacity6235, 3
  %list_tag_bytes6237 = shl i32 %list_new_capacity6235, 2
  %list_value_base_slot6239 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6211, i64 %109
  %list_tag_base_slot6241 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6215, i64 %109
  %old_list_values6242 = load ptr, ptr %list_value_base_slot6239, align 8
  %old_list_tags6243 = load ptr, ptr %list_tag_base_slot6241, align 8
  %new_list_values6244 = tail call ptr @realloc(ptr %old_list_values6242, i32 %list_value_bytes6236)
  %new_list_tags6245 = tail call ptr @realloc(ptr %old_list_tags6243, i32 %list_tag_bytes6237)
  store ptr %new_list_values6244, ptr %list_value_base_slot6239, align 8
  store ptr %new_list_tags6245, ptr %list_tag_base_slot6241, align 8
  store i32 %list_new_capacity6235, ptr %list_capacity_ptr6227, align 4
  br label %list_grow_after6231

list_grow_after6231:                              ; preds = %list_grow6230, %slice_loop_body6204
  %list_value_base_slot_base6247 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6248 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6247, i64 %109
  %list_value_base6249 = load ptr, ptr %list_value_base_slot6248, align 8
  %112 = sext i32 %list_len6224 to i64
  %list_value_ptr6250 = getelementptr inbounds double, ptr %list_value_base6249, i64 %112
  %list_tag_base_slot_base6251 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6252 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6251, i64 %109
  %list_tag_base6253 = load ptr, ptr %list_tag_base_slot6252, align 8
  %list_tag_ptr6254 = getelementptr inbounds i32, ptr %list_tag_base6253, i64 %112
  store double %list_value6219, ptr %list_value_ptr6250, align 8
  store i32 %list_tag6220, ptr %list_tag_ptr6254, align 4
  %list_len_inc6255 = add i32 %list_len6224, 1
  store i32 %list_len_inc6255, ptr %list_length_ptr6223, align 4
  %slice_next6256 = add nuw nsw i32 %storemerge1081411128, 1
  %slice_in_range_pos6207 = icmp slt i32 %slice_next6256, %clamped_end_hi6170
  br i1 %slice_in_range_pos6207, label %slice_loop_body6204, label %slice_loop_after6205

for476_yield:                                     ; preds = %for476_yield.lr.ph, %print_after6528
  %iter_next64751113311135 = phi double [ 0.000000e+00, %for476_yield.lr.ph ], [ %iter_next6475, %print_after6528 ]
  %iter_next6475 = fadd double %iter_next64751113311135, 1.000000e+00
  %list_iter_index6486 = fptoui double %iter_next64751113311135 to i32
  %list_value_base_slot_base6488 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6489 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6488, i64 %111
  %list_value_base6490 = load ptr, ptr %list_value_base_slot6489, align 8
  %113 = sext i32 %list_iter_index6486 to i64
  %list_value_ptr6491 = getelementptr inbounds double, ptr %list_value_base6490, i64 %113
  %list_tag_base_slot_base6492 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6493 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6492, i64 %111
  %list_tag_base6494 = load ptr, ptr %list_tag_base_slot6493, align 8
  %list_tag_ptr6495 = getelementptr inbounds i32, ptr %list_tag_base6494, i64 %113
  %list_value6496 = load double, ptr %list_value_ptr6491, align 8
  %list_tag6497 = load i32, ptr %list_tag_ptr6495, align 4
  switch i32 %list_tag6497, label %print_number6527 [
    i32 1, label %print_bool6522
    i32 5, label %print_list6524
    i32 7, label %print_tuple6525
    i32 6, label %print_dict6526
    i32 4, label %print_after6528
  ]

print_bool6522:                                   ; preds = %for476_yield
  %bool_true6538 = fcmp ueq double %list_value6496, 0.000000e+00
  br i1 %bool_true6538, label %print_false6540, label %print_true6539

print_list6524:                                   ; preds = %for476_yield
  %putchar10887 = tail call i32 @putchar(i32 91)
  %list_len_id6546 = fptoui double %list_value6496 to i32
  %list_length_ptr_base6547 = load ptr, ptr @pyib_list_lengths, align 8
  %114 = sext i32 %list_len_id6546 to i64
  %list_length_ptr6548 = getelementptr inbounds i32, ptr %list_length_ptr_base6547, i64 %114
  %list_len6549 = load i32, ptr %list_length_ptr6548, align 4
  %print_list_keep_going655511131.not = icmp eq i32 %list_len6549, 0
  br i1 %print_list_keep_going655511131.not, label %print_list_after6553, label %print_list_value6559.peel

print_list_value6559.peel:                        ; preds = %print_list6524
  %list_value_base_slot_base6562.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6563.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6562.peel, i64 %114
  %list_value_base6564.peel = load ptr, ptr %list_value_base_slot6563.peel, align 8
  %list_value6570.peel = load double, ptr %list_value_base6564.peel, align 8
  %print_inline_number_call6572.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6570.peel)
  %print_list_keep_going6555.peel.not = icmp eq i32 %list_len6549, 1
  br i1 %print_list_keep_going6555.peel.not, label %print_list_after6553, label %print_list_body6552

print_tuple6525:                                  ; preds = %for476_yield
  %putchar10883 = tail call i32 @putchar(i32 40)
  %list_len_id6577 = fptoui double %list_value6496 to i32
  %list_length_ptr_base6578 = load ptr, ptr @pyib_list_lengths, align 8
  %115 = sext i32 %list_len_id6577 to i64
  %list_length_ptr6579 = getelementptr inbounds i32, ptr %list_length_ptr_base6578, i64 %115
  %list_len6580 = load i32, ptr %list_length_ptr6579, align 4
  %cond11249 = icmp eq i32 %list_len6580, 0
  br i1 %cond11249, label %print_tuple_close6607, label %print_list_value6590.peel

print_list_value6590.peel:                        ; preds = %print_tuple6525
  %list_value_base_slot_base6593.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6594.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6593.peel, i64 %115
  %list_value_base6595.peel = load ptr, ptr %list_value_base_slot6594.peel, align 8
  %list_value6601.peel = load double, ptr %list_value_base6595.peel, align 8
  %print_inline_number_call6603.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6601.peel)
  %cond11250 = icmp eq i32 %list_len6580, 1
  br i1 %cond11250, label %print_tuple_single_comma6606, label %print_list_body6583

print_dict6526:                                   ; preds = %for476_yield
  %putchar10882 = tail call i32 @putchar(i32 123)
  unreachable

print_number6527:                                 ; preds = %for476_yield
  %print_number_call6654 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value6496)
  br label %print_after6528

print_after6528:                                  ; preds = %for476_yield, %print_number6527, %print_tuple_close6607, %print_list_after6553, %print_false6540, %print_true6539
  %iter_has_next_pos6472 = fcmp olt double %iter_next6475, %list_iter_len_f646453
  br i1 %iter_has_next_pos6472, label %for476_yield, label %b492

print_true6539:                                   ; preds = %print_bool6522
  %puts10891 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after6528

print_false6540:                                  ; preds = %print_bool6522
  %puts10890 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after6528

print_list_body6552:                              ; preds = %print_list_value6559.peel, %print_list_body6552
  %storemerge1088811132 = phi i32 [ %print_list_next6574, %print_list_body6552 ], [ 1, %print_list_value6559.peel ]
  %print_list_comma_call6560 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base6562 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6563 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6562, i64 %114
  %list_value_base6564 = load ptr, ptr %list_value_base_slot6563, align 8
  %116 = sext i32 %storemerge1088811132 to i64
  %list_value_ptr6565 = getelementptr inbounds double, ptr %list_value_base6564, i64 %116
  %list_value6570 = load double, ptr %list_value_ptr6565, align 8
  %print_inline_number_call6572 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6570)
  %print_list_next6574 = add nuw i32 %storemerge1088811132, 1
  %print_list_keep_going6555 = icmp ult i32 %print_list_next6574, %list_len6549
  br i1 %print_list_keep_going6555, label %print_list_body6552, label %print_list_after6553, !llvm.loop !21

print_list_after6553:                             ; preds = %print_list_body6552, %print_list_value6559.peel, %print_list6524
  %puts10889 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after6528

print_list_body6583:                              ; preds = %print_list_value6590.peel, %print_list_body6583
  %storemerge1088411130 = phi i32 [ %print_list_next6605, %print_list_body6583 ], [ 1, %print_list_value6590.peel ]
  %print_list_comma_call6591 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base6593 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6594 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6593, i64 %115
  %list_value_base6595 = load ptr, ptr %list_value_base_slot6594, align 8
  %117 = sext i32 %storemerge1088411130 to i64
  %list_value_ptr6596 = getelementptr inbounds double, ptr %list_value_base6595, i64 %117
  %list_value6601 = load double, ptr %list_value_ptr6596, align 8
  %print_inline_number_call6603 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6601)
  %print_list_next6605 = add nuw i32 %storemerge1088411130, 1
  %print_list_keep_going6586 = icmp ult i32 %print_list_next6605, %list_len6580
  br i1 %print_list_keep_going6586, label %print_list_body6583, label %print_tuple_close6607, !llvm.loop !22

print_tuple_single_comma6606:                     ; preds = %print_list_value6590.peel
  %putchar10885 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close6607

print_tuple_close6607:                            ; preds = %print_list_body6583, %print_tuple6525, %print_tuple_single_comma6606
  %puts10886 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after6528

list_table_grow6750:                              ; preds = %b492
  %list_table_is_empty6752 = icmp eq i32 %list_table_capacity6748, 0
  %list_table_doubled6753 = shl i32 %list_table_capacity6748, 1
  %list_table_new_capacity6754 = select i1 %list_table_is_empty6752, i32 256, i32 %list_table_doubled6753
  %list_table_ptr_bytes6755 = shl i32 %list_table_new_capacity6754, 3
  %list_table_i32_bytes6756 = shl i32 %list_table_new_capacity6754, 2
  %list_table_old6757 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new6758 = tail call ptr @realloc(ptr %list_table_old6757, i32 %list_table_ptr_bytes6755)
  store ptr %list_table_new6758, ptr @pyib_list_value_ptrs, align 8
  %list_table_old6759 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new6760 = tail call ptr @realloc(ptr %list_table_old6759, i32 %list_table_ptr_bytes6755)
  store ptr %list_table_new6760, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old6761 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new6762 = tail call ptr @realloc(ptr %list_table_old6761, i32 %list_table_i32_bytes6756)
  store ptr %list_table_new6762, ptr @pyib_list_lengths, align 8
  %list_table_old6763 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6764 = tail call ptr @realloc(ptr %list_table_old6763, i32 %list_table_i32_bytes6756)
  store ptr %list_table_new6764, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity6754, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after6751

list_table_grow_after6751:                        ; preds = %list_table_grow6750, %b492
  %list_length_ptr_base6765 = load ptr, ptr @pyib_list_lengths, align 8
  %118 = sext i32 %list_id6746 to i64
  %list_length_ptr6766 = getelementptr inbounds i32, ptr %list_length_ptr_base6765, i64 %118
  store i32 0, ptr %list_length_ptr6766, align 4
  %list_capacity_ptr_base6767 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6768 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6767, i64 %118
  store i32 8, ptr %list_capacity_ptr6768, align 4
  %list_values_alloc6769 = tail call ptr @malloc(i32 64)
  %list_tags_alloc6770 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base6771 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6772 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6771, i64 %118
  %list_tag_base_slot_base6773 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6774 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6773, i64 %118
  store ptr %list_values_alloc6769, ptr %list_value_base_slot6772, align 8
  store ptr %list_tags_alloc6770, ptr %list_tag_base_slot6774, align 8
  %slice_in_range_pos678211137 = icmp slt i32 %clamped_start6730, %list_len6716
  br i1 %slice_in_range_pos678211137, label %slice_loop_body6779, label %slice_loop_after6780

slice_loop_body6779:                              ; preds = %list_table_grow_after6751, %list_grow_after6806
  %storemerge1081511138 = phi i32 [ %slice_next6831, %list_grow_after6806 ], [ %clamped_start6730, %list_table_grow_after6751 ]
  %list_value_base_slot_base6786 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6787 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6786, i64 %17
  %list_value_base6788 = load ptr, ptr %list_value_base_slot6787, align 8
  %119 = zext nneg i32 %storemerge1081511138 to i64
  %list_value_ptr6789 = getelementptr inbounds nuw double, ptr %list_value_base6788, i64 %119
  %list_tag_base_slot_base6790 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6791 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6790, i64 %17
  %list_tag_base6792 = load ptr, ptr %list_tag_base_slot6791, align 8
  %list_tag_ptr6793 = getelementptr inbounds nuw i32, ptr %list_tag_base6792, i64 %119
  %list_value6794 = load double, ptr %list_value_ptr6789, align 8
  %list_tag6795 = load i32, ptr %list_tag_ptr6793, align 4
  %list_length_ptr_base6797 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6798 = getelementptr inbounds i32, ptr %list_length_ptr_base6797, i64 %118
  %list_len6799 = load i32, ptr %list_length_ptr6798, align 4
  %list_capacity_ptr_base6801 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6802 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6801, i64 %118
  %list_capacity6803 = load i32, ptr %list_capacity_ptr6802, align 4
  %list_needs_growth6804.not = icmp ult i32 %list_len6799, %list_capacity6803
  br i1 %list_needs_growth6804.not, label %list_grow_after6806, label %list_grow6805

slice_loop_after6780:                             ; preds = %list_grow_after6806, %list_table_grow_after6751
  %list_length_ptr_base6855 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6856 = getelementptr inbounds i32, ptr %list_length_ptr_base6855, i64 %118
  %list_len6857 = load i32, ptr %list_length_ptr6856, align 4
  %len_f646858 = uitofp i32 %list_len6857 to double
  %print_number_call7001 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f646858)
  %list_length_ptr_base7025 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7026 = getelementptr inbounds i32, ptr %list_length_ptr_base7025, i64 %118
  %list_len7027 = load i32, ptr %list_length_ptr7026, align 4
  %list_iter_len_f647028 = uitofp i32 %list_len7027 to double
  %iter_has_next_pos704711144.not = icmp eq i32 %list_len7027, 0
  br i1 %iter_has_next_pos704711144.not, label %b536, label %for520_yield.lr.ph

for520_yield.lr.ph:                               ; preds = %slice_loop_after6780
  %120 = sext i32 %list_id6746 to i64
  br label %for520_yield

list_grow6805:                                    ; preds = %slice_loop_body6779
  %list_capacity_doubled6807 = shl i32 %list_capacity6803, 1
  %list_required_capacity6808 = add i32 %list_len6799, 1
  %list_new_capacity6810 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled6807, i32 %list_required_capacity6808)
  %list_value_bytes6811 = shl i32 %list_new_capacity6810, 3
  %list_tag_bytes6812 = shl i32 %list_new_capacity6810, 2
  %list_value_base_slot6814 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6786, i64 %118
  %list_tag_base_slot6816 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6790, i64 %118
  %old_list_values6817 = load ptr, ptr %list_value_base_slot6814, align 8
  %old_list_tags6818 = load ptr, ptr %list_tag_base_slot6816, align 8
  %new_list_values6819 = tail call ptr @realloc(ptr %old_list_values6817, i32 %list_value_bytes6811)
  %new_list_tags6820 = tail call ptr @realloc(ptr %old_list_tags6818, i32 %list_tag_bytes6812)
  store ptr %new_list_values6819, ptr %list_value_base_slot6814, align 8
  store ptr %new_list_tags6820, ptr %list_tag_base_slot6816, align 8
  store i32 %list_new_capacity6810, ptr %list_capacity_ptr6802, align 4
  br label %list_grow_after6806

list_grow_after6806:                              ; preds = %list_grow6805, %slice_loop_body6779
  %list_value_base_slot_base6822 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6823 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6822, i64 %118
  %list_value_base6824 = load ptr, ptr %list_value_base_slot6823, align 8
  %121 = sext i32 %list_len6799 to i64
  %list_value_ptr6825 = getelementptr inbounds double, ptr %list_value_base6824, i64 %121
  %list_tag_base_slot_base6826 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6827 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6826, i64 %118
  %list_tag_base6828 = load ptr, ptr %list_tag_base_slot6827, align 8
  %list_tag_ptr6829 = getelementptr inbounds i32, ptr %list_tag_base6828, i64 %121
  store double %list_value6794, ptr %list_value_ptr6825, align 8
  store i32 %list_tag6795, ptr %list_tag_ptr6829, align 4
  %list_len_inc6830 = add i32 %list_len6799, 1
  store i32 %list_len_inc6830, ptr %list_length_ptr6798, align 4
  %slice_next6831 = add nuw nsw i32 %storemerge1081511138, 1
  %slice_in_range_pos6782 = icmp slt i32 %slice_next6831, %list_len6716
  br i1 %slice_in_range_pos6782, label %slice_loop_body6779, label %slice_loop_after6780

for520_yield:                                     ; preds = %for520_yield.lr.ph, %print_after7103
  %iter_next70501114311145 = phi double [ 0.000000e+00, %for520_yield.lr.ph ], [ %iter_next7050, %print_after7103 ]
  %iter_next7050 = fadd double %iter_next70501114311145, 1.000000e+00
  %list_iter_index7061 = fptoui double %iter_next70501114311145 to i32
  %list_value_base_slot_base7063 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7064 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7063, i64 %120
  %list_value_base7065 = load ptr, ptr %list_value_base_slot7064, align 8
  %122 = sext i32 %list_iter_index7061 to i64
  %list_value_ptr7066 = getelementptr inbounds double, ptr %list_value_base7065, i64 %122
  %list_tag_base_slot_base7067 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7068 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7067, i64 %120
  %list_tag_base7069 = load ptr, ptr %list_tag_base_slot7068, align 8
  %list_tag_ptr7070 = getelementptr inbounds i32, ptr %list_tag_base7069, i64 %122
  %list_value7071 = load double, ptr %list_value_ptr7066, align 8
  %list_tag7072 = load i32, ptr %list_tag_ptr7070, align 4
  switch i32 %list_tag7072, label %print_number7102 [
    i32 1, label %print_bool7097
    i32 5, label %print_list7099
    i32 7, label %print_tuple7100
    i32 6, label %print_dict7101
    i32 4, label %print_after7103
  ]

print_bool7097:                                   ; preds = %for520_yield
  %bool_true7113 = fcmp ueq double %list_value7071, 0.000000e+00
  br i1 %bool_true7113, label %print_false7115, label %print_true7114

print_list7099:                                   ; preds = %for520_yield
  %putchar10875 = tail call i32 @putchar(i32 91)
  %list_len_id7121 = fptoui double %list_value7071 to i32
  %list_length_ptr_base7122 = load ptr, ptr @pyib_list_lengths, align 8
  %123 = sext i32 %list_len_id7121 to i64
  %list_length_ptr7123 = getelementptr inbounds i32, ptr %list_length_ptr_base7122, i64 %123
  %list_len7124 = load i32, ptr %list_length_ptr7123, align 4
  %print_list_keep_going713011141.not = icmp eq i32 %list_len7124, 0
  br i1 %print_list_keep_going713011141.not, label %print_list_after7128, label %print_list_value7134.peel

print_list_value7134.peel:                        ; preds = %print_list7099
  %list_value_base_slot_base7137.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7138.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7137.peel, i64 %123
  %list_value_base7139.peel = load ptr, ptr %list_value_base_slot7138.peel, align 8
  %list_value7145.peel = load double, ptr %list_value_base7139.peel, align 8
  %print_inline_number_call7147.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7145.peel)
  %print_list_keep_going7130.peel.not = icmp eq i32 %list_len7124, 1
  br i1 %print_list_keep_going7130.peel.not, label %print_list_after7128, label %print_list_body7127

print_tuple7100:                                  ; preds = %for520_yield
  %putchar10871 = tail call i32 @putchar(i32 40)
  %list_len_id7152 = fptoui double %list_value7071 to i32
  %list_length_ptr_base7153 = load ptr, ptr @pyib_list_lengths, align 8
  %124 = sext i32 %list_len_id7152 to i64
  %list_length_ptr7154 = getelementptr inbounds i32, ptr %list_length_ptr_base7153, i64 %124
  %list_len7155 = load i32, ptr %list_length_ptr7154, align 4
  %cond11251 = icmp eq i32 %list_len7155, 0
  br i1 %cond11251, label %print_tuple_close7182, label %print_list_value7165.peel

print_list_value7165.peel:                        ; preds = %print_tuple7100
  %list_value_base_slot_base7168.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7169.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7168.peel, i64 %124
  %list_value_base7170.peel = load ptr, ptr %list_value_base_slot7169.peel, align 8
  %list_value7176.peel = load double, ptr %list_value_base7170.peel, align 8
  %print_inline_number_call7178.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7176.peel)
  %cond11252 = icmp eq i32 %list_len7155, 1
  br i1 %cond11252, label %print_tuple_single_comma7181, label %print_list_body7158

print_dict7101:                                   ; preds = %for520_yield
  %putchar10870 = tail call i32 @putchar(i32 123)
  unreachable

print_number7102:                                 ; preds = %for520_yield
  %print_number_call7229 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value7071)
  br label %print_after7103

print_after7103:                                  ; preds = %for520_yield, %print_number7102, %print_tuple_close7182, %print_list_after7128, %print_false7115, %print_true7114
  %iter_has_next_pos7047 = fcmp olt double %iter_next7050, %list_iter_len_f647028
  br i1 %iter_has_next_pos7047, label %for520_yield, label %b536

print_true7114:                                   ; preds = %print_bool7097
  %puts10879 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after7103

print_false7115:                                  ; preds = %print_bool7097
  %puts10878 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after7103

print_list_body7127:                              ; preds = %print_list_value7134.peel, %print_list_body7127
  %storemerge1087611142 = phi i32 [ %print_list_next7149, %print_list_body7127 ], [ 1, %print_list_value7134.peel ]
  %print_list_comma_call7135 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base7137 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7138 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7137, i64 %123
  %list_value_base7139 = load ptr, ptr %list_value_base_slot7138, align 8
  %125 = sext i32 %storemerge1087611142 to i64
  %list_value_ptr7140 = getelementptr inbounds double, ptr %list_value_base7139, i64 %125
  %list_value7145 = load double, ptr %list_value_ptr7140, align 8
  %print_inline_number_call7147 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7145)
  %print_list_next7149 = add nuw i32 %storemerge1087611142, 1
  %print_list_keep_going7130 = icmp ult i32 %print_list_next7149, %list_len7124
  br i1 %print_list_keep_going7130, label %print_list_body7127, label %print_list_after7128, !llvm.loop !23

print_list_after7128:                             ; preds = %print_list_body7127, %print_list_value7134.peel, %print_list7099
  %puts10877 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after7103

print_list_body7158:                              ; preds = %print_list_value7165.peel, %print_list_body7158
  %storemerge1087211140 = phi i32 [ %print_list_next7180, %print_list_body7158 ], [ 1, %print_list_value7165.peel ]
  %print_list_comma_call7166 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base7168 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7169 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7168, i64 %124
  %list_value_base7170 = load ptr, ptr %list_value_base_slot7169, align 8
  %126 = sext i32 %storemerge1087211140 to i64
  %list_value_ptr7171 = getelementptr inbounds double, ptr %list_value_base7170, i64 %126
  %list_value7176 = load double, ptr %list_value_ptr7171, align 8
  %print_inline_number_call7178 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7176)
  %print_list_next7180 = add nuw i32 %storemerge1087211140, 1
  %print_list_keep_going7161 = icmp ult i32 %print_list_next7180, %list_len7155
  br i1 %print_list_keep_going7161, label %print_list_body7158, label %print_tuple_close7182, !llvm.loop !24

print_tuple_single_comma7181:                     ; preds = %print_list_value7165.peel
  %putchar10873 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close7182

print_tuple_close7182:                            ; preds = %print_list_body7158, %print_tuple7100, %print_tuple_single_comma7181
  %puts10874 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after7103

list_table_grow7325:                              ; preds = %b536
  %list_table_is_empty7327 = icmp eq i32 %list_table_capacity7323, 0
  %list_table_doubled7328 = shl i32 %list_table_capacity7323, 1
  %list_table_new_capacity7329 = select i1 %list_table_is_empty7327, i32 256, i32 %list_table_doubled7328
  %list_table_ptr_bytes7330 = shl i32 %list_table_new_capacity7329, 3
  %list_table_i32_bytes7331 = shl i32 %list_table_new_capacity7329, 2
  %list_table_old7332 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new7333 = tail call ptr @realloc(ptr %list_table_old7332, i32 %list_table_ptr_bytes7330)
  store ptr %list_table_new7333, ptr @pyib_list_value_ptrs, align 8
  %list_table_old7334 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new7335 = tail call ptr @realloc(ptr %list_table_old7334, i32 %list_table_ptr_bytes7330)
  store ptr %list_table_new7335, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old7336 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new7337 = tail call ptr @realloc(ptr %list_table_old7336, i32 %list_table_i32_bytes7331)
  store ptr %list_table_new7337, ptr @pyib_list_lengths, align 8
  %list_table_old7338 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new7339 = tail call ptr @realloc(ptr %list_table_old7338, i32 %list_table_i32_bytes7331)
  store ptr %list_table_new7339, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity7329, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after7326

list_table_grow_after7326:                        ; preds = %list_table_grow7325, %b536
  %list_length_ptr_base7340 = load ptr, ptr @pyib_list_lengths, align 8
  %127 = sext i32 %list_id7321 to i64
  %list_length_ptr7341 = getelementptr inbounds i32, ptr %list_length_ptr_base7340, i64 %127
  store i32 0, ptr %list_length_ptr7341, align 4
  %list_capacity_ptr_base7342 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7343 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7342, i64 %127
  store i32 8, ptr %list_capacity_ptr7343, align 4
  %list_values_alloc7344 = tail call ptr @malloc(i32 64)
  %list_tags_alloc7345 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base7346 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7347 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7346, i64 %127
  %list_tag_base_slot_base7348 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7349 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7348, i64 %127
  store ptr %list_values_alloc7344, ptr %list_value_base_slot7347, align 8
  store ptr %list_tags_alloc7345, ptr %list_tag_base_slot7349, align 8
  %slice_in_range_pos735711147 = icmp sgt i32 %clamped_end_hi7320, 0
  br i1 %slice_in_range_pos735711147, label %slice_loop_body7354, label %slice_loop_after7355

slice_loop_body7354:                              ; preds = %list_table_grow_after7326, %list_grow_after7381
  %storemerge1081611148 = phi i32 [ %slice_next7406, %list_grow_after7381 ], [ 0, %list_table_grow_after7326 ]
  %list_value_base_slot_base7361 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7362 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7361, i64 %17
  %list_value_base7363 = load ptr, ptr %list_value_base_slot7362, align 8
  %128 = zext nneg i32 %storemerge1081611148 to i64
  %list_value_ptr7364 = getelementptr inbounds nuw double, ptr %list_value_base7363, i64 %128
  %list_tag_base_slot_base7365 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7366 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7365, i64 %17
  %list_tag_base7367 = load ptr, ptr %list_tag_base_slot7366, align 8
  %list_tag_ptr7368 = getelementptr inbounds nuw i32, ptr %list_tag_base7367, i64 %128
  %list_value7369 = load double, ptr %list_value_ptr7364, align 8
  %list_tag7370 = load i32, ptr %list_tag_ptr7368, align 4
  %list_length_ptr_base7372 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7373 = getelementptr inbounds i32, ptr %list_length_ptr_base7372, i64 %127
  %list_len7374 = load i32, ptr %list_length_ptr7373, align 4
  %list_capacity_ptr_base7376 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7377 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7376, i64 %127
  %list_capacity7378 = load i32, ptr %list_capacity_ptr7377, align 4
  %list_needs_growth7379.not = icmp ult i32 %list_len7374, %list_capacity7378
  br i1 %list_needs_growth7379.not, label %list_grow_after7381, label %list_grow7380

slice_loop_after7355:                             ; preds = %list_grow_after7381, %list_table_grow_after7326
  %list_length_ptr_base7430 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7431 = getelementptr inbounds i32, ptr %list_length_ptr_base7430, i64 %127
  %list_len7432 = load i32, ptr %list_length_ptr7431, align 4
  %len_f647433 = uitofp i32 %list_len7432 to double
  %print_number_call7576 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f647433)
  %list_length_ptr_base7600 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7601 = getelementptr inbounds i32, ptr %list_length_ptr_base7600, i64 %127
  %list_len7602 = load i32, ptr %list_length_ptr7601, align 4
  %list_iter_len_f647603 = uitofp i32 %list_len7602 to double
  %iter_has_next_pos762211154.not = icmp eq i32 %list_len7602, 0
  br i1 %iter_has_next_pos762211154.not, label %b580, label %for564_yield.lr.ph

for564_yield.lr.ph:                               ; preds = %slice_loop_after7355
  %129 = sext i32 %list_id7321 to i64
  br label %for564_yield

list_grow7380:                                    ; preds = %slice_loop_body7354
  %list_capacity_doubled7382 = shl i32 %list_capacity7378, 1
  %list_required_capacity7383 = add i32 %list_len7374, 1
  %list_new_capacity7385 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled7382, i32 %list_required_capacity7383)
  %list_value_bytes7386 = shl i32 %list_new_capacity7385, 3
  %list_tag_bytes7387 = shl i32 %list_new_capacity7385, 2
  %list_value_base_slot7389 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7361, i64 %127
  %list_tag_base_slot7391 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7365, i64 %127
  %old_list_values7392 = load ptr, ptr %list_value_base_slot7389, align 8
  %old_list_tags7393 = load ptr, ptr %list_tag_base_slot7391, align 8
  %new_list_values7394 = tail call ptr @realloc(ptr %old_list_values7392, i32 %list_value_bytes7386)
  %new_list_tags7395 = tail call ptr @realloc(ptr %old_list_tags7393, i32 %list_tag_bytes7387)
  store ptr %new_list_values7394, ptr %list_value_base_slot7389, align 8
  store ptr %new_list_tags7395, ptr %list_tag_base_slot7391, align 8
  store i32 %list_new_capacity7385, ptr %list_capacity_ptr7377, align 4
  br label %list_grow_after7381

list_grow_after7381:                              ; preds = %list_grow7380, %slice_loop_body7354
  %list_value_base_slot_base7397 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7398 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7397, i64 %127
  %list_value_base7399 = load ptr, ptr %list_value_base_slot7398, align 8
  %130 = sext i32 %list_len7374 to i64
  %list_value_ptr7400 = getelementptr inbounds double, ptr %list_value_base7399, i64 %130
  %list_tag_base_slot_base7401 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7402 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7401, i64 %127
  %list_tag_base7403 = load ptr, ptr %list_tag_base_slot7402, align 8
  %list_tag_ptr7404 = getelementptr inbounds i32, ptr %list_tag_base7403, i64 %130
  store double %list_value7369, ptr %list_value_ptr7400, align 8
  store i32 %list_tag7370, ptr %list_tag_ptr7404, align 4
  %list_len_inc7405 = add i32 %list_len7374, 1
  store i32 %list_len_inc7405, ptr %list_length_ptr7373, align 4
  %slice_next7406 = add nuw nsw i32 %storemerge1081611148, 1
  %slice_in_range_pos7357 = icmp slt i32 %slice_next7406, %clamped_end_hi7320
  br i1 %slice_in_range_pos7357, label %slice_loop_body7354, label %slice_loop_after7355

for564_yield:                                     ; preds = %for564_yield.lr.ph, %print_after7678
  %iter_next76251115311155 = phi double [ 0.000000e+00, %for564_yield.lr.ph ], [ %iter_next7625, %print_after7678 ]
  %iter_next7625 = fadd double %iter_next76251115311155, 1.000000e+00
  %list_iter_index7636 = fptoui double %iter_next76251115311155 to i32
  %list_value_base_slot_base7638 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7639 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7638, i64 %129
  %list_value_base7640 = load ptr, ptr %list_value_base_slot7639, align 8
  %131 = sext i32 %list_iter_index7636 to i64
  %list_value_ptr7641 = getelementptr inbounds double, ptr %list_value_base7640, i64 %131
  %list_tag_base_slot_base7642 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7643 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7642, i64 %129
  %list_tag_base7644 = load ptr, ptr %list_tag_base_slot7643, align 8
  %list_tag_ptr7645 = getelementptr inbounds i32, ptr %list_tag_base7644, i64 %131
  %list_value7646 = load double, ptr %list_value_ptr7641, align 8
  %list_tag7647 = load i32, ptr %list_tag_ptr7645, align 4
  switch i32 %list_tag7647, label %print_number7677 [
    i32 1, label %print_bool7672
    i32 5, label %print_list7674
    i32 7, label %print_tuple7675
    i32 6, label %print_dict7676
    i32 4, label %print_after7678
  ]

print_bool7672:                                   ; preds = %for564_yield
  %bool_true7688 = fcmp ueq double %list_value7646, 0.000000e+00
  br i1 %bool_true7688, label %print_false7690, label %print_true7689

print_list7674:                                   ; preds = %for564_yield
  %putchar10863 = tail call i32 @putchar(i32 91)
  %list_len_id7696 = fptoui double %list_value7646 to i32
  %list_length_ptr_base7697 = load ptr, ptr @pyib_list_lengths, align 8
  %132 = sext i32 %list_len_id7696 to i64
  %list_length_ptr7698 = getelementptr inbounds i32, ptr %list_length_ptr_base7697, i64 %132
  %list_len7699 = load i32, ptr %list_length_ptr7698, align 4
  %print_list_keep_going770511151.not = icmp eq i32 %list_len7699, 0
  br i1 %print_list_keep_going770511151.not, label %print_list_after7703, label %print_list_value7709.peel

print_list_value7709.peel:                        ; preds = %print_list7674
  %list_value_base_slot_base7712.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7713.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7712.peel, i64 %132
  %list_value_base7714.peel = load ptr, ptr %list_value_base_slot7713.peel, align 8
  %list_value7720.peel = load double, ptr %list_value_base7714.peel, align 8
  %print_inline_number_call7722.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7720.peel)
  %print_list_keep_going7705.peel.not = icmp eq i32 %list_len7699, 1
  br i1 %print_list_keep_going7705.peel.not, label %print_list_after7703, label %print_list_body7702

print_tuple7675:                                  ; preds = %for564_yield
  %putchar10859 = tail call i32 @putchar(i32 40)
  %list_len_id7727 = fptoui double %list_value7646 to i32
  %list_length_ptr_base7728 = load ptr, ptr @pyib_list_lengths, align 8
  %133 = sext i32 %list_len_id7727 to i64
  %list_length_ptr7729 = getelementptr inbounds i32, ptr %list_length_ptr_base7728, i64 %133
  %list_len7730 = load i32, ptr %list_length_ptr7729, align 4
  %cond11253 = icmp eq i32 %list_len7730, 0
  br i1 %cond11253, label %print_tuple_close7757, label %print_list_value7740.peel

print_list_value7740.peel:                        ; preds = %print_tuple7675
  %list_value_base_slot_base7743.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7744.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7743.peel, i64 %133
  %list_value_base7745.peel = load ptr, ptr %list_value_base_slot7744.peel, align 8
  %list_value7751.peel = load double, ptr %list_value_base7745.peel, align 8
  %print_inline_number_call7753.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7751.peel)
  %cond11254 = icmp eq i32 %list_len7730, 1
  br i1 %cond11254, label %print_tuple_single_comma7756, label %print_list_body7733

print_dict7676:                                   ; preds = %for564_yield
  %putchar10858 = tail call i32 @putchar(i32 123)
  unreachable

print_number7677:                                 ; preds = %for564_yield
  %print_number_call7804 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value7646)
  br label %print_after7678

print_after7678:                                  ; preds = %for564_yield, %print_number7677, %print_tuple_close7757, %print_list_after7703, %print_false7690, %print_true7689
  %iter_has_next_pos7622 = fcmp olt double %iter_next7625, %list_iter_len_f647603
  br i1 %iter_has_next_pos7622, label %for564_yield, label %b580

print_true7689:                                   ; preds = %print_bool7672
  %puts10867 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after7678

print_false7690:                                  ; preds = %print_bool7672
  %puts10866 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after7678

print_list_body7702:                              ; preds = %print_list_value7709.peel, %print_list_body7702
  %storemerge1086411152 = phi i32 [ %print_list_next7724, %print_list_body7702 ], [ 1, %print_list_value7709.peel ]
  %print_list_comma_call7710 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base7712 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7713 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7712, i64 %132
  %list_value_base7714 = load ptr, ptr %list_value_base_slot7713, align 8
  %134 = sext i32 %storemerge1086411152 to i64
  %list_value_ptr7715 = getelementptr inbounds double, ptr %list_value_base7714, i64 %134
  %list_value7720 = load double, ptr %list_value_ptr7715, align 8
  %print_inline_number_call7722 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7720)
  %print_list_next7724 = add nuw i32 %storemerge1086411152, 1
  %print_list_keep_going7705 = icmp ult i32 %print_list_next7724, %list_len7699
  br i1 %print_list_keep_going7705, label %print_list_body7702, label %print_list_after7703, !llvm.loop !25

print_list_after7703:                             ; preds = %print_list_body7702, %print_list_value7709.peel, %print_list7674
  %puts10865 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after7678

print_list_body7733:                              ; preds = %print_list_value7740.peel, %print_list_body7733
  %storemerge1086011150 = phi i32 [ %print_list_next7755, %print_list_body7733 ], [ 1, %print_list_value7740.peel ]
  %print_list_comma_call7741 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base7743 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7744 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7743, i64 %133
  %list_value_base7745 = load ptr, ptr %list_value_base_slot7744, align 8
  %135 = sext i32 %storemerge1086011150 to i64
  %list_value_ptr7746 = getelementptr inbounds double, ptr %list_value_base7745, i64 %135
  %list_value7751 = load double, ptr %list_value_ptr7746, align 8
  %print_inline_number_call7753 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7751)
  %print_list_next7755 = add nuw i32 %storemerge1086011150, 1
  %print_list_keep_going7736 = icmp ult i32 %print_list_next7755, %list_len7730
  br i1 %print_list_keep_going7736, label %print_list_body7733, label %print_tuple_close7757, !llvm.loop !26

print_tuple_single_comma7756:                     ; preds = %print_list_value7740.peel
  %putchar10861 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close7757

print_tuple_close7757:                            ; preds = %print_list_body7733, %print_tuple7675, %print_tuple_single_comma7756
  %puts10862 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after7678

list_table_grow7910:                              ; preds = %b580
  %list_table_is_empty7912 = icmp eq i32 %list_table_capacity7908, 0
  %list_table_doubled7913 = shl i32 %list_table_capacity7908, 1
  %list_table_new_capacity7914 = select i1 %list_table_is_empty7912, i32 256, i32 %list_table_doubled7913
  %list_table_ptr_bytes7915 = shl i32 %list_table_new_capacity7914, 3
  %list_table_i32_bytes7916 = shl i32 %list_table_new_capacity7914, 2
  %list_table_old7917 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new7918 = tail call ptr @realloc(ptr %list_table_old7917, i32 %list_table_ptr_bytes7915)
  store ptr %list_table_new7918, ptr @pyib_list_value_ptrs, align 8
  %list_table_old7919 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new7920 = tail call ptr @realloc(ptr %list_table_old7919, i32 %list_table_ptr_bytes7915)
  store ptr %list_table_new7920, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old7921 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new7922 = tail call ptr @realloc(ptr %list_table_old7921, i32 %list_table_i32_bytes7916)
  store ptr %list_table_new7922, ptr @pyib_list_lengths, align 8
  %list_table_old7923 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new7924 = tail call ptr @realloc(ptr %list_table_old7923, i32 %list_table_i32_bytes7916)
  store ptr %list_table_new7924, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity7914, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after7911

list_table_grow_after7911:                        ; preds = %list_table_grow7910, %b580
  %list_length_ptr_base7925 = load ptr, ptr @pyib_list_lengths, align 8
  %136 = sext i32 %list_id7906 to i64
  %list_length_ptr7926 = getelementptr inbounds i32, ptr %list_length_ptr_base7925, i64 %136
  store i32 0, ptr %list_length_ptr7926, align 4
  %list_capacity_ptr_base7927 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7928 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7927, i64 %136
  store i32 8, ptr %list_capacity_ptr7928, align 4
  %list_values_alloc7929 = tail call ptr @malloc(i32 64)
  %list_tags_alloc7930 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base7931 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7932 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7931, i64 %136
  %list_tag_base_slot_base7933 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7934 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7933, i64 %136
  store ptr %list_values_alloc7929, ptr %list_value_base_slot7932, align 8
  store ptr %list_tags_alloc7930, ptr %list_tag_base_slot7934, align 8
  %slice_in_range_neg794311157 = icmp sgt i32 %clamped_start7890, %clamped_end_hi7905
  br i1 %slice_in_range_neg794311157, label %slice_loop_body7939, label %slice_loop_after7940

slice_loop_body7939:                              ; preds = %list_table_grow_after7911, %list_grow_after7966
  %storemerge1081711158 = phi i32 [ %slice_next7991, %list_grow_after7966 ], [ %clamped_start7890, %list_table_grow_after7911 ]
  %list_value_base_slot_base7946 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7947 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7946, i64 %17
  %list_value_base7948 = load ptr, ptr %list_value_base_slot7947, align 8
  %137 = sext i32 %storemerge1081711158 to i64
  %list_value_ptr7949 = getelementptr inbounds double, ptr %list_value_base7948, i64 %137
  %list_tag_base_slot_base7950 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7951 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7950, i64 %17
  %list_tag_base7952 = load ptr, ptr %list_tag_base_slot7951, align 8
  %list_tag_ptr7953 = getelementptr inbounds i32, ptr %list_tag_base7952, i64 %137
  %list_value7954 = load double, ptr %list_value_ptr7949, align 8
  %list_tag7955 = load i32, ptr %list_tag_ptr7953, align 4
  %list_length_ptr_base7957 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7958 = getelementptr inbounds i32, ptr %list_length_ptr_base7957, i64 %136
  %list_len7959 = load i32, ptr %list_length_ptr7958, align 4
  %list_capacity_ptr_base7961 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7962 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7961, i64 %136
  %list_capacity7963 = load i32, ptr %list_capacity_ptr7962, align 4
  %list_needs_growth7964.not = icmp ult i32 %list_len7959, %list_capacity7963
  br i1 %list_needs_growth7964.not, label %list_grow_after7966, label %list_grow7965

slice_loop_after7940:                             ; preds = %list_grow_after7966, %list_table_grow_after7911
  %list_length_ptr_base8015 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8016 = getelementptr inbounds i32, ptr %list_length_ptr_base8015, i64 %136
  %list_len8017 = load i32, ptr %list_length_ptr8016, align 4
  %len_f648018 = uitofp i32 %list_len8017 to double
  %print_number_call8161 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f648018)
  %list_length_ptr_base8185 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8186 = getelementptr inbounds i32, ptr %list_length_ptr_base8185, i64 %136
  %list_len8187 = load i32, ptr %list_length_ptr8186, align 4
  %list_iter_len_f648188 = uitofp i32 %list_len8187 to double
  %iter_has_next_pos820711164.not = icmp eq i32 %list_len8187, 0
  br i1 %iter_has_next_pos820711164.not, label %b626, label %for610_yield.lr.ph

for610_yield.lr.ph:                               ; preds = %slice_loop_after7940
  %138 = sext i32 %list_id7906 to i64
  br label %for610_yield

list_grow7965:                                    ; preds = %slice_loop_body7939
  %list_capacity_doubled7967 = shl i32 %list_capacity7963, 1
  %list_required_capacity7968 = add i32 %list_len7959, 1
  %list_new_capacity7970 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled7967, i32 %list_required_capacity7968)
  %list_value_bytes7971 = shl i32 %list_new_capacity7970, 3
  %list_tag_bytes7972 = shl i32 %list_new_capacity7970, 2
  %list_value_base_slot7974 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7946, i64 %136
  %list_tag_base_slot7976 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7950, i64 %136
  %old_list_values7977 = load ptr, ptr %list_value_base_slot7974, align 8
  %old_list_tags7978 = load ptr, ptr %list_tag_base_slot7976, align 8
  %new_list_values7979 = tail call ptr @realloc(ptr %old_list_values7977, i32 %list_value_bytes7971)
  %new_list_tags7980 = tail call ptr @realloc(ptr %old_list_tags7978, i32 %list_tag_bytes7972)
  store ptr %new_list_values7979, ptr %list_value_base_slot7974, align 8
  store ptr %new_list_tags7980, ptr %list_tag_base_slot7976, align 8
  store i32 %list_new_capacity7970, ptr %list_capacity_ptr7962, align 4
  br label %list_grow_after7966

list_grow_after7966:                              ; preds = %list_grow7965, %slice_loop_body7939
  %list_value_base_slot_base7982 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7983 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7982, i64 %136
  %list_value_base7984 = load ptr, ptr %list_value_base_slot7983, align 8
  %139 = sext i32 %list_len7959 to i64
  %list_value_ptr7985 = getelementptr inbounds double, ptr %list_value_base7984, i64 %139
  %list_tag_base_slot_base7986 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7987 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7986, i64 %136
  %list_tag_base7988 = load ptr, ptr %list_tag_base_slot7987, align 8
  %list_tag_ptr7989 = getelementptr inbounds i32, ptr %list_tag_base7988, i64 %139
  store double %list_value7954, ptr %list_value_ptr7985, align 8
  store i32 %list_tag7955, ptr %list_tag_ptr7989, align 4
  %list_len_inc7990 = add i32 %list_len7959, 1
  store i32 %list_len_inc7990, ptr %list_length_ptr7958, align 4
  %slice_next7991 = add nsw i32 %storemerge1081711158, -1
  %slice_in_range_neg7943 = icmp sgt i32 %slice_next7991, %clamped_end_hi7905
  br i1 %slice_in_range_neg7943, label %slice_loop_body7939, label %slice_loop_after7940

for610_yield:                                     ; preds = %for610_yield.lr.ph, %print_after8263
  %iter_next82101116311165 = phi double [ 0.000000e+00, %for610_yield.lr.ph ], [ %iter_next8210, %print_after8263 ]
  %iter_next8210 = fadd double %iter_next82101116311165, 1.000000e+00
  %list_iter_index8221 = fptoui double %iter_next82101116311165 to i32
  %list_value_base_slot_base8223 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8224 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8223, i64 %138
  %list_value_base8225 = load ptr, ptr %list_value_base_slot8224, align 8
  %140 = sext i32 %list_iter_index8221 to i64
  %list_value_ptr8226 = getelementptr inbounds double, ptr %list_value_base8225, i64 %140
  %list_tag_base_slot_base8227 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8228 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8227, i64 %138
  %list_tag_base8229 = load ptr, ptr %list_tag_base_slot8228, align 8
  %list_tag_ptr8230 = getelementptr inbounds i32, ptr %list_tag_base8229, i64 %140
  %list_value8231 = load double, ptr %list_value_ptr8226, align 8
  %list_tag8232 = load i32, ptr %list_tag_ptr8230, align 4
  switch i32 %list_tag8232, label %print_number8262 [
    i32 1, label %print_bool8257
    i32 5, label %print_list8259
    i32 7, label %print_tuple8260
    i32 6, label %print_dict8261
    i32 4, label %print_after8263
  ]

print_bool8257:                                   ; preds = %for610_yield
  %bool_true8273 = fcmp ueq double %list_value8231, 0.000000e+00
  br i1 %bool_true8273, label %print_false8275, label %print_true8274

print_list8259:                                   ; preds = %for610_yield
  %putchar10851 = tail call i32 @putchar(i32 91)
  %list_len_id8281 = fptoui double %list_value8231 to i32
  %list_length_ptr_base8282 = load ptr, ptr @pyib_list_lengths, align 8
  %141 = sext i32 %list_len_id8281 to i64
  %list_length_ptr8283 = getelementptr inbounds i32, ptr %list_length_ptr_base8282, i64 %141
  %list_len8284 = load i32, ptr %list_length_ptr8283, align 4
  %print_list_keep_going829011161.not = icmp eq i32 %list_len8284, 0
  br i1 %print_list_keep_going829011161.not, label %print_list_after8288, label %print_list_value8294.peel

print_list_value8294.peel:                        ; preds = %print_list8259
  %list_value_base_slot_base8297.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8298.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8297.peel, i64 %141
  %list_value_base8299.peel = load ptr, ptr %list_value_base_slot8298.peel, align 8
  %list_value8305.peel = load double, ptr %list_value_base8299.peel, align 8
  %print_inline_number_call8307.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8305.peel)
  %print_list_keep_going8290.peel.not = icmp eq i32 %list_len8284, 1
  br i1 %print_list_keep_going8290.peel.not, label %print_list_after8288, label %print_list_body8287

print_tuple8260:                                  ; preds = %for610_yield
  %putchar10847 = tail call i32 @putchar(i32 40)
  %list_len_id8312 = fptoui double %list_value8231 to i32
  %list_length_ptr_base8313 = load ptr, ptr @pyib_list_lengths, align 8
  %142 = sext i32 %list_len_id8312 to i64
  %list_length_ptr8314 = getelementptr inbounds i32, ptr %list_length_ptr_base8313, i64 %142
  %list_len8315 = load i32, ptr %list_length_ptr8314, align 4
  %cond11255 = icmp eq i32 %list_len8315, 0
  br i1 %cond11255, label %print_tuple_close8342, label %print_list_value8325.peel

print_list_value8325.peel:                        ; preds = %print_tuple8260
  %list_value_base_slot_base8328.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8329.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8328.peel, i64 %142
  %list_value_base8330.peel = load ptr, ptr %list_value_base_slot8329.peel, align 8
  %list_value8336.peel = load double, ptr %list_value_base8330.peel, align 8
  %print_inline_number_call8338.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8336.peel)
  %cond11256 = icmp eq i32 %list_len8315, 1
  br i1 %cond11256, label %print_tuple_single_comma8341, label %print_list_body8318

print_dict8261:                                   ; preds = %for610_yield
  %putchar10846 = tail call i32 @putchar(i32 123)
  unreachable

print_number8262:                                 ; preds = %for610_yield
  %print_number_call8389 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value8231)
  br label %print_after8263

print_after8263:                                  ; preds = %for610_yield, %print_number8262, %print_tuple_close8342, %print_list_after8288, %print_false8275, %print_true8274
  %iter_has_next_pos8207 = fcmp olt double %iter_next8210, %list_iter_len_f648188
  br i1 %iter_has_next_pos8207, label %for610_yield, label %b626

print_true8274:                                   ; preds = %print_bool8257
  %puts10855 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after8263

print_false8275:                                  ; preds = %print_bool8257
  %puts10854 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after8263

print_list_body8287:                              ; preds = %print_list_value8294.peel, %print_list_body8287
  %storemerge1085211162 = phi i32 [ %print_list_next8309, %print_list_body8287 ], [ 1, %print_list_value8294.peel ]
  %print_list_comma_call8295 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base8297 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8298 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8297, i64 %141
  %list_value_base8299 = load ptr, ptr %list_value_base_slot8298, align 8
  %143 = sext i32 %storemerge1085211162 to i64
  %list_value_ptr8300 = getelementptr inbounds double, ptr %list_value_base8299, i64 %143
  %list_value8305 = load double, ptr %list_value_ptr8300, align 8
  %print_inline_number_call8307 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8305)
  %print_list_next8309 = add nuw i32 %storemerge1085211162, 1
  %print_list_keep_going8290 = icmp ult i32 %print_list_next8309, %list_len8284
  br i1 %print_list_keep_going8290, label %print_list_body8287, label %print_list_after8288, !llvm.loop !27

print_list_after8288:                             ; preds = %print_list_body8287, %print_list_value8294.peel, %print_list8259
  %puts10853 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after8263

print_list_body8318:                              ; preds = %print_list_value8325.peel, %print_list_body8318
  %storemerge1084811160 = phi i32 [ %print_list_next8340, %print_list_body8318 ], [ 1, %print_list_value8325.peel ]
  %print_list_comma_call8326 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base8328 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8329 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8328, i64 %142
  %list_value_base8330 = load ptr, ptr %list_value_base_slot8329, align 8
  %144 = sext i32 %storemerge1084811160 to i64
  %list_value_ptr8331 = getelementptr inbounds double, ptr %list_value_base8330, i64 %144
  %list_value8336 = load double, ptr %list_value_ptr8331, align 8
  %print_inline_number_call8338 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8336)
  %print_list_next8340 = add nuw i32 %storemerge1084811160, 1
  %print_list_keep_going8321 = icmp ult i32 %print_list_next8340, %list_len8315
  br i1 %print_list_keep_going8321, label %print_list_body8318, label %print_tuple_close8342, !llvm.loop !28

print_tuple_single_comma8341:                     ; preds = %print_list_value8325.peel
  %putchar10849 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close8342

print_tuple_close8342:                            ; preds = %print_list_body8318, %print_tuple8260, %print_tuple_single_comma8341
  %puts10850 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after8263

list_table_grow8485:                              ; preds = %b626
  %list_table_is_empty8487 = icmp eq i32 %list_table_capacity8483, 0
  %list_table_doubled8488 = shl i32 %list_table_capacity8483, 1
  %list_table_new_capacity8489 = select i1 %list_table_is_empty8487, i32 256, i32 %list_table_doubled8488
  %list_table_ptr_bytes8490 = shl i32 %list_table_new_capacity8489, 3
  %list_table_i32_bytes8491 = shl i32 %list_table_new_capacity8489, 2
  %list_table_old8492 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new8493 = tail call ptr @realloc(ptr %list_table_old8492, i32 %list_table_ptr_bytes8490)
  store ptr %list_table_new8493, ptr @pyib_list_value_ptrs, align 8
  %list_table_old8494 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new8495 = tail call ptr @realloc(ptr %list_table_old8494, i32 %list_table_ptr_bytes8490)
  store ptr %list_table_new8495, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old8496 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new8497 = tail call ptr @realloc(ptr %list_table_old8496, i32 %list_table_i32_bytes8491)
  store ptr %list_table_new8497, ptr @pyib_list_lengths, align 8
  %list_table_old8498 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new8499 = tail call ptr @realloc(ptr %list_table_old8498, i32 %list_table_i32_bytes8491)
  store ptr %list_table_new8499, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity8489, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after8486

list_table_grow_after8486:                        ; preds = %list_table_grow8485, %b626
  %list_length_ptr_base8500 = load ptr, ptr @pyib_list_lengths, align 8
  %145 = sext i32 %list_id8481 to i64
  %list_length_ptr8501 = getelementptr inbounds i32, ptr %list_length_ptr_base8500, i64 %145
  store i32 0, ptr %list_length_ptr8501, align 4
  %list_capacity_ptr_base8502 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8503 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8502, i64 %145
  store i32 8, ptr %list_capacity_ptr8503, align 4
  %list_values_alloc8504 = tail call ptr @malloc(i32 64)
  %list_tags_alloc8505 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base8506 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8507 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8506, i64 %145
  %list_tag_base_slot_base8508 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8509 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8508, i64 %145
  store ptr %list_values_alloc8504, ptr %list_value_base_slot8507, align 8
  store ptr %list_tags_alloc8505, ptr %list_tag_base_slot8509, align 8
  %slice_in_range_pos851711167 = icmp sgt i32 %list_len8451, 4
  br i1 %slice_in_range_pos851711167, label %slice_loop_body8514, label %slice_loop_after8515

slice_loop_body8514:                              ; preds = %list_table_grow_after8486
  %list_value_base_slot_base8521 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8522 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8521, i64 %17
  %list_value_base8523 = load ptr, ptr %list_value_base_slot8522, align 8
  %list_value_ptr8524 = getelementptr inbounds nuw i8, ptr %list_value_base8523, i64 32
  %list_tag_base_slot_base8525 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8526 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8525, i64 %17
  %list_tag_base8527 = load ptr, ptr %list_tag_base_slot8526, align 8
  %list_tag_ptr8528 = getelementptr inbounds nuw i8, ptr %list_tag_base8527, i64 16
  %list_value8529 = load double, ptr %list_value_ptr8524, align 8
  %list_tag8530 = load i32, ptr %list_tag_ptr8528, align 4
  %list_length_ptr_base8532 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8533 = getelementptr inbounds i32, ptr %list_length_ptr_base8532, i64 %145
  %list_len8534 = load i32, ptr %list_length_ptr8533, align 4
  %list_capacity_ptr_base8536 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8537 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8536, i64 %145
  %list_capacity8538 = load i32, ptr %list_capacity_ptr8537, align 4
  %list_needs_growth8539.not = icmp ult i32 %list_len8534, %list_capacity8538
  br i1 %list_needs_growth8539.not, label %list_grow_after8541, label %list_grow8540

slice_loop_after8515:                             ; preds = %list_grow_after8541, %list_table_grow_after8486
  %list_length_ptr_base8590 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8591 = getelementptr inbounds i32, ptr %list_length_ptr_base8590, i64 %145
  %list_len8592 = load i32, ptr %list_length_ptr8591, align 4
  %len_f648593 = uitofp i32 %list_len8592 to double
  %print_number_call8736 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f648593)
  %list_length_ptr_base8760 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8761 = getelementptr inbounds i32, ptr %list_length_ptr_base8760, i64 %145
  %list_len8762 = load i32, ptr %list_length_ptr8761, align 4
  %list_iter_len_f648763 = uitofp i32 %list_len8762 to double
  %iter_has_next_pos878211176.not = icmp eq i32 %list_len8762, 0
  br i1 %iter_has_next_pos878211176.not, label %b670, label %for654_yield.lr.ph

for654_yield.lr.ph:                               ; preds = %slice_loop_after8515
  %146 = sext i32 %list_id8481 to i64
  br label %for654_yield

list_grow8540:                                    ; preds = %slice_loop_body8514
  %list_capacity_doubled8542 = shl i32 %list_capacity8538, 1
  %list_required_capacity8543 = add i32 %list_len8534, 1
  %list_new_capacity8545 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled8542, i32 %list_required_capacity8543)
  %list_value_bytes8546 = shl i32 %list_new_capacity8545, 3
  %list_tag_bytes8547 = shl i32 %list_new_capacity8545, 2
  %list_value_base_slot8549 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8521, i64 %145
  %list_tag_base_slot8551 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8525, i64 %145
  %old_list_values8552 = load ptr, ptr %list_value_base_slot8549, align 8
  %old_list_tags8553 = load ptr, ptr %list_tag_base_slot8551, align 8
  %new_list_values8554 = tail call ptr @realloc(ptr %old_list_values8552, i32 %list_value_bytes8546)
  %new_list_tags8555 = tail call ptr @realloc(ptr %old_list_tags8553, i32 %list_tag_bytes8547)
  store ptr %new_list_values8554, ptr %list_value_base_slot8549, align 8
  store ptr %new_list_tags8555, ptr %list_tag_base_slot8551, align 8
  store i32 %list_new_capacity8545, ptr %list_capacity_ptr8537, align 4
  br label %list_grow_after8541

list_grow_after8541:                              ; preds = %list_grow8540, %slice_loop_body8514
  %list_value_base_slot_base8557 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8558 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8557, i64 %145
  %list_value_base8559 = load ptr, ptr %list_value_base_slot8558, align 8
  %147 = sext i32 %list_len8534 to i64
  %list_value_ptr8560 = getelementptr inbounds double, ptr %list_value_base8559, i64 %147
  %list_tag_base_slot_base8561 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8562 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8561, i64 %145
  %list_tag_base8563 = load ptr, ptr %list_tag_base_slot8562, align 8
  %list_tag_ptr8564 = getelementptr inbounds i32, ptr %list_tag_base8563, i64 %147
  store double %list_value8529, ptr %list_value_ptr8560, align 8
  store i32 %list_tag8530, ptr %list_tag_ptr8564, align 4
  %list_len_inc8565 = add i32 %list_len8534, 1
  store i32 %list_len_inc8565, ptr %list_length_ptr8533, align 4
  br label %slice_loop_after8515

for654_yield:                                     ; preds = %for654_yield.lr.ph, %print_after8838
  %iter_next87851117511179 = phi double [ 0.000000e+00, %for654_yield.lr.ph ], [ %iter_next8785, %print_after8838 ]
  %iter_next8785 = fadd double %iter_next87851117511179, 1.000000e+00
  %list_iter_index8796 = fptoui double %iter_next87851117511179 to i32
  %list_value_base_slot_base8798 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8799 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8798, i64 %146
  %list_value_base8800 = load ptr, ptr %list_value_base_slot8799, align 8
  %148 = sext i32 %list_iter_index8796 to i64
  %list_value_ptr8801 = getelementptr inbounds double, ptr %list_value_base8800, i64 %148
  %list_tag_base_slot_base8802 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8803 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8802, i64 %146
  %list_tag_base8804 = load ptr, ptr %list_tag_base_slot8803, align 8
  %list_tag_ptr8805 = getelementptr inbounds i32, ptr %list_tag_base8804, i64 %148
  %list_value8806 = load double, ptr %list_value_ptr8801, align 8
  %list_tag8807 = load i32, ptr %list_tag_ptr8805, align 4
  switch i32 %list_tag8807, label %print_number8837 [
    i32 1, label %print_bool8832
    i32 5, label %print_list8834
    i32 7, label %print_tuple8835
    i32 6, label %print_dict8836
    i32 4, label %print_after8838
  ]

print_bool8832:                                   ; preds = %for654_yield
  %bool_true8848 = fcmp ueq double %list_value8806, 0.000000e+00
  br i1 %bool_true8848, label %print_false8850, label %print_true8849

print_list8834:                                   ; preds = %for654_yield
  %putchar10839 = tail call i32 @putchar(i32 91)
  %list_len_id8856 = fptoui double %list_value8806 to i32
  %list_length_ptr_base8857 = load ptr, ptr @pyib_list_lengths, align 8
  %149 = sext i32 %list_len_id8856 to i64
  %list_length_ptr8858 = getelementptr inbounds i32, ptr %list_length_ptr_base8857, i64 %149
  %list_len8859 = load i32, ptr %list_length_ptr8858, align 4
  %print_list_keep_going886511172.not = icmp eq i32 %list_len8859, 0
  br i1 %print_list_keep_going886511172.not, label %print_list_after8863, label %print_list_value8869.peel

print_list_value8869.peel:                        ; preds = %print_list8834
  %list_value_base_slot_base8872.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8873.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8872.peel, i64 %149
  %list_value_base8874.peel = load ptr, ptr %list_value_base_slot8873.peel, align 8
  %list_value8880.peel = load double, ptr %list_value_base8874.peel, align 8
  %print_inline_number_call8882.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8880.peel)
  %print_list_keep_going8865.peel.not = icmp eq i32 %list_len8859, 1
  br i1 %print_list_keep_going8865.peel.not, label %print_list_after8863, label %print_list_body8862

print_tuple8835:                                  ; preds = %for654_yield
  %putchar10835 = tail call i32 @putchar(i32 40)
  %list_len_id8887 = fptoui double %list_value8806 to i32
  %list_length_ptr_base8888 = load ptr, ptr @pyib_list_lengths, align 8
  %150 = sext i32 %list_len_id8887 to i64
  %list_length_ptr8889 = getelementptr inbounds i32, ptr %list_length_ptr_base8888, i64 %150
  %list_len8890 = load i32, ptr %list_length_ptr8889, align 4
  %cond11257 = icmp eq i32 %list_len8890, 0
  br i1 %cond11257, label %print_tuple_close8917, label %print_list_value8900.peel

print_list_value8900.peel:                        ; preds = %print_tuple8835
  %list_value_base_slot_base8903.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8904.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8903.peel, i64 %150
  %list_value_base8905.peel = load ptr, ptr %list_value_base_slot8904.peel, align 8
  %list_value8911.peel = load double, ptr %list_value_base8905.peel, align 8
  %print_inline_number_call8913.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8911.peel)
  %cond11258 = icmp eq i32 %list_len8890, 1
  br i1 %cond11258, label %print_tuple_single_comma8916, label %print_list_body8893

print_dict8836:                                   ; preds = %for654_yield
  %putchar10834 = tail call i32 @putchar(i32 123)
  unreachable

print_number8837:                                 ; preds = %for654_yield
  %print_number_call8964 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value8806)
  br label %print_after8838

print_after8838:                                  ; preds = %for654_yield, %print_number8837, %print_tuple_close8917, %print_list_after8863, %print_false8850, %print_true8849
  %iter_has_next_pos8782 = fcmp olt double %iter_next8785, %list_iter_len_f648763
  br i1 %iter_has_next_pos8782, label %for654_yield, label %b670

print_true8849:                                   ; preds = %print_bool8832
  %puts10843 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after8838

print_false8850:                                  ; preds = %print_bool8832
  %puts10842 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after8838

print_list_body8862:                              ; preds = %print_list_value8869.peel, %print_list_body8862
  %storemerge1084011173 = phi i32 [ %print_list_next8884, %print_list_body8862 ], [ 1, %print_list_value8869.peel ]
  %print_list_comma_call8870 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base8872 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8873 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8872, i64 %149
  %list_value_base8874 = load ptr, ptr %list_value_base_slot8873, align 8
  %151 = sext i32 %storemerge1084011173 to i64
  %list_value_ptr8875 = getelementptr inbounds double, ptr %list_value_base8874, i64 %151
  %list_value8880 = load double, ptr %list_value_ptr8875, align 8
  %print_inline_number_call8882 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8880)
  %print_list_next8884 = add nuw i32 %storemerge1084011173, 1
  %print_list_keep_going8865 = icmp ult i32 %print_list_next8884, %list_len8859
  br i1 %print_list_keep_going8865, label %print_list_body8862, label %print_list_after8863, !llvm.loop !29

print_list_after8863:                             ; preds = %print_list_body8862, %print_list_value8869.peel, %print_list8834
  %puts10841 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after8838

print_list_body8893:                              ; preds = %print_list_value8900.peel, %print_list_body8893
  %storemerge1083611170 = phi i32 [ %print_list_next8915, %print_list_body8893 ], [ 1, %print_list_value8900.peel ]
  %print_list_comma_call8901 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base8903 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8904 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8903, i64 %150
  %list_value_base8905 = load ptr, ptr %list_value_base_slot8904, align 8
  %152 = sext i32 %storemerge1083611170 to i64
  %list_value_ptr8906 = getelementptr inbounds double, ptr %list_value_base8905, i64 %152
  %list_value8911 = load double, ptr %list_value_ptr8906, align 8
  %print_inline_number_call8913 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8911)
  %print_list_next8915 = add nuw i32 %storemerge1083611170, 1
  %print_list_keep_going8896 = icmp ult i32 %print_list_next8915, %list_len8890
  br i1 %print_list_keep_going8896, label %print_list_body8893, label %print_tuple_close8917, !llvm.loop !30

print_tuple_single_comma8916:                     ; preds = %print_list_value8900.peel
  %putchar10837 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close8917

print_tuple_close8917:                            ; preds = %print_list_body8893, %print_tuple8835, %print_tuple_single_comma8916
  %puts10838 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after8838

list_table_grow9060:                              ; preds = %b670
  %list_table_is_empty9062 = icmp eq i32 %list_table_capacity9058, 0
  %list_table_doubled9063 = shl i32 %list_table_capacity9058, 1
  %list_table_new_capacity9064 = select i1 %list_table_is_empty9062, i32 256, i32 %list_table_doubled9063
  %list_table_ptr_bytes9065 = shl i32 %list_table_new_capacity9064, 3
  %list_table_i32_bytes9066 = shl i32 %list_table_new_capacity9064, 2
  %list_table_old9067 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9068 = tail call ptr @realloc(ptr %list_table_old9067, i32 %list_table_ptr_bytes9065)
  store ptr %list_table_new9068, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9069 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9070 = tail call ptr @realloc(ptr %list_table_old9069, i32 %list_table_ptr_bytes9065)
  store ptr %list_table_new9070, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9071 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9072 = tail call ptr @realloc(ptr %list_table_old9071, i32 %list_table_i32_bytes9066)
  store ptr %list_table_new9072, ptr @pyib_list_lengths, align 8
  %list_table_old9073 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9074 = tail call ptr @realloc(ptr %list_table_old9073, i32 %list_table_i32_bytes9066)
  store ptr %list_table_new9074, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9064, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9061

list_table_grow_after9061:                        ; preds = %list_table_grow9060, %b670
  %list_length_ptr_base9075 = load ptr, ptr @pyib_list_lengths, align 8
  %153 = sext i32 %list_id9056 to i64
  %list_length_ptr9076 = getelementptr inbounds i32, ptr %list_length_ptr_base9075, i64 %153
  store i32 0, ptr %list_length_ptr9076, align 4
  %list_capacity_ptr_base9077 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9078 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9077, i64 %153
  store i32 8, ptr %list_capacity_ptr9078, align 4
  %list_values_alloc9079 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9080 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9081 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9082 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9081, i64 %153
  %list_tag_base_slot_base9083 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9084 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9083, i64 %153
  store ptr %list_values_alloc9079, ptr %list_value_base_slot9082, align 8
  store ptr %list_tags_alloc9080, ptr %list_tag_base_slot9084, align 8
  %list_length_ptr_base9165 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9166 = getelementptr inbounds i32, ptr %list_length_ptr_base9165, i64 %153
  %list_len9167 = load i32, ptr %list_length_ptr9166, align 4
  %len_f649168 = uitofp i32 %list_len9167 to double
  %print_number_call9311 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f649168)
  %list_length_ptr_base9371 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9372 = getelementptr inbounds i32, ptr %list_length_ptr_base9371, i64 %17
  %list_len9373 = load i32, ptr %list_length_ptr9372, align 4
  %clamped_end_hi9402 = tail call i32 @llvm.smin.i32(i32 %list_len9373, i32 30)
  %list_id9403 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9404 = add i32 %list_id9403, 1
  store i32 %next_list_id9404, ptr @pyib_next_list_id, align 4
  %list_table_capacity9405 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9406.not = icmp ult i32 %list_id9403, %list_table_capacity9405
  br i1 %list_table_needs_growth9406.not, label %list_table_grow_after9408, label %list_table_grow9407

list_table_grow9407:                              ; preds = %list_table_grow_after9061
  %list_table_is_empty9409 = icmp eq i32 %list_table_capacity9405, 0
  %list_table_doubled9410 = shl i32 %list_table_capacity9405, 1
  %list_table_new_capacity9411 = select i1 %list_table_is_empty9409, i32 256, i32 %list_table_doubled9410
  %list_table_ptr_bytes9412 = shl i32 %list_table_new_capacity9411, 3
  %list_table_i32_bytes9413 = shl i32 %list_table_new_capacity9411, 2
  %list_table_old9414 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9415 = tail call ptr @realloc(ptr %list_table_old9414, i32 %list_table_ptr_bytes9412)
  store ptr %list_table_new9415, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9416 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9417 = tail call ptr @realloc(ptr %list_table_old9416, i32 %list_table_ptr_bytes9412)
  store ptr %list_table_new9417, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9418 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9419 = tail call ptr @realloc(ptr %list_table_old9418, i32 %list_table_i32_bytes9413)
  store ptr %list_table_new9419, ptr @pyib_list_lengths, align 8
  %list_table_old9420 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9421 = tail call ptr @realloc(ptr %list_table_old9420, i32 %list_table_i32_bytes9413)
  store ptr %list_table_new9421, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9411, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9408

list_table_grow_after9408:                        ; preds = %list_table_grow9407, %list_table_grow_after9061
  %list_length_ptr_base9422 = load ptr, ptr @pyib_list_lengths, align 8
  %154 = sext i32 %list_id9403 to i64
  %list_length_ptr9423 = getelementptr inbounds i32, ptr %list_length_ptr_base9422, i64 %154
  store i32 0, ptr %list_length_ptr9423, align 4
  %list_capacity_ptr_base9424 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9425 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9424, i64 %154
  store i32 8, ptr %list_capacity_ptr9425, align 4
  %list_values_alloc9426 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9427 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9428 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9429 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9428, i64 %154
  %list_tag_base_slot_base9430 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9431 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9430, i64 %154
  store ptr %list_values_alloc9426, ptr %list_value_base_slot9429, align 8
  store ptr %list_tags_alloc9427, ptr %list_tag_base_slot9431, align 8
  %slice_in_range_pos943911182 = icmp sgt i32 %list_len9373, 20
  br i1 %slice_in_range_pos943911182, label %slice_loop_body9436, label %slice_loop_after9437

slice_loop_body9436:                              ; preds = %list_table_grow_after9408, %list_grow_after9463
  %storemerge1082011183 = phi i32 [ %slice_next9488, %list_grow_after9463 ], [ 20, %list_table_grow_after9408 ]
  %list_value_base_slot_base9443 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9444 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9443, i64 %17
  %list_value_base9445 = load ptr, ptr %list_value_base_slot9444, align 8
  %155 = zext nneg i32 %storemerge1082011183 to i64
  %list_value_ptr9446 = getelementptr inbounds nuw double, ptr %list_value_base9445, i64 %155
  %list_tag_base_slot_base9447 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9448 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9447, i64 %17
  %list_tag_base9449 = load ptr, ptr %list_tag_base_slot9448, align 8
  %list_tag_ptr9450 = getelementptr inbounds nuw i32, ptr %list_tag_base9449, i64 %155
  %list_value9451 = load double, ptr %list_value_ptr9446, align 8
  %list_tag9452 = load i32, ptr %list_tag_ptr9450, align 4
  %list_length_ptr_base9454 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9455 = getelementptr inbounds i32, ptr %list_length_ptr_base9454, i64 %154
  %list_len9456 = load i32, ptr %list_length_ptr9455, align 4
  %list_capacity_ptr_base9458 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9459 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9458, i64 %154
  %list_capacity9460 = load i32, ptr %list_capacity_ptr9459, align 4
  %list_needs_growth9461.not = icmp ult i32 %list_len9456, %list_capacity9460
  br i1 %list_needs_growth9461.not, label %list_grow_after9463, label %list_grow9462

slice_loop_after9437:                             ; preds = %list_grow_after9463, %list_table_grow_after9408
  %list_length_ptr_base9512 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9513 = getelementptr inbounds i32, ptr %list_length_ptr_base9512, i64 %154
  %list_len9514 = load i32, ptr %list_length_ptr9513, align 4
  %len_f649515 = uitofp i32 %list_len9514 to double
  %print_number_call9658 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f649515)
  %list_length_ptr_base9718 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9719 = getelementptr inbounds i32, ptr %list_length_ptr_base9718, i64 %17
  %list_len9720 = load i32, ptr %list_length_ptr9719, align 4
  %clamped_end_hi9749 = tail call i32 @llvm.smin.i32(i32 %list_len9720, i32 20)
  %list_id9750 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9751 = add i32 %list_id9750, 1
  store i32 %next_list_id9751, ptr @pyib_next_list_id, align 4
  %list_table_capacity9752 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9753.not = icmp ult i32 %list_id9750, %list_table_capacity9752
  br i1 %list_table_needs_growth9753.not, label %list_table_grow_after9755, label %list_table_grow9754

list_grow9462:                                    ; preds = %slice_loop_body9436
  %list_capacity_doubled9464 = shl i32 %list_capacity9460, 1
  %list_required_capacity9465 = add i32 %list_len9456, 1
  %list_new_capacity9467 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled9464, i32 %list_required_capacity9465)
  %list_value_bytes9468 = shl i32 %list_new_capacity9467, 3
  %list_tag_bytes9469 = shl i32 %list_new_capacity9467, 2
  %list_value_base_slot9471 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9443, i64 %154
  %list_tag_base_slot9473 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9447, i64 %154
  %old_list_values9474 = load ptr, ptr %list_value_base_slot9471, align 8
  %old_list_tags9475 = load ptr, ptr %list_tag_base_slot9473, align 8
  %new_list_values9476 = tail call ptr @realloc(ptr %old_list_values9474, i32 %list_value_bytes9468)
  %new_list_tags9477 = tail call ptr @realloc(ptr %old_list_tags9475, i32 %list_tag_bytes9469)
  store ptr %new_list_values9476, ptr %list_value_base_slot9471, align 8
  store ptr %new_list_tags9477, ptr %list_tag_base_slot9473, align 8
  store i32 %list_new_capacity9467, ptr %list_capacity_ptr9459, align 4
  br label %list_grow_after9463

list_grow_after9463:                              ; preds = %list_grow9462, %slice_loop_body9436
  %list_value_base_slot_base9479 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9480 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9479, i64 %154
  %list_value_base9481 = load ptr, ptr %list_value_base_slot9480, align 8
  %156 = sext i32 %list_len9456 to i64
  %list_value_ptr9482 = getelementptr inbounds double, ptr %list_value_base9481, i64 %156
  %list_tag_base_slot_base9483 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9484 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9483, i64 %154
  %list_tag_base9485 = load ptr, ptr %list_tag_base_slot9484, align 8
  %list_tag_ptr9486 = getelementptr inbounds i32, ptr %list_tag_base9485, i64 %156
  store double %list_value9451, ptr %list_value_ptr9482, align 8
  store i32 %list_tag9452, ptr %list_tag_ptr9486, align 4
  %list_len_inc9487 = add i32 %list_len9456, 1
  store i32 %list_len_inc9487, ptr %list_length_ptr9455, align 4
  %slice_next9488 = add nuw nsw i32 %storemerge1082011183, 1
  %slice_in_range_pos9439 = icmp slt i32 %slice_next9488, %clamped_end_hi9402
  br i1 %slice_in_range_pos9439, label %slice_loop_body9436, label %slice_loop_after9437

list_table_grow9754:                              ; preds = %slice_loop_after9437
  %list_table_is_empty9756 = icmp eq i32 %list_table_capacity9752, 0
  %list_table_doubled9757 = shl i32 %list_table_capacity9752, 1
  %list_table_new_capacity9758 = select i1 %list_table_is_empty9756, i32 256, i32 %list_table_doubled9757
  %list_table_ptr_bytes9759 = shl i32 %list_table_new_capacity9758, 3
  %list_table_i32_bytes9760 = shl i32 %list_table_new_capacity9758, 2
  %list_table_old9761 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9762 = tail call ptr @realloc(ptr %list_table_old9761, i32 %list_table_ptr_bytes9759)
  store ptr %list_table_new9762, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9763 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9764 = tail call ptr @realloc(ptr %list_table_old9763, i32 %list_table_ptr_bytes9759)
  store ptr %list_table_new9764, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9765 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9766 = tail call ptr @realloc(ptr %list_table_old9765, i32 %list_table_i32_bytes9760)
  store ptr %list_table_new9766, ptr @pyib_list_lengths, align 8
  %list_table_old9767 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9768 = tail call ptr @realloc(ptr %list_table_old9767, i32 %list_table_i32_bytes9760)
  store ptr %list_table_new9768, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9758, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9755

list_table_grow_after9755:                        ; preds = %list_table_grow9754, %slice_loop_after9437
  %list_length_ptr_base9769 = load ptr, ptr @pyib_list_lengths, align 8
  %157 = sext i32 %list_id9750 to i64
  %list_length_ptr9770 = getelementptr inbounds i32, ptr %list_length_ptr_base9769, i64 %157
  store i32 0, ptr %list_length_ptr9770, align 4
  %list_capacity_ptr_base9771 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9772 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9771, i64 %157
  store i32 8, ptr %list_capacity_ptr9772, align 4
  %list_values_alloc9773 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9774 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9775 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9776 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9775, i64 %157
  %list_tag_base_slot_base9777 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9778 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9777, i64 %157
  store ptr %list_values_alloc9773, ptr %list_value_base_slot9776, align 8
  store ptr %list_tags_alloc9774, ptr %list_tag_base_slot9778, align 8
  %slice_in_range_pos978611184 = icmp sgt i32 %list_len9720, 5
  br i1 %slice_in_range_pos978611184, label %slice_loop_body9783, label %slice_loop_after9784

slice_loop_body9783:                              ; preds = %list_table_grow_after9755, %list_grow_after9810
  %storemerge1082111185 = phi i32 [ %slice_next9835, %list_grow_after9810 ], [ 5, %list_table_grow_after9755 ]
  %list_value_base_slot_base9790 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9791 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9790, i64 %17
  %list_value_base9792 = load ptr, ptr %list_value_base_slot9791, align 8
  %158 = zext nneg i32 %storemerge1082111185 to i64
  %list_value_ptr9793 = getelementptr inbounds nuw double, ptr %list_value_base9792, i64 %158
  %list_tag_base_slot_base9794 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9795 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9794, i64 %17
  %list_tag_base9796 = load ptr, ptr %list_tag_base_slot9795, align 8
  %list_tag_ptr9797 = getelementptr inbounds nuw i32, ptr %list_tag_base9796, i64 %158
  %list_value9798 = load double, ptr %list_value_ptr9793, align 8
  %list_tag9799 = load i32, ptr %list_tag_ptr9797, align 4
  %list_length_ptr_base9801 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9802 = getelementptr inbounds i32, ptr %list_length_ptr_base9801, i64 %157
  %list_len9803 = load i32, ptr %list_length_ptr9802, align 4
  %list_capacity_ptr_base9805 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9806 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9805, i64 %157
  %list_capacity9807 = load i32, ptr %list_capacity_ptr9806, align 4
  %list_needs_growth9808.not = icmp ult i32 %list_len9803, %list_capacity9807
  br i1 %list_needs_growth9808.not, label %list_grow_after9810, label %list_grow9809

slice_loop_after9784:                             ; preds = %list_grow_after9810, %list_table_grow_after9755
  %list_length_ptr_base9859 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9860 = getelementptr inbounds i32, ptr %list_length_ptr_base9859, i64 %157
  %list_len9861 = load i32, ptr %list_length_ptr9860, align 4
  %len_f649862 = uitofp i32 %list_len9861 to double
  %print_number_call10005 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f649862)
  %list_length_ptr_base10029 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr10030 = getelementptr inbounds i32, ptr %list_length_ptr_base10029, i64 %157
  %list_len10031 = load i32, ptr %list_length_ptr10030, align 4
  %list_iter_len_f6410032 = uitofp i32 %list_len10031 to double
  %iter_has_next_pos1005111193.not = icmp eq i32 %list_len10031, 0
  br i1 %iter_has_next_pos1005111193.not, label %b762, label %for746_yield.lr.ph

for746_yield.lr.ph:                               ; preds = %slice_loop_after9784
  %159 = sext i32 %list_id9750 to i64
  br label %for746_yield

list_grow9809:                                    ; preds = %slice_loop_body9783
  %list_capacity_doubled9811 = shl i32 %list_capacity9807, 1
  %list_required_capacity9812 = add i32 %list_len9803, 1
  %list_new_capacity9814 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled9811, i32 %list_required_capacity9812)
  %list_value_bytes9815 = shl i32 %list_new_capacity9814, 3
  %list_tag_bytes9816 = shl i32 %list_new_capacity9814, 2
  %list_value_base_slot9818 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9790, i64 %157
  %list_tag_base_slot9820 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9794, i64 %157
  %old_list_values9821 = load ptr, ptr %list_value_base_slot9818, align 8
  %old_list_tags9822 = load ptr, ptr %list_tag_base_slot9820, align 8
  %new_list_values9823 = tail call ptr @realloc(ptr %old_list_values9821, i32 %list_value_bytes9815)
  %new_list_tags9824 = tail call ptr @realloc(ptr %old_list_tags9822, i32 %list_tag_bytes9816)
  store ptr %new_list_values9823, ptr %list_value_base_slot9818, align 8
  store ptr %new_list_tags9824, ptr %list_tag_base_slot9820, align 8
  store i32 %list_new_capacity9814, ptr %list_capacity_ptr9806, align 4
  br label %list_grow_after9810

list_grow_after9810:                              ; preds = %list_grow9809, %slice_loop_body9783
  %list_value_base_slot_base9826 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9827 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9826, i64 %157
  %list_value_base9828 = load ptr, ptr %list_value_base_slot9827, align 8
  %160 = sext i32 %list_len9803 to i64
  %list_value_ptr9829 = getelementptr inbounds double, ptr %list_value_base9828, i64 %160
  %list_tag_base_slot_base9830 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9831 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9830, i64 %157
  %list_tag_base9832 = load ptr, ptr %list_tag_base_slot9831, align 8
  %list_tag_ptr9833 = getelementptr inbounds i32, ptr %list_tag_base9832, i64 %160
  store double %list_value9798, ptr %list_value_ptr9829, align 8
  store i32 %list_tag9799, ptr %list_tag_ptr9833, align 4
  %list_len_inc9834 = add i32 %list_len9803, 1
  store i32 %list_len_inc9834, ptr %list_length_ptr9802, align 4
  %slice_next9835 = add nuw nsw i32 %storemerge1082111185, 1
  %slice_in_range_pos9786 = icmp slt i32 %slice_next9835, %clamped_end_hi9749
  br i1 %slice_in_range_pos9786, label %slice_loop_body9783, label %slice_loop_after9784

for746_yield:                                     ; preds = %for746_yield.lr.ph, %print_after10107
  %iter_next100541119211196 = phi double [ 0.000000e+00, %for746_yield.lr.ph ], [ %iter_next10054, %print_after10107 ]
  %iter_next10054 = fadd double %iter_next100541119211196, 1.000000e+00
  %list_iter_index10065 = fptoui double %iter_next100541119211196 to i32
  %list_value_base_slot_base10067 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10068 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10067, i64 %159
  %list_value_base10069 = load ptr, ptr %list_value_base_slot10068, align 8
  %161 = sext i32 %list_iter_index10065 to i64
  %list_value_ptr10070 = getelementptr inbounds double, ptr %list_value_base10069, i64 %161
  %list_tag_base_slot_base10071 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot10072 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base10071, i64 %159
  %list_tag_base10073 = load ptr, ptr %list_tag_base_slot10072, align 8
  %list_tag_ptr10074 = getelementptr inbounds i32, ptr %list_tag_base10073, i64 %161
  %list_value10075 = load double, ptr %list_value_ptr10070, align 8
  %list_tag10076 = load i32, ptr %list_tag_ptr10074, align 4
  switch i32 %list_tag10076, label %print_number10106 [
    i32 1, label %print_bool10101
    i32 5, label %print_list10103
    i32 7, label %print_tuple10104
    i32 6, label %print_dict10105
    i32 4, label %print_after10107
  ]

print_bool10101:                                  ; preds = %for746_yield
  %bool_true10117 = fcmp ueq double %list_value10075, 0.000000e+00
  br i1 %bool_true10117, label %print_false10119, label %print_true10118

print_list10103:                                  ; preds = %for746_yield
  %putchar10827 = tail call i32 @putchar(i32 91)
  %list_len_id10125 = fptoui double %list_value10075 to i32
  %list_length_ptr_base10126 = load ptr, ptr @pyib_list_lengths, align 8
  %162 = sext i32 %list_len_id10125 to i64
  %list_length_ptr10127 = getelementptr inbounds i32, ptr %list_length_ptr_base10126, i64 %162
  %list_len10128 = load i32, ptr %list_length_ptr10127, align 4
  %print_list_keep_going1013411189.not = icmp eq i32 %list_len10128, 0
  br i1 %print_list_keep_going1013411189.not, label %print_list_after10132, label %print_list_value10138.peel

print_list_value10138.peel:                       ; preds = %print_list10103
  %list_value_base_slot_base10141.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10142.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base10141.peel, i64 %162
  %list_value_base10143.peel = load ptr, ptr %list_value_base_slot10142.peel, align 8
  %list_value10149.peel = load double, ptr %list_value_base10143.peel, align 8
  %print_inline_number_call10151.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value10149.peel)
  %print_list_keep_going10134.peel.not = icmp eq i32 %list_len10128, 1
  br i1 %print_list_keep_going10134.peel.not, label %print_list_after10132, label %print_list_body10131

print_tuple10104:                                 ; preds = %for746_yield
  %putchar10824 = tail call i32 @putchar(i32 40)
  %list_len_id10156 = fptoui double %list_value10075 to i32
  %list_length_ptr_base10157 = load ptr, ptr @pyib_list_lengths, align 8
  %163 = sext i32 %list_len_id10156 to i64
  %list_length_ptr10158 = getelementptr inbounds i32, ptr %list_length_ptr_base10157, i64 %163
  %list_len10159 = load i32, ptr %list_length_ptr10158, align 4
  %cond11259 = icmp eq i32 %list_len10159, 0
  br i1 %cond11259, label %print_tuple_close10186, label %print_list_value10169.peel

print_list_value10169.peel:                       ; preds = %print_tuple10104
  %list_value_base_slot_base10172.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10173.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base10172.peel, i64 %163
  %list_value_base10174.peel = load ptr, ptr %list_value_base_slot10173.peel, align 8
  %list_value10180.peel = load double, ptr %list_value_base10174.peel, align 8
  %print_inline_number_call10182.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value10180.peel)
  %cond11260 = icmp eq i32 %list_len10159, 1
  br i1 %cond11260, label %print_tuple_single_comma10185, label %print_list_body10162

print_dict10105:                                  ; preds = %for746_yield
  %putchar = tail call i32 @putchar(i32 123)
  unreachable

print_number10106:                                ; preds = %for746_yield
  %print_number_call10233 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value10075)
  br label %print_after10107

print_after10107:                                 ; preds = %for746_yield, %print_number10106, %print_tuple_close10186, %print_list_after10132, %print_false10119, %print_true10118
  %iter_has_next_pos10051 = fcmp olt double %iter_next10054, %list_iter_len_f6410032
  br i1 %iter_has_next_pos10051, label %for746_yield, label %b762

print_true10118:                                  ; preds = %print_bool10101
  %puts10831 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after10107

print_false10119:                                 ; preds = %print_bool10101
  %puts10830 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after10107

print_list_body10131:                             ; preds = %print_list_value10138.peel, %print_list_body10131
  %storemerge1082811190 = phi i32 [ %print_list_next10153, %print_list_body10131 ], [ 1, %print_list_value10138.peel ]
  %print_list_comma_call10139 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base10141 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10142 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10141, i64 %162
  %list_value_base10143 = load ptr, ptr %list_value_base_slot10142, align 8
  %164 = sext i32 %storemerge1082811190 to i64
  %list_value_ptr10144 = getelementptr inbounds double, ptr %list_value_base10143, i64 %164
  %list_value10149 = load double, ptr %list_value_ptr10144, align 8
  %print_inline_number_call10151 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value10149)
  %print_list_next10153 = add nuw i32 %storemerge1082811190, 1
  %print_list_keep_going10134 = icmp ult i32 %print_list_next10153, %list_len10128
  br i1 %print_list_keep_going10134, label %print_list_body10131, label %print_list_after10132, !llvm.loop !31

print_list_after10132:                            ; preds = %print_list_body10131, %print_list_value10138.peel, %print_list10103
  %puts10829 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after10107

print_list_body10162:                             ; preds = %print_list_value10169.peel, %print_list_body10162
  %storemerge1082511187 = phi i32 [ %print_list_next10184, %print_list_body10162 ], [ 1, %print_list_value10169.peel ]
  %print_list_comma_call10170 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base10172 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10173 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10172, i64 %163
  %list_value_base10174 = load ptr, ptr %list_value_base_slot10173, align 8
  %165 = sext i32 %storemerge1082511187 to i64
  %list_value_ptr10175 = getelementptr inbounds double, ptr %list_value_base10174, i64 %165
  %list_value10180 = load double, ptr %list_value_ptr10175, align 8
  %print_inline_number_call10182 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value10180)
  %print_list_next10184 = add nuw i32 %storemerge1082511187, 1
  %print_list_keep_going10165 = icmp ult i32 %print_list_next10184, %list_len10159
  br i1 %print_list_keep_going10165, label %print_list_body10162, label %print_tuple_close10186, !llvm.loop !32

print_tuple_single_comma10185:                    ; preds = %print_list_value10169.peel
  %putchar10826 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close10186

print_tuple_close10186:                           ; preds = %print_list_body10162, %print_tuple10104, %print_tuple_single_comma10185
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after10107
}

define noundef i32 @main() local_unnamed_addr {
entry:
  tail call fastcc void @py_main()
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.smax.i32(i32, i32) #1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.smin.i32(i32, i32) #1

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
!7 = distinct !{!7, !1}
!8 = distinct !{!8, !1}
!9 = distinct !{!9, !1}
!10 = distinct !{!10, !1}
!11 = distinct !{!11, !1}
!12 = distinct !{!12, !1}
!13 = distinct !{!13, !1}
!14 = distinct !{!14, !1}
!15 = distinct !{!15, !1}
!16 = distinct !{!16, !1}
!17 = distinct !{!17, !1}
!18 = distinct !{!18, !1}
!19 = distinct !{!19, !1}
!20 = distinct !{!20, !1}
!21 = distinct !{!21, !1}
!22 = distinct !{!22, !1}
!23 = distinct !{!23, !1}
!24 = distinct !{!24, !1}
!25 = distinct !{!25, !1}
!26 = distinct !{!26, !1}
!27 = distinct !{!27, !1}
!28 = distinct !{!28, !1}
!29 = distinct !{!29, !1}
!30 = distinct !{!30, !1}
!31 = distinct !{!31, !1}
!32 = distinct !{!32, !1}
