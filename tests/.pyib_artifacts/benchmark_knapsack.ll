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

; Function Attrs: nofree nosync nounwind memory(read, inaccessiblemem: none)
define internal fastcc double @py_fn_best_value(double %0, i32 %1, double %2, double %3, i32 %4, double %5, i32 %6) unnamed_addr #2 {
entry:
  %cmp = fcmp ugt double %2, 0.000000e+00
  br i1 %cmp, label %b12, label %common.ret

common.ret:                                       ; preds = %subscr_after, %subscr_after273, %b100, %b12, %entry
  %common.ret.op = phi double [ 0.000000e+00, %entry ], [ 0.000000e+00, %b12 ], [ %fadd439, %b100 ], [ %call, %subscr_after273 ], [ %call, %subscr_after ]
  ret double %common.ret.op

b12:                                              ; preds = %entry
  %len_is_dict = icmp eq i32 %4, 6
  %list_len_id = fptoui double %3 to i32
  %7 = sext i32 %list_len_id to i64
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %7
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %7
  %storemerge.in = select i1 %len_is_dict, ptr %dict_length_ptr, ptr %list_length_ptr
  %storemerge = load i32, ptr %storemerge.in, align 4
  %len_f64 = uitofp i32 %storemerge to double
  %cmp67 = fcmp oeq double %0, %len_f64
  br i1 %cmp67, label %common.ret, label %b28

b28:                                              ; preds = %b12
  %fadd = fadd double %0, 1.000000e+00
  %call = tail call fastcc double @py_fn_best_value(double %fadd, i32 0, double %2, double %3, i32 %4, double %5, i32 %6)
  br i1 %len_is_dict, label %subscr_dict, label %subscr_list

b62:                                              ; preds = %subscr_after
  %subscr_is_dict276 = icmp eq i32 %6, 6
  br i1 %subscr_is_dict276, label %subscr_dict271, label %subscr_list272

b100:                                             ; preds = %subscr_after273
  br label %common.ret

subscr_dict:                                      ; preds = %b28
  %dict_len196 = load i32, ptr %dict_length_ptr, align 4
  %dict_find_keep_going614.not = icmp eq i32 %dict_len196, 0
  br i1 %dict_find_keep_going614.not, label %subscr_after, label %dict_find_body.lr.ph

dict_find_body.lr.ph:                             ; preds = %subscr_dict
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %7
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %7
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  br label %dict_find_body

subscr_list:                                      ; preds = %b28
  %subscr_index = fptoui double %0 to i32
  br label %subscr_after

subscr_after:                                     ; preds = %dict_find_body, %subscr_dict, %subscr_list
  %pyib_list_value_ptrs.sink = phi ptr [ @pyib_list_value_ptrs, %subscr_list ], [ @pyib_dict_values, %subscr_dict ], [ @pyib_dict_values, %dict_find_body ]
  %subscr_index.sink = phi i32 [ %subscr_index, %subscr_list ], [ -1, %subscr_dict ], [ %dict_find_next_result, %dict_find_body ]
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %pyib_list_value_ptrs.sink, i64 0, i64 %7
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %8 = sext i32 %subscr_index.sink to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %8
  %storemerge608 = load double, ptr %list_value_ptr, align 8
  %cmp234 = fcmp ugt double %storemerge608, %2
  br i1 %cmp234, label %common.ret, label %b62

dict_find_body:                                   ; preds = %dict_find_body.lr.ph, %dict_find_body
  %dict_find_next612616 = phi i32 [ 0, %dict_find_body.lr.ph ], [ %dict_find_next, %dict_find_body ]
  %dict_find_next_result613615 = phi i32 [ -1, %dict_find_body.lr.ph ], [ %dict_find_next_result, %dict_find_body ]
  %dict_find_not_found_yet = icmp eq i32 %dict_find_next_result613615, -1
  %9 = sext i32 %dict_find_next612616 to i64
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i64 %9
  %dict_key_value = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i64 %9
  %dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %value_tag_eq = icmp eq i32 %dict_key_tag, %1
  %value_eq = fcmp oeq double %dict_key_value, %0
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %dict_find_should_store = and i1 %dict_find_not_found_yet, %runtime_eq
  %dict_find_next_result = select i1 %dict_find_should_store, i32 %dict_find_next612616, i32 %dict_find_next_result613615
  %dict_find_next = add nuw i32 %dict_find_next612616, 1
  %dict_find_keep_going = icmp ult i32 %dict_find_next, %dict_len196
  br i1 %dict_find_keep_going, label %dict_find_body, label %subscr_after

subscr_dict271:                                   ; preds = %b62
  %dict_load_id277 = fptoui double %5 to i32
  %10 = sext i32 %dict_load_id277 to i64
  %dict_length_ptr279 = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %10
  %dict_len280 = load i32, ptr %dict_length_ptr279, align 4
  %dict_find_keep_going287620.not = icmp eq i32 %dict_len280, 0
  br i1 %dict_find_keep_going287620.not, label %dict_find_after285, label %dict_find_body284.lr.ph

dict_find_body284.lr.ph:                          ; preds = %subscr_dict271
  %dict_key_values_slot291 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %10
  %dict_key_values_base292 = load ptr, ptr %dict_key_values_slot291, align 8
  %dict_key_tags_slot295 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %10
  %dict_key_tags_base296 = load ptr, ptr %dict_key_tags_slot295, align 8
  br label %dict_find_body284

subscr_list272:                                   ; preds = %b62
  %subscr_index315 = fptoui double %0 to i32
  %list_load_id316 = fptoui double %5 to i32
  %11 = sext i32 %list_load_id316 to i64
  %list_value_base_slot317 = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %11
  br label %subscr_after273

subscr_after273:                                  ; preds = %subscr_list272, %dict_find_after285
  %subscr_index315.sink = phi i32 [ %subscr_index315, %subscr_list272 ], [ %dict_find_next_result303619.lcssa, %dict_find_after285 ]
  %list_value_base318.sink.in = phi ptr [ %list_value_base_slot317, %subscr_list272 ], [ %dict_values_slot307, %dict_find_after285 ]
  %list_value_base318.sink = load ptr, ptr %list_value_base318.sink.in, align 8
  %12 = sext i32 %subscr_index315.sink to i64
  %list_value_ptr319 = getelementptr inbounds double, ptr %list_value_base318.sink, i64 %12
  %storemerge610 = load double, ptr %list_value_ptr319, align 8
  %fsub = fsub double %2, %storemerge608
  %call422 = tail call fastcc double @py_fn_best_value(double %fadd, i32 0, double %fsub, double %3, i32 %4, double %5, i32 %6)
  %fadd439 = fadd double %storemerge610, %call422
  %cmp474 = fcmp ogt double %fadd439, %call
  br i1 %cmp474, label %b100, label %common.ret

dict_find_body284:                                ; preds = %dict_find_body284.lr.ph, %dict_find_body284
  %dict_find_next305618622 = phi i32 [ 0, %dict_find_body284.lr.ph ], [ %dict_find_next305, %dict_find_body284 ]
  %dict_find_next_result303619621 = phi i32 [ -1, %dict_find_body284.lr.ph ], [ %dict_find_next_result303, %dict_find_body284 ]
  %dict_find_not_found_yet290 = icmp eq i32 %dict_find_next_result303619621, -1
  %13 = sext i32 %dict_find_next305618622 to i64
  %dict_key_value_ptr293 = getelementptr inbounds double, ptr %dict_key_values_base292, i64 %13
  %dict_key_value294 = load double, ptr %dict_key_value_ptr293, align 8
  %dict_key_tag_ptr297 = getelementptr inbounds i32, ptr %dict_key_tags_base296, i64 %13
  %dict_key_tag298 = load i32, ptr %dict_key_tag_ptr297, align 4
  %value_tag_eq299 = icmp eq i32 %dict_key_tag298, %1
  %value_eq300 = fcmp oeq double %dict_key_value294, %0
  %runtime_eq301 = and i1 %value_eq300, %value_tag_eq299
  %dict_find_should_store302 = and i1 %dict_find_not_found_yet290, %runtime_eq301
  %dict_find_next_result303 = select i1 %dict_find_should_store302, i32 %dict_find_next305618622, i32 %dict_find_next_result303619621
  %dict_find_next305 = add nuw i32 %dict_find_next305618622, 1
  %dict_find_keep_going287 = icmp ult i32 %dict_find_next305, %dict_len280
  br i1 %dict_find_keep_going287, label %dict_find_body284, label %dict_find_after285

dict_find_after285:                               ; preds = %dict_find_body284, %subscr_dict271
  %dict_find_next_result303619.lcssa = phi i32 [ -1, %subscr_dict271 ], [ %dict_find_next_result303, %dict_find_body284 ]
  %dict_values_slot307 = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %10
  br label %subscr_after273
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %list_id.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i.i = add i32 %list_id.i.i, 1
  store i32 %next_list_id.i.i, ptr @pyib_next_list_id, align 4
  %0 = sext i32 %list_id.i.i to i64
  %list_length_ptr.i.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %0
  store i32 0, ptr %list_length_ptr.i.i, align 4
  %list_capacity_ptr.i.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %0
  store i32 8, ptr %list_capacity_ptr.i.i, align 4
  %list_values_alloc.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot.i.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_tag_base_slot.i.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  store ptr %list_values_alloc.i.i, ptr %list_value_base_slot.i.i, align 8
  store ptr %list_tags_alloc.i.i, ptr %list_tag_base_slot.i.i, align 8
  %list_id2.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3.i.i = add i32 %list_id2.i.i, 1
  store i32 %next_list_id3.i.i, ptr @pyib_next_list_id, align 4
  %1 = sext i32 %list_id2.i.i to i64
  %list_length_ptr4.i.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %1
  store i32 0, ptr %list_length_ptr4.i.i, align 4
  %list_capacity_ptr5.i.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %1
  store i32 8, ptr %list_capacity_ptr5.i.i, align 4
  %list_values_alloc6.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc7.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot8.i.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %1
  %list_tag_base_slot9.i.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %1
  store ptr %list_values_alloc6.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %list_tags_alloc7.i.i, ptr %list_tag_base_slot9.i.i, align 8
  %list_len.i.i = load i32, ptr %list_length_ptr4.i.i, align 4
  %list_capacity.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth.not.i.i = icmp ult i32 %list_len.i.i, %list_capacity.i.i
  br i1 %list_needs_growth.not.i.i, label %list_grow_after.i.i, label %list_grow.i.i

list_grow.i.i:                                    ; preds = %entry
  %list_capacity_doubled.i.i = shl i32 %list_capacity.i.i, 1
  %list_required_capacity.i.i = add i32 %list_len.i.i, 1
  %list_new_capacity.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i.i, i32 %list_required_capacity.i.i)
  %list_value_bytes.i.i = shl i32 %list_new_capacity.i.i, 3
  %list_tag_bytes.i.i = shl i32 %list_new_capacity.i.i, 2
  %new_list_values.i.i = tail call ptr @realloc(ptr %list_values_alloc6.i.i, i32 %list_value_bytes.i.i)
  %new_list_tags.i.i = tail call ptr @realloc(ptr %list_tags_alloc7.i.i, i32 %list_tag_bytes.i.i)
  store ptr %new_list_values.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after.i.i

list_grow_after.i.i:                              ; preds = %list_grow.i.i, %entry
  %list_value_base.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %2 = sext i32 %list_len.i.i to i64
  %list_value_ptr.i.i = getelementptr inbounds double, ptr %list_value_base.i.i, i64 %2
  %list_tag_base.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr.i.i = getelementptr inbounds i32, ptr %list_tag_base.i.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr.i.i, align 8
  store i32 0, ptr %list_tag_ptr.i.i, align 4
  %list_len_inc.i.i = add i32 %list_len.i.i, 1
  store i32 %list_len_inc.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity21.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth22.not.i.i = icmp ult i32 %list_len_inc.i.i, %list_capacity21.i.i
  br i1 %list_needs_growth22.not.i.i, label %list_grow_after24.i.i, label %list_grow23.i.i

list_grow23.i.i:                                  ; preds = %list_grow_after.i.i
  %list_capacity_doubled25.i.i = shl i32 %list_capacity21.i.i, 1
  %list_required_capacity26.i.i = add i32 %list_len.i.i, 2
  %list_new_capacity28.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled25.i.i, i32 %list_required_capacity26.i.i)
  %list_value_bytes29.i.i = shl i32 %list_new_capacity28.i.i, 3
  %list_tag_bytes30.i.i = shl i32 %list_new_capacity28.i.i, 2
  %old_list_values33.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags34.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values35.i.i = tail call ptr @realloc(ptr %old_list_values33.i.i, i32 %list_value_bytes29.i.i)
  %new_list_tags36.i.i = tail call ptr @realloc(ptr %old_list_tags34.i.i, i32 %list_tag_bytes30.i.i)
  store ptr %new_list_values35.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags36.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity28.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after24.i.i

list_grow_after24.i.i:                            ; preds = %list_grow23.i.i, %list_grow_after.i.i
  %list_value_base39.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %3 = sext i32 %list_len_inc.i.i to i64
  %list_value_ptr40.i.i = getelementptr inbounds double, ptr %list_value_base39.i.i, i64 %3
  %list_tag_base42.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr43.i.i = getelementptr inbounds i32, ptr %list_tag_base42.i.i, i64 %3
  store double 5.000000e+00, ptr %list_value_ptr40.i.i, align 8
  store i32 0, ptr %list_tag_ptr43.i.i, align 4
  %list_len_inc44.i.i = add i32 %list_len.i.i, 2
  store i32 %list_len_inc44.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity50.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth51.not.i.i = icmp ult i32 %list_len_inc44.i.i, %list_capacity50.i.i
  br i1 %list_needs_growth51.not.i.i, label %list_grow_after53.i.i, label %list_grow52.i.i

list_grow52.i.i:                                  ; preds = %list_grow_after24.i.i
  %list_capacity_doubled54.i.i = shl i32 %list_capacity50.i.i, 1
  %list_required_capacity55.i.i = add i32 %list_len.i.i, 3
  %list_new_capacity57.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled54.i.i, i32 %list_required_capacity55.i.i)
  %list_value_bytes58.i.i = shl i32 %list_new_capacity57.i.i, 3
  %list_tag_bytes59.i.i = shl i32 %list_new_capacity57.i.i, 2
  %old_list_values62.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags63.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values64.i.i = tail call ptr @realloc(ptr %old_list_values62.i.i, i32 %list_value_bytes58.i.i)
  %new_list_tags65.i.i = tail call ptr @realloc(ptr %old_list_tags63.i.i, i32 %list_tag_bytes59.i.i)
  store ptr %new_list_values64.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags65.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity57.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after53.i.i

list_grow_after53.i.i:                            ; preds = %list_grow52.i.i, %list_grow_after24.i.i
  %list_value_base68.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %4 = sext i32 %list_len_inc44.i.i to i64
  %list_value_ptr69.i.i = getelementptr inbounds double, ptr %list_value_base68.i.i, i64 %4
  %list_tag_base71.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr72.i.i = getelementptr inbounds i32, ptr %list_tag_base71.i.i, i64 %4
  store double 6.000000e+00, ptr %list_value_ptr69.i.i, align 8
  store i32 0, ptr %list_tag_ptr72.i.i, align 4
  %list_len_inc73.i.i = add i32 %list_len.i.i, 3
  store i32 %list_len_inc73.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity79.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth80.not.i.i = icmp ult i32 %list_len_inc73.i.i, %list_capacity79.i.i
  br i1 %list_needs_growth80.not.i.i, label %list_grow_after82.i.i, label %list_grow81.i.i

list_grow81.i.i:                                  ; preds = %list_grow_after53.i.i
  %list_capacity_doubled83.i.i = shl i32 %list_capacity79.i.i, 1
  %list_required_capacity84.i.i = add i32 %list_len.i.i, 4
  %list_new_capacity86.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled83.i.i, i32 %list_required_capacity84.i.i)
  %list_value_bytes87.i.i = shl i32 %list_new_capacity86.i.i, 3
  %list_tag_bytes88.i.i = shl i32 %list_new_capacity86.i.i, 2
  %old_list_values91.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags92.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values93.i.i = tail call ptr @realloc(ptr %old_list_values91.i.i, i32 %list_value_bytes87.i.i)
  %new_list_tags94.i.i = tail call ptr @realloc(ptr %old_list_tags92.i.i, i32 %list_tag_bytes88.i.i)
  store ptr %new_list_values93.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags94.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity86.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after82.i.i

list_grow_after82.i.i:                            ; preds = %list_grow81.i.i, %list_grow_after53.i.i
  %list_value_base97.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %5 = sext i32 %list_len_inc73.i.i to i64
  %list_value_ptr98.i.i = getelementptr inbounds double, ptr %list_value_base97.i.i, i64 %5
  %list_tag_base100.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr101.i.i = getelementptr inbounds i32, ptr %list_tag_base100.i.i, i64 %5
  store double 7.000000e+00, ptr %list_value_ptr98.i.i, align 8
  store i32 0, ptr %list_tag_ptr101.i.i, align 4
  %list_len_inc102.i.i = add i32 %list_len.i.i, 4
  store i32 %list_len_inc102.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity108.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth109.not.i.i = icmp ult i32 %list_len_inc102.i.i, %list_capacity108.i.i
  br i1 %list_needs_growth109.not.i.i, label %list_grow_after111.i.i, label %list_grow110.i.i

list_grow110.i.i:                                 ; preds = %list_grow_after82.i.i
  %list_capacity_doubled112.i.i = shl i32 %list_capacity108.i.i, 1
  %list_required_capacity113.i.i = add i32 %list_len.i.i, 5
  %list_new_capacity115.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled112.i.i, i32 %list_required_capacity113.i.i)
  %list_value_bytes116.i.i = shl i32 %list_new_capacity115.i.i, 3
  %list_tag_bytes117.i.i = shl i32 %list_new_capacity115.i.i, 2
  %old_list_values120.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags121.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values122.i.i = tail call ptr @realloc(ptr %old_list_values120.i.i, i32 %list_value_bytes116.i.i)
  %new_list_tags123.i.i = tail call ptr @realloc(ptr %old_list_tags121.i.i, i32 %list_tag_bytes117.i.i)
  store ptr %new_list_values122.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags123.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity115.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after111.i.i

list_grow_after111.i.i:                           ; preds = %list_grow110.i.i, %list_grow_after82.i.i
  %list_value_base126.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %6 = sext i32 %list_len_inc102.i.i to i64
  %list_value_ptr127.i.i = getelementptr inbounds double, ptr %list_value_base126.i.i, i64 %6
  %list_tag_base129.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr130.i.i = getelementptr inbounds i32, ptr %list_tag_base129.i.i, i64 %6
  store double 3.000000e+00, ptr %list_value_ptr127.i.i, align 8
  store i32 0, ptr %list_tag_ptr130.i.i, align 4
  %list_len_inc131.i.i = add i32 %list_len.i.i, 5
  store i32 %list_len_inc131.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity137.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth138.not.i.i = icmp ult i32 %list_len_inc131.i.i, %list_capacity137.i.i
  br i1 %list_needs_growth138.not.i.i, label %list_grow_after140.i.i, label %list_grow139.i.i

list_grow139.i.i:                                 ; preds = %list_grow_after111.i.i
  %list_capacity_doubled141.i.i = shl i32 %list_capacity137.i.i, 1
  %list_required_capacity142.i.i = add i32 %list_len.i.i, 6
  %list_new_capacity144.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled141.i.i, i32 %list_required_capacity142.i.i)
  %list_value_bytes145.i.i = shl i32 %list_new_capacity144.i.i, 3
  %list_tag_bytes146.i.i = shl i32 %list_new_capacity144.i.i, 2
  %old_list_values149.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags150.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values151.i.i = tail call ptr @realloc(ptr %old_list_values149.i.i, i32 %list_value_bytes145.i.i)
  %new_list_tags152.i.i = tail call ptr @realloc(ptr %old_list_tags150.i.i, i32 %list_tag_bytes146.i.i)
  store ptr %new_list_values151.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags152.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity144.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after140.i.i

list_grow_after140.i.i:                           ; preds = %list_grow139.i.i, %list_grow_after111.i.i
  %list_value_base155.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %7 = sext i32 %list_len_inc131.i.i to i64
  %list_value_ptr156.i.i = getelementptr inbounds double, ptr %list_value_base155.i.i, i64 %7
  %list_tag_base158.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr159.i.i = getelementptr inbounds i32, ptr %list_tag_base158.i.i, i64 %7
  store double 4.000000e+00, ptr %list_value_ptr156.i.i, align 8
  store i32 0, ptr %list_tag_ptr159.i.i, align 4
  %list_len_inc160.i.i = add i32 %list_len.i.i, 6
  store i32 %list_len_inc160.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity166.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth167.not.i.i = icmp ult i32 %list_len_inc160.i.i, %list_capacity166.i.i
  br i1 %list_needs_growth167.not.i.i, label %list_grow_after169.i.i, label %list_grow168.i.i

list_grow168.i.i:                                 ; preds = %list_grow_after140.i.i
  %list_capacity_doubled170.i.i = shl i32 %list_capacity166.i.i, 1
  %list_required_capacity171.i.i = add i32 %list_len.i.i, 7
  %list_new_capacity173.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled170.i.i, i32 %list_required_capacity171.i.i)
  %list_value_bytes174.i.i = shl i32 %list_new_capacity173.i.i, 3
  %list_tag_bytes175.i.i = shl i32 %list_new_capacity173.i.i, 2
  %old_list_values178.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags179.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values180.i.i = tail call ptr @realloc(ptr %old_list_values178.i.i, i32 %list_value_bytes174.i.i)
  %new_list_tags181.i.i = tail call ptr @realloc(ptr %old_list_tags179.i.i, i32 %list_tag_bytes175.i.i)
  store ptr %new_list_values180.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags181.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity173.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after169.i.i

list_grow_after169.i.i:                           ; preds = %list_grow168.i.i, %list_grow_after140.i.i
  %list_value_base184.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %8 = sext i32 %list_len_inc160.i.i to i64
  %list_value_ptr185.i.i = getelementptr inbounds double, ptr %list_value_base184.i.i, i64 %8
  %list_tag_base187.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr188.i.i = getelementptr inbounds i32, ptr %list_tag_base187.i.i, i64 %8
  store double 9.000000e+00, ptr %list_value_ptr185.i.i, align 8
  store i32 0, ptr %list_tag_ptr188.i.i, align 4
  %list_len_inc189.i.i = add i32 %list_len.i.i, 7
  store i32 %list_len_inc189.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity195.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth196.not.i.i = icmp ult i32 %list_len_inc189.i.i, %list_capacity195.i.i
  br i1 %list_needs_growth196.not.i.i, label %list_grow_after198.i.i, label %list_grow197.i.i

list_grow197.i.i:                                 ; preds = %list_grow_after169.i.i
  %list_capacity_doubled199.i.i = shl i32 %list_capacity195.i.i, 1
  %list_required_capacity200.i.i = add i32 %list_len.i.i, 8
  %list_new_capacity202.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled199.i.i, i32 %list_required_capacity200.i.i)
  %list_value_bytes203.i.i = shl i32 %list_new_capacity202.i.i, 3
  %list_tag_bytes204.i.i = shl i32 %list_new_capacity202.i.i, 2
  %old_list_values207.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags208.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values209.i.i = tail call ptr @realloc(ptr %old_list_values207.i.i, i32 %list_value_bytes203.i.i)
  %new_list_tags210.i.i = tail call ptr @realloc(ptr %old_list_tags208.i.i, i32 %list_tag_bytes204.i.i)
  store ptr %new_list_values209.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags210.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity202.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after198.i.i

list_grow_after198.i.i:                           ; preds = %list_grow197.i.i, %list_grow_after169.i.i
  %list_value_base213.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %9 = sext i32 %list_len_inc189.i.i to i64
  %list_value_ptr214.i.i = getelementptr inbounds double, ptr %list_value_base213.i.i, i64 %9
  %list_tag_base216.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr217.i.i = getelementptr inbounds i32, ptr %list_tag_base216.i.i, i64 %9
  store double 5.000000e+00, ptr %list_value_ptr214.i.i, align 8
  store i32 0, ptr %list_tag_ptr217.i.i, align 4
  %list_len_inc218.i.i = add i32 %list_len.i.i, 8
  store i32 %list_len_inc218.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity224.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth225.not.i.i = icmp ult i32 %list_len_inc218.i.i, %list_capacity224.i.i
  br i1 %list_needs_growth225.not.i.i, label %list_grow_after227.i.i, label %list_grow226.i.i

list_grow226.i.i:                                 ; preds = %list_grow_after198.i.i
  %list_capacity_doubled228.i.i = shl i32 %list_capacity224.i.i, 1
  %list_required_capacity229.i.i = add i32 %list_len.i.i, 9
  %list_new_capacity231.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled228.i.i, i32 %list_required_capacity229.i.i)
  %list_value_bytes232.i.i = shl i32 %list_new_capacity231.i.i, 3
  %list_tag_bytes233.i.i = shl i32 %list_new_capacity231.i.i, 2
  %old_list_values236.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags237.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values238.i.i = tail call ptr @realloc(ptr %old_list_values236.i.i, i32 %list_value_bytes232.i.i)
  %new_list_tags239.i.i = tail call ptr @realloc(ptr %old_list_tags237.i.i, i32 %list_tag_bytes233.i.i)
  store ptr %new_list_values238.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags239.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity231.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after227.i.i

list_grow_after227.i.i:                           ; preds = %list_grow226.i.i, %list_grow_after198.i.i
  %list_value_base242.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %10 = sext i32 %list_len_inc218.i.i to i64
  %list_value_ptr243.i.i = getelementptr inbounds double, ptr %list_value_base242.i.i, i64 %10
  %list_tag_base245.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr246.i.i = getelementptr inbounds i32, ptr %list_tag_base245.i.i, i64 %10
  store double 2.000000e+00, ptr %list_value_ptr243.i.i, align 8
  store i32 0, ptr %list_tag_ptr246.i.i, align 4
  %list_len_inc247.i.i = add i32 %list_len.i.i, 9
  store i32 %list_len_inc247.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity253.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth254.not.i.i = icmp ult i32 %list_len_inc247.i.i, %list_capacity253.i.i
  br i1 %list_needs_growth254.not.i.i, label %list_grow_after256.i.i, label %list_grow255.i.i

list_grow255.i.i:                                 ; preds = %list_grow_after227.i.i
  %list_capacity_doubled257.i.i = shl i32 %list_capacity253.i.i, 1
  %list_required_capacity258.i.i = add i32 %list_len.i.i, 10
  %list_new_capacity260.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled257.i.i, i32 %list_required_capacity258.i.i)
  %list_value_bytes261.i.i = shl i32 %list_new_capacity260.i.i, 3
  %list_tag_bytes262.i.i = shl i32 %list_new_capacity260.i.i, 2
  %old_list_values265.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags266.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values267.i.i = tail call ptr @realloc(ptr %old_list_values265.i.i, i32 %list_value_bytes261.i.i)
  %new_list_tags268.i.i = tail call ptr @realloc(ptr %old_list_tags266.i.i, i32 %list_tag_bytes262.i.i)
  store ptr %new_list_values267.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags268.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity260.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after256.i.i

list_grow_after256.i.i:                           ; preds = %list_grow255.i.i, %list_grow_after227.i.i
  %list_value_base271.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %11 = sext i32 %list_len_inc247.i.i to i64
  %list_value_ptr272.i.i = getelementptr inbounds double, ptr %list_value_base271.i.i, i64 %11
  %list_tag_base274.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr275.i.i = getelementptr inbounds i32, ptr %list_tag_base274.i.i, i64 %11
  store double 1.000000e+00, ptr %list_value_ptr272.i.i, align 8
  store i32 0, ptr %list_tag_ptr275.i.i, align 4
  %list_len_inc276.i.i = add i32 %list_len.i.i, 10
  store i32 %list_len_inc276.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity282.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth283.not.i.i = icmp ult i32 %list_len_inc276.i.i, %list_capacity282.i.i
  br i1 %list_needs_growth283.not.i.i, label %list_grow_after285.i.i, label %list_grow284.i.i

list_grow284.i.i:                                 ; preds = %list_grow_after256.i.i
  %list_capacity_doubled286.i.i = shl i32 %list_capacity282.i.i, 1
  %list_required_capacity287.i.i = add i32 %list_len.i.i, 11
  %list_new_capacity289.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled286.i.i, i32 %list_required_capacity287.i.i)
  %list_value_bytes290.i.i = shl i32 %list_new_capacity289.i.i, 3
  %list_tag_bytes291.i.i = shl i32 %list_new_capacity289.i.i, 2
  %old_list_values294.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags295.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values296.i.i = tail call ptr @realloc(ptr %old_list_values294.i.i, i32 %list_value_bytes290.i.i)
  %new_list_tags297.i.i = tail call ptr @realloc(ptr %old_list_tags295.i.i, i32 %list_tag_bytes291.i.i)
  store ptr %new_list_values296.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags297.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity289.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after285.i.i

list_grow_after285.i.i:                           ; preds = %list_grow284.i.i, %list_grow_after256.i.i
  %list_value_base300.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %12 = sext i32 %list_len_inc276.i.i to i64
  %list_value_ptr301.i.i = getelementptr inbounds double, ptr %list_value_base300.i.i, i64 %12
  %list_tag_base303.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr304.i.i = getelementptr inbounds i32, ptr %list_tag_base303.i.i, i64 %12
  store double 6.000000e+00, ptr %list_value_ptr301.i.i, align 8
  store i32 0, ptr %list_tag_ptr304.i.i, align 4
  %list_len_inc305.i.i = add i32 %list_len.i.i, 11
  store i32 %list_len_inc305.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity311.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth312.not.i.i = icmp ult i32 %list_len_inc305.i.i, %list_capacity311.i.i
  br i1 %list_needs_growth312.not.i.i, label %list_grow_after314.i.i, label %list_grow313.i.i

list_grow313.i.i:                                 ; preds = %list_grow_after285.i.i
  %list_capacity_doubled315.i.i = shl i32 %list_capacity311.i.i, 1
  %list_required_capacity316.i.i = add i32 %list_len.i.i, 12
  %list_new_capacity318.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled315.i.i, i32 %list_required_capacity316.i.i)
  %list_value_bytes319.i.i = shl i32 %list_new_capacity318.i.i, 3
  %list_tag_bytes320.i.i = shl i32 %list_new_capacity318.i.i, 2
  %old_list_values323.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags324.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values325.i.i = tail call ptr @realloc(ptr %old_list_values323.i.i, i32 %list_value_bytes319.i.i)
  %new_list_tags326.i.i = tail call ptr @realloc(ptr %old_list_tags324.i.i, i32 %list_tag_bytes320.i.i)
  store ptr %new_list_values325.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags326.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity318.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after314.i.i

list_grow_after314.i.i:                           ; preds = %list_grow313.i.i, %list_grow_after285.i.i
  %list_value_base329.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %13 = sext i32 %list_len_inc305.i.i to i64
  %list_value_ptr330.i.i = getelementptr inbounds double, ptr %list_value_base329.i.i, i64 %13
  %list_tag_base332.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr333.i.i = getelementptr inbounds i32, ptr %list_tag_base332.i.i, i64 %13
  store double 8.000000e+00, ptr %list_value_ptr330.i.i, align 8
  store i32 0, ptr %list_tag_ptr333.i.i, align 4
  %list_len_inc334.i.i = add i32 %list_len.i.i, 12
  store i32 %list_len_inc334.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity340.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth341.not.i.i = icmp ult i32 %list_len_inc334.i.i, %list_capacity340.i.i
  br i1 %list_needs_growth341.not.i.i, label %list_grow_after343.i.i, label %list_grow342.i.i

list_grow342.i.i:                                 ; preds = %list_grow_after314.i.i
  %list_capacity_doubled344.i.i = shl i32 %list_capacity340.i.i, 1
  %list_required_capacity345.i.i = add i32 %list_len.i.i, 13
  %list_new_capacity347.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled344.i.i, i32 %list_required_capacity345.i.i)
  %list_value_bytes348.i.i = shl i32 %list_new_capacity347.i.i, 3
  %list_tag_bytes349.i.i = shl i32 %list_new_capacity347.i.i, 2
  %old_list_values352.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags353.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values354.i.i = tail call ptr @realloc(ptr %old_list_values352.i.i, i32 %list_value_bytes348.i.i)
  %new_list_tags355.i.i = tail call ptr @realloc(ptr %old_list_tags353.i.i, i32 %list_tag_bytes349.i.i)
  store ptr %new_list_values354.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags355.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity347.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after343.i.i

list_grow_after343.i.i:                           ; preds = %list_grow342.i.i, %list_grow_after314.i.i
  %list_value_base358.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %14 = sext i32 %list_len_inc334.i.i to i64
  %list_value_ptr359.i.i = getelementptr inbounds double, ptr %list_value_base358.i.i, i64 %14
  %list_tag_base361.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr362.i.i = getelementptr inbounds i32, ptr %list_tag_base361.i.i, i64 %14
  store double 7.000000e+00, ptr %list_value_ptr359.i.i, align 8
  store i32 0, ptr %list_tag_ptr362.i.i, align 4
  %list_len_inc363.i.i = add i32 %list_len.i.i, 13
  store i32 %list_len_inc363.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity369.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth370.not.i.i = icmp ult i32 %list_len_inc363.i.i, %list_capacity369.i.i
  br i1 %list_needs_growth370.not.i.i, label %list_grow_after372.i.i, label %list_grow371.i.i

list_grow371.i.i:                                 ; preds = %list_grow_after343.i.i
  %list_capacity_doubled373.i.i = shl i32 %list_capacity369.i.i, 1
  %list_required_capacity374.i.i = add i32 %list_len.i.i, 14
  %list_new_capacity376.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled373.i.i, i32 %list_required_capacity374.i.i)
  %list_value_bytes377.i.i = shl i32 %list_new_capacity376.i.i, 3
  %list_tag_bytes378.i.i = shl i32 %list_new_capacity376.i.i, 2
  %old_list_values381.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags382.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values383.i.i = tail call ptr @realloc(ptr %old_list_values381.i.i, i32 %list_value_bytes377.i.i)
  %new_list_tags384.i.i = tail call ptr @realloc(ptr %old_list_tags382.i.i, i32 %list_tag_bytes378.i.i)
  store ptr %new_list_values383.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags384.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity376.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after372.i.i

list_grow_after372.i.i:                           ; preds = %list_grow371.i.i, %list_grow_after343.i.i
  %list_value_base387.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %15 = sext i32 %list_len_inc363.i.i to i64
  %list_value_ptr388.i.i = getelementptr inbounds double, ptr %list_value_base387.i.i, i64 %15
  %list_tag_base390.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr391.i.i = getelementptr inbounds i32, ptr %list_tag_base390.i.i, i64 %15
  store double 3.000000e+00, ptr %list_value_ptr388.i.i, align 8
  store i32 0, ptr %list_tag_ptr391.i.i, align 4
  %list_len_inc392.i.i = add i32 %list_len.i.i, 14
  store i32 %list_len_inc392.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity398.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth399.not.i.i = icmp ult i32 %list_len_inc392.i.i, %list_capacity398.i.i
  br i1 %list_needs_growth399.not.i.i, label %list_grow_after401.i.i, label %list_grow400.i.i

list_grow400.i.i:                                 ; preds = %list_grow_after372.i.i
  %list_capacity_doubled402.i.i = shl i32 %list_capacity398.i.i, 1
  %list_required_capacity403.i.i = add i32 %list_len.i.i, 15
  %list_new_capacity405.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled402.i.i, i32 %list_required_capacity403.i.i)
  %list_value_bytes406.i.i = shl i32 %list_new_capacity405.i.i, 3
  %list_tag_bytes407.i.i = shl i32 %list_new_capacity405.i.i, 2
  %old_list_values410.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags411.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values412.i.i = tail call ptr @realloc(ptr %old_list_values410.i.i, i32 %list_value_bytes406.i.i)
  %new_list_tags413.i.i = tail call ptr @realloc(ptr %old_list_tags411.i.i, i32 %list_tag_bytes407.i.i)
  store ptr %new_list_values412.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags413.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity405.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after401.i.i

list_grow_after401.i.i:                           ; preds = %list_grow400.i.i, %list_grow_after372.i.i
  %list_value_base416.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %16 = sext i32 %list_len_inc392.i.i to i64
  %list_value_ptr417.i.i = getelementptr inbounds double, ptr %list_value_base416.i.i, i64 %16
  %list_tag_base419.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr420.i.i = getelementptr inbounds i32, ptr %list_tag_base419.i.i, i64 %16
  store double 4.000000e+00, ptr %list_value_ptr417.i.i, align 8
  store i32 0, ptr %list_tag_ptr420.i.i, align 4
  %list_len_inc421.i.i = add i32 %list_len.i.i, 15
  store i32 %list_len_inc421.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity427.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth428.not.i.i = icmp ult i32 %list_len_inc421.i.i, %list_capacity427.i.i
  br i1 %list_needs_growth428.not.i.i, label %list_grow_after430.i.i, label %list_grow429.i.i

list_grow429.i.i:                                 ; preds = %list_grow_after401.i.i
  %list_capacity_doubled431.i.i = shl i32 %list_capacity427.i.i, 1
  %list_required_capacity432.i.i = add i32 %list_len.i.i, 16
  %list_new_capacity434.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled431.i.i, i32 %list_required_capacity432.i.i)
  %list_value_bytes435.i.i = shl i32 %list_new_capacity434.i.i, 3
  %list_tag_bytes436.i.i = shl i32 %list_new_capacity434.i.i, 2
  %old_list_values439.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags440.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values441.i.i = tail call ptr @realloc(ptr %old_list_values439.i.i, i32 %list_value_bytes435.i.i)
  %new_list_tags442.i.i = tail call ptr @realloc(ptr %old_list_tags440.i.i, i32 %list_tag_bytes436.i.i)
  store ptr %new_list_values441.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags442.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity434.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after430.i.i

list_grow_after430.i.i:                           ; preds = %list_grow429.i.i, %list_grow_after401.i.i
  %list_value_base445.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %17 = sext i32 %list_len_inc421.i.i to i64
  %list_value_ptr446.i.i = getelementptr inbounds double, ptr %list_value_base445.i.i, i64 %17
  %list_tag_base448.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr449.i.i = getelementptr inbounds i32, ptr %list_tag_base448.i.i, i64 %17
  store double 5.000000e+00, ptr %list_value_ptr446.i.i, align 8
  store i32 0, ptr %list_tag_ptr449.i.i, align 4
  %list_len_inc450.i.i = add i32 %list_len.i.i, 16
  store i32 %list_len_inc450.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity456.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth457.not.i.i = icmp ult i32 %list_len_inc450.i.i, %list_capacity456.i.i
  br i1 %list_needs_growth457.not.i.i, label %list_grow_after459.i.i, label %list_grow458.i.i

list_grow458.i.i:                                 ; preds = %list_grow_after430.i.i
  %list_capacity_doubled460.i.i = shl i32 %list_capacity456.i.i, 1
  %list_required_capacity461.i.i = add i32 %list_len.i.i, 17
  %list_new_capacity463.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled460.i.i, i32 %list_required_capacity461.i.i)
  %list_value_bytes464.i.i = shl i32 %list_new_capacity463.i.i, 3
  %list_tag_bytes465.i.i = shl i32 %list_new_capacity463.i.i, 2
  %old_list_values468.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags469.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values470.i.i = tail call ptr @realloc(ptr %old_list_values468.i.i, i32 %list_value_bytes464.i.i)
  %new_list_tags471.i.i = tail call ptr @realloc(ptr %old_list_tags469.i.i, i32 %list_tag_bytes465.i.i)
  store ptr %new_list_values470.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags471.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity463.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after459.i.i

list_grow_after459.i.i:                           ; preds = %list_grow458.i.i, %list_grow_after430.i.i
  %list_value_base474.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %18 = sext i32 %list_len_inc450.i.i to i64
  %list_value_ptr475.i.i = getelementptr inbounds double, ptr %list_value_base474.i.i, i64 %18
  %list_tag_base477.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr478.i.i = getelementptr inbounds i32, ptr %list_tag_base477.i.i, i64 %18
  store double 2.000000e+00, ptr %list_value_ptr475.i.i, align 8
  store i32 0, ptr %list_tag_ptr478.i.i, align 4
  %list_len_inc479.i.i = add i32 %list_len.i.i, 17
  store i32 %list_len_inc479.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity485.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth486.not.i.i = icmp ult i32 %list_len_inc479.i.i, %list_capacity485.i.i
  br i1 %list_needs_growth486.not.i.i, label %list_grow_after488.i.i, label %list_grow487.i.i

list_grow487.i.i:                                 ; preds = %list_grow_after459.i.i
  %list_capacity_doubled489.i.i = shl i32 %list_capacity485.i.i, 1
  %list_required_capacity490.i.i = add i32 %list_len.i.i, 18
  %list_new_capacity492.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled489.i.i, i32 %list_required_capacity490.i.i)
  %list_value_bytes493.i.i = shl i32 %list_new_capacity492.i.i, 3
  %list_tag_bytes494.i.i = shl i32 %list_new_capacity492.i.i, 2
  %old_list_values497.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags498.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values499.i.i = tail call ptr @realloc(ptr %old_list_values497.i.i, i32 %list_value_bytes493.i.i)
  %new_list_tags500.i.i = tail call ptr @realloc(ptr %old_list_tags498.i.i, i32 %list_tag_bytes494.i.i)
  store ptr %new_list_values499.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags500.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity492.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after488.i.i

list_grow_after488.i.i:                           ; preds = %list_grow487.i.i, %list_grow_after459.i.i
  %list_value_base503.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %19 = sext i32 %list_len_inc479.i.i to i64
  %list_value_ptr504.i.i = getelementptr inbounds double, ptr %list_value_base503.i.i, i64 %19
  %list_tag_base506.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr507.i.i = getelementptr inbounds i32, ptr %list_tag_base506.i.i, i64 %19
  store double 9.000000e+00, ptr %list_value_ptr504.i.i, align 8
  store i32 0, ptr %list_tag_ptr507.i.i, align 4
  %list_len_inc508.i.i = add i32 %list_len.i.i, 18
  store i32 %list_len_inc508.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity514.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth515.not.i.i = icmp ult i32 %list_len_inc508.i.i, %list_capacity514.i.i
  br i1 %list_needs_growth515.not.i.i, label %list_grow_after517.i.i, label %list_grow516.i.i

list_grow516.i.i:                                 ; preds = %list_grow_after488.i.i
  %list_capacity_doubled518.i.i = shl i32 %list_capacity514.i.i, 1
  %list_required_capacity519.i.i = add i32 %list_len.i.i, 19
  %list_new_capacity521.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled518.i.i, i32 %list_required_capacity519.i.i)
  %list_value_bytes522.i.i = shl i32 %list_new_capacity521.i.i, 3
  %list_tag_bytes523.i.i = shl i32 %list_new_capacity521.i.i, 2
  %old_list_values526.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags527.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values528.i.i = tail call ptr @realloc(ptr %old_list_values526.i.i, i32 %list_value_bytes522.i.i)
  %new_list_tags529.i.i = tail call ptr @realloc(ptr %old_list_tags527.i.i, i32 %list_tag_bytes523.i.i)
  store ptr %new_list_values528.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags529.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity521.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after517.i.i

list_grow_after517.i.i:                           ; preds = %list_grow516.i.i, %list_grow_after488.i.i
  %list_value_base532.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %20 = sext i32 %list_len_inc508.i.i to i64
  %list_value_ptr533.i.i = getelementptr inbounds double, ptr %list_value_base532.i.i, i64 %20
  %list_tag_base535.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr536.i.i = getelementptr inbounds i32, ptr %list_tag_base535.i.i, i64 %20
  store double 6.000000e+00, ptr %list_value_ptr533.i.i, align 8
  store i32 0, ptr %list_tag_ptr536.i.i, align 4
  %list_len_inc537.i.i = add i32 %list_len.i.i, 19
  store i32 %list_len_inc537.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_capacity543.i.i = load i32, ptr %list_capacity_ptr5.i.i, align 4
  %list_needs_growth544.not.i.i = icmp ult i32 %list_len_inc537.i.i, %list_capacity543.i.i
  br i1 %list_needs_growth544.not.i.i, label %list_grow_after546.i.i, label %list_grow545.i.i

list_grow545.i.i:                                 ; preds = %list_grow_after517.i.i
  %list_capacity_doubled547.i.i = shl i32 %list_capacity543.i.i, 1
  %list_required_capacity548.i.i = add i32 %list_len.i.i, 20
  %list_new_capacity550.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled547.i.i, i32 %list_required_capacity548.i.i)
  %list_value_bytes551.i.i = shl i32 %list_new_capacity550.i.i, 3
  %list_tag_bytes552.i.i = shl i32 %list_new_capacity550.i.i, 2
  %old_list_values555.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %old_list_tags556.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %new_list_values557.i.i = tail call ptr @realloc(ptr %old_list_values555.i.i, i32 %list_value_bytes551.i.i)
  %new_list_tags558.i.i = tail call ptr @realloc(ptr %old_list_tags556.i.i, i32 %list_tag_bytes552.i.i)
  store ptr %new_list_values557.i.i, ptr %list_value_base_slot8.i.i, align 8
  store ptr %new_list_tags558.i.i, ptr %list_tag_base_slot9.i.i, align 8
  store i32 %list_new_capacity550.i.i, ptr %list_capacity_ptr5.i.i, align 4
  br label %list_grow_after546.i.i

list_grow_after546.i.i:                           ; preds = %list_grow545.i.i, %list_grow_after517.i.i
  %list_value_base561.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %21 = sext i32 %list_len_inc537.i.i to i64
  %list_value_ptr562.i.i = getelementptr inbounds double, ptr %list_value_base561.i.i, i64 %21
  %list_tag_base564.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr565.i.i = getelementptr inbounds i32, ptr %list_tag_base564.i.i, i64 %21
  store double 4.000000e+00, ptr %list_value_ptr562.i.i, align 8
  store i32 0, ptr %list_tag_ptr565.i.i, align 4
  %list_len_inc566.i.i = add i32 %list_len.i.i, 20
  store i32 %list_len_inc566.i.i, ptr %list_length_ptr4.i.i, align 4
  %list_extend_keep_going1436.not.i.i = icmp eq i32 %list_len_inc566.i.i, 0
  br i1 %list_extend_keep_going1436.not.i.i, label %list_extend_after.i.i, label %list_extend_body.i.i

list_extend_body.i.i:                             ; preds = %list_grow_after546.i.i, %list_grow_after595.i.i
  %storemerge1437.i.i = phi i32 [ %list_extend_next.i.i, %list_grow_after595.i.i ], [ 0, %list_grow_after546.i.i ]
  %list_value_base582.i.i = load ptr, ptr %list_value_base_slot8.i.i, align 8
  %22 = sext i32 %storemerge1437.i.i to i64
  %list_value_ptr583.i.i = getelementptr inbounds double, ptr %list_value_base582.i.i, i64 %22
  %list_tag_base585.i.i = load ptr, ptr %list_tag_base_slot9.i.i, align 8
  %list_tag_ptr586.i.i = getelementptr inbounds i32, ptr %list_tag_base585.i.i, i64 %22
  %list_value.i.i = load double, ptr %list_value_ptr583.i.i, align 8
  %list_tag.i.i = load i32, ptr %list_tag_ptr586.i.i, align 4
  %list_len589.i.i = load i32, ptr %list_length_ptr.i.i, align 4
  %list_capacity592.i.i = load i32, ptr %list_capacity_ptr.i.i, align 4
  %list_needs_growth593.not.i.i = icmp ult i32 %list_len589.i.i, %list_capacity592.i.i
  br i1 %list_needs_growth593.not.i.i, label %list_grow_after595.i.i, label %list_grow594.i.i

list_extend_after.i.i:                            ; preds = %list_grow_after595.i.i, %list_grow_after546.i.i
  %list_id626.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id627.i.i = add i32 %list_id626.i.i, 1
  store i32 %next_list_id627.i.i, ptr @pyib_next_list_id, align 4
  %23 = sext i32 %list_id626.i.i to i64
  %list_length_ptr628.i.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %23
  store i32 0, ptr %list_length_ptr628.i.i, align 4
  %list_capacity_ptr629.i.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %23
  store i32 8, ptr %list_capacity_ptr629.i.i, align 4
  %list_values_alloc630.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc631.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot632.i.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %23
  %list_tag_base_slot633.i.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %23
  store ptr %list_values_alloc630.i.i, ptr %list_value_base_slot632.i.i, align 8
  store ptr %list_tags_alloc631.i.i, ptr %list_tag_base_slot633.i.i, align 8
  %list_id639.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id640.i.i = add i32 %list_id639.i.i, 1
  store i32 %next_list_id640.i.i, ptr @pyib_next_list_id, align 4
  %24 = sext i32 %list_id639.i.i to i64
  %list_length_ptr641.i.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %24
  store i32 0, ptr %list_length_ptr641.i.i, align 4
  %list_capacity_ptr642.i.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %24
  store i32 8, ptr %list_capacity_ptr642.i.i, align 4
  %list_values_alloc643.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc644.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot645.i.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %24
  %list_tag_base_slot646.i.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %24
  store ptr %list_values_alloc643.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %list_tags_alloc644.i.i, ptr %list_tag_base_slot646.i.i, align 8
  %list_len650.i.i = load i32, ptr %list_length_ptr641.i.i, align 4
  %list_capacity653.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth654.not.i.i = icmp ult i32 %list_len650.i.i, %list_capacity653.i.i
  br i1 %list_needs_growth654.not.i.i, label %list_grow_after656.i.i, label %list_grow655.i.i

list_grow594.i.i:                                 ; preds = %list_extend_body.i.i
  %list_capacity_doubled596.i.i = shl i32 %list_capacity592.i.i, 1
  %list_required_capacity597.i.i = add i32 %list_len589.i.i, 1
  %list_new_capacity599.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled596.i.i, i32 %list_required_capacity597.i.i)
  %list_value_bytes600.i.i = shl i32 %list_new_capacity599.i.i, 3
  %list_tag_bytes601.i.i = shl i32 %list_new_capacity599.i.i, 2
  %old_list_values604.i.i = load ptr, ptr %list_value_base_slot.i.i, align 8
  %old_list_tags605.i.i = load ptr, ptr %list_tag_base_slot.i.i, align 8
  %new_list_values606.i.i = tail call ptr @realloc(ptr %old_list_values604.i.i, i32 %list_value_bytes600.i.i)
  %new_list_tags607.i.i = tail call ptr @realloc(ptr %old_list_tags605.i.i, i32 %list_tag_bytes601.i.i)
  store ptr %new_list_values606.i.i, ptr %list_value_base_slot.i.i, align 8
  store ptr %new_list_tags607.i.i, ptr %list_tag_base_slot.i.i, align 8
  store i32 %list_new_capacity599.i.i, ptr %list_capacity_ptr.i.i, align 4
  br label %list_grow_after595.i.i

list_grow_after595.i.i:                           ; preds = %list_grow594.i.i, %list_extend_body.i.i
  %list_value_base610.i.i = load ptr, ptr %list_value_base_slot.i.i, align 8
  %25 = sext i32 %list_len589.i.i to i64
  %list_value_ptr611.i.i = getelementptr inbounds double, ptr %list_value_base610.i.i, i64 %25
  %list_tag_base613.i.i = load ptr, ptr %list_tag_base_slot.i.i, align 8
  %list_tag_ptr614.i.i = getelementptr inbounds i32, ptr %list_tag_base613.i.i, i64 %25
  store double %list_value.i.i, ptr %list_value_ptr611.i.i, align 8
  store i32 %list_tag.i.i, ptr %list_tag_ptr614.i.i, align 4
  %list_len_inc615.i.i = add i32 %list_len589.i.i, 1
  store i32 %list_len_inc615.i.i, ptr %list_length_ptr.i.i, align 4
  %list_extend_next.i.i = add nuw i32 %storemerge1437.i.i, 1
  %list_extend_keep_going.i.i = icmp ult i32 %list_extend_next.i.i, %list_len_inc566.i.i
  br i1 %list_extend_keep_going.i.i, label %list_extend_body.i.i, label %list_extend_after.i.i

list_grow655.i.i:                                 ; preds = %list_extend_after.i.i
  %list_capacity_doubled657.i.i = shl i32 %list_capacity653.i.i, 1
  %list_required_capacity658.i.i = add i32 %list_len650.i.i, 1
  %list_new_capacity660.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled657.i.i, i32 %list_required_capacity658.i.i)
  %list_value_bytes661.i.i = shl i32 %list_new_capacity660.i.i, 3
  %list_tag_bytes662.i.i = shl i32 %list_new_capacity660.i.i, 2
  %new_list_values667.i.i = tail call ptr @realloc(ptr %list_values_alloc643.i.i, i32 %list_value_bytes661.i.i)
  %new_list_tags668.i.i = tail call ptr @realloc(ptr %list_tags_alloc644.i.i, i32 %list_tag_bytes662.i.i)
  store ptr %new_list_values667.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags668.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity660.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after656.i.i

list_grow_after656.i.i:                           ; preds = %list_grow655.i.i, %list_extend_after.i.i
  %list_value_base671.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %26 = sext i32 %list_len650.i.i to i64
  %list_value_ptr672.i.i = getelementptr inbounds double, ptr %list_value_base671.i.i, i64 %26
  %list_tag_base674.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr675.i.i = getelementptr inbounds i32, ptr %list_tag_base674.i.i, i64 %26
  store double 6.000000e+00, ptr %list_value_ptr672.i.i, align 8
  store i32 0, ptr %list_tag_ptr675.i.i, align 4
  %list_len_inc676.i.i = add i32 %list_len650.i.i, 1
  store i32 %list_len_inc676.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity682.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth683.not.i.i = icmp ult i32 %list_len_inc676.i.i, %list_capacity682.i.i
  br i1 %list_needs_growth683.not.i.i, label %list_grow_after685.i.i, label %list_grow684.i.i

list_grow684.i.i:                                 ; preds = %list_grow_after656.i.i
  %list_capacity_doubled686.i.i = shl i32 %list_capacity682.i.i, 1
  %list_required_capacity687.i.i = add i32 %list_len650.i.i, 2
  %list_new_capacity689.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled686.i.i, i32 %list_required_capacity687.i.i)
  %list_value_bytes690.i.i = shl i32 %list_new_capacity689.i.i, 3
  %list_tag_bytes691.i.i = shl i32 %list_new_capacity689.i.i, 2
  %old_list_values694.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags695.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values696.i.i = tail call ptr @realloc(ptr %old_list_values694.i.i, i32 %list_value_bytes690.i.i)
  %new_list_tags697.i.i = tail call ptr @realloc(ptr %old_list_tags695.i.i, i32 %list_tag_bytes691.i.i)
  store ptr %new_list_values696.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags697.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity689.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after685.i.i

list_grow_after685.i.i:                           ; preds = %list_grow684.i.i, %list_grow_after656.i.i
  %list_value_base700.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %27 = sext i32 %list_len_inc676.i.i to i64
  %list_value_ptr701.i.i = getelementptr inbounds double, ptr %list_value_base700.i.i, i64 %27
  %list_tag_base703.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr704.i.i = getelementptr inbounds i32, ptr %list_tag_base703.i.i, i64 %27
  store double 1.000000e+01, ptr %list_value_ptr701.i.i, align 8
  store i32 0, ptr %list_tag_ptr704.i.i, align 4
  %list_len_inc705.i.i = add i32 %list_len650.i.i, 2
  store i32 %list_len_inc705.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity711.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth712.not.i.i = icmp ult i32 %list_len_inc705.i.i, %list_capacity711.i.i
  br i1 %list_needs_growth712.not.i.i, label %list_grow_after714.i.i, label %list_grow713.i.i

list_grow713.i.i:                                 ; preds = %list_grow_after685.i.i
  %list_capacity_doubled715.i.i = shl i32 %list_capacity711.i.i, 1
  %list_required_capacity716.i.i = add i32 %list_len650.i.i, 3
  %list_new_capacity718.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled715.i.i, i32 %list_required_capacity716.i.i)
  %list_value_bytes719.i.i = shl i32 %list_new_capacity718.i.i, 3
  %list_tag_bytes720.i.i = shl i32 %list_new_capacity718.i.i, 2
  %old_list_values723.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags724.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values725.i.i = tail call ptr @realloc(ptr %old_list_values723.i.i, i32 %list_value_bytes719.i.i)
  %new_list_tags726.i.i = tail call ptr @realloc(ptr %old_list_tags724.i.i, i32 %list_tag_bytes720.i.i)
  store ptr %new_list_values725.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags726.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity718.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after714.i.i

list_grow_after714.i.i:                           ; preds = %list_grow713.i.i, %list_grow_after685.i.i
  %list_value_base729.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %28 = sext i32 %list_len_inc705.i.i to i64
  %list_value_ptr730.i.i = getelementptr inbounds double, ptr %list_value_base729.i.i, i64 %28
  %list_tag_base732.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr733.i.i = getelementptr inbounds i32, ptr %list_tag_base732.i.i, i64 %28
  store double 1.200000e+01, ptr %list_value_ptr730.i.i, align 8
  store i32 0, ptr %list_tag_ptr733.i.i, align 4
  %list_len_inc734.i.i = add i32 %list_len650.i.i, 3
  store i32 %list_len_inc734.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity740.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth741.not.i.i = icmp ult i32 %list_len_inc734.i.i, %list_capacity740.i.i
  br i1 %list_needs_growth741.not.i.i, label %list_grow_after743.i.i, label %list_grow742.i.i

list_grow742.i.i:                                 ; preds = %list_grow_after714.i.i
  %list_capacity_doubled744.i.i = shl i32 %list_capacity740.i.i, 1
  %list_required_capacity745.i.i = add i32 %list_len650.i.i, 4
  %list_new_capacity747.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled744.i.i, i32 %list_required_capacity745.i.i)
  %list_value_bytes748.i.i = shl i32 %list_new_capacity747.i.i, 3
  %list_tag_bytes749.i.i = shl i32 %list_new_capacity747.i.i, 2
  %old_list_values752.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags753.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values754.i.i = tail call ptr @realloc(ptr %old_list_values752.i.i, i32 %list_value_bytes748.i.i)
  %new_list_tags755.i.i = tail call ptr @realloc(ptr %old_list_tags753.i.i, i32 %list_tag_bytes749.i.i)
  store ptr %new_list_values754.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags755.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity747.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after743.i.i

list_grow_after743.i.i:                           ; preds = %list_grow742.i.i, %list_grow_after714.i.i
  %list_value_base758.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %29 = sext i32 %list_len_inc734.i.i to i64
  %list_value_ptr759.i.i = getelementptr inbounds double, ptr %list_value_base758.i.i, i64 %29
  %list_tag_base761.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr762.i.i = getelementptr inbounds i32, ptr %list_tag_base761.i.i, i64 %29
  store double 1.300000e+01, ptr %list_value_ptr759.i.i, align 8
  store i32 0, ptr %list_tag_ptr762.i.i, align 4
  %list_len_inc763.i.i = add i32 %list_len650.i.i, 4
  store i32 %list_len_inc763.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity769.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth770.not.i.i = icmp ult i32 %list_len_inc763.i.i, %list_capacity769.i.i
  br i1 %list_needs_growth770.not.i.i, label %list_grow_after772.i.i, label %list_grow771.i.i

list_grow771.i.i:                                 ; preds = %list_grow_after743.i.i
  %list_capacity_doubled773.i.i = shl i32 %list_capacity769.i.i, 1
  %list_required_capacity774.i.i = add i32 %list_len650.i.i, 5
  %list_new_capacity776.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled773.i.i, i32 %list_required_capacity774.i.i)
  %list_value_bytes777.i.i = shl i32 %list_new_capacity776.i.i, 3
  %list_tag_bytes778.i.i = shl i32 %list_new_capacity776.i.i, 2
  %old_list_values781.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags782.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values783.i.i = tail call ptr @realloc(ptr %old_list_values781.i.i, i32 %list_value_bytes777.i.i)
  %new_list_tags784.i.i = tail call ptr @realloc(ptr %old_list_tags782.i.i, i32 %list_tag_bytes778.i.i)
  store ptr %new_list_values783.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags784.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity776.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after772.i.i

list_grow_after772.i.i:                           ; preds = %list_grow771.i.i, %list_grow_after743.i.i
  %list_value_base787.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %30 = sext i32 %list_len_inc763.i.i to i64
  %list_value_ptr788.i.i = getelementptr inbounds double, ptr %list_value_base787.i.i, i64 %30
  %list_tag_base790.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr791.i.i = getelementptr inbounds i32, ptr %list_tag_base790.i.i, i64 %30
  store double 7.000000e+00, ptr %list_value_ptr788.i.i, align 8
  store i32 0, ptr %list_tag_ptr791.i.i, align 4
  %list_len_inc792.i.i = add i32 %list_len650.i.i, 5
  store i32 %list_len_inc792.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity798.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth799.not.i.i = icmp ult i32 %list_len_inc792.i.i, %list_capacity798.i.i
  br i1 %list_needs_growth799.not.i.i, label %list_grow_after801.i.i, label %list_grow800.i.i

list_grow800.i.i:                                 ; preds = %list_grow_after772.i.i
  %list_capacity_doubled802.i.i = shl i32 %list_capacity798.i.i, 1
  %list_required_capacity803.i.i = add i32 %list_len650.i.i, 6
  %list_new_capacity805.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled802.i.i, i32 %list_required_capacity803.i.i)
  %list_value_bytes806.i.i = shl i32 %list_new_capacity805.i.i, 3
  %list_tag_bytes807.i.i = shl i32 %list_new_capacity805.i.i, 2
  %old_list_values810.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags811.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values812.i.i = tail call ptr @realloc(ptr %old_list_values810.i.i, i32 %list_value_bytes806.i.i)
  %new_list_tags813.i.i = tail call ptr @realloc(ptr %old_list_tags811.i.i, i32 %list_tag_bytes807.i.i)
  store ptr %new_list_values812.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags813.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity805.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after801.i.i

list_grow_after801.i.i:                           ; preds = %list_grow800.i.i, %list_grow_after772.i.i
  %list_value_base816.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %31 = sext i32 %list_len_inc792.i.i to i64
  %list_value_ptr817.i.i = getelementptr inbounds double, ptr %list_value_base816.i.i, i64 %31
  %list_tag_base819.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr820.i.i = getelementptr inbounds i32, ptr %list_tag_base819.i.i, i64 %31
  store double 9.000000e+00, ptr %list_value_ptr817.i.i, align 8
  store i32 0, ptr %list_tag_ptr820.i.i, align 4
  %list_len_inc821.i.i = add i32 %list_len650.i.i, 6
  store i32 %list_len_inc821.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity827.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth828.not.i.i = icmp ult i32 %list_len_inc821.i.i, %list_capacity827.i.i
  br i1 %list_needs_growth828.not.i.i, label %list_grow_after830.i.i, label %list_grow829.i.i

list_grow829.i.i:                                 ; preds = %list_grow_after801.i.i
  %list_capacity_doubled831.i.i = shl i32 %list_capacity827.i.i, 1
  %list_required_capacity832.i.i = add i32 %list_len650.i.i, 7
  %list_new_capacity834.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled831.i.i, i32 %list_required_capacity832.i.i)
  %list_value_bytes835.i.i = shl i32 %list_new_capacity834.i.i, 3
  %list_tag_bytes836.i.i = shl i32 %list_new_capacity834.i.i, 2
  %old_list_values839.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags840.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values841.i.i = tail call ptr @realloc(ptr %old_list_values839.i.i, i32 %list_value_bytes835.i.i)
  %new_list_tags842.i.i = tail call ptr @realloc(ptr %old_list_tags840.i.i, i32 %list_tag_bytes836.i.i)
  store ptr %new_list_values841.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags842.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity834.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after830.i.i

list_grow_after830.i.i:                           ; preds = %list_grow829.i.i, %list_grow_after801.i.i
  %list_value_base845.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %32 = sext i32 %list_len_inc821.i.i to i64
  %list_value_ptr846.i.i = getelementptr inbounds double, ptr %list_value_base845.i.i, i64 %32
  %list_tag_base848.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr849.i.i = getelementptr inbounds i32, ptr %list_tag_base848.i.i, i64 %32
  store double 1.800000e+01, ptr %list_value_ptr846.i.i, align 8
  store i32 0, ptr %list_tag_ptr849.i.i, align 4
  %list_len_inc850.i.i = add i32 %list_len650.i.i, 7
  store i32 %list_len_inc850.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity856.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth857.not.i.i = icmp ult i32 %list_len_inc850.i.i, %list_capacity856.i.i
  br i1 %list_needs_growth857.not.i.i, label %list_grow_after859.i.i, label %list_grow858.i.i

list_grow858.i.i:                                 ; preds = %list_grow_after830.i.i
  %list_capacity_doubled860.i.i = shl i32 %list_capacity856.i.i, 1
  %list_required_capacity861.i.i = add i32 %list_len650.i.i, 8
  %list_new_capacity863.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled860.i.i, i32 %list_required_capacity861.i.i)
  %list_value_bytes864.i.i = shl i32 %list_new_capacity863.i.i, 3
  %list_tag_bytes865.i.i = shl i32 %list_new_capacity863.i.i, 2
  %old_list_values868.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags869.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values870.i.i = tail call ptr @realloc(ptr %old_list_values868.i.i, i32 %list_value_bytes864.i.i)
  %new_list_tags871.i.i = tail call ptr @realloc(ptr %old_list_tags869.i.i, i32 %list_tag_bytes865.i.i)
  store ptr %new_list_values870.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags871.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity863.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after859.i.i

list_grow_after859.i.i:                           ; preds = %list_grow858.i.i, %list_grow_after830.i.i
  %list_value_base874.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %33 = sext i32 %list_len_inc850.i.i to i64
  %list_value_ptr875.i.i = getelementptr inbounds double, ptr %list_value_base874.i.i, i64 %33
  %list_tag_base877.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr878.i.i = getelementptr inbounds i32, ptr %list_tag_base877.i.i, i64 %33
  store double 1.100000e+01, ptr %list_value_ptr875.i.i, align 8
  store i32 0, ptr %list_tag_ptr878.i.i, align 4
  %list_len_inc879.i.i = add i32 %list_len650.i.i, 8
  store i32 %list_len_inc879.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity885.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth886.not.i.i = icmp ult i32 %list_len_inc879.i.i, %list_capacity885.i.i
  br i1 %list_needs_growth886.not.i.i, label %list_grow_after888.i.i, label %list_grow887.i.i

list_grow887.i.i:                                 ; preds = %list_grow_after859.i.i
  %list_capacity_doubled889.i.i = shl i32 %list_capacity885.i.i, 1
  %list_required_capacity890.i.i = add i32 %list_len650.i.i, 9
  %list_new_capacity892.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled889.i.i, i32 %list_required_capacity890.i.i)
  %list_value_bytes893.i.i = shl i32 %list_new_capacity892.i.i, 3
  %list_tag_bytes894.i.i = shl i32 %list_new_capacity892.i.i, 2
  %old_list_values897.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags898.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values899.i.i = tail call ptr @realloc(ptr %old_list_values897.i.i, i32 %list_value_bytes893.i.i)
  %new_list_tags900.i.i = tail call ptr @realloc(ptr %old_list_tags898.i.i, i32 %list_tag_bytes894.i.i)
  store ptr %new_list_values899.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags900.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity892.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after888.i.i

list_grow_after888.i.i:                           ; preds = %list_grow887.i.i, %list_grow_after859.i.i
  %list_value_base903.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %34 = sext i32 %list_len_inc879.i.i to i64
  %list_value_ptr904.i.i = getelementptr inbounds double, ptr %list_value_base903.i.i, i64 %34
  %list_tag_base906.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr907.i.i = getelementptr inbounds i32, ptr %list_tag_base906.i.i, i64 %34
  store double 5.000000e+00, ptr %list_value_ptr904.i.i, align 8
  store i32 0, ptr %list_tag_ptr907.i.i, align 4
  %list_len_inc908.i.i = add i32 %list_len650.i.i, 9
  store i32 %list_len_inc908.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity914.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth915.not.i.i = icmp ult i32 %list_len_inc908.i.i, %list_capacity914.i.i
  br i1 %list_needs_growth915.not.i.i, label %list_grow_after917.i.i, label %list_grow916.i.i

list_grow916.i.i:                                 ; preds = %list_grow_after888.i.i
  %list_capacity_doubled918.i.i = shl i32 %list_capacity914.i.i, 1
  %list_required_capacity919.i.i = add i32 %list_len650.i.i, 10
  %list_new_capacity921.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled918.i.i, i32 %list_required_capacity919.i.i)
  %list_value_bytes922.i.i = shl i32 %list_new_capacity921.i.i, 3
  %list_tag_bytes923.i.i = shl i32 %list_new_capacity921.i.i, 2
  %old_list_values926.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags927.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values928.i.i = tail call ptr @realloc(ptr %old_list_values926.i.i, i32 %list_value_bytes922.i.i)
  %new_list_tags929.i.i = tail call ptr @realloc(ptr %old_list_tags927.i.i, i32 %list_tag_bytes923.i.i)
  store ptr %new_list_values928.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags929.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity921.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after917.i.i

list_grow_after917.i.i:                           ; preds = %list_grow916.i.i, %list_grow_after888.i.i
  %list_value_base932.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %35 = sext i32 %list_len_inc908.i.i to i64
  %list_value_ptr933.i.i = getelementptr inbounds double, ptr %list_value_base932.i.i, i64 %35
  %list_tag_base935.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr936.i.i = getelementptr inbounds i32, ptr %list_tag_base935.i.i, i64 %35
  store double 3.000000e+00, ptr %list_value_ptr933.i.i, align 8
  store i32 0, ptr %list_tag_ptr936.i.i, align 4
  %list_len_inc937.i.i = add i32 %list_len650.i.i, 10
  store i32 %list_len_inc937.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity943.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth944.not.i.i = icmp ult i32 %list_len_inc937.i.i, %list_capacity943.i.i
  br i1 %list_needs_growth944.not.i.i, label %list_grow_after946.i.i, label %list_grow945.i.i

list_grow945.i.i:                                 ; preds = %list_grow_after917.i.i
  %list_capacity_doubled947.i.i = shl i32 %list_capacity943.i.i, 1
  %list_required_capacity948.i.i = add i32 %list_len650.i.i, 11
  %list_new_capacity950.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled947.i.i, i32 %list_required_capacity948.i.i)
  %list_value_bytes951.i.i = shl i32 %list_new_capacity950.i.i, 3
  %list_tag_bytes952.i.i = shl i32 %list_new_capacity950.i.i, 2
  %old_list_values955.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags956.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values957.i.i = tail call ptr @realloc(ptr %old_list_values955.i.i, i32 %list_value_bytes951.i.i)
  %new_list_tags958.i.i = tail call ptr @realloc(ptr %old_list_tags956.i.i, i32 %list_tag_bytes952.i.i)
  store ptr %new_list_values957.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags958.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity950.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after946.i.i

list_grow_after946.i.i:                           ; preds = %list_grow945.i.i, %list_grow_after917.i.i
  %list_value_base961.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %36 = sext i32 %list_len_inc937.i.i to i64
  %list_value_ptr962.i.i = getelementptr inbounds double, ptr %list_value_base961.i.i, i64 %36
  %list_tag_base964.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr965.i.i = getelementptr inbounds i32, ptr %list_tag_base964.i.i, i64 %36
  store double 1.200000e+01, ptr %list_value_ptr962.i.i, align 8
  store i32 0, ptr %list_tag_ptr965.i.i, align 4
  %list_len_inc966.i.i = add i32 %list_len650.i.i, 11
  store i32 %list_len_inc966.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity972.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth973.not.i.i = icmp ult i32 %list_len_inc966.i.i, %list_capacity972.i.i
  br i1 %list_needs_growth973.not.i.i, label %list_grow_after975.i.i, label %list_grow974.i.i

list_grow974.i.i:                                 ; preds = %list_grow_after946.i.i
  %list_capacity_doubled976.i.i = shl i32 %list_capacity972.i.i, 1
  %list_required_capacity977.i.i = add i32 %list_len650.i.i, 12
  %list_new_capacity979.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled976.i.i, i32 %list_required_capacity977.i.i)
  %list_value_bytes980.i.i = shl i32 %list_new_capacity979.i.i, 3
  %list_tag_bytes981.i.i = shl i32 %list_new_capacity979.i.i, 2
  %old_list_values984.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags985.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values986.i.i = tail call ptr @realloc(ptr %old_list_values984.i.i, i32 %list_value_bytes980.i.i)
  %new_list_tags987.i.i = tail call ptr @realloc(ptr %old_list_tags985.i.i, i32 %list_tag_bytes981.i.i)
  store ptr %new_list_values986.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags987.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity979.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after975.i.i

list_grow_after975.i.i:                           ; preds = %list_grow974.i.i, %list_grow_after946.i.i
  %list_value_base990.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %37 = sext i32 %list_len_inc966.i.i to i64
  %list_value_ptr991.i.i = getelementptr inbounds double, ptr %list_value_base990.i.i, i64 %37
  %list_tag_base993.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr994.i.i = getelementptr inbounds i32, ptr %list_tag_base993.i.i, i64 %37
  store double 1.600000e+01, ptr %list_value_ptr991.i.i, align 8
  store i32 0, ptr %list_tag_ptr994.i.i, align 4
  %list_len_inc995.i.i = add i32 %list_len650.i.i, 12
  store i32 %list_len_inc995.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity1001.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth1002.not.i.i = icmp ult i32 %list_len_inc995.i.i, %list_capacity1001.i.i
  br i1 %list_needs_growth1002.not.i.i, label %list_grow_after1004.i.i, label %list_grow1003.i.i

list_grow1003.i.i:                                ; preds = %list_grow_after975.i.i
  %list_capacity_doubled1005.i.i = shl i32 %list_capacity1001.i.i, 1
  %list_required_capacity1006.i.i = add i32 %list_len650.i.i, 13
  %list_new_capacity1008.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1005.i.i, i32 %list_required_capacity1006.i.i)
  %list_value_bytes1009.i.i = shl i32 %list_new_capacity1008.i.i, 3
  %list_tag_bytes1010.i.i = shl i32 %list_new_capacity1008.i.i, 2
  %old_list_values1013.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags1014.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values1015.i.i = tail call ptr @realloc(ptr %old_list_values1013.i.i, i32 %list_value_bytes1009.i.i)
  %new_list_tags1016.i.i = tail call ptr @realloc(ptr %old_list_tags1014.i.i, i32 %list_tag_bytes1010.i.i)
  store ptr %new_list_values1015.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags1016.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity1008.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after1004.i.i

list_grow_after1004.i.i:                          ; preds = %list_grow1003.i.i, %list_grow_after975.i.i
  %list_value_base1019.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %38 = sext i32 %list_len_inc995.i.i to i64
  %list_value_ptr1020.i.i = getelementptr inbounds double, ptr %list_value_base1019.i.i, i64 %38
  %list_tag_base1022.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr1023.i.i = getelementptr inbounds i32, ptr %list_tag_base1022.i.i, i64 %38
  store double 1.500000e+01, ptr %list_value_ptr1020.i.i, align 8
  store i32 0, ptr %list_tag_ptr1023.i.i, align 4
  %list_len_inc1024.i.i = add i32 %list_len650.i.i, 13
  store i32 %list_len_inc1024.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity1030.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth1031.not.i.i = icmp ult i32 %list_len_inc1024.i.i, %list_capacity1030.i.i
  br i1 %list_needs_growth1031.not.i.i, label %list_grow_after1033.i.i, label %list_grow1032.i.i

list_grow1032.i.i:                                ; preds = %list_grow_after1004.i.i
  %list_capacity_doubled1034.i.i = shl i32 %list_capacity1030.i.i, 1
  %list_required_capacity1035.i.i = add i32 %list_len650.i.i, 14
  %list_new_capacity1037.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1034.i.i, i32 %list_required_capacity1035.i.i)
  %list_value_bytes1038.i.i = shl i32 %list_new_capacity1037.i.i, 3
  %list_tag_bytes1039.i.i = shl i32 %list_new_capacity1037.i.i, 2
  %old_list_values1042.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags1043.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values1044.i.i = tail call ptr @realloc(ptr %old_list_values1042.i.i, i32 %list_value_bytes1038.i.i)
  %new_list_tags1045.i.i = tail call ptr @realloc(ptr %old_list_tags1043.i.i, i32 %list_tag_bytes1039.i.i)
  store ptr %new_list_values1044.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags1045.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity1037.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after1033.i.i

list_grow_after1033.i.i:                          ; preds = %list_grow1032.i.i, %list_grow_after1004.i.i
  %list_value_base1048.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %39 = sext i32 %list_len_inc1024.i.i to i64
  %list_value_ptr1049.i.i = getelementptr inbounds double, ptr %list_value_base1048.i.i, i64 %39
  %list_tag_base1051.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr1052.i.i = getelementptr inbounds i32, ptr %list_tag_base1051.i.i, i64 %39
  store double 8.000000e+00, ptr %list_value_ptr1049.i.i, align 8
  store i32 0, ptr %list_tag_ptr1052.i.i, align 4
  %list_len_inc1053.i.i = add i32 %list_len650.i.i, 14
  store i32 %list_len_inc1053.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity1059.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth1060.not.i.i = icmp ult i32 %list_len_inc1053.i.i, %list_capacity1059.i.i
  br i1 %list_needs_growth1060.not.i.i, label %list_grow_after1062.i.i, label %list_grow1061.i.i

list_grow1061.i.i:                                ; preds = %list_grow_after1033.i.i
  %list_capacity_doubled1063.i.i = shl i32 %list_capacity1059.i.i, 1
  %list_required_capacity1064.i.i = add i32 %list_len650.i.i, 15
  %list_new_capacity1066.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1063.i.i, i32 %list_required_capacity1064.i.i)
  %list_value_bytes1067.i.i = shl i32 %list_new_capacity1066.i.i, 3
  %list_tag_bytes1068.i.i = shl i32 %list_new_capacity1066.i.i, 2
  %old_list_values1071.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags1072.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values1073.i.i = tail call ptr @realloc(ptr %old_list_values1071.i.i, i32 %list_value_bytes1067.i.i)
  %new_list_tags1074.i.i = tail call ptr @realloc(ptr %old_list_tags1072.i.i, i32 %list_tag_bytes1068.i.i)
  store ptr %new_list_values1073.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags1074.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity1066.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after1062.i.i

list_grow_after1062.i.i:                          ; preds = %list_grow1061.i.i, %list_grow_after1033.i.i
  %list_value_base1077.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %40 = sext i32 %list_len_inc1053.i.i to i64
  %list_value_ptr1078.i.i = getelementptr inbounds double, ptr %list_value_base1077.i.i, i64 %40
  %list_tag_base1080.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr1081.i.i = getelementptr inbounds i32, ptr %list_tag_base1080.i.i, i64 %40
  store double 9.000000e+00, ptr %list_value_ptr1078.i.i, align 8
  store i32 0, ptr %list_tag_ptr1081.i.i, align 4
  %list_len_inc1082.i.i = add i32 %list_len650.i.i, 15
  store i32 %list_len_inc1082.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity1088.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth1089.not.i.i = icmp ult i32 %list_len_inc1082.i.i, %list_capacity1088.i.i
  br i1 %list_needs_growth1089.not.i.i, label %list_grow_after1091.i.i, label %list_grow1090.i.i

list_grow1090.i.i:                                ; preds = %list_grow_after1062.i.i
  %list_capacity_doubled1092.i.i = shl i32 %list_capacity1088.i.i, 1
  %list_required_capacity1093.i.i = add i32 %list_len650.i.i, 16
  %list_new_capacity1095.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1092.i.i, i32 %list_required_capacity1093.i.i)
  %list_value_bytes1096.i.i = shl i32 %list_new_capacity1095.i.i, 3
  %list_tag_bytes1097.i.i = shl i32 %list_new_capacity1095.i.i, 2
  %old_list_values1100.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags1101.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values1102.i.i = tail call ptr @realloc(ptr %old_list_values1100.i.i, i32 %list_value_bytes1096.i.i)
  %new_list_tags1103.i.i = tail call ptr @realloc(ptr %old_list_tags1101.i.i, i32 %list_tag_bytes1097.i.i)
  store ptr %new_list_values1102.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags1103.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity1095.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after1091.i.i

list_grow_after1091.i.i:                          ; preds = %list_grow1090.i.i, %list_grow_after1062.i.i
  %list_value_base1106.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %41 = sext i32 %list_len_inc1082.i.i to i64
  %list_value_ptr1107.i.i = getelementptr inbounds double, ptr %list_value_base1106.i.i, i64 %41
  %list_tag_base1109.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr1110.i.i = getelementptr inbounds i32, ptr %list_tag_base1109.i.i, i64 %41
  store double 1.000000e+01, ptr %list_value_ptr1107.i.i, align 8
  store i32 0, ptr %list_tag_ptr1110.i.i, align 4
  %list_len_inc1111.i.i = add i32 %list_len650.i.i, 16
  store i32 %list_len_inc1111.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity1117.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth1118.not.i.i = icmp ult i32 %list_len_inc1111.i.i, %list_capacity1117.i.i
  br i1 %list_needs_growth1118.not.i.i, label %list_grow_after1120.i.i, label %list_grow1119.i.i

list_grow1119.i.i:                                ; preds = %list_grow_after1091.i.i
  %list_capacity_doubled1121.i.i = shl i32 %list_capacity1117.i.i, 1
  %list_required_capacity1122.i.i = add i32 %list_len650.i.i, 17
  %list_new_capacity1124.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1121.i.i, i32 %list_required_capacity1122.i.i)
  %list_value_bytes1125.i.i = shl i32 %list_new_capacity1124.i.i, 3
  %list_tag_bytes1126.i.i = shl i32 %list_new_capacity1124.i.i, 2
  %old_list_values1129.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags1130.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values1131.i.i = tail call ptr @realloc(ptr %old_list_values1129.i.i, i32 %list_value_bytes1125.i.i)
  %new_list_tags1132.i.i = tail call ptr @realloc(ptr %old_list_tags1130.i.i, i32 %list_tag_bytes1126.i.i)
  store ptr %new_list_values1131.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags1132.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity1124.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after1120.i.i

list_grow_after1120.i.i:                          ; preds = %list_grow1119.i.i, %list_grow_after1091.i.i
  %list_value_base1135.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %42 = sext i32 %list_len_inc1111.i.i to i64
  %list_value_ptr1136.i.i = getelementptr inbounds double, ptr %list_value_base1135.i.i, i64 %42
  %list_tag_base1138.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr1139.i.i = getelementptr inbounds i32, ptr %list_tag_base1138.i.i, i64 %42
  store double 4.000000e+00, ptr %list_value_ptr1136.i.i, align 8
  store i32 0, ptr %list_tag_ptr1139.i.i, align 4
  %list_len_inc1140.i.i = add i32 %list_len650.i.i, 17
  store i32 %list_len_inc1140.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity1146.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth1147.not.i.i = icmp ult i32 %list_len_inc1140.i.i, %list_capacity1146.i.i
  br i1 %list_needs_growth1147.not.i.i, label %list_grow_after1149.i.i, label %list_grow1148.i.i

list_grow1148.i.i:                                ; preds = %list_grow_after1120.i.i
  %list_capacity_doubled1150.i.i = shl i32 %list_capacity1146.i.i, 1
  %list_required_capacity1151.i.i = add i32 %list_len650.i.i, 18
  %list_new_capacity1153.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1150.i.i, i32 %list_required_capacity1151.i.i)
  %list_value_bytes1154.i.i = shl i32 %list_new_capacity1153.i.i, 3
  %list_tag_bytes1155.i.i = shl i32 %list_new_capacity1153.i.i, 2
  %old_list_values1158.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags1159.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values1160.i.i = tail call ptr @realloc(ptr %old_list_values1158.i.i, i32 %list_value_bytes1154.i.i)
  %new_list_tags1161.i.i = tail call ptr @realloc(ptr %old_list_tags1159.i.i, i32 %list_tag_bytes1155.i.i)
  store ptr %new_list_values1160.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags1161.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity1153.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after1149.i.i

list_grow_after1149.i.i:                          ; preds = %list_grow1148.i.i, %list_grow_after1120.i.i
  %list_value_base1164.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %43 = sext i32 %list_len_inc1140.i.i to i64
  %list_value_ptr1165.i.i = getelementptr inbounds double, ptr %list_value_base1164.i.i, i64 %43
  %list_tag_base1167.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr1168.i.i = getelementptr inbounds i32, ptr %list_tag_base1167.i.i, i64 %43
  store double 2.000000e+01, ptr %list_value_ptr1165.i.i, align 8
  store i32 0, ptr %list_tag_ptr1168.i.i, align 4
  %list_len_inc1169.i.i = add i32 %list_len650.i.i, 18
  store i32 %list_len_inc1169.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity1175.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth1176.not.i.i = icmp ult i32 %list_len_inc1169.i.i, %list_capacity1175.i.i
  br i1 %list_needs_growth1176.not.i.i, label %list_grow_after1178.i.i, label %list_grow1177.i.i

list_grow1177.i.i:                                ; preds = %list_grow_after1149.i.i
  %list_capacity_doubled1179.i.i = shl i32 %list_capacity1175.i.i, 1
  %list_required_capacity1180.i.i = add i32 %list_len650.i.i, 19
  %list_new_capacity1182.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1179.i.i, i32 %list_required_capacity1180.i.i)
  %list_value_bytes1183.i.i = shl i32 %list_new_capacity1182.i.i, 3
  %list_tag_bytes1184.i.i = shl i32 %list_new_capacity1182.i.i, 2
  %old_list_values1187.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags1188.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values1189.i.i = tail call ptr @realloc(ptr %old_list_values1187.i.i, i32 %list_value_bytes1183.i.i)
  %new_list_tags1190.i.i = tail call ptr @realloc(ptr %old_list_tags1188.i.i, i32 %list_tag_bytes1184.i.i)
  store ptr %new_list_values1189.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags1190.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity1182.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after1178.i.i

list_grow_after1178.i.i:                          ; preds = %list_grow1177.i.i, %list_grow_after1149.i.i
  %list_value_base1193.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %44 = sext i32 %list_len_inc1169.i.i to i64
  %list_value_ptr1194.i.i = getelementptr inbounds double, ptr %list_value_base1193.i.i, i64 %44
  %list_tag_base1196.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr1197.i.i = getelementptr inbounds i32, ptr %list_tag_base1196.i.i, i64 %44
  store double 1.400000e+01, ptr %list_value_ptr1194.i.i, align 8
  store i32 0, ptr %list_tag_ptr1197.i.i, align 4
  %list_len_inc1198.i.i = add i32 %list_len650.i.i, 19
  store i32 %list_len_inc1198.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_capacity1204.i.i = load i32, ptr %list_capacity_ptr642.i.i, align 4
  %list_needs_growth1205.not.i.i = icmp ult i32 %list_len_inc1198.i.i, %list_capacity1204.i.i
  br i1 %list_needs_growth1205.not.i.i, label %list_grow_after1207.i.i, label %list_grow1206.i.i

list_grow1206.i.i:                                ; preds = %list_grow_after1178.i.i
  %list_capacity_doubled1208.i.i = shl i32 %list_capacity1204.i.i, 1
  %list_required_capacity1209.i.i = add i32 %list_len650.i.i, 20
  %list_new_capacity1211.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1208.i.i, i32 %list_required_capacity1209.i.i)
  %list_value_bytes1212.i.i = shl i32 %list_new_capacity1211.i.i, 3
  %list_tag_bytes1213.i.i = shl i32 %list_new_capacity1211.i.i, 2
  %old_list_values1216.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %old_list_tags1217.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %new_list_values1218.i.i = tail call ptr @realloc(ptr %old_list_values1216.i.i, i32 %list_value_bytes1212.i.i)
  %new_list_tags1219.i.i = tail call ptr @realloc(ptr %old_list_tags1217.i.i, i32 %list_tag_bytes1213.i.i)
  store ptr %new_list_values1218.i.i, ptr %list_value_base_slot645.i.i, align 8
  store ptr %new_list_tags1219.i.i, ptr %list_tag_base_slot646.i.i, align 8
  store i32 %list_new_capacity1211.i.i, ptr %list_capacity_ptr642.i.i, align 4
  br label %list_grow_after1207.i.i

list_grow_after1207.i.i:                          ; preds = %list_grow1206.i.i, %list_grow_after1178.i.i
  %list_value_base1222.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %45 = sext i32 %list_len_inc1198.i.i to i64
  %list_value_ptr1223.i.i = getelementptr inbounds double, ptr %list_value_base1222.i.i, i64 %45
  %list_tag_base1225.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr1226.i.i = getelementptr inbounds i32, ptr %list_tag_base1225.i.i, i64 %45
  store double 8.000000e+00, ptr %list_value_ptr1223.i.i, align 8
  store i32 0, ptr %list_tag_ptr1226.i.i, align 4
  %list_len_inc1227.i.i = add i32 %list_len650.i.i, 20
  store i32 %list_len_inc1227.i.i, ptr %list_length_ptr641.i.i, align 4
  %list_extend_keep_going12521438.not.i.i = icmp eq i32 %list_len_inc1227.i.i, 0
  br i1 %list_extend_keep_going12521438.not.i.i, label %py_fn_main.exit.i, label %list_extend_body1249.i.i

list_extend_body1249.i.i:                         ; preds = %list_grow_after1207.i.i, %list_grow_after1271.i.i
  %storemerge14331439.i.i = phi i32 [ %list_extend_next1293.i.i, %list_grow_after1271.i.i ], [ 0, %list_grow_after1207.i.i ]
  %list_value_base1256.i.i = load ptr, ptr %list_value_base_slot645.i.i, align 8
  %46 = sext i32 %storemerge14331439.i.i to i64
  %list_value_ptr1257.i.i = getelementptr inbounds double, ptr %list_value_base1256.i.i, i64 %46
  %list_tag_base1259.i.i = load ptr, ptr %list_tag_base_slot646.i.i, align 8
  %list_tag_ptr1260.i.i = getelementptr inbounds i32, ptr %list_tag_base1259.i.i, i64 %46
  %list_value1261.i.i = load double, ptr %list_value_ptr1257.i.i, align 8
  %list_tag1262.i.i = load i32, ptr %list_tag_ptr1260.i.i, align 4
  %list_len1265.i.i = load i32, ptr %list_length_ptr628.i.i, align 4
  %list_capacity1268.i.i = load i32, ptr %list_capacity_ptr629.i.i, align 4
  %list_needs_growth1269.not.i.i = icmp ult i32 %list_len1265.i.i, %list_capacity1268.i.i
  br i1 %list_needs_growth1269.not.i.i, label %list_grow_after1271.i.i, label %list_grow1270.i.i

list_grow1270.i.i:                                ; preds = %list_extend_body1249.i.i
  %list_capacity_doubled1272.i.i = shl i32 %list_capacity1268.i.i, 1
  %list_required_capacity1273.i.i = add i32 %list_len1265.i.i, 1
  %list_new_capacity1275.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1272.i.i, i32 %list_required_capacity1273.i.i)
  %list_value_bytes1276.i.i = shl i32 %list_new_capacity1275.i.i, 3
  %list_tag_bytes1277.i.i = shl i32 %list_new_capacity1275.i.i, 2
  %old_list_values1280.i.i = load ptr, ptr %list_value_base_slot632.i.i, align 8
  %old_list_tags1281.i.i = load ptr, ptr %list_tag_base_slot633.i.i, align 8
  %new_list_values1282.i.i = tail call ptr @realloc(ptr %old_list_values1280.i.i, i32 %list_value_bytes1276.i.i)
  %new_list_tags1283.i.i = tail call ptr @realloc(ptr %old_list_tags1281.i.i, i32 %list_tag_bytes1277.i.i)
  store ptr %new_list_values1282.i.i, ptr %list_value_base_slot632.i.i, align 8
  store ptr %new_list_tags1283.i.i, ptr %list_tag_base_slot633.i.i, align 8
  store i32 %list_new_capacity1275.i.i, ptr %list_capacity_ptr629.i.i, align 4
  br label %list_grow_after1271.i.i

list_grow_after1271.i.i:                          ; preds = %list_grow1270.i.i, %list_extend_body1249.i.i
  %list_value_base1286.i.i = load ptr, ptr %list_value_base_slot632.i.i, align 8
  %47 = sext i32 %list_len1265.i.i to i64
  %list_value_ptr1287.i.i = getelementptr inbounds double, ptr %list_value_base1286.i.i, i64 %47
  %list_tag_base1289.i.i = load ptr, ptr %list_tag_base_slot633.i.i, align 8
  %list_tag_ptr1290.i.i = getelementptr inbounds i32, ptr %list_tag_base1289.i.i, i64 %47
  store double %list_value1261.i.i, ptr %list_value_ptr1287.i.i, align 8
  store i32 %list_tag1262.i.i, ptr %list_tag_ptr1290.i.i, align 4
  %list_len_inc1291.i.i = add i32 %list_len1265.i.i, 1
  store i32 %list_len_inc1291.i.i, ptr %list_length_ptr628.i.i, align 4
  %list_extend_next1293.i.i = add nuw i32 %storemerge14331439.i.i, 1
  %list_extend_keep_going1252.i.i = icmp ult i32 %list_extend_next1293.i.i, %list_len_inc1227.i.i
  br i1 %list_extend_keep_going1252.i.i, label %list_extend_body1249.i.i, label %py_fn_main.exit.i

py_fn_main.exit.i:                                ; preds = %list_grow_after1271.i.i, %list_grow_after1207.i.i
  %list_id_f64.i.i = uitofp i32 %list_id.i.i to double
  %list_id_f64634.i.i = uitofp i32 %list_id626.i.i to double
  %call.i.i = tail call fastcc double @py_fn_best_value(double 0.000000e+00, i32 0, double 4.000000e+01, double %list_id_f64.i.i, i32 5, double %list_id_f64634.i.i, i32 5)
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %call.i.i)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going78.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going78.not.i, label %list_free_after.i, label %list_free_body.i

list_free_body.i:                                 ; preds = %py_fn_main.exit.i, %list_free_body.i
  %list_free_i.079.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %py_fn_main.exit.i ]
  %48 = sext i32 %list_free_i.079.i to i64
  %list_value_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %48
  %list_value_base.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %48
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot.i, align 8
  tail call void @free(ptr %list_value_base.i)
  tail call void @free(ptr %list_tag_base.i)
  %list_free_next.i = add nuw i32 %list_free_i.079.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %py_fn_main.exit.i
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going80.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going80.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge81.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %49 = sext i32 %storemerge81.i to i64
  %dict_key_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %49
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %49
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %49
  %dict_values_base.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %49
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  tail call void @free(ptr %dict_key_values_base.i)
  tail call void @free(ptr %dict_key_tags_base.i)
  tail call void @free(ptr %dict_values_base.i)
  tail call void @free(ptr %dict_value_tags_base.i)
  %dict_free_next.i = add nuw i32 %storemerge81.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #3

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nofree nosync nounwind memory(read, inaccessiblemem: none) }
attributes #3 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
