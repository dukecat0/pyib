; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@fmt_print.114 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  %list_id2.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3.i = add i32 %list_id2.i, 1
  store i32 %next_list_id3.i, ptr @pyib_next_list_id, align 4
  %1 = sext i32 %list_id2.i to i64
  %list_length_ptr4.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %1
  store i32 0, ptr %list_length_ptr4.i, align 4
  %list_capacity_ptr5.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %1
  store i32 8, ptr %list_capacity_ptr5.i, align 4
  %list_values_alloc6.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc7.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot8.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %1
  %list_tag_base_slot9.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %1
  store ptr %list_values_alloc6.i, ptr %list_value_base_slot8.i, align 8
  store ptr %list_tags_alloc7.i, ptr %list_tag_base_slot9.i, align 8
  %list_len.i = load i32, ptr %list_length_ptr4.i, align 4
  %list_capacity.i = load i32, ptr %list_capacity_ptr5.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %entry
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %new_list_values.i = tail call ptr @realloc(ptr %list_values_alloc6.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc7.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot8.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot9.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr5.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %entry
  %list_value_base.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %2 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %2
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %2
  store double 3.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr4.i, align 4
  %list_capacity21.i = load i32, ptr %list_capacity_ptr5.i, align 4
  %list_needs_growth22.not.i = icmp ult i32 %list_len_inc.i, %list_capacity21.i
  br i1 %list_needs_growth22.not.i, label %list_grow_after24.i, label %list_grow23.i

list_grow23.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled25.i = shl i32 %list_capacity21.i, 1
  %list_required_capacity26.i = add i32 %list_len.i, 2
  %list_new_capacity28.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled25.i, i32 %list_required_capacity26.i)
  %list_value_bytes29.i = shl i32 %list_new_capacity28.i, 3
  %list_tag_bytes30.i = shl i32 %list_new_capacity28.i, 2
  %new_list_values35.i = tail call ptr @realloc(ptr %list_value_base.i, i32 %list_value_bytes29.i)
  %new_list_tags36.i = tail call ptr @realloc(ptr %list_tag_base.i, i32 %list_tag_bytes30.i)
  store ptr %new_list_values35.i, ptr %list_value_base_slot8.i, align 8
  store ptr %new_list_tags36.i, ptr %list_tag_base_slot9.i, align 8
  store i32 %list_new_capacity28.i, ptr %list_capacity_ptr5.i, align 4
  br label %list_grow_after24.i

list_grow_after24.i:                              ; preds = %list_grow23.i, %list_grow_after.i
  %list_value_base39.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %3 = sext i32 %list_len_inc.i to i64
  %list_value_ptr40.i = getelementptr inbounds double, ptr %list_value_base39.i, i64 %3
  %list_tag_base42.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr43.i = getelementptr inbounds i32, ptr %list_tag_base42.i, i64 %3
  store double -7.000000e+00, ptr %list_value_ptr40.i, align 8
  store i32 0, ptr %list_tag_ptr43.i, align 4
  %list_len_inc44.i = add i32 %list_len.i, 2
  store i32 %list_len_inc44.i, ptr %list_length_ptr4.i, align 4
  %list_capacity50.i = load i32, ptr %list_capacity_ptr5.i, align 4
  %list_needs_growth51.not.i = icmp ult i32 %list_len_inc44.i, %list_capacity50.i
  br i1 %list_needs_growth51.not.i, label %list_grow_after53.i, label %list_grow52.i

list_grow52.i:                                    ; preds = %list_grow_after24.i
  %list_capacity_doubled54.i = shl i32 %list_capacity50.i, 1
  %list_required_capacity55.i = add i32 %list_len.i, 3
  %list_new_capacity57.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled54.i, i32 %list_required_capacity55.i)
  %list_value_bytes58.i = shl i32 %list_new_capacity57.i, 3
  %list_tag_bytes59.i = shl i32 %list_new_capacity57.i, 2
  %new_list_values64.i = tail call ptr @realloc(ptr %list_value_base39.i, i32 %list_value_bytes58.i)
  %new_list_tags65.i = tail call ptr @realloc(ptr %list_tag_base42.i, i32 %list_tag_bytes59.i)
  store ptr %new_list_values64.i, ptr %list_value_base_slot8.i, align 8
  store ptr %new_list_tags65.i, ptr %list_tag_base_slot9.i, align 8
  store i32 %list_new_capacity57.i, ptr %list_capacity_ptr5.i, align 4
  br label %list_grow_after53.i

list_grow_after53.i:                              ; preds = %list_grow52.i, %list_grow_after24.i
  %list_value_base68.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %4 = sext i32 %list_len_inc44.i to i64
  %list_value_ptr69.i = getelementptr inbounds double, ptr %list_value_base68.i, i64 %4
  %list_tag_base71.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr72.i = getelementptr inbounds i32, ptr %list_tag_base71.i, i64 %4
  store double 2.000000e+00, ptr %list_value_ptr69.i, align 8
  store i32 0, ptr %list_tag_ptr72.i, align 4
  %list_len_inc73.i = add i32 %list_len.i, 3
  store i32 %list_len_inc73.i, ptr %list_length_ptr4.i, align 4
  %list_capacity79.i = load i32, ptr %list_capacity_ptr5.i, align 4
  %list_needs_growth80.not.i = icmp ult i32 %list_len_inc73.i, %list_capacity79.i
  br i1 %list_needs_growth80.not.i, label %list_grow_after82.i, label %list_grow81.i

list_grow81.i:                                    ; preds = %list_grow_after53.i
  %list_capacity_doubled83.i = shl i32 %list_capacity79.i, 1
  %list_required_capacity84.i = add i32 %list_len.i, 4
  %list_new_capacity86.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled83.i, i32 %list_required_capacity84.i)
  %list_value_bytes87.i = shl i32 %list_new_capacity86.i, 3
  %list_tag_bytes88.i = shl i32 %list_new_capacity86.i, 2
  %new_list_values93.i = tail call ptr @realloc(ptr %list_value_base68.i, i32 %list_value_bytes87.i)
  %new_list_tags94.i = tail call ptr @realloc(ptr %list_tag_base71.i, i32 %list_tag_bytes88.i)
  store ptr %new_list_values93.i, ptr %list_value_base_slot8.i, align 8
  store ptr %new_list_tags94.i, ptr %list_tag_base_slot9.i, align 8
  store i32 %list_new_capacity86.i, ptr %list_capacity_ptr5.i, align 4
  br label %list_grow_after82.i

list_grow_after82.i:                              ; preds = %list_grow81.i, %list_grow_after53.i
  %list_value_base97.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %5 = sext i32 %list_len_inc73.i to i64
  %list_value_ptr98.i = getelementptr inbounds double, ptr %list_value_base97.i, i64 %5
  %list_tag_base100.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr101.i = getelementptr inbounds i32, ptr %list_tag_base100.i, i64 %5
  store double 9.000000e+00, ptr %list_value_ptr98.i, align 8
  store i32 0, ptr %list_tag_ptr101.i, align 4
  %list_len_inc102.i = add i32 %list_len.i, 4
  store i32 %list_len_inc102.i, ptr %list_length_ptr4.i, align 4
  %list_extend_keep_going1334.not.i = icmp eq i32 %list_len_inc102.i, 0
  br i1 %list_extend_keep_going1334.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after82.i, %list_grow_after131.i
  %storemerge1335.i = phi i32 [ %list_extend_next.i, %list_grow_after131.i ], [ 0, %list_grow_after82.i ]
  %list_value_base118.i = load ptr, ptr %list_value_base_slot8.i, align 8
  %6 = sext i32 %storemerge1335.i to i64
  %list_value_ptr119.i = getelementptr inbounds double, ptr %list_value_base118.i, i64 %6
  %list_tag_base121.i = load ptr, ptr %list_tag_base_slot9.i, align 8
  %list_tag_ptr122.i = getelementptr inbounds i32, ptr %list_tag_base121.i, i64 %6
  %list_value.i = load double, ptr %list_value_ptr119.i, align 8
  %list_tag.i = load i32, ptr %list_tag_ptr122.i, align 4
  %list_len125.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity128.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth129.not.i = icmp ult i32 %list_len125.i, %list_capacity128.i
  br i1 %list_needs_growth129.not.i, label %list_grow_after131.i, label %list_grow130.i

list_extend_after.i:                              ; preds = %list_grow_after131.i, %list_grow_after82.i
  %list_len174.i = load i32, ptr %list_length_ptr.i, align 4
  %len_f64.i = uitofp i32 %list_len174.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %len_f64.i)
  %list_len226.i = load i32, ptr %list_length_ptr.i, align 4
  %list_sum_keep_going1338.not.i = icmp eq i32 %list_len226.i, 0
  br i1 %list_sum_keep_going1338.not.i, label %list_sum_after.i, label %list_sum_body.lr.ph.i

list_sum_body.lr.ph.i:                            ; preds = %list_extend_after.i
  %list_value_base230.i = load ptr, ptr %list_value_base_slot.i, align 8
  br label %list_sum_body.i

list_grow130.i:                                   ; preds = %list_extend_body.i
  %list_capacity_doubled132.i = shl i32 %list_capacity128.i, 1
  %list_required_capacity133.i = add i32 %list_len125.i, 1
  %list_new_capacity135.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled132.i, i32 %list_required_capacity133.i)
  %list_value_bytes136.i = shl i32 %list_new_capacity135.i, 3
  %list_tag_bytes137.i = shl i32 %list_new_capacity135.i, 2
  %old_list_values140.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags141.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values142.i = tail call ptr @realloc(ptr %old_list_values140.i, i32 %list_value_bytes136.i)
  %new_list_tags143.i = tail call ptr @realloc(ptr %old_list_tags141.i, i32 %list_tag_bytes137.i)
  store ptr %new_list_values142.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags143.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity135.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after131.i

list_grow_after131.i:                             ; preds = %list_grow130.i, %list_extend_body.i
  %list_value_base146.i = load ptr, ptr %list_value_base_slot.i, align 8
  %7 = sext i32 %list_len125.i to i64
  %list_value_ptr147.i = getelementptr inbounds double, ptr %list_value_base146.i, i64 %7
  %list_tag_base149.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr150.i = getelementptr inbounds i32, ptr %list_tag_base149.i, i64 %7
  store double %list_value.i, ptr %list_value_ptr147.i, align 8
  store i32 %list_tag.i, ptr %list_tag_ptr150.i, align 4
  %list_len_inc151.i = add i32 %list_len125.i, 1
  store i32 %list_len_inc151.i, ptr %list_length_ptr.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge1335.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len_inc102.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next23813361340.i = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next238.i, %list_sum_body.i ]
  %list_sum_next13371339.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i, %list_sum_body.i ]
  %8 = sext i32 %list_sum_next23813361340.i to i64
  %list_value_ptr231.i = getelementptr inbounds double, ptr %list_value_base230.i, i64 %8
  %list_value235.i = load double, ptr %list_value_ptr231.i, align 8
  %list_sum_next.i = fadd double %list_sum_next13371339.i, %list_value235.i
  %list_sum_next238.i = add nuw i32 %list_sum_next23813361340.i, 1
  %list_sum_keep_going.i = icmp ult i32 %list_sum_next238.i, %list_len226.i
  br i1 %list_sum_keep_going.i, label %list_sum_body.i, label %list_sum_after.i

list_sum_after.i:                                 ; preds = %list_sum_body.i, %list_extend_after.i
  %list_sum_next1337.lcssa.i = phi double [ 0.000000e+00, %list_extend_after.i ], [ %list_sum_next.i, %list_sum_body.i ]
  %print_number_call337.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %list_sum_next1337.lcssa.i)
  %list_len362.i = load i32, ptr %list_length_ptr.i, align 4
  %list_value_base365.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value370.i = load double, ptr %list_value_base365.i, align 8
  %list_min_max_keep_going1343.i = icmp ugt i32 %list_len362.i, 1
  br i1 %list_min_max_keep_going1343.i, label %list_min_max_body.i, label %list_min_max_after.i

list_min_max_body.i:                              ; preds = %list_sum_after.i, %list_min_max_body.i
  %storemerge13311345.i = phi i32 [ %list_min_max_next383.i, %list_min_max_body.i ], [ 1, %list_sum_after.i ]
  %list_min_max_next13421344.i = phi double [ %list_min_max_next.i, %list_min_max_body.i ], [ %list_value370.i, %list_sum_after.i ]
  %9 = sext i32 %storemerge13311345.i to i64
  %list_value_ptr376.i = getelementptr inbounds double, ptr %list_value_base365.i, i64 %9
  %list_value380.i = load double, ptr %list_value_ptr376.i, align 8
  %list_min_max_cmp.i = fcmp olt double %list_value380.i, %list_min_max_next13421344.i
  %list_min_max_next.i = select i1 %list_min_max_cmp.i, double %list_value380.i, double %list_min_max_next13421344.i
  %list_min_max_next383.i = add nuw i32 %storemerge13311345.i, 1
  %list_min_max_keep_going.i = icmp ult i32 %list_min_max_next383.i, %list_len362.i
  br i1 %list_min_max_keep_going.i, label %list_min_max_body.i, label %list_min_max_after.i

list_min_max_after.i:                             ; preds = %list_min_max_body.i, %list_sum_after.i
  %list_min_max_next1342.lcssa.i = phi double [ %list_value370.i, %list_sum_after.i ], [ %list_min_max_next.i, %list_min_max_body.i ]
  %print_number_call482.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %list_min_max_next1342.lcssa.i)
  %list_len507.i = load i32, ptr %list_length_ptr.i, align 4
  %list_value_base511.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value516.i = load double, ptr %list_value_base511.i, align 8
  %list_min_max_keep_going5231348.i = icmp ugt i32 %list_len507.i, 1
  br i1 %list_min_max_keep_going5231348.i, label %list_min_max_body520.i, label %list_min_max_after521.i

list_min_max_body520.i:                           ; preds = %list_min_max_after.i, %list_min_max_body520.i
  %storemerge13321350.i = phi i32 [ %list_min_max_next538.i, %list_min_max_body520.i ], [ 1, %list_min_max_after.i ]
  %list_min_max_next53613471349.i = phi double [ %list_min_max_next536.i, %list_min_max_body520.i ], [ %list_value516.i, %list_min_max_after.i ]
  %10 = sext i32 %storemerge13321350.i to i64
  %list_value_ptr528.i = getelementptr inbounds double, ptr %list_value_base511.i, i64 %10
  %list_value532.i = load double, ptr %list_value_ptr528.i, align 8
  %list_min_max_cmp535.i = fcmp ogt double %list_value532.i, %list_min_max_next53613471349.i
  %list_min_max_next536.i = select i1 %list_min_max_cmp535.i, double %list_value532.i, double %list_min_max_next53613471349.i
  %list_min_max_next538.i = add nuw i32 %storemerge13321350.i, 1
  %list_min_max_keep_going523.i = icmp ult i32 %list_min_max_next538.i, %list_len507.i
  br i1 %list_min_max_keep_going523.i, label %list_min_max_body520.i, label %list_min_max_after521.i

list_min_max_after521.i:                          ; preds = %list_min_max_body520.i, %list_min_max_after.i
  %list_min_max_next5361347.lcssa.i = phi double [ %list_value516.i, %list_min_max_after.i ], [ %list_min_max_next536.i, %list_min_max_body520.i ]
  %print_number_call638.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %list_min_max_next5361347.lcssa.i)
  %print_number_call757.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 1.200000e+01)
  %print_number_call876.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 4.000000e+00)
  %print_number_call995.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 6.500000e+00)
  %print_number_call1114.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 1.230000e+02)
  %print_number_call1233.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 5.000000e+00)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going1352.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going1352.not.i, label %py_main.exit, label %list_free_body.i

list_free_body.i:                                 ; preds = %list_min_max_after521.i, %list_free_body.i
  %storemerge13331353.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %list_min_max_after521.i ]
  %11 = sext i32 %storemerge13331353.i to i64
  %list_value_base_slot1255.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %11
  %list_value_base1256.i = load ptr, ptr %list_value_base_slot1255.i, align 8
  %list_tag_base_slot1257.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %11
  %list_tag_base1258.i = load ptr, ptr %list_tag_base_slot1257.i, align 8
  tail call void @free(ptr %list_value_base1256.i)
  tail call void @free(ptr %list_tag_base1258.i)
  %list_free_next.i = add nuw i32 %storemerge13331353.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %list_free_body.i, %list_min_max_after521.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
