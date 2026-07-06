; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define internal fastcc double @py_fn_make_zeros(double %0) unnamed_addr {
entry:
  %list_id = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id = add i32 %list_id, 1
  store i32 %next_list_id, ptr @pyib_next_list_id, align 4
  %1 = sext i32 %list_id to i64
  %list_length_ptr = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %1
  store i32 0, ptr %list_length_ptr, align 4
  %list_capacity_ptr = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %1
  store i32 8, ptr %list_capacity_ptr, align 4
  %list_values_alloc = tail call ptr @malloc(i32 64)
  %list_tags_alloc = tail call ptr @malloc(i32 32)
  %list_value_base_slot = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %1
  %list_tag_base_slot = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %1
  store ptr %list_values_alloc, ptr %list_value_base_slot, align 8
  store ptr %list_tags_alloc, ptr %list_tag_base_slot, align 8
  %cmp = fcmp ogt double %0, 0.000000e+00
  br i1 %cmp, label %b20, label %b76

b20:                                              ; preds = %entry, %list_grow_after
  %i_num.0 = phi double [ %fadd, %list_grow_after ], [ 0.000000e+00, %entry ]
  %list_len = load i32, ptr %list_length_ptr, align 4
  %list_capacity = load i32, ptr %list_capacity_ptr, align 4
  %list_needs_growth.not = icmp ult i32 %list_len, %list_capacity
  br i1 %list_needs_growth.not, label %list_grow_after, label %list_grow

b76:                                              ; preds = %list_grow_after, %entry
  %seq_id_f64 = uitofp i32 %list_id to double
  ret double %seq_id_f64

list_grow:                                        ; preds = %b20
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

list_grow_after:                                  ; preds = %list_grow, %b20
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %2 = sext i32 %list_len to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %2
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %2
  store double 0.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr, align 4
  %fadd = fadd double %i_num.0, 1.000000e+00
  %cmp145 = fcmp olt double %fadd, %0
  br i1 %cmp145, label %b20, label %b76
}

; Function Attrs: nofree nosync nounwind memory(readwrite, inaccessiblemem: none)
define internal fastcc double @py_fn_solve(double %0, double %1, double %2, double %3, double %4) unnamed_addr #1 {
entry:
  %cmp = fcmp oeq double %0, %1
  br i1 %cmp, label %common.ret, label %b14

common.ret:                                       ; preds = %b214, %b14, %entry
  %common.ret.op = phi double [ 1.000000e+00, %entry ], [ 0.000000e+00, %b14 ], [ %total_num.1, %b214 ]
  ret double %common.ret.op

b14:                                              ; preds = %entry
  %cmp67 = fcmp ogt double %1, 0.000000e+00
  br i1 %cmp67, label %b32.preheader, label %common.ret

b32.preheader:                                    ; preds = %b14
  %list_load_id = fptoui double %2 to i32
  %5 = sext i32 %list_load_id to i64
  %list_value_base_slot = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %5
  %list_tag_base_slot = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %5
  %list_load_id278 = fptoui double %3 to i32
  %6 = sext i32 %list_load_id278 to i64
  %list_value_base_slot279 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_tag_base_slot282 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %6
  %list_load_id353 = fptoui double %4 to i32
  %7 = sext i32 %list_load_id353 to i64
  %list_value_base_slot354 = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %7
  %list_tag_base_slot357 = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %7
  %fadd556 = fadd double %0, 1.000000e+00
  br label %b32

b32:                                              ; preds = %b32.preheader, %b214
  %col_num.0 = phi double [ %fadd800, %b214 ], [ 0.000000e+00, %b32.preheader ]
  %total_num.0 = phi double [ %total_num.1, %b214 ], [ 0.000000e+00, %b32.preheader ]
  %fsub = fsub double %0, %col_num.0
  %fadd158 = fadd double %fsub, %1
  %fsub179 = fadd double %fadd158, -1.000000e+00
  %subscr_index213 = fptoui double %col_num.0 to i32
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %8 = sext i32 %subscr_index213 to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %8
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %8
  %list_value = load double, ptr %list_value_ptr, align 8
  %cmp234 = fcmp oeq double %list_value, 0.000000e+00
  br i1 %cmp234, label %b80, label %b214

b80:                                              ; preds = %b32
  %fadd = fadd double %col_num.0, %0
  %subscr_index277 = fptoui double %fadd to i32
  %list_value_base280 = load ptr, ptr %list_value_base_slot279, align 8
  %9 = sext i32 %subscr_index277 to i64
  %list_value_ptr281 = getelementptr inbounds double, ptr %list_value_base280, i64 %9
  %list_tag_base283 = load ptr, ptr %list_tag_base_slot282, align 8
  %list_tag_ptr284 = getelementptr inbounds i32, ptr %list_tag_base283, i64 %9
  %list_value285 = load double, ptr %list_value_ptr281, align 8
  %cmp309 = fcmp oeq double %list_value285, 0.000000e+00
  br i1 %cmp309, label %b96, label %b214

b96:                                              ; preds = %b80
  %subscr_index352 = fptoui double %fsub179 to i32
  %list_value_base355 = load ptr, ptr %list_value_base_slot354, align 8
  %10 = sext i32 %subscr_index352 to i64
  %list_value_ptr356 = getelementptr inbounds double, ptr %list_value_base355, i64 %10
  %list_value360 = load double, ptr %list_value_ptr356, align 8
  %cmp384 = fcmp oeq double %list_value360, 0.000000e+00
  br i1 %cmp384, label %b112, label %b214

b112:                                             ; preds = %b96
  %list_tag_base358 = load ptr, ptr %list_tag_base_slot357, align 8
  %list_tag_ptr359 = getelementptr inbounds i32, ptr %list_tag_base358, i64 %10
  store double 1.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  store double 1.000000e+00, ptr %list_value_ptr281, align 8
  store i32 0, ptr %list_tag_ptr284, align 4
  store double 1.000000e+00, ptr %list_value_ptr356, align 8
  store i32 0, ptr %list_tag_ptr359, align 4
  %call = tail call fastcc double @py_fn_solve(double %fadd556, double %1, double %2, double %3, double %4)
  %fadd631 = fadd double %total_num.0, %call
  %list_value_base682 = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr683 = getelementptr inbounds double, ptr %list_value_base682, i64 %8
  %list_tag_base685 = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr686 = getelementptr inbounds i32, ptr %list_tag_base685, i64 %8
  store double 0.000000e+00, ptr %list_value_ptr683, align 8
  store i32 0, ptr %list_tag_ptr686, align 4
  %list_value_base728 = load ptr, ptr %list_value_base_slot279, align 8
  %list_value_ptr729 = getelementptr inbounds double, ptr %list_value_base728, i64 %9
  %list_tag_base731 = load ptr, ptr %list_tag_base_slot282, align 8
  %list_tag_ptr732 = getelementptr inbounds i32, ptr %list_tag_base731, i64 %9
  store double 0.000000e+00, ptr %list_value_ptr729, align 8
  store i32 0, ptr %list_tag_ptr732, align 4
  %list_value_base774 = load ptr, ptr %list_value_base_slot354, align 8
  %list_value_ptr775 = getelementptr inbounds double, ptr %list_value_base774, i64 %10
  %list_tag_base777 = load ptr, ptr %list_tag_base_slot357, align 8
  %list_tag_ptr778 = getelementptr inbounds i32, ptr %list_tag_base777, i64 %10
  store double 0.000000e+00, ptr %list_value_ptr775, align 8
  store i32 0, ptr %list_tag_ptr778, align 4
  br label %b214

b214:                                             ; preds = %b112, %b96, %b80, %b32
  %total_num.1 = phi double [ %fadd631, %b112 ], [ %total_num.0, %b96 ], [ %total_num.0, %b80 ], [ %total_num.0, %b32 ]
  %fadd800 = fadd double %col_num.0, 1.000000e+00
  %cmp834 = fcmp olt double %fadd800, %1
  br i1 %cmp834, label %b32, label %common.ret
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %call.i.i = tail call fastcc double @py_fn_make_zeros(double 1.100000e+01)
  %call86.i.i = tail call fastcc double @py_fn_make_zeros(double 2.100000e+01)
  %call108.i.i = tail call fastcc double @py_fn_make_zeros(double 2.100000e+01)
  %call174.i.i = tail call fastcc double @py_fn_solve(double 0.000000e+00, double 1.100000e+01, double %call.i.i, double %call86.i.i, double %call108.i.i)
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %call174.i.i)
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

attributes #0 = { nofree nounwind }
attributes #1 = { nofree nosync nounwind memory(readwrite, inaccessiblemem: none) }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
