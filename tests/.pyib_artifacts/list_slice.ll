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

b76:                                              ; preds = %print_after708, %slice_loop_after
  %list_length_ptr_base878 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr879 = getelementptr inbounds i32, ptr %list_length_ptr_base878, i64 %15
  %list_len880 = load i32, ptr %list_length_ptr879, align 4
  %list_id903 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id904 = add i32 %list_id903, 1
  store i32 %next_list_id904, ptr @pyib_next_list_id, align 4
  %list_table_capacity905 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth906.not = icmp ult i32 %list_id903, %list_table_capacity905
  br i1 %list_table_needs_growth906.not, label %list_table_grow_after908, label %list_table_grow907

b144:                                             ; preds = %print_after1255, %slice_loop_after936
  %list_length_ptr_base1425 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1426 = getelementptr inbounds i32, ptr %list_length_ptr_base1425, i64 %15
  %list_len1427 = load i32, ptr %list_length_ptr1426, align 4
  %clamped_end_hi1449 = tail call i32 @llvm.smin.i32(i32 %list_len1427, i32 6)
  %list_id1450 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1451 = add i32 %list_id1450, 1
  store i32 %next_list_id1451, ptr @pyib_next_list_id, align 4
  %list_table_capacity1452 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1453.not = icmp ult i32 %list_id1450, %list_table_capacity1452
  br i1 %list_table_needs_growth1453.not, label %list_table_grow_after1455, label %list_table_grow1454

b212:                                             ; preds = %print_after1802, %slice_loop_after1483
  %list_length_ptr_base1972 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1973 = getelementptr inbounds i32, ptr %list_length_ptr_base1972, i64 %15
  %list_len1974 = load i32, ptr %list_length_ptr1973, align 4
  %clamped_end_hi1996 = tail call i32 @llvm.smin.i32(i32 %list_len1974, i32 7)
  %list_id1997 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1998 = add i32 %list_id1997, 1
  store i32 %next_list_id1998, ptr @pyib_next_list_id, align 4
  %list_table_capacity1999 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2000.not = icmp ult i32 %list_id1997, %list_table_capacity1999
  br i1 %list_table_needs_growth2000.not, label %list_table_grow_after2002, label %list_table_grow2001

b280:                                             ; preds = %print_after2349, %slice_loop_after2030
  %list_length_ptr_base2539 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2540 = getelementptr inbounds i32, ptr %list_length_ptr_base2539, i64 %15
  %list_len2541 = load i32, ptr %list_length_ptr2540, align 4
  %clamped_end_hi2563 = tail call i32 @llvm.smin.i32(i32 %list_len2541, i32 9)
  %list_id2564 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2565 = add i32 %list_id2564, 1
  store i32 %next_list_id2565, ptr @pyib_next_list_id, align 4
  %list_table_capacity2566 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2567.not = icmp ult i32 %list_id2564, %list_table_capacity2566
  br i1 %list_table_needs_growth2567.not, label %list_table_grow_after2569, label %list_table_grow2568

b354:                                             ; preds = %print_after2916, %slice_loop_after2597
  %list_length_ptr_base3112 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3113 = getelementptr inbounds i32, ptr %list_length_ptr_base3112, i64 %15
  %list_len3114 = load i32, ptr %list_length_ptr3113, align 4
  %list_id3144 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3145 = add i32 %list_id3144, 1
  store i32 %next_list_id3145, ptr @pyib_next_list_id, align 4
  %list_table_capacity3146 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3147.not = icmp ult i32 %list_id3144, %list_table_capacity3146
  br i1 %list_table_needs_growth3147.not, label %list_table_grow_after3149, label %list_table_grow3148

b428:                                             ; preds = %print_after3497, %slice_loop_after3178
  %list_length_ptr_base3693 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3694 = getelementptr inbounds i32, ptr %list_length_ptr_base3693, i64 %15
  %list_len3695 = load i32, ptr %list_length_ptr3694, align 4
  %len_f643696 = uitofp i32 %list_len3695 to double
  %default_start_sub3700 = fadd double %len_f643696, -1.000000e+00
  %start_negative3704 = fcmp olt double %default_start_sub3700, 0.000000e+00
  %start_plus_len3705 = select i1 %start_negative3704, double %len_f643696, double -0.000000e+00
  %adjusted_start3706 = fadd double %default_start_sub3700, %start_plus_len3705
  %actual_start3707 = fptosi double %adjusted_start3706 to i32
  %clamped_start3709 = tail call i32 @llvm.smax.i32(i32 %actual_start3707, i32 0)
  %clamped_end_hi3724 = tail call i32 @llvm.smin.i32(i32 %list_len3695, i32 -1)
  %list_id3725 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3726 = add i32 %list_id3725, 1
  store i32 %next_list_id3726, ptr @pyib_next_list_id, align 4
  %list_table_capacity3727 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3728.not = icmp ult i32 %list_id3725, %list_table_capacity3727
  br i1 %list_table_needs_growth3728.not, label %list_table_grow_after3730, label %list_table_grow3729

b502:                                             ; preds = %print_after4078, %slice_loop_after3759
  %list_length_ptr_base4274 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4275 = getelementptr inbounds i32, ptr %list_length_ptr_base4274, i64 %15
  %list_len4276 = load i32, ptr %list_length_ptr4275, align 4
  %clamped_end_hi4305 = tail call i32 @llvm.smin.i32(i32 %list_len4276, i32 2)
  %list_id4306 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4307 = add i32 %list_id4306, 1
  store i32 %next_list_id4307, ptr @pyib_next_list_id, align 4
  %list_table_capacity4308 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4309.not = icmp ult i32 %list_id4306, %list_table_capacity4308
  br i1 %list_table_needs_growth4309.not, label %list_table_grow_after4311, label %list_table_grow4310

b576:                                             ; preds = %print_after4659, %slice_loop_after4340
  %list_length_ptr_base4855 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4856 = getelementptr inbounds i32, ptr %list_length_ptr_base4855, i64 %15
  %list_len4857 = load i32, ptr %list_length_ptr4856, align 4
  %clamped_end_hi4886 = tail call i32 @llvm.smin.i32(i32 %list_len4857, i32 -1)
  %list_id4887 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4888 = add i32 %list_id4887, 1
  store i32 %next_list_id4888, ptr @pyib_next_list_id, align 4
  %list_table_capacity4889 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4890.not = icmp ult i32 %list_id4887, %list_table_capacity4889
  br i1 %list_table_needs_growth4890.not, label %list_table_grow_after4892, label %list_table_grow4891

b650:                                             ; preds = %print_after5240, %slice_loop_after4921
  %list_length_ptr_base5436 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5437 = getelementptr inbounds i32, ptr %list_length_ptr_base5436, i64 %15
  %list_len5438 = load i32, ptr %list_length_ptr5437, align 4
  %len_f645439 = uitofp i32 %list_len5438 to double
  %default_start_sub5443 = fadd double %len_f645439, -1.000000e+00
  %start_negative5447 = fcmp olt double %default_start_sub5443, 0.000000e+00
  %start_plus_len5448 = select i1 %start_negative5447, double %len_f645439, double -0.000000e+00
  %adjusted_start5449 = fadd double %default_start_sub5443, %start_plus_len5448
  %actual_start5450 = fptosi double %adjusted_start5449 to i32
  %clamped_start5452 = tail call i32 @llvm.smax.i32(i32 %actual_start5450, i32 0)
  %clamped_end_hi5467 = tail call i32 @llvm.smin.i32(i32 %list_len5438, i32 4)
  %list_id5468 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id5469 = add i32 %list_id5468, 1
  store i32 %next_list_id5469, ptr @pyib_next_list_id, align 4
  %list_table_capacity5470 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth5471.not = icmp ult i32 %list_id5468, %list_table_capacity5470
  br i1 %list_table_needs_growth5471.not, label %list_table_grow_after5473, label %list_table_grow5472

b724:                                             ; preds = %print_after5821, %slice_loop_after5502
  %list_length_ptr_base5991 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5992 = getelementptr inbounds i32, ptr %list_length_ptr_base5991, i64 %15
  %list_len5993 = load i32, ptr %list_length_ptr5992, align 4
  %adjusted_start60001 = add i32 %list_len5993, -5
  %clamped_start6003 = tail call i32 @llvm.smax.i32(i32 %adjusted_start60001, i32 0)
  %end_plus_len60082 = add i32 %list_len5993, -1
  %clamped_end_lo6013 = tail call i32 @llvm.smax.i32(i32 %end_plus_len60082, i32 0)
  %clamped_end_hi6015 = tail call i32 @llvm.smin.i32(i32 %clamped_end_lo6013, i32 %list_len5993)
  %list_id6016 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id6017 = add i32 %list_id6016, 1
  store i32 %next_list_id6017, ptr @pyib_next_list_id, align 4
  %list_table_capacity6018 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth6019.not = icmp ult i32 %list_id6016, %list_table_capacity6018
  br i1 %list_table_needs_growth6019.not, label %list_table_grow_after6021, label %list_table_grow6020

b792:                                             ; preds = %print_after6368, %slice_loop_after6049
  %list_length_ptr_base6538 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6539 = getelementptr inbounds i32, ptr %list_length_ptr_base6538, i64 %15
  %list_len6540 = load i32, ptr %list_length_ptr6539, align 4
  %adjusted_start65473 = add i32 %list_len6540, -3
  %clamped_start6550 = tail call i32 @llvm.smax.i32(i32 %adjusted_start65473, i32 0)
  %list_id6563 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id6564 = add i32 %list_id6563, 1
  store i32 %next_list_id6564, ptr @pyib_next_list_id, align 4
  %list_table_capacity6565 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth6566.not = icmp ult i32 %list_id6563, %list_table_capacity6565
  br i1 %list_table_needs_growth6566.not, label %list_table_grow_after6568, label %list_table_grow6567

b860:                                             ; preds = %print_after6915, %slice_loop_after6596
  %list_length_ptr_base7085 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7086 = getelementptr inbounds i32, ptr %list_length_ptr_base7085, i64 %15
  %list_len7087 = load i32, ptr %list_length_ptr7086, align 4
  %end_plus_len71024 = add i32 %list_len7087, -4
  %clamped_end_lo7107 = tail call i32 @llvm.smax.i32(i32 %end_plus_len71024, i32 0)
  %clamped_end_hi7109 = tail call i32 @llvm.smin.i32(i32 %clamped_end_lo7107, i32 %list_len7087)
  %list_id7110 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id7111 = add i32 %list_id7110, 1
  store i32 %next_list_id7111, ptr @pyib_next_list_id, align 4
  %list_table_capacity7112 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth7113.not = icmp ult i32 %list_id7110, %list_table_capacity7112
  br i1 %list_table_needs_growth7113.not, label %list_table_grow_after7115, label %list_table_grow7114

b928:                                             ; preds = %print_after7462, %slice_loop_after7143
  %list_length_ptr_base7658 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7659 = getelementptr inbounds i32, ptr %list_length_ptr_base7658, i64 %15
  %list_len7660 = load i32, ptr %list_length_ptr7659, align 4
  %adjusted_start76715 = add i32 %list_len7660, -2
  %clamped_start7674 = tail call i32 @llvm.smax.i32(i32 %adjusted_start76715, i32 0)
  %adjusted_end76826 = add i32 %list_len7660, -7
  %0 = tail call i32 @llvm.smax.i32(i32 %adjusted_end76826, i32 0)
  %clamped_end_hi7689 = tail call i32 @llvm.smin.i32(i32 %0, i32 %list_len7660)
  %list_id7690 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id7691 = add i32 %list_id7690, 1
  store i32 %next_list_id7691, ptr @pyib_next_list_id, align 4
  %list_table_capacity7692 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth7693.not = icmp ult i32 %list_id7690, %list_table_capacity7692
  br i1 %list_table_needs_growth7693.not, label %list_table_grow_after7695, label %list_table_grow7694

b1002:                                            ; preds = %print_after8043, %slice_loop_after7724
  %list_length_ptr_base8213 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8214 = getelementptr inbounds i32, ptr %list_length_ptr_base8213, i64 %15
  %list_len8215 = load i32, ptr %list_length_ptr8214, align 4
  %list_id8238 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id8239 = add i32 %list_id8238, 1
  store i32 %next_list_id8239, ptr @pyib_next_list_id, align 4
  %list_table_capacity8240 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth8241.not = icmp ult i32 %list_id8238, %list_table_capacity8240
  br i1 %list_table_needs_growth8241.not, label %list_table_grow_after8243, label %list_table_grow8242

b1070:                                            ; preds = %print_after8590, %slice_loop_after8271
  %list_id8785 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id8786 = add i32 %list_id8785, 1
  store i32 %next_list_id8786, ptr @pyib_next_list_id, align 4
  %list_table_capacity8787 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth8788.not = icmp ult i32 %list_id8785, %list_table_capacity8787
  br i1 %list_table_needs_growth8788.not, label %list_table_grow_after8790, label %list_table_grow8789

b1214:                                            ; preds = %print_after9783, %slice_loop_after9464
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
  %1 = sext i32 %list_id to i64
  %list_length_ptr = getelementptr inbounds i32, ptr %list_length_ptr_base, i64 %1
  store i32 0, ptr %list_length_ptr, align 4
  %list_capacity_ptr_base = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr = getelementptr inbounds i32, ptr %list_capacity_ptr_base, i64 %1
  store i32 8, ptr %list_capacity_ptr, align 4
  %list_values_alloc = tail call ptr @malloc(i32 64)
  %list_tags_alloc = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %1
  %list_tag_base_slot_base = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot = getelementptr inbounds ptr, ptr %list_tag_base_slot_base, i64 %1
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
  %2 = sext i32 %list_id8 to i64
  %list_length_ptr28 = getelementptr inbounds i32, ptr %list_length_ptr_base27, i64 %2
  store i32 0, ptr %list_length_ptr28, align 4
  %list_capacity_ptr_base29 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr30 = getelementptr inbounds i32, ptr %list_capacity_ptr_base29, i64 %2
  store i32 8, ptr %list_capacity_ptr30, align 4
  %list_values_alloc31 = tail call ptr @malloc(i32 64)
  %list_tags_alloc32 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base33 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot34 = getelementptr inbounds ptr, ptr %list_value_base_slot_base33, i64 %2
  %list_tag_base_slot_base35 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot36 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base35, i64 %2
  store ptr %list_values_alloc31, ptr %list_value_base_slot34, align 8
  store ptr %list_tags_alloc32, ptr %list_tag_base_slot36, align 8
  %list_length_ptr_base37 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr38 = getelementptr inbounds i32, ptr %list_length_ptr_base37, i64 %2
  %list_len = load i32, ptr %list_length_ptr38, align 4
  %list_capacity_ptr_base39 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr40 = getelementptr inbounds i32, ptr %list_capacity_ptr_base39, i64 %2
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
  %list_value_base_slot42 = getelementptr inbounds ptr, ptr %list_value_base_slot_base41, i64 %2
  %list_tag_base_slot_base43 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot44 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base43, i64 %2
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
  %list_value_base_slot46 = getelementptr inbounds ptr, ptr %list_value_base_slot_base45, i64 %2
  %list_value_base = load ptr, ptr %list_value_base_slot46, align 8
  %3 = sext i32 %list_len to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %3
  %list_tag_base_slot_base47 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot48 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base47, i64 %2
  %list_tag_base = load ptr, ptr %list_tag_base_slot48, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %3
  store double 0.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr38, align 4
  %list_length_ptr_base50 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr51 = getelementptr inbounds i32, ptr %list_length_ptr_base50, i64 %2
  %list_len52 = load i32, ptr %list_length_ptr51, align 4
  %list_capacity_ptr_base54 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr55 = getelementptr inbounds i32, ptr %list_capacity_ptr_base54, i64 %2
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
  %list_value_base_slot67 = getelementptr inbounds ptr, ptr %list_value_base_slot_base66, i64 %2
  %list_tag_base_slot_base68 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot69 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base68, i64 %2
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
  %list_value_base_slot76 = getelementptr inbounds ptr, ptr %list_value_base_slot_base75, i64 %2
  %list_value_base77 = load ptr, ptr %list_value_base_slot76, align 8
  %4 = sext i32 %list_len52 to i64
  %list_value_ptr78 = getelementptr inbounds double, ptr %list_value_base77, i64 %4
  %list_tag_base_slot_base79 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot80 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base79, i64 %2
  %list_tag_base81 = load ptr, ptr %list_tag_base_slot80, align 8
  %list_tag_ptr82 = getelementptr inbounds i32, ptr %list_tag_base81, i64 %4
  store double 1.000000e+00, ptr %list_value_ptr78, align 8
  store i32 0, ptr %list_tag_ptr82, align 4
  %list_len_inc83 = add i32 %list_len52, 1
  store i32 %list_len_inc83, ptr %list_length_ptr51, align 4
  %list_length_ptr_base85 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr86 = getelementptr inbounds i32, ptr %list_length_ptr_base85, i64 %2
  %list_len87 = load i32, ptr %list_length_ptr86, align 4
  %list_capacity_ptr_base89 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr90 = getelementptr inbounds i32, ptr %list_capacity_ptr_base89, i64 %2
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
  %list_value_base_slot102 = getelementptr inbounds ptr, ptr %list_value_base_slot_base101, i64 %2
  %list_tag_base_slot_base103 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot104 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base103, i64 %2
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
  %list_value_base_slot111 = getelementptr inbounds ptr, ptr %list_value_base_slot_base110, i64 %2
  %list_value_base112 = load ptr, ptr %list_value_base_slot111, align 8
  %5 = sext i32 %list_len87 to i64
  %list_value_ptr113 = getelementptr inbounds double, ptr %list_value_base112, i64 %5
  %list_tag_base_slot_base114 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot115 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base114, i64 %2
  %list_tag_base116 = load ptr, ptr %list_tag_base_slot115, align 8
  %list_tag_ptr117 = getelementptr inbounds i32, ptr %list_tag_base116, i64 %5
  store double 2.000000e+00, ptr %list_value_ptr113, align 8
  store i32 0, ptr %list_tag_ptr117, align 4
  %list_len_inc118 = add i32 %list_len87, 1
  store i32 %list_len_inc118, ptr %list_length_ptr86, align 4
  %list_length_ptr_base120 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr121 = getelementptr inbounds i32, ptr %list_length_ptr_base120, i64 %2
  %list_len122 = load i32, ptr %list_length_ptr121, align 4
  %list_capacity_ptr_base124 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr125 = getelementptr inbounds i32, ptr %list_capacity_ptr_base124, i64 %2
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
  %list_value_base_slot137 = getelementptr inbounds ptr, ptr %list_value_base_slot_base136, i64 %2
  %list_tag_base_slot_base138 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot139 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base138, i64 %2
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
  %list_value_base_slot146 = getelementptr inbounds ptr, ptr %list_value_base_slot_base145, i64 %2
  %list_value_base147 = load ptr, ptr %list_value_base_slot146, align 8
  %6 = sext i32 %list_len122 to i64
  %list_value_ptr148 = getelementptr inbounds double, ptr %list_value_base147, i64 %6
  %list_tag_base_slot_base149 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot150 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base149, i64 %2
  %list_tag_base151 = load ptr, ptr %list_tag_base_slot150, align 8
  %list_tag_ptr152 = getelementptr inbounds i32, ptr %list_tag_base151, i64 %6
  store double 3.000000e+00, ptr %list_value_ptr148, align 8
  store i32 0, ptr %list_tag_ptr152, align 4
  %list_len_inc153 = add i32 %list_len122, 1
  store i32 %list_len_inc153, ptr %list_length_ptr121, align 4
  %list_length_ptr_base155 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr156 = getelementptr inbounds i32, ptr %list_length_ptr_base155, i64 %2
  %list_len157 = load i32, ptr %list_length_ptr156, align 4
  %list_capacity_ptr_base159 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr160 = getelementptr inbounds i32, ptr %list_capacity_ptr_base159, i64 %2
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
  %list_value_base_slot172 = getelementptr inbounds ptr, ptr %list_value_base_slot_base171, i64 %2
  %list_tag_base_slot_base173 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot174 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base173, i64 %2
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
  %list_value_base_slot181 = getelementptr inbounds ptr, ptr %list_value_base_slot_base180, i64 %2
  %list_value_base182 = load ptr, ptr %list_value_base_slot181, align 8
  %7 = sext i32 %list_len157 to i64
  %list_value_ptr183 = getelementptr inbounds double, ptr %list_value_base182, i64 %7
  %list_tag_base_slot_base184 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot185 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base184, i64 %2
  %list_tag_base186 = load ptr, ptr %list_tag_base_slot185, align 8
  %list_tag_ptr187 = getelementptr inbounds i32, ptr %list_tag_base186, i64 %7
  store double 4.000000e+00, ptr %list_value_ptr183, align 8
  store i32 0, ptr %list_tag_ptr187, align 4
  %list_len_inc188 = add i32 %list_len157, 1
  store i32 %list_len_inc188, ptr %list_length_ptr156, align 4
  %list_length_ptr_base190 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr191 = getelementptr inbounds i32, ptr %list_length_ptr_base190, i64 %2
  %list_len192 = load i32, ptr %list_length_ptr191, align 4
  %list_capacity_ptr_base194 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr195 = getelementptr inbounds i32, ptr %list_capacity_ptr_base194, i64 %2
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
  %list_value_base_slot207 = getelementptr inbounds ptr, ptr %list_value_base_slot_base206, i64 %2
  %list_tag_base_slot_base208 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot209 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base208, i64 %2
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
  %list_value_base_slot216 = getelementptr inbounds ptr, ptr %list_value_base_slot_base215, i64 %2
  %list_value_base217 = load ptr, ptr %list_value_base_slot216, align 8
  %8 = sext i32 %list_len192 to i64
  %list_value_ptr218 = getelementptr inbounds double, ptr %list_value_base217, i64 %8
  %list_tag_base_slot_base219 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot220 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base219, i64 %2
  %list_tag_base221 = load ptr, ptr %list_tag_base_slot220, align 8
  %list_tag_ptr222 = getelementptr inbounds i32, ptr %list_tag_base221, i64 %8
  store double 5.000000e+00, ptr %list_value_ptr218, align 8
  store i32 0, ptr %list_tag_ptr222, align 4
  %list_len_inc223 = add i32 %list_len192, 1
  store i32 %list_len_inc223, ptr %list_length_ptr191, align 4
  %list_length_ptr_base225 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr226 = getelementptr inbounds i32, ptr %list_length_ptr_base225, i64 %2
  %list_len227 = load i32, ptr %list_length_ptr226, align 4
  %list_capacity_ptr_base229 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr230 = getelementptr inbounds i32, ptr %list_capacity_ptr_base229, i64 %2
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
  %list_value_base_slot242 = getelementptr inbounds ptr, ptr %list_value_base_slot_base241, i64 %2
  %list_tag_base_slot_base243 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot244 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base243, i64 %2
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
  %list_value_base_slot251 = getelementptr inbounds ptr, ptr %list_value_base_slot_base250, i64 %2
  %list_value_base252 = load ptr, ptr %list_value_base_slot251, align 8
  %9 = sext i32 %list_len227 to i64
  %list_value_ptr253 = getelementptr inbounds double, ptr %list_value_base252, i64 %9
  %list_tag_base_slot_base254 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot255 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base254, i64 %2
  %list_tag_base256 = load ptr, ptr %list_tag_base_slot255, align 8
  %list_tag_ptr257 = getelementptr inbounds i32, ptr %list_tag_base256, i64 %9
  store double 6.000000e+00, ptr %list_value_ptr253, align 8
  store i32 0, ptr %list_tag_ptr257, align 4
  %list_len_inc258 = add i32 %list_len227, 1
  store i32 %list_len_inc258, ptr %list_length_ptr226, align 4
  %list_length_ptr_base260 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr261 = getelementptr inbounds i32, ptr %list_length_ptr_base260, i64 %2
  %list_len262 = load i32, ptr %list_length_ptr261, align 4
  %list_capacity_ptr_base264 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr265 = getelementptr inbounds i32, ptr %list_capacity_ptr_base264, i64 %2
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
  %list_value_base_slot277 = getelementptr inbounds ptr, ptr %list_value_base_slot_base276, i64 %2
  %list_tag_base_slot_base278 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot279 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base278, i64 %2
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
  %list_value_base_slot286 = getelementptr inbounds ptr, ptr %list_value_base_slot_base285, i64 %2
  %list_value_base287 = load ptr, ptr %list_value_base_slot286, align 8
  %10 = sext i32 %list_len262 to i64
  %list_value_ptr288 = getelementptr inbounds double, ptr %list_value_base287, i64 %10
  %list_tag_base_slot_base289 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot290 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base289, i64 %2
  %list_tag_base291 = load ptr, ptr %list_tag_base_slot290, align 8
  %list_tag_ptr292 = getelementptr inbounds i32, ptr %list_tag_base291, i64 %10
  store double 7.000000e+00, ptr %list_value_ptr288, align 8
  store i32 0, ptr %list_tag_ptr292, align 4
  %list_len_inc293 = add i32 %list_len262, 1
  store i32 %list_len_inc293, ptr %list_length_ptr261, align 4
  %list_length_ptr_base295 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr296 = getelementptr inbounds i32, ptr %list_length_ptr_base295, i64 %2
  %list_len297 = load i32, ptr %list_length_ptr296, align 4
  %list_capacity_ptr_base299 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr300 = getelementptr inbounds i32, ptr %list_capacity_ptr_base299, i64 %2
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
  %list_value_base_slot312 = getelementptr inbounds ptr, ptr %list_value_base_slot_base311, i64 %2
  %list_tag_base_slot_base313 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot314 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base313, i64 %2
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
  %list_value_base_slot321 = getelementptr inbounds ptr, ptr %list_value_base_slot_base320, i64 %2
  %list_value_base322 = load ptr, ptr %list_value_base_slot321, align 8
  %11 = sext i32 %list_len297 to i64
  %list_value_ptr323 = getelementptr inbounds double, ptr %list_value_base322, i64 %11
  %list_tag_base_slot_base324 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot325 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base324, i64 %2
  %list_tag_base326 = load ptr, ptr %list_tag_base_slot325, align 8
  %list_tag_ptr327 = getelementptr inbounds i32, ptr %list_tag_base326, i64 %11
  store double 8.000000e+00, ptr %list_value_ptr323, align 8
  store i32 0, ptr %list_tag_ptr327, align 4
  %list_len_inc328 = add i32 %list_len297, 1
  store i32 %list_len_inc328, ptr %list_length_ptr296, align 4
  %list_length_ptr_base330 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr331 = getelementptr inbounds i32, ptr %list_length_ptr_base330, i64 %2
  %list_len332 = load i32, ptr %list_length_ptr331, align 4
  %list_capacity_ptr_base334 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr335 = getelementptr inbounds i32, ptr %list_capacity_ptr_base334, i64 %2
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
  %list_value_base_slot347 = getelementptr inbounds ptr, ptr %list_value_base_slot_base346, i64 %2
  %list_tag_base_slot_base348 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot349 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base348, i64 %2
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
  %list_value_base_slot356 = getelementptr inbounds ptr, ptr %list_value_base_slot_base355, i64 %2
  %list_value_base357 = load ptr, ptr %list_value_base_slot356, align 8
  %12 = sext i32 %list_len332 to i64
  %list_value_ptr358 = getelementptr inbounds double, ptr %list_value_base357, i64 %12
  %list_tag_base_slot_base359 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot360 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base359, i64 %2
  %list_tag_base361 = load ptr, ptr %list_tag_base_slot360, align 8
  %list_tag_ptr362 = getelementptr inbounds i32, ptr %list_tag_base361, i64 %12
  store double 9.000000e+00, ptr %list_value_ptr358, align 8
  store i32 0, ptr %list_tag_ptr362, align 4
  %list_len_inc363 = add i32 %list_len332, 1
  store i32 %list_len_inc363, ptr %list_length_ptr331, align 4
  %list_length_ptr_base375 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr376 = getelementptr inbounds i32, ptr %list_length_ptr_base375, i64 %2
  %list_len377 = load i32, ptr %list_length_ptr376, align 4
  %list_extend_keep_going10670.not = icmp eq i32 %list_len377, 0
  br i1 %list_extend_keep_going10670.not, label %list_extend_after, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after339
  %13 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after397
  %storemerge10671 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after397 ]
  %list_value_base_slot_base379 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot380 = getelementptr inbounds ptr, ptr %list_value_base_slot_base379, i64 %2
  %list_value_base381 = load ptr, ptr %list_value_base_slot380, align 8
  %14 = sext i32 %storemerge10671 to i64
  %list_value_ptr382 = getelementptr inbounds double, ptr %list_value_base381, i64 %14
  %list_tag_base_slot_base383 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot384 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base383, i64 %2
  %list_tag_base385 = load ptr, ptr %list_tag_base_slot384, align 8
  %list_tag_ptr386 = getelementptr inbounds i32, ptr %list_tag_base385, i64 %14
  %list_value = load double, ptr %list_value_ptr382, align 8
  %list_tag = load i32, ptr %list_tag_ptr386, align 4
  %list_length_ptr_base388 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr389 = getelementptr inbounds i32, ptr %list_length_ptr_base388, i64 %13
  %list_len390 = load i32, ptr %list_length_ptr389, align 4
  %list_capacity_ptr_base392 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr393 = getelementptr inbounds i32, ptr %list_capacity_ptr_base392, i64 %13
  %list_capacity394 = load i32, ptr %list_capacity_ptr393, align 4
  %list_needs_growth395.not = icmp ult i32 %list_len390, %list_capacity394
  br i1 %list_needs_growth395.not, label %list_grow_after397, label %list_grow396

list_extend_after:                                ; preds = %list_grow_after397, %list_grow_after339
  %list_length_ptr_base463 = load ptr, ptr @pyib_list_lengths, align 8
  %15 = sext i32 %list_id to i64
  %list_length_ptr464 = getelementptr inbounds i32, ptr %list_length_ptr_base463, i64 %15
  %list_len465 = load i32, ptr %list_length_ptr464, align 4
  %list_id466 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id467 = add i32 %list_id466, 1
  store i32 %next_list_id467, ptr @pyib_next_list_id, align 4
  %list_table_capacity468 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth469.not = icmp ult i32 %list_id466, %list_table_capacity468
  br i1 %list_table_needs_growth469.not, label %list_table_grow_after471, label %list_table_grow470

list_grow396:                                     ; preds = %list_extend_body
  %list_capacity_doubled398 = shl i32 %list_capacity394, 1
  %list_required_capacity399 = add i32 %list_len390, 1
  %list_new_capacity401 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled398, i32 %list_required_capacity399)
  %list_value_bytes402 = shl i32 %list_new_capacity401, 3
  %list_tag_bytes403 = shl i32 %list_new_capacity401, 2
  %list_value_base_slot405 = getelementptr inbounds ptr, ptr %list_value_base_slot_base379, i64 %13
  %list_tag_base_slot407 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base383, i64 %13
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
  %list_value_base_slot414 = getelementptr inbounds ptr, ptr %list_value_base_slot_base413, i64 %13
  %list_value_base415 = load ptr, ptr %list_value_base_slot414, align 8
  %16 = sext i32 %list_len390 to i64
  %list_value_ptr416 = getelementptr inbounds double, ptr %list_value_base415, i64 %16
  %list_tag_base_slot_base417 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot418 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base417, i64 %13
  %list_tag_base419 = load ptr, ptr %list_tag_base_slot418, align 8
  %list_tag_ptr420 = getelementptr inbounds i32, ptr %list_tag_base419, i64 %16
  store double %list_value, ptr %list_value_ptr416, align 8
  store i32 %list_tag, ptr %list_tag_ptr420, align 4
  %list_len_inc421 = add i32 %list_len390, 1
  store i32 %list_len_inc421, ptr %list_length_ptr389, align 4
  %list_extend_next = add nuw i32 %storemerge10671, 1
  %list_extend_keep_going = icmp ult i32 %list_extend_next, %list_len377
  br i1 %list_extend_keep_going, label %list_extend_body, label %list_extend_after

list_table_grow470:                               ; preds = %list_extend_after
  %list_table_is_empty472 = icmp eq i32 %list_table_capacity468, 0
  %list_table_doubled473 = shl i32 %list_table_capacity468, 1
  %list_table_new_capacity474 = select i1 %list_table_is_empty472, i32 256, i32 %list_table_doubled473
  %list_table_ptr_bytes475 = shl i32 %list_table_new_capacity474, 3
  %list_table_i32_bytes476 = shl i32 %list_table_new_capacity474, 2
  %list_table_old477 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new478 = tail call ptr @realloc(ptr %list_table_old477, i32 %list_table_ptr_bytes475)
  store ptr %list_table_new478, ptr @pyib_list_value_ptrs, align 8
  %list_table_old479 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new480 = tail call ptr @realloc(ptr %list_table_old479, i32 %list_table_ptr_bytes475)
  store ptr %list_table_new480, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old481 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new482 = tail call ptr @realloc(ptr %list_table_old481, i32 %list_table_i32_bytes476)
  store ptr %list_table_new482, ptr @pyib_list_lengths, align 8
  %list_table_old483 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new484 = tail call ptr @realloc(ptr %list_table_old483, i32 %list_table_i32_bytes476)
  store ptr %list_table_new484, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity474, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after471

list_table_grow_after471:                         ; preds = %list_table_grow470, %list_extend_after
  %list_length_ptr_base485 = load ptr, ptr @pyib_list_lengths, align 8
  %17 = sext i32 %list_id466 to i64
  %list_length_ptr486 = getelementptr inbounds i32, ptr %list_length_ptr_base485, i64 %17
  store i32 0, ptr %list_length_ptr486, align 4
  %list_capacity_ptr_base487 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr488 = getelementptr inbounds i32, ptr %list_capacity_ptr_base487, i64 %17
  store i32 8, ptr %list_capacity_ptr488, align 4
  %list_values_alloc489 = tail call ptr @malloc(i32 64)
  %list_tags_alloc490 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base491 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot492 = getelementptr inbounds ptr, ptr %list_value_base_slot_base491, i64 %17
  %list_tag_base_slot_base493 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot494 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base493, i64 %17
  store ptr %list_values_alloc489, ptr %list_value_base_slot492, align 8
  store ptr %list_tags_alloc490, ptr %list_tag_base_slot494, align 8
  %slice_in_range_pos10672 = icmp sgt i32 %list_len465, 0
  br i1 %slice_in_range_pos10672, label %slice_loop_body, label %slice_loop_after

slice_loop_body:                                  ; preds = %list_table_grow_after471, %list_grow_after516
  %storemerge1044610673 = phi i32 [ %slice_next, %list_grow_after516 ], [ 0, %list_table_grow_after471 ]
  %list_value_base_slot_base496 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot497 = getelementptr inbounds ptr, ptr %list_value_base_slot_base496, i64 %15
  %list_value_base498 = load ptr, ptr %list_value_base_slot497, align 8
  %18 = zext nneg i32 %storemerge1044610673 to i64
  %list_value_ptr499 = getelementptr inbounds double, ptr %list_value_base498, i64 %18
  %list_tag_base_slot_base500 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot501 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base500, i64 %15
  %list_tag_base502 = load ptr, ptr %list_tag_base_slot501, align 8
  %list_tag_ptr503 = getelementptr inbounds i32, ptr %list_tag_base502, i64 %18
  %list_value504 = load double, ptr %list_value_ptr499, align 8
  %list_tag505 = load i32, ptr %list_tag_ptr503, align 4
  %list_length_ptr_base507 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr508 = getelementptr inbounds i32, ptr %list_length_ptr_base507, i64 %17
  %list_len509 = load i32, ptr %list_length_ptr508, align 4
  %list_capacity_ptr_base511 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr512 = getelementptr inbounds i32, ptr %list_capacity_ptr_base511, i64 %17
  %list_capacity513 = load i32, ptr %list_capacity_ptr512, align 4
  %list_needs_growth514.not = icmp ult i32 %list_len509, %list_capacity513
  br i1 %list_needs_growth514.not, label %list_grow_after516, label %list_grow515

slice_loop_after:                                 ; preds = %list_grow_after516, %list_table_grow_after471
  %list_length_ptr_base564 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr565 = getelementptr inbounds i32, ptr %list_length_ptr_base564, i64 %17
  %list_len566 = load i32, ptr %list_length_ptr565, align 4
  %len_f64567 = uitofp i32 %list_len566 to double
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f64567)
  %list_length_ptr_base652 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr653 = getelementptr inbounds i32, ptr %list_length_ptr_base652, i64 %17
  %list_len654 = load i32, ptr %list_length_ptr653, align 4
  %list_iter_len_f64 = uitofp i32 %list_len654 to double
  %iter_has_next10679.not = icmp eq i32 %list_len654, 0
  br i1 %iter_has_next10679.not, label %b76, label %for52_yield.lr.ph

for52_yield.lr.ph:                                ; preds = %slice_loop_after
  %19 = sext i32 %list_id466 to i64
  br label %for52_yield

list_grow515:                                     ; preds = %slice_loop_body
  %list_capacity_doubled517 = shl i32 %list_capacity513, 1
  %list_required_capacity518 = add i32 %list_len509, 1
  %list_new_capacity520 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled517, i32 %list_required_capacity518)
  %list_value_bytes521 = shl i32 %list_new_capacity520, 3
  %list_tag_bytes522 = shl i32 %list_new_capacity520, 2
  %list_value_base_slot524 = getelementptr inbounds ptr, ptr %list_value_base_slot_base496, i64 %17
  %list_tag_base_slot526 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base500, i64 %17
  %old_list_values527 = load ptr, ptr %list_value_base_slot524, align 8
  %old_list_tags528 = load ptr, ptr %list_tag_base_slot526, align 8
  %new_list_values529 = tail call ptr @realloc(ptr %old_list_values527, i32 %list_value_bytes521)
  %new_list_tags530 = tail call ptr @realloc(ptr %old_list_tags528, i32 %list_tag_bytes522)
  store ptr %new_list_values529, ptr %list_value_base_slot524, align 8
  store ptr %new_list_tags530, ptr %list_tag_base_slot526, align 8
  store i32 %list_new_capacity520, ptr %list_capacity_ptr512, align 4
  br label %list_grow_after516

list_grow_after516:                               ; preds = %list_grow515, %slice_loop_body
  %list_value_base_slot_base532 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot533 = getelementptr inbounds ptr, ptr %list_value_base_slot_base532, i64 %17
  %list_value_base534 = load ptr, ptr %list_value_base_slot533, align 8
  %20 = sext i32 %list_len509 to i64
  %list_value_ptr535 = getelementptr inbounds double, ptr %list_value_base534, i64 %20
  %list_tag_base_slot_base536 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot537 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base536, i64 %17
  %list_tag_base538 = load ptr, ptr %list_tag_base_slot537, align 8
  %list_tag_ptr539 = getelementptr inbounds i32, ptr %list_tag_base538, i64 %20
  store double %list_value504, ptr %list_value_ptr535, align 8
  store i32 %list_tag505, ptr %list_tag_ptr539, align 4
  %list_len_inc540 = add i32 %list_len509, 1
  store i32 %list_len_inc540, ptr %list_length_ptr508, align 4
  %slice_next = add nuw nsw i32 %storemerge1044610673, 1
  %slice_in_range_pos = icmp slt i32 %slice_next, %list_len465
  br i1 %slice_in_range_pos, label %slice_loop_body, label %slice_loop_after

for52_yield:                                      ; preds = %for52_yield.lr.ph, %print_after708
  %iter_next1067810680 = phi double [ 0.000000e+00, %for52_yield.lr.ph ], [ %iter_next, %print_after708 ]
  %iter_next = fadd double %iter_next1067810680, 1.000000e+00
  %list_iter_index = fptoui double %iter_next1067810680 to i32
  %list_value_base_slot_base670 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot671 = getelementptr inbounds ptr, ptr %list_value_base_slot_base670, i64 %19
  %list_value_base672 = load ptr, ptr %list_value_base_slot671, align 8
  %21 = sext i32 %list_iter_index to i64
  %list_value_ptr673 = getelementptr inbounds double, ptr %list_value_base672, i64 %21
  %list_tag_base_slot_base674 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot675 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base674, i64 %19
  %list_tag_base676 = load ptr, ptr %list_tag_base_slot675, align 8
  %list_tag_ptr677 = getelementptr inbounds i32, ptr %list_tag_base676, i64 %21
  %list_value678 = load double, ptr %list_value_ptr673, align 8
  %list_tag679 = load i32, ptr %list_tag_ptr677, align 4
  switch i32 %list_tag679, label %print_number707 [
    i32 1, label %print_bool702
    i32 5, label %print_list704
    i32 7, label %print_tuple705
    i32 6, label %print_dict706
    i32 4, label %print_after708
  ]

print_bool702:                                    ; preds = %for52_yield
  %bool_true718 = fcmp ueq double %list_value678, 0.000000e+00
  br i1 %bool_true718, label %print_false720, label %print_true719

print_list704:                                    ; preds = %for52_yield
  %putchar10649 = tail call i32 @putchar(i32 91)
  %list_len_id726 = fptoui double %list_value678 to i32
  %list_length_ptr_base727 = load ptr, ptr @pyib_list_lengths, align 8
  %22 = sext i32 %list_len_id726 to i64
  %list_length_ptr728 = getelementptr inbounds i32, ptr %list_length_ptr_base727, i64 %22
  %list_len729 = load i32, ptr %list_length_ptr728, align 4
  %print_list_keep_going73510676.not = icmp eq i32 %list_len729, 0
  br i1 %print_list_keep_going73510676.not, label %print_list_after733, label %print_list_value739.peel

print_list_value739.peel:                         ; preds = %print_list704
  %list_value_base_slot_base742.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot743.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base742.peel, i64 %22
  %list_value_base744.peel = load ptr, ptr %list_value_base_slot743.peel, align 8
  %list_value750.peel = load double, ptr %list_value_base744.peel, align 8
  %print_inline_number_call752.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value750.peel)
  %print_list_keep_going735.peel.not = icmp eq i32 %list_len729, 1
  br i1 %print_list_keep_going735.peel.not, label %print_list_after733, label %print_list_body732

print_tuple705:                                   ; preds = %for52_yield
  %putchar10645 = tail call i32 @putchar(i32 40)
  %list_len_id757 = fptoui double %list_value678 to i32
  %list_length_ptr_base758 = load ptr, ptr @pyib_list_lengths, align 8
  %23 = sext i32 %list_len_id757 to i64
  %list_length_ptr759 = getelementptr inbounds i32, ptr %list_length_ptr_base758, i64 %23
  %list_len760 = load i32, ptr %list_length_ptr759, align 4
  %cond = icmp eq i32 %list_len760, 0
  br i1 %cond, label %print_tuple_close787, label %print_list_value770.peel

print_list_value770.peel:                         ; preds = %print_tuple705
  %list_value_base_slot_base773.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot774.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base773.peel, i64 %23
  %list_value_base775.peel = load ptr, ptr %list_value_base_slot774.peel, align 8
  %list_value781.peel = load double, ptr %list_value_base775.peel, align 8
  %print_inline_number_call783.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value781.peel)
  %cond10866 = icmp eq i32 %list_len760, 1
  br i1 %cond10866, label %print_tuple_single_comma786, label %print_list_body763

print_dict706:                                    ; preds = %for52_yield
  %putchar10644 = tail call i32 @putchar(i32 123)
  unreachable

print_number707:                                  ; preds = %for52_yield
  %print_number_call834 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value678)
  br label %print_after708

print_after708:                                   ; preds = %for52_yield, %print_number707, %print_tuple_close787, %print_list_after733, %print_false720, %print_true719
  %iter_has_next = fcmp olt double %iter_next, %list_iter_len_f64
  br i1 %iter_has_next, label %for52_yield, label %b76

print_true719:                                    ; preds = %print_bool702
  %puts10653 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after708

print_false720:                                   ; preds = %print_bool702
  %puts10652 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after708

print_list_body732:                               ; preds = %print_list_value739.peel, %print_list_body732
  %storemerge1065010677 = phi i32 [ %print_list_next754, %print_list_body732 ], [ 1, %print_list_value739.peel ]
  %print_list_comma_call740 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base742 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot743 = getelementptr inbounds ptr, ptr %list_value_base_slot_base742, i64 %22
  %list_value_base744 = load ptr, ptr %list_value_base_slot743, align 8
  %24 = sext i32 %storemerge1065010677 to i64
  %list_value_ptr745 = getelementptr inbounds double, ptr %list_value_base744, i64 %24
  %list_value750 = load double, ptr %list_value_ptr745, align 8
  %print_inline_number_call752 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value750)
  %print_list_next754 = add nuw i32 %storemerge1065010677, 1
  %print_list_keep_going735 = icmp ult i32 %print_list_next754, %list_len729
  br i1 %print_list_keep_going735, label %print_list_body732, label %print_list_after733, !llvm.loop !0

print_list_after733:                              ; preds = %print_list_body732, %print_list_value739.peel, %print_list704
  %puts10651 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after708

print_list_body763:                               ; preds = %print_list_value770.peel, %print_list_body763
  %storemerge1064610675 = phi i32 [ %print_list_next785, %print_list_body763 ], [ 1, %print_list_value770.peel ]
  %print_list_comma_call771 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base773 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot774 = getelementptr inbounds ptr, ptr %list_value_base_slot_base773, i64 %23
  %list_value_base775 = load ptr, ptr %list_value_base_slot774, align 8
  %25 = sext i32 %storemerge1064610675 to i64
  %list_value_ptr776 = getelementptr inbounds double, ptr %list_value_base775, i64 %25
  %list_value781 = load double, ptr %list_value_ptr776, align 8
  %print_inline_number_call783 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value781)
  %print_list_next785 = add nuw i32 %storemerge1064610675, 1
  %print_list_keep_going766 = icmp ult i32 %print_list_next785, %list_len760
  br i1 %print_list_keep_going766, label %print_list_body763, label %print_tuple_close787, !llvm.loop !2

print_tuple_single_comma786:                      ; preds = %print_list_value770.peel
  %putchar10647 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close787

print_tuple_close787:                             ; preds = %print_list_body763, %print_tuple705, %print_tuple_single_comma786
  %puts10648 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after708

list_table_grow907:                               ; preds = %b76
  %list_table_is_empty909 = icmp eq i32 %list_table_capacity905, 0
  %list_table_doubled910 = shl i32 %list_table_capacity905, 1
  %list_table_new_capacity911 = select i1 %list_table_is_empty909, i32 256, i32 %list_table_doubled910
  %list_table_ptr_bytes912 = shl i32 %list_table_new_capacity911, 3
  %list_table_i32_bytes913 = shl i32 %list_table_new_capacity911, 2
  %list_table_old914 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new915 = tail call ptr @realloc(ptr %list_table_old914, i32 %list_table_ptr_bytes912)
  store ptr %list_table_new915, ptr @pyib_list_value_ptrs, align 8
  %list_table_old916 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new917 = tail call ptr @realloc(ptr %list_table_old916, i32 %list_table_ptr_bytes912)
  store ptr %list_table_new917, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old918 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new919 = tail call ptr @realloc(ptr %list_table_old918, i32 %list_table_i32_bytes913)
  store ptr %list_table_new919, ptr @pyib_list_lengths, align 8
  %list_table_old920 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new921 = tail call ptr @realloc(ptr %list_table_old920, i32 %list_table_i32_bytes913)
  store ptr %list_table_new921, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity911, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after908

list_table_grow_after908:                         ; preds = %list_table_grow907, %b76
  %list_length_ptr_base922 = load ptr, ptr @pyib_list_lengths, align 8
  %26 = sext i32 %list_id903 to i64
  %list_length_ptr923 = getelementptr inbounds i32, ptr %list_length_ptr_base922, i64 %26
  store i32 0, ptr %list_length_ptr923, align 4
  %list_capacity_ptr_base924 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr925 = getelementptr inbounds i32, ptr %list_capacity_ptr_base924, i64 %26
  store i32 8, ptr %list_capacity_ptr925, align 4
  %list_values_alloc926 = tail call ptr @malloc(i32 64)
  %list_tags_alloc927 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base928 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot929 = getelementptr inbounds ptr, ptr %list_value_base_slot_base928, i64 %26
  %list_tag_base_slot_base930 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot931 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base930, i64 %26
  store ptr %list_values_alloc926, ptr %list_value_base_slot929, align 8
  store ptr %list_tags_alloc927, ptr %list_tag_base_slot931, align 8
  %slice_in_range_pos93810681 = icmp sgt i32 %list_len880, 3
  br i1 %slice_in_range_pos93810681, label %slice_loop_body935, label %slice_loop_after936

slice_loop_body935:                               ; preds = %list_table_grow_after908, %list_grow_after962
  %storemerge1044710682 = phi i32 [ %slice_next987, %list_grow_after962 ], [ 3, %list_table_grow_after908 ]
  %list_value_base_slot_base942 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot943 = getelementptr inbounds ptr, ptr %list_value_base_slot_base942, i64 %15
  %list_value_base944 = load ptr, ptr %list_value_base_slot943, align 8
  %27 = zext nneg i32 %storemerge1044710682 to i64
  %list_value_ptr945 = getelementptr inbounds double, ptr %list_value_base944, i64 %27
  %list_tag_base_slot_base946 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot947 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base946, i64 %15
  %list_tag_base948 = load ptr, ptr %list_tag_base_slot947, align 8
  %list_tag_ptr949 = getelementptr inbounds i32, ptr %list_tag_base948, i64 %27
  %list_value950 = load double, ptr %list_value_ptr945, align 8
  %list_tag951 = load i32, ptr %list_tag_ptr949, align 4
  %list_length_ptr_base953 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr954 = getelementptr inbounds i32, ptr %list_length_ptr_base953, i64 %26
  %list_len955 = load i32, ptr %list_length_ptr954, align 4
  %list_capacity_ptr_base957 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr958 = getelementptr inbounds i32, ptr %list_capacity_ptr_base957, i64 %26
  %list_capacity959 = load i32, ptr %list_capacity_ptr958, align 4
  %list_needs_growth960.not = icmp ult i32 %list_len955, %list_capacity959
  br i1 %list_needs_growth960.not, label %list_grow_after962, label %list_grow961

slice_loop_after936:                              ; preds = %list_grow_after962, %list_table_grow_after908
  %list_length_ptr_base1011 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1012 = getelementptr inbounds i32, ptr %list_length_ptr_base1011, i64 %26
  %list_len1013 = load i32, ptr %list_length_ptr1012, align 4
  %len_f641014 = uitofp i32 %list_len1013 to double
  %print_number_call1157 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f641014)
  %list_length_ptr_base1181 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1182 = getelementptr inbounds i32, ptr %list_length_ptr_base1181, i64 %26
  %list_len1183 = load i32, ptr %list_length_ptr1182, align 4
  %list_iter_len_f641184 = uitofp i32 %list_len1183 to double
  %iter_has_next120110688.not = icmp eq i32 %list_len1183, 0
  br i1 %iter_has_next120110688.not, label %b144, label %for120_yield.lr.ph

for120_yield.lr.ph:                               ; preds = %slice_loop_after936
  %28 = sext i32 %list_id903 to i64
  br label %for120_yield

list_grow961:                                     ; preds = %slice_loop_body935
  %list_capacity_doubled963 = shl i32 %list_capacity959, 1
  %list_required_capacity964 = add i32 %list_len955, 1
  %list_new_capacity966 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled963, i32 %list_required_capacity964)
  %list_value_bytes967 = shl i32 %list_new_capacity966, 3
  %list_tag_bytes968 = shl i32 %list_new_capacity966, 2
  %list_value_base_slot970 = getelementptr inbounds ptr, ptr %list_value_base_slot_base942, i64 %26
  %list_tag_base_slot972 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base946, i64 %26
  %old_list_values973 = load ptr, ptr %list_value_base_slot970, align 8
  %old_list_tags974 = load ptr, ptr %list_tag_base_slot972, align 8
  %new_list_values975 = tail call ptr @realloc(ptr %old_list_values973, i32 %list_value_bytes967)
  %new_list_tags976 = tail call ptr @realloc(ptr %old_list_tags974, i32 %list_tag_bytes968)
  store ptr %new_list_values975, ptr %list_value_base_slot970, align 8
  store ptr %new_list_tags976, ptr %list_tag_base_slot972, align 8
  store i32 %list_new_capacity966, ptr %list_capacity_ptr958, align 4
  br label %list_grow_after962

list_grow_after962:                               ; preds = %list_grow961, %slice_loop_body935
  %list_value_base_slot_base978 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot979 = getelementptr inbounds ptr, ptr %list_value_base_slot_base978, i64 %26
  %list_value_base980 = load ptr, ptr %list_value_base_slot979, align 8
  %29 = sext i32 %list_len955 to i64
  %list_value_ptr981 = getelementptr inbounds double, ptr %list_value_base980, i64 %29
  %list_tag_base_slot_base982 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot983 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base982, i64 %26
  %list_tag_base984 = load ptr, ptr %list_tag_base_slot983, align 8
  %list_tag_ptr985 = getelementptr inbounds i32, ptr %list_tag_base984, i64 %29
  store double %list_value950, ptr %list_value_ptr981, align 8
  store i32 %list_tag951, ptr %list_tag_ptr985, align 4
  %list_len_inc986 = add i32 %list_len955, 1
  store i32 %list_len_inc986, ptr %list_length_ptr954, align 4
  %slice_next987 = add nuw nsw i32 %storemerge1044710682, 1
  %slice_in_range_pos938 = icmp slt i32 %slice_next987, %list_len880
  br i1 %slice_in_range_pos938, label %slice_loop_body935, label %slice_loop_after936

for120_yield:                                     ; preds = %for120_yield.lr.ph, %print_after1255
  %iter_next12021068710689 = phi double [ 0.000000e+00, %for120_yield.lr.ph ], [ %iter_next1202, %print_after1255 ]
  %iter_next1202 = fadd double %iter_next12021068710689, 1.000000e+00
  %list_iter_index1213 = fptoui double %iter_next12021068710689 to i32
  %list_value_base_slot_base1215 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1216 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1215, i64 %28
  %list_value_base1217 = load ptr, ptr %list_value_base_slot1216, align 8
  %30 = sext i32 %list_iter_index1213 to i64
  %list_value_ptr1218 = getelementptr inbounds double, ptr %list_value_base1217, i64 %30
  %list_tag_base_slot_base1219 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1220 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1219, i64 %28
  %list_tag_base1221 = load ptr, ptr %list_tag_base_slot1220, align 8
  %list_tag_ptr1222 = getelementptr inbounds i32, ptr %list_tag_base1221, i64 %30
  %list_value1223 = load double, ptr %list_value_ptr1218, align 8
  %list_tag1224 = load i32, ptr %list_tag_ptr1222, align 4
  switch i32 %list_tag1224, label %print_number1254 [
    i32 1, label %print_bool1249
    i32 5, label %print_list1251
    i32 7, label %print_tuple1252
    i32 6, label %print_dict1253
    i32 4, label %print_after1255
  ]

print_bool1249:                                   ; preds = %for120_yield
  %bool_true1265 = fcmp ueq double %list_value1223, 0.000000e+00
  br i1 %bool_true1265, label %print_false1267, label %print_true1266

print_list1251:                                   ; preds = %for120_yield
  %putchar10637 = tail call i32 @putchar(i32 91)
  %list_len_id1273 = fptoui double %list_value1223 to i32
  %list_length_ptr_base1274 = load ptr, ptr @pyib_list_lengths, align 8
  %31 = sext i32 %list_len_id1273 to i64
  %list_length_ptr1275 = getelementptr inbounds i32, ptr %list_length_ptr_base1274, i64 %31
  %list_len1276 = load i32, ptr %list_length_ptr1275, align 4
  %print_list_keep_going128210685.not = icmp eq i32 %list_len1276, 0
  br i1 %print_list_keep_going128210685.not, label %print_list_after1280, label %print_list_value1286.peel

print_list_value1286.peel:                        ; preds = %print_list1251
  %list_value_base_slot_base1289.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1290.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1289.peel, i64 %31
  %list_value_base1291.peel = load ptr, ptr %list_value_base_slot1290.peel, align 8
  %list_value1297.peel = load double, ptr %list_value_base1291.peel, align 8
  %print_inline_number_call1299.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1297.peel)
  %print_list_keep_going1282.peel.not = icmp eq i32 %list_len1276, 1
  br i1 %print_list_keep_going1282.peel.not, label %print_list_after1280, label %print_list_body1279

print_tuple1252:                                  ; preds = %for120_yield
  %putchar10633 = tail call i32 @putchar(i32 40)
  %list_len_id1304 = fptoui double %list_value1223 to i32
  %list_length_ptr_base1305 = load ptr, ptr @pyib_list_lengths, align 8
  %32 = sext i32 %list_len_id1304 to i64
  %list_length_ptr1306 = getelementptr inbounds i32, ptr %list_length_ptr_base1305, i64 %32
  %list_len1307 = load i32, ptr %list_length_ptr1306, align 4
  %cond10867 = icmp eq i32 %list_len1307, 0
  br i1 %cond10867, label %print_tuple_close1334, label %print_list_value1317.peel

print_list_value1317.peel:                        ; preds = %print_tuple1252
  %list_value_base_slot_base1320.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1321.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1320.peel, i64 %32
  %list_value_base1322.peel = load ptr, ptr %list_value_base_slot1321.peel, align 8
  %list_value1328.peel = load double, ptr %list_value_base1322.peel, align 8
  %print_inline_number_call1330.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1328.peel)
  %cond10868 = icmp eq i32 %list_len1307, 1
  br i1 %cond10868, label %print_tuple_single_comma1333, label %print_list_body1310

print_dict1253:                                   ; preds = %for120_yield
  %putchar10632 = tail call i32 @putchar(i32 123)
  unreachable

print_number1254:                                 ; preds = %for120_yield
  %print_number_call1381 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value1223)
  br label %print_after1255

print_after1255:                                  ; preds = %for120_yield, %print_number1254, %print_tuple_close1334, %print_list_after1280, %print_false1267, %print_true1266
  %iter_has_next1201 = fcmp olt double %iter_next1202, %list_iter_len_f641184
  br i1 %iter_has_next1201, label %for120_yield, label %b144

print_true1266:                                   ; preds = %print_bool1249
  %puts10641 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after1255

print_false1267:                                  ; preds = %print_bool1249
  %puts10640 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after1255

print_list_body1279:                              ; preds = %print_list_value1286.peel, %print_list_body1279
  %storemerge1063810686 = phi i32 [ %print_list_next1301, %print_list_body1279 ], [ 1, %print_list_value1286.peel ]
  %print_list_comma_call1287 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base1289 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1290 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1289, i64 %31
  %list_value_base1291 = load ptr, ptr %list_value_base_slot1290, align 8
  %33 = sext i32 %storemerge1063810686 to i64
  %list_value_ptr1292 = getelementptr inbounds double, ptr %list_value_base1291, i64 %33
  %list_value1297 = load double, ptr %list_value_ptr1292, align 8
  %print_inline_number_call1299 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1297)
  %print_list_next1301 = add nuw i32 %storemerge1063810686, 1
  %print_list_keep_going1282 = icmp ult i32 %print_list_next1301, %list_len1276
  br i1 %print_list_keep_going1282, label %print_list_body1279, label %print_list_after1280, !llvm.loop !3

print_list_after1280:                             ; preds = %print_list_body1279, %print_list_value1286.peel, %print_list1251
  %puts10639 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after1255

print_list_body1310:                              ; preds = %print_list_value1317.peel, %print_list_body1310
  %storemerge1063410684 = phi i32 [ %print_list_next1332, %print_list_body1310 ], [ 1, %print_list_value1317.peel ]
  %print_list_comma_call1318 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base1320 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1321 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1320, i64 %32
  %list_value_base1322 = load ptr, ptr %list_value_base_slot1321, align 8
  %34 = sext i32 %storemerge1063410684 to i64
  %list_value_ptr1323 = getelementptr inbounds double, ptr %list_value_base1322, i64 %34
  %list_value1328 = load double, ptr %list_value_ptr1323, align 8
  %print_inline_number_call1330 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1328)
  %print_list_next1332 = add nuw i32 %storemerge1063410684, 1
  %print_list_keep_going1313 = icmp ult i32 %print_list_next1332, %list_len1307
  br i1 %print_list_keep_going1313, label %print_list_body1310, label %print_tuple_close1334, !llvm.loop !4

print_tuple_single_comma1333:                     ; preds = %print_list_value1317.peel
  %putchar10635 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1334

print_tuple_close1334:                            ; preds = %print_list_body1310, %print_tuple1252, %print_tuple_single_comma1333
  %puts10636 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after1255

list_table_grow1454:                              ; preds = %b144
  %list_table_is_empty1456 = icmp eq i32 %list_table_capacity1452, 0
  %list_table_doubled1457 = shl i32 %list_table_capacity1452, 1
  %list_table_new_capacity1458 = select i1 %list_table_is_empty1456, i32 256, i32 %list_table_doubled1457
  %list_table_ptr_bytes1459 = shl i32 %list_table_new_capacity1458, 3
  %list_table_i32_bytes1460 = shl i32 %list_table_new_capacity1458, 2
  %list_table_old1461 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1462 = tail call ptr @realloc(ptr %list_table_old1461, i32 %list_table_ptr_bytes1459)
  store ptr %list_table_new1462, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1463 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1464 = tail call ptr @realloc(ptr %list_table_old1463, i32 %list_table_ptr_bytes1459)
  store ptr %list_table_new1464, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1465 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1466 = tail call ptr @realloc(ptr %list_table_old1465, i32 %list_table_i32_bytes1460)
  store ptr %list_table_new1466, ptr @pyib_list_lengths, align 8
  %list_table_old1467 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1468 = tail call ptr @realloc(ptr %list_table_old1467, i32 %list_table_i32_bytes1460)
  store ptr %list_table_new1468, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1458, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1455

list_table_grow_after1455:                        ; preds = %list_table_grow1454, %b144
  %list_length_ptr_base1469 = load ptr, ptr @pyib_list_lengths, align 8
  %35 = sext i32 %list_id1450 to i64
  %list_length_ptr1470 = getelementptr inbounds i32, ptr %list_length_ptr_base1469, i64 %35
  store i32 0, ptr %list_length_ptr1470, align 4
  %list_capacity_ptr_base1471 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1472 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1471, i64 %35
  store i32 8, ptr %list_capacity_ptr1472, align 4
  %list_values_alloc1473 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1474 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1475 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1476 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1475, i64 %35
  %list_tag_base_slot_base1477 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1478 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1477, i64 %35
  store ptr %list_values_alloc1473, ptr %list_value_base_slot1476, align 8
  store ptr %list_tags_alloc1474, ptr %list_tag_base_slot1478, align 8
  %slice_in_range_pos148510691 = icmp sgt i32 %list_len1427, 0
  br i1 %slice_in_range_pos148510691, label %slice_loop_body1482, label %slice_loop_after1483

slice_loop_body1482:                              ; preds = %list_table_grow_after1455, %list_grow_after1509
  %storemerge1044810692 = phi i32 [ %slice_next1534, %list_grow_after1509 ], [ 0, %list_table_grow_after1455 ]
  %list_value_base_slot_base1489 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1490 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1489, i64 %15
  %list_value_base1491 = load ptr, ptr %list_value_base_slot1490, align 8
  %36 = zext nneg i32 %storemerge1044810692 to i64
  %list_value_ptr1492 = getelementptr inbounds double, ptr %list_value_base1491, i64 %36
  %list_tag_base_slot_base1493 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1494 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1493, i64 %15
  %list_tag_base1495 = load ptr, ptr %list_tag_base_slot1494, align 8
  %list_tag_ptr1496 = getelementptr inbounds i32, ptr %list_tag_base1495, i64 %36
  %list_value1497 = load double, ptr %list_value_ptr1492, align 8
  %list_tag1498 = load i32, ptr %list_tag_ptr1496, align 4
  %list_length_ptr_base1500 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1501 = getelementptr inbounds i32, ptr %list_length_ptr_base1500, i64 %35
  %list_len1502 = load i32, ptr %list_length_ptr1501, align 4
  %list_capacity_ptr_base1504 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1505 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1504, i64 %35
  %list_capacity1506 = load i32, ptr %list_capacity_ptr1505, align 4
  %list_needs_growth1507.not = icmp ult i32 %list_len1502, %list_capacity1506
  br i1 %list_needs_growth1507.not, label %list_grow_after1509, label %list_grow1508

slice_loop_after1483:                             ; preds = %list_grow_after1509, %list_table_grow_after1455
  %list_length_ptr_base1558 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1559 = getelementptr inbounds i32, ptr %list_length_ptr_base1558, i64 %35
  %list_len1560 = load i32, ptr %list_length_ptr1559, align 4
  %len_f641561 = uitofp i32 %list_len1560 to double
  %print_number_call1704 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f641561)
  %list_length_ptr_base1728 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1729 = getelementptr inbounds i32, ptr %list_length_ptr_base1728, i64 %35
  %list_len1730 = load i32, ptr %list_length_ptr1729, align 4
  %list_iter_len_f641731 = uitofp i32 %list_len1730 to double
  %iter_has_next174810698.not = icmp eq i32 %list_len1730, 0
  br i1 %iter_has_next174810698.not, label %b212, label %for188_yield.lr.ph

for188_yield.lr.ph:                               ; preds = %slice_loop_after1483
  %37 = sext i32 %list_id1450 to i64
  br label %for188_yield

list_grow1508:                                    ; preds = %slice_loop_body1482
  %list_capacity_doubled1510 = shl i32 %list_capacity1506, 1
  %list_required_capacity1511 = add i32 %list_len1502, 1
  %list_new_capacity1513 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1510, i32 %list_required_capacity1511)
  %list_value_bytes1514 = shl i32 %list_new_capacity1513, 3
  %list_tag_bytes1515 = shl i32 %list_new_capacity1513, 2
  %list_value_base_slot1517 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1489, i64 %35
  %list_tag_base_slot1519 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1493, i64 %35
  %old_list_values1520 = load ptr, ptr %list_value_base_slot1517, align 8
  %old_list_tags1521 = load ptr, ptr %list_tag_base_slot1519, align 8
  %new_list_values1522 = tail call ptr @realloc(ptr %old_list_values1520, i32 %list_value_bytes1514)
  %new_list_tags1523 = tail call ptr @realloc(ptr %old_list_tags1521, i32 %list_tag_bytes1515)
  store ptr %new_list_values1522, ptr %list_value_base_slot1517, align 8
  store ptr %new_list_tags1523, ptr %list_tag_base_slot1519, align 8
  store i32 %list_new_capacity1513, ptr %list_capacity_ptr1505, align 4
  br label %list_grow_after1509

list_grow_after1509:                              ; preds = %list_grow1508, %slice_loop_body1482
  %list_value_base_slot_base1525 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1526 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1525, i64 %35
  %list_value_base1527 = load ptr, ptr %list_value_base_slot1526, align 8
  %38 = sext i32 %list_len1502 to i64
  %list_value_ptr1528 = getelementptr inbounds double, ptr %list_value_base1527, i64 %38
  %list_tag_base_slot_base1529 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1530 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1529, i64 %35
  %list_tag_base1531 = load ptr, ptr %list_tag_base_slot1530, align 8
  %list_tag_ptr1532 = getelementptr inbounds i32, ptr %list_tag_base1531, i64 %38
  store double %list_value1497, ptr %list_value_ptr1528, align 8
  store i32 %list_tag1498, ptr %list_tag_ptr1532, align 4
  %list_len_inc1533 = add i32 %list_len1502, 1
  store i32 %list_len_inc1533, ptr %list_length_ptr1501, align 4
  %slice_next1534 = add nuw nsw i32 %storemerge1044810692, 1
  %slice_in_range_pos1485 = icmp slt i32 %slice_next1534, %clamped_end_hi1449
  br i1 %slice_in_range_pos1485, label %slice_loop_body1482, label %slice_loop_after1483

for188_yield:                                     ; preds = %for188_yield.lr.ph, %print_after1802
  %iter_next17491069710699 = phi double [ 0.000000e+00, %for188_yield.lr.ph ], [ %iter_next1749, %print_after1802 ]
  %iter_next1749 = fadd double %iter_next17491069710699, 1.000000e+00
  %list_iter_index1760 = fptoui double %iter_next17491069710699 to i32
  %list_value_base_slot_base1762 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1763 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1762, i64 %37
  %list_value_base1764 = load ptr, ptr %list_value_base_slot1763, align 8
  %39 = sext i32 %list_iter_index1760 to i64
  %list_value_ptr1765 = getelementptr inbounds double, ptr %list_value_base1764, i64 %39
  %list_tag_base_slot_base1766 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1767 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1766, i64 %37
  %list_tag_base1768 = load ptr, ptr %list_tag_base_slot1767, align 8
  %list_tag_ptr1769 = getelementptr inbounds i32, ptr %list_tag_base1768, i64 %39
  %list_value1770 = load double, ptr %list_value_ptr1765, align 8
  %list_tag1771 = load i32, ptr %list_tag_ptr1769, align 4
  switch i32 %list_tag1771, label %print_number1801 [
    i32 1, label %print_bool1796
    i32 5, label %print_list1798
    i32 7, label %print_tuple1799
    i32 6, label %print_dict1800
    i32 4, label %print_after1802
  ]

print_bool1796:                                   ; preds = %for188_yield
  %bool_true1812 = fcmp ueq double %list_value1770, 0.000000e+00
  br i1 %bool_true1812, label %print_false1814, label %print_true1813

print_list1798:                                   ; preds = %for188_yield
  %putchar10625 = tail call i32 @putchar(i32 91)
  %list_len_id1820 = fptoui double %list_value1770 to i32
  %list_length_ptr_base1821 = load ptr, ptr @pyib_list_lengths, align 8
  %40 = sext i32 %list_len_id1820 to i64
  %list_length_ptr1822 = getelementptr inbounds i32, ptr %list_length_ptr_base1821, i64 %40
  %list_len1823 = load i32, ptr %list_length_ptr1822, align 4
  %print_list_keep_going182910695.not = icmp eq i32 %list_len1823, 0
  br i1 %print_list_keep_going182910695.not, label %print_list_after1827, label %print_list_value1833.peel

print_list_value1833.peel:                        ; preds = %print_list1798
  %list_value_base_slot_base1836.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1837.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1836.peel, i64 %40
  %list_value_base1838.peel = load ptr, ptr %list_value_base_slot1837.peel, align 8
  %list_value1844.peel = load double, ptr %list_value_base1838.peel, align 8
  %print_inline_number_call1846.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1844.peel)
  %print_list_keep_going1829.peel.not = icmp eq i32 %list_len1823, 1
  br i1 %print_list_keep_going1829.peel.not, label %print_list_after1827, label %print_list_body1826

print_tuple1799:                                  ; preds = %for188_yield
  %putchar10621 = tail call i32 @putchar(i32 40)
  %list_len_id1851 = fptoui double %list_value1770 to i32
  %list_length_ptr_base1852 = load ptr, ptr @pyib_list_lengths, align 8
  %41 = sext i32 %list_len_id1851 to i64
  %list_length_ptr1853 = getelementptr inbounds i32, ptr %list_length_ptr_base1852, i64 %41
  %list_len1854 = load i32, ptr %list_length_ptr1853, align 4
  %cond10869 = icmp eq i32 %list_len1854, 0
  br i1 %cond10869, label %print_tuple_close1881, label %print_list_value1864.peel

print_list_value1864.peel:                        ; preds = %print_tuple1799
  %list_value_base_slot_base1867.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1868.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1867.peel, i64 %41
  %list_value_base1869.peel = load ptr, ptr %list_value_base_slot1868.peel, align 8
  %list_value1875.peel = load double, ptr %list_value_base1869.peel, align 8
  %print_inline_number_call1877.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1875.peel)
  %cond10870 = icmp eq i32 %list_len1854, 1
  br i1 %cond10870, label %print_tuple_single_comma1880, label %print_list_body1857

print_dict1800:                                   ; preds = %for188_yield
  %putchar10620 = tail call i32 @putchar(i32 123)
  unreachable

print_number1801:                                 ; preds = %for188_yield
  %print_number_call1928 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value1770)
  br label %print_after1802

print_after1802:                                  ; preds = %for188_yield, %print_number1801, %print_tuple_close1881, %print_list_after1827, %print_false1814, %print_true1813
  %iter_has_next1748 = fcmp olt double %iter_next1749, %list_iter_len_f641731
  br i1 %iter_has_next1748, label %for188_yield, label %b212

print_true1813:                                   ; preds = %print_bool1796
  %puts10629 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after1802

print_false1814:                                  ; preds = %print_bool1796
  %puts10628 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after1802

print_list_body1826:                              ; preds = %print_list_value1833.peel, %print_list_body1826
  %storemerge1062610696 = phi i32 [ %print_list_next1848, %print_list_body1826 ], [ 1, %print_list_value1833.peel ]
  %print_list_comma_call1834 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base1836 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1837 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1836, i64 %40
  %list_value_base1838 = load ptr, ptr %list_value_base_slot1837, align 8
  %42 = sext i32 %storemerge1062610696 to i64
  %list_value_ptr1839 = getelementptr inbounds double, ptr %list_value_base1838, i64 %42
  %list_value1844 = load double, ptr %list_value_ptr1839, align 8
  %print_inline_number_call1846 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1844)
  %print_list_next1848 = add nuw i32 %storemerge1062610696, 1
  %print_list_keep_going1829 = icmp ult i32 %print_list_next1848, %list_len1823
  br i1 %print_list_keep_going1829, label %print_list_body1826, label %print_list_after1827, !llvm.loop !5

print_list_after1827:                             ; preds = %print_list_body1826, %print_list_value1833.peel, %print_list1798
  %puts10627 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after1802

print_list_body1857:                              ; preds = %print_list_value1864.peel, %print_list_body1857
  %storemerge1062210694 = phi i32 [ %print_list_next1879, %print_list_body1857 ], [ 1, %print_list_value1864.peel ]
  %print_list_comma_call1865 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base1867 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1868 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1867, i64 %41
  %list_value_base1869 = load ptr, ptr %list_value_base_slot1868, align 8
  %43 = sext i32 %storemerge1062210694 to i64
  %list_value_ptr1870 = getelementptr inbounds double, ptr %list_value_base1869, i64 %43
  %list_value1875 = load double, ptr %list_value_ptr1870, align 8
  %print_inline_number_call1877 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1875)
  %print_list_next1879 = add nuw i32 %storemerge1062210694, 1
  %print_list_keep_going1860 = icmp ult i32 %print_list_next1879, %list_len1854
  br i1 %print_list_keep_going1860, label %print_list_body1857, label %print_tuple_close1881, !llvm.loop !6

print_tuple_single_comma1880:                     ; preds = %print_list_value1864.peel
  %putchar10623 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1881

print_tuple_close1881:                            ; preds = %print_list_body1857, %print_tuple1799, %print_tuple_single_comma1880
  %puts10624 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after1802

list_table_grow2001:                              ; preds = %b212
  %list_table_is_empty2003 = icmp eq i32 %list_table_capacity1999, 0
  %list_table_doubled2004 = shl i32 %list_table_capacity1999, 1
  %list_table_new_capacity2005 = select i1 %list_table_is_empty2003, i32 256, i32 %list_table_doubled2004
  %list_table_ptr_bytes2006 = shl i32 %list_table_new_capacity2005, 3
  %list_table_i32_bytes2007 = shl i32 %list_table_new_capacity2005, 2
  %list_table_old2008 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2009 = tail call ptr @realloc(ptr %list_table_old2008, i32 %list_table_ptr_bytes2006)
  store ptr %list_table_new2009, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2010 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2011 = tail call ptr @realloc(ptr %list_table_old2010, i32 %list_table_ptr_bytes2006)
  store ptr %list_table_new2011, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2012 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2013 = tail call ptr @realloc(ptr %list_table_old2012, i32 %list_table_i32_bytes2007)
  store ptr %list_table_new2013, ptr @pyib_list_lengths, align 8
  %list_table_old2014 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2015 = tail call ptr @realloc(ptr %list_table_old2014, i32 %list_table_i32_bytes2007)
  store ptr %list_table_new2015, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2005, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2002

list_table_grow_after2002:                        ; preds = %list_table_grow2001, %b212
  %list_length_ptr_base2016 = load ptr, ptr @pyib_list_lengths, align 8
  %44 = sext i32 %list_id1997 to i64
  %list_length_ptr2017 = getelementptr inbounds i32, ptr %list_length_ptr_base2016, i64 %44
  store i32 0, ptr %list_length_ptr2017, align 4
  %list_capacity_ptr_base2018 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2019 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2018, i64 %44
  store i32 8, ptr %list_capacity_ptr2019, align 4
  %list_values_alloc2020 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2021 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2022 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2023 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2022, i64 %44
  %list_tag_base_slot_base2024 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2025 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2024, i64 %44
  store ptr %list_values_alloc2020, ptr %list_value_base_slot2023, align 8
  store ptr %list_tags_alloc2021, ptr %list_tag_base_slot2025, align 8
  %slice_in_range_pos203210701 = icmp sgt i32 %list_len1974, 2
  br i1 %slice_in_range_pos203210701, label %slice_loop_body2029, label %slice_loop_after2030

slice_loop_body2029:                              ; preds = %list_table_grow_after2002, %list_grow_after2056
  %storemerge1044910702 = phi i32 [ %slice_next2081, %list_grow_after2056 ], [ 2, %list_table_grow_after2002 ]
  %list_value_base_slot_base2036 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2037 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2036, i64 %15
  %list_value_base2038 = load ptr, ptr %list_value_base_slot2037, align 8
  %45 = zext nneg i32 %storemerge1044910702 to i64
  %list_value_ptr2039 = getelementptr inbounds double, ptr %list_value_base2038, i64 %45
  %list_tag_base_slot_base2040 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2041 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2040, i64 %15
  %list_tag_base2042 = load ptr, ptr %list_tag_base_slot2041, align 8
  %list_tag_ptr2043 = getelementptr inbounds i32, ptr %list_tag_base2042, i64 %45
  %list_value2044 = load double, ptr %list_value_ptr2039, align 8
  %list_tag2045 = load i32, ptr %list_tag_ptr2043, align 4
  %list_length_ptr_base2047 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2048 = getelementptr inbounds i32, ptr %list_length_ptr_base2047, i64 %44
  %list_len2049 = load i32, ptr %list_length_ptr2048, align 4
  %list_capacity_ptr_base2051 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2052 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2051, i64 %44
  %list_capacity2053 = load i32, ptr %list_capacity_ptr2052, align 4
  %list_needs_growth2054.not = icmp ult i32 %list_len2049, %list_capacity2053
  br i1 %list_needs_growth2054.not, label %list_grow_after2056, label %list_grow2055

slice_loop_after2030:                             ; preds = %list_grow_after2056, %list_table_grow_after2002
  %list_length_ptr_base2105 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2106 = getelementptr inbounds i32, ptr %list_length_ptr_base2105, i64 %44
  %list_len2107 = load i32, ptr %list_length_ptr2106, align 4
  %len_f642108 = uitofp i32 %list_len2107 to double
  %print_number_call2251 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f642108)
  %list_length_ptr_base2275 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2276 = getelementptr inbounds i32, ptr %list_length_ptr_base2275, i64 %44
  %list_len2277 = load i32, ptr %list_length_ptr2276, align 4
  %list_iter_len_f642278 = uitofp i32 %list_len2277 to double
  %iter_has_next229510708.not = icmp eq i32 %list_len2277, 0
  br i1 %iter_has_next229510708.not, label %b280, label %for256_yield.lr.ph

for256_yield.lr.ph:                               ; preds = %slice_loop_after2030
  %46 = sext i32 %list_id1997 to i64
  br label %for256_yield

list_grow2055:                                    ; preds = %slice_loop_body2029
  %list_capacity_doubled2057 = shl i32 %list_capacity2053, 1
  %list_required_capacity2058 = add i32 %list_len2049, 1
  %list_new_capacity2060 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2057, i32 %list_required_capacity2058)
  %list_value_bytes2061 = shl i32 %list_new_capacity2060, 3
  %list_tag_bytes2062 = shl i32 %list_new_capacity2060, 2
  %list_value_base_slot2064 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2036, i64 %44
  %list_tag_base_slot2066 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2040, i64 %44
  %old_list_values2067 = load ptr, ptr %list_value_base_slot2064, align 8
  %old_list_tags2068 = load ptr, ptr %list_tag_base_slot2066, align 8
  %new_list_values2069 = tail call ptr @realloc(ptr %old_list_values2067, i32 %list_value_bytes2061)
  %new_list_tags2070 = tail call ptr @realloc(ptr %old_list_tags2068, i32 %list_tag_bytes2062)
  store ptr %new_list_values2069, ptr %list_value_base_slot2064, align 8
  store ptr %new_list_tags2070, ptr %list_tag_base_slot2066, align 8
  store i32 %list_new_capacity2060, ptr %list_capacity_ptr2052, align 4
  br label %list_grow_after2056

list_grow_after2056:                              ; preds = %list_grow2055, %slice_loop_body2029
  %list_value_base_slot_base2072 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2073 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2072, i64 %44
  %list_value_base2074 = load ptr, ptr %list_value_base_slot2073, align 8
  %47 = sext i32 %list_len2049 to i64
  %list_value_ptr2075 = getelementptr inbounds double, ptr %list_value_base2074, i64 %47
  %list_tag_base_slot_base2076 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2077 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2076, i64 %44
  %list_tag_base2078 = load ptr, ptr %list_tag_base_slot2077, align 8
  %list_tag_ptr2079 = getelementptr inbounds i32, ptr %list_tag_base2078, i64 %47
  store double %list_value2044, ptr %list_value_ptr2075, align 8
  store i32 %list_tag2045, ptr %list_tag_ptr2079, align 4
  %list_len_inc2080 = add i32 %list_len2049, 1
  store i32 %list_len_inc2080, ptr %list_length_ptr2048, align 4
  %slice_next2081 = add nuw nsw i32 %storemerge1044910702, 1
  %slice_in_range_pos2032 = icmp slt i32 %slice_next2081, %clamped_end_hi1996
  br i1 %slice_in_range_pos2032, label %slice_loop_body2029, label %slice_loop_after2030

for256_yield:                                     ; preds = %for256_yield.lr.ph, %print_after2349
  %iter_next22961070710709 = phi double [ 0.000000e+00, %for256_yield.lr.ph ], [ %iter_next2296, %print_after2349 ]
  %iter_next2296 = fadd double %iter_next22961070710709, 1.000000e+00
  %list_iter_index2307 = fptoui double %iter_next22961070710709 to i32
  %list_value_base_slot_base2309 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2310 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2309, i64 %46
  %list_value_base2311 = load ptr, ptr %list_value_base_slot2310, align 8
  %48 = sext i32 %list_iter_index2307 to i64
  %list_value_ptr2312 = getelementptr inbounds double, ptr %list_value_base2311, i64 %48
  %list_tag_base_slot_base2313 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2314 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2313, i64 %46
  %list_tag_base2315 = load ptr, ptr %list_tag_base_slot2314, align 8
  %list_tag_ptr2316 = getelementptr inbounds i32, ptr %list_tag_base2315, i64 %48
  %list_value2317 = load double, ptr %list_value_ptr2312, align 8
  %list_tag2318 = load i32, ptr %list_tag_ptr2316, align 4
  switch i32 %list_tag2318, label %print_number2348 [
    i32 1, label %print_bool2343
    i32 5, label %print_list2345
    i32 7, label %print_tuple2346
    i32 6, label %print_dict2347
    i32 4, label %print_after2349
  ]

print_bool2343:                                   ; preds = %for256_yield
  %bool_true2359 = fcmp ueq double %list_value2317, 0.000000e+00
  br i1 %bool_true2359, label %print_false2361, label %print_true2360

print_list2345:                                   ; preds = %for256_yield
  %putchar10613 = tail call i32 @putchar(i32 91)
  %list_len_id2367 = fptoui double %list_value2317 to i32
  %list_length_ptr_base2368 = load ptr, ptr @pyib_list_lengths, align 8
  %49 = sext i32 %list_len_id2367 to i64
  %list_length_ptr2369 = getelementptr inbounds i32, ptr %list_length_ptr_base2368, i64 %49
  %list_len2370 = load i32, ptr %list_length_ptr2369, align 4
  %print_list_keep_going237610705.not = icmp eq i32 %list_len2370, 0
  br i1 %print_list_keep_going237610705.not, label %print_list_after2374, label %print_list_value2380.peel

print_list_value2380.peel:                        ; preds = %print_list2345
  %list_value_base_slot_base2383.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2384.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2383.peel, i64 %49
  %list_value_base2385.peel = load ptr, ptr %list_value_base_slot2384.peel, align 8
  %list_value2391.peel = load double, ptr %list_value_base2385.peel, align 8
  %print_inline_number_call2393.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2391.peel)
  %print_list_keep_going2376.peel.not = icmp eq i32 %list_len2370, 1
  br i1 %print_list_keep_going2376.peel.not, label %print_list_after2374, label %print_list_body2373

print_tuple2346:                                  ; preds = %for256_yield
  %putchar10609 = tail call i32 @putchar(i32 40)
  %list_len_id2398 = fptoui double %list_value2317 to i32
  %list_length_ptr_base2399 = load ptr, ptr @pyib_list_lengths, align 8
  %50 = sext i32 %list_len_id2398 to i64
  %list_length_ptr2400 = getelementptr inbounds i32, ptr %list_length_ptr_base2399, i64 %50
  %list_len2401 = load i32, ptr %list_length_ptr2400, align 4
  %cond10871 = icmp eq i32 %list_len2401, 0
  br i1 %cond10871, label %print_tuple_close2428, label %print_list_value2411.peel

print_list_value2411.peel:                        ; preds = %print_tuple2346
  %list_value_base_slot_base2414.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2415.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2414.peel, i64 %50
  %list_value_base2416.peel = load ptr, ptr %list_value_base_slot2415.peel, align 8
  %list_value2422.peel = load double, ptr %list_value_base2416.peel, align 8
  %print_inline_number_call2424.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2422.peel)
  %cond10872 = icmp eq i32 %list_len2401, 1
  br i1 %cond10872, label %print_tuple_single_comma2427, label %print_list_body2404

print_dict2347:                                   ; preds = %for256_yield
  %putchar10608 = tail call i32 @putchar(i32 123)
  unreachable

print_number2348:                                 ; preds = %for256_yield
  %print_number_call2475 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value2317)
  br label %print_after2349

print_after2349:                                  ; preds = %for256_yield, %print_number2348, %print_tuple_close2428, %print_list_after2374, %print_false2361, %print_true2360
  %iter_has_next2295 = fcmp olt double %iter_next2296, %list_iter_len_f642278
  br i1 %iter_has_next2295, label %for256_yield, label %b280

print_true2360:                                   ; preds = %print_bool2343
  %puts10617 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after2349

print_false2361:                                  ; preds = %print_bool2343
  %puts10616 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after2349

print_list_body2373:                              ; preds = %print_list_value2380.peel, %print_list_body2373
  %storemerge1061410706 = phi i32 [ %print_list_next2395, %print_list_body2373 ], [ 1, %print_list_value2380.peel ]
  %print_list_comma_call2381 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base2383 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2384 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2383, i64 %49
  %list_value_base2385 = load ptr, ptr %list_value_base_slot2384, align 8
  %51 = sext i32 %storemerge1061410706 to i64
  %list_value_ptr2386 = getelementptr inbounds double, ptr %list_value_base2385, i64 %51
  %list_value2391 = load double, ptr %list_value_ptr2386, align 8
  %print_inline_number_call2393 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2391)
  %print_list_next2395 = add nuw i32 %storemerge1061410706, 1
  %print_list_keep_going2376 = icmp ult i32 %print_list_next2395, %list_len2370
  br i1 %print_list_keep_going2376, label %print_list_body2373, label %print_list_after2374, !llvm.loop !7

print_list_after2374:                             ; preds = %print_list_body2373, %print_list_value2380.peel, %print_list2345
  %puts10615 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after2349

print_list_body2404:                              ; preds = %print_list_value2411.peel, %print_list_body2404
  %storemerge1061010704 = phi i32 [ %print_list_next2426, %print_list_body2404 ], [ 1, %print_list_value2411.peel ]
  %print_list_comma_call2412 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base2414 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2415 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2414, i64 %50
  %list_value_base2416 = load ptr, ptr %list_value_base_slot2415, align 8
  %52 = sext i32 %storemerge1061010704 to i64
  %list_value_ptr2417 = getelementptr inbounds double, ptr %list_value_base2416, i64 %52
  %list_value2422 = load double, ptr %list_value_ptr2417, align 8
  %print_inline_number_call2424 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2422)
  %print_list_next2426 = add nuw i32 %storemerge1061010704, 1
  %print_list_keep_going2407 = icmp ult i32 %print_list_next2426, %list_len2401
  br i1 %print_list_keep_going2407, label %print_list_body2404, label %print_tuple_close2428, !llvm.loop !8

print_tuple_single_comma2427:                     ; preds = %print_list_value2411.peel
  %putchar10611 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2428

print_tuple_close2428:                            ; preds = %print_list_body2404, %print_tuple2346, %print_tuple_single_comma2427
  %puts10612 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after2349

list_table_grow2568:                              ; preds = %b280
  %list_table_is_empty2570 = icmp eq i32 %list_table_capacity2566, 0
  %list_table_doubled2571 = shl i32 %list_table_capacity2566, 1
  %list_table_new_capacity2572 = select i1 %list_table_is_empty2570, i32 256, i32 %list_table_doubled2571
  %list_table_ptr_bytes2573 = shl i32 %list_table_new_capacity2572, 3
  %list_table_i32_bytes2574 = shl i32 %list_table_new_capacity2572, 2
  %list_table_old2575 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2576 = tail call ptr @realloc(ptr %list_table_old2575, i32 %list_table_ptr_bytes2573)
  store ptr %list_table_new2576, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2577 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2578 = tail call ptr @realloc(ptr %list_table_old2577, i32 %list_table_ptr_bytes2573)
  store ptr %list_table_new2578, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2579 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2580 = tail call ptr @realloc(ptr %list_table_old2579, i32 %list_table_i32_bytes2574)
  store ptr %list_table_new2580, ptr @pyib_list_lengths, align 8
  %list_table_old2581 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2582 = tail call ptr @realloc(ptr %list_table_old2581, i32 %list_table_i32_bytes2574)
  store ptr %list_table_new2582, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2572, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2569

list_table_grow_after2569:                        ; preds = %list_table_grow2568, %b280
  %list_length_ptr_base2583 = load ptr, ptr @pyib_list_lengths, align 8
  %53 = sext i32 %list_id2564 to i64
  %list_length_ptr2584 = getelementptr inbounds i32, ptr %list_length_ptr_base2583, i64 %53
  store i32 0, ptr %list_length_ptr2584, align 4
  %list_capacity_ptr_base2585 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2586 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2585, i64 %53
  store i32 8, ptr %list_capacity_ptr2586, align 4
  %list_values_alloc2587 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2588 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2589 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2590 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2589, i64 %53
  %list_tag_base_slot_base2591 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2592 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2591, i64 %53
  store ptr %list_values_alloc2587, ptr %list_value_base_slot2590, align 8
  store ptr %list_tags_alloc2588, ptr %list_tag_base_slot2592, align 8
  %slice_in_range_pos259910711 = icmp sgt i32 %list_len2541, 1
  br i1 %slice_in_range_pos259910711, label %slice_loop_body2596, label %slice_loop_after2597

slice_loop_body2596:                              ; preds = %list_table_grow_after2569, %list_grow_after2623
  %storemerge1045010712 = phi i32 [ %slice_next2648, %list_grow_after2623 ], [ 1, %list_table_grow_after2569 ]
  %list_value_base_slot_base2603 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2604 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2603, i64 %15
  %list_value_base2605 = load ptr, ptr %list_value_base_slot2604, align 8
  %54 = zext nneg i32 %storemerge1045010712 to i64
  %list_value_ptr2606 = getelementptr inbounds double, ptr %list_value_base2605, i64 %54
  %list_tag_base_slot_base2607 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2608 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2607, i64 %15
  %list_tag_base2609 = load ptr, ptr %list_tag_base_slot2608, align 8
  %list_tag_ptr2610 = getelementptr inbounds i32, ptr %list_tag_base2609, i64 %54
  %list_value2611 = load double, ptr %list_value_ptr2606, align 8
  %list_tag2612 = load i32, ptr %list_tag_ptr2610, align 4
  %list_length_ptr_base2614 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2615 = getelementptr inbounds i32, ptr %list_length_ptr_base2614, i64 %53
  %list_len2616 = load i32, ptr %list_length_ptr2615, align 4
  %list_capacity_ptr_base2618 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2619 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2618, i64 %53
  %list_capacity2620 = load i32, ptr %list_capacity_ptr2619, align 4
  %list_needs_growth2621.not = icmp ult i32 %list_len2616, %list_capacity2620
  br i1 %list_needs_growth2621.not, label %list_grow_after2623, label %list_grow2622

slice_loop_after2597:                             ; preds = %list_grow_after2623, %list_table_grow_after2569
  %list_length_ptr_base2672 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2673 = getelementptr inbounds i32, ptr %list_length_ptr_base2672, i64 %53
  %list_len2674 = load i32, ptr %list_length_ptr2673, align 4
  %len_f642675 = uitofp i32 %list_len2674 to double
  %print_number_call2818 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f642675)
  %list_length_ptr_base2842 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2843 = getelementptr inbounds i32, ptr %list_length_ptr_base2842, i64 %53
  %list_len2844 = load i32, ptr %list_length_ptr2843, align 4
  %list_iter_len_f642845 = uitofp i32 %list_len2844 to double
  %iter_has_next286210718.not = icmp eq i32 %list_len2844, 0
  br i1 %iter_has_next286210718.not, label %b354, label %for330_yield.lr.ph

for330_yield.lr.ph:                               ; preds = %slice_loop_after2597
  %55 = sext i32 %list_id2564 to i64
  br label %for330_yield

list_grow2622:                                    ; preds = %slice_loop_body2596
  %list_capacity_doubled2624 = shl i32 %list_capacity2620, 1
  %list_required_capacity2625 = add i32 %list_len2616, 1
  %list_new_capacity2627 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2624, i32 %list_required_capacity2625)
  %list_value_bytes2628 = shl i32 %list_new_capacity2627, 3
  %list_tag_bytes2629 = shl i32 %list_new_capacity2627, 2
  %list_value_base_slot2631 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2603, i64 %53
  %list_tag_base_slot2633 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2607, i64 %53
  %old_list_values2634 = load ptr, ptr %list_value_base_slot2631, align 8
  %old_list_tags2635 = load ptr, ptr %list_tag_base_slot2633, align 8
  %new_list_values2636 = tail call ptr @realloc(ptr %old_list_values2634, i32 %list_value_bytes2628)
  %new_list_tags2637 = tail call ptr @realloc(ptr %old_list_tags2635, i32 %list_tag_bytes2629)
  store ptr %new_list_values2636, ptr %list_value_base_slot2631, align 8
  store ptr %new_list_tags2637, ptr %list_tag_base_slot2633, align 8
  store i32 %list_new_capacity2627, ptr %list_capacity_ptr2619, align 4
  br label %list_grow_after2623

list_grow_after2623:                              ; preds = %list_grow2622, %slice_loop_body2596
  %list_value_base_slot_base2639 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2640 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2639, i64 %53
  %list_value_base2641 = load ptr, ptr %list_value_base_slot2640, align 8
  %56 = sext i32 %list_len2616 to i64
  %list_value_ptr2642 = getelementptr inbounds double, ptr %list_value_base2641, i64 %56
  %list_tag_base_slot_base2643 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2644 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2643, i64 %53
  %list_tag_base2645 = load ptr, ptr %list_tag_base_slot2644, align 8
  %list_tag_ptr2646 = getelementptr inbounds i32, ptr %list_tag_base2645, i64 %56
  store double %list_value2611, ptr %list_value_ptr2642, align 8
  store i32 %list_tag2612, ptr %list_tag_ptr2646, align 4
  %list_len_inc2647 = add i32 %list_len2616, 1
  store i32 %list_len_inc2647, ptr %list_length_ptr2615, align 4
  %slice_next2648 = add nuw nsw i32 %storemerge1045010712, 2
  %slice_in_range_pos2599 = icmp slt i32 %slice_next2648, %clamped_end_hi2563
  br i1 %slice_in_range_pos2599, label %slice_loop_body2596, label %slice_loop_after2597

for330_yield:                                     ; preds = %for330_yield.lr.ph, %print_after2916
  %iter_next28631071710719 = phi double [ 0.000000e+00, %for330_yield.lr.ph ], [ %iter_next2863, %print_after2916 ]
  %iter_next2863 = fadd double %iter_next28631071710719, 1.000000e+00
  %list_iter_index2874 = fptoui double %iter_next28631071710719 to i32
  %list_value_base_slot_base2876 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2877 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2876, i64 %55
  %list_value_base2878 = load ptr, ptr %list_value_base_slot2877, align 8
  %57 = sext i32 %list_iter_index2874 to i64
  %list_value_ptr2879 = getelementptr inbounds double, ptr %list_value_base2878, i64 %57
  %list_tag_base_slot_base2880 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2881 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2880, i64 %55
  %list_tag_base2882 = load ptr, ptr %list_tag_base_slot2881, align 8
  %list_tag_ptr2883 = getelementptr inbounds i32, ptr %list_tag_base2882, i64 %57
  %list_value2884 = load double, ptr %list_value_ptr2879, align 8
  %list_tag2885 = load i32, ptr %list_tag_ptr2883, align 4
  switch i32 %list_tag2885, label %print_number2915 [
    i32 1, label %print_bool2910
    i32 5, label %print_list2912
    i32 7, label %print_tuple2913
    i32 6, label %print_dict2914
    i32 4, label %print_after2916
  ]

print_bool2910:                                   ; preds = %for330_yield
  %bool_true2926 = fcmp ueq double %list_value2884, 0.000000e+00
  br i1 %bool_true2926, label %print_false2928, label %print_true2927

print_list2912:                                   ; preds = %for330_yield
  %putchar10601 = tail call i32 @putchar(i32 91)
  %list_len_id2934 = fptoui double %list_value2884 to i32
  %list_length_ptr_base2935 = load ptr, ptr @pyib_list_lengths, align 8
  %58 = sext i32 %list_len_id2934 to i64
  %list_length_ptr2936 = getelementptr inbounds i32, ptr %list_length_ptr_base2935, i64 %58
  %list_len2937 = load i32, ptr %list_length_ptr2936, align 4
  %print_list_keep_going294310715.not = icmp eq i32 %list_len2937, 0
  br i1 %print_list_keep_going294310715.not, label %print_list_after2941, label %print_list_value2947.peel

print_list_value2947.peel:                        ; preds = %print_list2912
  %list_value_base_slot_base2950.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2951.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2950.peel, i64 %58
  %list_value_base2952.peel = load ptr, ptr %list_value_base_slot2951.peel, align 8
  %list_value2958.peel = load double, ptr %list_value_base2952.peel, align 8
  %print_inline_number_call2960.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2958.peel)
  %print_list_keep_going2943.peel.not = icmp eq i32 %list_len2937, 1
  br i1 %print_list_keep_going2943.peel.not, label %print_list_after2941, label %print_list_body2940

print_tuple2913:                                  ; preds = %for330_yield
  %putchar10597 = tail call i32 @putchar(i32 40)
  %list_len_id2965 = fptoui double %list_value2884 to i32
  %list_length_ptr_base2966 = load ptr, ptr @pyib_list_lengths, align 8
  %59 = sext i32 %list_len_id2965 to i64
  %list_length_ptr2967 = getelementptr inbounds i32, ptr %list_length_ptr_base2966, i64 %59
  %list_len2968 = load i32, ptr %list_length_ptr2967, align 4
  %cond10873 = icmp eq i32 %list_len2968, 0
  br i1 %cond10873, label %print_tuple_close2995, label %print_list_value2978.peel

print_list_value2978.peel:                        ; preds = %print_tuple2913
  %list_value_base_slot_base2981.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2982.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2981.peel, i64 %59
  %list_value_base2983.peel = load ptr, ptr %list_value_base_slot2982.peel, align 8
  %list_value2989.peel = load double, ptr %list_value_base2983.peel, align 8
  %print_inline_number_call2991.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2989.peel)
  %cond10874 = icmp eq i32 %list_len2968, 1
  br i1 %cond10874, label %print_tuple_single_comma2994, label %print_list_body2971

print_dict2914:                                   ; preds = %for330_yield
  %putchar10596 = tail call i32 @putchar(i32 123)
  unreachable

print_number2915:                                 ; preds = %for330_yield
  %print_number_call3042 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value2884)
  br label %print_after2916

print_after2916:                                  ; preds = %for330_yield, %print_number2915, %print_tuple_close2995, %print_list_after2941, %print_false2928, %print_true2927
  %iter_has_next2862 = fcmp olt double %iter_next2863, %list_iter_len_f642845
  br i1 %iter_has_next2862, label %for330_yield, label %b354

print_true2927:                                   ; preds = %print_bool2910
  %puts10605 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after2916

print_false2928:                                  ; preds = %print_bool2910
  %puts10604 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after2916

print_list_body2940:                              ; preds = %print_list_value2947.peel, %print_list_body2940
  %storemerge1060210716 = phi i32 [ %print_list_next2962, %print_list_body2940 ], [ 1, %print_list_value2947.peel ]
  %print_list_comma_call2948 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base2950 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2951 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2950, i64 %58
  %list_value_base2952 = load ptr, ptr %list_value_base_slot2951, align 8
  %60 = sext i32 %storemerge1060210716 to i64
  %list_value_ptr2953 = getelementptr inbounds double, ptr %list_value_base2952, i64 %60
  %list_value2958 = load double, ptr %list_value_ptr2953, align 8
  %print_inline_number_call2960 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2958)
  %print_list_next2962 = add nuw i32 %storemerge1060210716, 1
  %print_list_keep_going2943 = icmp ult i32 %print_list_next2962, %list_len2937
  br i1 %print_list_keep_going2943, label %print_list_body2940, label %print_list_after2941, !llvm.loop !9

print_list_after2941:                             ; preds = %print_list_body2940, %print_list_value2947.peel, %print_list2912
  %puts10603 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after2916

print_list_body2971:                              ; preds = %print_list_value2978.peel, %print_list_body2971
  %storemerge1059810714 = phi i32 [ %print_list_next2993, %print_list_body2971 ], [ 1, %print_list_value2978.peel ]
  %print_list_comma_call2979 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base2981 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2982 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2981, i64 %59
  %list_value_base2983 = load ptr, ptr %list_value_base_slot2982, align 8
  %61 = sext i32 %storemerge1059810714 to i64
  %list_value_ptr2984 = getelementptr inbounds double, ptr %list_value_base2983, i64 %61
  %list_value2989 = load double, ptr %list_value_ptr2984, align 8
  %print_inline_number_call2991 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2989)
  %print_list_next2993 = add nuw i32 %storemerge1059810714, 1
  %print_list_keep_going2974 = icmp ult i32 %print_list_next2993, %list_len2968
  br i1 %print_list_keep_going2974, label %print_list_body2971, label %print_tuple_close2995, !llvm.loop !10

print_tuple_single_comma2994:                     ; preds = %print_list_value2978.peel
  %putchar10599 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2995

print_tuple_close2995:                            ; preds = %print_list_body2971, %print_tuple2913, %print_tuple_single_comma2994
  %puts10600 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after2916

list_table_grow3148:                              ; preds = %b354
  %list_table_is_empty3150 = icmp eq i32 %list_table_capacity3146, 0
  %list_table_doubled3151 = shl i32 %list_table_capacity3146, 1
  %list_table_new_capacity3152 = select i1 %list_table_is_empty3150, i32 256, i32 %list_table_doubled3151
  %list_table_ptr_bytes3153 = shl i32 %list_table_new_capacity3152, 3
  %list_table_i32_bytes3154 = shl i32 %list_table_new_capacity3152, 2
  %list_table_old3155 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3156 = tail call ptr @realloc(ptr %list_table_old3155, i32 %list_table_ptr_bytes3153)
  store ptr %list_table_new3156, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3157 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3158 = tail call ptr @realloc(ptr %list_table_old3157, i32 %list_table_ptr_bytes3153)
  store ptr %list_table_new3158, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3159 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3160 = tail call ptr @realloc(ptr %list_table_old3159, i32 %list_table_i32_bytes3154)
  store ptr %list_table_new3160, ptr @pyib_list_lengths, align 8
  %list_table_old3161 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3162 = tail call ptr @realloc(ptr %list_table_old3161, i32 %list_table_i32_bytes3154)
  store ptr %list_table_new3162, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3152, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3149

list_table_grow_after3149:                        ; preds = %list_table_grow3148, %b354
  %list_length_ptr_base3163 = load ptr, ptr @pyib_list_lengths, align 8
  %62 = sext i32 %list_id3144 to i64
  %list_length_ptr3164 = getelementptr inbounds i32, ptr %list_length_ptr_base3163, i64 %62
  store i32 0, ptr %list_length_ptr3164, align 4
  %list_capacity_ptr_base3165 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3166 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3165, i64 %62
  store i32 8, ptr %list_capacity_ptr3166, align 4
  %list_values_alloc3167 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3168 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3169 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3170 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3169, i64 %62
  %list_tag_base_slot_base3171 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3172 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3171, i64 %62
  store ptr %list_values_alloc3167, ptr %list_value_base_slot3170, align 8
  store ptr %list_tags_alloc3168, ptr %list_tag_base_slot3172, align 8
  %slice_in_range_pos318010721 = icmp sgt i32 %list_len3114, 0
  br i1 %slice_in_range_pos318010721, label %slice_loop_body3177, label %slice_loop_after3178

slice_loop_body3177:                              ; preds = %list_table_grow_after3149, %list_grow_after3204
  %storemerge1045110722 = phi i32 [ %slice_next3229, %list_grow_after3204 ], [ 0, %list_table_grow_after3149 ]
  %list_value_base_slot_base3184 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3185 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3184, i64 %15
  %list_value_base3186 = load ptr, ptr %list_value_base_slot3185, align 8
  %63 = sext i32 %storemerge1045110722 to i64
  %list_value_ptr3187 = getelementptr inbounds double, ptr %list_value_base3186, i64 %63
  %list_tag_base_slot_base3188 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3189 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3188, i64 %15
  %list_tag_base3190 = load ptr, ptr %list_tag_base_slot3189, align 8
  %list_tag_ptr3191 = getelementptr inbounds i32, ptr %list_tag_base3190, i64 %63
  %list_value3192 = load double, ptr %list_value_ptr3187, align 8
  %list_tag3193 = load i32, ptr %list_tag_ptr3191, align 4
  %list_length_ptr_base3195 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3196 = getelementptr inbounds i32, ptr %list_length_ptr_base3195, i64 %62
  %list_len3197 = load i32, ptr %list_length_ptr3196, align 4
  %list_capacity_ptr_base3199 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3200 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3199, i64 %62
  %list_capacity3201 = load i32, ptr %list_capacity_ptr3200, align 4
  %list_needs_growth3202.not = icmp ult i32 %list_len3197, %list_capacity3201
  br i1 %list_needs_growth3202.not, label %list_grow_after3204, label %list_grow3203

slice_loop_after3178:                             ; preds = %list_grow_after3204, %list_table_grow_after3149
  %list_length_ptr_base3253 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3254 = getelementptr inbounds i32, ptr %list_length_ptr_base3253, i64 %62
  %list_len3255 = load i32, ptr %list_length_ptr3254, align 4
  %len_f643256 = uitofp i32 %list_len3255 to double
  %print_number_call3399 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f643256)
  %list_length_ptr_base3423 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3424 = getelementptr inbounds i32, ptr %list_length_ptr_base3423, i64 %62
  %list_len3425 = load i32, ptr %list_length_ptr3424, align 4
  %list_iter_len_f643426 = uitofp i32 %list_len3425 to double
  %iter_has_next344310728.not = icmp eq i32 %list_len3425, 0
  br i1 %iter_has_next344310728.not, label %b428, label %for404_yield.lr.ph

for404_yield.lr.ph:                               ; preds = %slice_loop_after3178
  %64 = sext i32 %list_id3144 to i64
  br label %for404_yield

list_grow3203:                                    ; preds = %slice_loop_body3177
  %list_capacity_doubled3205 = shl i32 %list_capacity3201, 1
  %list_required_capacity3206 = add i32 %list_len3197, 1
  %list_new_capacity3208 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3205, i32 %list_required_capacity3206)
  %list_value_bytes3209 = shl i32 %list_new_capacity3208, 3
  %list_tag_bytes3210 = shl i32 %list_new_capacity3208, 2
  %list_value_base_slot3212 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3184, i64 %62
  %list_tag_base_slot3214 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3188, i64 %62
  %old_list_values3215 = load ptr, ptr %list_value_base_slot3212, align 8
  %old_list_tags3216 = load ptr, ptr %list_tag_base_slot3214, align 8
  %new_list_values3217 = tail call ptr @realloc(ptr %old_list_values3215, i32 %list_value_bytes3209)
  %new_list_tags3218 = tail call ptr @realloc(ptr %old_list_tags3216, i32 %list_tag_bytes3210)
  store ptr %new_list_values3217, ptr %list_value_base_slot3212, align 8
  store ptr %new_list_tags3218, ptr %list_tag_base_slot3214, align 8
  store i32 %list_new_capacity3208, ptr %list_capacity_ptr3200, align 4
  br label %list_grow_after3204

list_grow_after3204:                              ; preds = %list_grow3203, %slice_loop_body3177
  %list_value_base_slot_base3220 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3221 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3220, i64 %62
  %list_value_base3222 = load ptr, ptr %list_value_base_slot3221, align 8
  %65 = sext i32 %list_len3197 to i64
  %list_value_ptr3223 = getelementptr inbounds double, ptr %list_value_base3222, i64 %65
  %list_tag_base_slot_base3224 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3225 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3224, i64 %62
  %list_tag_base3226 = load ptr, ptr %list_tag_base_slot3225, align 8
  %list_tag_ptr3227 = getelementptr inbounds i32, ptr %list_tag_base3226, i64 %65
  store double %list_value3192, ptr %list_value_ptr3223, align 8
  store i32 %list_tag3193, ptr %list_tag_ptr3227, align 4
  %list_len_inc3228 = add i32 %list_len3197, 1
  store i32 %list_len_inc3228, ptr %list_length_ptr3196, align 4
  %slice_next3229 = add i32 %storemerge1045110722, 3
  %slice_in_range_pos3180 = icmp slt i32 %slice_next3229, %list_len3114
  br i1 %slice_in_range_pos3180, label %slice_loop_body3177, label %slice_loop_after3178

for404_yield:                                     ; preds = %for404_yield.lr.ph, %print_after3497
  %iter_next34441072710729 = phi double [ 0.000000e+00, %for404_yield.lr.ph ], [ %iter_next3444, %print_after3497 ]
  %iter_next3444 = fadd double %iter_next34441072710729, 1.000000e+00
  %list_iter_index3455 = fptoui double %iter_next34441072710729 to i32
  %list_value_base_slot_base3457 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3458 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3457, i64 %64
  %list_value_base3459 = load ptr, ptr %list_value_base_slot3458, align 8
  %66 = sext i32 %list_iter_index3455 to i64
  %list_value_ptr3460 = getelementptr inbounds double, ptr %list_value_base3459, i64 %66
  %list_tag_base_slot_base3461 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3462 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3461, i64 %64
  %list_tag_base3463 = load ptr, ptr %list_tag_base_slot3462, align 8
  %list_tag_ptr3464 = getelementptr inbounds i32, ptr %list_tag_base3463, i64 %66
  %list_value3465 = load double, ptr %list_value_ptr3460, align 8
  %list_tag3466 = load i32, ptr %list_tag_ptr3464, align 4
  switch i32 %list_tag3466, label %print_number3496 [
    i32 1, label %print_bool3491
    i32 5, label %print_list3493
    i32 7, label %print_tuple3494
    i32 6, label %print_dict3495
    i32 4, label %print_after3497
  ]

print_bool3491:                                   ; preds = %for404_yield
  %bool_true3507 = fcmp ueq double %list_value3465, 0.000000e+00
  br i1 %bool_true3507, label %print_false3509, label %print_true3508

print_list3493:                                   ; preds = %for404_yield
  %putchar10589 = tail call i32 @putchar(i32 91)
  %list_len_id3515 = fptoui double %list_value3465 to i32
  %list_length_ptr_base3516 = load ptr, ptr @pyib_list_lengths, align 8
  %67 = sext i32 %list_len_id3515 to i64
  %list_length_ptr3517 = getelementptr inbounds i32, ptr %list_length_ptr_base3516, i64 %67
  %list_len3518 = load i32, ptr %list_length_ptr3517, align 4
  %print_list_keep_going352410725.not = icmp eq i32 %list_len3518, 0
  br i1 %print_list_keep_going352410725.not, label %print_list_after3522, label %print_list_value3528.peel

print_list_value3528.peel:                        ; preds = %print_list3493
  %list_value_base_slot_base3531.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3532.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3531.peel, i64 %67
  %list_value_base3533.peel = load ptr, ptr %list_value_base_slot3532.peel, align 8
  %list_value3539.peel = load double, ptr %list_value_base3533.peel, align 8
  %print_inline_number_call3541.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3539.peel)
  %print_list_keep_going3524.peel.not = icmp eq i32 %list_len3518, 1
  br i1 %print_list_keep_going3524.peel.not, label %print_list_after3522, label %print_list_body3521

print_tuple3494:                                  ; preds = %for404_yield
  %putchar10585 = tail call i32 @putchar(i32 40)
  %list_len_id3546 = fptoui double %list_value3465 to i32
  %list_length_ptr_base3547 = load ptr, ptr @pyib_list_lengths, align 8
  %68 = sext i32 %list_len_id3546 to i64
  %list_length_ptr3548 = getelementptr inbounds i32, ptr %list_length_ptr_base3547, i64 %68
  %list_len3549 = load i32, ptr %list_length_ptr3548, align 4
  %cond10875 = icmp eq i32 %list_len3549, 0
  br i1 %cond10875, label %print_tuple_close3576, label %print_list_value3559.peel

print_list_value3559.peel:                        ; preds = %print_tuple3494
  %list_value_base_slot_base3562.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3563.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3562.peel, i64 %68
  %list_value_base3564.peel = load ptr, ptr %list_value_base_slot3563.peel, align 8
  %list_value3570.peel = load double, ptr %list_value_base3564.peel, align 8
  %print_inline_number_call3572.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3570.peel)
  %cond10876 = icmp eq i32 %list_len3549, 1
  br i1 %cond10876, label %print_tuple_single_comma3575, label %print_list_body3552

print_dict3495:                                   ; preds = %for404_yield
  %putchar10584 = tail call i32 @putchar(i32 123)
  unreachable

print_number3496:                                 ; preds = %for404_yield
  %print_number_call3623 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value3465)
  br label %print_after3497

print_after3497:                                  ; preds = %for404_yield, %print_number3496, %print_tuple_close3576, %print_list_after3522, %print_false3509, %print_true3508
  %iter_has_next3443 = fcmp olt double %iter_next3444, %list_iter_len_f643426
  br i1 %iter_has_next3443, label %for404_yield, label %b428

print_true3508:                                   ; preds = %print_bool3491
  %puts10593 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after3497

print_false3509:                                  ; preds = %print_bool3491
  %puts10592 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after3497

print_list_body3521:                              ; preds = %print_list_value3528.peel, %print_list_body3521
  %storemerge1059010726 = phi i32 [ %print_list_next3543, %print_list_body3521 ], [ 1, %print_list_value3528.peel ]
  %print_list_comma_call3529 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base3531 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3532 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3531, i64 %67
  %list_value_base3533 = load ptr, ptr %list_value_base_slot3532, align 8
  %69 = sext i32 %storemerge1059010726 to i64
  %list_value_ptr3534 = getelementptr inbounds double, ptr %list_value_base3533, i64 %69
  %list_value3539 = load double, ptr %list_value_ptr3534, align 8
  %print_inline_number_call3541 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3539)
  %print_list_next3543 = add nuw i32 %storemerge1059010726, 1
  %print_list_keep_going3524 = icmp ult i32 %print_list_next3543, %list_len3518
  br i1 %print_list_keep_going3524, label %print_list_body3521, label %print_list_after3522, !llvm.loop !11

print_list_after3522:                             ; preds = %print_list_body3521, %print_list_value3528.peel, %print_list3493
  %puts10591 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after3497

print_list_body3552:                              ; preds = %print_list_value3559.peel, %print_list_body3552
  %storemerge1058610724 = phi i32 [ %print_list_next3574, %print_list_body3552 ], [ 1, %print_list_value3559.peel ]
  %print_list_comma_call3560 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base3562 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3563 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3562, i64 %68
  %list_value_base3564 = load ptr, ptr %list_value_base_slot3563, align 8
  %70 = sext i32 %storemerge1058610724 to i64
  %list_value_ptr3565 = getelementptr inbounds double, ptr %list_value_base3564, i64 %70
  %list_value3570 = load double, ptr %list_value_ptr3565, align 8
  %print_inline_number_call3572 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3570)
  %print_list_next3574 = add nuw i32 %storemerge1058610724, 1
  %print_list_keep_going3555 = icmp ult i32 %print_list_next3574, %list_len3549
  br i1 %print_list_keep_going3555, label %print_list_body3552, label %print_tuple_close3576, !llvm.loop !12

print_tuple_single_comma3575:                     ; preds = %print_list_value3559.peel
  %putchar10587 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3576

print_tuple_close3576:                            ; preds = %print_list_body3552, %print_tuple3494, %print_tuple_single_comma3575
  %puts10588 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after3497

list_table_grow3729:                              ; preds = %b428
  %list_table_is_empty3731 = icmp eq i32 %list_table_capacity3727, 0
  %list_table_doubled3732 = shl i32 %list_table_capacity3727, 1
  %list_table_new_capacity3733 = select i1 %list_table_is_empty3731, i32 256, i32 %list_table_doubled3732
  %list_table_ptr_bytes3734 = shl i32 %list_table_new_capacity3733, 3
  %list_table_i32_bytes3735 = shl i32 %list_table_new_capacity3733, 2
  %list_table_old3736 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3737 = tail call ptr @realloc(ptr %list_table_old3736, i32 %list_table_ptr_bytes3734)
  store ptr %list_table_new3737, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3738 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3739 = tail call ptr @realloc(ptr %list_table_old3738, i32 %list_table_ptr_bytes3734)
  store ptr %list_table_new3739, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3740 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3741 = tail call ptr @realloc(ptr %list_table_old3740, i32 %list_table_i32_bytes3735)
  store ptr %list_table_new3741, ptr @pyib_list_lengths, align 8
  %list_table_old3742 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3743 = tail call ptr @realloc(ptr %list_table_old3742, i32 %list_table_i32_bytes3735)
  store ptr %list_table_new3743, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3733, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3730

list_table_grow_after3730:                        ; preds = %list_table_grow3729, %b428
  %list_length_ptr_base3744 = load ptr, ptr @pyib_list_lengths, align 8
  %71 = sext i32 %list_id3725 to i64
  %list_length_ptr3745 = getelementptr inbounds i32, ptr %list_length_ptr_base3744, i64 %71
  store i32 0, ptr %list_length_ptr3745, align 4
  %list_capacity_ptr_base3746 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3747 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3746, i64 %71
  store i32 8, ptr %list_capacity_ptr3747, align 4
  %list_values_alloc3748 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3749 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3750 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3751 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3750, i64 %71
  %list_tag_base_slot_base3752 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3753 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3752, i64 %71
  store ptr %list_values_alloc3748, ptr %list_value_base_slot3751, align 8
  store ptr %list_tags_alloc3749, ptr %list_tag_base_slot3753, align 8
  br label %slice_loop_body3758

slice_loop_body3758:                              ; preds = %list_table_grow_after3730, %list_grow_after3785
  %storemerge1045210732 = phi i32 [ %slice_next3810, %list_grow_after3785 ], [ %clamped_start3709, %list_table_grow_after3730 ]
  %list_value_base_slot_base3765 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3766 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3765, i64 %15
  %list_value_base3767 = load ptr, ptr %list_value_base_slot3766, align 8
  %72 = sext i32 %storemerge1045210732 to i64
  %list_value_ptr3768 = getelementptr inbounds double, ptr %list_value_base3767, i64 %72
  %list_tag_base_slot_base3769 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3770 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3769, i64 %15
  %list_tag_base3771 = load ptr, ptr %list_tag_base_slot3770, align 8
  %list_tag_ptr3772 = getelementptr inbounds i32, ptr %list_tag_base3771, i64 %72
  %list_value3773 = load double, ptr %list_value_ptr3768, align 8
  %list_tag3774 = load i32, ptr %list_tag_ptr3772, align 4
  %list_length_ptr_base3776 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3777 = getelementptr inbounds i32, ptr %list_length_ptr_base3776, i64 %71
  %list_len3778 = load i32, ptr %list_length_ptr3777, align 4
  %list_capacity_ptr_base3780 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3781 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3780, i64 %71
  %list_capacity3782 = load i32, ptr %list_capacity_ptr3781, align 4
  %list_needs_growth3783.not = icmp ult i32 %list_len3778, %list_capacity3782
  br i1 %list_needs_growth3783.not, label %list_grow_after3785, label %list_grow3784

slice_loop_after3759:                             ; preds = %list_grow_after3785
  %list_length_ptr_base3834 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3835 = getelementptr inbounds i32, ptr %list_length_ptr_base3834, i64 %71
  %list_len3836 = load i32, ptr %list_length_ptr3835, align 4
  %len_f643837 = uitofp i32 %list_len3836 to double
  %print_number_call3980 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f643837)
  %list_length_ptr_base4004 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4005 = getelementptr inbounds i32, ptr %list_length_ptr_base4004, i64 %71
  %list_len4006 = load i32, ptr %list_length_ptr4005, align 4
  %list_iter_len_f644007 = uitofp i32 %list_len4006 to double
  %iter_has_next402410738.not = icmp eq i32 %list_len4006, 0
  br i1 %iter_has_next402410738.not, label %b502, label %for478_yield.lr.ph

for478_yield.lr.ph:                               ; preds = %slice_loop_after3759
  %73 = sext i32 %list_id3725 to i64
  br label %for478_yield

list_grow3784:                                    ; preds = %slice_loop_body3758
  %list_capacity_doubled3786 = shl i32 %list_capacity3782, 1
  %list_required_capacity3787 = add i32 %list_len3778, 1
  %list_new_capacity3789 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3786, i32 %list_required_capacity3787)
  %list_value_bytes3790 = shl i32 %list_new_capacity3789, 3
  %list_tag_bytes3791 = shl i32 %list_new_capacity3789, 2
  %list_value_base_slot3793 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3765, i64 %71
  %list_tag_base_slot3795 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3769, i64 %71
  %old_list_values3796 = load ptr, ptr %list_value_base_slot3793, align 8
  %old_list_tags3797 = load ptr, ptr %list_tag_base_slot3795, align 8
  %new_list_values3798 = tail call ptr @realloc(ptr %old_list_values3796, i32 %list_value_bytes3790)
  %new_list_tags3799 = tail call ptr @realloc(ptr %old_list_tags3797, i32 %list_tag_bytes3791)
  store ptr %new_list_values3798, ptr %list_value_base_slot3793, align 8
  store ptr %new_list_tags3799, ptr %list_tag_base_slot3795, align 8
  store i32 %list_new_capacity3789, ptr %list_capacity_ptr3781, align 4
  br label %list_grow_after3785

list_grow_after3785:                              ; preds = %list_grow3784, %slice_loop_body3758
  %list_value_base_slot_base3801 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3802 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3801, i64 %71
  %list_value_base3803 = load ptr, ptr %list_value_base_slot3802, align 8
  %74 = sext i32 %list_len3778 to i64
  %list_value_ptr3804 = getelementptr inbounds double, ptr %list_value_base3803, i64 %74
  %list_tag_base_slot_base3805 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3806 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3805, i64 %71
  %list_tag_base3807 = load ptr, ptr %list_tag_base_slot3806, align 8
  %list_tag_ptr3808 = getelementptr inbounds i32, ptr %list_tag_base3807, i64 %74
  store double %list_value3773, ptr %list_value_ptr3804, align 8
  store i32 %list_tag3774, ptr %list_tag_ptr3808, align 4
  %list_len_inc3809 = add i32 %list_len3778, 1
  store i32 %list_len_inc3809, ptr %list_length_ptr3777, align 4
  %slice_next3810 = add nsw i32 %storemerge1045210732, -1
  %slice_in_range_neg3762 = icmp sgt i32 %slice_next3810, %clamped_end_hi3724
  br i1 %slice_in_range_neg3762, label %slice_loop_body3758, label %slice_loop_after3759

for478_yield:                                     ; preds = %for478_yield.lr.ph, %print_after4078
  %iter_next40251073710739 = phi double [ 0.000000e+00, %for478_yield.lr.ph ], [ %iter_next4025, %print_after4078 ]
  %iter_next4025 = fadd double %iter_next40251073710739, 1.000000e+00
  %list_iter_index4036 = fptoui double %iter_next40251073710739 to i32
  %list_value_base_slot_base4038 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4039 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4038, i64 %73
  %list_value_base4040 = load ptr, ptr %list_value_base_slot4039, align 8
  %75 = sext i32 %list_iter_index4036 to i64
  %list_value_ptr4041 = getelementptr inbounds double, ptr %list_value_base4040, i64 %75
  %list_tag_base_slot_base4042 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4043 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4042, i64 %73
  %list_tag_base4044 = load ptr, ptr %list_tag_base_slot4043, align 8
  %list_tag_ptr4045 = getelementptr inbounds i32, ptr %list_tag_base4044, i64 %75
  %list_value4046 = load double, ptr %list_value_ptr4041, align 8
  %list_tag4047 = load i32, ptr %list_tag_ptr4045, align 4
  switch i32 %list_tag4047, label %print_number4077 [
    i32 1, label %print_bool4072
    i32 5, label %print_list4074
    i32 7, label %print_tuple4075
    i32 6, label %print_dict4076
    i32 4, label %print_after4078
  ]

print_bool4072:                                   ; preds = %for478_yield
  %bool_true4088 = fcmp ueq double %list_value4046, 0.000000e+00
  br i1 %bool_true4088, label %print_false4090, label %print_true4089

print_list4074:                                   ; preds = %for478_yield
  %putchar10577 = tail call i32 @putchar(i32 91)
  %list_len_id4096 = fptoui double %list_value4046 to i32
  %list_length_ptr_base4097 = load ptr, ptr @pyib_list_lengths, align 8
  %76 = sext i32 %list_len_id4096 to i64
  %list_length_ptr4098 = getelementptr inbounds i32, ptr %list_length_ptr_base4097, i64 %76
  %list_len4099 = load i32, ptr %list_length_ptr4098, align 4
  %print_list_keep_going410510735.not = icmp eq i32 %list_len4099, 0
  br i1 %print_list_keep_going410510735.not, label %print_list_after4103, label %print_list_value4109.peel

print_list_value4109.peel:                        ; preds = %print_list4074
  %list_value_base_slot_base4112.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4113.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4112.peel, i64 %76
  %list_value_base4114.peel = load ptr, ptr %list_value_base_slot4113.peel, align 8
  %list_value4120.peel = load double, ptr %list_value_base4114.peel, align 8
  %print_inline_number_call4122.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4120.peel)
  %print_list_keep_going4105.peel.not = icmp eq i32 %list_len4099, 1
  br i1 %print_list_keep_going4105.peel.not, label %print_list_after4103, label %print_list_body4102

print_tuple4075:                                  ; preds = %for478_yield
  %putchar10573 = tail call i32 @putchar(i32 40)
  %list_len_id4127 = fptoui double %list_value4046 to i32
  %list_length_ptr_base4128 = load ptr, ptr @pyib_list_lengths, align 8
  %77 = sext i32 %list_len_id4127 to i64
  %list_length_ptr4129 = getelementptr inbounds i32, ptr %list_length_ptr_base4128, i64 %77
  %list_len4130 = load i32, ptr %list_length_ptr4129, align 4
  %cond10877 = icmp eq i32 %list_len4130, 0
  br i1 %cond10877, label %print_tuple_close4157, label %print_list_value4140.peel

print_list_value4140.peel:                        ; preds = %print_tuple4075
  %list_value_base_slot_base4143.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4144.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4143.peel, i64 %77
  %list_value_base4145.peel = load ptr, ptr %list_value_base_slot4144.peel, align 8
  %list_value4151.peel = load double, ptr %list_value_base4145.peel, align 8
  %print_inline_number_call4153.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4151.peel)
  %cond10878 = icmp eq i32 %list_len4130, 1
  br i1 %cond10878, label %print_tuple_single_comma4156, label %print_list_body4133

print_dict4076:                                   ; preds = %for478_yield
  %putchar10572 = tail call i32 @putchar(i32 123)
  unreachable

print_number4077:                                 ; preds = %for478_yield
  %print_number_call4204 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value4046)
  br label %print_after4078

print_after4078:                                  ; preds = %for478_yield, %print_number4077, %print_tuple_close4157, %print_list_after4103, %print_false4090, %print_true4089
  %iter_has_next4024 = fcmp olt double %iter_next4025, %list_iter_len_f644007
  br i1 %iter_has_next4024, label %for478_yield, label %b502

print_true4089:                                   ; preds = %print_bool4072
  %puts10581 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after4078

print_false4090:                                  ; preds = %print_bool4072
  %puts10580 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after4078

print_list_body4102:                              ; preds = %print_list_value4109.peel, %print_list_body4102
  %storemerge1057810736 = phi i32 [ %print_list_next4124, %print_list_body4102 ], [ 1, %print_list_value4109.peel ]
  %print_list_comma_call4110 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base4112 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4113 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4112, i64 %76
  %list_value_base4114 = load ptr, ptr %list_value_base_slot4113, align 8
  %78 = sext i32 %storemerge1057810736 to i64
  %list_value_ptr4115 = getelementptr inbounds double, ptr %list_value_base4114, i64 %78
  %list_value4120 = load double, ptr %list_value_ptr4115, align 8
  %print_inline_number_call4122 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4120)
  %print_list_next4124 = add nuw i32 %storemerge1057810736, 1
  %print_list_keep_going4105 = icmp ult i32 %print_list_next4124, %list_len4099
  br i1 %print_list_keep_going4105, label %print_list_body4102, label %print_list_after4103, !llvm.loop !13

print_list_after4103:                             ; preds = %print_list_body4102, %print_list_value4109.peel, %print_list4074
  %puts10579 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after4078

print_list_body4133:                              ; preds = %print_list_value4140.peel, %print_list_body4133
  %storemerge1057410734 = phi i32 [ %print_list_next4155, %print_list_body4133 ], [ 1, %print_list_value4140.peel ]
  %print_list_comma_call4141 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base4143 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4144 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4143, i64 %77
  %list_value_base4145 = load ptr, ptr %list_value_base_slot4144, align 8
  %79 = sext i32 %storemerge1057410734 to i64
  %list_value_ptr4146 = getelementptr inbounds double, ptr %list_value_base4145, i64 %79
  %list_value4151 = load double, ptr %list_value_ptr4146, align 8
  %print_inline_number_call4153 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4151)
  %print_list_next4155 = add nuw i32 %storemerge1057410734, 1
  %print_list_keep_going4136 = icmp ult i32 %print_list_next4155, %list_len4130
  br i1 %print_list_keep_going4136, label %print_list_body4133, label %print_tuple_close4157, !llvm.loop !14

print_tuple_single_comma4156:                     ; preds = %print_list_value4140.peel
  %putchar10575 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4157

print_tuple_close4157:                            ; preds = %print_list_body4133, %print_tuple4075, %print_tuple_single_comma4156
  %puts10576 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after4078

list_table_grow4310:                              ; preds = %b502
  %list_table_is_empty4312 = icmp eq i32 %list_table_capacity4308, 0
  %list_table_doubled4313 = shl i32 %list_table_capacity4308, 1
  %list_table_new_capacity4314 = select i1 %list_table_is_empty4312, i32 256, i32 %list_table_doubled4313
  %list_table_ptr_bytes4315 = shl i32 %list_table_new_capacity4314, 3
  %list_table_i32_bytes4316 = shl i32 %list_table_new_capacity4314, 2
  %list_table_old4317 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4318 = tail call ptr @realloc(ptr %list_table_old4317, i32 %list_table_ptr_bytes4315)
  store ptr %list_table_new4318, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4319 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4320 = tail call ptr @realloc(ptr %list_table_old4319, i32 %list_table_ptr_bytes4315)
  store ptr %list_table_new4320, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4321 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4322 = tail call ptr @realloc(ptr %list_table_old4321, i32 %list_table_i32_bytes4316)
  store ptr %list_table_new4322, ptr @pyib_list_lengths, align 8
  %list_table_old4323 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4324 = tail call ptr @realloc(ptr %list_table_old4323, i32 %list_table_i32_bytes4316)
  store ptr %list_table_new4324, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4314, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4311

list_table_grow_after4311:                        ; preds = %list_table_grow4310, %b502
  %list_length_ptr_base4325 = load ptr, ptr @pyib_list_lengths, align 8
  %80 = sext i32 %list_id4306 to i64
  %list_length_ptr4326 = getelementptr inbounds i32, ptr %list_length_ptr_base4325, i64 %80
  store i32 0, ptr %list_length_ptr4326, align 4
  %list_capacity_ptr_base4327 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4328 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4327, i64 %80
  store i32 8, ptr %list_capacity_ptr4328, align 4
  %list_values_alloc4329 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4330 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4331 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4332 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4331, i64 %80
  %list_tag_base_slot_base4333 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4334 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4333, i64 %80
  store ptr %list_values_alloc4329, ptr %list_value_base_slot4332, align 8
  store ptr %list_tags_alloc4330, ptr %list_tag_base_slot4334, align 8
  br label %slice_loop_body4339

slice_loop_body4339:                              ; preds = %list_table_grow_after4311, %list_grow_after4366
  %storemerge1045310741 = phi i32 [ 7, %list_table_grow_after4311 ], [ %slice_next4391, %list_grow_after4366 ]
  %list_value_base_slot_base4346 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4347 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4346, i64 %15
  %list_value_base4348 = load ptr, ptr %list_value_base_slot4347, align 8
  %81 = sext i32 %storemerge1045310741 to i64
  %list_value_ptr4349 = getelementptr inbounds double, ptr %list_value_base4348, i64 %81
  %list_tag_base_slot_base4350 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4351 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4350, i64 %15
  %list_tag_base4352 = load ptr, ptr %list_tag_base_slot4351, align 8
  %list_tag_ptr4353 = getelementptr inbounds i32, ptr %list_tag_base4352, i64 %81
  %list_value4354 = load double, ptr %list_value_ptr4349, align 8
  %list_tag4355 = load i32, ptr %list_tag_ptr4353, align 4
  %list_length_ptr_base4357 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4358 = getelementptr inbounds i32, ptr %list_length_ptr_base4357, i64 %80
  %list_len4359 = load i32, ptr %list_length_ptr4358, align 4
  %list_capacity_ptr_base4361 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4362 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4361, i64 %80
  %list_capacity4363 = load i32, ptr %list_capacity_ptr4362, align 4
  %list_needs_growth4364.not = icmp ult i32 %list_len4359, %list_capacity4363
  br i1 %list_needs_growth4364.not, label %list_grow_after4366, label %list_grow4365

slice_loop_after4340:                             ; preds = %list_grow_after4366
  %list_length_ptr_base4415 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4416 = getelementptr inbounds i32, ptr %list_length_ptr_base4415, i64 %80
  %list_len4417 = load i32, ptr %list_length_ptr4416, align 4
  %len_f644418 = uitofp i32 %list_len4417 to double
  %print_number_call4561 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f644418)
  %list_length_ptr_base4585 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4586 = getelementptr inbounds i32, ptr %list_length_ptr_base4585, i64 %80
  %list_len4587 = load i32, ptr %list_length_ptr4586, align 4
  %list_iter_len_f644588 = uitofp i32 %list_len4587 to double
  %iter_has_next460510747.not = icmp eq i32 %list_len4587, 0
  br i1 %iter_has_next460510747.not, label %b576, label %for552_yield.lr.ph

for552_yield.lr.ph:                               ; preds = %slice_loop_after4340
  %82 = sext i32 %list_id4306 to i64
  br label %for552_yield

list_grow4365:                                    ; preds = %slice_loop_body4339
  %list_capacity_doubled4367 = shl i32 %list_capacity4363, 1
  %list_required_capacity4368 = add i32 %list_len4359, 1
  %list_new_capacity4370 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4367, i32 %list_required_capacity4368)
  %list_value_bytes4371 = shl i32 %list_new_capacity4370, 3
  %list_tag_bytes4372 = shl i32 %list_new_capacity4370, 2
  %list_value_base_slot4374 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4346, i64 %80
  %list_tag_base_slot4376 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4350, i64 %80
  %old_list_values4377 = load ptr, ptr %list_value_base_slot4374, align 8
  %old_list_tags4378 = load ptr, ptr %list_tag_base_slot4376, align 8
  %new_list_values4379 = tail call ptr @realloc(ptr %old_list_values4377, i32 %list_value_bytes4371)
  %new_list_tags4380 = tail call ptr @realloc(ptr %old_list_tags4378, i32 %list_tag_bytes4372)
  store ptr %new_list_values4379, ptr %list_value_base_slot4374, align 8
  store ptr %new_list_tags4380, ptr %list_tag_base_slot4376, align 8
  store i32 %list_new_capacity4370, ptr %list_capacity_ptr4362, align 4
  br label %list_grow_after4366

list_grow_after4366:                              ; preds = %list_grow4365, %slice_loop_body4339
  %list_value_base_slot_base4382 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4383 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4382, i64 %80
  %list_value_base4384 = load ptr, ptr %list_value_base_slot4383, align 8
  %83 = sext i32 %list_len4359 to i64
  %list_value_ptr4385 = getelementptr inbounds double, ptr %list_value_base4384, i64 %83
  %list_tag_base_slot_base4386 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4387 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4386, i64 %80
  %list_tag_base4388 = load ptr, ptr %list_tag_base_slot4387, align 8
  %list_tag_ptr4389 = getelementptr inbounds i32, ptr %list_tag_base4388, i64 %83
  store double %list_value4354, ptr %list_value_ptr4385, align 8
  store i32 %list_tag4355, ptr %list_tag_ptr4389, align 4
  %list_len_inc4390 = add i32 %list_len4359, 1
  store i32 %list_len_inc4390, ptr %list_length_ptr4358, align 4
  %slice_next4391 = add nsw i32 %storemerge1045310741, -1
  %slice_in_range_neg4343 = icmp sgt i32 %slice_next4391, %clamped_end_hi4305
  br i1 %slice_in_range_neg4343, label %slice_loop_body4339, label %slice_loop_after4340

for552_yield:                                     ; preds = %for552_yield.lr.ph, %print_after4659
  %iter_next46061074610748 = phi double [ 0.000000e+00, %for552_yield.lr.ph ], [ %iter_next4606, %print_after4659 ]
  %iter_next4606 = fadd double %iter_next46061074610748, 1.000000e+00
  %list_iter_index4617 = fptoui double %iter_next46061074610748 to i32
  %list_value_base_slot_base4619 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4620 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4619, i64 %82
  %list_value_base4621 = load ptr, ptr %list_value_base_slot4620, align 8
  %84 = sext i32 %list_iter_index4617 to i64
  %list_value_ptr4622 = getelementptr inbounds double, ptr %list_value_base4621, i64 %84
  %list_tag_base_slot_base4623 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4624 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4623, i64 %82
  %list_tag_base4625 = load ptr, ptr %list_tag_base_slot4624, align 8
  %list_tag_ptr4626 = getelementptr inbounds i32, ptr %list_tag_base4625, i64 %84
  %list_value4627 = load double, ptr %list_value_ptr4622, align 8
  %list_tag4628 = load i32, ptr %list_tag_ptr4626, align 4
  switch i32 %list_tag4628, label %print_number4658 [
    i32 1, label %print_bool4653
    i32 5, label %print_list4655
    i32 7, label %print_tuple4656
    i32 6, label %print_dict4657
    i32 4, label %print_after4659
  ]

print_bool4653:                                   ; preds = %for552_yield
  %bool_true4669 = fcmp ueq double %list_value4627, 0.000000e+00
  br i1 %bool_true4669, label %print_false4671, label %print_true4670

print_list4655:                                   ; preds = %for552_yield
  %putchar10565 = tail call i32 @putchar(i32 91)
  %list_len_id4677 = fptoui double %list_value4627 to i32
  %list_length_ptr_base4678 = load ptr, ptr @pyib_list_lengths, align 8
  %85 = sext i32 %list_len_id4677 to i64
  %list_length_ptr4679 = getelementptr inbounds i32, ptr %list_length_ptr_base4678, i64 %85
  %list_len4680 = load i32, ptr %list_length_ptr4679, align 4
  %print_list_keep_going468610744.not = icmp eq i32 %list_len4680, 0
  br i1 %print_list_keep_going468610744.not, label %print_list_after4684, label %print_list_value4690.peel

print_list_value4690.peel:                        ; preds = %print_list4655
  %list_value_base_slot_base4693.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4694.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4693.peel, i64 %85
  %list_value_base4695.peel = load ptr, ptr %list_value_base_slot4694.peel, align 8
  %list_value4701.peel = load double, ptr %list_value_base4695.peel, align 8
  %print_inline_number_call4703.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4701.peel)
  %print_list_keep_going4686.peel.not = icmp eq i32 %list_len4680, 1
  br i1 %print_list_keep_going4686.peel.not, label %print_list_after4684, label %print_list_body4683

print_tuple4656:                                  ; preds = %for552_yield
  %putchar10561 = tail call i32 @putchar(i32 40)
  %list_len_id4708 = fptoui double %list_value4627 to i32
  %list_length_ptr_base4709 = load ptr, ptr @pyib_list_lengths, align 8
  %86 = sext i32 %list_len_id4708 to i64
  %list_length_ptr4710 = getelementptr inbounds i32, ptr %list_length_ptr_base4709, i64 %86
  %list_len4711 = load i32, ptr %list_length_ptr4710, align 4
  %cond10879 = icmp eq i32 %list_len4711, 0
  br i1 %cond10879, label %print_tuple_close4738, label %print_list_value4721.peel

print_list_value4721.peel:                        ; preds = %print_tuple4656
  %list_value_base_slot_base4724.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4725.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4724.peel, i64 %86
  %list_value_base4726.peel = load ptr, ptr %list_value_base_slot4725.peel, align 8
  %list_value4732.peel = load double, ptr %list_value_base4726.peel, align 8
  %print_inline_number_call4734.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4732.peel)
  %cond10880 = icmp eq i32 %list_len4711, 1
  br i1 %cond10880, label %print_tuple_single_comma4737, label %print_list_body4714

print_dict4657:                                   ; preds = %for552_yield
  %putchar10560 = tail call i32 @putchar(i32 123)
  unreachable

print_number4658:                                 ; preds = %for552_yield
  %print_number_call4785 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value4627)
  br label %print_after4659

print_after4659:                                  ; preds = %for552_yield, %print_number4658, %print_tuple_close4738, %print_list_after4684, %print_false4671, %print_true4670
  %iter_has_next4605 = fcmp olt double %iter_next4606, %list_iter_len_f644588
  br i1 %iter_has_next4605, label %for552_yield, label %b576

print_true4670:                                   ; preds = %print_bool4653
  %puts10569 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after4659

print_false4671:                                  ; preds = %print_bool4653
  %puts10568 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after4659

print_list_body4683:                              ; preds = %print_list_value4690.peel, %print_list_body4683
  %storemerge1056610745 = phi i32 [ %print_list_next4705, %print_list_body4683 ], [ 1, %print_list_value4690.peel ]
  %print_list_comma_call4691 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base4693 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4694 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4693, i64 %85
  %list_value_base4695 = load ptr, ptr %list_value_base_slot4694, align 8
  %87 = sext i32 %storemerge1056610745 to i64
  %list_value_ptr4696 = getelementptr inbounds double, ptr %list_value_base4695, i64 %87
  %list_value4701 = load double, ptr %list_value_ptr4696, align 8
  %print_inline_number_call4703 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4701)
  %print_list_next4705 = add nuw i32 %storemerge1056610745, 1
  %print_list_keep_going4686 = icmp ult i32 %print_list_next4705, %list_len4680
  br i1 %print_list_keep_going4686, label %print_list_body4683, label %print_list_after4684, !llvm.loop !15

print_list_after4684:                             ; preds = %print_list_body4683, %print_list_value4690.peel, %print_list4655
  %puts10567 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after4659

print_list_body4714:                              ; preds = %print_list_value4721.peel, %print_list_body4714
  %storemerge1056210743 = phi i32 [ %print_list_next4736, %print_list_body4714 ], [ 1, %print_list_value4721.peel ]
  %print_list_comma_call4722 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base4724 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4725 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4724, i64 %86
  %list_value_base4726 = load ptr, ptr %list_value_base_slot4725, align 8
  %88 = sext i32 %storemerge1056210743 to i64
  %list_value_ptr4727 = getelementptr inbounds double, ptr %list_value_base4726, i64 %88
  %list_value4732 = load double, ptr %list_value_ptr4727, align 8
  %print_inline_number_call4734 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4732)
  %print_list_next4736 = add nuw i32 %storemerge1056210743, 1
  %print_list_keep_going4717 = icmp ult i32 %print_list_next4736, %list_len4711
  br i1 %print_list_keep_going4717, label %print_list_body4714, label %print_tuple_close4738, !llvm.loop !16

print_tuple_single_comma4737:                     ; preds = %print_list_value4721.peel
  %putchar10563 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4738

print_tuple_close4738:                            ; preds = %print_list_body4714, %print_tuple4656, %print_tuple_single_comma4737
  %puts10564 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after4659

list_table_grow4891:                              ; preds = %b576
  %list_table_is_empty4893 = icmp eq i32 %list_table_capacity4889, 0
  %list_table_doubled4894 = shl i32 %list_table_capacity4889, 1
  %list_table_new_capacity4895 = select i1 %list_table_is_empty4893, i32 256, i32 %list_table_doubled4894
  %list_table_ptr_bytes4896 = shl i32 %list_table_new_capacity4895, 3
  %list_table_i32_bytes4897 = shl i32 %list_table_new_capacity4895, 2
  %list_table_old4898 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4899 = tail call ptr @realloc(ptr %list_table_old4898, i32 %list_table_ptr_bytes4896)
  store ptr %list_table_new4899, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4900 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4901 = tail call ptr @realloc(ptr %list_table_old4900, i32 %list_table_ptr_bytes4896)
  store ptr %list_table_new4901, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4902 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4903 = tail call ptr @realloc(ptr %list_table_old4902, i32 %list_table_i32_bytes4897)
  store ptr %list_table_new4903, ptr @pyib_list_lengths, align 8
  %list_table_old4904 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4905 = tail call ptr @realloc(ptr %list_table_old4904, i32 %list_table_i32_bytes4897)
  store ptr %list_table_new4905, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4895, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4892

list_table_grow_after4892:                        ; preds = %list_table_grow4891, %b576
  %list_length_ptr_base4906 = load ptr, ptr @pyib_list_lengths, align 8
  %89 = sext i32 %list_id4887 to i64
  %list_length_ptr4907 = getelementptr inbounds i32, ptr %list_length_ptr_base4906, i64 %89
  store i32 0, ptr %list_length_ptr4907, align 4
  %list_capacity_ptr_base4908 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4909 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4908, i64 %89
  store i32 8, ptr %list_capacity_ptr4909, align 4
  %list_values_alloc4910 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4911 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4912 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4913 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4912, i64 %89
  %list_tag_base_slot_base4914 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4915 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4914, i64 %89
  store ptr %list_values_alloc4910, ptr %list_value_base_slot4913, align 8
  store ptr %list_tags_alloc4911, ptr %list_tag_base_slot4915, align 8
  br label %slice_loop_body4920

slice_loop_body4920:                              ; preds = %list_table_grow_after4892, %list_grow_after4947
  %storemerge1045410750 = phi i32 [ 6, %list_table_grow_after4892 ], [ %slice_next4972, %list_grow_after4947 ]
  %list_value_base_slot_base4927 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4928 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4927, i64 %15
  %list_value_base4929 = load ptr, ptr %list_value_base_slot4928, align 8
  %90 = sext i32 %storemerge1045410750 to i64
  %list_value_ptr4930 = getelementptr inbounds double, ptr %list_value_base4929, i64 %90
  %list_tag_base_slot_base4931 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4932 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4931, i64 %15
  %list_tag_base4933 = load ptr, ptr %list_tag_base_slot4932, align 8
  %list_tag_ptr4934 = getelementptr inbounds i32, ptr %list_tag_base4933, i64 %90
  %list_value4935 = load double, ptr %list_value_ptr4930, align 8
  %list_tag4936 = load i32, ptr %list_tag_ptr4934, align 4
  %list_length_ptr_base4938 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4939 = getelementptr inbounds i32, ptr %list_length_ptr_base4938, i64 %89
  %list_len4940 = load i32, ptr %list_length_ptr4939, align 4
  %list_capacity_ptr_base4942 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4943 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4942, i64 %89
  %list_capacity4944 = load i32, ptr %list_capacity_ptr4943, align 4
  %list_needs_growth4945.not = icmp ult i32 %list_len4940, %list_capacity4944
  br i1 %list_needs_growth4945.not, label %list_grow_after4947, label %list_grow4946

slice_loop_after4921:                             ; preds = %list_grow_after4947
  %list_length_ptr_base4996 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4997 = getelementptr inbounds i32, ptr %list_length_ptr_base4996, i64 %89
  %list_len4998 = load i32, ptr %list_length_ptr4997, align 4
  %len_f644999 = uitofp i32 %list_len4998 to double
  %print_number_call5142 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f644999)
  %list_length_ptr_base5166 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5167 = getelementptr inbounds i32, ptr %list_length_ptr_base5166, i64 %89
  %list_len5168 = load i32, ptr %list_length_ptr5167, align 4
  %list_iter_len_f645169 = uitofp i32 %list_len5168 to double
  %iter_has_next518610756.not = icmp eq i32 %list_len5168, 0
  br i1 %iter_has_next518610756.not, label %b650, label %for626_yield.lr.ph

for626_yield.lr.ph:                               ; preds = %slice_loop_after4921
  %91 = sext i32 %list_id4887 to i64
  br label %for626_yield

list_grow4946:                                    ; preds = %slice_loop_body4920
  %list_capacity_doubled4948 = shl i32 %list_capacity4944, 1
  %list_required_capacity4949 = add i32 %list_len4940, 1
  %list_new_capacity4951 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4948, i32 %list_required_capacity4949)
  %list_value_bytes4952 = shl i32 %list_new_capacity4951, 3
  %list_tag_bytes4953 = shl i32 %list_new_capacity4951, 2
  %list_value_base_slot4955 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4927, i64 %89
  %list_tag_base_slot4957 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4931, i64 %89
  %old_list_values4958 = load ptr, ptr %list_value_base_slot4955, align 8
  %old_list_tags4959 = load ptr, ptr %list_tag_base_slot4957, align 8
  %new_list_values4960 = tail call ptr @realloc(ptr %old_list_values4958, i32 %list_value_bytes4952)
  %new_list_tags4961 = tail call ptr @realloc(ptr %old_list_tags4959, i32 %list_tag_bytes4953)
  store ptr %new_list_values4960, ptr %list_value_base_slot4955, align 8
  store ptr %new_list_tags4961, ptr %list_tag_base_slot4957, align 8
  store i32 %list_new_capacity4951, ptr %list_capacity_ptr4943, align 4
  br label %list_grow_after4947

list_grow_after4947:                              ; preds = %list_grow4946, %slice_loop_body4920
  %list_value_base_slot_base4963 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4964 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4963, i64 %89
  %list_value_base4965 = load ptr, ptr %list_value_base_slot4964, align 8
  %92 = sext i32 %list_len4940 to i64
  %list_value_ptr4966 = getelementptr inbounds double, ptr %list_value_base4965, i64 %92
  %list_tag_base_slot_base4967 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4968 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4967, i64 %89
  %list_tag_base4969 = load ptr, ptr %list_tag_base_slot4968, align 8
  %list_tag_ptr4970 = getelementptr inbounds i32, ptr %list_tag_base4969, i64 %92
  store double %list_value4935, ptr %list_value_ptr4966, align 8
  store i32 %list_tag4936, ptr %list_tag_ptr4970, align 4
  %list_len_inc4971 = add i32 %list_len4940, 1
  store i32 %list_len_inc4971, ptr %list_length_ptr4939, align 4
  %slice_next4972 = add nsw i32 %storemerge1045410750, -1
  %slice_in_range_neg4924 = icmp sgt i32 %slice_next4972, %clamped_end_hi4886
  br i1 %slice_in_range_neg4924, label %slice_loop_body4920, label %slice_loop_after4921

for626_yield:                                     ; preds = %for626_yield.lr.ph, %print_after5240
  %iter_next51871075510757 = phi double [ 0.000000e+00, %for626_yield.lr.ph ], [ %iter_next5187, %print_after5240 ]
  %iter_next5187 = fadd double %iter_next51871075510757, 1.000000e+00
  %list_iter_index5198 = fptoui double %iter_next51871075510757 to i32
  %list_value_base_slot_base5200 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5201 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5200, i64 %91
  %list_value_base5202 = load ptr, ptr %list_value_base_slot5201, align 8
  %93 = sext i32 %list_iter_index5198 to i64
  %list_value_ptr5203 = getelementptr inbounds double, ptr %list_value_base5202, i64 %93
  %list_tag_base_slot_base5204 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5205 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5204, i64 %91
  %list_tag_base5206 = load ptr, ptr %list_tag_base_slot5205, align 8
  %list_tag_ptr5207 = getelementptr inbounds i32, ptr %list_tag_base5206, i64 %93
  %list_value5208 = load double, ptr %list_value_ptr5203, align 8
  %list_tag5209 = load i32, ptr %list_tag_ptr5207, align 4
  switch i32 %list_tag5209, label %print_number5239 [
    i32 1, label %print_bool5234
    i32 5, label %print_list5236
    i32 7, label %print_tuple5237
    i32 6, label %print_dict5238
    i32 4, label %print_after5240
  ]

print_bool5234:                                   ; preds = %for626_yield
  %bool_true5250 = fcmp ueq double %list_value5208, 0.000000e+00
  br i1 %bool_true5250, label %print_false5252, label %print_true5251

print_list5236:                                   ; preds = %for626_yield
  %putchar10553 = tail call i32 @putchar(i32 91)
  %list_len_id5258 = fptoui double %list_value5208 to i32
  %list_length_ptr_base5259 = load ptr, ptr @pyib_list_lengths, align 8
  %94 = sext i32 %list_len_id5258 to i64
  %list_length_ptr5260 = getelementptr inbounds i32, ptr %list_length_ptr_base5259, i64 %94
  %list_len5261 = load i32, ptr %list_length_ptr5260, align 4
  %print_list_keep_going526710753.not = icmp eq i32 %list_len5261, 0
  br i1 %print_list_keep_going526710753.not, label %print_list_after5265, label %print_list_value5271.peel

print_list_value5271.peel:                        ; preds = %print_list5236
  %list_value_base_slot_base5274.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5275.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5274.peel, i64 %94
  %list_value_base5276.peel = load ptr, ptr %list_value_base_slot5275.peel, align 8
  %list_value5282.peel = load double, ptr %list_value_base5276.peel, align 8
  %print_inline_number_call5284.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5282.peel)
  %print_list_keep_going5267.peel.not = icmp eq i32 %list_len5261, 1
  br i1 %print_list_keep_going5267.peel.not, label %print_list_after5265, label %print_list_body5264

print_tuple5237:                                  ; preds = %for626_yield
  %putchar10549 = tail call i32 @putchar(i32 40)
  %list_len_id5289 = fptoui double %list_value5208 to i32
  %list_length_ptr_base5290 = load ptr, ptr @pyib_list_lengths, align 8
  %95 = sext i32 %list_len_id5289 to i64
  %list_length_ptr5291 = getelementptr inbounds i32, ptr %list_length_ptr_base5290, i64 %95
  %list_len5292 = load i32, ptr %list_length_ptr5291, align 4
  %cond10881 = icmp eq i32 %list_len5292, 0
  br i1 %cond10881, label %print_tuple_close5319, label %print_list_value5302.peel

print_list_value5302.peel:                        ; preds = %print_tuple5237
  %list_value_base_slot_base5305.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5306.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5305.peel, i64 %95
  %list_value_base5307.peel = load ptr, ptr %list_value_base_slot5306.peel, align 8
  %list_value5313.peel = load double, ptr %list_value_base5307.peel, align 8
  %print_inline_number_call5315.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5313.peel)
  %cond10882 = icmp eq i32 %list_len5292, 1
  br i1 %cond10882, label %print_tuple_single_comma5318, label %print_list_body5295

print_dict5238:                                   ; preds = %for626_yield
  %putchar10548 = tail call i32 @putchar(i32 123)
  unreachable

print_number5239:                                 ; preds = %for626_yield
  %print_number_call5366 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value5208)
  br label %print_after5240

print_after5240:                                  ; preds = %for626_yield, %print_number5239, %print_tuple_close5319, %print_list_after5265, %print_false5252, %print_true5251
  %iter_has_next5186 = fcmp olt double %iter_next5187, %list_iter_len_f645169
  br i1 %iter_has_next5186, label %for626_yield, label %b650

print_true5251:                                   ; preds = %print_bool5234
  %puts10557 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after5240

print_false5252:                                  ; preds = %print_bool5234
  %puts10556 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after5240

print_list_body5264:                              ; preds = %print_list_value5271.peel, %print_list_body5264
  %storemerge1055410754 = phi i32 [ %print_list_next5286, %print_list_body5264 ], [ 1, %print_list_value5271.peel ]
  %print_list_comma_call5272 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base5274 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5275 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5274, i64 %94
  %list_value_base5276 = load ptr, ptr %list_value_base_slot5275, align 8
  %96 = sext i32 %storemerge1055410754 to i64
  %list_value_ptr5277 = getelementptr inbounds double, ptr %list_value_base5276, i64 %96
  %list_value5282 = load double, ptr %list_value_ptr5277, align 8
  %print_inline_number_call5284 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5282)
  %print_list_next5286 = add nuw i32 %storemerge1055410754, 1
  %print_list_keep_going5267 = icmp ult i32 %print_list_next5286, %list_len5261
  br i1 %print_list_keep_going5267, label %print_list_body5264, label %print_list_after5265, !llvm.loop !17

print_list_after5265:                             ; preds = %print_list_body5264, %print_list_value5271.peel, %print_list5236
  %puts10555 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after5240

print_list_body5295:                              ; preds = %print_list_value5302.peel, %print_list_body5295
  %storemerge1055010752 = phi i32 [ %print_list_next5317, %print_list_body5295 ], [ 1, %print_list_value5302.peel ]
  %print_list_comma_call5303 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base5305 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5306 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5305, i64 %95
  %list_value_base5307 = load ptr, ptr %list_value_base_slot5306, align 8
  %97 = sext i32 %storemerge1055010752 to i64
  %list_value_ptr5308 = getelementptr inbounds double, ptr %list_value_base5307, i64 %97
  %list_value5313 = load double, ptr %list_value_ptr5308, align 8
  %print_inline_number_call5315 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5313)
  %print_list_next5317 = add nuw i32 %storemerge1055010752, 1
  %print_list_keep_going5298 = icmp ult i32 %print_list_next5317, %list_len5292
  br i1 %print_list_keep_going5298, label %print_list_body5295, label %print_tuple_close5319, !llvm.loop !18

print_tuple_single_comma5318:                     ; preds = %print_list_value5302.peel
  %putchar10551 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close5319

print_tuple_close5319:                            ; preds = %print_list_body5295, %print_tuple5237, %print_tuple_single_comma5318
  %puts10552 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after5240

list_table_grow5472:                              ; preds = %b650
  %list_table_is_empty5474 = icmp eq i32 %list_table_capacity5470, 0
  %list_table_doubled5475 = shl i32 %list_table_capacity5470, 1
  %list_table_new_capacity5476 = select i1 %list_table_is_empty5474, i32 256, i32 %list_table_doubled5475
  %list_table_ptr_bytes5477 = shl i32 %list_table_new_capacity5476, 3
  %list_table_i32_bytes5478 = shl i32 %list_table_new_capacity5476, 2
  %list_table_old5479 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new5480 = tail call ptr @realloc(ptr %list_table_old5479, i32 %list_table_ptr_bytes5477)
  store ptr %list_table_new5480, ptr @pyib_list_value_ptrs, align 8
  %list_table_old5481 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new5482 = tail call ptr @realloc(ptr %list_table_old5481, i32 %list_table_ptr_bytes5477)
  store ptr %list_table_new5482, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old5483 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new5484 = tail call ptr @realloc(ptr %list_table_old5483, i32 %list_table_i32_bytes5478)
  store ptr %list_table_new5484, ptr @pyib_list_lengths, align 8
  %list_table_old5485 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new5486 = tail call ptr @realloc(ptr %list_table_old5485, i32 %list_table_i32_bytes5478)
  store ptr %list_table_new5486, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity5476, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after5473

list_table_grow_after5473:                        ; preds = %list_table_grow5472, %b650
  %list_length_ptr_base5487 = load ptr, ptr @pyib_list_lengths, align 8
  %98 = sext i32 %list_id5468 to i64
  %list_length_ptr5488 = getelementptr inbounds i32, ptr %list_length_ptr_base5487, i64 %98
  store i32 0, ptr %list_length_ptr5488, align 4
  %list_capacity_ptr_base5489 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5490 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5489, i64 %98
  store i32 8, ptr %list_capacity_ptr5490, align 4
  %list_values_alloc5491 = tail call ptr @malloc(i32 64)
  %list_tags_alloc5492 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base5493 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5494 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5493, i64 %98
  %list_tag_base_slot_base5495 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5496 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5495, i64 %98
  store ptr %list_values_alloc5491, ptr %list_value_base_slot5494, align 8
  store ptr %list_tags_alloc5492, ptr %list_tag_base_slot5496, align 8
  %slice_in_range_neg550510759 = icmp sgt i32 %clamped_start5452, %clamped_end_hi5467
  br i1 %slice_in_range_neg550510759, label %slice_loop_body5501, label %slice_loop_after5502

slice_loop_body5501:                              ; preds = %list_table_grow_after5473, %list_grow_after5528
  %storemerge1045510760 = phi i32 [ %slice_next5553, %list_grow_after5528 ], [ %clamped_start5452, %list_table_grow_after5473 ]
  %list_value_base_slot_base5508 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5509 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5508, i64 %15
  %list_value_base5510 = load ptr, ptr %list_value_base_slot5509, align 8
  %99 = sext i32 %storemerge1045510760 to i64
  %list_value_ptr5511 = getelementptr inbounds double, ptr %list_value_base5510, i64 %99
  %list_tag_base_slot_base5512 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5513 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5512, i64 %15
  %list_tag_base5514 = load ptr, ptr %list_tag_base_slot5513, align 8
  %list_tag_ptr5515 = getelementptr inbounds i32, ptr %list_tag_base5514, i64 %99
  %list_value5516 = load double, ptr %list_value_ptr5511, align 8
  %list_tag5517 = load i32, ptr %list_tag_ptr5515, align 4
  %list_length_ptr_base5519 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5520 = getelementptr inbounds i32, ptr %list_length_ptr_base5519, i64 %98
  %list_len5521 = load i32, ptr %list_length_ptr5520, align 4
  %list_capacity_ptr_base5523 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr5524 = getelementptr inbounds i32, ptr %list_capacity_ptr_base5523, i64 %98
  %list_capacity5525 = load i32, ptr %list_capacity_ptr5524, align 4
  %list_needs_growth5526.not = icmp ult i32 %list_len5521, %list_capacity5525
  br i1 %list_needs_growth5526.not, label %list_grow_after5528, label %list_grow5527

slice_loop_after5502:                             ; preds = %list_grow_after5528, %list_table_grow_after5473
  %list_length_ptr_base5577 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5578 = getelementptr inbounds i32, ptr %list_length_ptr_base5577, i64 %98
  %list_len5579 = load i32, ptr %list_length_ptr5578, align 4
  %len_f645580 = uitofp i32 %list_len5579 to double
  %print_number_call5723 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f645580)
  %list_length_ptr_base5747 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr5748 = getelementptr inbounds i32, ptr %list_length_ptr_base5747, i64 %98
  %list_len5749 = load i32, ptr %list_length_ptr5748, align 4
  %list_iter_len_f645750 = uitofp i32 %list_len5749 to double
  %iter_has_next576710766.not = icmp eq i32 %list_len5749, 0
  br i1 %iter_has_next576710766.not, label %b724, label %for700_yield.lr.ph

for700_yield.lr.ph:                               ; preds = %slice_loop_after5502
  %100 = sext i32 %list_id5468 to i64
  br label %for700_yield

list_grow5527:                                    ; preds = %slice_loop_body5501
  %list_capacity_doubled5529 = shl i32 %list_capacity5525, 1
  %list_required_capacity5530 = add i32 %list_len5521, 1
  %list_new_capacity5532 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled5529, i32 %list_required_capacity5530)
  %list_value_bytes5533 = shl i32 %list_new_capacity5532, 3
  %list_tag_bytes5534 = shl i32 %list_new_capacity5532, 2
  %list_value_base_slot5536 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5508, i64 %98
  %list_tag_base_slot5538 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5512, i64 %98
  %old_list_values5539 = load ptr, ptr %list_value_base_slot5536, align 8
  %old_list_tags5540 = load ptr, ptr %list_tag_base_slot5538, align 8
  %new_list_values5541 = tail call ptr @realloc(ptr %old_list_values5539, i32 %list_value_bytes5533)
  %new_list_tags5542 = tail call ptr @realloc(ptr %old_list_tags5540, i32 %list_tag_bytes5534)
  store ptr %new_list_values5541, ptr %list_value_base_slot5536, align 8
  store ptr %new_list_tags5542, ptr %list_tag_base_slot5538, align 8
  store i32 %list_new_capacity5532, ptr %list_capacity_ptr5524, align 4
  br label %list_grow_after5528

list_grow_after5528:                              ; preds = %list_grow5527, %slice_loop_body5501
  %list_value_base_slot_base5544 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5545 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5544, i64 %98
  %list_value_base5546 = load ptr, ptr %list_value_base_slot5545, align 8
  %101 = sext i32 %list_len5521 to i64
  %list_value_ptr5547 = getelementptr inbounds double, ptr %list_value_base5546, i64 %101
  %list_tag_base_slot_base5548 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5549 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5548, i64 %98
  %list_tag_base5550 = load ptr, ptr %list_tag_base_slot5549, align 8
  %list_tag_ptr5551 = getelementptr inbounds i32, ptr %list_tag_base5550, i64 %101
  store double %list_value5516, ptr %list_value_ptr5547, align 8
  store i32 %list_tag5517, ptr %list_tag_ptr5551, align 4
  %list_len_inc5552 = add i32 %list_len5521, 1
  store i32 %list_len_inc5552, ptr %list_length_ptr5520, align 4
  %slice_next5553 = add nsw i32 %storemerge1045510760, -1
  %slice_in_range_neg5505 = icmp sgt i32 %slice_next5553, %clamped_end_hi5467
  br i1 %slice_in_range_neg5505, label %slice_loop_body5501, label %slice_loop_after5502

for700_yield:                                     ; preds = %for700_yield.lr.ph, %print_after5821
  %iter_next57681076510767 = phi double [ 0.000000e+00, %for700_yield.lr.ph ], [ %iter_next5768, %print_after5821 ]
  %iter_next5768 = fadd double %iter_next57681076510767, 1.000000e+00
  %list_iter_index5779 = fptoui double %iter_next57681076510767 to i32
  %list_value_base_slot_base5781 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5782 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5781, i64 %100
  %list_value_base5783 = load ptr, ptr %list_value_base_slot5782, align 8
  %102 = sext i32 %list_iter_index5779 to i64
  %list_value_ptr5784 = getelementptr inbounds double, ptr %list_value_base5783, i64 %102
  %list_tag_base_slot_base5785 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot5786 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base5785, i64 %100
  %list_tag_base5787 = load ptr, ptr %list_tag_base_slot5786, align 8
  %list_tag_ptr5788 = getelementptr inbounds i32, ptr %list_tag_base5787, i64 %102
  %list_value5789 = load double, ptr %list_value_ptr5784, align 8
  %list_tag5790 = load i32, ptr %list_tag_ptr5788, align 4
  switch i32 %list_tag5790, label %print_number5820 [
    i32 1, label %print_bool5815
    i32 5, label %print_list5817
    i32 7, label %print_tuple5818
    i32 6, label %print_dict5819
    i32 4, label %print_after5821
  ]

print_bool5815:                                   ; preds = %for700_yield
  %bool_true5831 = fcmp ueq double %list_value5789, 0.000000e+00
  br i1 %bool_true5831, label %print_false5833, label %print_true5832

print_list5817:                                   ; preds = %for700_yield
  %putchar10541 = tail call i32 @putchar(i32 91)
  %list_len_id5839 = fptoui double %list_value5789 to i32
  %list_length_ptr_base5840 = load ptr, ptr @pyib_list_lengths, align 8
  %103 = sext i32 %list_len_id5839 to i64
  %list_length_ptr5841 = getelementptr inbounds i32, ptr %list_length_ptr_base5840, i64 %103
  %list_len5842 = load i32, ptr %list_length_ptr5841, align 4
  %print_list_keep_going584810763.not = icmp eq i32 %list_len5842, 0
  br i1 %print_list_keep_going584810763.not, label %print_list_after5846, label %print_list_value5852.peel

print_list_value5852.peel:                        ; preds = %print_list5817
  %list_value_base_slot_base5855.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5856.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5855.peel, i64 %103
  %list_value_base5857.peel = load ptr, ptr %list_value_base_slot5856.peel, align 8
  %list_value5863.peel = load double, ptr %list_value_base5857.peel, align 8
  %print_inline_number_call5865.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5863.peel)
  %print_list_keep_going5848.peel.not = icmp eq i32 %list_len5842, 1
  br i1 %print_list_keep_going5848.peel.not, label %print_list_after5846, label %print_list_body5845

print_tuple5818:                                  ; preds = %for700_yield
  %putchar10537 = tail call i32 @putchar(i32 40)
  %list_len_id5870 = fptoui double %list_value5789 to i32
  %list_length_ptr_base5871 = load ptr, ptr @pyib_list_lengths, align 8
  %104 = sext i32 %list_len_id5870 to i64
  %list_length_ptr5872 = getelementptr inbounds i32, ptr %list_length_ptr_base5871, i64 %104
  %list_len5873 = load i32, ptr %list_length_ptr5872, align 4
  %cond10883 = icmp eq i32 %list_len5873, 0
  br i1 %cond10883, label %print_tuple_close5900, label %print_list_value5883.peel

print_list_value5883.peel:                        ; preds = %print_tuple5818
  %list_value_base_slot_base5886.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5887.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5886.peel, i64 %104
  %list_value_base5888.peel = load ptr, ptr %list_value_base_slot5887.peel, align 8
  %list_value5894.peel = load double, ptr %list_value_base5888.peel, align 8
  %print_inline_number_call5896.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5894.peel)
  %cond10884 = icmp eq i32 %list_len5873, 1
  br i1 %cond10884, label %print_tuple_single_comma5899, label %print_list_body5876

print_dict5819:                                   ; preds = %for700_yield
  %putchar10536 = tail call i32 @putchar(i32 123)
  unreachable

print_number5820:                                 ; preds = %for700_yield
  %print_number_call5947 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value5789)
  br label %print_after5821

print_after5821:                                  ; preds = %for700_yield, %print_number5820, %print_tuple_close5900, %print_list_after5846, %print_false5833, %print_true5832
  %iter_has_next5767 = fcmp olt double %iter_next5768, %list_iter_len_f645750
  br i1 %iter_has_next5767, label %for700_yield, label %b724

print_true5832:                                   ; preds = %print_bool5815
  %puts10545 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after5821

print_false5833:                                  ; preds = %print_bool5815
  %puts10544 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after5821

print_list_body5845:                              ; preds = %print_list_value5852.peel, %print_list_body5845
  %storemerge1054210764 = phi i32 [ %print_list_next5867, %print_list_body5845 ], [ 1, %print_list_value5852.peel ]
  %print_list_comma_call5853 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base5855 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5856 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5855, i64 %103
  %list_value_base5857 = load ptr, ptr %list_value_base_slot5856, align 8
  %105 = sext i32 %storemerge1054210764 to i64
  %list_value_ptr5858 = getelementptr inbounds double, ptr %list_value_base5857, i64 %105
  %list_value5863 = load double, ptr %list_value_ptr5858, align 8
  %print_inline_number_call5865 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5863)
  %print_list_next5867 = add nuw i32 %storemerge1054210764, 1
  %print_list_keep_going5848 = icmp ult i32 %print_list_next5867, %list_len5842
  br i1 %print_list_keep_going5848, label %print_list_body5845, label %print_list_after5846, !llvm.loop !19

print_list_after5846:                             ; preds = %print_list_body5845, %print_list_value5852.peel, %print_list5817
  %puts10543 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after5821

print_list_body5876:                              ; preds = %print_list_value5883.peel, %print_list_body5876
  %storemerge1053810762 = phi i32 [ %print_list_next5898, %print_list_body5876 ], [ 1, %print_list_value5883.peel ]
  %print_list_comma_call5884 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base5886 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5887 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5886, i64 %104
  %list_value_base5888 = load ptr, ptr %list_value_base_slot5887, align 8
  %106 = sext i32 %storemerge1053810762 to i64
  %list_value_ptr5889 = getelementptr inbounds double, ptr %list_value_base5888, i64 %106
  %list_value5894 = load double, ptr %list_value_ptr5889, align 8
  %print_inline_number_call5896 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5894)
  %print_list_next5898 = add nuw i32 %storemerge1053810762, 1
  %print_list_keep_going5879 = icmp ult i32 %print_list_next5898, %list_len5873
  br i1 %print_list_keep_going5879, label %print_list_body5876, label %print_tuple_close5900, !llvm.loop !20

print_tuple_single_comma5899:                     ; preds = %print_list_value5883.peel
  %putchar10539 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close5900

print_tuple_close5900:                            ; preds = %print_list_body5876, %print_tuple5818, %print_tuple_single_comma5899
  %puts10540 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after5821

list_table_grow6020:                              ; preds = %b724
  %list_table_is_empty6022 = icmp eq i32 %list_table_capacity6018, 0
  %list_table_doubled6023 = shl i32 %list_table_capacity6018, 1
  %list_table_new_capacity6024 = select i1 %list_table_is_empty6022, i32 256, i32 %list_table_doubled6023
  %list_table_ptr_bytes6025 = shl i32 %list_table_new_capacity6024, 3
  %list_table_i32_bytes6026 = shl i32 %list_table_new_capacity6024, 2
  %list_table_old6027 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new6028 = tail call ptr @realloc(ptr %list_table_old6027, i32 %list_table_ptr_bytes6025)
  store ptr %list_table_new6028, ptr @pyib_list_value_ptrs, align 8
  %list_table_old6029 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new6030 = tail call ptr @realloc(ptr %list_table_old6029, i32 %list_table_ptr_bytes6025)
  store ptr %list_table_new6030, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old6031 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new6032 = tail call ptr @realloc(ptr %list_table_old6031, i32 %list_table_i32_bytes6026)
  store ptr %list_table_new6032, ptr @pyib_list_lengths, align 8
  %list_table_old6033 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6034 = tail call ptr @realloc(ptr %list_table_old6033, i32 %list_table_i32_bytes6026)
  store ptr %list_table_new6034, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity6024, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after6021

list_table_grow_after6021:                        ; preds = %list_table_grow6020, %b724
  %list_length_ptr_base6035 = load ptr, ptr @pyib_list_lengths, align 8
  %107 = sext i32 %list_id6016 to i64
  %list_length_ptr6036 = getelementptr inbounds i32, ptr %list_length_ptr_base6035, i64 %107
  store i32 0, ptr %list_length_ptr6036, align 4
  %list_capacity_ptr_base6037 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6038 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6037, i64 %107
  store i32 8, ptr %list_capacity_ptr6038, align 4
  %list_values_alloc6039 = tail call ptr @malloc(i32 64)
  %list_tags_alloc6040 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base6041 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6042 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6041, i64 %107
  %list_tag_base_slot_base6043 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6044 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6043, i64 %107
  store ptr %list_values_alloc6039, ptr %list_value_base_slot6042, align 8
  store ptr %list_tags_alloc6040, ptr %list_tag_base_slot6044, align 8
  %slice_in_range_pos605110769 = icmp slt i32 %clamped_start6003, %clamped_end_hi6015
  br i1 %slice_in_range_pos605110769, label %slice_loop_body6048, label %slice_loop_after6049

slice_loop_body6048:                              ; preds = %list_table_grow_after6021, %list_grow_after6075
  %storemerge1045610770 = phi i32 [ %slice_next6100, %list_grow_after6075 ], [ %clamped_start6003, %list_table_grow_after6021 ]
  %list_value_base_slot_base6055 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6056 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6055, i64 %15
  %list_value_base6057 = load ptr, ptr %list_value_base_slot6056, align 8
  %108 = zext nneg i32 %storemerge1045610770 to i64
  %list_value_ptr6058 = getelementptr inbounds double, ptr %list_value_base6057, i64 %108
  %list_tag_base_slot_base6059 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6060 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6059, i64 %15
  %list_tag_base6061 = load ptr, ptr %list_tag_base_slot6060, align 8
  %list_tag_ptr6062 = getelementptr inbounds i32, ptr %list_tag_base6061, i64 %108
  %list_value6063 = load double, ptr %list_value_ptr6058, align 8
  %list_tag6064 = load i32, ptr %list_tag_ptr6062, align 4
  %list_length_ptr_base6066 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6067 = getelementptr inbounds i32, ptr %list_length_ptr_base6066, i64 %107
  %list_len6068 = load i32, ptr %list_length_ptr6067, align 4
  %list_capacity_ptr_base6070 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6071 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6070, i64 %107
  %list_capacity6072 = load i32, ptr %list_capacity_ptr6071, align 4
  %list_needs_growth6073.not = icmp ult i32 %list_len6068, %list_capacity6072
  br i1 %list_needs_growth6073.not, label %list_grow_after6075, label %list_grow6074

slice_loop_after6049:                             ; preds = %list_grow_after6075, %list_table_grow_after6021
  %list_length_ptr_base6124 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6125 = getelementptr inbounds i32, ptr %list_length_ptr_base6124, i64 %107
  %list_len6126 = load i32, ptr %list_length_ptr6125, align 4
  %len_f646127 = uitofp i32 %list_len6126 to double
  %print_number_call6270 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f646127)
  %list_length_ptr_base6294 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6295 = getelementptr inbounds i32, ptr %list_length_ptr_base6294, i64 %107
  %list_len6296 = load i32, ptr %list_length_ptr6295, align 4
  %list_iter_len_f646297 = uitofp i32 %list_len6296 to double
  %iter_has_next631410776.not = icmp eq i32 %list_len6296, 0
  br i1 %iter_has_next631410776.not, label %b792, label %for768_yield.lr.ph

for768_yield.lr.ph:                               ; preds = %slice_loop_after6049
  %109 = sext i32 %list_id6016 to i64
  br label %for768_yield

list_grow6074:                                    ; preds = %slice_loop_body6048
  %list_capacity_doubled6076 = shl i32 %list_capacity6072, 1
  %list_required_capacity6077 = add i32 %list_len6068, 1
  %list_new_capacity6079 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled6076, i32 %list_required_capacity6077)
  %list_value_bytes6080 = shl i32 %list_new_capacity6079, 3
  %list_tag_bytes6081 = shl i32 %list_new_capacity6079, 2
  %list_value_base_slot6083 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6055, i64 %107
  %list_tag_base_slot6085 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6059, i64 %107
  %old_list_values6086 = load ptr, ptr %list_value_base_slot6083, align 8
  %old_list_tags6087 = load ptr, ptr %list_tag_base_slot6085, align 8
  %new_list_values6088 = tail call ptr @realloc(ptr %old_list_values6086, i32 %list_value_bytes6080)
  %new_list_tags6089 = tail call ptr @realloc(ptr %old_list_tags6087, i32 %list_tag_bytes6081)
  store ptr %new_list_values6088, ptr %list_value_base_slot6083, align 8
  store ptr %new_list_tags6089, ptr %list_tag_base_slot6085, align 8
  store i32 %list_new_capacity6079, ptr %list_capacity_ptr6071, align 4
  br label %list_grow_after6075

list_grow_after6075:                              ; preds = %list_grow6074, %slice_loop_body6048
  %list_value_base_slot_base6091 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6092 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6091, i64 %107
  %list_value_base6093 = load ptr, ptr %list_value_base_slot6092, align 8
  %110 = sext i32 %list_len6068 to i64
  %list_value_ptr6094 = getelementptr inbounds double, ptr %list_value_base6093, i64 %110
  %list_tag_base_slot_base6095 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6096 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6095, i64 %107
  %list_tag_base6097 = load ptr, ptr %list_tag_base_slot6096, align 8
  %list_tag_ptr6098 = getelementptr inbounds i32, ptr %list_tag_base6097, i64 %110
  store double %list_value6063, ptr %list_value_ptr6094, align 8
  store i32 %list_tag6064, ptr %list_tag_ptr6098, align 4
  %list_len_inc6099 = add i32 %list_len6068, 1
  store i32 %list_len_inc6099, ptr %list_length_ptr6067, align 4
  %slice_next6100 = add nuw nsw i32 %storemerge1045610770, 1
  %slice_in_range_pos6051 = icmp slt i32 %slice_next6100, %clamped_end_hi6015
  br i1 %slice_in_range_pos6051, label %slice_loop_body6048, label %slice_loop_after6049

for768_yield:                                     ; preds = %for768_yield.lr.ph, %print_after6368
  %iter_next63151077510777 = phi double [ 0.000000e+00, %for768_yield.lr.ph ], [ %iter_next6315, %print_after6368 ]
  %iter_next6315 = fadd double %iter_next63151077510777, 1.000000e+00
  %list_iter_index6326 = fptoui double %iter_next63151077510777 to i32
  %list_value_base_slot_base6328 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6329 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6328, i64 %109
  %list_value_base6330 = load ptr, ptr %list_value_base_slot6329, align 8
  %111 = sext i32 %list_iter_index6326 to i64
  %list_value_ptr6331 = getelementptr inbounds double, ptr %list_value_base6330, i64 %111
  %list_tag_base_slot_base6332 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6333 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6332, i64 %109
  %list_tag_base6334 = load ptr, ptr %list_tag_base_slot6333, align 8
  %list_tag_ptr6335 = getelementptr inbounds i32, ptr %list_tag_base6334, i64 %111
  %list_value6336 = load double, ptr %list_value_ptr6331, align 8
  %list_tag6337 = load i32, ptr %list_tag_ptr6335, align 4
  switch i32 %list_tag6337, label %print_number6367 [
    i32 1, label %print_bool6362
    i32 5, label %print_list6364
    i32 7, label %print_tuple6365
    i32 6, label %print_dict6366
    i32 4, label %print_after6368
  ]

print_bool6362:                                   ; preds = %for768_yield
  %bool_true6378 = fcmp ueq double %list_value6336, 0.000000e+00
  br i1 %bool_true6378, label %print_false6380, label %print_true6379

print_list6364:                                   ; preds = %for768_yield
  %putchar10529 = tail call i32 @putchar(i32 91)
  %list_len_id6386 = fptoui double %list_value6336 to i32
  %list_length_ptr_base6387 = load ptr, ptr @pyib_list_lengths, align 8
  %112 = sext i32 %list_len_id6386 to i64
  %list_length_ptr6388 = getelementptr inbounds i32, ptr %list_length_ptr_base6387, i64 %112
  %list_len6389 = load i32, ptr %list_length_ptr6388, align 4
  %print_list_keep_going639510773.not = icmp eq i32 %list_len6389, 0
  br i1 %print_list_keep_going639510773.not, label %print_list_after6393, label %print_list_value6399.peel

print_list_value6399.peel:                        ; preds = %print_list6364
  %list_value_base_slot_base6402.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6403.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6402.peel, i64 %112
  %list_value_base6404.peel = load ptr, ptr %list_value_base_slot6403.peel, align 8
  %list_value6410.peel = load double, ptr %list_value_base6404.peel, align 8
  %print_inline_number_call6412.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6410.peel)
  %print_list_keep_going6395.peel.not = icmp eq i32 %list_len6389, 1
  br i1 %print_list_keep_going6395.peel.not, label %print_list_after6393, label %print_list_body6392

print_tuple6365:                                  ; preds = %for768_yield
  %putchar10525 = tail call i32 @putchar(i32 40)
  %list_len_id6417 = fptoui double %list_value6336 to i32
  %list_length_ptr_base6418 = load ptr, ptr @pyib_list_lengths, align 8
  %113 = sext i32 %list_len_id6417 to i64
  %list_length_ptr6419 = getelementptr inbounds i32, ptr %list_length_ptr_base6418, i64 %113
  %list_len6420 = load i32, ptr %list_length_ptr6419, align 4
  %cond10885 = icmp eq i32 %list_len6420, 0
  br i1 %cond10885, label %print_tuple_close6447, label %print_list_value6430.peel

print_list_value6430.peel:                        ; preds = %print_tuple6365
  %list_value_base_slot_base6433.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6434.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6433.peel, i64 %113
  %list_value_base6435.peel = load ptr, ptr %list_value_base_slot6434.peel, align 8
  %list_value6441.peel = load double, ptr %list_value_base6435.peel, align 8
  %print_inline_number_call6443.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6441.peel)
  %cond10886 = icmp eq i32 %list_len6420, 1
  br i1 %cond10886, label %print_tuple_single_comma6446, label %print_list_body6423

print_dict6366:                                   ; preds = %for768_yield
  %putchar10524 = tail call i32 @putchar(i32 123)
  unreachable

print_number6367:                                 ; preds = %for768_yield
  %print_number_call6494 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value6336)
  br label %print_after6368

print_after6368:                                  ; preds = %for768_yield, %print_number6367, %print_tuple_close6447, %print_list_after6393, %print_false6380, %print_true6379
  %iter_has_next6314 = fcmp olt double %iter_next6315, %list_iter_len_f646297
  br i1 %iter_has_next6314, label %for768_yield, label %b792

print_true6379:                                   ; preds = %print_bool6362
  %puts10533 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after6368

print_false6380:                                  ; preds = %print_bool6362
  %puts10532 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after6368

print_list_body6392:                              ; preds = %print_list_value6399.peel, %print_list_body6392
  %storemerge1053010774 = phi i32 [ %print_list_next6414, %print_list_body6392 ], [ 1, %print_list_value6399.peel ]
  %print_list_comma_call6400 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base6402 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6403 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6402, i64 %112
  %list_value_base6404 = load ptr, ptr %list_value_base_slot6403, align 8
  %114 = sext i32 %storemerge1053010774 to i64
  %list_value_ptr6405 = getelementptr inbounds double, ptr %list_value_base6404, i64 %114
  %list_value6410 = load double, ptr %list_value_ptr6405, align 8
  %print_inline_number_call6412 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6410)
  %print_list_next6414 = add nuw i32 %storemerge1053010774, 1
  %print_list_keep_going6395 = icmp ult i32 %print_list_next6414, %list_len6389
  br i1 %print_list_keep_going6395, label %print_list_body6392, label %print_list_after6393, !llvm.loop !21

print_list_after6393:                             ; preds = %print_list_body6392, %print_list_value6399.peel, %print_list6364
  %puts10531 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after6368

print_list_body6423:                              ; preds = %print_list_value6430.peel, %print_list_body6423
  %storemerge1052610772 = phi i32 [ %print_list_next6445, %print_list_body6423 ], [ 1, %print_list_value6430.peel ]
  %print_list_comma_call6431 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base6433 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6434 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6433, i64 %113
  %list_value_base6435 = load ptr, ptr %list_value_base_slot6434, align 8
  %115 = sext i32 %storemerge1052610772 to i64
  %list_value_ptr6436 = getelementptr inbounds double, ptr %list_value_base6435, i64 %115
  %list_value6441 = load double, ptr %list_value_ptr6436, align 8
  %print_inline_number_call6443 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6441)
  %print_list_next6445 = add nuw i32 %storemerge1052610772, 1
  %print_list_keep_going6426 = icmp ult i32 %print_list_next6445, %list_len6420
  br i1 %print_list_keep_going6426, label %print_list_body6423, label %print_tuple_close6447, !llvm.loop !22

print_tuple_single_comma6446:                     ; preds = %print_list_value6430.peel
  %putchar10527 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close6447

print_tuple_close6447:                            ; preds = %print_list_body6423, %print_tuple6365, %print_tuple_single_comma6446
  %puts10528 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after6368

list_table_grow6567:                              ; preds = %b792
  %list_table_is_empty6569 = icmp eq i32 %list_table_capacity6565, 0
  %list_table_doubled6570 = shl i32 %list_table_capacity6565, 1
  %list_table_new_capacity6571 = select i1 %list_table_is_empty6569, i32 256, i32 %list_table_doubled6570
  %list_table_ptr_bytes6572 = shl i32 %list_table_new_capacity6571, 3
  %list_table_i32_bytes6573 = shl i32 %list_table_new_capacity6571, 2
  %list_table_old6574 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new6575 = tail call ptr @realloc(ptr %list_table_old6574, i32 %list_table_ptr_bytes6572)
  store ptr %list_table_new6575, ptr @pyib_list_value_ptrs, align 8
  %list_table_old6576 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new6577 = tail call ptr @realloc(ptr %list_table_old6576, i32 %list_table_ptr_bytes6572)
  store ptr %list_table_new6577, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old6578 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new6579 = tail call ptr @realloc(ptr %list_table_old6578, i32 %list_table_i32_bytes6573)
  store ptr %list_table_new6579, ptr @pyib_list_lengths, align 8
  %list_table_old6580 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6581 = tail call ptr @realloc(ptr %list_table_old6580, i32 %list_table_i32_bytes6573)
  store ptr %list_table_new6581, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity6571, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after6568

list_table_grow_after6568:                        ; preds = %list_table_grow6567, %b792
  %list_length_ptr_base6582 = load ptr, ptr @pyib_list_lengths, align 8
  %116 = sext i32 %list_id6563 to i64
  %list_length_ptr6583 = getelementptr inbounds i32, ptr %list_length_ptr_base6582, i64 %116
  store i32 0, ptr %list_length_ptr6583, align 4
  %list_capacity_ptr_base6584 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6585 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6584, i64 %116
  store i32 8, ptr %list_capacity_ptr6585, align 4
  %list_values_alloc6586 = tail call ptr @malloc(i32 64)
  %list_tags_alloc6587 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base6588 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6589 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6588, i64 %116
  %list_tag_base_slot_base6590 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6591 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6590, i64 %116
  store ptr %list_values_alloc6586, ptr %list_value_base_slot6589, align 8
  store ptr %list_tags_alloc6587, ptr %list_tag_base_slot6591, align 8
  %slice_in_range_pos659810779 = icmp slt i32 %clamped_start6550, %list_len6540
  br i1 %slice_in_range_pos659810779, label %slice_loop_body6595, label %slice_loop_after6596

slice_loop_body6595:                              ; preds = %list_table_grow_after6568, %list_grow_after6622
  %storemerge1045710780 = phi i32 [ %slice_next6647, %list_grow_after6622 ], [ %clamped_start6550, %list_table_grow_after6568 ]
  %list_value_base_slot_base6602 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6603 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6602, i64 %15
  %list_value_base6604 = load ptr, ptr %list_value_base_slot6603, align 8
  %117 = zext nneg i32 %storemerge1045710780 to i64
  %list_value_ptr6605 = getelementptr inbounds double, ptr %list_value_base6604, i64 %117
  %list_tag_base_slot_base6606 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6607 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6606, i64 %15
  %list_tag_base6608 = load ptr, ptr %list_tag_base_slot6607, align 8
  %list_tag_ptr6609 = getelementptr inbounds i32, ptr %list_tag_base6608, i64 %117
  %list_value6610 = load double, ptr %list_value_ptr6605, align 8
  %list_tag6611 = load i32, ptr %list_tag_ptr6609, align 4
  %list_length_ptr_base6613 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6614 = getelementptr inbounds i32, ptr %list_length_ptr_base6613, i64 %116
  %list_len6615 = load i32, ptr %list_length_ptr6614, align 4
  %list_capacity_ptr_base6617 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr6618 = getelementptr inbounds i32, ptr %list_capacity_ptr_base6617, i64 %116
  %list_capacity6619 = load i32, ptr %list_capacity_ptr6618, align 4
  %list_needs_growth6620.not = icmp ult i32 %list_len6615, %list_capacity6619
  br i1 %list_needs_growth6620.not, label %list_grow_after6622, label %list_grow6621

slice_loop_after6596:                             ; preds = %list_grow_after6622, %list_table_grow_after6568
  %list_length_ptr_base6671 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6672 = getelementptr inbounds i32, ptr %list_length_ptr_base6671, i64 %116
  %list_len6673 = load i32, ptr %list_length_ptr6672, align 4
  %len_f646674 = uitofp i32 %list_len6673 to double
  %print_number_call6817 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f646674)
  %list_length_ptr_base6841 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr6842 = getelementptr inbounds i32, ptr %list_length_ptr_base6841, i64 %116
  %list_len6843 = load i32, ptr %list_length_ptr6842, align 4
  %list_iter_len_f646844 = uitofp i32 %list_len6843 to double
  %iter_has_next686110786.not = icmp eq i32 %list_len6843, 0
  br i1 %iter_has_next686110786.not, label %b860, label %for836_yield.lr.ph

for836_yield.lr.ph:                               ; preds = %slice_loop_after6596
  %118 = sext i32 %list_id6563 to i64
  br label %for836_yield

list_grow6621:                                    ; preds = %slice_loop_body6595
  %list_capacity_doubled6623 = shl i32 %list_capacity6619, 1
  %list_required_capacity6624 = add i32 %list_len6615, 1
  %list_new_capacity6626 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled6623, i32 %list_required_capacity6624)
  %list_value_bytes6627 = shl i32 %list_new_capacity6626, 3
  %list_tag_bytes6628 = shl i32 %list_new_capacity6626, 2
  %list_value_base_slot6630 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6602, i64 %116
  %list_tag_base_slot6632 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6606, i64 %116
  %old_list_values6633 = load ptr, ptr %list_value_base_slot6630, align 8
  %old_list_tags6634 = load ptr, ptr %list_tag_base_slot6632, align 8
  %new_list_values6635 = tail call ptr @realloc(ptr %old_list_values6633, i32 %list_value_bytes6627)
  %new_list_tags6636 = tail call ptr @realloc(ptr %old_list_tags6634, i32 %list_tag_bytes6628)
  store ptr %new_list_values6635, ptr %list_value_base_slot6630, align 8
  store ptr %new_list_tags6636, ptr %list_tag_base_slot6632, align 8
  store i32 %list_new_capacity6626, ptr %list_capacity_ptr6618, align 4
  br label %list_grow_after6622

list_grow_after6622:                              ; preds = %list_grow6621, %slice_loop_body6595
  %list_value_base_slot_base6638 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6639 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6638, i64 %116
  %list_value_base6640 = load ptr, ptr %list_value_base_slot6639, align 8
  %119 = sext i32 %list_len6615 to i64
  %list_value_ptr6641 = getelementptr inbounds double, ptr %list_value_base6640, i64 %119
  %list_tag_base_slot_base6642 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6643 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6642, i64 %116
  %list_tag_base6644 = load ptr, ptr %list_tag_base_slot6643, align 8
  %list_tag_ptr6645 = getelementptr inbounds i32, ptr %list_tag_base6644, i64 %119
  store double %list_value6610, ptr %list_value_ptr6641, align 8
  store i32 %list_tag6611, ptr %list_tag_ptr6645, align 4
  %list_len_inc6646 = add i32 %list_len6615, 1
  store i32 %list_len_inc6646, ptr %list_length_ptr6614, align 4
  %slice_next6647 = add nuw nsw i32 %storemerge1045710780, 1
  %slice_in_range_pos6598 = icmp slt i32 %slice_next6647, %list_len6540
  br i1 %slice_in_range_pos6598, label %slice_loop_body6595, label %slice_loop_after6596

for836_yield:                                     ; preds = %for836_yield.lr.ph, %print_after6915
  %iter_next68621078510787 = phi double [ 0.000000e+00, %for836_yield.lr.ph ], [ %iter_next6862, %print_after6915 ]
  %iter_next6862 = fadd double %iter_next68621078510787, 1.000000e+00
  %list_iter_index6873 = fptoui double %iter_next68621078510787 to i32
  %list_value_base_slot_base6875 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6876 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6875, i64 %118
  %list_value_base6877 = load ptr, ptr %list_value_base_slot6876, align 8
  %120 = sext i32 %list_iter_index6873 to i64
  %list_value_ptr6878 = getelementptr inbounds double, ptr %list_value_base6877, i64 %120
  %list_tag_base_slot_base6879 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot6880 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base6879, i64 %118
  %list_tag_base6881 = load ptr, ptr %list_tag_base_slot6880, align 8
  %list_tag_ptr6882 = getelementptr inbounds i32, ptr %list_tag_base6881, i64 %120
  %list_value6883 = load double, ptr %list_value_ptr6878, align 8
  %list_tag6884 = load i32, ptr %list_tag_ptr6882, align 4
  switch i32 %list_tag6884, label %print_number6914 [
    i32 1, label %print_bool6909
    i32 5, label %print_list6911
    i32 7, label %print_tuple6912
    i32 6, label %print_dict6913
    i32 4, label %print_after6915
  ]

print_bool6909:                                   ; preds = %for836_yield
  %bool_true6925 = fcmp ueq double %list_value6883, 0.000000e+00
  br i1 %bool_true6925, label %print_false6927, label %print_true6926

print_list6911:                                   ; preds = %for836_yield
  %putchar10517 = tail call i32 @putchar(i32 91)
  %list_len_id6933 = fptoui double %list_value6883 to i32
  %list_length_ptr_base6934 = load ptr, ptr @pyib_list_lengths, align 8
  %121 = sext i32 %list_len_id6933 to i64
  %list_length_ptr6935 = getelementptr inbounds i32, ptr %list_length_ptr_base6934, i64 %121
  %list_len6936 = load i32, ptr %list_length_ptr6935, align 4
  %print_list_keep_going694210783.not = icmp eq i32 %list_len6936, 0
  br i1 %print_list_keep_going694210783.not, label %print_list_after6940, label %print_list_value6946.peel

print_list_value6946.peel:                        ; preds = %print_list6911
  %list_value_base_slot_base6949.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6950.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6949.peel, i64 %121
  %list_value_base6951.peel = load ptr, ptr %list_value_base_slot6950.peel, align 8
  %list_value6957.peel = load double, ptr %list_value_base6951.peel, align 8
  %print_inline_number_call6959.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6957.peel)
  %print_list_keep_going6942.peel.not = icmp eq i32 %list_len6936, 1
  br i1 %print_list_keep_going6942.peel.not, label %print_list_after6940, label %print_list_body6939

print_tuple6912:                                  ; preds = %for836_yield
  %putchar10513 = tail call i32 @putchar(i32 40)
  %list_len_id6964 = fptoui double %list_value6883 to i32
  %list_length_ptr_base6965 = load ptr, ptr @pyib_list_lengths, align 8
  %122 = sext i32 %list_len_id6964 to i64
  %list_length_ptr6966 = getelementptr inbounds i32, ptr %list_length_ptr_base6965, i64 %122
  %list_len6967 = load i32, ptr %list_length_ptr6966, align 4
  %cond10887 = icmp eq i32 %list_len6967, 0
  br i1 %cond10887, label %print_tuple_close6994, label %print_list_value6977.peel

print_list_value6977.peel:                        ; preds = %print_tuple6912
  %list_value_base_slot_base6980.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6981.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base6980.peel, i64 %122
  %list_value_base6982.peel = load ptr, ptr %list_value_base_slot6981.peel, align 8
  %list_value6988.peel = load double, ptr %list_value_base6982.peel, align 8
  %print_inline_number_call6990.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6988.peel)
  %cond10888 = icmp eq i32 %list_len6967, 1
  br i1 %cond10888, label %print_tuple_single_comma6993, label %print_list_body6970

print_dict6913:                                   ; preds = %for836_yield
  %putchar10512 = tail call i32 @putchar(i32 123)
  unreachable

print_number6914:                                 ; preds = %for836_yield
  %print_number_call7041 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value6883)
  br label %print_after6915

print_after6915:                                  ; preds = %for836_yield, %print_number6914, %print_tuple_close6994, %print_list_after6940, %print_false6927, %print_true6926
  %iter_has_next6861 = fcmp olt double %iter_next6862, %list_iter_len_f646844
  br i1 %iter_has_next6861, label %for836_yield, label %b860

print_true6926:                                   ; preds = %print_bool6909
  %puts10521 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after6915

print_false6927:                                  ; preds = %print_bool6909
  %puts10520 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after6915

print_list_body6939:                              ; preds = %print_list_value6946.peel, %print_list_body6939
  %storemerge1051810784 = phi i32 [ %print_list_next6961, %print_list_body6939 ], [ 1, %print_list_value6946.peel ]
  %print_list_comma_call6947 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base6949 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6950 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6949, i64 %121
  %list_value_base6951 = load ptr, ptr %list_value_base_slot6950, align 8
  %123 = sext i32 %storemerge1051810784 to i64
  %list_value_ptr6952 = getelementptr inbounds double, ptr %list_value_base6951, i64 %123
  %list_value6957 = load double, ptr %list_value_ptr6952, align 8
  %print_inline_number_call6959 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6957)
  %print_list_next6961 = add nuw i32 %storemerge1051810784, 1
  %print_list_keep_going6942 = icmp ult i32 %print_list_next6961, %list_len6936
  br i1 %print_list_keep_going6942, label %print_list_body6939, label %print_list_after6940, !llvm.loop !23

print_list_after6940:                             ; preds = %print_list_body6939, %print_list_value6946.peel, %print_list6911
  %puts10519 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after6915

print_list_body6970:                              ; preds = %print_list_value6977.peel, %print_list_body6970
  %storemerge1051410782 = phi i32 [ %print_list_next6992, %print_list_body6970 ], [ 1, %print_list_value6977.peel ]
  %print_list_comma_call6978 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base6980 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot6981 = getelementptr inbounds ptr, ptr %list_value_base_slot_base6980, i64 %122
  %list_value_base6982 = load ptr, ptr %list_value_base_slot6981, align 8
  %124 = sext i32 %storemerge1051410782 to i64
  %list_value_ptr6983 = getelementptr inbounds double, ptr %list_value_base6982, i64 %124
  %list_value6988 = load double, ptr %list_value_ptr6983, align 8
  %print_inline_number_call6990 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6988)
  %print_list_next6992 = add nuw i32 %storemerge1051410782, 1
  %print_list_keep_going6973 = icmp ult i32 %print_list_next6992, %list_len6967
  br i1 %print_list_keep_going6973, label %print_list_body6970, label %print_tuple_close6994, !llvm.loop !24

print_tuple_single_comma6993:                     ; preds = %print_list_value6977.peel
  %putchar10515 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close6994

print_tuple_close6994:                            ; preds = %print_list_body6970, %print_tuple6912, %print_tuple_single_comma6993
  %puts10516 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after6915

list_table_grow7114:                              ; preds = %b860
  %list_table_is_empty7116 = icmp eq i32 %list_table_capacity7112, 0
  %list_table_doubled7117 = shl i32 %list_table_capacity7112, 1
  %list_table_new_capacity7118 = select i1 %list_table_is_empty7116, i32 256, i32 %list_table_doubled7117
  %list_table_ptr_bytes7119 = shl i32 %list_table_new_capacity7118, 3
  %list_table_i32_bytes7120 = shl i32 %list_table_new_capacity7118, 2
  %list_table_old7121 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new7122 = tail call ptr @realloc(ptr %list_table_old7121, i32 %list_table_ptr_bytes7119)
  store ptr %list_table_new7122, ptr @pyib_list_value_ptrs, align 8
  %list_table_old7123 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new7124 = tail call ptr @realloc(ptr %list_table_old7123, i32 %list_table_ptr_bytes7119)
  store ptr %list_table_new7124, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old7125 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new7126 = tail call ptr @realloc(ptr %list_table_old7125, i32 %list_table_i32_bytes7120)
  store ptr %list_table_new7126, ptr @pyib_list_lengths, align 8
  %list_table_old7127 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new7128 = tail call ptr @realloc(ptr %list_table_old7127, i32 %list_table_i32_bytes7120)
  store ptr %list_table_new7128, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity7118, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after7115

list_table_grow_after7115:                        ; preds = %list_table_grow7114, %b860
  %list_length_ptr_base7129 = load ptr, ptr @pyib_list_lengths, align 8
  %125 = sext i32 %list_id7110 to i64
  %list_length_ptr7130 = getelementptr inbounds i32, ptr %list_length_ptr_base7129, i64 %125
  store i32 0, ptr %list_length_ptr7130, align 4
  %list_capacity_ptr_base7131 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7132 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7131, i64 %125
  store i32 8, ptr %list_capacity_ptr7132, align 4
  %list_values_alloc7133 = tail call ptr @malloc(i32 64)
  %list_tags_alloc7134 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base7135 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7136 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7135, i64 %125
  %list_tag_base_slot_base7137 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7138 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7137, i64 %125
  store ptr %list_values_alloc7133, ptr %list_value_base_slot7136, align 8
  store ptr %list_tags_alloc7134, ptr %list_tag_base_slot7138, align 8
  %slice_in_range_pos714510789 = icmp sgt i32 %clamped_end_hi7109, 0
  br i1 %slice_in_range_pos714510789, label %slice_loop_body7142, label %slice_loop_after7143

slice_loop_body7142:                              ; preds = %list_table_grow_after7115, %list_grow_after7169
  %storemerge1045810790 = phi i32 [ %slice_next7194, %list_grow_after7169 ], [ 0, %list_table_grow_after7115 ]
  %list_value_base_slot_base7149 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7150 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7149, i64 %15
  %list_value_base7151 = load ptr, ptr %list_value_base_slot7150, align 8
  %126 = zext nneg i32 %storemerge1045810790 to i64
  %list_value_ptr7152 = getelementptr inbounds double, ptr %list_value_base7151, i64 %126
  %list_tag_base_slot_base7153 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7154 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7153, i64 %15
  %list_tag_base7155 = load ptr, ptr %list_tag_base_slot7154, align 8
  %list_tag_ptr7156 = getelementptr inbounds i32, ptr %list_tag_base7155, i64 %126
  %list_value7157 = load double, ptr %list_value_ptr7152, align 8
  %list_tag7158 = load i32, ptr %list_tag_ptr7156, align 4
  %list_length_ptr_base7160 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7161 = getelementptr inbounds i32, ptr %list_length_ptr_base7160, i64 %125
  %list_len7162 = load i32, ptr %list_length_ptr7161, align 4
  %list_capacity_ptr_base7164 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7165 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7164, i64 %125
  %list_capacity7166 = load i32, ptr %list_capacity_ptr7165, align 4
  %list_needs_growth7167.not = icmp ult i32 %list_len7162, %list_capacity7166
  br i1 %list_needs_growth7167.not, label %list_grow_after7169, label %list_grow7168

slice_loop_after7143:                             ; preds = %list_grow_after7169, %list_table_grow_after7115
  %list_length_ptr_base7218 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7219 = getelementptr inbounds i32, ptr %list_length_ptr_base7218, i64 %125
  %list_len7220 = load i32, ptr %list_length_ptr7219, align 4
  %len_f647221 = uitofp i32 %list_len7220 to double
  %print_number_call7364 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f647221)
  %list_length_ptr_base7388 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7389 = getelementptr inbounds i32, ptr %list_length_ptr_base7388, i64 %125
  %list_len7390 = load i32, ptr %list_length_ptr7389, align 4
  %list_iter_len_f647391 = uitofp i32 %list_len7390 to double
  %iter_has_next740810796.not = icmp eq i32 %list_len7390, 0
  br i1 %iter_has_next740810796.not, label %b928, label %for904_yield.lr.ph

for904_yield.lr.ph:                               ; preds = %slice_loop_after7143
  %127 = sext i32 %list_id7110 to i64
  br label %for904_yield

list_grow7168:                                    ; preds = %slice_loop_body7142
  %list_capacity_doubled7170 = shl i32 %list_capacity7166, 1
  %list_required_capacity7171 = add i32 %list_len7162, 1
  %list_new_capacity7173 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled7170, i32 %list_required_capacity7171)
  %list_value_bytes7174 = shl i32 %list_new_capacity7173, 3
  %list_tag_bytes7175 = shl i32 %list_new_capacity7173, 2
  %list_value_base_slot7177 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7149, i64 %125
  %list_tag_base_slot7179 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7153, i64 %125
  %old_list_values7180 = load ptr, ptr %list_value_base_slot7177, align 8
  %old_list_tags7181 = load ptr, ptr %list_tag_base_slot7179, align 8
  %new_list_values7182 = tail call ptr @realloc(ptr %old_list_values7180, i32 %list_value_bytes7174)
  %new_list_tags7183 = tail call ptr @realloc(ptr %old_list_tags7181, i32 %list_tag_bytes7175)
  store ptr %new_list_values7182, ptr %list_value_base_slot7177, align 8
  store ptr %new_list_tags7183, ptr %list_tag_base_slot7179, align 8
  store i32 %list_new_capacity7173, ptr %list_capacity_ptr7165, align 4
  br label %list_grow_after7169

list_grow_after7169:                              ; preds = %list_grow7168, %slice_loop_body7142
  %list_value_base_slot_base7185 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7186 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7185, i64 %125
  %list_value_base7187 = load ptr, ptr %list_value_base_slot7186, align 8
  %128 = sext i32 %list_len7162 to i64
  %list_value_ptr7188 = getelementptr inbounds double, ptr %list_value_base7187, i64 %128
  %list_tag_base_slot_base7189 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7190 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7189, i64 %125
  %list_tag_base7191 = load ptr, ptr %list_tag_base_slot7190, align 8
  %list_tag_ptr7192 = getelementptr inbounds i32, ptr %list_tag_base7191, i64 %128
  store double %list_value7157, ptr %list_value_ptr7188, align 8
  store i32 %list_tag7158, ptr %list_tag_ptr7192, align 4
  %list_len_inc7193 = add i32 %list_len7162, 1
  store i32 %list_len_inc7193, ptr %list_length_ptr7161, align 4
  %slice_next7194 = add nuw nsw i32 %storemerge1045810790, 1
  %slice_in_range_pos7145 = icmp slt i32 %slice_next7194, %clamped_end_hi7109
  br i1 %slice_in_range_pos7145, label %slice_loop_body7142, label %slice_loop_after7143

for904_yield:                                     ; preds = %for904_yield.lr.ph, %print_after7462
  %iter_next74091079510797 = phi double [ 0.000000e+00, %for904_yield.lr.ph ], [ %iter_next7409, %print_after7462 ]
  %iter_next7409 = fadd double %iter_next74091079510797, 1.000000e+00
  %list_iter_index7420 = fptoui double %iter_next74091079510797 to i32
  %list_value_base_slot_base7422 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7423 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7422, i64 %127
  %list_value_base7424 = load ptr, ptr %list_value_base_slot7423, align 8
  %129 = sext i32 %list_iter_index7420 to i64
  %list_value_ptr7425 = getelementptr inbounds double, ptr %list_value_base7424, i64 %129
  %list_tag_base_slot_base7426 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7427 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7426, i64 %127
  %list_tag_base7428 = load ptr, ptr %list_tag_base_slot7427, align 8
  %list_tag_ptr7429 = getelementptr inbounds i32, ptr %list_tag_base7428, i64 %129
  %list_value7430 = load double, ptr %list_value_ptr7425, align 8
  %list_tag7431 = load i32, ptr %list_tag_ptr7429, align 4
  switch i32 %list_tag7431, label %print_number7461 [
    i32 1, label %print_bool7456
    i32 5, label %print_list7458
    i32 7, label %print_tuple7459
    i32 6, label %print_dict7460
    i32 4, label %print_after7462
  ]

print_bool7456:                                   ; preds = %for904_yield
  %bool_true7472 = fcmp ueq double %list_value7430, 0.000000e+00
  br i1 %bool_true7472, label %print_false7474, label %print_true7473

print_list7458:                                   ; preds = %for904_yield
  %putchar10505 = tail call i32 @putchar(i32 91)
  %list_len_id7480 = fptoui double %list_value7430 to i32
  %list_length_ptr_base7481 = load ptr, ptr @pyib_list_lengths, align 8
  %130 = sext i32 %list_len_id7480 to i64
  %list_length_ptr7482 = getelementptr inbounds i32, ptr %list_length_ptr_base7481, i64 %130
  %list_len7483 = load i32, ptr %list_length_ptr7482, align 4
  %print_list_keep_going748910793.not = icmp eq i32 %list_len7483, 0
  br i1 %print_list_keep_going748910793.not, label %print_list_after7487, label %print_list_value7493.peel

print_list_value7493.peel:                        ; preds = %print_list7458
  %list_value_base_slot_base7496.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7497.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7496.peel, i64 %130
  %list_value_base7498.peel = load ptr, ptr %list_value_base_slot7497.peel, align 8
  %list_value7504.peel = load double, ptr %list_value_base7498.peel, align 8
  %print_inline_number_call7506.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7504.peel)
  %print_list_keep_going7489.peel.not = icmp eq i32 %list_len7483, 1
  br i1 %print_list_keep_going7489.peel.not, label %print_list_after7487, label %print_list_body7486

print_tuple7459:                                  ; preds = %for904_yield
  %putchar10501 = tail call i32 @putchar(i32 40)
  %list_len_id7511 = fptoui double %list_value7430 to i32
  %list_length_ptr_base7512 = load ptr, ptr @pyib_list_lengths, align 8
  %131 = sext i32 %list_len_id7511 to i64
  %list_length_ptr7513 = getelementptr inbounds i32, ptr %list_length_ptr_base7512, i64 %131
  %list_len7514 = load i32, ptr %list_length_ptr7513, align 4
  %cond10889 = icmp eq i32 %list_len7514, 0
  br i1 %cond10889, label %print_tuple_close7541, label %print_list_value7524.peel

print_list_value7524.peel:                        ; preds = %print_tuple7459
  %list_value_base_slot_base7527.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7528.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base7527.peel, i64 %131
  %list_value_base7529.peel = load ptr, ptr %list_value_base_slot7528.peel, align 8
  %list_value7535.peel = load double, ptr %list_value_base7529.peel, align 8
  %print_inline_number_call7537.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7535.peel)
  %cond10890 = icmp eq i32 %list_len7514, 1
  br i1 %cond10890, label %print_tuple_single_comma7540, label %print_list_body7517

print_dict7460:                                   ; preds = %for904_yield
  %putchar10500 = tail call i32 @putchar(i32 123)
  unreachable

print_number7461:                                 ; preds = %for904_yield
  %print_number_call7588 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value7430)
  br label %print_after7462

print_after7462:                                  ; preds = %for904_yield, %print_number7461, %print_tuple_close7541, %print_list_after7487, %print_false7474, %print_true7473
  %iter_has_next7408 = fcmp olt double %iter_next7409, %list_iter_len_f647391
  br i1 %iter_has_next7408, label %for904_yield, label %b928

print_true7473:                                   ; preds = %print_bool7456
  %puts10509 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after7462

print_false7474:                                  ; preds = %print_bool7456
  %puts10508 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after7462

print_list_body7486:                              ; preds = %print_list_value7493.peel, %print_list_body7486
  %storemerge1050610794 = phi i32 [ %print_list_next7508, %print_list_body7486 ], [ 1, %print_list_value7493.peel ]
  %print_list_comma_call7494 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base7496 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7497 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7496, i64 %130
  %list_value_base7498 = load ptr, ptr %list_value_base_slot7497, align 8
  %132 = sext i32 %storemerge1050610794 to i64
  %list_value_ptr7499 = getelementptr inbounds double, ptr %list_value_base7498, i64 %132
  %list_value7504 = load double, ptr %list_value_ptr7499, align 8
  %print_inline_number_call7506 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7504)
  %print_list_next7508 = add nuw i32 %storemerge1050610794, 1
  %print_list_keep_going7489 = icmp ult i32 %print_list_next7508, %list_len7483
  br i1 %print_list_keep_going7489, label %print_list_body7486, label %print_list_after7487, !llvm.loop !25

print_list_after7487:                             ; preds = %print_list_body7486, %print_list_value7493.peel, %print_list7458
  %puts10507 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after7462

print_list_body7517:                              ; preds = %print_list_value7524.peel, %print_list_body7517
  %storemerge1050210792 = phi i32 [ %print_list_next7539, %print_list_body7517 ], [ 1, %print_list_value7524.peel ]
  %print_list_comma_call7525 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base7527 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7528 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7527, i64 %131
  %list_value_base7529 = load ptr, ptr %list_value_base_slot7528, align 8
  %133 = sext i32 %storemerge1050210792 to i64
  %list_value_ptr7530 = getelementptr inbounds double, ptr %list_value_base7529, i64 %133
  %list_value7535 = load double, ptr %list_value_ptr7530, align 8
  %print_inline_number_call7537 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7535)
  %print_list_next7539 = add nuw i32 %storemerge1050210792, 1
  %print_list_keep_going7520 = icmp ult i32 %print_list_next7539, %list_len7514
  br i1 %print_list_keep_going7520, label %print_list_body7517, label %print_tuple_close7541, !llvm.loop !26

print_tuple_single_comma7540:                     ; preds = %print_list_value7524.peel
  %putchar10503 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close7541

print_tuple_close7541:                            ; preds = %print_list_body7517, %print_tuple7459, %print_tuple_single_comma7540
  %puts10504 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after7462

list_table_grow7694:                              ; preds = %b928
  %list_table_is_empty7696 = icmp eq i32 %list_table_capacity7692, 0
  %list_table_doubled7697 = shl i32 %list_table_capacity7692, 1
  %list_table_new_capacity7698 = select i1 %list_table_is_empty7696, i32 256, i32 %list_table_doubled7697
  %list_table_ptr_bytes7699 = shl i32 %list_table_new_capacity7698, 3
  %list_table_i32_bytes7700 = shl i32 %list_table_new_capacity7698, 2
  %list_table_old7701 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new7702 = tail call ptr @realloc(ptr %list_table_old7701, i32 %list_table_ptr_bytes7699)
  store ptr %list_table_new7702, ptr @pyib_list_value_ptrs, align 8
  %list_table_old7703 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new7704 = tail call ptr @realloc(ptr %list_table_old7703, i32 %list_table_ptr_bytes7699)
  store ptr %list_table_new7704, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old7705 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new7706 = tail call ptr @realloc(ptr %list_table_old7705, i32 %list_table_i32_bytes7700)
  store ptr %list_table_new7706, ptr @pyib_list_lengths, align 8
  %list_table_old7707 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new7708 = tail call ptr @realloc(ptr %list_table_old7707, i32 %list_table_i32_bytes7700)
  store ptr %list_table_new7708, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity7698, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after7695

list_table_grow_after7695:                        ; preds = %list_table_grow7694, %b928
  %list_length_ptr_base7709 = load ptr, ptr @pyib_list_lengths, align 8
  %134 = sext i32 %list_id7690 to i64
  %list_length_ptr7710 = getelementptr inbounds i32, ptr %list_length_ptr_base7709, i64 %134
  store i32 0, ptr %list_length_ptr7710, align 4
  %list_capacity_ptr_base7711 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7712 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7711, i64 %134
  store i32 8, ptr %list_capacity_ptr7712, align 4
  %list_values_alloc7713 = tail call ptr @malloc(i32 64)
  %list_tags_alloc7714 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base7715 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7716 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7715, i64 %134
  %list_tag_base_slot_base7717 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7718 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7717, i64 %134
  store ptr %list_values_alloc7713, ptr %list_value_base_slot7716, align 8
  store ptr %list_tags_alloc7714, ptr %list_tag_base_slot7718, align 8
  %slice_in_range_neg772710799 = icmp sgt i32 %clamped_start7674, %clamped_end_hi7689
  br i1 %slice_in_range_neg772710799, label %slice_loop_body7723, label %slice_loop_after7724

slice_loop_body7723:                              ; preds = %list_table_grow_after7695, %list_grow_after7750
  %storemerge1045910800 = phi i32 [ %slice_next7775, %list_grow_after7750 ], [ %clamped_start7674, %list_table_grow_after7695 ]
  %list_value_base_slot_base7730 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7731 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7730, i64 %15
  %list_value_base7732 = load ptr, ptr %list_value_base_slot7731, align 8
  %135 = sext i32 %storemerge1045910800 to i64
  %list_value_ptr7733 = getelementptr inbounds double, ptr %list_value_base7732, i64 %135
  %list_tag_base_slot_base7734 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7735 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7734, i64 %15
  %list_tag_base7736 = load ptr, ptr %list_tag_base_slot7735, align 8
  %list_tag_ptr7737 = getelementptr inbounds i32, ptr %list_tag_base7736, i64 %135
  %list_value7738 = load double, ptr %list_value_ptr7733, align 8
  %list_tag7739 = load i32, ptr %list_tag_ptr7737, align 4
  %list_length_ptr_base7741 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7742 = getelementptr inbounds i32, ptr %list_length_ptr_base7741, i64 %134
  %list_len7743 = load i32, ptr %list_length_ptr7742, align 4
  %list_capacity_ptr_base7745 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr7746 = getelementptr inbounds i32, ptr %list_capacity_ptr_base7745, i64 %134
  %list_capacity7747 = load i32, ptr %list_capacity_ptr7746, align 4
  %list_needs_growth7748.not = icmp ult i32 %list_len7743, %list_capacity7747
  br i1 %list_needs_growth7748.not, label %list_grow_after7750, label %list_grow7749

slice_loop_after7724:                             ; preds = %list_grow_after7750, %list_table_grow_after7695
  %list_length_ptr_base7799 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7800 = getelementptr inbounds i32, ptr %list_length_ptr_base7799, i64 %134
  %list_len7801 = load i32, ptr %list_length_ptr7800, align 4
  %len_f647802 = uitofp i32 %list_len7801 to double
  %print_number_call7945 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f647802)
  %list_length_ptr_base7969 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr7970 = getelementptr inbounds i32, ptr %list_length_ptr_base7969, i64 %134
  %list_len7971 = load i32, ptr %list_length_ptr7970, align 4
  %list_iter_len_f647972 = uitofp i32 %list_len7971 to double
  %iter_has_next798910806.not = icmp eq i32 %list_len7971, 0
  br i1 %iter_has_next798910806.not, label %b1002, label %for978_yield.lr.ph

for978_yield.lr.ph:                               ; preds = %slice_loop_after7724
  %136 = sext i32 %list_id7690 to i64
  br label %for978_yield

list_grow7749:                                    ; preds = %slice_loop_body7723
  %list_capacity_doubled7751 = shl i32 %list_capacity7747, 1
  %list_required_capacity7752 = add i32 %list_len7743, 1
  %list_new_capacity7754 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled7751, i32 %list_required_capacity7752)
  %list_value_bytes7755 = shl i32 %list_new_capacity7754, 3
  %list_tag_bytes7756 = shl i32 %list_new_capacity7754, 2
  %list_value_base_slot7758 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7730, i64 %134
  %list_tag_base_slot7760 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7734, i64 %134
  %old_list_values7761 = load ptr, ptr %list_value_base_slot7758, align 8
  %old_list_tags7762 = load ptr, ptr %list_tag_base_slot7760, align 8
  %new_list_values7763 = tail call ptr @realloc(ptr %old_list_values7761, i32 %list_value_bytes7755)
  %new_list_tags7764 = tail call ptr @realloc(ptr %old_list_tags7762, i32 %list_tag_bytes7756)
  store ptr %new_list_values7763, ptr %list_value_base_slot7758, align 8
  store ptr %new_list_tags7764, ptr %list_tag_base_slot7760, align 8
  store i32 %list_new_capacity7754, ptr %list_capacity_ptr7746, align 4
  br label %list_grow_after7750

list_grow_after7750:                              ; preds = %list_grow7749, %slice_loop_body7723
  %list_value_base_slot_base7766 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot7767 = getelementptr inbounds ptr, ptr %list_value_base_slot_base7766, i64 %134
  %list_value_base7768 = load ptr, ptr %list_value_base_slot7767, align 8
  %137 = sext i32 %list_len7743 to i64
  %list_value_ptr7769 = getelementptr inbounds double, ptr %list_value_base7768, i64 %137
  %list_tag_base_slot_base7770 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot7771 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base7770, i64 %134
  %list_tag_base7772 = load ptr, ptr %list_tag_base_slot7771, align 8
  %list_tag_ptr7773 = getelementptr inbounds i32, ptr %list_tag_base7772, i64 %137
  store double %list_value7738, ptr %list_value_ptr7769, align 8
  store i32 %list_tag7739, ptr %list_tag_ptr7773, align 4
  %list_len_inc7774 = add i32 %list_len7743, 1
  store i32 %list_len_inc7774, ptr %list_length_ptr7742, align 4
  %slice_next7775 = add nsw i32 %storemerge1045910800, -1
  %slice_in_range_neg7727 = icmp sgt i32 %slice_next7775, %clamped_end_hi7689
  br i1 %slice_in_range_neg7727, label %slice_loop_body7723, label %slice_loop_after7724

for978_yield:                                     ; preds = %for978_yield.lr.ph, %print_after8043
  %iter_next79901080510807 = phi double [ 0.000000e+00, %for978_yield.lr.ph ], [ %iter_next7990, %print_after8043 ]
  %iter_next7990 = fadd double %iter_next79901080510807, 1.000000e+00
  %list_iter_index8001 = fptoui double %iter_next79901080510807 to i32
  %list_value_base_slot_base8003 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8004 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8003, i64 %136
  %list_value_base8005 = load ptr, ptr %list_value_base_slot8004, align 8
  %138 = sext i32 %list_iter_index8001 to i64
  %list_value_ptr8006 = getelementptr inbounds double, ptr %list_value_base8005, i64 %138
  %list_tag_base_slot_base8007 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8008 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8007, i64 %136
  %list_tag_base8009 = load ptr, ptr %list_tag_base_slot8008, align 8
  %list_tag_ptr8010 = getelementptr inbounds i32, ptr %list_tag_base8009, i64 %138
  %list_value8011 = load double, ptr %list_value_ptr8006, align 8
  %list_tag8012 = load i32, ptr %list_tag_ptr8010, align 4
  switch i32 %list_tag8012, label %print_number8042 [
    i32 1, label %print_bool8037
    i32 5, label %print_list8039
    i32 7, label %print_tuple8040
    i32 6, label %print_dict8041
    i32 4, label %print_after8043
  ]

print_bool8037:                                   ; preds = %for978_yield
  %bool_true8053 = fcmp ueq double %list_value8011, 0.000000e+00
  br i1 %bool_true8053, label %print_false8055, label %print_true8054

print_list8039:                                   ; preds = %for978_yield
  %putchar10493 = tail call i32 @putchar(i32 91)
  %list_len_id8061 = fptoui double %list_value8011 to i32
  %list_length_ptr_base8062 = load ptr, ptr @pyib_list_lengths, align 8
  %139 = sext i32 %list_len_id8061 to i64
  %list_length_ptr8063 = getelementptr inbounds i32, ptr %list_length_ptr_base8062, i64 %139
  %list_len8064 = load i32, ptr %list_length_ptr8063, align 4
  %print_list_keep_going807010803.not = icmp eq i32 %list_len8064, 0
  br i1 %print_list_keep_going807010803.not, label %print_list_after8068, label %print_list_value8074.peel

print_list_value8074.peel:                        ; preds = %print_list8039
  %list_value_base_slot_base8077.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8078.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8077.peel, i64 %139
  %list_value_base8079.peel = load ptr, ptr %list_value_base_slot8078.peel, align 8
  %list_value8085.peel = load double, ptr %list_value_base8079.peel, align 8
  %print_inline_number_call8087.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8085.peel)
  %print_list_keep_going8070.peel.not = icmp eq i32 %list_len8064, 1
  br i1 %print_list_keep_going8070.peel.not, label %print_list_after8068, label %print_list_body8067

print_tuple8040:                                  ; preds = %for978_yield
  %putchar10489 = tail call i32 @putchar(i32 40)
  %list_len_id8092 = fptoui double %list_value8011 to i32
  %list_length_ptr_base8093 = load ptr, ptr @pyib_list_lengths, align 8
  %140 = sext i32 %list_len_id8092 to i64
  %list_length_ptr8094 = getelementptr inbounds i32, ptr %list_length_ptr_base8093, i64 %140
  %list_len8095 = load i32, ptr %list_length_ptr8094, align 4
  %cond10891 = icmp eq i32 %list_len8095, 0
  br i1 %cond10891, label %print_tuple_close8122, label %print_list_value8105.peel

print_list_value8105.peel:                        ; preds = %print_tuple8040
  %list_value_base_slot_base8108.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8109.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8108.peel, i64 %140
  %list_value_base8110.peel = load ptr, ptr %list_value_base_slot8109.peel, align 8
  %list_value8116.peel = load double, ptr %list_value_base8110.peel, align 8
  %print_inline_number_call8118.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8116.peel)
  %cond10892 = icmp eq i32 %list_len8095, 1
  br i1 %cond10892, label %print_tuple_single_comma8121, label %print_list_body8098

print_dict8041:                                   ; preds = %for978_yield
  %putchar10488 = tail call i32 @putchar(i32 123)
  unreachable

print_number8042:                                 ; preds = %for978_yield
  %print_number_call8169 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value8011)
  br label %print_after8043

print_after8043:                                  ; preds = %for978_yield, %print_number8042, %print_tuple_close8122, %print_list_after8068, %print_false8055, %print_true8054
  %iter_has_next7989 = fcmp olt double %iter_next7990, %list_iter_len_f647972
  br i1 %iter_has_next7989, label %for978_yield, label %b1002

print_true8054:                                   ; preds = %print_bool8037
  %puts10497 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after8043

print_false8055:                                  ; preds = %print_bool8037
  %puts10496 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after8043

print_list_body8067:                              ; preds = %print_list_value8074.peel, %print_list_body8067
  %storemerge1049410804 = phi i32 [ %print_list_next8089, %print_list_body8067 ], [ 1, %print_list_value8074.peel ]
  %print_list_comma_call8075 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base8077 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8078 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8077, i64 %139
  %list_value_base8079 = load ptr, ptr %list_value_base_slot8078, align 8
  %141 = sext i32 %storemerge1049410804 to i64
  %list_value_ptr8080 = getelementptr inbounds double, ptr %list_value_base8079, i64 %141
  %list_value8085 = load double, ptr %list_value_ptr8080, align 8
  %print_inline_number_call8087 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8085)
  %print_list_next8089 = add nuw i32 %storemerge1049410804, 1
  %print_list_keep_going8070 = icmp ult i32 %print_list_next8089, %list_len8064
  br i1 %print_list_keep_going8070, label %print_list_body8067, label %print_list_after8068, !llvm.loop !27

print_list_after8068:                             ; preds = %print_list_body8067, %print_list_value8074.peel, %print_list8039
  %puts10495 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after8043

print_list_body8098:                              ; preds = %print_list_value8105.peel, %print_list_body8098
  %storemerge1049010802 = phi i32 [ %print_list_next8120, %print_list_body8098 ], [ 1, %print_list_value8105.peel ]
  %print_list_comma_call8106 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base8108 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8109 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8108, i64 %140
  %list_value_base8110 = load ptr, ptr %list_value_base_slot8109, align 8
  %142 = sext i32 %storemerge1049010802 to i64
  %list_value_ptr8111 = getelementptr inbounds double, ptr %list_value_base8110, i64 %142
  %list_value8116 = load double, ptr %list_value_ptr8111, align 8
  %print_inline_number_call8118 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8116)
  %print_list_next8120 = add nuw i32 %storemerge1049010802, 1
  %print_list_keep_going8101 = icmp ult i32 %print_list_next8120, %list_len8095
  br i1 %print_list_keep_going8101, label %print_list_body8098, label %print_tuple_close8122, !llvm.loop !28

print_tuple_single_comma8121:                     ; preds = %print_list_value8105.peel
  %putchar10491 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close8122

print_tuple_close8122:                            ; preds = %print_list_body8098, %print_tuple8040, %print_tuple_single_comma8121
  %puts10492 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after8043

list_table_grow8242:                              ; preds = %b1002
  %list_table_is_empty8244 = icmp eq i32 %list_table_capacity8240, 0
  %list_table_doubled8245 = shl i32 %list_table_capacity8240, 1
  %list_table_new_capacity8246 = select i1 %list_table_is_empty8244, i32 256, i32 %list_table_doubled8245
  %list_table_ptr_bytes8247 = shl i32 %list_table_new_capacity8246, 3
  %list_table_i32_bytes8248 = shl i32 %list_table_new_capacity8246, 2
  %list_table_old8249 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new8250 = tail call ptr @realloc(ptr %list_table_old8249, i32 %list_table_ptr_bytes8247)
  store ptr %list_table_new8250, ptr @pyib_list_value_ptrs, align 8
  %list_table_old8251 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new8252 = tail call ptr @realloc(ptr %list_table_old8251, i32 %list_table_ptr_bytes8247)
  store ptr %list_table_new8252, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old8253 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new8254 = tail call ptr @realloc(ptr %list_table_old8253, i32 %list_table_i32_bytes8248)
  store ptr %list_table_new8254, ptr @pyib_list_lengths, align 8
  %list_table_old8255 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new8256 = tail call ptr @realloc(ptr %list_table_old8255, i32 %list_table_i32_bytes8248)
  store ptr %list_table_new8256, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity8246, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after8243

list_table_grow_after8243:                        ; preds = %list_table_grow8242, %b1002
  %list_length_ptr_base8257 = load ptr, ptr @pyib_list_lengths, align 8
  %143 = sext i32 %list_id8238 to i64
  %list_length_ptr8258 = getelementptr inbounds i32, ptr %list_length_ptr_base8257, i64 %143
  store i32 0, ptr %list_length_ptr8258, align 4
  %list_capacity_ptr_base8259 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8260 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8259, i64 %143
  store i32 8, ptr %list_capacity_ptr8260, align 4
  %list_values_alloc8261 = tail call ptr @malloc(i32 64)
  %list_tags_alloc8262 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base8263 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8264 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8263, i64 %143
  %list_tag_base_slot_base8265 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8266 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8265, i64 %143
  store ptr %list_values_alloc8261, ptr %list_value_base_slot8264, align 8
  store ptr %list_tags_alloc8262, ptr %list_tag_base_slot8266, align 8
  %slice_in_range_pos827310809 = icmp sgt i32 %list_len8215, 4
  br i1 %slice_in_range_pos827310809, label %slice_loop_body8270, label %slice_loop_after8271

slice_loop_body8270:                              ; preds = %list_table_grow_after8243
  %list_value_base_slot_base8277 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8278 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8277, i64 %15
  %list_value_base8279 = load ptr, ptr %list_value_base_slot8278, align 8
  %list_value_ptr8280 = getelementptr inbounds double, ptr %list_value_base8279, i64 4
  %list_tag_base_slot_base8281 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8282 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8281, i64 %15
  %list_tag_base8283 = load ptr, ptr %list_tag_base_slot8282, align 8
  %list_tag_ptr8284 = getelementptr inbounds i32, ptr %list_tag_base8283, i64 4
  %list_value8285 = load double, ptr %list_value_ptr8280, align 8
  %list_tag8286 = load i32, ptr %list_tag_ptr8284, align 4
  %list_length_ptr_base8288 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8289 = getelementptr inbounds i32, ptr %list_length_ptr_base8288, i64 %143
  %list_len8290 = load i32, ptr %list_length_ptr8289, align 4
  %list_capacity_ptr_base8292 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8293 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8292, i64 %143
  %list_capacity8294 = load i32, ptr %list_capacity_ptr8293, align 4
  %list_needs_growth8295.not = icmp ult i32 %list_len8290, %list_capacity8294
  br i1 %list_needs_growth8295.not, label %list_grow_after8297, label %list_grow8296

slice_loop_after8271:                             ; preds = %list_grow_after8297, %list_table_grow_after8243
  %list_length_ptr_base8346 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8347 = getelementptr inbounds i32, ptr %list_length_ptr_base8346, i64 %143
  %list_len8348 = load i32, ptr %list_length_ptr8347, align 4
  %len_f648349 = uitofp i32 %list_len8348 to double
  %print_number_call8492 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f648349)
  %list_length_ptr_base8516 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8517 = getelementptr inbounds i32, ptr %list_length_ptr_base8516, i64 %143
  %list_len8518 = load i32, ptr %list_length_ptr8517, align 4
  %list_iter_len_f648519 = uitofp i32 %list_len8518 to double
  %iter_has_next853610816.not = icmp eq i32 %list_len8518, 0
  br i1 %iter_has_next853610816.not, label %b1070, label %for1046_yield.lr.ph

for1046_yield.lr.ph:                              ; preds = %slice_loop_after8271
  %144 = sext i32 %list_id8238 to i64
  br label %for1046_yield

list_grow8296:                                    ; preds = %slice_loop_body8270
  %list_capacity_doubled8298 = shl i32 %list_capacity8294, 1
  %list_required_capacity8299 = add i32 %list_len8290, 1
  %list_new_capacity8301 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled8298, i32 %list_required_capacity8299)
  %list_value_bytes8302 = shl i32 %list_new_capacity8301, 3
  %list_tag_bytes8303 = shl i32 %list_new_capacity8301, 2
  %list_value_base_slot8305 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8277, i64 %143
  %list_tag_base_slot8307 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8281, i64 %143
  %old_list_values8308 = load ptr, ptr %list_value_base_slot8305, align 8
  %old_list_tags8309 = load ptr, ptr %list_tag_base_slot8307, align 8
  %new_list_values8310 = tail call ptr @realloc(ptr %old_list_values8308, i32 %list_value_bytes8302)
  %new_list_tags8311 = tail call ptr @realloc(ptr %old_list_tags8309, i32 %list_tag_bytes8303)
  store ptr %new_list_values8310, ptr %list_value_base_slot8305, align 8
  store ptr %new_list_tags8311, ptr %list_tag_base_slot8307, align 8
  store i32 %list_new_capacity8301, ptr %list_capacity_ptr8293, align 4
  br label %list_grow_after8297

list_grow_after8297:                              ; preds = %list_grow8296, %slice_loop_body8270
  %list_value_base_slot_base8313 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8314 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8313, i64 %143
  %list_value_base8315 = load ptr, ptr %list_value_base_slot8314, align 8
  %145 = sext i32 %list_len8290 to i64
  %list_value_ptr8316 = getelementptr inbounds double, ptr %list_value_base8315, i64 %145
  %list_tag_base_slot_base8317 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8318 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8317, i64 %143
  %list_tag_base8319 = load ptr, ptr %list_tag_base_slot8318, align 8
  %list_tag_ptr8320 = getelementptr inbounds i32, ptr %list_tag_base8319, i64 %145
  store double %list_value8285, ptr %list_value_ptr8316, align 8
  store i32 %list_tag8286, ptr %list_tag_ptr8320, align 4
  %list_len_inc8321 = add i32 %list_len8290, 1
  store i32 %list_len_inc8321, ptr %list_length_ptr8289, align 4
  br label %slice_loop_after8271

for1046_yield:                                    ; preds = %for1046_yield.lr.ph, %print_after8590
  %iter_next85371081510817 = phi double [ 0.000000e+00, %for1046_yield.lr.ph ], [ %iter_next8537, %print_after8590 ]
  %iter_next8537 = fadd double %iter_next85371081510817, 1.000000e+00
  %list_iter_index8548 = fptoui double %iter_next85371081510817 to i32
  %list_value_base_slot_base8550 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8551 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8550, i64 %144
  %list_value_base8552 = load ptr, ptr %list_value_base_slot8551, align 8
  %146 = sext i32 %list_iter_index8548 to i64
  %list_value_ptr8553 = getelementptr inbounds double, ptr %list_value_base8552, i64 %146
  %list_tag_base_slot_base8554 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8555 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8554, i64 %144
  %list_tag_base8556 = load ptr, ptr %list_tag_base_slot8555, align 8
  %list_tag_ptr8557 = getelementptr inbounds i32, ptr %list_tag_base8556, i64 %146
  %list_value8558 = load double, ptr %list_value_ptr8553, align 8
  %list_tag8559 = load i32, ptr %list_tag_ptr8557, align 4
  switch i32 %list_tag8559, label %print_number8589 [
    i32 1, label %print_bool8584
    i32 5, label %print_list8586
    i32 7, label %print_tuple8587
    i32 6, label %print_dict8588
    i32 4, label %print_after8590
  ]

print_bool8584:                                   ; preds = %for1046_yield
  %bool_true8600 = fcmp ueq double %list_value8558, 0.000000e+00
  br i1 %bool_true8600, label %print_false8602, label %print_true8601

print_list8586:                                   ; preds = %for1046_yield
  %putchar10481 = tail call i32 @putchar(i32 91)
  %list_len_id8608 = fptoui double %list_value8558 to i32
  %list_length_ptr_base8609 = load ptr, ptr @pyib_list_lengths, align 8
  %147 = sext i32 %list_len_id8608 to i64
  %list_length_ptr8610 = getelementptr inbounds i32, ptr %list_length_ptr_base8609, i64 %147
  %list_len8611 = load i32, ptr %list_length_ptr8610, align 4
  %print_list_keep_going861710813.not = icmp eq i32 %list_len8611, 0
  br i1 %print_list_keep_going861710813.not, label %print_list_after8615, label %print_list_value8621.peel

print_list_value8621.peel:                        ; preds = %print_list8586
  %list_value_base_slot_base8624.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8625.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8624.peel, i64 %147
  %list_value_base8626.peel = load ptr, ptr %list_value_base_slot8625.peel, align 8
  %list_value8632.peel = load double, ptr %list_value_base8626.peel, align 8
  %print_inline_number_call8634.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8632.peel)
  %print_list_keep_going8617.peel.not = icmp eq i32 %list_len8611, 1
  br i1 %print_list_keep_going8617.peel.not, label %print_list_after8615, label %print_list_body8614

print_tuple8587:                                  ; preds = %for1046_yield
  %putchar10477 = tail call i32 @putchar(i32 40)
  %list_len_id8639 = fptoui double %list_value8558 to i32
  %list_length_ptr_base8640 = load ptr, ptr @pyib_list_lengths, align 8
  %148 = sext i32 %list_len_id8639 to i64
  %list_length_ptr8641 = getelementptr inbounds i32, ptr %list_length_ptr_base8640, i64 %148
  %list_len8642 = load i32, ptr %list_length_ptr8641, align 4
  %cond10893 = icmp eq i32 %list_len8642, 0
  br i1 %cond10893, label %print_tuple_close8669, label %print_list_value8652.peel

print_list_value8652.peel:                        ; preds = %print_tuple8587
  %list_value_base_slot_base8655.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8656.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base8655.peel, i64 %148
  %list_value_base8657.peel = load ptr, ptr %list_value_base_slot8656.peel, align 8
  %list_value8663.peel = load double, ptr %list_value_base8657.peel, align 8
  %print_inline_number_call8665.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8663.peel)
  %cond10894 = icmp eq i32 %list_len8642, 1
  br i1 %cond10894, label %print_tuple_single_comma8668, label %print_list_body8645

print_dict8588:                                   ; preds = %for1046_yield
  %putchar10476 = tail call i32 @putchar(i32 123)
  unreachable

print_number8589:                                 ; preds = %for1046_yield
  %print_number_call8716 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value8558)
  br label %print_after8590

print_after8590:                                  ; preds = %for1046_yield, %print_number8589, %print_tuple_close8669, %print_list_after8615, %print_false8602, %print_true8601
  %iter_has_next8536 = fcmp olt double %iter_next8537, %list_iter_len_f648519
  br i1 %iter_has_next8536, label %for1046_yield, label %b1070

print_true8601:                                   ; preds = %print_bool8584
  %puts10485 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after8590

print_false8602:                                  ; preds = %print_bool8584
  %puts10484 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after8590

print_list_body8614:                              ; preds = %print_list_value8621.peel, %print_list_body8614
  %storemerge1048210814 = phi i32 [ %print_list_next8636, %print_list_body8614 ], [ 1, %print_list_value8621.peel ]
  %print_list_comma_call8622 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base8624 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8625 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8624, i64 %147
  %list_value_base8626 = load ptr, ptr %list_value_base_slot8625, align 8
  %149 = sext i32 %storemerge1048210814 to i64
  %list_value_ptr8627 = getelementptr inbounds double, ptr %list_value_base8626, i64 %149
  %list_value8632 = load double, ptr %list_value_ptr8627, align 8
  %print_inline_number_call8634 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8632)
  %print_list_next8636 = add nuw i32 %storemerge1048210814, 1
  %print_list_keep_going8617 = icmp ult i32 %print_list_next8636, %list_len8611
  br i1 %print_list_keep_going8617, label %print_list_body8614, label %print_list_after8615, !llvm.loop !29

print_list_after8615:                             ; preds = %print_list_body8614, %print_list_value8621.peel, %print_list8586
  %puts10483 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after8590

print_list_body8645:                              ; preds = %print_list_value8652.peel, %print_list_body8645
  %storemerge1047810812 = phi i32 [ %print_list_next8667, %print_list_body8645 ], [ 1, %print_list_value8652.peel ]
  %print_list_comma_call8653 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base8655 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8656 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8655, i64 %148
  %list_value_base8657 = load ptr, ptr %list_value_base_slot8656, align 8
  %150 = sext i32 %storemerge1047810812 to i64
  %list_value_ptr8658 = getelementptr inbounds double, ptr %list_value_base8657, i64 %150
  %list_value8663 = load double, ptr %list_value_ptr8658, align 8
  %print_inline_number_call8665 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8663)
  %print_list_next8667 = add nuw i32 %storemerge1047810812, 1
  %print_list_keep_going8648 = icmp ult i32 %print_list_next8667, %list_len8642
  br i1 %print_list_keep_going8648, label %print_list_body8645, label %print_tuple_close8669, !llvm.loop !30

print_tuple_single_comma8668:                     ; preds = %print_list_value8652.peel
  %putchar10479 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close8669

print_tuple_close8669:                            ; preds = %print_list_body8645, %print_tuple8587, %print_tuple_single_comma8668
  %puts10480 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after8590

list_table_grow8789:                              ; preds = %b1070
  %list_table_is_empty8791 = icmp eq i32 %list_table_capacity8787, 0
  %list_table_doubled8792 = shl i32 %list_table_capacity8787, 1
  %list_table_new_capacity8793 = select i1 %list_table_is_empty8791, i32 256, i32 %list_table_doubled8792
  %list_table_ptr_bytes8794 = shl i32 %list_table_new_capacity8793, 3
  %list_table_i32_bytes8795 = shl i32 %list_table_new_capacity8793, 2
  %list_table_old8796 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new8797 = tail call ptr @realloc(ptr %list_table_old8796, i32 %list_table_ptr_bytes8794)
  store ptr %list_table_new8797, ptr @pyib_list_value_ptrs, align 8
  %list_table_old8798 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new8799 = tail call ptr @realloc(ptr %list_table_old8798, i32 %list_table_ptr_bytes8794)
  store ptr %list_table_new8799, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old8800 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new8801 = tail call ptr @realloc(ptr %list_table_old8800, i32 %list_table_i32_bytes8795)
  store ptr %list_table_new8801, ptr @pyib_list_lengths, align 8
  %list_table_old8802 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new8803 = tail call ptr @realloc(ptr %list_table_old8802, i32 %list_table_i32_bytes8795)
  store ptr %list_table_new8803, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity8793, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after8790

list_table_grow_after8790:                        ; preds = %list_table_grow8789, %b1070
  %list_length_ptr_base8804 = load ptr, ptr @pyib_list_lengths, align 8
  %151 = sext i32 %list_id8785 to i64
  %list_length_ptr8805 = getelementptr inbounds i32, ptr %list_length_ptr_base8804, i64 %151
  store i32 0, ptr %list_length_ptr8805, align 4
  %list_capacity_ptr_base8806 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr8807 = getelementptr inbounds i32, ptr %list_capacity_ptr_base8806, i64 %151
  store i32 8, ptr %list_capacity_ptr8807, align 4
  %list_values_alloc8808 = tail call ptr @malloc(i32 64)
  %list_tags_alloc8809 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base8810 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot8811 = getelementptr inbounds ptr, ptr %list_value_base_slot_base8810, i64 %151
  %list_tag_base_slot_base8812 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot8813 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base8812, i64 %151
  store ptr %list_values_alloc8808, ptr %list_value_base_slot8811, align 8
  store ptr %list_tags_alloc8809, ptr %list_tag_base_slot8813, align 8
  %list_length_ptr_base8893 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8894 = getelementptr inbounds i32, ptr %list_length_ptr_base8893, i64 %151
  %list_len8895 = load i32, ptr %list_length_ptr8894, align 4
  %len_f648896 = uitofp i32 %list_len8895 to double
  %print_number_call9039 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f648896)
  %list_length_ptr_base9083 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9084 = getelementptr inbounds i32, ptr %list_length_ptr_base9083, i64 %15
  %list_len9085 = load i32, ptr %list_length_ptr9084, align 4
  %clamped_end_hi9107 = tail call i32 @llvm.smin.i32(i32 %list_len9085, i32 30)
  %list_id9108 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9109 = add i32 %list_id9108, 1
  store i32 %next_list_id9109, ptr @pyib_next_list_id, align 4
  %list_table_capacity9110 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9111.not = icmp ult i32 %list_id9108, %list_table_capacity9110
  br i1 %list_table_needs_growth9111.not, label %list_table_grow_after9113, label %list_table_grow9112

list_table_grow9112:                              ; preds = %list_table_grow_after8790
  %list_table_is_empty9114 = icmp eq i32 %list_table_capacity9110, 0
  %list_table_doubled9115 = shl i32 %list_table_capacity9110, 1
  %list_table_new_capacity9116 = select i1 %list_table_is_empty9114, i32 256, i32 %list_table_doubled9115
  %list_table_ptr_bytes9117 = shl i32 %list_table_new_capacity9116, 3
  %list_table_i32_bytes9118 = shl i32 %list_table_new_capacity9116, 2
  %list_table_old9119 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9120 = tail call ptr @realloc(ptr %list_table_old9119, i32 %list_table_ptr_bytes9117)
  store ptr %list_table_new9120, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9121 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9122 = tail call ptr @realloc(ptr %list_table_old9121, i32 %list_table_ptr_bytes9117)
  store ptr %list_table_new9122, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9123 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9124 = tail call ptr @realloc(ptr %list_table_old9123, i32 %list_table_i32_bytes9118)
  store ptr %list_table_new9124, ptr @pyib_list_lengths, align 8
  %list_table_old9125 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9126 = tail call ptr @realloc(ptr %list_table_old9125, i32 %list_table_i32_bytes9118)
  store ptr %list_table_new9126, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9116, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9113

list_table_grow_after9113:                        ; preds = %list_table_grow9112, %list_table_grow_after8790
  %list_length_ptr_base9127 = load ptr, ptr @pyib_list_lengths, align 8
  %152 = sext i32 %list_id9108 to i64
  %list_length_ptr9128 = getelementptr inbounds i32, ptr %list_length_ptr_base9127, i64 %152
  store i32 0, ptr %list_length_ptr9128, align 4
  %list_capacity_ptr_base9129 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9130 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9129, i64 %152
  store i32 8, ptr %list_capacity_ptr9130, align 4
  %list_values_alloc9131 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9132 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9133 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9134 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9133, i64 %152
  %list_tag_base_slot_base9135 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9136 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9135, i64 %152
  store ptr %list_values_alloc9131, ptr %list_value_base_slot9134, align 8
  store ptr %list_tags_alloc9132, ptr %list_tag_base_slot9136, align 8
  %slice_in_range_pos914310820 = icmp sgt i32 %list_len9085, 20
  br i1 %slice_in_range_pos914310820, label %slice_loop_body9140, label %slice_loop_after9141

slice_loop_body9140:                              ; preds = %list_table_grow_after9113, %list_grow_after9167
  %storemerge1046210821 = phi i32 [ %slice_next9192, %list_grow_after9167 ], [ 20, %list_table_grow_after9113 ]
  %list_value_base_slot_base9147 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9148 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9147, i64 %15
  %list_value_base9149 = load ptr, ptr %list_value_base_slot9148, align 8
  %153 = zext nneg i32 %storemerge1046210821 to i64
  %list_value_ptr9150 = getelementptr inbounds double, ptr %list_value_base9149, i64 %153
  %list_tag_base_slot_base9151 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9152 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9151, i64 %15
  %list_tag_base9153 = load ptr, ptr %list_tag_base_slot9152, align 8
  %list_tag_ptr9154 = getelementptr inbounds i32, ptr %list_tag_base9153, i64 %153
  %list_value9155 = load double, ptr %list_value_ptr9150, align 8
  %list_tag9156 = load i32, ptr %list_tag_ptr9154, align 4
  %list_length_ptr_base9158 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9159 = getelementptr inbounds i32, ptr %list_length_ptr_base9158, i64 %152
  %list_len9160 = load i32, ptr %list_length_ptr9159, align 4
  %list_capacity_ptr_base9162 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9163 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9162, i64 %152
  %list_capacity9164 = load i32, ptr %list_capacity_ptr9163, align 4
  %list_needs_growth9165.not = icmp ult i32 %list_len9160, %list_capacity9164
  br i1 %list_needs_growth9165.not, label %list_grow_after9167, label %list_grow9166

slice_loop_after9141:                             ; preds = %list_grow_after9167, %list_table_grow_after9113
  %list_length_ptr_base9216 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9217 = getelementptr inbounds i32, ptr %list_length_ptr_base9216, i64 %152
  %list_len9218 = load i32, ptr %list_length_ptr9217, align 4
  %len_f649219 = uitofp i32 %list_len9218 to double
  %print_number_call9362 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f649219)
  %list_length_ptr_base9406 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9407 = getelementptr inbounds i32, ptr %list_length_ptr_base9406, i64 %15
  %list_len9408 = load i32, ptr %list_length_ptr9407, align 4
  %clamped_end_hi9430 = tail call i32 @llvm.smin.i32(i32 %list_len9408, i32 20)
  %list_id9431 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9432 = add i32 %list_id9431, 1
  store i32 %next_list_id9432, ptr @pyib_next_list_id, align 4
  %list_table_capacity9433 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth9434.not = icmp ult i32 %list_id9431, %list_table_capacity9433
  br i1 %list_table_needs_growth9434.not, label %list_table_grow_after9436, label %list_table_grow9435

list_grow9166:                                    ; preds = %slice_loop_body9140
  %list_capacity_doubled9168 = shl i32 %list_capacity9164, 1
  %list_required_capacity9169 = add i32 %list_len9160, 1
  %list_new_capacity9171 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled9168, i32 %list_required_capacity9169)
  %list_value_bytes9172 = shl i32 %list_new_capacity9171, 3
  %list_tag_bytes9173 = shl i32 %list_new_capacity9171, 2
  %list_value_base_slot9175 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9147, i64 %152
  %list_tag_base_slot9177 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9151, i64 %152
  %old_list_values9178 = load ptr, ptr %list_value_base_slot9175, align 8
  %old_list_tags9179 = load ptr, ptr %list_tag_base_slot9177, align 8
  %new_list_values9180 = tail call ptr @realloc(ptr %old_list_values9178, i32 %list_value_bytes9172)
  %new_list_tags9181 = tail call ptr @realloc(ptr %old_list_tags9179, i32 %list_tag_bytes9173)
  store ptr %new_list_values9180, ptr %list_value_base_slot9175, align 8
  store ptr %new_list_tags9181, ptr %list_tag_base_slot9177, align 8
  store i32 %list_new_capacity9171, ptr %list_capacity_ptr9163, align 4
  br label %list_grow_after9167

list_grow_after9167:                              ; preds = %list_grow9166, %slice_loop_body9140
  %list_value_base_slot_base9183 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9184 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9183, i64 %152
  %list_value_base9185 = load ptr, ptr %list_value_base_slot9184, align 8
  %154 = sext i32 %list_len9160 to i64
  %list_value_ptr9186 = getelementptr inbounds double, ptr %list_value_base9185, i64 %154
  %list_tag_base_slot_base9187 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9188 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9187, i64 %152
  %list_tag_base9189 = load ptr, ptr %list_tag_base_slot9188, align 8
  %list_tag_ptr9190 = getelementptr inbounds i32, ptr %list_tag_base9189, i64 %154
  store double %list_value9155, ptr %list_value_ptr9186, align 8
  store i32 %list_tag9156, ptr %list_tag_ptr9190, align 4
  %list_len_inc9191 = add i32 %list_len9160, 1
  store i32 %list_len_inc9191, ptr %list_length_ptr9159, align 4
  %slice_next9192 = add nuw nsw i32 %storemerge1046210821, 1
  %slice_in_range_pos9143 = icmp slt i32 %slice_next9192, %clamped_end_hi9107
  br i1 %slice_in_range_pos9143, label %slice_loop_body9140, label %slice_loop_after9141

list_table_grow9435:                              ; preds = %slice_loop_after9141
  %list_table_is_empty9437 = icmp eq i32 %list_table_capacity9433, 0
  %list_table_doubled9438 = shl i32 %list_table_capacity9433, 1
  %list_table_new_capacity9439 = select i1 %list_table_is_empty9437, i32 256, i32 %list_table_doubled9438
  %list_table_ptr_bytes9440 = shl i32 %list_table_new_capacity9439, 3
  %list_table_i32_bytes9441 = shl i32 %list_table_new_capacity9439, 2
  %list_table_old9442 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new9443 = tail call ptr @realloc(ptr %list_table_old9442, i32 %list_table_ptr_bytes9440)
  store ptr %list_table_new9443, ptr @pyib_list_value_ptrs, align 8
  %list_table_old9444 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new9445 = tail call ptr @realloc(ptr %list_table_old9444, i32 %list_table_ptr_bytes9440)
  store ptr %list_table_new9445, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old9446 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new9447 = tail call ptr @realloc(ptr %list_table_old9446, i32 %list_table_i32_bytes9441)
  store ptr %list_table_new9447, ptr @pyib_list_lengths, align 8
  %list_table_old9448 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new9449 = tail call ptr @realloc(ptr %list_table_old9448, i32 %list_table_i32_bytes9441)
  store ptr %list_table_new9449, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity9439, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after9436

list_table_grow_after9436:                        ; preds = %list_table_grow9435, %slice_loop_after9141
  %list_length_ptr_base9450 = load ptr, ptr @pyib_list_lengths, align 8
  %155 = sext i32 %list_id9431 to i64
  %list_length_ptr9451 = getelementptr inbounds i32, ptr %list_length_ptr_base9450, i64 %155
  store i32 0, ptr %list_length_ptr9451, align 4
  %list_capacity_ptr_base9452 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9453 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9452, i64 %155
  store i32 8, ptr %list_capacity_ptr9453, align 4
  %list_values_alloc9454 = tail call ptr @malloc(i32 64)
  %list_tags_alloc9455 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base9456 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9457 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9456, i64 %155
  %list_tag_base_slot_base9458 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9459 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9458, i64 %155
  store ptr %list_values_alloc9454, ptr %list_value_base_slot9457, align 8
  store ptr %list_tags_alloc9455, ptr %list_tag_base_slot9459, align 8
  %slice_in_range_pos946610822 = icmp sgt i32 %list_len9408, 5
  br i1 %slice_in_range_pos946610822, label %slice_loop_body9463, label %slice_loop_after9464

slice_loop_body9463:                              ; preds = %list_table_grow_after9436, %list_grow_after9490
  %storemerge1046310823 = phi i32 [ %slice_next9515, %list_grow_after9490 ], [ 5, %list_table_grow_after9436 ]
  %list_value_base_slot_base9470 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9471 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9470, i64 %15
  %list_value_base9472 = load ptr, ptr %list_value_base_slot9471, align 8
  %156 = zext nneg i32 %storemerge1046310823 to i64
  %list_value_ptr9473 = getelementptr inbounds double, ptr %list_value_base9472, i64 %156
  %list_tag_base_slot_base9474 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9475 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9474, i64 %15
  %list_tag_base9476 = load ptr, ptr %list_tag_base_slot9475, align 8
  %list_tag_ptr9477 = getelementptr inbounds i32, ptr %list_tag_base9476, i64 %156
  %list_value9478 = load double, ptr %list_value_ptr9473, align 8
  %list_tag9479 = load i32, ptr %list_tag_ptr9477, align 4
  %list_length_ptr_base9481 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9482 = getelementptr inbounds i32, ptr %list_length_ptr_base9481, i64 %155
  %list_len9483 = load i32, ptr %list_length_ptr9482, align 4
  %list_capacity_ptr_base9485 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr9486 = getelementptr inbounds i32, ptr %list_capacity_ptr_base9485, i64 %155
  %list_capacity9487 = load i32, ptr %list_capacity_ptr9486, align 4
  %list_needs_growth9488.not = icmp ult i32 %list_len9483, %list_capacity9487
  br i1 %list_needs_growth9488.not, label %list_grow_after9490, label %list_grow9489

slice_loop_after9464:                             ; preds = %list_grow_after9490, %list_table_grow_after9436
  %list_length_ptr_base9539 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9540 = getelementptr inbounds i32, ptr %list_length_ptr_base9539, i64 %155
  %list_len9541 = load i32, ptr %list_length_ptr9540, align 4
  %len_f649542 = uitofp i32 %list_len9541 to double
  %print_number_call9685 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f649542)
  %list_length_ptr_base9709 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr9710 = getelementptr inbounds i32, ptr %list_length_ptr_base9709, i64 %155
  %list_len9711 = load i32, ptr %list_length_ptr9710, align 4
  %list_iter_len_f649712 = uitofp i32 %list_len9711 to double
  %iter_has_next972910831.not = icmp eq i32 %list_len9711, 0
  br i1 %iter_has_next972910831.not, label %b1214, label %for1190_yield.lr.ph

for1190_yield.lr.ph:                              ; preds = %slice_loop_after9464
  %157 = sext i32 %list_id9431 to i64
  br label %for1190_yield

list_grow9489:                                    ; preds = %slice_loop_body9463
  %list_capacity_doubled9491 = shl i32 %list_capacity9487, 1
  %list_required_capacity9492 = add i32 %list_len9483, 1
  %list_new_capacity9494 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled9491, i32 %list_required_capacity9492)
  %list_value_bytes9495 = shl i32 %list_new_capacity9494, 3
  %list_tag_bytes9496 = shl i32 %list_new_capacity9494, 2
  %list_value_base_slot9498 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9470, i64 %155
  %list_tag_base_slot9500 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9474, i64 %155
  %old_list_values9501 = load ptr, ptr %list_value_base_slot9498, align 8
  %old_list_tags9502 = load ptr, ptr %list_tag_base_slot9500, align 8
  %new_list_values9503 = tail call ptr @realloc(ptr %old_list_values9501, i32 %list_value_bytes9495)
  %new_list_tags9504 = tail call ptr @realloc(ptr %old_list_tags9502, i32 %list_tag_bytes9496)
  store ptr %new_list_values9503, ptr %list_value_base_slot9498, align 8
  store ptr %new_list_tags9504, ptr %list_tag_base_slot9500, align 8
  store i32 %list_new_capacity9494, ptr %list_capacity_ptr9486, align 4
  br label %list_grow_after9490

list_grow_after9490:                              ; preds = %list_grow9489, %slice_loop_body9463
  %list_value_base_slot_base9506 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9507 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9506, i64 %155
  %list_value_base9508 = load ptr, ptr %list_value_base_slot9507, align 8
  %158 = sext i32 %list_len9483 to i64
  %list_value_ptr9509 = getelementptr inbounds double, ptr %list_value_base9508, i64 %158
  %list_tag_base_slot_base9510 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9511 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9510, i64 %155
  %list_tag_base9512 = load ptr, ptr %list_tag_base_slot9511, align 8
  %list_tag_ptr9513 = getelementptr inbounds i32, ptr %list_tag_base9512, i64 %158
  store double %list_value9478, ptr %list_value_ptr9509, align 8
  store i32 %list_tag9479, ptr %list_tag_ptr9513, align 4
  %list_len_inc9514 = add i32 %list_len9483, 1
  store i32 %list_len_inc9514, ptr %list_length_ptr9482, align 4
  %slice_next9515 = add nuw nsw i32 %storemerge1046310823, 1
  %slice_in_range_pos9466 = icmp slt i32 %slice_next9515, %clamped_end_hi9430
  br i1 %slice_in_range_pos9466, label %slice_loop_body9463, label %slice_loop_after9464

for1190_yield:                                    ; preds = %for1190_yield.lr.ph, %print_after9783
  %iter_next97301083010832 = phi double [ 0.000000e+00, %for1190_yield.lr.ph ], [ %iter_next9730, %print_after9783 ]
  %iter_next9730 = fadd double %iter_next97301083010832, 1.000000e+00
  %list_iter_index9741 = fptoui double %iter_next97301083010832 to i32
  %list_value_base_slot_base9743 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9744 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9743, i64 %157
  %list_value_base9745 = load ptr, ptr %list_value_base_slot9744, align 8
  %159 = sext i32 %list_iter_index9741 to i64
  %list_value_ptr9746 = getelementptr inbounds double, ptr %list_value_base9745, i64 %159
  %list_tag_base_slot_base9747 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot9748 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base9747, i64 %157
  %list_tag_base9749 = load ptr, ptr %list_tag_base_slot9748, align 8
  %list_tag_ptr9750 = getelementptr inbounds i32, ptr %list_tag_base9749, i64 %159
  %list_value9751 = load double, ptr %list_value_ptr9746, align 8
  %list_tag9752 = load i32, ptr %list_tag_ptr9750, align 4
  switch i32 %list_tag9752, label %print_number9782 [
    i32 1, label %print_bool9777
    i32 5, label %print_list9779
    i32 7, label %print_tuple9780
    i32 6, label %print_dict9781
    i32 4, label %print_after9783
  ]

print_bool9777:                                   ; preds = %for1190_yield
  %bool_true9793 = fcmp ueq double %list_value9751, 0.000000e+00
  br i1 %bool_true9793, label %print_false9795, label %print_true9794

print_list9779:                                   ; preds = %for1190_yield
  %putchar10469 = tail call i32 @putchar(i32 91)
  %list_len_id9801 = fptoui double %list_value9751 to i32
  %list_length_ptr_base9802 = load ptr, ptr @pyib_list_lengths, align 8
  %160 = sext i32 %list_len_id9801 to i64
  %list_length_ptr9803 = getelementptr inbounds i32, ptr %list_length_ptr_base9802, i64 %160
  %list_len9804 = load i32, ptr %list_length_ptr9803, align 4
  %print_list_keep_going981010827.not = icmp eq i32 %list_len9804, 0
  br i1 %print_list_keep_going981010827.not, label %print_list_after9808, label %print_list_value9814.peel

print_list_value9814.peel:                        ; preds = %print_list9779
  %list_value_base_slot_base9817.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9818.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base9817.peel, i64 %160
  %list_value_base9819.peel = load ptr, ptr %list_value_base_slot9818.peel, align 8
  %list_value9825.peel = load double, ptr %list_value_base9819.peel, align 8
  %print_inline_number_call9827.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value9825.peel)
  %print_list_keep_going9810.peel.not = icmp eq i32 %list_len9804, 1
  br i1 %print_list_keep_going9810.peel.not, label %print_list_after9808, label %print_list_body9807

print_tuple9780:                                  ; preds = %for1190_yield
  %putchar10466 = tail call i32 @putchar(i32 40)
  %list_len_id9832 = fptoui double %list_value9751 to i32
  %list_length_ptr_base9833 = load ptr, ptr @pyib_list_lengths, align 8
  %161 = sext i32 %list_len_id9832 to i64
  %list_length_ptr9834 = getelementptr inbounds i32, ptr %list_length_ptr_base9833, i64 %161
  %list_len9835 = load i32, ptr %list_length_ptr9834, align 4
  %cond10895 = icmp eq i32 %list_len9835, 0
  br i1 %cond10895, label %print_tuple_close9862, label %print_list_value9845.peel

print_list_value9845.peel:                        ; preds = %print_tuple9780
  %list_value_base_slot_base9848.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9849.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base9848.peel, i64 %161
  %list_value_base9850.peel = load ptr, ptr %list_value_base_slot9849.peel, align 8
  %list_value9856.peel = load double, ptr %list_value_base9850.peel, align 8
  %print_inline_number_call9858.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value9856.peel)
  %cond10896 = icmp eq i32 %list_len9835, 1
  br i1 %cond10896, label %print_tuple_single_comma9861, label %print_list_body9838

print_dict9781:                                   ; preds = %for1190_yield
  %putchar = tail call i32 @putchar(i32 123)
  unreachable

print_number9782:                                 ; preds = %for1190_yield
  %print_number_call9909 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value9751)
  br label %print_after9783

print_after9783:                                  ; preds = %for1190_yield, %print_number9782, %print_tuple_close9862, %print_list_after9808, %print_false9795, %print_true9794
  %iter_has_next9729 = fcmp olt double %iter_next9730, %list_iter_len_f649712
  br i1 %iter_has_next9729, label %for1190_yield, label %b1214

print_true9794:                                   ; preds = %print_bool9777
  %puts10473 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.663)
  br label %print_after9783

print_false9795:                                  ; preds = %print_bool9777
  %puts10472 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.662)
  br label %print_after9783

print_list_body9807:                              ; preds = %print_list_value9814.peel, %print_list_body9807
  %storemerge1047010828 = phi i32 [ %print_list_next9829, %print_list_body9807 ], [ 1, %print_list_value9814.peel ]
  %print_list_comma_call9815 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base9817 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9818 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9817, i64 %160
  %list_value_base9819 = load ptr, ptr %list_value_base_slot9818, align 8
  %162 = sext i32 %storemerge1047010828 to i64
  %list_value_ptr9820 = getelementptr inbounds double, ptr %list_value_base9819, i64 %162
  %list_value9825 = load double, ptr %list_value_ptr9820, align 8
  %print_inline_number_call9827 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value9825)
  %print_list_next9829 = add nuw i32 %storemerge1047010828, 1
  %print_list_keep_going9810 = icmp ult i32 %print_list_next9829, %list_len9804
  br i1 %print_list_keep_going9810, label %print_list_body9807, label %print_list_after9808, !llvm.loop !31

print_list_after9808:                             ; preds = %print_list_body9807, %print_list_value9814.peel, %print_list9779
  %puts10471 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.661)
  br label %print_after9783

print_list_body9838:                              ; preds = %print_list_value9845.peel, %print_list_body9838
  %storemerge1046710825 = phi i32 [ %print_list_next9860, %print_list_body9838 ], [ 1, %print_list_value9845.peel ]
  %print_list_comma_call9846 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base_slot_base9848 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot9849 = getelementptr inbounds ptr, ptr %list_value_base_slot_base9848, i64 %161
  %list_value_base9850 = load ptr, ptr %list_value_base_slot9849, align 8
  %163 = sext i32 %storemerge1046710825 to i64
  %list_value_ptr9851 = getelementptr inbounds double, ptr %list_value_base9850, i64 %163
  %list_value9856 = load double, ptr %list_value_ptr9851, align 8
  %print_inline_number_call9858 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value9856)
  %print_list_next9860 = add nuw i32 %storemerge1046710825, 1
  %print_list_keep_going9841 = icmp ult i32 %print_list_next9860, %list_len9835
  br i1 %print_list_keep_going9841, label %print_list_body9838, label %print_tuple_close9862, !llvm.loop !32

print_tuple_single_comma9861:                     ; preds = %print_list_value9845.peel
  %putchar10468 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close9862

print_tuple_close9862:                            ; preds = %print_list_body9838, %print_tuple9780, %print_tuple_single_comma9861
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.660)
  br label %print_after9783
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
