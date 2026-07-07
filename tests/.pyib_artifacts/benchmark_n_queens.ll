; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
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
  %list_table_capacity = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not = icmp ult i32 %list_id, %list_table_capacity
  br i1 %list_table_needs_growth.not, label %list_table_grow_after, label %list_table_grow

b20:                                              ; preds = %list_table_grow_after, %list_grow_after
  %i_num.0 = phi double [ %fadd, %list_grow_after ], [ 0.000000e+00, %list_table_grow_after ]
  %list_length_ptr_base81 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr82 = getelementptr inbounds i32, ptr %list_length_ptr_base81, i64 %1
  %list_len = load i32, ptr %list_length_ptr82, align 4
  %list_capacity_ptr_base83 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr84 = getelementptr inbounds i32, ptr %list_capacity_ptr_base83, i64 %1
  %list_capacity = load i32, ptr %list_capacity_ptr84, align 4
  %list_needs_growth.not = icmp ult i32 %list_len, %list_capacity
  br i1 %list_needs_growth.not, label %list_grow_after, label %list_grow

b76:                                              ; preds = %list_grow_after, %list_table_grow_after
  %seq_id_f64 = uitofp i32 %list_id to double
  ret double %seq_id_f64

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
  %cmp = fcmp ogt double %0, 0.000000e+00
  br i1 %cmp, label %b20, label %b76

list_grow:                                        ; preds = %b20
  %list_capacity_doubled = shl i32 %list_capacity, 1
  %list_required_capacity = add i32 %list_len, 1
  %list_new_capacity = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled, i32 %list_required_capacity)
  %list_value_bytes = shl i32 %list_new_capacity, 3
  %list_tag_bytes = shl i32 %list_new_capacity, 2
  %list_value_base_slot_base85 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot86 = getelementptr inbounds ptr, ptr %list_value_base_slot_base85, i64 %1
  %list_tag_base_slot_base87 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot88 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base87, i64 %1
  %old_list_values = load ptr, ptr %list_value_base_slot86, align 8
  %old_list_tags = load ptr, ptr %list_tag_base_slot88, align 8
  %new_list_values = tail call ptr @realloc(ptr %old_list_values, i32 %list_value_bytes)
  %new_list_tags = tail call ptr @realloc(ptr %old_list_tags, i32 %list_tag_bytes)
  store ptr %new_list_values, ptr %list_value_base_slot86, align 8
  store ptr %new_list_tags, ptr %list_tag_base_slot88, align 8
  store i32 %list_new_capacity, ptr %list_capacity_ptr84, align 4
  br label %list_grow_after

list_grow_after:                                  ; preds = %list_grow, %b20
  %list_value_base_slot_base89 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot90 = getelementptr inbounds ptr, ptr %list_value_base_slot_base89, i64 %1
  %list_value_base = load ptr, ptr %list_value_base_slot90, align 8
  %2 = sext i32 %list_len to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %2
  %list_tag_base_slot_base91 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot92 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base91, i64 %1
  %list_tag_base = load ptr, ptr %list_tag_base_slot92, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %2
  store double 0.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr82, align 4
  %fadd = fadd double %i_num.0, 1.000000e+00
  %cmp157 = fcmp olt double %fadd, %0
  br i1 %cmp157, label %b20, label %b76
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
  %list_load_id278 = fptoui double %3 to i32
  %6 = sext i32 %list_load_id278 to i64
  %list_load_id355 = fptoui double %4 to i32
  %7 = sext i32 %list_load_id355 to i64
  %fadd566 = fadd double %0, 1.000000e+00
  br label %b32

b32:                                              ; preds = %b32.preheader, %b214
  %col_num.0 = phi double [ %fadd816, %b214 ], [ 0.000000e+00, %b32.preheader ]
  %total_num.0 = phi double [ %total_num.1, %b214 ], [ 0.000000e+00, %b32.preheader ]
  %fsub = fsub double %0, %col_num.0
  %fadd158 = fadd double %fsub, %1
  %fsub179 = fadd double %fadd158, -1.000000e+00
  %subscr_index213 = fptoui double %col_num.0 to i32
  %list_value_base_slot_base = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %5
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %8 = sext i32 %subscr_index213 to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %8
  %list_tag_base_slot_base = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot = getelementptr inbounds ptr, ptr %list_tag_base_slot_base, i64 %5
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %8
  %list_value = load double, ptr %list_value_ptr, align 8
  %cmp234 = fcmp oeq double %list_value, 0.000000e+00
  br i1 %cmp234, label %b80, label %b214

b80:                                              ; preds = %b32
  %fadd = fadd double %col_num.0, %0
  %subscr_index277 = fptoui double %fadd to i32
  %list_value_base_slot280 = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %6
  %list_value_base281 = load ptr, ptr %list_value_base_slot280, align 8
  %9 = sext i32 %subscr_index277 to i64
  %list_value_ptr282 = getelementptr inbounds double, ptr %list_value_base281, i64 %9
  %list_tag_base_slot284 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base, i64 %6
  %list_value287 = load double, ptr %list_value_ptr282, align 8
  %cmp311 = fcmp oeq double %list_value287, 0.000000e+00
  br i1 %cmp311, label %b96, label %b214

b96:                                              ; preds = %b80
  %subscr_index354 = fptoui double %fsub179 to i32
  %list_value_base_slot357 = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %7
  %list_value_base358 = load ptr, ptr %list_value_base_slot357, align 8
  %10 = sext i32 %subscr_index354 to i64
  %list_value_ptr359 = getelementptr inbounds double, ptr %list_value_base358, i64 %10
  %list_value364 = load double, ptr %list_value_ptr359, align 8
  %cmp388 = fcmp oeq double %list_value364, 0.000000e+00
  br i1 %cmp388, label %b112, label %b214

b112:                                             ; preds = %b96
  %list_tag_base_slot361 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base, i64 %7
  store double 1.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_value_base485 = load ptr, ptr %list_value_base_slot280, align 8
  %list_value_ptr486 = getelementptr inbounds double, ptr %list_value_base485, i64 %9
  %list_tag_base489 = load ptr, ptr %list_tag_base_slot284, align 8
  %list_tag_ptr490 = getelementptr inbounds i32, ptr %list_tag_base489, i64 %9
  store double 1.000000e+00, ptr %list_value_ptr486, align 8
  store i32 0, ptr %list_tag_ptr490, align 4
  %list_value_base533 = load ptr, ptr %list_value_base_slot357, align 8
  %list_value_ptr534 = getelementptr inbounds double, ptr %list_value_base533, i64 %10
  %list_tag_base537 = load ptr, ptr %list_tag_base_slot361, align 8
  %list_tag_ptr538 = getelementptr inbounds i32, ptr %list_tag_base537, i64 %10
  store double 1.000000e+00, ptr %list_value_ptr534, align 8
  store i32 0, ptr %list_tag_ptr538, align 4
  %call = tail call fastcc double @py_fn_solve(double %fadd566, double %1, double %2, double %3, double %4)
  %fadd641 = fadd double %total_num.0, %call
  %list_value_base_slot_base691 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot692 = getelementptr inbounds ptr, ptr %list_value_base_slot_base691, i64 %5
  %list_value_base693 = load ptr, ptr %list_value_base_slot692, align 8
  %list_value_ptr694 = getelementptr inbounds double, ptr %list_value_base693, i64 %8
  %list_tag_base_slot_base695 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot696 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base695, i64 %5
  %list_tag_base697 = load ptr, ptr %list_tag_base_slot696, align 8
  %list_tag_ptr698 = getelementptr inbounds i32, ptr %list_tag_base697, i64 %8
  store double 0.000000e+00, ptr %list_value_ptr694, align 8
  store i32 0, ptr %list_tag_ptr698, align 4
  %list_value_base_slot740 = getelementptr inbounds ptr, ptr %list_value_base_slot_base691, i64 %6
  %list_value_base741 = load ptr, ptr %list_value_base_slot740, align 8
  %list_value_ptr742 = getelementptr inbounds double, ptr %list_value_base741, i64 %9
  %list_tag_base_slot744 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base695, i64 %6
  %list_tag_base745 = load ptr, ptr %list_tag_base_slot744, align 8
  %list_tag_ptr746 = getelementptr inbounds i32, ptr %list_tag_base745, i64 %9
  store double 0.000000e+00, ptr %list_value_ptr742, align 8
  store i32 0, ptr %list_tag_ptr746, align 4
  %list_value_base_slot788 = getelementptr inbounds ptr, ptr %list_value_base_slot_base691, i64 %7
  %list_value_base789 = load ptr, ptr %list_value_base_slot788, align 8
  %list_value_ptr790 = getelementptr inbounds double, ptr %list_value_base789, i64 %10
  %list_tag_base_slot792 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base695, i64 %7
  %list_tag_base793 = load ptr, ptr %list_tag_base_slot792, align 8
  %list_tag_ptr794 = getelementptr inbounds i32, ptr %list_tag_base793, i64 %10
  store double 0.000000e+00, ptr %list_value_ptr790, align 8
  store i32 0, ptr %list_tag_ptr794, align 4
  br label %b214

b214:                                             ; preds = %b112, %b96, %b80, %b32
  %total_num.1 = phi double [ %fadd641, %b112 ], [ %total_num.0, %b96 ], [ %total_num.0, %b80 ], [ %total_num.0, %b32 ]
  %fadd816 = fadd double %col_num.0, 1.000000e+00
  %cmp850 = fcmp olt double %fadd816, %1
  br i1 %cmp850, label %b32, label %common.ret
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
