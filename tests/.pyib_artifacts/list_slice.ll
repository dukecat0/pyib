; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@list_comma.623 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.624 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.633 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.693 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.694 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.695 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.696 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  %list_length_ptr_base907 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr908 = getelementptr inbounds i32, ptr %list_length_ptr_base907, i64 %17
  %list_len909 = load i32, ptr %list_length_ptr908, align 4
  %list_id939 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id940 = add i32 %list_id939, 1
  store i32 %next_list_id940, ptr @pyib_next_list_id, align 4
  %list_table_capacity941 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth942.not = icmp ult i32 %list_id939, %list_table_capacity941
  br i1 %list_table_needs_growth942.not, label %list_table_grow_after944, label %list_table_grow943

b92:                                              ; preds = %print_after1299, %slice_loop_after973
  %list_length_ptr_base1488 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1489 = getelementptr inbounds i32, ptr %list_length_ptr_base1488, i64 %17
  %list_len1490 = load i32, ptr %list_length_ptr1489, align 4
  %clamped_end_hi1519 = tail call i32 @llvm.smin.i32(i32 %list_len1490, i32 6)
  %list_id1520 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1521 = add i32 %list_id1520, 1
  store i32 %next_list_id1521, ptr @pyib_next_list_id, align 4
  %list_table_capacity1522 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1523.not = icmp ult i32 %list_id1520, %list_table_capacity1522
  br i1 %list_table_needs_growth1523.not, label %list_table_grow_after1525, label %list_table_grow1524

b134:                                             ; preds = %print_after1880, %slice_loop_after1554
  %list_length_ptr_base2069 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2070 = getelementptr inbounds i32, ptr %list_length_ptr_base2069, i64 %17
  %list_len2071 = load i32, ptr %list_length_ptr2070, align 4
  %clamped_end_hi2100 = tail call i32 @llvm.smin.i32(i32 %list_len2071, i32 7)
  %list_id2101 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2102 = add i32 %list_id2101, 1
  store i32 %next_list_id2102, ptr @pyib_next_list_id, align 4
  %list_table_capacity2103 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2104.not = icmp ult i32 %list_id2101, %list_table_capacity2103
  br i1 %list_table_needs_growth2104.not, label %list_table_grow_after2106, label %list_table_grow2105

b176:                                             ; preds = %print_after2461, %slice_loop_after2135
  %list_length_ptr_base2660 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2661 = getelementptr inbounds i32, ptr %list_length_ptr_base2660, i64 %17
  %list_len2662 = load i32, ptr %list_length_ptr2661, align 4
  %clamped_end_hi2691 = tail call i32 @llvm.smin.i32(i32 %list_len2662, i32 9)
  %list_id2692 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2693 = add i32 %list_id2692, 1
  store i32 %next_list_id2693, ptr @pyib_next_list_id, align 4
  %list_table_capacity2694 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2695.not = icmp ult i32 %list_id2692, %list_table_capacity2694
  br i1 %list_table_needs_growth2695.not, label %list_table_grow_after2697, label %list_table_grow2696

b220:                                             ; preds = %print_after3052, %slice_loop_after2726
  %list_length_ptr_base3251 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3252 = getelementptr inbounds i32, ptr %list_length_ptr_base3251, i64 %17
  %list_len3253 = load i32, ptr %list_length_ptr3252, align 4
  %list_id3283 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3284 = add i32 %list_id3283, 1
  store i32 %next_list_id3284, ptr @pyib_next_list_id, align 4
  %list_table_capacity3285 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3286.not = icmp ult i32 %list_id3283, %list_table_capacity3285
  br i1 %list_table_needs_growth3286.not, label %list_table_grow_after3288, label %list_table_grow3287

b264:                                             ; preds = %print_after3643, %slice_loop_after3317
  %list_length_ptr_base3842 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3843 = getelementptr inbounds i32, ptr %list_length_ptr_base3842, i64 %17
  %list_len3844 = load i32, ptr %list_length_ptr3843, align 4
  %len_f643845 = uitofp i32 %list_len3844 to double
  %default_start_sub3849 = fadd double %len_f643845, -1.000000e+00
  %start_negative3853 = fcmp olt double %default_start_sub3849, 0.000000e+00
  %start_plus_len3854 = select i1 %start_negative3853, double %len_f643845, double -0.000000e+00
  %adjusted_start3855 = fadd double %default_start_sub3849, %start_plus_len3854
  %actual_start3856 = fptosi double %adjusted_start3855 to i32
  %clamped_start3858 = tail call i32 @llvm.smax.i32(i32 %actual_start3856, i32 0)
  %clamped_end_hi3873 = tail call i32 @llvm.smin.i32(i32 %list_len3844, i32 -1)
  %list_id3874 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3875 = add i32 %list_id3874, 1
  store i32 %next_list_id3875, ptr @pyib_next_list_id, align 4
  %list_table_capacity3876 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3877.not = icmp ult i32 %list_id3874, %list_table_capacity3876
  br i1 %list_table_needs_growth3877.not, label %list_table_grow_after3879, label %list_table_grow3878

b310:                                             ; preds = %print_after4234, %slice_loop_after3908
  %list_length_ptr_base4433 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4434 = getelementptr inbounds i32, ptr %list_length_ptr_base4433, i64 %17
  %list_len4435 = load i32, ptr %list_length_ptr4434, align 4
  %clamped_end_hi4464 = tail call i32 @llvm.smin.i32(i32 %list_len4435, i32 2)
  %list_id4465 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4466 = add i32 %list_id4465, 1
  store i32 %next_list_id4466, ptr @pyib_next_list_id, align 4
  %list_table_capacity4467 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4468.not = icmp ult i32 %list_id4465, %list_table_capacity4467
  br i1 %list_table_needs_growth4468.not, label %list_table_grow_after4470, label %list_table_grow4469

b356:                                             ; preds = %print_after4825, %slice_loop_after4499
  %list_length_ptr_base5024 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5025 = getelementptr inbounds i32, ptr %list_length_ptr_base5024, i64 %17
  %list_len5026 = load i32, ptr %list_length_ptr5025, align 4
  %clamped_end_hi5055 = tail call i32 @llvm.smin.i32(i32 %list_len5026, i32 -1)
  %list_id5056 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id5057 = add i32 %list_id5056, 1
  store i32 %next_list_id5057, ptr @pyib_next_list_id, align 4
  %list_table_capacity5058 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth5059.not = icmp ult i32 %list_id5056, %list_table_capacity5058
  br i1 %list_table_needs_growth5059.not, label %list_table_grow_after5061, label %list_table_grow5060

b402:                                             ; preds = %print_after5416, %slice_loop_after5090
  %list_length_ptr_base5615 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5616 = getelementptr inbounds i32, ptr %list_length_ptr_base5615, i64 %17
  %list_len5617 = load i32, ptr %list_length_ptr5616, align 4
  %len_f645618 = uitofp i32 %list_len5617 to double
  %default_start_sub5622 = fadd double %len_f645618, -1.000000e+00
  %start_negative5626 = fcmp olt double %default_start_sub5622, 0.000000e+00
  %start_plus_len5627 = select i1 %start_negative5626, double %len_f645618, double -0.000000e+00
  %adjusted_start5628 = fadd double %default_start_sub5622, %start_plus_len5627
  %actual_start5629 = fptosi double %adjusted_start5628 to i32
  %clamped_start5631 = tail call i32 @llvm.smax.i32(i32 %actual_start5629, i32 0)
  %clamped_end_hi5646 = tail call i32 @llvm.smin.i32(i32 %list_len5617, i32 4)
  %list_id5647 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id5648 = add i32 %list_id5647, 1
  store i32 %next_list_id5648, ptr @pyib_next_list_id, align 4
  %list_table_capacity5649 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth5650.not = icmp ult i32 %list_id5647, %list_table_capacity5649
  br i1 %list_table_needs_growth5650.not, label %list_table_grow_after5652, label %list_table_grow5651

b448:                                             ; preds = %print_after6007, %slice_loop_after5681
  %list_length_ptr_base6196 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6197 = getelementptr inbounds i32, ptr %list_length_ptr_base6196, i64 %17
  %list_len6198 = load i32, ptr %list_length_ptr6197, align 4
  %default_start_sub62032 = add i32 %list_len6198, -1
  %start_plus_len62081 = add i32 %list_len6198, -5
  %clamped_start6212 = tail call i32 @llvm.smax.i32(i32 %start_plus_len62081, i32 0)
  %0 = tail call i32 @llvm.smax.i32(i32 %default_start_sub62032, i32 0)
  %clamped_end_hi6227 = tail call i32 @llvm.smin.i32(i32 %0, i32 %list_len6198)
  %list_id6228 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id6229 = add i32 %list_id6228, 1
  store i32 %next_list_id6229, ptr @pyib_next_list_id, align 4
  %list_table_capacity6230 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth6231.not = icmp ult i32 %list_id6228, %list_table_capacity6230
  br i1 %list_table_needs_growth6231.not, label %list_table_grow_after6233, label %list_table_grow6232

b492:                                             ; preds = %print_after6588, %slice_loop_after6262
  %list_length_ptr_base6777 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6778 = getelementptr inbounds i32, ptr %list_length_ptr_base6777, i64 %17
  %list_len6779 = load i32, ptr %list_length_ptr6778, align 4
  %start_plus_len67893 = add i32 %list_len6779, -3
  %clamped_start6793 = tail call i32 @llvm.smax.i32(i32 %start_plus_len67893, i32 0)
  %list_id6809 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id6810 = add i32 %list_id6809, 1
  store i32 %next_list_id6810, ptr @pyib_next_list_id, align 4
  %list_table_capacity6811 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth6812.not = icmp ult i32 %list_id6809, %list_table_capacity6811
  br i1 %list_table_needs_growth6812.not, label %list_table_grow_after6814, label %list_table_grow6813

b536:                                             ; preds = %print_after7169, %slice_loop_after6843
  %list_length_ptr_base7358 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7359 = getelementptr inbounds i32, ptr %list_length_ptr_base7358, i64 %17
  %list_len7360 = load i32, ptr %list_length_ptr7359, align 4
  %end_plus_len73814 = add i32 %list_len7360, -4
  %1 = tail call i32 @llvm.smax.i32(i32 %end_plus_len73814, i32 0)
  %clamped_end_hi7389 = tail call i32 @llvm.smin.i32(i32 %1, i32 %list_len7360)
  %list_id7390 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id7391 = add i32 %list_id7390, 1
  store i32 %next_list_id7391, ptr @pyib_next_list_id, align 4
  %list_table_capacity7392 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth7393.not = icmp ult i32 %list_id7390, %list_table_capacity7392
  br i1 %list_table_needs_growth7393.not, label %list_table_grow_after7395, label %list_table_grow7394

b580:                                             ; preds = %print_after7750, %slice_loop_after7424
  %list_length_ptr_base7949 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7950 = getelementptr inbounds i32, ptr %list_length_ptr_base7949, i64 %17
  %list_len7951 = load i32, ptr %list_length_ptr7950, align 4
  %start_plus_len79615 = add i32 %list_len7951, -2
  %clamped_start7965 = tail call i32 @llvm.smax.i32(i32 %start_plus_len79615, i32 0)
  %end_plus_len79726 = add i32 %list_len7951, -7
  %2 = tail call i32 @llvm.smax.i32(i32 %end_plus_len79726, i32 0)
  %clamped_end_hi7980 = tail call i32 @llvm.smin.i32(i32 %2, i32 %list_len7951)
  %list_id7981 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id7982 = add i32 %list_id7981, 1
  store i32 %next_list_id7982, ptr @pyib_next_list_id, align 4
  %list_table_capacity7983 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth7984.not = icmp ult i32 %list_id7981, %list_table_capacity7983
  br i1 %list_table_needs_growth7984.not, label %list_table_grow_after7986, label %list_table_grow7985

b626:                                             ; preds = %print_after8341, %slice_loop_after8015
  %list_length_ptr_base8530 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8531 = getelementptr inbounds i32, ptr %list_length_ptr_base8530, i64 %17
  %list_len8532 = load i32, ptr %list_length_ptr8531, align 4
  %list_id8562 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id8563 = add i32 %list_id8562, 1
  store i32 %next_list_id8563, ptr @pyib_next_list_id, align 4
  %list_table_capacity8564 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth8565.not = icmp ult i32 %list_id8562, %list_table_capacity8564
  br i1 %list_table_needs_growth8565.not, label %list_table_grow_after8567, label %list_table_grow8566

b670:                                             ; preds = %print_after8922, %slice_loop_after8596
  %list_id9143 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9144 = add i32 %list_id9143, 1
  store i32 %next_list_id9144, ptr @pyib_next_list_id, align 4
  %list_table_capacity9145 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9146.not = icmp ult i32 %list_id9143, %list_table_capacity9145
  br i1 %list_table_needs_growth9146.not, label %list_table_grow_after9148, label %list_table_grow9147

b762:                                             ; preds = %print_after10203, %slice_loop_after9877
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
  %list_extend_keep_going11143.not = icmp eq i32 %list_len377, 0
  br i1 %list_extend_keep_going11143.not, label %list_extend_after, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after339
  %15 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after397
  %storemerge11144 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after397 ]
  %list_value_base_slot_base379 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot380 = getelementptr inbounds ptr, ptr %list_value_base_slot_base379, i64 %4
  %list_value_base381 = load ptr, ptr %list_value_base_slot380, align 8
  %16 = sext i32 %storemerge11144 to i64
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
  %list_extend_next = add nuw i32 %storemerge11144, 1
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
  %slice_in_range_pos11145 = icmp sgt i32 %list_len475, 0
  br i1 %slice_in_range_pos11145, label %slice_loop_body, label %slice_loop_after

slice_loop_body:                                  ; preds = %list_table_grow_after481, %list_grow_after526
  %storemerge1090311146 = phi i32 [ %slice_next, %list_grow_after526 ], [ 0, %list_table_grow_after481 ]
  %list_value_base_slot_base506 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot507 = getelementptr inbounds ptr, ptr %list_value_base_slot_base506, i64 %17
  %list_value_base508 = load ptr, ptr %list_value_base_slot507, align 8
  %20 = zext nneg i32 %storemerge1090311146 to i64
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
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f64577)
  %list_length_ptr_base662 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr663 = getelementptr inbounds i32, ptr %list_length_ptr_base662, i64 %19
  %list_len664 = load i32, ptr %list_length_ptr663, align 4
  %list_iter_len_f64 = uitofp i32 %list_len664 to double
  %iter_has_next_pos11152.not = icmp eq i32 %list_len664, 0
  br i1 %iter_has_next_pos11152.not, label %b50, label %for36_yield.lr.ph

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
  %slice_next = add nuw nsw i32 %storemerge1090311146, 1
  %slice_in_range_pos = icmp slt i32 %slice_next, %list_len475
  br i1 %slice_in_range_pos, label %slice_loop_body, label %slice_loop_after

for36_yield:                                      ; preds = %for36_yield.lr.ph, %print_after718
  %iter_next1115111153 = phi double [ 0.000000e+00, %for36_yield.lr.ph ], [ %iter_next, %print_after718 ]
  %iter_next = fadd double %iter_next1115111153, 1.000000e+00
  %list_iter_index = fptoui double %iter_next1115111153 to i32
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
    i32 4, label %print_string713
  ]

print_bool712:                                    ; preds = %for36_yield
  %bool_true728 = fcmp ueq double %list_value688, 0.000000e+00
  br i1 %bool_true728, label %print_false730, label %print_true729

print_string713:                                  ; preds = %for36_yield
  %string_id733 = fptoui double %list_value688 to i32
  %string_ptrs_base734 = load ptr, ptr @pyib_string_ptrs, align 8
  %24 = sext i32 %string_id733 to i64
  %string_ptr_slot735 = getelementptr inbounds ptr, ptr %string_ptrs_base734, i64 %24
  %string_ptr736 = load ptr, ptr %string_ptr_slot735, align 8
  %puts11116 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr736)
  br label %print_after718

print_list714:                                    ; preds = %for36_yield
  %putchar11122 = tail call i32 @putchar(i32 91)
  %list_len_id739 = fptoui double %list_value688 to i32
  %list_length_ptr_base740 = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_len_id739 to i64
  %list_length_ptr741 = getelementptr inbounds i32, ptr %list_length_ptr_base740, i64 %25
  %list_len742 = load i32, ptr %list_length_ptr741, align 4
  %print_list_keep_going74811149.not = icmp eq i32 %list_len742, 0
  br i1 %print_list_keep_going74811149.not, label %print_list_after746, label %print_list_value752.peel

print_list_value752.peel:                         ; preds = %print_list714
  %list_value_base_slot_base755.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot756.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base755.peel, i64 %25
  %list_value_base757.peel = load ptr, ptr %list_value_base_slot756.peel, align 8
  %list_value763.peel = load double, ptr %list_value_base757.peel, align 8
  %print_inline_number_call765.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value763.peel)
  %print_list_keep_going748.peel.not = icmp eq i32 %list_len742, 1
  br i1 %print_list_keep_going748.peel.not, label %print_list_after746, label %print_list_body745

print_tuple715:                                   ; preds = %for36_yield
  %putchar11118 = tail call i32 @putchar(i32 40)
  %list_len_id770 = fptoui double %list_value688 to i32
  %list_length_ptr_base771 = load ptr, ptr @pyib_list_lengths, align 8
  %26 = sext i32 %list_len_id770 to i64
  %list_length_ptr772 = getelementptr inbounds i32, ptr %list_length_ptr_base771, i64 %26
  %list_len773 = load i32, ptr %list_length_ptr772, align 4
  %cond = icmp eq i32 %list_len773, 0
  br i1 %cond, label %print_tuple_close800, label %print_list_value783.peel

print_list_value783.peel:                         ; preds = %print_tuple715
  %list_value_base_slot_base786.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot787.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base786.peel, i64 %26
  %list_value_base788.peel = load ptr, ptr %list_value_base_slot787.peel, align 8
  %list_value794.peel = load double, ptr %list_value_base788.peel, align 8
  %print_inline_number_call796.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value794.peel)
  %cond11345 = icmp eq i32 %list_len773, 1
  br i1 %cond11345, label %print_tuple_single_comma799, label %print_list_body776

print_dict716:                                    ; preds = %for36_yield
  %putchar11117 = tail call i32 @putchar(i32 123)
  unreachable

print_number717:                                  ; preds = %for36_yield
  %print_number_call847 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value688)
  br label %print_after718

print_after718:                                   ; preds = %print_number717, %print_tuple_close800, %print_list_after746, %print_string713, %print_false730, %print_true729
  %iter_has_next_pos = fcmp olt double %iter_next, %list_iter_len_f64
  br i1 %iter_has_next_pos, label %for36_yield, label %b50

print_true729:                                    ; preds = %print_bool712
  %puts11126 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after718

print_false730:                                   ; preds = %print_bool712
  %puts11125 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after718

print_list_body745:                               ; preds = %print_list_value752.peel, %print_list_body745
  %storemerge1112311150 = phi i32 [ %print_list_next767, %print_list_body745 ], [ 1, %print_list_value752.peel ]
  %print_list_comma_call753 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base755 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot756 = getelementptr inbounds ptr, ptr %list_value_base_slot_base755, i64 %25
  %list_value_base757 = load ptr, ptr %list_value_base_slot756, align 8
  %27 = sext i32 %storemerge1112311150 to i64
  %list_value_ptr758 = getelementptr inbounds double, ptr %list_value_base757, i64 %27
  %list_value763 = load double, ptr %list_value_ptr758, align 8
  %print_inline_number_call765 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value763)
  %print_list_next767 = add nuw i32 %storemerge1112311150, 1
  %print_list_keep_going748 = icmp ult i32 %print_list_next767, %list_len742
  br i1 %print_list_keep_going748, label %print_list_body745, label %print_list_after746, !llvm.loop !0

print_list_after746:                              ; preds = %print_list_body745, %print_list_value752.peel, %print_list714
  %puts11124 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after718

print_list_body776:                               ; preds = %print_list_value783.peel, %print_list_body776
  %storemerge1111911148 = phi i32 [ %print_list_next798, %print_list_body776 ], [ 1, %print_list_value783.peel ]
  %print_list_comma_call784 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base786 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot787 = getelementptr inbounds ptr, ptr %list_value_base_slot_base786, i64 %26
  %list_value_base788 = load ptr, ptr %list_value_base_slot787, align 8
  %28 = sext i32 %storemerge1111911148 to i64
  %list_value_ptr789 = getelementptr inbounds double, ptr %list_value_base788, i64 %28
  %list_value794 = load double, ptr %list_value_ptr789, align 8
  %print_inline_number_call796 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value794)
  %print_list_next798 = add nuw i32 %storemerge1111911148, 1
  %print_list_keep_going779 = icmp ult i32 %print_list_next798, %list_len773
  br i1 %print_list_keep_going779, label %print_list_body776, label %print_tuple_close800, !llvm.loop !2

print_tuple_single_comma799:                      ; preds = %print_list_value783.peel
  %putchar11120 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close800

print_tuple_close800:                             ; preds = %print_list_body776, %print_tuple715, %print_tuple_single_comma799
  %puts11121 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after718

list_table_grow943:                               ; preds = %b50
  %list_table_is_empty945 = icmp eq i32 %list_table_capacity941, 0
  %list_table_doubled946 = shl i32 %list_table_capacity941, 1
  %list_table_new_capacity947 = select i1 %list_table_is_empty945, i32 256, i32 %list_table_doubled946
  %list_table_ptr_bytes948 = shl i32 %list_table_new_capacity947, 3
  %list_table_i32_bytes949 = shl i32 %list_table_new_capacity947, 2
  %list_table_old950 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new951 = tail call ptr @realloc(ptr %list_table_old950, i32 %list_table_ptr_bytes948)
  store ptr %list_table_new951, ptr @pyib_list_value_ptrs, align 8
  %list_table_old952 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new953 = tail call ptr @realloc(ptr %list_table_old952, i32 %list_table_ptr_bytes948)
  store ptr %list_table_new953, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old954 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new955 = tail call ptr @realloc(ptr %list_table_old954, i32 %list_table_i32_bytes949)
  store ptr %list_table_new955, ptr @pyib_list_lengths, align 8
  %list_table_old956 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new957 = tail call ptr @realloc(ptr %list_table_old956, i32 %list_table_i32_bytes949)
  store ptr %list_table_new957, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity947, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after944

list_table_grow_after944:                         ; preds = %list_table_grow943, %b50
  %list_length_ptr_base958 = load ptr, ptr @pyib_list_lengths, align 8
  %29 = sext i32 %list_id939 to i64
  %list_length_ptr959 = getelementptr inbounds i32, ptr %list_length_ptr_base958, i64 %29
  store i32 0, ptr %list_length_ptr959, align 4
  %list_capacity_ptr_base960 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr961 = getelementptr inbounds i32, ptr %list_capacity_ptr_base960, i64 %29
  store i32 8, ptr %list_capacity_ptr961, align 4
  %list_values_alloc962 = tail call ptr @malloc(i32 64)
  %list_tags_alloc963 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base964 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot965 = getelementptr inbounds ptr, ptr %list_value_base_slot_base964, i64 %29
  %list_tag_base_slot_base966 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot967 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base966, i64 %29
  store ptr %list_values_alloc962, ptr %list_value_base_slot965, align 8
  store ptr %list_tags_alloc963, ptr %list_tag_base_slot967, align 8
  %slice_in_range_pos97511154 = icmp sgt i32 %list_len909, 3
  br i1 %slice_in_range_pos97511154, label %slice_loop_body972, label %slice_loop_after973

slice_loop_body972:                               ; preds = %list_table_grow_after944, %list_grow_after999
  %storemerge1090411155 = phi i32 [ %slice_next1024, %list_grow_after999 ], [ 3, %list_table_grow_after944 ]
  %list_value_base_slot_base979 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot980 = getelementptr inbounds ptr, ptr %list_value_base_slot_base979, i64 %17
  %list_value_base981 = load ptr, ptr %list_value_base_slot980, align 8
  %30 = zext nneg i32 %storemerge1090411155 to i64
  %list_value_ptr982 = getelementptr inbounds nuw double, ptr %list_value_base981, i64 %30
  %list_tag_base_slot_base983 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot984 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base983, i64 %17
  %list_tag_base985 = load ptr, ptr %list_tag_base_slot984, align 8
  %list_tag_ptr986 = getelementptr inbounds nuw i32, ptr %list_tag_base985, i64 %30
  %list_value987 = load double, ptr %list_value_ptr982, align 8
  %list_tag988 = load i32, ptr %list_tag_ptr986, align 4
  %list_length_ptr_base990 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr991 = getelementptr inbounds i32, ptr %list_length_ptr_base990, i64 %29
  %list_len992 = load i32, ptr %list_length_ptr991, align 4
  %list_capacity_ptr_base994 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr995 = getelementptr inbounds i32, ptr %list_capacity_ptr_base994, i64 %29
  %list_capacity996 = load i32, ptr %list_capacity_ptr995, align 4
  %list_needs_growth997.not = icmp ult i32 %list_len992, %list_capacity996
  br i1 %list_needs_growth997.not, label %list_grow_after999, label %list_grow998

slice_loop_after973:                              ; preds = %list_grow_after999, %list_table_grow_after944
  %list_length_ptr_base1048 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1049 = getelementptr inbounds i32, ptr %list_length_ptr_base1048, i64 %29
  %list_len1050 = load i32, ptr %list_length_ptr1049, align 4
  %len_f641051 = uitofp i32 %list_len1050 to double
  %print_number_call1197 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f641051)
  %list_length_ptr_base1221 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1222 = getelementptr inbounds i32, ptr %list_length_ptr_base1221, i64 %29
  %list_len1223 = load i32, ptr %list_length_ptr1222, align 4
  %list_iter_len_f641224 = uitofp i32 %list_len1223 to double
  %iter_has_next_pos124311161.not = icmp eq i32 %list_len1223, 0
  br i1 %iter_has_next_pos124311161.not, label %b92, label %for78_yield.lr.ph

for78_yield.lr.ph:                                ; preds = %slice_loop_after973
  %31 = sext i32 %list_id939 to i64
  br label %for78_yield

list_grow998:                                     ; preds = %slice_loop_body972
  %list_capacity_doubled1000 = shl i32 %list_capacity996, 1
  %list_required_capacity1001 = add i32 %list_len992, 1
  %list_new_capacity1003 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1000, i32 %list_required_capacity1001)
  %list_value_bytes1004 = shl i32 %list_new_capacity1003, 3
  %list_tag_bytes1005 = shl i32 %list_new_capacity1003, 2
  %list_value_base_slot1007 = getelementptr inbounds ptr, ptr %list_value_base_slot_base979, i64 %29
  %list_tag_base_slot1009 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base983, i64 %29
  %old_list_values1010 = load ptr, ptr %list_value_base_slot1007, align 8
  %old_list_tags1011 = load ptr, ptr %list_tag_base_slot1009, align 8
  %new_list_values1012 = tail call ptr @realloc(ptr %old_list_values1010, i32 %list_value_bytes1004)
  %new_list_tags1013 = tail call ptr @realloc(ptr %old_list_tags1011, i32 %list_tag_bytes1005)
  store ptr %new_list_values1012, ptr %list_value_base_slot1007, align 8
  store ptr %new_list_tags1013, ptr %list_tag_base_slot1009, align 8
  store i32 %list_new_capacity1003, ptr %list_capacity_ptr995, align 4
  br label %list_grow_after999

list_grow_after999:                               ; preds = %list_grow998, %slice_loop_body972
  %list_value_base_slot_base1015 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1016 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1015, i64 %29
  %list_value_base1017 = load ptr, ptr %list_value_base_slot1016, align 8
  %32 = sext i32 %list_len992 to i64
  %list_value_ptr1018 = getelementptr inbounds double, ptr %list_value_base1017, i64 %32
  %list_tag_base_slot_base1019 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1020 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1019, i64 %29
  %list_tag_base1021 = load ptr, ptr %list_tag_base_slot1020, align 8
  %list_tag_ptr1022 = getelementptr inbounds i32, ptr %list_tag_base1021, i64 %32
  store double %list_value987, ptr %list_value_ptr1018, align 8
  store i32 %list_tag988, ptr %list_tag_ptr1022, align 4
  %list_len_inc1023 = add i32 %list_len992, 1
  store i32 %list_len_inc1023, ptr %list_length_ptr991, align 4
  %slice_next1024 = add nuw nsw i32 %storemerge1090411155, 1
  %slice_in_range_pos975 = icmp slt i32 %slice_next1024, %list_len909
  br i1 %slice_in_range_pos975, label %slice_loop_body972, label %slice_loop_after973

for78_yield:                                      ; preds = %for78_yield.lr.ph, %print_after1299
  %iter_next12461116011162 = phi double [ 0.000000e+00, %for78_yield.lr.ph ], [ %iter_next1246, %print_after1299 ]
  %iter_next1246 = fadd double %iter_next12461116011162, 1.000000e+00
  %list_iter_index1257 = fptoui double %iter_next12461116011162 to i32
  %list_value_base_slot_base1259 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1260 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1259, i64 %31
  %list_value_base1261 = load ptr, ptr %list_value_base_slot1260, align 8
  %33 = sext i32 %list_iter_index1257 to i64
  %list_value_ptr1262 = getelementptr inbounds double, ptr %list_value_base1261, i64 %33
  %list_tag_base_slot_base1263 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1264 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1263, i64 %31
  %list_tag_base1265 = load ptr, ptr %list_tag_base_slot1264, align 8
  %list_tag_ptr1266 = getelementptr inbounds i32, ptr %list_tag_base1265, i64 %33
  %list_value1267 = load double, ptr %list_value_ptr1262, align 8
  %list_tag1268 = load i32, ptr %list_tag_ptr1266, align 4
  switch i32 %list_tag1268, label %print_number1298 [
    i32 1, label %print_bool1293
    i32 5, label %print_list1295
    i32 7, label %print_tuple1296
    i32 6, label %print_dict1297
    i32 4, label %print_string1294
  ]

print_bool1293:                                   ; preds = %for78_yield
  %bool_true1309 = fcmp ueq double %list_value1267, 0.000000e+00
  br i1 %bool_true1309, label %print_false1311, label %print_true1310

print_string1294:                                 ; preds = %for78_yield
  %string_id1314 = fptoui double %list_value1267 to i32
  %string_ptrs_base1315 = load ptr, ptr @pyib_string_ptrs, align 8
  %34 = sext i32 %string_id1314 to i64
  %string_ptr_slot1316 = getelementptr inbounds ptr, ptr %string_ptrs_base1315, i64 %34
  %string_ptr1317 = load ptr, ptr %string_ptr_slot1316, align 8
  %puts11103 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1317)
  br label %print_after1299

print_list1295:                                   ; preds = %for78_yield
  %putchar11109 = tail call i32 @putchar(i32 91)
  %list_len_id1320 = fptoui double %list_value1267 to i32
  %list_length_ptr_base1321 = load ptr, ptr @pyib_list_lengths, align 8
  %35 = sext i32 %list_len_id1320 to i64
  %list_length_ptr1322 = getelementptr inbounds i32, ptr %list_length_ptr_base1321, i64 %35
  %list_len1323 = load i32, ptr %list_length_ptr1322, align 4
  %print_list_keep_going132911158.not = icmp eq i32 %list_len1323, 0
  br i1 %print_list_keep_going132911158.not, label %print_list_after1327, label %print_list_value1333.peel

print_list_value1333.peel:                        ; preds = %print_list1295
  %list_value_base_slot_base1336.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1337.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1336.peel, i64 %35
  %list_value_base1338.peel = load ptr, ptr %list_value_base_slot1337.peel, align 8
  %list_value1344.peel = load double, ptr %list_value_base1338.peel, align 8
  %print_inline_number_call1346.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value1344.peel)
  %print_list_keep_going1329.peel.not = icmp eq i32 %list_len1323, 1
  br i1 %print_list_keep_going1329.peel.not, label %print_list_after1327, label %print_list_body1326

print_tuple1296:                                  ; preds = %for78_yield
  %putchar11105 = tail call i32 @putchar(i32 40)
  %list_len_id1351 = fptoui double %list_value1267 to i32
  %list_length_ptr_base1352 = load ptr, ptr @pyib_list_lengths, align 8
  %36 = sext i32 %list_len_id1351 to i64
  %list_length_ptr1353 = getelementptr inbounds i32, ptr %list_length_ptr_base1352, i64 %36
  %list_len1354 = load i32, ptr %list_length_ptr1353, align 4
  %cond11346 = icmp eq i32 %list_len1354, 0
  br i1 %cond11346, label %print_tuple_close1381, label %print_list_value1364.peel

print_list_value1364.peel:                        ; preds = %print_tuple1296
  %list_value_base_slot_base1367.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1368.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1367.peel, i64 %36
  %list_value_base1369.peel = load ptr, ptr %list_value_base_slot1368.peel, align 8
  %list_value1375.peel = load double, ptr %list_value_base1369.peel, align 8
  %print_inline_number_call1377.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value1375.peel)
  %cond11347 = icmp eq i32 %list_len1354, 1
  br i1 %cond11347, label %print_tuple_single_comma1380, label %print_list_body1357

print_dict1297:                                   ; preds = %for78_yield
  %putchar11104 = tail call i32 @putchar(i32 123)
  unreachable

print_number1298:                                 ; preds = %for78_yield
  %print_number_call1428 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value1267)
  br label %print_after1299

print_after1299:                                  ; preds = %print_number1298, %print_tuple_close1381, %print_list_after1327, %print_string1294, %print_false1311, %print_true1310
  %iter_has_next_pos1243 = fcmp olt double %iter_next1246, %list_iter_len_f641224
  br i1 %iter_has_next_pos1243, label %for78_yield, label %b92

print_true1310:                                   ; preds = %print_bool1293
  %puts11113 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after1299

print_false1311:                                  ; preds = %print_bool1293
  %puts11112 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after1299

print_list_body1326:                              ; preds = %print_list_value1333.peel, %print_list_body1326
  %storemerge1111011159 = phi i32 [ %print_list_next1348, %print_list_body1326 ], [ 1, %print_list_value1333.peel ]
  %print_list_comma_call1334 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base1336 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1337 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1336, i64 %35
  %list_value_base1338 = load ptr, ptr %list_value_base_slot1337, align 8
  %37 = sext i32 %storemerge1111011159 to i64
  %list_value_ptr1339 = getelementptr inbounds double, ptr %list_value_base1338, i64 %37
  %list_value1344 = load double, ptr %list_value_ptr1339, align 8
  %print_inline_number_call1346 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value1344)
  %print_list_next1348 = add nuw i32 %storemerge1111011159, 1
  %print_list_keep_going1329 = icmp ult i32 %print_list_next1348, %list_len1323
  br i1 %print_list_keep_going1329, label %print_list_body1326, label %print_list_after1327, !llvm.loop !3

print_list_after1327:                             ; preds = %print_list_body1326, %print_list_value1333.peel, %print_list1295
  %puts11111 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after1299

print_list_body1357:                              ; preds = %print_list_value1364.peel, %print_list_body1357
  %storemerge1110611157 = phi i32 [ %print_list_next1379, %print_list_body1357 ], [ 1, %print_list_value1364.peel ]
  %print_list_comma_call1365 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base1367 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1368 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1367, i64 %36
  %list_value_base1369 = load ptr, ptr %list_value_base_slot1368, align 8
  %38 = sext i32 %storemerge1110611157 to i64
  %list_value_ptr1370 = getelementptr inbounds double, ptr %list_value_base1369, i64 %38
  %list_value1375 = load double, ptr %list_value_ptr1370, align 8
  %print_inline_number_call1377 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value1375)
  %print_list_next1379 = add nuw i32 %storemerge1110611157, 1
  %print_list_keep_going1360 = icmp ult i32 %print_list_next1379, %list_len1354
  br i1 %print_list_keep_going1360, label %print_list_body1357, label %print_tuple_close1381, !llvm.loop !4

print_tuple_single_comma1380:                     ; preds = %print_list_value1364.peel
  %putchar11107 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1381

print_tuple_close1381:                            ; preds = %print_list_body1357, %print_tuple1296, %print_tuple_single_comma1380
  %puts11108 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after1299

list_table_grow1524:                              ; preds = %b92
  %list_table_is_empty1526 = icmp eq i32 %list_table_capacity1522, 0
  %list_table_doubled1527 = shl i32 %list_table_capacity1522, 1
  %list_table_new_capacity1528 = select i1 %list_table_is_empty1526, i32 256, i32 %list_table_doubled1527
  %list_table_ptr_bytes1529 = shl i32 %list_table_new_capacity1528, 3
  %list_table_i32_bytes1530 = shl i32 %list_table_new_capacity1528, 2
  %list_table_old1531 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1532 = tail call ptr @realloc(ptr %list_table_old1531, i32 %list_table_ptr_bytes1529)
  store ptr %list_table_new1532, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1533 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1534 = tail call ptr @realloc(ptr %list_table_old1533, i32 %list_table_ptr_bytes1529)
  store ptr %list_table_new1534, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1535 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1536 = tail call ptr @realloc(ptr %list_table_old1535, i32 %list_table_i32_bytes1530)
  store ptr %list_table_new1536, ptr @pyib_list_lengths, align 8
  %list_table_old1537 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1538 = tail call ptr @realloc(ptr %list_table_old1537, i32 %list_table_i32_bytes1530)
  store ptr %list_table_new1538, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1528, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1525

list_table_grow_after1525:                        ; preds = %list_table_grow1524, %b92
  %list_length_ptr_base1539 = load ptr, ptr @pyib_list_lengths, align 8
  %39 = sext i32 %list_id1520 to i64
  %list_length_ptr1540 = getelementptr inbounds i32, ptr %list_length_ptr_base1539, i64 %39
  store i32 0, ptr %list_length_ptr1540, align 4
  %list_capacity_ptr_base1541 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1542 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1541, i64 %39
  store i32 8, ptr %list_capacity_ptr1542, align 4
  %list_values_alloc1543 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1544 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1545 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1546 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1545, i64 %39
  %list_tag_base_slot_base1547 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1548 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1547, i64 %39
  store ptr %list_values_alloc1543, ptr %list_value_base_slot1546, align 8
  store ptr %list_tags_alloc1544, ptr %list_tag_base_slot1548, align 8
  %slice_in_range_pos155611164 = icmp sgt i32 %list_len1490, 0
  br i1 %slice_in_range_pos155611164, label %slice_loop_body1553, label %slice_loop_after1554

slice_loop_body1553:                              ; preds = %list_table_grow_after1525, %list_grow_after1580
  %storemerge1090511165 = phi i32 [ %slice_next1605, %list_grow_after1580 ], [ 0, %list_table_grow_after1525 ]
  %list_value_base_slot_base1560 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1561 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1560, i64 %17
  %list_value_base1562 = load ptr, ptr %list_value_base_slot1561, align 8
  %40 = zext nneg i32 %storemerge1090511165 to i64
  %list_value_ptr1563 = getelementptr inbounds nuw double, ptr %list_value_base1562, i64 %40
  %list_tag_base_slot_base1564 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1565 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1564, i64 %17
  %list_tag_base1566 = load ptr, ptr %list_tag_base_slot1565, align 8
  %list_tag_ptr1567 = getelementptr inbounds nuw i32, ptr %list_tag_base1566, i64 %40
  %list_value1568 = load double, ptr %list_value_ptr1563, align 8
  %list_tag1569 = load i32, ptr %list_tag_ptr1567, align 4
  %list_length_ptr_base1571 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1572 = getelementptr inbounds i32, ptr %list_length_ptr_base1571, i64 %39
  %list_len1573 = load i32, ptr %list_length_ptr1572, align 4
  %list_capacity_ptr_base1575 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1576 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1575, i64 %39
  %list_capacity1577 = load i32, ptr %list_capacity_ptr1576, align 4
  %list_needs_growth1578.not = icmp ult i32 %list_len1573, %list_capacity1577
  br i1 %list_needs_growth1578.not, label %list_grow_after1580, label %list_grow1579

slice_loop_after1554:                             ; preds = %list_grow_after1580, %list_table_grow_after1525
  %list_length_ptr_base1629 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1630 = getelementptr inbounds i32, ptr %list_length_ptr_base1629, i64 %39
  %list_len1631 = load i32, ptr %list_length_ptr1630, align 4
  %len_f641632 = uitofp i32 %list_len1631 to double
  %print_number_call1778 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f641632)
  %list_length_ptr_base1802 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1803 = getelementptr inbounds i32, ptr %list_length_ptr_base1802, i64 %39
  %list_len1804 = load i32, ptr %list_length_ptr1803, align 4
  %list_iter_len_f641805 = uitofp i32 %list_len1804 to double
  %iter_has_next_pos182411171.not = icmp eq i32 %list_len1804, 0
  br i1 %iter_has_next_pos182411171.not, label %b134, label %for120_yield.lr.ph

for120_yield.lr.ph:                               ; preds = %slice_loop_after1554
  %41 = sext i32 %list_id1520 to i64
  br label %for120_yield

list_grow1579:                                    ; preds = %slice_loop_body1553
  %list_capacity_doubled1581 = shl i32 %list_capacity1577, 1
  %list_required_capacity1582 = add i32 %list_len1573, 1
  %list_new_capacity1584 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1581, i32 %list_required_capacity1582)
  %list_value_bytes1585 = shl i32 %list_new_capacity1584, 3
  %list_tag_bytes1586 = shl i32 %list_new_capacity1584, 2
  %list_value_base_slot1588 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1560, i64 %39
  %list_tag_base_slot1590 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1564, i64 %39
  %old_list_values1591 = load ptr, ptr %list_value_base_slot1588, align 8
  %old_list_tags1592 = load ptr, ptr %list_tag_base_slot1590, align 8
  %new_list_values1593 = tail call ptr @realloc(ptr %old_list_values1591, i32 %list_value_bytes1585)
  %new_list_tags1594 = tail call ptr @realloc(ptr %old_list_tags1592, i32 %list_tag_bytes1586)
  store ptr %new_list_values1593, ptr %list_value_base_slot1588, align 8
  store ptr %new_list_tags1594, ptr %list_tag_base_slot1590, align 8
  store i32 %list_new_capacity1584, ptr %list_capacity_ptr1576, align 4
  br label %list_grow_after1580

list_grow_after1580:                              ; preds = %list_grow1579, %slice_loop_body1553
  %list_value_base_slot_base1596 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1597 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1596, i64 %39
  %list_value_base1598 = load ptr, ptr %list_value_base_slot1597, align 8
  %42 = sext i32 %list_len1573 to i64
  %list_value_ptr1599 = getelementptr inbounds double, ptr %list_value_base1598, i64 %42
  %list_tag_base_slot_base1600 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1601 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1600, i64 %39
  %list_tag_base1602 = load ptr, ptr %list_tag_base_slot1601, align 8
  %list_tag_ptr1603 = getelementptr inbounds i32, ptr %list_tag_base1602, i64 %42
  store double %list_value1568, ptr %list_value_ptr1599, align 8
  store i32 %list_tag1569, ptr %list_tag_ptr1603, align 4
  %list_len_inc1604 = add i32 %list_len1573, 1
  store i32 %list_len_inc1604, ptr %list_length_ptr1572, align 4
  %slice_next1605 = add nuw nsw i32 %storemerge1090511165, 1
  %slice_in_range_pos1556 = icmp slt i32 %slice_next1605, %clamped_end_hi1519
  br i1 %slice_in_range_pos1556, label %slice_loop_body1553, label %slice_loop_after1554

for120_yield:                                     ; preds = %for120_yield.lr.ph, %print_after1880
  %iter_next18271117011172 = phi double [ 0.000000e+00, %for120_yield.lr.ph ], [ %iter_next1827, %print_after1880 ]
  %iter_next1827 = fadd double %iter_next18271117011172, 1.000000e+00
  %list_iter_index1838 = fptoui double %iter_next18271117011172 to i32
  %list_value_base_slot_base1840 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1841 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1840, i64 %41
  %list_value_base1842 = load ptr, ptr %list_value_base_slot1841, align 8
  %43 = sext i32 %list_iter_index1838 to i64
  %list_value_ptr1843 = getelementptr inbounds double, ptr %list_value_base1842, i64 %43
  %list_tag_base_slot_base1844 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1845 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1844, i64 %41
  %list_tag_base1846 = load ptr, ptr %list_tag_base_slot1845, align 8
  %list_tag_ptr1847 = getelementptr inbounds i32, ptr %list_tag_base1846, i64 %43
  %list_value1848 = load double, ptr %list_value_ptr1843, align 8
  %list_tag1849 = load i32, ptr %list_tag_ptr1847, align 4
  switch i32 %list_tag1849, label %print_number1879 [
    i32 1, label %print_bool1874
    i32 5, label %print_list1876
    i32 7, label %print_tuple1877
    i32 6, label %print_dict1878
    i32 4, label %print_string1875
  ]

print_bool1874:                                   ; preds = %for120_yield
  %bool_true1890 = fcmp ueq double %list_value1848, 0.000000e+00
  br i1 %bool_true1890, label %print_false1892, label %print_true1891

print_string1875:                                 ; preds = %for120_yield
  %string_id1895 = fptoui double %list_value1848 to i32
  %string_ptrs_base1896 = load ptr, ptr @pyib_string_ptrs, align 8
  %44 = sext i32 %string_id1895 to i64
  %string_ptr_slot1897 = getelementptr inbounds ptr, ptr %string_ptrs_base1896, i64 %44
  %string_ptr1898 = load ptr, ptr %string_ptr_slot1897, align 8
  %puts11090 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1898)
  br label %print_after1880

print_list1876:                                   ; preds = %for120_yield
  %putchar11096 = tail call i32 @putchar(i32 91)
  %list_len_id1901 = fptoui double %list_value1848 to i32
  %list_length_ptr_base1902 = load ptr, ptr @pyib_list_lengths, align 8
  %45 = sext i32 %list_len_id1901 to i64
  %list_length_ptr1903 = getelementptr inbounds i32, ptr %list_length_ptr_base1902, i64 %45
  %list_len1904 = load i32, ptr %list_length_ptr1903, align 4
  %print_list_keep_going191011168.not = icmp eq i32 %list_len1904, 0
  br i1 %print_list_keep_going191011168.not, label %print_list_after1908, label %print_list_value1914.peel

print_list_value1914.peel:                        ; preds = %print_list1876
  %list_value_base_slot_base1917.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1918.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1917.peel, i64 %45
  %list_value_base1919.peel = load ptr, ptr %list_value_base_slot1918.peel, align 8
  %list_value1925.peel = load double, ptr %list_value_base1919.peel, align 8
  %print_inline_number_call1927.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value1925.peel)
  %print_list_keep_going1910.peel.not = icmp eq i32 %list_len1904, 1
  br i1 %print_list_keep_going1910.peel.not, label %print_list_after1908, label %print_list_body1907

print_tuple1877:                                  ; preds = %for120_yield
  %putchar11092 = tail call i32 @putchar(i32 40)
  %list_len_id1932 = fptoui double %list_value1848 to i32
  %list_length_ptr_base1933 = load ptr, ptr @pyib_list_lengths, align 8
  %46 = sext i32 %list_len_id1932 to i64
  %list_length_ptr1934 = getelementptr inbounds i32, ptr %list_length_ptr_base1933, i64 %46
  %list_len1935 = load i32, ptr %list_length_ptr1934, align 4
  %cond11348 = icmp eq i32 %list_len1935, 0
  br i1 %cond11348, label %print_tuple_close1962, label %print_list_value1945.peel

print_list_value1945.peel:                        ; preds = %print_tuple1877
  %list_value_base_slot_base1948.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1949.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1948.peel, i64 %46
  %list_value_base1950.peel = load ptr, ptr %list_value_base_slot1949.peel, align 8
  %list_value1956.peel = load double, ptr %list_value_base1950.peel, align 8
  %print_inline_number_call1958.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value1956.peel)
  %cond11349 = icmp eq i32 %list_len1935, 1
  br i1 %cond11349, label %print_tuple_single_comma1961, label %print_list_body1938

print_dict1878:                                   ; preds = %for120_yield
  %putchar11091 = tail call i32 @putchar(i32 123)
  unreachable

print_number1879:                                 ; preds = %for120_yield
  %print_number_call2009 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value1848)
  br label %print_after1880

print_after1880:                                  ; preds = %print_number1879, %print_tuple_close1962, %print_list_after1908, %print_string1875, %print_false1892, %print_true1891
  %iter_has_next_pos1824 = fcmp olt double %iter_next1827, %list_iter_len_f641805
  br i1 %iter_has_next_pos1824, label %for120_yield, label %b134

print_true1891:                                   ; preds = %print_bool1874
  %puts11100 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after1880

print_false1892:                                  ; preds = %print_bool1874
  %puts11099 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after1880

print_list_body1907:                              ; preds = %print_list_value1914.peel, %print_list_body1907
  %storemerge1109711169 = phi i32 [ %print_list_next1929, %print_list_body1907 ], [ 1, %print_list_value1914.peel ]
  %print_list_comma_call1915 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base1917 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1918 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1917, i64 %45
  %list_value_base1919 = load ptr, ptr %list_value_base_slot1918, align 8
  %47 = sext i32 %storemerge1109711169 to i64
  %list_value_ptr1920 = getelementptr inbounds double, ptr %list_value_base1919, i64 %47
  %list_value1925 = load double, ptr %list_value_ptr1920, align 8
  %print_inline_number_call1927 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value1925)
  %print_list_next1929 = add nuw i32 %storemerge1109711169, 1
  %print_list_keep_going1910 = icmp ult i32 %print_list_next1929, %list_len1904
  br i1 %print_list_keep_going1910, label %print_list_body1907, label %print_list_after1908, !llvm.loop !5

print_list_after1908:                             ; preds = %print_list_body1907, %print_list_value1914.peel, %print_list1876
  %puts11098 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after1880

print_list_body1938:                              ; preds = %print_list_value1945.peel, %print_list_body1938
  %storemerge1109311167 = phi i32 [ %print_list_next1960, %print_list_body1938 ], [ 1, %print_list_value1945.peel ]
  %print_list_comma_call1946 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base1948 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1949 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1948, i64 %46
  %list_value_base1950 = load ptr, ptr %list_value_base_slot1949, align 8
  %48 = sext i32 %storemerge1109311167 to i64
  %list_value_ptr1951 = getelementptr inbounds double, ptr %list_value_base1950, i64 %48
  %list_value1956 = load double, ptr %list_value_ptr1951, align 8
  %print_inline_number_call1958 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value1956)
  %print_list_next1960 = add nuw i32 %storemerge1109311167, 1
  %print_list_keep_going1941 = icmp ult i32 %print_list_next1960, %list_len1935
  br i1 %print_list_keep_going1941, label %print_list_body1938, label %print_tuple_close1962, !llvm.loop !6

print_tuple_single_comma1961:                     ; preds = %print_list_value1945.peel
  %putchar11094 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1962

print_tuple_close1962:                            ; preds = %print_list_body1938, %print_tuple1877, %print_tuple_single_comma1961
  %puts11095 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after1880

list_table_grow2105:                              ; preds = %b134
  %list_table_is_empty2107 = icmp eq i32 %list_table_capacity2103, 0
  %list_table_doubled2108 = shl i32 %list_table_capacity2103, 1
  %list_table_new_capacity2109 = select i1 %list_table_is_empty2107, i32 256, i32 %list_table_doubled2108
  %list_table_ptr_bytes2110 = shl i32 %list_table_new_capacity2109, 3
  %list_table_i32_bytes2111 = shl i32 %list_table_new_capacity2109, 2
  %list_table_old2112 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2113 = tail call ptr @realloc(ptr %list_table_old2112, i32 %list_table_ptr_bytes2110)
  store ptr %list_table_new2113, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2114 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2115 = tail call ptr @realloc(ptr %list_table_old2114, i32 %list_table_ptr_bytes2110)
  store ptr %list_table_new2115, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2116 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2117 = tail call ptr @realloc(ptr %list_table_old2116, i32 %list_table_i32_bytes2111)
  store ptr %list_table_new2117, ptr @pyib_list_lengths, align 8
  %list_table_old2118 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2119 = tail call ptr @realloc(ptr %list_table_old2118, i32 %list_table_i32_bytes2111)
  store ptr %list_table_new2119, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2109, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2106

list_table_grow_after2106:                        ; preds = %list_table_grow2105, %b134
  %list_length_ptr_base2120 = load ptr, ptr @pyib_list_lengths, align 8
  %49 = sext i32 %list_id2101 to i64
  %list_length_ptr2121 = getelementptr inbounds i32, ptr %list_length_ptr_base2120, i64 %49
  store i32 0, ptr %list_length_ptr2121, align 4
  %list_capacity_ptr_base2122 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2123 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2122, i64 %49
  store i32 8, ptr %list_capacity_ptr2123, align 4
  %list_values_alloc2124 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2125 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2126 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2127 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2126, i64 %49
  %list_tag_base_slot_base2128 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2129 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2128, i64 %49
  store ptr %list_values_alloc2124, ptr %list_value_base_slot2127, align 8
  store ptr %list_tags_alloc2125, ptr %list_tag_base_slot2129, align 8
  %slice_in_range_pos213711174 = icmp sgt i32 %list_len2071, 2
  br i1 %slice_in_range_pos213711174, label %slice_loop_body2134, label %slice_loop_after2135

slice_loop_body2134:                              ; preds = %list_table_grow_after2106, %list_grow_after2161
  %storemerge1090611175 = phi i32 [ %slice_next2186, %list_grow_after2161 ], [ 2, %list_table_grow_after2106 ]
  %list_value_base_slot_base2141 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2142 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2141, i64 %17
  %list_value_base2143 = load ptr, ptr %list_value_base_slot2142, align 8
  %50 = zext nneg i32 %storemerge1090611175 to i64
  %list_value_ptr2144 = getelementptr inbounds nuw double, ptr %list_value_base2143, i64 %50
  %list_tag_base_slot_base2145 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2146 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2145, i64 %17
  %list_tag_base2147 = load ptr, ptr %list_tag_base_slot2146, align 8
  %list_tag_ptr2148 = getelementptr inbounds nuw i32, ptr %list_tag_base2147, i64 %50
  %list_value2149 = load double, ptr %list_value_ptr2144, align 8
  %list_tag2150 = load i32, ptr %list_tag_ptr2148, align 4
  %list_length_ptr_base2152 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2153 = getelementptr inbounds i32, ptr %list_length_ptr_base2152, i64 %49
  %list_len2154 = load i32, ptr %list_length_ptr2153, align 4
  %list_capacity_ptr_base2156 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2157 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2156, i64 %49
  %list_capacity2158 = load i32, ptr %list_capacity_ptr2157, align 4
  %list_needs_growth2159.not = icmp ult i32 %list_len2154, %list_capacity2158
  br i1 %list_needs_growth2159.not, label %list_grow_after2161, label %list_grow2160

slice_loop_after2135:                             ; preds = %list_grow_after2161, %list_table_grow_after2106
  %list_length_ptr_base2210 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2211 = getelementptr inbounds i32, ptr %list_length_ptr_base2210, i64 %49
  %list_len2212 = load i32, ptr %list_length_ptr2211, align 4
  %len_f642213 = uitofp i32 %list_len2212 to double
  %print_number_call2359 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f642213)
  %list_length_ptr_base2383 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2384 = getelementptr inbounds i32, ptr %list_length_ptr_base2383, i64 %49
  %list_len2385 = load i32, ptr %list_length_ptr2384, align 4
  %list_iter_len_f642386 = uitofp i32 %list_len2385 to double
  %iter_has_next_pos240511181.not = icmp eq i32 %list_len2385, 0
  br i1 %iter_has_next_pos240511181.not, label %b176, label %for162_yield.lr.ph

for162_yield.lr.ph:                               ; preds = %slice_loop_after2135
  %51 = sext i32 %list_id2101 to i64
  br label %for162_yield

list_grow2160:                                    ; preds = %slice_loop_body2134
  %list_capacity_doubled2162 = shl i32 %list_capacity2158, 1
  %list_required_capacity2163 = add i32 %list_len2154, 1
  %list_new_capacity2165 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2162, i32 %list_required_capacity2163)
  %list_value_bytes2166 = shl i32 %list_new_capacity2165, 3
  %list_tag_bytes2167 = shl i32 %list_new_capacity2165, 2
  %list_value_base_slot2169 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2141, i64 %49
  %list_tag_base_slot2171 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2145, i64 %49
  %old_list_values2172 = load ptr, ptr %list_value_base_slot2169, align 8
  %old_list_tags2173 = load ptr, ptr %list_tag_base_slot2171, align 8
  %new_list_values2174 = tail call ptr @realloc(ptr %old_list_values2172, i32 %list_value_bytes2166)
  %new_list_tags2175 = tail call ptr @realloc(ptr %old_list_tags2173, i32 %list_tag_bytes2167)
  store ptr %new_list_values2174, ptr %list_value_base_slot2169, align 8
  store ptr %new_list_tags2175, ptr %list_tag_base_slot2171, align 8
  store i32 %list_new_capacity2165, ptr %list_capacity_ptr2157, align 4
  br label %list_grow_after2161

list_grow_after2161:                              ; preds = %list_grow2160, %slice_loop_body2134
  %list_value_base_slot_base2177 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2178 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2177, i64 %49
  %list_value_base2179 = load ptr, ptr %list_value_base_slot2178, align 8
  %52 = sext i32 %list_len2154 to i64
  %list_value_ptr2180 = getelementptr inbounds double, ptr %list_value_base2179, i64 %52
  %list_tag_base_slot_base2181 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2182 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2181, i64 %49
  %list_tag_base2183 = load ptr, ptr %list_tag_base_slot2182, align 8
  %list_tag_ptr2184 = getelementptr inbounds i32, ptr %list_tag_base2183, i64 %52
  store double %list_value2149, ptr %list_value_ptr2180, align 8
  store i32 %list_tag2150, ptr %list_tag_ptr2184, align 4
  %list_len_inc2185 = add i32 %list_len2154, 1
  store i32 %list_len_inc2185, ptr %list_length_ptr2153, align 4
  %slice_next2186 = add nuw nsw i32 %storemerge1090611175, 1
  %slice_in_range_pos2137 = icmp slt i32 %slice_next2186, %clamped_end_hi2100
  br i1 %slice_in_range_pos2137, label %slice_loop_body2134, label %slice_loop_after2135

for162_yield:                                     ; preds = %for162_yield.lr.ph, %print_after2461
  %iter_next24081118011182 = phi double [ 0.000000e+00, %for162_yield.lr.ph ], [ %iter_next2408, %print_after2461 ]
  %iter_next2408 = fadd double %iter_next24081118011182, 1.000000e+00
  %list_iter_index2419 = fptoui double %iter_next24081118011182 to i32
  %list_value_base_slot_base2421 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2422 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2421, i64 %51
  %list_value_base2423 = load ptr, ptr %list_value_base_slot2422, align 8
  %53 = sext i32 %list_iter_index2419 to i64
  %list_value_ptr2424 = getelementptr inbounds double, ptr %list_value_base2423, i64 %53
  %list_tag_base_slot_base2425 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2426 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2425, i64 %51
  %list_tag_base2427 = load ptr, ptr %list_tag_base_slot2426, align 8
  %list_tag_ptr2428 = getelementptr inbounds i32, ptr %list_tag_base2427, i64 %53
  %list_value2429 = load double, ptr %list_value_ptr2424, align 8
  %list_tag2430 = load i32, ptr %list_tag_ptr2428, align 4
  switch i32 %list_tag2430, label %print_number2460 [
    i32 1, label %print_bool2455
    i32 5, label %print_list2457
    i32 7, label %print_tuple2458
    i32 6, label %print_dict2459
    i32 4, label %print_string2456
  ]

print_bool2455:                                   ; preds = %for162_yield
  %bool_true2471 = fcmp ueq double %list_value2429, 0.000000e+00
  br i1 %bool_true2471, label %print_false2473, label %print_true2472

print_string2456:                                 ; preds = %for162_yield
  %string_id2476 = fptoui double %list_value2429 to i32
  %string_ptrs_base2477 = load ptr, ptr @pyib_string_ptrs, align 8
  %54 = sext i32 %string_id2476 to i64
  %string_ptr_slot2478 = getelementptr inbounds ptr, ptr %string_ptrs_base2477, i64 %54
  %string_ptr2479 = load ptr, ptr %string_ptr_slot2478, align 8
  %puts11077 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2479)
  br label %print_after2461

print_list2457:                                   ; preds = %for162_yield
  %putchar11083 = tail call i32 @putchar(i32 91)
  %list_len_id2482 = fptoui double %list_value2429 to i32
  %list_length_ptr_base2483 = load ptr, ptr @pyib_list_lengths, align 8
  %55 = sext i32 %list_len_id2482 to i64
  %list_length_ptr2484 = getelementptr inbounds i32, ptr %list_length_ptr_base2483, i64 %55
  %list_len2485 = load i32, ptr %list_length_ptr2484, align 4
  %print_list_keep_going249111178.not = icmp eq i32 %list_len2485, 0
  br i1 %print_list_keep_going249111178.not, label %print_list_after2489, label %print_list_value2495.peel

print_list_value2495.peel:                        ; preds = %print_list2457
  %list_value_base_slot_base2498.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2499.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2498.peel, i64 %55
  %list_value_base2500.peel = load ptr, ptr %list_value_base_slot2499.peel, align 8
  %list_value2506.peel = load double, ptr %list_value_base2500.peel, align 8
  %print_inline_number_call2508.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value2506.peel)
  %print_list_keep_going2491.peel.not = icmp eq i32 %list_len2485, 1
  br i1 %print_list_keep_going2491.peel.not, label %print_list_after2489, label %print_list_body2488

print_tuple2458:                                  ; preds = %for162_yield
  %putchar11079 = tail call i32 @putchar(i32 40)
  %list_len_id2513 = fptoui double %list_value2429 to i32
  %list_length_ptr_base2514 = load ptr, ptr @pyib_list_lengths, align 8
  %56 = sext i32 %list_len_id2513 to i64
  %list_length_ptr2515 = getelementptr inbounds i32, ptr %list_length_ptr_base2514, i64 %56
  %list_len2516 = load i32, ptr %list_length_ptr2515, align 4
  %cond11350 = icmp eq i32 %list_len2516, 0
  br i1 %cond11350, label %print_tuple_close2543, label %print_list_value2526.peel

print_list_value2526.peel:                        ; preds = %print_tuple2458
  %list_value_base_slot_base2529.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2530.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2529.peel, i64 %56
  %list_value_base2531.peel = load ptr, ptr %list_value_base_slot2530.peel, align 8
  %list_value2537.peel = load double, ptr %list_value_base2531.peel, align 8
  %print_inline_number_call2539.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value2537.peel)
  %cond11351 = icmp eq i32 %list_len2516, 1
  br i1 %cond11351, label %print_tuple_single_comma2542, label %print_list_body2519

print_dict2459:                                   ; preds = %for162_yield
  %putchar11078 = tail call i32 @putchar(i32 123)
  unreachable

print_number2460:                                 ; preds = %for162_yield
  %print_number_call2590 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value2429)
  br label %print_after2461

print_after2461:                                  ; preds = %print_number2460, %print_tuple_close2543, %print_list_after2489, %print_string2456, %print_false2473, %print_true2472
  %iter_has_next_pos2405 = fcmp olt double %iter_next2408, %list_iter_len_f642386
  br i1 %iter_has_next_pos2405, label %for162_yield, label %b176

print_true2472:                                   ; preds = %print_bool2455
  %puts11087 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after2461

print_false2473:                                  ; preds = %print_bool2455
  %puts11086 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after2461

print_list_body2488:                              ; preds = %print_list_value2495.peel, %print_list_body2488
  %storemerge1108411179 = phi i32 [ %print_list_next2510, %print_list_body2488 ], [ 1, %print_list_value2495.peel ]
  %print_list_comma_call2496 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base2498 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2499 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2498, i64 %55
  %list_value_base2500 = load ptr, ptr %list_value_base_slot2499, align 8
  %57 = sext i32 %storemerge1108411179 to i64
  %list_value_ptr2501 = getelementptr inbounds double, ptr %list_value_base2500, i64 %57
  %list_value2506 = load double, ptr %list_value_ptr2501, align 8
  %print_inline_number_call2508 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value2506)
  %print_list_next2510 = add nuw i32 %storemerge1108411179, 1
  %print_list_keep_going2491 = icmp ult i32 %print_list_next2510, %list_len2485
  br i1 %print_list_keep_going2491, label %print_list_body2488, label %print_list_after2489, !llvm.loop !7

print_list_after2489:                             ; preds = %print_list_body2488, %print_list_value2495.peel, %print_list2457
  %puts11085 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after2461

print_list_body2519:                              ; preds = %print_list_value2526.peel, %print_list_body2519
  %storemerge1108011177 = phi i32 [ %print_list_next2541, %print_list_body2519 ], [ 1, %print_list_value2526.peel ]
  %print_list_comma_call2527 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base2529 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2530 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2529, i64 %56
  %list_value_base2531 = load ptr, ptr %list_value_base_slot2530, align 8
  %58 = sext i32 %storemerge1108011177 to i64
  %list_value_ptr2532 = getelementptr inbounds double, ptr %list_value_base2531, i64 %58
  %list_value2537 = load double, ptr %list_value_ptr2532, align 8
  %print_inline_number_call2539 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value2537)
  %print_list_next2541 = add nuw i32 %storemerge1108011177, 1
  %print_list_keep_going2522 = icmp ult i32 %print_list_next2541, %list_len2516
  br i1 %print_list_keep_going2522, label %print_list_body2519, label %print_tuple_close2543, !llvm.loop !8

print_tuple_single_comma2542:                     ; preds = %print_list_value2526.peel
  %putchar11081 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2543

print_tuple_close2543:                            ; preds = %print_list_body2519, %print_tuple2458, %print_tuple_single_comma2542
  %puts11082 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after2461

list_table_grow2696:                              ; preds = %b176
  %list_table_is_empty2698 = icmp eq i32 %list_table_capacity2694, 0
  %list_table_doubled2699 = shl i32 %list_table_capacity2694, 1
  %list_table_new_capacity2700 = select i1 %list_table_is_empty2698, i32 256, i32 %list_table_doubled2699
  %list_table_ptr_bytes2701 = shl i32 %list_table_new_capacity2700, 3
  %list_table_i32_bytes2702 = shl i32 %list_table_new_capacity2700, 2
  %list_table_old2703 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2704 = tail call ptr @realloc(ptr %list_table_old2703, i32 %list_table_ptr_bytes2701)
  store ptr %list_table_new2704, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2705 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2706 = tail call ptr @realloc(ptr %list_table_old2705, i32 %list_table_ptr_bytes2701)
  store ptr %list_table_new2706, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2707 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2708 = tail call ptr @realloc(ptr %list_table_old2707, i32 %list_table_i32_bytes2702)
  store ptr %list_table_new2708, ptr @pyib_list_lengths, align 8
  %list_table_old2709 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2710 = tail call ptr @realloc(ptr %list_table_old2709, i32 %list_table_i32_bytes2702)
  store ptr %list_table_new2710, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2700, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2697

list_table_grow_after2697:                        ; preds = %list_table_grow2696, %b176
  %list_length_ptr_base2711 = load ptr, ptr @pyib_list_lengths, align 8
  %59 = sext i32 %list_id2692 to i64
  %list_length_ptr2712 = getelementptr inbounds i32, ptr %list_length_ptr_base2711, i64 %59
  store i32 0, ptr %list_length_ptr2712, align 4
  %list_capacity_ptr_base2713 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2714 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2713, i64 %59
  store i32 8, ptr %list_capacity_ptr2714, align 4
  %list_values_alloc2715 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2716 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2717 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2718 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2717, i64 %59
  %list_tag_base_slot_base2719 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2720 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2719, i64 %59
  store ptr %list_values_alloc2715, ptr %list_value_base_slot2718, align 8
  store ptr %list_tags_alloc2716, ptr %list_tag_base_slot2720, align 8
  %slice_in_range_pos272811184 = icmp sgt i32 %list_len2662, 1
  br i1 %slice_in_range_pos272811184, label %slice_loop_body2725, label %slice_loop_after2726

slice_loop_body2725:                              ; preds = %list_table_grow_after2697, %list_grow_after2752
  %storemerge1090711185 = phi i32 [ %slice_next2777, %list_grow_after2752 ], [ 1, %list_table_grow_after2697 ]
  %list_value_base_slot_base2732 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2733 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2732, i64 %17
  %list_value_base2734 = load ptr, ptr %list_value_base_slot2733, align 8
  %60 = zext nneg i32 %storemerge1090711185 to i64
  %list_value_ptr2735 = getelementptr inbounds nuw double, ptr %list_value_base2734, i64 %60
  %list_tag_base_slot_base2736 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2737 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2736, i64 %17
  %list_tag_base2738 = load ptr, ptr %list_tag_base_slot2737, align 8
  %list_tag_ptr2739 = getelementptr inbounds nuw i32, ptr %list_tag_base2738, i64 %60
  %list_value2740 = load double, ptr %list_value_ptr2735, align 8
  %list_tag2741 = load i32, ptr %list_tag_ptr2739, align 4
  %list_length_ptr_base2743 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2744 = getelementptr inbounds i32, ptr %list_length_ptr_base2743, i64 %59
  %list_len2745 = load i32, ptr %list_length_ptr2744, align 4
  %list_capacity_ptr_base2747 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2748 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2747, i64 %59
  %list_capacity2749 = load i32, ptr %list_capacity_ptr2748, align 4
  %list_needs_growth2750.not = icmp ult i32 %list_len2745, %list_capacity2749
  br i1 %list_needs_growth2750.not, label %list_grow_after2752, label %list_grow2751

slice_loop_after2726:                             ; preds = %list_grow_after2752, %list_table_grow_after2697
  %list_length_ptr_base2801 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2802 = getelementptr inbounds i32, ptr %list_length_ptr_base2801, i64 %59
  %list_len2803 = load i32, ptr %list_length_ptr2802, align 4
  %len_f642804 = uitofp i32 %list_len2803 to double
  %print_number_call2950 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f642804)
  %list_length_ptr_base2974 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2975 = getelementptr inbounds i32, ptr %list_length_ptr_base2974, i64 %59
  %list_len2976 = load i32, ptr %list_length_ptr2975, align 4
  %list_iter_len_f642977 = uitofp i32 %list_len2976 to double
  %iter_has_next_pos299611191.not = icmp eq i32 %list_len2976, 0
  br i1 %iter_has_next_pos299611191.not, label %b220, label %for206_yield.lr.ph

for206_yield.lr.ph:                               ; preds = %slice_loop_after2726
  %61 = sext i32 %list_id2692 to i64
  br label %for206_yield

list_grow2751:                                    ; preds = %slice_loop_body2725
  %list_capacity_doubled2753 = shl i32 %list_capacity2749, 1
  %list_required_capacity2754 = add i32 %list_len2745, 1
  %list_new_capacity2756 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2753, i32 %list_required_capacity2754)
  %list_value_bytes2757 = shl i32 %list_new_capacity2756, 3
  %list_tag_bytes2758 = shl i32 %list_new_capacity2756, 2
  %list_value_base_slot2760 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2732, i64 %59
  %list_tag_base_slot2762 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2736, i64 %59
  %old_list_values2763 = load ptr, ptr %list_value_base_slot2760, align 8
  %old_list_tags2764 = load ptr, ptr %list_tag_base_slot2762, align 8
  %new_list_values2765 = tail call ptr @realloc(ptr %old_list_values2763, i32 %list_value_bytes2757)
  %new_list_tags2766 = tail call ptr @realloc(ptr %old_list_tags2764, i32 %list_tag_bytes2758)
  store ptr %new_list_values2765, ptr %list_value_base_slot2760, align 8
  store ptr %new_list_tags2766, ptr %list_tag_base_slot2762, align 8
  store i32 %list_new_capacity2756, ptr %list_capacity_ptr2748, align 4
  br label %list_grow_after2752

list_grow_after2752:                              ; preds = %list_grow2751, %slice_loop_body2725
  %list_value_base_slot_base2768 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2769 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2768, i64 %59
  %list_value_base2770 = load ptr, ptr %list_value_base_slot2769, align 8
  %62 = sext i32 %list_len2745 to i64
  %list_value_ptr2771 = getelementptr inbounds double, ptr %list_value_base2770, i64 %62
  %list_tag_base_slot_base2772 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2773 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2772, i64 %59
  %list_tag_base2774 = load ptr, ptr %list_tag_base_slot2773, align 8
  %list_tag_ptr2775 = getelementptr inbounds i32, ptr %list_tag_base2774, i64 %62
  store double %list_value2740, ptr %list_value_ptr2771, align 8
  store i32 %list_tag2741, ptr %list_tag_ptr2775, align 4
  %list_len_inc2776 = add i32 %list_len2745, 1
  store i32 %list_len_inc2776, ptr %list_length_ptr2744, align 4
  %slice_next2777 = add nuw nsw i32 %storemerge1090711185, 2
  %slice_in_range_pos2728 = icmp slt i32 %slice_next2777, %clamped_end_hi2691
  br i1 %slice_in_range_pos2728, label %slice_loop_body2725, label %slice_loop_after2726

for206_yield:                                     ; preds = %for206_yield.lr.ph, %print_after3052
  %iter_next29991119011192 = phi double [ 0.000000e+00, %for206_yield.lr.ph ], [ %iter_next2999, %print_after3052 ]
  %iter_next2999 = fadd double %iter_next29991119011192, 1.000000e+00
  %list_iter_index3010 = fptoui double %iter_next29991119011192 to i32
  %list_value_base_slot_base3012 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3013 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3012, i64 %61
  %list_value_base3014 = load ptr, ptr %list_value_base_slot3013, align 8
  %63 = sext i32 %list_iter_index3010 to i64
  %list_value_ptr3015 = getelementptr inbounds double, ptr %list_value_base3014, i64 %63
  %list_tag_base_slot_base3016 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3017 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3016, i64 %61
  %list_tag_base3018 = load ptr, ptr %list_tag_base_slot3017, align 8
  %list_tag_ptr3019 = getelementptr inbounds i32, ptr %list_tag_base3018, i64 %63
  %list_value3020 = load double, ptr %list_value_ptr3015, align 8
  %list_tag3021 = load i32, ptr %list_tag_ptr3019, align 4
  switch i32 %list_tag3021, label %print_number3051 [
    i32 1, label %print_bool3046
    i32 5, label %print_list3048
    i32 7, label %print_tuple3049
    i32 6, label %print_dict3050
    i32 4, label %print_string3047
  ]

print_bool3046:                                   ; preds = %for206_yield
  %bool_true3062 = fcmp ueq double %list_value3020, 0.000000e+00
  br i1 %bool_true3062, label %print_false3064, label %print_true3063

print_string3047:                                 ; preds = %for206_yield
  %string_id3067 = fptoui double %list_value3020 to i32
  %string_ptrs_base3068 = load ptr, ptr @pyib_string_ptrs, align 8
  %64 = sext i32 %string_id3067 to i64
  %string_ptr_slot3069 = getelementptr inbounds ptr, ptr %string_ptrs_base3068, i64 %64
  %string_ptr3070 = load ptr, ptr %string_ptr_slot3069, align 8
  %puts11064 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3070)
  br label %print_after3052

print_list3048:                                   ; preds = %for206_yield
  %putchar11070 = tail call i32 @putchar(i32 91)
  %list_len_id3073 = fptoui double %list_value3020 to i32
  %list_length_ptr_base3074 = load ptr, ptr @pyib_list_lengths, align 8
  %65 = sext i32 %list_len_id3073 to i64
  %list_length_ptr3075 = getelementptr inbounds i32, ptr %list_length_ptr_base3074, i64 %65
  %list_len3076 = load i32, ptr %list_length_ptr3075, align 4
  %print_list_keep_going308211188.not = icmp eq i32 %list_len3076, 0
  br i1 %print_list_keep_going308211188.not, label %print_list_after3080, label %print_list_value3086.peel

print_list_value3086.peel:                        ; preds = %print_list3048
  %list_value_base_slot_base3089.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3090.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3089.peel, i64 %65
  %list_value_base3091.peel = load ptr, ptr %list_value_base_slot3090.peel, align 8
  %list_value3097.peel = load double, ptr %list_value_base3091.peel, align 8
  %print_inline_number_call3099.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value3097.peel)
  %print_list_keep_going3082.peel.not = icmp eq i32 %list_len3076, 1
  br i1 %print_list_keep_going3082.peel.not, label %print_list_after3080, label %print_list_body3079

print_tuple3049:                                  ; preds = %for206_yield
  %putchar11066 = tail call i32 @putchar(i32 40)
  %list_len_id3104 = fptoui double %list_value3020 to i32
  %list_length_ptr_base3105 = load ptr, ptr @pyib_list_lengths, align 8
  %66 = sext i32 %list_len_id3104 to i64
  %list_length_ptr3106 = getelementptr inbounds i32, ptr %list_length_ptr_base3105, i64 %66
  %list_len3107 = load i32, ptr %list_length_ptr3106, align 4
  %cond11352 = icmp eq i32 %list_len3107, 0
  br i1 %cond11352, label %print_tuple_close3134, label %print_list_value3117.peel

print_list_value3117.peel:                        ; preds = %print_tuple3049
  %list_value_base_slot_base3120.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3121.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3120.peel, i64 %66
  %list_value_base3122.peel = load ptr, ptr %list_value_base_slot3121.peel, align 8
  %list_value3128.peel = load double, ptr %list_value_base3122.peel, align 8
  %print_inline_number_call3130.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value3128.peel)
  %cond11353 = icmp eq i32 %list_len3107, 1
  br i1 %cond11353, label %print_tuple_single_comma3133, label %print_list_body3110

print_dict3050:                                   ; preds = %for206_yield
  %putchar11065 = tail call i32 @putchar(i32 123)
  unreachable

print_number3051:                                 ; preds = %for206_yield
  %print_number_call3181 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value3020)
  br label %print_after3052

print_after3052:                                  ; preds = %print_number3051, %print_tuple_close3134, %print_list_after3080, %print_string3047, %print_false3064, %print_true3063
  %iter_has_next_pos2996 = fcmp olt double %iter_next2999, %list_iter_len_f642977
  br i1 %iter_has_next_pos2996, label %for206_yield, label %b220

print_true3063:                                   ; preds = %print_bool3046
  %puts11074 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after3052

print_false3064:                                  ; preds = %print_bool3046
  %puts11073 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after3052

print_list_body3079:                              ; preds = %print_list_value3086.peel, %print_list_body3079
  %storemerge1107111189 = phi i32 [ %print_list_next3101, %print_list_body3079 ], [ 1, %print_list_value3086.peel ]
  %print_list_comma_call3087 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base3089 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3090 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3089, i64 %65
  %list_value_base3091 = load ptr, ptr %list_value_base_slot3090, align 8
  %67 = sext i32 %storemerge1107111189 to i64
  %list_value_ptr3092 = getelementptr inbounds double, ptr %list_value_base3091, i64 %67
  %list_value3097 = load double, ptr %list_value_ptr3092, align 8
  %print_inline_number_call3099 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value3097)
  %print_list_next3101 = add nuw i32 %storemerge1107111189, 1
  %print_list_keep_going3082 = icmp ult i32 %print_list_next3101, %list_len3076
  br i1 %print_list_keep_going3082, label %print_list_body3079, label %print_list_after3080, !llvm.loop !9

print_list_after3080:                             ; preds = %print_list_body3079, %print_list_value3086.peel, %print_list3048
  %puts11072 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after3052

print_list_body3110:                              ; preds = %print_list_value3117.peel, %print_list_body3110
  %storemerge1106711187 = phi i32 [ %print_list_next3132, %print_list_body3110 ], [ 1, %print_list_value3117.peel ]
  %print_list_comma_call3118 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base3120 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3121 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3120, i64 %66
  %list_value_base3122 = load ptr, ptr %list_value_base_slot3121, align 8
  %68 = sext i32 %storemerge1106711187 to i64
  %list_value_ptr3123 = getelementptr inbounds double, ptr %list_value_base3122, i64 %68
  %list_value3128 = load double, ptr %list_value_ptr3123, align 8
  %print_inline_number_call3130 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value3128)
  %print_list_next3132 = add nuw i32 %storemerge1106711187, 1
  %print_list_keep_going3113 = icmp ult i32 %print_list_next3132, %list_len3107
  br i1 %print_list_keep_going3113, label %print_list_body3110, label %print_tuple_close3134, !llvm.loop !10

print_tuple_single_comma3133:                     ; preds = %print_list_value3117.peel
  %putchar11068 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3134

print_tuple_close3134:                            ; preds = %print_list_body3110, %print_tuple3049, %print_tuple_single_comma3133
  %puts11069 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after3052

list_table_grow3287:                              ; preds = %b220
  %list_table_is_empty3289 = icmp eq i32 %list_table_capacity3285, 0
  %list_table_doubled3290 = shl i32 %list_table_capacity3285, 1
  %list_table_new_capacity3291 = select i1 %list_table_is_empty3289, i32 256, i32 %list_table_doubled3290
  %list_table_ptr_bytes3292 = shl i32 %list_table_new_capacity3291, 3
  %list_table_i32_bytes3293 = shl i32 %list_table_new_capacity3291, 2
  %list_table_old3294 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3295 = tail call ptr @realloc(ptr %list_table_old3294, i32 %list_table_ptr_bytes3292)
  store ptr %list_table_new3295, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3296 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3297 = tail call ptr @realloc(ptr %list_table_old3296, i32 %list_table_ptr_bytes3292)
  store ptr %list_table_new3297, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3298 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3299 = tail call ptr @realloc(ptr %list_table_old3298, i32 %list_table_i32_bytes3293)
  store ptr %list_table_new3299, ptr @pyib_list_lengths, align 8
  %list_table_old3300 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3301 = tail call ptr @realloc(ptr %list_table_old3300, i32 %list_table_i32_bytes3293)
  store ptr %list_table_new3301, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3291, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3288

list_table_grow_after3288:                        ; preds = %list_table_grow3287, %b220
  %list_length_ptr_base3302 = load ptr, ptr @pyib_list_lengths, align 8
  %69 = sext i32 %list_id3283 to i64
  %list_length_ptr3303 = getelementptr inbounds i32, ptr %list_length_ptr_base3302, i64 %69
  store i32 0, ptr %list_length_ptr3303, align 4
  %list_capacity_ptr_base3304 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3305 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3304, i64 %69
  store i32 8, ptr %list_capacity_ptr3305, align 4
  %list_values_alloc3306 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3307 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3308 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3309 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3308, i64 %69
  %list_tag_base_slot_base3310 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3311 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3310, i64 %69
  store ptr %list_values_alloc3306, ptr %list_value_base_slot3309, align 8
  store ptr %list_tags_alloc3307, ptr %list_tag_base_slot3311, align 8
  %slice_in_range_pos331911194 = icmp sgt i32 %list_len3253, 0
  br i1 %slice_in_range_pos331911194, label %slice_loop_body3316, label %slice_loop_after3317

slice_loop_body3316:                              ; preds = %list_table_grow_after3288, %list_grow_after3343
  %storemerge1090811195 = phi i32 [ %slice_next3368, %list_grow_after3343 ], [ 0, %list_table_grow_after3288 ]
  %list_value_base_slot_base3323 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3324 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3323, i64 %17
  %list_value_base3325 = load ptr, ptr %list_value_base_slot3324, align 8
  %70 = sext i32 %storemerge1090811195 to i64
  %list_value_ptr3326 = getelementptr inbounds double, ptr %list_value_base3325, i64 %70
  %list_tag_base_slot_base3327 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3328 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3327, i64 %17
  %list_tag_base3329 = load ptr, ptr %list_tag_base_slot3328, align 8
  %list_tag_ptr3330 = getelementptr inbounds i32, ptr %list_tag_base3329, i64 %70
  %list_value3331 = load double, ptr %list_value_ptr3326, align 8
  %list_tag3332 = load i32, ptr %list_tag_ptr3330, align 4
  %list_length_ptr_base3334 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3335 = getelementptr inbounds i32, ptr %list_length_ptr_base3334, i64 %69
  %list_len3336 = load i32, ptr %list_length_ptr3335, align 4
  %list_capacity_ptr_base3338 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3339 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3338, i64 %69
  %list_capacity3340 = load i32, ptr %list_capacity_ptr3339, align 4
  %list_needs_growth3341.not = icmp ult i32 %list_len3336, %list_capacity3340
  br i1 %list_needs_growth3341.not, label %list_grow_after3343, label %list_grow3342

slice_loop_after3317:                             ; preds = %list_grow_after3343, %list_table_grow_after3288
  %list_length_ptr_base3392 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3393 = getelementptr inbounds i32, ptr %list_length_ptr_base3392, i64 %69
  %list_len3394 = load i32, ptr %list_length_ptr3393, align 4
  %len_f643395 = uitofp i32 %list_len3394 to double
  %print_number_call3541 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f643395)
  %list_length_ptr_base3565 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3566 = getelementptr inbounds i32, ptr %list_length_ptr_base3565, i64 %69
  %list_len3567 = load i32, ptr %list_length_ptr3566, align 4
  %list_iter_len_f643568 = uitofp i32 %list_len3567 to double
  %iter_has_next_pos358711201.not = icmp eq i32 %list_len3567, 0
  br i1 %iter_has_next_pos358711201.not, label %b264, label %for250_yield.lr.ph

for250_yield.lr.ph:                               ; preds = %slice_loop_after3317
  %71 = sext i32 %list_id3283 to i64
  br label %for250_yield

list_grow3342:                                    ; preds = %slice_loop_body3316
  %list_capacity_doubled3344 = shl i32 %list_capacity3340, 1
  %list_required_capacity3345 = add i32 %list_len3336, 1
  %list_new_capacity3347 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3344, i32 %list_required_capacity3345)
  %list_value_bytes3348 = shl i32 %list_new_capacity3347, 3
  %list_tag_bytes3349 = shl i32 %list_new_capacity3347, 2
  %list_value_base_slot3351 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3323, i64 %69
  %list_tag_base_slot3353 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3327, i64 %69
  %old_list_values3354 = load ptr, ptr %list_value_base_slot3351, align 8
  %old_list_tags3355 = load ptr, ptr %list_tag_base_slot3353, align 8
  %new_list_values3356 = tail call ptr @realloc(ptr %old_list_values3354, i32 %list_value_bytes3348)
  %new_list_tags3357 = tail call ptr @realloc(ptr %old_list_tags3355, i32 %list_tag_bytes3349)
  store ptr %new_list_values3356, ptr %list_value_base_slot3351, align 8
  store ptr %new_list_tags3357, ptr %list_tag_base_slot3353, align 8
  store i32 %list_new_capacity3347, ptr %list_capacity_ptr3339, align 4
  br label %list_grow_after3343

list_grow_after3343:                              ; preds = %list_grow3342, %slice_loop_body3316
  %list_value_base_slot_base3359 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3360 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3359, i64 %69
  %list_value_base3361 = load ptr, ptr %list_value_base_slot3360, align 8
  %72 = sext i32 %list_len3336 to i64
  %list_value_ptr3362 = getelementptr inbounds double, ptr %list_value_base3361, i64 %72
  %list_tag_base_slot_base3363 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3364 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3363, i64 %69
  %list_tag_base3365 = load ptr, ptr %list_tag_base_slot3364, align 8
  %list_tag_ptr3366 = getelementptr inbounds i32, ptr %list_tag_base3365, i64 %72
  store double %list_value3331, ptr %list_value_ptr3362, align 8
  store i32 %list_tag3332, ptr %list_tag_ptr3366, align 4
  %list_len_inc3367 = add i32 %list_len3336, 1
  store i32 %list_len_inc3367, ptr %list_length_ptr3335, align 4
  %slice_next3368 = add i32 %storemerge1090811195, 3
  %slice_in_range_pos3319 = icmp slt i32 %slice_next3368, %list_len3253
  br i1 %slice_in_range_pos3319, label %slice_loop_body3316, label %slice_loop_after3317

for250_yield:                                     ; preds = %for250_yield.lr.ph, %print_after3643
  %iter_next35901120011202 = phi double [ 0.000000e+00, %for250_yield.lr.ph ], [ %iter_next3590, %print_after3643 ]
  %iter_next3590 = fadd double %iter_next35901120011202, 1.000000e+00
  %list_iter_index3601 = fptoui double %iter_next35901120011202 to i32
  %list_value_base_slot_base3603 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3604 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3603, i64 %71
  %list_value_base3605 = load ptr, ptr %list_value_base_slot3604, align 8
  %73 = sext i32 %list_iter_index3601 to i64
  %list_value_ptr3606 = getelementptr inbounds double, ptr %list_value_base3605, i64 %73
  %list_tag_base_slot_base3607 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3608 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3607, i64 %71
  %list_tag_base3609 = load ptr, ptr %list_tag_base_slot3608, align 8
  %list_tag_ptr3610 = getelementptr inbounds i32, ptr %list_tag_base3609, i64 %73
  %list_value3611 = load double, ptr %list_value_ptr3606, align 8
  %list_tag3612 = load i32, ptr %list_tag_ptr3610, align 4
  switch i32 %list_tag3612, label %print_number3642 [
    i32 1, label %print_bool3637
    i32 5, label %print_list3639
    i32 7, label %print_tuple3640
    i32 6, label %print_dict3641
    i32 4, label %print_string3638
  ]

print_bool3637:                                   ; preds = %for250_yield
  %bool_true3653 = fcmp ueq double %list_value3611, 0.000000e+00
  br i1 %bool_true3653, label %print_false3655, label %print_true3654

print_string3638:                                 ; preds = %for250_yield
  %string_id3658 = fptoui double %list_value3611 to i32
  %string_ptrs_base3659 = load ptr, ptr @pyib_string_ptrs, align 8
  %74 = sext i32 %string_id3658 to i64
  %string_ptr_slot3660 = getelementptr inbounds ptr, ptr %string_ptrs_base3659, i64 %74
  %string_ptr3661 = load ptr, ptr %string_ptr_slot3660, align 8
  %puts11051 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3661)
  br label %print_after3643

print_list3639:                                   ; preds = %for250_yield
  %putchar11057 = tail call i32 @putchar(i32 91)
  %list_len_id3664 = fptoui double %list_value3611 to i32
  %list_length_ptr_base3665 = load ptr, ptr @pyib_list_lengths, align 8
  %75 = sext i32 %list_len_id3664 to i64
  %list_length_ptr3666 = getelementptr inbounds i32, ptr %list_length_ptr_base3665, i64 %75
  %list_len3667 = load i32, ptr %list_length_ptr3666, align 4
  %print_list_keep_going367311198.not = icmp eq i32 %list_len3667, 0
  br i1 %print_list_keep_going367311198.not, label %print_list_after3671, label %print_list_value3677.peel

print_list_value3677.peel:                        ; preds = %print_list3639
  %list_value_base_slot_base3680.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3681.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3680.peel, i64 %75
  %list_value_base3682.peel = load ptr, ptr %list_value_base_slot3681.peel, align 8
  %list_value3688.peel = load double, ptr %list_value_base3682.peel, align 8
  %print_inline_number_call3690.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value3688.peel)
  %print_list_keep_going3673.peel.not = icmp eq i32 %list_len3667, 1
  br i1 %print_list_keep_going3673.peel.not, label %print_list_after3671, label %print_list_body3670

print_tuple3640:                                  ; preds = %for250_yield
  %putchar11053 = tail call i32 @putchar(i32 40)
  %list_len_id3695 = fptoui double %list_value3611 to i32
  %list_length_ptr_base3696 = load ptr, ptr @pyib_list_lengths, align 8
  %76 = sext i32 %list_len_id3695 to i64
  %list_length_ptr3697 = getelementptr inbounds i32, ptr %list_length_ptr_base3696, i64 %76
  %list_len3698 = load i32, ptr %list_length_ptr3697, align 4
  %cond11354 = icmp eq i32 %list_len3698, 0
  br i1 %cond11354, label %print_tuple_close3725, label %print_list_value3708.peel

print_list_value3708.peel:                        ; preds = %print_tuple3640
  %list_value_base_slot_base3711.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3712.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3711.peel, i64 %76
  %list_value_base3713.peel = load ptr, ptr %list_value_base_slot3712.peel, align 8
  %list_value3719.peel = load double, ptr %list_value_base3713.peel, align 8
  %print_inline_number_call3721.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value3719.peel)
  %cond11355 = icmp eq i32 %list_len3698, 1
  br i1 %cond11355, label %print_tuple_single_comma3724, label %print_list_body3701

print_dict3641:                                   ; preds = %for250_yield
  %putchar11052 = tail call i32 @putchar(i32 123)
  unreachable

print_number3642:                                 ; preds = %for250_yield
  %print_number_call3772 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value3611)
  br label %print_after3643

print_after3643:                                  ; preds = %print_number3642, %print_tuple_close3725, %print_list_after3671, %print_string3638, %print_false3655, %print_true3654
  %iter_has_next_pos3587 = fcmp olt double %iter_next3590, %list_iter_len_f643568
  br i1 %iter_has_next_pos3587, label %for250_yield, label %b264

print_true3654:                                   ; preds = %print_bool3637
  %puts11061 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after3643

print_false3655:                                  ; preds = %print_bool3637
  %puts11060 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after3643

print_list_body3670:                              ; preds = %print_list_value3677.peel, %print_list_body3670
  %storemerge1105811199 = phi i32 [ %print_list_next3692, %print_list_body3670 ], [ 1, %print_list_value3677.peel ]
  %print_list_comma_call3678 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base3680 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3681 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3680, i64 %75
  %list_value_base3682 = load ptr, ptr %list_value_base_slot3681, align 8
  %77 = sext i32 %storemerge1105811199 to i64
  %list_value_ptr3683 = getelementptr inbounds double, ptr %list_value_base3682, i64 %77
  %list_value3688 = load double, ptr %list_value_ptr3683, align 8
  %print_inline_number_call3690 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value3688)
  %print_list_next3692 = add nuw i32 %storemerge1105811199, 1
  %print_list_keep_going3673 = icmp ult i32 %print_list_next3692, %list_len3667
  br i1 %print_list_keep_going3673, label %print_list_body3670, label %print_list_after3671, !llvm.loop !11

print_list_after3671:                             ; preds = %print_list_body3670, %print_list_value3677.peel, %print_list3639
  %puts11059 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after3643

print_list_body3701:                              ; preds = %print_list_value3708.peel, %print_list_body3701
  %storemerge1105411197 = phi i32 [ %print_list_next3723, %print_list_body3701 ], [ 1, %print_list_value3708.peel ]
  %print_list_comma_call3709 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base3711 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3712 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3711, i64 %76
  %list_value_base3713 = load ptr, ptr %list_value_base_slot3712, align 8
  %78 = sext i32 %storemerge1105411197 to i64
  %list_value_ptr3714 = getelementptr inbounds double, ptr %list_value_base3713, i64 %78
  %list_value3719 = load double, ptr %list_value_ptr3714, align 8
  %print_inline_number_call3721 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value3719)
  %print_list_next3723 = add nuw i32 %storemerge1105411197, 1
  %print_list_keep_going3704 = icmp ult i32 %print_list_next3723, %list_len3698
  br i1 %print_list_keep_going3704, label %print_list_body3701, label %print_tuple_close3725, !llvm.loop !12

print_tuple_single_comma3724:                     ; preds = %print_list_value3708.peel
  %putchar11055 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3725

print_tuple_close3725:                            ; preds = %print_list_body3701, %print_tuple3640, %print_tuple_single_comma3724
  %puts11056 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after3643

list_table_grow3878:                              ; preds = %b264
  %list_table_is_empty3880 = icmp eq i32 %list_table_capacity3876, 0
  %list_table_doubled3881 = shl i32 %list_table_capacity3876, 1
  %list_table_new_capacity3882 = select i1 %list_table_is_empty3880, i32 256, i32 %list_table_doubled3881
  %list_table_ptr_bytes3883 = shl i32 %list_table_new_capacity3882, 3
  %list_table_i32_bytes3884 = shl i32 %list_table_new_capacity3882, 2
  %list_table_old3885 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3886 = tail call ptr @realloc(ptr %list_table_old3885, i32 %list_table_ptr_bytes3883)
  store ptr %list_table_new3886, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3887 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3888 = tail call ptr @realloc(ptr %list_table_old3887, i32 %list_table_ptr_bytes3883)
  store ptr %list_table_new3888, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3889 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3890 = tail call ptr @realloc(ptr %list_table_old3889, i32 %list_table_i32_bytes3884)
  store ptr %list_table_new3890, ptr @pyib_list_lengths, align 8
  %list_table_old3891 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3892 = tail call ptr @realloc(ptr %list_table_old3891, i32 %list_table_i32_bytes3884)
  store ptr %list_table_new3892, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3882, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3879

list_table_grow_after3879:                        ; preds = %list_table_grow3878, %b264
  %list_length_ptr_base3893 = load ptr, ptr @pyib_list_lengths, align 8
  %79 = sext i32 %list_id3874 to i64
  %list_length_ptr3894 = getelementptr inbounds i32, ptr %list_length_ptr_base3893, i64 %79
  store i32 0, ptr %list_length_ptr3894, align 4
  %list_capacity_ptr_base3895 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3896 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3895, i64 %79
  store i32 8, ptr %list_capacity_ptr3896, align 4
  %list_values_alloc3897 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3898 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3899 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3900 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3899, i64 %79
  %list_tag_base_slot_base3901 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3902 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3901, i64 %79
  store ptr %list_values_alloc3897, ptr %list_value_base_slot3900, align 8
  store ptr %list_tags_alloc3898, ptr %list_tag_base_slot3902, align 8
  br label %slice_loop_body3907

slice_loop_body3907:                              ; preds = %list_table_grow_after3879, %list_grow_after3934
  %storemerge1090911205 = phi i32 [ %slice_next3959, %list_grow_after3934 ], [ %clamped_start3858, %list_table_grow_after3879 ]
  %list_value_base_slot_base3914 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3915 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3914, i64 %17
  %list_value_base3916 = load ptr, ptr %list_value_base_slot3915, align 8
  %80 = sext i32 %storemerge1090911205 to i64
  %list_value_ptr3917 = getelementptr inbounds double, ptr %list_value_base3916, i64 %80
  %list_tag_base_slot_base3918 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3919 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3918, i64 %17
  %list_tag_base3920 = load ptr, ptr %list_tag_base_slot3919, align 8
  %list_tag_ptr3921 = getelementptr inbounds i32, ptr %list_tag_base3920, i64 %80
  %list_value3922 = load double, ptr %list_value_ptr3917, align 8
  %list_tag3923 = load i32, ptr %list_tag_ptr3921, align 4
  %list_length_ptr_base3925 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3926 = getelementptr inbounds i32, ptr %list_length_ptr_base3925, i64 %79
  %list_len3927 = load i32, ptr %list_length_ptr3926, align 4
  %list_capacity_ptr_base3929 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3930 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3929, i64 %79
  %list_capacity3931 = load i32, ptr %list_capacity_ptr3930, align 4
  %list_needs_growth3932.not = icmp ult i32 %list_len3927, %list_capacity3931
  br i1 %list_needs_growth3932.not, label %list_grow_after3934, label %list_grow3933

slice_loop_after3908:                             ; preds = %list_grow_after3934
  %list_length_ptr_base3983 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3984 = getelementptr inbounds i32, ptr %list_length_ptr_base3983, i64 %79
  %list_len3985 = load i32, ptr %list_length_ptr3984, align 4
  %len_f643986 = uitofp i32 %list_len3985 to double
  %print_number_call4132 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f643986)
  %list_length_ptr_base4156 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4157 = getelementptr inbounds i32, ptr %list_length_ptr_base4156, i64 %79
  %list_len4158 = load i32, ptr %list_length_ptr4157, align 4
  %list_iter_len_f644159 = uitofp i32 %list_len4158 to double
  %iter_has_next_pos417811211.not = icmp eq i32 %list_len4158, 0
  br i1 %iter_has_next_pos417811211.not, label %b310, label %for294_yield.lr.ph

for294_yield.lr.ph:                               ; preds = %slice_loop_after3908
  %81 = sext i32 %list_id3874 to i64
  br label %for294_yield

list_grow3933:                                    ; preds = %slice_loop_body3907
  %list_capacity_doubled3935 = shl i32 %list_capacity3931, 1
  %list_required_capacity3936 = add i32 %list_len3927, 1
  %list_new_capacity3938 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3935, i32 %list_required_capacity3936)
  %list_value_bytes3939 = shl i32 %list_new_capacity3938, 3
  %list_tag_bytes3940 = shl i32 %list_new_capacity3938, 2
  %list_value_base_slot3942 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3914, i64 %79
  %list_tag_base_slot3944 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3918, i64 %79
  %old_list_values3945 = load ptr, ptr %list_value_base_slot3942, align 8
  %old_list_tags3946 = load ptr, ptr %list_tag_base_slot3944, align 8
  %new_list_values3947 = tail call ptr @realloc(ptr %old_list_values3945, i32 %list_value_bytes3939)
  %new_list_tags3948 = tail call ptr @realloc(ptr %old_list_tags3946, i32 %list_tag_bytes3940)
  store ptr %new_list_values3947, ptr %list_value_base_slot3942, align 8
  store ptr %new_list_tags3948, ptr %list_tag_base_slot3944, align 8
  store i32 %list_new_capacity3938, ptr %list_capacity_ptr3930, align 4
  br label %list_grow_after3934

list_grow_after3934:                              ; preds = %list_grow3933, %slice_loop_body3907
  %list_value_base_slot_base3950 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3951 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3950, i64 %79
  %list_value_base3952 = load ptr, ptr %list_value_base_slot3951, align 8
  %82 = sext i32 %list_len3927 to i64
  %list_value_ptr3953 = getelementptr inbounds double, ptr %list_value_base3952, i64 %82
  %list_tag_base_slot_base3954 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3955 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3954, i64 %79
  %list_tag_base3956 = load ptr, ptr %list_tag_base_slot3955, align 8
  %list_tag_ptr3957 = getelementptr inbounds i32, ptr %list_tag_base3956, i64 %82
  store double %list_value3922, ptr %list_value_ptr3953, align 8
  store i32 %list_tag3923, ptr %list_tag_ptr3957, align 4
  %list_len_inc3958 = add i32 %list_len3927, 1
  store i32 %list_len_inc3958, ptr %list_length_ptr3926, align 4
  %slice_next3959 = add nsw i32 %storemerge1090911205, -1
  %slice_in_range_neg3911 = icmp sgt i32 %slice_next3959, %clamped_end_hi3873
  br i1 %slice_in_range_neg3911, label %slice_loop_body3907, label %slice_loop_after3908

for294_yield:                                     ; preds = %for294_yield.lr.ph, %print_after4234
  %iter_next41811121011212 = phi double [ 0.000000e+00, %for294_yield.lr.ph ], [ %iter_next4181, %print_after4234 ]
  %iter_next4181 = fadd double %iter_next41811121011212, 1.000000e+00
  %list_iter_index4192 = fptoui double %iter_next41811121011212 to i32
  %list_value_base_slot_base4194 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4195 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4194, i64 %81
  %list_value_base4196 = load ptr, ptr %list_value_base_slot4195, align 8
  %83 = sext i32 %list_iter_index4192 to i64
  %list_value_ptr4197 = getelementptr inbounds double, ptr %list_value_base4196, i64 %83
  %list_tag_base_slot_base4198 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4199 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4198, i64 %81
  %list_tag_base4200 = load ptr, ptr %list_tag_base_slot4199, align 8
  %list_tag_ptr4201 = getelementptr inbounds i32, ptr %list_tag_base4200, i64 %83
  %list_value4202 = load double, ptr %list_value_ptr4197, align 8
  %list_tag4203 = load i32, ptr %list_tag_ptr4201, align 4
  switch i32 %list_tag4203, label %print_number4233 [
    i32 1, label %print_bool4228
    i32 5, label %print_list4230
    i32 7, label %print_tuple4231
    i32 6, label %print_dict4232
    i32 4, label %print_string4229
  ]

print_bool4228:                                   ; preds = %for294_yield
  %bool_true4244 = fcmp ueq double %list_value4202, 0.000000e+00
  br i1 %bool_true4244, label %print_false4246, label %print_true4245

print_string4229:                                 ; preds = %for294_yield
  %string_id4249 = fptoui double %list_value4202 to i32
  %string_ptrs_base4250 = load ptr, ptr @pyib_string_ptrs, align 8
  %84 = sext i32 %string_id4249 to i64
  %string_ptr_slot4251 = getelementptr inbounds ptr, ptr %string_ptrs_base4250, i64 %84
  %string_ptr4252 = load ptr, ptr %string_ptr_slot4251, align 8
  %puts11038 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr4252)
  br label %print_after4234

print_list4230:                                   ; preds = %for294_yield
  %putchar11044 = tail call i32 @putchar(i32 91)
  %list_len_id4255 = fptoui double %list_value4202 to i32
  %list_length_ptr_base4256 = load ptr, ptr @pyib_list_lengths, align 8
  %85 = sext i32 %list_len_id4255 to i64
  %list_length_ptr4257 = getelementptr inbounds i32, ptr %list_length_ptr_base4256, i64 %85
  %list_len4258 = load i32, ptr %list_length_ptr4257, align 4
  %print_list_keep_going426411208.not = icmp eq i32 %list_len4258, 0
  br i1 %print_list_keep_going426411208.not, label %print_list_after4262, label %print_list_value4268.peel

print_list_value4268.peel:                        ; preds = %print_list4230
  %list_value_base_slot_base4271.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4272.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4271.peel, i64 %85
  %list_value_base4273.peel = load ptr, ptr %list_value_base_slot4272.peel, align 8
  %list_value4279.peel = load double, ptr %list_value_base4273.peel, align 8
  %print_inline_number_call4281.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value4279.peel)
  %print_list_keep_going4264.peel.not = icmp eq i32 %list_len4258, 1
  br i1 %print_list_keep_going4264.peel.not, label %print_list_after4262, label %print_list_body4261

print_tuple4231:                                  ; preds = %for294_yield
  %putchar11040 = tail call i32 @putchar(i32 40)
  %list_len_id4286 = fptoui double %list_value4202 to i32
  %list_length_ptr_base4287 = load ptr, ptr @pyib_list_lengths, align 8
  %86 = sext i32 %list_len_id4286 to i64
  %list_length_ptr4288 = getelementptr inbounds i32, ptr %list_length_ptr_base4287, i64 %86
  %list_len4289 = load i32, ptr %list_length_ptr4288, align 4
  %cond11356 = icmp eq i32 %list_len4289, 0
  br i1 %cond11356, label %print_tuple_close4316, label %print_list_value4299.peel

print_list_value4299.peel:                        ; preds = %print_tuple4231
  %list_value_base_slot_base4302.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4303.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4302.peel, i64 %86
  %list_value_base4304.peel = load ptr, ptr %list_value_base_slot4303.peel, align 8
  %list_value4310.peel = load double, ptr %list_value_base4304.peel, align 8
  %print_inline_number_call4312.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value4310.peel)
  %cond11357 = icmp eq i32 %list_len4289, 1
  br i1 %cond11357, label %print_tuple_single_comma4315, label %print_list_body4292

print_dict4232:                                   ; preds = %for294_yield
  %putchar11039 = tail call i32 @putchar(i32 123)
  unreachable

print_number4233:                                 ; preds = %for294_yield
  %print_number_call4363 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value4202)
  br label %print_after4234

print_after4234:                                  ; preds = %print_number4233, %print_tuple_close4316, %print_list_after4262, %print_string4229, %print_false4246, %print_true4245
  %iter_has_next_pos4178 = fcmp olt double %iter_next4181, %list_iter_len_f644159
  br i1 %iter_has_next_pos4178, label %for294_yield, label %b310

print_true4245:                                   ; preds = %print_bool4228
  %puts11048 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after4234

print_false4246:                                  ; preds = %print_bool4228
  %puts11047 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after4234

print_list_body4261:                              ; preds = %print_list_value4268.peel, %print_list_body4261
  %storemerge1104511209 = phi i32 [ %print_list_next4283, %print_list_body4261 ], [ 1, %print_list_value4268.peel ]
  %print_list_comma_call4269 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base4271 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4272 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4271, i64 %85
  %list_value_base4273 = load ptr, ptr %list_value_base_slot4272, align 8
  %87 = sext i32 %storemerge1104511209 to i64
  %list_value_ptr4274 = getelementptr inbounds double, ptr %list_value_base4273, i64 %87
  %list_value4279 = load double, ptr %list_value_ptr4274, align 8
  %print_inline_number_call4281 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value4279)
  %print_list_next4283 = add nuw i32 %storemerge1104511209, 1
  %print_list_keep_going4264 = icmp ult i32 %print_list_next4283, %list_len4258
  br i1 %print_list_keep_going4264, label %print_list_body4261, label %print_list_after4262, !llvm.loop !13

print_list_after4262:                             ; preds = %print_list_body4261, %print_list_value4268.peel, %print_list4230
  %puts11046 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after4234

print_list_body4292:                              ; preds = %print_list_value4299.peel, %print_list_body4292
  %storemerge1104111207 = phi i32 [ %print_list_next4314, %print_list_body4292 ], [ 1, %print_list_value4299.peel ]
  %print_list_comma_call4300 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base4302 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4303 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4302, i64 %86
  %list_value_base4304 = load ptr, ptr %list_value_base_slot4303, align 8
  %88 = sext i32 %storemerge1104111207 to i64
  %list_value_ptr4305 = getelementptr inbounds double, ptr %list_value_base4304, i64 %88
  %list_value4310 = load double, ptr %list_value_ptr4305, align 8
  %print_inline_number_call4312 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value4310)
  %print_list_next4314 = add nuw i32 %storemerge1104111207, 1
  %print_list_keep_going4295 = icmp ult i32 %print_list_next4314, %list_len4289
  br i1 %print_list_keep_going4295, label %print_list_body4292, label %print_tuple_close4316, !llvm.loop !14

print_tuple_single_comma4315:                     ; preds = %print_list_value4299.peel
  %putchar11042 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4316

print_tuple_close4316:                            ; preds = %print_list_body4292, %print_tuple4231, %print_tuple_single_comma4315
  %puts11043 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after4234

list_table_grow4469:                              ; preds = %b310
  %list_table_is_empty4471 = icmp eq i32 %list_table_capacity4467, 0
  %list_table_doubled4472 = shl i32 %list_table_capacity4467, 1
  %list_table_new_capacity4473 = select i1 %list_table_is_empty4471, i32 256, i32 %list_table_doubled4472
  %list_table_ptr_bytes4474 = shl i32 %list_table_new_capacity4473, 3
  %list_table_i32_bytes4475 = shl i32 %list_table_new_capacity4473, 2
  %list_table_old4476 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4477 = tail call ptr @realloc(ptr %list_table_old4476, i32 %list_table_ptr_bytes4474)
  store ptr %list_table_new4477, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4478 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4479 = tail call ptr @realloc(ptr %list_table_old4478, i32 %list_table_ptr_bytes4474)
  store ptr %list_table_new4479, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4480 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4481 = tail call ptr @realloc(ptr %list_table_old4480, i32 %list_table_i32_bytes4475)
  store ptr %list_table_new4481, ptr @pyib_list_lengths, align 8
  %list_table_old4482 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4483 = tail call ptr @realloc(ptr %list_table_old4482, i32 %list_table_i32_bytes4475)
  store ptr %list_table_new4483, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4473, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4470

list_table_grow_after4470:                        ; preds = %list_table_grow4469, %b310
  %list_length_ptr_base4484 = load ptr, ptr @pyib_list_lengths, align 8
  %89 = sext i32 %list_id4465 to i64
  %list_length_ptr4485 = getelementptr inbounds i32, ptr %list_length_ptr_base4484, i64 %89
  store i32 0, ptr %list_length_ptr4485, align 4
  %list_capacity_ptr_base4486 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4487 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4486, i64 %89
  store i32 8, ptr %list_capacity_ptr4487, align 4
  %list_values_alloc4488 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4489 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4490 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4491 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4490, i64 %89
  %list_tag_base_slot_base4492 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4493 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4492, i64 %89
  store ptr %list_values_alloc4488, ptr %list_value_base_slot4491, align 8
  store ptr %list_tags_alloc4489, ptr %list_tag_base_slot4493, align 8
  br label %slice_loop_body4498

slice_loop_body4498:                              ; preds = %list_table_grow_after4470, %list_grow_after4525
  %storemerge1091011214 = phi i32 [ 7, %list_table_grow_after4470 ], [ %slice_next4550, %list_grow_after4525 ]
  %list_value_base_slot_base4505 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4506 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4505, i64 %17
  %list_value_base4507 = load ptr, ptr %list_value_base_slot4506, align 8
  %90 = sext i32 %storemerge1091011214 to i64
  %list_value_ptr4508 = getelementptr inbounds double, ptr %list_value_base4507, i64 %90
  %list_tag_base_slot_base4509 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4510 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4509, i64 %17
  %list_tag_base4511 = load ptr, ptr %list_tag_base_slot4510, align 8
  %list_tag_ptr4512 = getelementptr inbounds i32, ptr %list_tag_base4511, i64 %90
  %list_value4513 = load double, ptr %list_value_ptr4508, align 8
  %list_tag4514 = load i32, ptr %list_tag_ptr4512, align 4
  %list_length_ptr_base4516 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4517 = getelementptr inbounds i32, ptr %list_length_ptr_base4516, i64 %89
  %list_len4518 = load i32, ptr %list_length_ptr4517, align 4
  %list_capacity_ptr_base4520 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4521 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4520, i64 %89
  %list_capacity4522 = load i32, ptr %list_capacity_ptr4521, align 4
  %list_needs_growth4523.not = icmp ult i32 %list_len4518, %list_capacity4522
  br i1 %list_needs_growth4523.not, label %list_grow_after4525, label %list_grow4524

slice_loop_after4499:                             ; preds = %list_grow_after4525
  %list_length_ptr_base4574 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4575 = getelementptr inbounds i32, ptr %list_length_ptr_base4574, i64 %89
  %list_len4576 = load i32, ptr %list_length_ptr4575, align 4
  %len_f644577 = uitofp i32 %list_len4576 to double
  %print_number_call4723 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f644577)
  %list_length_ptr_base4747 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4748 = getelementptr inbounds i32, ptr %list_length_ptr_base4747, i64 %89
  %list_len4749 = load i32, ptr %list_length_ptr4748, align 4
  %list_iter_len_f644750 = uitofp i32 %list_len4749 to double
  %iter_has_next_pos476911220.not = icmp eq i32 %list_len4749, 0
  br i1 %iter_has_next_pos476911220.not, label %b356, label %for340_yield.lr.ph

for340_yield.lr.ph:                               ; preds = %slice_loop_after4499
  %91 = sext i32 %list_id4465 to i64
  br label %for340_yield

list_grow4524:                                    ; preds = %slice_loop_body4498
  %list_capacity_doubled4526 = shl i32 %list_capacity4522, 1
  %list_required_capacity4527 = add i32 %list_len4518, 1
  %list_new_capacity4529 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4526, i32 %list_required_capacity4527)
  %list_value_bytes4530 = shl i32 %list_new_capacity4529, 3
  %list_tag_bytes4531 = shl i32 %list_new_capacity4529, 2
  %list_value_base_slot4533 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4505, i64 %89
  %list_tag_base_slot4535 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4509, i64 %89
  %old_list_values4536 = load ptr, ptr %list_value_base_slot4533, align 8
  %old_list_tags4537 = load ptr, ptr %list_tag_base_slot4535, align 8
  %new_list_values4538 = tail call ptr @realloc(ptr %old_list_values4536, i32 %list_value_bytes4530)
  %new_list_tags4539 = tail call ptr @realloc(ptr %old_list_tags4537, i32 %list_tag_bytes4531)
  store ptr %new_list_values4538, ptr %list_value_base_slot4533, align 8
  store ptr %new_list_tags4539, ptr %list_tag_base_slot4535, align 8
  store i32 %list_new_capacity4529, ptr %list_capacity_ptr4521, align 4
  br label %list_grow_after4525

list_grow_after4525:                              ; preds = %list_grow4524, %slice_loop_body4498
  %list_value_base_slot_base4541 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4542 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4541, i64 %89
  %list_value_base4543 = load ptr, ptr %list_value_base_slot4542, align 8
  %92 = sext i32 %list_len4518 to i64
  %list_value_ptr4544 = getelementptr inbounds double, ptr %list_value_base4543, i64 %92
  %list_tag_base_slot_base4545 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4546 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4545, i64 %89
  %list_tag_base4547 = load ptr, ptr %list_tag_base_slot4546, align 8
  %list_tag_ptr4548 = getelementptr inbounds i32, ptr %list_tag_base4547, i64 %92
  store double %list_value4513, ptr %list_value_ptr4544, align 8
  store i32 %list_tag4514, ptr %list_tag_ptr4548, align 4
  %list_len_inc4549 = add i32 %list_len4518, 1
  store i32 %list_len_inc4549, ptr %list_length_ptr4517, align 4
  %slice_next4550 = add nsw i32 %storemerge1091011214, -1
  %slice_in_range_neg4502 = icmp sgt i32 %slice_next4550, %clamped_end_hi4464
  br i1 %slice_in_range_neg4502, label %slice_loop_body4498, label %slice_loop_after4499

for340_yield:                                     ; preds = %for340_yield.lr.ph, %print_after4825
  %iter_next47721121911221 = phi double [ 0.000000e+00, %for340_yield.lr.ph ], [ %iter_next4772, %print_after4825 ]
  %iter_next4772 = fadd double %iter_next47721121911221, 1.000000e+00
  %list_iter_index4783 = fptoui double %iter_next47721121911221 to i32
  %list_value_base_slot_base4785 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4786 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4785, i64 %91
  %list_value_base4787 = load ptr, ptr %list_value_base_slot4786, align 8
  %93 = sext i32 %list_iter_index4783 to i64
  %list_value_ptr4788 = getelementptr inbounds double, ptr %list_value_base4787, i64 %93
  %list_tag_base_slot_base4789 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4790 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4789, i64 %91
  %list_tag_base4791 = load ptr, ptr %list_tag_base_slot4790, align 8
  %list_tag_ptr4792 = getelementptr inbounds i32, ptr %list_tag_base4791, i64 %93
  %list_value4793 = load double, ptr %list_value_ptr4788, align 8
  %list_tag4794 = load i32, ptr %list_tag_ptr4792, align 4
  switch i32 %list_tag4794, label %print_number4824 [
    i32 1, label %print_bool4819
    i32 5, label %print_list4821
    i32 7, label %print_tuple4822
    i32 6, label %print_dict4823
    i32 4, label %print_string4820
  ]

print_bool4819:                                   ; preds = %for340_yield
  %bool_true4835 = fcmp ueq double %list_value4793, 0.000000e+00
  br i1 %bool_true4835, label %print_false4837, label %print_true4836

print_string4820:                                 ; preds = %for340_yield
  %string_id4840 = fptoui double %list_value4793 to i32
  %string_ptrs_base4841 = load ptr, ptr @pyib_string_ptrs, align 8
  %94 = sext i32 %string_id4840 to i64
  %string_ptr_slot4842 = getelementptr inbounds ptr, ptr %string_ptrs_base4841, i64 %94
  %string_ptr4843 = load ptr, ptr %string_ptr_slot4842, align 8
  %puts11025 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr4843)
  br label %print_after4825

print_list4821:                                   ; preds = %for340_yield
  %putchar11031 = tail call i32 @putchar(i32 91)
  %list_len_id4846 = fptoui double %list_value4793 to i32
  %list_length_ptr_base4847 = load ptr, ptr @pyib_list_lengths, align 8
  %95 = sext i32 %list_len_id4846 to i64
  %list_length_ptr4848 = getelementptr inbounds i32, ptr %list_length_ptr_base4847, i64 %95
  %list_len4849 = load i32, ptr %list_length_ptr4848, align 4
  %print_list_keep_going485511217.not = icmp eq i32 %list_len4849, 0
  br i1 %print_list_keep_going485511217.not, label %print_list_after4853, label %print_list_value4859.peel

print_list_value4859.peel:                        ; preds = %print_list4821
  %list_value_base_slot_base4862.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4863.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4862.peel, i64 %95
  %list_value_base4864.peel = load ptr, ptr %list_value_base_slot4863.peel, align 8
  %list_value4870.peel = load double, ptr %list_value_base4864.peel, align 8
  %print_inline_number_call4872.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value4870.peel)
  %print_list_keep_going4855.peel.not = icmp eq i32 %list_len4849, 1
  br i1 %print_list_keep_going4855.peel.not, label %print_list_after4853, label %print_list_body4852

print_tuple4822:                                  ; preds = %for340_yield
  %putchar11027 = tail call i32 @putchar(i32 40)
  %list_len_id4877 = fptoui double %list_value4793 to i32
  %list_length_ptr_base4878 = load ptr, ptr @pyib_list_lengths, align 8
  %96 = sext i32 %list_len_id4877 to i64
  %list_length_ptr4879 = getelementptr inbounds i32, ptr %list_length_ptr_base4878, i64 %96
  %list_len4880 = load i32, ptr %list_length_ptr4879, align 4
  %cond11358 = icmp eq i32 %list_len4880, 0
  br i1 %cond11358, label %print_tuple_close4907, label %print_list_value4890.peel

print_list_value4890.peel:                        ; preds = %print_tuple4822
  %list_value_base_slot_base4893.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4894.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4893.peel, i64 %96
  %list_value_base4895.peel = load ptr, ptr %list_value_base_slot4894.peel, align 8
  %list_value4901.peel = load double, ptr %list_value_base4895.peel, align 8
  %print_inline_number_call4903.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value4901.peel)
  %cond11359 = icmp eq i32 %list_len4880, 1
  br i1 %cond11359, label %print_tuple_single_comma4906, label %print_list_body4883

print_dict4823:                                   ; preds = %for340_yield
  %putchar11026 = tail call i32 @putchar(i32 123)
  unreachable

print_number4824:                                 ; preds = %for340_yield
  %print_number_call4954 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value4793)
  br label %print_after4825

print_after4825:                                  ; preds = %print_number4824, %print_tuple_close4907, %print_list_after4853, %print_string4820, %print_false4837, %print_true4836
  %iter_has_next_pos4769 = fcmp olt double %iter_next4772, %list_iter_len_f644750
  br i1 %iter_has_next_pos4769, label %for340_yield, label %b356

print_true4836:                                   ; preds = %print_bool4819
  %puts11035 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after4825

print_false4837:                                  ; preds = %print_bool4819
  %puts11034 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after4825

print_list_body4852:                              ; preds = %print_list_value4859.peel, %print_list_body4852
  %storemerge1103211218 = phi i32 [ %print_list_next4874, %print_list_body4852 ], [ 1, %print_list_value4859.peel ]
  %print_list_comma_call4860 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base4862 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4863 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4862, i64 %95
  %list_value_base4864 = load ptr, ptr %list_value_base_slot4863, align 8
  %97 = sext i32 %storemerge1103211218 to i64
  %list_value_ptr4865 = getelementptr inbounds double, ptr %list_value_base4864, i64 %97
  %list_value4870 = load double, ptr %list_value_ptr4865, align 8
  %print_inline_number_call4872 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value4870)
  %print_list_next4874 = add nuw i32 %storemerge1103211218, 1
  %print_list_keep_going4855 = icmp ult i32 %print_list_next4874, %list_len4849
  br i1 %print_list_keep_going4855, label %print_list_body4852, label %print_list_after4853, !llvm.loop !15

print_list_after4853:                             ; preds = %print_list_body4852, %print_list_value4859.peel, %print_list4821
  %puts11033 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after4825

print_list_body4883:                              ; preds = %print_list_value4890.peel, %print_list_body4883
  %storemerge1102811216 = phi i32 [ %print_list_next4905, %print_list_body4883 ], [ 1, %print_list_value4890.peel ]
  %print_list_comma_call4891 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base4893 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4894 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4893, i64 %96
  %list_value_base4895 = load ptr, ptr %list_value_base_slot4894, align 8
  %98 = sext i32 %storemerge1102811216 to i64
  %list_value_ptr4896 = getelementptr inbounds double, ptr %list_value_base4895, i64 %98
  %list_value4901 = load double, ptr %list_value_ptr4896, align 8
  %print_inline_number_call4903 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value4901)
  %print_list_next4905 = add nuw i32 %storemerge1102811216, 1
  %print_list_keep_going4886 = icmp ult i32 %print_list_next4905, %list_len4880
  br i1 %print_list_keep_going4886, label %print_list_body4883, label %print_tuple_close4907, !llvm.loop !16

print_tuple_single_comma4906:                     ; preds = %print_list_value4890.peel
  %putchar11029 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4907

print_tuple_close4907:                            ; preds = %print_list_body4883, %print_tuple4822, %print_tuple_single_comma4906
  %puts11030 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after4825

list_table_grow5060:                              ; preds = %b356
  %list_table_is_empty5062 = icmp eq i32 %list_table_capacity5058, 0
  %list_table_doubled5063 = shl i32 %list_table_capacity5058, 1
  %list_table_new_capacity5064 = select i1 %list_table_is_empty5062, i32 256, i32 %list_table_doubled5063
  %list_table_ptr_bytes5065 = shl i32 %list_table_new_capacity5064, 3
  %list_table_i32_bytes5066 = shl i32 %list_table_new_capacity5064, 2
  %list_table_old5067 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new5068 = tail call ptr @realloc(ptr %list_table_old5067, i32 %list_table_ptr_bytes5065)
  store ptr %list_table_new5068, ptr @pyib_list_value_ptrs, align 8
  %list_table_old5069 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new5070 = tail call ptr @realloc(ptr %list_table_old5069, i32 %list_table_ptr_bytes5065)
  store ptr %list_table_new5070, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old5071 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new5072 = tail call ptr @realloc(ptr %list_table_old5071, i32 %list_table_i32_bytes5066)
  store ptr %list_table_new5072, ptr @pyib_list_lengths, align 8
  %list_table_old5073 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new5074 = tail call ptr @realloc(ptr %list_table_old5073, i32 %list_table_i32_bytes5066)
  store ptr %list_table_new5074, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity5064, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after5061

list_table_grow_after5061:                        ; preds = %list_table_grow5060, %b356
  %list_length_ptr_base5075 = load ptr, ptr @pyib_list_lengths, align 8
  %99 = sext i32 %list_id5056 to i64
  %list_length_ptr5076 = getelementptr inbounds i32, ptr %list_length_ptr_base5075, i64 %99
  store i32 0, ptr %list_length_ptr5076, align 4
  %list_capacity_ptr_base5077 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5078 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5077, i64 %99
  store i32 8, ptr %list_capacity_ptr5078, align 4
  %list_values_alloc5079 = tail call ptr @malloc(i32 64)
  %list_tags_alloc5080 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base5081 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5082 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5081, i64 %99
  %list_tag_base_slot_base5083 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5084 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5083, i64 %99
  store ptr %list_values_alloc5079, ptr %list_value_base_slot5082, align 8
  store ptr %list_tags_alloc5080, ptr %list_tag_base_slot5084, align 8
  br label %slice_loop_body5089

slice_loop_body5089:                              ; preds = %list_table_grow_after5061, %list_grow_after5116
  %storemerge1091111223 = phi i32 [ 6, %list_table_grow_after5061 ], [ %slice_next5141, %list_grow_after5116 ]
  %list_value_base_slot_base5096 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5097 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5096, i64 %17
  %list_value_base5098 = load ptr, ptr %list_value_base_slot5097, align 8
  %100 = sext i32 %storemerge1091111223 to i64
  %list_value_ptr5099 = getelementptr inbounds double, ptr %list_value_base5098, i64 %100
  %list_tag_base_slot_base5100 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5101 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5100, i64 %17
  %list_tag_base5102 = load ptr, ptr %list_tag_base_slot5101, align 8
  %list_tag_ptr5103 = getelementptr inbounds i32, ptr %list_tag_base5102, i64 %100
  %list_value5104 = load double, ptr %list_value_ptr5099, align 8
  %list_tag5105 = load i32, ptr %list_tag_ptr5103, align 4
  %list_length_ptr_base5107 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5108 = getelementptr inbounds i32, ptr %list_length_ptr_base5107, i64 %99
  %list_len5109 = load i32, ptr %list_length_ptr5108, align 4
  %list_capacity_ptr_base5111 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5112 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5111, i64 %99
  %list_capacity5113 = load i32, ptr %list_capacity_ptr5112, align 4
  %list_needs_growth5114.not = icmp ult i32 %list_len5109, %list_capacity5113
  br i1 %list_needs_growth5114.not, label %list_grow_after5116, label %list_grow5115

slice_loop_after5090:                             ; preds = %list_grow_after5116
  %list_length_ptr_base5165 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5166 = getelementptr inbounds i32, ptr %list_length_ptr_base5165, i64 %99
  %list_len5167 = load i32, ptr %list_length_ptr5166, align 4
  %len_f645168 = uitofp i32 %list_len5167 to double
  %print_number_call5314 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f645168)
  %list_length_ptr_base5338 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5339 = getelementptr inbounds i32, ptr %list_length_ptr_base5338, i64 %99
  %list_len5340 = load i32, ptr %list_length_ptr5339, align 4
  %list_iter_len_f645341 = uitofp i32 %list_len5340 to double
  %iter_has_next_pos536011229.not = icmp eq i32 %list_len5340, 0
  br i1 %iter_has_next_pos536011229.not, label %b402, label %for386_yield.lr.ph

for386_yield.lr.ph:                               ; preds = %slice_loop_after5090
  %101 = sext i32 %list_id5056 to i64
  br label %for386_yield

list_grow5115:                                    ; preds = %slice_loop_body5089
  %list_capacity_doubled5117 = shl i32 %list_capacity5113, 1
  %list_required_capacity5118 = add i32 %list_len5109, 1
  %list_new_capacity5120 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled5117, i32 %list_required_capacity5118)
  %list_value_bytes5121 = shl i32 %list_new_capacity5120, 3
  %list_tag_bytes5122 = shl i32 %list_new_capacity5120, 2
  %list_value_base_slot5124 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5096, i64 %99
  %list_tag_base_slot5126 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5100, i64 %99
  %old_list_values5127 = load ptr, ptr %list_value_base_slot5124, align 8
  %old_list_tags5128 = load ptr, ptr %list_tag_base_slot5126, align 8
  %new_list_values5129 = tail call ptr @realloc(ptr %old_list_values5127, i32 %list_value_bytes5121)
  %new_list_tags5130 = tail call ptr @realloc(ptr %old_list_tags5128, i32 %list_tag_bytes5122)
  store ptr %new_list_values5129, ptr %list_value_base_slot5124, align 8
  store ptr %new_list_tags5130, ptr %list_tag_base_slot5126, align 8
  store i32 %list_new_capacity5120, ptr %list_capacity_ptr5112, align 4
  br label %list_grow_after5116

list_grow_after5116:                              ; preds = %list_grow5115, %slice_loop_body5089
  %list_value_base_slot_base5132 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5133 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5132, i64 %99
  %list_value_base5134 = load ptr, ptr %list_value_base_slot5133, align 8
  %102 = sext i32 %list_len5109 to i64
  %list_value_ptr5135 = getelementptr inbounds double, ptr %list_value_base5134, i64 %102
  %list_tag_base_slot_base5136 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5137 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5136, i64 %99
  %list_tag_base5138 = load ptr, ptr %list_tag_base_slot5137, align 8
  %list_tag_ptr5139 = getelementptr inbounds i32, ptr %list_tag_base5138, i64 %102
  store double %list_value5104, ptr %list_value_ptr5135, align 8
  store i32 %list_tag5105, ptr %list_tag_ptr5139, align 4
  %list_len_inc5140 = add i32 %list_len5109, 1
  store i32 %list_len_inc5140, ptr %list_length_ptr5108, align 4
  %slice_next5141 = add nsw i32 %storemerge1091111223, -1
  %slice_in_range_neg5093 = icmp sgt i32 %slice_next5141, %clamped_end_hi5055
  br i1 %slice_in_range_neg5093, label %slice_loop_body5089, label %slice_loop_after5090

for386_yield:                                     ; preds = %for386_yield.lr.ph, %print_after5416
  %iter_next53631122811230 = phi double [ 0.000000e+00, %for386_yield.lr.ph ], [ %iter_next5363, %print_after5416 ]
  %iter_next5363 = fadd double %iter_next53631122811230, 1.000000e+00
  %list_iter_index5374 = fptoui double %iter_next53631122811230 to i32
  %list_value_base_slot_base5376 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5377 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5376, i64 %101
  %list_value_base5378 = load ptr, ptr %list_value_base_slot5377, align 8
  %103 = sext i32 %list_iter_index5374 to i64
  %list_value_ptr5379 = getelementptr inbounds double, ptr %list_value_base5378, i64 %103
  %list_tag_base_slot_base5380 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5381 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5380, i64 %101
  %list_tag_base5382 = load ptr, ptr %list_tag_base_slot5381, align 8
  %list_tag_ptr5383 = getelementptr inbounds i32, ptr %list_tag_base5382, i64 %103
  %list_value5384 = load double, ptr %list_value_ptr5379, align 8
  %list_tag5385 = load i32, ptr %list_tag_ptr5383, align 4
  switch i32 %list_tag5385, label %print_number5415 [
    i32 1, label %print_bool5410
    i32 5, label %print_list5412
    i32 7, label %print_tuple5413
    i32 6, label %print_dict5414
    i32 4, label %print_string5411
  ]

print_bool5410:                                   ; preds = %for386_yield
  %bool_true5426 = fcmp ueq double %list_value5384, 0.000000e+00
  br i1 %bool_true5426, label %print_false5428, label %print_true5427

print_string5411:                                 ; preds = %for386_yield
  %string_id5431 = fptoui double %list_value5384 to i32
  %string_ptrs_base5432 = load ptr, ptr @pyib_string_ptrs, align 8
  %104 = sext i32 %string_id5431 to i64
  %string_ptr_slot5433 = getelementptr inbounds ptr, ptr %string_ptrs_base5432, i64 %104
  %string_ptr5434 = load ptr, ptr %string_ptr_slot5433, align 8
  %puts11012 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr5434)
  br label %print_after5416

print_list5412:                                   ; preds = %for386_yield
  %putchar11018 = tail call i32 @putchar(i32 91)
  %list_len_id5437 = fptoui double %list_value5384 to i32
  %list_length_ptr_base5438 = load ptr, ptr @pyib_list_lengths, align 8
  %105 = sext i32 %list_len_id5437 to i64
  %list_length_ptr5439 = getelementptr inbounds i32, ptr %list_length_ptr_base5438, i64 %105
  %list_len5440 = load i32, ptr %list_length_ptr5439, align 4
  %print_list_keep_going544611226.not = icmp eq i32 %list_len5440, 0
  br i1 %print_list_keep_going544611226.not, label %print_list_after5444, label %print_list_value5450.peel

print_list_value5450.peel:                        ; preds = %print_list5412
  %list_value_base_slot_base5453.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5454.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5453.peel, i64 %105
  %list_value_base5455.peel = load ptr, ptr %list_value_base_slot5454.peel, align 8
  %list_value5461.peel = load double, ptr %list_value_base5455.peel, align 8
  %print_inline_number_call5463.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value5461.peel)
  %print_list_keep_going5446.peel.not = icmp eq i32 %list_len5440, 1
  br i1 %print_list_keep_going5446.peel.not, label %print_list_after5444, label %print_list_body5443

print_tuple5413:                                  ; preds = %for386_yield
  %putchar11014 = tail call i32 @putchar(i32 40)
  %list_len_id5468 = fptoui double %list_value5384 to i32
  %list_length_ptr_base5469 = load ptr, ptr @pyib_list_lengths, align 8
  %106 = sext i32 %list_len_id5468 to i64
  %list_length_ptr5470 = getelementptr inbounds i32, ptr %list_length_ptr_base5469, i64 %106
  %list_len5471 = load i32, ptr %list_length_ptr5470, align 4
  %cond11360 = icmp eq i32 %list_len5471, 0
  br i1 %cond11360, label %print_tuple_close5498, label %print_list_value5481.peel

print_list_value5481.peel:                        ; preds = %print_tuple5413
  %list_value_base_slot_base5484.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5485.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5484.peel, i64 %106
  %list_value_base5486.peel = load ptr, ptr %list_value_base_slot5485.peel, align 8
  %list_value5492.peel = load double, ptr %list_value_base5486.peel, align 8
  %print_inline_number_call5494.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value5492.peel)
  %cond11361 = icmp eq i32 %list_len5471, 1
  br i1 %cond11361, label %print_tuple_single_comma5497, label %print_list_body5474

print_dict5414:                                   ; preds = %for386_yield
  %putchar11013 = tail call i32 @putchar(i32 123)
  unreachable

print_number5415:                                 ; preds = %for386_yield
  %print_number_call5545 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value5384)
  br label %print_after5416

print_after5416:                                  ; preds = %print_number5415, %print_tuple_close5498, %print_list_after5444, %print_string5411, %print_false5428, %print_true5427
  %iter_has_next_pos5360 = fcmp olt double %iter_next5363, %list_iter_len_f645341
  br i1 %iter_has_next_pos5360, label %for386_yield, label %b402

print_true5427:                                   ; preds = %print_bool5410
  %puts11022 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after5416

print_false5428:                                  ; preds = %print_bool5410
  %puts11021 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after5416

print_list_body5443:                              ; preds = %print_list_value5450.peel, %print_list_body5443
  %storemerge1101911227 = phi i32 [ %print_list_next5465, %print_list_body5443 ], [ 1, %print_list_value5450.peel ]
  %print_list_comma_call5451 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base5453 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5454 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5453, i64 %105
  %list_value_base5455 = load ptr, ptr %list_value_base_slot5454, align 8
  %107 = sext i32 %storemerge1101911227 to i64
  %list_value_ptr5456 = getelementptr inbounds double, ptr %list_value_base5455, i64 %107
  %list_value5461 = load double, ptr %list_value_ptr5456, align 8
  %print_inline_number_call5463 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value5461)
  %print_list_next5465 = add nuw i32 %storemerge1101911227, 1
  %print_list_keep_going5446 = icmp ult i32 %print_list_next5465, %list_len5440
  br i1 %print_list_keep_going5446, label %print_list_body5443, label %print_list_after5444, !llvm.loop !17

print_list_after5444:                             ; preds = %print_list_body5443, %print_list_value5450.peel, %print_list5412
  %puts11020 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after5416

print_list_body5474:                              ; preds = %print_list_value5481.peel, %print_list_body5474
  %storemerge1101511225 = phi i32 [ %print_list_next5496, %print_list_body5474 ], [ 1, %print_list_value5481.peel ]
  %print_list_comma_call5482 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base5484 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5485 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5484, i64 %106
  %list_value_base5486 = load ptr, ptr %list_value_base_slot5485, align 8
  %108 = sext i32 %storemerge1101511225 to i64
  %list_value_ptr5487 = getelementptr inbounds double, ptr %list_value_base5486, i64 %108
  %list_value5492 = load double, ptr %list_value_ptr5487, align 8
  %print_inline_number_call5494 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value5492)
  %print_list_next5496 = add nuw i32 %storemerge1101511225, 1
  %print_list_keep_going5477 = icmp ult i32 %print_list_next5496, %list_len5471
  br i1 %print_list_keep_going5477, label %print_list_body5474, label %print_tuple_close5498, !llvm.loop !18

print_tuple_single_comma5497:                     ; preds = %print_list_value5481.peel
  %putchar11016 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close5498

print_tuple_close5498:                            ; preds = %print_list_body5474, %print_tuple5413, %print_tuple_single_comma5497
  %puts11017 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after5416

list_table_grow5651:                              ; preds = %b402
  %list_table_is_empty5653 = icmp eq i32 %list_table_capacity5649, 0
  %list_table_doubled5654 = shl i32 %list_table_capacity5649, 1
  %list_table_new_capacity5655 = select i1 %list_table_is_empty5653, i32 256, i32 %list_table_doubled5654
  %list_table_ptr_bytes5656 = shl i32 %list_table_new_capacity5655, 3
  %list_table_i32_bytes5657 = shl i32 %list_table_new_capacity5655, 2
  %list_table_old5658 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new5659 = tail call ptr @realloc(ptr %list_table_old5658, i32 %list_table_ptr_bytes5656)
  store ptr %list_table_new5659, ptr @pyib_list_value_ptrs, align 8
  %list_table_old5660 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new5661 = tail call ptr @realloc(ptr %list_table_old5660, i32 %list_table_ptr_bytes5656)
  store ptr %list_table_new5661, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old5662 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new5663 = tail call ptr @realloc(ptr %list_table_old5662, i32 %list_table_i32_bytes5657)
  store ptr %list_table_new5663, ptr @pyib_list_lengths, align 8
  %list_table_old5664 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new5665 = tail call ptr @realloc(ptr %list_table_old5664, i32 %list_table_i32_bytes5657)
  store ptr %list_table_new5665, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity5655, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after5652

list_table_grow_after5652:                        ; preds = %list_table_grow5651, %b402
  %list_length_ptr_base5666 = load ptr, ptr @pyib_list_lengths, align 8
  %109 = sext i32 %list_id5647 to i64
  %list_length_ptr5667 = getelementptr inbounds i32, ptr %list_length_ptr_base5666, i64 %109
  store i32 0, ptr %list_length_ptr5667, align 4
  %list_capacity_ptr_base5668 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5669 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5668, i64 %109
  store i32 8, ptr %list_capacity_ptr5669, align 4
  %list_values_alloc5670 = tail call ptr @malloc(i32 64)
  %list_tags_alloc5671 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base5672 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5673 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5672, i64 %109
  %list_tag_base_slot_base5674 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5675 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5674, i64 %109
  store ptr %list_values_alloc5670, ptr %list_value_base_slot5673, align 8
  store ptr %list_tags_alloc5671, ptr %list_tag_base_slot5675, align 8
  %slice_in_range_neg568411232 = icmp sgt i32 %clamped_start5631, %clamped_end_hi5646
  br i1 %slice_in_range_neg568411232, label %slice_loop_body5680, label %slice_loop_after5681

slice_loop_body5680:                              ; preds = %list_table_grow_after5652, %list_grow_after5707
  %storemerge1091211233 = phi i32 [ %slice_next5732, %list_grow_after5707 ], [ %clamped_start5631, %list_table_grow_after5652 ]
  %list_value_base_slot_base5687 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5688 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5687, i64 %17
  %list_value_base5689 = load ptr, ptr %list_value_base_slot5688, align 8
  %110 = sext i32 %storemerge1091211233 to i64
  %list_value_ptr5690 = getelementptr inbounds double, ptr %list_value_base5689, i64 %110
  %list_tag_base_slot_base5691 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5692 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5691, i64 %17
  %list_tag_base5693 = load ptr, ptr %list_tag_base_slot5692, align 8
  %list_tag_ptr5694 = getelementptr inbounds i32, ptr %list_tag_base5693, i64 %110
  %list_value5695 = load double, ptr %list_value_ptr5690, align 8
  %list_tag5696 = load i32, ptr %list_tag_ptr5694, align 4
  %list_length_ptr_base5698 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5699 = getelementptr inbounds i32, ptr %list_length_ptr_base5698, i64 %109
  %list_len5700 = load i32, ptr %list_length_ptr5699, align 4
  %list_capacity_ptr_base5702 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5703 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5702, i64 %109
  %list_capacity5704 = load i32, ptr %list_capacity_ptr5703, align 4
  %list_needs_growth5705.not = icmp ult i32 %list_len5700, %list_capacity5704
  br i1 %list_needs_growth5705.not, label %list_grow_after5707, label %list_grow5706

slice_loop_after5681:                             ; preds = %list_grow_after5707, %list_table_grow_after5652
  %list_length_ptr_base5756 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5757 = getelementptr inbounds i32, ptr %list_length_ptr_base5756, i64 %109
  %list_len5758 = load i32, ptr %list_length_ptr5757, align 4
  %len_f645759 = uitofp i32 %list_len5758 to double
  %print_number_call5905 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f645759)
  %list_length_ptr_base5929 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5930 = getelementptr inbounds i32, ptr %list_length_ptr_base5929, i64 %109
  %list_len5931 = load i32, ptr %list_length_ptr5930, align 4
  %list_iter_len_f645932 = uitofp i32 %list_len5931 to double
  %iter_has_next_pos595111239.not = icmp eq i32 %list_len5931, 0
  br i1 %iter_has_next_pos595111239.not, label %b448, label %for432_yield.lr.ph

for432_yield.lr.ph:                               ; preds = %slice_loop_after5681
  %111 = sext i32 %list_id5647 to i64
  br label %for432_yield

list_grow5706:                                    ; preds = %slice_loop_body5680
  %list_capacity_doubled5708 = shl i32 %list_capacity5704, 1
  %list_required_capacity5709 = add i32 %list_len5700, 1
  %list_new_capacity5711 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled5708, i32 %list_required_capacity5709)
  %list_value_bytes5712 = shl i32 %list_new_capacity5711, 3
  %list_tag_bytes5713 = shl i32 %list_new_capacity5711, 2
  %list_value_base_slot5715 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5687, i64 %109
  %list_tag_base_slot5717 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5691, i64 %109
  %old_list_values5718 = load ptr, ptr %list_value_base_slot5715, align 8
  %old_list_tags5719 = load ptr, ptr %list_tag_base_slot5717, align 8
  %new_list_values5720 = tail call ptr @realloc(ptr %old_list_values5718, i32 %list_value_bytes5712)
  %new_list_tags5721 = tail call ptr @realloc(ptr %old_list_tags5719, i32 %list_tag_bytes5713)
  store ptr %new_list_values5720, ptr %list_value_base_slot5715, align 8
  store ptr %new_list_tags5721, ptr %list_tag_base_slot5717, align 8
  store i32 %list_new_capacity5711, ptr %list_capacity_ptr5703, align 4
  br label %list_grow_after5707

list_grow_after5707:                              ; preds = %list_grow5706, %slice_loop_body5680
  %list_value_base_slot_base5723 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5724 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5723, i64 %109
  %list_value_base5725 = load ptr, ptr %list_value_base_slot5724, align 8
  %112 = sext i32 %list_len5700 to i64
  %list_value_ptr5726 = getelementptr inbounds double, ptr %list_value_base5725, i64 %112
  %list_tag_base_slot_base5727 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5728 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5727, i64 %109
  %list_tag_base5729 = load ptr, ptr %list_tag_base_slot5728, align 8
  %list_tag_ptr5730 = getelementptr inbounds i32, ptr %list_tag_base5729, i64 %112
  store double %list_value5695, ptr %list_value_ptr5726, align 8
  store i32 %list_tag5696, ptr %list_tag_ptr5730, align 4
  %list_len_inc5731 = add i32 %list_len5700, 1
  store i32 %list_len_inc5731, ptr %list_length_ptr5699, align 4
  %slice_next5732 = add nsw i32 %storemerge1091211233, -1
  %slice_in_range_neg5684 = icmp sgt i32 %slice_next5732, %clamped_end_hi5646
  br i1 %slice_in_range_neg5684, label %slice_loop_body5680, label %slice_loop_after5681

for432_yield:                                     ; preds = %for432_yield.lr.ph, %print_after6007
  %iter_next59541123811240 = phi double [ 0.000000e+00, %for432_yield.lr.ph ], [ %iter_next5954, %print_after6007 ]
  %iter_next5954 = fadd double %iter_next59541123811240, 1.000000e+00
  %list_iter_index5965 = fptoui double %iter_next59541123811240 to i32
  %list_value_base_slot_base5967 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5968 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5967, i64 %111
  %list_value_base5969 = load ptr, ptr %list_value_base_slot5968, align 8
  %113 = sext i32 %list_iter_index5965 to i64
  %list_value_ptr5970 = getelementptr inbounds double, ptr %list_value_base5969, i64 %113
  %list_tag_base_slot_base5971 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5972 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5971, i64 %111
  %list_tag_base5973 = load ptr, ptr %list_tag_base_slot5972, align 8
  %list_tag_ptr5974 = getelementptr inbounds i32, ptr %list_tag_base5973, i64 %113
  %list_value5975 = load double, ptr %list_value_ptr5970, align 8
  %list_tag5976 = load i32, ptr %list_tag_ptr5974, align 4
  switch i32 %list_tag5976, label %print_number6006 [
    i32 1, label %print_bool6001
    i32 5, label %print_list6003
    i32 7, label %print_tuple6004
    i32 6, label %print_dict6005
    i32 4, label %print_string6002
  ]

print_bool6001:                                   ; preds = %for432_yield
  %bool_true6017 = fcmp ueq double %list_value5975, 0.000000e+00
  br i1 %bool_true6017, label %print_false6019, label %print_true6018

print_string6002:                                 ; preds = %for432_yield
  %string_id6022 = fptoui double %list_value5975 to i32
  %string_ptrs_base6023 = load ptr, ptr @pyib_string_ptrs, align 8
  %114 = sext i32 %string_id6022 to i64
  %string_ptr_slot6024 = getelementptr inbounds ptr, ptr %string_ptrs_base6023, i64 %114
  %string_ptr6025 = load ptr, ptr %string_ptr_slot6024, align 8
  %puts10999 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr6025)
  br label %print_after6007

print_list6003:                                   ; preds = %for432_yield
  %putchar11005 = tail call i32 @putchar(i32 91)
  %list_len_id6028 = fptoui double %list_value5975 to i32
  %list_length_ptr_base6029 = load ptr, ptr @pyib_list_lengths, align 8
  %115 = sext i32 %list_len_id6028 to i64
  %list_length_ptr6030 = getelementptr inbounds i32, ptr %list_length_ptr_base6029, i64 %115
  %list_len6031 = load i32, ptr %list_length_ptr6030, align 4
  %print_list_keep_going603711236.not = icmp eq i32 %list_len6031, 0
  br i1 %print_list_keep_going603711236.not, label %print_list_after6035, label %print_list_value6041.peel

print_list_value6041.peel:                        ; preds = %print_list6003
  %list_value_base_slot_base6044.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6045.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6044.peel, i64 %115
  %list_value_base6046.peel = load ptr, ptr %list_value_base_slot6045.peel, align 8
  %list_value6052.peel = load double, ptr %list_value_base6046.peel, align 8
  %print_inline_number_call6054.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value6052.peel)
  %print_list_keep_going6037.peel.not = icmp eq i32 %list_len6031, 1
  br i1 %print_list_keep_going6037.peel.not, label %print_list_after6035, label %print_list_body6034

print_tuple6004:                                  ; preds = %for432_yield
  %putchar11001 = tail call i32 @putchar(i32 40)
  %list_len_id6059 = fptoui double %list_value5975 to i32
  %list_length_ptr_base6060 = load ptr, ptr @pyib_list_lengths, align 8
  %116 = sext i32 %list_len_id6059 to i64
  %list_length_ptr6061 = getelementptr inbounds i32, ptr %list_length_ptr_base6060, i64 %116
  %list_len6062 = load i32, ptr %list_length_ptr6061, align 4
  %cond11362 = icmp eq i32 %list_len6062, 0
  br i1 %cond11362, label %print_tuple_close6089, label %print_list_value6072.peel

print_list_value6072.peel:                        ; preds = %print_tuple6004
  %list_value_base_slot_base6075.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6076.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6075.peel, i64 %116
  %list_value_base6077.peel = load ptr, ptr %list_value_base_slot6076.peel, align 8
  %list_value6083.peel = load double, ptr %list_value_base6077.peel, align 8
  %print_inline_number_call6085.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value6083.peel)
  %cond11363 = icmp eq i32 %list_len6062, 1
  br i1 %cond11363, label %print_tuple_single_comma6088, label %print_list_body6065

print_dict6005:                                   ; preds = %for432_yield
  %putchar11000 = tail call i32 @putchar(i32 123)
  unreachable

print_number6006:                                 ; preds = %for432_yield
  %print_number_call6136 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value5975)
  br label %print_after6007

print_after6007:                                  ; preds = %print_number6006, %print_tuple_close6089, %print_list_after6035, %print_string6002, %print_false6019, %print_true6018
  %iter_has_next_pos5951 = fcmp olt double %iter_next5954, %list_iter_len_f645932
  br i1 %iter_has_next_pos5951, label %for432_yield, label %b448

print_true6018:                                   ; preds = %print_bool6001
  %puts11009 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after6007

print_false6019:                                  ; preds = %print_bool6001
  %puts11008 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after6007

print_list_body6034:                              ; preds = %print_list_value6041.peel, %print_list_body6034
  %storemerge1100611237 = phi i32 [ %print_list_next6056, %print_list_body6034 ], [ 1, %print_list_value6041.peel ]
  %print_list_comma_call6042 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base6044 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6045 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6044, i64 %115
  %list_value_base6046 = load ptr, ptr %list_value_base_slot6045, align 8
  %117 = sext i32 %storemerge1100611237 to i64
  %list_value_ptr6047 = getelementptr inbounds double, ptr %list_value_base6046, i64 %117
  %list_value6052 = load double, ptr %list_value_ptr6047, align 8
  %print_inline_number_call6054 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value6052)
  %print_list_next6056 = add nuw i32 %storemerge1100611237, 1
  %print_list_keep_going6037 = icmp ult i32 %print_list_next6056, %list_len6031
  br i1 %print_list_keep_going6037, label %print_list_body6034, label %print_list_after6035, !llvm.loop !19

print_list_after6035:                             ; preds = %print_list_body6034, %print_list_value6041.peel, %print_list6003
  %puts11007 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after6007

print_list_body6065:                              ; preds = %print_list_value6072.peel, %print_list_body6065
  %storemerge1100211235 = phi i32 [ %print_list_next6087, %print_list_body6065 ], [ 1, %print_list_value6072.peel ]
  %print_list_comma_call6073 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base6075 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6076 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6075, i64 %116
  %list_value_base6077 = load ptr, ptr %list_value_base_slot6076, align 8
  %118 = sext i32 %storemerge1100211235 to i64
  %list_value_ptr6078 = getelementptr inbounds double, ptr %list_value_base6077, i64 %118
  %list_value6083 = load double, ptr %list_value_ptr6078, align 8
  %print_inline_number_call6085 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value6083)
  %print_list_next6087 = add nuw i32 %storemerge1100211235, 1
  %print_list_keep_going6068 = icmp ult i32 %print_list_next6087, %list_len6062
  br i1 %print_list_keep_going6068, label %print_list_body6065, label %print_tuple_close6089, !llvm.loop !20

print_tuple_single_comma6088:                     ; preds = %print_list_value6072.peel
  %putchar11003 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close6089

print_tuple_close6089:                            ; preds = %print_list_body6065, %print_tuple6004, %print_tuple_single_comma6088
  %puts11004 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after6007

list_table_grow6232:                              ; preds = %b448
  %list_table_is_empty6234 = icmp eq i32 %list_table_capacity6230, 0
  %list_table_doubled6235 = shl i32 %list_table_capacity6230, 1
  %list_table_new_capacity6236 = select i1 %list_table_is_empty6234, i32 256, i32 %list_table_doubled6235
  %list_table_ptr_bytes6237 = shl i32 %list_table_new_capacity6236, 3
  %list_table_i32_bytes6238 = shl i32 %list_table_new_capacity6236, 2
  %list_table_old6239 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new6240 = tail call ptr @realloc(ptr %list_table_old6239, i32 %list_table_ptr_bytes6237)
  store ptr %list_table_new6240, ptr @pyib_list_value_ptrs, align 8
  %list_table_old6241 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new6242 = tail call ptr @realloc(ptr %list_table_old6241, i32 %list_table_ptr_bytes6237)
  store ptr %list_table_new6242, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old6243 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new6244 = tail call ptr @realloc(ptr %list_table_old6243, i32 %list_table_i32_bytes6238)
  store ptr %list_table_new6244, ptr @pyib_list_lengths, align 8
  %list_table_old6245 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6246 = tail call ptr @realloc(ptr %list_table_old6245, i32 %list_table_i32_bytes6238)
  store ptr %list_table_new6246, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity6236, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after6233

list_table_grow_after6233:                        ; preds = %list_table_grow6232, %b448
  %list_length_ptr_base6247 = load ptr, ptr @pyib_list_lengths, align 8
  %119 = sext i32 %list_id6228 to i64
  %list_length_ptr6248 = getelementptr inbounds i32, ptr %list_length_ptr_base6247, i64 %119
  store i32 0, ptr %list_length_ptr6248, align 4
  %list_capacity_ptr_base6249 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6250 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6249, i64 %119
  store i32 8, ptr %list_capacity_ptr6250, align 4
  %list_values_alloc6251 = tail call ptr @malloc(i32 64)
  %list_tags_alloc6252 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base6253 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6254 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6253, i64 %119
  %list_tag_base_slot_base6255 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6256 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6255, i64 %119
  store ptr %list_values_alloc6251, ptr %list_value_base_slot6254, align 8
  store ptr %list_tags_alloc6252, ptr %list_tag_base_slot6256, align 8
  %slice_in_range_pos626411242 = icmp slt i32 %clamped_start6212, %clamped_end_hi6227
  br i1 %slice_in_range_pos626411242, label %slice_loop_body6261, label %slice_loop_after6262

slice_loop_body6261:                              ; preds = %list_table_grow_after6233, %list_grow_after6288
  %storemerge1091311243 = phi i32 [ %slice_next6313, %list_grow_after6288 ], [ %clamped_start6212, %list_table_grow_after6233 ]
  %list_value_base_slot_base6268 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6269 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6268, i64 %17
  %list_value_base6270 = load ptr, ptr %list_value_base_slot6269, align 8
  %120 = zext nneg i32 %storemerge1091311243 to i64
  %list_value_ptr6271 = getelementptr inbounds nuw double, ptr %list_value_base6270, i64 %120
  %list_tag_base_slot_base6272 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6273 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6272, i64 %17
  %list_tag_base6274 = load ptr, ptr %list_tag_base_slot6273, align 8
  %list_tag_ptr6275 = getelementptr inbounds nuw i32, ptr %list_tag_base6274, i64 %120
  %list_value6276 = load double, ptr %list_value_ptr6271, align 8
  %list_tag6277 = load i32, ptr %list_tag_ptr6275, align 4
  %list_length_ptr_base6279 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6280 = getelementptr inbounds i32, ptr %list_length_ptr_base6279, i64 %119
  %list_len6281 = load i32, ptr %list_length_ptr6280, align 4
  %list_capacity_ptr_base6283 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6284 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6283, i64 %119
  %list_capacity6285 = load i32, ptr %list_capacity_ptr6284, align 4
  %list_needs_growth6286.not = icmp ult i32 %list_len6281, %list_capacity6285
  br i1 %list_needs_growth6286.not, label %list_grow_after6288, label %list_grow6287

slice_loop_after6262:                             ; preds = %list_grow_after6288, %list_table_grow_after6233
  %list_length_ptr_base6337 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6338 = getelementptr inbounds i32, ptr %list_length_ptr_base6337, i64 %119
  %list_len6339 = load i32, ptr %list_length_ptr6338, align 4
  %len_f646340 = uitofp i32 %list_len6339 to double
  %print_number_call6486 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f646340)
  %list_length_ptr_base6510 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6511 = getelementptr inbounds i32, ptr %list_length_ptr_base6510, i64 %119
  %list_len6512 = load i32, ptr %list_length_ptr6511, align 4
  %list_iter_len_f646513 = uitofp i32 %list_len6512 to double
  %iter_has_next_pos653211249.not = icmp eq i32 %list_len6512, 0
  br i1 %iter_has_next_pos653211249.not, label %b492, label %for476_yield.lr.ph

for476_yield.lr.ph:                               ; preds = %slice_loop_after6262
  %121 = sext i32 %list_id6228 to i64
  br label %for476_yield

list_grow6287:                                    ; preds = %slice_loop_body6261
  %list_capacity_doubled6289 = shl i32 %list_capacity6285, 1
  %list_required_capacity6290 = add i32 %list_len6281, 1
  %list_new_capacity6292 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled6289, i32 %list_required_capacity6290)
  %list_value_bytes6293 = shl i32 %list_new_capacity6292, 3
  %list_tag_bytes6294 = shl i32 %list_new_capacity6292, 2
  %list_value_base_slot6296 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6268, i64 %119
  %list_tag_base_slot6298 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6272, i64 %119
  %old_list_values6299 = load ptr, ptr %list_value_base_slot6296, align 8
  %old_list_tags6300 = load ptr, ptr %list_tag_base_slot6298, align 8
  %new_list_values6301 = tail call ptr @realloc(ptr %old_list_values6299, i32 %list_value_bytes6293)
  %new_list_tags6302 = tail call ptr @realloc(ptr %old_list_tags6300, i32 %list_tag_bytes6294)
  store ptr %new_list_values6301, ptr %list_value_base_slot6296, align 8
  store ptr %new_list_tags6302, ptr %list_tag_base_slot6298, align 8
  store i32 %list_new_capacity6292, ptr %list_capacity_ptr6284, align 4
  br label %list_grow_after6288

list_grow_after6288:                              ; preds = %list_grow6287, %slice_loop_body6261
  %list_value_base_slot_base6304 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6305 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6304, i64 %119
  %list_value_base6306 = load ptr, ptr %list_value_base_slot6305, align 8
  %122 = sext i32 %list_len6281 to i64
  %list_value_ptr6307 = getelementptr inbounds double, ptr %list_value_base6306, i64 %122
  %list_tag_base_slot_base6308 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6309 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6308, i64 %119
  %list_tag_base6310 = load ptr, ptr %list_tag_base_slot6309, align 8
  %list_tag_ptr6311 = getelementptr inbounds i32, ptr %list_tag_base6310, i64 %122
  store double %list_value6276, ptr %list_value_ptr6307, align 8
  store i32 %list_tag6277, ptr %list_tag_ptr6311, align 4
  %list_len_inc6312 = add i32 %list_len6281, 1
  store i32 %list_len_inc6312, ptr %list_length_ptr6280, align 4
  %slice_next6313 = add nuw nsw i32 %storemerge1091311243, 1
  %slice_in_range_pos6264 = icmp slt i32 %slice_next6313, %clamped_end_hi6227
  br i1 %slice_in_range_pos6264, label %slice_loop_body6261, label %slice_loop_after6262

for476_yield:                                     ; preds = %for476_yield.lr.ph, %print_after6588
  %iter_next65351124811250 = phi double [ 0.000000e+00, %for476_yield.lr.ph ], [ %iter_next6535, %print_after6588 ]
  %iter_next6535 = fadd double %iter_next65351124811250, 1.000000e+00
  %list_iter_index6546 = fptoui double %iter_next65351124811250 to i32
  %list_value_base_slot_base6548 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6549 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6548, i64 %121
  %list_value_base6550 = load ptr, ptr %list_value_base_slot6549, align 8
  %123 = sext i32 %list_iter_index6546 to i64
  %list_value_ptr6551 = getelementptr inbounds double, ptr %list_value_base6550, i64 %123
  %list_tag_base_slot_base6552 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6553 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6552, i64 %121
  %list_tag_base6554 = load ptr, ptr %list_tag_base_slot6553, align 8
  %list_tag_ptr6555 = getelementptr inbounds i32, ptr %list_tag_base6554, i64 %123
  %list_value6556 = load double, ptr %list_value_ptr6551, align 8
  %list_tag6557 = load i32, ptr %list_tag_ptr6555, align 4
  switch i32 %list_tag6557, label %print_number6587 [
    i32 1, label %print_bool6582
    i32 5, label %print_list6584
    i32 7, label %print_tuple6585
    i32 6, label %print_dict6586
    i32 4, label %print_string6583
  ]

print_bool6582:                                   ; preds = %for476_yield
  %bool_true6598 = fcmp ueq double %list_value6556, 0.000000e+00
  br i1 %bool_true6598, label %print_false6600, label %print_true6599

print_string6583:                                 ; preds = %for476_yield
  %string_id6603 = fptoui double %list_value6556 to i32
  %string_ptrs_base6604 = load ptr, ptr @pyib_string_ptrs, align 8
  %124 = sext i32 %string_id6603 to i64
  %string_ptr_slot6605 = getelementptr inbounds ptr, ptr %string_ptrs_base6604, i64 %124
  %string_ptr6606 = load ptr, ptr %string_ptr_slot6605, align 8
  %puts10986 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr6606)
  br label %print_after6588

print_list6584:                                   ; preds = %for476_yield
  %putchar10992 = tail call i32 @putchar(i32 91)
  %list_len_id6609 = fptoui double %list_value6556 to i32
  %list_length_ptr_base6610 = load ptr, ptr @pyib_list_lengths, align 8
  %125 = sext i32 %list_len_id6609 to i64
  %list_length_ptr6611 = getelementptr inbounds i32, ptr %list_length_ptr_base6610, i64 %125
  %list_len6612 = load i32, ptr %list_length_ptr6611, align 4
  %print_list_keep_going661811246.not = icmp eq i32 %list_len6612, 0
  br i1 %print_list_keep_going661811246.not, label %print_list_after6616, label %print_list_value6622.peel

print_list_value6622.peel:                        ; preds = %print_list6584
  %list_value_base_slot_base6625.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6626.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6625.peel, i64 %125
  %list_value_base6627.peel = load ptr, ptr %list_value_base_slot6626.peel, align 8
  %list_value6633.peel = load double, ptr %list_value_base6627.peel, align 8
  %print_inline_number_call6635.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value6633.peel)
  %print_list_keep_going6618.peel.not = icmp eq i32 %list_len6612, 1
  br i1 %print_list_keep_going6618.peel.not, label %print_list_after6616, label %print_list_body6615

print_tuple6585:                                  ; preds = %for476_yield
  %putchar10988 = tail call i32 @putchar(i32 40)
  %list_len_id6640 = fptoui double %list_value6556 to i32
  %list_length_ptr_base6641 = load ptr, ptr @pyib_list_lengths, align 8
  %126 = sext i32 %list_len_id6640 to i64
  %list_length_ptr6642 = getelementptr inbounds i32, ptr %list_length_ptr_base6641, i64 %126
  %list_len6643 = load i32, ptr %list_length_ptr6642, align 4
  %cond11364 = icmp eq i32 %list_len6643, 0
  br i1 %cond11364, label %print_tuple_close6670, label %print_list_value6653.peel

print_list_value6653.peel:                        ; preds = %print_tuple6585
  %list_value_base_slot_base6656.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6657.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6656.peel, i64 %126
  %list_value_base6658.peel = load ptr, ptr %list_value_base_slot6657.peel, align 8
  %list_value6664.peel = load double, ptr %list_value_base6658.peel, align 8
  %print_inline_number_call6666.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value6664.peel)
  %cond11365 = icmp eq i32 %list_len6643, 1
  br i1 %cond11365, label %print_tuple_single_comma6669, label %print_list_body6646

print_dict6586:                                   ; preds = %for476_yield
  %putchar10987 = tail call i32 @putchar(i32 123)
  unreachable

print_number6587:                                 ; preds = %for476_yield
  %print_number_call6717 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value6556)
  br label %print_after6588

print_after6588:                                  ; preds = %print_number6587, %print_tuple_close6670, %print_list_after6616, %print_string6583, %print_false6600, %print_true6599
  %iter_has_next_pos6532 = fcmp olt double %iter_next6535, %list_iter_len_f646513
  br i1 %iter_has_next_pos6532, label %for476_yield, label %b492

print_true6599:                                   ; preds = %print_bool6582
  %puts10996 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after6588

print_false6600:                                  ; preds = %print_bool6582
  %puts10995 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after6588

print_list_body6615:                              ; preds = %print_list_value6622.peel, %print_list_body6615
  %storemerge1099311247 = phi i32 [ %print_list_next6637, %print_list_body6615 ], [ 1, %print_list_value6622.peel ]
  %print_list_comma_call6623 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base6625 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6626 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6625, i64 %125
  %list_value_base6627 = load ptr, ptr %list_value_base_slot6626, align 8
  %127 = sext i32 %storemerge1099311247 to i64
  %list_value_ptr6628 = getelementptr inbounds double, ptr %list_value_base6627, i64 %127
  %list_value6633 = load double, ptr %list_value_ptr6628, align 8
  %print_inline_number_call6635 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value6633)
  %print_list_next6637 = add nuw i32 %storemerge1099311247, 1
  %print_list_keep_going6618 = icmp ult i32 %print_list_next6637, %list_len6612
  br i1 %print_list_keep_going6618, label %print_list_body6615, label %print_list_after6616, !llvm.loop !21

print_list_after6616:                             ; preds = %print_list_body6615, %print_list_value6622.peel, %print_list6584
  %puts10994 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after6588

print_list_body6646:                              ; preds = %print_list_value6653.peel, %print_list_body6646
  %storemerge1098911245 = phi i32 [ %print_list_next6668, %print_list_body6646 ], [ 1, %print_list_value6653.peel ]
  %print_list_comma_call6654 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base6656 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6657 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6656, i64 %126
  %list_value_base6658 = load ptr, ptr %list_value_base_slot6657, align 8
  %128 = sext i32 %storemerge1098911245 to i64
  %list_value_ptr6659 = getelementptr inbounds double, ptr %list_value_base6658, i64 %128
  %list_value6664 = load double, ptr %list_value_ptr6659, align 8
  %print_inline_number_call6666 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value6664)
  %print_list_next6668 = add nuw i32 %storemerge1098911245, 1
  %print_list_keep_going6649 = icmp ult i32 %print_list_next6668, %list_len6643
  br i1 %print_list_keep_going6649, label %print_list_body6646, label %print_tuple_close6670, !llvm.loop !22

print_tuple_single_comma6669:                     ; preds = %print_list_value6653.peel
  %putchar10990 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close6670

print_tuple_close6670:                            ; preds = %print_list_body6646, %print_tuple6585, %print_tuple_single_comma6669
  %puts10991 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after6588

list_table_grow6813:                              ; preds = %b492
  %list_table_is_empty6815 = icmp eq i32 %list_table_capacity6811, 0
  %list_table_doubled6816 = shl i32 %list_table_capacity6811, 1
  %list_table_new_capacity6817 = select i1 %list_table_is_empty6815, i32 256, i32 %list_table_doubled6816
  %list_table_ptr_bytes6818 = shl i32 %list_table_new_capacity6817, 3
  %list_table_i32_bytes6819 = shl i32 %list_table_new_capacity6817, 2
  %list_table_old6820 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new6821 = tail call ptr @realloc(ptr %list_table_old6820, i32 %list_table_ptr_bytes6818)
  store ptr %list_table_new6821, ptr @pyib_list_value_ptrs, align 8
  %list_table_old6822 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new6823 = tail call ptr @realloc(ptr %list_table_old6822, i32 %list_table_ptr_bytes6818)
  store ptr %list_table_new6823, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old6824 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new6825 = tail call ptr @realloc(ptr %list_table_old6824, i32 %list_table_i32_bytes6819)
  store ptr %list_table_new6825, ptr @pyib_list_lengths, align 8
  %list_table_old6826 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6827 = tail call ptr @realloc(ptr %list_table_old6826, i32 %list_table_i32_bytes6819)
  store ptr %list_table_new6827, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity6817, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after6814

list_table_grow_after6814:                        ; preds = %list_table_grow6813, %b492
  %list_length_ptr_base6828 = load ptr, ptr @pyib_list_lengths, align 8
  %129 = sext i32 %list_id6809 to i64
  %list_length_ptr6829 = getelementptr inbounds i32, ptr %list_length_ptr_base6828, i64 %129
  store i32 0, ptr %list_length_ptr6829, align 4
  %list_capacity_ptr_base6830 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6831 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6830, i64 %129
  store i32 8, ptr %list_capacity_ptr6831, align 4
  %list_values_alloc6832 = tail call ptr @malloc(i32 64)
  %list_tags_alloc6833 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base6834 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6835 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6834, i64 %129
  %list_tag_base_slot_base6836 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6837 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6836, i64 %129
  store ptr %list_values_alloc6832, ptr %list_value_base_slot6835, align 8
  store ptr %list_tags_alloc6833, ptr %list_tag_base_slot6837, align 8
  %slice_in_range_pos684511252 = icmp slt i32 %clamped_start6793, %list_len6779
  br i1 %slice_in_range_pos684511252, label %slice_loop_body6842, label %slice_loop_after6843

slice_loop_body6842:                              ; preds = %list_table_grow_after6814, %list_grow_after6869
  %storemerge1091411253 = phi i32 [ %slice_next6894, %list_grow_after6869 ], [ %clamped_start6793, %list_table_grow_after6814 ]
  %list_value_base_slot_base6849 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6850 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6849, i64 %17
  %list_value_base6851 = load ptr, ptr %list_value_base_slot6850, align 8
  %130 = zext nneg i32 %storemerge1091411253 to i64
  %list_value_ptr6852 = getelementptr inbounds nuw double, ptr %list_value_base6851, i64 %130
  %list_tag_base_slot_base6853 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6854 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6853, i64 %17
  %list_tag_base6855 = load ptr, ptr %list_tag_base_slot6854, align 8
  %list_tag_ptr6856 = getelementptr inbounds nuw i32, ptr %list_tag_base6855, i64 %130
  %list_value6857 = load double, ptr %list_value_ptr6852, align 8
  %list_tag6858 = load i32, ptr %list_tag_ptr6856, align 4
  %list_length_ptr_base6860 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6861 = getelementptr inbounds i32, ptr %list_length_ptr_base6860, i64 %129
  %list_len6862 = load i32, ptr %list_length_ptr6861, align 4
  %list_capacity_ptr_base6864 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6865 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6864, i64 %129
  %list_capacity6866 = load i32, ptr %list_capacity_ptr6865, align 4
  %list_needs_growth6867.not = icmp ult i32 %list_len6862, %list_capacity6866
  br i1 %list_needs_growth6867.not, label %list_grow_after6869, label %list_grow6868

slice_loop_after6843:                             ; preds = %list_grow_after6869, %list_table_grow_after6814
  %list_length_ptr_base6918 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6919 = getelementptr inbounds i32, ptr %list_length_ptr_base6918, i64 %129
  %list_len6920 = load i32, ptr %list_length_ptr6919, align 4
  %len_f646921 = uitofp i32 %list_len6920 to double
  %print_number_call7067 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f646921)
  %list_length_ptr_base7091 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7092 = getelementptr inbounds i32, ptr %list_length_ptr_base7091, i64 %129
  %list_len7093 = load i32, ptr %list_length_ptr7092, align 4
  %list_iter_len_f647094 = uitofp i32 %list_len7093 to double
  %iter_has_next_pos711311259.not = icmp eq i32 %list_len7093, 0
  br i1 %iter_has_next_pos711311259.not, label %b536, label %for520_yield.lr.ph

for520_yield.lr.ph:                               ; preds = %slice_loop_after6843
  %131 = sext i32 %list_id6809 to i64
  br label %for520_yield

list_grow6868:                                    ; preds = %slice_loop_body6842
  %list_capacity_doubled6870 = shl i32 %list_capacity6866, 1
  %list_required_capacity6871 = add i32 %list_len6862, 1
  %list_new_capacity6873 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled6870, i32 %list_required_capacity6871)
  %list_value_bytes6874 = shl i32 %list_new_capacity6873, 3
  %list_tag_bytes6875 = shl i32 %list_new_capacity6873, 2
  %list_value_base_slot6877 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6849, i64 %129
  %list_tag_base_slot6879 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6853, i64 %129
  %old_list_values6880 = load ptr, ptr %list_value_base_slot6877, align 8
  %old_list_tags6881 = load ptr, ptr %list_tag_base_slot6879, align 8
  %new_list_values6882 = tail call ptr @realloc(ptr %old_list_values6880, i32 %list_value_bytes6874)
  %new_list_tags6883 = tail call ptr @realloc(ptr %old_list_tags6881, i32 %list_tag_bytes6875)
  store ptr %new_list_values6882, ptr %list_value_base_slot6877, align 8
  store ptr %new_list_tags6883, ptr %list_tag_base_slot6879, align 8
  store i32 %list_new_capacity6873, ptr %list_capacity_ptr6865, align 4
  br label %list_grow_after6869

list_grow_after6869:                              ; preds = %list_grow6868, %slice_loop_body6842
  %list_value_base_slot_base6885 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6886 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6885, i64 %129
  %list_value_base6887 = load ptr, ptr %list_value_base_slot6886, align 8
  %132 = sext i32 %list_len6862 to i64
  %list_value_ptr6888 = getelementptr inbounds double, ptr %list_value_base6887, i64 %132
  %list_tag_base_slot_base6889 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6890 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6889, i64 %129
  %list_tag_base6891 = load ptr, ptr %list_tag_base_slot6890, align 8
  %list_tag_ptr6892 = getelementptr inbounds i32, ptr %list_tag_base6891, i64 %132
  store double %list_value6857, ptr %list_value_ptr6888, align 8
  store i32 %list_tag6858, ptr %list_tag_ptr6892, align 4
  %list_len_inc6893 = add i32 %list_len6862, 1
  store i32 %list_len_inc6893, ptr %list_length_ptr6861, align 4
  %slice_next6894 = add nuw nsw i32 %storemerge1091411253, 1
  %slice_in_range_pos6845 = icmp slt i32 %slice_next6894, %list_len6779
  br i1 %slice_in_range_pos6845, label %slice_loop_body6842, label %slice_loop_after6843

for520_yield:                                     ; preds = %for520_yield.lr.ph, %print_after7169
  %iter_next71161125811260 = phi double [ 0.000000e+00, %for520_yield.lr.ph ], [ %iter_next7116, %print_after7169 ]
  %iter_next7116 = fadd double %iter_next71161125811260, 1.000000e+00
  %list_iter_index7127 = fptoui double %iter_next71161125811260 to i32
  %list_value_base_slot_base7129 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7130 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7129, i64 %131
  %list_value_base7131 = load ptr, ptr %list_value_base_slot7130, align 8
  %133 = sext i32 %list_iter_index7127 to i64
  %list_value_ptr7132 = getelementptr inbounds double, ptr %list_value_base7131, i64 %133
  %list_tag_base_slot_base7133 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7134 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7133, i64 %131
  %list_tag_base7135 = load ptr, ptr %list_tag_base_slot7134, align 8
  %list_tag_ptr7136 = getelementptr inbounds i32, ptr %list_tag_base7135, i64 %133
  %list_value7137 = load double, ptr %list_value_ptr7132, align 8
  %list_tag7138 = load i32, ptr %list_tag_ptr7136, align 4
  switch i32 %list_tag7138, label %print_number7168 [
    i32 1, label %print_bool7163
    i32 5, label %print_list7165
    i32 7, label %print_tuple7166
    i32 6, label %print_dict7167
    i32 4, label %print_string7164
  ]

print_bool7163:                                   ; preds = %for520_yield
  %bool_true7179 = fcmp ueq double %list_value7137, 0.000000e+00
  br i1 %bool_true7179, label %print_false7181, label %print_true7180

print_string7164:                                 ; preds = %for520_yield
  %string_id7184 = fptoui double %list_value7137 to i32
  %string_ptrs_base7185 = load ptr, ptr @pyib_string_ptrs, align 8
  %134 = sext i32 %string_id7184 to i64
  %string_ptr_slot7186 = getelementptr inbounds ptr, ptr %string_ptrs_base7185, i64 %134
  %string_ptr7187 = load ptr, ptr %string_ptr_slot7186, align 8
  %puts10973 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr7187)
  br label %print_after7169

print_list7165:                                   ; preds = %for520_yield
  %putchar10979 = tail call i32 @putchar(i32 91)
  %list_len_id7190 = fptoui double %list_value7137 to i32
  %list_length_ptr_base7191 = load ptr, ptr @pyib_list_lengths, align 8
  %135 = sext i32 %list_len_id7190 to i64
  %list_length_ptr7192 = getelementptr inbounds i32, ptr %list_length_ptr_base7191, i64 %135
  %list_len7193 = load i32, ptr %list_length_ptr7192, align 4
  %print_list_keep_going719911256.not = icmp eq i32 %list_len7193, 0
  br i1 %print_list_keep_going719911256.not, label %print_list_after7197, label %print_list_value7203.peel

print_list_value7203.peel:                        ; preds = %print_list7165
  %list_value_base_slot_base7206.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7207.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7206.peel, i64 %135
  %list_value_base7208.peel = load ptr, ptr %list_value_base_slot7207.peel, align 8
  %list_value7214.peel = load double, ptr %list_value_base7208.peel, align 8
  %print_inline_number_call7216.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value7214.peel)
  %print_list_keep_going7199.peel.not = icmp eq i32 %list_len7193, 1
  br i1 %print_list_keep_going7199.peel.not, label %print_list_after7197, label %print_list_body7196

print_tuple7166:                                  ; preds = %for520_yield
  %putchar10975 = tail call i32 @putchar(i32 40)
  %list_len_id7221 = fptoui double %list_value7137 to i32
  %list_length_ptr_base7222 = load ptr, ptr @pyib_list_lengths, align 8
  %136 = sext i32 %list_len_id7221 to i64
  %list_length_ptr7223 = getelementptr inbounds i32, ptr %list_length_ptr_base7222, i64 %136
  %list_len7224 = load i32, ptr %list_length_ptr7223, align 4
  %cond11366 = icmp eq i32 %list_len7224, 0
  br i1 %cond11366, label %print_tuple_close7251, label %print_list_value7234.peel

print_list_value7234.peel:                        ; preds = %print_tuple7166
  %list_value_base_slot_base7237.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7238.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7237.peel, i64 %136
  %list_value_base7239.peel = load ptr, ptr %list_value_base_slot7238.peel, align 8
  %list_value7245.peel = load double, ptr %list_value_base7239.peel, align 8
  %print_inline_number_call7247.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value7245.peel)
  %cond11367 = icmp eq i32 %list_len7224, 1
  br i1 %cond11367, label %print_tuple_single_comma7250, label %print_list_body7227

print_dict7167:                                   ; preds = %for520_yield
  %putchar10974 = tail call i32 @putchar(i32 123)
  unreachable

print_number7168:                                 ; preds = %for520_yield
  %print_number_call7298 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value7137)
  br label %print_after7169

print_after7169:                                  ; preds = %print_number7168, %print_tuple_close7251, %print_list_after7197, %print_string7164, %print_false7181, %print_true7180
  %iter_has_next_pos7113 = fcmp olt double %iter_next7116, %list_iter_len_f647094
  br i1 %iter_has_next_pos7113, label %for520_yield, label %b536

print_true7180:                                   ; preds = %print_bool7163
  %puts10983 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after7169

print_false7181:                                  ; preds = %print_bool7163
  %puts10982 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after7169

print_list_body7196:                              ; preds = %print_list_value7203.peel, %print_list_body7196
  %storemerge1098011257 = phi i32 [ %print_list_next7218, %print_list_body7196 ], [ 1, %print_list_value7203.peel ]
  %print_list_comma_call7204 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base7206 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7207 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7206, i64 %135
  %list_value_base7208 = load ptr, ptr %list_value_base_slot7207, align 8
  %137 = sext i32 %storemerge1098011257 to i64
  %list_value_ptr7209 = getelementptr inbounds double, ptr %list_value_base7208, i64 %137
  %list_value7214 = load double, ptr %list_value_ptr7209, align 8
  %print_inline_number_call7216 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value7214)
  %print_list_next7218 = add nuw i32 %storemerge1098011257, 1
  %print_list_keep_going7199 = icmp ult i32 %print_list_next7218, %list_len7193
  br i1 %print_list_keep_going7199, label %print_list_body7196, label %print_list_after7197, !llvm.loop !23

print_list_after7197:                             ; preds = %print_list_body7196, %print_list_value7203.peel, %print_list7165
  %puts10981 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after7169

print_list_body7227:                              ; preds = %print_list_value7234.peel, %print_list_body7227
  %storemerge1097611255 = phi i32 [ %print_list_next7249, %print_list_body7227 ], [ 1, %print_list_value7234.peel ]
  %print_list_comma_call7235 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base7237 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7238 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7237, i64 %136
  %list_value_base7239 = load ptr, ptr %list_value_base_slot7238, align 8
  %138 = sext i32 %storemerge1097611255 to i64
  %list_value_ptr7240 = getelementptr inbounds double, ptr %list_value_base7239, i64 %138
  %list_value7245 = load double, ptr %list_value_ptr7240, align 8
  %print_inline_number_call7247 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value7245)
  %print_list_next7249 = add nuw i32 %storemerge1097611255, 1
  %print_list_keep_going7230 = icmp ult i32 %print_list_next7249, %list_len7224
  br i1 %print_list_keep_going7230, label %print_list_body7227, label %print_tuple_close7251, !llvm.loop !24

print_tuple_single_comma7250:                     ; preds = %print_list_value7234.peel
  %putchar10977 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close7251

print_tuple_close7251:                            ; preds = %print_list_body7227, %print_tuple7166, %print_tuple_single_comma7250
  %puts10978 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after7169

list_table_grow7394:                              ; preds = %b536
  %list_table_is_empty7396 = icmp eq i32 %list_table_capacity7392, 0
  %list_table_doubled7397 = shl i32 %list_table_capacity7392, 1
  %list_table_new_capacity7398 = select i1 %list_table_is_empty7396, i32 256, i32 %list_table_doubled7397
  %list_table_ptr_bytes7399 = shl i32 %list_table_new_capacity7398, 3
  %list_table_i32_bytes7400 = shl i32 %list_table_new_capacity7398, 2
  %list_table_old7401 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new7402 = tail call ptr @realloc(ptr %list_table_old7401, i32 %list_table_ptr_bytes7399)
  store ptr %list_table_new7402, ptr @pyib_list_value_ptrs, align 8
  %list_table_old7403 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new7404 = tail call ptr @realloc(ptr %list_table_old7403, i32 %list_table_ptr_bytes7399)
  store ptr %list_table_new7404, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old7405 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new7406 = tail call ptr @realloc(ptr %list_table_old7405, i32 %list_table_i32_bytes7400)
  store ptr %list_table_new7406, ptr @pyib_list_lengths, align 8
  %list_table_old7407 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new7408 = tail call ptr @realloc(ptr %list_table_old7407, i32 %list_table_i32_bytes7400)
  store ptr %list_table_new7408, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity7398, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after7395

list_table_grow_after7395:                        ; preds = %list_table_grow7394, %b536
  %list_length_ptr_base7409 = load ptr, ptr @pyib_list_lengths, align 8
  %139 = sext i32 %list_id7390 to i64
  %list_length_ptr7410 = getelementptr inbounds i32, ptr %list_length_ptr_base7409, i64 %139
  store i32 0, ptr %list_length_ptr7410, align 4
  %list_capacity_ptr_base7411 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7412 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7411, i64 %139
  store i32 8, ptr %list_capacity_ptr7412, align 4
  %list_values_alloc7413 = tail call ptr @malloc(i32 64)
  %list_tags_alloc7414 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base7415 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7416 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7415, i64 %139
  %list_tag_base_slot_base7417 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7418 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7417, i64 %139
  store ptr %list_values_alloc7413, ptr %list_value_base_slot7416, align 8
  store ptr %list_tags_alloc7414, ptr %list_tag_base_slot7418, align 8
  %slice_in_range_pos742611262 = icmp sgt i32 %clamped_end_hi7389, 0
  br i1 %slice_in_range_pos742611262, label %slice_loop_body7423, label %slice_loop_after7424

slice_loop_body7423:                              ; preds = %list_table_grow_after7395, %list_grow_after7450
  %storemerge1091511263 = phi i32 [ %slice_next7475, %list_grow_after7450 ], [ 0, %list_table_grow_after7395 ]
  %list_value_base_slot_base7430 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7431 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7430, i64 %17
  %list_value_base7432 = load ptr, ptr %list_value_base_slot7431, align 8
  %140 = zext nneg i32 %storemerge1091511263 to i64
  %list_value_ptr7433 = getelementptr inbounds nuw double, ptr %list_value_base7432, i64 %140
  %list_tag_base_slot_base7434 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7435 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7434, i64 %17
  %list_tag_base7436 = load ptr, ptr %list_tag_base_slot7435, align 8
  %list_tag_ptr7437 = getelementptr inbounds nuw i32, ptr %list_tag_base7436, i64 %140
  %list_value7438 = load double, ptr %list_value_ptr7433, align 8
  %list_tag7439 = load i32, ptr %list_tag_ptr7437, align 4
  %list_length_ptr_base7441 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7442 = getelementptr inbounds i32, ptr %list_length_ptr_base7441, i64 %139
  %list_len7443 = load i32, ptr %list_length_ptr7442, align 4
  %list_capacity_ptr_base7445 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7446 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7445, i64 %139
  %list_capacity7447 = load i32, ptr %list_capacity_ptr7446, align 4
  %list_needs_growth7448.not = icmp ult i32 %list_len7443, %list_capacity7447
  br i1 %list_needs_growth7448.not, label %list_grow_after7450, label %list_grow7449

slice_loop_after7424:                             ; preds = %list_grow_after7450, %list_table_grow_after7395
  %list_length_ptr_base7499 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7500 = getelementptr inbounds i32, ptr %list_length_ptr_base7499, i64 %139
  %list_len7501 = load i32, ptr %list_length_ptr7500, align 4
  %len_f647502 = uitofp i32 %list_len7501 to double
  %print_number_call7648 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f647502)
  %list_length_ptr_base7672 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7673 = getelementptr inbounds i32, ptr %list_length_ptr_base7672, i64 %139
  %list_len7674 = load i32, ptr %list_length_ptr7673, align 4
  %list_iter_len_f647675 = uitofp i32 %list_len7674 to double
  %iter_has_next_pos769411269.not = icmp eq i32 %list_len7674, 0
  br i1 %iter_has_next_pos769411269.not, label %b580, label %for564_yield.lr.ph

for564_yield.lr.ph:                               ; preds = %slice_loop_after7424
  %141 = sext i32 %list_id7390 to i64
  br label %for564_yield

list_grow7449:                                    ; preds = %slice_loop_body7423
  %list_capacity_doubled7451 = shl i32 %list_capacity7447, 1
  %list_required_capacity7452 = add i32 %list_len7443, 1
  %list_new_capacity7454 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled7451, i32 %list_required_capacity7452)
  %list_value_bytes7455 = shl i32 %list_new_capacity7454, 3
  %list_tag_bytes7456 = shl i32 %list_new_capacity7454, 2
  %list_value_base_slot7458 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7430, i64 %139
  %list_tag_base_slot7460 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7434, i64 %139
  %old_list_values7461 = load ptr, ptr %list_value_base_slot7458, align 8
  %old_list_tags7462 = load ptr, ptr %list_tag_base_slot7460, align 8
  %new_list_values7463 = tail call ptr @realloc(ptr %old_list_values7461, i32 %list_value_bytes7455)
  %new_list_tags7464 = tail call ptr @realloc(ptr %old_list_tags7462, i32 %list_tag_bytes7456)
  store ptr %new_list_values7463, ptr %list_value_base_slot7458, align 8
  store ptr %new_list_tags7464, ptr %list_tag_base_slot7460, align 8
  store i32 %list_new_capacity7454, ptr %list_capacity_ptr7446, align 4
  br label %list_grow_after7450

list_grow_after7450:                              ; preds = %list_grow7449, %slice_loop_body7423
  %list_value_base_slot_base7466 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7467 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7466, i64 %139
  %list_value_base7468 = load ptr, ptr %list_value_base_slot7467, align 8
  %142 = sext i32 %list_len7443 to i64
  %list_value_ptr7469 = getelementptr inbounds double, ptr %list_value_base7468, i64 %142
  %list_tag_base_slot_base7470 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7471 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7470, i64 %139
  %list_tag_base7472 = load ptr, ptr %list_tag_base_slot7471, align 8
  %list_tag_ptr7473 = getelementptr inbounds i32, ptr %list_tag_base7472, i64 %142
  store double %list_value7438, ptr %list_value_ptr7469, align 8
  store i32 %list_tag7439, ptr %list_tag_ptr7473, align 4
  %list_len_inc7474 = add i32 %list_len7443, 1
  store i32 %list_len_inc7474, ptr %list_length_ptr7442, align 4
  %slice_next7475 = add nuw nsw i32 %storemerge1091511263, 1
  %slice_in_range_pos7426 = icmp slt i32 %slice_next7475, %clamped_end_hi7389
  br i1 %slice_in_range_pos7426, label %slice_loop_body7423, label %slice_loop_after7424

for564_yield:                                     ; preds = %for564_yield.lr.ph, %print_after7750
  %iter_next76971126811270 = phi double [ 0.000000e+00, %for564_yield.lr.ph ], [ %iter_next7697, %print_after7750 ]
  %iter_next7697 = fadd double %iter_next76971126811270, 1.000000e+00
  %list_iter_index7708 = fptoui double %iter_next76971126811270 to i32
  %list_value_base_slot_base7710 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7711 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7710, i64 %141
  %list_value_base7712 = load ptr, ptr %list_value_base_slot7711, align 8
  %143 = sext i32 %list_iter_index7708 to i64
  %list_value_ptr7713 = getelementptr inbounds double, ptr %list_value_base7712, i64 %143
  %list_tag_base_slot_base7714 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7715 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7714, i64 %141
  %list_tag_base7716 = load ptr, ptr %list_tag_base_slot7715, align 8
  %list_tag_ptr7717 = getelementptr inbounds i32, ptr %list_tag_base7716, i64 %143
  %list_value7718 = load double, ptr %list_value_ptr7713, align 8
  %list_tag7719 = load i32, ptr %list_tag_ptr7717, align 4
  switch i32 %list_tag7719, label %print_number7749 [
    i32 1, label %print_bool7744
    i32 5, label %print_list7746
    i32 7, label %print_tuple7747
    i32 6, label %print_dict7748
    i32 4, label %print_string7745
  ]

print_bool7744:                                   ; preds = %for564_yield
  %bool_true7760 = fcmp ueq double %list_value7718, 0.000000e+00
  br i1 %bool_true7760, label %print_false7762, label %print_true7761

print_string7745:                                 ; preds = %for564_yield
  %string_id7765 = fptoui double %list_value7718 to i32
  %string_ptrs_base7766 = load ptr, ptr @pyib_string_ptrs, align 8
  %144 = sext i32 %string_id7765 to i64
  %string_ptr_slot7767 = getelementptr inbounds ptr, ptr %string_ptrs_base7766, i64 %144
  %string_ptr7768 = load ptr, ptr %string_ptr_slot7767, align 8
  %puts10960 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr7768)
  br label %print_after7750

print_list7746:                                   ; preds = %for564_yield
  %putchar10966 = tail call i32 @putchar(i32 91)
  %list_len_id7771 = fptoui double %list_value7718 to i32
  %list_length_ptr_base7772 = load ptr, ptr @pyib_list_lengths, align 8
  %145 = sext i32 %list_len_id7771 to i64
  %list_length_ptr7773 = getelementptr inbounds i32, ptr %list_length_ptr_base7772, i64 %145
  %list_len7774 = load i32, ptr %list_length_ptr7773, align 4
  %print_list_keep_going778011266.not = icmp eq i32 %list_len7774, 0
  br i1 %print_list_keep_going778011266.not, label %print_list_after7778, label %print_list_value7784.peel

print_list_value7784.peel:                        ; preds = %print_list7746
  %list_value_base_slot_base7787.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7788.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7787.peel, i64 %145
  %list_value_base7789.peel = load ptr, ptr %list_value_base_slot7788.peel, align 8
  %list_value7795.peel = load double, ptr %list_value_base7789.peel, align 8
  %print_inline_number_call7797.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value7795.peel)
  %print_list_keep_going7780.peel.not = icmp eq i32 %list_len7774, 1
  br i1 %print_list_keep_going7780.peel.not, label %print_list_after7778, label %print_list_body7777

print_tuple7747:                                  ; preds = %for564_yield
  %putchar10962 = tail call i32 @putchar(i32 40)
  %list_len_id7802 = fptoui double %list_value7718 to i32
  %list_length_ptr_base7803 = load ptr, ptr @pyib_list_lengths, align 8
  %146 = sext i32 %list_len_id7802 to i64
  %list_length_ptr7804 = getelementptr inbounds i32, ptr %list_length_ptr_base7803, i64 %146
  %list_len7805 = load i32, ptr %list_length_ptr7804, align 4
  %cond11368 = icmp eq i32 %list_len7805, 0
  br i1 %cond11368, label %print_tuple_close7832, label %print_list_value7815.peel

print_list_value7815.peel:                        ; preds = %print_tuple7747
  %list_value_base_slot_base7818.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7819.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7818.peel, i64 %146
  %list_value_base7820.peel = load ptr, ptr %list_value_base_slot7819.peel, align 8
  %list_value7826.peel = load double, ptr %list_value_base7820.peel, align 8
  %print_inline_number_call7828.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value7826.peel)
  %cond11369 = icmp eq i32 %list_len7805, 1
  br i1 %cond11369, label %print_tuple_single_comma7831, label %print_list_body7808

print_dict7748:                                   ; preds = %for564_yield
  %putchar10961 = tail call i32 @putchar(i32 123)
  unreachable

print_number7749:                                 ; preds = %for564_yield
  %print_number_call7879 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value7718)
  br label %print_after7750

print_after7750:                                  ; preds = %print_number7749, %print_tuple_close7832, %print_list_after7778, %print_string7745, %print_false7762, %print_true7761
  %iter_has_next_pos7694 = fcmp olt double %iter_next7697, %list_iter_len_f647675
  br i1 %iter_has_next_pos7694, label %for564_yield, label %b580

print_true7761:                                   ; preds = %print_bool7744
  %puts10970 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after7750

print_false7762:                                  ; preds = %print_bool7744
  %puts10969 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after7750

print_list_body7777:                              ; preds = %print_list_value7784.peel, %print_list_body7777
  %storemerge1096711267 = phi i32 [ %print_list_next7799, %print_list_body7777 ], [ 1, %print_list_value7784.peel ]
  %print_list_comma_call7785 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base7787 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7788 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7787, i64 %145
  %list_value_base7789 = load ptr, ptr %list_value_base_slot7788, align 8
  %147 = sext i32 %storemerge1096711267 to i64
  %list_value_ptr7790 = getelementptr inbounds double, ptr %list_value_base7789, i64 %147
  %list_value7795 = load double, ptr %list_value_ptr7790, align 8
  %print_inline_number_call7797 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value7795)
  %print_list_next7799 = add nuw i32 %storemerge1096711267, 1
  %print_list_keep_going7780 = icmp ult i32 %print_list_next7799, %list_len7774
  br i1 %print_list_keep_going7780, label %print_list_body7777, label %print_list_after7778, !llvm.loop !25

print_list_after7778:                             ; preds = %print_list_body7777, %print_list_value7784.peel, %print_list7746
  %puts10968 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after7750

print_list_body7808:                              ; preds = %print_list_value7815.peel, %print_list_body7808
  %storemerge1096311265 = phi i32 [ %print_list_next7830, %print_list_body7808 ], [ 1, %print_list_value7815.peel ]
  %print_list_comma_call7816 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base7818 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7819 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7818, i64 %146
  %list_value_base7820 = load ptr, ptr %list_value_base_slot7819, align 8
  %148 = sext i32 %storemerge1096311265 to i64
  %list_value_ptr7821 = getelementptr inbounds double, ptr %list_value_base7820, i64 %148
  %list_value7826 = load double, ptr %list_value_ptr7821, align 8
  %print_inline_number_call7828 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value7826)
  %print_list_next7830 = add nuw i32 %storemerge1096311265, 1
  %print_list_keep_going7811 = icmp ult i32 %print_list_next7830, %list_len7805
  br i1 %print_list_keep_going7811, label %print_list_body7808, label %print_tuple_close7832, !llvm.loop !26

print_tuple_single_comma7831:                     ; preds = %print_list_value7815.peel
  %putchar10964 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close7832

print_tuple_close7832:                            ; preds = %print_list_body7808, %print_tuple7747, %print_tuple_single_comma7831
  %puts10965 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after7750

list_table_grow7985:                              ; preds = %b580
  %list_table_is_empty7987 = icmp eq i32 %list_table_capacity7983, 0
  %list_table_doubled7988 = shl i32 %list_table_capacity7983, 1
  %list_table_new_capacity7989 = select i1 %list_table_is_empty7987, i32 256, i32 %list_table_doubled7988
  %list_table_ptr_bytes7990 = shl i32 %list_table_new_capacity7989, 3
  %list_table_i32_bytes7991 = shl i32 %list_table_new_capacity7989, 2
  %list_table_old7992 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new7993 = tail call ptr @realloc(ptr %list_table_old7992, i32 %list_table_ptr_bytes7990)
  store ptr %list_table_new7993, ptr @pyib_list_value_ptrs, align 8
  %list_table_old7994 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new7995 = tail call ptr @realloc(ptr %list_table_old7994, i32 %list_table_ptr_bytes7990)
  store ptr %list_table_new7995, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old7996 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new7997 = tail call ptr @realloc(ptr %list_table_old7996, i32 %list_table_i32_bytes7991)
  store ptr %list_table_new7997, ptr @pyib_list_lengths, align 8
  %list_table_old7998 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new7999 = tail call ptr @realloc(ptr %list_table_old7998, i32 %list_table_i32_bytes7991)
  store ptr %list_table_new7999, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity7989, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after7986

list_table_grow_after7986:                        ; preds = %list_table_grow7985, %b580
  %list_length_ptr_base8000 = load ptr, ptr @pyib_list_lengths, align 8
  %149 = sext i32 %list_id7981 to i64
  %list_length_ptr8001 = getelementptr inbounds i32, ptr %list_length_ptr_base8000, i64 %149
  store i32 0, ptr %list_length_ptr8001, align 4
  %list_capacity_ptr_base8002 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8003 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8002, i64 %149
  store i32 8, ptr %list_capacity_ptr8003, align 4
  %list_values_alloc8004 = tail call ptr @malloc(i32 64)
  %list_tags_alloc8005 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base8006 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8007 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8006, i64 %149
  %list_tag_base_slot_base8008 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8009 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8008, i64 %149
  store ptr %list_values_alloc8004, ptr %list_value_base_slot8007, align 8
  store ptr %list_tags_alloc8005, ptr %list_tag_base_slot8009, align 8
  %slice_in_range_neg801811272 = icmp sgt i32 %clamped_start7965, %clamped_end_hi7980
  br i1 %slice_in_range_neg801811272, label %slice_loop_body8014, label %slice_loop_after8015

slice_loop_body8014:                              ; preds = %list_table_grow_after7986, %list_grow_after8041
  %storemerge1091611273 = phi i32 [ %slice_next8066, %list_grow_after8041 ], [ %clamped_start7965, %list_table_grow_after7986 ]
  %list_value_base_slot_base8021 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8022 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8021, i64 %17
  %list_value_base8023 = load ptr, ptr %list_value_base_slot8022, align 8
  %150 = sext i32 %storemerge1091611273 to i64
  %list_value_ptr8024 = getelementptr inbounds double, ptr %list_value_base8023, i64 %150
  %list_tag_base_slot_base8025 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8026 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8025, i64 %17
  %list_tag_base8027 = load ptr, ptr %list_tag_base_slot8026, align 8
  %list_tag_ptr8028 = getelementptr inbounds i32, ptr %list_tag_base8027, i64 %150
  %list_value8029 = load double, ptr %list_value_ptr8024, align 8
  %list_tag8030 = load i32, ptr %list_tag_ptr8028, align 4
  %list_length_ptr_base8032 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8033 = getelementptr inbounds i32, ptr %list_length_ptr_base8032, i64 %149
  %list_len8034 = load i32, ptr %list_length_ptr8033, align 4
  %list_capacity_ptr_base8036 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8037 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8036, i64 %149
  %list_capacity8038 = load i32, ptr %list_capacity_ptr8037, align 4
  %list_needs_growth8039.not = icmp ult i32 %list_len8034, %list_capacity8038
  br i1 %list_needs_growth8039.not, label %list_grow_after8041, label %list_grow8040

slice_loop_after8015:                             ; preds = %list_grow_after8041, %list_table_grow_after7986
  %list_length_ptr_base8090 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8091 = getelementptr inbounds i32, ptr %list_length_ptr_base8090, i64 %149
  %list_len8092 = load i32, ptr %list_length_ptr8091, align 4
  %len_f648093 = uitofp i32 %list_len8092 to double
  %print_number_call8239 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f648093)
  %list_length_ptr_base8263 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8264 = getelementptr inbounds i32, ptr %list_length_ptr_base8263, i64 %149
  %list_len8265 = load i32, ptr %list_length_ptr8264, align 4
  %list_iter_len_f648266 = uitofp i32 %list_len8265 to double
  %iter_has_next_pos828511279.not = icmp eq i32 %list_len8265, 0
  br i1 %iter_has_next_pos828511279.not, label %b626, label %for610_yield.lr.ph

for610_yield.lr.ph:                               ; preds = %slice_loop_after8015
  %151 = sext i32 %list_id7981 to i64
  br label %for610_yield

list_grow8040:                                    ; preds = %slice_loop_body8014
  %list_capacity_doubled8042 = shl i32 %list_capacity8038, 1
  %list_required_capacity8043 = add i32 %list_len8034, 1
  %list_new_capacity8045 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled8042, i32 %list_required_capacity8043)
  %list_value_bytes8046 = shl i32 %list_new_capacity8045, 3
  %list_tag_bytes8047 = shl i32 %list_new_capacity8045, 2
  %list_value_base_slot8049 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8021, i64 %149
  %list_tag_base_slot8051 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8025, i64 %149
  %old_list_values8052 = load ptr, ptr %list_value_base_slot8049, align 8
  %old_list_tags8053 = load ptr, ptr %list_tag_base_slot8051, align 8
  %new_list_values8054 = tail call ptr @realloc(ptr %old_list_values8052, i32 %list_value_bytes8046)
  %new_list_tags8055 = tail call ptr @realloc(ptr %old_list_tags8053, i32 %list_tag_bytes8047)
  store ptr %new_list_values8054, ptr %list_value_base_slot8049, align 8
  store ptr %new_list_tags8055, ptr %list_tag_base_slot8051, align 8
  store i32 %list_new_capacity8045, ptr %list_capacity_ptr8037, align 4
  br label %list_grow_after8041

list_grow_after8041:                              ; preds = %list_grow8040, %slice_loop_body8014
  %list_value_base_slot_base8057 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8058 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8057, i64 %149
  %list_value_base8059 = load ptr, ptr %list_value_base_slot8058, align 8
  %152 = sext i32 %list_len8034 to i64
  %list_value_ptr8060 = getelementptr inbounds double, ptr %list_value_base8059, i64 %152
  %list_tag_base_slot_base8061 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8062 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8061, i64 %149
  %list_tag_base8063 = load ptr, ptr %list_tag_base_slot8062, align 8
  %list_tag_ptr8064 = getelementptr inbounds i32, ptr %list_tag_base8063, i64 %152
  store double %list_value8029, ptr %list_value_ptr8060, align 8
  store i32 %list_tag8030, ptr %list_tag_ptr8064, align 4
  %list_len_inc8065 = add i32 %list_len8034, 1
  store i32 %list_len_inc8065, ptr %list_length_ptr8033, align 4
  %slice_next8066 = add nsw i32 %storemerge1091611273, -1
  %slice_in_range_neg8018 = icmp sgt i32 %slice_next8066, %clamped_end_hi7980
  br i1 %slice_in_range_neg8018, label %slice_loop_body8014, label %slice_loop_after8015

for610_yield:                                     ; preds = %for610_yield.lr.ph, %print_after8341
  %iter_next82881127811280 = phi double [ 0.000000e+00, %for610_yield.lr.ph ], [ %iter_next8288, %print_after8341 ]
  %iter_next8288 = fadd double %iter_next82881127811280, 1.000000e+00
  %list_iter_index8299 = fptoui double %iter_next82881127811280 to i32
  %list_value_base_slot_base8301 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8302 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8301, i64 %151
  %list_value_base8303 = load ptr, ptr %list_value_base_slot8302, align 8
  %153 = sext i32 %list_iter_index8299 to i64
  %list_value_ptr8304 = getelementptr inbounds double, ptr %list_value_base8303, i64 %153
  %list_tag_base_slot_base8305 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8306 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8305, i64 %151
  %list_tag_base8307 = load ptr, ptr %list_tag_base_slot8306, align 8
  %list_tag_ptr8308 = getelementptr inbounds i32, ptr %list_tag_base8307, i64 %153
  %list_value8309 = load double, ptr %list_value_ptr8304, align 8
  %list_tag8310 = load i32, ptr %list_tag_ptr8308, align 4
  switch i32 %list_tag8310, label %print_number8340 [
    i32 1, label %print_bool8335
    i32 5, label %print_list8337
    i32 7, label %print_tuple8338
    i32 6, label %print_dict8339
    i32 4, label %print_string8336
  ]

print_bool8335:                                   ; preds = %for610_yield
  %bool_true8351 = fcmp ueq double %list_value8309, 0.000000e+00
  br i1 %bool_true8351, label %print_false8353, label %print_true8352

print_string8336:                                 ; preds = %for610_yield
  %string_id8356 = fptoui double %list_value8309 to i32
  %string_ptrs_base8357 = load ptr, ptr @pyib_string_ptrs, align 8
  %154 = sext i32 %string_id8356 to i64
  %string_ptr_slot8358 = getelementptr inbounds ptr, ptr %string_ptrs_base8357, i64 %154
  %string_ptr8359 = load ptr, ptr %string_ptr_slot8358, align 8
  %puts10947 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr8359)
  br label %print_after8341

print_list8337:                                   ; preds = %for610_yield
  %putchar10953 = tail call i32 @putchar(i32 91)
  %list_len_id8362 = fptoui double %list_value8309 to i32
  %list_length_ptr_base8363 = load ptr, ptr @pyib_list_lengths, align 8
  %155 = sext i32 %list_len_id8362 to i64
  %list_length_ptr8364 = getelementptr inbounds i32, ptr %list_length_ptr_base8363, i64 %155
  %list_len8365 = load i32, ptr %list_length_ptr8364, align 4
  %print_list_keep_going837111276.not = icmp eq i32 %list_len8365, 0
  br i1 %print_list_keep_going837111276.not, label %print_list_after8369, label %print_list_value8375.peel

print_list_value8375.peel:                        ; preds = %print_list8337
  %list_value_base_slot_base8378.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8379.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8378.peel, i64 %155
  %list_value_base8380.peel = load ptr, ptr %list_value_base_slot8379.peel, align 8
  %list_value8386.peel = load double, ptr %list_value_base8380.peel, align 8
  %print_inline_number_call8388.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value8386.peel)
  %print_list_keep_going8371.peel.not = icmp eq i32 %list_len8365, 1
  br i1 %print_list_keep_going8371.peel.not, label %print_list_after8369, label %print_list_body8368

print_tuple8338:                                  ; preds = %for610_yield
  %putchar10949 = tail call i32 @putchar(i32 40)
  %list_len_id8393 = fptoui double %list_value8309 to i32
  %list_length_ptr_base8394 = load ptr, ptr @pyib_list_lengths, align 8
  %156 = sext i32 %list_len_id8393 to i64
  %list_length_ptr8395 = getelementptr inbounds i32, ptr %list_length_ptr_base8394, i64 %156
  %list_len8396 = load i32, ptr %list_length_ptr8395, align 4
  %cond11370 = icmp eq i32 %list_len8396, 0
  br i1 %cond11370, label %print_tuple_close8423, label %print_list_value8406.peel

print_list_value8406.peel:                        ; preds = %print_tuple8338
  %list_value_base_slot_base8409.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8410.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8409.peel, i64 %156
  %list_value_base8411.peel = load ptr, ptr %list_value_base_slot8410.peel, align 8
  %list_value8417.peel = load double, ptr %list_value_base8411.peel, align 8
  %print_inline_number_call8419.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value8417.peel)
  %cond11371 = icmp eq i32 %list_len8396, 1
  br i1 %cond11371, label %print_tuple_single_comma8422, label %print_list_body8399

print_dict8339:                                   ; preds = %for610_yield
  %putchar10948 = tail call i32 @putchar(i32 123)
  unreachable

print_number8340:                                 ; preds = %for610_yield
  %print_number_call8470 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value8309)
  br label %print_after8341

print_after8341:                                  ; preds = %print_number8340, %print_tuple_close8423, %print_list_after8369, %print_string8336, %print_false8353, %print_true8352
  %iter_has_next_pos8285 = fcmp olt double %iter_next8288, %list_iter_len_f648266
  br i1 %iter_has_next_pos8285, label %for610_yield, label %b626

print_true8352:                                   ; preds = %print_bool8335
  %puts10957 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after8341

print_false8353:                                  ; preds = %print_bool8335
  %puts10956 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after8341

print_list_body8368:                              ; preds = %print_list_value8375.peel, %print_list_body8368
  %storemerge1095411277 = phi i32 [ %print_list_next8390, %print_list_body8368 ], [ 1, %print_list_value8375.peel ]
  %print_list_comma_call8376 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base8378 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8379 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8378, i64 %155
  %list_value_base8380 = load ptr, ptr %list_value_base_slot8379, align 8
  %157 = sext i32 %storemerge1095411277 to i64
  %list_value_ptr8381 = getelementptr inbounds double, ptr %list_value_base8380, i64 %157
  %list_value8386 = load double, ptr %list_value_ptr8381, align 8
  %print_inline_number_call8388 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value8386)
  %print_list_next8390 = add nuw i32 %storemerge1095411277, 1
  %print_list_keep_going8371 = icmp ult i32 %print_list_next8390, %list_len8365
  br i1 %print_list_keep_going8371, label %print_list_body8368, label %print_list_after8369, !llvm.loop !27

print_list_after8369:                             ; preds = %print_list_body8368, %print_list_value8375.peel, %print_list8337
  %puts10955 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after8341

print_list_body8399:                              ; preds = %print_list_value8406.peel, %print_list_body8399
  %storemerge1095011275 = phi i32 [ %print_list_next8421, %print_list_body8399 ], [ 1, %print_list_value8406.peel ]
  %print_list_comma_call8407 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base8409 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8410 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8409, i64 %156
  %list_value_base8411 = load ptr, ptr %list_value_base_slot8410, align 8
  %158 = sext i32 %storemerge1095011275 to i64
  %list_value_ptr8412 = getelementptr inbounds double, ptr %list_value_base8411, i64 %158
  %list_value8417 = load double, ptr %list_value_ptr8412, align 8
  %print_inline_number_call8419 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value8417)
  %print_list_next8421 = add nuw i32 %storemerge1095011275, 1
  %print_list_keep_going8402 = icmp ult i32 %print_list_next8421, %list_len8396
  br i1 %print_list_keep_going8402, label %print_list_body8399, label %print_tuple_close8423, !llvm.loop !28

print_tuple_single_comma8422:                     ; preds = %print_list_value8406.peel
  %putchar10951 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close8423

print_tuple_close8423:                            ; preds = %print_list_body8399, %print_tuple8338, %print_tuple_single_comma8422
  %puts10952 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after8341

list_table_grow8566:                              ; preds = %b626
  %list_table_is_empty8568 = icmp eq i32 %list_table_capacity8564, 0
  %list_table_doubled8569 = shl i32 %list_table_capacity8564, 1
  %list_table_new_capacity8570 = select i1 %list_table_is_empty8568, i32 256, i32 %list_table_doubled8569
  %list_table_ptr_bytes8571 = shl i32 %list_table_new_capacity8570, 3
  %list_table_i32_bytes8572 = shl i32 %list_table_new_capacity8570, 2
  %list_table_old8573 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new8574 = tail call ptr @realloc(ptr %list_table_old8573, i32 %list_table_ptr_bytes8571)
  store ptr %list_table_new8574, ptr @pyib_list_value_ptrs, align 8
  %list_table_old8575 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new8576 = tail call ptr @realloc(ptr %list_table_old8575, i32 %list_table_ptr_bytes8571)
  store ptr %list_table_new8576, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old8577 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new8578 = tail call ptr @realloc(ptr %list_table_old8577, i32 %list_table_i32_bytes8572)
  store ptr %list_table_new8578, ptr @pyib_list_lengths, align 8
  %list_table_old8579 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new8580 = tail call ptr @realloc(ptr %list_table_old8579, i32 %list_table_i32_bytes8572)
  store ptr %list_table_new8580, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity8570, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after8567

list_table_grow_after8567:                        ; preds = %list_table_grow8566, %b626
  %list_length_ptr_base8581 = load ptr, ptr @pyib_list_lengths, align 8
  %159 = sext i32 %list_id8562 to i64
  %list_length_ptr8582 = getelementptr inbounds i32, ptr %list_length_ptr_base8581, i64 %159
  store i32 0, ptr %list_length_ptr8582, align 4
  %list_capacity_ptr_base8583 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8584 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8583, i64 %159
  store i32 8, ptr %list_capacity_ptr8584, align 4
  %list_values_alloc8585 = tail call ptr @malloc(i32 64)
  %list_tags_alloc8586 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base8587 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8588 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8587, i64 %159
  %list_tag_base_slot_base8589 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8590 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8589, i64 %159
  store ptr %list_values_alloc8585, ptr %list_value_base_slot8588, align 8
  store ptr %list_tags_alloc8586, ptr %list_tag_base_slot8590, align 8
  %slice_in_range_pos859811282 = icmp sgt i32 %list_len8532, 4
  br i1 %slice_in_range_pos859811282, label %slice_loop_body8595, label %slice_loop_after8596

slice_loop_body8595:                              ; preds = %list_table_grow_after8567
  %list_value_base_slot_base8602 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8603 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8602, i64 %17
  %list_value_base8604 = load ptr, ptr %list_value_base_slot8603, align 8
  %list_value_ptr8605 = getelementptr inbounds nuw i8, ptr %list_value_base8604, i64 32
  %list_tag_base_slot_base8606 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8607 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8606, i64 %17
  %list_tag_base8608 = load ptr, ptr %list_tag_base_slot8607, align 8
  %list_tag_ptr8609 = getelementptr inbounds nuw i8, ptr %list_tag_base8608, i64 16
  %list_value8610 = load double, ptr %list_value_ptr8605, align 8
  %list_tag8611 = load i32, ptr %list_tag_ptr8609, align 4
  %list_length_ptr_base8613 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8614 = getelementptr inbounds i32, ptr %list_length_ptr_base8613, i64 %159
  %list_len8615 = load i32, ptr %list_length_ptr8614, align 4
  %list_capacity_ptr_base8617 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8618 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8617, i64 %159
  %list_capacity8619 = load i32, ptr %list_capacity_ptr8618, align 4
  %list_needs_growth8620.not = icmp ult i32 %list_len8615, %list_capacity8619
  br i1 %list_needs_growth8620.not, label %list_grow_after8622, label %list_grow8621

slice_loop_after8596:                             ; preds = %list_grow_after8622, %list_table_grow_after8567
  %list_length_ptr_base8671 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8672 = getelementptr inbounds i32, ptr %list_length_ptr_base8671, i64 %159
  %list_len8673 = load i32, ptr %list_length_ptr8672, align 4
  %len_f648674 = uitofp i32 %list_len8673 to double
  %print_number_call8820 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f648674)
  %list_length_ptr_base8844 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8845 = getelementptr inbounds i32, ptr %list_length_ptr_base8844, i64 %159
  %list_len8846 = load i32, ptr %list_length_ptr8845, align 4
  %list_iter_len_f648847 = uitofp i32 %list_len8846 to double
  %iter_has_next_pos886611291.not = icmp eq i32 %list_len8846, 0
  br i1 %iter_has_next_pos886611291.not, label %b670, label %for654_yield.lr.ph

for654_yield.lr.ph:                               ; preds = %slice_loop_after8596
  %160 = sext i32 %list_id8562 to i64
  br label %for654_yield

list_grow8621:                                    ; preds = %slice_loop_body8595
  %list_capacity_doubled8623 = shl i32 %list_capacity8619, 1
  %list_required_capacity8624 = add i32 %list_len8615, 1
  %list_new_capacity8626 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled8623, i32 %list_required_capacity8624)
  %list_value_bytes8627 = shl i32 %list_new_capacity8626, 3
  %list_tag_bytes8628 = shl i32 %list_new_capacity8626, 2
  %list_value_base_slot8630 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8602, i64 %159
  %list_tag_base_slot8632 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8606, i64 %159
  %old_list_values8633 = load ptr, ptr %list_value_base_slot8630, align 8
  %old_list_tags8634 = load ptr, ptr %list_tag_base_slot8632, align 8
  %new_list_values8635 = tail call ptr @realloc(ptr %old_list_values8633, i32 %list_value_bytes8627)
  %new_list_tags8636 = tail call ptr @realloc(ptr %old_list_tags8634, i32 %list_tag_bytes8628)
  store ptr %new_list_values8635, ptr %list_value_base_slot8630, align 8
  store ptr %new_list_tags8636, ptr %list_tag_base_slot8632, align 8
  store i32 %list_new_capacity8626, ptr %list_capacity_ptr8618, align 4
  br label %list_grow_after8622

list_grow_after8622:                              ; preds = %list_grow8621, %slice_loop_body8595
  %list_value_base_slot_base8638 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8639 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8638, i64 %159
  %list_value_base8640 = load ptr, ptr %list_value_base_slot8639, align 8
  %161 = sext i32 %list_len8615 to i64
  %list_value_ptr8641 = getelementptr inbounds double, ptr %list_value_base8640, i64 %161
  %list_tag_base_slot_base8642 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8643 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8642, i64 %159
  %list_tag_base8644 = load ptr, ptr %list_tag_base_slot8643, align 8
  %list_tag_ptr8645 = getelementptr inbounds i32, ptr %list_tag_base8644, i64 %161
  store double %list_value8610, ptr %list_value_ptr8641, align 8
  store i32 %list_tag8611, ptr %list_tag_ptr8645, align 4
  %list_len_inc8646 = add i32 %list_len8615, 1
  store i32 %list_len_inc8646, ptr %list_length_ptr8614, align 4
  br label %slice_loop_after8596

for654_yield:                                     ; preds = %for654_yield.lr.ph, %print_after8922
  %iter_next88691129011294 = phi double [ 0.000000e+00, %for654_yield.lr.ph ], [ %iter_next8869, %print_after8922 ]
  %iter_next8869 = fadd double %iter_next88691129011294, 1.000000e+00
  %list_iter_index8880 = fptoui double %iter_next88691129011294 to i32
  %list_value_base_slot_base8882 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8883 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8882, i64 %160
  %list_value_base8884 = load ptr, ptr %list_value_base_slot8883, align 8
  %162 = sext i32 %list_iter_index8880 to i64
  %list_value_ptr8885 = getelementptr inbounds double, ptr %list_value_base8884, i64 %162
  %list_tag_base_slot_base8886 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8887 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8886, i64 %160
  %list_tag_base8888 = load ptr, ptr %list_tag_base_slot8887, align 8
  %list_tag_ptr8889 = getelementptr inbounds i32, ptr %list_tag_base8888, i64 %162
  %list_value8890 = load double, ptr %list_value_ptr8885, align 8
  %list_tag8891 = load i32, ptr %list_tag_ptr8889, align 4
  switch i32 %list_tag8891, label %print_number8921 [
    i32 1, label %print_bool8916
    i32 5, label %print_list8918
    i32 7, label %print_tuple8919
    i32 6, label %print_dict8920
    i32 4, label %print_string8917
  ]

print_bool8916:                                   ; preds = %for654_yield
  %bool_true8932 = fcmp ueq double %list_value8890, 0.000000e+00
  br i1 %bool_true8932, label %print_false8934, label %print_true8933

print_string8917:                                 ; preds = %for654_yield
  %string_id8937 = fptoui double %list_value8890 to i32
  %string_ptrs_base8938 = load ptr, ptr @pyib_string_ptrs, align 8
  %163 = sext i32 %string_id8937 to i64
  %string_ptr_slot8939 = getelementptr inbounds ptr, ptr %string_ptrs_base8938, i64 %163
  %string_ptr8940 = load ptr, ptr %string_ptr_slot8939, align 8
  %puts10934 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr8940)
  br label %print_after8922

print_list8918:                                   ; preds = %for654_yield
  %putchar10940 = tail call i32 @putchar(i32 91)
  %list_len_id8943 = fptoui double %list_value8890 to i32
  %list_length_ptr_base8944 = load ptr, ptr @pyib_list_lengths, align 8
  %164 = sext i32 %list_len_id8943 to i64
  %list_length_ptr8945 = getelementptr inbounds i32, ptr %list_length_ptr_base8944, i64 %164
  %list_len8946 = load i32, ptr %list_length_ptr8945, align 4
  %print_list_keep_going895211287.not = icmp eq i32 %list_len8946, 0
  br i1 %print_list_keep_going895211287.not, label %print_list_after8950, label %print_list_value8956.peel

print_list_value8956.peel:                        ; preds = %print_list8918
  %list_value_base_slot_base8959.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8960.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8959.peel, i64 %164
  %list_value_base8961.peel = load ptr, ptr %list_value_base_slot8960.peel, align 8
  %list_value8967.peel = load double, ptr %list_value_base8961.peel, align 8
  %print_inline_number_call8969.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value8967.peel)
  %print_list_keep_going8952.peel.not = icmp eq i32 %list_len8946, 1
  br i1 %print_list_keep_going8952.peel.not, label %print_list_after8950, label %print_list_body8949

print_tuple8919:                                  ; preds = %for654_yield
  %putchar10936 = tail call i32 @putchar(i32 40)
  %list_len_id8974 = fptoui double %list_value8890 to i32
  %list_length_ptr_base8975 = load ptr, ptr @pyib_list_lengths, align 8
  %165 = sext i32 %list_len_id8974 to i64
  %list_length_ptr8976 = getelementptr inbounds i32, ptr %list_length_ptr_base8975, i64 %165
  %list_len8977 = load i32, ptr %list_length_ptr8976, align 4
  %cond11372 = icmp eq i32 %list_len8977, 0
  br i1 %cond11372, label %print_tuple_close9004, label %print_list_value8987.peel

print_list_value8987.peel:                        ; preds = %print_tuple8919
  %list_value_base_slot_base8990.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8991.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8990.peel, i64 %165
  %list_value_base8992.peel = load ptr, ptr %list_value_base_slot8991.peel, align 8
  %list_value8998.peel = load double, ptr %list_value_base8992.peel, align 8
  %print_inline_number_call9000.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value8998.peel)
  %cond11373 = icmp eq i32 %list_len8977, 1
  br i1 %cond11373, label %print_tuple_single_comma9003, label %print_list_body8980

print_dict8920:                                   ; preds = %for654_yield
  %putchar10935 = tail call i32 @putchar(i32 123)
  unreachable

print_number8921:                                 ; preds = %for654_yield
  %print_number_call9051 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value8890)
  br label %print_after8922

print_after8922:                                  ; preds = %print_number8921, %print_tuple_close9004, %print_list_after8950, %print_string8917, %print_false8934, %print_true8933
  %iter_has_next_pos8866 = fcmp olt double %iter_next8869, %list_iter_len_f648847
  br i1 %iter_has_next_pos8866, label %for654_yield, label %b670

print_true8933:                                   ; preds = %print_bool8916
  %puts10944 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after8922

print_false8934:                                  ; preds = %print_bool8916
  %puts10943 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after8922

print_list_body8949:                              ; preds = %print_list_value8956.peel, %print_list_body8949
  %storemerge1094111288 = phi i32 [ %print_list_next8971, %print_list_body8949 ], [ 1, %print_list_value8956.peel ]
  %print_list_comma_call8957 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base8959 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8960 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8959, i64 %164
  %list_value_base8961 = load ptr, ptr %list_value_base_slot8960, align 8
  %166 = sext i32 %storemerge1094111288 to i64
  %list_value_ptr8962 = getelementptr inbounds double, ptr %list_value_base8961, i64 %166
  %list_value8967 = load double, ptr %list_value_ptr8962, align 8
  %print_inline_number_call8969 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value8967)
  %print_list_next8971 = add nuw i32 %storemerge1094111288, 1
  %print_list_keep_going8952 = icmp ult i32 %print_list_next8971, %list_len8946
  br i1 %print_list_keep_going8952, label %print_list_body8949, label %print_list_after8950, !llvm.loop !29

print_list_after8950:                             ; preds = %print_list_body8949, %print_list_value8956.peel, %print_list8918
  %puts10942 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after8922

print_list_body8980:                              ; preds = %print_list_value8987.peel, %print_list_body8980
  %storemerge1093711285 = phi i32 [ %print_list_next9002, %print_list_body8980 ], [ 1, %print_list_value8987.peel ]
  %print_list_comma_call8988 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base8990 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8991 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8990, i64 %165
  %list_value_base8992 = load ptr, ptr %list_value_base_slot8991, align 8
  %167 = sext i32 %storemerge1093711285 to i64
  %list_value_ptr8993 = getelementptr inbounds double, ptr %list_value_base8992, i64 %167
  %list_value8998 = load double, ptr %list_value_ptr8993, align 8
  %print_inline_number_call9000 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value8998)
  %print_list_next9002 = add nuw i32 %storemerge1093711285, 1
  %print_list_keep_going8983 = icmp ult i32 %print_list_next9002, %list_len8977
  br i1 %print_list_keep_going8983, label %print_list_body8980, label %print_tuple_close9004, !llvm.loop !30

print_tuple_single_comma9003:                     ; preds = %print_list_value8987.peel
  %putchar10938 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close9004

print_tuple_close9004:                            ; preds = %print_list_body8980, %print_tuple8919, %print_tuple_single_comma9003
  %puts10939 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after8922

list_table_grow9147:                              ; preds = %b670
  %list_table_is_empty9149 = icmp eq i32 %list_table_capacity9145, 0
  %list_table_doubled9150 = shl i32 %list_table_capacity9145, 1
  %list_table_new_capacity9151 = select i1 %list_table_is_empty9149, i32 256, i32 %list_table_doubled9150
  %list_table_ptr_bytes9152 = shl i32 %list_table_new_capacity9151, 3
  %list_table_i32_bytes9153 = shl i32 %list_table_new_capacity9151, 2
  %list_table_old9154 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9155 = tail call ptr @realloc(ptr %list_table_old9154, i32 %list_table_ptr_bytes9152)
  store ptr %list_table_new9155, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9156 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9157 = tail call ptr @realloc(ptr %list_table_old9156, i32 %list_table_ptr_bytes9152)
  store ptr %list_table_new9157, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9158 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9159 = tail call ptr @realloc(ptr %list_table_old9158, i32 %list_table_i32_bytes9153)
  store ptr %list_table_new9159, ptr @pyib_list_lengths, align 8
  %list_table_old9160 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9161 = tail call ptr @realloc(ptr %list_table_old9160, i32 %list_table_i32_bytes9153)
  store ptr %list_table_new9161, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9151, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9148

list_table_grow_after9148:                        ; preds = %list_table_grow9147, %b670
  %list_length_ptr_base9162 = load ptr, ptr @pyib_list_lengths, align 8
  %168 = sext i32 %list_id9143 to i64
  %list_length_ptr9163 = getelementptr inbounds i32, ptr %list_length_ptr_base9162, i64 %168
  store i32 0, ptr %list_length_ptr9163, align 4
  %list_capacity_ptr_base9164 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9165 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9164, i64 %168
  store i32 8, ptr %list_capacity_ptr9165, align 4
  %list_values_alloc9166 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9167 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9168 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9169 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9168, i64 %168
  %list_tag_base_slot_base9170 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9171 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9170, i64 %168
  store ptr %list_values_alloc9166, ptr %list_value_base_slot9169, align 8
  store ptr %list_tags_alloc9167, ptr %list_tag_base_slot9171, align 8
  %list_length_ptr_base9252 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9253 = getelementptr inbounds i32, ptr %list_length_ptr_base9252, i64 %168
  %list_len9254 = load i32, ptr %list_length_ptr9253, align 4
  %len_f649255 = uitofp i32 %list_len9254 to double
  %print_number_call9401 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f649255)
  %list_length_ptr_base9461 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9462 = getelementptr inbounds i32, ptr %list_length_ptr_base9461, i64 %17
  %list_len9463 = load i32, ptr %list_length_ptr9462, align 4
  %clamped_end_hi9492 = tail call i32 @llvm.smin.i32(i32 %list_len9463, i32 30)
  %list_id9493 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9494 = add i32 %list_id9493, 1
  store i32 %next_list_id9494, ptr @pyib_next_list_id, align 4
  %list_table_capacity9495 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9496.not = icmp ult i32 %list_id9493, %list_table_capacity9495
  br i1 %list_table_needs_growth9496.not, label %list_table_grow_after9498, label %list_table_grow9497

list_table_grow9497:                              ; preds = %list_table_grow_after9148
  %list_table_is_empty9499 = icmp eq i32 %list_table_capacity9495, 0
  %list_table_doubled9500 = shl i32 %list_table_capacity9495, 1
  %list_table_new_capacity9501 = select i1 %list_table_is_empty9499, i32 256, i32 %list_table_doubled9500
  %list_table_ptr_bytes9502 = shl i32 %list_table_new_capacity9501, 3
  %list_table_i32_bytes9503 = shl i32 %list_table_new_capacity9501, 2
  %list_table_old9504 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9505 = tail call ptr @realloc(ptr %list_table_old9504, i32 %list_table_ptr_bytes9502)
  store ptr %list_table_new9505, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9506 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9507 = tail call ptr @realloc(ptr %list_table_old9506, i32 %list_table_ptr_bytes9502)
  store ptr %list_table_new9507, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9508 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9509 = tail call ptr @realloc(ptr %list_table_old9508, i32 %list_table_i32_bytes9503)
  store ptr %list_table_new9509, ptr @pyib_list_lengths, align 8
  %list_table_old9510 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9511 = tail call ptr @realloc(ptr %list_table_old9510, i32 %list_table_i32_bytes9503)
  store ptr %list_table_new9511, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9501, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9498

list_table_grow_after9498:                        ; preds = %list_table_grow9497, %list_table_grow_after9148
  %list_length_ptr_base9512 = load ptr, ptr @pyib_list_lengths, align 8
  %169 = sext i32 %list_id9493 to i64
  %list_length_ptr9513 = getelementptr inbounds i32, ptr %list_length_ptr_base9512, i64 %169
  store i32 0, ptr %list_length_ptr9513, align 4
  %list_capacity_ptr_base9514 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9515 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9514, i64 %169
  store i32 8, ptr %list_capacity_ptr9515, align 4
  %list_values_alloc9516 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9517 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9518 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9519 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9518, i64 %169
  %list_tag_base_slot_base9520 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9521 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9520, i64 %169
  store ptr %list_values_alloc9516, ptr %list_value_base_slot9519, align 8
  store ptr %list_tags_alloc9517, ptr %list_tag_base_slot9521, align 8
  %slice_in_range_pos952911297 = icmp sgt i32 %list_len9463, 20
  br i1 %slice_in_range_pos952911297, label %slice_loop_body9526, label %slice_loop_after9527

slice_loop_body9526:                              ; preds = %list_table_grow_after9498, %list_grow_after9553
  %storemerge1091911298 = phi i32 [ %slice_next9578, %list_grow_after9553 ], [ 20, %list_table_grow_after9498 ]
  %list_value_base_slot_base9533 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9534 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9533, i64 %17
  %list_value_base9535 = load ptr, ptr %list_value_base_slot9534, align 8
  %170 = zext nneg i32 %storemerge1091911298 to i64
  %list_value_ptr9536 = getelementptr inbounds nuw double, ptr %list_value_base9535, i64 %170
  %list_tag_base_slot_base9537 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9538 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9537, i64 %17
  %list_tag_base9539 = load ptr, ptr %list_tag_base_slot9538, align 8
  %list_tag_ptr9540 = getelementptr inbounds nuw i32, ptr %list_tag_base9539, i64 %170
  %list_value9541 = load double, ptr %list_value_ptr9536, align 8
  %list_tag9542 = load i32, ptr %list_tag_ptr9540, align 4
  %list_length_ptr_base9544 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9545 = getelementptr inbounds i32, ptr %list_length_ptr_base9544, i64 %169
  %list_len9546 = load i32, ptr %list_length_ptr9545, align 4
  %list_capacity_ptr_base9548 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9549 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9548, i64 %169
  %list_capacity9550 = load i32, ptr %list_capacity_ptr9549, align 4
  %list_needs_growth9551.not = icmp ult i32 %list_len9546, %list_capacity9550
  br i1 %list_needs_growth9551.not, label %list_grow_after9553, label %list_grow9552

slice_loop_after9527:                             ; preds = %list_grow_after9553, %list_table_grow_after9498
  %list_length_ptr_base9602 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9603 = getelementptr inbounds i32, ptr %list_length_ptr_base9602, i64 %169
  %list_len9604 = load i32, ptr %list_length_ptr9603, align 4
  %len_f649605 = uitofp i32 %list_len9604 to double
  %print_number_call9751 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f649605)
  %list_length_ptr_base9811 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9812 = getelementptr inbounds i32, ptr %list_length_ptr_base9811, i64 %17
  %list_len9813 = load i32, ptr %list_length_ptr9812, align 4
  %clamped_end_hi9842 = tail call i32 @llvm.smin.i32(i32 %list_len9813, i32 20)
  %list_id9843 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9844 = add i32 %list_id9843, 1
  store i32 %next_list_id9844, ptr @pyib_next_list_id, align 4
  %list_table_capacity9845 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9846.not = icmp ult i32 %list_id9843, %list_table_capacity9845
  br i1 %list_table_needs_growth9846.not, label %list_table_grow_after9848, label %list_table_grow9847

list_grow9552:                                    ; preds = %slice_loop_body9526
  %list_capacity_doubled9554 = shl i32 %list_capacity9550, 1
  %list_required_capacity9555 = add i32 %list_len9546, 1
  %list_new_capacity9557 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled9554, i32 %list_required_capacity9555)
  %list_value_bytes9558 = shl i32 %list_new_capacity9557, 3
  %list_tag_bytes9559 = shl i32 %list_new_capacity9557, 2
  %list_value_base_slot9561 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9533, i64 %169
  %list_tag_base_slot9563 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9537, i64 %169
  %old_list_values9564 = load ptr, ptr %list_value_base_slot9561, align 8
  %old_list_tags9565 = load ptr, ptr %list_tag_base_slot9563, align 8
  %new_list_values9566 = tail call ptr @realloc(ptr %old_list_values9564, i32 %list_value_bytes9558)
  %new_list_tags9567 = tail call ptr @realloc(ptr %old_list_tags9565, i32 %list_tag_bytes9559)
  store ptr %new_list_values9566, ptr %list_value_base_slot9561, align 8
  store ptr %new_list_tags9567, ptr %list_tag_base_slot9563, align 8
  store i32 %list_new_capacity9557, ptr %list_capacity_ptr9549, align 4
  br label %list_grow_after9553

list_grow_after9553:                              ; preds = %list_grow9552, %slice_loop_body9526
  %list_value_base_slot_base9569 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9570 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9569, i64 %169
  %list_value_base9571 = load ptr, ptr %list_value_base_slot9570, align 8
  %171 = sext i32 %list_len9546 to i64
  %list_value_ptr9572 = getelementptr inbounds double, ptr %list_value_base9571, i64 %171
  %list_tag_base_slot_base9573 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9574 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9573, i64 %169
  %list_tag_base9575 = load ptr, ptr %list_tag_base_slot9574, align 8
  %list_tag_ptr9576 = getelementptr inbounds i32, ptr %list_tag_base9575, i64 %171
  store double %list_value9541, ptr %list_value_ptr9572, align 8
  store i32 %list_tag9542, ptr %list_tag_ptr9576, align 4
  %list_len_inc9577 = add i32 %list_len9546, 1
  store i32 %list_len_inc9577, ptr %list_length_ptr9545, align 4
  %slice_next9578 = add nuw nsw i32 %storemerge1091911298, 1
  %slice_in_range_pos9529 = icmp slt i32 %slice_next9578, %clamped_end_hi9492
  br i1 %slice_in_range_pos9529, label %slice_loop_body9526, label %slice_loop_after9527

list_table_grow9847:                              ; preds = %slice_loop_after9527
  %list_table_is_empty9849 = icmp eq i32 %list_table_capacity9845, 0
  %list_table_doubled9850 = shl i32 %list_table_capacity9845, 1
  %list_table_new_capacity9851 = select i1 %list_table_is_empty9849, i32 256, i32 %list_table_doubled9850
  %list_table_ptr_bytes9852 = shl i32 %list_table_new_capacity9851, 3
  %list_table_i32_bytes9853 = shl i32 %list_table_new_capacity9851, 2
  %list_table_old9854 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9855 = tail call ptr @realloc(ptr %list_table_old9854, i32 %list_table_ptr_bytes9852)
  store ptr %list_table_new9855, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9856 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9857 = tail call ptr @realloc(ptr %list_table_old9856, i32 %list_table_ptr_bytes9852)
  store ptr %list_table_new9857, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9858 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9859 = tail call ptr @realloc(ptr %list_table_old9858, i32 %list_table_i32_bytes9853)
  store ptr %list_table_new9859, ptr @pyib_list_lengths, align 8
  %list_table_old9860 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9861 = tail call ptr @realloc(ptr %list_table_old9860, i32 %list_table_i32_bytes9853)
  store ptr %list_table_new9861, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9851, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9848

list_table_grow_after9848:                        ; preds = %list_table_grow9847, %slice_loop_after9527
  %list_length_ptr_base9862 = load ptr, ptr @pyib_list_lengths, align 8
  %172 = sext i32 %list_id9843 to i64
  %list_length_ptr9863 = getelementptr inbounds i32, ptr %list_length_ptr_base9862, i64 %172
  store i32 0, ptr %list_length_ptr9863, align 4
  %list_capacity_ptr_base9864 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9865 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9864, i64 %172
  store i32 8, ptr %list_capacity_ptr9865, align 4
  %list_values_alloc9866 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9867 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9868 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9869 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9868, i64 %172
  %list_tag_base_slot_base9870 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9871 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9870, i64 %172
  store ptr %list_values_alloc9866, ptr %list_value_base_slot9869, align 8
  store ptr %list_tags_alloc9867, ptr %list_tag_base_slot9871, align 8
  %slice_in_range_pos987911299 = icmp sgt i32 %list_len9813, 5
  br i1 %slice_in_range_pos987911299, label %slice_loop_body9876, label %slice_loop_after9877

slice_loop_body9876:                              ; preds = %list_table_grow_after9848, %list_grow_after9903
  %storemerge1092011300 = phi i32 [ %slice_next9928, %list_grow_after9903 ], [ 5, %list_table_grow_after9848 ]
  %list_value_base_slot_base9883 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9884 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9883, i64 %17
  %list_value_base9885 = load ptr, ptr %list_value_base_slot9884, align 8
  %173 = zext nneg i32 %storemerge1092011300 to i64
  %list_value_ptr9886 = getelementptr inbounds nuw double, ptr %list_value_base9885, i64 %173
  %list_tag_base_slot_base9887 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9888 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9887, i64 %17
  %list_tag_base9889 = load ptr, ptr %list_tag_base_slot9888, align 8
  %list_tag_ptr9890 = getelementptr inbounds nuw i32, ptr %list_tag_base9889, i64 %173
  %list_value9891 = load double, ptr %list_value_ptr9886, align 8
  %list_tag9892 = load i32, ptr %list_tag_ptr9890, align 4
  %list_length_ptr_base9894 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9895 = getelementptr inbounds i32, ptr %list_length_ptr_base9894, i64 %172
  %list_len9896 = load i32, ptr %list_length_ptr9895, align 4
  %list_capacity_ptr_base9898 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9899 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9898, i64 %172
  %list_capacity9900 = load i32, ptr %list_capacity_ptr9899, align 4
  %list_needs_growth9901.not = icmp ult i32 %list_len9896, %list_capacity9900
  br i1 %list_needs_growth9901.not, label %list_grow_after9903, label %list_grow9902

slice_loop_after9877:                             ; preds = %list_grow_after9903, %list_table_grow_after9848
  %list_length_ptr_base9952 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9953 = getelementptr inbounds i32, ptr %list_length_ptr_base9952, i64 %172
  %list_len9954 = load i32, ptr %list_length_ptr9953, align 4
  %len_f649955 = uitofp i32 %list_len9954 to double
  %print_number_call10101 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %len_f649955)
  %list_length_ptr_base10125 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr10126 = getelementptr inbounds i32, ptr %list_length_ptr_base10125, i64 %172
  %list_len10127 = load i32, ptr %list_length_ptr10126, align 4
  %list_iter_len_f6410128 = uitofp i32 %list_len10127 to double
  %iter_has_next_pos1014711308.not = icmp eq i32 %list_len10127, 0
  br i1 %iter_has_next_pos1014711308.not, label %b762, label %for746_yield.lr.ph

for746_yield.lr.ph:                               ; preds = %slice_loop_after9877
  %174 = sext i32 %list_id9843 to i64
  br label %for746_yield

list_grow9902:                                    ; preds = %slice_loop_body9876
  %list_capacity_doubled9904 = shl i32 %list_capacity9900, 1
  %list_required_capacity9905 = add i32 %list_len9896, 1
  %list_new_capacity9907 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled9904, i32 %list_required_capacity9905)
  %list_value_bytes9908 = shl i32 %list_new_capacity9907, 3
  %list_tag_bytes9909 = shl i32 %list_new_capacity9907, 2
  %list_value_base_slot9911 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9883, i64 %172
  %list_tag_base_slot9913 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9887, i64 %172
  %old_list_values9914 = load ptr, ptr %list_value_base_slot9911, align 8
  %old_list_tags9915 = load ptr, ptr %list_tag_base_slot9913, align 8
  %new_list_values9916 = tail call ptr @realloc(ptr %old_list_values9914, i32 %list_value_bytes9908)
  %new_list_tags9917 = tail call ptr @realloc(ptr %old_list_tags9915, i32 %list_tag_bytes9909)
  store ptr %new_list_values9916, ptr %list_value_base_slot9911, align 8
  store ptr %new_list_tags9917, ptr %list_tag_base_slot9913, align 8
  store i32 %list_new_capacity9907, ptr %list_capacity_ptr9899, align 4
  br label %list_grow_after9903

list_grow_after9903:                              ; preds = %list_grow9902, %slice_loop_body9876
  %list_value_base_slot_base9919 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9920 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9919, i64 %172
  %list_value_base9921 = load ptr, ptr %list_value_base_slot9920, align 8
  %175 = sext i32 %list_len9896 to i64
  %list_value_ptr9922 = getelementptr inbounds double, ptr %list_value_base9921, i64 %175
  %list_tag_base_slot_base9923 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9924 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9923, i64 %172
  %list_tag_base9925 = load ptr, ptr %list_tag_base_slot9924, align 8
  %list_tag_ptr9926 = getelementptr inbounds i32, ptr %list_tag_base9925, i64 %175
  store double %list_value9891, ptr %list_value_ptr9922, align 8
  store i32 %list_tag9892, ptr %list_tag_ptr9926, align 4
  %list_len_inc9927 = add i32 %list_len9896, 1
  store i32 %list_len_inc9927, ptr %list_length_ptr9895, align 4
  %slice_next9928 = add nuw nsw i32 %storemerge1092011300, 1
  %slice_in_range_pos9879 = icmp slt i32 %slice_next9928, %clamped_end_hi9842
  br i1 %slice_in_range_pos9879, label %slice_loop_body9876, label %slice_loop_after9877

for746_yield:                                     ; preds = %for746_yield.lr.ph, %print_after10203
  %iter_next101501130711311 = phi double [ 0.000000e+00, %for746_yield.lr.ph ], [ %iter_next10150, %print_after10203 ]
  %iter_next10150 = fadd double %iter_next101501130711311, 1.000000e+00
  %list_iter_index10161 = fptoui double %iter_next101501130711311 to i32
  %list_value_base_slot_base10163 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10164 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10163, i64 %174
  %list_value_base10165 = load ptr, ptr %list_value_base_slot10164, align 8
  %176 = sext i32 %list_iter_index10161 to i64
  %list_value_ptr10166 = getelementptr inbounds double, ptr %list_value_base10165, i64 %176
  %list_tag_base_slot_base10167 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot10168 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base10167, i64 %174
  %list_tag_base10169 = load ptr, ptr %list_tag_base_slot10168, align 8
  %list_tag_ptr10170 = getelementptr inbounds i32, ptr %list_tag_base10169, i64 %176
  %list_value10171 = load double, ptr %list_value_ptr10166, align 8
  %list_tag10172 = load i32, ptr %list_tag_ptr10170, align 4
  switch i32 %list_tag10172, label %print_number10202 [
    i32 1, label %print_bool10197
    i32 5, label %print_list10199
    i32 7, label %print_tuple10200
    i32 6, label %print_dict10201
    i32 4, label %print_string10198
  ]

print_bool10197:                                  ; preds = %for746_yield
  %bool_true10213 = fcmp ueq double %list_value10171, 0.000000e+00
  br i1 %bool_true10213, label %print_false10215, label %print_true10214

print_string10198:                                ; preds = %for746_yield
  %string_id10218 = fptoui double %list_value10171 to i32
  %string_ptrs_base10219 = load ptr, ptr @pyib_string_ptrs, align 8
  %177 = sext i32 %string_id10218 to i64
  %string_ptr_slot10220 = getelementptr inbounds ptr, ptr %string_ptrs_base10219, i64 %177
  %string_ptr10221 = load ptr, ptr %string_ptr_slot10220, align 8
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr10221)
  br label %print_after10203

print_list10199:                                  ; preds = %for746_yield
  %putchar10927 = tail call i32 @putchar(i32 91)
  %list_len_id10224 = fptoui double %list_value10171 to i32
  %list_length_ptr_base10225 = load ptr, ptr @pyib_list_lengths, align 8
  %178 = sext i32 %list_len_id10224 to i64
  %list_length_ptr10226 = getelementptr inbounds i32, ptr %list_length_ptr_base10225, i64 %178
  %list_len10227 = load i32, ptr %list_length_ptr10226, align 4
  %print_list_keep_going1023311304.not = icmp eq i32 %list_len10227, 0
  br i1 %print_list_keep_going1023311304.not, label %print_list_after10231, label %print_list_value10237.peel

print_list_value10237.peel:                       ; preds = %print_list10199
  %list_value_base_slot_base10240.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10241.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base10240.peel, i64 %178
  %list_value_base10242.peel = load ptr, ptr %list_value_base_slot10241.peel, align 8
  %list_value10248.peel = load double, ptr %list_value_base10242.peel, align 8
  %print_inline_number_call10250.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value10248.peel)
  %print_list_keep_going10233.peel.not = icmp eq i32 %list_len10227, 1
  br i1 %print_list_keep_going10233.peel.not, label %print_list_after10231, label %print_list_body10230

print_tuple10200:                                 ; preds = %for746_yield
  %putchar10923 = tail call i32 @putchar(i32 40)
  %list_len_id10255 = fptoui double %list_value10171 to i32
  %list_length_ptr_base10256 = load ptr, ptr @pyib_list_lengths, align 8
  %179 = sext i32 %list_len_id10255 to i64
  %list_length_ptr10257 = getelementptr inbounds i32, ptr %list_length_ptr_base10256, i64 %179
  %list_len10258 = load i32, ptr %list_length_ptr10257, align 4
  %cond11374 = icmp eq i32 %list_len10258, 0
  br i1 %cond11374, label %print_tuple_close10285, label %print_list_value10268.peel

print_list_value10268.peel:                       ; preds = %print_tuple10200
  %list_value_base_slot_base10271.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10272.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base10271.peel, i64 %179
  %list_value_base10273.peel = load ptr, ptr %list_value_base_slot10272.peel, align 8
  %list_value10279.peel = load double, ptr %list_value_base10273.peel, align 8
  %print_inline_number_call10281.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value10279.peel)
  %cond11375 = icmp eq i32 %list_len10258, 1
  br i1 %cond11375, label %print_tuple_single_comma10284, label %print_list_body10261

print_dict10201:                                  ; preds = %for746_yield
  %putchar = tail call i32 @putchar(i32 123)
  unreachable

print_number10202:                                ; preds = %for746_yield
  %print_number_call10332 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.633, double %list_value10171)
  br label %print_after10203

print_after10203:                                 ; preds = %print_number10202, %print_tuple_close10285, %print_list_after10231, %print_string10198, %print_false10215, %print_true10214
  %iter_has_next_pos10147 = fcmp olt double %iter_next10150, %list_iter_len_f6410128
  br i1 %iter_has_next_pos10147, label %for746_yield, label %b762

print_true10214:                                  ; preds = %print_bool10197
  %puts10931 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.696)
  br label %print_after10203

print_false10215:                                 ; preds = %print_bool10197
  %puts10930 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.695)
  br label %print_after10203

print_list_body10230:                             ; preds = %print_list_value10237.peel, %print_list_body10230
  %storemerge1092811305 = phi i32 [ %print_list_next10252, %print_list_body10230 ], [ 1, %print_list_value10237.peel ]
  %print_list_comma_call10238 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base10240 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10241 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10240, i64 %178
  %list_value_base10242 = load ptr, ptr %list_value_base_slot10241, align 8
  %180 = sext i32 %storemerge1092811305 to i64
  %list_value_ptr10243 = getelementptr inbounds double, ptr %list_value_base10242, i64 %180
  %list_value10248 = load double, ptr %list_value_ptr10243, align 8
  %print_inline_number_call10250 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value10248)
  %print_list_next10252 = add nuw i32 %storemerge1092811305, 1
  %print_list_keep_going10233 = icmp ult i32 %print_list_next10252, %list_len10227
  br i1 %print_list_keep_going10233, label %print_list_body10230, label %print_list_after10231, !llvm.loop !31

print_list_after10231:                            ; preds = %print_list_body10230, %print_list_value10237.peel, %print_list10199
  %puts10929 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.694)
  br label %print_after10203

print_list_body10261:                             ; preds = %print_list_value10268.peel, %print_list_body10261
  %storemerge1092411302 = phi i32 [ %print_list_next10283, %print_list_body10261 ], [ 1, %print_list_value10268.peel ]
  %print_list_comma_call10269 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.623)
  %list_value_base_slot_base10271 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10272 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10271, i64 %179
  %list_value_base10273 = load ptr, ptr %list_value_base_slot10272, align 8
  %181 = sext i32 %storemerge1092411302 to i64
  %list_value_ptr10274 = getelementptr inbounds double, ptr %list_value_base10273, i64 %181
  %list_value10279 = load double, ptr %list_value_ptr10274, align 8
  %print_inline_number_call10281 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.624, double %list_value10279)
  %print_list_next10283 = add nuw i32 %storemerge1092411302, 1
  %print_list_keep_going10264 = icmp ult i32 %print_list_next10283, %list_len10258
  br i1 %print_list_keep_going10264, label %print_list_body10261, label %print_tuple_close10285, !llvm.loop !32

print_tuple_single_comma10284:                    ; preds = %print_list_value10268.peel
  %putchar10925 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close10285

print_tuple_close10285:                           ; preds = %print_list_body10261, %print_tuple10200, %print_tuple_single_comma10284
  %puts10926 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.693)
  br label %print_after10203
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 16)
  %string_lengths_alloc = tail call ptr @malloc(i32 8)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str.696, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str.695, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 5, ptr %string_init_len_slot2, align 4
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
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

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
