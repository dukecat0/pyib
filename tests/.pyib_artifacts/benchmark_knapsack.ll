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
@str_data_0 = private unnamed_addr constant [11 x i8] c"best_value\00", align 1
@str_data_1 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@str_data_2 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_3 = private unnamed_addr constant [6 x i8] c"False\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

; Function Attrs: nofree
declare void @exit(i32) local_unnamed_addr #1

; Function Attrs: nofree
define internal fastcc double @py_fn_best_value(double %0, i32 %1, double %2, double %3, double %4) unnamed_addr #1 {
entry:
  %cmp = fcmp ugt double %2, 0.000000e+00
  br i1 %cmp, label %b12, label %common.ret

common.ret:                                       ; preds = %subscr_index, %b62, %b100, %b12, %entry
  %common.ret.op = phi double [ 0.000000e+00, %entry ], [ 0.000000e+00, %b12 ], [ %fadd398, %b100 ], [ %call, %b62 ], [ %call, %subscr_index ]
  ret double %common.ret.op

b12:                                              ; preds = %entry
  %list_len_id = fptoui double %3 to i32
  %list_length_ptr_base = load ptr, ptr @pyib_list_lengths, align 8
  %5 = sext i32 %list_len_id to i64
  %list_length_ptr = getelementptr inbounds i32, ptr %list_length_ptr_base, i64 %5
  %list_len = load i32, ptr %list_length_ptr, align 4
  %len_f64 = uitofp i32 %list_len to double
  %cmp67 = fcmp oeq double %0, %len_f64
  br i1 %cmp67, label %common.ret, label %b28

b28:                                              ; preds = %b12
  %fadd = fadd double %0, 1.000000e+00
  %call = tail call fastcc double @py_fn_best_value(double %fadd, i32 0, double %2, double %3, double %4)
  %subscr_is_slice = icmp eq i32 %1, 3
  br i1 %subscr_is_slice, label %subscr_slice, label %subscr_index

b62:                                              ; preds = %subscr_index
  %list_load_id273 = fptoui double %4 to i32
  %6 = sext i32 %list_load_id273 to i64
  %list_value_base_slot275 = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %6
  %list_value_base276 = load ptr, ptr %list_value_base_slot275, align 8
  %list_value_ptr277 = getelementptr inbounds double, ptr %list_value_base276, i64 %7
  %list_value282 = load double, ptr %list_value_ptr277, align 8
  %fsub = fsub double %2, %list_value
  %call381 = tail call fastcc double @py_fn_best_value(double %fadd, i32 0, double %fsub, double %3, double %4)
  %fadd398 = fadd double %list_value282, %call381
  %cmp433 = fcmp ogt double %fadd398, %call
  br i1 %cmp433, label %b100, label %common.ret

b100:                                             ; preds = %b62
  br label %common.ret

subscr_slice:                                     ; preds = %b28
  tail call void @exit(i32 1) #3
  unreachable

subscr_index:                                     ; preds = %b28
  %subscr_index194 = fptoui double %0 to i32
  %list_value_base_slot_base = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %5
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %7 = sext i32 %subscr_index194 to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %7
  %list_value = load double, ptr %list_value_ptr, align 8
  %cmp229 = fcmp ugt double %list_value, %2
  br i1 %cmp229, label %common.ret, label %b62
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 32)
  %string_lengths_alloc = tail call ptr @malloc(i32 16)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 10, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 4, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 4, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 24
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 12
  store i32 5, ptr %string_init_len_slot6, align 4
  %list_id.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i.i = add i32 %list_id.i.i, 1
  store i32 %next_list_id.i.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i.i = icmp ult i32 %list_id.i.i, %list_table_capacity.i.i
  br i1 %list_table_needs_growth.not.i.i, label %list_table_grow_after.i.i, label %list_table_grow.i.i

list_table_grow.i.i:                              ; preds = %entry
  %list_table_is_empty.i.i = icmp eq i32 %list_table_capacity.i.i, 0
  %list_table_doubled.i.i = shl i32 %list_table_capacity.i.i, 1
  %list_table_new_capacity.i.i = select i1 %list_table_is_empty.i.i, i32 256, i32 %list_table_doubled.i.i
  %list_table_ptr_bytes.i.i = shl i32 %list_table_new_capacity.i.i, 3
  %list_table_i32_bytes.i.i = shl i32 %list_table_new_capacity.i.i, 2
  %list_table_old.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new.i.i = tail call ptr @realloc(ptr %list_table_old.i.i, i32 %list_table_ptr_bytes.i.i)
  store ptr %list_table_new.i.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2.i.i = tail call ptr @realloc(ptr %list_table_old1.i.i, i32 %list_table_ptr_bytes.i.i)
  store ptr %list_table_new2.i.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4.i.i = tail call ptr @realloc(ptr %list_table_old3.i.i, i32 %list_table_i32_bytes.i.i)
  store ptr %list_table_new4.i.i, ptr @pyib_list_lengths, align 8
  %list_table_old5.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6.i.i = tail call ptr @realloc(ptr %list_table_old5.i.i, i32 %list_table_i32_bytes.i.i)
  store ptr %list_table_new6.i.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity.i.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after.i.i

list_table_grow_after.i.i:                        ; preds = %list_table_grow.i.i, %entry
  %list_length_ptr_base.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %0 = sext i32 %list_id.i.i to i64
  %list_length_ptr.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base.i.i, i64 %0
  store i32 0, ptr %list_length_ptr.i.i, align 4
  %list_capacity_ptr_base.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base.i.i, i64 %0
  store i32 8, ptr %list_capacity_ptr.i.i, align 4
  %list_values_alloc.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base.i.i, i64 %0
  %list_tag_base_slot_base.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base.i.i, i64 %0
  store ptr %list_values_alloc.i.i, ptr %list_value_base_slot.i.i, align 8
  store ptr %list_tags_alloc.i.i, ptr %list_tag_base_slot.i.i, align 8
  %list_id8.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9.i.i = add i32 %list_id8.i.i, 1
  store i32 %next_list_id9.i.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity10.i.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth11.not.i.i = icmp ult i32 %list_id8.i.i, %list_table_capacity10.i.i
  br i1 %list_table_needs_growth11.not.i.i, label %list_table_grow_after13.i.i, label %list_table_grow12.i.i

list_table_grow12.i.i:                            ; preds = %list_table_grow_after.i.i
  %list_table_is_empty14.i.i = icmp eq i32 %list_table_capacity10.i.i, 0
  %list_table_doubled15.i.i = shl i32 %list_table_capacity10.i.i, 1
  %list_table_new_capacity16.i.i = select i1 %list_table_is_empty14.i.i, i32 256, i32 %list_table_doubled15.i.i
  %list_table_ptr_bytes17.i.i = shl i32 %list_table_new_capacity16.i.i, 3
  %list_table_i32_bytes18.i.i = shl i32 %list_table_new_capacity16.i.i, 2
  %list_table_new20.i.i = tail call ptr @realloc(ptr %list_value_base_slot_base.i.i, i32 %list_table_ptr_bytes17.i.i)
  store ptr %list_table_new20.i.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old21.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new22.i.i = tail call ptr @realloc(ptr %list_table_old21.i.i, i32 %list_table_ptr_bytes17.i.i)
  store ptr %list_table_new22.i.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old23.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new24.i.i = tail call ptr @realloc(ptr %list_table_old23.i.i, i32 %list_table_i32_bytes18.i.i)
  store ptr %list_table_new24.i.i, ptr @pyib_list_lengths, align 8
  %list_table_old25.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new26.i.i = tail call ptr @realloc(ptr %list_table_old25.i.i, i32 %list_table_i32_bytes18.i.i)
  store ptr %list_table_new26.i.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity16.i.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after13.i.i

list_table_grow_after13.i.i:                      ; preds = %list_table_grow12.i.i, %list_table_grow_after.i.i
  %list_length_ptr_base27.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %1 = sext i32 %list_id8.i.i to i64
  %list_length_ptr28.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base27.i.i, i64 %1
  store i32 0, ptr %list_length_ptr28.i.i, align 4
  %list_capacity_ptr_base29.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr30.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base29.i.i, i64 %1
  store i32 8, ptr %list_capacity_ptr30.i.i, align 4
  %list_values_alloc31.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc32.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base33.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot34.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base33.i.i, i64 %1
  %list_tag_base_slot_base35.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot36.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base35.i.i, i64 %1
  store ptr %list_values_alloc31.i.i, ptr %list_value_base_slot34.i.i, align 8
  store ptr %list_tags_alloc32.i.i, ptr %list_tag_base_slot36.i.i, align 8
  %list_length_ptr_base37.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr38.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base37.i.i, i64 %1
  %list_len.i.i = load i32, ptr %list_length_ptr38.i.i, align 4
  %list_capacity_ptr_base39.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr40.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base39.i.i, i64 %1
  %list_capacity.i.i = load i32, ptr %list_capacity_ptr40.i.i, align 4
  %list_needs_growth.not.i.i = icmp ult i32 %list_len.i.i, %list_capacity.i.i
  br i1 %list_needs_growth.not.i.i, label %list_grow_after.i.i, label %list_grow.i.i

list_grow.i.i:                                    ; preds = %list_table_grow_after13.i.i
  %list_capacity_doubled.i.i = shl i32 %list_capacity.i.i, 1
  %list_required_capacity.i.i = add i32 %list_len.i.i, 1
  %list_new_capacity.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i.i, i32 %list_required_capacity.i.i)
  %list_value_bytes.i.i = shl i32 %list_new_capacity.i.i, 3
  %list_tag_bytes.i.i = shl i32 %list_new_capacity.i.i, 2
  %old_list_values.i.i = load ptr, ptr %list_value_base_slot34.i.i, align 8
  %new_list_values.i.i = tail call ptr @realloc(ptr %old_list_values.i.i, i32 %list_value_bytes.i.i)
  %new_list_tags.i.i = tail call ptr @realloc(ptr %list_tags_alloc32.i.i, i32 %list_tag_bytes.i.i)
  store ptr %new_list_values.i.i, ptr %list_value_base_slot34.i.i, align 8
  store ptr %new_list_tags.i.i, ptr %list_tag_base_slot36.i.i, align 8
  store i32 %list_new_capacity.i.i, ptr %list_capacity_ptr40.i.i, align 4
  br label %list_grow_after.i.i

list_grow_after.i.i:                              ; preds = %list_grow.i.i, %list_table_grow_after13.i.i
  %list_value_base_slot_base45.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot46.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base45.i.i, i64 %1
  %list_value_base.i.i = load ptr, ptr %list_value_base_slot46.i.i, align 8
  %2 = sext i32 %list_len.i.i to i64
  %list_value_ptr.i.i = getelementptr inbounds double, ptr %list_value_base.i.i, i64 %2
  %list_tag_base_slot_base47.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot48.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base47.i.i, i64 %1
  %list_tag_base.i.i = load ptr, ptr %list_tag_base_slot48.i.i, align 8
  %list_tag_ptr.i.i = getelementptr inbounds i32, ptr %list_tag_base.i.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr.i.i, align 8
  store i32 0, ptr %list_tag_ptr.i.i, align 4
  %list_len_inc.i.i = add i32 %list_len.i.i, 1
  store i32 %list_len_inc.i.i, ptr %list_length_ptr38.i.i, align 4
  %list_length_ptr_base50.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr51.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base50.i.i, i64 %1
  %list_len52.i.i = load i32, ptr %list_length_ptr51.i.i, align 4
  %list_capacity_ptr_base54.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr55.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base54.i.i, i64 %1
  %list_capacity56.i.i = load i32, ptr %list_capacity_ptr55.i.i, align 4
  %list_needs_growth57.not.i.i = icmp ult i32 %list_len52.i.i, %list_capacity56.i.i
  br i1 %list_needs_growth57.not.i.i, label %list_grow_after59.i.i, label %list_grow58.i.i

list_grow58.i.i:                                  ; preds = %list_grow_after.i.i
  %list_capacity_doubled60.i.i = shl i32 %list_capacity56.i.i, 1
  %list_required_capacity61.i.i = add i32 %list_len52.i.i, 1
  %list_new_capacity63.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled60.i.i, i32 %list_required_capacity61.i.i)
  %list_value_bytes64.i.i = shl i32 %list_new_capacity63.i.i, 3
  %list_tag_bytes65.i.i = shl i32 %list_new_capacity63.i.i, 2
  %old_list_values70.i.i = load ptr, ptr %list_value_base_slot46.i.i, align 8
  %old_list_tags71.i.i = load ptr, ptr %list_tag_base_slot48.i.i, align 8
  %new_list_values72.i.i = tail call ptr @realloc(ptr %old_list_values70.i.i, i32 %list_value_bytes64.i.i)
  %new_list_tags73.i.i = tail call ptr @realloc(ptr %old_list_tags71.i.i, i32 %list_tag_bytes65.i.i)
  store ptr %new_list_values72.i.i, ptr %list_value_base_slot46.i.i, align 8
  store ptr %new_list_tags73.i.i, ptr %list_tag_base_slot48.i.i, align 8
  store i32 %list_new_capacity63.i.i, ptr %list_capacity_ptr55.i.i, align 4
  br label %list_grow_after59.i.i

list_grow_after59.i.i:                            ; preds = %list_grow58.i.i, %list_grow_after.i.i
  %list_value_base_slot_base75.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot76.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base75.i.i, i64 %1
  %list_value_base77.i.i = load ptr, ptr %list_value_base_slot76.i.i, align 8
  %3 = sext i32 %list_len52.i.i to i64
  %list_value_ptr78.i.i = getelementptr inbounds double, ptr %list_value_base77.i.i, i64 %3
  %list_tag_base_slot_base79.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot80.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base79.i.i, i64 %1
  %list_tag_base81.i.i = load ptr, ptr %list_tag_base_slot80.i.i, align 8
  %list_tag_ptr82.i.i = getelementptr inbounds i32, ptr %list_tag_base81.i.i, i64 %3
  store double 5.000000e+00, ptr %list_value_ptr78.i.i, align 8
  store i32 0, ptr %list_tag_ptr82.i.i, align 4
  %list_len_inc83.i.i = add i32 %list_len52.i.i, 1
  store i32 %list_len_inc83.i.i, ptr %list_length_ptr51.i.i, align 4
  %list_length_ptr_base85.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr86.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base85.i.i, i64 %1
  %list_len87.i.i = load i32, ptr %list_length_ptr86.i.i, align 4
  %list_capacity_ptr_base89.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr90.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base89.i.i, i64 %1
  %list_capacity91.i.i = load i32, ptr %list_capacity_ptr90.i.i, align 4
  %list_needs_growth92.not.i.i = icmp ult i32 %list_len87.i.i, %list_capacity91.i.i
  br i1 %list_needs_growth92.not.i.i, label %list_grow_after94.i.i, label %list_grow93.i.i

list_grow93.i.i:                                  ; preds = %list_grow_after59.i.i
  %list_capacity_doubled95.i.i = shl i32 %list_capacity91.i.i, 1
  %list_required_capacity96.i.i = add i32 %list_len87.i.i, 1
  %list_new_capacity98.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled95.i.i, i32 %list_required_capacity96.i.i)
  %list_value_bytes99.i.i = shl i32 %list_new_capacity98.i.i, 3
  %list_tag_bytes100.i.i = shl i32 %list_new_capacity98.i.i, 2
  %old_list_values105.i.i = load ptr, ptr %list_value_base_slot76.i.i, align 8
  %old_list_tags106.i.i = load ptr, ptr %list_tag_base_slot80.i.i, align 8
  %new_list_values107.i.i = tail call ptr @realloc(ptr %old_list_values105.i.i, i32 %list_value_bytes99.i.i)
  %new_list_tags108.i.i = tail call ptr @realloc(ptr %old_list_tags106.i.i, i32 %list_tag_bytes100.i.i)
  store ptr %new_list_values107.i.i, ptr %list_value_base_slot76.i.i, align 8
  store ptr %new_list_tags108.i.i, ptr %list_tag_base_slot80.i.i, align 8
  store i32 %list_new_capacity98.i.i, ptr %list_capacity_ptr90.i.i, align 4
  br label %list_grow_after94.i.i

list_grow_after94.i.i:                            ; preds = %list_grow93.i.i, %list_grow_after59.i.i
  %list_value_base_slot_base110.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot111.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base110.i.i, i64 %1
  %list_value_base112.i.i = load ptr, ptr %list_value_base_slot111.i.i, align 8
  %4 = sext i32 %list_len87.i.i to i64
  %list_value_ptr113.i.i = getelementptr inbounds double, ptr %list_value_base112.i.i, i64 %4
  %list_tag_base_slot_base114.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot115.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base114.i.i, i64 %1
  %list_tag_base116.i.i = load ptr, ptr %list_tag_base_slot115.i.i, align 8
  %list_tag_ptr117.i.i = getelementptr inbounds i32, ptr %list_tag_base116.i.i, i64 %4
  store double 6.000000e+00, ptr %list_value_ptr113.i.i, align 8
  store i32 0, ptr %list_tag_ptr117.i.i, align 4
  %list_len_inc118.i.i = add i32 %list_len87.i.i, 1
  store i32 %list_len_inc118.i.i, ptr %list_length_ptr86.i.i, align 4
  %list_length_ptr_base120.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr121.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base120.i.i, i64 %1
  %list_len122.i.i = load i32, ptr %list_length_ptr121.i.i, align 4
  %list_capacity_ptr_base124.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr125.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base124.i.i, i64 %1
  %list_capacity126.i.i = load i32, ptr %list_capacity_ptr125.i.i, align 4
  %list_needs_growth127.not.i.i = icmp ult i32 %list_len122.i.i, %list_capacity126.i.i
  br i1 %list_needs_growth127.not.i.i, label %list_grow_after129.i.i, label %list_grow128.i.i

list_grow128.i.i:                                 ; preds = %list_grow_after94.i.i
  %list_capacity_doubled130.i.i = shl i32 %list_capacity126.i.i, 1
  %list_required_capacity131.i.i = add i32 %list_len122.i.i, 1
  %list_new_capacity133.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled130.i.i, i32 %list_required_capacity131.i.i)
  %list_value_bytes134.i.i = shl i32 %list_new_capacity133.i.i, 3
  %list_tag_bytes135.i.i = shl i32 %list_new_capacity133.i.i, 2
  %old_list_values140.i.i = load ptr, ptr %list_value_base_slot111.i.i, align 8
  %old_list_tags141.i.i = load ptr, ptr %list_tag_base_slot115.i.i, align 8
  %new_list_values142.i.i = tail call ptr @realloc(ptr %old_list_values140.i.i, i32 %list_value_bytes134.i.i)
  %new_list_tags143.i.i = tail call ptr @realloc(ptr %old_list_tags141.i.i, i32 %list_tag_bytes135.i.i)
  store ptr %new_list_values142.i.i, ptr %list_value_base_slot111.i.i, align 8
  store ptr %new_list_tags143.i.i, ptr %list_tag_base_slot115.i.i, align 8
  store i32 %list_new_capacity133.i.i, ptr %list_capacity_ptr125.i.i, align 4
  br label %list_grow_after129.i.i

list_grow_after129.i.i:                           ; preds = %list_grow128.i.i, %list_grow_after94.i.i
  %list_value_base_slot_base145.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot146.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base145.i.i, i64 %1
  %list_value_base147.i.i = load ptr, ptr %list_value_base_slot146.i.i, align 8
  %5 = sext i32 %list_len122.i.i to i64
  %list_value_ptr148.i.i = getelementptr inbounds double, ptr %list_value_base147.i.i, i64 %5
  %list_tag_base_slot_base149.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot150.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base149.i.i, i64 %1
  %list_tag_base151.i.i = load ptr, ptr %list_tag_base_slot150.i.i, align 8
  %list_tag_ptr152.i.i = getelementptr inbounds i32, ptr %list_tag_base151.i.i, i64 %5
  store double 7.000000e+00, ptr %list_value_ptr148.i.i, align 8
  store i32 0, ptr %list_tag_ptr152.i.i, align 4
  %list_len_inc153.i.i = add i32 %list_len122.i.i, 1
  store i32 %list_len_inc153.i.i, ptr %list_length_ptr121.i.i, align 4
  %list_length_ptr_base155.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr156.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base155.i.i, i64 %1
  %list_len157.i.i = load i32, ptr %list_length_ptr156.i.i, align 4
  %list_capacity_ptr_base159.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr160.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base159.i.i, i64 %1
  %list_capacity161.i.i = load i32, ptr %list_capacity_ptr160.i.i, align 4
  %list_needs_growth162.not.i.i = icmp ult i32 %list_len157.i.i, %list_capacity161.i.i
  br i1 %list_needs_growth162.not.i.i, label %list_grow_after164.i.i, label %list_grow163.i.i

list_grow163.i.i:                                 ; preds = %list_grow_after129.i.i
  %list_capacity_doubled165.i.i = shl i32 %list_capacity161.i.i, 1
  %list_required_capacity166.i.i = add i32 %list_len157.i.i, 1
  %list_new_capacity168.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled165.i.i, i32 %list_required_capacity166.i.i)
  %list_value_bytes169.i.i = shl i32 %list_new_capacity168.i.i, 3
  %list_tag_bytes170.i.i = shl i32 %list_new_capacity168.i.i, 2
  %old_list_values175.i.i = load ptr, ptr %list_value_base_slot146.i.i, align 8
  %old_list_tags176.i.i = load ptr, ptr %list_tag_base_slot150.i.i, align 8
  %new_list_values177.i.i = tail call ptr @realloc(ptr %old_list_values175.i.i, i32 %list_value_bytes169.i.i)
  %new_list_tags178.i.i = tail call ptr @realloc(ptr %old_list_tags176.i.i, i32 %list_tag_bytes170.i.i)
  store ptr %new_list_values177.i.i, ptr %list_value_base_slot146.i.i, align 8
  store ptr %new_list_tags178.i.i, ptr %list_tag_base_slot150.i.i, align 8
  store i32 %list_new_capacity168.i.i, ptr %list_capacity_ptr160.i.i, align 4
  br label %list_grow_after164.i.i

list_grow_after164.i.i:                           ; preds = %list_grow163.i.i, %list_grow_after129.i.i
  %list_value_base_slot_base180.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot181.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base180.i.i, i64 %1
  %list_value_base182.i.i = load ptr, ptr %list_value_base_slot181.i.i, align 8
  %6 = sext i32 %list_len157.i.i to i64
  %list_value_ptr183.i.i = getelementptr inbounds double, ptr %list_value_base182.i.i, i64 %6
  %list_tag_base_slot_base184.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot185.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base184.i.i, i64 %1
  %list_tag_base186.i.i = load ptr, ptr %list_tag_base_slot185.i.i, align 8
  %list_tag_ptr187.i.i = getelementptr inbounds i32, ptr %list_tag_base186.i.i, i64 %6
  store double 3.000000e+00, ptr %list_value_ptr183.i.i, align 8
  store i32 0, ptr %list_tag_ptr187.i.i, align 4
  %list_len_inc188.i.i = add i32 %list_len157.i.i, 1
  store i32 %list_len_inc188.i.i, ptr %list_length_ptr156.i.i, align 4
  %list_length_ptr_base190.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr191.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base190.i.i, i64 %1
  %list_len192.i.i = load i32, ptr %list_length_ptr191.i.i, align 4
  %list_capacity_ptr_base194.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr195.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base194.i.i, i64 %1
  %list_capacity196.i.i = load i32, ptr %list_capacity_ptr195.i.i, align 4
  %list_needs_growth197.not.i.i = icmp ult i32 %list_len192.i.i, %list_capacity196.i.i
  br i1 %list_needs_growth197.not.i.i, label %list_grow_after199.i.i, label %list_grow198.i.i

list_grow198.i.i:                                 ; preds = %list_grow_after164.i.i
  %list_capacity_doubled200.i.i = shl i32 %list_capacity196.i.i, 1
  %list_required_capacity201.i.i = add i32 %list_len192.i.i, 1
  %list_new_capacity203.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled200.i.i, i32 %list_required_capacity201.i.i)
  %list_value_bytes204.i.i = shl i32 %list_new_capacity203.i.i, 3
  %list_tag_bytes205.i.i = shl i32 %list_new_capacity203.i.i, 2
  %old_list_values210.i.i = load ptr, ptr %list_value_base_slot181.i.i, align 8
  %old_list_tags211.i.i = load ptr, ptr %list_tag_base_slot185.i.i, align 8
  %new_list_values212.i.i = tail call ptr @realloc(ptr %old_list_values210.i.i, i32 %list_value_bytes204.i.i)
  %new_list_tags213.i.i = tail call ptr @realloc(ptr %old_list_tags211.i.i, i32 %list_tag_bytes205.i.i)
  store ptr %new_list_values212.i.i, ptr %list_value_base_slot181.i.i, align 8
  store ptr %new_list_tags213.i.i, ptr %list_tag_base_slot185.i.i, align 8
  store i32 %list_new_capacity203.i.i, ptr %list_capacity_ptr195.i.i, align 4
  br label %list_grow_after199.i.i

list_grow_after199.i.i:                           ; preds = %list_grow198.i.i, %list_grow_after164.i.i
  %list_value_base_slot_base215.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot216.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base215.i.i, i64 %1
  %list_value_base217.i.i = load ptr, ptr %list_value_base_slot216.i.i, align 8
  %7 = sext i32 %list_len192.i.i to i64
  %list_value_ptr218.i.i = getelementptr inbounds double, ptr %list_value_base217.i.i, i64 %7
  %list_tag_base_slot_base219.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot220.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base219.i.i, i64 %1
  %list_tag_base221.i.i = load ptr, ptr %list_tag_base_slot220.i.i, align 8
  %list_tag_ptr222.i.i = getelementptr inbounds i32, ptr %list_tag_base221.i.i, i64 %7
  store double 4.000000e+00, ptr %list_value_ptr218.i.i, align 8
  store i32 0, ptr %list_tag_ptr222.i.i, align 4
  %list_len_inc223.i.i = add i32 %list_len192.i.i, 1
  store i32 %list_len_inc223.i.i, ptr %list_length_ptr191.i.i, align 4
  %list_length_ptr_base225.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr226.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base225.i.i, i64 %1
  %list_len227.i.i = load i32, ptr %list_length_ptr226.i.i, align 4
  %list_capacity_ptr_base229.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr230.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base229.i.i, i64 %1
  %list_capacity231.i.i = load i32, ptr %list_capacity_ptr230.i.i, align 4
  %list_needs_growth232.not.i.i = icmp ult i32 %list_len227.i.i, %list_capacity231.i.i
  br i1 %list_needs_growth232.not.i.i, label %list_grow_after234.i.i, label %list_grow233.i.i

list_grow233.i.i:                                 ; preds = %list_grow_after199.i.i
  %list_capacity_doubled235.i.i = shl i32 %list_capacity231.i.i, 1
  %list_required_capacity236.i.i = add i32 %list_len227.i.i, 1
  %list_new_capacity238.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled235.i.i, i32 %list_required_capacity236.i.i)
  %list_value_bytes239.i.i = shl i32 %list_new_capacity238.i.i, 3
  %list_tag_bytes240.i.i = shl i32 %list_new_capacity238.i.i, 2
  %old_list_values245.i.i = load ptr, ptr %list_value_base_slot216.i.i, align 8
  %old_list_tags246.i.i = load ptr, ptr %list_tag_base_slot220.i.i, align 8
  %new_list_values247.i.i = tail call ptr @realloc(ptr %old_list_values245.i.i, i32 %list_value_bytes239.i.i)
  %new_list_tags248.i.i = tail call ptr @realloc(ptr %old_list_tags246.i.i, i32 %list_tag_bytes240.i.i)
  store ptr %new_list_values247.i.i, ptr %list_value_base_slot216.i.i, align 8
  store ptr %new_list_tags248.i.i, ptr %list_tag_base_slot220.i.i, align 8
  store i32 %list_new_capacity238.i.i, ptr %list_capacity_ptr230.i.i, align 4
  br label %list_grow_after234.i.i

list_grow_after234.i.i:                           ; preds = %list_grow233.i.i, %list_grow_after199.i.i
  %list_value_base_slot_base250.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot251.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base250.i.i, i64 %1
  %list_value_base252.i.i = load ptr, ptr %list_value_base_slot251.i.i, align 8
  %8 = sext i32 %list_len227.i.i to i64
  %list_value_ptr253.i.i = getelementptr inbounds double, ptr %list_value_base252.i.i, i64 %8
  %list_tag_base_slot_base254.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot255.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base254.i.i, i64 %1
  %list_tag_base256.i.i = load ptr, ptr %list_tag_base_slot255.i.i, align 8
  %list_tag_ptr257.i.i = getelementptr inbounds i32, ptr %list_tag_base256.i.i, i64 %8
  store double 9.000000e+00, ptr %list_value_ptr253.i.i, align 8
  store i32 0, ptr %list_tag_ptr257.i.i, align 4
  %list_len_inc258.i.i = add i32 %list_len227.i.i, 1
  store i32 %list_len_inc258.i.i, ptr %list_length_ptr226.i.i, align 4
  %list_length_ptr_base260.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr261.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base260.i.i, i64 %1
  %list_len262.i.i = load i32, ptr %list_length_ptr261.i.i, align 4
  %list_capacity_ptr_base264.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr265.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base264.i.i, i64 %1
  %list_capacity266.i.i = load i32, ptr %list_capacity_ptr265.i.i, align 4
  %list_needs_growth267.not.i.i = icmp ult i32 %list_len262.i.i, %list_capacity266.i.i
  br i1 %list_needs_growth267.not.i.i, label %list_grow_after269.i.i, label %list_grow268.i.i

list_grow268.i.i:                                 ; preds = %list_grow_after234.i.i
  %list_capacity_doubled270.i.i = shl i32 %list_capacity266.i.i, 1
  %list_required_capacity271.i.i = add i32 %list_len262.i.i, 1
  %list_new_capacity273.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled270.i.i, i32 %list_required_capacity271.i.i)
  %list_value_bytes274.i.i = shl i32 %list_new_capacity273.i.i, 3
  %list_tag_bytes275.i.i = shl i32 %list_new_capacity273.i.i, 2
  %old_list_values280.i.i = load ptr, ptr %list_value_base_slot251.i.i, align 8
  %old_list_tags281.i.i = load ptr, ptr %list_tag_base_slot255.i.i, align 8
  %new_list_values282.i.i = tail call ptr @realloc(ptr %old_list_values280.i.i, i32 %list_value_bytes274.i.i)
  %new_list_tags283.i.i = tail call ptr @realloc(ptr %old_list_tags281.i.i, i32 %list_tag_bytes275.i.i)
  store ptr %new_list_values282.i.i, ptr %list_value_base_slot251.i.i, align 8
  store ptr %new_list_tags283.i.i, ptr %list_tag_base_slot255.i.i, align 8
  store i32 %list_new_capacity273.i.i, ptr %list_capacity_ptr265.i.i, align 4
  br label %list_grow_after269.i.i

list_grow_after269.i.i:                           ; preds = %list_grow268.i.i, %list_grow_after234.i.i
  %list_value_base_slot_base285.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot286.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base285.i.i, i64 %1
  %list_value_base287.i.i = load ptr, ptr %list_value_base_slot286.i.i, align 8
  %9 = sext i32 %list_len262.i.i to i64
  %list_value_ptr288.i.i = getelementptr inbounds double, ptr %list_value_base287.i.i, i64 %9
  %list_tag_base_slot_base289.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot290.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base289.i.i, i64 %1
  %list_tag_base291.i.i = load ptr, ptr %list_tag_base_slot290.i.i, align 8
  %list_tag_ptr292.i.i = getelementptr inbounds i32, ptr %list_tag_base291.i.i, i64 %9
  store double 5.000000e+00, ptr %list_value_ptr288.i.i, align 8
  store i32 0, ptr %list_tag_ptr292.i.i, align 4
  %list_len_inc293.i.i = add i32 %list_len262.i.i, 1
  store i32 %list_len_inc293.i.i, ptr %list_length_ptr261.i.i, align 4
  %list_length_ptr_base295.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr296.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base295.i.i, i64 %1
  %list_len297.i.i = load i32, ptr %list_length_ptr296.i.i, align 4
  %list_capacity_ptr_base299.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr300.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base299.i.i, i64 %1
  %list_capacity301.i.i = load i32, ptr %list_capacity_ptr300.i.i, align 4
  %list_needs_growth302.not.i.i = icmp ult i32 %list_len297.i.i, %list_capacity301.i.i
  br i1 %list_needs_growth302.not.i.i, label %list_grow_after304.i.i, label %list_grow303.i.i

list_grow303.i.i:                                 ; preds = %list_grow_after269.i.i
  %list_capacity_doubled305.i.i = shl i32 %list_capacity301.i.i, 1
  %list_required_capacity306.i.i = add i32 %list_len297.i.i, 1
  %list_new_capacity308.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled305.i.i, i32 %list_required_capacity306.i.i)
  %list_value_bytes309.i.i = shl i32 %list_new_capacity308.i.i, 3
  %list_tag_bytes310.i.i = shl i32 %list_new_capacity308.i.i, 2
  %old_list_values315.i.i = load ptr, ptr %list_value_base_slot286.i.i, align 8
  %old_list_tags316.i.i = load ptr, ptr %list_tag_base_slot290.i.i, align 8
  %new_list_values317.i.i = tail call ptr @realloc(ptr %old_list_values315.i.i, i32 %list_value_bytes309.i.i)
  %new_list_tags318.i.i = tail call ptr @realloc(ptr %old_list_tags316.i.i, i32 %list_tag_bytes310.i.i)
  store ptr %new_list_values317.i.i, ptr %list_value_base_slot286.i.i, align 8
  store ptr %new_list_tags318.i.i, ptr %list_tag_base_slot290.i.i, align 8
  store i32 %list_new_capacity308.i.i, ptr %list_capacity_ptr300.i.i, align 4
  br label %list_grow_after304.i.i

list_grow_after304.i.i:                           ; preds = %list_grow303.i.i, %list_grow_after269.i.i
  %list_value_base_slot_base320.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot321.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base320.i.i, i64 %1
  %list_value_base322.i.i = load ptr, ptr %list_value_base_slot321.i.i, align 8
  %10 = sext i32 %list_len297.i.i to i64
  %list_value_ptr323.i.i = getelementptr inbounds double, ptr %list_value_base322.i.i, i64 %10
  %list_tag_base_slot_base324.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot325.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base324.i.i, i64 %1
  %list_tag_base326.i.i = load ptr, ptr %list_tag_base_slot325.i.i, align 8
  %list_tag_ptr327.i.i = getelementptr inbounds i32, ptr %list_tag_base326.i.i, i64 %10
  store double 2.000000e+00, ptr %list_value_ptr323.i.i, align 8
  store i32 0, ptr %list_tag_ptr327.i.i, align 4
  %list_len_inc328.i.i = add i32 %list_len297.i.i, 1
  store i32 %list_len_inc328.i.i, ptr %list_length_ptr296.i.i, align 4
  %list_length_ptr_base330.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr331.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base330.i.i, i64 %1
  %list_len332.i.i = load i32, ptr %list_length_ptr331.i.i, align 4
  %list_capacity_ptr_base334.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr335.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base334.i.i, i64 %1
  %list_capacity336.i.i = load i32, ptr %list_capacity_ptr335.i.i, align 4
  %list_needs_growth337.not.i.i = icmp ult i32 %list_len332.i.i, %list_capacity336.i.i
  br i1 %list_needs_growth337.not.i.i, label %list_grow_after339.i.i, label %list_grow338.i.i

list_grow338.i.i:                                 ; preds = %list_grow_after304.i.i
  %list_capacity_doubled340.i.i = shl i32 %list_capacity336.i.i, 1
  %list_required_capacity341.i.i = add i32 %list_len332.i.i, 1
  %list_new_capacity343.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled340.i.i, i32 %list_required_capacity341.i.i)
  %list_value_bytes344.i.i = shl i32 %list_new_capacity343.i.i, 3
  %list_tag_bytes345.i.i = shl i32 %list_new_capacity343.i.i, 2
  %old_list_values350.i.i = load ptr, ptr %list_value_base_slot321.i.i, align 8
  %old_list_tags351.i.i = load ptr, ptr %list_tag_base_slot325.i.i, align 8
  %new_list_values352.i.i = tail call ptr @realloc(ptr %old_list_values350.i.i, i32 %list_value_bytes344.i.i)
  %new_list_tags353.i.i = tail call ptr @realloc(ptr %old_list_tags351.i.i, i32 %list_tag_bytes345.i.i)
  store ptr %new_list_values352.i.i, ptr %list_value_base_slot321.i.i, align 8
  store ptr %new_list_tags353.i.i, ptr %list_tag_base_slot325.i.i, align 8
  store i32 %list_new_capacity343.i.i, ptr %list_capacity_ptr335.i.i, align 4
  br label %list_grow_after339.i.i

list_grow_after339.i.i:                           ; preds = %list_grow338.i.i, %list_grow_after304.i.i
  %list_value_base_slot_base355.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot356.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base355.i.i, i64 %1
  %list_value_base357.i.i = load ptr, ptr %list_value_base_slot356.i.i, align 8
  %11 = sext i32 %list_len332.i.i to i64
  %list_value_ptr358.i.i = getelementptr inbounds double, ptr %list_value_base357.i.i, i64 %11
  %list_tag_base_slot_base359.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot360.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base359.i.i, i64 %1
  %list_tag_base361.i.i = load ptr, ptr %list_tag_base_slot360.i.i, align 8
  %list_tag_ptr362.i.i = getelementptr inbounds i32, ptr %list_tag_base361.i.i, i64 %11
  store double 1.000000e+00, ptr %list_value_ptr358.i.i, align 8
  store i32 0, ptr %list_tag_ptr362.i.i, align 4
  %list_len_inc363.i.i = add i32 %list_len332.i.i, 1
  store i32 %list_len_inc363.i.i, ptr %list_length_ptr331.i.i, align 4
  %list_length_ptr_base365.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr366.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base365.i.i, i64 %1
  %list_len367.i.i = load i32, ptr %list_length_ptr366.i.i, align 4
  %list_capacity_ptr_base369.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr370.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base369.i.i, i64 %1
  %list_capacity371.i.i = load i32, ptr %list_capacity_ptr370.i.i, align 4
  %list_needs_growth372.not.i.i = icmp ult i32 %list_len367.i.i, %list_capacity371.i.i
  br i1 %list_needs_growth372.not.i.i, label %list_grow_after374.i.i, label %list_grow373.i.i

list_grow373.i.i:                                 ; preds = %list_grow_after339.i.i
  %list_capacity_doubled375.i.i = shl i32 %list_capacity371.i.i, 1
  %list_required_capacity376.i.i = add i32 %list_len367.i.i, 1
  %list_new_capacity378.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled375.i.i, i32 %list_required_capacity376.i.i)
  %list_value_bytes379.i.i = shl i32 %list_new_capacity378.i.i, 3
  %list_tag_bytes380.i.i = shl i32 %list_new_capacity378.i.i, 2
  %old_list_values385.i.i = load ptr, ptr %list_value_base_slot356.i.i, align 8
  %old_list_tags386.i.i = load ptr, ptr %list_tag_base_slot360.i.i, align 8
  %new_list_values387.i.i = tail call ptr @realloc(ptr %old_list_values385.i.i, i32 %list_value_bytes379.i.i)
  %new_list_tags388.i.i = tail call ptr @realloc(ptr %old_list_tags386.i.i, i32 %list_tag_bytes380.i.i)
  store ptr %new_list_values387.i.i, ptr %list_value_base_slot356.i.i, align 8
  store ptr %new_list_tags388.i.i, ptr %list_tag_base_slot360.i.i, align 8
  store i32 %list_new_capacity378.i.i, ptr %list_capacity_ptr370.i.i, align 4
  br label %list_grow_after374.i.i

list_grow_after374.i.i:                           ; preds = %list_grow373.i.i, %list_grow_after339.i.i
  %list_value_base_slot_base390.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot391.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base390.i.i, i64 %1
  %list_value_base392.i.i = load ptr, ptr %list_value_base_slot391.i.i, align 8
  %12 = sext i32 %list_len367.i.i to i64
  %list_value_ptr393.i.i = getelementptr inbounds double, ptr %list_value_base392.i.i, i64 %12
  %list_tag_base_slot_base394.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot395.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base394.i.i, i64 %1
  %list_tag_base396.i.i = load ptr, ptr %list_tag_base_slot395.i.i, align 8
  %list_tag_ptr397.i.i = getelementptr inbounds i32, ptr %list_tag_base396.i.i, i64 %12
  store double 6.000000e+00, ptr %list_value_ptr393.i.i, align 8
  store i32 0, ptr %list_tag_ptr397.i.i, align 4
  %list_len_inc398.i.i = add i32 %list_len367.i.i, 1
  store i32 %list_len_inc398.i.i, ptr %list_length_ptr366.i.i, align 4
  %list_length_ptr_base400.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr401.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base400.i.i, i64 %1
  %list_len402.i.i = load i32, ptr %list_length_ptr401.i.i, align 4
  %list_capacity_ptr_base404.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr405.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base404.i.i, i64 %1
  %list_capacity406.i.i = load i32, ptr %list_capacity_ptr405.i.i, align 4
  %list_needs_growth407.not.i.i = icmp ult i32 %list_len402.i.i, %list_capacity406.i.i
  br i1 %list_needs_growth407.not.i.i, label %list_grow_after409.i.i, label %list_grow408.i.i

list_grow408.i.i:                                 ; preds = %list_grow_after374.i.i
  %list_capacity_doubled410.i.i = shl i32 %list_capacity406.i.i, 1
  %list_required_capacity411.i.i = add i32 %list_len402.i.i, 1
  %list_new_capacity413.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled410.i.i, i32 %list_required_capacity411.i.i)
  %list_value_bytes414.i.i = shl i32 %list_new_capacity413.i.i, 3
  %list_tag_bytes415.i.i = shl i32 %list_new_capacity413.i.i, 2
  %old_list_values420.i.i = load ptr, ptr %list_value_base_slot391.i.i, align 8
  %old_list_tags421.i.i = load ptr, ptr %list_tag_base_slot395.i.i, align 8
  %new_list_values422.i.i = tail call ptr @realloc(ptr %old_list_values420.i.i, i32 %list_value_bytes414.i.i)
  %new_list_tags423.i.i = tail call ptr @realloc(ptr %old_list_tags421.i.i, i32 %list_tag_bytes415.i.i)
  store ptr %new_list_values422.i.i, ptr %list_value_base_slot391.i.i, align 8
  store ptr %new_list_tags423.i.i, ptr %list_tag_base_slot395.i.i, align 8
  store i32 %list_new_capacity413.i.i, ptr %list_capacity_ptr405.i.i, align 4
  br label %list_grow_after409.i.i

list_grow_after409.i.i:                           ; preds = %list_grow408.i.i, %list_grow_after374.i.i
  %list_value_base_slot_base425.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot426.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base425.i.i, i64 %1
  %list_value_base427.i.i = load ptr, ptr %list_value_base_slot426.i.i, align 8
  %13 = sext i32 %list_len402.i.i to i64
  %list_value_ptr428.i.i = getelementptr inbounds double, ptr %list_value_base427.i.i, i64 %13
  %list_tag_base_slot_base429.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot430.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base429.i.i, i64 %1
  %list_tag_base431.i.i = load ptr, ptr %list_tag_base_slot430.i.i, align 8
  %list_tag_ptr432.i.i = getelementptr inbounds i32, ptr %list_tag_base431.i.i, i64 %13
  store double 8.000000e+00, ptr %list_value_ptr428.i.i, align 8
  store i32 0, ptr %list_tag_ptr432.i.i, align 4
  %list_len_inc433.i.i = add i32 %list_len402.i.i, 1
  store i32 %list_len_inc433.i.i, ptr %list_length_ptr401.i.i, align 4
  %list_length_ptr_base435.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr436.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base435.i.i, i64 %1
  %list_len437.i.i = load i32, ptr %list_length_ptr436.i.i, align 4
  %list_capacity_ptr_base439.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr440.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base439.i.i, i64 %1
  %list_capacity441.i.i = load i32, ptr %list_capacity_ptr440.i.i, align 4
  %list_needs_growth442.not.i.i = icmp ult i32 %list_len437.i.i, %list_capacity441.i.i
  br i1 %list_needs_growth442.not.i.i, label %list_grow_after444.i.i, label %list_grow443.i.i

list_grow443.i.i:                                 ; preds = %list_grow_after409.i.i
  %list_capacity_doubled445.i.i = shl i32 %list_capacity441.i.i, 1
  %list_required_capacity446.i.i = add i32 %list_len437.i.i, 1
  %list_new_capacity448.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled445.i.i, i32 %list_required_capacity446.i.i)
  %list_value_bytes449.i.i = shl i32 %list_new_capacity448.i.i, 3
  %list_tag_bytes450.i.i = shl i32 %list_new_capacity448.i.i, 2
  %old_list_values455.i.i = load ptr, ptr %list_value_base_slot426.i.i, align 8
  %old_list_tags456.i.i = load ptr, ptr %list_tag_base_slot430.i.i, align 8
  %new_list_values457.i.i = tail call ptr @realloc(ptr %old_list_values455.i.i, i32 %list_value_bytes449.i.i)
  %new_list_tags458.i.i = tail call ptr @realloc(ptr %old_list_tags456.i.i, i32 %list_tag_bytes450.i.i)
  store ptr %new_list_values457.i.i, ptr %list_value_base_slot426.i.i, align 8
  store ptr %new_list_tags458.i.i, ptr %list_tag_base_slot430.i.i, align 8
  store i32 %list_new_capacity448.i.i, ptr %list_capacity_ptr440.i.i, align 4
  br label %list_grow_after444.i.i

list_grow_after444.i.i:                           ; preds = %list_grow443.i.i, %list_grow_after409.i.i
  %list_value_base_slot_base460.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot461.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base460.i.i, i64 %1
  %list_value_base462.i.i = load ptr, ptr %list_value_base_slot461.i.i, align 8
  %14 = sext i32 %list_len437.i.i to i64
  %list_value_ptr463.i.i = getelementptr inbounds double, ptr %list_value_base462.i.i, i64 %14
  %list_tag_base_slot_base464.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot465.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base464.i.i, i64 %1
  %list_tag_base466.i.i = load ptr, ptr %list_tag_base_slot465.i.i, align 8
  %list_tag_ptr467.i.i = getelementptr inbounds i32, ptr %list_tag_base466.i.i, i64 %14
  store double 7.000000e+00, ptr %list_value_ptr463.i.i, align 8
  store i32 0, ptr %list_tag_ptr467.i.i, align 4
  %list_len_inc468.i.i = add i32 %list_len437.i.i, 1
  store i32 %list_len_inc468.i.i, ptr %list_length_ptr436.i.i, align 4
  %list_length_ptr_base470.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr471.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base470.i.i, i64 %1
  %list_len472.i.i = load i32, ptr %list_length_ptr471.i.i, align 4
  %list_capacity_ptr_base474.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr475.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base474.i.i, i64 %1
  %list_capacity476.i.i = load i32, ptr %list_capacity_ptr475.i.i, align 4
  %list_needs_growth477.not.i.i = icmp ult i32 %list_len472.i.i, %list_capacity476.i.i
  br i1 %list_needs_growth477.not.i.i, label %list_grow_after479.i.i, label %list_grow478.i.i

list_grow478.i.i:                                 ; preds = %list_grow_after444.i.i
  %list_capacity_doubled480.i.i = shl i32 %list_capacity476.i.i, 1
  %list_required_capacity481.i.i = add i32 %list_len472.i.i, 1
  %list_new_capacity483.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled480.i.i, i32 %list_required_capacity481.i.i)
  %list_value_bytes484.i.i = shl i32 %list_new_capacity483.i.i, 3
  %list_tag_bytes485.i.i = shl i32 %list_new_capacity483.i.i, 2
  %old_list_values490.i.i = load ptr, ptr %list_value_base_slot461.i.i, align 8
  %old_list_tags491.i.i = load ptr, ptr %list_tag_base_slot465.i.i, align 8
  %new_list_values492.i.i = tail call ptr @realloc(ptr %old_list_values490.i.i, i32 %list_value_bytes484.i.i)
  %new_list_tags493.i.i = tail call ptr @realloc(ptr %old_list_tags491.i.i, i32 %list_tag_bytes485.i.i)
  store ptr %new_list_values492.i.i, ptr %list_value_base_slot461.i.i, align 8
  store ptr %new_list_tags493.i.i, ptr %list_tag_base_slot465.i.i, align 8
  store i32 %list_new_capacity483.i.i, ptr %list_capacity_ptr475.i.i, align 4
  br label %list_grow_after479.i.i

list_grow_after479.i.i:                           ; preds = %list_grow478.i.i, %list_grow_after444.i.i
  %list_value_base_slot_base495.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot496.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base495.i.i, i64 %1
  %list_value_base497.i.i = load ptr, ptr %list_value_base_slot496.i.i, align 8
  %15 = sext i32 %list_len472.i.i to i64
  %list_value_ptr498.i.i = getelementptr inbounds double, ptr %list_value_base497.i.i, i64 %15
  %list_tag_base_slot_base499.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot500.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base499.i.i, i64 %1
  %list_tag_base501.i.i = load ptr, ptr %list_tag_base_slot500.i.i, align 8
  %list_tag_ptr502.i.i = getelementptr inbounds i32, ptr %list_tag_base501.i.i, i64 %15
  store double 3.000000e+00, ptr %list_value_ptr498.i.i, align 8
  store i32 0, ptr %list_tag_ptr502.i.i, align 4
  %list_len_inc503.i.i = add i32 %list_len472.i.i, 1
  store i32 %list_len_inc503.i.i, ptr %list_length_ptr471.i.i, align 4
  %list_length_ptr_base505.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr506.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base505.i.i, i64 %1
  %list_len507.i.i = load i32, ptr %list_length_ptr506.i.i, align 4
  %list_capacity_ptr_base509.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr510.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base509.i.i, i64 %1
  %list_capacity511.i.i = load i32, ptr %list_capacity_ptr510.i.i, align 4
  %list_needs_growth512.not.i.i = icmp ult i32 %list_len507.i.i, %list_capacity511.i.i
  br i1 %list_needs_growth512.not.i.i, label %list_grow_after514.i.i, label %list_grow513.i.i

list_grow513.i.i:                                 ; preds = %list_grow_after479.i.i
  %list_capacity_doubled515.i.i = shl i32 %list_capacity511.i.i, 1
  %list_required_capacity516.i.i = add i32 %list_len507.i.i, 1
  %list_new_capacity518.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled515.i.i, i32 %list_required_capacity516.i.i)
  %list_value_bytes519.i.i = shl i32 %list_new_capacity518.i.i, 3
  %list_tag_bytes520.i.i = shl i32 %list_new_capacity518.i.i, 2
  %old_list_values525.i.i = load ptr, ptr %list_value_base_slot496.i.i, align 8
  %old_list_tags526.i.i = load ptr, ptr %list_tag_base_slot500.i.i, align 8
  %new_list_values527.i.i = tail call ptr @realloc(ptr %old_list_values525.i.i, i32 %list_value_bytes519.i.i)
  %new_list_tags528.i.i = tail call ptr @realloc(ptr %old_list_tags526.i.i, i32 %list_tag_bytes520.i.i)
  store ptr %new_list_values527.i.i, ptr %list_value_base_slot496.i.i, align 8
  store ptr %new_list_tags528.i.i, ptr %list_tag_base_slot500.i.i, align 8
  store i32 %list_new_capacity518.i.i, ptr %list_capacity_ptr510.i.i, align 4
  br label %list_grow_after514.i.i

list_grow_after514.i.i:                           ; preds = %list_grow513.i.i, %list_grow_after479.i.i
  %list_value_base_slot_base530.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot531.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base530.i.i, i64 %1
  %list_value_base532.i.i = load ptr, ptr %list_value_base_slot531.i.i, align 8
  %16 = sext i32 %list_len507.i.i to i64
  %list_value_ptr533.i.i = getelementptr inbounds double, ptr %list_value_base532.i.i, i64 %16
  %list_tag_base_slot_base534.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot535.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base534.i.i, i64 %1
  %list_tag_base536.i.i = load ptr, ptr %list_tag_base_slot535.i.i, align 8
  %list_tag_ptr537.i.i = getelementptr inbounds i32, ptr %list_tag_base536.i.i, i64 %16
  store double 4.000000e+00, ptr %list_value_ptr533.i.i, align 8
  store i32 0, ptr %list_tag_ptr537.i.i, align 4
  %list_len_inc538.i.i = add i32 %list_len507.i.i, 1
  store i32 %list_len_inc538.i.i, ptr %list_length_ptr506.i.i, align 4
  %list_length_ptr_base540.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr541.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base540.i.i, i64 %1
  %list_len542.i.i = load i32, ptr %list_length_ptr541.i.i, align 4
  %list_capacity_ptr_base544.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr545.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base544.i.i, i64 %1
  %list_capacity546.i.i = load i32, ptr %list_capacity_ptr545.i.i, align 4
  %list_needs_growth547.not.i.i = icmp ult i32 %list_len542.i.i, %list_capacity546.i.i
  br i1 %list_needs_growth547.not.i.i, label %list_grow_after549.i.i, label %list_grow548.i.i

list_grow548.i.i:                                 ; preds = %list_grow_after514.i.i
  %list_capacity_doubled550.i.i = shl i32 %list_capacity546.i.i, 1
  %list_required_capacity551.i.i = add i32 %list_len542.i.i, 1
  %list_new_capacity553.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled550.i.i, i32 %list_required_capacity551.i.i)
  %list_value_bytes554.i.i = shl i32 %list_new_capacity553.i.i, 3
  %list_tag_bytes555.i.i = shl i32 %list_new_capacity553.i.i, 2
  %old_list_values560.i.i = load ptr, ptr %list_value_base_slot531.i.i, align 8
  %old_list_tags561.i.i = load ptr, ptr %list_tag_base_slot535.i.i, align 8
  %new_list_values562.i.i = tail call ptr @realloc(ptr %old_list_values560.i.i, i32 %list_value_bytes554.i.i)
  %new_list_tags563.i.i = tail call ptr @realloc(ptr %old_list_tags561.i.i, i32 %list_tag_bytes555.i.i)
  store ptr %new_list_values562.i.i, ptr %list_value_base_slot531.i.i, align 8
  store ptr %new_list_tags563.i.i, ptr %list_tag_base_slot535.i.i, align 8
  store i32 %list_new_capacity553.i.i, ptr %list_capacity_ptr545.i.i, align 4
  br label %list_grow_after549.i.i

list_grow_after549.i.i:                           ; preds = %list_grow548.i.i, %list_grow_after514.i.i
  %list_value_base_slot_base565.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot566.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base565.i.i, i64 %1
  %list_value_base567.i.i = load ptr, ptr %list_value_base_slot566.i.i, align 8
  %17 = sext i32 %list_len542.i.i to i64
  %list_value_ptr568.i.i = getelementptr inbounds double, ptr %list_value_base567.i.i, i64 %17
  %list_tag_base_slot_base569.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot570.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base569.i.i, i64 %1
  %list_tag_base571.i.i = load ptr, ptr %list_tag_base_slot570.i.i, align 8
  %list_tag_ptr572.i.i = getelementptr inbounds i32, ptr %list_tag_base571.i.i, i64 %17
  store double 5.000000e+00, ptr %list_value_ptr568.i.i, align 8
  store i32 0, ptr %list_tag_ptr572.i.i, align 4
  %list_len_inc573.i.i = add i32 %list_len542.i.i, 1
  store i32 %list_len_inc573.i.i, ptr %list_length_ptr541.i.i, align 4
  %list_length_ptr_base575.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr576.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base575.i.i, i64 %1
  %list_len577.i.i = load i32, ptr %list_length_ptr576.i.i, align 4
  %list_capacity_ptr_base579.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr580.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base579.i.i, i64 %1
  %list_capacity581.i.i = load i32, ptr %list_capacity_ptr580.i.i, align 4
  %list_needs_growth582.not.i.i = icmp ult i32 %list_len577.i.i, %list_capacity581.i.i
  br i1 %list_needs_growth582.not.i.i, label %list_grow_after584.i.i, label %list_grow583.i.i

list_grow583.i.i:                                 ; preds = %list_grow_after549.i.i
  %list_capacity_doubled585.i.i = shl i32 %list_capacity581.i.i, 1
  %list_required_capacity586.i.i = add i32 %list_len577.i.i, 1
  %list_new_capacity588.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled585.i.i, i32 %list_required_capacity586.i.i)
  %list_value_bytes589.i.i = shl i32 %list_new_capacity588.i.i, 3
  %list_tag_bytes590.i.i = shl i32 %list_new_capacity588.i.i, 2
  %old_list_values595.i.i = load ptr, ptr %list_value_base_slot566.i.i, align 8
  %old_list_tags596.i.i = load ptr, ptr %list_tag_base_slot570.i.i, align 8
  %new_list_values597.i.i = tail call ptr @realloc(ptr %old_list_values595.i.i, i32 %list_value_bytes589.i.i)
  %new_list_tags598.i.i = tail call ptr @realloc(ptr %old_list_tags596.i.i, i32 %list_tag_bytes590.i.i)
  store ptr %new_list_values597.i.i, ptr %list_value_base_slot566.i.i, align 8
  store ptr %new_list_tags598.i.i, ptr %list_tag_base_slot570.i.i, align 8
  store i32 %list_new_capacity588.i.i, ptr %list_capacity_ptr580.i.i, align 4
  br label %list_grow_after584.i.i

list_grow_after584.i.i:                           ; preds = %list_grow583.i.i, %list_grow_after549.i.i
  %list_value_base_slot_base600.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot601.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base600.i.i, i64 %1
  %list_value_base602.i.i = load ptr, ptr %list_value_base_slot601.i.i, align 8
  %18 = sext i32 %list_len577.i.i to i64
  %list_value_ptr603.i.i = getelementptr inbounds double, ptr %list_value_base602.i.i, i64 %18
  %list_tag_base_slot_base604.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot605.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base604.i.i, i64 %1
  %list_tag_base606.i.i = load ptr, ptr %list_tag_base_slot605.i.i, align 8
  %list_tag_ptr607.i.i = getelementptr inbounds i32, ptr %list_tag_base606.i.i, i64 %18
  store double 2.000000e+00, ptr %list_value_ptr603.i.i, align 8
  store i32 0, ptr %list_tag_ptr607.i.i, align 4
  %list_len_inc608.i.i = add i32 %list_len577.i.i, 1
  store i32 %list_len_inc608.i.i, ptr %list_length_ptr576.i.i, align 4
  %list_length_ptr_base610.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr611.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base610.i.i, i64 %1
  %list_len612.i.i = load i32, ptr %list_length_ptr611.i.i, align 4
  %list_capacity_ptr_base614.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr615.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base614.i.i, i64 %1
  %list_capacity616.i.i = load i32, ptr %list_capacity_ptr615.i.i, align 4
  %list_needs_growth617.not.i.i = icmp ult i32 %list_len612.i.i, %list_capacity616.i.i
  br i1 %list_needs_growth617.not.i.i, label %list_grow_after619.i.i, label %list_grow618.i.i

list_grow618.i.i:                                 ; preds = %list_grow_after584.i.i
  %list_capacity_doubled620.i.i = shl i32 %list_capacity616.i.i, 1
  %list_required_capacity621.i.i = add i32 %list_len612.i.i, 1
  %list_new_capacity623.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled620.i.i, i32 %list_required_capacity621.i.i)
  %list_value_bytes624.i.i = shl i32 %list_new_capacity623.i.i, 3
  %list_tag_bytes625.i.i = shl i32 %list_new_capacity623.i.i, 2
  %old_list_values630.i.i = load ptr, ptr %list_value_base_slot601.i.i, align 8
  %old_list_tags631.i.i = load ptr, ptr %list_tag_base_slot605.i.i, align 8
  %new_list_values632.i.i = tail call ptr @realloc(ptr %old_list_values630.i.i, i32 %list_value_bytes624.i.i)
  %new_list_tags633.i.i = tail call ptr @realloc(ptr %old_list_tags631.i.i, i32 %list_tag_bytes625.i.i)
  store ptr %new_list_values632.i.i, ptr %list_value_base_slot601.i.i, align 8
  store ptr %new_list_tags633.i.i, ptr %list_tag_base_slot605.i.i, align 8
  store i32 %list_new_capacity623.i.i, ptr %list_capacity_ptr615.i.i, align 4
  br label %list_grow_after619.i.i

list_grow_after619.i.i:                           ; preds = %list_grow618.i.i, %list_grow_after584.i.i
  %list_value_base_slot_base635.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot636.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base635.i.i, i64 %1
  %list_value_base637.i.i = load ptr, ptr %list_value_base_slot636.i.i, align 8
  %19 = sext i32 %list_len612.i.i to i64
  %list_value_ptr638.i.i = getelementptr inbounds double, ptr %list_value_base637.i.i, i64 %19
  %list_tag_base_slot_base639.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot640.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base639.i.i, i64 %1
  %list_tag_base641.i.i = load ptr, ptr %list_tag_base_slot640.i.i, align 8
  %list_tag_ptr642.i.i = getelementptr inbounds i32, ptr %list_tag_base641.i.i, i64 %19
  store double 9.000000e+00, ptr %list_value_ptr638.i.i, align 8
  store i32 0, ptr %list_tag_ptr642.i.i, align 4
  %list_len_inc643.i.i = add i32 %list_len612.i.i, 1
  store i32 %list_len_inc643.i.i, ptr %list_length_ptr611.i.i, align 4
  %list_length_ptr_base645.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr646.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base645.i.i, i64 %1
  %list_len647.i.i = load i32, ptr %list_length_ptr646.i.i, align 4
  %list_capacity_ptr_base649.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr650.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base649.i.i, i64 %1
  %list_capacity651.i.i = load i32, ptr %list_capacity_ptr650.i.i, align 4
  %list_needs_growth652.not.i.i = icmp ult i32 %list_len647.i.i, %list_capacity651.i.i
  br i1 %list_needs_growth652.not.i.i, label %list_grow_after654.i.i, label %list_grow653.i.i

list_grow653.i.i:                                 ; preds = %list_grow_after619.i.i
  %list_capacity_doubled655.i.i = shl i32 %list_capacity651.i.i, 1
  %list_required_capacity656.i.i = add i32 %list_len647.i.i, 1
  %list_new_capacity658.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled655.i.i, i32 %list_required_capacity656.i.i)
  %list_value_bytes659.i.i = shl i32 %list_new_capacity658.i.i, 3
  %list_tag_bytes660.i.i = shl i32 %list_new_capacity658.i.i, 2
  %old_list_values665.i.i = load ptr, ptr %list_value_base_slot636.i.i, align 8
  %old_list_tags666.i.i = load ptr, ptr %list_tag_base_slot640.i.i, align 8
  %new_list_values667.i.i = tail call ptr @realloc(ptr %old_list_values665.i.i, i32 %list_value_bytes659.i.i)
  %new_list_tags668.i.i = tail call ptr @realloc(ptr %old_list_tags666.i.i, i32 %list_tag_bytes660.i.i)
  store ptr %new_list_values667.i.i, ptr %list_value_base_slot636.i.i, align 8
  store ptr %new_list_tags668.i.i, ptr %list_tag_base_slot640.i.i, align 8
  store i32 %list_new_capacity658.i.i, ptr %list_capacity_ptr650.i.i, align 4
  br label %list_grow_after654.i.i

list_grow_after654.i.i:                           ; preds = %list_grow653.i.i, %list_grow_after619.i.i
  %list_value_base_slot_base670.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot671.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base670.i.i, i64 %1
  %list_value_base672.i.i = load ptr, ptr %list_value_base_slot671.i.i, align 8
  %20 = sext i32 %list_len647.i.i to i64
  %list_value_ptr673.i.i = getelementptr inbounds double, ptr %list_value_base672.i.i, i64 %20
  %list_tag_base_slot_base674.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot675.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base674.i.i, i64 %1
  %list_tag_base676.i.i = load ptr, ptr %list_tag_base_slot675.i.i, align 8
  %list_tag_ptr677.i.i = getelementptr inbounds i32, ptr %list_tag_base676.i.i, i64 %20
  store double 6.000000e+00, ptr %list_value_ptr673.i.i, align 8
  store i32 0, ptr %list_tag_ptr677.i.i, align 4
  %list_len_inc678.i.i = add i32 %list_len647.i.i, 1
  store i32 %list_len_inc678.i.i, ptr %list_length_ptr646.i.i, align 4
  %list_length_ptr_base680.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr681.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base680.i.i, i64 %1
  %list_len682.i.i = load i32, ptr %list_length_ptr681.i.i, align 4
  %list_capacity_ptr_base684.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr685.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base684.i.i, i64 %1
  %list_capacity686.i.i = load i32, ptr %list_capacity_ptr685.i.i, align 4
  %list_needs_growth687.not.i.i = icmp ult i32 %list_len682.i.i, %list_capacity686.i.i
  br i1 %list_needs_growth687.not.i.i, label %list_grow_after689.i.i, label %list_grow688.i.i

list_grow688.i.i:                                 ; preds = %list_grow_after654.i.i
  %list_capacity_doubled690.i.i = shl i32 %list_capacity686.i.i, 1
  %list_required_capacity691.i.i = add i32 %list_len682.i.i, 1
  %list_new_capacity693.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled690.i.i, i32 %list_required_capacity691.i.i)
  %list_value_bytes694.i.i = shl i32 %list_new_capacity693.i.i, 3
  %list_tag_bytes695.i.i = shl i32 %list_new_capacity693.i.i, 2
  %old_list_values700.i.i = load ptr, ptr %list_value_base_slot671.i.i, align 8
  %old_list_tags701.i.i = load ptr, ptr %list_tag_base_slot675.i.i, align 8
  %new_list_values702.i.i = tail call ptr @realloc(ptr %old_list_values700.i.i, i32 %list_value_bytes694.i.i)
  %new_list_tags703.i.i = tail call ptr @realloc(ptr %old_list_tags701.i.i, i32 %list_tag_bytes695.i.i)
  store ptr %new_list_values702.i.i, ptr %list_value_base_slot671.i.i, align 8
  store ptr %new_list_tags703.i.i, ptr %list_tag_base_slot675.i.i, align 8
  store i32 %list_new_capacity693.i.i, ptr %list_capacity_ptr685.i.i, align 4
  br label %list_grow_after689.i.i

list_grow_after689.i.i:                           ; preds = %list_grow688.i.i, %list_grow_after654.i.i
  %list_value_base_slot_base705.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot706.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base705.i.i, i64 %1
  %list_value_base707.i.i = load ptr, ptr %list_value_base_slot706.i.i, align 8
  %21 = sext i32 %list_len682.i.i to i64
  %list_value_ptr708.i.i = getelementptr inbounds double, ptr %list_value_base707.i.i, i64 %21
  %list_tag_base_slot_base709.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot710.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base709.i.i, i64 %1
  %list_tag_base711.i.i = load ptr, ptr %list_tag_base_slot710.i.i, align 8
  %list_tag_ptr712.i.i = getelementptr inbounds i32, ptr %list_tag_base711.i.i, i64 %21
  store double 4.000000e+00, ptr %list_value_ptr708.i.i, align 8
  store i32 0, ptr %list_tag_ptr712.i.i, align 4
  %list_len_inc713.i.i = add i32 %list_len682.i.i, 1
  store i32 %list_len_inc713.i.i, ptr %list_length_ptr681.i.i, align 4
  %list_length_ptr_base725.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr726.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base725.i.i, i64 %1
  %list_len727.i.i = load i32, ptr %list_length_ptr726.i.i, align 4
  %list_extend_keep_going1794.not.i.i = icmp eq i32 %list_len727.i.i, 0
  br i1 %list_extend_keep_going1794.not.i.i, label %list_extend_after.i.i, label %list_extend_body.i.i

list_extend_body.i.i:                             ; preds = %list_grow_after689.i.i, %list_grow_after747.i.i
  %storemerge1795.i.i = phi i32 [ %list_extend_next.i.i, %list_grow_after747.i.i ], [ 0, %list_grow_after689.i.i ]
  %list_value_base_slot_base729.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot730.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base729.i.i, i64 %1
  %list_value_base731.i.i = load ptr, ptr %list_value_base_slot730.i.i, align 8
  %22 = sext i32 %storemerge1795.i.i to i64
  %list_value_ptr732.i.i = getelementptr inbounds double, ptr %list_value_base731.i.i, i64 %22
  %list_tag_base_slot_base733.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot734.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base733.i.i, i64 %1
  %list_tag_base735.i.i = load ptr, ptr %list_tag_base_slot734.i.i, align 8
  %list_tag_ptr736.i.i = getelementptr inbounds i32, ptr %list_tag_base735.i.i, i64 %22
  %list_value.i.i = load double, ptr %list_value_ptr732.i.i, align 8
  %list_tag.i.i = load i32, ptr %list_tag_ptr736.i.i, align 4
  %list_length_ptr_base738.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr739.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base738.i.i, i64 %0
  %list_len740.i.i = load i32, ptr %list_length_ptr739.i.i, align 4
  %list_capacity_ptr_base742.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr743.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base742.i.i, i64 %0
  %list_capacity744.i.i = load i32, ptr %list_capacity_ptr743.i.i, align 4
  %list_needs_growth745.not.i.i = icmp ult i32 %list_len740.i.i, %list_capacity744.i.i
  br i1 %list_needs_growth745.not.i.i, label %list_grow_after747.i.i, label %list_grow746.i.i

list_extend_after.i.i:                            ; preds = %list_grow_after747.i.i, %list_grow_after689.i.i
  %list_id782.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id783.i.i = add i32 %list_id782.i.i, 1
  store i32 %next_list_id783.i.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity784.i.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth785.not.i.i = icmp ult i32 %list_id782.i.i, %list_table_capacity784.i.i
  br i1 %list_table_needs_growth785.not.i.i, label %list_table_grow_after787.i.i, label %list_table_grow786.i.i

list_grow746.i.i:                                 ; preds = %list_extend_body.i.i
  %list_capacity_doubled748.i.i = shl i32 %list_capacity744.i.i, 1
  %list_required_capacity749.i.i = add i32 %list_len740.i.i, 1
  %list_new_capacity751.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled748.i.i, i32 %list_required_capacity749.i.i)
  %list_value_bytes752.i.i = shl i32 %list_new_capacity751.i.i, 3
  %list_tag_bytes753.i.i = shl i32 %list_new_capacity751.i.i, 2
  %list_value_base_slot755.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base729.i.i, i64 %0
  %list_tag_base_slot757.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base733.i.i, i64 %0
  %old_list_values758.i.i = load ptr, ptr %list_value_base_slot755.i.i, align 8
  %old_list_tags759.i.i = load ptr, ptr %list_tag_base_slot757.i.i, align 8
  %new_list_values760.i.i = tail call ptr @realloc(ptr %old_list_values758.i.i, i32 %list_value_bytes752.i.i)
  %new_list_tags761.i.i = tail call ptr @realloc(ptr %old_list_tags759.i.i, i32 %list_tag_bytes753.i.i)
  store ptr %new_list_values760.i.i, ptr %list_value_base_slot755.i.i, align 8
  store ptr %new_list_tags761.i.i, ptr %list_tag_base_slot757.i.i, align 8
  store i32 %list_new_capacity751.i.i, ptr %list_capacity_ptr743.i.i, align 4
  br label %list_grow_after747.i.i

list_grow_after747.i.i:                           ; preds = %list_grow746.i.i, %list_extend_body.i.i
  %list_value_base_slot_base763.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot764.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base763.i.i, i64 %0
  %list_value_base765.i.i = load ptr, ptr %list_value_base_slot764.i.i, align 8
  %23 = sext i32 %list_len740.i.i to i64
  %list_value_ptr766.i.i = getelementptr inbounds double, ptr %list_value_base765.i.i, i64 %23
  %list_tag_base_slot_base767.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot768.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base767.i.i, i64 %0
  %list_tag_base769.i.i = load ptr, ptr %list_tag_base_slot768.i.i, align 8
  %list_tag_ptr770.i.i = getelementptr inbounds i32, ptr %list_tag_base769.i.i, i64 %23
  store double %list_value.i.i, ptr %list_value_ptr766.i.i, align 8
  store i32 %list_tag.i.i, ptr %list_tag_ptr770.i.i, align 4
  %list_len_inc771.i.i = add i32 %list_len740.i.i, 1
  store i32 %list_len_inc771.i.i, ptr %list_length_ptr739.i.i, align 4
  %list_extend_next.i.i = add nuw i32 %storemerge1795.i.i, 1
  %list_extend_keep_going.i.i = icmp ult i32 %list_extend_next.i.i, %list_len727.i.i
  br i1 %list_extend_keep_going.i.i, label %list_extend_body.i.i, label %list_extend_after.i.i

list_table_grow786.i.i:                           ; preds = %list_extend_after.i.i
  %list_table_is_empty788.i.i = icmp eq i32 %list_table_capacity784.i.i, 0
  %list_table_doubled789.i.i = shl i32 %list_table_capacity784.i.i, 1
  %list_table_new_capacity790.i.i = select i1 %list_table_is_empty788.i.i, i32 256, i32 %list_table_doubled789.i.i
  %list_table_ptr_bytes791.i.i = shl i32 %list_table_new_capacity790.i.i, 3
  %list_table_i32_bytes792.i.i = shl i32 %list_table_new_capacity790.i.i, 2
  %list_table_old793.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new794.i.i = tail call ptr @realloc(ptr %list_table_old793.i.i, i32 %list_table_ptr_bytes791.i.i)
  store ptr %list_table_new794.i.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old795.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new796.i.i = tail call ptr @realloc(ptr %list_table_old795.i.i, i32 %list_table_ptr_bytes791.i.i)
  store ptr %list_table_new796.i.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old797.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new798.i.i = tail call ptr @realloc(ptr %list_table_old797.i.i, i32 %list_table_i32_bytes792.i.i)
  store ptr %list_table_new798.i.i, ptr @pyib_list_lengths, align 8
  %list_table_old799.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new800.i.i = tail call ptr @realloc(ptr %list_table_old799.i.i, i32 %list_table_i32_bytes792.i.i)
  store ptr %list_table_new800.i.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity790.i.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after787.i.i

list_table_grow_after787.i.i:                     ; preds = %list_table_grow786.i.i, %list_extend_after.i.i
  %list_length_ptr_base801.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %24 = sext i32 %list_id782.i.i to i64
  %list_length_ptr802.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base801.i.i, i64 %24
  store i32 0, ptr %list_length_ptr802.i.i, align 4
  %list_capacity_ptr_base803.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr804.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base803.i.i, i64 %24
  store i32 8, ptr %list_capacity_ptr804.i.i, align 4
  %list_values_alloc805.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc806.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base807.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot808.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base807.i.i, i64 %24
  %list_tag_base_slot_base809.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot810.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base809.i.i, i64 %24
  store ptr %list_values_alloc805.i.i, ptr %list_value_base_slot808.i.i, align 8
  store ptr %list_tags_alloc806.i.i, ptr %list_tag_base_slot810.i.i, align 8
  %list_id816.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id817.i.i = add i32 %list_id816.i.i, 1
  store i32 %next_list_id817.i.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity818.i.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth819.not.i.i = icmp ult i32 %list_id816.i.i, %list_table_capacity818.i.i
  br i1 %list_table_needs_growth819.not.i.i, label %list_table_grow_after821.i.i, label %list_table_grow820.i.i

list_table_grow820.i.i:                           ; preds = %list_table_grow_after787.i.i
  %list_table_is_empty822.i.i = icmp eq i32 %list_table_capacity818.i.i, 0
  %list_table_doubled823.i.i = shl i32 %list_table_capacity818.i.i, 1
  %list_table_new_capacity824.i.i = select i1 %list_table_is_empty822.i.i, i32 256, i32 %list_table_doubled823.i.i
  %list_table_ptr_bytes825.i.i = shl i32 %list_table_new_capacity824.i.i, 3
  %list_table_i32_bytes826.i.i = shl i32 %list_table_new_capacity824.i.i, 2
  %list_table_new828.i.i = tail call ptr @realloc(ptr %list_value_base_slot_base807.i.i, i32 %list_table_ptr_bytes825.i.i)
  store ptr %list_table_new828.i.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old829.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new830.i.i = tail call ptr @realloc(ptr %list_table_old829.i.i, i32 %list_table_ptr_bytes825.i.i)
  store ptr %list_table_new830.i.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old831.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new832.i.i = tail call ptr @realloc(ptr %list_table_old831.i.i, i32 %list_table_i32_bytes826.i.i)
  store ptr %list_table_new832.i.i, ptr @pyib_list_lengths, align 8
  %list_table_old833.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new834.i.i = tail call ptr @realloc(ptr %list_table_old833.i.i, i32 %list_table_i32_bytes826.i.i)
  store ptr %list_table_new834.i.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity824.i.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after821.i.i

list_table_grow_after821.i.i:                     ; preds = %list_table_grow820.i.i, %list_table_grow_after787.i.i
  %list_length_ptr_base835.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_id816.i.i to i64
  %list_length_ptr836.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base835.i.i, i64 %25
  store i32 0, ptr %list_length_ptr836.i.i, align 4
  %list_capacity_ptr_base837.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr838.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base837.i.i, i64 %25
  store i32 8, ptr %list_capacity_ptr838.i.i, align 4
  %list_values_alloc839.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc840.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base841.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot842.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base841.i.i, i64 %25
  %list_tag_base_slot_base843.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot844.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base843.i.i, i64 %25
  store ptr %list_values_alloc839.i.i, ptr %list_value_base_slot842.i.i, align 8
  store ptr %list_tags_alloc840.i.i, ptr %list_tag_base_slot844.i.i, align 8
  %list_length_ptr_base847.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr848.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base847.i.i, i64 %25
  %list_len849.i.i = load i32, ptr %list_length_ptr848.i.i, align 4
  %list_capacity_ptr_base851.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr852.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base851.i.i, i64 %25
  %list_capacity853.i.i = load i32, ptr %list_capacity_ptr852.i.i, align 4
  %list_needs_growth854.not.i.i = icmp ult i32 %list_len849.i.i, %list_capacity853.i.i
  br i1 %list_needs_growth854.not.i.i, label %list_grow_after856.i.i, label %list_grow855.i.i

list_grow855.i.i:                                 ; preds = %list_table_grow_after821.i.i
  %list_capacity_doubled857.i.i = shl i32 %list_capacity853.i.i, 1
  %list_required_capacity858.i.i = add i32 %list_len849.i.i, 1
  %list_new_capacity860.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled857.i.i, i32 %list_required_capacity858.i.i)
  %list_value_bytes861.i.i = shl i32 %list_new_capacity860.i.i, 3
  %list_tag_bytes862.i.i = shl i32 %list_new_capacity860.i.i, 2
  %old_list_values867.i.i = load ptr, ptr %list_value_base_slot842.i.i, align 8
  %new_list_values869.i.i = tail call ptr @realloc(ptr %old_list_values867.i.i, i32 %list_value_bytes861.i.i)
  %new_list_tags870.i.i = tail call ptr @realloc(ptr %list_tags_alloc840.i.i, i32 %list_tag_bytes862.i.i)
  store ptr %new_list_values869.i.i, ptr %list_value_base_slot842.i.i, align 8
  store ptr %new_list_tags870.i.i, ptr %list_tag_base_slot844.i.i, align 8
  store i32 %list_new_capacity860.i.i, ptr %list_capacity_ptr852.i.i, align 4
  br label %list_grow_after856.i.i

list_grow_after856.i.i:                           ; preds = %list_grow855.i.i, %list_table_grow_after821.i.i
  %list_value_base_slot_base872.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot873.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base872.i.i, i64 %25
  %list_value_base874.i.i = load ptr, ptr %list_value_base_slot873.i.i, align 8
  %26 = sext i32 %list_len849.i.i to i64
  %list_value_ptr875.i.i = getelementptr inbounds double, ptr %list_value_base874.i.i, i64 %26
  %list_tag_base_slot_base876.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot877.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base876.i.i, i64 %25
  %list_tag_base878.i.i = load ptr, ptr %list_tag_base_slot877.i.i, align 8
  %list_tag_ptr879.i.i = getelementptr inbounds i32, ptr %list_tag_base878.i.i, i64 %26
  store double 6.000000e+00, ptr %list_value_ptr875.i.i, align 8
  store i32 0, ptr %list_tag_ptr879.i.i, align 4
  %list_len_inc880.i.i = add i32 %list_len849.i.i, 1
  store i32 %list_len_inc880.i.i, ptr %list_length_ptr848.i.i, align 4
  %list_length_ptr_base882.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr883.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base882.i.i, i64 %25
  %list_len884.i.i = load i32, ptr %list_length_ptr883.i.i, align 4
  %list_capacity_ptr_base886.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr887.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base886.i.i, i64 %25
  %list_capacity888.i.i = load i32, ptr %list_capacity_ptr887.i.i, align 4
  %list_needs_growth889.not.i.i = icmp ult i32 %list_len884.i.i, %list_capacity888.i.i
  br i1 %list_needs_growth889.not.i.i, label %list_grow_after891.i.i, label %list_grow890.i.i

list_grow890.i.i:                                 ; preds = %list_grow_after856.i.i
  %list_capacity_doubled892.i.i = shl i32 %list_capacity888.i.i, 1
  %list_required_capacity893.i.i = add i32 %list_len884.i.i, 1
  %list_new_capacity895.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled892.i.i, i32 %list_required_capacity893.i.i)
  %list_value_bytes896.i.i = shl i32 %list_new_capacity895.i.i, 3
  %list_tag_bytes897.i.i = shl i32 %list_new_capacity895.i.i, 2
  %old_list_values902.i.i = load ptr, ptr %list_value_base_slot873.i.i, align 8
  %old_list_tags903.i.i = load ptr, ptr %list_tag_base_slot877.i.i, align 8
  %new_list_values904.i.i = tail call ptr @realloc(ptr %old_list_values902.i.i, i32 %list_value_bytes896.i.i)
  %new_list_tags905.i.i = tail call ptr @realloc(ptr %old_list_tags903.i.i, i32 %list_tag_bytes897.i.i)
  store ptr %new_list_values904.i.i, ptr %list_value_base_slot873.i.i, align 8
  store ptr %new_list_tags905.i.i, ptr %list_tag_base_slot877.i.i, align 8
  store i32 %list_new_capacity895.i.i, ptr %list_capacity_ptr887.i.i, align 4
  br label %list_grow_after891.i.i

list_grow_after891.i.i:                           ; preds = %list_grow890.i.i, %list_grow_after856.i.i
  %list_value_base_slot_base907.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot908.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base907.i.i, i64 %25
  %list_value_base909.i.i = load ptr, ptr %list_value_base_slot908.i.i, align 8
  %27 = sext i32 %list_len884.i.i to i64
  %list_value_ptr910.i.i = getelementptr inbounds double, ptr %list_value_base909.i.i, i64 %27
  %list_tag_base_slot_base911.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot912.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base911.i.i, i64 %25
  %list_tag_base913.i.i = load ptr, ptr %list_tag_base_slot912.i.i, align 8
  %list_tag_ptr914.i.i = getelementptr inbounds i32, ptr %list_tag_base913.i.i, i64 %27
  store double 1.000000e+01, ptr %list_value_ptr910.i.i, align 8
  store i32 0, ptr %list_tag_ptr914.i.i, align 4
  %list_len_inc915.i.i = add i32 %list_len884.i.i, 1
  store i32 %list_len_inc915.i.i, ptr %list_length_ptr883.i.i, align 4
  %list_length_ptr_base917.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr918.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base917.i.i, i64 %25
  %list_len919.i.i = load i32, ptr %list_length_ptr918.i.i, align 4
  %list_capacity_ptr_base921.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr922.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base921.i.i, i64 %25
  %list_capacity923.i.i = load i32, ptr %list_capacity_ptr922.i.i, align 4
  %list_needs_growth924.not.i.i = icmp ult i32 %list_len919.i.i, %list_capacity923.i.i
  br i1 %list_needs_growth924.not.i.i, label %list_grow_after926.i.i, label %list_grow925.i.i

list_grow925.i.i:                                 ; preds = %list_grow_after891.i.i
  %list_capacity_doubled927.i.i = shl i32 %list_capacity923.i.i, 1
  %list_required_capacity928.i.i = add i32 %list_len919.i.i, 1
  %list_new_capacity930.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled927.i.i, i32 %list_required_capacity928.i.i)
  %list_value_bytes931.i.i = shl i32 %list_new_capacity930.i.i, 3
  %list_tag_bytes932.i.i = shl i32 %list_new_capacity930.i.i, 2
  %old_list_values937.i.i = load ptr, ptr %list_value_base_slot908.i.i, align 8
  %old_list_tags938.i.i = load ptr, ptr %list_tag_base_slot912.i.i, align 8
  %new_list_values939.i.i = tail call ptr @realloc(ptr %old_list_values937.i.i, i32 %list_value_bytes931.i.i)
  %new_list_tags940.i.i = tail call ptr @realloc(ptr %old_list_tags938.i.i, i32 %list_tag_bytes932.i.i)
  store ptr %new_list_values939.i.i, ptr %list_value_base_slot908.i.i, align 8
  store ptr %new_list_tags940.i.i, ptr %list_tag_base_slot912.i.i, align 8
  store i32 %list_new_capacity930.i.i, ptr %list_capacity_ptr922.i.i, align 4
  br label %list_grow_after926.i.i

list_grow_after926.i.i:                           ; preds = %list_grow925.i.i, %list_grow_after891.i.i
  %list_value_base_slot_base942.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot943.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base942.i.i, i64 %25
  %list_value_base944.i.i = load ptr, ptr %list_value_base_slot943.i.i, align 8
  %28 = sext i32 %list_len919.i.i to i64
  %list_value_ptr945.i.i = getelementptr inbounds double, ptr %list_value_base944.i.i, i64 %28
  %list_tag_base_slot_base946.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot947.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base946.i.i, i64 %25
  %list_tag_base948.i.i = load ptr, ptr %list_tag_base_slot947.i.i, align 8
  %list_tag_ptr949.i.i = getelementptr inbounds i32, ptr %list_tag_base948.i.i, i64 %28
  store double 1.200000e+01, ptr %list_value_ptr945.i.i, align 8
  store i32 0, ptr %list_tag_ptr949.i.i, align 4
  %list_len_inc950.i.i = add i32 %list_len919.i.i, 1
  store i32 %list_len_inc950.i.i, ptr %list_length_ptr918.i.i, align 4
  %list_length_ptr_base952.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr953.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base952.i.i, i64 %25
  %list_len954.i.i = load i32, ptr %list_length_ptr953.i.i, align 4
  %list_capacity_ptr_base956.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr957.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base956.i.i, i64 %25
  %list_capacity958.i.i = load i32, ptr %list_capacity_ptr957.i.i, align 4
  %list_needs_growth959.not.i.i = icmp ult i32 %list_len954.i.i, %list_capacity958.i.i
  br i1 %list_needs_growth959.not.i.i, label %list_grow_after961.i.i, label %list_grow960.i.i

list_grow960.i.i:                                 ; preds = %list_grow_after926.i.i
  %list_capacity_doubled962.i.i = shl i32 %list_capacity958.i.i, 1
  %list_required_capacity963.i.i = add i32 %list_len954.i.i, 1
  %list_new_capacity965.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled962.i.i, i32 %list_required_capacity963.i.i)
  %list_value_bytes966.i.i = shl i32 %list_new_capacity965.i.i, 3
  %list_tag_bytes967.i.i = shl i32 %list_new_capacity965.i.i, 2
  %old_list_values972.i.i = load ptr, ptr %list_value_base_slot943.i.i, align 8
  %old_list_tags973.i.i = load ptr, ptr %list_tag_base_slot947.i.i, align 8
  %new_list_values974.i.i = tail call ptr @realloc(ptr %old_list_values972.i.i, i32 %list_value_bytes966.i.i)
  %new_list_tags975.i.i = tail call ptr @realloc(ptr %old_list_tags973.i.i, i32 %list_tag_bytes967.i.i)
  store ptr %new_list_values974.i.i, ptr %list_value_base_slot943.i.i, align 8
  store ptr %new_list_tags975.i.i, ptr %list_tag_base_slot947.i.i, align 8
  store i32 %list_new_capacity965.i.i, ptr %list_capacity_ptr957.i.i, align 4
  br label %list_grow_after961.i.i

list_grow_after961.i.i:                           ; preds = %list_grow960.i.i, %list_grow_after926.i.i
  %list_value_base_slot_base977.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot978.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base977.i.i, i64 %25
  %list_value_base979.i.i = load ptr, ptr %list_value_base_slot978.i.i, align 8
  %29 = sext i32 %list_len954.i.i to i64
  %list_value_ptr980.i.i = getelementptr inbounds double, ptr %list_value_base979.i.i, i64 %29
  %list_tag_base_slot_base981.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot982.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base981.i.i, i64 %25
  %list_tag_base983.i.i = load ptr, ptr %list_tag_base_slot982.i.i, align 8
  %list_tag_ptr984.i.i = getelementptr inbounds i32, ptr %list_tag_base983.i.i, i64 %29
  store double 1.300000e+01, ptr %list_value_ptr980.i.i, align 8
  store i32 0, ptr %list_tag_ptr984.i.i, align 4
  %list_len_inc985.i.i = add i32 %list_len954.i.i, 1
  store i32 %list_len_inc985.i.i, ptr %list_length_ptr953.i.i, align 4
  %list_length_ptr_base987.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr988.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base987.i.i, i64 %25
  %list_len989.i.i = load i32, ptr %list_length_ptr988.i.i, align 4
  %list_capacity_ptr_base991.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr992.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base991.i.i, i64 %25
  %list_capacity993.i.i = load i32, ptr %list_capacity_ptr992.i.i, align 4
  %list_needs_growth994.not.i.i = icmp ult i32 %list_len989.i.i, %list_capacity993.i.i
  br i1 %list_needs_growth994.not.i.i, label %list_grow_after996.i.i, label %list_grow995.i.i

list_grow995.i.i:                                 ; preds = %list_grow_after961.i.i
  %list_capacity_doubled997.i.i = shl i32 %list_capacity993.i.i, 1
  %list_required_capacity998.i.i = add i32 %list_len989.i.i, 1
  %list_new_capacity1000.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled997.i.i, i32 %list_required_capacity998.i.i)
  %list_value_bytes1001.i.i = shl i32 %list_new_capacity1000.i.i, 3
  %list_tag_bytes1002.i.i = shl i32 %list_new_capacity1000.i.i, 2
  %old_list_values1007.i.i = load ptr, ptr %list_value_base_slot978.i.i, align 8
  %old_list_tags1008.i.i = load ptr, ptr %list_tag_base_slot982.i.i, align 8
  %new_list_values1009.i.i = tail call ptr @realloc(ptr %old_list_values1007.i.i, i32 %list_value_bytes1001.i.i)
  %new_list_tags1010.i.i = tail call ptr @realloc(ptr %old_list_tags1008.i.i, i32 %list_tag_bytes1002.i.i)
  store ptr %new_list_values1009.i.i, ptr %list_value_base_slot978.i.i, align 8
  store ptr %new_list_tags1010.i.i, ptr %list_tag_base_slot982.i.i, align 8
  store i32 %list_new_capacity1000.i.i, ptr %list_capacity_ptr992.i.i, align 4
  br label %list_grow_after996.i.i

list_grow_after996.i.i:                           ; preds = %list_grow995.i.i, %list_grow_after961.i.i
  %list_value_base_slot_base1012.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1013.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1012.i.i, i64 %25
  %list_value_base1014.i.i = load ptr, ptr %list_value_base_slot1013.i.i, align 8
  %30 = sext i32 %list_len989.i.i to i64
  %list_value_ptr1015.i.i = getelementptr inbounds double, ptr %list_value_base1014.i.i, i64 %30
  %list_tag_base_slot_base1016.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1017.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1016.i.i, i64 %25
  %list_tag_base1018.i.i = load ptr, ptr %list_tag_base_slot1017.i.i, align 8
  %list_tag_ptr1019.i.i = getelementptr inbounds i32, ptr %list_tag_base1018.i.i, i64 %30
  store double 7.000000e+00, ptr %list_value_ptr1015.i.i, align 8
  store i32 0, ptr %list_tag_ptr1019.i.i, align 4
  %list_len_inc1020.i.i = add i32 %list_len989.i.i, 1
  store i32 %list_len_inc1020.i.i, ptr %list_length_ptr988.i.i, align 4
  %list_length_ptr_base1022.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1023.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1022.i.i, i64 %25
  %list_len1024.i.i = load i32, ptr %list_length_ptr1023.i.i, align 4
  %list_capacity_ptr_base1026.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1027.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1026.i.i, i64 %25
  %list_capacity1028.i.i = load i32, ptr %list_capacity_ptr1027.i.i, align 4
  %list_needs_growth1029.not.i.i = icmp ult i32 %list_len1024.i.i, %list_capacity1028.i.i
  br i1 %list_needs_growth1029.not.i.i, label %list_grow_after1031.i.i, label %list_grow1030.i.i

list_grow1030.i.i:                                ; preds = %list_grow_after996.i.i
  %list_capacity_doubled1032.i.i = shl i32 %list_capacity1028.i.i, 1
  %list_required_capacity1033.i.i = add i32 %list_len1024.i.i, 1
  %list_new_capacity1035.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1032.i.i, i32 %list_required_capacity1033.i.i)
  %list_value_bytes1036.i.i = shl i32 %list_new_capacity1035.i.i, 3
  %list_tag_bytes1037.i.i = shl i32 %list_new_capacity1035.i.i, 2
  %old_list_values1042.i.i = load ptr, ptr %list_value_base_slot1013.i.i, align 8
  %old_list_tags1043.i.i = load ptr, ptr %list_tag_base_slot1017.i.i, align 8
  %new_list_values1044.i.i = tail call ptr @realloc(ptr %old_list_values1042.i.i, i32 %list_value_bytes1036.i.i)
  %new_list_tags1045.i.i = tail call ptr @realloc(ptr %old_list_tags1043.i.i, i32 %list_tag_bytes1037.i.i)
  store ptr %new_list_values1044.i.i, ptr %list_value_base_slot1013.i.i, align 8
  store ptr %new_list_tags1045.i.i, ptr %list_tag_base_slot1017.i.i, align 8
  store i32 %list_new_capacity1035.i.i, ptr %list_capacity_ptr1027.i.i, align 4
  br label %list_grow_after1031.i.i

list_grow_after1031.i.i:                          ; preds = %list_grow1030.i.i, %list_grow_after996.i.i
  %list_value_base_slot_base1047.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1048.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1047.i.i, i64 %25
  %list_value_base1049.i.i = load ptr, ptr %list_value_base_slot1048.i.i, align 8
  %31 = sext i32 %list_len1024.i.i to i64
  %list_value_ptr1050.i.i = getelementptr inbounds double, ptr %list_value_base1049.i.i, i64 %31
  %list_tag_base_slot_base1051.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1052.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1051.i.i, i64 %25
  %list_tag_base1053.i.i = load ptr, ptr %list_tag_base_slot1052.i.i, align 8
  %list_tag_ptr1054.i.i = getelementptr inbounds i32, ptr %list_tag_base1053.i.i, i64 %31
  store double 9.000000e+00, ptr %list_value_ptr1050.i.i, align 8
  store i32 0, ptr %list_tag_ptr1054.i.i, align 4
  %list_len_inc1055.i.i = add i32 %list_len1024.i.i, 1
  store i32 %list_len_inc1055.i.i, ptr %list_length_ptr1023.i.i, align 4
  %list_length_ptr_base1057.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1058.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1057.i.i, i64 %25
  %list_len1059.i.i = load i32, ptr %list_length_ptr1058.i.i, align 4
  %list_capacity_ptr_base1061.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1062.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1061.i.i, i64 %25
  %list_capacity1063.i.i = load i32, ptr %list_capacity_ptr1062.i.i, align 4
  %list_needs_growth1064.not.i.i = icmp ult i32 %list_len1059.i.i, %list_capacity1063.i.i
  br i1 %list_needs_growth1064.not.i.i, label %list_grow_after1066.i.i, label %list_grow1065.i.i

list_grow1065.i.i:                                ; preds = %list_grow_after1031.i.i
  %list_capacity_doubled1067.i.i = shl i32 %list_capacity1063.i.i, 1
  %list_required_capacity1068.i.i = add i32 %list_len1059.i.i, 1
  %list_new_capacity1070.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1067.i.i, i32 %list_required_capacity1068.i.i)
  %list_value_bytes1071.i.i = shl i32 %list_new_capacity1070.i.i, 3
  %list_tag_bytes1072.i.i = shl i32 %list_new_capacity1070.i.i, 2
  %old_list_values1077.i.i = load ptr, ptr %list_value_base_slot1048.i.i, align 8
  %old_list_tags1078.i.i = load ptr, ptr %list_tag_base_slot1052.i.i, align 8
  %new_list_values1079.i.i = tail call ptr @realloc(ptr %old_list_values1077.i.i, i32 %list_value_bytes1071.i.i)
  %new_list_tags1080.i.i = tail call ptr @realloc(ptr %old_list_tags1078.i.i, i32 %list_tag_bytes1072.i.i)
  store ptr %new_list_values1079.i.i, ptr %list_value_base_slot1048.i.i, align 8
  store ptr %new_list_tags1080.i.i, ptr %list_tag_base_slot1052.i.i, align 8
  store i32 %list_new_capacity1070.i.i, ptr %list_capacity_ptr1062.i.i, align 4
  br label %list_grow_after1066.i.i

list_grow_after1066.i.i:                          ; preds = %list_grow1065.i.i, %list_grow_after1031.i.i
  %list_value_base_slot_base1082.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1083.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1082.i.i, i64 %25
  %list_value_base1084.i.i = load ptr, ptr %list_value_base_slot1083.i.i, align 8
  %32 = sext i32 %list_len1059.i.i to i64
  %list_value_ptr1085.i.i = getelementptr inbounds double, ptr %list_value_base1084.i.i, i64 %32
  %list_tag_base_slot_base1086.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1087.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1086.i.i, i64 %25
  %list_tag_base1088.i.i = load ptr, ptr %list_tag_base_slot1087.i.i, align 8
  %list_tag_ptr1089.i.i = getelementptr inbounds i32, ptr %list_tag_base1088.i.i, i64 %32
  store double 1.800000e+01, ptr %list_value_ptr1085.i.i, align 8
  store i32 0, ptr %list_tag_ptr1089.i.i, align 4
  %list_len_inc1090.i.i = add i32 %list_len1059.i.i, 1
  store i32 %list_len_inc1090.i.i, ptr %list_length_ptr1058.i.i, align 4
  %list_length_ptr_base1092.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1093.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1092.i.i, i64 %25
  %list_len1094.i.i = load i32, ptr %list_length_ptr1093.i.i, align 4
  %list_capacity_ptr_base1096.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1097.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1096.i.i, i64 %25
  %list_capacity1098.i.i = load i32, ptr %list_capacity_ptr1097.i.i, align 4
  %list_needs_growth1099.not.i.i = icmp ult i32 %list_len1094.i.i, %list_capacity1098.i.i
  br i1 %list_needs_growth1099.not.i.i, label %list_grow_after1101.i.i, label %list_grow1100.i.i

list_grow1100.i.i:                                ; preds = %list_grow_after1066.i.i
  %list_capacity_doubled1102.i.i = shl i32 %list_capacity1098.i.i, 1
  %list_required_capacity1103.i.i = add i32 %list_len1094.i.i, 1
  %list_new_capacity1105.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1102.i.i, i32 %list_required_capacity1103.i.i)
  %list_value_bytes1106.i.i = shl i32 %list_new_capacity1105.i.i, 3
  %list_tag_bytes1107.i.i = shl i32 %list_new_capacity1105.i.i, 2
  %old_list_values1112.i.i = load ptr, ptr %list_value_base_slot1083.i.i, align 8
  %old_list_tags1113.i.i = load ptr, ptr %list_tag_base_slot1087.i.i, align 8
  %new_list_values1114.i.i = tail call ptr @realloc(ptr %old_list_values1112.i.i, i32 %list_value_bytes1106.i.i)
  %new_list_tags1115.i.i = tail call ptr @realloc(ptr %old_list_tags1113.i.i, i32 %list_tag_bytes1107.i.i)
  store ptr %new_list_values1114.i.i, ptr %list_value_base_slot1083.i.i, align 8
  store ptr %new_list_tags1115.i.i, ptr %list_tag_base_slot1087.i.i, align 8
  store i32 %list_new_capacity1105.i.i, ptr %list_capacity_ptr1097.i.i, align 4
  br label %list_grow_after1101.i.i

list_grow_after1101.i.i:                          ; preds = %list_grow1100.i.i, %list_grow_after1066.i.i
  %list_value_base_slot_base1117.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1118.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1117.i.i, i64 %25
  %list_value_base1119.i.i = load ptr, ptr %list_value_base_slot1118.i.i, align 8
  %33 = sext i32 %list_len1094.i.i to i64
  %list_value_ptr1120.i.i = getelementptr inbounds double, ptr %list_value_base1119.i.i, i64 %33
  %list_tag_base_slot_base1121.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1122.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1121.i.i, i64 %25
  %list_tag_base1123.i.i = load ptr, ptr %list_tag_base_slot1122.i.i, align 8
  %list_tag_ptr1124.i.i = getelementptr inbounds i32, ptr %list_tag_base1123.i.i, i64 %33
  store double 1.100000e+01, ptr %list_value_ptr1120.i.i, align 8
  store i32 0, ptr %list_tag_ptr1124.i.i, align 4
  %list_len_inc1125.i.i = add i32 %list_len1094.i.i, 1
  store i32 %list_len_inc1125.i.i, ptr %list_length_ptr1093.i.i, align 4
  %list_length_ptr_base1127.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1128.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1127.i.i, i64 %25
  %list_len1129.i.i = load i32, ptr %list_length_ptr1128.i.i, align 4
  %list_capacity_ptr_base1131.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1132.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1131.i.i, i64 %25
  %list_capacity1133.i.i = load i32, ptr %list_capacity_ptr1132.i.i, align 4
  %list_needs_growth1134.not.i.i = icmp ult i32 %list_len1129.i.i, %list_capacity1133.i.i
  br i1 %list_needs_growth1134.not.i.i, label %list_grow_after1136.i.i, label %list_grow1135.i.i

list_grow1135.i.i:                                ; preds = %list_grow_after1101.i.i
  %list_capacity_doubled1137.i.i = shl i32 %list_capacity1133.i.i, 1
  %list_required_capacity1138.i.i = add i32 %list_len1129.i.i, 1
  %list_new_capacity1140.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1137.i.i, i32 %list_required_capacity1138.i.i)
  %list_value_bytes1141.i.i = shl i32 %list_new_capacity1140.i.i, 3
  %list_tag_bytes1142.i.i = shl i32 %list_new_capacity1140.i.i, 2
  %old_list_values1147.i.i = load ptr, ptr %list_value_base_slot1118.i.i, align 8
  %old_list_tags1148.i.i = load ptr, ptr %list_tag_base_slot1122.i.i, align 8
  %new_list_values1149.i.i = tail call ptr @realloc(ptr %old_list_values1147.i.i, i32 %list_value_bytes1141.i.i)
  %new_list_tags1150.i.i = tail call ptr @realloc(ptr %old_list_tags1148.i.i, i32 %list_tag_bytes1142.i.i)
  store ptr %new_list_values1149.i.i, ptr %list_value_base_slot1118.i.i, align 8
  store ptr %new_list_tags1150.i.i, ptr %list_tag_base_slot1122.i.i, align 8
  store i32 %list_new_capacity1140.i.i, ptr %list_capacity_ptr1132.i.i, align 4
  br label %list_grow_after1136.i.i

list_grow_after1136.i.i:                          ; preds = %list_grow1135.i.i, %list_grow_after1101.i.i
  %list_value_base_slot_base1152.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1153.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1152.i.i, i64 %25
  %list_value_base1154.i.i = load ptr, ptr %list_value_base_slot1153.i.i, align 8
  %34 = sext i32 %list_len1129.i.i to i64
  %list_value_ptr1155.i.i = getelementptr inbounds double, ptr %list_value_base1154.i.i, i64 %34
  %list_tag_base_slot_base1156.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1157.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1156.i.i, i64 %25
  %list_tag_base1158.i.i = load ptr, ptr %list_tag_base_slot1157.i.i, align 8
  %list_tag_ptr1159.i.i = getelementptr inbounds i32, ptr %list_tag_base1158.i.i, i64 %34
  store double 5.000000e+00, ptr %list_value_ptr1155.i.i, align 8
  store i32 0, ptr %list_tag_ptr1159.i.i, align 4
  %list_len_inc1160.i.i = add i32 %list_len1129.i.i, 1
  store i32 %list_len_inc1160.i.i, ptr %list_length_ptr1128.i.i, align 4
  %list_length_ptr_base1162.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1163.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1162.i.i, i64 %25
  %list_len1164.i.i = load i32, ptr %list_length_ptr1163.i.i, align 4
  %list_capacity_ptr_base1166.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1167.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1166.i.i, i64 %25
  %list_capacity1168.i.i = load i32, ptr %list_capacity_ptr1167.i.i, align 4
  %list_needs_growth1169.not.i.i = icmp ult i32 %list_len1164.i.i, %list_capacity1168.i.i
  br i1 %list_needs_growth1169.not.i.i, label %list_grow_after1171.i.i, label %list_grow1170.i.i

list_grow1170.i.i:                                ; preds = %list_grow_after1136.i.i
  %list_capacity_doubled1172.i.i = shl i32 %list_capacity1168.i.i, 1
  %list_required_capacity1173.i.i = add i32 %list_len1164.i.i, 1
  %list_new_capacity1175.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1172.i.i, i32 %list_required_capacity1173.i.i)
  %list_value_bytes1176.i.i = shl i32 %list_new_capacity1175.i.i, 3
  %list_tag_bytes1177.i.i = shl i32 %list_new_capacity1175.i.i, 2
  %old_list_values1182.i.i = load ptr, ptr %list_value_base_slot1153.i.i, align 8
  %old_list_tags1183.i.i = load ptr, ptr %list_tag_base_slot1157.i.i, align 8
  %new_list_values1184.i.i = tail call ptr @realloc(ptr %old_list_values1182.i.i, i32 %list_value_bytes1176.i.i)
  %new_list_tags1185.i.i = tail call ptr @realloc(ptr %old_list_tags1183.i.i, i32 %list_tag_bytes1177.i.i)
  store ptr %new_list_values1184.i.i, ptr %list_value_base_slot1153.i.i, align 8
  store ptr %new_list_tags1185.i.i, ptr %list_tag_base_slot1157.i.i, align 8
  store i32 %list_new_capacity1175.i.i, ptr %list_capacity_ptr1167.i.i, align 4
  br label %list_grow_after1171.i.i

list_grow_after1171.i.i:                          ; preds = %list_grow1170.i.i, %list_grow_after1136.i.i
  %list_value_base_slot_base1187.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1188.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1187.i.i, i64 %25
  %list_value_base1189.i.i = load ptr, ptr %list_value_base_slot1188.i.i, align 8
  %35 = sext i32 %list_len1164.i.i to i64
  %list_value_ptr1190.i.i = getelementptr inbounds double, ptr %list_value_base1189.i.i, i64 %35
  %list_tag_base_slot_base1191.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1192.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1191.i.i, i64 %25
  %list_tag_base1193.i.i = load ptr, ptr %list_tag_base_slot1192.i.i, align 8
  %list_tag_ptr1194.i.i = getelementptr inbounds i32, ptr %list_tag_base1193.i.i, i64 %35
  store double 3.000000e+00, ptr %list_value_ptr1190.i.i, align 8
  store i32 0, ptr %list_tag_ptr1194.i.i, align 4
  %list_len_inc1195.i.i = add i32 %list_len1164.i.i, 1
  store i32 %list_len_inc1195.i.i, ptr %list_length_ptr1163.i.i, align 4
  %list_length_ptr_base1197.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1198.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1197.i.i, i64 %25
  %list_len1199.i.i = load i32, ptr %list_length_ptr1198.i.i, align 4
  %list_capacity_ptr_base1201.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1202.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1201.i.i, i64 %25
  %list_capacity1203.i.i = load i32, ptr %list_capacity_ptr1202.i.i, align 4
  %list_needs_growth1204.not.i.i = icmp ult i32 %list_len1199.i.i, %list_capacity1203.i.i
  br i1 %list_needs_growth1204.not.i.i, label %list_grow_after1206.i.i, label %list_grow1205.i.i

list_grow1205.i.i:                                ; preds = %list_grow_after1171.i.i
  %list_capacity_doubled1207.i.i = shl i32 %list_capacity1203.i.i, 1
  %list_required_capacity1208.i.i = add i32 %list_len1199.i.i, 1
  %list_new_capacity1210.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1207.i.i, i32 %list_required_capacity1208.i.i)
  %list_value_bytes1211.i.i = shl i32 %list_new_capacity1210.i.i, 3
  %list_tag_bytes1212.i.i = shl i32 %list_new_capacity1210.i.i, 2
  %old_list_values1217.i.i = load ptr, ptr %list_value_base_slot1188.i.i, align 8
  %old_list_tags1218.i.i = load ptr, ptr %list_tag_base_slot1192.i.i, align 8
  %new_list_values1219.i.i = tail call ptr @realloc(ptr %old_list_values1217.i.i, i32 %list_value_bytes1211.i.i)
  %new_list_tags1220.i.i = tail call ptr @realloc(ptr %old_list_tags1218.i.i, i32 %list_tag_bytes1212.i.i)
  store ptr %new_list_values1219.i.i, ptr %list_value_base_slot1188.i.i, align 8
  store ptr %new_list_tags1220.i.i, ptr %list_tag_base_slot1192.i.i, align 8
  store i32 %list_new_capacity1210.i.i, ptr %list_capacity_ptr1202.i.i, align 4
  br label %list_grow_after1206.i.i

list_grow_after1206.i.i:                          ; preds = %list_grow1205.i.i, %list_grow_after1171.i.i
  %list_value_base_slot_base1222.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1223.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1222.i.i, i64 %25
  %list_value_base1224.i.i = load ptr, ptr %list_value_base_slot1223.i.i, align 8
  %36 = sext i32 %list_len1199.i.i to i64
  %list_value_ptr1225.i.i = getelementptr inbounds double, ptr %list_value_base1224.i.i, i64 %36
  %list_tag_base_slot_base1226.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1227.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1226.i.i, i64 %25
  %list_tag_base1228.i.i = load ptr, ptr %list_tag_base_slot1227.i.i, align 8
  %list_tag_ptr1229.i.i = getelementptr inbounds i32, ptr %list_tag_base1228.i.i, i64 %36
  store double 1.200000e+01, ptr %list_value_ptr1225.i.i, align 8
  store i32 0, ptr %list_tag_ptr1229.i.i, align 4
  %list_len_inc1230.i.i = add i32 %list_len1199.i.i, 1
  store i32 %list_len_inc1230.i.i, ptr %list_length_ptr1198.i.i, align 4
  %list_length_ptr_base1232.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1233.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1232.i.i, i64 %25
  %list_len1234.i.i = load i32, ptr %list_length_ptr1233.i.i, align 4
  %list_capacity_ptr_base1236.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1237.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1236.i.i, i64 %25
  %list_capacity1238.i.i = load i32, ptr %list_capacity_ptr1237.i.i, align 4
  %list_needs_growth1239.not.i.i = icmp ult i32 %list_len1234.i.i, %list_capacity1238.i.i
  br i1 %list_needs_growth1239.not.i.i, label %list_grow_after1241.i.i, label %list_grow1240.i.i

list_grow1240.i.i:                                ; preds = %list_grow_after1206.i.i
  %list_capacity_doubled1242.i.i = shl i32 %list_capacity1238.i.i, 1
  %list_required_capacity1243.i.i = add i32 %list_len1234.i.i, 1
  %list_new_capacity1245.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1242.i.i, i32 %list_required_capacity1243.i.i)
  %list_value_bytes1246.i.i = shl i32 %list_new_capacity1245.i.i, 3
  %list_tag_bytes1247.i.i = shl i32 %list_new_capacity1245.i.i, 2
  %old_list_values1252.i.i = load ptr, ptr %list_value_base_slot1223.i.i, align 8
  %old_list_tags1253.i.i = load ptr, ptr %list_tag_base_slot1227.i.i, align 8
  %new_list_values1254.i.i = tail call ptr @realloc(ptr %old_list_values1252.i.i, i32 %list_value_bytes1246.i.i)
  %new_list_tags1255.i.i = tail call ptr @realloc(ptr %old_list_tags1253.i.i, i32 %list_tag_bytes1247.i.i)
  store ptr %new_list_values1254.i.i, ptr %list_value_base_slot1223.i.i, align 8
  store ptr %new_list_tags1255.i.i, ptr %list_tag_base_slot1227.i.i, align 8
  store i32 %list_new_capacity1245.i.i, ptr %list_capacity_ptr1237.i.i, align 4
  br label %list_grow_after1241.i.i

list_grow_after1241.i.i:                          ; preds = %list_grow1240.i.i, %list_grow_after1206.i.i
  %list_value_base_slot_base1257.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1258.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1257.i.i, i64 %25
  %list_value_base1259.i.i = load ptr, ptr %list_value_base_slot1258.i.i, align 8
  %37 = sext i32 %list_len1234.i.i to i64
  %list_value_ptr1260.i.i = getelementptr inbounds double, ptr %list_value_base1259.i.i, i64 %37
  %list_tag_base_slot_base1261.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1262.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1261.i.i, i64 %25
  %list_tag_base1263.i.i = load ptr, ptr %list_tag_base_slot1262.i.i, align 8
  %list_tag_ptr1264.i.i = getelementptr inbounds i32, ptr %list_tag_base1263.i.i, i64 %37
  store double 1.600000e+01, ptr %list_value_ptr1260.i.i, align 8
  store i32 0, ptr %list_tag_ptr1264.i.i, align 4
  %list_len_inc1265.i.i = add i32 %list_len1234.i.i, 1
  store i32 %list_len_inc1265.i.i, ptr %list_length_ptr1233.i.i, align 4
  %list_length_ptr_base1267.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1268.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1267.i.i, i64 %25
  %list_len1269.i.i = load i32, ptr %list_length_ptr1268.i.i, align 4
  %list_capacity_ptr_base1271.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1272.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1271.i.i, i64 %25
  %list_capacity1273.i.i = load i32, ptr %list_capacity_ptr1272.i.i, align 4
  %list_needs_growth1274.not.i.i = icmp ult i32 %list_len1269.i.i, %list_capacity1273.i.i
  br i1 %list_needs_growth1274.not.i.i, label %list_grow_after1276.i.i, label %list_grow1275.i.i

list_grow1275.i.i:                                ; preds = %list_grow_after1241.i.i
  %list_capacity_doubled1277.i.i = shl i32 %list_capacity1273.i.i, 1
  %list_required_capacity1278.i.i = add i32 %list_len1269.i.i, 1
  %list_new_capacity1280.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1277.i.i, i32 %list_required_capacity1278.i.i)
  %list_value_bytes1281.i.i = shl i32 %list_new_capacity1280.i.i, 3
  %list_tag_bytes1282.i.i = shl i32 %list_new_capacity1280.i.i, 2
  %old_list_values1287.i.i = load ptr, ptr %list_value_base_slot1258.i.i, align 8
  %old_list_tags1288.i.i = load ptr, ptr %list_tag_base_slot1262.i.i, align 8
  %new_list_values1289.i.i = tail call ptr @realloc(ptr %old_list_values1287.i.i, i32 %list_value_bytes1281.i.i)
  %new_list_tags1290.i.i = tail call ptr @realloc(ptr %old_list_tags1288.i.i, i32 %list_tag_bytes1282.i.i)
  store ptr %new_list_values1289.i.i, ptr %list_value_base_slot1258.i.i, align 8
  store ptr %new_list_tags1290.i.i, ptr %list_tag_base_slot1262.i.i, align 8
  store i32 %list_new_capacity1280.i.i, ptr %list_capacity_ptr1272.i.i, align 4
  br label %list_grow_after1276.i.i

list_grow_after1276.i.i:                          ; preds = %list_grow1275.i.i, %list_grow_after1241.i.i
  %list_value_base_slot_base1292.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1293.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1292.i.i, i64 %25
  %list_value_base1294.i.i = load ptr, ptr %list_value_base_slot1293.i.i, align 8
  %38 = sext i32 %list_len1269.i.i to i64
  %list_value_ptr1295.i.i = getelementptr inbounds double, ptr %list_value_base1294.i.i, i64 %38
  %list_tag_base_slot_base1296.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1297.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1296.i.i, i64 %25
  %list_tag_base1298.i.i = load ptr, ptr %list_tag_base_slot1297.i.i, align 8
  %list_tag_ptr1299.i.i = getelementptr inbounds i32, ptr %list_tag_base1298.i.i, i64 %38
  store double 1.500000e+01, ptr %list_value_ptr1295.i.i, align 8
  store i32 0, ptr %list_tag_ptr1299.i.i, align 4
  %list_len_inc1300.i.i = add i32 %list_len1269.i.i, 1
  store i32 %list_len_inc1300.i.i, ptr %list_length_ptr1268.i.i, align 4
  %list_length_ptr_base1302.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1303.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1302.i.i, i64 %25
  %list_len1304.i.i = load i32, ptr %list_length_ptr1303.i.i, align 4
  %list_capacity_ptr_base1306.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1307.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1306.i.i, i64 %25
  %list_capacity1308.i.i = load i32, ptr %list_capacity_ptr1307.i.i, align 4
  %list_needs_growth1309.not.i.i = icmp ult i32 %list_len1304.i.i, %list_capacity1308.i.i
  br i1 %list_needs_growth1309.not.i.i, label %list_grow_after1311.i.i, label %list_grow1310.i.i

list_grow1310.i.i:                                ; preds = %list_grow_after1276.i.i
  %list_capacity_doubled1312.i.i = shl i32 %list_capacity1308.i.i, 1
  %list_required_capacity1313.i.i = add i32 %list_len1304.i.i, 1
  %list_new_capacity1315.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1312.i.i, i32 %list_required_capacity1313.i.i)
  %list_value_bytes1316.i.i = shl i32 %list_new_capacity1315.i.i, 3
  %list_tag_bytes1317.i.i = shl i32 %list_new_capacity1315.i.i, 2
  %old_list_values1322.i.i = load ptr, ptr %list_value_base_slot1293.i.i, align 8
  %old_list_tags1323.i.i = load ptr, ptr %list_tag_base_slot1297.i.i, align 8
  %new_list_values1324.i.i = tail call ptr @realloc(ptr %old_list_values1322.i.i, i32 %list_value_bytes1316.i.i)
  %new_list_tags1325.i.i = tail call ptr @realloc(ptr %old_list_tags1323.i.i, i32 %list_tag_bytes1317.i.i)
  store ptr %new_list_values1324.i.i, ptr %list_value_base_slot1293.i.i, align 8
  store ptr %new_list_tags1325.i.i, ptr %list_tag_base_slot1297.i.i, align 8
  store i32 %list_new_capacity1315.i.i, ptr %list_capacity_ptr1307.i.i, align 4
  br label %list_grow_after1311.i.i

list_grow_after1311.i.i:                          ; preds = %list_grow1310.i.i, %list_grow_after1276.i.i
  %list_value_base_slot_base1327.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1328.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1327.i.i, i64 %25
  %list_value_base1329.i.i = load ptr, ptr %list_value_base_slot1328.i.i, align 8
  %39 = sext i32 %list_len1304.i.i to i64
  %list_value_ptr1330.i.i = getelementptr inbounds double, ptr %list_value_base1329.i.i, i64 %39
  %list_tag_base_slot_base1331.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1332.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1331.i.i, i64 %25
  %list_tag_base1333.i.i = load ptr, ptr %list_tag_base_slot1332.i.i, align 8
  %list_tag_ptr1334.i.i = getelementptr inbounds i32, ptr %list_tag_base1333.i.i, i64 %39
  store double 8.000000e+00, ptr %list_value_ptr1330.i.i, align 8
  store i32 0, ptr %list_tag_ptr1334.i.i, align 4
  %list_len_inc1335.i.i = add i32 %list_len1304.i.i, 1
  store i32 %list_len_inc1335.i.i, ptr %list_length_ptr1303.i.i, align 4
  %list_length_ptr_base1337.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1338.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1337.i.i, i64 %25
  %list_len1339.i.i = load i32, ptr %list_length_ptr1338.i.i, align 4
  %list_capacity_ptr_base1341.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1342.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1341.i.i, i64 %25
  %list_capacity1343.i.i = load i32, ptr %list_capacity_ptr1342.i.i, align 4
  %list_needs_growth1344.not.i.i = icmp ult i32 %list_len1339.i.i, %list_capacity1343.i.i
  br i1 %list_needs_growth1344.not.i.i, label %list_grow_after1346.i.i, label %list_grow1345.i.i

list_grow1345.i.i:                                ; preds = %list_grow_after1311.i.i
  %list_capacity_doubled1347.i.i = shl i32 %list_capacity1343.i.i, 1
  %list_required_capacity1348.i.i = add i32 %list_len1339.i.i, 1
  %list_new_capacity1350.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1347.i.i, i32 %list_required_capacity1348.i.i)
  %list_value_bytes1351.i.i = shl i32 %list_new_capacity1350.i.i, 3
  %list_tag_bytes1352.i.i = shl i32 %list_new_capacity1350.i.i, 2
  %old_list_values1357.i.i = load ptr, ptr %list_value_base_slot1328.i.i, align 8
  %old_list_tags1358.i.i = load ptr, ptr %list_tag_base_slot1332.i.i, align 8
  %new_list_values1359.i.i = tail call ptr @realloc(ptr %old_list_values1357.i.i, i32 %list_value_bytes1351.i.i)
  %new_list_tags1360.i.i = tail call ptr @realloc(ptr %old_list_tags1358.i.i, i32 %list_tag_bytes1352.i.i)
  store ptr %new_list_values1359.i.i, ptr %list_value_base_slot1328.i.i, align 8
  store ptr %new_list_tags1360.i.i, ptr %list_tag_base_slot1332.i.i, align 8
  store i32 %list_new_capacity1350.i.i, ptr %list_capacity_ptr1342.i.i, align 4
  br label %list_grow_after1346.i.i

list_grow_after1346.i.i:                          ; preds = %list_grow1345.i.i, %list_grow_after1311.i.i
  %list_value_base_slot_base1362.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1363.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1362.i.i, i64 %25
  %list_value_base1364.i.i = load ptr, ptr %list_value_base_slot1363.i.i, align 8
  %40 = sext i32 %list_len1339.i.i to i64
  %list_value_ptr1365.i.i = getelementptr inbounds double, ptr %list_value_base1364.i.i, i64 %40
  %list_tag_base_slot_base1366.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1367.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1366.i.i, i64 %25
  %list_tag_base1368.i.i = load ptr, ptr %list_tag_base_slot1367.i.i, align 8
  %list_tag_ptr1369.i.i = getelementptr inbounds i32, ptr %list_tag_base1368.i.i, i64 %40
  store double 9.000000e+00, ptr %list_value_ptr1365.i.i, align 8
  store i32 0, ptr %list_tag_ptr1369.i.i, align 4
  %list_len_inc1370.i.i = add i32 %list_len1339.i.i, 1
  store i32 %list_len_inc1370.i.i, ptr %list_length_ptr1338.i.i, align 4
  %list_length_ptr_base1372.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1373.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1372.i.i, i64 %25
  %list_len1374.i.i = load i32, ptr %list_length_ptr1373.i.i, align 4
  %list_capacity_ptr_base1376.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1377.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1376.i.i, i64 %25
  %list_capacity1378.i.i = load i32, ptr %list_capacity_ptr1377.i.i, align 4
  %list_needs_growth1379.not.i.i = icmp ult i32 %list_len1374.i.i, %list_capacity1378.i.i
  br i1 %list_needs_growth1379.not.i.i, label %list_grow_after1381.i.i, label %list_grow1380.i.i

list_grow1380.i.i:                                ; preds = %list_grow_after1346.i.i
  %list_capacity_doubled1382.i.i = shl i32 %list_capacity1378.i.i, 1
  %list_required_capacity1383.i.i = add i32 %list_len1374.i.i, 1
  %list_new_capacity1385.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1382.i.i, i32 %list_required_capacity1383.i.i)
  %list_value_bytes1386.i.i = shl i32 %list_new_capacity1385.i.i, 3
  %list_tag_bytes1387.i.i = shl i32 %list_new_capacity1385.i.i, 2
  %old_list_values1392.i.i = load ptr, ptr %list_value_base_slot1363.i.i, align 8
  %old_list_tags1393.i.i = load ptr, ptr %list_tag_base_slot1367.i.i, align 8
  %new_list_values1394.i.i = tail call ptr @realloc(ptr %old_list_values1392.i.i, i32 %list_value_bytes1386.i.i)
  %new_list_tags1395.i.i = tail call ptr @realloc(ptr %old_list_tags1393.i.i, i32 %list_tag_bytes1387.i.i)
  store ptr %new_list_values1394.i.i, ptr %list_value_base_slot1363.i.i, align 8
  store ptr %new_list_tags1395.i.i, ptr %list_tag_base_slot1367.i.i, align 8
  store i32 %list_new_capacity1385.i.i, ptr %list_capacity_ptr1377.i.i, align 4
  br label %list_grow_after1381.i.i

list_grow_after1381.i.i:                          ; preds = %list_grow1380.i.i, %list_grow_after1346.i.i
  %list_value_base_slot_base1397.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1398.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1397.i.i, i64 %25
  %list_value_base1399.i.i = load ptr, ptr %list_value_base_slot1398.i.i, align 8
  %41 = sext i32 %list_len1374.i.i to i64
  %list_value_ptr1400.i.i = getelementptr inbounds double, ptr %list_value_base1399.i.i, i64 %41
  %list_tag_base_slot_base1401.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1402.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1401.i.i, i64 %25
  %list_tag_base1403.i.i = load ptr, ptr %list_tag_base_slot1402.i.i, align 8
  %list_tag_ptr1404.i.i = getelementptr inbounds i32, ptr %list_tag_base1403.i.i, i64 %41
  store double 1.000000e+01, ptr %list_value_ptr1400.i.i, align 8
  store i32 0, ptr %list_tag_ptr1404.i.i, align 4
  %list_len_inc1405.i.i = add i32 %list_len1374.i.i, 1
  store i32 %list_len_inc1405.i.i, ptr %list_length_ptr1373.i.i, align 4
  %list_length_ptr_base1407.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1408.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1407.i.i, i64 %25
  %list_len1409.i.i = load i32, ptr %list_length_ptr1408.i.i, align 4
  %list_capacity_ptr_base1411.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1412.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1411.i.i, i64 %25
  %list_capacity1413.i.i = load i32, ptr %list_capacity_ptr1412.i.i, align 4
  %list_needs_growth1414.not.i.i = icmp ult i32 %list_len1409.i.i, %list_capacity1413.i.i
  br i1 %list_needs_growth1414.not.i.i, label %list_grow_after1416.i.i, label %list_grow1415.i.i

list_grow1415.i.i:                                ; preds = %list_grow_after1381.i.i
  %list_capacity_doubled1417.i.i = shl i32 %list_capacity1413.i.i, 1
  %list_required_capacity1418.i.i = add i32 %list_len1409.i.i, 1
  %list_new_capacity1420.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1417.i.i, i32 %list_required_capacity1418.i.i)
  %list_value_bytes1421.i.i = shl i32 %list_new_capacity1420.i.i, 3
  %list_tag_bytes1422.i.i = shl i32 %list_new_capacity1420.i.i, 2
  %old_list_values1427.i.i = load ptr, ptr %list_value_base_slot1398.i.i, align 8
  %old_list_tags1428.i.i = load ptr, ptr %list_tag_base_slot1402.i.i, align 8
  %new_list_values1429.i.i = tail call ptr @realloc(ptr %old_list_values1427.i.i, i32 %list_value_bytes1421.i.i)
  %new_list_tags1430.i.i = tail call ptr @realloc(ptr %old_list_tags1428.i.i, i32 %list_tag_bytes1422.i.i)
  store ptr %new_list_values1429.i.i, ptr %list_value_base_slot1398.i.i, align 8
  store ptr %new_list_tags1430.i.i, ptr %list_tag_base_slot1402.i.i, align 8
  store i32 %list_new_capacity1420.i.i, ptr %list_capacity_ptr1412.i.i, align 4
  br label %list_grow_after1416.i.i

list_grow_after1416.i.i:                          ; preds = %list_grow1415.i.i, %list_grow_after1381.i.i
  %list_value_base_slot_base1432.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1433.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1432.i.i, i64 %25
  %list_value_base1434.i.i = load ptr, ptr %list_value_base_slot1433.i.i, align 8
  %42 = sext i32 %list_len1409.i.i to i64
  %list_value_ptr1435.i.i = getelementptr inbounds double, ptr %list_value_base1434.i.i, i64 %42
  %list_tag_base_slot_base1436.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1437.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1436.i.i, i64 %25
  %list_tag_base1438.i.i = load ptr, ptr %list_tag_base_slot1437.i.i, align 8
  %list_tag_ptr1439.i.i = getelementptr inbounds i32, ptr %list_tag_base1438.i.i, i64 %42
  store double 4.000000e+00, ptr %list_value_ptr1435.i.i, align 8
  store i32 0, ptr %list_tag_ptr1439.i.i, align 4
  %list_len_inc1440.i.i = add i32 %list_len1409.i.i, 1
  store i32 %list_len_inc1440.i.i, ptr %list_length_ptr1408.i.i, align 4
  %list_length_ptr_base1442.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1443.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1442.i.i, i64 %25
  %list_len1444.i.i = load i32, ptr %list_length_ptr1443.i.i, align 4
  %list_capacity_ptr_base1446.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1447.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1446.i.i, i64 %25
  %list_capacity1448.i.i = load i32, ptr %list_capacity_ptr1447.i.i, align 4
  %list_needs_growth1449.not.i.i = icmp ult i32 %list_len1444.i.i, %list_capacity1448.i.i
  br i1 %list_needs_growth1449.not.i.i, label %list_grow_after1451.i.i, label %list_grow1450.i.i

list_grow1450.i.i:                                ; preds = %list_grow_after1416.i.i
  %list_capacity_doubled1452.i.i = shl i32 %list_capacity1448.i.i, 1
  %list_required_capacity1453.i.i = add i32 %list_len1444.i.i, 1
  %list_new_capacity1455.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1452.i.i, i32 %list_required_capacity1453.i.i)
  %list_value_bytes1456.i.i = shl i32 %list_new_capacity1455.i.i, 3
  %list_tag_bytes1457.i.i = shl i32 %list_new_capacity1455.i.i, 2
  %old_list_values1462.i.i = load ptr, ptr %list_value_base_slot1433.i.i, align 8
  %old_list_tags1463.i.i = load ptr, ptr %list_tag_base_slot1437.i.i, align 8
  %new_list_values1464.i.i = tail call ptr @realloc(ptr %old_list_values1462.i.i, i32 %list_value_bytes1456.i.i)
  %new_list_tags1465.i.i = tail call ptr @realloc(ptr %old_list_tags1463.i.i, i32 %list_tag_bytes1457.i.i)
  store ptr %new_list_values1464.i.i, ptr %list_value_base_slot1433.i.i, align 8
  store ptr %new_list_tags1465.i.i, ptr %list_tag_base_slot1437.i.i, align 8
  store i32 %list_new_capacity1455.i.i, ptr %list_capacity_ptr1447.i.i, align 4
  br label %list_grow_after1451.i.i

list_grow_after1451.i.i:                          ; preds = %list_grow1450.i.i, %list_grow_after1416.i.i
  %list_value_base_slot_base1467.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1468.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1467.i.i, i64 %25
  %list_value_base1469.i.i = load ptr, ptr %list_value_base_slot1468.i.i, align 8
  %43 = sext i32 %list_len1444.i.i to i64
  %list_value_ptr1470.i.i = getelementptr inbounds double, ptr %list_value_base1469.i.i, i64 %43
  %list_tag_base_slot_base1471.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1472.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1471.i.i, i64 %25
  %list_tag_base1473.i.i = load ptr, ptr %list_tag_base_slot1472.i.i, align 8
  %list_tag_ptr1474.i.i = getelementptr inbounds i32, ptr %list_tag_base1473.i.i, i64 %43
  store double 2.000000e+01, ptr %list_value_ptr1470.i.i, align 8
  store i32 0, ptr %list_tag_ptr1474.i.i, align 4
  %list_len_inc1475.i.i = add i32 %list_len1444.i.i, 1
  store i32 %list_len_inc1475.i.i, ptr %list_length_ptr1443.i.i, align 4
  %list_length_ptr_base1477.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1478.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1477.i.i, i64 %25
  %list_len1479.i.i = load i32, ptr %list_length_ptr1478.i.i, align 4
  %list_capacity_ptr_base1481.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1482.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1481.i.i, i64 %25
  %list_capacity1483.i.i = load i32, ptr %list_capacity_ptr1482.i.i, align 4
  %list_needs_growth1484.not.i.i = icmp ult i32 %list_len1479.i.i, %list_capacity1483.i.i
  br i1 %list_needs_growth1484.not.i.i, label %list_grow_after1486.i.i, label %list_grow1485.i.i

list_grow1485.i.i:                                ; preds = %list_grow_after1451.i.i
  %list_capacity_doubled1487.i.i = shl i32 %list_capacity1483.i.i, 1
  %list_required_capacity1488.i.i = add i32 %list_len1479.i.i, 1
  %list_new_capacity1490.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1487.i.i, i32 %list_required_capacity1488.i.i)
  %list_value_bytes1491.i.i = shl i32 %list_new_capacity1490.i.i, 3
  %list_tag_bytes1492.i.i = shl i32 %list_new_capacity1490.i.i, 2
  %old_list_values1497.i.i = load ptr, ptr %list_value_base_slot1468.i.i, align 8
  %old_list_tags1498.i.i = load ptr, ptr %list_tag_base_slot1472.i.i, align 8
  %new_list_values1499.i.i = tail call ptr @realloc(ptr %old_list_values1497.i.i, i32 %list_value_bytes1491.i.i)
  %new_list_tags1500.i.i = tail call ptr @realloc(ptr %old_list_tags1498.i.i, i32 %list_tag_bytes1492.i.i)
  store ptr %new_list_values1499.i.i, ptr %list_value_base_slot1468.i.i, align 8
  store ptr %new_list_tags1500.i.i, ptr %list_tag_base_slot1472.i.i, align 8
  store i32 %list_new_capacity1490.i.i, ptr %list_capacity_ptr1482.i.i, align 4
  br label %list_grow_after1486.i.i

list_grow_after1486.i.i:                          ; preds = %list_grow1485.i.i, %list_grow_after1451.i.i
  %list_value_base_slot_base1502.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1503.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1502.i.i, i64 %25
  %list_value_base1504.i.i = load ptr, ptr %list_value_base_slot1503.i.i, align 8
  %44 = sext i32 %list_len1479.i.i to i64
  %list_value_ptr1505.i.i = getelementptr inbounds double, ptr %list_value_base1504.i.i, i64 %44
  %list_tag_base_slot_base1506.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1507.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1506.i.i, i64 %25
  %list_tag_base1508.i.i = load ptr, ptr %list_tag_base_slot1507.i.i, align 8
  %list_tag_ptr1509.i.i = getelementptr inbounds i32, ptr %list_tag_base1508.i.i, i64 %44
  store double 1.400000e+01, ptr %list_value_ptr1505.i.i, align 8
  store i32 0, ptr %list_tag_ptr1509.i.i, align 4
  %list_len_inc1510.i.i = add i32 %list_len1479.i.i, 1
  store i32 %list_len_inc1510.i.i, ptr %list_length_ptr1478.i.i, align 4
  %list_length_ptr_base1512.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1513.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1512.i.i, i64 %25
  %list_len1514.i.i = load i32, ptr %list_length_ptr1513.i.i, align 4
  %list_capacity_ptr_base1516.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1517.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1516.i.i, i64 %25
  %list_capacity1518.i.i = load i32, ptr %list_capacity_ptr1517.i.i, align 4
  %list_needs_growth1519.not.i.i = icmp ult i32 %list_len1514.i.i, %list_capacity1518.i.i
  br i1 %list_needs_growth1519.not.i.i, label %list_grow_after1521.i.i, label %list_grow1520.i.i

list_grow1520.i.i:                                ; preds = %list_grow_after1486.i.i
  %list_capacity_doubled1522.i.i = shl i32 %list_capacity1518.i.i, 1
  %list_required_capacity1523.i.i = add i32 %list_len1514.i.i, 1
  %list_new_capacity1525.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1522.i.i, i32 %list_required_capacity1523.i.i)
  %list_value_bytes1526.i.i = shl i32 %list_new_capacity1525.i.i, 3
  %list_tag_bytes1527.i.i = shl i32 %list_new_capacity1525.i.i, 2
  %old_list_values1532.i.i = load ptr, ptr %list_value_base_slot1503.i.i, align 8
  %old_list_tags1533.i.i = load ptr, ptr %list_tag_base_slot1507.i.i, align 8
  %new_list_values1534.i.i = tail call ptr @realloc(ptr %old_list_values1532.i.i, i32 %list_value_bytes1526.i.i)
  %new_list_tags1535.i.i = tail call ptr @realloc(ptr %old_list_tags1533.i.i, i32 %list_tag_bytes1527.i.i)
  store ptr %new_list_values1534.i.i, ptr %list_value_base_slot1503.i.i, align 8
  store ptr %new_list_tags1535.i.i, ptr %list_tag_base_slot1507.i.i, align 8
  store i32 %list_new_capacity1525.i.i, ptr %list_capacity_ptr1517.i.i, align 4
  br label %list_grow_after1521.i.i

list_grow_after1521.i.i:                          ; preds = %list_grow1520.i.i, %list_grow_after1486.i.i
  %list_value_base_slot_base1537.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1538.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1537.i.i, i64 %25
  %list_value_base1539.i.i = load ptr, ptr %list_value_base_slot1538.i.i, align 8
  %45 = sext i32 %list_len1514.i.i to i64
  %list_value_ptr1540.i.i = getelementptr inbounds double, ptr %list_value_base1539.i.i, i64 %45
  %list_tag_base_slot_base1541.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1542.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1541.i.i, i64 %25
  %list_tag_base1543.i.i = load ptr, ptr %list_tag_base_slot1542.i.i, align 8
  %list_tag_ptr1544.i.i = getelementptr inbounds i32, ptr %list_tag_base1543.i.i, i64 %45
  store double 8.000000e+00, ptr %list_value_ptr1540.i.i, align 8
  store i32 0, ptr %list_tag_ptr1544.i.i, align 4
  %list_len_inc1545.i.i = add i32 %list_len1514.i.i, 1
  store i32 %list_len_inc1545.i.i, ptr %list_length_ptr1513.i.i, align 4
  %list_length_ptr_base1563.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1564.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1563.i.i, i64 %25
  %list_len1565.i.i = load i32, ptr %list_length_ptr1564.i.i, align 4
  %list_extend_keep_going15711796.not.i.i = icmp eq i32 %list_len1565.i.i, 0
  br i1 %list_extend_keep_going15711796.not.i.i, label %py_main.exit, label %list_extend_body1568.i.i

list_extend_body1568.i.i:                         ; preds = %list_grow_after1521.i.i, %list_grow_after1594.i.i
  %storemerge17911797.i.i = phi i32 [ %list_extend_next1620.i.i, %list_grow_after1594.i.i ], [ 0, %list_grow_after1521.i.i ]
  %list_value_base_slot_base1574.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1575.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1574.i.i, i64 %25
  %list_value_base1576.i.i = load ptr, ptr %list_value_base_slot1575.i.i, align 8
  %46 = sext i32 %storemerge17911797.i.i to i64
  %list_value_ptr1577.i.i = getelementptr inbounds double, ptr %list_value_base1576.i.i, i64 %46
  %list_tag_base_slot_base1578.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1579.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1578.i.i, i64 %25
  %list_tag_base1580.i.i = load ptr, ptr %list_tag_base_slot1579.i.i, align 8
  %list_tag_ptr1581.i.i = getelementptr inbounds i32, ptr %list_tag_base1580.i.i, i64 %46
  %list_value1582.i.i = load double, ptr %list_value_ptr1577.i.i, align 8
  %list_tag1583.i.i = load i32, ptr %list_tag_ptr1581.i.i, align 4
  %list_length_ptr_base1585.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1586.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base1585.i.i, i64 %24
  %list_len1587.i.i = load i32, ptr %list_length_ptr1586.i.i, align 4
  %list_capacity_ptr_base1589.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1590.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1589.i.i, i64 %24
  %list_capacity1591.i.i = load i32, ptr %list_capacity_ptr1590.i.i, align 4
  %list_needs_growth1592.not.i.i = icmp ult i32 %list_len1587.i.i, %list_capacity1591.i.i
  br i1 %list_needs_growth1592.not.i.i, label %list_grow_after1594.i.i, label %list_grow1593.i.i

list_grow1593.i.i:                                ; preds = %list_extend_body1568.i.i
  %list_capacity_doubled1595.i.i = shl i32 %list_capacity1591.i.i, 1
  %list_required_capacity1596.i.i = add i32 %list_len1587.i.i, 1
  %list_new_capacity1598.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1595.i.i, i32 %list_required_capacity1596.i.i)
  %list_value_bytes1599.i.i = shl i32 %list_new_capacity1598.i.i, 3
  %list_tag_bytes1600.i.i = shl i32 %list_new_capacity1598.i.i, 2
  %list_value_base_slot1602.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1574.i.i, i64 %24
  %list_tag_base_slot1604.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1578.i.i, i64 %24
  %old_list_values1605.i.i = load ptr, ptr %list_value_base_slot1602.i.i, align 8
  %old_list_tags1606.i.i = load ptr, ptr %list_tag_base_slot1604.i.i, align 8
  %new_list_values1607.i.i = tail call ptr @realloc(ptr %old_list_values1605.i.i, i32 %list_value_bytes1599.i.i)
  %new_list_tags1608.i.i = tail call ptr @realloc(ptr %old_list_tags1606.i.i, i32 %list_tag_bytes1600.i.i)
  store ptr %new_list_values1607.i.i, ptr %list_value_base_slot1602.i.i, align 8
  store ptr %new_list_tags1608.i.i, ptr %list_tag_base_slot1604.i.i, align 8
  store i32 %list_new_capacity1598.i.i, ptr %list_capacity_ptr1590.i.i, align 4
  br label %list_grow_after1594.i.i

list_grow_after1594.i.i:                          ; preds = %list_grow1593.i.i, %list_extend_body1568.i.i
  %list_value_base_slot_base1610.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1611.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1610.i.i, i64 %24
  %list_value_base1612.i.i = load ptr, ptr %list_value_base_slot1611.i.i, align 8
  %47 = sext i32 %list_len1587.i.i to i64
  %list_value_ptr1613.i.i = getelementptr inbounds double, ptr %list_value_base1612.i.i, i64 %47
  %list_tag_base_slot_base1614.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1615.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1614.i.i, i64 %24
  %list_tag_base1616.i.i = load ptr, ptr %list_tag_base_slot1615.i.i, align 8
  %list_tag_ptr1617.i.i = getelementptr inbounds i32, ptr %list_tag_base1616.i.i, i64 %47
  store double %list_value1582.i.i, ptr %list_value_ptr1613.i.i, align 8
  store i32 %list_tag1583.i.i, ptr %list_tag_ptr1617.i.i, align 4
  %list_len_inc1618.i.i = add i32 %list_len1587.i.i, 1
  store i32 %list_len_inc1618.i.i, ptr %list_length_ptr1586.i.i, align 4
  %list_extend_next1620.i.i = add nuw i32 %storemerge17911797.i.i, 1
  %list_extend_keep_going1571.i.i = icmp ult i32 %list_extend_next1620.i.i, %list_len1565.i.i
  br i1 %list_extend_keep_going1571.i.i, label %list_extend_body1568.i.i, label %py_main.exit

py_main.exit:                                     ; preds = %list_grow_after1594.i.i, %list_grow_after1521.i.i
  %seq_id_f64.i.i = uitofp i32 %list_id.i.i to double
  %seq_id_f64811.i.i = uitofp i32 %list_id782.i.i to double
  %call.i.i = tail call fastcc double @py_fn_best_value(double 0.000000e+00, i32 0, double 4.000000e+01, double %seq_id_f64.i.i, double %seq_id_f64811.i.i)
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %call.i.i)
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

attributes #0 = { nofree nounwind }
attributes #1 = { nofree }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #3 = { cold }
