; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@pyib_dict_key_values = internal unnamed_addr global ptr null
@pyib_dict_key_tags = internal unnamed_addr global ptr null
@pyib_dict_values = internal unnamed_addr global ptr null
@pyib_dict_value_tags = internal unnamed_addr global ptr null
@pyib_dict_lengths = internal unnamed_addr global ptr null
@pyib_dict_capacities = internal unnamed_addr global ptr null
@pyib_next_dict_id = internal unnamed_addr global i32 0
@pyib_dict_table_capacity = internal unnamed_addr global i32 0
@list_comma.12 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.13 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.66 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str = private unnamed_addr constant [2 x i8] c"]\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define internal fastcc void @py_main() unnamed_addr {
entry:
  %list_id = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id = add i32 %list_id, 1
  store i32 %next_list_id, ptr @pyib_next_list_id, align 4
  %list_table_capacity = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not = icmp ult i32 %list_id, %list_table_capacity
  br i1 %list_table_needs_growth.not, label %list_table_grow_after, label %list_table_grow

b116:                                             ; preds = %list_grow_after439
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.66, double %fadd566)
  %list_id651 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id652 = add i32 %list_id651, 1
  store i32 %next_list_id652, ptr @pyib_next_list_id, align 4
  %list_table_capacity653 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth654.not = icmp ult i32 %list_id651, %list_table_capacity653
  br i1 %list_table_needs_growth654.not, label %list_table_grow_after656, label %list_table_grow655

b176:                                             ; preds = %list_grow_after859
  %putchar = tail call i32 @putchar(i32 91)
  %list_length_ptr_base935 = load ptr, ptr @pyib_list_lengths, align 8
  %0 = sext i32 %list_id784 to i64
  %list_length_ptr936 = getelementptr inbounds i32, ptr %list_length_ptr_base935, i64 %0
  %list_len937 = load i32, ptr %list_length_ptr936, align 4
  %print_list_keep_going9432348.not = icmp eq i32 %list_len937, 0
  br i1 %print_list_keep_going9432348.not, label %print_list_after941, label %print_list_value947.peel

print_list_value947.peel:                         ; preds = %b176
  %list_value_base_slot_base950.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot951.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base950.peel, i64 %0
  %list_value_base952.peel = load ptr, ptr %list_value_base_slot951.peel, align 8
  %list_value958.peel = load double, ptr %list_value_base952.peel, align 8
  %print_inline_number_call960.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.13, double %list_value958.peel)
  %print_list_keep_going943.peel.not = icmp eq i32 %list_len937, 1
  br i1 %print_list_keep_going943.peel.not, label %print_list_after941, label %print_list_body940

b254:                                             ; preds = %list_copy_after
  %print_number_call1428 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.66, double %fadd1269)
  %iter292_end = alloca double, align 8
  store double 6.000000e+02, ptr %iter292_end, align 8
  br label %for292_yield

b344:                                             ; preds = %dict_find_after1927
  %print_number_call2153 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.66, double %fadd1994)
  ret void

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
  %list_id8 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9 = add i32 %list_id8, 1
  store i32 %next_list_id9, ptr @pyib_next_list_id, align 4
  %list_table_capacity10 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth11.not = icmp ult i32 %list_id8, %list_table_capacity10
  br i1 %list_table_needs_growth11.not, label %list_table_grow_after13, label %list_table_grow12

list_table_grow12:                                ; preds = %list_table_grow_after
  %list_table_is_empty14 = icmp eq i32 %list_table_capacity10, 0
  %list_table_doubled15 = shl i32 %list_table_capacity10, 1
  %list_table_new_capacity16 = select i1 %list_table_is_empty14, i32 256, i32 %list_table_doubled15
  %list_table_ptr_bytes17 = shl i32 %list_table_new_capacity16, 3
  %list_table_i32_bytes18 = shl i32 %list_table_new_capacity16, 2
  %list_table_new20 = tail call ptr @realloc(ptr %list_value_base_slot_base, i32 %list_table_ptr_bytes17)
  store ptr %list_table_new20, ptr @pyib_list_value_ptrs, align 8
  %list_table_old21 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new22 = tail call ptr @realloc(ptr %list_table_old21, i32 %list_table_ptr_bytes17)
  store ptr %list_table_new22, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old23 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new24 = tail call ptr @realloc(ptr %list_table_old23, i32 %list_table_i32_bytes18)
  store ptr %list_table_new24, ptr @pyib_list_lengths, align 8
  %list_table_old25 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new26 = tail call ptr @realloc(ptr %list_table_old25, i32 %list_table_i32_bytes18)
  store ptr %list_table_new26, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity16, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after13

list_table_grow_after13:                          ; preds = %list_table_grow12, %list_table_grow_after
  %list_length_ptr_base27 = load ptr, ptr @pyib_list_lengths, align 8
  %2 = sext i32 %list_id8 to i64
  %list_length_ptr28 = getelementptr inbounds i32, ptr %list_length_ptr_base27, i64 %2
  store i32 0, ptr %list_length_ptr28, align 4
  %list_capacity_ptr_base29 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr30 = getelementptr inbounds i32, ptr %list_capacity_ptr_base29, i64 %2
  store i32 8, ptr %list_capacity_ptr30, align 4
  %list_values_alloc31 = tail call ptr @malloc(i32 64)
  %list_tags_alloc32 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base33 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot34 = getelementptr inbounds ptr, ptr %list_value_base_slot_base33, i64 %2
  %list_tag_base_slot_base35 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot36 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base35, i64 %2
  store ptr %list_values_alloc31, ptr %list_value_base_slot34, align 8
  store ptr %list_tags_alloc32, ptr %list_tag_base_slot36, align 8
  %list_length_ptr_base37 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr38 = getelementptr inbounds i32, ptr %list_length_ptr_base37, i64 %2
  %list_len = load i32, ptr %list_length_ptr38, align 4
  %list_capacity_ptr_base39 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr40 = getelementptr inbounds i32, ptr %list_capacity_ptr_base39, i64 %2
  %list_capacity = load i32, ptr %list_capacity_ptr40, align 4
  %list_needs_growth.not = icmp ult i32 %list_len, %list_capacity
  br i1 %list_needs_growth.not, label %list_grow_after, label %list_grow

list_grow:                                        ; preds = %list_table_grow_after13
  %list_capacity_doubled = shl i32 %list_capacity, 1
  %list_required_capacity = add i32 %list_len, 1
  %list_new_capacity = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled, i32 %list_required_capacity)
  %list_value_bytes = shl i32 %list_new_capacity, 3
  %list_tag_bytes = shl i32 %list_new_capacity, 2
  %old_list_values = load ptr, ptr %list_value_base_slot34, align 8
  %new_list_values = tail call ptr @realloc(ptr %old_list_values, i32 %list_value_bytes)
  %new_list_tags = tail call ptr @realloc(ptr %list_tags_alloc32, i32 %list_tag_bytes)
  store ptr %new_list_values, ptr %list_value_base_slot34, align 8
  store ptr %new_list_tags, ptr %list_tag_base_slot36, align 8
  store i32 %list_new_capacity, ptr %list_capacity_ptr40, align 4
  br label %list_grow_after

list_grow_after:                                  ; preds = %list_grow, %list_table_grow_after13
  %list_value_base_slot_base45 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot46 = getelementptr inbounds ptr, ptr %list_value_base_slot_base45, i64 %2
  %list_value_base = load ptr, ptr %list_value_base_slot46, align 8
  %3 = sext i32 %list_len to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %3
  %list_tag_base_slot_base47 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot48 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base47, i64 %2
  %list_tag_base = load ptr, ptr %list_tag_base_slot48, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %3
  store double 1.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr38, align 4
  %list_length_ptr_base50 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr51 = getelementptr inbounds i32, ptr %list_length_ptr_base50, i64 %2
  %list_len52 = load i32, ptr %list_length_ptr51, align 4
  %list_capacity_ptr_base54 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr55 = getelementptr inbounds i32, ptr %list_capacity_ptr_base54, i64 %2
  %list_capacity56 = load i32, ptr %list_capacity_ptr55, align 4
  %list_needs_growth57.not = icmp ult i32 %list_len52, %list_capacity56
  br i1 %list_needs_growth57.not, label %list_grow_after59, label %list_grow58

list_grow58:                                      ; preds = %list_grow_after
  %list_capacity_doubled60 = shl i32 %list_capacity56, 1
  %list_required_capacity61 = add i32 %list_len52, 1
  %list_new_capacity63 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled60, i32 %list_required_capacity61)
  %list_value_bytes64 = shl i32 %list_new_capacity63, 3
  %list_tag_bytes65 = shl i32 %list_new_capacity63, 2
  %old_list_values70 = load ptr, ptr %list_value_base_slot46, align 8
  %old_list_tags71 = load ptr, ptr %list_tag_base_slot48, align 8
  %new_list_values72 = tail call ptr @realloc(ptr %old_list_values70, i32 %list_value_bytes64)
  %new_list_tags73 = tail call ptr @realloc(ptr %old_list_tags71, i32 %list_tag_bytes65)
  store ptr %new_list_values72, ptr %list_value_base_slot46, align 8
  store ptr %new_list_tags73, ptr %list_tag_base_slot48, align 8
  store i32 %list_new_capacity63, ptr %list_capacity_ptr55, align 4
  br label %list_grow_after59

list_grow_after59:                                ; preds = %list_grow58, %list_grow_after
  %list_value_base_slot_base75 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot76 = getelementptr inbounds ptr, ptr %list_value_base_slot_base75, i64 %2
  %list_value_base77 = load ptr, ptr %list_value_base_slot76, align 8
  %4 = sext i32 %list_len52 to i64
  %list_value_ptr78 = getelementptr inbounds double, ptr %list_value_base77, i64 %4
  %list_tag_base_slot_base79 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot80 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base79, i64 %2
  %list_tag_base81 = load ptr, ptr %list_tag_base_slot80, align 8
  %list_tag_ptr82 = getelementptr inbounds i32, ptr %list_tag_base81, i64 %4
  store double 2.000000e+00, ptr %list_value_ptr78, align 8
  store i32 0, ptr %list_tag_ptr82, align 4
  %list_len_inc83 = add i32 %list_len52, 1
  store i32 %list_len_inc83, ptr %list_length_ptr51, align 4
  %list_length_ptr_base85 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr86 = getelementptr inbounds i32, ptr %list_length_ptr_base85, i64 %2
  %list_len87 = load i32, ptr %list_length_ptr86, align 4
  %list_capacity_ptr_base89 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr90 = getelementptr inbounds i32, ptr %list_capacity_ptr_base89, i64 %2
  %list_capacity91 = load i32, ptr %list_capacity_ptr90, align 4
  %list_needs_growth92.not = icmp ult i32 %list_len87, %list_capacity91
  br i1 %list_needs_growth92.not, label %list_grow_after94, label %list_grow93

list_grow93:                                      ; preds = %list_grow_after59
  %list_capacity_doubled95 = shl i32 %list_capacity91, 1
  %list_required_capacity96 = add i32 %list_len87, 1
  %list_new_capacity98 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled95, i32 %list_required_capacity96)
  %list_value_bytes99 = shl i32 %list_new_capacity98, 3
  %list_tag_bytes100 = shl i32 %list_new_capacity98, 2
  %old_list_values105 = load ptr, ptr %list_value_base_slot76, align 8
  %old_list_tags106 = load ptr, ptr %list_tag_base_slot80, align 8
  %new_list_values107 = tail call ptr @realloc(ptr %old_list_values105, i32 %list_value_bytes99)
  %new_list_tags108 = tail call ptr @realloc(ptr %old_list_tags106, i32 %list_tag_bytes100)
  store ptr %new_list_values107, ptr %list_value_base_slot76, align 8
  store ptr %new_list_tags108, ptr %list_tag_base_slot80, align 8
  store i32 %list_new_capacity98, ptr %list_capacity_ptr90, align 4
  br label %list_grow_after94

list_grow_after94:                                ; preds = %list_grow93, %list_grow_after59
  %list_value_base_slot_base110 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot111 = getelementptr inbounds ptr, ptr %list_value_base_slot_base110, i64 %2
  %list_value_base112 = load ptr, ptr %list_value_base_slot111, align 8
  %5 = sext i32 %list_len87 to i64
  %list_value_ptr113 = getelementptr inbounds double, ptr %list_value_base112, i64 %5
  %list_tag_base_slot_base114 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot115 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base114, i64 %2
  %list_tag_base116 = load ptr, ptr %list_tag_base_slot115, align 8
  %list_tag_ptr117 = getelementptr inbounds i32, ptr %list_tag_base116, i64 %5
  store double 3.000000e+00, ptr %list_value_ptr113, align 8
  store i32 0, ptr %list_tag_ptr117, align 4
  %list_len_inc118 = add i32 %list_len87, 1
  store i32 %list_len_inc118, ptr %list_length_ptr86, align 4
  %list_length_ptr_base120 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr121 = getelementptr inbounds i32, ptr %list_length_ptr_base120, i64 %2
  %list_len122 = load i32, ptr %list_length_ptr121, align 4
  %list_capacity_ptr_base124 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr125 = getelementptr inbounds i32, ptr %list_capacity_ptr_base124, i64 %2
  %list_capacity126 = load i32, ptr %list_capacity_ptr125, align 4
  %list_needs_growth127.not = icmp ult i32 %list_len122, %list_capacity126
  br i1 %list_needs_growth127.not, label %list_grow_after129, label %list_grow128

list_grow128:                                     ; preds = %list_grow_after94
  %list_capacity_doubled130 = shl i32 %list_capacity126, 1
  %list_required_capacity131 = add i32 %list_len122, 1
  %list_new_capacity133 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled130, i32 %list_required_capacity131)
  %list_value_bytes134 = shl i32 %list_new_capacity133, 3
  %list_tag_bytes135 = shl i32 %list_new_capacity133, 2
  %old_list_values140 = load ptr, ptr %list_value_base_slot111, align 8
  %old_list_tags141 = load ptr, ptr %list_tag_base_slot115, align 8
  %new_list_values142 = tail call ptr @realloc(ptr %old_list_values140, i32 %list_value_bytes134)
  %new_list_tags143 = tail call ptr @realloc(ptr %old_list_tags141, i32 %list_tag_bytes135)
  store ptr %new_list_values142, ptr %list_value_base_slot111, align 8
  store ptr %new_list_tags143, ptr %list_tag_base_slot115, align 8
  store i32 %list_new_capacity133, ptr %list_capacity_ptr125, align 4
  br label %list_grow_after129

list_grow_after129:                               ; preds = %list_grow128, %list_grow_after94
  %list_value_base_slot_base145 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot146 = getelementptr inbounds ptr, ptr %list_value_base_slot_base145, i64 %2
  %list_value_base147 = load ptr, ptr %list_value_base_slot146, align 8
  %6 = sext i32 %list_len122 to i64
  %list_value_ptr148 = getelementptr inbounds double, ptr %list_value_base147, i64 %6
  %list_tag_base_slot_base149 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot150 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base149, i64 %2
  %list_tag_base151 = load ptr, ptr %list_tag_base_slot150, align 8
  %list_tag_ptr152 = getelementptr inbounds i32, ptr %list_tag_base151, i64 %6
  store double 4.000000e+00, ptr %list_value_ptr148, align 8
  store i32 0, ptr %list_tag_ptr152, align 4
  %list_len_inc153 = add i32 %list_len122, 1
  store i32 %list_len_inc153, ptr %list_length_ptr121, align 4
  %list_length_ptr_base165 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr166 = getelementptr inbounds i32, ptr %list_length_ptr_base165, i64 %2
  %list_len167 = load i32, ptr %list_length_ptr166, align 4
  %list_extend_keep_going2334.not = icmp eq i32 %list_len167, 0
  br i1 %list_extend_keep_going2334.not, label %for30_yield.lr.ph, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after129
  %7 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after187
  %storemerge2335 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after187 ]
  %list_value_base_slot_base169 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot170 = getelementptr inbounds ptr, ptr %list_value_base_slot_base169, i64 %2
  %list_value_base171 = load ptr, ptr %list_value_base_slot170, align 8
  %8 = sext i32 %storemerge2335 to i64
  %list_value_ptr172 = getelementptr inbounds double, ptr %list_value_base171, i64 %8
  %list_tag_base_slot_base173 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot174 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base173, i64 %2
  %list_tag_base175 = load ptr, ptr %list_tag_base_slot174, align 8
  %list_tag_ptr176 = getelementptr inbounds i32, ptr %list_tag_base175, i64 %8
  %list_value = load double, ptr %list_value_ptr172, align 8
  %list_tag = load i32, ptr %list_tag_ptr176, align 4
  %list_length_ptr_base178 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr179 = getelementptr inbounds i32, ptr %list_length_ptr_base178, i64 %7
  %list_len180 = load i32, ptr %list_length_ptr179, align 4
  %list_capacity_ptr_base182 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr183 = getelementptr inbounds i32, ptr %list_capacity_ptr_base182, i64 %7
  %list_capacity184 = load i32, ptr %list_capacity_ptr183, align 4
  %list_needs_growth185.not = icmp ult i32 %list_len180, %list_capacity184
  br i1 %list_needs_growth185.not, label %list_grow_after187, label %list_grow186

for30_yield.lr.ph:                                ; preds = %list_grow_after187, %list_grow_after129
  %9 = sext i32 %list_id to i64
  br label %for30_yield

list_grow186:                                     ; preds = %list_extend_body
  %list_capacity_doubled188 = shl i32 %list_capacity184, 1
  %list_required_capacity189 = add i32 %list_len180, 1
  %list_new_capacity191 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled188, i32 %list_required_capacity189)
  %list_value_bytes192 = shl i32 %list_new_capacity191, 3
  %list_tag_bytes193 = shl i32 %list_new_capacity191, 2
  %list_value_base_slot195 = getelementptr inbounds ptr, ptr %list_value_base_slot_base169, i64 %7
  %list_tag_base_slot197 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base173, i64 %7
  %old_list_values198 = load ptr, ptr %list_value_base_slot195, align 8
  %old_list_tags199 = load ptr, ptr %list_tag_base_slot197, align 8
  %new_list_values200 = tail call ptr @realloc(ptr %old_list_values198, i32 %list_value_bytes192)
  %new_list_tags201 = tail call ptr @realloc(ptr %old_list_tags199, i32 %list_tag_bytes193)
  store ptr %new_list_values200, ptr %list_value_base_slot195, align 8
  store ptr %new_list_tags201, ptr %list_tag_base_slot197, align 8
  store i32 %list_new_capacity191, ptr %list_capacity_ptr183, align 4
  br label %list_grow_after187

list_grow_after187:                               ; preds = %list_grow186, %list_extend_body
  %list_value_base_slot_base203 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot204 = getelementptr inbounds ptr, ptr %list_value_base_slot_base203, i64 %7
  %list_value_base205 = load ptr, ptr %list_value_base_slot204, align 8
  %10 = sext i32 %list_len180 to i64
  %list_value_ptr206 = getelementptr inbounds double, ptr %list_value_base205, i64 %10
  %list_tag_base_slot_base207 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot208 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base207, i64 %7
  %list_tag_base209 = load ptr, ptr %list_tag_base_slot208, align 8
  %list_tag_ptr210 = getelementptr inbounds i32, ptr %list_tag_base209, i64 %10
  store double %list_value, ptr %list_value_ptr206, align 8
  store i32 %list_tag, ptr %list_tag_ptr210, align 4
  %list_len_inc211 = add i32 %list_len180, 1
  store i32 %list_len_inc211, ptr %list_length_ptr179, align 4
  %list_extend_next = add nuw i32 %storemerge2335, 1
  %list_extend_keep_going = icmp ult i32 %list_extend_next, %list_len167
  br i1 %list_extend_keep_going, label %list_extend_body, label %for30_yield.lr.ph

for30_yield:                                      ; preds = %for30_yield.lr.ph, %list_grow_after439
  %total_ptr.02341 = phi double [ 0.000000e+00, %for30_yield.lr.ph ], [ %fadd566, %list_grow_after439 ]
  %iter_next23382340.int = phi i32 [ 0, %for30_yield.lr.ph ], [ %iter_next.int, %list_grow_after439 ]
  %indvar.conv = sitofp i32 %iter_next23382340.int to double
  %iter_next.int = add nuw nsw i32 %iter_next23382340.int, 1
  %list_length_ptr_base307 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr308 = getelementptr inbounds i32, ptr %list_length_ptr_base307, i64 %9
  %list_len309 = load i32, ptr %list_length_ptr308, align 4
  %list_id310 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id311 = add i32 %list_id310, 1
  store i32 %next_list_id311, ptr @pyib_next_list_id, align 4
  %list_table_capacity312 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth313.not = icmp ult i32 %list_id310, %list_table_capacity312
  br i1 %list_table_needs_growth313.not, label %list_table_grow_after315, label %list_table_grow314

list_table_grow314:                               ; preds = %for30_yield
  %list_table_is_empty316 = icmp eq i32 %list_table_capacity312, 0
  %list_table_doubled317 = shl i32 %list_table_capacity312, 1
  %list_table_new_capacity318 = select i1 %list_table_is_empty316, i32 256, i32 %list_table_doubled317
  %list_table_ptr_bytes319 = shl i32 %list_table_new_capacity318, 3
  %list_table_i32_bytes320 = shl i32 %list_table_new_capacity318, 2
  %list_table_old321 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new322 = tail call ptr @realloc(ptr %list_table_old321, i32 %list_table_ptr_bytes319)
  store ptr %list_table_new322, ptr @pyib_list_value_ptrs, align 8
  %list_table_old323 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new324 = tail call ptr @realloc(ptr %list_table_old323, i32 %list_table_ptr_bytes319)
  store ptr %list_table_new324, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old325 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new326 = tail call ptr @realloc(ptr %list_table_old325, i32 %list_table_i32_bytes320)
  store ptr %list_table_new326, ptr @pyib_list_lengths, align 8
  %list_table_old327 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new328 = tail call ptr @realloc(ptr %list_table_old327, i32 %list_table_i32_bytes320)
  store ptr %list_table_new328, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity318, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after315

list_table_grow_after315:                         ; preds = %list_table_grow314, %for30_yield
  %list_length_ptr_base329 = load ptr, ptr @pyib_list_lengths, align 8
  %11 = sext i32 %list_id310 to i64
  %list_length_ptr330 = getelementptr inbounds i32, ptr %list_length_ptr_base329, i64 %11
  store i32 0, ptr %list_length_ptr330, align 4
  %list_capacity_ptr_base331 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr332 = getelementptr inbounds i32, ptr %list_capacity_ptr_base331, i64 %11
  store i32 8, ptr %list_capacity_ptr332, align 4
  %list_values_alloc333 = tail call ptr @malloc(i32 64)
  %list_tags_alloc334 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base335 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot336 = getelementptr inbounds ptr, ptr %list_value_base_slot_base335, i64 %11
  %list_tag_base_slot_base337 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot338 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base337, i64 %11
  store ptr %list_values_alloc333, ptr %list_value_base_slot336, align 8
  store ptr %list_tags_alloc334, ptr %list_tag_base_slot338, align 8
  %slice_in_range_pos2336 = icmp sgt i32 %list_len309, 1
  br i1 %slice_in_range_pos2336, label %slice_loop_body, label %slice_loop_after

slice_loop_body:                                  ; preds = %list_table_grow_after315, %list_grow_after360
  %storemerge23282337 = phi i32 [ %slice_next, %list_grow_after360 ], [ 1, %list_table_grow_after315 ]
  %list_value_base_slot_base340 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot341 = getelementptr inbounds ptr, ptr %list_value_base_slot_base340, i64 %9
  %list_value_base342 = load ptr, ptr %list_value_base_slot341, align 8
  %12 = zext nneg i32 %storemerge23282337 to i64
  %list_value_ptr343 = getelementptr inbounds double, ptr %list_value_base342, i64 %12
  %list_tag_base_slot_base344 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot345 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base344, i64 %9
  %list_tag_base346 = load ptr, ptr %list_tag_base_slot345, align 8
  %list_tag_ptr347 = getelementptr inbounds i32, ptr %list_tag_base346, i64 %12
  %list_value348 = load double, ptr %list_value_ptr343, align 8
  %list_tag349 = load i32, ptr %list_tag_ptr347, align 4
  %list_length_ptr_base351 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr352 = getelementptr inbounds i32, ptr %list_length_ptr_base351, i64 %11
  %list_len353 = load i32, ptr %list_length_ptr352, align 4
  %list_capacity_ptr_base355 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr356 = getelementptr inbounds i32, ptr %list_capacity_ptr_base355, i64 %11
  %list_capacity357 = load i32, ptr %list_capacity_ptr356, align 4
  %list_needs_growth358.not = icmp ult i32 %list_len353, %list_capacity357
  br i1 %list_needs_growth358.not, label %list_grow_after360, label %list_grow359

slice_loop_after:                                 ; preds = %list_grow_after360, %list_table_grow_after315
  %list_length_ptr_base430 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr431 = getelementptr inbounds i32, ptr %list_length_ptr_base430, i64 %11
  %list_len432 = load i32, ptr %list_length_ptr431, align 4
  %list_capacity_ptr_base434 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr435 = getelementptr inbounds i32, ptr %list_capacity_ptr_base434, i64 %11
  %list_capacity436 = load i32, ptr %list_capacity_ptr435, align 4
  %list_needs_growth437.not = icmp ult i32 %list_len432, %list_capacity436
  br i1 %list_needs_growth437.not, label %list_grow_after439, label %list_grow438

list_grow359:                                     ; preds = %slice_loop_body
  %list_capacity_doubled361 = shl i32 %list_capacity357, 1
  %list_required_capacity362 = add i32 %list_len353, 1
  %list_new_capacity364 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled361, i32 %list_required_capacity362)
  %list_value_bytes365 = shl i32 %list_new_capacity364, 3
  %list_tag_bytes366 = shl i32 %list_new_capacity364, 2
  %list_value_base_slot368 = getelementptr inbounds ptr, ptr %list_value_base_slot_base340, i64 %11
  %list_tag_base_slot370 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base344, i64 %11
  %old_list_values371 = load ptr, ptr %list_value_base_slot368, align 8
  %old_list_tags372 = load ptr, ptr %list_tag_base_slot370, align 8
  %new_list_values373 = tail call ptr @realloc(ptr %old_list_values371, i32 %list_value_bytes365)
  %new_list_tags374 = tail call ptr @realloc(ptr %old_list_tags372, i32 %list_tag_bytes366)
  store ptr %new_list_values373, ptr %list_value_base_slot368, align 8
  store ptr %new_list_tags374, ptr %list_tag_base_slot370, align 8
  store i32 %list_new_capacity364, ptr %list_capacity_ptr356, align 4
  br label %list_grow_after360

list_grow_after360:                               ; preds = %list_grow359, %slice_loop_body
  %list_value_base_slot_base376 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot377 = getelementptr inbounds ptr, ptr %list_value_base_slot_base376, i64 %11
  %list_value_base378 = load ptr, ptr %list_value_base_slot377, align 8
  %13 = sext i32 %list_len353 to i64
  %list_value_ptr379 = getelementptr inbounds double, ptr %list_value_base378, i64 %13
  %list_tag_base_slot_base380 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot381 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base380, i64 %11
  %list_tag_base382 = load ptr, ptr %list_tag_base_slot381, align 8
  %list_tag_ptr383 = getelementptr inbounds i32, ptr %list_tag_base382, i64 %13
  store double %list_value348, ptr %list_value_ptr379, align 8
  store i32 %list_tag349, ptr %list_tag_ptr383, align 4
  %list_len_inc384 = add i32 %list_len353, 1
  store i32 %list_len_inc384, ptr %list_length_ptr352, align 4
  %slice_next = add nuw nsw i32 %storemerge23282337, 1
  %slice_in_range_pos = icmp slt i32 %slice_next, %list_len309
  br i1 %slice_in_range_pos, label %slice_loop_body, label %slice_loop_after

list_grow438:                                     ; preds = %slice_loop_after
  %list_capacity_doubled440 = shl i32 %list_capacity436, 1
  %list_required_capacity441 = add i32 %list_len432, 1
  %list_new_capacity443 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled440, i32 %list_required_capacity441)
  %list_value_bytes444 = shl i32 %list_new_capacity443, 3
  %list_tag_bytes445 = shl i32 %list_new_capacity443, 2
  %list_value_base_slot_base446 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot447 = getelementptr inbounds ptr, ptr %list_value_base_slot_base446, i64 %11
  %list_tag_base_slot_base448 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot449 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base448, i64 %11
  %old_list_values450 = load ptr, ptr %list_value_base_slot447, align 8
  %old_list_tags451 = load ptr, ptr %list_tag_base_slot449, align 8
  %new_list_values452 = tail call ptr @realloc(ptr %old_list_values450, i32 %list_value_bytes444)
  %new_list_tags453 = tail call ptr @realloc(ptr %old_list_tags451, i32 %list_tag_bytes445)
  store ptr %new_list_values452, ptr %list_value_base_slot447, align 8
  store ptr %new_list_tags453, ptr %list_tag_base_slot449, align 8
  store i32 %list_new_capacity443, ptr %list_capacity_ptr435, align 4
  br label %list_grow_after439

list_grow_after439:                               ; preds = %list_grow438, %slice_loop_after
  %list_value_base_slot_base455 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot456 = getelementptr inbounds ptr, ptr %list_value_base_slot_base455, i64 %11
  %list_value_base457 = load ptr, ptr %list_value_base_slot456, align 8
  %14 = sext i32 %list_len432 to i64
  %list_value_ptr458 = getelementptr inbounds double, ptr %list_value_base457, i64 %14
  %list_tag_base_slot_base459 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot460 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base459, i64 %11
  %list_tag_base461 = load ptr, ptr %list_tag_base_slot460, align 8
  %list_tag_ptr462 = getelementptr inbounds i32, ptr %list_tag_base461, i64 %14
  store double %indvar.conv, ptr %list_value_ptr458, align 8
  store i32 0, ptr %list_tag_ptr462, align 4
  %list_len_inc463 = add i32 %list_len432, 1
  store i32 %list_len_inc463, ptr %list_length_ptr431, align 4
  %list_value_base505 = load ptr, ptr %list_value_base_slot456, align 8
  %list_value511 = load double, ptr %list_value_base505, align 8
  %list_length_ptr_base530 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr531 = getelementptr inbounds i32, ptr %list_length_ptr_base530, i64 %11
  %list_len532 = load i32, ptr %list_length_ptr531, align 4
  %len_f64533 = uitofp i32 %list_len532 to double
  %fadd = fadd double %list_value511, %len_f64533
  %fadd566 = fadd double %total_ptr.02341, %fadd
  %iter_has_next = icmp ult i32 %iter_next23382340.int, 999
  br i1 %iter_has_next, label %for30_yield, label %b116

list_table_grow655:                               ; preds = %b116
  %list_table_is_empty657 = icmp eq i32 %list_table_capacity653, 0
  %list_table_doubled658 = shl i32 %list_table_capacity653, 1
  %list_table_new_capacity659 = select i1 %list_table_is_empty657, i32 256, i32 %list_table_doubled658
  %list_table_ptr_bytes660 = shl i32 %list_table_new_capacity659, 3
  %list_table_i32_bytes661 = shl i32 %list_table_new_capacity659, 2
  %list_table_old662 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new663 = tail call ptr @realloc(ptr %list_table_old662, i32 %list_table_ptr_bytes660)
  store ptr %list_table_new663, ptr @pyib_list_value_ptrs, align 8
  %list_table_old664 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new665 = tail call ptr @realloc(ptr %list_table_old664, i32 %list_table_ptr_bytes660)
  store ptr %list_table_new665, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old666 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new667 = tail call ptr @realloc(ptr %list_table_old666, i32 %list_table_i32_bytes661)
  store ptr %list_table_new667, ptr @pyib_list_lengths, align 8
  %list_table_old668 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new669 = tail call ptr @realloc(ptr %list_table_old668, i32 %list_table_i32_bytes661)
  store ptr %list_table_new669, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity659, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after656

list_table_grow_after656:                         ; preds = %list_table_grow655, %b116
  %list_length_ptr_base670 = load ptr, ptr @pyib_list_lengths, align 8
  %15 = sext i32 %list_id651 to i64
  %list_length_ptr671 = getelementptr inbounds i32, ptr %list_length_ptr_base670, i64 %15
  store i32 0, ptr %list_length_ptr671, align 4
  %list_capacity_ptr_base672 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr673 = getelementptr inbounds i32, ptr %list_capacity_ptr_base672, i64 %15
  store i32 8, ptr %list_capacity_ptr673, align 4
  %list_values_alloc674 = tail call ptr @malloc(i32 64)
  %list_tags_alloc675 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base676 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot677 = getelementptr inbounds ptr, ptr %list_value_base_slot_base676, i64 %15
  %list_tag_base_slot_base678 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot679 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base678, i64 %15
  store ptr %list_values_alloc674, ptr %list_value_base_slot677, align 8
  store ptr %list_tags_alloc675, ptr %list_tag_base_slot679, align 8
  br label %for154_yield

for154_yield:                                     ; preds = %list_table_grow_after656, %list_grow_after859
  %iter_next72423432345 = phi double [ %iter_next724, %list_grow_after859 ], [ 0.000000e+00, %list_table_grow_after656 ]
  %iter_next724 = fadd double %iter_next72423432345, 1.000000e+00
  %list_id784 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id785 = add i32 %list_id784, 1
  store i32 %next_list_id785, ptr @pyib_next_list_id, align 4
  %list_table_capacity786 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth787.not = icmp ult i32 %list_id784, %list_table_capacity786
  br i1 %list_table_needs_growth787.not, label %list_table_grow_after789, label %list_table_grow788

list_table_grow788:                               ; preds = %for154_yield
  %list_table_is_empty790 = icmp eq i32 %list_table_capacity786, 0
  %list_table_doubled791 = shl i32 %list_table_capacity786, 1
  %list_table_new_capacity792 = select i1 %list_table_is_empty790, i32 256, i32 %list_table_doubled791
  %list_table_ptr_bytes793 = shl i32 %list_table_new_capacity792, 3
  %list_table_i32_bytes794 = shl i32 %list_table_new_capacity792, 2
  %list_table_old795 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new796 = tail call ptr @realloc(ptr %list_table_old795, i32 %list_table_ptr_bytes793)
  store ptr %list_table_new796, ptr @pyib_list_value_ptrs, align 8
  %list_table_old797 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new798 = tail call ptr @realloc(ptr %list_table_old797, i32 %list_table_ptr_bytes793)
  store ptr %list_table_new798, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old799 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new800 = tail call ptr @realloc(ptr %list_table_old799, i32 %list_table_i32_bytes794)
  store ptr %list_table_new800, ptr @pyib_list_lengths, align 8
  %list_table_old801 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new802 = tail call ptr @realloc(ptr %list_table_old801, i32 %list_table_i32_bytes794)
  store ptr %list_table_new802, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity792, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after789

list_table_grow_after789:                         ; preds = %list_table_grow788, %for154_yield
  %list_length_ptr_base803 = load ptr, ptr @pyib_list_lengths, align 8
  %16 = sext i32 %list_id784 to i64
  %list_length_ptr804 = getelementptr inbounds i32, ptr %list_length_ptr_base803, i64 %16
  store i32 0, ptr %list_length_ptr804, align 4
  %list_capacity_ptr_base805 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr806 = getelementptr inbounds i32, ptr %list_capacity_ptr_base805, i64 %16
  store i32 8, ptr %list_capacity_ptr806, align 4
  %list_values_alloc807 = tail call ptr @malloc(i32 64)
  %list_tags_alloc808 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base809 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot810 = getelementptr inbounds ptr, ptr %list_value_base_slot_base809, i64 %16
  %list_tag_base_slot_base811 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot812 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base811, i64 %16
  store ptr %list_values_alloc807, ptr %list_value_base_slot810, align 8
  store ptr %list_tags_alloc808, ptr %list_tag_base_slot812, align 8
  %list_length_ptr_base815 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr816 = getelementptr inbounds i32, ptr %list_length_ptr_base815, i64 %16
  %list_len817 = load i32, ptr %list_length_ptr816, align 4
  %list_capacity_ptr_base819 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr820 = getelementptr inbounds i32, ptr %list_capacity_ptr_base819, i64 %16
  %list_capacity821 = load i32, ptr %list_capacity_ptr820, align 4
  %list_needs_growth822.not = icmp ult i32 %list_len817, %list_capacity821
  br i1 %list_needs_growth822.not, label %list_grow_after824, label %list_grow823

list_grow823:                                     ; preds = %list_table_grow_after789
  %list_capacity_doubled825 = shl i32 %list_capacity821, 1
  %list_required_capacity826 = add i32 %list_len817, 1
  %list_new_capacity828 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled825, i32 %list_required_capacity826)
  %list_value_bytes829 = shl i32 %list_new_capacity828, 3
  %list_tag_bytes830 = shl i32 %list_new_capacity828, 2
  %old_list_values835 = load ptr, ptr %list_value_base_slot810, align 8
  %new_list_values837 = tail call ptr @realloc(ptr %old_list_values835, i32 %list_value_bytes829)
  %new_list_tags838 = tail call ptr @realloc(ptr %list_tags_alloc808, i32 %list_tag_bytes830)
  store ptr %new_list_values837, ptr %list_value_base_slot810, align 8
  store ptr %new_list_tags838, ptr %list_tag_base_slot812, align 8
  store i32 %list_new_capacity828, ptr %list_capacity_ptr820, align 4
  br label %list_grow_after824

list_grow_after824:                               ; preds = %list_grow823, %list_table_grow_after789
  %list_value_base_slot_base840 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot841 = getelementptr inbounds ptr, ptr %list_value_base_slot_base840, i64 %16
  %list_value_base842 = load ptr, ptr %list_value_base_slot841, align 8
  %17 = sext i32 %list_len817 to i64
  %list_value_ptr843 = getelementptr inbounds double, ptr %list_value_base842, i64 %17
  %list_tag_base_slot_base844 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot845 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base844, i64 %16
  %list_tag_base846 = load ptr, ptr %list_tag_base_slot845, align 8
  %list_tag_ptr847 = getelementptr inbounds i32, ptr %list_tag_base846, i64 %17
  store double %iter_next72423432345, ptr %list_value_ptr843, align 8
  store i32 0, ptr %list_tag_ptr847, align 4
  %list_len_inc848 = add i32 %list_len817, 1
  store i32 %list_len_inc848, ptr %list_length_ptr816, align 4
  %list_length_ptr_base850 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr851 = getelementptr inbounds i32, ptr %list_length_ptr_base850, i64 %16
  %list_len852 = load i32, ptr %list_length_ptr851, align 4
  %list_capacity_ptr_base854 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr855 = getelementptr inbounds i32, ptr %list_capacity_ptr_base854, i64 %16
  %list_capacity856 = load i32, ptr %list_capacity_ptr855, align 4
  %list_needs_growth857.not = icmp ult i32 %list_len852, %list_capacity856
  br i1 %list_needs_growth857.not, label %list_grow_after859, label %list_grow858

list_grow858:                                     ; preds = %list_grow_after824
  %list_capacity_doubled860 = shl i32 %list_capacity856, 1
  %list_required_capacity861 = add i32 %list_len852, 1
  %list_new_capacity863 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled860, i32 %list_required_capacity861)
  %list_value_bytes864 = shl i32 %list_new_capacity863, 3
  %list_tag_bytes865 = shl i32 %list_new_capacity863, 2
  %old_list_values870 = load ptr, ptr %list_value_base_slot841, align 8
  %old_list_tags871 = load ptr, ptr %list_tag_base_slot845, align 8
  %new_list_values872 = tail call ptr @realloc(ptr %old_list_values870, i32 %list_value_bytes864)
  %new_list_tags873 = tail call ptr @realloc(ptr %old_list_tags871, i32 %list_tag_bytes865)
  store ptr %new_list_values872, ptr %list_value_base_slot841, align 8
  store ptr %new_list_tags873, ptr %list_tag_base_slot845, align 8
  store i32 %list_new_capacity863, ptr %list_capacity_ptr855, align 4
  br label %list_grow_after859

list_grow_after859:                               ; preds = %list_grow858, %list_grow_after824
  %list_value_base_slot_base875 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot876 = getelementptr inbounds ptr, ptr %list_value_base_slot_base875, i64 %16
  %list_value_base877 = load ptr, ptr %list_value_base_slot876, align 8
  %18 = sext i32 %list_len852 to i64
  %list_value_ptr878 = getelementptr inbounds double, ptr %list_value_base877, i64 %18
  %list_tag_base_slot_base879 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot880 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base879, i64 %16
  %list_tag_base881 = load ptr, ptr %list_tag_base_slot880, align 8
  %list_tag_ptr882 = getelementptr inbounds i32, ptr %list_tag_base881, i64 %18
  store double %iter_next724, ptr %list_value_ptr878, align 8
  store i32 0, ptr %list_tag_ptr882, align 4
  %list_len_inc883 = add i32 %list_len852, 1
  store i32 %list_len_inc883, ptr %list_length_ptr851, align 4
  %iter_has_next723 = fcmp olt double %iter_next724, 3.000000e+02
  br i1 %iter_has_next723, label %for154_yield, label %b176

print_list_body940:                               ; preds = %print_list_value947.peel, %print_list_body940
  %storemerge23262349 = phi i32 [ %print_list_next962, %print_list_body940 ], [ 1, %print_list_value947.peel ]
  %print_list_comma_call948 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.12)
  %list_value_base_slot_base950 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot951 = getelementptr inbounds ptr, ptr %list_value_base_slot_base950, i64 %0
  %list_value_base952 = load ptr, ptr %list_value_base_slot951, align 8
  %19 = sext i32 %storemerge23262349 to i64
  %list_value_ptr953 = getelementptr inbounds double, ptr %list_value_base952, i64 %19
  %list_value958 = load double, ptr %list_value_ptr953, align 8
  %print_inline_number_call960 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.13, double %list_value958)
  %print_list_next962 = add nuw i32 %storemerge23262349, 1
  %print_list_keep_going943 = icmp ult i32 %print_list_next962, %list_len937
  br i1 %print_list_keep_going943, label %print_list_body940, label %print_list_after941, !llvm.loop !0

print_list_after941:                              ; preds = %print_list_body940, %print_list_value947.peel, %b176
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) @str)
  %20 = sext i32 %list_id to i64
  br label %for214_yield

for214_yield:                                     ; preds = %print_list_after941, %list_copy_after
  %copies_ptr.02355 = phi double [ 0.000000e+00, %print_list_after941 ], [ %fadd1269, %list_copy_after ]
  %iter_next109623522354.int = phi i32 [ 0, %print_list_after941 ], [ %iter_next1096.int, %list_copy_after ]
  %iter_next1096.int = add nuw nsw i32 %iter_next109623522354.int, 1
  %list_id1123 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1124 = add i32 %list_id1123, 1
  store i32 %next_list_id1124, ptr @pyib_next_list_id, align 4
  %list_table_capacity1125 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1126.not = icmp ult i32 %list_id1123, %list_table_capacity1125
  br i1 %list_table_needs_growth1126.not, label %list_table_grow_after1128, label %list_table_grow1127

list_table_grow1127:                              ; preds = %for214_yield
  %list_table_is_empty1129 = icmp eq i32 %list_table_capacity1125, 0
  %list_table_doubled1130 = shl i32 %list_table_capacity1125, 1
  %list_table_new_capacity1131 = select i1 %list_table_is_empty1129, i32 256, i32 %list_table_doubled1130
  %list_table_ptr_bytes1132 = shl i32 %list_table_new_capacity1131, 3
  %list_table_i32_bytes1133 = shl i32 %list_table_new_capacity1131, 2
  %list_table_old1134 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1135 = tail call ptr @realloc(ptr %list_table_old1134, i32 %list_table_ptr_bytes1132)
  store ptr %list_table_new1135, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1136 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1137 = tail call ptr @realloc(ptr %list_table_old1136, i32 %list_table_ptr_bytes1132)
  store ptr %list_table_new1137, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1138 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1139 = tail call ptr @realloc(ptr %list_table_old1138, i32 %list_table_i32_bytes1133)
  store ptr %list_table_new1139, ptr @pyib_list_lengths, align 8
  %list_table_old1140 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1141 = tail call ptr @realloc(ptr %list_table_old1140, i32 %list_table_i32_bytes1133)
  store ptr %list_table_new1141, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1131, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1128

list_table_grow_after1128:                        ; preds = %list_table_grow1127, %for214_yield
  %list_length_ptr_base1142 = load ptr, ptr @pyib_list_lengths, align 8
  %21 = sext i32 %list_id1123 to i64
  %list_length_ptr1143 = getelementptr inbounds i32, ptr %list_length_ptr_base1142, i64 %21
  store i32 0, ptr %list_length_ptr1143, align 4
  %list_capacity_ptr_base1144 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1145 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1144, i64 %21
  store i32 8, ptr %list_capacity_ptr1145, align 4
  %list_values_alloc1146 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1147 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1148 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1149 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1148, i64 %21
  %list_tag_base_slot_base1150 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1151 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1150, i64 %21
  store ptr %list_values_alloc1146, ptr %list_value_base_slot1149, align 8
  store ptr %list_tags_alloc1147, ptr %list_tag_base_slot1151, align 8
  %list_length_ptr_base1153 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1154 = getelementptr inbounds i32, ptr %list_length_ptr_base1153, i64 %20
  %list_len1155 = load i32, ptr %list_length_ptr1154, align 4
  %list_copy_keep_going2350.not = icmp eq i32 %list_len1155, 0
  br i1 %list_copy_keep_going2350.not, label %list_copy_after, label %list_copy_body

list_copy_body:                                   ; preds = %list_table_grow_after1128, %list_grow_after1178
  %storemerge23272351 = phi i32 [ %list_copy_next, %list_grow_after1178 ], [ 0, %list_table_grow_after1128 ]
  %list_value_base_slot_base1158 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1159 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1158, i64 %20
  %list_value_base1160 = load ptr, ptr %list_value_base_slot1159, align 8
  %22 = sext i32 %storemerge23272351 to i64
  %list_value_ptr1161 = getelementptr inbounds double, ptr %list_value_base1160, i64 %22
  %list_tag_base_slot_base1162 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1163 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1162, i64 %20
  %list_tag_base1164 = load ptr, ptr %list_tag_base_slot1163, align 8
  %list_tag_ptr1165 = getelementptr inbounds i32, ptr %list_tag_base1164, i64 %22
  %list_value1166 = load double, ptr %list_value_ptr1161, align 8
  %list_tag1167 = load i32, ptr %list_tag_ptr1165, align 4
  %list_length_ptr_base1169 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1170 = getelementptr inbounds i32, ptr %list_length_ptr_base1169, i64 %21
  %list_len1171 = load i32, ptr %list_length_ptr1170, align 4
  %list_capacity_ptr_base1173 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1174 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1173, i64 %21
  %list_capacity1175 = load i32, ptr %list_capacity_ptr1174, align 4
  %list_needs_growth1176.not = icmp ult i32 %list_len1171, %list_capacity1175
  br i1 %list_needs_growth1176.not, label %list_grow_after1178, label %list_grow1177

list_copy_after:                                  ; preds = %list_grow_after1178, %list_table_grow_after1128
  %list_value_base_slot_base1243 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %23 = sext i32 %list_id1123 to i64
  %list_value_base_slot1244 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1243, i64 %23
  %list_value_base1245 = load ptr, ptr %list_value_base_slot1244, align 8
  %list_value_ptr1246 = getelementptr inbounds double, ptr %list_value_base1245, i64 3
  %list_value1251 = load double, ptr %list_value_ptr1246, align 8
  %fadd1269 = fadd double %copies_ptr.02355, %list_value1251
  %iter_has_next1095 = icmp ult i32 %iter_next109623522354.int, 499
  br i1 %iter_has_next1095, label %for214_yield, label %b254

list_grow1177:                                    ; preds = %list_copy_body
  %list_capacity_doubled1179 = shl i32 %list_capacity1175, 1
  %list_required_capacity1180 = add i32 %list_len1171, 1
  %list_new_capacity1182 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1179, i32 %list_required_capacity1180)
  %list_value_bytes1183 = shl i32 %list_new_capacity1182, 3
  %list_tag_bytes1184 = shl i32 %list_new_capacity1182, 2
  %list_value_base_slot1186 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1158, i64 %21
  %list_tag_base_slot1188 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1162, i64 %21
  %old_list_values1189 = load ptr, ptr %list_value_base_slot1186, align 8
  %old_list_tags1190 = load ptr, ptr %list_tag_base_slot1188, align 8
  %new_list_values1191 = tail call ptr @realloc(ptr %old_list_values1189, i32 %list_value_bytes1183)
  %new_list_tags1192 = tail call ptr @realloc(ptr %old_list_tags1190, i32 %list_tag_bytes1184)
  store ptr %new_list_values1191, ptr %list_value_base_slot1186, align 8
  store ptr %new_list_tags1192, ptr %list_tag_base_slot1188, align 8
  store i32 %list_new_capacity1182, ptr %list_capacity_ptr1174, align 4
  br label %list_grow_after1178

list_grow_after1178:                              ; preds = %list_grow1177, %list_copy_body
  %list_value_base_slot_base1194 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1195 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1194, i64 %21
  %list_value_base1196 = load ptr, ptr %list_value_base_slot1195, align 8
  %24 = sext i32 %list_len1171 to i64
  %list_value_ptr1197 = getelementptr inbounds double, ptr %list_value_base1196, i64 %24
  %list_tag_base_slot_base1198 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1199 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1198, i64 %21
  %list_tag_base1200 = load ptr, ptr %list_tag_base_slot1199, align 8
  %list_tag_ptr1201 = getelementptr inbounds i32, ptr %list_tag_base1200, i64 %24
  store double %list_value1166, ptr %list_value_ptr1197, align 8
  store i32 %list_tag1167, ptr %list_tag_ptr1201, align 4
  %list_len_inc1202 = add i32 %list_len1171, 1
  store i32 %list_len_inc1202, ptr %list_length_ptr1170, align 4
  %list_copy_next = add nuw i32 %storemerge23272351, 1
  %list_copy_keep_going = icmp ult i32 %list_copy_next, %list_len1155
  br i1 %list_copy_keep_going, label %list_copy_body, label %list_copy_after

for292_yield:                                     ; preds = %b254, %dict_find_after1927
  %d_sum_ptr.02390 = phi double [ %fadd1994, %dict_find_after1927 ], [ 0.000000e+00, %b254 ]
  %iter_next148223862389 = phi double [ %iter_next1482, %dict_find_after1927 ], [ 0.000000e+00, %b254 ]
  %iter_next1482 = fadd double %iter_next148223862389, 1.000000e+00
  %fmul = fmul double %iter_next148223862389, 2.000000e+00
  %list_id1529 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1530 = add i32 %list_id1529, 1
  store i32 %next_list_id1530, ptr @pyib_next_list_id, align 4
  %list_table_capacity1531 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1532.not = icmp ult i32 %list_id1529, %list_table_capacity1531
  br i1 %list_table_needs_growth1532.not, label %list_table_grow_after1534, label %list_table_grow1533

list_table_grow1533:                              ; preds = %for292_yield
  %list_table_is_empty1535 = icmp eq i32 %list_table_capacity1531, 0
  %list_table_doubled1536 = shl i32 %list_table_capacity1531, 1
  %list_table_new_capacity1537 = select i1 %list_table_is_empty1535, i32 256, i32 %list_table_doubled1536
  %list_table_ptr_bytes1538 = shl i32 %list_table_new_capacity1537, 3
  %list_table_i32_bytes1539 = shl i32 %list_table_new_capacity1537, 2
  %list_table_old1540 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1541 = tail call ptr @realloc(ptr %list_table_old1540, i32 %list_table_ptr_bytes1538)
  store ptr %list_table_new1541, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1542 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1543 = tail call ptr @realloc(ptr %list_table_old1542, i32 %list_table_ptr_bytes1538)
  store ptr %list_table_new1543, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1544 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1545 = tail call ptr @realloc(ptr %list_table_old1544, i32 %list_table_i32_bytes1539)
  store ptr %list_table_new1545, ptr @pyib_list_lengths, align 8
  %list_table_old1546 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1547 = tail call ptr @realloc(ptr %list_table_old1546, i32 %list_table_i32_bytes1539)
  store ptr %list_table_new1547, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1537, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1534

list_table_grow_after1534:                        ; preds = %list_table_grow1533, %for292_yield
  %list_length_ptr_base1548 = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_id1529 to i64
  %list_length_ptr1549 = getelementptr inbounds i32, ptr %list_length_ptr_base1548, i64 %25
  store i32 0, ptr %list_length_ptr1549, align 4
  %list_capacity_ptr_base1550 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1551 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1550, i64 %25
  store i32 8, ptr %list_capacity_ptr1551, align 4
  %list_values_alloc1552 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1553 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1554 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1555 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1554, i64 %25
  %list_tag_base_slot_base1556 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1557 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1556, i64 %25
  store ptr %list_values_alloc1552, ptr %list_value_base_slot1555, align 8
  store ptr %list_tags_alloc1553, ptr %list_tag_base_slot1557, align 8
  %list_length_ptr_base1560 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1561 = getelementptr inbounds i32, ptr %list_length_ptr_base1560, i64 %25
  %list_len1562 = load i32, ptr %list_length_ptr1561, align 4
  %list_capacity_ptr_base1564 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1565 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1564, i64 %25
  %list_capacity1566 = load i32, ptr %list_capacity_ptr1565, align 4
  %list_needs_growth1567.not = icmp ult i32 %list_len1562, %list_capacity1566
  br i1 %list_needs_growth1567.not, label %list_grow_after1569, label %list_grow1568

list_grow1568:                                    ; preds = %list_table_grow_after1534
  %list_capacity_doubled1570 = shl i32 %list_capacity1566, 1
  %list_required_capacity1571 = add i32 %list_len1562, 1
  %list_new_capacity1573 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1570, i32 %list_required_capacity1571)
  %list_value_bytes1574 = shl i32 %list_new_capacity1573, 3
  %list_tag_bytes1575 = shl i32 %list_new_capacity1573, 2
  %old_list_values1580 = load ptr, ptr %list_value_base_slot1555, align 8
  %new_list_values1582 = tail call ptr @realloc(ptr %old_list_values1580, i32 %list_value_bytes1574)
  %new_list_tags1583 = tail call ptr @realloc(ptr %list_tags_alloc1553, i32 %list_tag_bytes1575)
  store ptr %new_list_values1582, ptr %list_value_base_slot1555, align 8
  store ptr %new_list_tags1583, ptr %list_tag_base_slot1557, align 8
  store i32 %list_new_capacity1573, ptr %list_capacity_ptr1565, align 4
  br label %list_grow_after1569

list_grow_after1569:                              ; preds = %list_grow1568, %list_table_grow_after1534
  %list_value_base_slot_base1585 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1586 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1585, i64 %25
  %list_value_base1587 = load ptr, ptr %list_value_base_slot1586, align 8
  %26 = sext i32 %list_len1562 to i64
  %list_value_ptr1588 = getelementptr inbounds double, ptr %list_value_base1587, i64 %26
  %list_tag_base_slot_base1589 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1590 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1589, i64 %25
  %list_tag_base1591 = load ptr, ptr %list_tag_base_slot1590, align 8
  %list_tag_ptr1592 = getelementptr inbounds i32, ptr %list_tag_base1591, i64 %26
  store double 0.000000e+00, ptr %list_value_ptr1588, align 8
  store i32 4, ptr %list_tag_ptr1592, align 4
  %list_len_inc1593 = add i32 %list_len1562, 1
  store i32 %list_len_inc1593, ptr %list_length_ptr1561, align 4
  %list_length_ptr_base1595 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1596 = getelementptr inbounds i32, ptr %list_length_ptr_base1595, i64 %25
  %list_len1597 = load i32, ptr %list_length_ptr1596, align 4
  %list_capacity_ptr_base1599 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1600 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1599, i64 %25
  %list_capacity1601 = load i32, ptr %list_capacity_ptr1600, align 4
  %list_needs_growth1602.not = icmp ult i32 %list_len1597, %list_capacity1601
  br i1 %list_needs_growth1602.not, label %list_grow_after1604, label %list_grow1603

list_grow1603:                                    ; preds = %list_grow_after1569
  %list_capacity_doubled1605 = shl i32 %list_capacity1601, 1
  %list_required_capacity1606 = add i32 %list_len1597, 1
  %list_new_capacity1608 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1605, i32 %list_required_capacity1606)
  %list_value_bytes1609 = shl i32 %list_new_capacity1608, 3
  %list_tag_bytes1610 = shl i32 %list_new_capacity1608, 2
  %old_list_values1615 = load ptr, ptr %list_value_base_slot1586, align 8
  %old_list_tags1616 = load ptr, ptr %list_tag_base_slot1590, align 8
  %new_list_values1617 = tail call ptr @realloc(ptr %old_list_values1615, i32 %list_value_bytes1609)
  %new_list_tags1618 = tail call ptr @realloc(ptr %old_list_tags1616, i32 %list_tag_bytes1610)
  store ptr %new_list_values1617, ptr %list_value_base_slot1586, align 8
  store ptr %new_list_tags1618, ptr %list_tag_base_slot1590, align 8
  store i32 %list_new_capacity1608, ptr %list_capacity_ptr1600, align 4
  br label %list_grow_after1604

list_grow_after1604:                              ; preds = %list_grow1603, %list_grow_after1569
  %list_value_base_slot_base1620 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1621 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1620, i64 %25
  %list_value_base1622 = load ptr, ptr %list_value_base_slot1621, align 8
  %27 = sext i32 %list_len1597 to i64
  %list_value_ptr1623 = getelementptr inbounds double, ptr %list_value_base1622, i64 %27
  %list_tag_base_slot_base1624 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1625 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1624, i64 %25
  %list_tag_base1626 = load ptr, ptr %list_tag_base_slot1625, align 8
  %list_tag_ptr1627 = getelementptr inbounds i32, ptr %list_tag_base1626, i64 %27
  store double 1.000000e+00, ptr %list_value_ptr1623, align 8
  store i32 4, ptr %list_tag_ptr1627, align 4
  %list_len_inc1628 = add i32 %list_len1597, 1
  store i32 %list_len_inc1628, ptr %list_length_ptr1596, align 4
  %dict_id = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id = add i32 %dict_id, 1
  store i32 %next_dict_id, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not = icmp ult i32 %dict_id, %dict_table_capacity
  br i1 %dict_table_needs_growth.not, label %dict_table_grow_after, label %dict_table_grow

dict_table_grow:                                  ; preds = %list_grow_after1604
  %dict_table_is_empty = icmp eq i32 %dict_table_capacity, 0
  %dict_table_doubled = shl i32 %dict_table_capacity, 1
  %dict_table_new_capacity = select i1 %dict_table_is_empty, i32 256, i32 %dict_table_doubled
  %dict_table_ptr_bytes = shl i32 %dict_table_new_capacity, 3
  %dict_table_i32_bytes = shl i32 %dict_table_new_capacity, 2
  %dict_table_old = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new = tail call ptr @realloc(ptr %dict_table_old, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new, ptr @pyib_dict_key_values, align 8
  %dict_table_old1651 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1652 = tail call ptr @realloc(ptr %dict_table_old1651, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1652, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1653 = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1654 = tail call ptr @realloc(ptr %dict_table_old1653, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1654, ptr @pyib_dict_values, align 8
  %dict_table_old1655 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1656 = tail call ptr @realloc(ptr %dict_table_old1655, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1656, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1657 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1658 = tail call ptr @realloc(ptr %dict_table_old1657, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new1658, ptr @pyib_dict_lengths, align 8
  %dict_table_old1659 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1660 = tail call ptr @realloc(ptr %dict_table_old1659, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new1660, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after

dict_table_grow_after:                            ; preds = %dict_table_grow, %list_grow_after1604
  %dict_length_ptr_base1661 = load ptr, ptr @pyib_dict_lengths, align 8
  %28 = sext i32 %dict_id to i64
  %dict_length_ptr1662 = getelementptr inbounds i32, ptr %dict_length_ptr_base1661, i64 %28
  store i32 0, ptr %dict_length_ptr1662, align 4
  %dict_capacity_ptr_base = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr = getelementptr inbounds i32, ptr %dict_capacity_ptr_base, i64 %28
  store i32 8, ptr %dict_capacity_ptr, align 4
  %dict_key_values_alloc = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_values_alloc = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1663 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1664 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1663, i64 %28
  store ptr %dict_key_values_alloc, ptr %dict_key_values_slot1664, align 8
  %dict_key_tags_slot_base1665 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1666 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1665, i64 %28
  store ptr %dict_key_tags_alloc, ptr %dict_key_tags_slot1666, align 8
  %dict_values_slot_base1667 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1668 = getelementptr inbounds ptr, ptr %dict_values_slot_base1667, i64 %28
  store ptr %dict_values_alloc, ptr %dict_values_slot1668, align 8
  %dict_value_tags_slot_base1669 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1670 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1669, i64 %28
  store ptr %dict_value_tags_alloc, ptr %dict_value_tags_slot1670, align 8
  %list_value_base_slot_base1672 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1673 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1672, i64 %25
  %list_value_base1674 = load ptr, ptr %list_value_base_slot1673, align 8
  %list_tag_base_slot_base1676 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1677 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1676, i64 %25
  %list_tag_base1678 = load ptr, ptr %list_tag_base_slot1677, align 8
  %list_value1680 = load double, ptr %list_value_base1674, align 8
  %list_tag1681 = load i32, ptr %list_tag_base1678, align 4
  %dict_length_ptr_base1682 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1683 = getelementptr inbounds i32, ptr %dict_length_ptr_base1682, i64 %28
  %dict_len1684 = load i32, ptr %dict_length_ptr1683, align 4
  %dict_find_keep_going2360.not = icmp eq i32 %dict_len1684, 0
  br i1 %dict_find_keep_going2360.not, label %dict_find_after, label %dict_find_body.lr.ph

dict_find_body.lr.ph:                             ; preds = %dict_table_grow_after
  %dict_key_values_base1688 = load ptr, ptr %dict_key_values_slot1664, align 8
  %dict_key_tags_base1692 = load ptr, ptr %dict_key_tags_slot1666, align 8
  %xtraiter = and i32 %dict_len1684, 1
  %29 = icmp eq i32 %dict_len1684, 1
  br i1 %29, label %dict_find_after.loopexit.unr-lcssa, label %dict_find_body.lr.ph.new

dict_find_body.lr.ph.new:                         ; preds = %dict_find_body.lr.ph
  %unroll_iter = and i32 %dict_len1684, -2
  br label %dict_find_body

dict_find_body:                                   ; preds = %dict_find_body, %dict_find_body.lr.ph.new
  %dict_find_next23582362 = phi i32 [ 0, %dict_find_body.lr.ph.new ], [ %dict_find_next.1, %dict_find_body ]
  %dict_find_next_result23592361 = phi i32 [ -1, %dict_find_body.lr.ph.new ], [ %dict_find_next_result.1, %dict_find_body ]
  %niter = phi i32 [ 0, %dict_find_body.lr.ph.new ], [ %niter.next.1, %dict_find_body ]
  %dict_find_not_found_yet = icmp eq i32 %dict_find_next_result23592361, -1
  %30 = sext i32 %dict_find_next23582362 to i64
  %dict_key_value_ptr1689 = getelementptr inbounds double, ptr %dict_key_values_base1688, i64 %30
  %dict_key_value = load double, ptr %dict_key_value_ptr1689, align 8
  %dict_key_tag_ptr1693 = getelementptr inbounds i32, ptr %dict_key_tags_base1692, i64 %30
  %dict_key_tag = load i32, ptr %dict_key_tag_ptr1693, align 4
  %value_tag_eq = icmp eq i32 %dict_key_tag, %list_tag1681
  %value_eq = fcmp oeq double %dict_key_value, %list_value1680
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %dict_find_should_store = and i1 %dict_find_not_found_yet, %runtime_eq
  %dict_find_next_result = select i1 %dict_find_should_store, i32 %dict_find_next23582362, i32 %dict_find_next_result23592361
  %dict_find_next = or disjoint i32 %dict_find_next23582362, 1
  %dict_find_not_found_yet.1 = icmp eq i32 %dict_find_next_result, -1
  %31 = sext i32 %dict_find_next to i64
  %dict_key_value_ptr1689.1 = getelementptr inbounds double, ptr %dict_key_values_base1688, i64 %31
  %dict_key_value.1 = load double, ptr %dict_key_value_ptr1689.1, align 8
  %dict_key_tag_ptr1693.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1692, i64 %31
  %dict_key_tag.1 = load i32, ptr %dict_key_tag_ptr1693.1, align 4
  %value_tag_eq.1 = icmp eq i32 %dict_key_tag.1, %list_tag1681
  %value_eq.1 = fcmp oeq double %dict_key_value.1, %list_value1680
  %runtime_eq.1 = and i1 %value_eq.1, %value_tag_eq.1
  %dict_find_should_store.1 = and i1 %dict_find_not_found_yet.1, %runtime_eq.1
  %dict_find_next_result.1 = select i1 %dict_find_should_store.1, i32 %dict_find_next, i32 %dict_find_next_result
  %dict_find_next.1 = add nuw i32 %dict_find_next23582362, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.loopexit.unr-lcssa, label %dict_find_body

dict_find_after.loopexit.unr-lcssa:               ; preds = %dict_find_body, %dict_find_body.lr.ph
  %dict_find_next_result.lcssa.ph = phi i32 [ undef, %dict_find_body.lr.ph ], [ %dict_find_next_result.1, %dict_find_body ]
  %dict_find_next23582362.unr = phi i32 [ 0, %dict_find_body.lr.ph ], [ %dict_find_next.1, %dict_find_body ]
  %dict_find_next_result23592361.unr = phi i32 [ -1, %dict_find_body.lr.ph ], [ %dict_find_next_result.1, %dict_find_body ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after, label %dict_find_body.epil

dict_find_body.epil:                              ; preds = %dict_find_after.loopexit.unr-lcssa
  %dict_find_not_found_yet.epil = icmp eq i32 %dict_find_next_result23592361.unr, -1
  %32 = sext i32 %dict_find_next23582362.unr to i64
  %dict_key_value_ptr1689.epil = getelementptr inbounds double, ptr %dict_key_values_base1688, i64 %32
  %dict_key_value.epil = load double, ptr %dict_key_value_ptr1689.epil, align 8
  %dict_key_tag_ptr1693.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1692, i64 %32
  %dict_key_tag.epil = load i32, ptr %dict_key_tag_ptr1693.epil, align 4
  %value_tag_eq.epil = icmp eq i32 %dict_key_tag.epil, %list_tag1681
  %value_eq.epil = fcmp oeq double %dict_key_value.epil, %list_value1680
  %runtime_eq.epil = and i1 %value_eq.epil, %value_tag_eq.epil
  %dict_find_should_store.epil = and i1 %dict_find_not_found_yet.epil, %runtime_eq.epil
  %dict_find_next_result.epil = select i1 %dict_find_should_store.epil, i32 %dict_find_next23582362.unr, i32 %dict_find_next_result23592361.unr
  br label %dict_find_after

dict_find_after:                                  ; preds = %dict_find_body.epil, %dict_find_after.loopexit.unr-lcssa, %dict_table_grow_after
  %dict_find_next_result2359.lcssa = phi i32 [ -1, %dict_table_grow_after ], [ %dict_find_next_result.lcssa.ph, %dict_find_after.loopexit.unr-lcssa ], [ %dict_find_next_result.epil, %dict_find_body.epil ]
  %dict_not_found = icmp eq i32 %dict_find_next_result2359.lcssa, -1
  %dict_capacity_ptr_base1696 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1697 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1696, i64 %28
  %dict_capacity = load i32, ptr %dict_capacity_ptr1697, align 4
  %dict_needs_growth.not = icmp ult i32 %dict_len1684, %dict_capacity
  br i1 %dict_needs_growth.not, label %dict_grow_after, label %dict_grow

dict_grow:                                        ; preds = %dict_find_after
  %dict_capacity_doubled = shl i32 %dict_capacity, 1
  %dict_value_bytes = shl i32 %dict_capacity, 4
  %dict_tag_bytes = shl i32 %dict_capacity, 3
  %dict_key_values = load ptr, ptr %dict_key_values_slot1664, align 8
  %dict_key_values1706 = tail call ptr @realloc(ptr %dict_key_values, i32 %dict_value_bytes)
  store ptr %dict_key_values1706, ptr %dict_key_values_slot1664, align 8
  %dict_key_tags = load ptr, ptr %dict_key_tags_slot1666, align 8
  %dict_key_tags1707 = tail call ptr @realloc(ptr %dict_key_tags, i32 %dict_tag_bytes)
  store ptr %dict_key_tags1707, ptr %dict_key_tags_slot1666, align 8
  %dict_values = load ptr, ptr %dict_values_slot1668, align 8
  %dict_values1708 = tail call ptr @realloc(ptr %dict_values, i32 %dict_value_bytes)
  store ptr %dict_values1708, ptr %dict_values_slot1668, align 8
  %dict_value_tags = load ptr, ptr %dict_value_tags_slot1670, align 8
  %dict_value_tags1709 = tail call ptr @realloc(ptr %dict_value_tags, i32 %dict_tag_bytes)
  store ptr %dict_value_tags1709, ptr %dict_value_tags_slot1670, align 8
  store i32 %dict_capacity_doubled, ptr %dict_capacity_ptr1697, align 4
  br label %dict_grow_after

dict_grow_after:                                  ; preds = %dict_grow, %dict_find_after
  %dict_store_index = select i1 %dict_not_found, i32 %dict_len1684, i32 %dict_find_next_result2359.lcssa
  %dict_key_values_slot_base1710 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1711 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1710, i64 %28
  %dict_key_values_base1712 = load ptr, ptr %dict_key_values_slot1711, align 8
  %33 = sext i32 %dict_store_index to i64
  %dict_key_value_ptr1713 = getelementptr inbounds double, ptr %dict_key_values_base1712, i64 %33
  store double %list_value1680, ptr %dict_key_value_ptr1713, align 8
  %dict_key_tags_slot_base1714 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1715 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1714, i64 %28
  %dict_key_tags_base1716 = load ptr, ptr %dict_key_tags_slot1715, align 8
  %dict_key_tag_ptr1717 = getelementptr inbounds i32, ptr %dict_key_tags_base1716, i64 %33
  store i32 %list_tag1681, ptr %dict_key_tag_ptr1717, align 4
  %dict_values_slot_base1718 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1719 = getelementptr inbounds ptr, ptr %dict_values_slot_base1718, i64 %28
  %dict_values_base1720 = load ptr, ptr %dict_values_slot1719, align 8
  %dict_value_ptr1721 = getelementptr inbounds double, ptr %dict_values_base1720, i64 %33
  store double %iter_next148223862389, ptr %dict_value_ptr1721, align 8
  %dict_value_tags_slot_base1722 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1723 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1722, i64 %28
  %dict_value_tags_base1724 = load ptr, ptr %dict_value_tags_slot1723, align 8
  %dict_value_tag_ptr1725 = getelementptr inbounds i32, ptr %dict_value_tags_base1724, i64 %33
  store i32 0, ptr %dict_value_tag_ptr1725, align 4
  %dict_len_inc = zext i1 %dict_not_found to i32
  %dict_next_len = add i32 %dict_len1684, %dict_len_inc
  store i32 %dict_next_len, ptr %dict_length_ptr1683, align 4
  %list_value_base_slot_base1727 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1728 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1727, i64 %25
  %list_value_base1729 = load ptr, ptr %list_value_base_slot1728, align 8
  %list_value_ptr1730 = getelementptr inbounds double, ptr %list_value_base1729, i64 1
  %list_tag_base_slot_base1731 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1732 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1731, i64 %25
  %list_tag_base1733 = load ptr, ptr %list_tag_base_slot1732, align 8
  %list_tag_ptr1734 = getelementptr inbounds i32, ptr %list_tag_base1733, i64 1
  %list_value1735 = load double, ptr %list_value_ptr1730, align 8
  %list_tag1736 = load i32, ptr %list_tag_ptr1734, align 4
  %dict_length_ptr_base1738 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1739 = getelementptr inbounds i32, ptr %dict_length_ptr_base1738, i64 %28
  %dict_len1740 = load i32, ptr %dict_length_ptr1739, align 4
  %dict_find_keep_going17472367.not = icmp eq i32 %dict_len1740, 0
  br i1 %dict_find_keep_going17472367.not, label %dict_find_after1745, label %dict_find_body1744.lr.ph

dict_find_body1744.lr.ph:                         ; preds = %dict_grow_after
  %dict_key_values_base1753 = load ptr, ptr %dict_key_values_slot1711, align 8
  %dict_key_tags_base1758 = load ptr, ptr %dict_key_tags_slot1715, align 8
  %xtraiter2 = and i32 %dict_len1740, 1
  %34 = icmp eq i32 %dict_len1740, 1
  br i1 %34, label %dict_find_after1745.loopexit.unr-lcssa, label %dict_find_body1744.lr.ph.new

dict_find_body1744.lr.ph.new:                     ; preds = %dict_find_body1744.lr.ph
  %unroll_iter5 = and i32 %dict_len1740, -2
  br label %dict_find_body1744

dict_find_body1744:                               ; preds = %dict_find_body1744, %dict_find_body1744.lr.ph.new
  %dict_find_next176723652369 = phi i32 [ 0, %dict_find_body1744.lr.ph.new ], [ %dict_find_next1767.1, %dict_find_body1744 ]
  %dict_find_next_result176523662368 = phi i32 [ -1, %dict_find_body1744.lr.ph.new ], [ %dict_find_next_result1765.1, %dict_find_body1744 ]
  %niter6 = phi i32 [ 0, %dict_find_body1744.lr.ph.new ], [ %niter6.next.1, %dict_find_body1744 ]
  %dict_find_not_found_yet1750 = icmp eq i32 %dict_find_next_result176523662368, -1
  %35 = sext i32 %dict_find_next176723652369 to i64
  %dict_key_value_ptr1754 = getelementptr inbounds double, ptr %dict_key_values_base1753, i64 %35
  %dict_key_value1755 = load double, ptr %dict_key_value_ptr1754, align 8
  %dict_key_tag_ptr1759 = getelementptr inbounds i32, ptr %dict_key_tags_base1758, i64 %35
  %dict_key_tag1760 = load i32, ptr %dict_key_tag_ptr1759, align 4
  %value_tag_eq1761 = icmp eq i32 %dict_key_tag1760, %list_tag1736
  %value_eq1762 = fcmp oeq double %dict_key_value1755, %list_value1735
  %runtime_eq1763 = and i1 %value_eq1762, %value_tag_eq1761
  %dict_find_should_store1764 = and i1 %dict_find_not_found_yet1750, %runtime_eq1763
  %dict_find_next_result1765 = select i1 %dict_find_should_store1764, i32 %dict_find_next176723652369, i32 %dict_find_next_result176523662368
  %dict_find_next1767 = or disjoint i32 %dict_find_next176723652369, 1
  %dict_find_not_found_yet1750.1 = icmp eq i32 %dict_find_next_result1765, -1
  %36 = sext i32 %dict_find_next1767 to i64
  %dict_key_value_ptr1754.1 = getelementptr inbounds double, ptr %dict_key_values_base1753, i64 %36
  %dict_key_value1755.1 = load double, ptr %dict_key_value_ptr1754.1, align 8
  %dict_key_tag_ptr1759.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1758, i64 %36
  %dict_key_tag1760.1 = load i32, ptr %dict_key_tag_ptr1759.1, align 4
  %value_tag_eq1761.1 = icmp eq i32 %dict_key_tag1760.1, %list_tag1736
  %value_eq1762.1 = fcmp oeq double %dict_key_value1755.1, %list_value1735
  %runtime_eq1763.1 = and i1 %value_eq1762.1, %value_tag_eq1761.1
  %dict_find_should_store1764.1 = and i1 %dict_find_not_found_yet1750.1, %runtime_eq1763.1
  %dict_find_next_result1765.1 = select i1 %dict_find_should_store1764.1, i32 %dict_find_next1767, i32 %dict_find_next_result1765
  %dict_find_next1767.1 = add nuw i32 %dict_find_next176723652369, 2
  %niter6.next.1 = add i32 %niter6, 2
  %niter6.ncmp.1.not = icmp eq i32 %niter6.next.1, %unroll_iter5
  br i1 %niter6.ncmp.1.not, label %dict_find_after1745.loopexit.unr-lcssa, label %dict_find_body1744

dict_find_after1745.loopexit.unr-lcssa:           ; preds = %dict_find_body1744, %dict_find_body1744.lr.ph
  %dict_find_next_result1765.lcssa.ph = phi i32 [ undef, %dict_find_body1744.lr.ph ], [ %dict_find_next_result1765.1, %dict_find_body1744 ]
  %dict_find_next176723652369.unr = phi i32 [ 0, %dict_find_body1744.lr.ph ], [ %dict_find_next1767.1, %dict_find_body1744 ]
  %dict_find_next_result176523662368.unr = phi i32 [ -1, %dict_find_body1744.lr.ph ], [ %dict_find_next_result1765.1, %dict_find_body1744 ]
  %lcmp.mod3.not = icmp eq i32 %xtraiter2, 0
  br i1 %lcmp.mod3.not, label %dict_find_after1745, label %dict_find_body1744.epil

dict_find_body1744.epil:                          ; preds = %dict_find_after1745.loopexit.unr-lcssa
  %dict_find_not_found_yet1750.epil = icmp eq i32 %dict_find_next_result176523662368.unr, -1
  %37 = sext i32 %dict_find_next176723652369.unr to i64
  %dict_key_value_ptr1754.epil = getelementptr inbounds double, ptr %dict_key_values_base1753, i64 %37
  %dict_key_value1755.epil = load double, ptr %dict_key_value_ptr1754.epil, align 8
  %dict_key_tag_ptr1759.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1758, i64 %37
  %dict_key_tag1760.epil = load i32, ptr %dict_key_tag_ptr1759.epil, align 4
  %value_tag_eq1761.epil = icmp eq i32 %dict_key_tag1760.epil, %list_tag1736
  %value_eq1762.epil = fcmp oeq double %dict_key_value1755.epil, %list_value1735
  %runtime_eq1763.epil = and i1 %value_eq1762.epil, %value_tag_eq1761.epil
  %dict_find_should_store1764.epil = and i1 %dict_find_not_found_yet1750.epil, %runtime_eq1763.epil
  %dict_find_next_result1765.epil = select i1 %dict_find_should_store1764.epil, i32 %dict_find_next176723652369.unr, i32 %dict_find_next_result176523662368.unr
  br label %dict_find_after1745

dict_find_after1745:                              ; preds = %dict_find_body1744.epil, %dict_find_after1745.loopexit.unr-lcssa, %dict_grow_after
  %dict_find_next_result17652366.lcssa = phi i32 [ -1, %dict_grow_after ], [ %dict_find_next_result1765.lcssa.ph, %dict_find_after1745.loopexit.unr-lcssa ], [ %dict_find_next_result1765.epil, %dict_find_body1744.epil ]
  %dict_not_found1769 = icmp eq i32 %dict_find_next_result17652366.lcssa, -1
  %dict_capacity_ptr_base1770 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1771 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1770, i64 %28
  %dict_capacity1772 = load i32, ptr %dict_capacity_ptr1771, align 4
  %dict_needs_growth1773.not = icmp ult i32 %dict_len1740, %dict_capacity1772
  br i1 %dict_needs_growth1773.not, label %dict_grow_after1775, label %dict_grow1774

dict_grow1774:                                    ; preds = %dict_find_after1745
  %dict_capacity_doubled1776 = shl i32 %dict_capacity1772, 1
  %dict_value_bytes1777 = shl i32 %dict_capacity1772, 4
  %dict_tag_bytes1778 = shl i32 %dict_capacity1772, 3
  %dict_key_values1787 = load ptr, ptr %dict_key_values_slot1711, align 8
  %dict_key_values1788 = tail call ptr @realloc(ptr %dict_key_values1787, i32 %dict_value_bytes1777)
  store ptr %dict_key_values1788, ptr %dict_key_values_slot1711, align 8
  %dict_key_tags1789 = load ptr, ptr %dict_key_tags_slot1715, align 8
  %dict_key_tags1790 = tail call ptr @realloc(ptr %dict_key_tags1789, i32 %dict_tag_bytes1778)
  store ptr %dict_key_tags1790, ptr %dict_key_tags_slot1715, align 8
  %dict_values1791 = load ptr, ptr %dict_values_slot1719, align 8
  %dict_values1792 = tail call ptr @realloc(ptr %dict_values1791, i32 %dict_value_bytes1777)
  store ptr %dict_values1792, ptr %dict_values_slot1719, align 8
  %dict_value_tags1793 = load ptr, ptr %dict_value_tags_slot1723, align 8
  %dict_value_tags1794 = tail call ptr @realloc(ptr %dict_value_tags1793, i32 %dict_tag_bytes1778)
  store ptr %dict_value_tags1794, ptr %dict_value_tags_slot1723, align 8
  store i32 %dict_capacity_doubled1776, ptr %dict_capacity_ptr1771, align 4
  br label %dict_grow_after1775

dict_grow_after1775:                              ; preds = %dict_grow1774, %dict_find_after1745
  %dict_store_index1795 = select i1 %dict_not_found1769, i32 %dict_len1740, i32 %dict_find_next_result17652366.lcssa
  %dict_key_values_slot_base1796 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1797 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1796, i64 %28
  %dict_key_values_base1798 = load ptr, ptr %dict_key_values_slot1797, align 8
  %38 = sext i32 %dict_store_index1795 to i64
  %dict_key_value_ptr1799 = getelementptr inbounds double, ptr %dict_key_values_base1798, i64 %38
  store double %list_value1735, ptr %dict_key_value_ptr1799, align 8
  %dict_key_tags_slot_base1800 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1801 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1800, i64 %28
  %dict_key_tags_base1802 = load ptr, ptr %dict_key_tags_slot1801, align 8
  %dict_key_tag_ptr1803 = getelementptr inbounds i32, ptr %dict_key_tags_base1802, i64 %38
  store i32 %list_tag1736, ptr %dict_key_tag_ptr1803, align 4
  %dict_values_slot_base1804 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1805 = getelementptr inbounds ptr, ptr %dict_values_slot_base1804, i64 %28
  %dict_values_base1806 = load ptr, ptr %dict_values_slot1805, align 8
  %dict_value_ptr1807 = getelementptr inbounds double, ptr %dict_values_base1806, i64 %38
  store double %fmul, ptr %dict_value_ptr1807, align 8
  %dict_value_tags_slot_base1808 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1809 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1808, i64 %28
  %dict_value_tags_base1810 = load ptr, ptr %dict_value_tags_slot1809, align 8
  %dict_value_tag_ptr1811 = getelementptr inbounds i32, ptr %dict_value_tags_base1810, i64 %38
  store i32 0, ptr %dict_value_tag_ptr1811, align 4
  %dict_len_inc1812 = zext i1 %dict_not_found1769 to i32
  %dict_next_len1813 = add i32 %dict_len1740, %dict_len_inc1812
  store i32 %dict_next_len1813, ptr %dict_length_ptr1739, align 4
  %dict_length_ptr_base1853 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1854 = getelementptr inbounds i32, ptr %dict_length_ptr_base1853, i64 %28
  %dict_len1855 = load i32, ptr %dict_length_ptr1854, align 4
  %dict_find_keep_going18622374.not = icmp eq i32 %dict_len1855, 0
  br i1 %dict_find_keep_going18622374.not, label %dict_find_after1860, label %dict_find_body1859.lr.ph

dict_find_body1859.lr.ph:                         ; preds = %dict_grow_after1775
  %dict_key_values_base1868 = load ptr, ptr %dict_key_values_slot1797, align 8
  %dict_key_tags_base1873 = load ptr, ptr %dict_key_tags_slot1801, align 8
  %xtraiter7 = and i32 %dict_len1855, 1
  %39 = icmp eq i32 %dict_len1855, 1
  br i1 %39, label %dict_find_after1860.loopexit.unr-lcssa, label %dict_find_body1859.lr.ph.new

dict_find_body1859.lr.ph.new:                     ; preds = %dict_find_body1859.lr.ph
  %unroll_iter10 = and i32 %dict_len1855, -2
  br label %dict_find_body1859

dict_find_body1859:                               ; preds = %dict_find_body1859, %dict_find_body1859.lr.ph.new
  %dict_find_next188223722376 = phi i32 [ 0, %dict_find_body1859.lr.ph.new ], [ %dict_find_next1882.1, %dict_find_body1859 ]
  %dict_find_next_result188023732375 = phi i32 [ -1, %dict_find_body1859.lr.ph.new ], [ %dict_find_next_result1880.1, %dict_find_body1859 ]
  %niter11 = phi i32 [ 0, %dict_find_body1859.lr.ph.new ], [ %niter11.next.1, %dict_find_body1859 ]
  %dict_find_not_found_yet1865 = icmp eq i32 %dict_find_next_result188023732375, -1
  %40 = sext i32 %dict_find_next188223722376 to i64
  %dict_key_value_ptr1869 = getelementptr inbounds double, ptr %dict_key_values_base1868, i64 %40
  %dict_key_value1870 = load double, ptr %dict_key_value_ptr1869, align 8
  %dict_key_tag_ptr1874 = getelementptr inbounds i32, ptr %dict_key_tags_base1873, i64 %40
  %dict_key_tag1875 = load i32, ptr %dict_key_tag_ptr1874, align 4
  %value_tag_eq1876 = icmp eq i32 %dict_key_tag1875, 4
  %value_eq1877 = fcmp oeq double %dict_key_value1870, 0.000000e+00
  %runtime_eq1878 = and i1 %value_eq1877, %value_tag_eq1876
  %dict_find_should_store1879 = and i1 %dict_find_not_found_yet1865, %runtime_eq1878
  %dict_find_next_result1880 = select i1 %dict_find_should_store1879, i32 %dict_find_next188223722376, i32 %dict_find_next_result188023732375
  %dict_find_next1882 = or disjoint i32 %dict_find_next188223722376, 1
  %dict_find_not_found_yet1865.1 = icmp eq i32 %dict_find_next_result1880, -1
  %41 = sext i32 %dict_find_next1882 to i64
  %dict_key_value_ptr1869.1 = getelementptr inbounds double, ptr %dict_key_values_base1868, i64 %41
  %dict_key_value1870.1 = load double, ptr %dict_key_value_ptr1869.1, align 8
  %dict_key_tag_ptr1874.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1873, i64 %41
  %dict_key_tag1875.1 = load i32, ptr %dict_key_tag_ptr1874.1, align 4
  %value_tag_eq1876.1 = icmp eq i32 %dict_key_tag1875.1, 4
  %value_eq1877.1 = fcmp oeq double %dict_key_value1870.1, 0.000000e+00
  %runtime_eq1878.1 = and i1 %value_eq1877.1, %value_tag_eq1876.1
  %dict_find_should_store1879.1 = and i1 %dict_find_not_found_yet1865.1, %runtime_eq1878.1
  %dict_find_next_result1880.1 = select i1 %dict_find_should_store1879.1, i32 %dict_find_next1882, i32 %dict_find_next_result1880
  %dict_find_next1882.1 = add nuw i32 %dict_find_next188223722376, 2
  %niter11.next.1 = add i32 %niter11, 2
  %niter11.ncmp.1.not = icmp eq i32 %niter11.next.1, %unroll_iter10
  br i1 %niter11.ncmp.1.not, label %dict_find_after1860.loopexit.unr-lcssa, label %dict_find_body1859

dict_find_after1860.loopexit.unr-lcssa:           ; preds = %dict_find_body1859, %dict_find_body1859.lr.ph
  %dict_find_next_result1880.lcssa.ph = phi i32 [ undef, %dict_find_body1859.lr.ph ], [ %dict_find_next_result1880.1, %dict_find_body1859 ]
  %dict_find_next188223722376.unr = phi i32 [ 0, %dict_find_body1859.lr.ph ], [ %dict_find_next1882.1, %dict_find_body1859 ]
  %dict_find_next_result188023732375.unr = phi i32 [ -1, %dict_find_body1859.lr.ph ], [ %dict_find_next_result1880.1, %dict_find_body1859 ]
  %lcmp.mod8.not = icmp eq i32 %xtraiter7, 0
  br i1 %lcmp.mod8.not, label %dict_find_after1860, label %dict_find_body1859.epil

dict_find_body1859.epil:                          ; preds = %dict_find_after1860.loopexit.unr-lcssa
  %dict_find_not_found_yet1865.epil = icmp eq i32 %dict_find_next_result188023732375.unr, -1
  %42 = sext i32 %dict_find_next188223722376.unr to i64
  %dict_key_value_ptr1869.epil = getelementptr inbounds double, ptr %dict_key_values_base1868, i64 %42
  %dict_key_value1870.epil = load double, ptr %dict_key_value_ptr1869.epil, align 8
  %dict_key_tag_ptr1874.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1873, i64 %42
  %dict_key_tag1875.epil = load i32, ptr %dict_key_tag_ptr1874.epil, align 4
  %value_tag_eq1876.epil = icmp eq i32 %dict_key_tag1875.epil, 4
  %value_eq1877.epil = fcmp oeq double %dict_key_value1870.epil, 0.000000e+00
  %runtime_eq1878.epil = and i1 %value_eq1877.epil, %value_tag_eq1876.epil
  %dict_find_should_store1879.epil = and i1 %dict_find_not_found_yet1865.epil, %runtime_eq1878.epil
  %dict_find_next_result1880.epil = select i1 %dict_find_should_store1879.epil, i32 %dict_find_next188223722376.unr, i32 %dict_find_next_result188023732375.unr
  br label %dict_find_after1860

dict_find_after1860:                              ; preds = %dict_find_body1859.epil, %dict_find_after1860.loopexit.unr-lcssa, %dict_grow_after1775
  %dict_find_next_result18802373.lcssa = phi i32 [ -1, %dict_grow_after1775 ], [ %dict_find_next_result1880.lcssa.ph, %dict_find_after1860.loopexit.unr-lcssa ], [ %dict_find_next_result1880.epil, %dict_find_body1859.epil ]
  %dict_values_base1886 = load ptr, ptr %dict_values_slot1805, align 8
  %43 = sext i32 %dict_find_next_result18802373.lcssa to i64
  %dict_value_ptr1887 = getelementptr inbounds double, ptr %dict_values_base1886, i64 %43
  %dict_value = load double, ptr %dict_value_ptr1887, align 8
  %dict_find_keep_going19292381.not = icmp eq i32 %dict_len1855, 0
  br i1 %dict_find_keep_going19292381.not, label %dict_find_after1927, label %dict_find_body1926.lr.ph

dict_find_body1926.lr.ph:                         ; preds = %dict_find_after1860
  %dict_key_values_base1935 = load ptr, ptr %dict_key_values_slot1797, align 8
  %dict_key_tags_base1940 = load ptr, ptr %dict_key_tags_slot1801, align 8
  %xtraiter12 = and i32 %dict_len1855, 1
  %44 = icmp eq i32 %dict_len1855, 1
  br i1 %44, label %dict_find_after1927.loopexit.unr-lcssa, label %dict_find_body1926.lr.ph.new

dict_find_body1926.lr.ph.new:                     ; preds = %dict_find_body1926.lr.ph
  %unroll_iter15 = and i32 %dict_len1855, -2
  br label %dict_find_body1926

dict_find_body1926:                               ; preds = %dict_find_body1926, %dict_find_body1926.lr.ph.new
  %dict_find_next194923792383 = phi i32 [ 0, %dict_find_body1926.lr.ph.new ], [ %dict_find_next1949.1, %dict_find_body1926 ]
  %dict_find_next_result194723802382 = phi i32 [ -1, %dict_find_body1926.lr.ph.new ], [ %dict_find_next_result1947.1, %dict_find_body1926 ]
  %niter16 = phi i32 [ 0, %dict_find_body1926.lr.ph.new ], [ %niter16.next.1, %dict_find_body1926 ]
  %dict_find_not_found_yet1932 = icmp eq i32 %dict_find_next_result194723802382, -1
  %45 = sext i32 %dict_find_next194923792383 to i64
  %dict_key_value_ptr1936 = getelementptr inbounds double, ptr %dict_key_values_base1935, i64 %45
  %dict_key_value1937 = load double, ptr %dict_key_value_ptr1936, align 8
  %dict_key_tag_ptr1941 = getelementptr inbounds i32, ptr %dict_key_tags_base1940, i64 %45
  %dict_key_tag1942 = load i32, ptr %dict_key_tag_ptr1941, align 4
  %value_tag_eq1943 = icmp eq i32 %dict_key_tag1942, 4
  %value_eq1944 = fcmp oeq double %dict_key_value1937, 1.000000e+00
  %runtime_eq1945 = and i1 %value_eq1944, %value_tag_eq1943
  %dict_find_should_store1946 = and i1 %dict_find_not_found_yet1932, %runtime_eq1945
  %dict_find_next_result1947 = select i1 %dict_find_should_store1946, i32 %dict_find_next194923792383, i32 %dict_find_next_result194723802382
  %dict_find_next1949 = or disjoint i32 %dict_find_next194923792383, 1
  %dict_find_not_found_yet1932.1 = icmp eq i32 %dict_find_next_result1947, -1
  %46 = sext i32 %dict_find_next1949 to i64
  %dict_key_value_ptr1936.1 = getelementptr inbounds double, ptr %dict_key_values_base1935, i64 %46
  %dict_key_value1937.1 = load double, ptr %dict_key_value_ptr1936.1, align 8
  %dict_key_tag_ptr1941.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1940, i64 %46
  %dict_key_tag1942.1 = load i32, ptr %dict_key_tag_ptr1941.1, align 4
  %value_tag_eq1943.1 = icmp eq i32 %dict_key_tag1942.1, 4
  %value_eq1944.1 = fcmp oeq double %dict_key_value1937.1, 1.000000e+00
  %runtime_eq1945.1 = and i1 %value_eq1944.1, %value_tag_eq1943.1
  %dict_find_should_store1946.1 = and i1 %dict_find_not_found_yet1932.1, %runtime_eq1945.1
  %dict_find_next_result1947.1 = select i1 %dict_find_should_store1946.1, i32 %dict_find_next1949, i32 %dict_find_next_result1947
  %dict_find_next1949.1 = add nuw i32 %dict_find_next194923792383, 2
  %niter16.next.1 = add i32 %niter16, 2
  %niter16.ncmp.1.not = icmp eq i32 %niter16.next.1, %unroll_iter15
  br i1 %niter16.ncmp.1.not, label %dict_find_after1927.loopexit.unr-lcssa, label %dict_find_body1926

dict_find_after1927.loopexit.unr-lcssa:           ; preds = %dict_find_body1926, %dict_find_body1926.lr.ph
  %dict_find_next_result1947.lcssa.ph = phi i32 [ undef, %dict_find_body1926.lr.ph ], [ %dict_find_next_result1947.1, %dict_find_body1926 ]
  %dict_find_next194923792383.unr = phi i32 [ 0, %dict_find_body1926.lr.ph ], [ %dict_find_next1949.1, %dict_find_body1926 ]
  %dict_find_next_result194723802382.unr = phi i32 [ -1, %dict_find_body1926.lr.ph ], [ %dict_find_next_result1947.1, %dict_find_body1926 ]
  %lcmp.mod13.not = icmp eq i32 %xtraiter12, 0
  br i1 %lcmp.mod13.not, label %dict_find_after1927, label %dict_find_body1926.epil

dict_find_body1926.epil:                          ; preds = %dict_find_after1927.loopexit.unr-lcssa
  %dict_find_not_found_yet1932.epil = icmp eq i32 %dict_find_next_result194723802382.unr, -1
  %47 = sext i32 %dict_find_next194923792383.unr to i64
  %dict_key_value_ptr1936.epil = getelementptr inbounds double, ptr %dict_key_values_base1935, i64 %47
  %dict_key_value1937.epil = load double, ptr %dict_key_value_ptr1936.epil, align 8
  %dict_key_tag_ptr1941.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1940, i64 %47
  %dict_key_tag1942.epil = load i32, ptr %dict_key_tag_ptr1941.epil, align 4
  %value_tag_eq1943.epil = icmp eq i32 %dict_key_tag1942.epil, 4
  %value_eq1944.epil = fcmp oeq double %dict_key_value1937.epil, 1.000000e+00
  %runtime_eq1945.epil = and i1 %value_eq1944.epil, %value_tag_eq1943.epil
  %dict_find_should_store1946.epil = and i1 %dict_find_not_found_yet1932.epil, %runtime_eq1945.epil
  %dict_find_next_result1947.epil = select i1 %dict_find_should_store1946.epil, i32 %dict_find_next194923792383.unr, i32 %dict_find_next_result194723802382.unr
  br label %dict_find_after1927

dict_find_after1927:                              ; preds = %dict_find_body1926.epil, %dict_find_after1927.loopexit.unr-lcssa, %dict_find_after1860
  %dict_find_next_result19472380.lcssa = phi i32 [ -1, %dict_find_after1860 ], [ %dict_find_next_result1947.lcssa.ph, %dict_find_after1927.loopexit.unr-lcssa ], [ %dict_find_next_result1947.epil, %dict_find_body1926.epil ]
  %48 = sext i32 %dict_find_next_result19472380.lcssa to i64
  %dict_value_ptr1954 = getelementptr inbounds double, ptr %dict_values_base1886, i64 %48
  %dict_value1959 = load double, ptr %dict_value_ptr1954, align 8
  %fadd1977 = fadd double %dict_value, %dict_value1959
  %fadd1994 = fadd double %d_sum_ptr.02390, %fadd1977
  %iter_end1480 = load double, ptr %iter292_end, align 8
  %iter_has_next1481 = fcmp olt double %iter_next1482, %iter_end1480
  br i1 %iter_has_next1481, label %for292_yield, label %b344
}

define noundef i32 @main() local_unnamed_addr {
entry:
  tail call fastcc void @py_main()
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
