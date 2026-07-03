; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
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

; Function Attrs: nofree nosync nounwind memory(readwrite, inaccessiblemem: none)
define internal fastcc double @py_fn_solve(double %0, double %1, double %2, double %3, double %4) unnamed_addr #2 {
entry:
  %cmp = fcmp oeq double %0, %1
  br i1 %cmp, label %common.ret, label %b20.preheader

b20.preheader:                                    ; preds = %entry
  %cmp79978 = fcmp ogt double %1, 0.000000e+00
  br i1 %cmp79978, label %b28.lr.ph, label %common.ret

b28.lr.ph:                                        ; preds = %b20.preheader
  %list_load_id = fptoui double %2 to i32
  %5 = sext i32 %list_load_id to i64
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %5
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %5
  %list_load_id289 = fptoui double %3 to i32
  %6 = sext i32 %list_load_id289 to i64
  %list_value_base_slot290 = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_tag_base_slot293 = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %6
  %list_load_id361 = fptoui double %4 to i32
  %7 = sext i32 %list_load_id361 to i64
  %list_value_base_slot362 = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %7
  %list_tag_base_slot365 = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %7
  %fadd559 = fadd double %0, 1.000000e+00
  br label %b28

common.ret:                                       ; preds = %b160, %b20.preheader, %entry
  %common.ret.op = phi double [ 1.000000e+00, %entry ], [ 0.000000e+00, %b20.preheader ], [ %total_ptr.1, %b160 ]
  ret double %common.ret.op

b28:                                              ; preds = %b28.lr.ph, %b160
  %total_ptr.0980 = phi double [ 0.000000e+00, %b28.lr.ph ], [ %total_ptr.1, %b160 ]
  %col_ptr.0979 = phi double [ 0.000000e+00, %b28.lr.ph ], [ %fadd796, %b160 ]
  %fsub = fsub double %0, %col_ptr.0979
  %fadd172 = fadd double %1, %fsub
  %fsub193 = fadd double %fadd172, -1.000000e+00
  %subscr_index = fptoui double %col_ptr.0979 to i32
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %8 = sext i32 %subscr_index to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %8
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %8
  %list_value = load double, ptr %list_value_ptr, align 8
  %cmp248 = fcmp oeq double %list_value, 0.000000e+00
  br i1 %cmp248, label %b64, label %b160

b64:                                              ; preds = %b28
  %fadd = fadd double %0, %col_ptr.0979
  %subscr_index288 = fptoui double %fadd to i32
  %list_value_base291 = load ptr, ptr %list_value_base_slot290, align 8
  %9 = sext i32 %subscr_index288 to i64
  %list_value_ptr292 = getelementptr inbounds double, ptr %list_value_base291, i64 %9
  %list_tag_base294 = load ptr, ptr %list_tag_base_slot293, align 8
  %list_tag_ptr295 = getelementptr inbounds i32, ptr %list_tag_base294, i64 %9
  %list_value296 = load double, ptr %list_value_ptr292, align 8
  %cmp320 = fcmp oeq double %list_value296, 0.000000e+00
  br i1 %cmp320, label %b76, label %b160

b76:                                              ; preds = %b64
  %subscr_index360 = fptoui double %fsub193 to i32
  %list_value_base363 = load ptr, ptr %list_value_base_slot362, align 8
  %10 = sext i32 %subscr_index360 to i64
  %list_value_ptr364 = getelementptr inbounds double, ptr %list_value_base363, i64 %10
  %list_value368 = load double, ptr %list_value_ptr364, align 8
  %cmp392 = fcmp oeq double %list_value368, 0.000000e+00
  br i1 %cmp392, label %b88, label %b160

b88:                                              ; preds = %b76
  %list_tag_base366 = load ptr, ptr %list_tag_base_slot365, align 8
  %list_tag_ptr367 = getelementptr inbounds i32, ptr %list_tag_base366, i64 %10
  store double 1.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  store double 1.000000e+00, ptr %list_value_ptr292, align 8
  store i32 0, ptr %list_tag_ptr295, align 4
  store double 1.000000e+00, ptr %list_value_ptr364, align 8
  store i32 0, ptr %list_tag_ptr367, align 4
  %call = tail call fastcc double @py_fn_solve(double %fadd559, double %1, double %2, double %3, double %4)
  %fadd634 = fadd double %total_ptr.0980, %call
  %list_value_base683 = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr684 = getelementptr inbounds double, ptr %list_value_base683, i64 %8
  %list_tag_base686 = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr687 = getelementptr inbounds i32, ptr %list_tag_base686, i64 %8
  store double 0.000000e+00, ptr %list_value_ptr684, align 8
  store i32 0, ptr %list_tag_ptr687, align 4
  %list_value_base726 = load ptr, ptr %list_value_base_slot290, align 8
  %list_value_ptr727 = getelementptr inbounds double, ptr %list_value_base726, i64 %9
  %list_tag_base729 = load ptr, ptr %list_tag_base_slot293, align 8
  %list_tag_ptr730 = getelementptr inbounds i32, ptr %list_tag_base729, i64 %9
  store double 0.000000e+00, ptr %list_value_ptr727, align 8
  store i32 0, ptr %list_tag_ptr730, align 4
  %list_value_base769 = load ptr, ptr %list_value_base_slot362, align 8
  %list_value_ptr770 = getelementptr inbounds double, ptr %list_value_base769, i64 %10
  %list_tag_base772 = load ptr, ptr %list_tag_base_slot365, align 8
  %list_tag_ptr773 = getelementptr inbounds i32, ptr %list_tag_base772, i64 %10
  store double 0.000000e+00, ptr %list_value_ptr770, align 8
  store i32 0, ptr %list_tag_ptr773, align 4
  br label %b160

b160:                                             ; preds = %b88, %b76, %b64, %b28
  %total_ptr.1 = phi double [ %fadd634, %b88 ], [ %total_ptr.0980, %b76 ], [ %total_ptr.0980, %b64 ], [ %total_ptr.0980, %b28 ]
  %fadd796 = fadd double %col_ptr.0979, 1.000000e+00
  %cmp79 = fcmp olt double %fadd796, %1
  br i1 %cmp79, label %b28, label %common.ret
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %call.i.i = tail call fastcc double @py_fn_make_zeros(double 1.100000e+01)
  %call89.i.i = tail call fastcc double @py_fn_make_zeros(double 2.100000e+01)
  %call112.i.i = tail call fastcc double @py_fn_make_zeros(double 2.100000e+01)
  %call181.i.i = tail call fastcc double @py_fn_solve(double 0.000000e+00, double 1.100000e+01, double %call.i.i, double %call89.i.i, double %call112.i.i)
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %call181.i.i)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going106.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going106.not.i, label %py_main.exit, label %list_free_body.i

list_free_body.i:                                 ; preds = %entry, %list_free_body.i
  %list_free_i.0107.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %entry ]
  %0 = sext i32 %list_free_i.0107.i to i64
  %list_value_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_value_base.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot.i, align 8
  tail call void @free(ptr %list_value_base.i)
  tail call void @free(ptr %list_tag_base.i)
  %list_free_next.i = add nuw i32 %list_free_i.0107.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %list_free_body.i, %entry
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #3

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nofree nosync nounwind memory(readwrite, inaccessiblemem: none) }
attributes #3 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
