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
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

; Function Attrs: mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite)
declare void @free(ptr allocptr nocapture noundef) local_unnamed_addr #1

define internal fastcc double @py_fn_make_zeros(double %0) unnamed_addr {
entry:
  %list_id = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id = add i32 %list_id, 1
  store i32 %next_list_id, ptr @pyib_next_list_id, align 4
  %1 = sext i32 %list_id to i64
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %1
  store i32 0, ptr %list_length_ptr, align 4
  %list_capacity_ptr = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %1
  store i32 8, ptr %list_capacity_ptr, align 4
  %list_values_alloc = tail call ptr @malloc(i32 64)
  %list_tags_alloc = tail call ptr @malloc(i32 32)
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %1
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %1
  store ptr %list_values_alloc, ptr %list_value_base_slot, align 8
  store ptr %list_tags_alloc, ptr %list_tag_base_slot, align 8
  %cmp164 = fcmp ogt double %0, 0.000000e+00
  br i1 %cmp164, label %b16, label %b36

b16:                                              ; preds = %entry, %list_grow_after
  %i_ptr.0165 = phi double [ %fadd, %list_grow_after ], [ 0.000000e+00, %entry ]
  %list_len = load i32, ptr %list_length_ptr, align 4
  %list_capacity = load i32, ptr %list_capacity_ptr, align 4
  %list_needs_growth.not = icmp ult i32 %list_len, %list_capacity
  br i1 %list_needs_growth.not, label %list_grow_after, label %list_grow

b36:                                              ; preds = %list_grow_after, %entry
  %list_id_f64 = uitofp i32 %list_id to double
  ret double %list_id_f64

list_grow:                                        ; preds = %b16
  %list_capacity_doubled = shl i32 %list_capacity, 1
  %list_required_capacity = add i32 %list_len, 1
  %list_new_capacity = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled, i32 %list_required_capacity)
  %list_value_bytes = shl i32 %list_new_capacity, 3
  %list_tag_bytes = shl i32 %list_new_capacity, 2
  %old_list_values = load ptr, ptr %list_value_base_slot, align 8
  %old_list_tags = load ptr, ptr %list_tag_base_slot, align 8
  %new_list_values = tail call ptr @realloc(ptr %old_list_values, i32 %list_value_bytes)
  %new_list_tags = tail call ptr @realloc(ptr %old_list_tags, i32 %list_tag_bytes)
  store ptr %new_list_values, ptr %list_value_base_slot, align 8
  store ptr %new_list_tags, ptr %list_tag_base_slot, align 8
  store i32 %list_new_capacity, ptr %list_capacity_ptr, align 4
  br label %list_grow_after

list_grow_after:                                  ; preds = %list_grow, %b16
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %2 = sext i32 %list_len to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %2
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %2
  store double 0.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr, align 4
  %fadd = fadd double %i_ptr.0165, 1.000000e+00
  %cmp = fcmp olt double %fadd, %0
  br i1 %cmp, label %b16, label %b36
}

define internal fastcc double @py_fn_solve(double %0, double %1, double %2, i32 %3, double %4, i32 %5, double %6) unnamed_addr {
entry:
  %cmp = fcmp oeq double %0, %1
  br i1 %cmp, label %common.ret, label %b20.preheader

b20.preheader:                                    ; preds = %entry
  %cmp791497 = fcmp ogt double %1, 0.000000e+00
  br i1 %cmp791497, label %b28.lr.ph, label %common.ret

b28.lr.ph:                                        ; preds = %b20.preheader
  %subscr_is_dict = icmp eq i32 %3, 6
  %list_load_id = fptoui double %2 to i32
  %7 = sext i32 %list_load_id to i64
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %7
  %dict_load_id = fptoui double %2 to i32
  %8 = sext i32 %dict_load_id to i64
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %8
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %8
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %8
  %subscr_is_dict293 = icmp eq i32 %5, 6
  %list_load_id333 = fptoui double %4 to i32
  %9 = sext i32 %list_load_id333 to i64
  %list_value_base_slot334 = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %9
  %dict_load_id294 = fptoui double %4 to i32
  %10 = sext i32 %dict_load_id294 to i64
  %dict_length_ptr296 = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %10
  %dict_key_values_slot308 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %10
  %dict_key_tags_slot312 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %10
  %dict_values_slot324 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %10
  %list_load_id446 = fptoui double %6 to i32
  %11 = sext i32 %list_load_id446 to i64
  %list_value_base_slot447 = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %11
  %list_tag_base_slot450 = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %11
  %list_store_id = fptoui double %2 to i32
  %12 = sext i32 %list_store_id to i64
  %list_value_base_slot572 = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %12
  %list_tag_base_slot575 = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %12
  %dict_store_id = fptoui double %2 to i32
  %13 = sext i32 %dict_store_id to i64
  %dict_length_ptr524 = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %13
  %dict_key_values_slot536 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %13
  %dict_key_tags_slot540 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %13
  %dict_capacity_ptr = getelementptr inbounds [16 x i32], ptr @pyib_dict_capacities, i64 0, i64 %13
  %dict_key_values_slot552 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %13
  %dict_key_tags_slot553 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %13
  %dict_values_slot554 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %13
  %dict_value_tags_slot555 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %13
  %dict_key_values_slot560 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %13
  %dict_key_tags_slot563 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %13
  %dict_values_slot566 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %13
  %dict_value_tags_slot569 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %13
  %list_store_id682 = fptoui double %4 to i32
  %14 = sext i32 %list_store_id682 to i64
  %list_value_base_slot683 = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %14
  %list_tag_base_slot686 = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %14
  %dict_store_id616 = fptoui double %4 to i32
  %15 = sext i32 %dict_store_id616 to i64
  %dict_length_ptr617 = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %15
  %dict_key_values_slot629 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %15
  %dict_key_tags_slot633 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %15
  %dict_capacity_ptr646 = getelementptr inbounds [16 x i32], ptr @pyib_dict_capacities, i64 0, i64 %15
  %dict_key_values_slot654 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %15
  %dict_key_tags_slot655 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %15
  %dict_values_slot656 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %15
  %dict_value_tags_slot657 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %15
  %dict_key_values_slot667 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %15
  %dict_key_tags_slot670 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %15
  %dict_values_slot673 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %15
  %dict_value_tags_slot676 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %15
  %fadd828 = fadd double %0, 1.000000e+00
  %list_store_id1018 = fptoui double %2 to i32
  %16 = sext i32 %list_store_id1018 to i64
  %list_value_base_slot1019 = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %16
  %list_tag_base_slot1022 = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %16
  %dict_store_id952 = fptoui double %2 to i32
  %17 = sext i32 %dict_store_id952 to i64
  %dict_length_ptr953 = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %17
  %dict_key_values_slot965 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %17
  %dict_key_tags_slot969 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %17
  %dict_capacity_ptr982 = getelementptr inbounds [16 x i32], ptr @pyib_dict_capacities, i64 0, i64 %17
  %dict_key_values_slot990 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %17
  %dict_key_tags_slot991 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %17
  %dict_values_slot992 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %17
  %dict_value_tags_slot993 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %17
  %dict_key_values_slot1003 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %17
  %dict_key_tags_slot1006 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %17
  %dict_values_slot1009 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %17
  %dict_value_tags_slot1012 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %17
  %list_store_id1129 = fptoui double %4 to i32
  %18 = sext i32 %list_store_id1129 to i64
  %list_value_base_slot1130 = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %18
  %list_tag_base_slot1133 = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %18
  %dict_store_id1063 = fptoui double %4 to i32
  %19 = sext i32 %dict_store_id1063 to i64
  %dict_length_ptr1064 = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %19
  %dict_key_values_slot1076 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %19
  %dict_key_tags_slot1080 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %19
  %dict_capacity_ptr1093 = getelementptr inbounds [16 x i32], ptr @pyib_dict_capacities, i64 0, i64 %19
  %dict_key_values_slot1101 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %19
  %dict_key_tags_slot1102 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %19
  %dict_values_slot1103 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %19
  %dict_value_tags_slot1104 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %19
  %dict_key_values_slot1114 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %19
  %dict_key_tags_slot1117 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %19
  %dict_values_slot1120 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %19
  %dict_value_tags_slot1123 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %19
  br label %b28

common.ret:                                       ; preds = %b160, %b20.preheader, %entry
  %common.ret.op = phi double [ 1.000000e+00, %entry ], [ 0.000000e+00, %b20.preheader ], [ %total_ptr.1, %b160 ]
  ret double %common.ret.op

b28:                                              ; preds = %b28.lr.ph, %b160
  %total_ptr.01499 = phi double [ 0.000000e+00, %b28.lr.ph ], [ %total_ptr.1, %b160 ]
  %col_ptr.01498 = phi double [ 0.000000e+00, %b28.lr.ph ], [ %fadd1269, %b160 ]
  %fadd = fadd double %0, %col_ptr.01498
  %fsub = fsub double %0, %col_ptr.01498
  %fadd172 = fadd double %1, %fsub
  %fsub193 = fadd double %fadd172, -1.000000e+00
  br i1 %subscr_is_dict, label %subscr_dict, label %subscr_list

b64:                                              ; preds = %subscr_after
  br i1 %subscr_is_dict293, label %subscr_dict288, label %subscr_list289

b76:                                              ; preds = %subscr_after290
  %subscr_index445 = fptoui double %fsub193 to i32
  %list_value_base448 = load ptr, ptr %list_value_base_slot447, align 8
  %20 = sext i32 %subscr_index445 to i64
  %list_value_ptr449 = getelementptr inbounds double, ptr %list_value_base448, i64 %20
  %list_value453 = load double, ptr %list_value_ptr449, align 8
  %cmp477 = fcmp oeq double %list_value453, 0.000000e+00
  br i1 %cmp477, label %b88, label %b160

b88:                                              ; preds = %b76
  br i1 %subscr_is_dict, label %store_subscr_dict, label %store_subscr_list

b160:                                             ; preds = %store_subscr_after1061, %b76, %subscr_after290, %subscr_after
  %total_ptr.1 = phi double [ %fadd903, %store_subscr_after1061 ], [ %total_ptr.01499, %b76 ], [ %total_ptr.01499, %subscr_after290 ], [ %total_ptr.01499, %subscr_after ]
  %fadd1269 = fadd double %col_ptr.01498, 1.000000e+00
  %cmp79 = fcmp olt double %fadd1269, %1
  br i1 %cmp79, label %b28, label %common.ret

subscr_dict:                                      ; preds = %b28
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %dict_find_keep_going1458.not = icmp eq i32 %dict_len, 0
  br i1 %dict_find_keep_going1458.not, label %subscr_after, label %dict_find_body.lr.ph

dict_find_body.lr.ph:                             ; preds = %subscr_dict
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  br label %dict_find_body

subscr_list:                                      ; preds = %b28
  %subscr_index = fptoui double %col_ptr.01498 to i32
  br label %subscr_after

subscr_after:                                     ; preds = %subscr_dict, %dict_find_body, %subscr_list
  %subscr_index.sink = phi i32 [ %subscr_index, %subscr_list ], [ -1, %subscr_dict ], [ %dict_find_next_result, %dict_find_body ]
  %list_value_base.sink.in = phi ptr [ %list_value_base_slot, %subscr_list ], [ %dict_values_slot, %dict_find_body ], [ %dict_values_slot, %subscr_dict ]
  %list_value_base.sink = load ptr, ptr %list_value_base.sink.in, align 8
  %21 = sext i32 %subscr_index.sink to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base.sink, i64 %21
  %storemerge1451 = load double, ptr %list_value_ptr, align 8
  %cmp251 = fcmp oeq double %storemerge1451, 0.000000e+00
  br i1 %cmp251, label %b64, label %b160

dict_find_body:                                   ; preds = %dict_find_body.lr.ph, %dict_find_body
  %dict_find_next14561460 = phi i32 [ 0, %dict_find_body.lr.ph ], [ %dict_find_next, %dict_find_body ]
  %dict_find_next_result14571459 = phi i32 [ -1, %dict_find_body.lr.ph ], [ %dict_find_next_result, %dict_find_body ]
  %dict_find_not_found_yet = icmp eq i32 %dict_find_next_result14571459, -1
  %22 = sext i32 %dict_find_next14561460 to i64
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i64 %22
  %dict_key_value = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i64 %22
  %dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %value_tag_eq = icmp eq i32 %dict_key_tag, 0
  %value_eq = fcmp oeq double %dict_key_value, %col_ptr.01498
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %dict_find_should_store = and i1 %dict_find_not_found_yet, %runtime_eq
  %dict_find_next_result = select i1 %dict_find_should_store, i32 %dict_find_next14561460, i32 %dict_find_next_result14571459
  %dict_find_next = add nuw i32 %dict_find_next14561460, 1
  %dict_find_keep_going = icmp ult i32 %dict_find_next, %dict_len
  br i1 %dict_find_keep_going, label %dict_find_body, label %subscr_after

subscr_dict288:                                   ; preds = %b64
  %dict_len297 = load i32, ptr %dict_length_ptr296, align 4
  %dict_find_keep_going3041464.not = icmp eq i32 %dict_len297, 0
  br i1 %dict_find_keep_going3041464.not, label %subscr_after290, label %dict_find_body301.lr.ph

dict_find_body301.lr.ph:                          ; preds = %subscr_dict288
  %dict_key_values_base309 = load ptr, ptr %dict_key_values_slot308, align 8
  %dict_key_tags_base313 = load ptr, ptr %dict_key_tags_slot312, align 8
  br label %dict_find_body301

subscr_list289:                                   ; preds = %b64
  %subscr_index332 = fptoui double %fadd to i32
  br label %subscr_after290

subscr_after290:                                  ; preds = %subscr_dict288, %dict_find_body301, %subscr_list289
  %subscr_index332.sink = phi i32 [ %subscr_index332, %subscr_list289 ], [ -1, %subscr_dict288 ], [ %dict_find_next_result320, %dict_find_body301 ]
  %list_value_base335.sink.in = phi ptr [ %list_value_base_slot334, %subscr_list289 ], [ %dict_values_slot324, %dict_find_body301 ], [ %dict_values_slot324, %subscr_dict288 ]
  %list_value_base335.sink = load ptr, ptr %list_value_base335.sink.in, align 8
  %23 = sext i32 %subscr_index332.sink to i64
  %list_value_ptr336 = getelementptr inbounds double, ptr %list_value_base335.sink, i64 %23
  %storemerge1453 = load double, ptr %list_value_ptr336, align 8
  %cmp364 = fcmp oeq double %storemerge1453, 0.000000e+00
  br i1 %cmp364, label %b76, label %b160

dict_find_body301:                                ; preds = %dict_find_body301.lr.ph, %dict_find_body301
  %dict_find_next32214621466 = phi i32 [ 0, %dict_find_body301.lr.ph ], [ %dict_find_next322, %dict_find_body301 ]
  %dict_find_next_result32014631465 = phi i32 [ -1, %dict_find_body301.lr.ph ], [ %dict_find_next_result320, %dict_find_body301 ]
  %dict_find_not_found_yet307 = icmp eq i32 %dict_find_next_result32014631465, -1
  %24 = sext i32 %dict_find_next32214621466 to i64
  %dict_key_value_ptr310 = getelementptr inbounds double, ptr %dict_key_values_base309, i64 %24
  %dict_key_value311 = load double, ptr %dict_key_value_ptr310, align 8
  %dict_key_tag_ptr314 = getelementptr inbounds i32, ptr %dict_key_tags_base313, i64 %24
  %dict_key_tag315 = load i32, ptr %dict_key_tag_ptr314, align 4
  %value_tag_eq316 = icmp eq i32 %dict_key_tag315, 0
  %value_eq317 = fcmp oeq double %dict_key_value311, %fadd
  %runtime_eq318 = and i1 %value_eq317, %value_tag_eq316
  %dict_find_should_store319 = and i1 %dict_find_not_found_yet307, %runtime_eq318
  %dict_find_next_result320 = select i1 %dict_find_should_store319, i32 %dict_find_next32214621466, i32 %dict_find_next_result32014631465
  %dict_find_next322 = add nuw i32 %dict_find_next32214621466, 1
  %dict_find_keep_going304 = icmp ult i32 %dict_find_next322, %dict_len297
  br i1 %dict_find_keep_going304, label %dict_find_body301, label %subscr_after290

store_subscr_dict:                                ; preds = %b88
  %dict_len525 = load i32, ptr %dict_length_ptr524, align 4
  %dict_find_keep_going5321471.not = icmp eq i32 %dict_len525, 0
  br i1 %dict_find_keep_going5321471.not, label %dict_find_after530, label %dict_find_body529.lr.ph

dict_find_body529.lr.ph:                          ; preds = %store_subscr_dict
  %dict_key_values_base537 = load ptr, ptr %dict_key_values_slot536, align 8
  %dict_key_tags_base541 = load ptr, ptr %dict_key_tags_slot540, align 8
  br label %dict_find_body529

store_subscr_list:                                ; preds = %b88
  %store_subscr_index = fptoui double %col_ptr.01498 to i32
  %list_value_base573 = load ptr, ptr %list_value_base_slot572, align 8
  %25 = sext i32 %store_subscr_index to i64
  %list_value_ptr574 = getelementptr inbounds double, ptr %list_value_base573, i64 %25
  %list_tag_base576 = load ptr, ptr %list_tag_base_slot575, align 8
  %list_tag_ptr577 = getelementptr inbounds i32, ptr %list_tag_base576, i64 %25
  store double 1.000000e+00, ptr %list_value_ptr574, align 8
  store i32 0, ptr %list_tag_ptr577, align 4
  br label %store_subscr_after

store_subscr_after:                               ; preds = %store_subscr_list, %dict_grow_after
  br i1 %subscr_is_dict293, label %store_subscr_dict612, label %store_subscr_list613

dict_find_body529:                                ; preds = %dict_find_body529.lr.ph, %dict_find_body529
  %dict_find_next55014691473 = phi i32 [ 0, %dict_find_body529.lr.ph ], [ %dict_find_next550, %dict_find_body529 ]
  %dict_find_next_result54814701472 = phi i32 [ -1, %dict_find_body529.lr.ph ], [ %dict_find_next_result548, %dict_find_body529 ]
  %dict_find_not_found_yet535 = icmp eq i32 %dict_find_next_result54814701472, -1
  %26 = sext i32 %dict_find_next55014691473 to i64
  %dict_key_value_ptr538 = getelementptr inbounds double, ptr %dict_key_values_base537, i64 %26
  %dict_key_value539 = load double, ptr %dict_key_value_ptr538, align 8
  %dict_key_tag_ptr542 = getelementptr inbounds i32, ptr %dict_key_tags_base541, i64 %26
  %dict_key_tag543 = load i32, ptr %dict_key_tag_ptr542, align 4
  %value_tag_eq544 = icmp eq i32 %dict_key_tag543, 0
  %value_eq545 = fcmp oeq double %dict_key_value539, %col_ptr.01498
  %runtime_eq546 = and i1 %value_eq545, %value_tag_eq544
  %dict_find_should_store547 = and i1 %dict_find_not_found_yet535, %runtime_eq546
  %dict_find_next_result548 = select i1 %dict_find_should_store547, i32 %dict_find_next55014691473, i32 %dict_find_next_result54814701472
  %dict_find_next550 = add nuw i32 %dict_find_next55014691473, 1
  %dict_find_keep_going532 = icmp ult i32 %dict_find_next550, %dict_len525
  br i1 %dict_find_keep_going532, label %dict_find_body529, label %dict_find_after530

dict_find_after530:                               ; preds = %dict_find_body529, %store_subscr_dict
  %dict_find_next_result5481470.lcssa = phi i32 [ -1, %store_subscr_dict ], [ %dict_find_next_result548, %dict_find_body529 ]
  %dict_not_found = icmp eq i32 %dict_find_next_result5481470.lcssa, -1
  %dict_capacity = load i32, ptr %dict_capacity_ptr, align 4
  %dict_needs_growth.not = icmp ult i32 %dict_len525, %dict_capacity
  br i1 %dict_needs_growth.not, label %dict_grow_after, label %dict_grow

dict_grow:                                        ; preds = %dict_find_after530
  %dict_capacity_doubled = shl i32 %dict_capacity, 1
  %dict_value_bytes = shl i32 %dict_capacity, 4
  %dict_tag_bytes = shl i32 %dict_capacity, 3
  %dict_key_values = load ptr, ptr %dict_key_values_slot552, align 8
  %dict_key_values556 = tail call ptr @realloc(ptr %dict_key_values, i32 %dict_value_bytes)
  store ptr %dict_key_values556, ptr %dict_key_values_slot552, align 8
  %dict_key_tags = load ptr, ptr %dict_key_tags_slot553, align 8
  %dict_key_tags557 = tail call ptr @realloc(ptr %dict_key_tags, i32 %dict_tag_bytes)
  store ptr %dict_key_tags557, ptr %dict_key_tags_slot553, align 8
  %dict_values = load ptr, ptr %dict_values_slot554, align 8
  %dict_values558 = tail call ptr @realloc(ptr %dict_values, i32 %dict_value_bytes)
  store ptr %dict_values558, ptr %dict_values_slot554, align 8
  %dict_value_tags = load ptr, ptr %dict_value_tags_slot555, align 8
  %dict_value_tags559 = tail call ptr @realloc(ptr %dict_value_tags, i32 %dict_tag_bytes)
  store ptr %dict_value_tags559, ptr %dict_value_tags_slot555, align 8
  store i32 %dict_capacity_doubled, ptr %dict_capacity_ptr, align 4
  br label %dict_grow_after

dict_grow_after:                                  ; preds = %dict_grow, %dict_find_after530
  %dict_store_index = select i1 %dict_not_found, i32 %dict_len525, i32 %dict_find_next_result5481470.lcssa
  %dict_key_values_base561 = load ptr, ptr %dict_key_values_slot560, align 8
  %27 = sext i32 %dict_store_index to i64
  %dict_key_value_ptr562 = getelementptr inbounds double, ptr %dict_key_values_base561, i64 %27
  store double %col_ptr.01498, ptr %dict_key_value_ptr562, align 8
  %dict_key_tags_base564 = load ptr, ptr %dict_key_tags_slot563, align 8
  %dict_key_tag_ptr565 = getelementptr inbounds i32, ptr %dict_key_tags_base564, i64 %27
  store i32 0, ptr %dict_key_tag_ptr565, align 4
  %dict_values_base567 = load ptr, ptr %dict_values_slot566, align 8
  %dict_value_ptr568 = getelementptr inbounds double, ptr %dict_values_base567, i64 %27
  store double 1.000000e+00, ptr %dict_value_ptr568, align 8
  %dict_value_tags_base570 = load ptr, ptr %dict_value_tags_slot569, align 8
  %dict_value_tag_ptr571 = getelementptr inbounds i32, ptr %dict_value_tags_base570, i64 %27
  store i32 0, ptr %dict_value_tag_ptr571, align 4
  %dict_len_inc = zext i1 %dict_not_found to i32
  %dict_next_len = add i32 %dict_len525, %dict_len_inc
  store i32 %dict_next_len, ptr %dict_length_ptr524, align 4
  br label %store_subscr_after

store_subscr_dict612:                             ; preds = %store_subscr_after
  %dict_len618 = load i32, ptr %dict_length_ptr617, align 4
  %dict_find_keep_going6251478.not = icmp eq i32 %dict_len618, 0
  br i1 %dict_find_keep_going6251478.not, label %dict_find_after623, label %dict_find_body622.lr.ph

dict_find_body622.lr.ph:                          ; preds = %store_subscr_dict612
  %dict_key_values_base630 = load ptr, ptr %dict_key_values_slot629, align 8
  %dict_key_tags_base634 = load ptr, ptr %dict_key_tags_slot633, align 8
  br label %dict_find_body622

store_subscr_list613:                             ; preds = %store_subscr_after
  %store_subscr_index681 = fptoui double %fadd to i32
  %list_value_base684 = load ptr, ptr %list_value_base_slot683, align 8
  %28 = sext i32 %store_subscr_index681 to i64
  %list_value_ptr685 = getelementptr inbounds double, ptr %list_value_base684, i64 %28
  %list_tag_base687 = load ptr, ptr %list_tag_base_slot686, align 8
  %list_tag_ptr688 = getelementptr inbounds i32, ptr %list_tag_base687, i64 %28
  store double 1.000000e+00, ptr %list_value_ptr685, align 8
  store i32 0, ptr %list_tag_ptr688, align 4
  br label %store_subscr_after614

store_subscr_after614:                            ; preds = %store_subscr_list613, %dict_grow_after650
  %list_value_base795 = load ptr, ptr %list_value_base_slot447, align 8
  %list_value_ptr796 = getelementptr inbounds double, ptr %list_value_base795, i64 %20
  %list_tag_base798 = load ptr, ptr %list_tag_base_slot450, align 8
  %list_tag_ptr799 = getelementptr inbounds i32, ptr %list_tag_base798, i64 %20
  store double 1.000000e+00, ptr %list_value_ptr796, align 8
  store i32 0, ptr %list_tag_ptr799, align 4
  %call = tail call fastcc double @py_fn_solve(double %fadd828, double %1, double %2, i32 %3, double %4, i32 %5, double %6)
  %fadd903 = fadd double %total_ptr.01499, %call
  br i1 %subscr_is_dict, label %store_subscr_dict948, label %store_subscr_list949

dict_find_body622:                                ; preds = %dict_find_body622.lr.ph, %dict_find_body622
  %dict_find_next64314761480 = phi i32 [ 0, %dict_find_body622.lr.ph ], [ %dict_find_next643, %dict_find_body622 ]
  %dict_find_next_result64114771479 = phi i32 [ -1, %dict_find_body622.lr.ph ], [ %dict_find_next_result641, %dict_find_body622 ]
  %dict_find_not_found_yet628 = icmp eq i32 %dict_find_next_result64114771479, -1
  %29 = sext i32 %dict_find_next64314761480 to i64
  %dict_key_value_ptr631 = getelementptr inbounds double, ptr %dict_key_values_base630, i64 %29
  %dict_key_value632 = load double, ptr %dict_key_value_ptr631, align 8
  %dict_key_tag_ptr635 = getelementptr inbounds i32, ptr %dict_key_tags_base634, i64 %29
  %dict_key_tag636 = load i32, ptr %dict_key_tag_ptr635, align 4
  %value_tag_eq637 = icmp eq i32 %dict_key_tag636, 0
  %value_eq638 = fcmp oeq double %dict_key_value632, %fadd
  %runtime_eq639 = and i1 %value_eq638, %value_tag_eq637
  %dict_find_should_store640 = and i1 %dict_find_not_found_yet628, %runtime_eq639
  %dict_find_next_result641 = select i1 %dict_find_should_store640, i32 %dict_find_next64314761480, i32 %dict_find_next_result64114771479
  %dict_find_next643 = add nuw i32 %dict_find_next64314761480, 1
  %dict_find_keep_going625 = icmp ult i32 %dict_find_next643, %dict_len618
  br i1 %dict_find_keep_going625, label %dict_find_body622, label %dict_find_after623

dict_find_after623:                               ; preds = %dict_find_body622, %store_subscr_dict612
  %dict_find_next_result6411477.lcssa = phi i32 [ -1, %store_subscr_dict612 ], [ %dict_find_next_result641, %dict_find_body622 ]
  %dict_not_found645 = icmp eq i32 %dict_find_next_result6411477.lcssa, -1
  %dict_capacity647 = load i32, ptr %dict_capacity_ptr646, align 4
  %dict_needs_growth648.not = icmp ult i32 %dict_len618, %dict_capacity647
  br i1 %dict_needs_growth648.not, label %dict_grow_after650, label %dict_grow649

dict_grow649:                                     ; preds = %dict_find_after623
  %dict_capacity_doubled651 = shl i32 %dict_capacity647, 1
  %dict_value_bytes652 = shl i32 %dict_capacity647, 4
  %dict_tag_bytes653 = shl i32 %dict_capacity647, 3
  %dict_key_values658 = load ptr, ptr %dict_key_values_slot654, align 8
  %dict_key_values659 = tail call ptr @realloc(ptr %dict_key_values658, i32 %dict_value_bytes652)
  store ptr %dict_key_values659, ptr %dict_key_values_slot654, align 8
  %dict_key_tags660 = load ptr, ptr %dict_key_tags_slot655, align 8
  %dict_key_tags661 = tail call ptr @realloc(ptr %dict_key_tags660, i32 %dict_tag_bytes653)
  store ptr %dict_key_tags661, ptr %dict_key_tags_slot655, align 8
  %dict_values662 = load ptr, ptr %dict_values_slot656, align 8
  %dict_values663 = tail call ptr @realloc(ptr %dict_values662, i32 %dict_value_bytes652)
  store ptr %dict_values663, ptr %dict_values_slot656, align 8
  %dict_value_tags664 = load ptr, ptr %dict_value_tags_slot657, align 8
  %dict_value_tags665 = tail call ptr @realloc(ptr %dict_value_tags664, i32 %dict_tag_bytes653)
  store ptr %dict_value_tags665, ptr %dict_value_tags_slot657, align 8
  store i32 %dict_capacity_doubled651, ptr %dict_capacity_ptr646, align 4
  br label %dict_grow_after650

dict_grow_after650:                               ; preds = %dict_grow649, %dict_find_after623
  %dict_store_index666 = select i1 %dict_not_found645, i32 %dict_len618, i32 %dict_find_next_result6411477.lcssa
  %dict_key_values_base668 = load ptr, ptr %dict_key_values_slot667, align 8
  %30 = sext i32 %dict_store_index666 to i64
  %dict_key_value_ptr669 = getelementptr inbounds double, ptr %dict_key_values_base668, i64 %30
  store double %fadd, ptr %dict_key_value_ptr669, align 8
  %dict_key_tags_base671 = load ptr, ptr %dict_key_tags_slot670, align 8
  %dict_key_tag_ptr672 = getelementptr inbounds i32, ptr %dict_key_tags_base671, i64 %30
  store i32 0, ptr %dict_key_tag_ptr672, align 4
  %dict_values_base674 = load ptr, ptr %dict_values_slot673, align 8
  %dict_value_ptr675 = getelementptr inbounds double, ptr %dict_values_base674, i64 %30
  store double 1.000000e+00, ptr %dict_value_ptr675, align 8
  %dict_value_tags_base677 = load ptr, ptr %dict_value_tags_slot676, align 8
  %dict_value_tag_ptr678 = getelementptr inbounds i32, ptr %dict_value_tags_base677, i64 %30
  store i32 0, ptr %dict_value_tag_ptr678, align 4
  %dict_len_inc679 = zext i1 %dict_not_found645 to i32
  %dict_next_len680 = add i32 %dict_len618, %dict_len_inc679
  store i32 %dict_next_len680, ptr %dict_length_ptr617, align 4
  br label %store_subscr_after614

store_subscr_dict948:                             ; preds = %store_subscr_after614
  %dict_len954 = load i32, ptr %dict_length_ptr953, align 4
  %dict_find_keep_going9611485.not = icmp eq i32 %dict_len954, 0
  br i1 %dict_find_keep_going9611485.not, label %dict_find_after959, label %dict_find_body958.lr.ph

dict_find_body958.lr.ph:                          ; preds = %store_subscr_dict948
  %dict_key_values_base966 = load ptr, ptr %dict_key_values_slot965, align 8
  %dict_key_tags_base970 = load ptr, ptr %dict_key_tags_slot969, align 8
  br label %dict_find_body958

store_subscr_list949:                             ; preds = %store_subscr_after614
  %store_subscr_index1017 = fptoui double %col_ptr.01498 to i32
  %list_value_base1020 = load ptr, ptr %list_value_base_slot1019, align 8
  %31 = sext i32 %store_subscr_index1017 to i64
  %list_value_ptr1021 = getelementptr inbounds double, ptr %list_value_base1020, i64 %31
  %list_tag_base1023 = load ptr, ptr %list_tag_base_slot1022, align 8
  %list_tag_ptr1024 = getelementptr inbounds i32, ptr %list_tag_base1023, i64 %31
  store double 0.000000e+00, ptr %list_value_ptr1021, align 8
  store i32 0, ptr %list_tag_ptr1024, align 4
  br label %store_subscr_after950

store_subscr_after950:                            ; preds = %store_subscr_list949, %dict_grow_after986
  br i1 %subscr_is_dict293, label %store_subscr_dict1059, label %store_subscr_list1060

dict_find_body958:                                ; preds = %dict_find_body958.lr.ph, %dict_find_body958
  %dict_find_next97914831487 = phi i32 [ 0, %dict_find_body958.lr.ph ], [ %dict_find_next979, %dict_find_body958 ]
  %dict_find_next_result97714841486 = phi i32 [ -1, %dict_find_body958.lr.ph ], [ %dict_find_next_result977, %dict_find_body958 ]
  %dict_find_not_found_yet964 = icmp eq i32 %dict_find_next_result97714841486, -1
  %32 = sext i32 %dict_find_next97914831487 to i64
  %dict_key_value_ptr967 = getelementptr inbounds double, ptr %dict_key_values_base966, i64 %32
  %dict_key_value968 = load double, ptr %dict_key_value_ptr967, align 8
  %dict_key_tag_ptr971 = getelementptr inbounds i32, ptr %dict_key_tags_base970, i64 %32
  %dict_key_tag972 = load i32, ptr %dict_key_tag_ptr971, align 4
  %value_tag_eq973 = icmp eq i32 %dict_key_tag972, 0
  %value_eq974 = fcmp oeq double %dict_key_value968, %col_ptr.01498
  %runtime_eq975 = and i1 %value_eq974, %value_tag_eq973
  %dict_find_should_store976 = and i1 %dict_find_not_found_yet964, %runtime_eq975
  %dict_find_next_result977 = select i1 %dict_find_should_store976, i32 %dict_find_next97914831487, i32 %dict_find_next_result97714841486
  %dict_find_next979 = add nuw i32 %dict_find_next97914831487, 1
  %dict_find_keep_going961 = icmp ult i32 %dict_find_next979, %dict_len954
  br i1 %dict_find_keep_going961, label %dict_find_body958, label %dict_find_after959

dict_find_after959:                               ; preds = %dict_find_body958, %store_subscr_dict948
  %dict_find_next_result9771484.lcssa = phi i32 [ -1, %store_subscr_dict948 ], [ %dict_find_next_result977, %dict_find_body958 ]
  %dict_not_found981 = icmp eq i32 %dict_find_next_result9771484.lcssa, -1
  %dict_capacity983 = load i32, ptr %dict_capacity_ptr982, align 4
  %dict_needs_growth984.not = icmp ult i32 %dict_len954, %dict_capacity983
  br i1 %dict_needs_growth984.not, label %dict_grow_after986, label %dict_grow985

dict_grow985:                                     ; preds = %dict_find_after959
  %dict_capacity_doubled987 = shl i32 %dict_capacity983, 1
  %dict_value_bytes988 = shl i32 %dict_capacity983, 4
  %dict_tag_bytes989 = shl i32 %dict_capacity983, 3
  %dict_key_values994 = load ptr, ptr %dict_key_values_slot990, align 8
  %dict_key_values995 = tail call ptr @realloc(ptr %dict_key_values994, i32 %dict_value_bytes988)
  store ptr %dict_key_values995, ptr %dict_key_values_slot990, align 8
  %dict_key_tags996 = load ptr, ptr %dict_key_tags_slot991, align 8
  %dict_key_tags997 = tail call ptr @realloc(ptr %dict_key_tags996, i32 %dict_tag_bytes989)
  store ptr %dict_key_tags997, ptr %dict_key_tags_slot991, align 8
  %dict_values998 = load ptr, ptr %dict_values_slot992, align 8
  %dict_values999 = tail call ptr @realloc(ptr %dict_values998, i32 %dict_value_bytes988)
  store ptr %dict_values999, ptr %dict_values_slot992, align 8
  %dict_value_tags1000 = load ptr, ptr %dict_value_tags_slot993, align 8
  %dict_value_tags1001 = tail call ptr @realloc(ptr %dict_value_tags1000, i32 %dict_tag_bytes989)
  store ptr %dict_value_tags1001, ptr %dict_value_tags_slot993, align 8
  store i32 %dict_capacity_doubled987, ptr %dict_capacity_ptr982, align 4
  br label %dict_grow_after986

dict_grow_after986:                               ; preds = %dict_grow985, %dict_find_after959
  %dict_store_index1002 = select i1 %dict_not_found981, i32 %dict_len954, i32 %dict_find_next_result9771484.lcssa
  %dict_key_values_base1004 = load ptr, ptr %dict_key_values_slot1003, align 8
  %33 = sext i32 %dict_store_index1002 to i64
  %dict_key_value_ptr1005 = getelementptr inbounds double, ptr %dict_key_values_base1004, i64 %33
  store double %col_ptr.01498, ptr %dict_key_value_ptr1005, align 8
  %dict_key_tags_base1007 = load ptr, ptr %dict_key_tags_slot1006, align 8
  %dict_key_tag_ptr1008 = getelementptr inbounds i32, ptr %dict_key_tags_base1007, i64 %33
  store i32 0, ptr %dict_key_tag_ptr1008, align 4
  %dict_values_base1010 = load ptr, ptr %dict_values_slot1009, align 8
  %dict_value_ptr1011 = getelementptr inbounds double, ptr %dict_values_base1010, i64 %33
  store double 0.000000e+00, ptr %dict_value_ptr1011, align 8
  %dict_value_tags_base1013 = load ptr, ptr %dict_value_tags_slot1012, align 8
  %dict_value_tag_ptr1014 = getelementptr inbounds i32, ptr %dict_value_tags_base1013, i64 %33
  store i32 0, ptr %dict_value_tag_ptr1014, align 4
  %dict_len_inc1015 = zext i1 %dict_not_found981 to i32
  %dict_next_len1016 = add i32 %dict_len954, %dict_len_inc1015
  store i32 %dict_next_len1016, ptr %dict_length_ptr953, align 4
  br label %store_subscr_after950

store_subscr_dict1059:                            ; preds = %store_subscr_after950
  %dict_len1065 = load i32, ptr %dict_length_ptr1064, align 4
  %dict_find_keep_going10721492.not = icmp eq i32 %dict_len1065, 0
  br i1 %dict_find_keep_going10721492.not, label %dict_find_after1070, label %dict_find_body1069.lr.ph

dict_find_body1069.lr.ph:                         ; preds = %store_subscr_dict1059
  %dict_key_values_base1077 = load ptr, ptr %dict_key_values_slot1076, align 8
  %dict_key_tags_base1081 = load ptr, ptr %dict_key_tags_slot1080, align 8
  br label %dict_find_body1069

store_subscr_list1060:                            ; preds = %store_subscr_after950
  %store_subscr_index1128 = fptoui double %fadd to i32
  %list_value_base1131 = load ptr, ptr %list_value_base_slot1130, align 8
  %34 = sext i32 %store_subscr_index1128 to i64
  %list_value_ptr1132 = getelementptr inbounds double, ptr %list_value_base1131, i64 %34
  %list_tag_base1134 = load ptr, ptr %list_tag_base_slot1133, align 8
  %list_tag_ptr1135 = getelementptr inbounds i32, ptr %list_tag_base1134, i64 %34
  store double 0.000000e+00, ptr %list_value_ptr1132, align 8
  store i32 0, ptr %list_tag_ptr1135, align 4
  br label %store_subscr_after1061

store_subscr_after1061:                           ; preds = %store_subscr_list1060, %dict_grow_after1097
  %list_value_base1242 = load ptr, ptr %list_value_base_slot447, align 8
  %list_value_ptr1243 = getelementptr inbounds double, ptr %list_value_base1242, i64 %20
  %list_tag_base1245 = load ptr, ptr %list_tag_base_slot450, align 8
  %list_tag_ptr1246 = getelementptr inbounds i32, ptr %list_tag_base1245, i64 %20
  store double 0.000000e+00, ptr %list_value_ptr1243, align 8
  store i32 0, ptr %list_tag_ptr1246, align 4
  br label %b160

dict_find_body1069:                               ; preds = %dict_find_body1069.lr.ph, %dict_find_body1069
  %dict_find_next109014901494 = phi i32 [ 0, %dict_find_body1069.lr.ph ], [ %dict_find_next1090, %dict_find_body1069 ]
  %dict_find_next_result108814911493 = phi i32 [ -1, %dict_find_body1069.lr.ph ], [ %dict_find_next_result1088, %dict_find_body1069 ]
  %dict_find_not_found_yet1075 = icmp eq i32 %dict_find_next_result108814911493, -1
  %35 = sext i32 %dict_find_next109014901494 to i64
  %dict_key_value_ptr1078 = getelementptr inbounds double, ptr %dict_key_values_base1077, i64 %35
  %dict_key_value1079 = load double, ptr %dict_key_value_ptr1078, align 8
  %dict_key_tag_ptr1082 = getelementptr inbounds i32, ptr %dict_key_tags_base1081, i64 %35
  %dict_key_tag1083 = load i32, ptr %dict_key_tag_ptr1082, align 4
  %value_tag_eq1084 = icmp eq i32 %dict_key_tag1083, 0
  %value_eq1085 = fcmp oeq double %dict_key_value1079, %fadd
  %runtime_eq1086 = and i1 %value_eq1085, %value_tag_eq1084
  %dict_find_should_store1087 = and i1 %dict_find_not_found_yet1075, %runtime_eq1086
  %dict_find_next_result1088 = select i1 %dict_find_should_store1087, i32 %dict_find_next109014901494, i32 %dict_find_next_result108814911493
  %dict_find_next1090 = add nuw i32 %dict_find_next109014901494, 1
  %dict_find_keep_going1072 = icmp ult i32 %dict_find_next1090, %dict_len1065
  br i1 %dict_find_keep_going1072, label %dict_find_body1069, label %dict_find_after1070

dict_find_after1070:                              ; preds = %dict_find_body1069, %store_subscr_dict1059
  %dict_find_next_result10881491.lcssa = phi i32 [ -1, %store_subscr_dict1059 ], [ %dict_find_next_result1088, %dict_find_body1069 ]
  %dict_not_found1092 = icmp eq i32 %dict_find_next_result10881491.lcssa, -1
  %dict_capacity1094 = load i32, ptr %dict_capacity_ptr1093, align 4
  %dict_needs_growth1095.not = icmp ult i32 %dict_len1065, %dict_capacity1094
  br i1 %dict_needs_growth1095.not, label %dict_grow_after1097, label %dict_grow1096

dict_grow1096:                                    ; preds = %dict_find_after1070
  %dict_capacity_doubled1098 = shl i32 %dict_capacity1094, 1
  %dict_value_bytes1099 = shl i32 %dict_capacity1094, 4
  %dict_tag_bytes1100 = shl i32 %dict_capacity1094, 3
  %dict_key_values1105 = load ptr, ptr %dict_key_values_slot1101, align 8
  %dict_key_values1106 = tail call ptr @realloc(ptr %dict_key_values1105, i32 %dict_value_bytes1099)
  store ptr %dict_key_values1106, ptr %dict_key_values_slot1101, align 8
  %dict_key_tags1107 = load ptr, ptr %dict_key_tags_slot1102, align 8
  %dict_key_tags1108 = tail call ptr @realloc(ptr %dict_key_tags1107, i32 %dict_tag_bytes1100)
  store ptr %dict_key_tags1108, ptr %dict_key_tags_slot1102, align 8
  %dict_values1109 = load ptr, ptr %dict_values_slot1103, align 8
  %dict_values1110 = tail call ptr @realloc(ptr %dict_values1109, i32 %dict_value_bytes1099)
  store ptr %dict_values1110, ptr %dict_values_slot1103, align 8
  %dict_value_tags1111 = load ptr, ptr %dict_value_tags_slot1104, align 8
  %dict_value_tags1112 = tail call ptr @realloc(ptr %dict_value_tags1111, i32 %dict_tag_bytes1100)
  store ptr %dict_value_tags1112, ptr %dict_value_tags_slot1104, align 8
  store i32 %dict_capacity_doubled1098, ptr %dict_capacity_ptr1093, align 4
  br label %dict_grow_after1097

dict_grow_after1097:                              ; preds = %dict_grow1096, %dict_find_after1070
  %dict_store_index1113 = select i1 %dict_not_found1092, i32 %dict_len1065, i32 %dict_find_next_result10881491.lcssa
  %dict_key_values_base1115 = load ptr, ptr %dict_key_values_slot1114, align 8
  %36 = sext i32 %dict_store_index1113 to i64
  %dict_key_value_ptr1116 = getelementptr inbounds double, ptr %dict_key_values_base1115, i64 %36
  store double %fadd, ptr %dict_key_value_ptr1116, align 8
  %dict_key_tags_base1118 = load ptr, ptr %dict_key_tags_slot1117, align 8
  %dict_key_tag_ptr1119 = getelementptr inbounds i32, ptr %dict_key_tags_base1118, i64 %36
  store i32 0, ptr %dict_key_tag_ptr1119, align 4
  %dict_values_base1121 = load ptr, ptr %dict_values_slot1120, align 8
  %dict_value_ptr1122 = getelementptr inbounds double, ptr %dict_values_base1121, i64 %36
  store double 0.000000e+00, ptr %dict_value_ptr1122, align 8
  %dict_value_tags_base1124 = load ptr, ptr %dict_value_tags_slot1123, align 8
  %dict_value_tag_ptr1125 = getelementptr inbounds i32, ptr %dict_value_tags_base1124, i64 %36
  store i32 0, ptr %dict_value_tag_ptr1125, align 4
  %dict_len_inc1126 = zext i1 %dict_not_found1092 to i32
  %dict_next_len1127 = add i32 %dict_len1065, %dict_len_inc1126
  store i32 %dict_next_len1127, ptr %dict_length_ptr1064, align 4
  br label %store_subscr_after1061
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %call.i.i = tail call fastcc double @py_fn_make_zeros(double 1.100000e+01)
  %call89.i.i = tail call fastcc double @py_fn_make_zeros(double 2.100000e+01)
  %call112.i.i = tail call fastcc double @py_fn_make_zeros(double 2.100000e+01)
  %call181.i.i = tail call fastcc double @py_fn_solve(double 0.000000e+00, double 1.100000e+01, double %call.i.i, i32 5, double %call89.i.i, i32 5, double %call112.i.i)
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %call181.i.i)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going107.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going107.not.i, label %list_free_after.i, label %list_free_body.i

list_free_body.i:                                 ; preds = %entry, %list_free_body.i
  %list_free_i.0108.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %entry ]
  %0 = sext i32 %list_free_i.0108.i to i64
  %list_value_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_value_base.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot.i, align 8
  tail call void @free(ptr %list_value_base.i)
  tail call void @free(ptr %list_tag_base.i)
  %list_free_next.i = add nuw i32 %list_free_i.0108.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %entry
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going109.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going109.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge110.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %1 = sext i32 %storemerge110.i to i64
  %dict_key_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %1
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %1
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %1
  %dict_values_base.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %1
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  tail call void @free(ptr %dict_key_values_base.i)
  tail call void @free(ptr %dict_key_tags_base.i)
  tail call void @free(ptr %dict_values_base.i)
  tail call void @free(ptr %dict_value_tags_base.i)
  %dict_free_next.i = add nuw i32 %storemerge110.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
