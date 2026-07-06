; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@list_comma.590 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.591 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.600 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.675 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.676 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.677 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.678 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.679 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define internal fastcc void @py_main() unnamed_addr {
entry:
  %list_id = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id = add i32 %list_id, 1
  store i32 %next_list_id, ptr @pyib_next_list_id, align 4
  %0 = sext i32 %list_id to i64
  %list_length_ptr = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %0
  store i32 0, ptr %list_length_ptr, align 4
  %list_capacity_ptr = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %0
  store i32 8, ptr %list_capacity_ptr, align 4
  %list_values_alloc = tail call ptr @malloc(i32 64)
  %list_tags_alloc = tail call ptr @malloc(i32 32)
  %list_value_base_slot = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_tag_base_slot = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  store ptr %list_values_alloc, ptr %list_value_base_slot, align 8
  store ptr %list_tags_alloc, ptr %list_tag_base_slot, align 8
  %list_id2 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3 = add i32 %list_id2, 1
  store i32 %next_list_id3, ptr @pyib_next_list_id, align 4
  %1 = sext i32 %list_id2 to i64
  %list_length_ptr4 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %1
  store i32 0, ptr %list_length_ptr4, align 4
  %list_capacity_ptr5 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %1
  store i32 8, ptr %list_capacity_ptr5, align 4
  %list_values_alloc6 = tail call ptr @malloc(i32 64)
  %list_tags_alloc7 = tail call ptr @malloc(i32 32)
  %list_value_base_slot8 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %1
  %list_tag_base_slot9 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %1
  store ptr %list_values_alloc6, ptr %list_value_base_slot8, align 8
  store ptr %list_tags_alloc7, ptr %list_tag_base_slot9, align 8
  %list_len = load i32, ptr %list_length_ptr4, align 4
  %list_capacity = load i32, ptr %list_capacity_ptr5, align 4
  %list_needs_growth.not = icmp ult i32 %list_len, %list_capacity
  br i1 %list_needs_growth.not, label %list_grow_after, label %list_grow

b76:                                              ; preds = %print_after572, %slice_loop_after
  %list_len732 = load i32, ptr %list_length_ptr367, align 4
  %list_id755 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id756 = add i32 %list_id755, 1
  store i32 %next_list_id756, ptr @pyib_next_list_id, align 4
  %2 = sext i32 %list_id755 to i64
  %list_length_ptr757 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %2
  store i32 0, ptr %list_length_ptr757, align 4
  %list_capacity_ptr758 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %2
  store i32 8, ptr %list_capacity_ptr758, align 4
  %list_values_alloc759 = tail call ptr @malloc(i32 64)
  %list_tags_alloc760 = tail call ptr @malloc(i32 32)
  %list_value_base_slot761 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %2
  %list_tag_base_slot762 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %2
  store ptr %list_values_alloc759, ptr %list_value_base_slot761, align 8
  store ptr %list_tags_alloc760, ptr %list_tag_base_slot762, align 8
  %slice_in_range_pos7699642 = icmp sgt i32 %list_len732, 3
  br i1 %slice_in_range_pos7699642, label %slice_loop_body766.lr.ph, label %slice_loop_after767

slice_loop_body766.lr.ph:                         ; preds = %b76
  %list_value_base_slot773 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot776 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body766

b144:                                             ; preds = %print_after1063, %slice_loop_after767
  %list_len1223 = load i32, ptr %list_length_ptr367, align 4
  %clamped_end_hi1245 = tail call i32 @llvm.smin.i32(i32 %list_len1223, i32 6)
  %list_id1246 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1247 = add i32 %list_id1246, 1
  store i32 %next_list_id1247, ptr @pyib_next_list_id, align 4
  %3 = sext i32 %list_id1246 to i64
  %list_length_ptr1248 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %3
  store i32 0, ptr %list_length_ptr1248, align 4
  %list_capacity_ptr1249 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %3
  store i32 8, ptr %list_capacity_ptr1249, align 4
  %list_values_alloc1250 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1251 = tail call ptr @malloc(i32 32)
  %list_value_base_slot1252 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %3
  %list_tag_base_slot1253 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %3
  store ptr %list_values_alloc1250, ptr %list_value_base_slot1252, align 8
  store ptr %list_tags_alloc1251, ptr %list_tag_base_slot1253, align 8
  %slice_in_range_pos12609652 = icmp sgt i32 %list_len1223, 0
  br i1 %slice_in_range_pos12609652, label %slice_loop_body1257.lr.ph, label %slice_loop_after1258

slice_loop_body1257.lr.ph:                        ; preds = %b144
  %list_value_base_slot1264 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot1267 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body1257

b212:                                             ; preds = %print_after1554, %slice_loop_after1258
  %list_len1714 = load i32, ptr %list_length_ptr367, align 4
  %clamped_end_hi1736 = tail call i32 @llvm.smin.i32(i32 %list_len1714, i32 7)
  %list_id1737 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1738 = add i32 %list_id1737, 1
  store i32 %next_list_id1738, ptr @pyib_next_list_id, align 4
  %4 = sext i32 %list_id1737 to i64
  %list_length_ptr1739 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %4
  store i32 0, ptr %list_length_ptr1739, align 4
  %list_capacity_ptr1740 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %4
  store i32 8, ptr %list_capacity_ptr1740, align 4
  %list_values_alloc1741 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1742 = tail call ptr @malloc(i32 32)
  %list_value_base_slot1743 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %4
  %list_tag_base_slot1744 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %4
  store ptr %list_values_alloc1741, ptr %list_value_base_slot1743, align 8
  store ptr %list_tags_alloc1742, ptr %list_tag_base_slot1744, align 8
  %slice_in_range_pos17519662 = icmp sgt i32 %list_len1714, 2
  br i1 %slice_in_range_pos17519662, label %slice_loop_body1748.lr.ph, label %slice_loop_after1749

slice_loop_body1748.lr.ph:                        ; preds = %b212
  %list_value_base_slot1755 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot1758 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body1748

b280:                                             ; preds = %print_after2045, %slice_loop_after1749
  %list_len2225 = load i32, ptr %list_length_ptr367, align 4
  %clamped_end_hi2247 = tail call i32 @llvm.smin.i32(i32 %list_len2225, i32 9)
  %list_id2248 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2249 = add i32 %list_id2248, 1
  store i32 %next_list_id2249, ptr @pyib_next_list_id, align 4
  %5 = sext i32 %list_id2248 to i64
  %list_length_ptr2250 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %5
  store i32 0, ptr %list_length_ptr2250, align 4
  %list_capacity_ptr2251 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %5
  store i32 8, ptr %list_capacity_ptr2251, align 4
  %list_values_alloc2252 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2253 = tail call ptr @malloc(i32 32)
  %list_value_base_slot2254 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %5
  %list_tag_base_slot2255 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %5
  store ptr %list_values_alloc2252, ptr %list_value_base_slot2254, align 8
  store ptr %list_tags_alloc2253, ptr %list_tag_base_slot2255, align 8
  %slice_in_range_pos22629672 = icmp sgt i32 %list_len2225, 1
  br i1 %slice_in_range_pos22629672, label %slice_loop_body2259.lr.ph, label %slice_loop_after2260

slice_loop_body2259.lr.ph:                        ; preds = %b280
  %list_value_base_slot2266 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot2269 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body2259

b354:                                             ; preds = %print_after2556, %slice_loop_after2260
  %list_len2742 = load i32, ptr %list_length_ptr367, align 4
  %list_id2772 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2773 = add i32 %list_id2772, 1
  store i32 %next_list_id2773, ptr @pyib_next_list_id, align 4
  %6 = sext i32 %list_id2772 to i64
  %list_length_ptr2774 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %6
  store i32 0, ptr %list_length_ptr2774, align 4
  %list_capacity_ptr2775 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %6
  store i32 8, ptr %list_capacity_ptr2775, align 4
  %list_values_alloc2776 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2777 = tail call ptr @malloc(i32 32)
  %list_value_base_slot2778 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_tag_base_slot2779 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %6
  store ptr %list_values_alloc2776, ptr %list_value_base_slot2778, align 8
  store ptr %list_tags_alloc2777, ptr %list_tag_base_slot2779, align 8
  %slice_in_range_pos27879682 = icmp sgt i32 %list_len2742, 0
  br i1 %slice_in_range_pos27879682, label %slice_loop_body2784.lr.ph, label %slice_loop_after2785

slice_loop_body2784.lr.ph:                        ; preds = %b354
  %list_value_base_slot2791 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot2794 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body2784

b428:                                             ; preds = %print_after3081, %slice_loop_after2785
  %list_len3267 = load i32, ptr %list_length_ptr367, align 4
  %clamped_end_hi3296 = tail call i32 @llvm.smin.i32(i32 %list_len3267, i32 -1)
  %list_id3297 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3298 = add i32 %list_id3297, 1
  store i32 %next_list_id3298, ptr @pyib_next_list_id, align 4
  %7 = sext i32 %list_id3297 to i64
  %list_length_ptr3299 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %7
  store i32 0, ptr %list_length_ptr3299, align 4
  %list_capacity_ptr3300 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %7
  store i32 8, ptr %list_capacity_ptr3300, align 4
  %list_values_alloc3301 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3302 = tail call ptr @malloc(i32 32)
  %list_value_base_slot3303 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %7
  %list_tag_base_slot3304 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %7
  store ptr %list_values_alloc3301, ptr %list_value_base_slot3303, align 8
  store ptr %list_tags_alloc3302, ptr %list_tag_base_slot3304, align 8
  %len_f643268 = uitofp i32 %list_len3267 to double
  %default_start_sub3272 = fadd double %len_f643268, -1.000000e+00
  %start_negative3276 = fcmp olt double %default_start_sub3272, 0.000000e+00
  %start_plus_len3277 = select i1 %start_negative3276, double %len_f643268, double -0.000000e+00
  %adjusted_start3278 = fadd double %default_start_sub3272, %start_plus_len3277
  %actual_start3279 = fptosi double %adjusted_start3278 to i32
  %clamped_start3281 = tail call i32 @llvm.smax.i32(i32 %actual_start3279, i32 0)
  %list_value_base_slot3316 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot3319 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body3309

b502:                                             ; preds = %print_after3606, %slice_loop_after3310
  %list_len3792 = load i32, ptr %list_length_ptr367, align 4
  %clamped_end_hi3821 = tail call i32 @llvm.smin.i32(i32 %list_len3792, i32 2)
  %list_id3822 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3823 = add i32 %list_id3822, 1
  store i32 %next_list_id3823, ptr @pyib_next_list_id, align 4
  %8 = sext i32 %list_id3822 to i64
  %list_length_ptr3824 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %8
  store i32 0, ptr %list_length_ptr3824, align 4
  %list_capacity_ptr3825 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %8
  store i32 8, ptr %list_capacity_ptr3825, align 4
  %list_values_alloc3826 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3827 = tail call ptr @malloc(i32 32)
  %list_value_base_slot3828 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %8
  %list_tag_base_slot3829 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %8
  store ptr %list_values_alloc3826, ptr %list_value_base_slot3828, align 8
  store ptr %list_tags_alloc3827, ptr %list_tag_base_slot3829, align 8
  %list_value_base_slot3841 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot3844 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body3834

b576:                                             ; preds = %print_after4131, %slice_loop_after3835
  %list_len4317 = load i32, ptr %list_length_ptr367, align 4
  %clamped_end_hi4346 = tail call i32 @llvm.smin.i32(i32 %list_len4317, i32 -1)
  %list_id4347 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4348 = add i32 %list_id4347, 1
  store i32 %next_list_id4348, ptr @pyib_next_list_id, align 4
  %9 = sext i32 %list_id4347 to i64
  %list_length_ptr4349 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %9
  store i32 0, ptr %list_length_ptr4349, align 4
  %list_capacity_ptr4350 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %9
  store i32 8, ptr %list_capacity_ptr4350, align 4
  %list_values_alloc4351 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4352 = tail call ptr @malloc(i32 32)
  %list_value_base_slot4353 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %9
  %list_tag_base_slot4354 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %9
  store ptr %list_values_alloc4351, ptr %list_value_base_slot4353, align 8
  store ptr %list_tags_alloc4352, ptr %list_tag_base_slot4354, align 8
  %list_value_base_slot4366 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot4369 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body4359

b650:                                             ; preds = %print_after4656, %slice_loop_after4360
  %list_len4842 = load i32, ptr %list_length_ptr367, align 4
  %len_f644843 = uitofp i32 %list_len4842 to double
  %default_start_sub4847 = fadd double %len_f644843, -1.000000e+00
  %start_negative4851 = fcmp olt double %default_start_sub4847, 0.000000e+00
  %start_plus_len4852 = select i1 %start_negative4851, double %len_f644843, double -0.000000e+00
  %adjusted_start4853 = fadd double %default_start_sub4847, %start_plus_len4852
  %actual_start4854 = fptosi double %adjusted_start4853 to i32
  %clamped_start4856 = tail call i32 @llvm.smax.i32(i32 %actual_start4854, i32 0)
  %clamped_end_hi4871 = tail call i32 @llvm.smin.i32(i32 %list_len4842, i32 4)
  %list_id4872 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4873 = add i32 %list_id4872, 1
  store i32 %next_list_id4873, ptr @pyib_next_list_id, align 4
  %10 = sext i32 %list_id4872 to i64
  %list_length_ptr4874 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %10
  store i32 0, ptr %list_length_ptr4874, align 4
  %list_capacity_ptr4875 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %10
  store i32 8, ptr %list_capacity_ptr4875, align 4
  %list_values_alloc4876 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4877 = tail call ptr @malloc(i32 32)
  %list_value_base_slot4878 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %10
  %list_tag_base_slot4879 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %10
  store ptr %list_values_alloc4876, ptr %list_value_base_slot4878, align 8
  store ptr %list_tags_alloc4877, ptr %list_tag_base_slot4879, align 8
  %slice_in_range_neg48889720 = icmp sgt i32 %clamped_start4856, %clamped_end_hi4871
  br i1 %slice_in_range_neg48889720, label %slice_loop_body4884.lr.ph, label %slice_loop_after4885

slice_loop_body4884.lr.ph:                        ; preds = %b650
  %list_value_base_slot4891 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot4894 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body4884

b724:                                             ; preds = %print_after5181, %slice_loop_after4885
  %list_len5341 = load i32, ptr %list_length_ptr367, align 4
  %adjusted_start53482 = add i32 %list_len5341, -5
  %clamped_start5351 = tail call i32 @llvm.smax.i32(i32 %adjusted_start53482, i32 0)
  %end_plus_len53563 = add i32 %list_len5341, -1
  %clamped_end_lo5361 = tail call i32 @llvm.smax.i32(i32 %end_plus_len53563, i32 0)
  %clamped_end_hi5363 = tail call i32 @llvm.smin.i32(i32 %clamped_end_lo5361, i32 %list_len5341)
  %list_id5364 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id5365 = add i32 %list_id5364, 1
  store i32 %next_list_id5365, ptr @pyib_next_list_id, align 4
  %11 = sext i32 %list_id5364 to i64
  %list_length_ptr5366 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %11
  store i32 0, ptr %list_length_ptr5366, align 4
  %list_capacity_ptr5367 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %11
  store i32 8, ptr %list_capacity_ptr5367, align 4
  %list_values_alloc5368 = tail call ptr @malloc(i32 64)
  %list_tags_alloc5369 = tail call ptr @malloc(i32 32)
  %list_value_base_slot5370 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %11
  %list_tag_base_slot5371 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %11
  store ptr %list_values_alloc5368, ptr %list_value_base_slot5370, align 8
  store ptr %list_tags_alloc5369, ptr %list_tag_base_slot5371, align 8
  %slice_in_range_pos53789730 = icmp slt i32 %clamped_start5351, %clamped_end_hi5363
  br i1 %slice_in_range_pos53789730, label %slice_loop_body5375.lr.ph, label %slice_loop_after5376

slice_loop_body5375.lr.ph:                        ; preds = %b724
  %list_value_base_slot5382 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot5385 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body5375

b792:                                             ; preds = %print_after5672, %slice_loop_after5376
  %list_len5832 = load i32, ptr %list_length_ptr367, align 4
  %adjusted_start58391 = add i32 %list_len5832, -3
  %clamped_start5842 = tail call i32 @llvm.smax.i32(i32 %adjusted_start58391, i32 0)
  %list_id5855 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id5856 = add i32 %list_id5855, 1
  store i32 %next_list_id5856, ptr @pyib_next_list_id, align 4
  %12 = sext i32 %list_id5855 to i64
  %list_length_ptr5857 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %12
  store i32 0, ptr %list_length_ptr5857, align 4
  %list_capacity_ptr5858 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %12
  store i32 8, ptr %list_capacity_ptr5858, align 4
  %list_values_alloc5859 = tail call ptr @malloc(i32 64)
  %list_tags_alloc5860 = tail call ptr @malloc(i32 32)
  %list_value_base_slot5861 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %12
  %list_tag_base_slot5862 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %12
  store ptr %list_values_alloc5859, ptr %list_value_base_slot5861, align 8
  store ptr %list_tags_alloc5860, ptr %list_tag_base_slot5862, align 8
  %slice_in_range_pos58699740 = icmp slt i32 %clamped_start5842, %list_len5832
  br i1 %slice_in_range_pos58699740, label %slice_loop_body5866.lr.ph, label %slice_loop_after5867

slice_loop_body5866.lr.ph:                        ; preds = %b792
  %list_value_base_slot5873 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot5876 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body5866

b860:                                             ; preds = %print_after6163, %slice_loop_after5867
  %list_len6323 = load i32, ptr %list_length_ptr367, align 4
  %end_plus_len63384 = add i32 %list_len6323, -4
  %clamped_end_lo6343 = tail call i32 @llvm.smax.i32(i32 %end_plus_len63384, i32 0)
  %clamped_end_hi6345 = tail call i32 @llvm.smin.i32(i32 %clamped_end_lo6343, i32 %list_len6323)
  %list_id6346 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id6347 = add i32 %list_id6346, 1
  store i32 %next_list_id6347, ptr @pyib_next_list_id, align 4
  %13 = sext i32 %list_id6346 to i64
  %list_length_ptr6348 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %13
  store i32 0, ptr %list_length_ptr6348, align 4
  %list_capacity_ptr6349 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %13
  store i32 8, ptr %list_capacity_ptr6349, align 4
  %list_values_alloc6350 = tail call ptr @malloc(i32 64)
  %list_tags_alloc6351 = tail call ptr @malloc(i32 32)
  %list_value_base_slot6352 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %13
  %list_tag_base_slot6353 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %13
  store ptr %list_values_alloc6350, ptr %list_value_base_slot6352, align 8
  store ptr %list_tags_alloc6351, ptr %list_tag_base_slot6353, align 8
  %slice_in_range_pos63609750 = icmp sgt i32 %clamped_end_hi6345, 0
  br i1 %slice_in_range_pos63609750, label %slice_loop_body6357.lr.ph, label %slice_loop_after6358

slice_loop_body6357.lr.ph:                        ; preds = %b860
  %list_value_base_slot6364 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot6367 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body6357

b928:                                             ; preds = %print_after6654, %slice_loop_after6358
  %list_len6840 = load i32, ptr %list_length_ptr367, align 4
  %adjusted_start68515 = add i32 %list_len6840, -2
  %clamped_start6854 = tail call i32 @llvm.smax.i32(i32 %adjusted_start68515, i32 0)
  %adjusted_end68626 = add i32 %list_len6840, -7
  %14 = tail call i32 @llvm.smax.i32(i32 %adjusted_end68626, i32 0)
  %clamped_end_hi6869 = tail call i32 @llvm.smin.i32(i32 %14, i32 %list_len6840)
  %list_id6870 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id6871 = add i32 %list_id6870, 1
  store i32 %next_list_id6871, ptr @pyib_next_list_id, align 4
  %15 = sext i32 %list_id6870 to i64
  %list_length_ptr6872 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %15
  store i32 0, ptr %list_length_ptr6872, align 4
  %list_capacity_ptr6873 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %15
  store i32 8, ptr %list_capacity_ptr6873, align 4
  %list_values_alloc6874 = tail call ptr @malloc(i32 64)
  %list_tags_alloc6875 = tail call ptr @malloc(i32 32)
  %list_value_base_slot6876 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %15
  %list_tag_base_slot6877 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %15
  store ptr %list_values_alloc6874, ptr %list_value_base_slot6876, align 8
  store ptr %list_tags_alloc6875, ptr %list_tag_base_slot6877, align 8
  %slice_in_range_neg68869760 = icmp sgt i32 %clamped_start6854, %clamped_end_hi6869
  br i1 %slice_in_range_neg68869760, label %slice_loop_body6882.lr.ph, label %slice_loop_after6883

slice_loop_body6882.lr.ph:                        ; preds = %b928
  %list_value_base_slot6889 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot6892 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body6882

b1002:                                            ; preds = %print_after7179, %slice_loop_after6883
  %list_len7339 = load i32, ptr %list_length_ptr367, align 4
  %list_id7362 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id7363 = add i32 %list_id7362, 1
  store i32 %next_list_id7363, ptr @pyib_next_list_id, align 4
  %16 = sext i32 %list_id7362 to i64
  %list_length_ptr7364 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %16
  store i32 0, ptr %list_length_ptr7364, align 4
  %list_capacity_ptr7365 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %16
  store i32 8, ptr %list_capacity_ptr7365, align 4
  %list_values_alloc7366 = tail call ptr @malloc(i32 64)
  %list_tags_alloc7367 = tail call ptr @malloc(i32 32)
  %list_value_base_slot7368 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %16
  %list_tag_base_slot7369 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %16
  store ptr %list_values_alloc7366, ptr %list_value_base_slot7368, align 8
  store ptr %list_tags_alloc7367, ptr %list_tag_base_slot7369, align 8
  %slice_in_range_pos73769770 = icmp sgt i32 %list_len7339, 4
  br i1 %slice_in_range_pos73769770, label %slice_loop_body7373, label %slice_loop_after7374

b1070:                                            ; preds = %print_after7670, %slice_loop_after7374
  %list_id7853 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id7854 = add i32 %list_id7853, 1
  store i32 %next_list_id7854, ptr @pyib_next_list_id, align 4
  %17 = sext i32 %list_id7853 to i64
  %list_length_ptr7855 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %17
  store i32 0, ptr %list_length_ptr7855, align 4
  %list_capacity_ptr7856 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %17
  store i32 8, ptr %list_capacity_ptr7856, align 4
  %list_values_alloc7857 = tail call ptr @malloc(i32 64)
  %list_tags_alloc7858 = tail call ptr @malloc(i32 32)
  %list_value_base_slot7859 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %17
  %list_tag_base_slot7860 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %17
  store ptr %list_values_alloc7857, ptr %list_value_base_slot7859, align 8
  store ptr %list_tags_alloc7858, ptr %list_tag_base_slot7860, align 8
  %list_len7933 = load i32, ptr %list_length_ptr7855, align 4
  %len_f647934 = uitofp i32 %list_len7933 to double
  %print_number_call8066 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f647934)
  %list_len8111 = load i32, ptr %list_length_ptr367, align 4
  %clamped_end_hi8133 = tail call i32 @llvm.smin.i32(i32 %list_len8111, i32 30)
  %list_id8134 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id8135 = add i32 %list_id8134, 1
  store i32 %next_list_id8135, ptr @pyib_next_list_id, align 4
  %18 = sext i32 %list_id8134 to i64
  %list_length_ptr8136 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %18
  store i32 0, ptr %list_length_ptr8136, align 4
  %list_capacity_ptr8137 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %18
  store i32 8, ptr %list_capacity_ptr8137, align 4
  %list_values_alloc8138 = tail call ptr @malloc(i32 64)
  %list_tags_alloc8139 = tail call ptr @malloc(i32 32)
  %list_value_base_slot8140 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %18
  %list_tag_base_slot8141 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %18
  store ptr %list_values_alloc8138, ptr %list_value_base_slot8140, align 8
  store ptr %list_tags_alloc8139, ptr %list_tag_base_slot8141, align 8
  %slice_in_range_pos81489781 = icmp sgt i32 %list_len8111, 20
  br i1 %slice_in_range_pos81489781, label %slice_loop_body8145.lr.ph, label %slice_loop_after8146

b1214:                                            ; preds = %print_after8723, %slice_loop_after8427
  ret void

list_grow:                                        ; preds = %entry
  %list_capacity_doubled = shl i32 %list_capacity, 1
  %list_required_capacity = add i32 %list_len, 1
  %list_new_capacity = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled, i32 %list_required_capacity)
  %list_value_bytes = shl i32 %list_new_capacity, 3
  %list_tag_bytes = shl i32 %list_new_capacity, 2
  %new_list_values = tail call ptr @realloc(ptr %list_values_alloc6, i32 %list_value_bytes)
  %new_list_tags = tail call ptr @realloc(ptr %list_tags_alloc7, i32 %list_tag_bytes)
  store ptr %new_list_values, ptr %list_value_base_slot8, align 8
  store ptr %new_list_tags, ptr %list_tag_base_slot9, align 8
  store i32 %list_new_capacity, ptr %list_capacity_ptr5, align 4
  br label %list_grow_after

list_grow_after:                                  ; preds = %list_grow, %entry
  %list_value_base = load ptr, ptr %list_value_base_slot8, align 8
  %19 = sext i32 %list_len to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %19
  %list_tag_base = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %19
  store double 0.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr4, align 4
  %list_capacity21 = load i32, ptr %list_capacity_ptr5, align 4
  %list_needs_growth22.not = icmp ult i32 %list_len_inc, %list_capacity21
  br i1 %list_needs_growth22.not, label %list_grow_after24, label %list_grow23

list_grow23:                                      ; preds = %list_grow_after
  %list_capacity_doubled25 = shl i32 %list_capacity21, 1
  %list_required_capacity26 = add i32 %list_len, 2
  %list_new_capacity28 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled25, i32 %list_required_capacity26)
  %list_value_bytes29 = shl i32 %list_new_capacity28, 3
  %list_tag_bytes30 = shl i32 %list_new_capacity28, 2
  %new_list_values35 = tail call ptr @realloc(ptr %list_value_base, i32 %list_value_bytes29)
  %new_list_tags36 = tail call ptr @realloc(ptr %list_tag_base, i32 %list_tag_bytes30)
  store ptr %new_list_values35, ptr %list_value_base_slot8, align 8
  store ptr %new_list_tags36, ptr %list_tag_base_slot9, align 8
  store i32 %list_new_capacity28, ptr %list_capacity_ptr5, align 4
  br label %list_grow_after24

list_grow_after24:                                ; preds = %list_grow23, %list_grow_after
  %list_value_base39 = load ptr, ptr %list_value_base_slot8, align 8
  %20 = sext i32 %list_len_inc to i64
  %list_value_ptr40 = getelementptr inbounds double, ptr %list_value_base39, i64 %20
  %list_tag_base42 = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr43 = getelementptr inbounds i32, ptr %list_tag_base42, i64 %20
  store double 1.000000e+00, ptr %list_value_ptr40, align 8
  store i32 0, ptr %list_tag_ptr43, align 4
  %list_len_inc44 = add i32 %list_len, 2
  store i32 %list_len_inc44, ptr %list_length_ptr4, align 4
  %list_capacity50 = load i32, ptr %list_capacity_ptr5, align 4
  %list_needs_growth51.not = icmp ult i32 %list_len_inc44, %list_capacity50
  br i1 %list_needs_growth51.not, label %list_grow_after53, label %list_grow52

list_grow52:                                      ; preds = %list_grow_after24
  %list_capacity_doubled54 = shl i32 %list_capacity50, 1
  %list_required_capacity55 = add i32 %list_len, 3
  %list_new_capacity57 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled54, i32 %list_required_capacity55)
  %list_value_bytes58 = shl i32 %list_new_capacity57, 3
  %list_tag_bytes59 = shl i32 %list_new_capacity57, 2
  %new_list_values64 = tail call ptr @realloc(ptr %list_value_base39, i32 %list_value_bytes58)
  %new_list_tags65 = tail call ptr @realloc(ptr %list_tag_base42, i32 %list_tag_bytes59)
  store ptr %new_list_values64, ptr %list_value_base_slot8, align 8
  store ptr %new_list_tags65, ptr %list_tag_base_slot9, align 8
  store i32 %list_new_capacity57, ptr %list_capacity_ptr5, align 4
  br label %list_grow_after53

list_grow_after53:                                ; preds = %list_grow52, %list_grow_after24
  %list_value_base68 = load ptr, ptr %list_value_base_slot8, align 8
  %21 = sext i32 %list_len_inc44 to i64
  %list_value_ptr69 = getelementptr inbounds double, ptr %list_value_base68, i64 %21
  %list_tag_base71 = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr72 = getelementptr inbounds i32, ptr %list_tag_base71, i64 %21
  store double 2.000000e+00, ptr %list_value_ptr69, align 8
  store i32 0, ptr %list_tag_ptr72, align 4
  %list_len_inc73 = add i32 %list_len, 3
  store i32 %list_len_inc73, ptr %list_length_ptr4, align 4
  %list_capacity79 = load i32, ptr %list_capacity_ptr5, align 4
  %list_needs_growth80.not = icmp ult i32 %list_len_inc73, %list_capacity79
  br i1 %list_needs_growth80.not, label %list_grow_after82, label %list_grow81

list_grow81:                                      ; preds = %list_grow_after53
  %list_capacity_doubled83 = shl i32 %list_capacity79, 1
  %list_required_capacity84 = add i32 %list_len, 4
  %list_new_capacity86 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled83, i32 %list_required_capacity84)
  %list_value_bytes87 = shl i32 %list_new_capacity86, 3
  %list_tag_bytes88 = shl i32 %list_new_capacity86, 2
  %new_list_values93 = tail call ptr @realloc(ptr %list_value_base68, i32 %list_value_bytes87)
  %new_list_tags94 = tail call ptr @realloc(ptr %list_tag_base71, i32 %list_tag_bytes88)
  store ptr %new_list_values93, ptr %list_value_base_slot8, align 8
  store ptr %new_list_tags94, ptr %list_tag_base_slot9, align 8
  store i32 %list_new_capacity86, ptr %list_capacity_ptr5, align 4
  br label %list_grow_after82

list_grow_after82:                                ; preds = %list_grow81, %list_grow_after53
  %list_value_base97 = load ptr, ptr %list_value_base_slot8, align 8
  %22 = sext i32 %list_len_inc73 to i64
  %list_value_ptr98 = getelementptr inbounds double, ptr %list_value_base97, i64 %22
  %list_tag_base100 = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr101 = getelementptr inbounds i32, ptr %list_tag_base100, i64 %22
  store double 3.000000e+00, ptr %list_value_ptr98, align 8
  store i32 0, ptr %list_tag_ptr101, align 4
  %list_len_inc102 = add i32 %list_len, 4
  store i32 %list_len_inc102, ptr %list_length_ptr4, align 4
  %list_capacity108 = load i32, ptr %list_capacity_ptr5, align 4
  %list_needs_growth109.not = icmp ult i32 %list_len_inc102, %list_capacity108
  br i1 %list_needs_growth109.not, label %list_grow_after111, label %list_grow110

list_grow110:                                     ; preds = %list_grow_after82
  %list_capacity_doubled112 = shl i32 %list_capacity108, 1
  %list_required_capacity113 = add i32 %list_len, 5
  %list_new_capacity115 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled112, i32 %list_required_capacity113)
  %list_value_bytes116 = shl i32 %list_new_capacity115, 3
  %list_tag_bytes117 = shl i32 %list_new_capacity115, 2
  %new_list_values122 = tail call ptr @realloc(ptr %list_value_base97, i32 %list_value_bytes116)
  %new_list_tags123 = tail call ptr @realloc(ptr %list_tag_base100, i32 %list_tag_bytes117)
  store ptr %new_list_values122, ptr %list_value_base_slot8, align 8
  store ptr %new_list_tags123, ptr %list_tag_base_slot9, align 8
  store i32 %list_new_capacity115, ptr %list_capacity_ptr5, align 4
  br label %list_grow_after111

list_grow_after111:                               ; preds = %list_grow110, %list_grow_after82
  %list_value_base126 = load ptr, ptr %list_value_base_slot8, align 8
  %23 = sext i32 %list_len_inc102 to i64
  %list_value_ptr127 = getelementptr inbounds double, ptr %list_value_base126, i64 %23
  %list_tag_base129 = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr130 = getelementptr inbounds i32, ptr %list_tag_base129, i64 %23
  store double 4.000000e+00, ptr %list_value_ptr127, align 8
  store i32 0, ptr %list_tag_ptr130, align 4
  %list_len_inc131 = add i32 %list_len, 5
  store i32 %list_len_inc131, ptr %list_length_ptr4, align 4
  %list_capacity137 = load i32, ptr %list_capacity_ptr5, align 4
  %list_needs_growth138.not = icmp ult i32 %list_len_inc131, %list_capacity137
  br i1 %list_needs_growth138.not, label %list_grow_after140, label %list_grow139

list_grow139:                                     ; preds = %list_grow_after111
  %list_capacity_doubled141 = shl i32 %list_capacity137, 1
  %list_required_capacity142 = add i32 %list_len, 6
  %list_new_capacity144 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled141, i32 %list_required_capacity142)
  %list_value_bytes145 = shl i32 %list_new_capacity144, 3
  %list_tag_bytes146 = shl i32 %list_new_capacity144, 2
  %new_list_values151 = tail call ptr @realloc(ptr %list_value_base126, i32 %list_value_bytes145)
  %new_list_tags152 = tail call ptr @realloc(ptr %list_tag_base129, i32 %list_tag_bytes146)
  store ptr %new_list_values151, ptr %list_value_base_slot8, align 8
  store ptr %new_list_tags152, ptr %list_tag_base_slot9, align 8
  store i32 %list_new_capacity144, ptr %list_capacity_ptr5, align 4
  br label %list_grow_after140

list_grow_after140:                               ; preds = %list_grow139, %list_grow_after111
  %list_value_base155 = load ptr, ptr %list_value_base_slot8, align 8
  %24 = sext i32 %list_len_inc131 to i64
  %list_value_ptr156 = getelementptr inbounds double, ptr %list_value_base155, i64 %24
  %list_tag_base158 = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr159 = getelementptr inbounds i32, ptr %list_tag_base158, i64 %24
  store double 5.000000e+00, ptr %list_value_ptr156, align 8
  store i32 0, ptr %list_tag_ptr159, align 4
  %list_len_inc160 = add i32 %list_len, 6
  store i32 %list_len_inc160, ptr %list_length_ptr4, align 4
  %list_capacity166 = load i32, ptr %list_capacity_ptr5, align 4
  %list_needs_growth167.not = icmp ult i32 %list_len_inc160, %list_capacity166
  br i1 %list_needs_growth167.not, label %list_grow_after169, label %list_grow168

list_grow168:                                     ; preds = %list_grow_after140
  %list_capacity_doubled170 = shl i32 %list_capacity166, 1
  %list_required_capacity171 = add i32 %list_len, 7
  %list_new_capacity173 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled170, i32 %list_required_capacity171)
  %list_value_bytes174 = shl i32 %list_new_capacity173, 3
  %list_tag_bytes175 = shl i32 %list_new_capacity173, 2
  %new_list_values180 = tail call ptr @realloc(ptr %list_value_base155, i32 %list_value_bytes174)
  %new_list_tags181 = tail call ptr @realloc(ptr %list_tag_base158, i32 %list_tag_bytes175)
  store ptr %new_list_values180, ptr %list_value_base_slot8, align 8
  store ptr %new_list_tags181, ptr %list_tag_base_slot9, align 8
  store i32 %list_new_capacity173, ptr %list_capacity_ptr5, align 4
  br label %list_grow_after169

list_grow_after169:                               ; preds = %list_grow168, %list_grow_after140
  %list_value_base184 = load ptr, ptr %list_value_base_slot8, align 8
  %25 = sext i32 %list_len_inc160 to i64
  %list_value_ptr185 = getelementptr inbounds double, ptr %list_value_base184, i64 %25
  %list_tag_base187 = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr188 = getelementptr inbounds i32, ptr %list_tag_base187, i64 %25
  store double 6.000000e+00, ptr %list_value_ptr185, align 8
  store i32 0, ptr %list_tag_ptr188, align 4
  %list_len_inc189 = add i32 %list_len, 7
  store i32 %list_len_inc189, ptr %list_length_ptr4, align 4
  %list_capacity195 = load i32, ptr %list_capacity_ptr5, align 4
  %list_needs_growth196.not = icmp ult i32 %list_len_inc189, %list_capacity195
  br i1 %list_needs_growth196.not, label %list_grow_after198, label %list_grow197

list_grow197:                                     ; preds = %list_grow_after169
  %list_capacity_doubled199 = shl i32 %list_capacity195, 1
  %list_required_capacity200 = add i32 %list_len, 8
  %list_new_capacity202 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled199, i32 %list_required_capacity200)
  %list_value_bytes203 = shl i32 %list_new_capacity202, 3
  %list_tag_bytes204 = shl i32 %list_new_capacity202, 2
  %new_list_values209 = tail call ptr @realloc(ptr %list_value_base184, i32 %list_value_bytes203)
  %new_list_tags210 = tail call ptr @realloc(ptr %list_tag_base187, i32 %list_tag_bytes204)
  store ptr %new_list_values209, ptr %list_value_base_slot8, align 8
  store ptr %new_list_tags210, ptr %list_tag_base_slot9, align 8
  store i32 %list_new_capacity202, ptr %list_capacity_ptr5, align 4
  br label %list_grow_after198

list_grow_after198:                               ; preds = %list_grow197, %list_grow_after169
  %list_value_base213 = load ptr, ptr %list_value_base_slot8, align 8
  %26 = sext i32 %list_len_inc189 to i64
  %list_value_ptr214 = getelementptr inbounds double, ptr %list_value_base213, i64 %26
  %list_tag_base216 = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr217 = getelementptr inbounds i32, ptr %list_tag_base216, i64 %26
  store double 7.000000e+00, ptr %list_value_ptr214, align 8
  store i32 0, ptr %list_tag_ptr217, align 4
  %list_len_inc218 = add i32 %list_len, 8
  store i32 %list_len_inc218, ptr %list_length_ptr4, align 4
  %list_capacity224 = load i32, ptr %list_capacity_ptr5, align 4
  %list_needs_growth225.not = icmp ult i32 %list_len_inc218, %list_capacity224
  br i1 %list_needs_growth225.not, label %list_grow_after227, label %list_grow226

list_grow226:                                     ; preds = %list_grow_after198
  %list_capacity_doubled228 = shl i32 %list_capacity224, 1
  %list_required_capacity229 = add i32 %list_len, 9
  %list_new_capacity231 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled228, i32 %list_required_capacity229)
  %list_value_bytes232 = shl i32 %list_new_capacity231, 3
  %list_tag_bytes233 = shl i32 %list_new_capacity231, 2
  %new_list_values238 = tail call ptr @realloc(ptr %list_value_base213, i32 %list_value_bytes232)
  %new_list_tags239 = tail call ptr @realloc(ptr %list_tag_base216, i32 %list_tag_bytes233)
  store ptr %new_list_values238, ptr %list_value_base_slot8, align 8
  store ptr %new_list_tags239, ptr %list_tag_base_slot9, align 8
  store i32 %list_new_capacity231, ptr %list_capacity_ptr5, align 4
  br label %list_grow_after227

list_grow_after227:                               ; preds = %list_grow226, %list_grow_after198
  %list_value_base242 = load ptr, ptr %list_value_base_slot8, align 8
  %27 = sext i32 %list_len_inc218 to i64
  %list_value_ptr243 = getelementptr inbounds double, ptr %list_value_base242, i64 %27
  %list_tag_base245 = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr246 = getelementptr inbounds i32, ptr %list_tag_base245, i64 %27
  store double 8.000000e+00, ptr %list_value_ptr243, align 8
  store i32 0, ptr %list_tag_ptr246, align 4
  %list_len_inc247 = add i32 %list_len, 9
  store i32 %list_len_inc247, ptr %list_length_ptr4, align 4
  %list_capacity253 = load i32, ptr %list_capacity_ptr5, align 4
  %list_needs_growth254.not = icmp ult i32 %list_len_inc247, %list_capacity253
  br i1 %list_needs_growth254.not, label %list_grow_after256, label %list_grow255

list_grow255:                                     ; preds = %list_grow_after227
  %list_capacity_doubled257 = shl i32 %list_capacity253, 1
  %list_required_capacity258 = add i32 %list_len, 10
  %list_new_capacity260 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled257, i32 %list_required_capacity258)
  %list_value_bytes261 = shl i32 %list_new_capacity260, 3
  %list_tag_bytes262 = shl i32 %list_new_capacity260, 2
  %new_list_values267 = tail call ptr @realloc(ptr %list_value_base242, i32 %list_value_bytes261)
  %new_list_tags268 = tail call ptr @realloc(ptr %list_tag_base245, i32 %list_tag_bytes262)
  store ptr %new_list_values267, ptr %list_value_base_slot8, align 8
  store ptr %new_list_tags268, ptr %list_tag_base_slot9, align 8
  store i32 %list_new_capacity260, ptr %list_capacity_ptr5, align 4
  br label %list_grow_after256

list_grow_after256:                               ; preds = %list_grow255, %list_grow_after227
  %list_value_base271 = load ptr, ptr %list_value_base_slot8, align 8
  %28 = sext i32 %list_len_inc247 to i64
  %list_value_ptr272 = getelementptr inbounds double, ptr %list_value_base271, i64 %28
  %list_tag_base274 = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr275 = getelementptr inbounds i32, ptr %list_tag_base274, i64 %28
  store double 9.000000e+00, ptr %list_value_ptr272, align 8
  store i32 0, ptr %list_tag_ptr275, align 4
  %list_len_inc276 = add i32 %list_len, 10
  store i32 %list_len_inc276, ptr %list_length_ptr4, align 4
  %list_extend_keep_going9631.not = icmp eq i32 %list_len_inc276, 0
  br i1 %list_extend_keep_going9631.not, label %list_extend_after, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after256
  %29 = sext i32 %list_id to i64
  %list_length_ptr298 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %29
  %list_capacity_ptr301 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %29
  %list_value_base_slot312 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %29
  %list_tag_base_slot313 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %29
  %list_value_base_slot319 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %29
  %list_tag_base_slot322 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %29
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after305
  %storemerge9632 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after305 ]
  %list_value_base292 = load ptr, ptr %list_value_base_slot8, align 8
  %30 = sext i32 %storemerge9632 to i64
  %list_value_ptr293 = getelementptr inbounds double, ptr %list_value_base292, i64 %30
  %list_tag_base295 = load ptr, ptr %list_tag_base_slot9, align 8
  %list_tag_ptr296 = getelementptr inbounds i32, ptr %list_tag_base295, i64 %30
  %list_value = load double, ptr %list_value_ptr293, align 8
  %list_tag = load i32, ptr %list_tag_ptr296, align 4
  %list_len299 = load i32, ptr %list_length_ptr298, align 4
  %list_capacity302 = load i32, ptr %list_capacity_ptr301, align 4
  %list_needs_growth303.not = icmp ult i32 %list_len299, %list_capacity302
  br i1 %list_needs_growth303.not, label %list_grow_after305, label %list_grow304

list_extend_after:                                ; preds = %list_grow_after305, %list_grow_after256
  %31 = sext i32 %list_id to i64
  %list_length_ptr367 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %31
  %list_len368 = load i32, ptr %list_length_ptr367, align 4
  %list_id369 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id370 = add i32 %list_id369, 1
  store i32 %next_list_id370, ptr @pyib_next_list_id, align 4
  %32 = sext i32 %list_id369 to i64
  %list_length_ptr371 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %32
  store i32 0, ptr %list_length_ptr371, align 4
  %list_capacity_ptr372 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %32
  store i32 8, ptr %list_capacity_ptr372, align 4
  %list_values_alloc373 = tail call ptr @malloc(i32 64)
  %list_tags_alloc374 = tail call ptr @malloc(i32 32)
  %list_value_base_slot375 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %32
  %list_tag_base_slot376 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %32
  store ptr %list_values_alloc373, ptr %list_value_base_slot375, align 8
  store ptr %list_tags_alloc374, ptr %list_tag_base_slot376, align 8
  %slice_in_range_pos9633 = icmp sgt i32 %list_len368, 0
  br i1 %slice_in_range_pos9633, label %slice_loop_body.lr.ph, label %slice_loop_after

slice_loop_body.lr.ph:                            ; preds = %list_extend_after
  %list_value_base_slot378 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot381 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body

list_grow304:                                     ; preds = %list_extend_body
  %list_capacity_doubled306 = shl i32 %list_capacity302, 1
  %list_required_capacity307 = add i32 %list_len299, 1
  %list_new_capacity309 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled306, i32 %list_required_capacity307)
  %list_value_bytes310 = shl i32 %list_new_capacity309, 3
  %list_tag_bytes311 = shl i32 %list_new_capacity309, 2
  %old_list_values314 = load ptr, ptr %list_value_base_slot312, align 8
  %old_list_tags315 = load ptr, ptr %list_tag_base_slot313, align 8
  %new_list_values316 = tail call ptr @realloc(ptr %old_list_values314, i32 %list_value_bytes310)
  %new_list_tags317 = tail call ptr @realloc(ptr %old_list_tags315, i32 %list_tag_bytes311)
  store ptr %new_list_values316, ptr %list_value_base_slot312, align 8
  store ptr %new_list_tags317, ptr %list_tag_base_slot313, align 8
  store i32 %list_new_capacity309, ptr %list_capacity_ptr301, align 4
  br label %list_grow_after305

list_grow_after305:                               ; preds = %list_grow304, %list_extend_body
  %list_value_base320 = load ptr, ptr %list_value_base_slot319, align 8
  %33 = sext i32 %list_len299 to i64
  %list_value_ptr321 = getelementptr inbounds double, ptr %list_value_base320, i64 %33
  %list_tag_base323 = load ptr, ptr %list_tag_base_slot322, align 8
  %list_tag_ptr324 = getelementptr inbounds i32, ptr %list_tag_base323, i64 %33
  store double %list_value, ptr %list_value_ptr321, align 8
  store i32 %list_tag, ptr %list_tag_ptr324, align 4
  %list_len_inc325 = add i32 %list_len299, 1
  store i32 %list_len_inc325, ptr %list_length_ptr298, align 4
  %list_extend_next = add nuw i32 %storemerge9632, 1
  %list_extend_keep_going = icmp ult i32 %list_extend_next, %list_len_inc276
  br i1 %list_extend_keep_going, label %list_extend_body, label %list_extend_after

slice_loop_body:                                  ; preds = %slice_loop_body.lr.ph, %list_grow_after394
  %storemerge93759634 = phi i32 [ 0, %slice_loop_body.lr.ph ], [ %slice_next, %list_grow_after394 ]
  %list_value_base379 = load ptr, ptr %list_value_base_slot378, align 8
  %34 = zext nneg i32 %storemerge93759634 to i64
  %list_value_ptr380 = getelementptr inbounds double, ptr %list_value_base379, i64 %34
  %list_tag_base382 = load ptr, ptr %list_tag_base_slot381, align 8
  %list_tag_ptr383 = getelementptr inbounds i32, ptr %list_tag_base382, i64 %34
  %list_value384 = load double, ptr %list_value_ptr380, align 8
  %list_tag385 = load i32, ptr %list_tag_ptr383, align 4
  %list_len388 = load i32, ptr %list_length_ptr371, align 4
  %list_capacity391 = load i32, ptr %list_capacity_ptr372, align 4
  %list_needs_growth392.not = icmp ult i32 %list_len388, %list_capacity391
  br i1 %list_needs_growth392.not, label %list_grow_after394, label %list_grow393

slice_loop_after:                                 ; preds = %list_grow_after394, %list_extend_after
  %list_len439 = load i32, ptr %list_length_ptr371, align 4
  %len_f64440 = uitofp i32 %list_len439 to double
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f64440)
  %list_len520 = load i32, ptr %list_length_ptr371, align 4
  %list_iter_len_f64 = uitofp i32 %list_len520 to double
  %iter_has_next9640.not = icmp eq i32 %list_len520, 0
  br i1 %iter_has_next9640.not, label %b76, label %for52_yield.lr.ph

for52_yield.lr.ph:                                ; preds = %slice_loop_after
  %35 = sext i32 %list_id369 to i64
  %list_value_base_slot536 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %35
  %list_tag_base_slot539 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %35
  br label %for52_yield

list_grow393:                                     ; preds = %slice_loop_body
  %list_capacity_doubled395 = shl i32 %list_capacity391, 1
  %list_required_capacity396 = add i32 %list_len388, 1
  %list_new_capacity398 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled395, i32 %list_required_capacity396)
  %list_value_bytes399 = shl i32 %list_new_capacity398, 3
  %list_tag_bytes400 = shl i32 %list_new_capacity398, 2
  %old_list_values403 = load ptr, ptr %list_value_base_slot375, align 8
  %old_list_tags404 = load ptr, ptr %list_tag_base_slot376, align 8
  %new_list_values405 = tail call ptr @realloc(ptr %old_list_values403, i32 %list_value_bytes399)
  %new_list_tags406 = tail call ptr @realloc(ptr %old_list_tags404, i32 %list_tag_bytes400)
  store ptr %new_list_values405, ptr %list_value_base_slot375, align 8
  store ptr %new_list_tags406, ptr %list_tag_base_slot376, align 8
  store i32 %list_new_capacity398, ptr %list_capacity_ptr372, align 4
  br label %list_grow_after394

list_grow_after394:                               ; preds = %list_grow393, %slice_loop_body
  %list_value_base409 = load ptr, ptr %list_value_base_slot375, align 8
  %36 = sext i32 %list_len388 to i64
  %list_value_ptr410 = getelementptr inbounds double, ptr %list_value_base409, i64 %36
  %list_tag_base412 = load ptr, ptr %list_tag_base_slot376, align 8
  %list_tag_ptr413 = getelementptr inbounds i32, ptr %list_tag_base412, i64 %36
  store double %list_value384, ptr %list_value_ptr410, align 8
  store i32 %list_tag385, ptr %list_tag_ptr413, align 4
  %list_len_inc414 = add i32 %list_len388, 1
  store i32 %list_len_inc414, ptr %list_length_ptr371, align 4
  %slice_next = add nuw nsw i32 %storemerge93759634, 1
  %slice_in_range_pos = icmp slt i32 %slice_next, %list_len368
  br i1 %slice_in_range_pos, label %slice_loop_body, label %slice_loop_after

for52_yield:                                      ; preds = %for52_yield.lr.ph, %print_after572
  %iter_next96399641 = phi double [ 0.000000e+00, %for52_yield.lr.ph ], [ %iter_next, %print_after572 ]
  %iter_next = fadd double %iter_next96399641, 1.000000e+00
  %list_iter_index = fptoui double %iter_next96399641 to i32
  %list_value_base537 = load ptr, ptr %list_value_base_slot536, align 8
  %37 = sext i32 %list_iter_index to i64
  %list_value_ptr538 = getelementptr inbounds double, ptr %list_value_base537, i64 %37
  %list_tag_base540 = load ptr, ptr %list_tag_base_slot539, align 8
  %list_tag_ptr541 = getelementptr inbounds i32, ptr %list_tag_base540, i64 %37
  %list_value542 = load double, ptr %list_value_ptr538, align 8
  %list_tag543 = load i32, ptr %list_tag_ptr541, align 4
  switch i32 %list_tag543, label %print_number571 [
    i32 1, label %print_bool566
    i32 5, label %print_list568
    i32 7, label %print_tuple569
    i32 6, label %print_dict570
    i32 4, label %print_after572
  ]

print_bool566:                                    ; preds = %for52_yield
  %bool_true582 = fcmp ueq double %list_value542, 0.000000e+00
  br i1 %bool_true582, label %print_false584, label %print_true583

print_list568:                                    ; preds = %for52_yield
  %putchar9610 = tail call i32 @putchar(i32 91)
  %list_len_id590 = fptoui double %list_value542 to i32
  %38 = sext i32 %list_len_id590 to i64
  %list_length_ptr591 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %38
  %list_len592 = load i32, ptr %list_length_ptr591, align 4
  %print_list_keep_going5989637.not = icmp eq i32 %list_len592, 0
  br i1 %print_list_keep_going5989637.not, label %print_list_after596, label %print_list_body595.lr.ph

print_list_body595.lr.ph:                         ; preds = %print_list568
  %list_value_base_slot605 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %38
  %list_value_base606.peel = load ptr, ptr %list_value_base_slot605, align 8
  %list_value611.peel = load double, ptr %list_value_base606.peel, align 8
  %print_inline_number_call613.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value611.peel)
  %print_list_keep_going598.peel.not = icmp eq i32 %list_len592, 1
  br i1 %print_list_keep_going598.peel.not, label %print_list_after596, label %print_list_body595

print_tuple569:                                   ; preds = %for52_yield
  %putchar9606 = tail call i32 @putchar(i32 40)
  %list_len_id618 = fptoui double %list_value542 to i32
  %39 = sext i32 %list_len_id618 to i64
  %list_length_ptr619 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %39
  %list_len620 = load i32, ptr %list_length_ptr619, align 4
  %cond = icmp eq i32 %list_len620, 0
  br i1 %cond, label %print_tuple_close645, label %print_list_body623.lr.ph

print_list_body623.lr.ph:                         ; preds = %print_tuple569
  %list_value_base_slot633 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %39
  %list_value_base634.peel = load ptr, ptr %list_value_base_slot633, align 8
  %list_value639.peel = load double, ptr %list_value_base634.peel, align 8
  %print_inline_number_call641.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value639.peel)
  %cond9825 = icmp eq i32 %list_len620, 1
  br i1 %cond9825, label %print_tuple_single_comma644, label %print_list_body623

print_dict570:                                    ; preds = %for52_yield
  %putchar9603 = tail call i32 @putchar(i32 123)
  %puts9605 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after572

print_number571:                                  ; preds = %for52_yield
  %print_number_call687 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value542)
  br label %print_after572

print_after572:                                   ; preds = %for52_yield, %print_number571, %print_dict570, %print_tuple_close645, %print_list_after596, %print_false584, %print_true583
  %iter_has_next = fcmp olt double %iter_next, %list_iter_len_f64
  br i1 %iter_has_next, label %for52_yield, label %b76

print_true583:                                    ; preds = %print_bool566
  %puts9614 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after572

print_false584:                                   ; preds = %print_bool566
  %puts9613 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after572

print_list_body595:                               ; preds = %print_list_body595.lr.ph, %print_list_body595
  %storemerge96119638 = phi i32 [ %print_list_next615, %print_list_body595 ], [ 1, %print_list_body595.lr.ph ]
  %print_list_comma_call603 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base606 = load ptr, ptr %list_value_base_slot605, align 8
  %40 = sext i32 %storemerge96119638 to i64
  %list_value_ptr607 = getelementptr inbounds double, ptr %list_value_base606, i64 %40
  %list_value611 = load double, ptr %list_value_ptr607, align 8
  %print_inline_number_call613 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value611)
  %print_list_next615 = add nuw i32 %storemerge96119638, 1
  %print_list_keep_going598 = icmp ult i32 %print_list_next615, %list_len592
  br i1 %print_list_keep_going598, label %print_list_body595, label %print_list_after596, !llvm.loop !0

print_list_after596:                              ; preds = %print_list_body595, %print_list_body595.lr.ph, %print_list568
  %puts9612 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after572

print_list_body623:                               ; preds = %print_list_body623.lr.ph, %print_list_body623
  %storemerge96079636 = phi i32 [ %print_list_next643, %print_list_body623 ], [ 1, %print_list_body623.lr.ph ]
  %print_list_comma_call631 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base634 = load ptr, ptr %list_value_base_slot633, align 8
  %41 = sext i32 %storemerge96079636 to i64
  %list_value_ptr635 = getelementptr inbounds double, ptr %list_value_base634, i64 %41
  %list_value639 = load double, ptr %list_value_ptr635, align 8
  %print_inline_number_call641 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value639)
  %print_list_next643 = add nuw i32 %storemerge96079636, 1
  %print_list_keep_going626 = icmp ult i32 %print_list_next643, %list_len620
  br i1 %print_list_keep_going626, label %print_list_body623, label %print_tuple_close645, !llvm.loop !2

print_tuple_single_comma644:                      ; preds = %print_list_body623.lr.ph
  %putchar9608 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close645

print_tuple_close645:                             ; preds = %print_list_body623, %print_tuple569, %print_tuple_single_comma644
  %puts9609 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after572

slice_loop_body766:                               ; preds = %slice_loop_body766.lr.ph, %list_grow_after789
  %storemerge93769643 = phi i32 [ 3, %slice_loop_body766.lr.ph ], [ %slice_next810, %list_grow_after789 ]
  %list_value_base774 = load ptr, ptr %list_value_base_slot773, align 8
  %42 = zext nneg i32 %storemerge93769643 to i64
  %list_value_ptr775 = getelementptr inbounds double, ptr %list_value_base774, i64 %42
  %list_tag_base777 = load ptr, ptr %list_tag_base_slot776, align 8
  %list_tag_ptr778 = getelementptr inbounds i32, ptr %list_tag_base777, i64 %42
  %list_value779 = load double, ptr %list_value_ptr775, align 8
  %list_tag780 = load i32, ptr %list_tag_ptr778, align 4
  %list_len783 = load i32, ptr %list_length_ptr757, align 4
  %list_capacity786 = load i32, ptr %list_capacity_ptr758, align 4
  %list_needs_growth787.not = icmp ult i32 %list_len783, %list_capacity786
  br i1 %list_needs_growth787.not, label %list_grow_after789, label %list_grow788

slice_loop_after767:                              ; preds = %list_grow_after789, %b76
  %list_len835 = load i32, ptr %list_length_ptr757, align 4
  %len_f64836 = uitofp i32 %list_len835 to double
  %print_number_call968 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f64836)
  %list_len993 = load i32, ptr %list_length_ptr757, align 4
  %list_iter_len_f64994 = uitofp i32 %list_len993 to double
  %iter_has_next10119649.not = icmp eq i32 %list_len993, 0
  br i1 %iter_has_next10119649.not, label %b144, label %for120_yield.lr.ph

for120_yield.lr.ph:                               ; preds = %slice_loop_after767
  %43 = sext i32 %list_id755 to i64
  %list_value_base_slot1025 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %43
  %list_tag_base_slot1028 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %43
  br label %for120_yield

list_grow788:                                     ; preds = %slice_loop_body766
  %list_capacity_doubled790 = shl i32 %list_capacity786, 1
  %list_required_capacity791 = add i32 %list_len783, 1
  %list_new_capacity793 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled790, i32 %list_required_capacity791)
  %list_value_bytes794 = shl i32 %list_new_capacity793, 3
  %list_tag_bytes795 = shl i32 %list_new_capacity793, 2
  %old_list_values798 = load ptr, ptr %list_value_base_slot761, align 8
  %old_list_tags799 = load ptr, ptr %list_tag_base_slot762, align 8
  %new_list_values800 = tail call ptr @realloc(ptr %old_list_values798, i32 %list_value_bytes794)
  %new_list_tags801 = tail call ptr @realloc(ptr %old_list_tags799, i32 %list_tag_bytes795)
  store ptr %new_list_values800, ptr %list_value_base_slot761, align 8
  store ptr %new_list_tags801, ptr %list_tag_base_slot762, align 8
  store i32 %list_new_capacity793, ptr %list_capacity_ptr758, align 4
  br label %list_grow_after789

list_grow_after789:                               ; preds = %list_grow788, %slice_loop_body766
  %list_value_base804 = load ptr, ptr %list_value_base_slot761, align 8
  %44 = sext i32 %list_len783 to i64
  %list_value_ptr805 = getelementptr inbounds double, ptr %list_value_base804, i64 %44
  %list_tag_base807 = load ptr, ptr %list_tag_base_slot762, align 8
  %list_tag_ptr808 = getelementptr inbounds i32, ptr %list_tag_base807, i64 %44
  store double %list_value779, ptr %list_value_ptr805, align 8
  store i32 %list_tag780, ptr %list_tag_ptr808, align 4
  %list_len_inc809 = add i32 %list_len783, 1
  store i32 %list_len_inc809, ptr %list_length_ptr757, align 4
  %slice_next810 = add nuw nsw i32 %storemerge93769643, 1
  %slice_in_range_pos769 = icmp slt i32 %slice_next810, %list_len732
  br i1 %slice_in_range_pos769, label %slice_loop_body766, label %slice_loop_after767

for120_yield:                                     ; preds = %for120_yield.lr.ph, %print_after1063
  %iter_next101296489650 = phi double [ 0.000000e+00, %for120_yield.lr.ph ], [ %iter_next1012, %print_after1063 ]
  %iter_next1012 = fadd double %iter_next101296489650, 1.000000e+00
  %list_iter_index1023 = fptoui double %iter_next101296489650 to i32
  %list_value_base1026 = load ptr, ptr %list_value_base_slot1025, align 8
  %45 = sext i32 %list_iter_index1023 to i64
  %list_value_ptr1027 = getelementptr inbounds double, ptr %list_value_base1026, i64 %45
  %list_tag_base1029 = load ptr, ptr %list_tag_base_slot1028, align 8
  %list_tag_ptr1030 = getelementptr inbounds i32, ptr %list_tag_base1029, i64 %45
  %list_value1031 = load double, ptr %list_value_ptr1027, align 8
  %list_tag1032 = load i32, ptr %list_tag_ptr1030, align 4
  switch i32 %list_tag1032, label %print_number1062 [
    i32 1, label %print_bool1057
    i32 5, label %print_list1059
    i32 7, label %print_tuple1060
    i32 6, label %print_dict1061
    i32 4, label %print_after1063
  ]

print_bool1057:                                   ; preds = %for120_yield
  %bool_true1073 = fcmp ueq double %list_value1031, 0.000000e+00
  br i1 %bool_true1073, label %print_false1075, label %print_true1074

print_list1059:                                   ; preds = %for120_yield
  %putchar9596 = tail call i32 @putchar(i32 91)
  %list_len_id1081 = fptoui double %list_value1031 to i32
  %46 = sext i32 %list_len_id1081 to i64
  %list_length_ptr1082 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %46
  %list_len1083 = load i32, ptr %list_length_ptr1082, align 4
  %print_list_keep_going10899646.not = icmp eq i32 %list_len1083, 0
  br i1 %print_list_keep_going10899646.not, label %print_list_after1087, label %print_list_body1086.lr.ph

print_list_body1086.lr.ph:                        ; preds = %print_list1059
  %list_value_base_slot1096 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %46
  %list_value_base1097.peel = load ptr, ptr %list_value_base_slot1096, align 8
  %list_value1102.peel = load double, ptr %list_value_base1097.peel, align 8
  %print_inline_number_call1104.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1102.peel)
  %print_list_keep_going1089.peel.not = icmp eq i32 %list_len1083, 1
  br i1 %print_list_keep_going1089.peel.not, label %print_list_after1087, label %print_list_body1086

print_tuple1060:                                  ; preds = %for120_yield
  %putchar9592 = tail call i32 @putchar(i32 40)
  %list_len_id1109 = fptoui double %list_value1031 to i32
  %47 = sext i32 %list_len_id1109 to i64
  %list_length_ptr1110 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %47
  %list_len1111 = load i32, ptr %list_length_ptr1110, align 4
  %cond9826 = icmp eq i32 %list_len1111, 0
  br i1 %cond9826, label %print_tuple_close1136, label %print_list_body1114.lr.ph

print_list_body1114.lr.ph:                        ; preds = %print_tuple1060
  %list_value_base_slot1124 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %47
  %list_value_base1125.peel = load ptr, ptr %list_value_base_slot1124, align 8
  %list_value1130.peel = load double, ptr %list_value_base1125.peel, align 8
  %print_inline_number_call1132.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1130.peel)
  %cond9827 = icmp eq i32 %list_len1111, 1
  br i1 %cond9827, label %print_tuple_single_comma1135, label %print_list_body1114

print_dict1061:                                   ; preds = %for120_yield
  %putchar9589 = tail call i32 @putchar(i32 123)
  %puts9591 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after1063

print_number1062:                                 ; preds = %for120_yield
  %print_number_call1178 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value1031)
  br label %print_after1063

print_after1063:                                  ; preds = %for120_yield, %print_number1062, %print_dict1061, %print_tuple_close1136, %print_list_after1087, %print_false1075, %print_true1074
  %iter_has_next1011 = fcmp olt double %iter_next1012, %list_iter_len_f64994
  br i1 %iter_has_next1011, label %for120_yield, label %b144

print_true1074:                                   ; preds = %print_bool1057
  %puts9600 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after1063

print_false1075:                                  ; preds = %print_bool1057
  %puts9599 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after1063

print_list_body1086:                              ; preds = %print_list_body1086.lr.ph, %print_list_body1086
  %storemerge95979647 = phi i32 [ %print_list_next1106, %print_list_body1086 ], [ 1, %print_list_body1086.lr.ph ]
  %print_list_comma_call1094 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base1097 = load ptr, ptr %list_value_base_slot1096, align 8
  %48 = sext i32 %storemerge95979647 to i64
  %list_value_ptr1098 = getelementptr inbounds double, ptr %list_value_base1097, i64 %48
  %list_value1102 = load double, ptr %list_value_ptr1098, align 8
  %print_inline_number_call1104 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1102)
  %print_list_next1106 = add nuw i32 %storemerge95979647, 1
  %print_list_keep_going1089 = icmp ult i32 %print_list_next1106, %list_len1083
  br i1 %print_list_keep_going1089, label %print_list_body1086, label %print_list_after1087, !llvm.loop !3

print_list_after1087:                             ; preds = %print_list_body1086, %print_list_body1086.lr.ph, %print_list1059
  %puts9598 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after1063

print_list_body1114:                              ; preds = %print_list_body1114.lr.ph, %print_list_body1114
  %storemerge95939645 = phi i32 [ %print_list_next1134, %print_list_body1114 ], [ 1, %print_list_body1114.lr.ph ]
  %print_list_comma_call1122 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base1125 = load ptr, ptr %list_value_base_slot1124, align 8
  %49 = sext i32 %storemerge95939645 to i64
  %list_value_ptr1126 = getelementptr inbounds double, ptr %list_value_base1125, i64 %49
  %list_value1130 = load double, ptr %list_value_ptr1126, align 8
  %print_inline_number_call1132 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1130)
  %print_list_next1134 = add nuw i32 %storemerge95939645, 1
  %print_list_keep_going1117 = icmp ult i32 %print_list_next1134, %list_len1111
  br i1 %print_list_keep_going1117, label %print_list_body1114, label %print_tuple_close1136, !llvm.loop !4

print_tuple_single_comma1135:                     ; preds = %print_list_body1114.lr.ph
  %putchar9594 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1136

print_tuple_close1136:                            ; preds = %print_list_body1114, %print_tuple1060, %print_tuple_single_comma1135
  %puts9595 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after1063

slice_loop_body1257:                              ; preds = %slice_loop_body1257.lr.ph, %list_grow_after1280
  %storemerge93779653 = phi i32 [ 0, %slice_loop_body1257.lr.ph ], [ %slice_next1301, %list_grow_after1280 ]
  %list_value_base1265 = load ptr, ptr %list_value_base_slot1264, align 8
  %50 = zext nneg i32 %storemerge93779653 to i64
  %list_value_ptr1266 = getelementptr inbounds double, ptr %list_value_base1265, i64 %50
  %list_tag_base1268 = load ptr, ptr %list_tag_base_slot1267, align 8
  %list_tag_ptr1269 = getelementptr inbounds i32, ptr %list_tag_base1268, i64 %50
  %list_value1270 = load double, ptr %list_value_ptr1266, align 8
  %list_tag1271 = load i32, ptr %list_tag_ptr1269, align 4
  %list_len1274 = load i32, ptr %list_length_ptr1248, align 4
  %list_capacity1277 = load i32, ptr %list_capacity_ptr1249, align 4
  %list_needs_growth1278.not = icmp ult i32 %list_len1274, %list_capacity1277
  br i1 %list_needs_growth1278.not, label %list_grow_after1280, label %list_grow1279

slice_loop_after1258:                             ; preds = %list_grow_after1280, %b144
  %list_len1326 = load i32, ptr %list_length_ptr1248, align 4
  %len_f641327 = uitofp i32 %list_len1326 to double
  %print_number_call1459 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f641327)
  %list_len1484 = load i32, ptr %list_length_ptr1248, align 4
  %list_iter_len_f641485 = uitofp i32 %list_len1484 to double
  %iter_has_next15029659.not = icmp eq i32 %list_len1484, 0
  br i1 %iter_has_next15029659.not, label %b212, label %for188_yield.lr.ph

for188_yield.lr.ph:                               ; preds = %slice_loop_after1258
  %51 = sext i32 %list_id1246 to i64
  %list_value_base_slot1516 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %51
  %list_tag_base_slot1519 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %51
  br label %for188_yield

list_grow1279:                                    ; preds = %slice_loop_body1257
  %list_capacity_doubled1281 = shl i32 %list_capacity1277, 1
  %list_required_capacity1282 = add i32 %list_len1274, 1
  %list_new_capacity1284 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1281, i32 %list_required_capacity1282)
  %list_value_bytes1285 = shl i32 %list_new_capacity1284, 3
  %list_tag_bytes1286 = shl i32 %list_new_capacity1284, 2
  %old_list_values1289 = load ptr, ptr %list_value_base_slot1252, align 8
  %old_list_tags1290 = load ptr, ptr %list_tag_base_slot1253, align 8
  %new_list_values1291 = tail call ptr @realloc(ptr %old_list_values1289, i32 %list_value_bytes1285)
  %new_list_tags1292 = tail call ptr @realloc(ptr %old_list_tags1290, i32 %list_tag_bytes1286)
  store ptr %new_list_values1291, ptr %list_value_base_slot1252, align 8
  store ptr %new_list_tags1292, ptr %list_tag_base_slot1253, align 8
  store i32 %list_new_capacity1284, ptr %list_capacity_ptr1249, align 4
  br label %list_grow_after1280

list_grow_after1280:                              ; preds = %list_grow1279, %slice_loop_body1257
  %list_value_base1295 = load ptr, ptr %list_value_base_slot1252, align 8
  %52 = sext i32 %list_len1274 to i64
  %list_value_ptr1296 = getelementptr inbounds double, ptr %list_value_base1295, i64 %52
  %list_tag_base1298 = load ptr, ptr %list_tag_base_slot1253, align 8
  %list_tag_ptr1299 = getelementptr inbounds i32, ptr %list_tag_base1298, i64 %52
  store double %list_value1270, ptr %list_value_ptr1296, align 8
  store i32 %list_tag1271, ptr %list_tag_ptr1299, align 4
  %list_len_inc1300 = add i32 %list_len1274, 1
  store i32 %list_len_inc1300, ptr %list_length_ptr1248, align 4
  %slice_next1301 = add nuw nsw i32 %storemerge93779653, 1
  %slice_in_range_pos1260 = icmp slt i32 %slice_next1301, %clamped_end_hi1245
  br i1 %slice_in_range_pos1260, label %slice_loop_body1257, label %slice_loop_after1258

for188_yield:                                     ; preds = %for188_yield.lr.ph, %print_after1554
  %iter_next150396589660 = phi double [ 0.000000e+00, %for188_yield.lr.ph ], [ %iter_next1503, %print_after1554 ]
  %iter_next1503 = fadd double %iter_next150396589660, 1.000000e+00
  %list_iter_index1514 = fptoui double %iter_next150396589660 to i32
  %list_value_base1517 = load ptr, ptr %list_value_base_slot1516, align 8
  %53 = sext i32 %list_iter_index1514 to i64
  %list_value_ptr1518 = getelementptr inbounds double, ptr %list_value_base1517, i64 %53
  %list_tag_base1520 = load ptr, ptr %list_tag_base_slot1519, align 8
  %list_tag_ptr1521 = getelementptr inbounds i32, ptr %list_tag_base1520, i64 %53
  %list_value1522 = load double, ptr %list_value_ptr1518, align 8
  %list_tag1523 = load i32, ptr %list_tag_ptr1521, align 4
  switch i32 %list_tag1523, label %print_number1553 [
    i32 1, label %print_bool1548
    i32 5, label %print_list1550
    i32 7, label %print_tuple1551
    i32 6, label %print_dict1552
    i32 4, label %print_after1554
  ]

print_bool1548:                                   ; preds = %for188_yield
  %bool_true1564 = fcmp ueq double %list_value1522, 0.000000e+00
  br i1 %bool_true1564, label %print_false1566, label %print_true1565

print_list1550:                                   ; preds = %for188_yield
  %putchar9582 = tail call i32 @putchar(i32 91)
  %list_len_id1572 = fptoui double %list_value1522 to i32
  %54 = sext i32 %list_len_id1572 to i64
  %list_length_ptr1573 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %54
  %list_len1574 = load i32, ptr %list_length_ptr1573, align 4
  %print_list_keep_going15809656.not = icmp eq i32 %list_len1574, 0
  br i1 %print_list_keep_going15809656.not, label %print_list_after1578, label %print_list_body1577.lr.ph

print_list_body1577.lr.ph:                        ; preds = %print_list1550
  %list_value_base_slot1587 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %54
  %list_value_base1588.peel = load ptr, ptr %list_value_base_slot1587, align 8
  %list_value1593.peel = load double, ptr %list_value_base1588.peel, align 8
  %print_inline_number_call1595.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1593.peel)
  %print_list_keep_going1580.peel.not = icmp eq i32 %list_len1574, 1
  br i1 %print_list_keep_going1580.peel.not, label %print_list_after1578, label %print_list_body1577

print_tuple1551:                                  ; preds = %for188_yield
  %putchar9578 = tail call i32 @putchar(i32 40)
  %list_len_id1600 = fptoui double %list_value1522 to i32
  %55 = sext i32 %list_len_id1600 to i64
  %list_length_ptr1601 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %55
  %list_len1602 = load i32, ptr %list_length_ptr1601, align 4
  %cond9828 = icmp eq i32 %list_len1602, 0
  br i1 %cond9828, label %print_tuple_close1627, label %print_list_body1605.lr.ph

print_list_body1605.lr.ph:                        ; preds = %print_tuple1551
  %list_value_base_slot1615 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %55
  %list_value_base1616.peel = load ptr, ptr %list_value_base_slot1615, align 8
  %list_value1621.peel = load double, ptr %list_value_base1616.peel, align 8
  %print_inline_number_call1623.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1621.peel)
  %cond9829 = icmp eq i32 %list_len1602, 1
  br i1 %cond9829, label %print_tuple_single_comma1626, label %print_list_body1605

print_dict1552:                                   ; preds = %for188_yield
  %putchar9575 = tail call i32 @putchar(i32 123)
  %puts9577 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after1554

print_number1553:                                 ; preds = %for188_yield
  %print_number_call1669 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value1522)
  br label %print_after1554

print_after1554:                                  ; preds = %for188_yield, %print_number1553, %print_dict1552, %print_tuple_close1627, %print_list_after1578, %print_false1566, %print_true1565
  %iter_has_next1502 = fcmp olt double %iter_next1503, %list_iter_len_f641485
  br i1 %iter_has_next1502, label %for188_yield, label %b212

print_true1565:                                   ; preds = %print_bool1548
  %puts9586 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after1554

print_false1566:                                  ; preds = %print_bool1548
  %puts9585 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after1554

print_list_body1577:                              ; preds = %print_list_body1577.lr.ph, %print_list_body1577
  %storemerge95839657 = phi i32 [ %print_list_next1597, %print_list_body1577 ], [ 1, %print_list_body1577.lr.ph ]
  %print_list_comma_call1585 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base1588 = load ptr, ptr %list_value_base_slot1587, align 8
  %56 = sext i32 %storemerge95839657 to i64
  %list_value_ptr1589 = getelementptr inbounds double, ptr %list_value_base1588, i64 %56
  %list_value1593 = load double, ptr %list_value_ptr1589, align 8
  %print_inline_number_call1595 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1593)
  %print_list_next1597 = add nuw i32 %storemerge95839657, 1
  %print_list_keep_going1580 = icmp ult i32 %print_list_next1597, %list_len1574
  br i1 %print_list_keep_going1580, label %print_list_body1577, label %print_list_after1578, !llvm.loop !5

print_list_after1578:                             ; preds = %print_list_body1577, %print_list_body1577.lr.ph, %print_list1550
  %puts9584 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after1554

print_list_body1605:                              ; preds = %print_list_body1605.lr.ph, %print_list_body1605
  %storemerge95799655 = phi i32 [ %print_list_next1625, %print_list_body1605 ], [ 1, %print_list_body1605.lr.ph ]
  %print_list_comma_call1613 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base1616 = load ptr, ptr %list_value_base_slot1615, align 8
  %57 = sext i32 %storemerge95799655 to i64
  %list_value_ptr1617 = getelementptr inbounds double, ptr %list_value_base1616, i64 %57
  %list_value1621 = load double, ptr %list_value_ptr1617, align 8
  %print_inline_number_call1623 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value1621)
  %print_list_next1625 = add nuw i32 %storemerge95799655, 1
  %print_list_keep_going1608 = icmp ult i32 %print_list_next1625, %list_len1602
  br i1 %print_list_keep_going1608, label %print_list_body1605, label %print_tuple_close1627, !llvm.loop !6

print_tuple_single_comma1626:                     ; preds = %print_list_body1605.lr.ph
  %putchar9580 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1627

print_tuple_close1627:                            ; preds = %print_list_body1605, %print_tuple1551, %print_tuple_single_comma1626
  %puts9581 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after1554

slice_loop_body1748:                              ; preds = %slice_loop_body1748.lr.ph, %list_grow_after1771
  %storemerge93789663 = phi i32 [ 2, %slice_loop_body1748.lr.ph ], [ %slice_next1792, %list_grow_after1771 ]
  %list_value_base1756 = load ptr, ptr %list_value_base_slot1755, align 8
  %58 = zext nneg i32 %storemerge93789663 to i64
  %list_value_ptr1757 = getelementptr inbounds double, ptr %list_value_base1756, i64 %58
  %list_tag_base1759 = load ptr, ptr %list_tag_base_slot1758, align 8
  %list_tag_ptr1760 = getelementptr inbounds i32, ptr %list_tag_base1759, i64 %58
  %list_value1761 = load double, ptr %list_value_ptr1757, align 8
  %list_tag1762 = load i32, ptr %list_tag_ptr1760, align 4
  %list_len1765 = load i32, ptr %list_length_ptr1739, align 4
  %list_capacity1768 = load i32, ptr %list_capacity_ptr1740, align 4
  %list_needs_growth1769.not = icmp ult i32 %list_len1765, %list_capacity1768
  br i1 %list_needs_growth1769.not, label %list_grow_after1771, label %list_grow1770

slice_loop_after1749:                             ; preds = %list_grow_after1771, %b212
  %list_len1817 = load i32, ptr %list_length_ptr1739, align 4
  %len_f641818 = uitofp i32 %list_len1817 to double
  %print_number_call1950 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f641818)
  %list_len1975 = load i32, ptr %list_length_ptr1739, align 4
  %list_iter_len_f641976 = uitofp i32 %list_len1975 to double
  %iter_has_next19939669.not = icmp eq i32 %list_len1975, 0
  br i1 %iter_has_next19939669.not, label %b280, label %for256_yield.lr.ph

for256_yield.lr.ph:                               ; preds = %slice_loop_after1749
  %59 = sext i32 %list_id1737 to i64
  %list_value_base_slot2007 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %59
  %list_tag_base_slot2010 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %59
  br label %for256_yield

list_grow1770:                                    ; preds = %slice_loop_body1748
  %list_capacity_doubled1772 = shl i32 %list_capacity1768, 1
  %list_required_capacity1773 = add i32 %list_len1765, 1
  %list_new_capacity1775 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1772, i32 %list_required_capacity1773)
  %list_value_bytes1776 = shl i32 %list_new_capacity1775, 3
  %list_tag_bytes1777 = shl i32 %list_new_capacity1775, 2
  %old_list_values1780 = load ptr, ptr %list_value_base_slot1743, align 8
  %old_list_tags1781 = load ptr, ptr %list_tag_base_slot1744, align 8
  %new_list_values1782 = tail call ptr @realloc(ptr %old_list_values1780, i32 %list_value_bytes1776)
  %new_list_tags1783 = tail call ptr @realloc(ptr %old_list_tags1781, i32 %list_tag_bytes1777)
  store ptr %new_list_values1782, ptr %list_value_base_slot1743, align 8
  store ptr %new_list_tags1783, ptr %list_tag_base_slot1744, align 8
  store i32 %list_new_capacity1775, ptr %list_capacity_ptr1740, align 4
  br label %list_grow_after1771

list_grow_after1771:                              ; preds = %list_grow1770, %slice_loop_body1748
  %list_value_base1786 = load ptr, ptr %list_value_base_slot1743, align 8
  %60 = sext i32 %list_len1765 to i64
  %list_value_ptr1787 = getelementptr inbounds double, ptr %list_value_base1786, i64 %60
  %list_tag_base1789 = load ptr, ptr %list_tag_base_slot1744, align 8
  %list_tag_ptr1790 = getelementptr inbounds i32, ptr %list_tag_base1789, i64 %60
  store double %list_value1761, ptr %list_value_ptr1787, align 8
  store i32 %list_tag1762, ptr %list_tag_ptr1790, align 4
  %list_len_inc1791 = add i32 %list_len1765, 1
  store i32 %list_len_inc1791, ptr %list_length_ptr1739, align 4
  %slice_next1792 = add nuw nsw i32 %storemerge93789663, 1
  %slice_in_range_pos1751 = icmp slt i32 %slice_next1792, %clamped_end_hi1736
  br i1 %slice_in_range_pos1751, label %slice_loop_body1748, label %slice_loop_after1749

for256_yield:                                     ; preds = %for256_yield.lr.ph, %print_after2045
  %iter_next199496689670 = phi double [ 0.000000e+00, %for256_yield.lr.ph ], [ %iter_next1994, %print_after2045 ]
  %iter_next1994 = fadd double %iter_next199496689670, 1.000000e+00
  %list_iter_index2005 = fptoui double %iter_next199496689670 to i32
  %list_value_base2008 = load ptr, ptr %list_value_base_slot2007, align 8
  %61 = sext i32 %list_iter_index2005 to i64
  %list_value_ptr2009 = getelementptr inbounds double, ptr %list_value_base2008, i64 %61
  %list_tag_base2011 = load ptr, ptr %list_tag_base_slot2010, align 8
  %list_tag_ptr2012 = getelementptr inbounds i32, ptr %list_tag_base2011, i64 %61
  %list_value2013 = load double, ptr %list_value_ptr2009, align 8
  %list_tag2014 = load i32, ptr %list_tag_ptr2012, align 4
  switch i32 %list_tag2014, label %print_number2044 [
    i32 1, label %print_bool2039
    i32 5, label %print_list2041
    i32 7, label %print_tuple2042
    i32 6, label %print_dict2043
    i32 4, label %print_after2045
  ]

print_bool2039:                                   ; preds = %for256_yield
  %bool_true2055 = fcmp ueq double %list_value2013, 0.000000e+00
  br i1 %bool_true2055, label %print_false2057, label %print_true2056

print_list2041:                                   ; preds = %for256_yield
  %putchar9568 = tail call i32 @putchar(i32 91)
  %list_len_id2063 = fptoui double %list_value2013 to i32
  %62 = sext i32 %list_len_id2063 to i64
  %list_length_ptr2064 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %62
  %list_len2065 = load i32, ptr %list_length_ptr2064, align 4
  %print_list_keep_going20719666.not = icmp eq i32 %list_len2065, 0
  br i1 %print_list_keep_going20719666.not, label %print_list_after2069, label %print_list_body2068.lr.ph

print_list_body2068.lr.ph:                        ; preds = %print_list2041
  %list_value_base_slot2078 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %62
  %list_value_base2079.peel = load ptr, ptr %list_value_base_slot2078, align 8
  %list_value2084.peel = load double, ptr %list_value_base2079.peel, align 8
  %print_inline_number_call2086.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2084.peel)
  %print_list_keep_going2071.peel.not = icmp eq i32 %list_len2065, 1
  br i1 %print_list_keep_going2071.peel.not, label %print_list_after2069, label %print_list_body2068

print_tuple2042:                                  ; preds = %for256_yield
  %putchar9564 = tail call i32 @putchar(i32 40)
  %list_len_id2091 = fptoui double %list_value2013 to i32
  %63 = sext i32 %list_len_id2091 to i64
  %list_length_ptr2092 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %63
  %list_len2093 = load i32, ptr %list_length_ptr2092, align 4
  %cond9830 = icmp eq i32 %list_len2093, 0
  br i1 %cond9830, label %print_tuple_close2118, label %print_list_body2096.lr.ph

print_list_body2096.lr.ph:                        ; preds = %print_tuple2042
  %list_value_base_slot2106 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %63
  %list_value_base2107.peel = load ptr, ptr %list_value_base_slot2106, align 8
  %list_value2112.peel = load double, ptr %list_value_base2107.peel, align 8
  %print_inline_number_call2114.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2112.peel)
  %cond9831 = icmp eq i32 %list_len2093, 1
  br i1 %cond9831, label %print_tuple_single_comma2117, label %print_list_body2096

print_dict2043:                                   ; preds = %for256_yield
  %putchar9561 = tail call i32 @putchar(i32 123)
  %puts9563 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after2045

print_number2044:                                 ; preds = %for256_yield
  %print_number_call2160 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value2013)
  br label %print_after2045

print_after2045:                                  ; preds = %for256_yield, %print_number2044, %print_dict2043, %print_tuple_close2118, %print_list_after2069, %print_false2057, %print_true2056
  %iter_has_next1993 = fcmp olt double %iter_next1994, %list_iter_len_f641976
  br i1 %iter_has_next1993, label %for256_yield, label %b280

print_true2056:                                   ; preds = %print_bool2039
  %puts9572 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after2045

print_false2057:                                  ; preds = %print_bool2039
  %puts9571 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after2045

print_list_body2068:                              ; preds = %print_list_body2068.lr.ph, %print_list_body2068
  %storemerge95699667 = phi i32 [ %print_list_next2088, %print_list_body2068 ], [ 1, %print_list_body2068.lr.ph ]
  %print_list_comma_call2076 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base2079 = load ptr, ptr %list_value_base_slot2078, align 8
  %64 = sext i32 %storemerge95699667 to i64
  %list_value_ptr2080 = getelementptr inbounds double, ptr %list_value_base2079, i64 %64
  %list_value2084 = load double, ptr %list_value_ptr2080, align 8
  %print_inline_number_call2086 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2084)
  %print_list_next2088 = add nuw i32 %storemerge95699667, 1
  %print_list_keep_going2071 = icmp ult i32 %print_list_next2088, %list_len2065
  br i1 %print_list_keep_going2071, label %print_list_body2068, label %print_list_after2069, !llvm.loop !7

print_list_after2069:                             ; preds = %print_list_body2068, %print_list_body2068.lr.ph, %print_list2041
  %puts9570 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after2045

print_list_body2096:                              ; preds = %print_list_body2096.lr.ph, %print_list_body2096
  %storemerge95659665 = phi i32 [ %print_list_next2116, %print_list_body2096 ], [ 1, %print_list_body2096.lr.ph ]
  %print_list_comma_call2104 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base2107 = load ptr, ptr %list_value_base_slot2106, align 8
  %65 = sext i32 %storemerge95659665 to i64
  %list_value_ptr2108 = getelementptr inbounds double, ptr %list_value_base2107, i64 %65
  %list_value2112 = load double, ptr %list_value_ptr2108, align 8
  %print_inline_number_call2114 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2112)
  %print_list_next2116 = add nuw i32 %storemerge95659665, 1
  %print_list_keep_going2099 = icmp ult i32 %print_list_next2116, %list_len2093
  br i1 %print_list_keep_going2099, label %print_list_body2096, label %print_tuple_close2118, !llvm.loop !8

print_tuple_single_comma2117:                     ; preds = %print_list_body2096.lr.ph
  %putchar9566 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2118

print_tuple_close2118:                            ; preds = %print_list_body2096, %print_tuple2042, %print_tuple_single_comma2117
  %puts9567 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after2045

slice_loop_body2259:                              ; preds = %slice_loop_body2259.lr.ph, %list_grow_after2282
  %storemerge93799673 = phi i32 [ 1, %slice_loop_body2259.lr.ph ], [ %slice_next2303, %list_grow_after2282 ]
  %list_value_base2267 = load ptr, ptr %list_value_base_slot2266, align 8
  %66 = zext nneg i32 %storemerge93799673 to i64
  %list_value_ptr2268 = getelementptr inbounds double, ptr %list_value_base2267, i64 %66
  %list_tag_base2270 = load ptr, ptr %list_tag_base_slot2269, align 8
  %list_tag_ptr2271 = getelementptr inbounds i32, ptr %list_tag_base2270, i64 %66
  %list_value2272 = load double, ptr %list_value_ptr2268, align 8
  %list_tag2273 = load i32, ptr %list_tag_ptr2271, align 4
  %list_len2276 = load i32, ptr %list_length_ptr2250, align 4
  %list_capacity2279 = load i32, ptr %list_capacity_ptr2251, align 4
  %list_needs_growth2280.not = icmp ult i32 %list_len2276, %list_capacity2279
  br i1 %list_needs_growth2280.not, label %list_grow_after2282, label %list_grow2281

slice_loop_after2260:                             ; preds = %list_grow_after2282, %b280
  %list_len2328 = load i32, ptr %list_length_ptr2250, align 4
  %len_f642329 = uitofp i32 %list_len2328 to double
  %print_number_call2461 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f642329)
  %list_len2486 = load i32, ptr %list_length_ptr2250, align 4
  %list_iter_len_f642487 = uitofp i32 %list_len2486 to double
  %iter_has_next25049679.not = icmp eq i32 %list_len2486, 0
  br i1 %iter_has_next25049679.not, label %b354, label %for330_yield.lr.ph

for330_yield.lr.ph:                               ; preds = %slice_loop_after2260
  %67 = sext i32 %list_id2248 to i64
  %list_value_base_slot2518 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %67
  %list_tag_base_slot2521 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %67
  br label %for330_yield

list_grow2281:                                    ; preds = %slice_loop_body2259
  %list_capacity_doubled2283 = shl i32 %list_capacity2279, 1
  %list_required_capacity2284 = add i32 %list_len2276, 1
  %list_new_capacity2286 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2283, i32 %list_required_capacity2284)
  %list_value_bytes2287 = shl i32 %list_new_capacity2286, 3
  %list_tag_bytes2288 = shl i32 %list_new_capacity2286, 2
  %old_list_values2291 = load ptr, ptr %list_value_base_slot2254, align 8
  %old_list_tags2292 = load ptr, ptr %list_tag_base_slot2255, align 8
  %new_list_values2293 = tail call ptr @realloc(ptr %old_list_values2291, i32 %list_value_bytes2287)
  %new_list_tags2294 = tail call ptr @realloc(ptr %old_list_tags2292, i32 %list_tag_bytes2288)
  store ptr %new_list_values2293, ptr %list_value_base_slot2254, align 8
  store ptr %new_list_tags2294, ptr %list_tag_base_slot2255, align 8
  store i32 %list_new_capacity2286, ptr %list_capacity_ptr2251, align 4
  br label %list_grow_after2282

list_grow_after2282:                              ; preds = %list_grow2281, %slice_loop_body2259
  %list_value_base2297 = load ptr, ptr %list_value_base_slot2254, align 8
  %68 = sext i32 %list_len2276 to i64
  %list_value_ptr2298 = getelementptr inbounds double, ptr %list_value_base2297, i64 %68
  %list_tag_base2300 = load ptr, ptr %list_tag_base_slot2255, align 8
  %list_tag_ptr2301 = getelementptr inbounds i32, ptr %list_tag_base2300, i64 %68
  store double %list_value2272, ptr %list_value_ptr2298, align 8
  store i32 %list_tag2273, ptr %list_tag_ptr2301, align 4
  %list_len_inc2302 = add i32 %list_len2276, 1
  store i32 %list_len_inc2302, ptr %list_length_ptr2250, align 4
  %slice_next2303 = add nuw nsw i32 %storemerge93799673, 2
  %slice_in_range_pos2262 = icmp slt i32 %slice_next2303, %clamped_end_hi2247
  br i1 %slice_in_range_pos2262, label %slice_loop_body2259, label %slice_loop_after2260

for330_yield:                                     ; preds = %for330_yield.lr.ph, %print_after2556
  %iter_next250596789680 = phi double [ 0.000000e+00, %for330_yield.lr.ph ], [ %iter_next2505, %print_after2556 ]
  %iter_next2505 = fadd double %iter_next250596789680, 1.000000e+00
  %list_iter_index2516 = fptoui double %iter_next250596789680 to i32
  %list_value_base2519 = load ptr, ptr %list_value_base_slot2518, align 8
  %69 = sext i32 %list_iter_index2516 to i64
  %list_value_ptr2520 = getelementptr inbounds double, ptr %list_value_base2519, i64 %69
  %list_tag_base2522 = load ptr, ptr %list_tag_base_slot2521, align 8
  %list_tag_ptr2523 = getelementptr inbounds i32, ptr %list_tag_base2522, i64 %69
  %list_value2524 = load double, ptr %list_value_ptr2520, align 8
  %list_tag2525 = load i32, ptr %list_tag_ptr2523, align 4
  switch i32 %list_tag2525, label %print_number2555 [
    i32 1, label %print_bool2550
    i32 5, label %print_list2552
    i32 7, label %print_tuple2553
    i32 6, label %print_dict2554
    i32 4, label %print_after2556
  ]

print_bool2550:                                   ; preds = %for330_yield
  %bool_true2566 = fcmp ueq double %list_value2524, 0.000000e+00
  br i1 %bool_true2566, label %print_false2568, label %print_true2567

print_list2552:                                   ; preds = %for330_yield
  %putchar9554 = tail call i32 @putchar(i32 91)
  %list_len_id2574 = fptoui double %list_value2524 to i32
  %70 = sext i32 %list_len_id2574 to i64
  %list_length_ptr2575 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %70
  %list_len2576 = load i32, ptr %list_length_ptr2575, align 4
  %print_list_keep_going25829676.not = icmp eq i32 %list_len2576, 0
  br i1 %print_list_keep_going25829676.not, label %print_list_after2580, label %print_list_body2579.lr.ph

print_list_body2579.lr.ph:                        ; preds = %print_list2552
  %list_value_base_slot2589 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %70
  %list_value_base2590.peel = load ptr, ptr %list_value_base_slot2589, align 8
  %list_value2595.peel = load double, ptr %list_value_base2590.peel, align 8
  %print_inline_number_call2597.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2595.peel)
  %print_list_keep_going2582.peel.not = icmp eq i32 %list_len2576, 1
  br i1 %print_list_keep_going2582.peel.not, label %print_list_after2580, label %print_list_body2579

print_tuple2553:                                  ; preds = %for330_yield
  %putchar9550 = tail call i32 @putchar(i32 40)
  %list_len_id2602 = fptoui double %list_value2524 to i32
  %71 = sext i32 %list_len_id2602 to i64
  %list_length_ptr2603 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %71
  %list_len2604 = load i32, ptr %list_length_ptr2603, align 4
  %cond9832 = icmp eq i32 %list_len2604, 0
  br i1 %cond9832, label %print_tuple_close2629, label %print_list_body2607.lr.ph

print_list_body2607.lr.ph:                        ; preds = %print_tuple2553
  %list_value_base_slot2617 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %71
  %list_value_base2618.peel = load ptr, ptr %list_value_base_slot2617, align 8
  %list_value2623.peel = load double, ptr %list_value_base2618.peel, align 8
  %print_inline_number_call2625.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2623.peel)
  %cond9833 = icmp eq i32 %list_len2604, 1
  br i1 %cond9833, label %print_tuple_single_comma2628, label %print_list_body2607

print_dict2554:                                   ; preds = %for330_yield
  %putchar9547 = tail call i32 @putchar(i32 123)
  %puts9549 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after2556

print_number2555:                                 ; preds = %for330_yield
  %print_number_call2671 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value2524)
  br label %print_after2556

print_after2556:                                  ; preds = %for330_yield, %print_number2555, %print_dict2554, %print_tuple_close2629, %print_list_after2580, %print_false2568, %print_true2567
  %iter_has_next2504 = fcmp olt double %iter_next2505, %list_iter_len_f642487
  br i1 %iter_has_next2504, label %for330_yield, label %b354

print_true2567:                                   ; preds = %print_bool2550
  %puts9558 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after2556

print_false2568:                                  ; preds = %print_bool2550
  %puts9557 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after2556

print_list_body2579:                              ; preds = %print_list_body2579.lr.ph, %print_list_body2579
  %storemerge95559677 = phi i32 [ %print_list_next2599, %print_list_body2579 ], [ 1, %print_list_body2579.lr.ph ]
  %print_list_comma_call2587 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base2590 = load ptr, ptr %list_value_base_slot2589, align 8
  %72 = sext i32 %storemerge95559677 to i64
  %list_value_ptr2591 = getelementptr inbounds double, ptr %list_value_base2590, i64 %72
  %list_value2595 = load double, ptr %list_value_ptr2591, align 8
  %print_inline_number_call2597 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2595)
  %print_list_next2599 = add nuw i32 %storemerge95559677, 1
  %print_list_keep_going2582 = icmp ult i32 %print_list_next2599, %list_len2576
  br i1 %print_list_keep_going2582, label %print_list_body2579, label %print_list_after2580, !llvm.loop !9

print_list_after2580:                             ; preds = %print_list_body2579, %print_list_body2579.lr.ph, %print_list2552
  %puts9556 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after2556

print_list_body2607:                              ; preds = %print_list_body2607.lr.ph, %print_list_body2607
  %storemerge95519675 = phi i32 [ %print_list_next2627, %print_list_body2607 ], [ 1, %print_list_body2607.lr.ph ]
  %print_list_comma_call2615 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base2618 = load ptr, ptr %list_value_base_slot2617, align 8
  %73 = sext i32 %storemerge95519675 to i64
  %list_value_ptr2619 = getelementptr inbounds double, ptr %list_value_base2618, i64 %73
  %list_value2623 = load double, ptr %list_value_ptr2619, align 8
  %print_inline_number_call2625 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value2623)
  %print_list_next2627 = add nuw i32 %storemerge95519675, 1
  %print_list_keep_going2610 = icmp ult i32 %print_list_next2627, %list_len2604
  br i1 %print_list_keep_going2610, label %print_list_body2607, label %print_tuple_close2629, !llvm.loop !10

print_tuple_single_comma2628:                     ; preds = %print_list_body2607.lr.ph
  %putchar9552 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2629

print_tuple_close2629:                            ; preds = %print_list_body2607, %print_tuple2553, %print_tuple_single_comma2628
  %puts9553 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after2556

slice_loop_body2784:                              ; preds = %slice_loop_body2784.lr.ph, %list_grow_after2807
  %storemerge93809683 = phi i32 [ 0, %slice_loop_body2784.lr.ph ], [ %slice_next2828, %list_grow_after2807 ]
  %list_value_base2792 = load ptr, ptr %list_value_base_slot2791, align 8
  %74 = sext i32 %storemerge93809683 to i64
  %list_value_ptr2793 = getelementptr inbounds double, ptr %list_value_base2792, i64 %74
  %list_tag_base2795 = load ptr, ptr %list_tag_base_slot2794, align 8
  %list_tag_ptr2796 = getelementptr inbounds i32, ptr %list_tag_base2795, i64 %74
  %list_value2797 = load double, ptr %list_value_ptr2793, align 8
  %list_tag2798 = load i32, ptr %list_tag_ptr2796, align 4
  %list_len2801 = load i32, ptr %list_length_ptr2774, align 4
  %list_capacity2804 = load i32, ptr %list_capacity_ptr2775, align 4
  %list_needs_growth2805.not = icmp ult i32 %list_len2801, %list_capacity2804
  br i1 %list_needs_growth2805.not, label %list_grow_after2807, label %list_grow2806

slice_loop_after2785:                             ; preds = %list_grow_after2807, %b354
  %list_len2853 = load i32, ptr %list_length_ptr2774, align 4
  %len_f642854 = uitofp i32 %list_len2853 to double
  %print_number_call2986 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f642854)
  %list_len3011 = load i32, ptr %list_length_ptr2774, align 4
  %list_iter_len_f643012 = uitofp i32 %list_len3011 to double
  %iter_has_next30299689.not = icmp eq i32 %list_len3011, 0
  br i1 %iter_has_next30299689.not, label %b428, label %for404_yield.lr.ph

for404_yield.lr.ph:                               ; preds = %slice_loop_after2785
  %75 = sext i32 %list_id2772 to i64
  %list_value_base_slot3043 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %75
  %list_tag_base_slot3046 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %75
  br label %for404_yield

list_grow2806:                                    ; preds = %slice_loop_body2784
  %list_capacity_doubled2808 = shl i32 %list_capacity2804, 1
  %list_required_capacity2809 = add i32 %list_len2801, 1
  %list_new_capacity2811 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2808, i32 %list_required_capacity2809)
  %list_value_bytes2812 = shl i32 %list_new_capacity2811, 3
  %list_tag_bytes2813 = shl i32 %list_new_capacity2811, 2
  %old_list_values2816 = load ptr, ptr %list_value_base_slot2778, align 8
  %old_list_tags2817 = load ptr, ptr %list_tag_base_slot2779, align 8
  %new_list_values2818 = tail call ptr @realloc(ptr %old_list_values2816, i32 %list_value_bytes2812)
  %new_list_tags2819 = tail call ptr @realloc(ptr %old_list_tags2817, i32 %list_tag_bytes2813)
  store ptr %new_list_values2818, ptr %list_value_base_slot2778, align 8
  store ptr %new_list_tags2819, ptr %list_tag_base_slot2779, align 8
  store i32 %list_new_capacity2811, ptr %list_capacity_ptr2775, align 4
  br label %list_grow_after2807

list_grow_after2807:                              ; preds = %list_grow2806, %slice_loop_body2784
  %list_value_base2822 = load ptr, ptr %list_value_base_slot2778, align 8
  %76 = sext i32 %list_len2801 to i64
  %list_value_ptr2823 = getelementptr inbounds double, ptr %list_value_base2822, i64 %76
  %list_tag_base2825 = load ptr, ptr %list_tag_base_slot2779, align 8
  %list_tag_ptr2826 = getelementptr inbounds i32, ptr %list_tag_base2825, i64 %76
  store double %list_value2797, ptr %list_value_ptr2823, align 8
  store i32 %list_tag2798, ptr %list_tag_ptr2826, align 4
  %list_len_inc2827 = add i32 %list_len2801, 1
  store i32 %list_len_inc2827, ptr %list_length_ptr2774, align 4
  %slice_next2828 = add i32 %storemerge93809683, 3
  %slice_in_range_pos2787 = icmp slt i32 %slice_next2828, %list_len2742
  br i1 %slice_in_range_pos2787, label %slice_loop_body2784, label %slice_loop_after2785

for404_yield:                                     ; preds = %for404_yield.lr.ph, %print_after3081
  %iter_next303096889690 = phi double [ 0.000000e+00, %for404_yield.lr.ph ], [ %iter_next3030, %print_after3081 ]
  %iter_next3030 = fadd double %iter_next303096889690, 1.000000e+00
  %list_iter_index3041 = fptoui double %iter_next303096889690 to i32
  %list_value_base3044 = load ptr, ptr %list_value_base_slot3043, align 8
  %77 = sext i32 %list_iter_index3041 to i64
  %list_value_ptr3045 = getelementptr inbounds double, ptr %list_value_base3044, i64 %77
  %list_tag_base3047 = load ptr, ptr %list_tag_base_slot3046, align 8
  %list_tag_ptr3048 = getelementptr inbounds i32, ptr %list_tag_base3047, i64 %77
  %list_value3049 = load double, ptr %list_value_ptr3045, align 8
  %list_tag3050 = load i32, ptr %list_tag_ptr3048, align 4
  switch i32 %list_tag3050, label %print_number3080 [
    i32 1, label %print_bool3075
    i32 5, label %print_list3077
    i32 7, label %print_tuple3078
    i32 6, label %print_dict3079
    i32 4, label %print_after3081
  ]

print_bool3075:                                   ; preds = %for404_yield
  %bool_true3091 = fcmp ueq double %list_value3049, 0.000000e+00
  br i1 %bool_true3091, label %print_false3093, label %print_true3092

print_list3077:                                   ; preds = %for404_yield
  %putchar9540 = tail call i32 @putchar(i32 91)
  %list_len_id3099 = fptoui double %list_value3049 to i32
  %78 = sext i32 %list_len_id3099 to i64
  %list_length_ptr3100 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %78
  %list_len3101 = load i32, ptr %list_length_ptr3100, align 4
  %print_list_keep_going31079686.not = icmp eq i32 %list_len3101, 0
  br i1 %print_list_keep_going31079686.not, label %print_list_after3105, label %print_list_body3104.lr.ph

print_list_body3104.lr.ph:                        ; preds = %print_list3077
  %list_value_base_slot3114 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %78
  %list_value_base3115.peel = load ptr, ptr %list_value_base_slot3114, align 8
  %list_value3120.peel = load double, ptr %list_value_base3115.peel, align 8
  %print_inline_number_call3122.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3120.peel)
  %print_list_keep_going3107.peel.not = icmp eq i32 %list_len3101, 1
  br i1 %print_list_keep_going3107.peel.not, label %print_list_after3105, label %print_list_body3104

print_tuple3078:                                  ; preds = %for404_yield
  %putchar9536 = tail call i32 @putchar(i32 40)
  %list_len_id3127 = fptoui double %list_value3049 to i32
  %79 = sext i32 %list_len_id3127 to i64
  %list_length_ptr3128 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %79
  %list_len3129 = load i32, ptr %list_length_ptr3128, align 4
  %cond9834 = icmp eq i32 %list_len3129, 0
  br i1 %cond9834, label %print_tuple_close3154, label %print_list_body3132.lr.ph

print_list_body3132.lr.ph:                        ; preds = %print_tuple3078
  %list_value_base_slot3142 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %79
  %list_value_base3143.peel = load ptr, ptr %list_value_base_slot3142, align 8
  %list_value3148.peel = load double, ptr %list_value_base3143.peel, align 8
  %print_inline_number_call3150.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3148.peel)
  %cond9835 = icmp eq i32 %list_len3129, 1
  br i1 %cond9835, label %print_tuple_single_comma3153, label %print_list_body3132

print_dict3079:                                   ; preds = %for404_yield
  %putchar9533 = tail call i32 @putchar(i32 123)
  %puts9535 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after3081

print_number3080:                                 ; preds = %for404_yield
  %print_number_call3196 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value3049)
  br label %print_after3081

print_after3081:                                  ; preds = %for404_yield, %print_number3080, %print_dict3079, %print_tuple_close3154, %print_list_after3105, %print_false3093, %print_true3092
  %iter_has_next3029 = fcmp olt double %iter_next3030, %list_iter_len_f643012
  br i1 %iter_has_next3029, label %for404_yield, label %b428

print_true3092:                                   ; preds = %print_bool3075
  %puts9544 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after3081

print_false3093:                                  ; preds = %print_bool3075
  %puts9543 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after3081

print_list_body3104:                              ; preds = %print_list_body3104.lr.ph, %print_list_body3104
  %storemerge95419687 = phi i32 [ %print_list_next3124, %print_list_body3104 ], [ 1, %print_list_body3104.lr.ph ]
  %print_list_comma_call3112 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base3115 = load ptr, ptr %list_value_base_slot3114, align 8
  %80 = sext i32 %storemerge95419687 to i64
  %list_value_ptr3116 = getelementptr inbounds double, ptr %list_value_base3115, i64 %80
  %list_value3120 = load double, ptr %list_value_ptr3116, align 8
  %print_inline_number_call3122 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3120)
  %print_list_next3124 = add nuw i32 %storemerge95419687, 1
  %print_list_keep_going3107 = icmp ult i32 %print_list_next3124, %list_len3101
  br i1 %print_list_keep_going3107, label %print_list_body3104, label %print_list_after3105, !llvm.loop !11

print_list_after3105:                             ; preds = %print_list_body3104, %print_list_body3104.lr.ph, %print_list3077
  %puts9542 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after3081

print_list_body3132:                              ; preds = %print_list_body3132.lr.ph, %print_list_body3132
  %storemerge95379685 = phi i32 [ %print_list_next3152, %print_list_body3132 ], [ 1, %print_list_body3132.lr.ph ]
  %print_list_comma_call3140 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base3143 = load ptr, ptr %list_value_base_slot3142, align 8
  %81 = sext i32 %storemerge95379685 to i64
  %list_value_ptr3144 = getelementptr inbounds double, ptr %list_value_base3143, i64 %81
  %list_value3148 = load double, ptr %list_value_ptr3144, align 8
  %print_inline_number_call3150 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3148)
  %print_list_next3152 = add nuw i32 %storemerge95379685, 1
  %print_list_keep_going3135 = icmp ult i32 %print_list_next3152, %list_len3129
  br i1 %print_list_keep_going3135, label %print_list_body3132, label %print_tuple_close3154, !llvm.loop !12

print_tuple_single_comma3153:                     ; preds = %print_list_body3132.lr.ph
  %putchar9538 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3154

print_tuple_close3154:                            ; preds = %print_list_body3132, %print_tuple3078, %print_tuple_single_comma3153
  %puts9539 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after3081

slice_loop_body3309:                              ; preds = %b428, %list_grow_after3332
  %storemerge93819693 = phi i32 [ %clamped_start3281, %b428 ], [ %slice_next3353, %list_grow_after3332 ]
  %list_value_base3317 = load ptr, ptr %list_value_base_slot3316, align 8
  %82 = sext i32 %storemerge93819693 to i64
  %list_value_ptr3318 = getelementptr inbounds double, ptr %list_value_base3317, i64 %82
  %list_tag_base3320 = load ptr, ptr %list_tag_base_slot3319, align 8
  %list_tag_ptr3321 = getelementptr inbounds i32, ptr %list_tag_base3320, i64 %82
  %list_value3322 = load double, ptr %list_value_ptr3318, align 8
  %list_tag3323 = load i32, ptr %list_tag_ptr3321, align 4
  %list_len3326 = load i32, ptr %list_length_ptr3299, align 4
  %list_capacity3329 = load i32, ptr %list_capacity_ptr3300, align 4
  %list_needs_growth3330.not = icmp ult i32 %list_len3326, %list_capacity3329
  br i1 %list_needs_growth3330.not, label %list_grow_after3332, label %list_grow3331

slice_loop_after3310:                             ; preds = %list_grow_after3332
  %list_len3378 = load i32, ptr %list_length_ptr3299, align 4
  %len_f643379 = uitofp i32 %list_len3378 to double
  %print_number_call3511 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f643379)
  %list_len3536 = load i32, ptr %list_length_ptr3299, align 4
  %list_iter_len_f643537 = uitofp i32 %list_len3536 to double
  %iter_has_next35549699.not = icmp eq i32 %list_len3536, 0
  br i1 %iter_has_next35549699.not, label %b502, label %for478_yield.lr.ph

for478_yield.lr.ph:                               ; preds = %slice_loop_after3310
  %83 = sext i32 %list_id3297 to i64
  %list_value_base_slot3568 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %83
  %list_tag_base_slot3571 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %83
  br label %for478_yield

list_grow3331:                                    ; preds = %slice_loop_body3309
  %list_capacity_doubled3333 = shl i32 %list_capacity3329, 1
  %list_required_capacity3334 = add i32 %list_len3326, 1
  %list_new_capacity3336 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3333, i32 %list_required_capacity3334)
  %list_value_bytes3337 = shl i32 %list_new_capacity3336, 3
  %list_tag_bytes3338 = shl i32 %list_new_capacity3336, 2
  %old_list_values3341 = load ptr, ptr %list_value_base_slot3303, align 8
  %old_list_tags3342 = load ptr, ptr %list_tag_base_slot3304, align 8
  %new_list_values3343 = tail call ptr @realloc(ptr %old_list_values3341, i32 %list_value_bytes3337)
  %new_list_tags3344 = tail call ptr @realloc(ptr %old_list_tags3342, i32 %list_tag_bytes3338)
  store ptr %new_list_values3343, ptr %list_value_base_slot3303, align 8
  store ptr %new_list_tags3344, ptr %list_tag_base_slot3304, align 8
  store i32 %list_new_capacity3336, ptr %list_capacity_ptr3300, align 4
  br label %list_grow_after3332

list_grow_after3332:                              ; preds = %list_grow3331, %slice_loop_body3309
  %list_value_base3347 = load ptr, ptr %list_value_base_slot3303, align 8
  %84 = sext i32 %list_len3326 to i64
  %list_value_ptr3348 = getelementptr inbounds double, ptr %list_value_base3347, i64 %84
  %list_tag_base3350 = load ptr, ptr %list_tag_base_slot3304, align 8
  %list_tag_ptr3351 = getelementptr inbounds i32, ptr %list_tag_base3350, i64 %84
  store double %list_value3322, ptr %list_value_ptr3348, align 8
  store i32 %list_tag3323, ptr %list_tag_ptr3351, align 4
  %list_len_inc3352 = add i32 %list_len3326, 1
  store i32 %list_len_inc3352, ptr %list_length_ptr3299, align 4
  %slice_next3353 = add nsw i32 %storemerge93819693, -1
  %slice_in_range_neg3313 = icmp sgt i32 %slice_next3353, %clamped_end_hi3296
  br i1 %slice_in_range_neg3313, label %slice_loop_body3309, label %slice_loop_after3310

for478_yield:                                     ; preds = %for478_yield.lr.ph, %print_after3606
  %iter_next355596989700 = phi double [ 0.000000e+00, %for478_yield.lr.ph ], [ %iter_next3555, %print_after3606 ]
  %iter_next3555 = fadd double %iter_next355596989700, 1.000000e+00
  %list_iter_index3566 = fptoui double %iter_next355596989700 to i32
  %list_value_base3569 = load ptr, ptr %list_value_base_slot3568, align 8
  %85 = sext i32 %list_iter_index3566 to i64
  %list_value_ptr3570 = getelementptr inbounds double, ptr %list_value_base3569, i64 %85
  %list_tag_base3572 = load ptr, ptr %list_tag_base_slot3571, align 8
  %list_tag_ptr3573 = getelementptr inbounds i32, ptr %list_tag_base3572, i64 %85
  %list_value3574 = load double, ptr %list_value_ptr3570, align 8
  %list_tag3575 = load i32, ptr %list_tag_ptr3573, align 4
  switch i32 %list_tag3575, label %print_number3605 [
    i32 1, label %print_bool3600
    i32 5, label %print_list3602
    i32 7, label %print_tuple3603
    i32 6, label %print_dict3604
    i32 4, label %print_after3606
  ]

print_bool3600:                                   ; preds = %for478_yield
  %bool_true3616 = fcmp ueq double %list_value3574, 0.000000e+00
  br i1 %bool_true3616, label %print_false3618, label %print_true3617

print_list3602:                                   ; preds = %for478_yield
  %putchar9526 = tail call i32 @putchar(i32 91)
  %list_len_id3624 = fptoui double %list_value3574 to i32
  %86 = sext i32 %list_len_id3624 to i64
  %list_length_ptr3625 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %86
  %list_len3626 = load i32, ptr %list_length_ptr3625, align 4
  %print_list_keep_going36329696.not = icmp eq i32 %list_len3626, 0
  br i1 %print_list_keep_going36329696.not, label %print_list_after3630, label %print_list_body3629.lr.ph

print_list_body3629.lr.ph:                        ; preds = %print_list3602
  %list_value_base_slot3639 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %86
  %list_value_base3640.peel = load ptr, ptr %list_value_base_slot3639, align 8
  %list_value3645.peel = load double, ptr %list_value_base3640.peel, align 8
  %print_inline_number_call3647.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3645.peel)
  %print_list_keep_going3632.peel.not = icmp eq i32 %list_len3626, 1
  br i1 %print_list_keep_going3632.peel.not, label %print_list_after3630, label %print_list_body3629

print_tuple3603:                                  ; preds = %for478_yield
  %putchar9522 = tail call i32 @putchar(i32 40)
  %list_len_id3652 = fptoui double %list_value3574 to i32
  %87 = sext i32 %list_len_id3652 to i64
  %list_length_ptr3653 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %87
  %list_len3654 = load i32, ptr %list_length_ptr3653, align 4
  %cond9836 = icmp eq i32 %list_len3654, 0
  br i1 %cond9836, label %print_tuple_close3679, label %print_list_body3657.lr.ph

print_list_body3657.lr.ph:                        ; preds = %print_tuple3603
  %list_value_base_slot3667 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %87
  %list_value_base3668.peel = load ptr, ptr %list_value_base_slot3667, align 8
  %list_value3673.peel = load double, ptr %list_value_base3668.peel, align 8
  %print_inline_number_call3675.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3673.peel)
  %cond9837 = icmp eq i32 %list_len3654, 1
  br i1 %cond9837, label %print_tuple_single_comma3678, label %print_list_body3657

print_dict3604:                                   ; preds = %for478_yield
  %putchar9519 = tail call i32 @putchar(i32 123)
  %puts9521 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after3606

print_number3605:                                 ; preds = %for478_yield
  %print_number_call3721 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value3574)
  br label %print_after3606

print_after3606:                                  ; preds = %for478_yield, %print_number3605, %print_dict3604, %print_tuple_close3679, %print_list_after3630, %print_false3618, %print_true3617
  %iter_has_next3554 = fcmp olt double %iter_next3555, %list_iter_len_f643537
  br i1 %iter_has_next3554, label %for478_yield, label %b502

print_true3617:                                   ; preds = %print_bool3600
  %puts9530 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after3606

print_false3618:                                  ; preds = %print_bool3600
  %puts9529 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after3606

print_list_body3629:                              ; preds = %print_list_body3629.lr.ph, %print_list_body3629
  %storemerge95279697 = phi i32 [ %print_list_next3649, %print_list_body3629 ], [ 1, %print_list_body3629.lr.ph ]
  %print_list_comma_call3637 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base3640 = load ptr, ptr %list_value_base_slot3639, align 8
  %88 = sext i32 %storemerge95279697 to i64
  %list_value_ptr3641 = getelementptr inbounds double, ptr %list_value_base3640, i64 %88
  %list_value3645 = load double, ptr %list_value_ptr3641, align 8
  %print_inline_number_call3647 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3645)
  %print_list_next3649 = add nuw i32 %storemerge95279697, 1
  %print_list_keep_going3632 = icmp ult i32 %print_list_next3649, %list_len3626
  br i1 %print_list_keep_going3632, label %print_list_body3629, label %print_list_after3630, !llvm.loop !13

print_list_after3630:                             ; preds = %print_list_body3629, %print_list_body3629.lr.ph, %print_list3602
  %puts9528 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after3606

print_list_body3657:                              ; preds = %print_list_body3657.lr.ph, %print_list_body3657
  %storemerge95239695 = phi i32 [ %print_list_next3677, %print_list_body3657 ], [ 1, %print_list_body3657.lr.ph ]
  %print_list_comma_call3665 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base3668 = load ptr, ptr %list_value_base_slot3667, align 8
  %89 = sext i32 %storemerge95239695 to i64
  %list_value_ptr3669 = getelementptr inbounds double, ptr %list_value_base3668, i64 %89
  %list_value3673 = load double, ptr %list_value_ptr3669, align 8
  %print_inline_number_call3675 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value3673)
  %print_list_next3677 = add nuw i32 %storemerge95239695, 1
  %print_list_keep_going3660 = icmp ult i32 %print_list_next3677, %list_len3654
  br i1 %print_list_keep_going3660, label %print_list_body3657, label %print_tuple_close3679, !llvm.loop !14

print_tuple_single_comma3678:                     ; preds = %print_list_body3657.lr.ph
  %putchar9524 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3679

print_tuple_close3679:                            ; preds = %print_list_body3657, %print_tuple3603, %print_tuple_single_comma3678
  %puts9525 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after3606

slice_loop_body3834:                              ; preds = %b502, %list_grow_after3857
  %storemerge93829702 = phi i32 [ 7, %b502 ], [ %slice_next3878, %list_grow_after3857 ]
  %list_value_base3842 = load ptr, ptr %list_value_base_slot3841, align 8
  %90 = sext i32 %storemerge93829702 to i64
  %list_value_ptr3843 = getelementptr inbounds double, ptr %list_value_base3842, i64 %90
  %list_tag_base3845 = load ptr, ptr %list_tag_base_slot3844, align 8
  %list_tag_ptr3846 = getelementptr inbounds i32, ptr %list_tag_base3845, i64 %90
  %list_value3847 = load double, ptr %list_value_ptr3843, align 8
  %list_tag3848 = load i32, ptr %list_tag_ptr3846, align 4
  %list_len3851 = load i32, ptr %list_length_ptr3824, align 4
  %list_capacity3854 = load i32, ptr %list_capacity_ptr3825, align 4
  %list_needs_growth3855.not = icmp ult i32 %list_len3851, %list_capacity3854
  br i1 %list_needs_growth3855.not, label %list_grow_after3857, label %list_grow3856

slice_loop_after3835:                             ; preds = %list_grow_after3857
  %list_len3903 = load i32, ptr %list_length_ptr3824, align 4
  %len_f643904 = uitofp i32 %list_len3903 to double
  %print_number_call4036 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f643904)
  %list_len4061 = load i32, ptr %list_length_ptr3824, align 4
  %list_iter_len_f644062 = uitofp i32 %list_len4061 to double
  %iter_has_next40799708.not = icmp eq i32 %list_len4061, 0
  br i1 %iter_has_next40799708.not, label %b576, label %for552_yield.lr.ph

for552_yield.lr.ph:                               ; preds = %slice_loop_after3835
  %91 = sext i32 %list_id3822 to i64
  %list_value_base_slot4093 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %91
  %list_tag_base_slot4096 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %91
  br label %for552_yield

list_grow3856:                                    ; preds = %slice_loop_body3834
  %list_capacity_doubled3858 = shl i32 %list_capacity3854, 1
  %list_required_capacity3859 = add i32 %list_len3851, 1
  %list_new_capacity3861 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3858, i32 %list_required_capacity3859)
  %list_value_bytes3862 = shl i32 %list_new_capacity3861, 3
  %list_tag_bytes3863 = shl i32 %list_new_capacity3861, 2
  %old_list_values3866 = load ptr, ptr %list_value_base_slot3828, align 8
  %old_list_tags3867 = load ptr, ptr %list_tag_base_slot3829, align 8
  %new_list_values3868 = tail call ptr @realloc(ptr %old_list_values3866, i32 %list_value_bytes3862)
  %new_list_tags3869 = tail call ptr @realloc(ptr %old_list_tags3867, i32 %list_tag_bytes3863)
  store ptr %new_list_values3868, ptr %list_value_base_slot3828, align 8
  store ptr %new_list_tags3869, ptr %list_tag_base_slot3829, align 8
  store i32 %list_new_capacity3861, ptr %list_capacity_ptr3825, align 4
  br label %list_grow_after3857

list_grow_after3857:                              ; preds = %list_grow3856, %slice_loop_body3834
  %list_value_base3872 = load ptr, ptr %list_value_base_slot3828, align 8
  %92 = sext i32 %list_len3851 to i64
  %list_value_ptr3873 = getelementptr inbounds double, ptr %list_value_base3872, i64 %92
  %list_tag_base3875 = load ptr, ptr %list_tag_base_slot3829, align 8
  %list_tag_ptr3876 = getelementptr inbounds i32, ptr %list_tag_base3875, i64 %92
  store double %list_value3847, ptr %list_value_ptr3873, align 8
  store i32 %list_tag3848, ptr %list_tag_ptr3876, align 4
  %list_len_inc3877 = add i32 %list_len3851, 1
  store i32 %list_len_inc3877, ptr %list_length_ptr3824, align 4
  %slice_next3878 = add nsw i32 %storemerge93829702, -1
  %slice_in_range_neg3838 = icmp sgt i32 %slice_next3878, %clamped_end_hi3821
  br i1 %slice_in_range_neg3838, label %slice_loop_body3834, label %slice_loop_after3835

for552_yield:                                     ; preds = %for552_yield.lr.ph, %print_after4131
  %iter_next408097079709 = phi double [ 0.000000e+00, %for552_yield.lr.ph ], [ %iter_next4080, %print_after4131 ]
  %iter_next4080 = fadd double %iter_next408097079709, 1.000000e+00
  %list_iter_index4091 = fptoui double %iter_next408097079709 to i32
  %list_value_base4094 = load ptr, ptr %list_value_base_slot4093, align 8
  %93 = sext i32 %list_iter_index4091 to i64
  %list_value_ptr4095 = getelementptr inbounds double, ptr %list_value_base4094, i64 %93
  %list_tag_base4097 = load ptr, ptr %list_tag_base_slot4096, align 8
  %list_tag_ptr4098 = getelementptr inbounds i32, ptr %list_tag_base4097, i64 %93
  %list_value4099 = load double, ptr %list_value_ptr4095, align 8
  %list_tag4100 = load i32, ptr %list_tag_ptr4098, align 4
  switch i32 %list_tag4100, label %print_number4130 [
    i32 1, label %print_bool4125
    i32 5, label %print_list4127
    i32 7, label %print_tuple4128
    i32 6, label %print_dict4129
    i32 4, label %print_after4131
  ]

print_bool4125:                                   ; preds = %for552_yield
  %bool_true4141 = fcmp ueq double %list_value4099, 0.000000e+00
  br i1 %bool_true4141, label %print_false4143, label %print_true4142

print_list4127:                                   ; preds = %for552_yield
  %putchar9512 = tail call i32 @putchar(i32 91)
  %list_len_id4149 = fptoui double %list_value4099 to i32
  %94 = sext i32 %list_len_id4149 to i64
  %list_length_ptr4150 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %94
  %list_len4151 = load i32, ptr %list_length_ptr4150, align 4
  %print_list_keep_going41579705.not = icmp eq i32 %list_len4151, 0
  br i1 %print_list_keep_going41579705.not, label %print_list_after4155, label %print_list_body4154.lr.ph

print_list_body4154.lr.ph:                        ; preds = %print_list4127
  %list_value_base_slot4164 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %94
  %list_value_base4165.peel = load ptr, ptr %list_value_base_slot4164, align 8
  %list_value4170.peel = load double, ptr %list_value_base4165.peel, align 8
  %print_inline_number_call4172.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4170.peel)
  %print_list_keep_going4157.peel.not = icmp eq i32 %list_len4151, 1
  br i1 %print_list_keep_going4157.peel.not, label %print_list_after4155, label %print_list_body4154

print_tuple4128:                                  ; preds = %for552_yield
  %putchar9508 = tail call i32 @putchar(i32 40)
  %list_len_id4177 = fptoui double %list_value4099 to i32
  %95 = sext i32 %list_len_id4177 to i64
  %list_length_ptr4178 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %95
  %list_len4179 = load i32, ptr %list_length_ptr4178, align 4
  %cond9838 = icmp eq i32 %list_len4179, 0
  br i1 %cond9838, label %print_tuple_close4204, label %print_list_body4182.lr.ph

print_list_body4182.lr.ph:                        ; preds = %print_tuple4128
  %list_value_base_slot4192 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %95
  %list_value_base4193.peel = load ptr, ptr %list_value_base_slot4192, align 8
  %list_value4198.peel = load double, ptr %list_value_base4193.peel, align 8
  %print_inline_number_call4200.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4198.peel)
  %cond9839 = icmp eq i32 %list_len4179, 1
  br i1 %cond9839, label %print_tuple_single_comma4203, label %print_list_body4182

print_dict4129:                                   ; preds = %for552_yield
  %putchar9505 = tail call i32 @putchar(i32 123)
  %puts9507 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after4131

print_number4130:                                 ; preds = %for552_yield
  %print_number_call4246 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value4099)
  br label %print_after4131

print_after4131:                                  ; preds = %for552_yield, %print_number4130, %print_dict4129, %print_tuple_close4204, %print_list_after4155, %print_false4143, %print_true4142
  %iter_has_next4079 = fcmp olt double %iter_next4080, %list_iter_len_f644062
  br i1 %iter_has_next4079, label %for552_yield, label %b576

print_true4142:                                   ; preds = %print_bool4125
  %puts9516 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after4131

print_false4143:                                  ; preds = %print_bool4125
  %puts9515 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after4131

print_list_body4154:                              ; preds = %print_list_body4154.lr.ph, %print_list_body4154
  %storemerge95139706 = phi i32 [ %print_list_next4174, %print_list_body4154 ], [ 1, %print_list_body4154.lr.ph ]
  %print_list_comma_call4162 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base4165 = load ptr, ptr %list_value_base_slot4164, align 8
  %96 = sext i32 %storemerge95139706 to i64
  %list_value_ptr4166 = getelementptr inbounds double, ptr %list_value_base4165, i64 %96
  %list_value4170 = load double, ptr %list_value_ptr4166, align 8
  %print_inline_number_call4172 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4170)
  %print_list_next4174 = add nuw i32 %storemerge95139706, 1
  %print_list_keep_going4157 = icmp ult i32 %print_list_next4174, %list_len4151
  br i1 %print_list_keep_going4157, label %print_list_body4154, label %print_list_after4155, !llvm.loop !15

print_list_after4155:                             ; preds = %print_list_body4154, %print_list_body4154.lr.ph, %print_list4127
  %puts9514 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after4131

print_list_body4182:                              ; preds = %print_list_body4182.lr.ph, %print_list_body4182
  %storemerge95099704 = phi i32 [ %print_list_next4202, %print_list_body4182 ], [ 1, %print_list_body4182.lr.ph ]
  %print_list_comma_call4190 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base4193 = load ptr, ptr %list_value_base_slot4192, align 8
  %97 = sext i32 %storemerge95099704 to i64
  %list_value_ptr4194 = getelementptr inbounds double, ptr %list_value_base4193, i64 %97
  %list_value4198 = load double, ptr %list_value_ptr4194, align 8
  %print_inline_number_call4200 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4198)
  %print_list_next4202 = add nuw i32 %storemerge95099704, 1
  %print_list_keep_going4185 = icmp ult i32 %print_list_next4202, %list_len4179
  br i1 %print_list_keep_going4185, label %print_list_body4182, label %print_tuple_close4204, !llvm.loop !16

print_tuple_single_comma4203:                     ; preds = %print_list_body4182.lr.ph
  %putchar9510 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4204

print_tuple_close4204:                            ; preds = %print_list_body4182, %print_tuple4128, %print_tuple_single_comma4203
  %puts9511 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after4131

slice_loop_body4359:                              ; preds = %b576, %list_grow_after4382
  %storemerge93839711 = phi i32 [ 6, %b576 ], [ %slice_next4403, %list_grow_after4382 ]
  %list_value_base4367 = load ptr, ptr %list_value_base_slot4366, align 8
  %98 = sext i32 %storemerge93839711 to i64
  %list_value_ptr4368 = getelementptr inbounds double, ptr %list_value_base4367, i64 %98
  %list_tag_base4370 = load ptr, ptr %list_tag_base_slot4369, align 8
  %list_tag_ptr4371 = getelementptr inbounds i32, ptr %list_tag_base4370, i64 %98
  %list_value4372 = load double, ptr %list_value_ptr4368, align 8
  %list_tag4373 = load i32, ptr %list_tag_ptr4371, align 4
  %list_len4376 = load i32, ptr %list_length_ptr4349, align 4
  %list_capacity4379 = load i32, ptr %list_capacity_ptr4350, align 4
  %list_needs_growth4380.not = icmp ult i32 %list_len4376, %list_capacity4379
  br i1 %list_needs_growth4380.not, label %list_grow_after4382, label %list_grow4381

slice_loop_after4360:                             ; preds = %list_grow_after4382
  %list_len4428 = load i32, ptr %list_length_ptr4349, align 4
  %len_f644429 = uitofp i32 %list_len4428 to double
  %print_number_call4561 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f644429)
  %list_len4586 = load i32, ptr %list_length_ptr4349, align 4
  %list_iter_len_f644587 = uitofp i32 %list_len4586 to double
  %iter_has_next46049717.not = icmp eq i32 %list_len4586, 0
  br i1 %iter_has_next46049717.not, label %b650, label %for626_yield.lr.ph

for626_yield.lr.ph:                               ; preds = %slice_loop_after4360
  %99 = sext i32 %list_id4347 to i64
  %list_value_base_slot4618 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %99
  %list_tag_base_slot4621 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %99
  br label %for626_yield

list_grow4381:                                    ; preds = %slice_loop_body4359
  %list_capacity_doubled4383 = shl i32 %list_capacity4379, 1
  %list_required_capacity4384 = add i32 %list_len4376, 1
  %list_new_capacity4386 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4383, i32 %list_required_capacity4384)
  %list_value_bytes4387 = shl i32 %list_new_capacity4386, 3
  %list_tag_bytes4388 = shl i32 %list_new_capacity4386, 2
  %old_list_values4391 = load ptr, ptr %list_value_base_slot4353, align 8
  %old_list_tags4392 = load ptr, ptr %list_tag_base_slot4354, align 8
  %new_list_values4393 = tail call ptr @realloc(ptr %old_list_values4391, i32 %list_value_bytes4387)
  %new_list_tags4394 = tail call ptr @realloc(ptr %old_list_tags4392, i32 %list_tag_bytes4388)
  store ptr %new_list_values4393, ptr %list_value_base_slot4353, align 8
  store ptr %new_list_tags4394, ptr %list_tag_base_slot4354, align 8
  store i32 %list_new_capacity4386, ptr %list_capacity_ptr4350, align 4
  br label %list_grow_after4382

list_grow_after4382:                              ; preds = %list_grow4381, %slice_loop_body4359
  %list_value_base4397 = load ptr, ptr %list_value_base_slot4353, align 8
  %100 = sext i32 %list_len4376 to i64
  %list_value_ptr4398 = getelementptr inbounds double, ptr %list_value_base4397, i64 %100
  %list_tag_base4400 = load ptr, ptr %list_tag_base_slot4354, align 8
  %list_tag_ptr4401 = getelementptr inbounds i32, ptr %list_tag_base4400, i64 %100
  store double %list_value4372, ptr %list_value_ptr4398, align 8
  store i32 %list_tag4373, ptr %list_tag_ptr4401, align 4
  %list_len_inc4402 = add i32 %list_len4376, 1
  store i32 %list_len_inc4402, ptr %list_length_ptr4349, align 4
  %slice_next4403 = add nsw i32 %storemerge93839711, -1
  %slice_in_range_neg4363 = icmp sgt i32 %slice_next4403, %clamped_end_hi4346
  br i1 %slice_in_range_neg4363, label %slice_loop_body4359, label %slice_loop_after4360

for626_yield:                                     ; preds = %for626_yield.lr.ph, %print_after4656
  %iter_next460597169718 = phi double [ 0.000000e+00, %for626_yield.lr.ph ], [ %iter_next4605, %print_after4656 ]
  %iter_next4605 = fadd double %iter_next460597169718, 1.000000e+00
  %list_iter_index4616 = fptoui double %iter_next460597169718 to i32
  %list_value_base4619 = load ptr, ptr %list_value_base_slot4618, align 8
  %101 = sext i32 %list_iter_index4616 to i64
  %list_value_ptr4620 = getelementptr inbounds double, ptr %list_value_base4619, i64 %101
  %list_tag_base4622 = load ptr, ptr %list_tag_base_slot4621, align 8
  %list_tag_ptr4623 = getelementptr inbounds i32, ptr %list_tag_base4622, i64 %101
  %list_value4624 = load double, ptr %list_value_ptr4620, align 8
  %list_tag4625 = load i32, ptr %list_tag_ptr4623, align 4
  switch i32 %list_tag4625, label %print_number4655 [
    i32 1, label %print_bool4650
    i32 5, label %print_list4652
    i32 7, label %print_tuple4653
    i32 6, label %print_dict4654
    i32 4, label %print_after4656
  ]

print_bool4650:                                   ; preds = %for626_yield
  %bool_true4666 = fcmp ueq double %list_value4624, 0.000000e+00
  br i1 %bool_true4666, label %print_false4668, label %print_true4667

print_list4652:                                   ; preds = %for626_yield
  %putchar9498 = tail call i32 @putchar(i32 91)
  %list_len_id4674 = fptoui double %list_value4624 to i32
  %102 = sext i32 %list_len_id4674 to i64
  %list_length_ptr4675 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %102
  %list_len4676 = load i32, ptr %list_length_ptr4675, align 4
  %print_list_keep_going46829714.not = icmp eq i32 %list_len4676, 0
  br i1 %print_list_keep_going46829714.not, label %print_list_after4680, label %print_list_body4679.lr.ph

print_list_body4679.lr.ph:                        ; preds = %print_list4652
  %list_value_base_slot4689 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %102
  %list_value_base4690.peel = load ptr, ptr %list_value_base_slot4689, align 8
  %list_value4695.peel = load double, ptr %list_value_base4690.peel, align 8
  %print_inline_number_call4697.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4695.peel)
  %print_list_keep_going4682.peel.not = icmp eq i32 %list_len4676, 1
  br i1 %print_list_keep_going4682.peel.not, label %print_list_after4680, label %print_list_body4679

print_tuple4653:                                  ; preds = %for626_yield
  %putchar9494 = tail call i32 @putchar(i32 40)
  %list_len_id4702 = fptoui double %list_value4624 to i32
  %103 = sext i32 %list_len_id4702 to i64
  %list_length_ptr4703 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %103
  %list_len4704 = load i32, ptr %list_length_ptr4703, align 4
  %cond9840 = icmp eq i32 %list_len4704, 0
  br i1 %cond9840, label %print_tuple_close4729, label %print_list_body4707.lr.ph

print_list_body4707.lr.ph:                        ; preds = %print_tuple4653
  %list_value_base_slot4717 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %103
  %list_value_base4718.peel = load ptr, ptr %list_value_base_slot4717, align 8
  %list_value4723.peel = load double, ptr %list_value_base4718.peel, align 8
  %print_inline_number_call4725.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4723.peel)
  %cond9841 = icmp eq i32 %list_len4704, 1
  br i1 %cond9841, label %print_tuple_single_comma4728, label %print_list_body4707

print_dict4654:                                   ; preds = %for626_yield
  %putchar9491 = tail call i32 @putchar(i32 123)
  %puts9493 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after4656

print_number4655:                                 ; preds = %for626_yield
  %print_number_call4771 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value4624)
  br label %print_after4656

print_after4656:                                  ; preds = %for626_yield, %print_number4655, %print_dict4654, %print_tuple_close4729, %print_list_after4680, %print_false4668, %print_true4667
  %iter_has_next4604 = fcmp olt double %iter_next4605, %list_iter_len_f644587
  br i1 %iter_has_next4604, label %for626_yield, label %b650

print_true4667:                                   ; preds = %print_bool4650
  %puts9502 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after4656

print_false4668:                                  ; preds = %print_bool4650
  %puts9501 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after4656

print_list_body4679:                              ; preds = %print_list_body4679.lr.ph, %print_list_body4679
  %storemerge94999715 = phi i32 [ %print_list_next4699, %print_list_body4679 ], [ 1, %print_list_body4679.lr.ph ]
  %print_list_comma_call4687 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base4690 = load ptr, ptr %list_value_base_slot4689, align 8
  %104 = sext i32 %storemerge94999715 to i64
  %list_value_ptr4691 = getelementptr inbounds double, ptr %list_value_base4690, i64 %104
  %list_value4695 = load double, ptr %list_value_ptr4691, align 8
  %print_inline_number_call4697 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4695)
  %print_list_next4699 = add nuw i32 %storemerge94999715, 1
  %print_list_keep_going4682 = icmp ult i32 %print_list_next4699, %list_len4676
  br i1 %print_list_keep_going4682, label %print_list_body4679, label %print_list_after4680, !llvm.loop !17

print_list_after4680:                             ; preds = %print_list_body4679, %print_list_body4679.lr.ph, %print_list4652
  %puts9500 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after4656

print_list_body4707:                              ; preds = %print_list_body4707.lr.ph, %print_list_body4707
  %storemerge94959713 = phi i32 [ %print_list_next4727, %print_list_body4707 ], [ 1, %print_list_body4707.lr.ph ]
  %print_list_comma_call4715 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base4718 = load ptr, ptr %list_value_base_slot4717, align 8
  %105 = sext i32 %storemerge94959713 to i64
  %list_value_ptr4719 = getelementptr inbounds double, ptr %list_value_base4718, i64 %105
  %list_value4723 = load double, ptr %list_value_ptr4719, align 8
  %print_inline_number_call4725 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value4723)
  %print_list_next4727 = add nuw i32 %storemerge94959713, 1
  %print_list_keep_going4710 = icmp ult i32 %print_list_next4727, %list_len4704
  br i1 %print_list_keep_going4710, label %print_list_body4707, label %print_tuple_close4729, !llvm.loop !18

print_tuple_single_comma4728:                     ; preds = %print_list_body4707.lr.ph
  %putchar9496 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4729

print_tuple_close4729:                            ; preds = %print_list_body4707, %print_tuple4653, %print_tuple_single_comma4728
  %puts9497 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after4656

slice_loop_body4884:                              ; preds = %slice_loop_body4884.lr.ph, %list_grow_after4907
  %storemerge93849721 = phi i32 [ %clamped_start4856, %slice_loop_body4884.lr.ph ], [ %slice_next4928, %list_grow_after4907 ]
  %list_value_base4892 = load ptr, ptr %list_value_base_slot4891, align 8
  %106 = sext i32 %storemerge93849721 to i64
  %list_value_ptr4893 = getelementptr inbounds double, ptr %list_value_base4892, i64 %106
  %list_tag_base4895 = load ptr, ptr %list_tag_base_slot4894, align 8
  %list_tag_ptr4896 = getelementptr inbounds i32, ptr %list_tag_base4895, i64 %106
  %list_value4897 = load double, ptr %list_value_ptr4893, align 8
  %list_tag4898 = load i32, ptr %list_tag_ptr4896, align 4
  %list_len4901 = load i32, ptr %list_length_ptr4874, align 4
  %list_capacity4904 = load i32, ptr %list_capacity_ptr4875, align 4
  %list_needs_growth4905.not = icmp ult i32 %list_len4901, %list_capacity4904
  br i1 %list_needs_growth4905.not, label %list_grow_after4907, label %list_grow4906

slice_loop_after4885:                             ; preds = %list_grow_after4907, %b650
  %list_len4953 = load i32, ptr %list_length_ptr4874, align 4
  %len_f644954 = uitofp i32 %list_len4953 to double
  %print_number_call5086 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f644954)
  %list_len5111 = load i32, ptr %list_length_ptr4874, align 4
  %list_iter_len_f645112 = uitofp i32 %list_len5111 to double
  %iter_has_next51299727.not = icmp eq i32 %list_len5111, 0
  br i1 %iter_has_next51299727.not, label %b724, label %for700_yield.lr.ph

for700_yield.lr.ph:                               ; preds = %slice_loop_after4885
  %107 = sext i32 %list_id4872 to i64
  %list_value_base_slot5143 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %107
  %list_tag_base_slot5146 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %107
  br label %for700_yield

list_grow4906:                                    ; preds = %slice_loop_body4884
  %list_capacity_doubled4908 = shl i32 %list_capacity4904, 1
  %list_required_capacity4909 = add i32 %list_len4901, 1
  %list_new_capacity4911 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4908, i32 %list_required_capacity4909)
  %list_value_bytes4912 = shl i32 %list_new_capacity4911, 3
  %list_tag_bytes4913 = shl i32 %list_new_capacity4911, 2
  %old_list_values4916 = load ptr, ptr %list_value_base_slot4878, align 8
  %old_list_tags4917 = load ptr, ptr %list_tag_base_slot4879, align 8
  %new_list_values4918 = tail call ptr @realloc(ptr %old_list_values4916, i32 %list_value_bytes4912)
  %new_list_tags4919 = tail call ptr @realloc(ptr %old_list_tags4917, i32 %list_tag_bytes4913)
  store ptr %new_list_values4918, ptr %list_value_base_slot4878, align 8
  store ptr %new_list_tags4919, ptr %list_tag_base_slot4879, align 8
  store i32 %list_new_capacity4911, ptr %list_capacity_ptr4875, align 4
  br label %list_grow_after4907

list_grow_after4907:                              ; preds = %list_grow4906, %slice_loop_body4884
  %list_value_base4922 = load ptr, ptr %list_value_base_slot4878, align 8
  %108 = sext i32 %list_len4901 to i64
  %list_value_ptr4923 = getelementptr inbounds double, ptr %list_value_base4922, i64 %108
  %list_tag_base4925 = load ptr, ptr %list_tag_base_slot4879, align 8
  %list_tag_ptr4926 = getelementptr inbounds i32, ptr %list_tag_base4925, i64 %108
  store double %list_value4897, ptr %list_value_ptr4923, align 8
  store i32 %list_tag4898, ptr %list_tag_ptr4926, align 4
  %list_len_inc4927 = add i32 %list_len4901, 1
  store i32 %list_len_inc4927, ptr %list_length_ptr4874, align 4
  %slice_next4928 = add nsw i32 %storemerge93849721, -1
  %slice_in_range_neg4888 = icmp sgt i32 %slice_next4928, %clamped_end_hi4871
  br i1 %slice_in_range_neg4888, label %slice_loop_body4884, label %slice_loop_after4885

for700_yield:                                     ; preds = %for700_yield.lr.ph, %print_after5181
  %iter_next513097269728 = phi double [ 0.000000e+00, %for700_yield.lr.ph ], [ %iter_next5130, %print_after5181 ]
  %iter_next5130 = fadd double %iter_next513097269728, 1.000000e+00
  %list_iter_index5141 = fptoui double %iter_next513097269728 to i32
  %list_value_base5144 = load ptr, ptr %list_value_base_slot5143, align 8
  %109 = sext i32 %list_iter_index5141 to i64
  %list_value_ptr5145 = getelementptr inbounds double, ptr %list_value_base5144, i64 %109
  %list_tag_base5147 = load ptr, ptr %list_tag_base_slot5146, align 8
  %list_tag_ptr5148 = getelementptr inbounds i32, ptr %list_tag_base5147, i64 %109
  %list_value5149 = load double, ptr %list_value_ptr5145, align 8
  %list_tag5150 = load i32, ptr %list_tag_ptr5148, align 4
  switch i32 %list_tag5150, label %print_number5180 [
    i32 1, label %print_bool5175
    i32 5, label %print_list5177
    i32 7, label %print_tuple5178
    i32 6, label %print_dict5179
    i32 4, label %print_after5181
  ]

print_bool5175:                                   ; preds = %for700_yield
  %bool_true5191 = fcmp ueq double %list_value5149, 0.000000e+00
  br i1 %bool_true5191, label %print_false5193, label %print_true5192

print_list5177:                                   ; preds = %for700_yield
  %putchar9484 = tail call i32 @putchar(i32 91)
  %list_len_id5199 = fptoui double %list_value5149 to i32
  %110 = sext i32 %list_len_id5199 to i64
  %list_length_ptr5200 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %110
  %list_len5201 = load i32, ptr %list_length_ptr5200, align 4
  %print_list_keep_going52079724.not = icmp eq i32 %list_len5201, 0
  br i1 %print_list_keep_going52079724.not, label %print_list_after5205, label %print_list_body5204.lr.ph

print_list_body5204.lr.ph:                        ; preds = %print_list5177
  %list_value_base_slot5214 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %110
  %list_value_base5215.peel = load ptr, ptr %list_value_base_slot5214, align 8
  %list_value5220.peel = load double, ptr %list_value_base5215.peel, align 8
  %print_inline_number_call5222.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5220.peel)
  %print_list_keep_going5207.peel.not = icmp eq i32 %list_len5201, 1
  br i1 %print_list_keep_going5207.peel.not, label %print_list_after5205, label %print_list_body5204

print_tuple5178:                                  ; preds = %for700_yield
  %putchar9480 = tail call i32 @putchar(i32 40)
  %list_len_id5227 = fptoui double %list_value5149 to i32
  %111 = sext i32 %list_len_id5227 to i64
  %list_length_ptr5228 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %111
  %list_len5229 = load i32, ptr %list_length_ptr5228, align 4
  %cond9842 = icmp eq i32 %list_len5229, 0
  br i1 %cond9842, label %print_tuple_close5254, label %print_list_body5232.lr.ph

print_list_body5232.lr.ph:                        ; preds = %print_tuple5178
  %list_value_base_slot5242 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %111
  %list_value_base5243.peel = load ptr, ptr %list_value_base_slot5242, align 8
  %list_value5248.peel = load double, ptr %list_value_base5243.peel, align 8
  %print_inline_number_call5250.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5248.peel)
  %cond9843 = icmp eq i32 %list_len5229, 1
  br i1 %cond9843, label %print_tuple_single_comma5253, label %print_list_body5232

print_dict5179:                                   ; preds = %for700_yield
  %putchar9477 = tail call i32 @putchar(i32 123)
  %puts9479 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after5181

print_number5180:                                 ; preds = %for700_yield
  %print_number_call5296 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value5149)
  br label %print_after5181

print_after5181:                                  ; preds = %for700_yield, %print_number5180, %print_dict5179, %print_tuple_close5254, %print_list_after5205, %print_false5193, %print_true5192
  %iter_has_next5129 = fcmp olt double %iter_next5130, %list_iter_len_f645112
  br i1 %iter_has_next5129, label %for700_yield, label %b724

print_true5192:                                   ; preds = %print_bool5175
  %puts9488 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after5181

print_false5193:                                  ; preds = %print_bool5175
  %puts9487 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after5181

print_list_body5204:                              ; preds = %print_list_body5204.lr.ph, %print_list_body5204
  %storemerge94859725 = phi i32 [ %print_list_next5224, %print_list_body5204 ], [ 1, %print_list_body5204.lr.ph ]
  %print_list_comma_call5212 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base5215 = load ptr, ptr %list_value_base_slot5214, align 8
  %112 = sext i32 %storemerge94859725 to i64
  %list_value_ptr5216 = getelementptr inbounds double, ptr %list_value_base5215, i64 %112
  %list_value5220 = load double, ptr %list_value_ptr5216, align 8
  %print_inline_number_call5222 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5220)
  %print_list_next5224 = add nuw i32 %storemerge94859725, 1
  %print_list_keep_going5207 = icmp ult i32 %print_list_next5224, %list_len5201
  br i1 %print_list_keep_going5207, label %print_list_body5204, label %print_list_after5205, !llvm.loop !19

print_list_after5205:                             ; preds = %print_list_body5204, %print_list_body5204.lr.ph, %print_list5177
  %puts9486 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after5181

print_list_body5232:                              ; preds = %print_list_body5232.lr.ph, %print_list_body5232
  %storemerge94819723 = phi i32 [ %print_list_next5252, %print_list_body5232 ], [ 1, %print_list_body5232.lr.ph ]
  %print_list_comma_call5240 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base5243 = load ptr, ptr %list_value_base_slot5242, align 8
  %113 = sext i32 %storemerge94819723 to i64
  %list_value_ptr5244 = getelementptr inbounds double, ptr %list_value_base5243, i64 %113
  %list_value5248 = load double, ptr %list_value_ptr5244, align 8
  %print_inline_number_call5250 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5248)
  %print_list_next5252 = add nuw i32 %storemerge94819723, 1
  %print_list_keep_going5235 = icmp ult i32 %print_list_next5252, %list_len5229
  br i1 %print_list_keep_going5235, label %print_list_body5232, label %print_tuple_close5254, !llvm.loop !20

print_tuple_single_comma5253:                     ; preds = %print_list_body5232.lr.ph
  %putchar9482 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close5254

print_tuple_close5254:                            ; preds = %print_list_body5232, %print_tuple5178, %print_tuple_single_comma5253
  %puts9483 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after5181

slice_loop_body5375:                              ; preds = %slice_loop_body5375.lr.ph, %list_grow_after5398
  %storemerge93859731 = phi i32 [ %clamped_start5351, %slice_loop_body5375.lr.ph ], [ %slice_next5419, %list_grow_after5398 ]
  %list_value_base5383 = load ptr, ptr %list_value_base_slot5382, align 8
  %114 = zext nneg i32 %storemerge93859731 to i64
  %list_value_ptr5384 = getelementptr inbounds double, ptr %list_value_base5383, i64 %114
  %list_tag_base5386 = load ptr, ptr %list_tag_base_slot5385, align 8
  %list_tag_ptr5387 = getelementptr inbounds i32, ptr %list_tag_base5386, i64 %114
  %list_value5388 = load double, ptr %list_value_ptr5384, align 8
  %list_tag5389 = load i32, ptr %list_tag_ptr5387, align 4
  %list_len5392 = load i32, ptr %list_length_ptr5366, align 4
  %list_capacity5395 = load i32, ptr %list_capacity_ptr5367, align 4
  %list_needs_growth5396.not = icmp ult i32 %list_len5392, %list_capacity5395
  br i1 %list_needs_growth5396.not, label %list_grow_after5398, label %list_grow5397

slice_loop_after5376:                             ; preds = %list_grow_after5398, %b724
  %list_len5444 = load i32, ptr %list_length_ptr5366, align 4
  %len_f645445 = uitofp i32 %list_len5444 to double
  %print_number_call5577 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f645445)
  %list_len5602 = load i32, ptr %list_length_ptr5366, align 4
  %list_iter_len_f645603 = uitofp i32 %list_len5602 to double
  %iter_has_next56209737.not = icmp eq i32 %list_len5602, 0
  br i1 %iter_has_next56209737.not, label %b792, label %for768_yield.lr.ph

for768_yield.lr.ph:                               ; preds = %slice_loop_after5376
  %115 = sext i32 %list_id5364 to i64
  %list_value_base_slot5634 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %115
  %list_tag_base_slot5637 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %115
  br label %for768_yield

list_grow5397:                                    ; preds = %slice_loop_body5375
  %list_capacity_doubled5399 = shl i32 %list_capacity5395, 1
  %list_required_capacity5400 = add i32 %list_len5392, 1
  %list_new_capacity5402 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled5399, i32 %list_required_capacity5400)
  %list_value_bytes5403 = shl i32 %list_new_capacity5402, 3
  %list_tag_bytes5404 = shl i32 %list_new_capacity5402, 2
  %old_list_values5407 = load ptr, ptr %list_value_base_slot5370, align 8
  %old_list_tags5408 = load ptr, ptr %list_tag_base_slot5371, align 8
  %new_list_values5409 = tail call ptr @realloc(ptr %old_list_values5407, i32 %list_value_bytes5403)
  %new_list_tags5410 = tail call ptr @realloc(ptr %old_list_tags5408, i32 %list_tag_bytes5404)
  store ptr %new_list_values5409, ptr %list_value_base_slot5370, align 8
  store ptr %new_list_tags5410, ptr %list_tag_base_slot5371, align 8
  store i32 %list_new_capacity5402, ptr %list_capacity_ptr5367, align 4
  br label %list_grow_after5398

list_grow_after5398:                              ; preds = %list_grow5397, %slice_loop_body5375
  %list_value_base5413 = load ptr, ptr %list_value_base_slot5370, align 8
  %116 = sext i32 %list_len5392 to i64
  %list_value_ptr5414 = getelementptr inbounds double, ptr %list_value_base5413, i64 %116
  %list_tag_base5416 = load ptr, ptr %list_tag_base_slot5371, align 8
  %list_tag_ptr5417 = getelementptr inbounds i32, ptr %list_tag_base5416, i64 %116
  store double %list_value5388, ptr %list_value_ptr5414, align 8
  store i32 %list_tag5389, ptr %list_tag_ptr5417, align 4
  %list_len_inc5418 = add i32 %list_len5392, 1
  store i32 %list_len_inc5418, ptr %list_length_ptr5366, align 4
  %slice_next5419 = add nuw nsw i32 %storemerge93859731, 1
  %slice_in_range_pos5378 = icmp slt i32 %slice_next5419, %clamped_end_hi5363
  br i1 %slice_in_range_pos5378, label %slice_loop_body5375, label %slice_loop_after5376

for768_yield:                                     ; preds = %for768_yield.lr.ph, %print_after5672
  %iter_next562197369738 = phi double [ 0.000000e+00, %for768_yield.lr.ph ], [ %iter_next5621, %print_after5672 ]
  %iter_next5621 = fadd double %iter_next562197369738, 1.000000e+00
  %list_iter_index5632 = fptoui double %iter_next562197369738 to i32
  %list_value_base5635 = load ptr, ptr %list_value_base_slot5634, align 8
  %117 = sext i32 %list_iter_index5632 to i64
  %list_value_ptr5636 = getelementptr inbounds double, ptr %list_value_base5635, i64 %117
  %list_tag_base5638 = load ptr, ptr %list_tag_base_slot5637, align 8
  %list_tag_ptr5639 = getelementptr inbounds i32, ptr %list_tag_base5638, i64 %117
  %list_value5640 = load double, ptr %list_value_ptr5636, align 8
  %list_tag5641 = load i32, ptr %list_tag_ptr5639, align 4
  switch i32 %list_tag5641, label %print_number5671 [
    i32 1, label %print_bool5666
    i32 5, label %print_list5668
    i32 7, label %print_tuple5669
    i32 6, label %print_dict5670
    i32 4, label %print_after5672
  ]

print_bool5666:                                   ; preds = %for768_yield
  %bool_true5682 = fcmp ueq double %list_value5640, 0.000000e+00
  br i1 %bool_true5682, label %print_false5684, label %print_true5683

print_list5668:                                   ; preds = %for768_yield
  %putchar9470 = tail call i32 @putchar(i32 91)
  %list_len_id5690 = fptoui double %list_value5640 to i32
  %118 = sext i32 %list_len_id5690 to i64
  %list_length_ptr5691 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %118
  %list_len5692 = load i32, ptr %list_length_ptr5691, align 4
  %print_list_keep_going56989734.not = icmp eq i32 %list_len5692, 0
  br i1 %print_list_keep_going56989734.not, label %print_list_after5696, label %print_list_body5695.lr.ph

print_list_body5695.lr.ph:                        ; preds = %print_list5668
  %list_value_base_slot5705 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %118
  %list_value_base5706.peel = load ptr, ptr %list_value_base_slot5705, align 8
  %list_value5711.peel = load double, ptr %list_value_base5706.peel, align 8
  %print_inline_number_call5713.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5711.peel)
  %print_list_keep_going5698.peel.not = icmp eq i32 %list_len5692, 1
  br i1 %print_list_keep_going5698.peel.not, label %print_list_after5696, label %print_list_body5695

print_tuple5669:                                  ; preds = %for768_yield
  %putchar9466 = tail call i32 @putchar(i32 40)
  %list_len_id5718 = fptoui double %list_value5640 to i32
  %119 = sext i32 %list_len_id5718 to i64
  %list_length_ptr5719 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %119
  %list_len5720 = load i32, ptr %list_length_ptr5719, align 4
  %cond9844 = icmp eq i32 %list_len5720, 0
  br i1 %cond9844, label %print_tuple_close5745, label %print_list_body5723.lr.ph

print_list_body5723.lr.ph:                        ; preds = %print_tuple5669
  %list_value_base_slot5733 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %119
  %list_value_base5734.peel = load ptr, ptr %list_value_base_slot5733, align 8
  %list_value5739.peel = load double, ptr %list_value_base5734.peel, align 8
  %print_inline_number_call5741.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5739.peel)
  %cond9845 = icmp eq i32 %list_len5720, 1
  br i1 %cond9845, label %print_tuple_single_comma5744, label %print_list_body5723

print_dict5670:                                   ; preds = %for768_yield
  %putchar9463 = tail call i32 @putchar(i32 123)
  %puts9465 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after5672

print_number5671:                                 ; preds = %for768_yield
  %print_number_call5787 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value5640)
  br label %print_after5672

print_after5672:                                  ; preds = %for768_yield, %print_number5671, %print_dict5670, %print_tuple_close5745, %print_list_after5696, %print_false5684, %print_true5683
  %iter_has_next5620 = fcmp olt double %iter_next5621, %list_iter_len_f645603
  br i1 %iter_has_next5620, label %for768_yield, label %b792

print_true5683:                                   ; preds = %print_bool5666
  %puts9474 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after5672

print_false5684:                                  ; preds = %print_bool5666
  %puts9473 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after5672

print_list_body5695:                              ; preds = %print_list_body5695.lr.ph, %print_list_body5695
  %storemerge94719735 = phi i32 [ %print_list_next5715, %print_list_body5695 ], [ 1, %print_list_body5695.lr.ph ]
  %print_list_comma_call5703 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base5706 = load ptr, ptr %list_value_base_slot5705, align 8
  %120 = sext i32 %storemerge94719735 to i64
  %list_value_ptr5707 = getelementptr inbounds double, ptr %list_value_base5706, i64 %120
  %list_value5711 = load double, ptr %list_value_ptr5707, align 8
  %print_inline_number_call5713 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5711)
  %print_list_next5715 = add nuw i32 %storemerge94719735, 1
  %print_list_keep_going5698 = icmp ult i32 %print_list_next5715, %list_len5692
  br i1 %print_list_keep_going5698, label %print_list_body5695, label %print_list_after5696, !llvm.loop !21

print_list_after5696:                             ; preds = %print_list_body5695, %print_list_body5695.lr.ph, %print_list5668
  %puts9472 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after5672

print_list_body5723:                              ; preds = %print_list_body5723.lr.ph, %print_list_body5723
  %storemerge94679733 = phi i32 [ %print_list_next5743, %print_list_body5723 ], [ 1, %print_list_body5723.lr.ph ]
  %print_list_comma_call5731 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base5734 = load ptr, ptr %list_value_base_slot5733, align 8
  %121 = sext i32 %storemerge94679733 to i64
  %list_value_ptr5735 = getelementptr inbounds double, ptr %list_value_base5734, i64 %121
  %list_value5739 = load double, ptr %list_value_ptr5735, align 8
  %print_inline_number_call5741 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value5739)
  %print_list_next5743 = add nuw i32 %storemerge94679733, 1
  %print_list_keep_going5726 = icmp ult i32 %print_list_next5743, %list_len5720
  br i1 %print_list_keep_going5726, label %print_list_body5723, label %print_tuple_close5745, !llvm.loop !22

print_tuple_single_comma5744:                     ; preds = %print_list_body5723.lr.ph
  %putchar9468 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close5745

print_tuple_close5745:                            ; preds = %print_list_body5723, %print_tuple5669, %print_tuple_single_comma5744
  %puts9469 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after5672

slice_loop_body5866:                              ; preds = %slice_loop_body5866.lr.ph, %list_grow_after5889
  %storemerge93869741 = phi i32 [ %clamped_start5842, %slice_loop_body5866.lr.ph ], [ %slice_next5910, %list_grow_after5889 ]
  %list_value_base5874 = load ptr, ptr %list_value_base_slot5873, align 8
  %122 = zext nneg i32 %storemerge93869741 to i64
  %list_value_ptr5875 = getelementptr inbounds double, ptr %list_value_base5874, i64 %122
  %list_tag_base5877 = load ptr, ptr %list_tag_base_slot5876, align 8
  %list_tag_ptr5878 = getelementptr inbounds i32, ptr %list_tag_base5877, i64 %122
  %list_value5879 = load double, ptr %list_value_ptr5875, align 8
  %list_tag5880 = load i32, ptr %list_tag_ptr5878, align 4
  %list_len5883 = load i32, ptr %list_length_ptr5857, align 4
  %list_capacity5886 = load i32, ptr %list_capacity_ptr5858, align 4
  %list_needs_growth5887.not = icmp ult i32 %list_len5883, %list_capacity5886
  br i1 %list_needs_growth5887.not, label %list_grow_after5889, label %list_grow5888

slice_loop_after5867:                             ; preds = %list_grow_after5889, %b792
  %list_len5935 = load i32, ptr %list_length_ptr5857, align 4
  %len_f645936 = uitofp i32 %list_len5935 to double
  %print_number_call6068 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f645936)
  %list_len6093 = load i32, ptr %list_length_ptr5857, align 4
  %list_iter_len_f646094 = uitofp i32 %list_len6093 to double
  %iter_has_next61119747.not = icmp eq i32 %list_len6093, 0
  br i1 %iter_has_next61119747.not, label %b860, label %for836_yield.lr.ph

for836_yield.lr.ph:                               ; preds = %slice_loop_after5867
  %123 = sext i32 %list_id5855 to i64
  %list_value_base_slot6125 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %123
  %list_tag_base_slot6128 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %123
  br label %for836_yield

list_grow5888:                                    ; preds = %slice_loop_body5866
  %list_capacity_doubled5890 = shl i32 %list_capacity5886, 1
  %list_required_capacity5891 = add i32 %list_len5883, 1
  %list_new_capacity5893 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled5890, i32 %list_required_capacity5891)
  %list_value_bytes5894 = shl i32 %list_new_capacity5893, 3
  %list_tag_bytes5895 = shl i32 %list_new_capacity5893, 2
  %old_list_values5898 = load ptr, ptr %list_value_base_slot5861, align 8
  %old_list_tags5899 = load ptr, ptr %list_tag_base_slot5862, align 8
  %new_list_values5900 = tail call ptr @realloc(ptr %old_list_values5898, i32 %list_value_bytes5894)
  %new_list_tags5901 = tail call ptr @realloc(ptr %old_list_tags5899, i32 %list_tag_bytes5895)
  store ptr %new_list_values5900, ptr %list_value_base_slot5861, align 8
  store ptr %new_list_tags5901, ptr %list_tag_base_slot5862, align 8
  store i32 %list_new_capacity5893, ptr %list_capacity_ptr5858, align 4
  br label %list_grow_after5889

list_grow_after5889:                              ; preds = %list_grow5888, %slice_loop_body5866
  %list_value_base5904 = load ptr, ptr %list_value_base_slot5861, align 8
  %124 = sext i32 %list_len5883 to i64
  %list_value_ptr5905 = getelementptr inbounds double, ptr %list_value_base5904, i64 %124
  %list_tag_base5907 = load ptr, ptr %list_tag_base_slot5862, align 8
  %list_tag_ptr5908 = getelementptr inbounds i32, ptr %list_tag_base5907, i64 %124
  store double %list_value5879, ptr %list_value_ptr5905, align 8
  store i32 %list_tag5880, ptr %list_tag_ptr5908, align 4
  %list_len_inc5909 = add i32 %list_len5883, 1
  store i32 %list_len_inc5909, ptr %list_length_ptr5857, align 4
  %slice_next5910 = add nuw nsw i32 %storemerge93869741, 1
  %slice_in_range_pos5869 = icmp slt i32 %slice_next5910, %list_len5832
  br i1 %slice_in_range_pos5869, label %slice_loop_body5866, label %slice_loop_after5867

for836_yield:                                     ; preds = %for836_yield.lr.ph, %print_after6163
  %iter_next611297469748 = phi double [ 0.000000e+00, %for836_yield.lr.ph ], [ %iter_next6112, %print_after6163 ]
  %iter_next6112 = fadd double %iter_next611297469748, 1.000000e+00
  %list_iter_index6123 = fptoui double %iter_next611297469748 to i32
  %list_value_base6126 = load ptr, ptr %list_value_base_slot6125, align 8
  %125 = sext i32 %list_iter_index6123 to i64
  %list_value_ptr6127 = getelementptr inbounds double, ptr %list_value_base6126, i64 %125
  %list_tag_base6129 = load ptr, ptr %list_tag_base_slot6128, align 8
  %list_tag_ptr6130 = getelementptr inbounds i32, ptr %list_tag_base6129, i64 %125
  %list_value6131 = load double, ptr %list_value_ptr6127, align 8
  %list_tag6132 = load i32, ptr %list_tag_ptr6130, align 4
  switch i32 %list_tag6132, label %print_number6162 [
    i32 1, label %print_bool6157
    i32 5, label %print_list6159
    i32 7, label %print_tuple6160
    i32 6, label %print_dict6161
    i32 4, label %print_after6163
  ]

print_bool6157:                                   ; preds = %for836_yield
  %bool_true6173 = fcmp ueq double %list_value6131, 0.000000e+00
  br i1 %bool_true6173, label %print_false6175, label %print_true6174

print_list6159:                                   ; preds = %for836_yield
  %putchar9456 = tail call i32 @putchar(i32 91)
  %list_len_id6181 = fptoui double %list_value6131 to i32
  %126 = sext i32 %list_len_id6181 to i64
  %list_length_ptr6182 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %126
  %list_len6183 = load i32, ptr %list_length_ptr6182, align 4
  %print_list_keep_going61899744.not = icmp eq i32 %list_len6183, 0
  br i1 %print_list_keep_going61899744.not, label %print_list_after6187, label %print_list_body6186.lr.ph

print_list_body6186.lr.ph:                        ; preds = %print_list6159
  %list_value_base_slot6196 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %126
  %list_value_base6197.peel = load ptr, ptr %list_value_base_slot6196, align 8
  %list_value6202.peel = load double, ptr %list_value_base6197.peel, align 8
  %print_inline_number_call6204.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6202.peel)
  %print_list_keep_going6189.peel.not = icmp eq i32 %list_len6183, 1
  br i1 %print_list_keep_going6189.peel.not, label %print_list_after6187, label %print_list_body6186

print_tuple6160:                                  ; preds = %for836_yield
  %putchar9452 = tail call i32 @putchar(i32 40)
  %list_len_id6209 = fptoui double %list_value6131 to i32
  %127 = sext i32 %list_len_id6209 to i64
  %list_length_ptr6210 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %127
  %list_len6211 = load i32, ptr %list_length_ptr6210, align 4
  %cond9846 = icmp eq i32 %list_len6211, 0
  br i1 %cond9846, label %print_tuple_close6236, label %print_list_body6214.lr.ph

print_list_body6214.lr.ph:                        ; preds = %print_tuple6160
  %list_value_base_slot6224 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %127
  %list_value_base6225.peel = load ptr, ptr %list_value_base_slot6224, align 8
  %list_value6230.peel = load double, ptr %list_value_base6225.peel, align 8
  %print_inline_number_call6232.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6230.peel)
  %cond9847 = icmp eq i32 %list_len6211, 1
  br i1 %cond9847, label %print_tuple_single_comma6235, label %print_list_body6214

print_dict6161:                                   ; preds = %for836_yield
  %putchar9449 = tail call i32 @putchar(i32 123)
  %puts9451 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after6163

print_number6162:                                 ; preds = %for836_yield
  %print_number_call6278 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value6131)
  br label %print_after6163

print_after6163:                                  ; preds = %for836_yield, %print_number6162, %print_dict6161, %print_tuple_close6236, %print_list_after6187, %print_false6175, %print_true6174
  %iter_has_next6111 = fcmp olt double %iter_next6112, %list_iter_len_f646094
  br i1 %iter_has_next6111, label %for836_yield, label %b860

print_true6174:                                   ; preds = %print_bool6157
  %puts9460 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after6163

print_false6175:                                  ; preds = %print_bool6157
  %puts9459 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after6163

print_list_body6186:                              ; preds = %print_list_body6186.lr.ph, %print_list_body6186
  %storemerge94579745 = phi i32 [ %print_list_next6206, %print_list_body6186 ], [ 1, %print_list_body6186.lr.ph ]
  %print_list_comma_call6194 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base6197 = load ptr, ptr %list_value_base_slot6196, align 8
  %128 = sext i32 %storemerge94579745 to i64
  %list_value_ptr6198 = getelementptr inbounds double, ptr %list_value_base6197, i64 %128
  %list_value6202 = load double, ptr %list_value_ptr6198, align 8
  %print_inline_number_call6204 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6202)
  %print_list_next6206 = add nuw i32 %storemerge94579745, 1
  %print_list_keep_going6189 = icmp ult i32 %print_list_next6206, %list_len6183
  br i1 %print_list_keep_going6189, label %print_list_body6186, label %print_list_after6187, !llvm.loop !23

print_list_after6187:                             ; preds = %print_list_body6186, %print_list_body6186.lr.ph, %print_list6159
  %puts9458 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after6163

print_list_body6214:                              ; preds = %print_list_body6214.lr.ph, %print_list_body6214
  %storemerge94539743 = phi i32 [ %print_list_next6234, %print_list_body6214 ], [ 1, %print_list_body6214.lr.ph ]
  %print_list_comma_call6222 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base6225 = load ptr, ptr %list_value_base_slot6224, align 8
  %129 = sext i32 %storemerge94539743 to i64
  %list_value_ptr6226 = getelementptr inbounds double, ptr %list_value_base6225, i64 %129
  %list_value6230 = load double, ptr %list_value_ptr6226, align 8
  %print_inline_number_call6232 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6230)
  %print_list_next6234 = add nuw i32 %storemerge94539743, 1
  %print_list_keep_going6217 = icmp ult i32 %print_list_next6234, %list_len6211
  br i1 %print_list_keep_going6217, label %print_list_body6214, label %print_tuple_close6236, !llvm.loop !24

print_tuple_single_comma6235:                     ; preds = %print_list_body6214.lr.ph
  %putchar9454 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close6236

print_tuple_close6236:                            ; preds = %print_list_body6214, %print_tuple6160, %print_tuple_single_comma6235
  %puts9455 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after6163

slice_loop_body6357:                              ; preds = %slice_loop_body6357.lr.ph, %list_grow_after6380
  %storemerge93879751 = phi i32 [ 0, %slice_loop_body6357.lr.ph ], [ %slice_next6401, %list_grow_after6380 ]
  %list_value_base6365 = load ptr, ptr %list_value_base_slot6364, align 8
  %130 = zext nneg i32 %storemerge93879751 to i64
  %list_value_ptr6366 = getelementptr inbounds double, ptr %list_value_base6365, i64 %130
  %list_tag_base6368 = load ptr, ptr %list_tag_base_slot6367, align 8
  %list_tag_ptr6369 = getelementptr inbounds i32, ptr %list_tag_base6368, i64 %130
  %list_value6370 = load double, ptr %list_value_ptr6366, align 8
  %list_tag6371 = load i32, ptr %list_tag_ptr6369, align 4
  %list_len6374 = load i32, ptr %list_length_ptr6348, align 4
  %list_capacity6377 = load i32, ptr %list_capacity_ptr6349, align 4
  %list_needs_growth6378.not = icmp ult i32 %list_len6374, %list_capacity6377
  br i1 %list_needs_growth6378.not, label %list_grow_after6380, label %list_grow6379

slice_loop_after6358:                             ; preds = %list_grow_after6380, %b860
  %list_len6426 = load i32, ptr %list_length_ptr6348, align 4
  %len_f646427 = uitofp i32 %list_len6426 to double
  %print_number_call6559 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f646427)
  %list_len6584 = load i32, ptr %list_length_ptr6348, align 4
  %list_iter_len_f646585 = uitofp i32 %list_len6584 to double
  %iter_has_next66029757.not = icmp eq i32 %list_len6584, 0
  br i1 %iter_has_next66029757.not, label %b928, label %for904_yield.lr.ph

for904_yield.lr.ph:                               ; preds = %slice_loop_after6358
  %131 = sext i32 %list_id6346 to i64
  %list_value_base_slot6616 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %131
  %list_tag_base_slot6619 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %131
  br label %for904_yield

list_grow6379:                                    ; preds = %slice_loop_body6357
  %list_capacity_doubled6381 = shl i32 %list_capacity6377, 1
  %list_required_capacity6382 = add i32 %list_len6374, 1
  %list_new_capacity6384 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled6381, i32 %list_required_capacity6382)
  %list_value_bytes6385 = shl i32 %list_new_capacity6384, 3
  %list_tag_bytes6386 = shl i32 %list_new_capacity6384, 2
  %old_list_values6389 = load ptr, ptr %list_value_base_slot6352, align 8
  %old_list_tags6390 = load ptr, ptr %list_tag_base_slot6353, align 8
  %new_list_values6391 = tail call ptr @realloc(ptr %old_list_values6389, i32 %list_value_bytes6385)
  %new_list_tags6392 = tail call ptr @realloc(ptr %old_list_tags6390, i32 %list_tag_bytes6386)
  store ptr %new_list_values6391, ptr %list_value_base_slot6352, align 8
  store ptr %new_list_tags6392, ptr %list_tag_base_slot6353, align 8
  store i32 %list_new_capacity6384, ptr %list_capacity_ptr6349, align 4
  br label %list_grow_after6380

list_grow_after6380:                              ; preds = %list_grow6379, %slice_loop_body6357
  %list_value_base6395 = load ptr, ptr %list_value_base_slot6352, align 8
  %132 = sext i32 %list_len6374 to i64
  %list_value_ptr6396 = getelementptr inbounds double, ptr %list_value_base6395, i64 %132
  %list_tag_base6398 = load ptr, ptr %list_tag_base_slot6353, align 8
  %list_tag_ptr6399 = getelementptr inbounds i32, ptr %list_tag_base6398, i64 %132
  store double %list_value6370, ptr %list_value_ptr6396, align 8
  store i32 %list_tag6371, ptr %list_tag_ptr6399, align 4
  %list_len_inc6400 = add i32 %list_len6374, 1
  store i32 %list_len_inc6400, ptr %list_length_ptr6348, align 4
  %slice_next6401 = add nuw nsw i32 %storemerge93879751, 1
  %slice_in_range_pos6360 = icmp slt i32 %slice_next6401, %clamped_end_hi6345
  br i1 %slice_in_range_pos6360, label %slice_loop_body6357, label %slice_loop_after6358

for904_yield:                                     ; preds = %for904_yield.lr.ph, %print_after6654
  %iter_next660397569758 = phi double [ 0.000000e+00, %for904_yield.lr.ph ], [ %iter_next6603, %print_after6654 ]
  %iter_next6603 = fadd double %iter_next660397569758, 1.000000e+00
  %list_iter_index6614 = fptoui double %iter_next660397569758 to i32
  %list_value_base6617 = load ptr, ptr %list_value_base_slot6616, align 8
  %133 = sext i32 %list_iter_index6614 to i64
  %list_value_ptr6618 = getelementptr inbounds double, ptr %list_value_base6617, i64 %133
  %list_tag_base6620 = load ptr, ptr %list_tag_base_slot6619, align 8
  %list_tag_ptr6621 = getelementptr inbounds i32, ptr %list_tag_base6620, i64 %133
  %list_value6622 = load double, ptr %list_value_ptr6618, align 8
  %list_tag6623 = load i32, ptr %list_tag_ptr6621, align 4
  switch i32 %list_tag6623, label %print_number6653 [
    i32 1, label %print_bool6648
    i32 5, label %print_list6650
    i32 7, label %print_tuple6651
    i32 6, label %print_dict6652
    i32 4, label %print_after6654
  ]

print_bool6648:                                   ; preds = %for904_yield
  %bool_true6664 = fcmp ueq double %list_value6622, 0.000000e+00
  br i1 %bool_true6664, label %print_false6666, label %print_true6665

print_list6650:                                   ; preds = %for904_yield
  %putchar9442 = tail call i32 @putchar(i32 91)
  %list_len_id6672 = fptoui double %list_value6622 to i32
  %134 = sext i32 %list_len_id6672 to i64
  %list_length_ptr6673 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %134
  %list_len6674 = load i32, ptr %list_length_ptr6673, align 4
  %print_list_keep_going66809754.not = icmp eq i32 %list_len6674, 0
  br i1 %print_list_keep_going66809754.not, label %print_list_after6678, label %print_list_body6677.lr.ph

print_list_body6677.lr.ph:                        ; preds = %print_list6650
  %list_value_base_slot6687 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %134
  %list_value_base6688.peel = load ptr, ptr %list_value_base_slot6687, align 8
  %list_value6693.peel = load double, ptr %list_value_base6688.peel, align 8
  %print_inline_number_call6695.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6693.peel)
  %print_list_keep_going6680.peel.not = icmp eq i32 %list_len6674, 1
  br i1 %print_list_keep_going6680.peel.not, label %print_list_after6678, label %print_list_body6677

print_tuple6651:                                  ; preds = %for904_yield
  %putchar9438 = tail call i32 @putchar(i32 40)
  %list_len_id6700 = fptoui double %list_value6622 to i32
  %135 = sext i32 %list_len_id6700 to i64
  %list_length_ptr6701 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %135
  %list_len6702 = load i32, ptr %list_length_ptr6701, align 4
  %cond9848 = icmp eq i32 %list_len6702, 0
  br i1 %cond9848, label %print_tuple_close6727, label %print_list_body6705.lr.ph

print_list_body6705.lr.ph:                        ; preds = %print_tuple6651
  %list_value_base_slot6715 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %135
  %list_value_base6716.peel = load ptr, ptr %list_value_base_slot6715, align 8
  %list_value6721.peel = load double, ptr %list_value_base6716.peel, align 8
  %print_inline_number_call6723.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6721.peel)
  %cond9849 = icmp eq i32 %list_len6702, 1
  br i1 %cond9849, label %print_tuple_single_comma6726, label %print_list_body6705

print_dict6652:                                   ; preds = %for904_yield
  %putchar9435 = tail call i32 @putchar(i32 123)
  %puts9437 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after6654

print_number6653:                                 ; preds = %for904_yield
  %print_number_call6769 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value6622)
  br label %print_after6654

print_after6654:                                  ; preds = %for904_yield, %print_number6653, %print_dict6652, %print_tuple_close6727, %print_list_after6678, %print_false6666, %print_true6665
  %iter_has_next6602 = fcmp olt double %iter_next6603, %list_iter_len_f646585
  br i1 %iter_has_next6602, label %for904_yield, label %b928

print_true6665:                                   ; preds = %print_bool6648
  %puts9446 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after6654

print_false6666:                                  ; preds = %print_bool6648
  %puts9445 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after6654

print_list_body6677:                              ; preds = %print_list_body6677.lr.ph, %print_list_body6677
  %storemerge94439755 = phi i32 [ %print_list_next6697, %print_list_body6677 ], [ 1, %print_list_body6677.lr.ph ]
  %print_list_comma_call6685 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base6688 = load ptr, ptr %list_value_base_slot6687, align 8
  %136 = sext i32 %storemerge94439755 to i64
  %list_value_ptr6689 = getelementptr inbounds double, ptr %list_value_base6688, i64 %136
  %list_value6693 = load double, ptr %list_value_ptr6689, align 8
  %print_inline_number_call6695 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6693)
  %print_list_next6697 = add nuw i32 %storemerge94439755, 1
  %print_list_keep_going6680 = icmp ult i32 %print_list_next6697, %list_len6674
  br i1 %print_list_keep_going6680, label %print_list_body6677, label %print_list_after6678, !llvm.loop !25

print_list_after6678:                             ; preds = %print_list_body6677, %print_list_body6677.lr.ph, %print_list6650
  %puts9444 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after6654

print_list_body6705:                              ; preds = %print_list_body6705.lr.ph, %print_list_body6705
  %storemerge94399753 = phi i32 [ %print_list_next6725, %print_list_body6705 ], [ 1, %print_list_body6705.lr.ph ]
  %print_list_comma_call6713 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base6716 = load ptr, ptr %list_value_base_slot6715, align 8
  %137 = sext i32 %storemerge94399753 to i64
  %list_value_ptr6717 = getelementptr inbounds double, ptr %list_value_base6716, i64 %137
  %list_value6721 = load double, ptr %list_value_ptr6717, align 8
  %print_inline_number_call6723 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value6721)
  %print_list_next6725 = add nuw i32 %storemerge94399753, 1
  %print_list_keep_going6708 = icmp ult i32 %print_list_next6725, %list_len6702
  br i1 %print_list_keep_going6708, label %print_list_body6705, label %print_tuple_close6727, !llvm.loop !26

print_tuple_single_comma6726:                     ; preds = %print_list_body6705.lr.ph
  %putchar9440 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close6727

print_tuple_close6727:                            ; preds = %print_list_body6705, %print_tuple6651, %print_tuple_single_comma6726
  %puts9441 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after6654

slice_loop_body6882:                              ; preds = %slice_loop_body6882.lr.ph, %list_grow_after6905
  %storemerge93889761 = phi i32 [ %clamped_start6854, %slice_loop_body6882.lr.ph ], [ %slice_next6926, %list_grow_after6905 ]
  %list_value_base6890 = load ptr, ptr %list_value_base_slot6889, align 8
  %138 = sext i32 %storemerge93889761 to i64
  %list_value_ptr6891 = getelementptr inbounds double, ptr %list_value_base6890, i64 %138
  %list_tag_base6893 = load ptr, ptr %list_tag_base_slot6892, align 8
  %list_tag_ptr6894 = getelementptr inbounds i32, ptr %list_tag_base6893, i64 %138
  %list_value6895 = load double, ptr %list_value_ptr6891, align 8
  %list_tag6896 = load i32, ptr %list_tag_ptr6894, align 4
  %list_len6899 = load i32, ptr %list_length_ptr6872, align 4
  %list_capacity6902 = load i32, ptr %list_capacity_ptr6873, align 4
  %list_needs_growth6903.not = icmp ult i32 %list_len6899, %list_capacity6902
  br i1 %list_needs_growth6903.not, label %list_grow_after6905, label %list_grow6904

slice_loop_after6883:                             ; preds = %list_grow_after6905, %b928
  %list_len6951 = load i32, ptr %list_length_ptr6872, align 4
  %len_f646952 = uitofp i32 %list_len6951 to double
  %print_number_call7084 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f646952)
  %list_len7109 = load i32, ptr %list_length_ptr6872, align 4
  %list_iter_len_f647110 = uitofp i32 %list_len7109 to double
  %iter_has_next71279767.not = icmp eq i32 %list_len7109, 0
  br i1 %iter_has_next71279767.not, label %b1002, label %for978_yield.lr.ph

for978_yield.lr.ph:                               ; preds = %slice_loop_after6883
  %139 = sext i32 %list_id6870 to i64
  %list_value_base_slot7141 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %139
  %list_tag_base_slot7144 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %139
  br label %for978_yield

list_grow6904:                                    ; preds = %slice_loop_body6882
  %list_capacity_doubled6906 = shl i32 %list_capacity6902, 1
  %list_required_capacity6907 = add i32 %list_len6899, 1
  %list_new_capacity6909 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled6906, i32 %list_required_capacity6907)
  %list_value_bytes6910 = shl i32 %list_new_capacity6909, 3
  %list_tag_bytes6911 = shl i32 %list_new_capacity6909, 2
  %old_list_values6914 = load ptr, ptr %list_value_base_slot6876, align 8
  %old_list_tags6915 = load ptr, ptr %list_tag_base_slot6877, align 8
  %new_list_values6916 = tail call ptr @realloc(ptr %old_list_values6914, i32 %list_value_bytes6910)
  %new_list_tags6917 = tail call ptr @realloc(ptr %old_list_tags6915, i32 %list_tag_bytes6911)
  store ptr %new_list_values6916, ptr %list_value_base_slot6876, align 8
  store ptr %new_list_tags6917, ptr %list_tag_base_slot6877, align 8
  store i32 %list_new_capacity6909, ptr %list_capacity_ptr6873, align 4
  br label %list_grow_after6905

list_grow_after6905:                              ; preds = %list_grow6904, %slice_loop_body6882
  %list_value_base6920 = load ptr, ptr %list_value_base_slot6876, align 8
  %140 = sext i32 %list_len6899 to i64
  %list_value_ptr6921 = getelementptr inbounds double, ptr %list_value_base6920, i64 %140
  %list_tag_base6923 = load ptr, ptr %list_tag_base_slot6877, align 8
  %list_tag_ptr6924 = getelementptr inbounds i32, ptr %list_tag_base6923, i64 %140
  store double %list_value6895, ptr %list_value_ptr6921, align 8
  store i32 %list_tag6896, ptr %list_tag_ptr6924, align 4
  %list_len_inc6925 = add i32 %list_len6899, 1
  store i32 %list_len_inc6925, ptr %list_length_ptr6872, align 4
  %slice_next6926 = add nsw i32 %storemerge93889761, -1
  %slice_in_range_neg6886 = icmp sgt i32 %slice_next6926, %clamped_end_hi6869
  br i1 %slice_in_range_neg6886, label %slice_loop_body6882, label %slice_loop_after6883

for978_yield:                                     ; preds = %for978_yield.lr.ph, %print_after7179
  %iter_next712897669768 = phi double [ 0.000000e+00, %for978_yield.lr.ph ], [ %iter_next7128, %print_after7179 ]
  %iter_next7128 = fadd double %iter_next712897669768, 1.000000e+00
  %list_iter_index7139 = fptoui double %iter_next712897669768 to i32
  %list_value_base7142 = load ptr, ptr %list_value_base_slot7141, align 8
  %141 = sext i32 %list_iter_index7139 to i64
  %list_value_ptr7143 = getelementptr inbounds double, ptr %list_value_base7142, i64 %141
  %list_tag_base7145 = load ptr, ptr %list_tag_base_slot7144, align 8
  %list_tag_ptr7146 = getelementptr inbounds i32, ptr %list_tag_base7145, i64 %141
  %list_value7147 = load double, ptr %list_value_ptr7143, align 8
  %list_tag7148 = load i32, ptr %list_tag_ptr7146, align 4
  switch i32 %list_tag7148, label %print_number7178 [
    i32 1, label %print_bool7173
    i32 5, label %print_list7175
    i32 7, label %print_tuple7176
    i32 6, label %print_dict7177
    i32 4, label %print_after7179
  ]

print_bool7173:                                   ; preds = %for978_yield
  %bool_true7189 = fcmp ueq double %list_value7147, 0.000000e+00
  br i1 %bool_true7189, label %print_false7191, label %print_true7190

print_list7175:                                   ; preds = %for978_yield
  %putchar9428 = tail call i32 @putchar(i32 91)
  %list_len_id7197 = fptoui double %list_value7147 to i32
  %142 = sext i32 %list_len_id7197 to i64
  %list_length_ptr7198 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %142
  %list_len7199 = load i32, ptr %list_length_ptr7198, align 4
  %print_list_keep_going72059764.not = icmp eq i32 %list_len7199, 0
  br i1 %print_list_keep_going72059764.not, label %print_list_after7203, label %print_list_body7202.lr.ph

print_list_body7202.lr.ph:                        ; preds = %print_list7175
  %list_value_base_slot7212 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %142
  %list_value_base7213.peel = load ptr, ptr %list_value_base_slot7212, align 8
  %list_value7218.peel = load double, ptr %list_value_base7213.peel, align 8
  %print_inline_number_call7220.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7218.peel)
  %print_list_keep_going7205.peel.not = icmp eq i32 %list_len7199, 1
  br i1 %print_list_keep_going7205.peel.not, label %print_list_after7203, label %print_list_body7202

print_tuple7176:                                  ; preds = %for978_yield
  %putchar9424 = tail call i32 @putchar(i32 40)
  %list_len_id7225 = fptoui double %list_value7147 to i32
  %143 = sext i32 %list_len_id7225 to i64
  %list_length_ptr7226 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %143
  %list_len7227 = load i32, ptr %list_length_ptr7226, align 4
  %cond9850 = icmp eq i32 %list_len7227, 0
  br i1 %cond9850, label %print_tuple_close7252, label %print_list_body7230.lr.ph

print_list_body7230.lr.ph:                        ; preds = %print_tuple7176
  %list_value_base_slot7240 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %143
  %list_value_base7241.peel = load ptr, ptr %list_value_base_slot7240, align 8
  %list_value7246.peel = load double, ptr %list_value_base7241.peel, align 8
  %print_inline_number_call7248.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7246.peel)
  %cond9851 = icmp eq i32 %list_len7227, 1
  br i1 %cond9851, label %print_tuple_single_comma7251, label %print_list_body7230

print_dict7177:                                   ; preds = %for978_yield
  %putchar9421 = tail call i32 @putchar(i32 123)
  %puts9423 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after7179

print_number7178:                                 ; preds = %for978_yield
  %print_number_call7294 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value7147)
  br label %print_after7179

print_after7179:                                  ; preds = %for978_yield, %print_number7178, %print_dict7177, %print_tuple_close7252, %print_list_after7203, %print_false7191, %print_true7190
  %iter_has_next7127 = fcmp olt double %iter_next7128, %list_iter_len_f647110
  br i1 %iter_has_next7127, label %for978_yield, label %b1002

print_true7190:                                   ; preds = %print_bool7173
  %puts9432 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after7179

print_false7191:                                  ; preds = %print_bool7173
  %puts9431 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after7179

print_list_body7202:                              ; preds = %print_list_body7202.lr.ph, %print_list_body7202
  %storemerge94299765 = phi i32 [ %print_list_next7222, %print_list_body7202 ], [ 1, %print_list_body7202.lr.ph ]
  %print_list_comma_call7210 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base7213 = load ptr, ptr %list_value_base_slot7212, align 8
  %144 = sext i32 %storemerge94299765 to i64
  %list_value_ptr7214 = getelementptr inbounds double, ptr %list_value_base7213, i64 %144
  %list_value7218 = load double, ptr %list_value_ptr7214, align 8
  %print_inline_number_call7220 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7218)
  %print_list_next7222 = add nuw i32 %storemerge94299765, 1
  %print_list_keep_going7205 = icmp ult i32 %print_list_next7222, %list_len7199
  br i1 %print_list_keep_going7205, label %print_list_body7202, label %print_list_after7203, !llvm.loop !27

print_list_after7203:                             ; preds = %print_list_body7202, %print_list_body7202.lr.ph, %print_list7175
  %puts9430 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after7179

print_list_body7230:                              ; preds = %print_list_body7230.lr.ph, %print_list_body7230
  %storemerge94259763 = phi i32 [ %print_list_next7250, %print_list_body7230 ], [ 1, %print_list_body7230.lr.ph ]
  %print_list_comma_call7238 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base7241 = load ptr, ptr %list_value_base_slot7240, align 8
  %145 = sext i32 %storemerge94259763 to i64
  %list_value_ptr7242 = getelementptr inbounds double, ptr %list_value_base7241, i64 %145
  %list_value7246 = load double, ptr %list_value_ptr7242, align 8
  %print_inline_number_call7248 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7246)
  %print_list_next7250 = add nuw i32 %storemerge94259763, 1
  %print_list_keep_going7233 = icmp ult i32 %print_list_next7250, %list_len7227
  br i1 %print_list_keep_going7233, label %print_list_body7230, label %print_tuple_close7252, !llvm.loop !28

print_tuple_single_comma7251:                     ; preds = %print_list_body7230.lr.ph
  %putchar9426 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close7252

print_tuple_close7252:                            ; preds = %print_list_body7230, %print_tuple7176, %print_tuple_single_comma7251
  %puts9427 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after7179

slice_loop_body7373:                              ; preds = %b1002
  %list_tag_base_slot7383 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  %list_value_base_slot7380 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_value_base7381 = load ptr, ptr %list_value_base_slot7380, align 8
  %list_value_ptr7382 = getelementptr inbounds double, ptr %list_value_base7381, i64 4
  %list_tag_base7384 = load ptr, ptr %list_tag_base_slot7383, align 8
  %list_tag_ptr7385 = getelementptr inbounds i32, ptr %list_tag_base7384, i64 4
  %list_value7386 = load double, ptr %list_value_ptr7382, align 8
  %list_tag7387 = load i32, ptr %list_tag_ptr7385, align 4
  %list_len7390 = load i32, ptr %list_length_ptr7364, align 4
  %list_capacity7393 = load i32, ptr %list_capacity_ptr7365, align 4
  %list_needs_growth7394.not = icmp ult i32 %list_len7390, %list_capacity7393
  br i1 %list_needs_growth7394.not, label %list_grow_after7396, label %list_grow7395

slice_loop_after7374:                             ; preds = %list_grow_after7396, %b1002
  %list_len7442 = load i32, ptr %list_length_ptr7364, align 4
  %len_f647443 = uitofp i32 %list_len7442 to double
  %print_number_call7575 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f647443)
  %list_len7600 = load i32, ptr %list_length_ptr7364, align 4
  %list_iter_len_f647601 = uitofp i32 %list_len7600 to double
  %iter_has_next76189777.not = icmp eq i32 %list_len7600, 0
  br i1 %iter_has_next76189777.not, label %b1070, label %for1046_yield.lr.ph

for1046_yield.lr.ph:                              ; preds = %slice_loop_after7374
  %146 = sext i32 %list_id7362 to i64
  %list_value_base_slot7632 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %146
  %list_tag_base_slot7635 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %146
  br label %for1046_yield

list_grow7395:                                    ; preds = %slice_loop_body7373
  %list_capacity_doubled7397 = shl i32 %list_capacity7393, 1
  %list_required_capacity7398 = add i32 %list_len7390, 1
  %list_new_capacity7400 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled7397, i32 %list_required_capacity7398)
  %list_value_bytes7401 = shl i32 %list_new_capacity7400, 3
  %list_tag_bytes7402 = shl i32 %list_new_capacity7400, 2
  %old_list_values7405 = load ptr, ptr %list_value_base_slot7368, align 8
  %old_list_tags7406 = load ptr, ptr %list_tag_base_slot7369, align 8
  %new_list_values7407 = tail call ptr @realloc(ptr %old_list_values7405, i32 %list_value_bytes7401)
  %new_list_tags7408 = tail call ptr @realloc(ptr %old_list_tags7406, i32 %list_tag_bytes7402)
  store ptr %new_list_values7407, ptr %list_value_base_slot7368, align 8
  store ptr %new_list_tags7408, ptr %list_tag_base_slot7369, align 8
  store i32 %list_new_capacity7400, ptr %list_capacity_ptr7365, align 4
  br label %list_grow_after7396

list_grow_after7396:                              ; preds = %list_grow7395, %slice_loop_body7373
  %list_value_base7411 = load ptr, ptr %list_value_base_slot7368, align 8
  %147 = sext i32 %list_len7390 to i64
  %list_value_ptr7412 = getelementptr inbounds double, ptr %list_value_base7411, i64 %147
  %list_tag_base7414 = load ptr, ptr %list_tag_base_slot7369, align 8
  %list_tag_ptr7415 = getelementptr inbounds i32, ptr %list_tag_base7414, i64 %147
  store double %list_value7386, ptr %list_value_ptr7412, align 8
  store i32 %list_tag7387, ptr %list_tag_ptr7415, align 4
  %list_len_inc7416 = add i32 %list_len7390, 1
  store i32 %list_len_inc7416, ptr %list_length_ptr7364, align 4
  br label %slice_loop_after7374

for1046_yield:                                    ; preds = %for1046_yield.lr.ph, %print_after7670
  %iter_next761997769778 = phi double [ 0.000000e+00, %for1046_yield.lr.ph ], [ %iter_next7619, %print_after7670 ]
  %iter_next7619 = fadd double %iter_next761997769778, 1.000000e+00
  %list_iter_index7630 = fptoui double %iter_next761997769778 to i32
  %list_value_base7633 = load ptr, ptr %list_value_base_slot7632, align 8
  %148 = sext i32 %list_iter_index7630 to i64
  %list_value_ptr7634 = getelementptr inbounds double, ptr %list_value_base7633, i64 %148
  %list_tag_base7636 = load ptr, ptr %list_tag_base_slot7635, align 8
  %list_tag_ptr7637 = getelementptr inbounds i32, ptr %list_tag_base7636, i64 %148
  %list_value7638 = load double, ptr %list_value_ptr7634, align 8
  %list_tag7639 = load i32, ptr %list_tag_ptr7637, align 4
  switch i32 %list_tag7639, label %print_number7669 [
    i32 1, label %print_bool7664
    i32 5, label %print_list7666
    i32 7, label %print_tuple7667
    i32 6, label %print_dict7668
    i32 4, label %print_after7670
  ]

print_bool7664:                                   ; preds = %for1046_yield
  %bool_true7680 = fcmp ueq double %list_value7638, 0.000000e+00
  br i1 %bool_true7680, label %print_false7682, label %print_true7681

print_list7666:                                   ; preds = %for1046_yield
  %putchar9414 = tail call i32 @putchar(i32 91)
  %list_len_id7688 = fptoui double %list_value7638 to i32
  %149 = sext i32 %list_len_id7688 to i64
  %list_length_ptr7689 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %149
  %list_len7690 = load i32, ptr %list_length_ptr7689, align 4
  %print_list_keep_going76969774.not = icmp eq i32 %list_len7690, 0
  br i1 %print_list_keep_going76969774.not, label %print_list_after7694, label %print_list_body7693.lr.ph

print_list_body7693.lr.ph:                        ; preds = %print_list7666
  %list_value_base_slot7703 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %149
  %list_value_base7704.peel = load ptr, ptr %list_value_base_slot7703, align 8
  %list_value7709.peel = load double, ptr %list_value_base7704.peel, align 8
  %print_inline_number_call7711.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7709.peel)
  %print_list_keep_going7696.peel.not = icmp eq i32 %list_len7690, 1
  br i1 %print_list_keep_going7696.peel.not, label %print_list_after7694, label %print_list_body7693

print_tuple7667:                                  ; preds = %for1046_yield
  %putchar9410 = tail call i32 @putchar(i32 40)
  %list_len_id7716 = fptoui double %list_value7638 to i32
  %150 = sext i32 %list_len_id7716 to i64
  %list_length_ptr7717 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %150
  %list_len7718 = load i32, ptr %list_length_ptr7717, align 4
  %cond9852 = icmp eq i32 %list_len7718, 0
  br i1 %cond9852, label %print_tuple_close7743, label %print_list_body7721.lr.ph

print_list_body7721.lr.ph:                        ; preds = %print_tuple7667
  %list_value_base_slot7731 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %150
  %list_value_base7732.peel = load ptr, ptr %list_value_base_slot7731, align 8
  %list_value7737.peel = load double, ptr %list_value_base7732.peel, align 8
  %print_inline_number_call7739.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7737.peel)
  %cond9853 = icmp eq i32 %list_len7718, 1
  br i1 %cond9853, label %print_tuple_single_comma7742, label %print_list_body7721

print_dict7668:                                   ; preds = %for1046_yield
  %putchar9407 = tail call i32 @putchar(i32 123)
  %puts9409 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after7670

print_number7669:                                 ; preds = %for1046_yield
  %print_number_call7785 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value7638)
  br label %print_after7670

print_after7670:                                  ; preds = %for1046_yield, %print_number7669, %print_dict7668, %print_tuple_close7743, %print_list_after7694, %print_false7682, %print_true7681
  %iter_has_next7618 = fcmp olt double %iter_next7619, %list_iter_len_f647601
  br i1 %iter_has_next7618, label %for1046_yield, label %b1070

print_true7681:                                   ; preds = %print_bool7664
  %puts9418 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after7670

print_false7682:                                  ; preds = %print_bool7664
  %puts9417 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after7670

print_list_body7693:                              ; preds = %print_list_body7693.lr.ph, %print_list_body7693
  %storemerge94159775 = phi i32 [ %print_list_next7713, %print_list_body7693 ], [ 1, %print_list_body7693.lr.ph ]
  %print_list_comma_call7701 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base7704 = load ptr, ptr %list_value_base_slot7703, align 8
  %151 = sext i32 %storemerge94159775 to i64
  %list_value_ptr7705 = getelementptr inbounds double, ptr %list_value_base7704, i64 %151
  %list_value7709 = load double, ptr %list_value_ptr7705, align 8
  %print_inline_number_call7711 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7709)
  %print_list_next7713 = add nuw i32 %storemerge94159775, 1
  %print_list_keep_going7696 = icmp ult i32 %print_list_next7713, %list_len7690
  br i1 %print_list_keep_going7696, label %print_list_body7693, label %print_list_after7694, !llvm.loop !29

print_list_after7694:                             ; preds = %print_list_body7693, %print_list_body7693.lr.ph, %print_list7666
  %puts9416 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after7670

print_list_body7721:                              ; preds = %print_list_body7721.lr.ph, %print_list_body7721
  %storemerge94119773 = phi i32 [ %print_list_next7741, %print_list_body7721 ], [ 1, %print_list_body7721.lr.ph ]
  %print_list_comma_call7729 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base7732 = load ptr, ptr %list_value_base_slot7731, align 8
  %152 = sext i32 %storemerge94119773 to i64
  %list_value_ptr7733 = getelementptr inbounds double, ptr %list_value_base7732, i64 %152
  %list_value7737 = load double, ptr %list_value_ptr7733, align 8
  %print_inline_number_call7739 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value7737)
  %print_list_next7741 = add nuw i32 %storemerge94119773, 1
  %print_list_keep_going7724 = icmp ult i32 %print_list_next7741, %list_len7718
  br i1 %print_list_keep_going7724, label %print_list_body7721, label %print_tuple_close7743, !llvm.loop !30

print_tuple_single_comma7742:                     ; preds = %print_list_body7721.lr.ph
  %putchar9412 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close7743

print_tuple_close7743:                            ; preds = %print_list_body7721, %print_tuple7667, %print_tuple_single_comma7742
  %puts9413 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after7670

slice_loop_body8145.lr.ph:                        ; preds = %b1070
  %list_value_base_slot8152 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot8155 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body8145

slice_loop_body8145:                              ; preds = %slice_loop_body8145.lr.ph, %list_grow_after8168
  %storemerge93919782 = phi i32 [ 20, %slice_loop_body8145.lr.ph ], [ %slice_next8189, %list_grow_after8168 ]
  %list_value_base8153 = load ptr, ptr %list_value_base_slot8152, align 8
  %153 = zext nneg i32 %storemerge93919782 to i64
  %list_value_ptr8154 = getelementptr inbounds double, ptr %list_value_base8153, i64 %153
  %list_tag_base8156 = load ptr, ptr %list_tag_base_slot8155, align 8
  %list_tag_ptr8157 = getelementptr inbounds i32, ptr %list_tag_base8156, i64 %153
  %list_value8158 = load double, ptr %list_value_ptr8154, align 8
  %list_tag8159 = load i32, ptr %list_tag_ptr8157, align 4
  %list_len8162 = load i32, ptr %list_length_ptr8136, align 4
  %list_capacity8165 = load i32, ptr %list_capacity_ptr8137, align 4
  %list_needs_growth8166.not = icmp ult i32 %list_len8162, %list_capacity8165
  br i1 %list_needs_growth8166.not, label %list_grow_after8168, label %list_grow8167

slice_loop_after8146:                             ; preds = %list_grow_after8168, %b1070
  %list_len8214 = load i32, ptr %list_length_ptr8136, align 4
  %len_f648215 = uitofp i32 %list_len8214 to double
  %print_number_call8347 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f648215)
  %list_len8392 = load i32, ptr %list_length_ptr367, align 4
  %clamped_end_hi8414 = tail call i32 @llvm.smin.i32(i32 %list_len8392, i32 20)
  %list_id8415 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id8416 = add i32 %list_id8415, 1
  store i32 %next_list_id8416, ptr @pyib_next_list_id, align 4
  %154 = sext i32 %list_id8415 to i64
  %list_length_ptr8417 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %154
  store i32 0, ptr %list_length_ptr8417, align 4
  %list_capacity_ptr8418 = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %154
  store i32 8, ptr %list_capacity_ptr8418, align 4
  %list_values_alloc8419 = tail call ptr @malloc(i32 64)
  %list_tags_alloc8420 = tail call ptr @malloc(i32 32)
  %list_value_base_slot8421 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %154
  %list_tag_base_slot8422 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %154
  store ptr %list_values_alloc8419, ptr %list_value_base_slot8421, align 8
  store ptr %list_tags_alloc8420, ptr %list_tag_base_slot8422, align 8
  %slice_in_range_pos84299783 = icmp sgt i32 %list_len8392, 5
  br i1 %slice_in_range_pos84299783, label %slice_loop_body8426.lr.ph, label %slice_loop_after8427

slice_loop_body8426.lr.ph:                        ; preds = %slice_loop_after8146
  %list_value_base_slot8433 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_tag_base_slot8436 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %31
  br label %slice_loop_body8426

list_grow8167:                                    ; preds = %slice_loop_body8145
  %list_capacity_doubled8169 = shl i32 %list_capacity8165, 1
  %list_required_capacity8170 = add i32 %list_len8162, 1
  %list_new_capacity8172 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled8169, i32 %list_required_capacity8170)
  %list_value_bytes8173 = shl i32 %list_new_capacity8172, 3
  %list_tag_bytes8174 = shl i32 %list_new_capacity8172, 2
  %old_list_values8177 = load ptr, ptr %list_value_base_slot8140, align 8
  %old_list_tags8178 = load ptr, ptr %list_tag_base_slot8141, align 8
  %new_list_values8179 = tail call ptr @realloc(ptr %old_list_values8177, i32 %list_value_bytes8173)
  %new_list_tags8180 = tail call ptr @realloc(ptr %old_list_tags8178, i32 %list_tag_bytes8174)
  store ptr %new_list_values8179, ptr %list_value_base_slot8140, align 8
  store ptr %new_list_tags8180, ptr %list_tag_base_slot8141, align 8
  store i32 %list_new_capacity8172, ptr %list_capacity_ptr8137, align 4
  br label %list_grow_after8168

list_grow_after8168:                              ; preds = %list_grow8167, %slice_loop_body8145
  %list_value_base8183 = load ptr, ptr %list_value_base_slot8140, align 8
  %155 = sext i32 %list_len8162 to i64
  %list_value_ptr8184 = getelementptr inbounds double, ptr %list_value_base8183, i64 %155
  %list_tag_base8186 = load ptr, ptr %list_tag_base_slot8141, align 8
  %list_tag_ptr8187 = getelementptr inbounds i32, ptr %list_tag_base8186, i64 %155
  store double %list_value8158, ptr %list_value_ptr8184, align 8
  store i32 %list_tag8159, ptr %list_tag_ptr8187, align 4
  %list_len_inc8188 = add i32 %list_len8162, 1
  store i32 %list_len_inc8188, ptr %list_length_ptr8136, align 4
  %slice_next8189 = add nuw nsw i32 %storemerge93919782, 1
  %slice_in_range_pos8148 = icmp slt i32 %slice_next8189, %clamped_end_hi8133
  br i1 %slice_in_range_pos8148, label %slice_loop_body8145, label %slice_loop_after8146

slice_loop_body8426:                              ; preds = %slice_loop_body8426.lr.ph, %list_grow_after8449
  %storemerge93929784 = phi i32 [ 5, %slice_loop_body8426.lr.ph ], [ %slice_next8470, %list_grow_after8449 ]
  %list_value_base8434 = load ptr, ptr %list_value_base_slot8433, align 8
  %156 = zext nneg i32 %storemerge93929784 to i64
  %list_value_ptr8435 = getelementptr inbounds double, ptr %list_value_base8434, i64 %156
  %list_tag_base8437 = load ptr, ptr %list_tag_base_slot8436, align 8
  %list_tag_ptr8438 = getelementptr inbounds i32, ptr %list_tag_base8437, i64 %156
  %list_value8439 = load double, ptr %list_value_ptr8435, align 8
  %list_tag8440 = load i32, ptr %list_tag_ptr8438, align 4
  %list_len8443 = load i32, ptr %list_length_ptr8417, align 4
  %list_capacity8446 = load i32, ptr %list_capacity_ptr8418, align 4
  %list_needs_growth8447.not = icmp ult i32 %list_len8443, %list_capacity8446
  br i1 %list_needs_growth8447.not, label %list_grow_after8449, label %list_grow8448

slice_loop_after8427:                             ; preds = %list_grow_after8449, %slice_loop_after8146
  %list_len8495 = load i32, ptr %list_length_ptr8417, align 4
  %len_f648496 = uitofp i32 %list_len8495 to double
  %print_number_call8628 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %len_f648496)
  %list_len8653 = load i32, ptr %list_length_ptr8417, align 4
  %list_iter_len_f648654 = uitofp i32 %list_len8653 to double
  %iter_has_next86719790.not = icmp eq i32 %list_len8653, 0
  br i1 %iter_has_next86719790.not, label %b1214, label %for1190_yield.lr.ph

for1190_yield.lr.ph:                              ; preds = %slice_loop_after8427
  %157 = sext i32 %list_id8415 to i64
  %list_value_base_slot8685 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %157
  %list_tag_base_slot8688 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %157
  br label %for1190_yield

list_grow8448:                                    ; preds = %slice_loop_body8426
  %list_capacity_doubled8450 = shl i32 %list_capacity8446, 1
  %list_required_capacity8451 = add i32 %list_len8443, 1
  %list_new_capacity8453 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled8450, i32 %list_required_capacity8451)
  %list_value_bytes8454 = shl i32 %list_new_capacity8453, 3
  %list_tag_bytes8455 = shl i32 %list_new_capacity8453, 2
  %old_list_values8458 = load ptr, ptr %list_value_base_slot8421, align 8
  %old_list_tags8459 = load ptr, ptr %list_tag_base_slot8422, align 8
  %new_list_values8460 = tail call ptr @realloc(ptr %old_list_values8458, i32 %list_value_bytes8454)
  %new_list_tags8461 = tail call ptr @realloc(ptr %old_list_tags8459, i32 %list_tag_bytes8455)
  store ptr %new_list_values8460, ptr %list_value_base_slot8421, align 8
  store ptr %new_list_tags8461, ptr %list_tag_base_slot8422, align 8
  store i32 %list_new_capacity8453, ptr %list_capacity_ptr8418, align 4
  br label %list_grow_after8449

list_grow_after8449:                              ; preds = %list_grow8448, %slice_loop_body8426
  %list_value_base8464 = load ptr, ptr %list_value_base_slot8421, align 8
  %158 = sext i32 %list_len8443 to i64
  %list_value_ptr8465 = getelementptr inbounds double, ptr %list_value_base8464, i64 %158
  %list_tag_base8467 = load ptr, ptr %list_tag_base_slot8422, align 8
  %list_tag_ptr8468 = getelementptr inbounds i32, ptr %list_tag_base8467, i64 %158
  store double %list_value8439, ptr %list_value_ptr8465, align 8
  store i32 %list_tag8440, ptr %list_tag_ptr8468, align 4
  %list_len_inc8469 = add i32 %list_len8443, 1
  store i32 %list_len_inc8469, ptr %list_length_ptr8417, align 4
  %slice_next8470 = add nuw nsw i32 %storemerge93929784, 1
  %slice_in_range_pos8429 = icmp slt i32 %slice_next8470, %clamped_end_hi8414
  br i1 %slice_in_range_pos8429, label %slice_loop_body8426, label %slice_loop_after8427

for1190_yield:                                    ; preds = %for1190_yield.lr.ph, %print_after8723
  %iter_next867297899791 = phi double [ 0.000000e+00, %for1190_yield.lr.ph ], [ %iter_next8672, %print_after8723 ]
  %iter_next8672 = fadd double %iter_next867297899791, 1.000000e+00
  %list_iter_index8683 = fptoui double %iter_next867297899791 to i32
  %list_value_base8686 = load ptr, ptr %list_value_base_slot8685, align 8
  %159 = sext i32 %list_iter_index8683 to i64
  %list_value_ptr8687 = getelementptr inbounds double, ptr %list_value_base8686, i64 %159
  %list_tag_base8689 = load ptr, ptr %list_tag_base_slot8688, align 8
  %list_tag_ptr8690 = getelementptr inbounds i32, ptr %list_tag_base8689, i64 %159
  %list_value8691 = load double, ptr %list_value_ptr8687, align 8
  %list_tag8692 = load i32, ptr %list_tag_ptr8690, align 4
  switch i32 %list_tag8692, label %print_number8722 [
    i32 1, label %print_bool8717
    i32 5, label %print_list8719
    i32 7, label %print_tuple8720
    i32 6, label %print_dict8721
    i32 4, label %print_after8723
  ]

print_bool8717:                                   ; preds = %for1190_yield
  %bool_true8733 = fcmp ueq double %list_value8691, 0.000000e+00
  br i1 %bool_true8733, label %print_false8735, label %print_true8734

print_list8719:                                   ; preds = %for1190_yield
  %putchar9400 = tail call i32 @putchar(i32 91)
  %list_len_id8741 = fptoui double %list_value8691 to i32
  %160 = sext i32 %list_len_id8741 to i64
  %list_length_ptr8742 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %160
  %list_len8743 = load i32, ptr %list_length_ptr8742, align 4
  %print_list_keep_going87499787.not = icmp eq i32 %list_len8743, 0
  br i1 %print_list_keep_going87499787.not, label %print_list_after8747, label %print_list_body8746.lr.ph

print_list_body8746.lr.ph:                        ; preds = %print_list8719
  %list_value_base_slot8756 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %160
  %list_value_base8757.peel = load ptr, ptr %list_value_base_slot8756, align 8
  %list_value8762.peel = load double, ptr %list_value_base8757.peel, align 8
  %print_inline_number_call8764.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8762.peel)
  %print_list_keep_going8749.peel.not = icmp eq i32 %list_len8743, 1
  br i1 %print_list_keep_going8749.peel.not, label %print_list_after8747, label %print_list_body8746

print_tuple8720:                                  ; preds = %for1190_yield
  %putchar9396 = tail call i32 @putchar(i32 40)
  %list_len_id8769 = fptoui double %list_value8691 to i32
  %161 = sext i32 %list_len_id8769 to i64
  %list_length_ptr8770 = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %161
  %list_len8771 = load i32, ptr %list_length_ptr8770, align 4
  %cond9854 = icmp eq i32 %list_len8771, 0
  br i1 %cond9854, label %print_tuple_close8796, label %print_list_body8774.lr.ph

print_list_body8774.lr.ph:                        ; preds = %print_tuple8720
  %list_value_base_slot8784 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %161
  %list_value_base8785.peel = load ptr, ptr %list_value_base_slot8784, align 8
  %list_value8790.peel = load double, ptr %list_value_base8785.peel, align 8
  %print_inline_number_call8792.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8790.peel)
  %cond9855 = icmp eq i32 %list_len8771, 1
  br i1 %cond9855, label %print_tuple_single_comma8795, label %print_list_body8774

print_dict8721:                                   ; preds = %for1190_yield
  %putchar = tail call i32 @putchar(i32 123)
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.675)
  br label %print_after8723

print_number8722:                                 ; preds = %for1190_yield
  %print_number_call8838 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.600, double %list_value8691)
  br label %print_after8723

print_after8723:                                  ; preds = %for1190_yield, %print_number8722, %print_dict8721, %print_tuple_close8796, %print_list_after8747, %print_false8735, %print_true8734
  %iter_has_next8671 = fcmp olt double %iter_next8672, %list_iter_len_f648654
  br i1 %iter_has_next8671, label %for1190_yield, label %b1214

print_true8734:                                   ; preds = %print_bool8717
  %puts9404 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.679)
  br label %print_after8723

print_false8735:                                  ; preds = %print_bool8717
  %puts9403 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.678)
  br label %print_after8723

print_list_body8746:                              ; preds = %print_list_body8746.lr.ph, %print_list_body8746
  %storemerge94019788 = phi i32 [ %print_list_next8766, %print_list_body8746 ], [ 1, %print_list_body8746.lr.ph ]
  %print_list_comma_call8754 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base8757 = load ptr, ptr %list_value_base_slot8756, align 8
  %162 = sext i32 %storemerge94019788 to i64
  %list_value_ptr8758 = getelementptr inbounds double, ptr %list_value_base8757, i64 %162
  %list_value8762 = load double, ptr %list_value_ptr8758, align 8
  %print_inline_number_call8764 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8762)
  %print_list_next8766 = add nuw i32 %storemerge94019788, 1
  %print_list_keep_going8749 = icmp ult i32 %print_list_next8766, %list_len8743
  br i1 %print_list_keep_going8749, label %print_list_body8746, label %print_list_after8747, !llvm.loop !31

print_list_after8747:                             ; preds = %print_list_body8746, %print_list_body8746.lr.ph, %print_list8719
  %puts9402 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.677)
  br label %print_after8723

print_list_body8774:                              ; preds = %print_list_body8774.lr.ph, %print_list_body8774
  %storemerge93979786 = phi i32 [ %print_list_next8794, %print_list_body8774 ], [ 1, %print_list_body8774.lr.ph ]
  %print_list_comma_call8782 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.590)
  %list_value_base8785 = load ptr, ptr %list_value_base_slot8784, align 8
  %163 = sext i32 %storemerge93979786 to i64
  %list_value_ptr8786 = getelementptr inbounds double, ptr %list_value_base8785, i64 %163
  %list_value8790 = load double, ptr %list_value_ptr8786, align 8
  %print_inline_number_call8792 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.591, double %list_value8790)
  %print_list_next8794 = add nuw i32 %storemerge93979786, 1
  %print_list_keep_going8777 = icmp ult i32 %print_list_next8794, %list_len8771
  br i1 %print_list_keep_going8777, label %print_list_body8774, label %print_tuple_close8796, !llvm.loop !32

print_tuple_single_comma8795:                     ; preds = %print_list_body8774.lr.ph
  %putchar9398 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close8796

print_tuple_close8796:                            ; preds = %print_list_body8774, %print_tuple8720, %print_tuple_single_comma8795
  %puts9399 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.676)
  br label %print_after8723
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
