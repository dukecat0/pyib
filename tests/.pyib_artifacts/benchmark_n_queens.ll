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
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_1 = private unnamed_addr constant [6 x i8] c"False\00", align 1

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

b22:                                              ; preds = %list_table_grow_after, %list_grow_after
  %i_num.0 = phi double [ %fadd, %list_grow_after ], [ 0.000000e+00, %list_table_grow_after ]
  %list_length_ptr_base81 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr82 = getelementptr inbounds i32, ptr %list_length_ptr_base81, i64 %1
  %list_len = load i32, ptr %list_length_ptr82, align 4
  %list_capacity_ptr_base83 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr84 = getelementptr inbounds i32, ptr %list_capacity_ptr_base83, i64 %1
  %list_capacity = load i32, ptr %list_capacity_ptr84, align 4
  %list_needs_growth.not = icmp ult i32 %list_len, %list_capacity
  br i1 %list_needs_growth.not, label %list_grow_after, label %list_grow

b86:                                              ; preds = %list_grow_after, %list_table_grow_after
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
  br i1 %cmp, label %b22, label %b86

list_grow:                                        ; preds = %b22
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

list_grow_after:                                  ; preds = %list_grow, %b22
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
  br i1 %cmp157, label %b22, label %b86
}

; Function Attrs: nofree nosync nounwind memory(readwrite, inaccessiblemem: none)
define internal fastcc double @py_fn_solve(double %0, double %1, double %2, double %3, double %4) unnamed_addr #1 {
entry:
  %cmp = fcmp oeq double %0, %1
  br i1 %cmp, label %common.ret, label %b18

common.ret:                                       ; preds = %b252, %b18, %entry
  %common.ret.op = phi double [ 1.000000e+00, %entry ], [ 0.000000e+00, %b18 ], [ %total_num.1, %b252 ]
  ret double %common.ret.op

b18:                                              ; preds = %entry
  %cmp77 = fcmp ogt double %1, 0.000000e+00
  br i1 %cmp77, label %b38.preheader, label %common.ret

b38.preheader:                                    ; preds = %b18
  %list_load_id = fptoui double %2 to i32
  %5 = sext i32 %list_load_id to i64
  %list_load_id288 = fptoui double %3 to i32
  %6 = sext i32 %list_load_id288 to i64
  %list_load_id365 = fptoui double %4 to i32
  %7 = sext i32 %list_load_id365 to i64
  %fadd576 = fadd double %0, 1.000000e+00
  br label %b38

b38:                                              ; preds = %b38.preheader, %b252
  %col_num.0 = phi double [ %fadd826, %b252 ], [ 0.000000e+00, %b38.preheader ]
  %total_num.0 = phi double [ %total_num.1, %b252 ], [ 0.000000e+00, %b38.preheader ]
  %fsub = fsub double %0, %col_num.0
  %fadd168 = fadd double %fsub, %1
  %fsub189 = fadd double %fadd168, -1.000000e+00
  %subscr_index223 = fptoui double %col_num.0 to i32
  %list_value_base_slot_base = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %5
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %8 = sext i32 %subscr_index223 to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %8
  %list_tag_base_slot_base = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot = getelementptr inbounds ptr, ptr %list_tag_base_slot_base, i64 %5
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %8
  %list_value = load double, ptr %list_value_ptr, align 8
  %cmp244 = fcmp oeq double %list_value, 0.000000e+00
  br i1 %cmp244, label %b94, label %b252

b94:                                              ; preds = %b38
  %fadd = fadd double %col_num.0, %0
  %subscr_index287 = fptoui double %fadd to i32
  %list_value_base_slot290 = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %6
  %list_value_base291 = load ptr, ptr %list_value_base_slot290, align 8
  %9 = sext i32 %subscr_index287 to i64
  %list_value_ptr292 = getelementptr inbounds double, ptr %list_value_base291, i64 %9
  %list_tag_base_slot294 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base, i64 %6
  %list_value297 = load double, ptr %list_value_ptr292, align 8
  %cmp321 = fcmp oeq double %list_value297, 0.000000e+00
  br i1 %cmp321, label %b118, label %b252

b118:                                             ; preds = %b94
  %subscr_index364 = fptoui double %fsub189 to i32
  %list_value_base_slot367 = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %7
  %list_value_base368 = load ptr, ptr %list_value_base_slot367, align 8
  %10 = sext i32 %subscr_index364 to i64
  %list_value_ptr369 = getelementptr inbounds double, ptr %list_value_base368, i64 %10
  %list_value374 = load double, ptr %list_value_ptr369, align 8
  %cmp398 = fcmp oeq double %list_value374, 0.000000e+00
  br i1 %cmp398, label %b142, label %b252

b142:                                             ; preds = %b118
  %list_tag_base_slot371 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base, i64 %7
  store double 1.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_value_base495 = load ptr, ptr %list_value_base_slot290, align 8
  %list_value_ptr496 = getelementptr inbounds double, ptr %list_value_base495, i64 %9
  %list_tag_base499 = load ptr, ptr %list_tag_base_slot294, align 8
  %list_tag_ptr500 = getelementptr inbounds i32, ptr %list_tag_base499, i64 %9
  store double 1.000000e+00, ptr %list_value_ptr496, align 8
  store i32 0, ptr %list_tag_ptr500, align 4
  %list_value_base543 = load ptr, ptr %list_value_base_slot367, align 8
  %list_value_ptr544 = getelementptr inbounds double, ptr %list_value_base543, i64 %10
  %list_tag_base547 = load ptr, ptr %list_tag_base_slot371, align 8
  %list_tag_ptr548 = getelementptr inbounds i32, ptr %list_tag_base547, i64 %10
  store double 1.000000e+00, ptr %list_value_ptr544, align 8
  store i32 0, ptr %list_tag_ptr548, align 4
  %call = tail call fastcc double @py_fn_solve(double %fadd576, double %1, double %2, double %3, double %4)
  %fadd651 = fadd double %total_num.0, %call
  %list_value_base_slot_base701 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot702 = getelementptr inbounds ptr, ptr %list_value_base_slot_base701, i64 %5
  %list_value_base703 = load ptr, ptr %list_value_base_slot702, align 8
  %list_value_ptr704 = getelementptr inbounds double, ptr %list_value_base703, i64 %8
  %list_tag_base_slot_base705 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot706 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base705, i64 %5
  %list_tag_base707 = load ptr, ptr %list_tag_base_slot706, align 8
  %list_tag_ptr708 = getelementptr inbounds i32, ptr %list_tag_base707, i64 %8
  store double 0.000000e+00, ptr %list_value_ptr704, align 8
  store i32 0, ptr %list_tag_ptr708, align 4
  %list_value_base_slot750 = getelementptr inbounds ptr, ptr %list_value_base_slot_base701, i64 %6
  %list_value_base751 = load ptr, ptr %list_value_base_slot750, align 8
  %list_value_ptr752 = getelementptr inbounds double, ptr %list_value_base751, i64 %9
  %list_tag_base_slot754 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base705, i64 %6
  %list_tag_base755 = load ptr, ptr %list_tag_base_slot754, align 8
  %list_tag_ptr756 = getelementptr inbounds i32, ptr %list_tag_base755, i64 %9
  store double 0.000000e+00, ptr %list_value_ptr752, align 8
  store i32 0, ptr %list_tag_ptr756, align 4
  %list_value_base_slot798 = getelementptr inbounds ptr, ptr %list_value_base_slot_base701, i64 %7
  %list_value_base799 = load ptr, ptr %list_value_base_slot798, align 8
  %list_value_ptr800 = getelementptr inbounds double, ptr %list_value_base799, i64 %10
  %list_tag_base_slot802 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base705, i64 %7
  %list_tag_base803 = load ptr, ptr %list_tag_base_slot802, align 8
  %list_tag_ptr804 = getelementptr inbounds i32, ptr %list_tag_base803, i64 %10
  store double 0.000000e+00, ptr %list_value_ptr800, align 8
  store i32 0, ptr %list_tag_ptr804, align 4
  br label %b252

b252:                                             ; preds = %b142, %b118, %b94, %b38
  %total_num.1 = phi double [ %fadd651, %b142 ], [ %total_num.0, %b118 ], [ %total_num.0, %b94 ], [ %total_num.0, %b38 ]
  %fadd826 = fadd double %col_num.0, 1.000000e+00
  %cmp860 = fcmp olt double %fadd826, %1
  br i1 %cmp860, label %b38, label %common.ret
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 16)
  %string_lengths_alloc = tail call ptr @malloc(i32 8)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 5, ptr %string_init_len_slot2, align 4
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
