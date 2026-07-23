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
@list_comma.655 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.656 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.666 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.741 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.742 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.743 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.744 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.745 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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

b102:                                             ; preds = %print_after719, %slice_loop_after
  %list_length_ptr_base911 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr912 = getelementptr inbounds i32, ptr %list_length_ptr_base911, i64 %17
  %list_len913 = load i32, ptr %list_length_ptr912, align 4
  %list_id943 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id944 = add i32 %list_id943, 1
  store i32 %next_list_id944, ptr @pyib_next_list_id, align 4
  %list_table_capacity945 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth946.not = icmp ult i32 %list_id943, %list_table_capacity945
  br i1 %list_table_needs_growth946.not, label %list_table_grow_after948, label %list_table_grow947

b194:                                             ; preds = %print_after1308, %slice_loop_after977
  %list_length_ptr_base1500 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1501 = getelementptr inbounds i32, ptr %list_length_ptr_base1500, i64 %17
  %list_len1502 = load i32, ptr %list_length_ptr1501, align 4
  %clamped_end_hi1531 = tail call i32 @llvm.smin.i32(i32 %list_len1502, i32 6)
  %list_id1532 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1533 = add i32 %list_id1532, 1
  store i32 %next_list_id1533, ptr @pyib_next_list_id, align 4
  %list_table_capacity1534 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1535.not = icmp ult i32 %list_id1532, %list_table_capacity1534
  br i1 %list_table_needs_growth1535.not, label %list_table_grow_after1537, label %list_table_grow1536

b286:                                             ; preds = %print_after1897, %slice_loop_after1566
  %list_length_ptr_base2089 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2090 = getelementptr inbounds i32, ptr %list_length_ptr_base2089, i64 %17
  %list_len2091 = load i32, ptr %list_length_ptr2090, align 4
  %clamped_end_hi2120 = tail call i32 @llvm.smin.i32(i32 %list_len2091, i32 7)
  %list_id2121 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2122 = add i32 %list_id2121, 1
  store i32 %next_list_id2122, ptr @pyib_next_list_id, align 4
  %list_table_capacity2123 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2124.not = icmp ult i32 %list_id2121, %list_table_capacity2123
  br i1 %list_table_needs_growth2124.not, label %list_table_grow_after2126, label %list_table_grow2125

b378:                                             ; preds = %print_after2486, %slice_loop_after2155
  %list_length_ptr_base2688 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2689 = getelementptr inbounds i32, ptr %list_length_ptr_base2688, i64 %17
  %list_len2690 = load i32, ptr %list_length_ptr2689, align 4
  %clamped_end_hi2719 = tail call i32 @llvm.smin.i32(i32 %list_len2690, i32 9)
  %list_id2720 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2721 = add i32 %list_id2720, 1
  store i32 %next_list_id2721, ptr @pyib_next_list_id, align 4
  %list_table_capacity2722 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2723.not = icmp ult i32 %list_id2720, %list_table_capacity2722
  br i1 %list_table_needs_growth2723.not, label %list_table_grow_after2725, label %list_table_grow2724

b472:                                             ; preds = %print_after3085, %slice_loop_after2754
  %list_length_ptr_base3287 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3288 = getelementptr inbounds i32, ptr %list_length_ptr_base3287, i64 %17
  %list_len3289 = load i32, ptr %list_length_ptr3288, align 4
  %list_id3319 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3320 = add i32 %list_id3319, 1
  store i32 %next_list_id3320, ptr @pyib_next_list_id, align 4
  %list_table_capacity3321 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3322.not = icmp ult i32 %list_id3319, %list_table_capacity3321
  br i1 %list_table_needs_growth3322.not, label %list_table_grow_after3324, label %list_table_grow3323

b566:                                             ; preds = %print_after3684, %slice_loop_after3353
  %list_length_ptr_base3886 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3887 = getelementptr inbounds i32, ptr %list_length_ptr_base3886, i64 %17
  %list_len3888 = load i32, ptr %list_length_ptr3887, align 4
  %len_f643889 = uitofp i32 %list_len3888 to double
  %default_start_sub3893 = fadd double %len_f643889, -1.000000e+00
  %start_negative3897 = fcmp olt double %default_start_sub3893, 0.000000e+00
  %start_plus_len3898 = select i1 %start_negative3897, double %len_f643889, double -0.000000e+00
  %adjusted_start3899 = fadd double %default_start_sub3893, %start_plus_len3898
  %actual_start3900 = fptosi double %adjusted_start3899 to i32
  %clamped_start3902 = tail call i32 @llvm.smax.i32(i32 %actual_start3900, i32 0)
  %clamped_end_hi3917 = tail call i32 @llvm.smin.i32(i32 %list_len3888, i32 -1)
  %list_id3918 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3919 = add i32 %list_id3918, 1
  store i32 %next_list_id3919, ptr @pyib_next_list_id, align 4
  %list_table_capacity3920 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3921.not = icmp ult i32 %list_id3918, %list_table_capacity3920
  br i1 %list_table_needs_growth3921.not, label %list_table_grow_after3923, label %list_table_grow3922

b660:                                             ; preds = %print_after4283, %slice_loop_after3952
  %list_length_ptr_base4485 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4486 = getelementptr inbounds i32, ptr %list_length_ptr_base4485, i64 %17
  %list_len4487 = load i32, ptr %list_length_ptr4486, align 4
  %clamped_end_hi4516 = tail call i32 @llvm.smin.i32(i32 %list_len4487, i32 2)
  %list_id4517 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4518 = add i32 %list_id4517, 1
  store i32 %next_list_id4518, ptr @pyib_next_list_id, align 4
  %list_table_capacity4519 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4520.not = icmp ult i32 %list_id4517, %list_table_capacity4519
  br i1 %list_table_needs_growth4520.not, label %list_table_grow_after4522, label %list_table_grow4521

b754:                                             ; preds = %print_after4882, %slice_loop_after4551
  %list_length_ptr_base5084 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5085 = getelementptr inbounds i32, ptr %list_length_ptr_base5084, i64 %17
  %list_len5086 = load i32, ptr %list_length_ptr5085, align 4
  %clamped_end_hi5115 = tail call i32 @llvm.smin.i32(i32 %list_len5086, i32 -1)
  %list_id5116 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id5117 = add i32 %list_id5116, 1
  store i32 %next_list_id5117, ptr @pyib_next_list_id, align 4
  %list_table_capacity5118 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth5119.not = icmp ult i32 %list_id5116, %list_table_capacity5118
  br i1 %list_table_needs_growth5119.not, label %list_table_grow_after5121, label %list_table_grow5120

b848:                                             ; preds = %print_after5481, %slice_loop_after5150
  %list_length_ptr_base5683 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5684 = getelementptr inbounds i32, ptr %list_length_ptr_base5683, i64 %17
  %list_len5685 = load i32, ptr %list_length_ptr5684, align 4
  %len_f645686 = uitofp i32 %list_len5685 to double
  %default_start_sub5690 = fadd double %len_f645686, -1.000000e+00
  %start_negative5694 = fcmp olt double %default_start_sub5690, 0.000000e+00
  %start_plus_len5695 = select i1 %start_negative5694, double %len_f645686, double -0.000000e+00
  %adjusted_start5696 = fadd double %default_start_sub5690, %start_plus_len5695
  %actual_start5697 = fptosi double %adjusted_start5696 to i32
  %clamped_start5699 = tail call i32 @llvm.smax.i32(i32 %actual_start5697, i32 0)
  %clamped_end_hi5714 = tail call i32 @llvm.smin.i32(i32 %list_len5685, i32 4)
  %list_id5715 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id5716 = add i32 %list_id5715, 1
  store i32 %next_list_id5716, ptr @pyib_next_list_id, align 4
  %list_table_capacity5717 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth5718.not = icmp ult i32 %list_id5715, %list_table_capacity5717
  br i1 %list_table_needs_growth5718.not, label %list_table_grow_after5720, label %list_table_grow5719

b942:                                             ; preds = %print_after6080, %slice_loop_after5749
  %list_length_ptr_base6272 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6273 = getelementptr inbounds i32, ptr %list_length_ptr_base6272, i64 %17
  %list_len6274 = load i32, ptr %list_length_ptr6273, align 4
  %default_start_sub62792 = add i32 %list_len6274, -1
  %adjusted_start62851 = add i32 %list_len6274, -5
  %clamped_start6288 = tail call i32 @llvm.smax.i32(i32 %adjusted_start62851, i32 0)
  %0 = tail call i32 @llvm.smax.i32(i32 %default_start_sub62792, i32 0)
  %clamped_end_hi6303 = tail call i32 @llvm.smin.i32(i32 %0, i32 %list_len6274)
  %list_id6304 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id6305 = add i32 %list_id6304, 1
  store i32 %next_list_id6305, ptr @pyib_next_list_id, align 4
  %list_table_capacity6306 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth6307.not = icmp ult i32 %list_id6304, %list_table_capacity6306
  br i1 %list_table_needs_growth6307.not, label %list_table_grow_after6309, label %list_table_grow6308

b1034:                                            ; preds = %print_after6669, %slice_loop_after6338
  %list_length_ptr_base6861 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6862 = getelementptr inbounds i32, ptr %list_length_ptr_base6861, i64 %17
  %list_len6863 = load i32, ptr %list_length_ptr6862, align 4
  %adjusted_start68743 = add i32 %list_len6863, -3
  %clamped_start6877 = tail call i32 @llvm.smax.i32(i32 %adjusted_start68743, i32 0)
  %list_id6893 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id6894 = add i32 %list_id6893, 1
  store i32 %next_list_id6894, ptr @pyib_next_list_id, align 4
  %list_table_capacity6895 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth6896.not = icmp ult i32 %list_id6893, %list_table_capacity6895
  br i1 %list_table_needs_growth6896.not, label %list_table_grow_after6898, label %list_table_grow6897

b1126:                                            ; preds = %print_after7258, %slice_loop_after6927
  %list_length_ptr_base7450 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7451 = getelementptr inbounds i32, ptr %list_length_ptr_base7450, i64 %17
  %list_len7452 = load i32, ptr %list_length_ptr7451, align 4
  %adjusted_end74744 = add i32 %list_len7452, -4
  %1 = tail call i32 @llvm.smax.i32(i32 %adjusted_end74744, i32 0)
  %clamped_end_hi7481 = tail call i32 @llvm.smin.i32(i32 %1, i32 %list_len7452)
  %list_id7482 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id7483 = add i32 %list_id7482, 1
  store i32 %next_list_id7483, ptr @pyib_next_list_id, align 4
  %list_table_capacity7484 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth7485.not = icmp ult i32 %list_id7482, %list_table_capacity7484
  br i1 %list_table_needs_growth7485.not, label %list_table_grow_after7487, label %list_table_grow7486

b1218:                                            ; preds = %print_after7847, %slice_loop_after7516
  %list_length_ptr_base8049 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8050 = getelementptr inbounds i32, ptr %list_length_ptr_base8049, i64 %17
  %list_len8051 = load i32, ptr %list_length_ptr8050, align 4
  %adjusted_start80625 = add i32 %list_len8051, -2
  %clamped_start8065 = tail call i32 @llvm.smax.i32(i32 %adjusted_start80625, i32 0)
  %adjusted_end80736 = add i32 %list_len8051, -7
  %2 = tail call i32 @llvm.smax.i32(i32 %adjusted_end80736, i32 0)
  %clamped_end_hi8080 = tail call i32 @llvm.smin.i32(i32 %2, i32 %list_len8051)
  %list_id8081 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id8082 = add i32 %list_id8081, 1
  store i32 %next_list_id8082, ptr @pyib_next_list_id, align 4
  %list_table_capacity8083 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth8084.not = icmp ult i32 %list_id8081, %list_table_capacity8083
  br i1 %list_table_needs_growth8084.not, label %list_table_grow_after8086, label %list_table_grow8085

b1312:                                            ; preds = %print_after8446, %slice_loop_after8115
  %list_length_ptr_base8638 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8639 = getelementptr inbounds i32, ptr %list_length_ptr_base8638, i64 %17
  %list_len8640 = load i32, ptr %list_length_ptr8639, align 4
  %list_id8670 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id8671 = add i32 %list_id8670, 1
  store i32 %next_list_id8671, ptr @pyib_next_list_id, align 4
  %list_table_capacity8672 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth8673.not = icmp ult i32 %list_id8670, %list_table_capacity8672
  br i1 %list_table_needs_growth8673.not, label %list_table_grow_after8675, label %list_table_grow8674

b1404:                                            ; preds = %print_after9035, %slice_loop_after8704
  %list_id9259 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9260 = add i32 %list_id9259, 1
  store i32 %next_list_id9260, ptr @pyib_next_list_id, align 4
  %list_table_capacity9261 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9262.not = icmp ult i32 %list_id9259, %list_table_capacity9261
  br i1 %list_table_needs_growth9262.not, label %list_table_grow_after9264, label %list_table_grow9263

b1616:                                            ; preds = %print_after10332, %slice_loop_after10001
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
  %list_extend_keep_going11291.not = icmp eq i32 %list_len377, 0
  br i1 %list_extend_keep_going11291.not, label %list_extend_after, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after339
  %15 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after397
  %storemerge11292 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after397 ]
  %list_value_base_slot_base379 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot380 = getelementptr inbounds ptr, ptr %list_value_base_slot_base379, i64 %4
  %list_value_base381 = load ptr, ptr %list_value_base_slot380, align 8
  %16 = sext i32 %storemerge11292 to i64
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
  %list_extend_next = add nuw i32 %storemerge11292, 1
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
  %slice_in_range_pos11293 = icmp sgt i32 %list_len475, 0
  br i1 %slice_in_range_pos11293, label %slice_loop_body, label %slice_loop_after

slice_loop_body:                                  ; preds = %list_table_grow_after481, %list_grow_after526
  %storemerge1103511294 = phi i32 [ %slice_next, %list_grow_after526 ], [ 0, %list_table_grow_after481 ]
  %list_value_base_slot_base506 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot507 = getelementptr inbounds ptr, ptr %list_value_base_slot_base506, i64 %17
  %list_value_base508 = load ptr, ptr %list_value_base_slot507, align 8
  %20 = zext nneg i32 %storemerge1103511294 to i64
  %list_value_ptr509 = getelementptr inbounds double, ptr %list_value_base508, i64 %20
  %list_tag_base_slot_base510 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot511 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base510, i64 %17
  %list_tag_base512 = load ptr, ptr %list_tag_base_slot511, align 8
  %list_tag_ptr513 = getelementptr inbounds i32, ptr %list_tag_base512, i64 %20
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
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f64577)
  %list_length_ptr_base662 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr663 = getelementptr inbounds i32, ptr %list_length_ptr_base662, i64 %19
  %list_len664 = load i32, ptr %list_length_ptr663, align 4
  %list_iter_len_f64 = uitofp i32 %list_len664 to double
  %iter_has_next_pos11300.not = icmp eq i32 %list_len664, 0
  br i1 %iter_has_next_pos11300.not, label %b102, label %for74_yield.lr.ph

for74_yield.lr.ph:                                ; preds = %slice_loop_after
  %21 = sext i32 %list_id476 to i64
  br label %for74_yield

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
  %slice_next = add nuw nsw i32 %storemerge1103511294, 1
  %slice_in_range_pos = icmp slt i32 %slice_next, %list_len475
  br i1 %slice_in_range_pos, label %slice_loop_body, label %slice_loop_after

for74_yield:                                      ; preds = %for74_yield.lr.ph, %print_after719
  %iter_next1129911301 = phi double [ 0.000000e+00, %for74_yield.lr.ph ], [ %iter_next, %print_after719 ]
  %iter_next = fadd double %iter_next1129911301, 1.000000e+00
  %container_iter_index = fptoui double %iter_next1129911301 to i32
  %list_value_base_slot_base680 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot681 = getelementptr inbounds ptr, ptr %list_value_base_slot_base680, i64 %21
  %list_value_base682 = load ptr, ptr %list_value_base_slot681, align 8
  %23 = sext i32 %container_iter_index to i64
  %list_value_ptr683 = getelementptr inbounds double, ptr %list_value_base682, i64 %23
  %list_tag_base_slot_base684 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot685 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base684, i64 %21
  %list_tag_base686 = load ptr, ptr %list_tag_base_slot685, align 8
  %list_tag_ptr687 = getelementptr inbounds i32, ptr %list_tag_base686, i64 %23
  %list_value688 = load double, ptr %list_value_ptr683, align 8
  %list_tag689 = load i32, ptr %list_tag_ptr687, align 4
  switch i32 %list_tag689, label %print_number718 [
    i32 1, label %print_bool712
    i32 5, label %print_list714
    i32 7, label %print_tuple715
    i32 6, label %print_dict716
    i32 4, label %print_string713
    i32 10, label %print_none717
  ]

print_bool712:                                    ; preds = %for74_yield
  %bool_true731 = fcmp ueq double %list_value688, 0.000000e+00
  br i1 %bool_true731, label %print_false733, label %print_true732

print_string713:                                  ; preds = %for74_yield
  %string_id736 = fptoui double %list_value688 to i32
  %string_ptrs_base737 = load ptr, ptr @pyib_string_ptrs, align 8
  %24 = sext i32 %string_id736 to i64
  %string_ptr_slot738 = getelementptr inbounds ptr, ptr %string_ptrs_base737, i64 %24
  %string_ptr739 = load ptr, ptr %string_ptr_slot738, align 8
  %puts11264 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr739)
  br label %print_after719

print_list714:                                    ; preds = %for74_yield
  %putchar11270 = tail call i32 @putchar(i32 91)
  %list_len_id742 = fptoui double %list_value688 to i32
  %list_length_ptr_base743 = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_len_id742 to i64
  %list_length_ptr744 = getelementptr inbounds i32, ptr %list_length_ptr_base743, i64 %25
  %list_len745 = load i32, ptr %list_length_ptr744, align 4
  %print_list_keep_going75111297.not = icmp eq i32 %list_len745, 0
  br i1 %print_list_keep_going75111297.not, label %print_list_after749, label %print_list_value755.peel

print_list_value755.peel:                         ; preds = %print_list714
  %list_value_base_slot_base758.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot759.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base758.peel, i64 %25
  %list_value_base760.peel = load ptr, ptr %list_value_base_slot759.peel, align 8
  %list_value766.peel = load double, ptr %list_value_base760.peel, align 8
  %print_inline_number_call768.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value766.peel)
  %print_list_keep_going751.peel.not = icmp eq i32 %list_len745, 1
  br i1 %print_list_keep_going751.peel.not, label %print_list_after749, label %print_list_body748

print_tuple715:                                   ; preds = %for74_yield
  %putchar11266 = tail call i32 @putchar(i32 40)
  %list_len_id773 = fptoui double %list_value688 to i32
  %list_length_ptr_base774 = load ptr, ptr @pyib_list_lengths, align 8
  %26 = sext i32 %list_len_id773 to i64
  %list_length_ptr775 = getelementptr inbounds i32, ptr %list_length_ptr_base774, i64 %26
  %list_len776 = load i32, ptr %list_length_ptr775, align 4
  %cond = icmp eq i32 %list_len776, 0
  br i1 %cond, label %print_tuple_close803, label %print_list_value786.peel

print_list_value786.peel:                         ; preds = %print_tuple715
  %list_value_base_slot_base789.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot790.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base789.peel, i64 %26
  %list_value_base791.peel = load ptr, ptr %list_value_base_slot790.peel, align 8
  %list_value797.peel = load double, ptr %list_value_base791.peel, align 8
  %print_inline_number_call799.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value797.peel)
  %cond11493 = icmp eq i32 %list_len776, 1
  br i1 %cond11493, label %print_tuple_single_comma802, label %print_list_body779

print_dict716:                                    ; preds = %for74_yield
  %putchar11265 = tail call i32 @putchar(i32 123)
  unreachable

print_none717:                                    ; preds = %for74_yield
  %puts11263 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after719

print_number718:                                  ; preds = %for74_yield
  %print_number_call851 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value688)
  br label %print_after719

print_after719:                                   ; preds = %print_number718, %print_none717, %print_tuple_close803, %print_list_after749, %print_string713, %print_false733, %print_true732
  %iter_has_next_pos = fcmp olt double %iter_next, %list_iter_len_f64
  br i1 %iter_has_next_pos, label %for74_yield, label %b102

print_true732:                                    ; preds = %print_bool712
  %puts11274 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after719

print_false733:                                   ; preds = %print_bool712
  %puts11273 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after719

print_list_body748:                               ; preds = %print_list_value755.peel, %print_list_body748
  %storemerge1127111298 = phi i32 [ %print_list_next770, %print_list_body748 ], [ 1, %print_list_value755.peel ]
  %print_list_comma_call756 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base758 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot759 = getelementptr inbounds ptr, ptr %list_value_base_slot_base758, i64 %25
  %list_value_base760 = load ptr, ptr %list_value_base_slot759, align 8
  %27 = sext i32 %storemerge1127111298 to i64
  %list_value_ptr761 = getelementptr inbounds double, ptr %list_value_base760, i64 %27
  %list_value766 = load double, ptr %list_value_ptr761, align 8
  %print_inline_number_call768 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value766)
  %print_list_next770 = add nuw i32 %storemerge1127111298, 1
  %print_list_keep_going751 = icmp ult i32 %print_list_next770, %list_len745
  br i1 %print_list_keep_going751, label %print_list_body748, label %print_list_after749, !llvm.loop !0

print_list_after749:                              ; preds = %print_list_body748, %print_list_value755.peel, %print_list714
  %puts11272 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after719

print_list_body779:                               ; preds = %print_list_value786.peel, %print_list_body779
  %storemerge1126711296 = phi i32 [ %print_list_next801, %print_list_body779 ], [ 1, %print_list_value786.peel ]
  %print_list_comma_call787 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base789 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot790 = getelementptr inbounds ptr, ptr %list_value_base_slot_base789, i64 %26
  %list_value_base791 = load ptr, ptr %list_value_base_slot790, align 8
  %28 = sext i32 %storemerge1126711296 to i64
  %list_value_ptr792 = getelementptr inbounds double, ptr %list_value_base791, i64 %28
  %list_value797 = load double, ptr %list_value_ptr792, align 8
  %print_inline_number_call799 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value797)
  %print_list_next801 = add nuw i32 %storemerge1126711296, 1
  %print_list_keep_going782 = icmp ult i32 %print_list_next801, %list_len776
  br i1 %print_list_keep_going782, label %print_list_body779, label %print_tuple_close803, !llvm.loop !2

print_tuple_single_comma802:                      ; preds = %print_list_value786.peel
  %putchar11268 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close803

print_tuple_close803:                             ; preds = %print_list_body779, %print_tuple715, %print_tuple_single_comma802
  %puts11269 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after719

list_table_grow947:                               ; preds = %b102
  %list_table_is_empty949 = icmp eq i32 %list_table_capacity945, 0
  %list_table_doubled950 = shl i32 %list_table_capacity945, 1
  %list_table_new_capacity951 = select i1 %list_table_is_empty949, i32 256, i32 %list_table_doubled950
  %list_table_ptr_bytes952 = shl i32 %list_table_new_capacity951, 3
  %list_table_i32_bytes953 = shl i32 %list_table_new_capacity951, 2
  %list_table_old954 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new955 = tail call ptr @realloc(ptr %list_table_old954, i32 %list_table_ptr_bytes952)
  store ptr %list_table_new955, ptr @pyib_list_value_ptrs, align 8
  %list_table_old956 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new957 = tail call ptr @realloc(ptr %list_table_old956, i32 %list_table_ptr_bytes952)
  store ptr %list_table_new957, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old958 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new959 = tail call ptr @realloc(ptr %list_table_old958, i32 %list_table_i32_bytes953)
  store ptr %list_table_new959, ptr @pyib_list_lengths, align 8
  %list_table_old960 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new961 = tail call ptr @realloc(ptr %list_table_old960, i32 %list_table_i32_bytes953)
  store ptr %list_table_new961, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity951, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after948

list_table_grow_after948:                         ; preds = %list_table_grow947, %b102
  %list_length_ptr_base962 = load ptr, ptr @pyib_list_lengths, align 8
  %29 = sext i32 %list_id943 to i64
  %list_length_ptr963 = getelementptr inbounds i32, ptr %list_length_ptr_base962, i64 %29
  store i32 0, ptr %list_length_ptr963, align 4
  %list_capacity_ptr_base964 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr965 = getelementptr inbounds i32, ptr %list_capacity_ptr_base964, i64 %29
  store i32 8, ptr %list_capacity_ptr965, align 4
  %list_values_alloc966 = tail call ptr @malloc(i32 64)
  %list_tags_alloc967 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base968 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot969 = getelementptr inbounds ptr, ptr %list_value_base_slot_base968, i64 %29
  %list_tag_base_slot_base970 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot971 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base970, i64 %29
  store ptr %list_values_alloc966, ptr %list_value_base_slot969, align 8
  store ptr %list_tags_alloc967, ptr %list_tag_base_slot971, align 8
  %slice_in_range_pos97911302 = icmp sgt i32 %list_len913, 3
  br i1 %slice_in_range_pos97911302, label %slice_loop_body976, label %slice_loop_after977

slice_loop_body976:                               ; preds = %list_table_grow_after948, %list_grow_after1003
  %storemerge1103611303 = phi i32 [ %slice_next1028, %list_grow_after1003 ], [ 3, %list_table_grow_after948 ]
  %list_value_base_slot_base983 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot984 = getelementptr inbounds ptr, ptr %list_value_base_slot_base983, i64 %17
  %list_value_base985 = load ptr, ptr %list_value_base_slot984, align 8
  %30 = zext nneg i32 %storemerge1103611303 to i64
  %list_value_ptr986 = getelementptr inbounds double, ptr %list_value_base985, i64 %30
  %list_tag_base_slot_base987 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot988 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base987, i64 %17
  %list_tag_base989 = load ptr, ptr %list_tag_base_slot988, align 8
  %list_tag_ptr990 = getelementptr inbounds i32, ptr %list_tag_base989, i64 %30
  %list_value991 = load double, ptr %list_value_ptr986, align 8
  %list_tag992 = load i32, ptr %list_tag_ptr990, align 4
  %list_length_ptr_base994 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr995 = getelementptr inbounds i32, ptr %list_length_ptr_base994, i64 %29
  %list_len996 = load i32, ptr %list_length_ptr995, align 4
  %list_capacity_ptr_base998 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr999 = getelementptr inbounds i32, ptr %list_capacity_ptr_base998, i64 %29
  %list_capacity1000 = load i32, ptr %list_capacity_ptr999, align 4
  %list_needs_growth1001.not = icmp ult i32 %list_len996, %list_capacity1000
  br i1 %list_needs_growth1001.not, label %list_grow_after1003, label %list_grow1002

slice_loop_after977:                              ; preds = %list_grow_after1003, %list_table_grow_after948
  %list_length_ptr_base1052 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1053 = getelementptr inbounds i32, ptr %list_length_ptr_base1052, i64 %29
  %list_len1054 = load i32, ptr %list_length_ptr1053, align 4
  %len_f641055 = uitofp i32 %list_len1054 to double
  %print_number_call1205 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f641055)
  %list_length_ptr_base1229 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1230 = getelementptr inbounds i32, ptr %list_length_ptr_base1229, i64 %29
  %list_len1231 = load i32, ptr %list_length_ptr1230, align 4
  %list_iter_len_f641232 = uitofp i32 %list_len1231 to double
  %iter_has_next_pos125111309.not = icmp eq i32 %list_len1231, 0
  br i1 %iter_has_next_pos125111309.not, label %b194, label %for166_yield.lr.ph

for166_yield.lr.ph:                               ; preds = %slice_loop_after977
  %31 = sext i32 %list_id943 to i64
  br label %for166_yield

list_grow1002:                                    ; preds = %slice_loop_body976
  %list_capacity_doubled1004 = shl i32 %list_capacity1000, 1
  %list_required_capacity1005 = add i32 %list_len996, 1
  %list_new_capacity1007 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1004, i32 %list_required_capacity1005)
  %list_value_bytes1008 = shl i32 %list_new_capacity1007, 3
  %list_tag_bytes1009 = shl i32 %list_new_capacity1007, 2
  %list_value_base_slot1011 = getelementptr inbounds ptr, ptr %list_value_base_slot_base983, i64 %29
  %list_tag_base_slot1013 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base987, i64 %29
  %old_list_values1014 = load ptr, ptr %list_value_base_slot1011, align 8
  %old_list_tags1015 = load ptr, ptr %list_tag_base_slot1013, align 8
  %new_list_values1016 = tail call ptr @realloc(ptr %old_list_values1014, i32 %list_value_bytes1008)
  %new_list_tags1017 = tail call ptr @realloc(ptr %old_list_tags1015, i32 %list_tag_bytes1009)
  store ptr %new_list_values1016, ptr %list_value_base_slot1011, align 8
  store ptr %new_list_tags1017, ptr %list_tag_base_slot1013, align 8
  store i32 %list_new_capacity1007, ptr %list_capacity_ptr999, align 4
  br label %list_grow_after1003

list_grow_after1003:                              ; preds = %list_grow1002, %slice_loop_body976
  %list_value_base_slot_base1019 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1020 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1019, i64 %29
  %list_value_base1021 = load ptr, ptr %list_value_base_slot1020, align 8
  %32 = sext i32 %list_len996 to i64
  %list_value_ptr1022 = getelementptr inbounds double, ptr %list_value_base1021, i64 %32
  %list_tag_base_slot_base1023 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1024 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1023, i64 %29
  %list_tag_base1025 = load ptr, ptr %list_tag_base_slot1024, align 8
  %list_tag_ptr1026 = getelementptr inbounds i32, ptr %list_tag_base1025, i64 %32
  store double %list_value991, ptr %list_value_ptr1022, align 8
  store i32 %list_tag992, ptr %list_tag_ptr1026, align 4
  %list_len_inc1027 = add i32 %list_len996, 1
  store i32 %list_len_inc1027, ptr %list_length_ptr995, align 4
  %slice_next1028 = add nuw nsw i32 %storemerge1103611303, 1
  %slice_in_range_pos979 = icmp slt i32 %slice_next1028, %list_len913
  br i1 %slice_in_range_pos979, label %slice_loop_body976, label %slice_loop_after977

for166_yield:                                     ; preds = %for166_yield.lr.ph, %print_after1308
  %iter_next12541130811310 = phi double [ 0.000000e+00, %for166_yield.lr.ph ], [ %iter_next1254, %print_after1308 ]
  %iter_next1254 = fadd double %iter_next12541130811310, 1.000000e+00
  %container_iter_index1265 = fptoui double %iter_next12541130811310 to i32
  %list_value_base_slot_base1267 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1268 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1267, i64 %31
  %list_value_base1269 = load ptr, ptr %list_value_base_slot1268, align 8
  %33 = sext i32 %container_iter_index1265 to i64
  %list_value_ptr1270 = getelementptr inbounds double, ptr %list_value_base1269, i64 %33
  %list_tag_base_slot_base1271 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1272 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1271, i64 %31
  %list_tag_base1273 = load ptr, ptr %list_tag_base_slot1272, align 8
  %list_tag_ptr1274 = getelementptr inbounds i32, ptr %list_tag_base1273, i64 %33
  %list_value1275 = load double, ptr %list_value_ptr1270, align 8
  %list_tag1276 = load i32, ptr %list_tag_ptr1274, align 4
  switch i32 %list_tag1276, label %print_number1307 [
    i32 1, label %print_bool1301
    i32 5, label %print_list1303
    i32 7, label %print_tuple1304
    i32 6, label %print_dict1305
    i32 4, label %print_string1302
    i32 10, label %print_none1306
  ]

print_bool1301:                                   ; preds = %for166_yield
  %bool_true1320 = fcmp ueq double %list_value1275, 0.000000e+00
  br i1 %bool_true1320, label %print_false1322, label %print_true1321

print_string1302:                                 ; preds = %for166_yield
  %string_id1325 = fptoui double %list_value1275 to i32
  %string_ptrs_base1326 = load ptr, ptr @pyib_string_ptrs, align 8
  %34 = sext i32 %string_id1325 to i64
  %string_ptr_slot1327 = getelementptr inbounds ptr, ptr %string_ptrs_base1326, i64 %34
  %string_ptr1328 = load ptr, ptr %string_ptr_slot1327, align 8
  %puts11250 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1328)
  br label %print_after1308

print_list1303:                                   ; preds = %for166_yield
  %putchar11256 = tail call i32 @putchar(i32 91)
  %list_len_id1331 = fptoui double %list_value1275 to i32
  %list_length_ptr_base1332 = load ptr, ptr @pyib_list_lengths, align 8
  %35 = sext i32 %list_len_id1331 to i64
  %list_length_ptr1333 = getelementptr inbounds i32, ptr %list_length_ptr_base1332, i64 %35
  %list_len1334 = load i32, ptr %list_length_ptr1333, align 4
  %print_list_keep_going134011306.not = icmp eq i32 %list_len1334, 0
  br i1 %print_list_keep_going134011306.not, label %print_list_after1338, label %print_list_value1344.peel

print_list_value1344.peel:                        ; preds = %print_list1303
  %list_value_base_slot_base1347.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1348.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1347.peel, i64 %35
  %list_value_base1349.peel = load ptr, ptr %list_value_base_slot1348.peel, align 8
  %list_value1355.peel = load double, ptr %list_value_base1349.peel, align 8
  %print_inline_number_call1357.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value1355.peel)
  %print_list_keep_going1340.peel.not = icmp eq i32 %list_len1334, 1
  br i1 %print_list_keep_going1340.peel.not, label %print_list_after1338, label %print_list_body1337

print_tuple1304:                                  ; preds = %for166_yield
  %putchar11252 = tail call i32 @putchar(i32 40)
  %list_len_id1362 = fptoui double %list_value1275 to i32
  %list_length_ptr_base1363 = load ptr, ptr @pyib_list_lengths, align 8
  %36 = sext i32 %list_len_id1362 to i64
  %list_length_ptr1364 = getelementptr inbounds i32, ptr %list_length_ptr_base1363, i64 %36
  %list_len1365 = load i32, ptr %list_length_ptr1364, align 4
  %cond11494 = icmp eq i32 %list_len1365, 0
  br i1 %cond11494, label %print_tuple_close1392, label %print_list_value1375.peel

print_list_value1375.peel:                        ; preds = %print_tuple1304
  %list_value_base_slot_base1378.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1379.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1378.peel, i64 %36
  %list_value_base1380.peel = load ptr, ptr %list_value_base_slot1379.peel, align 8
  %list_value1386.peel = load double, ptr %list_value_base1380.peel, align 8
  %print_inline_number_call1388.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value1386.peel)
  %cond11495 = icmp eq i32 %list_len1365, 1
  br i1 %cond11495, label %print_tuple_single_comma1391, label %print_list_body1368

print_dict1305:                                   ; preds = %for166_yield
  %putchar11251 = tail call i32 @putchar(i32 123)
  unreachable

print_none1306:                                   ; preds = %for166_yield
  %puts11249 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after1308

print_number1307:                                 ; preds = %for166_yield
  %print_number_call1440 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value1275)
  br label %print_after1308

print_after1308:                                  ; preds = %print_number1307, %print_none1306, %print_tuple_close1392, %print_list_after1338, %print_string1302, %print_false1322, %print_true1321
  %iter_has_next_pos1251 = fcmp olt double %iter_next1254, %list_iter_len_f641232
  br i1 %iter_has_next_pos1251, label %for166_yield, label %b194

print_true1321:                                   ; preds = %print_bool1301
  %puts11260 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after1308

print_false1322:                                  ; preds = %print_bool1301
  %puts11259 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after1308

print_list_body1337:                              ; preds = %print_list_value1344.peel, %print_list_body1337
  %storemerge1125711307 = phi i32 [ %print_list_next1359, %print_list_body1337 ], [ 1, %print_list_value1344.peel ]
  %print_list_comma_call1345 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base1347 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1348 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1347, i64 %35
  %list_value_base1349 = load ptr, ptr %list_value_base_slot1348, align 8
  %37 = sext i32 %storemerge1125711307 to i64
  %list_value_ptr1350 = getelementptr inbounds double, ptr %list_value_base1349, i64 %37
  %list_value1355 = load double, ptr %list_value_ptr1350, align 8
  %print_inline_number_call1357 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value1355)
  %print_list_next1359 = add nuw i32 %storemerge1125711307, 1
  %print_list_keep_going1340 = icmp ult i32 %print_list_next1359, %list_len1334
  br i1 %print_list_keep_going1340, label %print_list_body1337, label %print_list_after1338, !llvm.loop !3

print_list_after1338:                             ; preds = %print_list_body1337, %print_list_value1344.peel, %print_list1303
  %puts11258 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after1308

print_list_body1368:                              ; preds = %print_list_value1375.peel, %print_list_body1368
  %storemerge1125311305 = phi i32 [ %print_list_next1390, %print_list_body1368 ], [ 1, %print_list_value1375.peel ]
  %print_list_comma_call1376 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base1378 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1379 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1378, i64 %36
  %list_value_base1380 = load ptr, ptr %list_value_base_slot1379, align 8
  %38 = sext i32 %storemerge1125311305 to i64
  %list_value_ptr1381 = getelementptr inbounds double, ptr %list_value_base1380, i64 %38
  %list_value1386 = load double, ptr %list_value_ptr1381, align 8
  %print_inline_number_call1388 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value1386)
  %print_list_next1390 = add nuw i32 %storemerge1125311305, 1
  %print_list_keep_going1371 = icmp ult i32 %print_list_next1390, %list_len1365
  br i1 %print_list_keep_going1371, label %print_list_body1368, label %print_tuple_close1392, !llvm.loop !4

print_tuple_single_comma1391:                     ; preds = %print_list_value1375.peel
  %putchar11254 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1392

print_tuple_close1392:                            ; preds = %print_list_body1368, %print_tuple1304, %print_tuple_single_comma1391
  %puts11255 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after1308

list_table_grow1536:                              ; preds = %b194
  %list_table_is_empty1538 = icmp eq i32 %list_table_capacity1534, 0
  %list_table_doubled1539 = shl i32 %list_table_capacity1534, 1
  %list_table_new_capacity1540 = select i1 %list_table_is_empty1538, i32 256, i32 %list_table_doubled1539
  %list_table_ptr_bytes1541 = shl i32 %list_table_new_capacity1540, 3
  %list_table_i32_bytes1542 = shl i32 %list_table_new_capacity1540, 2
  %list_table_old1543 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1544 = tail call ptr @realloc(ptr %list_table_old1543, i32 %list_table_ptr_bytes1541)
  store ptr %list_table_new1544, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1545 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1546 = tail call ptr @realloc(ptr %list_table_old1545, i32 %list_table_ptr_bytes1541)
  store ptr %list_table_new1546, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1547 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1548 = tail call ptr @realloc(ptr %list_table_old1547, i32 %list_table_i32_bytes1542)
  store ptr %list_table_new1548, ptr @pyib_list_lengths, align 8
  %list_table_old1549 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1550 = tail call ptr @realloc(ptr %list_table_old1549, i32 %list_table_i32_bytes1542)
  store ptr %list_table_new1550, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1540, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1537

list_table_grow_after1537:                        ; preds = %list_table_grow1536, %b194
  %list_length_ptr_base1551 = load ptr, ptr @pyib_list_lengths, align 8
  %39 = sext i32 %list_id1532 to i64
  %list_length_ptr1552 = getelementptr inbounds i32, ptr %list_length_ptr_base1551, i64 %39
  store i32 0, ptr %list_length_ptr1552, align 4
  %list_capacity_ptr_base1553 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1554 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1553, i64 %39
  store i32 8, ptr %list_capacity_ptr1554, align 4
  %list_values_alloc1555 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1556 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1557 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1558 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1557, i64 %39
  %list_tag_base_slot_base1559 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1560 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1559, i64 %39
  store ptr %list_values_alloc1555, ptr %list_value_base_slot1558, align 8
  store ptr %list_tags_alloc1556, ptr %list_tag_base_slot1560, align 8
  %slice_in_range_pos156811312 = icmp sgt i32 %list_len1502, 0
  br i1 %slice_in_range_pos156811312, label %slice_loop_body1565, label %slice_loop_after1566

slice_loop_body1565:                              ; preds = %list_table_grow_after1537, %list_grow_after1592
  %storemerge1103711313 = phi i32 [ %slice_next1617, %list_grow_after1592 ], [ 0, %list_table_grow_after1537 ]
  %list_value_base_slot_base1572 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1573 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1572, i64 %17
  %list_value_base1574 = load ptr, ptr %list_value_base_slot1573, align 8
  %40 = zext nneg i32 %storemerge1103711313 to i64
  %list_value_ptr1575 = getelementptr inbounds double, ptr %list_value_base1574, i64 %40
  %list_tag_base_slot_base1576 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1577 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1576, i64 %17
  %list_tag_base1578 = load ptr, ptr %list_tag_base_slot1577, align 8
  %list_tag_ptr1579 = getelementptr inbounds i32, ptr %list_tag_base1578, i64 %40
  %list_value1580 = load double, ptr %list_value_ptr1575, align 8
  %list_tag1581 = load i32, ptr %list_tag_ptr1579, align 4
  %list_length_ptr_base1583 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1584 = getelementptr inbounds i32, ptr %list_length_ptr_base1583, i64 %39
  %list_len1585 = load i32, ptr %list_length_ptr1584, align 4
  %list_capacity_ptr_base1587 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1588 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1587, i64 %39
  %list_capacity1589 = load i32, ptr %list_capacity_ptr1588, align 4
  %list_needs_growth1590.not = icmp ult i32 %list_len1585, %list_capacity1589
  br i1 %list_needs_growth1590.not, label %list_grow_after1592, label %list_grow1591

slice_loop_after1566:                             ; preds = %list_grow_after1592, %list_table_grow_after1537
  %list_length_ptr_base1641 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1642 = getelementptr inbounds i32, ptr %list_length_ptr_base1641, i64 %39
  %list_len1643 = load i32, ptr %list_length_ptr1642, align 4
  %len_f641644 = uitofp i32 %list_len1643 to double
  %print_number_call1794 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f641644)
  %list_length_ptr_base1818 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1819 = getelementptr inbounds i32, ptr %list_length_ptr_base1818, i64 %39
  %list_len1820 = load i32, ptr %list_length_ptr1819, align 4
  %list_iter_len_f641821 = uitofp i32 %list_len1820 to double
  %iter_has_next_pos184011319.not = icmp eq i32 %list_len1820, 0
  br i1 %iter_has_next_pos184011319.not, label %b286, label %for258_yield.lr.ph

for258_yield.lr.ph:                               ; preds = %slice_loop_after1566
  %41 = sext i32 %list_id1532 to i64
  br label %for258_yield

list_grow1591:                                    ; preds = %slice_loop_body1565
  %list_capacity_doubled1593 = shl i32 %list_capacity1589, 1
  %list_required_capacity1594 = add i32 %list_len1585, 1
  %list_new_capacity1596 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1593, i32 %list_required_capacity1594)
  %list_value_bytes1597 = shl i32 %list_new_capacity1596, 3
  %list_tag_bytes1598 = shl i32 %list_new_capacity1596, 2
  %list_value_base_slot1600 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1572, i64 %39
  %list_tag_base_slot1602 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1576, i64 %39
  %old_list_values1603 = load ptr, ptr %list_value_base_slot1600, align 8
  %old_list_tags1604 = load ptr, ptr %list_tag_base_slot1602, align 8
  %new_list_values1605 = tail call ptr @realloc(ptr %old_list_values1603, i32 %list_value_bytes1597)
  %new_list_tags1606 = tail call ptr @realloc(ptr %old_list_tags1604, i32 %list_tag_bytes1598)
  store ptr %new_list_values1605, ptr %list_value_base_slot1600, align 8
  store ptr %new_list_tags1606, ptr %list_tag_base_slot1602, align 8
  store i32 %list_new_capacity1596, ptr %list_capacity_ptr1588, align 4
  br label %list_grow_after1592

list_grow_after1592:                              ; preds = %list_grow1591, %slice_loop_body1565
  %list_value_base_slot_base1608 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1609 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1608, i64 %39
  %list_value_base1610 = load ptr, ptr %list_value_base_slot1609, align 8
  %42 = sext i32 %list_len1585 to i64
  %list_value_ptr1611 = getelementptr inbounds double, ptr %list_value_base1610, i64 %42
  %list_tag_base_slot_base1612 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1613 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1612, i64 %39
  %list_tag_base1614 = load ptr, ptr %list_tag_base_slot1613, align 8
  %list_tag_ptr1615 = getelementptr inbounds i32, ptr %list_tag_base1614, i64 %42
  store double %list_value1580, ptr %list_value_ptr1611, align 8
  store i32 %list_tag1581, ptr %list_tag_ptr1615, align 4
  %list_len_inc1616 = add i32 %list_len1585, 1
  store i32 %list_len_inc1616, ptr %list_length_ptr1584, align 4
  %slice_next1617 = add nuw nsw i32 %storemerge1103711313, 1
  %slice_in_range_pos1568 = icmp slt i32 %slice_next1617, %clamped_end_hi1531
  br i1 %slice_in_range_pos1568, label %slice_loop_body1565, label %slice_loop_after1566

for258_yield:                                     ; preds = %for258_yield.lr.ph, %print_after1897
  %iter_next18431131811320 = phi double [ 0.000000e+00, %for258_yield.lr.ph ], [ %iter_next1843, %print_after1897 ]
  %iter_next1843 = fadd double %iter_next18431131811320, 1.000000e+00
  %container_iter_index1854 = fptoui double %iter_next18431131811320 to i32
  %list_value_base_slot_base1856 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1857 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1856, i64 %41
  %list_value_base1858 = load ptr, ptr %list_value_base_slot1857, align 8
  %43 = sext i32 %container_iter_index1854 to i64
  %list_value_ptr1859 = getelementptr inbounds double, ptr %list_value_base1858, i64 %43
  %list_tag_base_slot_base1860 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1861 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1860, i64 %41
  %list_tag_base1862 = load ptr, ptr %list_tag_base_slot1861, align 8
  %list_tag_ptr1863 = getelementptr inbounds i32, ptr %list_tag_base1862, i64 %43
  %list_value1864 = load double, ptr %list_value_ptr1859, align 8
  %list_tag1865 = load i32, ptr %list_tag_ptr1863, align 4
  switch i32 %list_tag1865, label %print_number1896 [
    i32 1, label %print_bool1890
    i32 5, label %print_list1892
    i32 7, label %print_tuple1893
    i32 6, label %print_dict1894
    i32 4, label %print_string1891
    i32 10, label %print_none1895
  ]

print_bool1890:                                   ; preds = %for258_yield
  %bool_true1909 = fcmp ueq double %list_value1864, 0.000000e+00
  br i1 %bool_true1909, label %print_false1911, label %print_true1910

print_string1891:                                 ; preds = %for258_yield
  %string_id1914 = fptoui double %list_value1864 to i32
  %string_ptrs_base1915 = load ptr, ptr @pyib_string_ptrs, align 8
  %44 = sext i32 %string_id1914 to i64
  %string_ptr_slot1916 = getelementptr inbounds ptr, ptr %string_ptrs_base1915, i64 %44
  %string_ptr1917 = load ptr, ptr %string_ptr_slot1916, align 8
  %puts11236 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1917)
  br label %print_after1897

print_list1892:                                   ; preds = %for258_yield
  %putchar11242 = tail call i32 @putchar(i32 91)
  %list_len_id1920 = fptoui double %list_value1864 to i32
  %list_length_ptr_base1921 = load ptr, ptr @pyib_list_lengths, align 8
  %45 = sext i32 %list_len_id1920 to i64
  %list_length_ptr1922 = getelementptr inbounds i32, ptr %list_length_ptr_base1921, i64 %45
  %list_len1923 = load i32, ptr %list_length_ptr1922, align 4
  %print_list_keep_going192911316.not = icmp eq i32 %list_len1923, 0
  br i1 %print_list_keep_going192911316.not, label %print_list_after1927, label %print_list_value1933.peel

print_list_value1933.peel:                        ; preds = %print_list1892
  %list_value_base_slot_base1936.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1937.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1936.peel, i64 %45
  %list_value_base1938.peel = load ptr, ptr %list_value_base_slot1937.peel, align 8
  %list_value1944.peel = load double, ptr %list_value_base1938.peel, align 8
  %print_inline_number_call1946.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value1944.peel)
  %print_list_keep_going1929.peel.not = icmp eq i32 %list_len1923, 1
  br i1 %print_list_keep_going1929.peel.not, label %print_list_after1927, label %print_list_body1926

print_tuple1893:                                  ; preds = %for258_yield
  %putchar11238 = tail call i32 @putchar(i32 40)
  %list_len_id1951 = fptoui double %list_value1864 to i32
  %list_length_ptr_base1952 = load ptr, ptr @pyib_list_lengths, align 8
  %46 = sext i32 %list_len_id1951 to i64
  %list_length_ptr1953 = getelementptr inbounds i32, ptr %list_length_ptr_base1952, i64 %46
  %list_len1954 = load i32, ptr %list_length_ptr1953, align 4
  %cond11496 = icmp eq i32 %list_len1954, 0
  br i1 %cond11496, label %print_tuple_close1981, label %print_list_value1964.peel

print_list_value1964.peel:                        ; preds = %print_tuple1893
  %list_value_base_slot_base1967.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1968.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1967.peel, i64 %46
  %list_value_base1969.peel = load ptr, ptr %list_value_base_slot1968.peel, align 8
  %list_value1975.peel = load double, ptr %list_value_base1969.peel, align 8
  %print_inline_number_call1977.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value1975.peel)
  %cond11497 = icmp eq i32 %list_len1954, 1
  br i1 %cond11497, label %print_tuple_single_comma1980, label %print_list_body1957

print_dict1894:                                   ; preds = %for258_yield
  %putchar11237 = tail call i32 @putchar(i32 123)
  unreachable

print_none1895:                                   ; preds = %for258_yield
  %puts11235 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after1897

print_number1896:                                 ; preds = %for258_yield
  %print_number_call2029 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value1864)
  br label %print_after1897

print_after1897:                                  ; preds = %print_number1896, %print_none1895, %print_tuple_close1981, %print_list_after1927, %print_string1891, %print_false1911, %print_true1910
  %iter_has_next_pos1840 = fcmp olt double %iter_next1843, %list_iter_len_f641821
  br i1 %iter_has_next_pos1840, label %for258_yield, label %b286

print_true1910:                                   ; preds = %print_bool1890
  %puts11246 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after1897

print_false1911:                                  ; preds = %print_bool1890
  %puts11245 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after1897

print_list_body1926:                              ; preds = %print_list_value1933.peel, %print_list_body1926
  %storemerge1124311317 = phi i32 [ %print_list_next1948, %print_list_body1926 ], [ 1, %print_list_value1933.peel ]
  %print_list_comma_call1934 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base1936 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1937 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1936, i64 %45
  %list_value_base1938 = load ptr, ptr %list_value_base_slot1937, align 8
  %47 = sext i32 %storemerge1124311317 to i64
  %list_value_ptr1939 = getelementptr inbounds double, ptr %list_value_base1938, i64 %47
  %list_value1944 = load double, ptr %list_value_ptr1939, align 8
  %print_inline_number_call1946 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value1944)
  %print_list_next1948 = add nuw i32 %storemerge1124311317, 1
  %print_list_keep_going1929 = icmp ult i32 %print_list_next1948, %list_len1923
  br i1 %print_list_keep_going1929, label %print_list_body1926, label %print_list_after1927, !llvm.loop !5

print_list_after1927:                             ; preds = %print_list_body1926, %print_list_value1933.peel, %print_list1892
  %puts11244 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after1897

print_list_body1957:                              ; preds = %print_list_value1964.peel, %print_list_body1957
  %storemerge1123911315 = phi i32 [ %print_list_next1979, %print_list_body1957 ], [ 1, %print_list_value1964.peel ]
  %print_list_comma_call1965 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base1967 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1968 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1967, i64 %46
  %list_value_base1969 = load ptr, ptr %list_value_base_slot1968, align 8
  %48 = sext i32 %storemerge1123911315 to i64
  %list_value_ptr1970 = getelementptr inbounds double, ptr %list_value_base1969, i64 %48
  %list_value1975 = load double, ptr %list_value_ptr1970, align 8
  %print_inline_number_call1977 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value1975)
  %print_list_next1979 = add nuw i32 %storemerge1123911315, 1
  %print_list_keep_going1960 = icmp ult i32 %print_list_next1979, %list_len1954
  br i1 %print_list_keep_going1960, label %print_list_body1957, label %print_tuple_close1981, !llvm.loop !6

print_tuple_single_comma1980:                     ; preds = %print_list_value1964.peel
  %putchar11240 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1981

print_tuple_close1981:                            ; preds = %print_list_body1957, %print_tuple1893, %print_tuple_single_comma1980
  %puts11241 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after1897

list_table_grow2125:                              ; preds = %b286
  %list_table_is_empty2127 = icmp eq i32 %list_table_capacity2123, 0
  %list_table_doubled2128 = shl i32 %list_table_capacity2123, 1
  %list_table_new_capacity2129 = select i1 %list_table_is_empty2127, i32 256, i32 %list_table_doubled2128
  %list_table_ptr_bytes2130 = shl i32 %list_table_new_capacity2129, 3
  %list_table_i32_bytes2131 = shl i32 %list_table_new_capacity2129, 2
  %list_table_old2132 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2133 = tail call ptr @realloc(ptr %list_table_old2132, i32 %list_table_ptr_bytes2130)
  store ptr %list_table_new2133, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2134 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2135 = tail call ptr @realloc(ptr %list_table_old2134, i32 %list_table_ptr_bytes2130)
  store ptr %list_table_new2135, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2136 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2137 = tail call ptr @realloc(ptr %list_table_old2136, i32 %list_table_i32_bytes2131)
  store ptr %list_table_new2137, ptr @pyib_list_lengths, align 8
  %list_table_old2138 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2139 = tail call ptr @realloc(ptr %list_table_old2138, i32 %list_table_i32_bytes2131)
  store ptr %list_table_new2139, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2129, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2126

list_table_grow_after2126:                        ; preds = %list_table_grow2125, %b286
  %list_length_ptr_base2140 = load ptr, ptr @pyib_list_lengths, align 8
  %49 = sext i32 %list_id2121 to i64
  %list_length_ptr2141 = getelementptr inbounds i32, ptr %list_length_ptr_base2140, i64 %49
  store i32 0, ptr %list_length_ptr2141, align 4
  %list_capacity_ptr_base2142 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2143 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2142, i64 %49
  store i32 8, ptr %list_capacity_ptr2143, align 4
  %list_values_alloc2144 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2145 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2146 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2147 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2146, i64 %49
  %list_tag_base_slot_base2148 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2149 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2148, i64 %49
  store ptr %list_values_alloc2144, ptr %list_value_base_slot2147, align 8
  store ptr %list_tags_alloc2145, ptr %list_tag_base_slot2149, align 8
  %slice_in_range_pos215711322 = icmp sgt i32 %list_len2091, 2
  br i1 %slice_in_range_pos215711322, label %slice_loop_body2154, label %slice_loop_after2155

slice_loop_body2154:                              ; preds = %list_table_grow_after2126, %list_grow_after2181
  %storemerge1103811323 = phi i32 [ %slice_next2206, %list_grow_after2181 ], [ 2, %list_table_grow_after2126 ]
  %list_value_base_slot_base2161 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2162 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2161, i64 %17
  %list_value_base2163 = load ptr, ptr %list_value_base_slot2162, align 8
  %50 = zext nneg i32 %storemerge1103811323 to i64
  %list_value_ptr2164 = getelementptr inbounds double, ptr %list_value_base2163, i64 %50
  %list_tag_base_slot_base2165 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2166 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2165, i64 %17
  %list_tag_base2167 = load ptr, ptr %list_tag_base_slot2166, align 8
  %list_tag_ptr2168 = getelementptr inbounds i32, ptr %list_tag_base2167, i64 %50
  %list_value2169 = load double, ptr %list_value_ptr2164, align 8
  %list_tag2170 = load i32, ptr %list_tag_ptr2168, align 4
  %list_length_ptr_base2172 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2173 = getelementptr inbounds i32, ptr %list_length_ptr_base2172, i64 %49
  %list_len2174 = load i32, ptr %list_length_ptr2173, align 4
  %list_capacity_ptr_base2176 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2177 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2176, i64 %49
  %list_capacity2178 = load i32, ptr %list_capacity_ptr2177, align 4
  %list_needs_growth2179.not = icmp ult i32 %list_len2174, %list_capacity2178
  br i1 %list_needs_growth2179.not, label %list_grow_after2181, label %list_grow2180

slice_loop_after2155:                             ; preds = %list_grow_after2181, %list_table_grow_after2126
  %list_length_ptr_base2230 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2231 = getelementptr inbounds i32, ptr %list_length_ptr_base2230, i64 %49
  %list_len2232 = load i32, ptr %list_length_ptr2231, align 4
  %len_f642233 = uitofp i32 %list_len2232 to double
  %print_number_call2383 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f642233)
  %list_length_ptr_base2407 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2408 = getelementptr inbounds i32, ptr %list_length_ptr_base2407, i64 %49
  %list_len2409 = load i32, ptr %list_length_ptr2408, align 4
  %list_iter_len_f642410 = uitofp i32 %list_len2409 to double
  %iter_has_next_pos242911329.not = icmp eq i32 %list_len2409, 0
  br i1 %iter_has_next_pos242911329.not, label %b378, label %for350_yield.lr.ph

for350_yield.lr.ph:                               ; preds = %slice_loop_after2155
  %51 = sext i32 %list_id2121 to i64
  br label %for350_yield

list_grow2180:                                    ; preds = %slice_loop_body2154
  %list_capacity_doubled2182 = shl i32 %list_capacity2178, 1
  %list_required_capacity2183 = add i32 %list_len2174, 1
  %list_new_capacity2185 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2182, i32 %list_required_capacity2183)
  %list_value_bytes2186 = shl i32 %list_new_capacity2185, 3
  %list_tag_bytes2187 = shl i32 %list_new_capacity2185, 2
  %list_value_base_slot2189 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2161, i64 %49
  %list_tag_base_slot2191 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2165, i64 %49
  %old_list_values2192 = load ptr, ptr %list_value_base_slot2189, align 8
  %old_list_tags2193 = load ptr, ptr %list_tag_base_slot2191, align 8
  %new_list_values2194 = tail call ptr @realloc(ptr %old_list_values2192, i32 %list_value_bytes2186)
  %new_list_tags2195 = tail call ptr @realloc(ptr %old_list_tags2193, i32 %list_tag_bytes2187)
  store ptr %new_list_values2194, ptr %list_value_base_slot2189, align 8
  store ptr %new_list_tags2195, ptr %list_tag_base_slot2191, align 8
  store i32 %list_new_capacity2185, ptr %list_capacity_ptr2177, align 4
  br label %list_grow_after2181

list_grow_after2181:                              ; preds = %list_grow2180, %slice_loop_body2154
  %list_value_base_slot_base2197 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2198 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2197, i64 %49
  %list_value_base2199 = load ptr, ptr %list_value_base_slot2198, align 8
  %52 = sext i32 %list_len2174 to i64
  %list_value_ptr2200 = getelementptr inbounds double, ptr %list_value_base2199, i64 %52
  %list_tag_base_slot_base2201 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2202 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2201, i64 %49
  %list_tag_base2203 = load ptr, ptr %list_tag_base_slot2202, align 8
  %list_tag_ptr2204 = getelementptr inbounds i32, ptr %list_tag_base2203, i64 %52
  store double %list_value2169, ptr %list_value_ptr2200, align 8
  store i32 %list_tag2170, ptr %list_tag_ptr2204, align 4
  %list_len_inc2205 = add i32 %list_len2174, 1
  store i32 %list_len_inc2205, ptr %list_length_ptr2173, align 4
  %slice_next2206 = add nuw nsw i32 %storemerge1103811323, 1
  %slice_in_range_pos2157 = icmp slt i32 %slice_next2206, %clamped_end_hi2120
  br i1 %slice_in_range_pos2157, label %slice_loop_body2154, label %slice_loop_after2155

for350_yield:                                     ; preds = %for350_yield.lr.ph, %print_after2486
  %iter_next24321132811330 = phi double [ 0.000000e+00, %for350_yield.lr.ph ], [ %iter_next2432, %print_after2486 ]
  %iter_next2432 = fadd double %iter_next24321132811330, 1.000000e+00
  %container_iter_index2443 = fptoui double %iter_next24321132811330 to i32
  %list_value_base_slot_base2445 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2446 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2445, i64 %51
  %list_value_base2447 = load ptr, ptr %list_value_base_slot2446, align 8
  %53 = sext i32 %container_iter_index2443 to i64
  %list_value_ptr2448 = getelementptr inbounds double, ptr %list_value_base2447, i64 %53
  %list_tag_base_slot_base2449 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2450 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2449, i64 %51
  %list_tag_base2451 = load ptr, ptr %list_tag_base_slot2450, align 8
  %list_tag_ptr2452 = getelementptr inbounds i32, ptr %list_tag_base2451, i64 %53
  %list_value2453 = load double, ptr %list_value_ptr2448, align 8
  %list_tag2454 = load i32, ptr %list_tag_ptr2452, align 4
  switch i32 %list_tag2454, label %print_number2485 [
    i32 1, label %print_bool2479
    i32 5, label %print_list2481
    i32 7, label %print_tuple2482
    i32 6, label %print_dict2483
    i32 4, label %print_string2480
    i32 10, label %print_none2484
  ]

print_bool2479:                                   ; preds = %for350_yield
  %bool_true2498 = fcmp ueq double %list_value2453, 0.000000e+00
  br i1 %bool_true2498, label %print_false2500, label %print_true2499

print_string2480:                                 ; preds = %for350_yield
  %string_id2503 = fptoui double %list_value2453 to i32
  %string_ptrs_base2504 = load ptr, ptr @pyib_string_ptrs, align 8
  %54 = sext i32 %string_id2503 to i64
  %string_ptr_slot2505 = getelementptr inbounds ptr, ptr %string_ptrs_base2504, i64 %54
  %string_ptr2506 = load ptr, ptr %string_ptr_slot2505, align 8
  %puts11222 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2506)
  br label %print_after2486

print_list2481:                                   ; preds = %for350_yield
  %putchar11228 = tail call i32 @putchar(i32 91)
  %list_len_id2509 = fptoui double %list_value2453 to i32
  %list_length_ptr_base2510 = load ptr, ptr @pyib_list_lengths, align 8
  %55 = sext i32 %list_len_id2509 to i64
  %list_length_ptr2511 = getelementptr inbounds i32, ptr %list_length_ptr_base2510, i64 %55
  %list_len2512 = load i32, ptr %list_length_ptr2511, align 4
  %print_list_keep_going251811326.not = icmp eq i32 %list_len2512, 0
  br i1 %print_list_keep_going251811326.not, label %print_list_after2516, label %print_list_value2522.peel

print_list_value2522.peel:                        ; preds = %print_list2481
  %list_value_base_slot_base2525.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2526.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2525.peel, i64 %55
  %list_value_base2527.peel = load ptr, ptr %list_value_base_slot2526.peel, align 8
  %list_value2533.peel = load double, ptr %list_value_base2527.peel, align 8
  %print_inline_number_call2535.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value2533.peel)
  %print_list_keep_going2518.peel.not = icmp eq i32 %list_len2512, 1
  br i1 %print_list_keep_going2518.peel.not, label %print_list_after2516, label %print_list_body2515

print_tuple2482:                                  ; preds = %for350_yield
  %putchar11224 = tail call i32 @putchar(i32 40)
  %list_len_id2540 = fptoui double %list_value2453 to i32
  %list_length_ptr_base2541 = load ptr, ptr @pyib_list_lengths, align 8
  %56 = sext i32 %list_len_id2540 to i64
  %list_length_ptr2542 = getelementptr inbounds i32, ptr %list_length_ptr_base2541, i64 %56
  %list_len2543 = load i32, ptr %list_length_ptr2542, align 4
  %cond11498 = icmp eq i32 %list_len2543, 0
  br i1 %cond11498, label %print_tuple_close2570, label %print_list_value2553.peel

print_list_value2553.peel:                        ; preds = %print_tuple2482
  %list_value_base_slot_base2556.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2557.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2556.peel, i64 %56
  %list_value_base2558.peel = load ptr, ptr %list_value_base_slot2557.peel, align 8
  %list_value2564.peel = load double, ptr %list_value_base2558.peel, align 8
  %print_inline_number_call2566.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value2564.peel)
  %cond11499 = icmp eq i32 %list_len2543, 1
  br i1 %cond11499, label %print_tuple_single_comma2569, label %print_list_body2546

print_dict2483:                                   ; preds = %for350_yield
  %putchar11223 = tail call i32 @putchar(i32 123)
  unreachable

print_none2484:                                   ; preds = %for350_yield
  %puts11221 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after2486

print_number2485:                                 ; preds = %for350_yield
  %print_number_call2618 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value2453)
  br label %print_after2486

print_after2486:                                  ; preds = %print_number2485, %print_none2484, %print_tuple_close2570, %print_list_after2516, %print_string2480, %print_false2500, %print_true2499
  %iter_has_next_pos2429 = fcmp olt double %iter_next2432, %list_iter_len_f642410
  br i1 %iter_has_next_pos2429, label %for350_yield, label %b378

print_true2499:                                   ; preds = %print_bool2479
  %puts11232 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after2486

print_false2500:                                  ; preds = %print_bool2479
  %puts11231 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after2486

print_list_body2515:                              ; preds = %print_list_value2522.peel, %print_list_body2515
  %storemerge1122911327 = phi i32 [ %print_list_next2537, %print_list_body2515 ], [ 1, %print_list_value2522.peel ]
  %print_list_comma_call2523 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base2525 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2526 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2525, i64 %55
  %list_value_base2527 = load ptr, ptr %list_value_base_slot2526, align 8
  %57 = sext i32 %storemerge1122911327 to i64
  %list_value_ptr2528 = getelementptr inbounds double, ptr %list_value_base2527, i64 %57
  %list_value2533 = load double, ptr %list_value_ptr2528, align 8
  %print_inline_number_call2535 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value2533)
  %print_list_next2537 = add nuw i32 %storemerge1122911327, 1
  %print_list_keep_going2518 = icmp ult i32 %print_list_next2537, %list_len2512
  br i1 %print_list_keep_going2518, label %print_list_body2515, label %print_list_after2516, !llvm.loop !7

print_list_after2516:                             ; preds = %print_list_body2515, %print_list_value2522.peel, %print_list2481
  %puts11230 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after2486

print_list_body2546:                              ; preds = %print_list_value2553.peel, %print_list_body2546
  %storemerge1122511325 = phi i32 [ %print_list_next2568, %print_list_body2546 ], [ 1, %print_list_value2553.peel ]
  %print_list_comma_call2554 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base2556 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2557 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2556, i64 %56
  %list_value_base2558 = load ptr, ptr %list_value_base_slot2557, align 8
  %58 = sext i32 %storemerge1122511325 to i64
  %list_value_ptr2559 = getelementptr inbounds double, ptr %list_value_base2558, i64 %58
  %list_value2564 = load double, ptr %list_value_ptr2559, align 8
  %print_inline_number_call2566 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value2564)
  %print_list_next2568 = add nuw i32 %storemerge1122511325, 1
  %print_list_keep_going2549 = icmp ult i32 %print_list_next2568, %list_len2543
  br i1 %print_list_keep_going2549, label %print_list_body2546, label %print_tuple_close2570, !llvm.loop !8

print_tuple_single_comma2569:                     ; preds = %print_list_value2553.peel
  %putchar11226 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2570

print_tuple_close2570:                            ; preds = %print_list_body2546, %print_tuple2482, %print_tuple_single_comma2569
  %puts11227 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after2486

list_table_grow2724:                              ; preds = %b378
  %list_table_is_empty2726 = icmp eq i32 %list_table_capacity2722, 0
  %list_table_doubled2727 = shl i32 %list_table_capacity2722, 1
  %list_table_new_capacity2728 = select i1 %list_table_is_empty2726, i32 256, i32 %list_table_doubled2727
  %list_table_ptr_bytes2729 = shl i32 %list_table_new_capacity2728, 3
  %list_table_i32_bytes2730 = shl i32 %list_table_new_capacity2728, 2
  %list_table_old2731 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2732 = tail call ptr @realloc(ptr %list_table_old2731, i32 %list_table_ptr_bytes2729)
  store ptr %list_table_new2732, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2733 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2734 = tail call ptr @realloc(ptr %list_table_old2733, i32 %list_table_ptr_bytes2729)
  store ptr %list_table_new2734, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2735 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2736 = tail call ptr @realloc(ptr %list_table_old2735, i32 %list_table_i32_bytes2730)
  store ptr %list_table_new2736, ptr @pyib_list_lengths, align 8
  %list_table_old2737 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2738 = tail call ptr @realloc(ptr %list_table_old2737, i32 %list_table_i32_bytes2730)
  store ptr %list_table_new2738, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2728, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2725

list_table_grow_after2725:                        ; preds = %list_table_grow2724, %b378
  %list_length_ptr_base2739 = load ptr, ptr @pyib_list_lengths, align 8
  %59 = sext i32 %list_id2720 to i64
  %list_length_ptr2740 = getelementptr inbounds i32, ptr %list_length_ptr_base2739, i64 %59
  store i32 0, ptr %list_length_ptr2740, align 4
  %list_capacity_ptr_base2741 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2742 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2741, i64 %59
  store i32 8, ptr %list_capacity_ptr2742, align 4
  %list_values_alloc2743 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2744 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2745 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2746 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2745, i64 %59
  %list_tag_base_slot_base2747 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2748 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2747, i64 %59
  store ptr %list_values_alloc2743, ptr %list_value_base_slot2746, align 8
  store ptr %list_tags_alloc2744, ptr %list_tag_base_slot2748, align 8
  %slice_in_range_pos275611332 = icmp sgt i32 %list_len2690, 1
  br i1 %slice_in_range_pos275611332, label %slice_loop_body2753, label %slice_loop_after2754

slice_loop_body2753:                              ; preds = %list_table_grow_after2725, %list_grow_after2780
  %storemerge1103911333 = phi i32 [ %slice_next2805, %list_grow_after2780 ], [ 1, %list_table_grow_after2725 ]
  %list_value_base_slot_base2760 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2761 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2760, i64 %17
  %list_value_base2762 = load ptr, ptr %list_value_base_slot2761, align 8
  %60 = zext nneg i32 %storemerge1103911333 to i64
  %list_value_ptr2763 = getelementptr inbounds double, ptr %list_value_base2762, i64 %60
  %list_tag_base_slot_base2764 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2765 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2764, i64 %17
  %list_tag_base2766 = load ptr, ptr %list_tag_base_slot2765, align 8
  %list_tag_ptr2767 = getelementptr inbounds i32, ptr %list_tag_base2766, i64 %60
  %list_value2768 = load double, ptr %list_value_ptr2763, align 8
  %list_tag2769 = load i32, ptr %list_tag_ptr2767, align 4
  %list_length_ptr_base2771 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2772 = getelementptr inbounds i32, ptr %list_length_ptr_base2771, i64 %59
  %list_len2773 = load i32, ptr %list_length_ptr2772, align 4
  %list_capacity_ptr_base2775 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2776 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2775, i64 %59
  %list_capacity2777 = load i32, ptr %list_capacity_ptr2776, align 4
  %list_needs_growth2778.not = icmp ult i32 %list_len2773, %list_capacity2777
  br i1 %list_needs_growth2778.not, label %list_grow_after2780, label %list_grow2779

slice_loop_after2754:                             ; preds = %list_grow_after2780, %list_table_grow_after2725
  %list_length_ptr_base2829 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2830 = getelementptr inbounds i32, ptr %list_length_ptr_base2829, i64 %59
  %list_len2831 = load i32, ptr %list_length_ptr2830, align 4
  %len_f642832 = uitofp i32 %list_len2831 to double
  %print_number_call2982 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f642832)
  %list_length_ptr_base3006 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3007 = getelementptr inbounds i32, ptr %list_length_ptr_base3006, i64 %59
  %list_len3008 = load i32, ptr %list_length_ptr3007, align 4
  %list_iter_len_f643009 = uitofp i32 %list_len3008 to double
  %iter_has_next_pos302811339.not = icmp eq i32 %list_len3008, 0
  br i1 %iter_has_next_pos302811339.not, label %b472, label %for444_yield.lr.ph

for444_yield.lr.ph:                               ; preds = %slice_loop_after2754
  %61 = sext i32 %list_id2720 to i64
  br label %for444_yield

list_grow2779:                                    ; preds = %slice_loop_body2753
  %list_capacity_doubled2781 = shl i32 %list_capacity2777, 1
  %list_required_capacity2782 = add i32 %list_len2773, 1
  %list_new_capacity2784 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2781, i32 %list_required_capacity2782)
  %list_value_bytes2785 = shl i32 %list_new_capacity2784, 3
  %list_tag_bytes2786 = shl i32 %list_new_capacity2784, 2
  %list_value_base_slot2788 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2760, i64 %59
  %list_tag_base_slot2790 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2764, i64 %59
  %old_list_values2791 = load ptr, ptr %list_value_base_slot2788, align 8
  %old_list_tags2792 = load ptr, ptr %list_tag_base_slot2790, align 8
  %new_list_values2793 = tail call ptr @realloc(ptr %old_list_values2791, i32 %list_value_bytes2785)
  %new_list_tags2794 = tail call ptr @realloc(ptr %old_list_tags2792, i32 %list_tag_bytes2786)
  store ptr %new_list_values2793, ptr %list_value_base_slot2788, align 8
  store ptr %new_list_tags2794, ptr %list_tag_base_slot2790, align 8
  store i32 %list_new_capacity2784, ptr %list_capacity_ptr2776, align 4
  br label %list_grow_after2780

list_grow_after2780:                              ; preds = %list_grow2779, %slice_loop_body2753
  %list_value_base_slot_base2796 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2797 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2796, i64 %59
  %list_value_base2798 = load ptr, ptr %list_value_base_slot2797, align 8
  %62 = sext i32 %list_len2773 to i64
  %list_value_ptr2799 = getelementptr inbounds double, ptr %list_value_base2798, i64 %62
  %list_tag_base_slot_base2800 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2801 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2800, i64 %59
  %list_tag_base2802 = load ptr, ptr %list_tag_base_slot2801, align 8
  %list_tag_ptr2803 = getelementptr inbounds i32, ptr %list_tag_base2802, i64 %62
  store double %list_value2768, ptr %list_value_ptr2799, align 8
  store i32 %list_tag2769, ptr %list_tag_ptr2803, align 4
  %list_len_inc2804 = add i32 %list_len2773, 1
  store i32 %list_len_inc2804, ptr %list_length_ptr2772, align 4
  %slice_next2805 = add nuw nsw i32 %storemerge1103911333, 2
  %slice_in_range_pos2756 = icmp slt i32 %slice_next2805, %clamped_end_hi2719
  br i1 %slice_in_range_pos2756, label %slice_loop_body2753, label %slice_loop_after2754

for444_yield:                                     ; preds = %for444_yield.lr.ph, %print_after3085
  %iter_next30311133811340 = phi double [ 0.000000e+00, %for444_yield.lr.ph ], [ %iter_next3031, %print_after3085 ]
  %iter_next3031 = fadd double %iter_next30311133811340, 1.000000e+00
  %container_iter_index3042 = fptoui double %iter_next30311133811340 to i32
  %list_value_base_slot_base3044 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3045 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3044, i64 %61
  %list_value_base3046 = load ptr, ptr %list_value_base_slot3045, align 8
  %63 = sext i32 %container_iter_index3042 to i64
  %list_value_ptr3047 = getelementptr inbounds double, ptr %list_value_base3046, i64 %63
  %list_tag_base_slot_base3048 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3049 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3048, i64 %61
  %list_tag_base3050 = load ptr, ptr %list_tag_base_slot3049, align 8
  %list_tag_ptr3051 = getelementptr inbounds i32, ptr %list_tag_base3050, i64 %63
  %list_value3052 = load double, ptr %list_value_ptr3047, align 8
  %list_tag3053 = load i32, ptr %list_tag_ptr3051, align 4
  switch i32 %list_tag3053, label %print_number3084 [
    i32 1, label %print_bool3078
    i32 5, label %print_list3080
    i32 7, label %print_tuple3081
    i32 6, label %print_dict3082
    i32 4, label %print_string3079
    i32 10, label %print_none3083
  ]

print_bool3078:                                   ; preds = %for444_yield
  %bool_true3097 = fcmp ueq double %list_value3052, 0.000000e+00
  br i1 %bool_true3097, label %print_false3099, label %print_true3098

print_string3079:                                 ; preds = %for444_yield
  %string_id3102 = fptoui double %list_value3052 to i32
  %string_ptrs_base3103 = load ptr, ptr @pyib_string_ptrs, align 8
  %64 = sext i32 %string_id3102 to i64
  %string_ptr_slot3104 = getelementptr inbounds ptr, ptr %string_ptrs_base3103, i64 %64
  %string_ptr3105 = load ptr, ptr %string_ptr_slot3104, align 8
  %puts11208 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3105)
  br label %print_after3085

print_list3080:                                   ; preds = %for444_yield
  %putchar11214 = tail call i32 @putchar(i32 91)
  %list_len_id3108 = fptoui double %list_value3052 to i32
  %list_length_ptr_base3109 = load ptr, ptr @pyib_list_lengths, align 8
  %65 = sext i32 %list_len_id3108 to i64
  %list_length_ptr3110 = getelementptr inbounds i32, ptr %list_length_ptr_base3109, i64 %65
  %list_len3111 = load i32, ptr %list_length_ptr3110, align 4
  %print_list_keep_going311711336.not = icmp eq i32 %list_len3111, 0
  br i1 %print_list_keep_going311711336.not, label %print_list_after3115, label %print_list_value3121.peel

print_list_value3121.peel:                        ; preds = %print_list3080
  %list_value_base_slot_base3124.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3125.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3124.peel, i64 %65
  %list_value_base3126.peel = load ptr, ptr %list_value_base_slot3125.peel, align 8
  %list_value3132.peel = load double, ptr %list_value_base3126.peel, align 8
  %print_inline_number_call3134.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value3132.peel)
  %print_list_keep_going3117.peel.not = icmp eq i32 %list_len3111, 1
  br i1 %print_list_keep_going3117.peel.not, label %print_list_after3115, label %print_list_body3114

print_tuple3081:                                  ; preds = %for444_yield
  %putchar11210 = tail call i32 @putchar(i32 40)
  %list_len_id3139 = fptoui double %list_value3052 to i32
  %list_length_ptr_base3140 = load ptr, ptr @pyib_list_lengths, align 8
  %66 = sext i32 %list_len_id3139 to i64
  %list_length_ptr3141 = getelementptr inbounds i32, ptr %list_length_ptr_base3140, i64 %66
  %list_len3142 = load i32, ptr %list_length_ptr3141, align 4
  %cond11500 = icmp eq i32 %list_len3142, 0
  br i1 %cond11500, label %print_tuple_close3169, label %print_list_value3152.peel

print_list_value3152.peel:                        ; preds = %print_tuple3081
  %list_value_base_slot_base3155.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3156.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3155.peel, i64 %66
  %list_value_base3157.peel = load ptr, ptr %list_value_base_slot3156.peel, align 8
  %list_value3163.peel = load double, ptr %list_value_base3157.peel, align 8
  %print_inline_number_call3165.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value3163.peel)
  %cond11501 = icmp eq i32 %list_len3142, 1
  br i1 %cond11501, label %print_tuple_single_comma3168, label %print_list_body3145

print_dict3082:                                   ; preds = %for444_yield
  %putchar11209 = tail call i32 @putchar(i32 123)
  unreachable

print_none3083:                                   ; preds = %for444_yield
  %puts11207 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after3085

print_number3084:                                 ; preds = %for444_yield
  %print_number_call3217 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value3052)
  br label %print_after3085

print_after3085:                                  ; preds = %print_number3084, %print_none3083, %print_tuple_close3169, %print_list_after3115, %print_string3079, %print_false3099, %print_true3098
  %iter_has_next_pos3028 = fcmp olt double %iter_next3031, %list_iter_len_f643009
  br i1 %iter_has_next_pos3028, label %for444_yield, label %b472

print_true3098:                                   ; preds = %print_bool3078
  %puts11218 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after3085

print_false3099:                                  ; preds = %print_bool3078
  %puts11217 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after3085

print_list_body3114:                              ; preds = %print_list_value3121.peel, %print_list_body3114
  %storemerge1121511337 = phi i32 [ %print_list_next3136, %print_list_body3114 ], [ 1, %print_list_value3121.peel ]
  %print_list_comma_call3122 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base3124 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3125 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3124, i64 %65
  %list_value_base3126 = load ptr, ptr %list_value_base_slot3125, align 8
  %67 = sext i32 %storemerge1121511337 to i64
  %list_value_ptr3127 = getelementptr inbounds double, ptr %list_value_base3126, i64 %67
  %list_value3132 = load double, ptr %list_value_ptr3127, align 8
  %print_inline_number_call3134 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value3132)
  %print_list_next3136 = add nuw i32 %storemerge1121511337, 1
  %print_list_keep_going3117 = icmp ult i32 %print_list_next3136, %list_len3111
  br i1 %print_list_keep_going3117, label %print_list_body3114, label %print_list_after3115, !llvm.loop !9

print_list_after3115:                             ; preds = %print_list_body3114, %print_list_value3121.peel, %print_list3080
  %puts11216 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after3085

print_list_body3145:                              ; preds = %print_list_value3152.peel, %print_list_body3145
  %storemerge1121111335 = phi i32 [ %print_list_next3167, %print_list_body3145 ], [ 1, %print_list_value3152.peel ]
  %print_list_comma_call3153 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base3155 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3156 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3155, i64 %66
  %list_value_base3157 = load ptr, ptr %list_value_base_slot3156, align 8
  %68 = sext i32 %storemerge1121111335 to i64
  %list_value_ptr3158 = getelementptr inbounds double, ptr %list_value_base3157, i64 %68
  %list_value3163 = load double, ptr %list_value_ptr3158, align 8
  %print_inline_number_call3165 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value3163)
  %print_list_next3167 = add nuw i32 %storemerge1121111335, 1
  %print_list_keep_going3148 = icmp ult i32 %print_list_next3167, %list_len3142
  br i1 %print_list_keep_going3148, label %print_list_body3145, label %print_tuple_close3169, !llvm.loop !10

print_tuple_single_comma3168:                     ; preds = %print_list_value3152.peel
  %putchar11212 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3169

print_tuple_close3169:                            ; preds = %print_list_body3145, %print_tuple3081, %print_tuple_single_comma3168
  %puts11213 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after3085

list_table_grow3323:                              ; preds = %b472
  %list_table_is_empty3325 = icmp eq i32 %list_table_capacity3321, 0
  %list_table_doubled3326 = shl i32 %list_table_capacity3321, 1
  %list_table_new_capacity3327 = select i1 %list_table_is_empty3325, i32 256, i32 %list_table_doubled3326
  %list_table_ptr_bytes3328 = shl i32 %list_table_new_capacity3327, 3
  %list_table_i32_bytes3329 = shl i32 %list_table_new_capacity3327, 2
  %list_table_old3330 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3331 = tail call ptr @realloc(ptr %list_table_old3330, i32 %list_table_ptr_bytes3328)
  store ptr %list_table_new3331, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3332 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3333 = tail call ptr @realloc(ptr %list_table_old3332, i32 %list_table_ptr_bytes3328)
  store ptr %list_table_new3333, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3334 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3335 = tail call ptr @realloc(ptr %list_table_old3334, i32 %list_table_i32_bytes3329)
  store ptr %list_table_new3335, ptr @pyib_list_lengths, align 8
  %list_table_old3336 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3337 = tail call ptr @realloc(ptr %list_table_old3336, i32 %list_table_i32_bytes3329)
  store ptr %list_table_new3337, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3327, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3324

list_table_grow_after3324:                        ; preds = %list_table_grow3323, %b472
  %list_length_ptr_base3338 = load ptr, ptr @pyib_list_lengths, align 8
  %69 = sext i32 %list_id3319 to i64
  %list_length_ptr3339 = getelementptr inbounds i32, ptr %list_length_ptr_base3338, i64 %69
  store i32 0, ptr %list_length_ptr3339, align 4
  %list_capacity_ptr_base3340 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3341 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3340, i64 %69
  store i32 8, ptr %list_capacity_ptr3341, align 4
  %list_values_alloc3342 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3343 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3344 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3345 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3344, i64 %69
  %list_tag_base_slot_base3346 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3347 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3346, i64 %69
  store ptr %list_values_alloc3342, ptr %list_value_base_slot3345, align 8
  store ptr %list_tags_alloc3343, ptr %list_tag_base_slot3347, align 8
  %slice_in_range_pos335511342 = icmp sgt i32 %list_len3289, 0
  br i1 %slice_in_range_pos335511342, label %slice_loop_body3352, label %slice_loop_after3353

slice_loop_body3352:                              ; preds = %list_table_grow_after3324, %list_grow_after3379
  %storemerge1104011343 = phi i32 [ %slice_next3404, %list_grow_after3379 ], [ 0, %list_table_grow_after3324 ]
  %list_value_base_slot_base3359 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3360 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3359, i64 %17
  %list_value_base3361 = load ptr, ptr %list_value_base_slot3360, align 8
  %70 = sext i32 %storemerge1104011343 to i64
  %list_value_ptr3362 = getelementptr inbounds double, ptr %list_value_base3361, i64 %70
  %list_tag_base_slot_base3363 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3364 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3363, i64 %17
  %list_tag_base3365 = load ptr, ptr %list_tag_base_slot3364, align 8
  %list_tag_ptr3366 = getelementptr inbounds i32, ptr %list_tag_base3365, i64 %70
  %list_value3367 = load double, ptr %list_value_ptr3362, align 8
  %list_tag3368 = load i32, ptr %list_tag_ptr3366, align 4
  %list_length_ptr_base3370 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3371 = getelementptr inbounds i32, ptr %list_length_ptr_base3370, i64 %69
  %list_len3372 = load i32, ptr %list_length_ptr3371, align 4
  %list_capacity_ptr_base3374 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3375 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3374, i64 %69
  %list_capacity3376 = load i32, ptr %list_capacity_ptr3375, align 4
  %list_needs_growth3377.not = icmp ult i32 %list_len3372, %list_capacity3376
  br i1 %list_needs_growth3377.not, label %list_grow_after3379, label %list_grow3378

slice_loop_after3353:                             ; preds = %list_grow_after3379, %list_table_grow_after3324
  %list_length_ptr_base3428 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3429 = getelementptr inbounds i32, ptr %list_length_ptr_base3428, i64 %69
  %list_len3430 = load i32, ptr %list_length_ptr3429, align 4
  %len_f643431 = uitofp i32 %list_len3430 to double
  %print_number_call3581 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f643431)
  %list_length_ptr_base3605 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3606 = getelementptr inbounds i32, ptr %list_length_ptr_base3605, i64 %69
  %list_len3607 = load i32, ptr %list_length_ptr3606, align 4
  %list_iter_len_f643608 = uitofp i32 %list_len3607 to double
  %iter_has_next_pos362711349.not = icmp eq i32 %list_len3607, 0
  br i1 %iter_has_next_pos362711349.not, label %b566, label %for538_yield.lr.ph

for538_yield.lr.ph:                               ; preds = %slice_loop_after3353
  %71 = sext i32 %list_id3319 to i64
  br label %for538_yield

list_grow3378:                                    ; preds = %slice_loop_body3352
  %list_capacity_doubled3380 = shl i32 %list_capacity3376, 1
  %list_required_capacity3381 = add i32 %list_len3372, 1
  %list_new_capacity3383 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3380, i32 %list_required_capacity3381)
  %list_value_bytes3384 = shl i32 %list_new_capacity3383, 3
  %list_tag_bytes3385 = shl i32 %list_new_capacity3383, 2
  %list_value_base_slot3387 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3359, i64 %69
  %list_tag_base_slot3389 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3363, i64 %69
  %old_list_values3390 = load ptr, ptr %list_value_base_slot3387, align 8
  %old_list_tags3391 = load ptr, ptr %list_tag_base_slot3389, align 8
  %new_list_values3392 = tail call ptr @realloc(ptr %old_list_values3390, i32 %list_value_bytes3384)
  %new_list_tags3393 = tail call ptr @realloc(ptr %old_list_tags3391, i32 %list_tag_bytes3385)
  store ptr %new_list_values3392, ptr %list_value_base_slot3387, align 8
  store ptr %new_list_tags3393, ptr %list_tag_base_slot3389, align 8
  store i32 %list_new_capacity3383, ptr %list_capacity_ptr3375, align 4
  br label %list_grow_after3379

list_grow_after3379:                              ; preds = %list_grow3378, %slice_loop_body3352
  %list_value_base_slot_base3395 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3396 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3395, i64 %69
  %list_value_base3397 = load ptr, ptr %list_value_base_slot3396, align 8
  %72 = sext i32 %list_len3372 to i64
  %list_value_ptr3398 = getelementptr inbounds double, ptr %list_value_base3397, i64 %72
  %list_tag_base_slot_base3399 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3400 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3399, i64 %69
  %list_tag_base3401 = load ptr, ptr %list_tag_base_slot3400, align 8
  %list_tag_ptr3402 = getelementptr inbounds i32, ptr %list_tag_base3401, i64 %72
  store double %list_value3367, ptr %list_value_ptr3398, align 8
  store i32 %list_tag3368, ptr %list_tag_ptr3402, align 4
  %list_len_inc3403 = add i32 %list_len3372, 1
  store i32 %list_len_inc3403, ptr %list_length_ptr3371, align 4
  %slice_next3404 = add i32 %storemerge1104011343, 3
  %slice_in_range_pos3355 = icmp slt i32 %slice_next3404, %list_len3289
  br i1 %slice_in_range_pos3355, label %slice_loop_body3352, label %slice_loop_after3353

for538_yield:                                     ; preds = %for538_yield.lr.ph, %print_after3684
  %iter_next36301134811350 = phi double [ 0.000000e+00, %for538_yield.lr.ph ], [ %iter_next3630, %print_after3684 ]
  %iter_next3630 = fadd double %iter_next36301134811350, 1.000000e+00
  %container_iter_index3641 = fptoui double %iter_next36301134811350 to i32
  %list_value_base_slot_base3643 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3644 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3643, i64 %71
  %list_value_base3645 = load ptr, ptr %list_value_base_slot3644, align 8
  %73 = sext i32 %container_iter_index3641 to i64
  %list_value_ptr3646 = getelementptr inbounds double, ptr %list_value_base3645, i64 %73
  %list_tag_base_slot_base3647 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3648 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3647, i64 %71
  %list_tag_base3649 = load ptr, ptr %list_tag_base_slot3648, align 8
  %list_tag_ptr3650 = getelementptr inbounds i32, ptr %list_tag_base3649, i64 %73
  %list_value3651 = load double, ptr %list_value_ptr3646, align 8
  %list_tag3652 = load i32, ptr %list_tag_ptr3650, align 4
  switch i32 %list_tag3652, label %print_number3683 [
    i32 1, label %print_bool3677
    i32 5, label %print_list3679
    i32 7, label %print_tuple3680
    i32 6, label %print_dict3681
    i32 4, label %print_string3678
    i32 10, label %print_none3682
  ]

print_bool3677:                                   ; preds = %for538_yield
  %bool_true3696 = fcmp ueq double %list_value3651, 0.000000e+00
  br i1 %bool_true3696, label %print_false3698, label %print_true3697

print_string3678:                                 ; preds = %for538_yield
  %string_id3701 = fptoui double %list_value3651 to i32
  %string_ptrs_base3702 = load ptr, ptr @pyib_string_ptrs, align 8
  %74 = sext i32 %string_id3701 to i64
  %string_ptr_slot3703 = getelementptr inbounds ptr, ptr %string_ptrs_base3702, i64 %74
  %string_ptr3704 = load ptr, ptr %string_ptr_slot3703, align 8
  %puts11194 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3704)
  br label %print_after3684

print_list3679:                                   ; preds = %for538_yield
  %putchar11200 = tail call i32 @putchar(i32 91)
  %list_len_id3707 = fptoui double %list_value3651 to i32
  %list_length_ptr_base3708 = load ptr, ptr @pyib_list_lengths, align 8
  %75 = sext i32 %list_len_id3707 to i64
  %list_length_ptr3709 = getelementptr inbounds i32, ptr %list_length_ptr_base3708, i64 %75
  %list_len3710 = load i32, ptr %list_length_ptr3709, align 4
  %print_list_keep_going371611346.not = icmp eq i32 %list_len3710, 0
  br i1 %print_list_keep_going371611346.not, label %print_list_after3714, label %print_list_value3720.peel

print_list_value3720.peel:                        ; preds = %print_list3679
  %list_value_base_slot_base3723.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3724.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3723.peel, i64 %75
  %list_value_base3725.peel = load ptr, ptr %list_value_base_slot3724.peel, align 8
  %list_value3731.peel = load double, ptr %list_value_base3725.peel, align 8
  %print_inline_number_call3733.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value3731.peel)
  %print_list_keep_going3716.peel.not = icmp eq i32 %list_len3710, 1
  br i1 %print_list_keep_going3716.peel.not, label %print_list_after3714, label %print_list_body3713

print_tuple3680:                                  ; preds = %for538_yield
  %putchar11196 = tail call i32 @putchar(i32 40)
  %list_len_id3738 = fptoui double %list_value3651 to i32
  %list_length_ptr_base3739 = load ptr, ptr @pyib_list_lengths, align 8
  %76 = sext i32 %list_len_id3738 to i64
  %list_length_ptr3740 = getelementptr inbounds i32, ptr %list_length_ptr_base3739, i64 %76
  %list_len3741 = load i32, ptr %list_length_ptr3740, align 4
  %cond11502 = icmp eq i32 %list_len3741, 0
  br i1 %cond11502, label %print_tuple_close3768, label %print_list_value3751.peel

print_list_value3751.peel:                        ; preds = %print_tuple3680
  %list_value_base_slot_base3754.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3755.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3754.peel, i64 %76
  %list_value_base3756.peel = load ptr, ptr %list_value_base_slot3755.peel, align 8
  %list_value3762.peel = load double, ptr %list_value_base3756.peel, align 8
  %print_inline_number_call3764.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value3762.peel)
  %cond11503 = icmp eq i32 %list_len3741, 1
  br i1 %cond11503, label %print_tuple_single_comma3767, label %print_list_body3744

print_dict3681:                                   ; preds = %for538_yield
  %putchar11195 = tail call i32 @putchar(i32 123)
  unreachable

print_none3682:                                   ; preds = %for538_yield
  %puts11193 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after3684

print_number3683:                                 ; preds = %for538_yield
  %print_number_call3816 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value3651)
  br label %print_after3684

print_after3684:                                  ; preds = %print_number3683, %print_none3682, %print_tuple_close3768, %print_list_after3714, %print_string3678, %print_false3698, %print_true3697
  %iter_has_next_pos3627 = fcmp olt double %iter_next3630, %list_iter_len_f643608
  br i1 %iter_has_next_pos3627, label %for538_yield, label %b566

print_true3697:                                   ; preds = %print_bool3677
  %puts11204 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after3684

print_false3698:                                  ; preds = %print_bool3677
  %puts11203 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after3684

print_list_body3713:                              ; preds = %print_list_value3720.peel, %print_list_body3713
  %storemerge1120111347 = phi i32 [ %print_list_next3735, %print_list_body3713 ], [ 1, %print_list_value3720.peel ]
  %print_list_comma_call3721 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base3723 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3724 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3723, i64 %75
  %list_value_base3725 = load ptr, ptr %list_value_base_slot3724, align 8
  %77 = sext i32 %storemerge1120111347 to i64
  %list_value_ptr3726 = getelementptr inbounds double, ptr %list_value_base3725, i64 %77
  %list_value3731 = load double, ptr %list_value_ptr3726, align 8
  %print_inline_number_call3733 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value3731)
  %print_list_next3735 = add nuw i32 %storemerge1120111347, 1
  %print_list_keep_going3716 = icmp ult i32 %print_list_next3735, %list_len3710
  br i1 %print_list_keep_going3716, label %print_list_body3713, label %print_list_after3714, !llvm.loop !11

print_list_after3714:                             ; preds = %print_list_body3713, %print_list_value3720.peel, %print_list3679
  %puts11202 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after3684

print_list_body3744:                              ; preds = %print_list_value3751.peel, %print_list_body3744
  %storemerge1119711345 = phi i32 [ %print_list_next3766, %print_list_body3744 ], [ 1, %print_list_value3751.peel ]
  %print_list_comma_call3752 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base3754 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3755 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3754, i64 %76
  %list_value_base3756 = load ptr, ptr %list_value_base_slot3755, align 8
  %78 = sext i32 %storemerge1119711345 to i64
  %list_value_ptr3757 = getelementptr inbounds double, ptr %list_value_base3756, i64 %78
  %list_value3762 = load double, ptr %list_value_ptr3757, align 8
  %print_inline_number_call3764 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value3762)
  %print_list_next3766 = add nuw i32 %storemerge1119711345, 1
  %print_list_keep_going3747 = icmp ult i32 %print_list_next3766, %list_len3741
  br i1 %print_list_keep_going3747, label %print_list_body3744, label %print_tuple_close3768, !llvm.loop !12

print_tuple_single_comma3767:                     ; preds = %print_list_value3751.peel
  %putchar11198 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3768

print_tuple_close3768:                            ; preds = %print_list_body3744, %print_tuple3680, %print_tuple_single_comma3767
  %puts11199 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after3684

list_table_grow3922:                              ; preds = %b566
  %list_table_is_empty3924 = icmp eq i32 %list_table_capacity3920, 0
  %list_table_doubled3925 = shl i32 %list_table_capacity3920, 1
  %list_table_new_capacity3926 = select i1 %list_table_is_empty3924, i32 256, i32 %list_table_doubled3925
  %list_table_ptr_bytes3927 = shl i32 %list_table_new_capacity3926, 3
  %list_table_i32_bytes3928 = shl i32 %list_table_new_capacity3926, 2
  %list_table_old3929 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3930 = tail call ptr @realloc(ptr %list_table_old3929, i32 %list_table_ptr_bytes3927)
  store ptr %list_table_new3930, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3931 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3932 = tail call ptr @realloc(ptr %list_table_old3931, i32 %list_table_ptr_bytes3927)
  store ptr %list_table_new3932, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3933 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3934 = tail call ptr @realloc(ptr %list_table_old3933, i32 %list_table_i32_bytes3928)
  store ptr %list_table_new3934, ptr @pyib_list_lengths, align 8
  %list_table_old3935 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3936 = tail call ptr @realloc(ptr %list_table_old3935, i32 %list_table_i32_bytes3928)
  store ptr %list_table_new3936, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3926, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3923

list_table_grow_after3923:                        ; preds = %list_table_grow3922, %b566
  %list_length_ptr_base3937 = load ptr, ptr @pyib_list_lengths, align 8
  %79 = sext i32 %list_id3918 to i64
  %list_length_ptr3938 = getelementptr inbounds i32, ptr %list_length_ptr_base3937, i64 %79
  store i32 0, ptr %list_length_ptr3938, align 4
  %list_capacity_ptr_base3939 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3940 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3939, i64 %79
  store i32 8, ptr %list_capacity_ptr3940, align 4
  %list_values_alloc3941 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3942 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3943 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3944 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3943, i64 %79
  %list_tag_base_slot_base3945 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3946 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3945, i64 %79
  store ptr %list_values_alloc3941, ptr %list_value_base_slot3944, align 8
  store ptr %list_tags_alloc3942, ptr %list_tag_base_slot3946, align 8
  br label %slice_loop_body3951

slice_loop_body3951:                              ; preds = %list_table_grow_after3923, %list_grow_after3978
  %storemerge1104111353 = phi i32 [ %slice_next4003, %list_grow_after3978 ], [ %clamped_start3902, %list_table_grow_after3923 ]
  %list_value_base_slot_base3958 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3959 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3958, i64 %17
  %list_value_base3960 = load ptr, ptr %list_value_base_slot3959, align 8
  %80 = sext i32 %storemerge1104111353 to i64
  %list_value_ptr3961 = getelementptr inbounds double, ptr %list_value_base3960, i64 %80
  %list_tag_base_slot_base3962 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3963 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3962, i64 %17
  %list_tag_base3964 = load ptr, ptr %list_tag_base_slot3963, align 8
  %list_tag_ptr3965 = getelementptr inbounds i32, ptr %list_tag_base3964, i64 %80
  %list_value3966 = load double, ptr %list_value_ptr3961, align 8
  %list_tag3967 = load i32, ptr %list_tag_ptr3965, align 4
  %list_length_ptr_base3969 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3970 = getelementptr inbounds i32, ptr %list_length_ptr_base3969, i64 %79
  %list_len3971 = load i32, ptr %list_length_ptr3970, align 4
  %list_capacity_ptr_base3973 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3974 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3973, i64 %79
  %list_capacity3975 = load i32, ptr %list_capacity_ptr3974, align 4
  %list_needs_growth3976.not = icmp ult i32 %list_len3971, %list_capacity3975
  br i1 %list_needs_growth3976.not, label %list_grow_after3978, label %list_grow3977

slice_loop_after3952:                             ; preds = %list_grow_after3978
  %list_length_ptr_base4027 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4028 = getelementptr inbounds i32, ptr %list_length_ptr_base4027, i64 %79
  %list_len4029 = load i32, ptr %list_length_ptr4028, align 4
  %len_f644030 = uitofp i32 %list_len4029 to double
  %print_number_call4180 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f644030)
  %list_length_ptr_base4204 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4205 = getelementptr inbounds i32, ptr %list_length_ptr_base4204, i64 %79
  %list_len4206 = load i32, ptr %list_length_ptr4205, align 4
  %list_iter_len_f644207 = uitofp i32 %list_len4206 to double
  %iter_has_next_pos422611359.not = icmp eq i32 %list_len4206, 0
  br i1 %iter_has_next_pos422611359.not, label %b660, label %for632_yield.lr.ph

for632_yield.lr.ph:                               ; preds = %slice_loop_after3952
  %81 = sext i32 %list_id3918 to i64
  br label %for632_yield

list_grow3977:                                    ; preds = %slice_loop_body3951
  %list_capacity_doubled3979 = shl i32 %list_capacity3975, 1
  %list_required_capacity3980 = add i32 %list_len3971, 1
  %list_new_capacity3982 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3979, i32 %list_required_capacity3980)
  %list_value_bytes3983 = shl i32 %list_new_capacity3982, 3
  %list_tag_bytes3984 = shl i32 %list_new_capacity3982, 2
  %list_value_base_slot3986 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3958, i64 %79
  %list_tag_base_slot3988 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3962, i64 %79
  %old_list_values3989 = load ptr, ptr %list_value_base_slot3986, align 8
  %old_list_tags3990 = load ptr, ptr %list_tag_base_slot3988, align 8
  %new_list_values3991 = tail call ptr @realloc(ptr %old_list_values3989, i32 %list_value_bytes3983)
  %new_list_tags3992 = tail call ptr @realloc(ptr %old_list_tags3990, i32 %list_tag_bytes3984)
  store ptr %new_list_values3991, ptr %list_value_base_slot3986, align 8
  store ptr %new_list_tags3992, ptr %list_tag_base_slot3988, align 8
  store i32 %list_new_capacity3982, ptr %list_capacity_ptr3974, align 4
  br label %list_grow_after3978

list_grow_after3978:                              ; preds = %list_grow3977, %slice_loop_body3951
  %list_value_base_slot_base3994 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3995 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3994, i64 %79
  %list_value_base3996 = load ptr, ptr %list_value_base_slot3995, align 8
  %82 = sext i32 %list_len3971 to i64
  %list_value_ptr3997 = getelementptr inbounds double, ptr %list_value_base3996, i64 %82
  %list_tag_base_slot_base3998 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3999 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3998, i64 %79
  %list_tag_base4000 = load ptr, ptr %list_tag_base_slot3999, align 8
  %list_tag_ptr4001 = getelementptr inbounds i32, ptr %list_tag_base4000, i64 %82
  store double %list_value3966, ptr %list_value_ptr3997, align 8
  store i32 %list_tag3967, ptr %list_tag_ptr4001, align 4
  %list_len_inc4002 = add i32 %list_len3971, 1
  store i32 %list_len_inc4002, ptr %list_length_ptr3970, align 4
  %slice_next4003 = add nsw i32 %storemerge1104111353, -1
  %slice_in_range_neg3955 = icmp sgt i32 %slice_next4003, %clamped_end_hi3917
  br i1 %slice_in_range_neg3955, label %slice_loop_body3951, label %slice_loop_after3952

for632_yield:                                     ; preds = %for632_yield.lr.ph, %print_after4283
  %iter_next42291135811360 = phi double [ 0.000000e+00, %for632_yield.lr.ph ], [ %iter_next4229, %print_after4283 ]
  %iter_next4229 = fadd double %iter_next42291135811360, 1.000000e+00
  %container_iter_index4240 = fptoui double %iter_next42291135811360 to i32
  %list_value_base_slot_base4242 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4243 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4242, i64 %81
  %list_value_base4244 = load ptr, ptr %list_value_base_slot4243, align 8
  %83 = sext i32 %container_iter_index4240 to i64
  %list_value_ptr4245 = getelementptr inbounds double, ptr %list_value_base4244, i64 %83
  %list_tag_base_slot_base4246 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4247 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4246, i64 %81
  %list_tag_base4248 = load ptr, ptr %list_tag_base_slot4247, align 8
  %list_tag_ptr4249 = getelementptr inbounds i32, ptr %list_tag_base4248, i64 %83
  %list_value4250 = load double, ptr %list_value_ptr4245, align 8
  %list_tag4251 = load i32, ptr %list_tag_ptr4249, align 4
  switch i32 %list_tag4251, label %print_number4282 [
    i32 1, label %print_bool4276
    i32 5, label %print_list4278
    i32 7, label %print_tuple4279
    i32 6, label %print_dict4280
    i32 4, label %print_string4277
    i32 10, label %print_none4281
  ]

print_bool4276:                                   ; preds = %for632_yield
  %bool_true4295 = fcmp ueq double %list_value4250, 0.000000e+00
  br i1 %bool_true4295, label %print_false4297, label %print_true4296

print_string4277:                                 ; preds = %for632_yield
  %string_id4300 = fptoui double %list_value4250 to i32
  %string_ptrs_base4301 = load ptr, ptr @pyib_string_ptrs, align 8
  %84 = sext i32 %string_id4300 to i64
  %string_ptr_slot4302 = getelementptr inbounds ptr, ptr %string_ptrs_base4301, i64 %84
  %string_ptr4303 = load ptr, ptr %string_ptr_slot4302, align 8
  %puts11180 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr4303)
  br label %print_after4283

print_list4278:                                   ; preds = %for632_yield
  %putchar11186 = tail call i32 @putchar(i32 91)
  %list_len_id4306 = fptoui double %list_value4250 to i32
  %list_length_ptr_base4307 = load ptr, ptr @pyib_list_lengths, align 8
  %85 = sext i32 %list_len_id4306 to i64
  %list_length_ptr4308 = getelementptr inbounds i32, ptr %list_length_ptr_base4307, i64 %85
  %list_len4309 = load i32, ptr %list_length_ptr4308, align 4
  %print_list_keep_going431511356.not = icmp eq i32 %list_len4309, 0
  br i1 %print_list_keep_going431511356.not, label %print_list_after4313, label %print_list_value4319.peel

print_list_value4319.peel:                        ; preds = %print_list4278
  %list_value_base_slot_base4322.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4323.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4322.peel, i64 %85
  %list_value_base4324.peel = load ptr, ptr %list_value_base_slot4323.peel, align 8
  %list_value4330.peel = load double, ptr %list_value_base4324.peel, align 8
  %print_inline_number_call4332.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value4330.peel)
  %print_list_keep_going4315.peel.not = icmp eq i32 %list_len4309, 1
  br i1 %print_list_keep_going4315.peel.not, label %print_list_after4313, label %print_list_body4312

print_tuple4279:                                  ; preds = %for632_yield
  %putchar11182 = tail call i32 @putchar(i32 40)
  %list_len_id4337 = fptoui double %list_value4250 to i32
  %list_length_ptr_base4338 = load ptr, ptr @pyib_list_lengths, align 8
  %86 = sext i32 %list_len_id4337 to i64
  %list_length_ptr4339 = getelementptr inbounds i32, ptr %list_length_ptr_base4338, i64 %86
  %list_len4340 = load i32, ptr %list_length_ptr4339, align 4
  %cond11504 = icmp eq i32 %list_len4340, 0
  br i1 %cond11504, label %print_tuple_close4367, label %print_list_value4350.peel

print_list_value4350.peel:                        ; preds = %print_tuple4279
  %list_value_base_slot_base4353.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4354.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4353.peel, i64 %86
  %list_value_base4355.peel = load ptr, ptr %list_value_base_slot4354.peel, align 8
  %list_value4361.peel = load double, ptr %list_value_base4355.peel, align 8
  %print_inline_number_call4363.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value4361.peel)
  %cond11505 = icmp eq i32 %list_len4340, 1
  br i1 %cond11505, label %print_tuple_single_comma4366, label %print_list_body4343

print_dict4280:                                   ; preds = %for632_yield
  %putchar11181 = tail call i32 @putchar(i32 123)
  unreachable

print_none4281:                                   ; preds = %for632_yield
  %puts11179 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after4283

print_number4282:                                 ; preds = %for632_yield
  %print_number_call4415 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value4250)
  br label %print_after4283

print_after4283:                                  ; preds = %print_number4282, %print_none4281, %print_tuple_close4367, %print_list_after4313, %print_string4277, %print_false4297, %print_true4296
  %iter_has_next_pos4226 = fcmp olt double %iter_next4229, %list_iter_len_f644207
  br i1 %iter_has_next_pos4226, label %for632_yield, label %b660

print_true4296:                                   ; preds = %print_bool4276
  %puts11190 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after4283

print_false4297:                                  ; preds = %print_bool4276
  %puts11189 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after4283

print_list_body4312:                              ; preds = %print_list_value4319.peel, %print_list_body4312
  %storemerge1118711357 = phi i32 [ %print_list_next4334, %print_list_body4312 ], [ 1, %print_list_value4319.peel ]
  %print_list_comma_call4320 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base4322 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4323 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4322, i64 %85
  %list_value_base4324 = load ptr, ptr %list_value_base_slot4323, align 8
  %87 = sext i32 %storemerge1118711357 to i64
  %list_value_ptr4325 = getelementptr inbounds double, ptr %list_value_base4324, i64 %87
  %list_value4330 = load double, ptr %list_value_ptr4325, align 8
  %print_inline_number_call4332 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value4330)
  %print_list_next4334 = add nuw i32 %storemerge1118711357, 1
  %print_list_keep_going4315 = icmp ult i32 %print_list_next4334, %list_len4309
  br i1 %print_list_keep_going4315, label %print_list_body4312, label %print_list_after4313, !llvm.loop !13

print_list_after4313:                             ; preds = %print_list_body4312, %print_list_value4319.peel, %print_list4278
  %puts11188 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after4283

print_list_body4343:                              ; preds = %print_list_value4350.peel, %print_list_body4343
  %storemerge1118311355 = phi i32 [ %print_list_next4365, %print_list_body4343 ], [ 1, %print_list_value4350.peel ]
  %print_list_comma_call4351 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base4353 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4354 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4353, i64 %86
  %list_value_base4355 = load ptr, ptr %list_value_base_slot4354, align 8
  %88 = sext i32 %storemerge1118311355 to i64
  %list_value_ptr4356 = getelementptr inbounds double, ptr %list_value_base4355, i64 %88
  %list_value4361 = load double, ptr %list_value_ptr4356, align 8
  %print_inline_number_call4363 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value4361)
  %print_list_next4365 = add nuw i32 %storemerge1118311355, 1
  %print_list_keep_going4346 = icmp ult i32 %print_list_next4365, %list_len4340
  br i1 %print_list_keep_going4346, label %print_list_body4343, label %print_tuple_close4367, !llvm.loop !14

print_tuple_single_comma4366:                     ; preds = %print_list_value4350.peel
  %putchar11184 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4367

print_tuple_close4367:                            ; preds = %print_list_body4343, %print_tuple4279, %print_tuple_single_comma4366
  %puts11185 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after4283

list_table_grow4521:                              ; preds = %b660
  %list_table_is_empty4523 = icmp eq i32 %list_table_capacity4519, 0
  %list_table_doubled4524 = shl i32 %list_table_capacity4519, 1
  %list_table_new_capacity4525 = select i1 %list_table_is_empty4523, i32 256, i32 %list_table_doubled4524
  %list_table_ptr_bytes4526 = shl i32 %list_table_new_capacity4525, 3
  %list_table_i32_bytes4527 = shl i32 %list_table_new_capacity4525, 2
  %list_table_old4528 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4529 = tail call ptr @realloc(ptr %list_table_old4528, i32 %list_table_ptr_bytes4526)
  store ptr %list_table_new4529, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4530 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4531 = tail call ptr @realloc(ptr %list_table_old4530, i32 %list_table_ptr_bytes4526)
  store ptr %list_table_new4531, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4532 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4533 = tail call ptr @realloc(ptr %list_table_old4532, i32 %list_table_i32_bytes4527)
  store ptr %list_table_new4533, ptr @pyib_list_lengths, align 8
  %list_table_old4534 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4535 = tail call ptr @realloc(ptr %list_table_old4534, i32 %list_table_i32_bytes4527)
  store ptr %list_table_new4535, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4525, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4522

list_table_grow_after4522:                        ; preds = %list_table_grow4521, %b660
  %list_length_ptr_base4536 = load ptr, ptr @pyib_list_lengths, align 8
  %89 = sext i32 %list_id4517 to i64
  %list_length_ptr4537 = getelementptr inbounds i32, ptr %list_length_ptr_base4536, i64 %89
  store i32 0, ptr %list_length_ptr4537, align 4
  %list_capacity_ptr_base4538 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4539 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4538, i64 %89
  store i32 8, ptr %list_capacity_ptr4539, align 4
  %list_values_alloc4540 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4541 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4542 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4543 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4542, i64 %89
  %list_tag_base_slot_base4544 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4545 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4544, i64 %89
  store ptr %list_values_alloc4540, ptr %list_value_base_slot4543, align 8
  store ptr %list_tags_alloc4541, ptr %list_tag_base_slot4545, align 8
  br label %slice_loop_body4550

slice_loop_body4550:                              ; preds = %list_table_grow_after4522, %list_grow_after4577
  %storemerge1104211362 = phi i32 [ 7, %list_table_grow_after4522 ], [ %slice_next4602, %list_grow_after4577 ]
  %list_value_base_slot_base4557 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4558 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4557, i64 %17
  %list_value_base4559 = load ptr, ptr %list_value_base_slot4558, align 8
  %90 = sext i32 %storemerge1104211362 to i64
  %list_value_ptr4560 = getelementptr inbounds double, ptr %list_value_base4559, i64 %90
  %list_tag_base_slot_base4561 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4562 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4561, i64 %17
  %list_tag_base4563 = load ptr, ptr %list_tag_base_slot4562, align 8
  %list_tag_ptr4564 = getelementptr inbounds i32, ptr %list_tag_base4563, i64 %90
  %list_value4565 = load double, ptr %list_value_ptr4560, align 8
  %list_tag4566 = load i32, ptr %list_tag_ptr4564, align 4
  %list_length_ptr_base4568 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4569 = getelementptr inbounds i32, ptr %list_length_ptr_base4568, i64 %89
  %list_len4570 = load i32, ptr %list_length_ptr4569, align 4
  %list_capacity_ptr_base4572 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4573 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4572, i64 %89
  %list_capacity4574 = load i32, ptr %list_capacity_ptr4573, align 4
  %list_needs_growth4575.not = icmp ult i32 %list_len4570, %list_capacity4574
  br i1 %list_needs_growth4575.not, label %list_grow_after4577, label %list_grow4576

slice_loop_after4551:                             ; preds = %list_grow_after4577
  %list_length_ptr_base4626 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4627 = getelementptr inbounds i32, ptr %list_length_ptr_base4626, i64 %89
  %list_len4628 = load i32, ptr %list_length_ptr4627, align 4
  %len_f644629 = uitofp i32 %list_len4628 to double
  %print_number_call4779 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f644629)
  %list_length_ptr_base4803 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4804 = getelementptr inbounds i32, ptr %list_length_ptr_base4803, i64 %89
  %list_len4805 = load i32, ptr %list_length_ptr4804, align 4
  %list_iter_len_f644806 = uitofp i32 %list_len4805 to double
  %iter_has_next_pos482511368.not = icmp eq i32 %list_len4805, 0
  br i1 %iter_has_next_pos482511368.not, label %b754, label %for726_yield.lr.ph

for726_yield.lr.ph:                               ; preds = %slice_loop_after4551
  %91 = sext i32 %list_id4517 to i64
  br label %for726_yield

list_grow4576:                                    ; preds = %slice_loop_body4550
  %list_capacity_doubled4578 = shl i32 %list_capacity4574, 1
  %list_required_capacity4579 = add i32 %list_len4570, 1
  %list_new_capacity4581 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4578, i32 %list_required_capacity4579)
  %list_value_bytes4582 = shl i32 %list_new_capacity4581, 3
  %list_tag_bytes4583 = shl i32 %list_new_capacity4581, 2
  %list_value_base_slot4585 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4557, i64 %89
  %list_tag_base_slot4587 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4561, i64 %89
  %old_list_values4588 = load ptr, ptr %list_value_base_slot4585, align 8
  %old_list_tags4589 = load ptr, ptr %list_tag_base_slot4587, align 8
  %new_list_values4590 = tail call ptr @realloc(ptr %old_list_values4588, i32 %list_value_bytes4582)
  %new_list_tags4591 = tail call ptr @realloc(ptr %old_list_tags4589, i32 %list_tag_bytes4583)
  store ptr %new_list_values4590, ptr %list_value_base_slot4585, align 8
  store ptr %new_list_tags4591, ptr %list_tag_base_slot4587, align 8
  store i32 %list_new_capacity4581, ptr %list_capacity_ptr4573, align 4
  br label %list_grow_after4577

list_grow_after4577:                              ; preds = %list_grow4576, %slice_loop_body4550
  %list_value_base_slot_base4593 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4594 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4593, i64 %89
  %list_value_base4595 = load ptr, ptr %list_value_base_slot4594, align 8
  %92 = sext i32 %list_len4570 to i64
  %list_value_ptr4596 = getelementptr inbounds double, ptr %list_value_base4595, i64 %92
  %list_tag_base_slot_base4597 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4598 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4597, i64 %89
  %list_tag_base4599 = load ptr, ptr %list_tag_base_slot4598, align 8
  %list_tag_ptr4600 = getelementptr inbounds i32, ptr %list_tag_base4599, i64 %92
  store double %list_value4565, ptr %list_value_ptr4596, align 8
  store i32 %list_tag4566, ptr %list_tag_ptr4600, align 4
  %list_len_inc4601 = add i32 %list_len4570, 1
  store i32 %list_len_inc4601, ptr %list_length_ptr4569, align 4
  %slice_next4602 = add nsw i32 %storemerge1104211362, -1
  %slice_in_range_neg4554 = icmp sgt i32 %slice_next4602, %clamped_end_hi4516
  br i1 %slice_in_range_neg4554, label %slice_loop_body4550, label %slice_loop_after4551

for726_yield:                                     ; preds = %for726_yield.lr.ph, %print_after4882
  %iter_next48281136711369 = phi double [ 0.000000e+00, %for726_yield.lr.ph ], [ %iter_next4828, %print_after4882 ]
  %iter_next4828 = fadd double %iter_next48281136711369, 1.000000e+00
  %container_iter_index4839 = fptoui double %iter_next48281136711369 to i32
  %list_value_base_slot_base4841 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4842 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4841, i64 %91
  %list_value_base4843 = load ptr, ptr %list_value_base_slot4842, align 8
  %93 = sext i32 %container_iter_index4839 to i64
  %list_value_ptr4844 = getelementptr inbounds double, ptr %list_value_base4843, i64 %93
  %list_tag_base_slot_base4845 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4846 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4845, i64 %91
  %list_tag_base4847 = load ptr, ptr %list_tag_base_slot4846, align 8
  %list_tag_ptr4848 = getelementptr inbounds i32, ptr %list_tag_base4847, i64 %93
  %list_value4849 = load double, ptr %list_value_ptr4844, align 8
  %list_tag4850 = load i32, ptr %list_tag_ptr4848, align 4
  switch i32 %list_tag4850, label %print_number4881 [
    i32 1, label %print_bool4875
    i32 5, label %print_list4877
    i32 7, label %print_tuple4878
    i32 6, label %print_dict4879
    i32 4, label %print_string4876
    i32 10, label %print_none4880
  ]

print_bool4875:                                   ; preds = %for726_yield
  %bool_true4894 = fcmp ueq double %list_value4849, 0.000000e+00
  br i1 %bool_true4894, label %print_false4896, label %print_true4895

print_string4876:                                 ; preds = %for726_yield
  %string_id4899 = fptoui double %list_value4849 to i32
  %string_ptrs_base4900 = load ptr, ptr @pyib_string_ptrs, align 8
  %94 = sext i32 %string_id4899 to i64
  %string_ptr_slot4901 = getelementptr inbounds ptr, ptr %string_ptrs_base4900, i64 %94
  %string_ptr4902 = load ptr, ptr %string_ptr_slot4901, align 8
  %puts11166 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr4902)
  br label %print_after4882

print_list4877:                                   ; preds = %for726_yield
  %putchar11172 = tail call i32 @putchar(i32 91)
  %list_len_id4905 = fptoui double %list_value4849 to i32
  %list_length_ptr_base4906 = load ptr, ptr @pyib_list_lengths, align 8
  %95 = sext i32 %list_len_id4905 to i64
  %list_length_ptr4907 = getelementptr inbounds i32, ptr %list_length_ptr_base4906, i64 %95
  %list_len4908 = load i32, ptr %list_length_ptr4907, align 4
  %print_list_keep_going491411365.not = icmp eq i32 %list_len4908, 0
  br i1 %print_list_keep_going491411365.not, label %print_list_after4912, label %print_list_value4918.peel

print_list_value4918.peel:                        ; preds = %print_list4877
  %list_value_base_slot_base4921.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4922.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4921.peel, i64 %95
  %list_value_base4923.peel = load ptr, ptr %list_value_base_slot4922.peel, align 8
  %list_value4929.peel = load double, ptr %list_value_base4923.peel, align 8
  %print_inline_number_call4931.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value4929.peel)
  %print_list_keep_going4914.peel.not = icmp eq i32 %list_len4908, 1
  br i1 %print_list_keep_going4914.peel.not, label %print_list_after4912, label %print_list_body4911

print_tuple4878:                                  ; preds = %for726_yield
  %putchar11168 = tail call i32 @putchar(i32 40)
  %list_len_id4936 = fptoui double %list_value4849 to i32
  %list_length_ptr_base4937 = load ptr, ptr @pyib_list_lengths, align 8
  %96 = sext i32 %list_len_id4936 to i64
  %list_length_ptr4938 = getelementptr inbounds i32, ptr %list_length_ptr_base4937, i64 %96
  %list_len4939 = load i32, ptr %list_length_ptr4938, align 4
  %cond11506 = icmp eq i32 %list_len4939, 0
  br i1 %cond11506, label %print_tuple_close4966, label %print_list_value4949.peel

print_list_value4949.peel:                        ; preds = %print_tuple4878
  %list_value_base_slot_base4952.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4953.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4952.peel, i64 %96
  %list_value_base4954.peel = load ptr, ptr %list_value_base_slot4953.peel, align 8
  %list_value4960.peel = load double, ptr %list_value_base4954.peel, align 8
  %print_inline_number_call4962.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value4960.peel)
  %cond11507 = icmp eq i32 %list_len4939, 1
  br i1 %cond11507, label %print_tuple_single_comma4965, label %print_list_body4942

print_dict4879:                                   ; preds = %for726_yield
  %putchar11167 = tail call i32 @putchar(i32 123)
  unreachable

print_none4880:                                   ; preds = %for726_yield
  %puts11165 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after4882

print_number4881:                                 ; preds = %for726_yield
  %print_number_call5014 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value4849)
  br label %print_after4882

print_after4882:                                  ; preds = %print_number4881, %print_none4880, %print_tuple_close4966, %print_list_after4912, %print_string4876, %print_false4896, %print_true4895
  %iter_has_next_pos4825 = fcmp olt double %iter_next4828, %list_iter_len_f644806
  br i1 %iter_has_next_pos4825, label %for726_yield, label %b754

print_true4895:                                   ; preds = %print_bool4875
  %puts11176 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after4882

print_false4896:                                  ; preds = %print_bool4875
  %puts11175 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after4882

print_list_body4911:                              ; preds = %print_list_value4918.peel, %print_list_body4911
  %storemerge1117311366 = phi i32 [ %print_list_next4933, %print_list_body4911 ], [ 1, %print_list_value4918.peel ]
  %print_list_comma_call4919 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base4921 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4922 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4921, i64 %95
  %list_value_base4923 = load ptr, ptr %list_value_base_slot4922, align 8
  %97 = sext i32 %storemerge1117311366 to i64
  %list_value_ptr4924 = getelementptr inbounds double, ptr %list_value_base4923, i64 %97
  %list_value4929 = load double, ptr %list_value_ptr4924, align 8
  %print_inline_number_call4931 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value4929)
  %print_list_next4933 = add nuw i32 %storemerge1117311366, 1
  %print_list_keep_going4914 = icmp ult i32 %print_list_next4933, %list_len4908
  br i1 %print_list_keep_going4914, label %print_list_body4911, label %print_list_after4912, !llvm.loop !15

print_list_after4912:                             ; preds = %print_list_body4911, %print_list_value4918.peel, %print_list4877
  %puts11174 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after4882

print_list_body4942:                              ; preds = %print_list_value4949.peel, %print_list_body4942
  %storemerge1116911364 = phi i32 [ %print_list_next4964, %print_list_body4942 ], [ 1, %print_list_value4949.peel ]
  %print_list_comma_call4950 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base4952 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4953 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4952, i64 %96
  %list_value_base4954 = load ptr, ptr %list_value_base_slot4953, align 8
  %98 = sext i32 %storemerge1116911364 to i64
  %list_value_ptr4955 = getelementptr inbounds double, ptr %list_value_base4954, i64 %98
  %list_value4960 = load double, ptr %list_value_ptr4955, align 8
  %print_inline_number_call4962 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value4960)
  %print_list_next4964 = add nuw i32 %storemerge1116911364, 1
  %print_list_keep_going4945 = icmp ult i32 %print_list_next4964, %list_len4939
  br i1 %print_list_keep_going4945, label %print_list_body4942, label %print_tuple_close4966, !llvm.loop !16

print_tuple_single_comma4965:                     ; preds = %print_list_value4949.peel
  %putchar11170 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4966

print_tuple_close4966:                            ; preds = %print_list_body4942, %print_tuple4878, %print_tuple_single_comma4965
  %puts11171 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after4882

list_table_grow5120:                              ; preds = %b754
  %list_table_is_empty5122 = icmp eq i32 %list_table_capacity5118, 0
  %list_table_doubled5123 = shl i32 %list_table_capacity5118, 1
  %list_table_new_capacity5124 = select i1 %list_table_is_empty5122, i32 256, i32 %list_table_doubled5123
  %list_table_ptr_bytes5125 = shl i32 %list_table_new_capacity5124, 3
  %list_table_i32_bytes5126 = shl i32 %list_table_new_capacity5124, 2
  %list_table_old5127 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new5128 = tail call ptr @realloc(ptr %list_table_old5127, i32 %list_table_ptr_bytes5125)
  store ptr %list_table_new5128, ptr @pyib_list_value_ptrs, align 8
  %list_table_old5129 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new5130 = tail call ptr @realloc(ptr %list_table_old5129, i32 %list_table_ptr_bytes5125)
  store ptr %list_table_new5130, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old5131 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new5132 = tail call ptr @realloc(ptr %list_table_old5131, i32 %list_table_i32_bytes5126)
  store ptr %list_table_new5132, ptr @pyib_list_lengths, align 8
  %list_table_old5133 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new5134 = tail call ptr @realloc(ptr %list_table_old5133, i32 %list_table_i32_bytes5126)
  store ptr %list_table_new5134, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity5124, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after5121

list_table_grow_after5121:                        ; preds = %list_table_grow5120, %b754
  %list_length_ptr_base5135 = load ptr, ptr @pyib_list_lengths, align 8
  %99 = sext i32 %list_id5116 to i64
  %list_length_ptr5136 = getelementptr inbounds i32, ptr %list_length_ptr_base5135, i64 %99
  store i32 0, ptr %list_length_ptr5136, align 4
  %list_capacity_ptr_base5137 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5138 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5137, i64 %99
  store i32 8, ptr %list_capacity_ptr5138, align 4
  %list_values_alloc5139 = tail call ptr @malloc(i32 64)
  %list_tags_alloc5140 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base5141 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5142 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5141, i64 %99
  %list_tag_base_slot_base5143 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5144 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5143, i64 %99
  store ptr %list_values_alloc5139, ptr %list_value_base_slot5142, align 8
  store ptr %list_tags_alloc5140, ptr %list_tag_base_slot5144, align 8
  br label %slice_loop_body5149

slice_loop_body5149:                              ; preds = %list_table_grow_after5121, %list_grow_after5176
  %storemerge1104311371 = phi i32 [ 6, %list_table_grow_after5121 ], [ %slice_next5201, %list_grow_after5176 ]
  %list_value_base_slot_base5156 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5157 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5156, i64 %17
  %list_value_base5158 = load ptr, ptr %list_value_base_slot5157, align 8
  %100 = sext i32 %storemerge1104311371 to i64
  %list_value_ptr5159 = getelementptr inbounds double, ptr %list_value_base5158, i64 %100
  %list_tag_base_slot_base5160 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5161 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5160, i64 %17
  %list_tag_base5162 = load ptr, ptr %list_tag_base_slot5161, align 8
  %list_tag_ptr5163 = getelementptr inbounds i32, ptr %list_tag_base5162, i64 %100
  %list_value5164 = load double, ptr %list_value_ptr5159, align 8
  %list_tag5165 = load i32, ptr %list_tag_ptr5163, align 4
  %list_length_ptr_base5167 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5168 = getelementptr inbounds i32, ptr %list_length_ptr_base5167, i64 %99
  %list_len5169 = load i32, ptr %list_length_ptr5168, align 4
  %list_capacity_ptr_base5171 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5172 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5171, i64 %99
  %list_capacity5173 = load i32, ptr %list_capacity_ptr5172, align 4
  %list_needs_growth5174.not = icmp ult i32 %list_len5169, %list_capacity5173
  br i1 %list_needs_growth5174.not, label %list_grow_after5176, label %list_grow5175

slice_loop_after5150:                             ; preds = %list_grow_after5176
  %list_length_ptr_base5225 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5226 = getelementptr inbounds i32, ptr %list_length_ptr_base5225, i64 %99
  %list_len5227 = load i32, ptr %list_length_ptr5226, align 4
  %len_f645228 = uitofp i32 %list_len5227 to double
  %print_number_call5378 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f645228)
  %list_length_ptr_base5402 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5403 = getelementptr inbounds i32, ptr %list_length_ptr_base5402, i64 %99
  %list_len5404 = load i32, ptr %list_length_ptr5403, align 4
  %list_iter_len_f645405 = uitofp i32 %list_len5404 to double
  %iter_has_next_pos542411377.not = icmp eq i32 %list_len5404, 0
  br i1 %iter_has_next_pos542411377.not, label %b848, label %for820_yield.lr.ph

for820_yield.lr.ph:                               ; preds = %slice_loop_after5150
  %101 = sext i32 %list_id5116 to i64
  br label %for820_yield

list_grow5175:                                    ; preds = %slice_loop_body5149
  %list_capacity_doubled5177 = shl i32 %list_capacity5173, 1
  %list_required_capacity5178 = add i32 %list_len5169, 1
  %list_new_capacity5180 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled5177, i32 %list_required_capacity5178)
  %list_value_bytes5181 = shl i32 %list_new_capacity5180, 3
  %list_tag_bytes5182 = shl i32 %list_new_capacity5180, 2
  %list_value_base_slot5184 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5156, i64 %99
  %list_tag_base_slot5186 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5160, i64 %99
  %old_list_values5187 = load ptr, ptr %list_value_base_slot5184, align 8
  %old_list_tags5188 = load ptr, ptr %list_tag_base_slot5186, align 8
  %new_list_values5189 = tail call ptr @realloc(ptr %old_list_values5187, i32 %list_value_bytes5181)
  %new_list_tags5190 = tail call ptr @realloc(ptr %old_list_tags5188, i32 %list_tag_bytes5182)
  store ptr %new_list_values5189, ptr %list_value_base_slot5184, align 8
  store ptr %new_list_tags5190, ptr %list_tag_base_slot5186, align 8
  store i32 %list_new_capacity5180, ptr %list_capacity_ptr5172, align 4
  br label %list_grow_after5176

list_grow_after5176:                              ; preds = %list_grow5175, %slice_loop_body5149
  %list_value_base_slot_base5192 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5193 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5192, i64 %99
  %list_value_base5194 = load ptr, ptr %list_value_base_slot5193, align 8
  %102 = sext i32 %list_len5169 to i64
  %list_value_ptr5195 = getelementptr inbounds double, ptr %list_value_base5194, i64 %102
  %list_tag_base_slot_base5196 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5197 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5196, i64 %99
  %list_tag_base5198 = load ptr, ptr %list_tag_base_slot5197, align 8
  %list_tag_ptr5199 = getelementptr inbounds i32, ptr %list_tag_base5198, i64 %102
  store double %list_value5164, ptr %list_value_ptr5195, align 8
  store i32 %list_tag5165, ptr %list_tag_ptr5199, align 4
  %list_len_inc5200 = add i32 %list_len5169, 1
  store i32 %list_len_inc5200, ptr %list_length_ptr5168, align 4
  %slice_next5201 = add nsw i32 %storemerge1104311371, -1
  %slice_in_range_neg5153 = icmp sgt i32 %slice_next5201, %clamped_end_hi5115
  br i1 %slice_in_range_neg5153, label %slice_loop_body5149, label %slice_loop_after5150

for820_yield:                                     ; preds = %for820_yield.lr.ph, %print_after5481
  %iter_next54271137611378 = phi double [ 0.000000e+00, %for820_yield.lr.ph ], [ %iter_next5427, %print_after5481 ]
  %iter_next5427 = fadd double %iter_next54271137611378, 1.000000e+00
  %container_iter_index5438 = fptoui double %iter_next54271137611378 to i32
  %list_value_base_slot_base5440 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5441 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5440, i64 %101
  %list_value_base5442 = load ptr, ptr %list_value_base_slot5441, align 8
  %103 = sext i32 %container_iter_index5438 to i64
  %list_value_ptr5443 = getelementptr inbounds double, ptr %list_value_base5442, i64 %103
  %list_tag_base_slot_base5444 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5445 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5444, i64 %101
  %list_tag_base5446 = load ptr, ptr %list_tag_base_slot5445, align 8
  %list_tag_ptr5447 = getelementptr inbounds i32, ptr %list_tag_base5446, i64 %103
  %list_value5448 = load double, ptr %list_value_ptr5443, align 8
  %list_tag5449 = load i32, ptr %list_tag_ptr5447, align 4
  switch i32 %list_tag5449, label %print_number5480 [
    i32 1, label %print_bool5474
    i32 5, label %print_list5476
    i32 7, label %print_tuple5477
    i32 6, label %print_dict5478
    i32 4, label %print_string5475
    i32 10, label %print_none5479
  ]

print_bool5474:                                   ; preds = %for820_yield
  %bool_true5493 = fcmp ueq double %list_value5448, 0.000000e+00
  br i1 %bool_true5493, label %print_false5495, label %print_true5494

print_string5475:                                 ; preds = %for820_yield
  %string_id5498 = fptoui double %list_value5448 to i32
  %string_ptrs_base5499 = load ptr, ptr @pyib_string_ptrs, align 8
  %104 = sext i32 %string_id5498 to i64
  %string_ptr_slot5500 = getelementptr inbounds ptr, ptr %string_ptrs_base5499, i64 %104
  %string_ptr5501 = load ptr, ptr %string_ptr_slot5500, align 8
  %puts11152 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr5501)
  br label %print_after5481

print_list5476:                                   ; preds = %for820_yield
  %putchar11158 = tail call i32 @putchar(i32 91)
  %list_len_id5504 = fptoui double %list_value5448 to i32
  %list_length_ptr_base5505 = load ptr, ptr @pyib_list_lengths, align 8
  %105 = sext i32 %list_len_id5504 to i64
  %list_length_ptr5506 = getelementptr inbounds i32, ptr %list_length_ptr_base5505, i64 %105
  %list_len5507 = load i32, ptr %list_length_ptr5506, align 4
  %print_list_keep_going551311374.not = icmp eq i32 %list_len5507, 0
  br i1 %print_list_keep_going551311374.not, label %print_list_after5511, label %print_list_value5517.peel

print_list_value5517.peel:                        ; preds = %print_list5476
  %list_value_base_slot_base5520.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5521.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5520.peel, i64 %105
  %list_value_base5522.peel = load ptr, ptr %list_value_base_slot5521.peel, align 8
  %list_value5528.peel = load double, ptr %list_value_base5522.peel, align 8
  %print_inline_number_call5530.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value5528.peel)
  %print_list_keep_going5513.peel.not = icmp eq i32 %list_len5507, 1
  br i1 %print_list_keep_going5513.peel.not, label %print_list_after5511, label %print_list_body5510

print_tuple5477:                                  ; preds = %for820_yield
  %putchar11154 = tail call i32 @putchar(i32 40)
  %list_len_id5535 = fptoui double %list_value5448 to i32
  %list_length_ptr_base5536 = load ptr, ptr @pyib_list_lengths, align 8
  %106 = sext i32 %list_len_id5535 to i64
  %list_length_ptr5537 = getelementptr inbounds i32, ptr %list_length_ptr_base5536, i64 %106
  %list_len5538 = load i32, ptr %list_length_ptr5537, align 4
  %cond11508 = icmp eq i32 %list_len5538, 0
  br i1 %cond11508, label %print_tuple_close5565, label %print_list_value5548.peel

print_list_value5548.peel:                        ; preds = %print_tuple5477
  %list_value_base_slot_base5551.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5552.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5551.peel, i64 %106
  %list_value_base5553.peel = load ptr, ptr %list_value_base_slot5552.peel, align 8
  %list_value5559.peel = load double, ptr %list_value_base5553.peel, align 8
  %print_inline_number_call5561.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value5559.peel)
  %cond11509 = icmp eq i32 %list_len5538, 1
  br i1 %cond11509, label %print_tuple_single_comma5564, label %print_list_body5541

print_dict5478:                                   ; preds = %for820_yield
  %putchar11153 = tail call i32 @putchar(i32 123)
  unreachable

print_none5479:                                   ; preds = %for820_yield
  %puts11151 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after5481

print_number5480:                                 ; preds = %for820_yield
  %print_number_call5613 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value5448)
  br label %print_after5481

print_after5481:                                  ; preds = %print_number5480, %print_none5479, %print_tuple_close5565, %print_list_after5511, %print_string5475, %print_false5495, %print_true5494
  %iter_has_next_pos5424 = fcmp olt double %iter_next5427, %list_iter_len_f645405
  br i1 %iter_has_next_pos5424, label %for820_yield, label %b848

print_true5494:                                   ; preds = %print_bool5474
  %puts11162 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after5481

print_false5495:                                  ; preds = %print_bool5474
  %puts11161 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after5481

print_list_body5510:                              ; preds = %print_list_value5517.peel, %print_list_body5510
  %storemerge1115911375 = phi i32 [ %print_list_next5532, %print_list_body5510 ], [ 1, %print_list_value5517.peel ]
  %print_list_comma_call5518 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base5520 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5521 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5520, i64 %105
  %list_value_base5522 = load ptr, ptr %list_value_base_slot5521, align 8
  %107 = sext i32 %storemerge1115911375 to i64
  %list_value_ptr5523 = getelementptr inbounds double, ptr %list_value_base5522, i64 %107
  %list_value5528 = load double, ptr %list_value_ptr5523, align 8
  %print_inline_number_call5530 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value5528)
  %print_list_next5532 = add nuw i32 %storemerge1115911375, 1
  %print_list_keep_going5513 = icmp ult i32 %print_list_next5532, %list_len5507
  br i1 %print_list_keep_going5513, label %print_list_body5510, label %print_list_after5511, !llvm.loop !17

print_list_after5511:                             ; preds = %print_list_body5510, %print_list_value5517.peel, %print_list5476
  %puts11160 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after5481

print_list_body5541:                              ; preds = %print_list_value5548.peel, %print_list_body5541
  %storemerge1115511373 = phi i32 [ %print_list_next5563, %print_list_body5541 ], [ 1, %print_list_value5548.peel ]
  %print_list_comma_call5549 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base5551 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5552 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5551, i64 %106
  %list_value_base5553 = load ptr, ptr %list_value_base_slot5552, align 8
  %108 = sext i32 %storemerge1115511373 to i64
  %list_value_ptr5554 = getelementptr inbounds double, ptr %list_value_base5553, i64 %108
  %list_value5559 = load double, ptr %list_value_ptr5554, align 8
  %print_inline_number_call5561 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value5559)
  %print_list_next5563 = add nuw i32 %storemerge1115511373, 1
  %print_list_keep_going5544 = icmp ult i32 %print_list_next5563, %list_len5538
  br i1 %print_list_keep_going5544, label %print_list_body5541, label %print_tuple_close5565, !llvm.loop !18

print_tuple_single_comma5564:                     ; preds = %print_list_value5548.peel
  %putchar11156 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close5565

print_tuple_close5565:                            ; preds = %print_list_body5541, %print_tuple5477, %print_tuple_single_comma5564
  %puts11157 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after5481

list_table_grow5719:                              ; preds = %b848
  %list_table_is_empty5721 = icmp eq i32 %list_table_capacity5717, 0
  %list_table_doubled5722 = shl i32 %list_table_capacity5717, 1
  %list_table_new_capacity5723 = select i1 %list_table_is_empty5721, i32 256, i32 %list_table_doubled5722
  %list_table_ptr_bytes5724 = shl i32 %list_table_new_capacity5723, 3
  %list_table_i32_bytes5725 = shl i32 %list_table_new_capacity5723, 2
  %list_table_old5726 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new5727 = tail call ptr @realloc(ptr %list_table_old5726, i32 %list_table_ptr_bytes5724)
  store ptr %list_table_new5727, ptr @pyib_list_value_ptrs, align 8
  %list_table_old5728 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new5729 = tail call ptr @realloc(ptr %list_table_old5728, i32 %list_table_ptr_bytes5724)
  store ptr %list_table_new5729, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old5730 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new5731 = tail call ptr @realloc(ptr %list_table_old5730, i32 %list_table_i32_bytes5725)
  store ptr %list_table_new5731, ptr @pyib_list_lengths, align 8
  %list_table_old5732 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new5733 = tail call ptr @realloc(ptr %list_table_old5732, i32 %list_table_i32_bytes5725)
  store ptr %list_table_new5733, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity5723, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after5720

list_table_grow_after5720:                        ; preds = %list_table_grow5719, %b848
  %list_length_ptr_base5734 = load ptr, ptr @pyib_list_lengths, align 8
  %109 = sext i32 %list_id5715 to i64
  %list_length_ptr5735 = getelementptr inbounds i32, ptr %list_length_ptr_base5734, i64 %109
  store i32 0, ptr %list_length_ptr5735, align 4
  %list_capacity_ptr_base5736 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5737 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5736, i64 %109
  store i32 8, ptr %list_capacity_ptr5737, align 4
  %list_values_alloc5738 = tail call ptr @malloc(i32 64)
  %list_tags_alloc5739 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base5740 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5741 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5740, i64 %109
  %list_tag_base_slot_base5742 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5743 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5742, i64 %109
  store ptr %list_values_alloc5738, ptr %list_value_base_slot5741, align 8
  store ptr %list_tags_alloc5739, ptr %list_tag_base_slot5743, align 8
  %slice_in_range_neg575211380 = icmp sgt i32 %clamped_start5699, %clamped_end_hi5714
  br i1 %slice_in_range_neg575211380, label %slice_loop_body5748, label %slice_loop_after5749

slice_loop_body5748:                              ; preds = %list_table_grow_after5720, %list_grow_after5775
  %storemerge1104411381 = phi i32 [ %slice_next5800, %list_grow_after5775 ], [ %clamped_start5699, %list_table_grow_after5720 ]
  %list_value_base_slot_base5755 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5756 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5755, i64 %17
  %list_value_base5757 = load ptr, ptr %list_value_base_slot5756, align 8
  %110 = sext i32 %storemerge1104411381 to i64
  %list_value_ptr5758 = getelementptr inbounds double, ptr %list_value_base5757, i64 %110
  %list_tag_base_slot_base5759 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5760 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5759, i64 %17
  %list_tag_base5761 = load ptr, ptr %list_tag_base_slot5760, align 8
  %list_tag_ptr5762 = getelementptr inbounds i32, ptr %list_tag_base5761, i64 %110
  %list_value5763 = load double, ptr %list_value_ptr5758, align 8
  %list_tag5764 = load i32, ptr %list_tag_ptr5762, align 4
  %list_length_ptr_base5766 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5767 = getelementptr inbounds i32, ptr %list_length_ptr_base5766, i64 %109
  %list_len5768 = load i32, ptr %list_length_ptr5767, align 4
  %list_capacity_ptr_base5770 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5771 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5770, i64 %109
  %list_capacity5772 = load i32, ptr %list_capacity_ptr5771, align 4
  %list_needs_growth5773.not = icmp ult i32 %list_len5768, %list_capacity5772
  br i1 %list_needs_growth5773.not, label %list_grow_after5775, label %list_grow5774

slice_loop_after5749:                             ; preds = %list_grow_after5775, %list_table_grow_after5720
  %list_length_ptr_base5824 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5825 = getelementptr inbounds i32, ptr %list_length_ptr_base5824, i64 %109
  %list_len5826 = load i32, ptr %list_length_ptr5825, align 4
  %len_f645827 = uitofp i32 %list_len5826 to double
  %print_number_call5977 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f645827)
  %list_length_ptr_base6001 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6002 = getelementptr inbounds i32, ptr %list_length_ptr_base6001, i64 %109
  %list_len6003 = load i32, ptr %list_length_ptr6002, align 4
  %list_iter_len_f646004 = uitofp i32 %list_len6003 to double
  %iter_has_next_pos602311387.not = icmp eq i32 %list_len6003, 0
  br i1 %iter_has_next_pos602311387.not, label %b942, label %for914_yield.lr.ph

for914_yield.lr.ph:                               ; preds = %slice_loop_after5749
  %111 = sext i32 %list_id5715 to i64
  br label %for914_yield

list_grow5774:                                    ; preds = %slice_loop_body5748
  %list_capacity_doubled5776 = shl i32 %list_capacity5772, 1
  %list_required_capacity5777 = add i32 %list_len5768, 1
  %list_new_capacity5779 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled5776, i32 %list_required_capacity5777)
  %list_value_bytes5780 = shl i32 %list_new_capacity5779, 3
  %list_tag_bytes5781 = shl i32 %list_new_capacity5779, 2
  %list_value_base_slot5783 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5755, i64 %109
  %list_tag_base_slot5785 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5759, i64 %109
  %old_list_values5786 = load ptr, ptr %list_value_base_slot5783, align 8
  %old_list_tags5787 = load ptr, ptr %list_tag_base_slot5785, align 8
  %new_list_values5788 = tail call ptr @realloc(ptr %old_list_values5786, i32 %list_value_bytes5780)
  %new_list_tags5789 = tail call ptr @realloc(ptr %old_list_tags5787, i32 %list_tag_bytes5781)
  store ptr %new_list_values5788, ptr %list_value_base_slot5783, align 8
  store ptr %new_list_tags5789, ptr %list_tag_base_slot5785, align 8
  store i32 %list_new_capacity5779, ptr %list_capacity_ptr5771, align 4
  br label %list_grow_after5775

list_grow_after5775:                              ; preds = %list_grow5774, %slice_loop_body5748
  %list_value_base_slot_base5791 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5792 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5791, i64 %109
  %list_value_base5793 = load ptr, ptr %list_value_base_slot5792, align 8
  %112 = sext i32 %list_len5768 to i64
  %list_value_ptr5794 = getelementptr inbounds double, ptr %list_value_base5793, i64 %112
  %list_tag_base_slot_base5795 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5796 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5795, i64 %109
  %list_tag_base5797 = load ptr, ptr %list_tag_base_slot5796, align 8
  %list_tag_ptr5798 = getelementptr inbounds i32, ptr %list_tag_base5797, i64 %112
  store double %list_value5763, ptr %list_value_ptr5794, align 8
  store i32 %list_tag5764, ptr %list_tag_ptr5798, align 4
  %list_len_inc5799 = add i32 %list_len5768, 1
  store i32 %list_len_inc5799, ptr %list_length_ptr5767, align 4
  %slice_next5800 = add nsw i32 %storemerge1104411381, -1
  %slice_in_range_neg5752 = icmp sgt i32 %slice_next5800, %clamped_end_hi5714
  br i1 %slice_in_range_neg5752, label %slice_loop_body5748, label %slice_loop_after5749

for914_yield:                                     ; preds = %for914_yield.lr.ph, %print_after6080
  %iter_next60261138611388 = phi double [ 0.000000e+00, %for914_yield.lr.ph ], [ %iter_next6026, %print_after6080 ]
  %iter_next6026 = fadd double %iter_next60261138611388, 1.000000e+00
  %container_iter_index6037 = fptoui double %iter_next60261138611388 to i32
  %list_value_base_slot_base6039 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6040 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6039, i64 %111
  %list_value_base6041 = load ptr, ptr %list_value_base_slot6040, align 8
  %113 = sext i32 %container_iter_index6037 to i64
  %list_value_ptr6042 = getelementptr inbounds double, ptr %list_value_base6041, i64 %113
  %list_tag_base_slot_base6043 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6044 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6043, i64 %111
  %list_tag_base6045 = load ptr, ptr %list_tag_base_slot6044, align 8
  %list_tag_ptr6046 = getelementptr inbounds i32, ptr %list_tag_base6045, i64 %113
  %list_value6047 = load double, ptr %list_value_ptr6042, align 8
  %list_tag6048 = load i32, ptr %list_tag_ptr6046, align 4
  switch i32 %list_tag6048, label %print_number6079 [
    i32 1, label %print_bool6073
    i32 5, label %print_list6075
    i32 7, label %print_tuple6076
    i32 6, label %print_dict6077
    i32 4, label %print_string6074
    i32 10, label %print_none6078
  ]

print_bool6073:                                   ; preds = %for914_yield
  %bool_true6092 = fcmp ueq double %list_value6047, 0.000000e+00
  br i1 %bool_true6092, label %print_false6094, label %print_true6093

print_string6074:                                 ; preds = %for914_yield
  %string_id6097 = fptoui double %list_value6047 to i32
  %string_ptrs_base6098 = load ptr, ptr @pyib_string_ptrs, align 8
  %114 = sext i32 %string_id6097 to i64
  %string_ptr_slot6099 = getelementptr inbounds ptr, ptr %string_ptrs_base6098, i64 %114
  %string_ptr6100 = load ptr, ptr %string_ptr_slot6099, align 8
  %puts11138 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr6100)
  br label %print_after6080

print_list6075:                                   ; preds = %for914_yield
  %putchar11144 = tail call i32 @putchar(i32 91)
  %list_len_id6103 = fptoui double %list_value6047 to i32
  %list_length_ptr_base6104 = load ptr, ptr @pyib_list_lengths, align 8
  %115 = sext i32 %list_len_id6103 to i64
  %list_length_ptr6105 = getelementptr inbounds i32, ptr %list_length_ptr_base6104, i64 %115
  %list_len6106 = load i32, ptr %list_length_ptr6105, align 4
  %print_list_keep_going611211384.not = icmp eq i32 %list_len6106, 0
  br i1 %print_list_keep_going611211384.not, label %print_list_after6110, label %print_list_value6116.peel

print_list_value6116.peel:                        ; preds = %print_list6075
  %list_value_base_slot_base6119.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6120.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6119.peel, i64 %115
  %list_value_base6121.peel = load ptr, ptr %list_value_base_slot6120.peel, align 8
  %list_value6127.peel = load double, ptr %list_value_base6121.peel, align 8
  %print_inline_number_call6129.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value6127.peel)
  %print_list_keep_going6112.peel.not = icmp eq i32 %list_len6106, 1
  br i1 %print_list_keep_going6112.peel.not, label %print_list_after6110, label %print_list_body6109

print_tuple6076:                                  ; preds = %for914_yield
  %putchar11140 = tail call i32 @putchar(i32 40)
  %list_len_id6134 = fptoui double %list_value6047 to i32
  %list_length_ptr_base6135 = load ptr, ptr @pyib_list_lengths, align 8
  %116 = sext i32 %list_len_id6134 to i64
  %list_length_ptr6136 = getelementptr inbounds i32, ptr %list_length_ptr_base6135, i64 %116
  %list_len6137 = load i32, ptr %list_length_ptr6136, align 4
  %cond11510 = icmp eq i32 %list_len6137, 0
  br i1 %cond11510, label %print_tuple_close6164, label %print_list_value6147.peel

print_list_value6147.peel:                        ; preds = %print_tuple6076
  %list_value_base_slot_base6150.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6151.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6150.peel, i64 %116
  %list_value_base6152.peel = load ptr, ptr %list_value_base_slot6151.peel, align 8
  %list_value6158.peel = load double, ptr %list_value_base6152.peel, align 8
  %print_inline_number_call6160.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value6158.peel)
  %cond11511 = icmp eq i32 %list_len6137, 1
  br i1 %cond11511, label %print_tuple_single_comma6163, label %print_list_body6140

print_dict6077:                                   ; preds = %for914_yield
  %putchar11139 = tail call i32 @putchar(i32 123)
  unreachable

print_none6078:                                   ; preds = %for914_yield
  %puts11137 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after6080

print_number6079:                                 ; preds = %for914_yield
  %print_number_call6212 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value6047)
  br label %print_after6080

print_after6080:                                  ; preds = %print_number6079, %print_none6078, %print_tuple_close6164, %print_list_after6110, %print_string6074, %print_false6094, %print_true6093
  %iter_has_next_pos6023 = fcmp olt double %iter_next6026, %list_iter_len_f646004
  br i1 %iter_has_next_pos6023, label %for914_yield, label %b942

print_true6093:                                   ; preds = %print_bool6073
  %puts11148 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after6080

print_false6094:                                  ; preds = %print_bool6073
  %puts11147 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after6080

print_list_body6109:                              ; preds = %print_list_value6116.peel, %print_list_body6109
  %storemerge1114511385 = phi i32 [ %print_list_next6131, %print_list_body6109 ], [ 1, %print_list_value6116.peel ]
  %print_list_comma_call6117 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base6119 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6120 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6119, i64 %115
  %list_value_base6121 = load ptr, ptr %list_value_base_slot6120, align 8
  %117 = sext i32 %storemerge1114511385 to i64
  %list_value_ptr6122 = getelementptr inbounds double, ptr %list_value_base6121, i64 %117
  %list_value6127 = load double, ptr %list_value_ptr6122, align 8
  %print_inline_number_call6129 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value6127)
  %print_list_next6131 = add nuw i32 %storemerge1114511385, 1
  %print_list_keep_going6112 = icmp ult i32 %print_list_next6131, %list_len6106
  br i1 %print_list_keep_going6112, label %print_list_body6109, label %print_list_after6110, !llvm.loop !19

print_list_after6110:                             ; preds = %print_list_body6109, %print_list_value6116.peel, %print_list6075
  %puts11146 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after6080

print_list_body6140:                              ; preds = %print_list_value6147.peel, %print_list_body6140
  %storemerge1114111383 = phi i32 [ %print_list_next6162, %print_list_body6140 ], [ 1, %print_list_value6147.peel ]
  %print_list_comma_call6148 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base6150 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6151 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6150, i64 %116
  %list_value_base6152 = load ptr, ptr %list_value_base_slot6151, align 8
  %118 = sext i32 %storemerge1114111383 to i64
  %list_value_ptr6153 = getelementptr inbounds double, ptr %list_value_base6152, i64 %118
  %list_value6158 = load double, ptr %list_value_ptr6153, align 8
  %print_inline_number_call6160 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value6158)
  %print_list_next6162 = add nuw i32 %storemerge1114111383, 1
  %print_list_keep_going6143 = icmp ult i32 %print_list_next6162, %list_len6137
  br i1 %print_list_keep_going6143, label %print_list_body6140, label %print_tuple_close6164, !llvm.loop !20

print_tuple_single_comma6163:                     ; preds = %print_list_value6147.peel
  %putchar11142 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close6164

print_tuple_close6164:                            ; preds = %print_list_body6140, %print_tuple6076, %print_tuple_single_comma6163
  %puts11143 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after6080

list_table_grow6308:                              ; preds = %b942
  %list_table_is_empty6310 = icmp eq i32 %list_table_capacity6306, 0
  %list_table_doubled6311 = shl i32 %list_table_capacity6306, 1
  %list_table_new_capacity6312 = select i1 %list_table_is_empty6310, i32 256, i32 %list_table_doubled6311
  %list_table_ptr_bytes6313 = shl i32 %list_table_new_capacity6312, 3
  %list_table_i32_bytes6314 = shl i32 %list_table_new_capacity6312, 2
  %list_table_old6315 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new6316 = tail call ptr @realloc(ptr %list_table_old6315, i32 %list_table_ptr_bytes6313)
  store ptr %list_table_new6316, ptr @pyib_list_value_ptrs, align 8
  %list_table_old6317 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new6318 = tail call ptr @realloc(ptr %list_table_old6317, i32 %list_table_ptr_bytes6313)
  store ptr %list_table_new6318, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old6319 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new6320 = tail call ptr @realloc(ptr %list_table_old6319, i32 %list_table_i32_bytes6314)
  store ptr %list_table_new6320, ptr @pyib_list_lengths, align 8
  %list_table_old6321 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6322 = tail call ptr @realloc(ptr %list_table_old6321, i32 %list_table_i32_bytes6314)
  store ptr %list_table_new6322, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity6312, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after6309

list_table_grow_after6309:                        ; preds = %list_table_grow6308, %b942
  %list_length_ptr_base6323 = load ptr, ptr @pyib_list_lengths, align 8
  %119 = sext i32 %list_id6304 to i64
  %list_length_ptr6324 = getelementptr inbounds i32, ptr %list_length_ptr_base6323, i64 %119
  store i32 0, ptr %list_length_ptr6324, align 4
  %list_capacity_ptr_base6325 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6326 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6325, i64 %119
  store i32 8, ptr %list_capacity_ptr6326, align 4
  %list_values_alloc6327 = tail call ptr @malloc(i32 64)
  %list_tags_alloc6328 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base6329 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6330 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6329, i64 %119
  %list_tag_base_slot_base6331 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6332 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6331, i64 %119
  store ptr %list_values_alloc6327, ptr %list_value_base_slot6330, align 8
  store ptr %list_tags_alloc6328, ptr %list_tag_base_slot6332, align 8
  %slice_in_range_pos634011390 = icmp slt i32 %clamped_start6288, %clamped_end_hi6303
  br i1 %slice_in_range_pos634011390, label %slice_loop_body6337, label %slice_loop_after6338

slice_loop_body6337:                              ; preds = %list_table_grow_after6309, %list_grow_after6364
  %storemerge1104511391 = phi i32 [ %slice_next6389, %list_grow_after6364 ], [ %clamped_start6288, %list_table_grow_after6309 ]
  %list_value_base_slot_base6344 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6345 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6344, i64 %17
  %list_value_base6346 = load ptr, ptr %list_value_base_slot6345, align 8
  %120 = zext nneg i32 %storemerge1104511391 to i64
  %list_value_ptr6347 = getelementptr inbounds double, ptr %list_value_base6346, i64 %120
  %list_tag_base_slot_base6348 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6349 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6348, i64 %17
  %list_tag_base6350 = load ptr, ptr %list_tag_base_slot6349, align 8
  %list_tag_ptr6351 = getelementptr inbounds i32, ptr %list_tag_base6350, i64 %120
  %list_value6352 = load double, ptr %list_value_ptr6347, align 8
  %list_tag6353 = load i32, ptr %list_tag_ptr6351, align 4
  %list_length_ptr_base6355 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6356 = getelementptr inbounds i32, ptr %list_length_ptr_base6355, i64 %119
  %list_len6357 = load i32, ptr %list_length_ptr6356, align 4
  %list_capacity_ptr_base6359 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6360 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6359, i64 %119
  %list_capacity6361 = load i32, ptr %list_capacity_ptr6360, align 4
  %list_needs_growth6362.not = icmp ult i32 %list_len6357, %list_capacity6361
  br i1 %list_needs_growth6362.not, label %list_grow_after6364, label %list_grow6363

slice_loop_after6338:                             ; preds = %list_grow_after6364, %list_table_grow_after6309
  %list_length_ptr_base6413 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6414 = getelementptr inbounds i32, ptr %list_length_ptr_base6413, i64 %119
  %list_len6415 = load i32, ptr %list_length_ptr6414, align 4
  %len_f646416 = uitofp i32 %list_len6415 to double
  %print_number_call6566 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f646416)
  %list_length_ptr_base6590 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6591 = getelementptr inbounds i32, ptr %list_length_ptr_base6590, i64 %119
  %list_len6592 = load i32, ptr %list_length_ptr6591, align 4
  %list_iter_len_f646593 = uitofp i32 %list_len6592 to double
  %iter_has_next_pos661211397.not = icmp eq i32 %list_len6592, 0
  br i1 %iter_has_next_pos661211397.not, label %b1034, label %for1006_yield.lr.ph

for1006_yield.lr.ph:                              ; preds = %slice_loop_after6338
  %121 = sext i32 %list_id6304 to i64
  br label %for1006_yield

list_grow6363:                                    ; preds = %slice_loop_body6337
  %list_capacity_doubled6365 = shl i32 %list_capacity6361, 1
  %list_required_capacity6366 = add i32 %list_len6357, 1
  %list_new_capacity6368 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled6365, i32 %list_required_capacity6366)
  %list_value_bytes6369 = shl i32 %list_new_capacity6368, 3
  %list_tag_bytes6370 = shl i32 %list_new_capacity6368, 2
  %list_value_base_slot6372 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6344, i64 %119
  %list_tag_base_slot6374 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6348, i64 %119
  %old_list_values6375 = load ptr, ptr %list_value_base_slot6372, align 8
  %old_list_tags6376 = load ptr, ptr %list_tag_base_slot6374, align 8
  %new_list_values6377 = tail call ptr @realloc(ptr %old_list_values6375, i32 %list_value_bytes6369)
  %new_list_tags6378 = tail call ptr @realloc(ptr %old_list_tags6376, i32 %list_tag_bytes6370)
  store ptr %new_list_values6377, ptr %list_value_base_slot6372, align 8
  store ptr %new_list_tags6378, ptr %list_tag_base_slot6374, align 8
  store i32 %list_new_capacity6368, ptr %list_capacity_ptr6360, align 4
  br label %list_grow_after6364

list_grow_after6364:                              ; preds = %list_grow6363, %slice_loop_body6337
  %list_value_base_slot_base6380 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6381 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6380, i64 %119
  %list_value_base6382 = load ptr, ptr %list_value_base_slot6381, align 8
  %122 = sext i32 %list_len6357 to i64
  %list_value_ptr6383 = getelementptr inbounds double, ptr %list_value_base6382, i64 %122
  %list_tag_base_slot_base6384 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6385 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6384, i64 %119
  %list_tag_base6386 = load ptr, ptr %list_tag_base_slot6385, align 8
  %list_tag_ptr6387 = getelementptr inbounds i32, ptr %list_tag_base6386, i64 %122
  store double %list_value6352, ptr %list_value_ptr6383, align 8
  store i32 %list_tag6353, ptr %list_tag_ptr6387, align 4
  %list_len_inc6388 = add i32 %list_len6357, 1
  store i32 %list_len_inc6388, ptr %list_length_ptr6356, align 4
  %slice_next6389 = add nuw nsw i32 %storemerge1104511391, 1
  %slice_in_range_pos6340 = icmp slt i32 %slice_next6389, %clamped_end_hi6303
  br i1 %slice_in_range_pos6340, label %slice_loop_body6337, label %slice_loop_after6338

for1006_yield:                                    ; preds = %for1006_yield.lr.ph, %print_after6669
  %iter_next66151139611398 = phi double [ 0.000000e+00, %for1006_yield.lr.ph ], [ %iter_next6615, %print_after6669 ]
  %iter_next6615 = fadd double %iter_next66151139611398, 1.000000e+00
  %container_iter_index6626 = fptoui double %iter_next66151139611398 to i32
  %list_value_base_slot_base6628 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6629 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6628, i64 %121
  %list_value_base6630 = load ptr, ptr %list_value_base_slot6629, align 8
  %123 = sext i32 %container_iter_index6626 to i64
  %list_value_ptr6631 = getelementptr inbounds double, ptr %list_value_base6630, i64 %123
  %list_tag_base_slot_base6632 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6633 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6632, i64 %121
  %list_tag_base6634 = load ptr, ptr %list_tag_base_slot6633, align 8
  %list_tag_ptr6635 = getelementptr inbounds i32, ptr %list_tag_base6634, i64 %123
  %list_value6636 = load double, ptr %list_value_ptr6631, align 8
  %list_tag6637 = load i32, ptr %list_tag_ptr6635, align 4
  switch i32 %list_tag6637, label %print_number6668 [
    i32 1, label %print_bool6662
    i32 5, label %print_list6664
    i32 7, label %print_tuple6665
    i32 6, label %print_dict6666
    i32 4, label %print_string6663
    i32 10, label %print_none6667
  ]

print_bool6662:                                   ; preds = %for1006_yield
  %bool_true6681 = fcmp ueq double %list_value6636, 0.000000e+00
  br i1 %bool_true6681, label %print_false6683, label %print_true6682

print_string6663:                                 ; preds = %for1006_yield
  %string_id6686 = fptoui double %list_value6636 to i32
  %string_ptrs_base6687 = load ptr, ptr @pyib_string_ptrs, align 8
  %124 = sext i32 %string_id6686 to i64
  %string_ptr_slot6688 = getelementptr inbounds ptr, ptr %string_ptrs_base6687, i64 %124
  %string_ptr6689 = load ptr, ptr %string_ptr_slot6688, align 8
  %puts11124 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr6689)
  br label %print_after6669

print_list6664:                                   ; preds = %for1006_yield
  %putchar11130 = tail call i32 @putchar(i32 91)
  %list_len_id6692 = fptoui double %list_value6636 to i32
  %list_length_ptr_base6693 = load ptr, ptr @pyib_list_lengths, align 8
  %125 = sext i32 %list_len_id6692 to i64
  %list_length_ptr6694 = getelementptr inbounds i32, ptr %list_length_ptr_base6693, i64 %125
  %list_len6695 = load i32, ptr %list_length_ptr6694, align 4
  %print_list_keep_going670111394.not = icmp eq i32 %list_len6695, 0
  br i1 %print_list_keep_going670111394.not, label %print_list_after6699, label %print_list_value6705.peel

print_list_value6705.peel:                        ; preds = %print_list6664
  %list_value_base_slot_base6708.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6709.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6708.peel, i64 %125
  %list_value_base6710.peel = load ptr, ptr %list_value_base_slot6709.peel, align 8
  %list_value6716.peel = load double, ptr %list_value_base6710.peel, align 8
  %print_inline_number_call6718.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value6716.peel)
  %print_list_keep_going6701.peel.not = icmp eq i32 %list_len6695, 1
  br i1 %print_list_keep_going6701.peel.not, label %print_list_after6699, label %print_list_body6698

print_tuple6665:                                  ; preds = %for1006_yield
  %putchar11126 = tail call i32 @putchar(i32 40)
  %list_len_id6723 = fptoui double %list_value6636 to i32
  %list_length_ptr_base6724 = load ptr, ptr @pyib_list_lengths, align 8
  %126 = sext i32 %list_len_id6723 to i64
  %list_length_ptr6725 = getelementptr inbounds i32, ptr %list_length_ptr_base6724, i64 %126
  %list_len6726 = load i32, ptr %list_length_ptr6725, align 4
  %cond11512 = icmp eq i32 %list_len6726, 0
  br i1 %cond11512, label %print_tuple_close6753, label %print_list_value6736.peel

print_list_value6736.peel:                        ; preds = %print_tuple6665
  %list_value_base_slot_base6739.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6740.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6739.peel, i64 %126
  %list_value_base6741.peel = load ptr, ptr %list_value_base_slot6740.peel, align 8
  %list_value6747.peel = load double, ptr %list_value_base6741.peel, align 8
  %print_inline_number_call6749.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value6747.peel)
  %cond11513 = icmp eq i32 %list_len6726, 1
  br i1 %cond11513, label %print_tuple_single_comma6752, label %print_list_body6729

print_dict6666:                                   ; preds = %for1006_yield
  %putchar11125 = tail call i32 @putchar(i32 123)
  unreachable

print_none6667:                                   ; preds = %for1006_yield
  %puts11123 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after6669

print_number6668:                                 ; preds = %for1006_yield
  %print_number_call6801 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value6636)
  br label %print_after6669

print_after6669:                                  ; preds = %print_number6668, %print_none6667, %print_tuple_close6753, %print_list_after6699, %print_string6663, %print_false6683, %print_true6682
  %iter_has_next_pos6612 = fcmp olt double %iter_next6615, %list_iter_len_f646593
  br i1 %iter_has_next_pos6612, label %for1006_yield, label %b1034

print_true6682:                                   ; preds = %print_bool6662
  %puts11134 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after6669

print_false6683:                                  ; preds = %print_bool6662
  %puts11133 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after6669

print_list_body6698:                              ; preds = %print_list_value6705.peel, %print_list_body6698
  %storemerge1113111395 = phi i32 [ %print_list_next6720, %print_list_body6698 ], [ 1, %print_list_value6705.peel ]
  %print_list_comma_call6706 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base6708 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6709 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6708, i64 %125
  %list_value_base6710 = load ptr, ptr %list_value_base_slot6709, align 8
  %127 = sext i32 %storemerge1113111395 to i64
  %list_value_ptr6711 = getelementptr inbounds double, ptr %list_value_base6710, i64 %127
  %list_value6716 = load double, ptr %list_value_ptr6711, align 8
  %print_inline_number_call6718 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value6716)
  %print_list_next6720 = add nuw i32 %storemerge1113111395, 1
  %print_list_keep_going6701 = icmp ult i32 %print_list_next6720, %list_len6695
  br i1 %print_list_keep_going6701, label %print_list_body6698, label %print_list_after6699, !llvm.loop !21

print_list_after6699:                             ; preds = %print_list_body6698, %print_list_value6705.peel, %print_list6664
  %puts11132 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after6669

print_list_body6729:                              ; preds = %print_list_value6736.peel, %print_list_body6729
  %storemerge1112711393 = phi i32 [ %print_list_next6751, %print_list_body6729 ], [ 1, %print_list_value6736.peel ]
  %print_list_comma_call6737 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base6739 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6740 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6739, i64 %126
  %list_value_base6741 = load ptr, ptr %list_value_base_slot6740, align 8
  %128 = sext i32 %storemerge1112711393 to i64
  %list_value_ptr6742 = getelementptr inbounds double, ptr %list_value_base6741, i64 %128
  %list_value6747 = load double, ptr %list_value_ptr6742, align 8
  %print_inline_number_call6749 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value6747)
  %print_list_next6751 = add nuw i32 %storemerge1112711393, 1
  %print_list_keep_going6732 = icmp ult i32 %print_list_next6751, %list_len6726
  br i1 %print_list_keep_going6732, label %print_list_body6729, label %print_tuple_close6753, !llvm.loop !22

print_tuple_single_comma6752:                     ; preds = %print_list_value6736.peel
  %putchar11128 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close6753

print_tuple_close6753:                            ; preds = %print_list_body6729, %print_tuple6665, %print_tuple_single_comma6752
  %puts11129 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after6669

list_table_grow6897:                              ; preds = %b1034
  %list_table_is_empty6899 = icmp eq i32 %list_table_capacity6895, 0
  %list_table_doubled6900 = shl i32 %list_table_capacity6895, 1
  %list_table_new_capacity6901 = select i1 %list_table_is_empty6899, i32 256, i32 %list_table_doubled6900
  %list_table_ptr_bytes6902 = shl i32 %list_table_new_capacity6901, 3
  %list_table_i32_bytes6903 = shl i32 %list_table_new_capacity6901, 2
  %list_table_old6904 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new6905 = tail call ptr @realloc(ptr %list_table_old6904, i32 %list_table_ptr_bytes6902)
  store ptr %list_table_new6905, ptr @pyib_list_value_ptrs, align 8
  %list_table_old6906 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new6907 = tail call ptr @realloc(ptr %list_table_old6906, i32 %list_table_ptr_bytes6902)
  store ptr %list_table_new6907, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old6908 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new6909 = tail call ptr @realloc(ptr %list_table_old6908, i32 %list_table_i32_bytes6903)
  store ptr %list_table_new6909, ptr @pyib_list_lengths, align 8
  %list_table_old6910 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6911 = tail call ptr @realloc(ptr %list_table_old6910, i32 %list_table_i32_bytes6903)
  store ptr %list_table_new6911, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity6901, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after6898

list_table_grow_after6898:                        ; preds = %list_table_grow6897, %b1034
  %list_length_ptr_base6912 = load ptr, ptr @pyib_list_lengths, align 8
  %129 = sext i32 %list_id6893 to i64
  %list_length_ptr6913 = getelementptr inbounds i32, ptr %list_length_ptr_base6912, i64 %129
  store i32 0, ptr %list_length_ptr6913, align 4
  %list_capacity_ptr_base6914 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6915 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6914, i64 %129
  store i32 8, ptr %list_capacity_ptr6915, align 4
  %list_values_alloc6916 = tail call ptr @malloc(i32 64)
  %list_tags_alloc6917 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base6918 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6919 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6918, i64 %129
  %list_tag_base_slot_base6920 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6921 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6920, i64 %129
  store ptr %list_values_alloc6916, ptr %list_value_base_slot6919, align 8
  store ptr %list_tags_alloc6917, ptr %list_tag_base_slot6921, align 8
  %slice_in_range_pos692911400 = icmp slt i32 %clamped_start6877, %list_len6863
  br i1 %slice_in_range_pos692911400, label %slice_loop_body6926, label %slice_loop_after6927

slice_loop_body6926:                              ; preds = %list_table_grow_after6898, %list_grow_after6953
  %storemerge1104611401 = phi i32 [ %slice_next6978, %list_grow_after6953 ], [ %clamped_start6877, %list_table_grow_after6898 ]
  %list_value_base_slot_base6933 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6934 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6933, i64 %17
  %list_value_base6935 = load ptr, ptr %list_value_base_slot6934, align 8
  %130 = zext nneg i32 %storemerge1104611401 to i64
  %list_value_ptr6936 = getelementptr inbounds double, ptr %list_value_base6935, i64 %130
  %list_tag_base_slot_base6937 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6938 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6937, i64 %17
  %list_tag_base6939 = load ptr, ptr %list_tag_base_slot6938, align 8
  %list_tag_ptr6940 = getelementptr inbounds i32, ptr %list_tag_base6939, i64 %130
  %list_value6941 = load double, ptr %list_value_ptr6936, align 8
  %list_tag6942 = load i32, ptr %list_tag_ptr6940, align 4
  %list_length_ptr_base6944 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6945 = getelementptr inbounds i32, ptr %list_length_ptr_base6944, i64 %129
  %list_len6946 = load i32, ptr %list_length_ptr6945, align 4
  %list_capacity_ptr_base6948 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6949 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6948, i64 %129
  %list_capacity6950 = load i32, ptr %list_capacity_ptr6949, align 4
  %list_needs_growth6951.not = icmp ult i32 %list_len6946, %list_capacity6950
  br i1 %list_needs_growth6951.not, label %list_grow_after6953, label %list_grow6952

slice_loop_after6927:                             ; preds = %list_grow_after6953, %list_table_grow_after6898
  %list_length_ptr_base7002 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7003 = getelementptr inbounds i32, ptr %list_length_ptr_base7002, i64 %129
  %list_len7004 = load i32, ptr %list_length_ptr7003, align 4
  %len_f647005 = uitofp i32 %list_len7004 to double
  %print_number_call7155 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f647005)
  %list_length_ptr_base7179 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7180 = getelementptr inbounds i32, ptr %list_length_ptr_base7179, i64 %129
  %list_len7181 = load i32, ptr %list_length_ptr7180, align 4
  %list_iter_len_f647182 = uitofp i32 %list_len7181 to double
  %iter_has_next_pos720111407.not = icmp eq i32 %list_len7181, 0
  br i1 %iter_has_next_pos720111407.not, label %b1126, label %for1098_yield.lr.ph

for1098_yield.lr.ph:                              ; preds = %slice_loop_after6927
  %131 = sext i32 %list_id6893 to i64
  br label %for1098_yield

list_grow6952:                                    ; preds = %slice_loop_body6926
  %list_capacity_doubled6954 = shl i32 %list_capacity6950, 1
  %list_required_capacity6955 = add i32 %list_len6946, 1
  %list_new_capacity6957 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled6954, i32 %list_required_capacity6955)
  %list_value_bytes6958 = shl i32 %list_new_capacity6957, 3
  %list_tag_bytes6959 = shl i32 %list_new_capacity6957, 2
  %list_value_base_slot6961 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6933, i64 %129
  %list_tag_base_slot6963 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6937, i64 %129
  %old_list_values6964 = load ptr, ptr %list_value_base_slot6961, align 8
  %old_list_tags6965 = load ptr, ptr %list_tag_base_slot6963, align 8
  %new_list_values6966 = tail call ptr @realloc(ptr %old_list_values6964, i32 %list_value_bytes6958)
  %new_list_tags6967 = tail call ptr @realloc(ptr %old_list_tags6965, i32 %list_tag_bytes6959)
  store ptr %new_list_values6966, ptr %list_value_base_slot6961, align 8
  store ptr %new_list_tags6967, ptr %list_tag_base_slot6963, align 8
  store i32 %list_new_capacity6957, ptr %list_capacity_ptr6949, align 4
  br label %list_grow_after6953

list_grow_after6953:                              ; preds = %list_grow6952, %slice_loop_body6926
  %list_value_base_slot_base6969 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6970 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6969, i64 %129
  %list_value_base6971 = load ptr, ptr %list_value_base_slot6970, align 8
  %132 = sext i32 %list_len6946 to i64
  %list_value_ptr6972 = getelementptr inbounds double, ptr %list_value_base6971, i64 %132
  %list_tag_base_slot_base6973 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6974 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6973, i64 %129
  %list_tag_base6975 = load ptr, ptr %list_tag_base_slot6974, align 8
  %list_tag_ptr6976 = getelementptr inbounds i32, ptr %list_tag_base6975, i64 %132
  store double %list_value6941, ptr %list_value_ptr6972, align 8
  store i32 %list_tag6942, ptr %list_tag_ptr6976, align 4
  %list_len_inc6977 = add i32 %list_len6946, 1
  store i32 %list_len_inc6977, ptr %list_length_ptr6945, align 4
  %slice_next6978 = add nuw nsw i32 %storemerge1104611401, 1
  %slice_in_range_pos6929 = icmp slt i32 %slice_next6978, %list_len6863
  br i1 %slice_in_range_pos6929, label %slice_loop_body6926, label %slice_loop_after6927

for1098_yield:                                    ; preds = %for1098_yield.lr.ph, %print_after7258
  %iter_next72041140611408 = phi double [ 0.000000e+00, %for1098_yield.lr.ph ], [ %iter_next7204, %print_after7258 ]
  %iter_next7204 = fadd double %iter_next72041140611408, 1.000000e+00
  %container_iter_index7215 = fptoui double %iter_next72041140611408 to i32
  %list_value_base_slot_base7217 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7218 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7217, i64 %131
  %list_value_base7219 = load ptr, ptr %list_value_base_slot7218, align 8
  %133 = sext i32 %container_iter_index7215 to i64
  %list_value_ptr7220 = getelementptr inbounds double, ptr %list_value_base7219, i64 %133
  %list_tag_base_slot_base7221 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7222 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7221, i64 %131
  %list_tag_base7223 = load ptr, ptr %list_tag_base_slot7222, align 8
  %list_tag_ptr7224 = getelementptr inbounds i32, ptr %list_tag_base7223, i64 %133
  %list_value7225 = load double, ptr %list_value_ptr7220, align 8
  %list_tag7226 = load i32, ptr %list_tag_ptr7224, align 4
  switch i32 %list_tag7226, label %print_number7257 [
    i32 1, label %print_bool7251
    i32 5, label %print_list7253
    i32 7, label %print_tuple7254
    i32 6, label %print_dict7255
    i32 4, label %print_string7252
    i32 10, label %print_none7256
  ]

print_bool7251:                                   ; preds = %for1098_yield
  %bool_true7270 = fcmp ueq double %list_value7225, 0.000000e+00
  br i1 %bool_true7270, label %print_false7272, label %print_true7271

print_string7252:                                 ; preds = %for1098_yield
  %string_id7275 = fptoui double %list_value7225 to i32
  %string_ptrs_base7276 = load ptr, ptr @pyib_string_ptrs, align 8
  %134 = sext i32 %string_id7275 to i64
  %string_ptr_slot7277 = getelementptr inbounds ptr, ptr %string_ptrs_base7276, i64 %134
  %string_ptr7278 = load ptr, ptr %string_ptr_slot7277, align 8
  %puts11110 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr7278)
  br label %print_after7258

print_list7253:                                   ; preds = %for1098_yield
  %putchar11116 = tail call i32 @putchar(i32 91)
  %list_len_id7281 = fptoui double %list_value7225 to i32
  %list_length_ptr_base7282 = load ptr, ptr @pyib_list_lengths, align 8
  %135 = sext i32 %list_len_id7281 to i64
  %list_length_ptr7283 = getelementptr inbounds i32, ptr %list_length_ptr_base7282, i64 %135
  %list_len7284 = load i32, ptr %list_length_ptr7283, align 4
  %print_list_keep_going729011404.not = icmp eq i32 %list_len7284, 0
  br i1 %print_list_keep_going729011404.not, label %print_list_after7288, label %print_list_value7294.peel

print_list_value7294.peel:                        ; preds = %print_list7253
  %list_value_base_slot_base7297.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7298.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7297.peel, i64 %135
  %list_value_base7299.peel = load ptr, ptr %list_value_base_slot7298.peel, align 8
  %list_value7305.peel = load double, ptr %list_value_base7299.peel, align 8
  %print_inline_number_call7307.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value7305.peel)
  %print_list_keep_going7290.peel.not = icmp eq i32 %list_len7284, 1
  br i1 %print_list_keep_going7290.peel.not, label %print_list_after7288, label %print_list_body7287

print_tuple7254:                                  ; preds = %for1098_yield
  %putchar11112 = tail call i32 @putchar(i32 40)
  %list_len_id7312 = fptoui double %list_value7225 to i32
  %list_length_ptr_base7313 = load ptr, ptr @pyib_list_lengths, align 8
  %136 = sext i32 %list_len_id7312 to i64
  %list_length_ptr7314 = getelementptr inbounds i32, ptr %list_length_ptr_base7313, i64 %136
  %list_len7315 = load i32, ptr %list_length_ptr7314, align 4
  %cond11514 = icmp eq i32 %list_len7315, 0
  br i1 %cond11514, label %print_tuple_close7342, label %print_list_value7325.peel

print_list_value7325.peel:                        ; preds = %print_tuple7254
  %list_value_base_slot_base7328.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7329.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7328.peel, i64 %136
  %list_value_base7330.peel = load ptr, ptr %list_value_base_slot7329.peel, align 8
  %list_value7336.peel = load double, ptr %list_value_base7330.peel, align 8
  %print_inline_number_call7338.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value7336.peel)
  %cond11515 = icmp eq i32 %list_len7315, 1
  br i1 %cond11515, label %print_tuple_single_comma7341, label %print_list_body7318

print_dict7255:                                   ; preds = %for1098_yield
  %putchar11111 = tail call i32 @putchar(i32 123)
  unreachable

print_none7256:                                   ; preds = %for1098_yield
  %puts11109 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after7258

print_number7257:                                 ; preds = %for1098_yield
  %print_number_call7390 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value7225)
  br label %print_after7258

print_after7258:                                  ; preds = %print_number7257, %print_none7256, %print_tuple_close7342, %print_list_after7288, %print_string7252, %print_false7272, %print_true7271
  %iter_has_next_pos7201 = fcmp olt double %iter_next7204, %list_iter_len_f647182
  br i1 %iter_has_next_pos7201, label %for1098_yield, label %b1126

print_true7271:                                   ; preds = %print_bool7251
  %puts11120 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after7258

print_false7272:                                  ; preds = %print_bool7251
  %puts11119 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after7258

print_list_body7287:                              ; preds = %print_list_value7294.peel, %print_list_body7287
  %storemerge1111711405 = phi i32 [ %print_list_next7309, %print_list_body7287 ], [ 1, %print_list_value7294.peel ]
  %print_list_comma_call7295 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base7297 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7298 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7297, i64 %135
  %list_value_base7299 = load ptr, ptr %list_value_base_slot7298, align 8
  %137 = sext i32 %storemerge1111711405 to i64
  %list_value_ptr7300 = getelementptr inbounds double, ptr %list_value_base7299, i64 %137
  %list_value7305 = load double, ptr %list_value_ptr7300, align 8
  %print_inline_number_call7307 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value7305)
  %print_list_next7309 = add nuw i32 %storemerge1111711405, 1
  %print_list_keep_going7290 = icmp ult i32 %print_list_next7309, %list_len7284
  br i1 %print_list_keep_going7290, label %print_list_body7287, label %print_list_after7288, !llvm.loop !23

print_list_after7288:                             ; preds = %print_list_body7287, %print_list_value7294.peel, %print_list7253
  %puts11118 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after7258

print_list_body7318:                              ; preds = %print_list_value7325.peel, %print_list_body7318
  %storemerge1111311403 = phi i32 [ %print_list_next7340, %print_list_body7318 ], [ 1, %print_list_value7325.peel ]
  %print_list_comma_call7326 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base7328 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7329 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7328, i64 %136
  %list_value_base7330 = load ptr, ptr %list_value_base_slot7329, align 8
  %138 = sext i32 %storemerge1111311403 to i64
  %list_value_ptr7331 = getelementptr inbounds double, ptr %list_value_base7330, i64 %138
  %list_value7336 = load double, ptr %list_value_ptr7331, align 8
  %print_inline_number_call7338 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value7336)
  %print_list_next7340 = add nuw i32 %storemerge1111311403, 1
  %print_list_keep_going7321 = icmp ult i32 %print_list_next7340, %list_len7315
  br i1 %print_list_keep_going7321, label %print_list_body7318, label %print_tuple_close7342, !llvm.loop !24

print_tuple_single_comma7341:                     ; preds = %print_list_value7325.peel
  %putchar11114 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close7342

print_tuple_close7342:                            ; preds = %print_list_body7318, %print_tuple7254, %print_tuple_single_comma7341
  %puts11115 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after7258

list_table_grow7486:                              ; preds = %b1126
  %list_table_is_empty7488 = icmp eq i32 %list_table_capacity7484, 0
  %list_table_doubled7489 = shl i32 %list_table_capacity7484, 1
  %list_table_new_capacity7490 = select i1 %list_table_is_empty7488, i32 256, i32 %list_table_doubled7489
  %list_table_ptr_bytes7491 = shl i32 %list_table_new_capacity7490, 3
  %list_table_i32_bytes7492 = shl i32 %list_table_new_capacity7490, 2
  %list_table_old7493 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new7494 = tail call ptr @realloc(ptr %list_table_old7493, i32 %list_table_ptr_bytes7491)
  store ptr %list_table_new7494, ptr @pyib_list_value_ptrs, align 8
  %list_table_old7495 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new7496 = tail call ptr @realloc(ptr %list_table_old7495, i32 %list_table_ptr_bytes7491)
  store ptr %list_table_new7496, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old7497 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new7498 = tail call ptr @realloc(ptr %list_table_old7497, i32 %list_table_i32_bytes7492)
  store ptr %list_table_new7498, ptr @pyib_list_lengths, align 8
  %list_table_old7499 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new7500 = tail call ptr @realloc(ptr %list_table_old7499, i32 %list_table_i32_bytes7492)
  store ptr %list_table_new7500, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity7490, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after7487

list_table_grow_after7487:                        ; preds = %list_table_grow7486, %b1126
  %list_length_ptr_base7501 = load ptr, ptr @pyib_list_lengths, align 8
  %139 = sext i32 %list_id7482 to i64
  %list_length_ptr7502 = getelementptr inbounds i32, ptr %list_length_ptr_base7501, i64 %139
  store i32 0, ptr %list_length_ptr7502, align 4
  %list_capacity_ptr_base7503 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7504 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7503, i64 %139
  store i32 8, ptr %list_capacity_ptr7504, align 4
  %list_values_alloc7505 = tail call ptr @malloc(i32 64)
  %list_tags_alloc7506 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base7507 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7508 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7507, i64 %139
  %list_tag_base_slot_base7509 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7510 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7509, i64 %139
  store ptr %list_values_alloc7505, ptr %list_value_base_slot7508, align 8
  store ptr %list_tags_alloc7506, ptr %list_tag_base_slot7510, align 8
  %slice_in_range_pos751811410 = icmp sgt i32 %clamped_end_hi7481, 0
  br i1 %slice_in_range_pos751811410, label %slice_loop_body7515, label %slice_loop_after7516

slice_loop_body7515:                              ; preds = %list_table_grow_after7487, %list_grow_after7542
  %storemerge1104711411 = phi i32 [ %slice_next7567, %list_grow_after7542 ], [ 0, %list_table_grow_after7487 ]
  %list_value_base_slot_base7522 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7523 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7522, i64 %17
  %list_value_base7524 = load ptr, ptr %list_value_base_slot7523, align 8
  %140 = zext nneg i32 %storemerge1104711411 to i64
  %list_value_ptr7525 = getelementptr inbounds double, ptr %list_value_base7524, i64 %140
  %list_tag_base_slot_base7526 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7527 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7526, i64 %17
  %list_tag_base7528 = load ptr, ptr %list_tag_base_slot7527, align 8
  %list_tag_ptr7529 = getelementptr inbounds i32, ptr %list_tag_base7528, i64 %140
  %list_value7530 = load double, ptr %list_value_ptr7525, align 8
  %list_tag7531 = load i32, ptr %list_tag_ptr7529, align 4
  %list_length_ptr_base7533 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7534 = getelementptr inbounds i32, ptr %list_length_ptr_base7533, i64 %139
  %list_len7535 = load i32, ptr %list_length_ptr7534, align 4
  %list_capacity_ptr_base7537 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7538 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7537, i64 %139
  %list_capacity7539 = load i32, ptr %list_capacity_ptr7538, align 4
  %list_needs_growth7540.not = icmp ult i32 %list_len7535, %list_capacity7539
  br i1 %list_needs_growth7540.not, label %list_grow_after7542, label %list_grow7541

slice_loop_after7516:                             ; preds = %list_grow_after7542, %list_table_grow_after7487
  %list_length_ptr_base7591 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7592 = getelementptr inbounds i32, ptr %list_length_ptr_base7591, i64 %139
  %list_len7593 = load i32, ptr %list_length_ptr7592, align 4
  %len_f647594 = uitofp i32 %list_len7593 to double
  %print_number_call7744 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f647594)
  %list_length_ptr_base7768 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7769 = getelementptr inbounds i32, ptr %list_length_ptr_base7768, i64 %139
  %list_len7770 = load i32, ptr %list_length_ptr7769, align 4
  %list_iter_len_f647771 = uitofp i32 %list_len7770 to double
  %iter_has_next_pos779011417.not = icmp eq i32 %list_len7770, 0
  br i1 %iter_has_next_pos779011417.not, label %b1218, label %for1190_yield.lr.ph

for1190_yield.lr.ph:                              ; preds = %slice_loop_after7516
  %141 = sext i32 %list_id7482 to i64
  br label %for1190_yield

list_grow7541:                                    ; preds = %slice_loop_body7515
  %list_capacity_doubled7543 = shl i32 %list_capacity7539, 1
  %list_required_capacity7544 = add i32 %list_len7535, 1
  %list_new_capacity7546 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled7543, i32 %list_required_capacity7544)
  %list_value_bytes7547 = shl i32 %list_new_capacity7546, 3
  %list_tag_bytes7548 = shl i32 %list_new_capacity7546, 2
  %list_value_base_slot7550 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7522, i64 %139
  %list_tag_base_slot7552 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7526, i64 %139
  %old_list_values7553 = load ptr, ptr %list_value_base_slot7550, align 8
  %old_list_tags7554 = load ptr, ptr %list_tag_base_slot7552, align 8
  %new_list_values7555 = tail call ptr @realloc(ptr %old_list_values7553, i32 %list_value_bytes7547)
  %new_list_tags7556 = tail call ptr @realloc(ptr %old_list_tags7554, i32 %list_tag_bytes7548)
  store ptr %new_list_values7555, ptr %list_value_base_slot7550, align 8
  store ptr %new_list_tags7556, ptr %list_tag_base_slot7552, align 8
  store i32 %list_new_capacity7546, ptr %list_capacity_ptr7538, align 4
  br label %list_grow_after7542

list_grow_after7542:                              ; preds = %list_grow7541, %slice_loop_body7515
  %list_value_base_slot_base7558 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7559 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7558, i64 %139
  %list_value_base7560 = load ptr, ptr %list_value_base_slot7559, align 8
  %142 = sext i32 %list_len7535 to i64
  %list_value_ptr7561 = getelementptr inbounds double, ptr %list_value_base7560, i64 %142
  %list_tag_base_slot_base7562 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7563 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7562, i64 %139
  %list_tag_base7564 = load ptr, ptr %list_tag_base_slot7563, align 8
  %list_tag_ptr7565 = getelementptr inbounds i32, ptr %list_tag_base7564, i64 %142
  store double %list_value7530, ptr %list_value_ptr7561, align 8
  store i32 %list_tag7531, ptr %list_tag_ptr7565, align 4
  %list_len_inc7566 = add i32 %list_len7535, 1
  store i32 %list_len_inc7566, ptr %list_length_ptr7534, align 4
  %slice_next7567 = add nuw nsw i32 %storemerge1104711411, 1
  %slice_in_range_pos7518 = icmp slt i32 %slice_next7567, %clamped_end_hi7481
  br i1 %slice_in_range_pos7518, label %slice_loop_body7515, label %slice_loop_after7516

for1190_yield:                                    ; preds = %for1190_yield.lr.ph, %print_after7847
  %iter_next77931141611418 = phi double [ 0.000000e+00, %for1190_yield.lr.ph ], [ %iter_next7793, %print_after7847 ]
  %iter_next7793 = fadd double %iter_next77931141611418, 1.000000e+00
  %container_iter_index7804 = fptoui double %iter_next77931141611418 to i32
  %list_value_base_slot_base7806 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7807 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7806, i64 %141
  %list_value_base7808 = load ptr, ptr %list_value_base_slot7807, align 8
  %143 = sext i32 %container_iter_index7804 to i64
  %list_value_ptr7809 = getelementptr inbounds double, ptr %list_value_base7808, i64 %143
  %list_tag_base_slot_base7810 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7811 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7810, i64 %141
  %list_tag_base7812 = load ptr, ptr %list_tag_base_slot7811, align 8
  %list_tag_ptr7813 = getelementptr inbounds i32, ptr %list_tag_base7812, i64 %143
  %list_value7814 = load double, ptr %list_value_ptr7809, align 8
  %list_tag7815 = load i32, ptr %list_tag_ptr7813, align 4
  switch i32 %list_tag7815, label %print_number7846 [
    i32 1, label %print_bool7840
    i32 5, label %print_list7842
    i32 7, label %print_tuple7843
    i32 6, label %print_dict7844
    i32 4, label %print_string7841
    i32 10, label %print_none7845
  ]

print_bool7840:                                   ; preds = %for1190_yield
  %bool_true7859 = fcmp ueq double %list_value7814, 0.000000e+00
  br i1 %bool_true7859, label %print_false7861, label %print_true7860

print_string7841:                                 ; preds = %for1190_yield
  %string_id7864 = fptoui double %list_value7814 to i32
  %string_ptrs_base7865 = load ptr, ptr @pyib_string_ptrs, align 8
  %144 = sext i32 %string_id7864 to i64
  %string_ptr_slot7866 = getelementptr inbounds ptr, ptr %string_ptrs_base7865, i64 %144
  %string_ptr7867 = load ptr, ptr %string_ptr_slot7866, align 8
  %puts11096 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr7867)
  br label %print_after7847

print_list7842:                                   ; preds = %for1190_yield
  %putchar11102 = tail call i32 @putchar(i32 91)
  %list_len_id7870 = fptoui double %list_value7814 to i32
  %list_length_ptr_base7871 = load ptr, ptr @pyib_list_lengths, align 8
  %145 = sext i32 %list_len_id7870 to i64
  %list_length_ptr7872 = getelementptr inbounds i32, ptr %list_length_ptr_base7871, i64 %145
  %list_len7873 = load i32, ptr %list_length_ptr7872, align 4
  %print_list_keep_going787911414.not = icmp eq i32 %list_len7873, 0
  br i1 %print_list_keep_going787911414.not, label %print_list_after7877, label %print_list_value7883.peel

print_list_value7883.peel:                        ; preds = %print_list7842
  %list_value_base_slot_base7886.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7887.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7886.peel, i64 %145
  %list_value_base7888.peel = load ptr, ptr %list_value_base_slot7887.peel, align 8
  %list_value7894.peel = load double, ptr %list_value_base7888.peel, align 8
  %print_inline_number_call7896.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value7894.peel)
  %print_list_keep_going7879.peel.not = icmp eq i32 %list_len7873, 1
  br i1 %print_list_keep_going7879.peel.not, label %print_list_after7877, label %print_list_body7876

print_tuple7843:                                  ; preds = %for1190_yield
  %putchar11098 = tail call i32 @putchar(i32 40)
  %list_len_id7901 = fptoui double %list_value7814 to i32
  %list_length_ptr_base7902 = load ptr, ptr @pyib_list_lengths, align 8
  %146 = sext i32 %list_len_id7901 to i64
  %list_length_ptr7903 = getelementptr inbounds i32, ptr %list_length_ptr_base7902, i64 %146
  %list_len7904 = load i32, ptr %list_length_ptr7903, align 4
  %cond11516 = icmp eq i32 %list_len7904, 0
  br i1 %cond11516, label %print_tuple_close7931, label %print_list_value7914.peel

print_list_value7914.peel:                        ; preds = %print_tuple7843
  %list_value_base_slot_base7917.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7918.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7917.peel, i64 %146
  %list_value_base7919.peel = load ptr, ptr %list_value_base_slot7918.peel, align 8
  %list_value7925.peel = load double, ptr %list_value_base7919.peel, align 8
  %print_inline_number_call7927.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value7925.peel)
  %cond11517 = icmp eq i32 %list_len7904, 1
  br i1 %cond11517, label %print_tuple_single_comma7930, label %print_list_body7907

print_dict7844:                                   ; preds = %for1190_yield
  %putchar11097 = tail call i32 @putchar(i32 123)
  unreachable

print_none7845:                                   ; preds = %for1190_yield
  %puts11095 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after7847

print_number7846:                                 ; preds = %for1190_yield
  %print_number_call7979 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value7814)
  br label %print_after7847

print_after7847:                                  ; preds = %print_number7846, %print_none7845, %print_tuple_close7931, %print_list_after7877, %print_string7841, %print_false7861, %print_true7860
  %iter_has_next_pos7790 = fcmp olt double %iter_next7793, %list_iter_len_f647771
  br i1 %iter_has_next_pos7790, label %for1190_yield, label %b1218

print_true7860:                                   ; preds = %print_bool7840
  %puts11106 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after7847

print_false7861:                                  ; preds = %print_bool7840
  %puts11105 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after7847

print_list_body7876:                              ; preds = %print_list_value7883.peel, %print_list_body7876
  %storemerge1110311415 = phi i32 [ %print_list_next7898, %print_list_body7876 ], [ 1, %print_list_value7883.peel ]
  %print_list_comma_call7884 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base7886 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7887 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7886, i64 %145
  %list_value_base7888 = load ptr, ptr %list_value_base_slot7887, align 8
  %147 = sext i32 %storemerge1110311415 to i64
  %list_value_ptr7889 = getelementptr inbounds double, ptr %list_value_base7888, i64 %147
  %list_value7894 = load double, ptr %list_value_ptr7889, align 8
  %print_inline_number_call7896 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value7894)
  %print_list_next7898 = add nuw i32 %storemerge1110311415, 1
  %print_list_keep_going7879 = icmp ult i32 %print_list_next7898, %list_len7873
  br i1 %print_list_keep_going7879, label %print_list_body7876, label %print_list_after7877, !llvm.loop !25

print_list_after7877:                             ; preds = %print_list_body7876, %print_list_value7883.peel, %print_list7842
  %puts11104 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after7847

print_list_body7907:                              ; preds = %print_list_value7914.peel, %print_list_body7907
  %storemerge1109911413 = phi i32 [ %print_list_next7929, %print_list_body7907 ], [ 1, %print_list_value7914.peel ]
  %print_list_comma_call7915 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base7917 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7918 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7917, i64 %146
  %list_value_base7919 = load ptr, ptr %list_value_base_slot7918, align 8
  %148 = sext i32 %storemerge1109911413 to i64
  %list_value_ptr7920 = getelementptr inbounds double, ptr %list_value_base7919, i64 %148
  %list_value7925 = load double, ptr %list_value_ptr7920, align 8
  %print_inline_number_call7927 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value7925)
  %print_list_next7929 = add nuw i32 %storemerge1109911413, 1
  %print_list_keep_going7910 = icmp ult i32 %print_list_next7929, %list_len7904
  br i1 %print_list_keep_going7910, label %print_list_body7907, label %print_tuple_close7931, !llvm.loop !26

print_tuple_single_comma7930:                     ; preds = %print_list_value7914.peel
  %putchar11100 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close7931

print_tuple_close7931:                            ; preds = %print_list_body7907, %print_tuple7843, %print_tuple_single_comma7930
  %puts11101 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after7847

list_table_grow8085:                              ; preds = %b1218
  %list_table_is_empty8087 = icmp eq i32 %list_table_capacity8083, 0
  %list_table_doubled8088 = shl i32 %list_table_capacity8083, 1
  %list_table_new_capacity8089 = select i1 %list_table_is_empty8087, i32 256, i32 %list_table_doubled8088
  %list_table_ptr_bytes8090 = shl i32 %list_table_new_capacity8089, 3
  %list_table_i32_bytes8091 = shl i32 %list_table_new_capacity8089, 2
  %list_table_old8092 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new8093 = tail call ptr @realloc(ptr %list_table_old8092, i32 %list_table_ptr_bytes8090)
  store ptr %list_table_new8093, ptr @pyib_list_value_ptrs, align 8
  %list_table_old8094 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new8095 = tail call ptr @realloc(ptr %list_table_old8094, i32 %list_table_ptr_bytes8090)
  store ptr %list_table_new8095, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old8096 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new8097 = tail call ptr @realloc(ptr %list_table_old8096, i32 %list_table_i32_bytes8091)
  store ptr %list_table_new8097, ptr @pyib_list_lengths, align 8
  %list_table_old8098 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new8099 = tail call ptr @realloc(ptr %list_table_old8098, i32 %list_table_i32_bytes8091)
  store ptr %list_table_new8099, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity8089, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after8086

list_table_grow_after8086:                        ; preds = %list_table_grow8085, %b1218
  %list_length_ptr_base8100 = load ptr, ptr @pyib_list_lengths, align 8
  %149 = sext i32 %list_id8081 to i64
  %list_length_ptr8101 = getelementptr inbounds i32, ptr %list_length_ptr_base8100, i64 %149
  store i32 0, ptr %list_length_ptr8101, align 4
  %list_capacity_ptr_base8102 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8103 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8102, i64 %149
  store i32 8, ptr %list_capacity_ptr8103, align 4
  %list_values_alloc8104 = tail call ptr @malloc(i32 64)
  %list_tags_alloc8105 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base8106 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8107 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8106, i64 %149
  %list_tag_base_slot_base8108 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8109 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8108, i64 %149
  store ptr %list_values_alloc8104, ptr %list_value_base_slot8107, align 8
  store ptr %list_tags_alloc8105, ptr %list_tag_base_slot8109, align 8
  %slice_in_range_neg811811420 = icmp sgt i32 %clamped_start8065, %clamped_end_hi8080
  br i1 %slice_in_range_neg811811420, label %slice_loop_body8114, label %slice_loop_after8115

slice_loop_body8114:                              ; preds = %list_table_grow_after8086, %list_grow_after8141
  %storemerge1104811421 = phi i32 [ %slice_next8166, %list_grow_after8141 ], [ %clamped_start8065, %list_table_grow_after8086 ]
  %list_value_base_slot_base8121 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8122 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8121, i64 %17
  %list_value_base8123 = load ptr, ptr %list_value_base_slot8122, align 8
  %150 = sext i32 %storemerge1104811421 to i64
  %list_value_ptr8124 = getelementptr inbounds double, ptr %list_value_base8123, i64 %150
  %list_tag_base_slot_base8125 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8126 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8125, i64 %17
  %list_tag_base8127 = load ptr, ptr %list_tag_base_slot8126, align 8
  %list_tag_ptr8128 = getelementptr inbounds i32, ptr %list_tag_base8127, i64 %150
  %list_value8129 = load double, ptr %list_value_ptr8124, align 8
  %list_tag8130 = load i32, ptr %list_tag_ptr8128, align 4
  %list_length_ptr_base8132 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8133 = getelementptr inbounds i32, ptr %list_length_ptr_base8132, i64 %149
  %list_len8134 = load i32, ptr %list_length_ptr8133, align 4
  %list_capacity_ptr_base8136 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8137 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8136, i64 %149
  %list_capacity8138 = load i32, ptr %list_capacity_ptr8137, align 4
  %list_needs_growth8139.not = icmp ult i32 %list_len8134, %list_capacity8138
  br i1 %list_needs_growth8139.not, label %list_grow_after8141, label %list_grow8140

slice_loop_after8115:                             ; preds = %list_grow_after8141, %list_table_grow_after8086
  %list_length_ptr_base8190 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8191 = getelementptr inbounds i32, ptr %list_length_ptr_base8190, i64 %149
  %list_len8192 = load i32, ptr %list_length_ptr8191, align 4
  %len_f648193 = uitofp i32 %list_len8192 to double
  %print_number_call8343 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f648193)
  %list_length_ptr_base8367 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8368 = getelementptr inbounds i32, ptr %list_length_ptr_base8367, i64 %149
  %list_len8369 = load i32, ptr %list_length_ptr8368, align 4
  %list_iter_len_f648370 = uitofp i32 %list_len8369 to double
  %iter_has_next_pos838911427.not = icmp eq i32 %list_len8369, 0
  br i1 %iter_has_next_pos838911427.not, label %b1312, label %for1284_yield.lr.ph

for1284_yield.lr.ph:                              ; preds = %slice_loop_after8115
  %151 = sext i32 %list_id8081 to i64
  br label %for1284_yield

list_grow8140:                                    ; preds = %slice_loop_body8114
  %list_capacity_doubled8142 = shl i32 %list_capacity8138, 1
  %list_required_capacity8143 = add i32 %list_len8134, 1
  %list_new_capacity8145 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled8142, i32 %list_required_capacity8143)
  %list_value_bytes8146 = shl i32 %list_new_capacity8145, 3
  %list_tag_bytes8147 = shl i32 %list_new_capacity8145, 2
  %list_value_base_slot8149 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8121, i64 %149
  %list_tag_base_slot8151 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8125, i64 %149
  %old_list_values8152 = load ptr, ptr %list_value_base_slot8149, align 8
  %old_list_tags8153 = load ptr, ptr %list_tag_base_slot8151, align 8
  %new_list_values8154 = tail call ptr @realloc(ptr %old_list_values8152, i32 %list_value_bytes8146)
  %new_list_tags8155 = tail call ptr @realloc(ptr %old_list_tags8153, i32 %list_tag_bytes8147)
  store ptr %new_list_values8154, ptr %list_value_base_slot8149, align 8
  store ptr %new_list_tags8155, ptr %list_tag_base_slot8151, align 8
  store i32 %list_new_capacity8145, ptr %list_capacity_ptr8137, align 4
  br label %list_grow_after8141

list_grow_after8141:                              ; preds = %list_grow8140, %slice_loop_body8114
  %list_value_base_slot_base8157 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8158 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8157, i64 %149
  %list_value_base8159 = load ptr, ptr %list_value_base_slot8158, align 8
  %152 = sext i32 %list_len8134 to i64
  %list_value_ptr8160 = getelementptr inbounds double, ptr %list_value_base8159, i64 %152
  %list_tag_base_slot_base8161 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8162 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8161, i64 %149
  %list_tag_base8163 = load ptr, ptr %list_tag_base_slot8162, align 8
  %list_tag_ptr8164 = getelementptr inbounds i32, ptr %list_tag_base8163, i64 %152
  store double %list_value8129, ptr %list_value_ptr8160, align 8
  store i32 %list_tag8130, ptr %list_tag_ptr8164, align 4
  %list_len_inc8165 = add i32 %list_len8134, 1
  store i32 %list_len_inc8165, ptr %list_length_ptr8133, align 4
  %slice_next8166 = add nsw i32 %storemerge1104811421, -1
  %slice_in_range_neg8118 = icmp sgt i32 %slice_next8166, %clamped_end_hi8080
  br i1 %slice_in_range_neg8118, label %slice_loop_body8114, label %slice_loop_after8115

for1284_yield:                                    ; preds = %for1284_yield.lr.ph, %print_after8446
  %iter_next83921142611428 = phi double [ 0.000000e+00, %for1284_yield.lr.ph ], [ %iter_next8392, %print_after8446 ]
  %iter_next8392 = fadd double %iter_next83921142611428, 1.000000e+00
  %container_iter_index8403 = fptoui double %iter_next83921142611428 to i32
  %list_value_base_slot_base8405 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8406 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8405, i64 %151
  %list_value_base8407 = load ptr, ptr %list_value_base_slot8406, align 8
  %153 = sext i32 %container_iter_index8403 to i64
  %list_value_ptr8408 = getelementptr inbounds double, ptr %list_value_base8407, i64 %153
  %list_tag_base_slot_base8409 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8410 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8409, i64 %151
  %list_tag_base8411 = load ptr, ptr %list_tag_base_slot8410, align 8
  %list_tag_ptr8412 = getelementptr inbounds i32, ptr %list_tag_base8411, i64 %153
  %list_value8413 = load double, ptr %list_value_ptr8408, align 8
  %list_tag8414 = load i32, ptr %list_tag_ptr8412, align 4
  switch i32 %list_tag8414, label %print_number8445 [
    i32 1, label %print_bool8439
    i32 5, label %print_list8441
    i32 7, label %print_tuple8442
    i32 6, label %print_dict8443
    i32 4, label %print_string8440
    i32 10, label %print_none8444
  ]

print_bool8439:                                   ; preds = %for1284_yield
  %bool_true8458 = fcmp ueq double %list_value8413, 0.000000e+00
  br i1 %bool_true8458, label %print_false8460, label %print_true8459

print_string8440:                                 ; preds = %for1284_yield
  %string_id8463 = fptoui double %list_value8413 to i32
  %string_ptrs_base8464 = load ptr, ptr @pyib_string_ptrs, align 8
  %154 = sext i32 %string_id8463 to i64
  %string_ptr_slot8465 = getelementptr inbounds ptr, ptr %string_ptrs_base8464, i64 %154
  %string_ptr8466 = load ptr, ptr %string_ptr_slot8465, align 8
  %puts11082 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr8466)
  br label %print_after8446

print_list8441:                                   ; preds = %for1284_yield
  %putchar11088 = tail call i32 @putchar(i32 91)
  %list_len_id8469 = fptoui double %list_value8413 to i32
  %list_length_ptr_base8470 = load ptr, ptr @pyib_list_lengths, align 8
  %155 = sext i32 %list_len_id8469 to i64
  %list_length_ptr8471 = getelementptr inbounds i32, ptr %list_length_ptr_base8470, i64 %155
  %list_len8472 = load i32, ptr %list_length_ptr8471, align 4
  %print_list_keep_going847811424.not = icmp eq i32 %list_len8472, 0
  br i1 %print_list_keep_going847811424.not, label %print_list_after8476, label %print_list_value8482.peel

print_list_value8482.peel:                        ; preds = %print_list8441
  %list_value_base_slot_base8485.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8486.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8485.peel, i64 %155
  %list_value_base8487.peel = load ptr, ptr %list_value_base_slot8486.peel, align 8
  %list_value8493.peel = load double, ptr %list_value_base8487.peel, align 8
  %print_inline_number_call8495.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value8493.peel)
  %print_list_keep_going8478.peel.not = icmp eq i32 %list_len8472, 1
  br i1 %print_list_keep_going8478.peel.not, label %print_list_after8476, label %print_list_body8475

print_tuple8442:                                  ; preds = %for1284_yield
  %putchar11084 = tail call i32 @putchar(i32 40)
  %list_len_id8500 = fptoui double %list_value8413 to i32
  %list_length_ptr_base8501 = load ptr, ptr @pyib_list_lengths, align 8
  %156 = sext i32 %list_len_id8500 to i64
  %list_length_ptr8502 = getelementptr inbounds i32, ptr %list_length_ptr_base8501, i64 %156
  %list_len8503 = load i32, ptr %list_length_ptr8502, align 4
  %cond11518 = icmp eq i32 %list_len8503, 0
  br i1 %cond11518, label %print_tuple_close8530, label %print_list_value8513.peel

print_list_value8513.peel:                        ; preds = %print_tuple8442
  %list_value_base_slot_base8516.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8517.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8516.peel, i64 %156
  %list_value_base8518.peel = load ptr, ptr %list_value_base_slot8517.peel, align 8
  %list_value8524.peel = load double, ptr %list_value_base8518.peel, align 8
  %print_inline_number_call8526.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value8524.peel)
  %cond11519 = icmp eq i32 %list_len8503, 1
  br i1 %cond11519, label %print_tuple_single_comma8529, label %print_list_body8506

print_dict8443:                                   ; preds = %for1284_yield
  %putchar11083 = tail call i32 @putchar(i32 123)
  unreachable

print_none8444:                                   ; preds = %for1284_yield
  %puts11081 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after8446

print_number8445:                                 ; preds = %for1284_yield
  %print_number_call8578 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value8413)
  br label %print_after8446

print_after8446:                                  ; preds = %print_number8445, %print_none8444, %print_tuple_close8530, %print_list_after8476, %print_string8440, %print_false8460, %print_true8459
  %iter_has_next_pos8389 = fcmp olt double %iter_next8392, %list_iter_len_f648370
  br i1 %iter_has_next_pos8389, label %for1284_yield, label %b1312

print_true8459:                                   ; preds = %print_bool8439
  %puts11092 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after8446

print_false8460:                                  ; preds = %print_bool8439
  %puts11091 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after8446

print_list_body8475:                              ; preds = %print_list_value8482.peel, %print_list_body8475
  %storemerge1108911425 = phi i32 [ %print_list_next8497, %print_list_body8475 ], [ 1, %print_list_value8482.peel ]
  %print_list_comma_call8483 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base8485 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8486 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8485, i64 %155
  %list_value_base8487 = load ptr, ptr %list_value_base_slot8486, align 8
  %157 = sext i32 %storemerge1108911425 to i64
  %list_value_ptr8488 = getelementptr inbounds double, ptr %list_value_base8487, i64 %157
  %list_value8493 = load double, ptr %list_value_ptr8488, align 8
  %print_inline_number_call8495 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value8493)
  %print_list_next8497 = add nuw i32 %storemerge1108911425, 1
  %print_list_keep_going8478 = icmp ult i32 %print_list_next8497, %list_len8472
  br i1 %print_list_keep_going8478, label %print_list_body8475, label %print_list_after8476, !llvm.loop !27

print_list_after8476:                             ; preds = %print_list_body8475, %print_list_value8482.peel, %print_list8441
  %puts11090 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after8446

print_list_body8506:                              ; preds = %print_list_value8513.peel, %print_list_body8506
  %storemerge1108511423 = phi i32 [ %print_list_next8528, %print_list_body8506 ], [ 1, %print_list_value8513.peel ]
  %print_list_comma_call8514 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base8516 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8517 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8516, i64 %156
  %list_value_base8518 = load ptr, ptr %list_value_base_slot8517, align 8
  %158 = sext i32 %storemerge1108511423 to i64
  %list_value_ptr8519 = getelementptr inbounds double, ptr %list_value_base8518, i64 %158
  %list_value8524 = load double, ptr %list_value_ptr8519, align 8
  %print_inline_number_call8526 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value8524)
  %print_list_next8528 = add nuw i32 %storemerge1108511423, 1
  %print_list_keep_going8509 = icmp ult i32 %print_list_next8528, %list_len8503
  br i1 %print_list_keep_going8509, label %print_list_body8506, label %print_tuple_close8530, !llvm.loop !28

print_tuple_single_comma8529:                     ; preds = %print_list_value8513.peel
  %putchar11086 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close8530

print_tuple_close8530:                            ; preds = %print_list_body8506, %print_tuple8442, %print_tuple_single_comma8529
  %puts11087 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after8446

list_table_grow8674:                              ; preds = %b1312
  %list_table_is_empty8676 = icmp eq i32 %list_table_capacity8672, 0
  %list_table_doubled8677 = shl i32 %list_table_capacity8672, 1
  %list_table_new_capacity8678 = select i1 %list_table_is_empty8676, i32 256, i32 %list_table_doubled8677
  %list_table_ptr_bytes8679 = shl i32 %list_table_new_capacity8678, 3
  %list_table_i32_bytes8680 = shl i32 %list_table_new_capacity8678, 2
  %list_table_old8681 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new8682 = tail call ptr @realloc(ptr %list_table_old8681, i32 %list_table_ptr_bytes8679)
  store ptr %list_table_new8682, ptr @pyib_list_value_ptrs, align 8
  %list_table_old8683 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new8684 = tail call ptr @realloc(ptr %list_table_old8683, i32 %list_table_ptr_bytes8679)
  store ptr %list_table_new8684, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old8685 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new8686 = tail call ptr @realloc(ptr %list_table_old8685, i32 %list_table_i32_bytes8680)
  store ptr %list_table_new8686, ptr @pyib_list_lengths, align 8
  %list_table_old8687 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new8688 = tail call ptr @realloc(ptr %list_table_old8687, i32 %list_table_i32_bytes8680)
  store ptr %list_table_new8688, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity8678, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after8675

list_table_grow_after8675:                        ; preds = %list_table_grow8674, %b1312
  %list_length_ptr_base8689 = load ptr, ptr @pyib_list_lengths, align 8
  %159 = sext i32 %list_id8670 to i64
  %list_length_ptr8690 = getelementptr inbounds i32, ptr %list_length_ptr_base8689, i64 %159
  store i32 0, ptr %list_length_ptr8690, align 4
  %list_capacity_ptr_base8691 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8692 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8691, i64 %159
  store i32 8, ptr %list_capacity_ptr8692, align 4
  %list_values_alloc8693 = tail call ptr @malloc(i32 64)
  %list_tags_alloc8694 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base8695 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8696 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8695, i64 %159
  %list_tag_base_slot_base8697 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8698 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8697, i64 %159
  store ptr %list_values_alloc8693, ptr %list_value_base_slot8696, align 8
  store ptr %list_tags_alloc8694, ptr %list_tag_base_slot8698, align 8
  %slice_in_range_pos870611430 = icmp sgt i32 %list_len8640, 4
  br i1 %slice_in_range_pos870611430, label %slice_loop_body8703, label %slice_loop_after8704

slice_loop_body8703:                              ; preds = %list_table_grow_after8675
  %list_value_base_slot_base8710 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8711 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8710, i64 %17
  %list_value_base8712 = load ptr, ptr %list_value_base_slot8711, align 8
  %list_value_ptr8713 = getelementptr inbounds double, ptr %list_value_base8712, i64 4
  %list_tag_base_slot_base8714 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8715 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8714, i64 %17
  %list_tag_base8716 = load ptr, ptr %list_tag_base_slot8715, align 8
  %list_tag_ptr8717 = getelementptr inbounds i32, ptr %list_tag_base8716, i64 4
  %list_value8718 = load double, ptr %list_value_ptr8713, align 8
  %list_tag8719 = load i32, ptr %list_tag_ptr8717, align 4
  %list_length_ptr_base8721 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8722 = getelementptr inbounds i32, ptr %list_length_ptr_base8721, i64 %159
  %list_len8723 = load i32, ptr %list_length_ptr8722, align 4
  %list_capacity_ptr_base8725 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8726 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8725, i64 %159
  %list_capacity8727 = load i32, ptr %list_capacity_ptr8726, align 4
  %list_needs_growth8728.not = icmp ult i32 %list_len8723, %list_capacity8727
  br i1 %list_needs_growth8728.not, label %list_grow_after8730, label %list_grow8729

slice_loop_after8704:                             ; preds = %list_grow_after8730, %list_table_grow_after8675
  %list_length_ptr_base8779 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8780 = getelementptr inbounds i32, ptr %list_length_ptr_base8779, i64 %159
  %list_len8781 = load i32, ptr %list_length_ptr8780, align 4
  %len_f648782 = uitofp i32 %list_len8781 to double
  %print_number_call8932 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f648782)
  %list_length_ptr_base8956 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8957 = getelementptr inbounds i32, ptr %list_length_ptr_base8956, i64 %159
  %list_len8958 = load i32, ptr %list_length_ptr8957, align 4
  %list_iter_len_f648959 = uitofp i32 %list_len8958 to double
  %iter_has_next_pos897811439.not = icmp eq i32 %list_len8958, 0
  br i1 %iter_has_next_pos897811439.not, label %b1404, label %for1376_yield.lr.ph

for1376_yield.lr.ph:                              ; preds = %slice_loop_after8704
  %160 = sext i32 %list_id8670 to i64
  br label %for1376_yield

list_grow8729:                                    ; preds = %slice_loop_body8703
  %list_capacity_doubled8731 = shl i32 %list_capacity8727, 1
  %list_required_capacity8732 = add i32 %list_len8723, 1
  %list_new_capacity8734 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled8731, i32 %list_required_capacity8732)
  %list_value_bytes8735 = shl i32 %list_new_capacity8734, 3
  %list_tag_bytes8736 = shl i32 %list_new_capacity8734, 2
  %list_value_base_slot8738 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8710, i64 %159
  %list_tag_base_slot8740 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8714, i64 %159
  %old_list_values8741 = load ptr, ptr %list_value_base_slot8738, align 8
  %old_list_tags8742 = load ptr, ptr %list_tag_base_slot8740, align 8
  %new_list_values8743 = tail call ptr @realloc(ptr %old_list_values8741, i32 %list_value_bytes8735)
  %new_list_tags8744 = tail call ptr @realloc(ptr %old_list_tags8742, i32 %list_tag_bytes8736)
  store ptr %new_list_values8743, ptr %list_value_base_slot8738, align 8
  store ptr %new_list_tags8744, ptr %list_tag_base_slot8740, align 8
  store i32 %list_new_capacity8734, ptr %list_capacity_ptr8726, align 4
  br label %list_grow_after8730

list_grow_after8730:                              ; preds = %list_grow8729, %slice_loop_body8703
  %list_value_base_slot_base8746 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8747 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8746, i64 %159
  %list_value_base8748 = load ptr, ptr %list_value_base_slot8747, align 8
  %161 = sext i32 %list_len8723 to i64
  %list_value_ptr8749 = getelementptr inbounds double, ptr %list_value_base8748, i64 %161
  %list_tag_base_slot_base8750 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8751 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8750, i64 %159
  %list_tag_base8752 = load ptr, ptr %list_tag_base_slot8751, align 8
  %list_tag_ptr8753 = getelementptr inbounds i32, ptr %list_tag_base8752, i64 %161
  store double %list_value8718, ptr %list_value_ptr8749, align 8
  store i32 %list_tag8719, ptr %list_tag_ptr8753, align 4
  %list_len_inc8754 = add i32 %list_len8723, 1
  store i32 %list_len_inc8754, ptr %list_length_ptr8722, align 4
  br label %slice_loop_after8704

for1376_yield:                                    ; preds = %for1376_yield.lr.ph, %print_after9035
  %iter_next89811143811442 = phi double [ 0.000000e+00, %for1376_yield.lr.ph ], [ %iter_next8981, %print_after9035 ]
  %iter_next8981 = fadd double %iter_next89811143811442, 1.000000e+00
  %container_iter_index8992 = fptoui double %iter_next89811143811442 to i32
  %list_value_base_slot_base8994 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8995 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8994, i64 %160
  %list_value_base8996 = load ptr, ptr %list_value_base_slot8995, align 8
  %162 = sext i32 %container_iter_index8992 to i64
  %list_value_ptr8997 = getelementptr inbounds double, ptr %list_value_base8996, i64 %162
  %list_tag_base_slot_base8998 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8999 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8998, i64 %160
  %list_tag_base9000 = load ptr, ptr %list_tag_base_slot8999, align 8
  %list_tag_ptr9001 = getelementptr inbounds i32, ptr %list_tag_base9000, i64 %162
  %list_value9002 = load double, ptr %list_value_ptr8997, align 8
  %list_tag9003 = load i32, ptr %list_tag_ptr9001, align 4
  switch i32 %list_tag9003, label %print_number9034 [
    i32 1, label %print_bool9028
    i32 5, label %print_list9030
    i32 7, label %print_tuple9031
    i32 6, label %print_dict9032
    i32 4, label %print_string9029
    i32 10, label %print_none9033
  ]

print_bool9028:                                   ; preds = %for1376_yield
  %bool_true9047 = fcmp ueq double %list_value9002, 0.000000e+00
  br i1 %bool_true9047, label %print_false9049, label %print_true9048

print_string9029:                                 ; preds = %for1376_yield
  %string_id9052 = fptoui double %list_value9002 to i32
  %string_ptrs_base9053 = load ptr, ptr @pyib_string_ptrs, align 8
  %163 = sext i32 %string_id9052 to i64
  %string_ptr_slot9054 = getelementptr inbounds ptr, ptr %string_ptrs_base9053, i64 %163
  %string_ptr9055 = load ptr, ptr %string_ptr_slot9054, align 8
  %puts11068 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr9055)
  br label %print_after9035

print_list9030:                                   ; preds = %for1376_yield
  %putchar11074 = tail call i32 @putchar(i32 91)
  %list_len_id9058 = fptoui double %list_value9002 to i32
  %list_length_ptr_base9059 = load ptr, ptr @pyib_list_lengths, align 8
  %164 = sext i32 %list_len_id9058 to i64
  %list_length_ptr9060 = getelementptr inbounds i32, ptr %list_length_ptr_base9059, i64 %164
  %list_len9061 = load i32, ptr %list_length_ptr9060, align 4
  %print_list_keep_going906711435.not = icmp eq i32 %list_len9061, 0
  br i1 %print_list_keep_going906711435.not, label %print_list_after9065, label %print_list_value9071.peel

print_list_value9071.peel:                        ; preds = %print_list9030
  %list_value_base_slot_base9074.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9075.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base9074.peel, i64 %164
  %list_value_base9076.peel = load ptr, ptr %list_value_base_slot9075.peel, align 8
  %list_value9082.peel = load double, ptr %list_value_base9076.peel, align 8
  %print_inline_number_call9084.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value9082.peel)
  %print_list_keep_going9067.peel.not = icmp eq i32 %list_len9061, 1
  br i1 %print_list_keep_going9067.peel.not, label %print_list_after9065, label %print_list_body9064

print_tuple9031:                                  ; preds = %for1376_yield
  %putchar11070 = tail call i32 @putchar(i32 40)
  %list_len_id9089 = fptoui double %list_value9002 to i32
  %list_length_ptr_base9090 = load ptr, ptr @pyib_list_lengths, align 8
  %165 = sext i32 %list_len_id9089 to i64
  %list_length_ptr9091 = getelementptr inbounds i32, ptr %list_length_ptr_base9090, i64 %165
  %list_len9092 = load i32, ptr %list_length_ptr9091, align 4
  %cond11520 = icmp eq i32 %list_len9092, 0
  br i1 %cond11520, label %print_tuple_close9119, label %print_list_value9102.peel

print_list_value9102.peel:                        ; preds = %print_tuple9031
  %list_value_base_slot_base9105.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9106.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base9105.peel, i64 %165
  %list_value_base9107.peel = load ptr, ptr %list_value_base_slot9106.peel, align 8
  %list_value9113.peel = load double, ptr %list_value_base9107.peel, align 8
  %print_inline_number_call9115.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value9113.peel)
  %cond11521 = icmp eq i32 %list_len9092, 1
  br i1 %cond11521, label %print_tuple_single_comma9118, label %print_list_body9095

print_dict9032:                                   ; preds = %for1376_yield
  %putchar11069 = tail call i32 @putchar(i32 123)
  unreachable

print_none9033:                                   ; preds = %for1376_yield
  %puts11067 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after9035

print_number9034:                                 ; preds = %for1376_yield
  %print_number_call9167 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value9002)
  br label %print_after9035

print_after9035:                                  ; preds = %print_number9034, %print_none9033, %print_tuple_close9119, %print_list_after9065, %print_string9029, %print_false9049, %print_true9048
  %iter_has_next_pos8978 = fcmp olt double %iter_next8981, %list_iter_len_f648959
  br i1 %iter_has_next_pos8978, label %for1376_yield, label %b1404

print_true9048:                                   ; preds = %print_bool9028
  %puts11078 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after9035

print_false9049:                                  ; preds = %print_bool9028
  %puts11077 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after9035

print_list_body9064:                              ; preds = %print_list_value9071.peel, %print_list_body9064
  %storemerge1107511436 = phi i32 [ %print_list_next9086, %print_list_body9064 ], [ 1, %print_list_value9071.peel ]
  %print_list_comma_call9072 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base9074 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9075 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9074, i64 %164
  %list_value_base9076 = load ptr, ptr %list_value_base_slot9075, align 8
  %166 = sext i32 %storemerge1107511436 to i64
  %list_value_ptr9077 = getelementptr inbounds double, ptr %list_value_base9076, i64 %166
  %list_value9082 = load double, ptr %list_value_ptr9077, align 8
  %print_inline_number_call9084 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value9082)
  %print_list_next9086 = add nuw i32 %storemerge1107511436, 1
  %print_list_keep_going9067 = icmp ult i32 %print_list_next9086, %list_len9061
  br i1 %print_list_keep_going9067, label %print_list_body9064, label %print_list_after9065, !llvm.loop !29

print_list_after9065:                             ; preds = %print_list_body9064, %print_list_value9071.peel, %print_list9030
  %puts11076 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after9035

print_list_body9095:                              ; preds = %print_list_value9102.peel, %print_list_body9095
  %storemerge1107111433 = phi i32 [ %print_list_next9117, %print_list_body9095 ], [ 1, %print_list_value9102.peel ]
  %print_list_comma_call9103 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base9105 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9106 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9105, i64 %165
  %list_value_base9107 = load ptr, ptr %list_value_base_slot9106, align 8
  %167 = sext i32 %storemerge1107111433 to i64
  %list_value_ptr9108 = getelementptr inbounds double, ptr %list_value_base9107, i64 %167
  %list_value9113 = load double, ptr %list_value_ptr9108, align 8
  %print_inline_number_call9115 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value9113)
  %print_list_next9117 = add nuw i32 %storemerge1107111433, 1
  %print_list_keep_going9098 = icmp ult i32 %print_list_next9117, %list_len9092
  br i1 %print_list_keep_going9098, label %print_list_body9095, label %print_tuple_close9119, !llvm.loop !30

print_tuple_single_comma9118:                     ; preds = %print_list_value9102.peel
  %putchar11072 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close9119

print_tuple_close9119:                            ; preds = %print_list_body9095, %print_tuple9031, %print_tuple_single_comma9118
  %puts11073 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after9035

list_table_grow9263:                              ; preds = %b1404
  %list_table_is_empty9265 = icmp eq i32 %list_table_capacity9261, 0
  %list_table_doubled9266 = shl i32 %list_table_capacity9261, 1
  %list_table_new_capacity9267 = select i1 %list_table_is_empty9265, i32 256, i32 %list_table_doubled9266
  %list_table_ptr_bytes9268 = shl i32 %list_table_new_capacity9267, 3
  %list_table_i32_bytes9269 = shl i32 %list_table_new_capacity9267, 2
  %list_table_old9270 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9271 = tail call ptr @realloc(ptr %list_table_old9270, i32 %list_table_ptr_bytes9268)
  store ptr %list_table_new9271, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9272 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9273 = tail call ptr @realloc(ptr %list_table_old9272, i32 %list_table_ptr_bytes9268)
  store ptr %list_table_new9273, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9274 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9275 = tail call ptr @realloc(ptr %list_table_old9274, i32 %list_table_i32_bytes9269)
  store ptr %list_table_new9275, ptr @pyib_list_lengths, align 8
  %list_table_old9276 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9277 = tail call ptr @realloc(ptr %list_table_old9276, i32 %list_table_i32_bytes9269)
  store ptr %list_table_new9277, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9267, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9264

list_table_grow_after9264:                        ; preds = %list_table_grow9263, %b1404
  %list_length_ptr_base9278 = load ptr, ptr @pyib_list_lengths, align 8
  %168 = sext i32 %list_id9259 to i64
  %list_length_ptr9279 = getelementptr inbounds i32, ptr %list_length_ptr_base9278, i64 %168
  store i32 0, ptr %list_length_ptr9279, align 4
  %list_capacity_ptr_base9280 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9281 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9280, i64 %168
  store i32 8, ptr %list_capacity_ptr9281, align 4
  %list_values_alloc9282 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9283 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9284 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9285 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9284, i64 %168
  %list_tag_base_slot_base9286 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9287 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9286, i64 %168
  store ptr %list_values_alloc9282, ptr %list_value_base_slot9285, align 8
  store ptr %list_tags_alloc9283, ptr %list_tag_base_slot9287, align 8
  %list_length_ptr_base9368 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9369 = getelementptr inbounds i32, ptr %list_length_ptr_base9368, i64 %168
  %list_len9370 = load i32, ptr %list_length_ptr9369, align 4
  %len_f649371 = uitofp i32 %list_len9370 to double
  %print_number_call9521 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f649371)
  %list_length_ptr_base9581 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9582 = getelementptr inbounds i32, ptr %list_length_ptr_base9581, i64 %17
  %list_len9583 = load i32, ptr %list_length_ptr9582, align 4
  %clamped_end_hi9612 = tail call i32 @llvm.smin.i32(i32 %list_len9583, i32 30)
  %list_id9613 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9614 = add i32 %list_id9613, 1
  store i32 %next_list_id9614, ptr @pyib_next_list_id, align 4
  %list_table_capacity9615 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9616.not = icmp ult i32 %list_id9613, %list_table_capacity9615
  br i1 %list_table_needs_growth9616.not, label %list_table_grow_after9618, label %list_table_grow9617

list_table_grow9617:                              ; preds = %list_table_grow_after9264
  %list_table_is_empty9619 = icmp eq i32 %list_table_capacity9615, 0
  %list_table_doubled9620 = shl i32 %list_table_capacity9615, 1
  %list_table_new_capacity9621 = select i1 %list_table_is_empty9619, i32 256, i32 %list_table_doubled9620
  %list_table_ptr_bytes9622 = shl i32 %list_table_new_capacity9621, 3
  %list_table_i32_bytes9623 = shl i32 %list_table_new_capacity9621, 2
  %list_table_old9624 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9625 = tail call ptr @realloc(ptr %list_table_old9624, i32 %list_table_ptr_bytes9622)
  store ptr %list_table_new9625, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9626 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9627 = tail call ptr @realloc(ptr %list_table_old9626, i32 %list_table_ptr_bytes9622)
  store ptr %list_table_new9627, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9628 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9629 = tail call ptr @realloc(ptr %list_table_old9628, i32 %list_table_i32_bytes9623)
  store ptr %list_table_new9629, ptr @pyib_list_lengths, align 8
  %list_table_old9630 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9631 = tail call ptr @realloc(ptr %list_table_old9630, i32 %list_table_i32_bytes9623)
  store ptr %list_table_new9631, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9621, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9618

list_table_grow_after9618:                        ; preds = %list_table_grow9617, %list_table_grow_after9264
  %list_length_ptr_base9632 = load ptr, ptr @pyib_list_lengths, align 8
  %169 = sext i32 %list_id9613 to i64
  %list_length_ptr9633 = getelementptr inbounds i32, ptr %list_length_ptr_base9632, i64 %169
  store i32 0, ptr %list_length_ptr9633, align 4
  %list_capacity_ptr_base9634 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9635 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9634, i64 %169
  store i32 8, ptr %list_capacity_ptr9635, align 4
  %list_values_alloc9636 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9637 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9638 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9639 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9638, i64 %169
  %list_tag_base_slot_base9640 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9641 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9640, i64 %169
  store ptr %list_values_alloc9636, ptr %list_value_base_slot9639, align 8
  store ptr %list_tags_alloc9637, ptr %list_tag_base_slot9641, align 8
  %slice_in_range_pos964911445 = icmp sgt i32 %list_len9583, 20
  br i1 %slice_in_range_pos964911445, label %slice_loop_body9646, label %slice_loop_after9647

slice_loop_body9646:                              ; preds = %list_table_grow_after9618, %list_grow_after9673
  %storemerge1105111446 = phi i32 [ %slice_next9698, %list_grow_after9673 ], [ 20, %list_table_grow_after9618 ]
  %list_value_base_slot_base9653 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9654 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9653, i64 %17
  %list_value_base9655 = load ptr, ptr %list_value_base_slot9654, align 8
  %170 = zext nneg i32 %storemerge1105111446 to i64
  %list_value_ptr9656 = getelementptr inbounds double, ptr %list_value_base9655, i64 %170
  %list_tag_base_slot_base9657 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9658 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9657, i64 %17
  %list_tag_base9659 = load ptr, ptr %list_tag_base_slot9658, align 8
  %list_tag_ptr9660 = getelementptr inbounds i32, ptr %list_tag_base9659, i64 %170
  %list_value9661 = load double, ptr %list_value_ptr9656, align 8
  %list_tag9662 = load i32, ptr %list_tag_ptr9660, align 4
  %list_length_ptr_base9664 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9665 = getelementptr inbounds i32, ptr %list_length_ptr_base9664, i64 %169
  %list_len9666 = load i32, ptr %list_length_ptr9665, align 4
  %list_capacity_ptr_base9668 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9669 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9668, i64 %169
  %list_capacity9670 = load i32, ptr %list_capacity_ptr9669, align 4
  %list_needs_growth9671.not = icmp ult i32 %list_len9666, %list_capacity9670
  br i1 %list_needs_growth9671.not, label %list_grow_after9673, label %list_grow9672

slice_loop_after9647:                             ; preds = %list_grow_after9673, %list_table_grow_after9618
  %list_length_ptr_base9722 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9723 = getelementptr inbounds i32, ptr %list_length_ptr_base9722, i64 %169
  %list_len9724 = load i32, ptr %list_length_ptr9723, align 4
  %len_f649725 = uitofp i32 %list_len9724 to double
  %print_number_call9875 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f649725)
  %list_length_ptr_base9935 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9936 = getelementptr inbounds i32, ptr %list_length_ptr_base9935, i64 %17
  %list_len9937 = load i32, ptr %list_length_ptr9936, align 4
  %clamped_end_hi9966 = tail call i32 @llvm.smin.i32(i32 %list_len9937, i32 20)
  %list_id9967 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9968 = add i32 %list_id9967, 1
  store i32 %next_list_id9968, ptr @pyib_next_list_id, align 4
  %list_table_capacity9969 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9970.not = icmp ult i32 %list_id9967, %list_table_capacity9969
  br i1 %list_table_needs_growth9970.not, label %list_table_grow_after9972, label %list_table_grow9971

list_grow9672:                                    ; preds = %slice_loop_body9646
  %list_capacity_doubled9674 = shl i32 %list_capacity9670, 1
  %list_required_capacity9675 = add i32 %list_len9666, 1
  %list_new_capacity9677 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled9674, i32 %list_required_capacity9675)
  %list_value_bytes9678 = shl i32 %list_new_capacity9677, 3
  %list_tag_bytes9679 = shl i32 %list_new_capacity9677, 2
  %list_value_base_slot9681 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9653, i64 %169
  %list_tag_base_slot9683 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9657, i64 %169
  %old_list_values9684 = load ptr, ptr %list_value_base_slot9681, align 8
  %old_list_tags9685 = load ptr, ptr %list_tag_base_slot9683, align 8
  %new_list_values9686 = tail call ptr @realloc(ptr %old_list_values9684, i32 %list_value_bytes9678)
  %new_list_tags9687 = tail call ptr @realloc(ptr %old_list_tags9685, i32 %list_tag_bytes9679)
  store ptr %new_list_values9686, ptr %list_value_base_slot9681, align 8
  store ptr %new_list_tags9687, ptr %list_tag_base_slot9683, align 8
  store i32 %list_new_capacity9677, ptr %list_capacity_ptr9669, align 4
  br label %list_grow_after9673

list_grow_after9673:                              ; preds = %list_grow9672, %slice_loop_body9646
  %list_value_base_slot_base9689 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9690 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9689, i64 %169
  %list_value_base9691 = load ptr, ptr %list_value_base_slot9690, align 8
  %171 = sext i32 %list_len9666 to i64
  %list_value_ptr9692 = getelementptr inbounds double, ptr %list_value_base9691, i64 %171
  %list_tag_base_slot_base9693 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9694 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9693, i64 %169
  %list_tag_base9695 = load ptr, ptr %list_tag_base_slot9694, align 8
  %list_tag_ptr9696 = getelementptr inbounds i32, ptr %list_tag_base9695, i64 %171
  store double %list_value9661, ptr %list_value_ptr9692, align 8
  store i32 %list_tag9662, ptr %list_tag_ptr9696, align 4
  %list_len_inc9697 = add i32 %list_len9666, 1
  store i32 %list_len_inc9697, ptr %list_length_ptr9665, align 4
  %slice_next9698 = add nuw nsw i32 %storemerge1105111446, 1
  %slice_in_range_pos9649 = icmp slt i32 %slice_next9698, %clamped_end_hi9612
  br i1 %slice_in_range_pos9649, label %slice_loop_body9646, label %slice_loop_after9647

list_table_grow9971:                              ; preds = %slice_loop_after9647
  %list_table_is_empty9973 = icmp eq i32 %list_table_capacity9969, 0
  %list_table_doubled9974 = shl i32 %list_table_capacity9969, 1
  %list_table_new_capacity9975 = select i1 %list_table_is_empty9973, i32 256, i32 %list_table_doubled9974
  %list_table_ptr_bytes9976 = shl i32 %list_table_new_capacity9975, 3
  %list_table_i32_bytes9977 = shl i32 %list_table_new_capacity9975, 2
  %list_table_old9978 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9979 = tail call ptr @realloc(ptr %list_table_old9978, i32 %list_table_ptr_bytes9976)
  store ptr %list_table_new9979, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9980 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9981 = tail call ptr @realloc(ptr %list_table_old9980, i32 %list_table_ptr_bytes9976)
  store ptr %list_table_new9981, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9982 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9983 = tail call ptr @realloc(ptr %list_table_old9982, i32 %list_table_i32_bytes9977)
  store ptr %list_table_new9983, ptr @pyib_list_lengths, align 8
  %list_table_old9984 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9985 = tail call ptr @realloc(ptr %list_table_old9984, i32 %list_table_i32_bytes9977)
  store ptr %list_table_new9985, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9975, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9972

list_table_grow_after9972:                        ; preds = %list_table_grow9971, %slice_loop_after9647
  %list_length_ptr_base9986 = load ptr, ptr @pyib_list_lengths, align 8
  %172 = sext i32 %list_id9967 to i64
  %list_length_ptr9987 = getelementptr inbounds i32, ptr %list_length_ptr_base9986, i64 %172
  store i32 0, ptr %list_length_ptr9987, align 4
  %list_capacity_ptr_base9988 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9989 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9988, i64 %172
  store i32 8, ptr %list_capacity_ptr9989, align 4
  %list_values_alloc9990 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9991 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9992 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9993 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9992, i64 %172
  %list_tag_base_slot_base9994 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9995 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9994, i64 %172
  store ptr %list_values_alloc9990, ptr %list_value_base_slot9993, align 8
  store ptr %list_tags_alloc9991, ptr %list_tag_base_slot9995, align 8
  %slice_in_range_pos1000311447 = icmp sgt i32 %list_len9937, 5
  br i1 %slice_in_range_pos1000311447, label %slice_loop_body10000, label %slice_loop_after10001

slice_loop_body10000:                             ; preds = %list_table_grow_after9972, %list_grow_after10027
  %storemerge1105211448 = phi i32 [ %slice_next10052, %list_grow_after10027 ], [ 5, %list_table_grow_after9972 ]
  %list_value_base_slot_base10007 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10008 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10007, i64 %17
  %list_value_base10009 = load ptr, ptr %list_value_base_slot10008, align 8
  %173 = zext nneg i32 %storemerge1105211448 to i64
  %list_value_ptr10010 = getelementptr inbounds double, ptr %list_value_base10009, i64 %173
  %list_tag_base_slot_base10011 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot10012 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base10011, i64 %17
  %list_tag_base10013 = load ptr, ptr %list_tag_base_slot10012, align 8
  %list_tag_ptr10014 = getelementptr inbounds i32, ptr %list_tag_base10013, i64 %173
  %list_value10015 = load double, ptr %list_value_ptr10010, align 8
  %list_tag10016 = load i32, ptr %list_tag_ptr10014, align 4
  %list_length_ptr_base10018 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr10019 = getelementptr inbounds i32, ptr %list_length_ptr_base10018, i64 %172
  %list_len10020 = load i32, ptr %list_length_ptr10019, align 4
  %list_capacity_ptr_base10022 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr10023 = getelementptr inbounds i32, ptr %list_capacity_ptr_base10022, i64 %172
  %list_capacity10024 = load i32, ptr %list_capacity_ptr10023, align 4
  %list_needs_growth10025.not = icmp ult i32 %list_len10020, %list_capacity10024
  br i1 %list_needs_growth10025.not, label %list_grow_after10027, label %list_grow10026

slice_loop_after10001:                            ; preds = %list_grow_after10027, %list_table_grow_after9972
  %list_length_ptr_base10076 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr10077 = getelementptr inbounds i32, ptr %list_length_ptr_base10076, i64 %172
  %list_len10078 = load i32, ptr %list_length_ptr10077, align 4
  %len_f6410079 = uitofp i32 %list_len10078 to double
  %print_number_call10229 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %len_f6410079)
  %list_length_ptr_base10253 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr10254 = getelementptr inbounds i32, ptr %list_length_ptr_base10253, i64 %172
  %list_len10255 = load i32, ptr %list_length_ptr10254, align 4
  %list_iter_len_f6410256 = uitofp i32 %list_len10255 to double
  %iter_has_next_pos1027511456.not = icmp eq i32 %list_len10255, 0
  br i1 %iter_has_next_pos1027511456.not, label %b1616, label %for1588_yield.lr.ph

for1588_yield.lr.ph:                              ; preds = %slice_loop_after10001
  %174 = sext i32 %list_id9967 to i64
  br label %for1588_yield

list_grow10026:                                   ; preds = %slice_loop_body10000
  %list_capacity_doubled10028 = shl i32 %list_capacity10024, 1
  %list_required_capacity10029 = add i32 %list_len10020, 1
  %list_new_capacity10031 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled10028, i32 %list_required_capacity10029)
  %list_value_bytes10032 = shl i32 %list_new_capacity10031, 3
  %list_tag_bytes10033 = shl i32 %list_new_capacity10031, 2
  %list_value_base_slot10035 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10007, i64 %172
  %list_tag_base_slot10037 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base10011, i64 %172
  %old_list_values10038 = load ptr, ptr %list_value_base_slot10035, align 8
  %old_list_tags10039 = load ptr, ptr %list_tag_base_slot10037, align 8
  %new_list_values10040 = tail call ptr @realloc(ptr %old_list_values10038, i32 %list_value_bytes10032)
  %new_list_tags10041 = tail call ptr @realloc(ptr %old_list_tags10039, i32 %list_tag_bytes10033)
  store ptr %new_list_values10040, ptr %list_value_base_slot10035, align 8
  store ptr %new_list_tags10041, ptr %list_tag_base_slot10037, align 8
  store i32 %list_new_capacity10031, ptr %list_capacity_ptr10023, align 4
  br label %list_grow_after10027

list_grow_after10027:                             ; preds = %list_grow10026, %slice_loop_body10000
  %list_value_base_slot_base10043 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10044 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10043, i64 %172
  %list_value_base10045 = load ptr, ptr %list_value_base_slot10044, align 8
  %175 = sext i32 %list_len10020 to i64
  %list_value_ptr10046 = getelementptr inbounds double, ptr %list_value_base10045, i64 %175
  %list_tag_base_slot_base10047 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot10048 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base10047, i64 %172
  %list_tag_base10049 = load ptr, ptr %list_tag_base_slot10048, align 8
  %list_tag_ptr10050 = getelementptr inbounds i32, ptr %list_tag_base10049, i64 %175
  store double %list_value10015, ptr %list_value_ptr10046, align 8
  store i32 %list_tag10016, ptr %list_tag_ptr10050, align 4
  %list_len_inc10051 = add i32 %list_len10020, 1
  store i32 %list_len_inc10051, ptr %list_length_ptr10019, align 4
  %slice_next10052 = add nuw nsw i32 %storemerge1105211448, 1
  %slice_in_range_pos10003 = icmp slt i32 %slice_next10052, %clamped_end_hi9966
  br i1 %slice_in_range_pos10003, label %slice_loop_body10000, label %slice_loop_after10001

for1588_yield:                                    ; preds = %for1588_yield.lr.ph, %print_after10332
  %iter_next102781145511459 = phi double [ 0.000000e+00, %for1588_yield.lr.ph ], [ %iter_next10278, %print_after10332 ]
  %iter_next10278 = fadd double %iter_next102781145511459, 1.000000e+00
  %container_iter_index10289 = fptoui double %iter_next102781145511459 to i32
  %list_value_base_slot_base10291 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10292 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10291, i64 %174
  %list_value_base10293 = load ptr, ptr %list_value_base_slot10292, align 8
  %176 = sext i32 %container_iter_index10289 to i64
  %list_value_ptr10294 = getelementptr inbounds double, ptr %list_value_base10293, i64 %176
  %list_tag_base_slot_base10295 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot10296 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base10295, i64 %174
  %list_tag_base10297 = load ptr, ptr %list_tag_base_slot10296, align 8
  %list_tag_ptr10298 = getelementptr inbounds i32, ptr %list_tag_base10297, i64 %176
  %list_value10299 = load double, ptr %list_value_ptr10294, align 8
  %list_tag10300 = load i32, ptr %list_tag_ptr10298, align 4
  switch i32 %list_tag10300, label %print_number10331 [
    i32 1, label %print_bool10325
    i32 5, label %print_list10327
    i32 7, label %print_tuple10328
    i32 6, label %print_dict10329
    i32 4, label %print_string10326
    i32 10, label %print_none10330
  ]

print_bool10325:                                  ; preds = %for1588_yield
  %bool_true10344 = fcmp ueq double %list_value10299, 0.000000e+00
  br i1 %bool_true10344, label %print_false10346, label %print_true10345

print_string10326:                                ; preds = %for1588_yield
  %string_id10349 = fptoui double %list_value10299 to i32
  %string_ptrs_base10350 = load ptr, ptr @pyib_string_ptrs, align 8
  %177 = sext i32 %string_id10349 to i64
  %string_ptr_slot10351 = getelementptr inbounds ptr, ptr %string_ptrs_base10350, i64 %177
  %string_ptr10352 = load ptr, ptr %string_ptr_slot10351, align 8
  %puts11055 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr10352)
  br label %print_after10332

print_list10327:                                  ; preds = %for1588_yield
  %putchar11060 = tail call i32 @putchar(i32 91)
  %list_len_id10355 = fptoui double %list_value10299 to i32
  %list_length_ptr_base10356 = load ptr, ptr @pyib_list_lengths, align 8
  %178 = sext i32 %list_len_id10355 to i64
  %list_length_ptr10357 = getelementptr inbounds i32, ptr %list_length_ptr_base10356, i64 %178
  %list_len10358 = load i32, ptr %list_length_ptr10357, align 4
  %print_list_keep_going1036411452.not = icmp eq i32 %list_len10358, 0
  br i1 %print_list_keep_going1036411452.not, label %print_list_after10362, label %print_list_value10368.peel

print_list_value10368.peel:                       ; preds = %print_list10327
  %list_value_base_slot_base10371.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10372.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base10371.peel, i64 %178
  %list_value_base10373.peel = load ptr, ptr %list_value_base_slot10372.peel, align 8
  %list_value10379.peel = load double, ptr %list_value_base10373.peel, align 8
  %print_inline_number_call10381.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value10379.peel)
  %print_list_keep_going10364.peel.not = icmp eq i32 %list_len10358, 1
  br i1 %print_list_keep_going10364.peel.not, label %print_list_after10362, label %print_list_body10361

print_tuple10328:                                 ; preds = %for1588_yield
  %putchar11056 = tail call i32 @putchar(i32 40)
  %list_len_id10386 = fptoui double %list_value10299 to i32
  %list_length_ptr_base10387 = load ptr, ptr @pyib_list_lengths, align 8
  %179 = sext i32 %list_len_id10386 to i64
  %list_length_ptr10388 = getelementptr inbounds i32, ptr %list_length_ptr_base10387, i64 %179
  %list_len10389 = load i32, ptr %list_length_ptr10388, align 4
  %cond11522 = icmp eq i32 %list_len10389, 0
  br i1 %cond11522, label %print_tuple_close10416, label %print_list_value10399.peel

print_list_value10399.peel:                       ; preds = %print_tuple10328
  %list_value_base_slot_base10402.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10403.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base10402.peel, i64 %179
  %list_value_base10404.peel = load ptr, ptr %list_value_base_slot10403.peel, align 8
  %list_value10410.peel = load double, ptr %list_value_base10404.peel, align 8
  %print_inline_number_call10412.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value10410.peel)
  %cond11523 = icmp eq i32 %list_len10389, 1
  br i1 %cond11523, label %print_tuple_single_comma10415, label %print_list_body10392

print_dict10329:                                  ; preds = %for1588_yield
  %putchar = tail call i32 @putchar(i32 123)
  unreachable

print_none10330:                                  ; preds = %for1588_yield
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.741)
  br label %print_after10332

print_number10331:                                ; preds = %for1588_yield
  %print_number_call10464 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.666, double %list_value10299)
  br label %print_after10332

print_after10332:                                 ; preds = %print_number10331, %print_none10330, %print_tuple_close10416, %print_list_after10362, %print_string10326, %print_false10346, %print_true10345
  %iter_has_next_pos10275 = fcmp olt double %iter_next10278, %list_iter_len_f6410256
  br i1 %iter_has_next_pos10275, label %for1588_yield, label %b1616

print_true10345:                                  ; preds = %print_bool10325
  %puts11064 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.745)
  br label %print_after10332

print_false10346:                                 ; preds = %print_bool10325
  %puts11063 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.744)
  br label %print_after10332

print_list_body10361:                             ; preds = %print_list_value10368.peel, %print_list_body10361
  %storemerge1106111453 = phi i32 [ %print_list_next10383, %print_list_body10361 ], [ 1, %print_list_value10368.peel ]
  %print_list_comma_call10369 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base10371 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10372 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10371, i64 %178
  %list_value_base10373 = load ptr, ptr %list_value_base_slot10372, align 8
  %180 = sext i32 %storemerge1106111453 to i64
  %list_value_ptr10374 = getelementptr inbounds double, ptr %list_value_base10373, i64 %180
  %list_value10379 = load double, ptr %list_value_ptr10374, align 8
  %print_inline_number_call10381 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value10379)
  %print_list_next10383 = add nuw i32 %storemerge1106111453, 1
  %print_list_keep_going10364 = icmp ult i32 %print_list_next10383, %list_len10358
  br i1 %print_list_keep_going10364, label %print_list_body10361, label %print_list_after10362, !llvm.loop !31

print_list_after10362:                            ; preds = %print_list_body10361, %print_list_value10368.peel, %print_list10327
  %puts11062 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.743)
  br label %print_after10332

print_list_body10392:                             ; preds = %print_list_value10399.peel, %print_list_body10392
  %storemerge1105711450 = phi i32 [ %print_list_next10414, %print_list_body10392 ], [ 1, %print_list_value10399.peel ]
  %print_list_comma_call10400 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.655)
  %list_value_base_slot_base10402 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot10403 = getelementptr inbounds ptr, ptr %list_value_base_slot_base10402, i64 %179
  %list_value_base10404 = load ptr, ptr %list_value_base_slot10403, align 8
  %181 = sext i32 %storemerge1105711450 to i64
  %list_value_ptr10405 = getelementptr inbounds double, ptr %list_value_base10404, i64 %181
  %list_value10410 = load double, ptr %list_value_ptr10405, align 8
  %print_inline_number_call10412 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.656, double %list_value10410)
  %print_list_next10414 = add nuw i32 %storemerge1105711450, 1
  %print_list_keep_going10395 = icmp ult i32 %print_list_next10414, %list_len10389
  br i1 %print_list_keep_going10395, label %print_list_body10392, label %print_tuple_close10416, !llvm.loop !32

print_tuple_single_comma10415:                    ; preds = %print_list_value10399.peel
  %putchar11058 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close10416

print_tuple_close10416:                           ; preds = %print_list_body10392, %print_tuple10328, %print_tuple_single_comma10415
  %puts11059 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.742)
  br label %print_after10332
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 16)
  %string_lengths_alloc = tail call ptr @malloc(i32 8)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str.745, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str.744, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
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
