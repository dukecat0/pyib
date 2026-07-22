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
@str_data_0 = private unnamed_addr constant [11 x i8] c"make_zeros\00", align 1
@str_data_1 = private unnamed_addr constant [6 x i8] c"solve\00", align 1
@str_data_2 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@str_data_3 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_4 = private unnamed_addr constant [6 x i8] c"False\00", align 1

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

b16:                                              ; preds = %list_table_grow_after, %list_grow_after
  %i_num.0173 = phi double [ %fadd, %list_grow_after ], [ 0.000000e+00, %list_table_grow_after ]
  %list_length_ptr_base81 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr82 = getelementptr inbounds i32, ptr %list_length_ptr_base81, i64 %1
  %list_len = load i32, ptr %list_length_ptr82, align 4
  %list_capacity_ptr_base83 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr84 = getelementptr inbounds i32, ptr %list_capacity_ptr_base83, i64 %1
  %list_capacity = load i32, ptr %list_capacity_ptr84, align 4
  %list_needs_growth.not = icmp ult i32 %list_len, %list_capacity
  br i1 %list_needs_growth.not, label %list_grow_after, label %list_grow

b36:                                              ; preds = %list_grow_after, %list_table_grow_after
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
  %cmp172 = fcmp ogt double %0, 0.000000e+00
  br i1 %cmp172, label %b16, label %b36

list_grow:                                        ; preds = %b16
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

list_grow_after:                                  ; preds = %list_grow, %b16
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
  %fadd = fadd double %i_num.0173, 1.000000e+00
  %cmp = fcmp olt double %fadd, %0
  br i1 %cmp, label %b16, label %b36
}

; Function Attrs: nofree nosync nounwind memory(readwrite, inaccessiblemem: none)
define internal fastcc double @py_fn_solve(double %0, double %1, double %2, double %3, double %4) unnamed_addr #1 {
entry:
  %cmp = fcmp oeq double %0, %1
  br i1 %cmp, label %common.ret, label %b20.preheader

b20.preheader:                                    ; preds = %entry
  %cmp771005 = fcmp ogt double %1, 0.000000e+00
  br i1 %cmp771005, label %b28.lr.ph, label %common.ret

b28.lr.ph:                                        ; preds = %b20.preheader
  %list_load_id = fptoui double %2 to i32
  %5 = sext i32 %list_load_id to i64
  %list_load_id288 = fptoui double %3 to i32
  %6 = sext i32 %list_load_id288 to i64
  %list_load_id365 = fptoui double %4 to i32
  %7 = sext i32 %list_load_id365 to i64
  %fadd576 = fadd double %0, 1.000000e+00
  br label %b28

common.ret:                                       ; preds = %b160, %b20.preheader, %entry
  %common.ret.op = phi double [ 1.000000e+00, %entry ], [ 0.000000e+00, %b20.preheader ], [ %total_num.1, %b160 ]
  ret double %common.ret.op

b28:                                              ; preds = %b28.lr.ph, %b160
  %total_num.01007 = phi double [ 0.000000e+00, %b28.lr.ph ], [ %total_num.1, %b160 ]
  %col_num.01006 = phi double [ 0.000000e+00, %b28.lr.ph ], [ %fadd826, %b160 ]
  %fsub = fsub double %0, %col_num.01006
  %fadd168 = fadd double %1, %fsub
  %fsub189 = fadd double %fadd168, -1.000000e+00
  %subscr_index223 = fptoui double %col_num.01006 to i32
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
  br i1 %cmp244, label %b64, label %b160

b64:                                              ; preds = %b28
  %fadd = fadd double %0, %col_num.01006
  %subscr_index287 = fptoui double %fadd to i32
  %list_value_base_slot290 = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %6
  %list_value_base291 = load ptr, ptr %list_value_base_slot290, align 8
  %9 = sext i32 %subscr_index287 to i64
  %list_value_ptr292 = getelementptr inbounds double, ptr %list_value_base291, i64 %9
  %list_tag_base_slot294 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base, i64 %6
  %list_value297 = load double, ptr %list_value_ptr292, align 8
  %cmp321 = fcmp oeq double %list_value297, 0.000000e+00
  br i1 %cmp321, label %b76, label %b160

b76:                                              ; preds = %b64
  %subscr_index364 = fptoui double %fsub189 to i32
  %list_value_base_slot367 = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %7
  %list_value_base368 = load ptr, ptr %list_value_base_slot367, align 8
  %10 = sext i32 %subscr_index364 to i64
  %list_value_ptr369 = getelementptr inbounds double, ptr %list_value_base368, i64 %10
  %list_value374 = load double, ptr %list_value_ptr369, align 8
  %cmp398 = fcmp oeq double %list_value374, 0.000000e+00
  br i1 %cmp398, label %b88, label %b160

b88:                                              ; preds = %b76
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
  %fadd651 = fadd double %total_num.01007, %call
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
  br label %b160

b160:                                             ; preds = %b88, %b76, %b64, %b28
  %total_num.1 = phi double [ %fadd651, %b88 ], [ %total_num.01007, %b76 ], [ %total_num.01007, %b64 ], [ %total_num.01007, %b28 ]
  %fadd826 = fadd double %col_num.01006, 1.000000e+00
  %cmp77 = fcmp olt double %fadd826, %1
  br i1 %cmp77, label %b28, label %common.ret
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 40)
  %string_lengths_alloc = tail call ptr @malloc(i32 20)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 10, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 5, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 4, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 24
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 12
  store i32 4, ptr %string_init_len_slot6, align 4
  %string_init_ptr_slot7 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 32
  store ptr @str_data_4, ptr %string_init_ptr_slot7, align 8
  %string_init_len_slot8 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 16
  store i32 5, ptr %string_init_len_slot8, align 4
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
