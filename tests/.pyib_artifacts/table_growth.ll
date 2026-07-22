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

b68:                                              ; preds = %list_grow_after449
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.66, double %fadd576)
  %list_id661 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id662 = add i32 %list_id661, 1
  store i32 %next_list_id662, ptr @pyib_next_list_id, align 4
  %list_table_capacity663 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth664.not = icmp ult i32 %list_id661, %list_table_capacity663
  br i1 %list_table_needs_growth664.not, label %list_table_grow_after666, label %list_table_grow665

b106:                                             ; preds = %list_grow_after873
  %putchar = tail call i32 @putchar(i32 91)
  %list_length_ptr_base949 = load ptr, ptr @pyib_list_lengths, align 8
  %0 = sext i32 %list_id798 to i64
  %list_length_ptr950 = getelementptr inbounds i32, ptr %list_length_ptr_base949, i64 %0
  %list_len951 = load i32, ptr %list_length_ptr950, align 4
  %print_list_keep_going9572384.not = icmp eq i32 %list_len951, 0
  br i1 %print_list_keep_going9572384.not, label %print_list_after955, label %print_list_value961.peel

print_list_value961.peel:                         ; preds = %b106
  %list_value_base_slot_base964.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot965.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base964.peel, i64 %0
  %list_value_base966.peel = load ptr, ptr %list_value_base_slot965.peel, align 8
  %list_value972.peel = load double, ptr %list_value_base966.peel, align 8
  %print_inline_number_call974.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.13, double %list_value972.peel)
  %print_list_keep_going957.peel.not = icmp eq i32 %list_len951, 1
  br i1 %print_list_keep_going957.peel.not, label %print_list_after955, label %print_list_body954

b152:                                             ; preds = %list_copy_after
  %print_number_call1446 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.66, double %fadd1287)
  %iter172_end = alloca double, align 8
  %iter172_step = alloca double, align 8
  store double 6.000000e+02, ptr %iter172_end, align 8
  store double 1.000000e+00, ptr %iter172_step, align 8
  br label %for172_yield

b212:                                             ; preds = %dict_find_after1949
  %print_number_call2175 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.66, double %fadd2016)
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
  %list_extend_keep_going2370.not = icmp eq i32 %list_len167, 0
  br i1 %list_extend_keep_going2370.not, label %for20_yield.lr.ph, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after129
  %7 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after187
  %storemerge2371 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after187 ]
  %list_value_base_slot_base169 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot170 = getelementptr inbounds ptr, ptr %list_value_base_slot_base169, i64 %2
  %list_value_base171 = load ptr, ptr %list_value_base_slot170, align 8
  %8 = sext i32 %storemerge2371 to i64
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

for20_yield.lr.ph:                                ; preds = %list_grow_after187, %list_grow_after129
  %9 = sext i32 %list_id to i64
  br label %for20_yield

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
  %list_extend_next = add nuw i32 %storemerge2371, 1
  %list_extend_keep_going = icmp ult i32 %list_extend_next, %list_len167
  br i1 %list_extend_keep_going, label %list_extend_body, label %for20_yield.lr.ph

for20_yield:                                      ; preds = %for20_yield.lr.ph, %list_grow_after449
  %total_ptr.02377 = phi double [ 0.000000e+00, %for20_yield.lr.ph ], [ %fadd576, %list_grow_after449 ]
  %iter_next23742376.int = phi i32 [ 0, %for20_yield.lr.ph ], [ %iter_next.int, %list_grow_after449 ]
  %indvar.conv = uitofp nneg i32 %iter_next23742376.int to double
  %iter_next.int = add nuw nsw i32 %iter_next23742376.int, 1
  %list_length_ptr_base317 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr318 = getelementptr inbounds i32, ptr %list_length_ptr_base317, i64 %9
  %list_len319 = load i32, ptr %list_length_ptr318, align 4
  %list_id320 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id321 = add i32 %list_id320, 1
  store i32 %next_list_id321, ptr @pyib_next_list_id, align 4
  %list_table_capacity322 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth323.not = icmp ult i32 %list_id320, %list_table_capacity322
  br i1 %list_table_needs_growth323.not, label %list_table_grow_after325, label %list_table_grow324

list_table_grow324:                               ; preds = %for20_yield
  %list_table_is_empty326 = icmp eq i32 %list_table_capacity322, 0
  %list_table_doubled327 = shl i32 %list_table_capacity322, 1
  %list_table_new_capacity328 = select i1 %list_table_is_empty326, i32 256, i32 %list_table_doubled327
  %list_table_ptr_bytes329 = shl i32 %list_table_new_capacity328, 3
  %list_table_i32_bytes330 = shl i32 %list_table_new_capacity328, 2
  %list_table_old331 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new332 = tail call ptr @realloc(ptr %list_table_old331, i32 %list_table_ptr_bytes329)
  store ptr %list_table_new332, ptr @pyib_list_value_ptrs, align 8
  %list_table_old333 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new334 = tail call ptr @realloc(ptr %list_table_old333, i32 %list_table_ptr_bytes329)
  store ptr %list_table_new334, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old335 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new336 = tail call ptr @realloc(ptr %list_table_old335, i32 %list_table_i32_bytes330)
  store ptr %list_table_new336, ptr @pyib_list_lengths, align 8
  %list_table_old337 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new338 = tail call ptr @realloc(ptr %list_table_old337, i32 %list_table_i32_bytes330)
  store ptr %list_table_new338, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity328, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after325

list_table_grow_after325:                         ; preds = %list_table_grow324, %for20_yield
  %list_length_ptr_base339 = load ptr, ptr @pyib_list_lengths, align 8
  %11 = sext i32 %list_id320 to i64
  %list_length_ptr340 = getelementptr inbounds i32, ptr %list_length_ptr_base339, i64 %11
  store i32 0, ptr %list_length_ptr340, align 4
  %list_capacity_ptr_base341 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr342 = getelementptr inbounds i32, ptr %list_capacity_ptr_base341, i64 %11
  store i32 8, ptr %list_capacity_ptr342, align 4
  %list_values_alloc343 = tail call ptr @malloc(i32 64)
  %list_tags_alloc344 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base345 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot346 = getelementptr inbounds ptr, ptr %list_value_base_slot_base345, i64 %11
  %list_tag_base_slot_base347 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot348 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base347, i64 %11
  store ptr %list_values_alloc343, ptr %list_value_base_slot346, align 8
  store ptr %list_tags_alloc344, ptr %list_tag_base_slot348, align 8
  %slice_in_range_pos2372 = icmp sgt i32 %list_len319, 1
  br i1 %slice_in_range_pos2372, label %slice_loop_body, label %slice_loop_after

slice_loop_body:                                  ; preds = %list_table_grow_after325, %list_grow_after370
  %storemerge23642373 = phi i32 [ %slice_next, %list_grow_after370 ], [ 1, %list_table_grow_after325 ]
  %list_value_base_slot_base350 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot351 = getelementptr inbounds ptr, ptr %list_value_base_slot_base350, i64 %9
  %list_value_base352 = load ptr, ptr %list_value_base_slot351, align 8
  %12 = zext nneg i32 %storemerge23642373 to i64
  %list_value_ptr353 = getelementptr inbounds nuw double, ptr %list_value_base352, i64 %12
  %list_tag_base_slot_base354 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot355 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base354, i64 %9
  %list_tag_base356 = load ptr, ptr %list_tag_base_slot355, align 8
  %list_tag_ptr357 = getelementptr inbounds nuw i32, ptr %list_tag_base356, i64 %12
  %list_value358 = load double, ptr %list_value_ptr353, align 8
  %list_tag359 = load i32, ptr %list_tag_ptr357, align 4
  %list_length_ptr_base361 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr362 = getelementptr inbounds i32, ptr %list_length_ptr_base361, i64 %11
  %list_len363 = load i32, ptr %list_length_ptr362, align 4
  %list_capacity_ptr_base365 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr366 = getelementptr inbounds i32, ptr %list_capacity_ptr_base365, i64 %11
  %list_capacity367 = load i32, ptr %list_capacity_ptr366, align 4
  %list_needs_growth368.not = icmp ult i32 %list_len363, %list_capacity367
  br i1 %list_needs_growth368.not, label %list_grow_after370, label %list_grow369

slice_loop_after:                                 ; preds = %list_grow_after370, %list_table_grow_after325
  %list_length_ptr_base440 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr441 = getelementptr inbounds i32, ptr %list_length_ptr_base440, i64 %11
  %list_len442 = load i32, ptr %list_length_ptr441, align 4
  %list_capacity_ptr_base444 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr445 = getelementptr inbounds i32, ptr %list_capacity_ptr_base444, i64 %11
  %list_capacity446 = load i32, ptr %list_capacity_ptr445, align 4
  %list_needs_growth447.not = icmp ult i32 %list_len442, %list_capacity446
  br i1 %list_needs_growth447.not, label %list_grow_after449, label %list_grow448

list_grow369:                                     ; preds = %slice_loop_body
  %list_capacity_doubled371 = shl i32 %list_capacity367, 1
  %list_required_capacity372 = add i32 %list_len363, 1
  %list_new_capacity374 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled371, i32 %list_required_capacity372)
  %list_value_bytes375 = shl i32 %list_new_capacity374, 3
  %list_tag_bytes376 = shl i32 %list_new_capacity374, 2
  %list_value_base_slot378 = getelementptr inbounds ptr, ptr %list_value_base_slot_base350, i64 %11
  %list_tag_base_slot380 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base354, i64 %11
  %old_list_values381 = load ptr, ptr %list_value_base_slot378, align 8
  %old_list_tags382 = load ptr, ptr %list_tag_base_slot380, align 8
  %new_list_values383 = tail call ptr @realloc(ptr %old_list_values381, i32 %list_value_bytes375)
  %new_list_tags384 = tail call ptr @realloc(ptr %old_list_tags382, i32 %list_tag_bytes376)
  store ptr %new_list_values383, ptr %list_value_base_slot378, align 8
  store ptr %new_list_tags384, ptr %list_tag_base_slot380, align 8
  store i32 %list_new_capacity374, ptr %list_capacity_ptr366, align 4
  br label %list_grow_after370

list_grow_after370:                               ; preds = %list_grow369, %slice_loop_body
  %list_value_base_slot_base386 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot387 = getelementptr inbounds ptr, ptr %list_value_base_slot_base386, i64 %11
  %list_value_base388 = load ptr, ptr %list_value_base_slot387, align 8
  %13 = sext i32 %list_len363 to i64
  %list_value_ptr389 = getelementptr inbounds double, ptr %list_value_base388, i64 %13
  %list_tag_base_slot_base390 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot391 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base390, i64 %11
  %list_tag_base392 = load ptr, ptr %list_tag_base_slot391, align 8
  %list_tag_ptr393 = getelementptr inbounds i32, ptr %list_tag_base392, i64 %13
  store double %list_value358, ptr %list_value_ptr389, align 8
  store i32 %list_tag359, ptr %list_tag_ptr393, align 4
  %list_len_inc394 = add i32 %list_len363, 1
  store i32 %list_len_inc394, ptr %list_length_ptr362, align 4
  %slice_next = add nuw nsw i32 %storemerge23642373, 1
  %slice_in_range_pos = icmp slt i32 %slice_next, %list_len319
  br i1 %slice_in_range_pos, label %slice_loop_body, label %slice_loop_after

list_grow448:                                     ; preds = %slice_loop_after
  %list_capacity_doubled450 = shl i32 %list_capacity446, 1
  %list_required_capacity451 = add i32 %list_len442, 1
  %list_new_capacity453 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled450, i32 %list_required_capacity451)
  %list_value_bytes454 = shl i32 %list_new_capacity453, 3
  %list_tag_bytes455 = shl i32 %list_new_capacity453, 2
  %list_value_base_slot_base456 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot457 = getelementptr inbounds ptr, ptr %list_value_base_slot_base456, i64 %11
  %list_tag_base_slot_base458 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot459 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base458, i64 %11
  %old_list_values460 = load ptr, ptr %list_value_base_slot457, align 8
  %old_list_tags461 = load ptr, ptr %list_tag_base_slot459, align 8
  %new_list_values462 = tail call ptr @realloc(ptr %old_list_values460, i32 %list_value_bytes454)
  %new_list_tags463 = tail call ptr @realloc(ptr %old_list_tags461, i32 %list_tag_bytes455)
  store ptr %new_list_values462, ptr %list_value_base_slot457, align 8
  store ptr %new_list_tags463, ptr %list_tag_base_slot459, align 8
  store i32 %list_new_capacity453, ptr %list_capacity_ptr445, align 4
  br label %list_grow_after449

list_grow_after449:                               ; preds = %list_grow448, %slice_loop_after
  %list_value_base_slot_base465 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot466 = getelementptr inbounds ptr, ptr %list_value_base_slot_base465, i64 %11
  %list_value_base467 = load ptr, ptr %list_value_base_slot466, align 8
  %14 = sext i32 %list_len442 to i64
  %list_value_ptr468 = getelementptr inbounds double, ptr %list_value_base467, i64 %14
  %list_tag_base_slot_base469 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot470 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base469, i64 %11
  %list_tag_base471 = load ptr, ptr %list_tag_base_slot470, align 8
  %list_tag_ptr472 = getelementptr inbounds i32, ptr %list_tag_base471, i64 %14
  store double %indvar.conv, ptr %list_value_ptr468, align 8
  store i32 0, ptr %list_tag_ptr472, align 4
  %list_len_inc473 = add i32 %list_len442, 1
  store i32 %list_len_inc473, ptr %list_length_ptr441, align 4
  %list_value_base515 = load ptr, ptr %list_value_base_slot466, align 8
  %list_value521 = load double, ptr %list_value_base515, align 8
  %list_length_ptr_base540 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr541 = getelementptr inbounds i32, ptr %list_length_ptr_base540, i64 %11
  %list_len542 = load i32, ptr %list_length_ptr541, align 4
  %len_f64543 = uitofp i32 %list_len542 to double
  %fadd = fadd double %list_value521, %len_f64543
  %fadd576 = fadd double %total_ptr.02377, %fadd
  %iter_has_next_pos = icmp samesign ult i32 %iter_next23742376.int, 999
  br i1 %iter_has_next_pos, label %for20_yield, label %b68

list_table_grow665:                               ; preds = %b68
  %list_table_is_empty667 = icmp eq i32 %list_table_capacity663, 0
  %list_table_doubled668 = shl i32 %list_table_capacity663, 1
  %list_table_new_capacity669 = select i1 %list_table_is_empty667, i32 256, i32 %list_table_doubled668
  %list_table_ptr_bytes670 = shl i32 %list_table_new_capacity669, 3
  %list_table_i32_bytes671 = shl i32 %list_table_new_capacity669, 2
  %list_table_old672 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new673 = tail call ptr @realloc(ptr %list_table_old672, i32 %list_table_ptr_bytes670)
  store ptr %list_table_new673, ptr @pyib_list_value_ptrs, align 8
  %list_table_old674 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new675 = tail call ptr @realloc(ptr %list_table_old674, i32 %list_table_ptr_bytes670)
  store ptr %list_table_new675, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old676 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new677 = tail call ptr @realloc(ptr %list_table_old676, i32 %list_table_i32_bytes671)
  store ptr %list_table_new677, ptr @pyib_list_lengths, align 8
  %list_table_old678 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new679 = tail call ptr @realloc(ptr %list_table_old678, i32 %list_table_i32_bytes671)
  store ptr %list_table_new679, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity669, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after666

list_table_grow_after666:                         ; preds = %list_table_grow665, %b68
  %list_length_ptr_base680 = load ptr, ptr @pyib_list_lengths, align 8
  %15 = sext i32 %list_id661 to i64
  %list_length_ptr681 = getelementptr inbounds i32, ptr %list_length_ptr_base680, i64 %15
  store i32 0, ptr %list_length_ptr681, align 4
  %list_capacity_ptr_base682 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr683 = getelementptr inbounds i32, ptr %list_capacity_ptr_base682, i64 %15
  store i32 8, ptr %list_capacity_ptr683, align 4
  %list_values_alloc684 = tail call ptr @malloc(i32 64)
  %list_tags_alloc685 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base686 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot687 = getelementptr inbounds ptr, ptr %list_value_base_slot_base686, i64 %15
  %list_tag_base_slot_base688 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot689 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base688, i64 %15
  store ptr %list_values_alloc684, ptr %list_value_base_slot687, align 8
  store ptr %list_tags_alloc685, ptr %list_tag_base_slot689, align 8
  br label %for88_yield

for88_yield:                                      ; preds = %list_table_grow_after666, %list_grow_after873
  %iter_next73823792381 = phi double [ %iter_next738, %list_grow_after873 ], [ 0.000000e+00, %list_table_grow_after666 ]
  %iter_next738 = fadd double %iter_next73823792381, 1.000000e+00
  %list_id798 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id799 = add i32 %list_id798, 1
  store i32 %next_list_id799, ptr @pyib_next_list_id, align 4
  %list_table_capacity800 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth801.not = icmp ult i32 %list_id798, %list_table_capacity800
  br i1 %list_table_needs_growth801.not, label %list_table_grow_after803, label %list_table_grow802

list_table_grow802:                               ; preds = %for88_yield
  %list_table_is_empty804 = icmp eq i32 %list_table_capacity800, 0
  %list_table_doubled805 = shl i32 %list_table_capacity800, 1
  %list_table_new_capacity806 = select i1 %list_table_is_empty804, i32 256, i32 %list_table_doubled805
  %list_table_ptr_bytes807 = shl i32 %list_table_new_capacity806, 3
  %list_table_i32_bytes808 = shl i32 %list_table_new_capacity806, 2
  %list_table_old809 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new810 = tail call ptr @realloc(ptr %list_table_old809, i32 %list_table_ptr_bytes807)
  store ptr %list_table_new810, ptr @pyib_list_value_ptrs, align 8
  %list_table_old811 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new812 = tail call ptr @realloc(ptr %list_table_old811, i32 %list_table_ptr_bytes807)
  store ptr %list_table_new812, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old813 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new814 = tail call ptr @realloc(ptr %list_table_old813, i32 %list_table_i32_bytes808)
  store ptr %list_table_new814, ptr @pyib_list_lengths, align 8
  %list_table_old815 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new816 = tail call ptr @realloc(ptr %list_table_old815, i32 %list_table_i32_bytes808)
  store ptr %list_table_new816, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity806, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after803

list_table_grow_after803:                         ; preds = %list_table_grow802, %for88_yield
  %list_length_ptr_base817 = load ptr, ptr @pyib_list_lengths, align 8
  %16 = sext i32 %list_id798 to i64
  %list_length_ptr818 = getelementptr inbounds i32, ptr %list_length_ptr_base817, i64 %16
  store i32 0, ptr %list_length_ptr818, align 4
  %list_capacity_ptr_base819 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr820 = getelementptr inbounds i32, ptr %list_capacity_ptr_base819, i64 %16
  store i32 8, ptr %list_capacity_ptr820, align 4
  %list_values_alloc821 = tail call ptr @malloc(i32 64)
  %list_tags_alloc822 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base823 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot824 = getelementptr inbounds ptr, ptr %list_value_base_slot_base823, i64 %16
  %list_tag_base_slot_base825 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot826 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base825, i64 %16
  store ptr %list_values_alloc821, ptr %list_value_base_slot824, align 8
  store ptr %list_tags_alloc822, ptr %list_tag_base_slot826, align 8
  %list_length_ptr_base829 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr830 = getelementptr inbounds i32, ptr %list_length_ptr_base829, i64 %16
  %list_len831 = load i32, ptr %list_length_ptr830, align 4
  %list_capacity_ptr_base833 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr834 = getelementptr inbounds i32, ptr %list_capacity_ptr_base833, i64 %16
  %list_capacity835 = load i32, ptr %list_capacity_ptr834, align 4
  %list_needs_growth836.not = icmp ult i32 %list_len831, %list_capacity835
  br i1 %list_needs_growth836.not, label %list_grow_after838, label %list_grow837

list_grow837:                                     ; preds = %list_table_grow_after803
  %list_capacity_doubled839 = shl i32 %list_capacity835, 1
  %list_required_capacity840 = add i32 %list_len831, 1
  %list_new_capacity842 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled839, i32 %list_required_capacity840)
  %list_value_bytes843 = shl i32 %list_new_capacity842, 3
  %list_tag_bytes844 = shl i32 %list_new_capacity842, 2
  %old_list_values849 = load ptr, ptr %list_value_base_slot824, align 8
  %new_list_values851 = tail call ptr @realloc(ptr %old_list_values849, i32 %list_value_bytes843)
  %new_list_tags852 = tail call ptr @realloc(ptr %list_tags_alloc822, i32 %list_tag_bytes844)
  store ptr %new_list_values851, ptr %list_value_base_slot824, align 8
  store ptr %new_list_tags852, ptr %list_tag_base_slot826, align 8
  store i32 %list_new_capacity842, ptr %list_capacity_ptr834, align 4
  br label %list_grow_after838

list_grow_after838:                               ; preds = %list_grow837, %list_table_grow_after803
  %list_value_base_slot_base854 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot855 = getelementptr inbounds ptr, ptr %list_value_base_slot_base854, i64 %16
  %list_value_base856 = load ptr, ptr %list_value_base_slot855, align 8
  %17 = sext i32 %list_len831 to i64
  %list_value_ptr857 = getelementptr inbounds double, ptr %list_value_base856, i64 %17
  %list_tag_base_slot_base858 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot859 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base858, i64 %16
  %list_tag_base860 = load ptr, ptr %list_tag_base_slot859, align 8
  %list_tag_ptr861 = getelementptr inbounds i32, ptr %list_tag_base860, i64 %17
  store double %iter_next73823792381, ptr %list_value_ptr857, align 8
  store i32 0, ptr %list_tag_ptr861, align 4
  %list_len_inc862 = add i32 %list_len831, 1
  store i32 %list_len_inc862, ptr %list_length_ptr830, align 4
  %list_length_ptr_base864 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr865 = getelementptr inbounds i32, ptr %list_length_ptr_base864, i64 %16
  %list_len866 = load i32, ptr %list_length_ptr865, align 4
  %list_capacity_ptr_base868 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr869 = getelementptr inbounds i32, ptr %list_capacity_ptr_base868, i64 %16
  %list_capacity870 = load i32, ptr %list_capacity_ptr869, align 4
  %list_needs_growth871.not = icmp ult i32 %list_len866, %list_capacity870
  br i1 %list_needs_growth871.not, label %list_grow_after873, label %list_grow872

list_grow872:                                     ; preds = %list_grow_after838
  %list_capacity_doubled874 = shl i32 %list_capacity870, 1
  %list_required_capacity875 = add i32 %list_len866, 1
  %list_new_capacity877 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled874, i32 %list_required_capacity875)
  %list_value_bytes878 = shl i32 %list_new_capacity877, 3
  %list_tag_bytes879 = shl i32 %list_new_capacity877, 2
  %old_list_values884 = load ptr, ptr %list_value_base_slot855, align 8
  %old_list_tags885 = load ptr, ptr %list_tag_base_slot859, align 8
  %new_list_values886 = tail call ptr @realloc(ptr %old_list_values884, i32 %list_value_bytes878)
  %new_list_tags887 = tail call ptr @realloc(ptr %old_list_tags885, i32 %list_tag_bytes879)
  store ptr %new_list_values886, ptr %list_value_base_slot855, align 8
  store ptr %new_list_tags887, ptr %list_tag_base_slot859, align 8
  store i32 %list_new_capacity877, ptr %list_capacity_ptr869, align 4
  br label %list_grow_after873

list_grow_after873:                               ; preds = %list_grow872, %list_grow_after838
  %list_value_base_slot_base889 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot890 = getelementptr inbounds ptr, ptr %list_value_base_slot_base889, i64 %16
  %list_value_base891 = load ptr, ptr %list_value_base_slot890, align 8
  %18 = sext i32 %list_len866 to i64
  %list_value_ptr892 = getelementptr inbounds double, ptr %list_value_base891, i64 %18
  %list_tag_base_slot_base893 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot894 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base893, i64 %16
  %list_tag_base895 = load ptr, ptr %list_tag_base_slot894, align 8
  %list_tag_ptr896 = getelementptr inbounds i32, ptr %list_tag_base895, i64 %18
  store double %iter_next738, ptr %list_value_ptr892, align 8
  store i32 0, ptr %list_tag_ptr896, align 4
  %list_len_inc897 = add i32 %list_len866, 1
  store i32 %list_len_inc897, ptr %list_length_ptr865, align 4
  %iter_has_next_pos735 = fcmp olt double %iter_next738, 3.000000e+02
  br i1 %iter_has_next_pos735, label %for88_yield, label %b106

print_list_body954:                               ; preds = %print_list_value961.peel, %print_list_body954
  %storemerge23622385 = phi i32 [ %print_list_next976, %print_list_body954 ], [ 1, %print_list_value961.peel ]
  %print_list_comma_call962 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.12)
  %list_value_base_slot_base964 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot965 = getelementptr inbounds ptr, ptr %list_value_base_slot_base964, i64 %0
  %list_value_base966 = load ptr, ptr %list_value_base_slot965, align 8
  %19 = sext i32 %storemerge23622385 to i64
  %list_value_ptr967 = getelementptr inbounds double, ptr %list_value_base966, i64 %19
  %list_value972 = load double, ptr %list_value_ptr967, align 8
  %print_inline_number_call974 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.13, double %list_value972)
  %print_list_next976 = add nuw i32 %storemerge23622385, 1
  %print_list_keep_going957 = icmp ult i32 %print_list_next976, %list_len951
  br i1 %print_list_keep_going957, label %print_list_body954, label %print_list_after955, !llvm.loop !0

print_list_after955:                              ; preds = %print_list_body954, %print_list_value961.peel, %b106
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) @str)
  %20 = sext i32 %list_id to i64
  br label %for126_yield

for126_yield:                                     ; preds = %print_list_after955, %list_copy_after
  %copies_ptr.02391 = phi double [ 0.000000e+00, %print_list_after955 ], [ %fadd1287, %list_copy_after ]
  %iter_next111423882390.int = phi i32 [ 0, %print_list_after955 ], [ %iter_next1114.int, %list_copy_after ]
  %iter_next1114.int = add nuw nsw i32 %iter_next111423882390.int, 1
  %list_id1141 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1142 = add i32 %list_id1141, 1
  store i32 %next_list_id1142, ptr @pyib_next_list_id, align 4
  %list_table_capacity1143 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1144.not = icmp ult i32 %list_id1141, %list_table_capacity1143
  br i1 %list_table_needs_growth1144.not, label %list_table_grow_after1146, label %list_table_grow1145

list_table_grow1145:                              ; preds = %for126_yield
  %list_table_is_empty1147 = icmp eq i32 %list_table_capacity1143, 0
  %list_table_doubled1148 = shl i32 %list_table_capacity1143, 1
  %list_table_new_capacity1149 = select i1 %list_table_is_empty1147, i32 256, i32 %list_table_doubled1148
  %list_table_ptr_bytes1150 = shl i32 %list_table_new_capacity1149, 3
  %list_table_i32_bytes1151 = shl i32 %list_table_new_capacity1149, 2
  %list_table_old1152 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1153 = tail call ptr @realloc(ptr %list_table_old1152, i32 %list_table_ptr_bytes1150)
  store ptr %list_table_new1153, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1154 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1155 = tail call ptr @realloc(ptr %list_table_old1154, i32 %list_table_ptr_bytes1150)
  store ptr %list_table_new1155, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1156 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1157 = tail call ptr @realloc(ptr %list_table_old1156, i32 %list_table_i32_bytes1151)
  store ptr %list_table_new1157, ptr @pyib_list_lengths, align 8
  %list_table_old1158 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1159 = tail call ptr @realloc(ptr %list_table_old1158, i32 %list_table_i32_bytes1151)
  store ptr %list_table_new1159, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1149, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1146

list_table_grow_after1146:                        ; preds = %list_table_grow1145, %for126_yield
  %list_length_ptr_base1160 = load ptr, ptr @pyib_list_lengths, align 8
  %21 = sext i32 %list_id1141 to i64
  %list_length_ptr1161 = getelementptr inbounds i32, ptr %list_length_ptr_base1160, i64 %21
  store i32 0, ptr %list_length_ptr1161, align 4
  %list_capacity_ptr_base1162 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1163 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1162, i64 %21
  store i32 8, ptr %list_capacity_ptr1163, align 4
  %list_values_alloc1164 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1165 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1166 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1167 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1166, i64 %21
  %list_tag_base_slot_base1168 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1169 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1168, i64 %21
  store ptr %list_values_alloc1164, ptr %list_value_base_slot1167, align 8
  store ptr %list_tags_alloc1165, ptr %list_tag_base_slot1169, align 8
  %list_length_ptr_base1171 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1172 = getelementptr inbounds i32, ptr %list_length_ptr_base1171, i64 %20
  %list_len1173 = load i32, ptr %list_length_ptr1172, align 4
  %list_copy_keep_going2386.not = icmp eq i32 %list_len1173, 0
  br i1 %list_copy_keep_going2386.not, label %list_copy_after, label %list_copy_body

list_copy_body:                                   ; preds = %list_table_grow_after1146, %list_grow_after1196
  %storemerge23632387 = phi i32 [ %list_copy_next, %list_grow_after1196 ], [ 0, %list_table_grow_after1146 ]
  %list_value_base_slot_base1176 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1177 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1176, i64 %20
  %list_value_base1178 = load ptr, ptr %list_value_base_slot1177, align 8
  %22 = sext i32 %storemerge23632387 to i64
  %list_value_ptr1179 = getelementptr inbounds double, ptr %list_value_base1178, i64 %22
  %list_tag_base_slot_base1180 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1181 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1180, i64 %20
  %list_tag_base1182 = load ptr, ptr %list_tag_base_slot1181, align 8
  %list_tag_ptr1183 = getelementptr inbounds i32, ptr %list_tag_base1182, i64 %22
  %list_value1184 = load double, ptr %list_value_ptr1179, align 8
  %list_tag1185 = load i32, ptr %list_tag_ptr1183, align 4
  %list_length_ptr_base1187 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1188 = getelementptr inbounds i32, ptr %list_length_ptr_base1187, i64 %21
  %list_len1189 = load i32, ptr %list_length_ptr1188, align 4
  %list_capacity_ptr_base1191 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1192 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1191, i64 %21
  %list_capacity1193 = load i32, ptr %list_capacity_ptr1192, align 4
  %list_needs_growth1194.not = icmp ult i32 %list_len1189, %list_capacity1193
  br i1 %list_needs_growth1194.not, label %list_grow_after1196, label %list_grow1195

list_copy_after:                                  ; preds = %list_grow_after1196, %list_table_grow_after1146
  %list_value_base_slot_base1261 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %23 = sext i32 %list_id1141 to i64
  %list_value_base_slot1262 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1261, i64 %23
  %list_value_base1263 = load ptr, ptr %list_value_base_slot1262, align 8
  %list_value_ptr1264 = getelementptr inbounds nuw i8, ptr %list_value_base1263, i64 24
  %list_value1269 = load double, ptr %list_value_ptr1264, align 8
  %fadd1287 = fadd double %copies_ptr.02391, %list_value1269
  %iter_has_next_pos1111 = icmp samesign ult i32 %iter_next111423882390.int, 499
  br i1 %iter_has_next_pos1111, label %for126_yield, label %b152

list_grow1195:                                    ; preds = %list_copy_body
  %list_capacity_doubled1197 = shl i32 %list_capacity1193, 1
  %list_required_capacity1198 = add i32 %list_len1189, 1
  %list_new_capacity1200 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1197, i32 %list_required_capacity1198)
  %list_value_bytes1201 = shl i32 %list_new_capacity1200, 3
  %list_tag_bytes1202 = shl i32 %list_new_capacity1200, 2
  %list_value_base_slot1204 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1176, i64 %21
  %list_tag_base_slot1206 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1180, i64 %21
  %old_list_values1207 = load ptr, ptr %list_value_base_slot1204, align 8
  %old_list_tags1208 = load ptr, ptr %list_tag_base_slot1206, align 8
  %new_list_values1209 = tail call ptr @realloc(ptr %old_list_values1207, i32 %list_value_bytes1201)
  %new_list_tags1210 = tail call ptr @realloc(ptr %old_list_tags1208, i32 %list_tag_bytes1202)
  store ptr %new_list_values1209, ptr %list_value_base_slot1204, align 8
  store ptr %new_list_tags1210, ptr %list_tag_base_slot1206, align 8
  store i32 %list_new_capacity1200, ptr %list_capacity_ptr1192, align 4
  br label %list_grow_after1196

list_grow_after1196:                              ; preds = %list_grow1195, %list_copy_body
  %list_value_base_slot_base1212 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1213 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1212, i64 %21
  %list_value_base1214 = load ptr, ptr %list_value_base_slot1213, align 8
  %24 = sext i32 %list_len1189 to i64
  %list_value_ptr1215 = getelementptr inbounds double, ptr %list_value_base1214, i64 %24
  %list_tag_base_slot_base1216 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1217 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1216, i64 %21
  %list_tag_base1218 = load ptr, ptr %list_tag_base_slot1217, align 8
  %list_tag_ptr1219 = getelementptr inbounds i32, ptr %list_tag_base1218, i64 %24
  store double %list_value1184, ptr %list_value_ptr1215, align 8
  store i32 %list_tag1185, ptr %list_tag_ptr1219, align 4
  %list_len_inc1220 = add i32 %list_len1189, 1
  store i32 %list_len_inc1220, ptr %list_length_ptr1188, align 4
  %list_copy_next = add nuw i32 %storemerge23632387, 1
  %list_copy_keep_going = icmp ult i32 %list_copy_next, %list_len1173
  br i1 %list_copy_keep_going, label %list_copy_body, label %list_copy_after

for172_yield:                                     ; preds = %b152, %dict_find_after1949
  %iter_step14992431 = phi double [ %iter_step1499, %dict_find_after1949 ], [ 1.000000e+00, %b152 ]
  %d_sum_ptr.02430 = phi double [ %fadd2016, %dict_find_after1949 ], [ 0.000000e+00, %b152 ]
  %iter_next150424222429 = phi double [ %iter_next1504, %dict_find_after1949 ], [ 0.000000e+00, %b152 ]
  %iter_next1504 = fadd double %iter_next150424222429, %iter_step14992431
  %fmul = fmul double %iter_next150424222429, 2.000000e+00
  %list_id1551 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1552 = add i32 %list_id1551, 1
  store i32 %next_list_id1552, ptr @pyib_next_list_id, align 4
  %list_table_capacity1553 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1554.not = icmp ult i32 %list_id1551, %list_table_capacity1553
  br i1 %list_table_needs_growth1554.not, label %list_table_grow_after1556, label %list_table_grow1555

list_table_grow1555:                              ; preds = %for172_yield
  %list_table_is_empty1557 = icmp eq i32 %list_table_capacity1553, 0
  %list_table_doubled1558 = shl i32 %list_table_capacity1553, 1
  %list_table_new_capacity1559 = select i1 %list_table_is_empty1557, i32 256, i32 %list_table_doubled1558
  %list_table_ptr_bytes1560 = shl i32 %list_table_new_capacity1559, 3
  %list_table_i32_bytes1561 = shl i32 %list_table_new_capacity1559, 2
  %list_table_old1562 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1563 = tail call ptr @realloc(ptr %list_table_old1562, i32 %list_table_ptr_bytes1560)
  store ptr %list_table_new1563, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1564 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1565 = tail call ptr @realloc(ptr %list_table_old1564, i32 %list_table_ptr_bytes1560)
  store ptr %list_table_new1565, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1566 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1567 = tail call ptr @realloc(ptr %list_table_old1566, i32 %list_table_i32_bytes1561)
  store ptr %list_table_new1567, ptr @pyib_list_lengths, align 8
  %list_table_old1568 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1569 = tail call ptr @realloc(ptr %list_table_old1568, i32 %list_table_i32_bytes1561)
  store ptr %list_table_new1569, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1559, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1556

list_table_grow_after1556:                        ; preds = %list_table_grow1555, %for172_yield
  %list_length_ptr_base1570 = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_id1551 to i64
  %list_length_ptr1571 = getelementptr inbounds i32, ptr %list_length_ptr_base1570, i64 %25
  store i32 0, ptr %list_length_ptr1571, align 4
  %list_capacity_ptr_base1572 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1573 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1572, i64 %25
  store i32 8, ptr %list_capacity_ptr1573, align 4
  %list_values_alloc1574 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1575 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1576 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1577 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1576, i64 %25
  %list_tag_base_slot_base1578 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1579 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1578, i64 %25
  store ptr %list_values_alloc1574, ptr %list_value_base_slot1577, align 8
  store ptr %list_tags_alloc1575, ptr %list_tag_base_slot1579, align 8
  %list_length_ptr_base1582 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1583 = getelementptr inbounds i32, ptr %list_length_ptr_base1582, i64 %25
  %list_len1584 = load i32, ptr %list_length_ptr1583, align 4
  %list_capacity_ptr_base1586 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1587 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1586, i64 %25
  %list_capacity1588 = load i32, ptr %list_capacity_ptr1587, align 4
  %list_needs_growth1589.not = icmp ult i32 %list_len1584, %list_capacity1588
  br i1 %list_needs_growth1589.not, label %list_grow_after1591, label %list_grow1590

list_grow1590:                                    ; preds = %list_table_grow_after1556
  %list_capacity_doubled1592 = shl i32 %list_capacity1588, 1
  %list_required_capacity1593 = add i32 %list_len1584, 1
  %list_new_capacity1595 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1592, i32 %list_required_capacity1593)
  %list_value_bytes1596 = shl i32 %list_new_capacity1595, 3
  %list_tag_bytes1597 = shl i32 %list_new_capacity1595, 2
  %old_list_values1602 = load ptr, ptr %list_value_base_slot1577, align 8
  %new_list_values1604 = tail call ptr @realloc(ptr %old_list_values1602, i32 %list_value_bytes1596)
  %new_list_tags1605 = tail call ptr @realloc(ptr %list_tags_alloc1575, i32 %list_tag_bytes1597)
  store ptr %new_list_values1604, ptr %list_value_base_slot1577, align 8
  store ptr %new_list_tags1605, ptr %list_tag_base_slot1579, align 8
  store i32 %list_new_capacity1595, ptr %list_capacity_ptr1587, align 4
  br label %list_grow_after1591

list_grow_after1591:                              ; preds = %list_grow1590, %list_table_grow_after1556
  %list_value_base_slot_base1607 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1608 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1607, i64 %25
  %list_value_base1609 = load ptr, ptr %list_value_base_slot1608, align 8
  %26 = sext i32 %list_len1584 to i64
  %list_value_ptr1610 = getelementptr inbounds double, ptr %list_value_base1609, i64 %26
  %list_tag_base_slot_base1611 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1612 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1611, i64 %25
  %list_tag_base1613 = load ptr, ptr %list_tag_base_slot1612, align 8
  %list_tag_ptr1614 = getelementptr inbounds i32, ptr %list_tag_base1613, i64 %26
  store double 0.000000e+00, ptr %list_value_ptr1610, align 8
  store i32 4, ptr %list_tag_ptr1614, align 4
  %list_len_inc1615 = add i32 %list_len1584, 1
  store i32 %list_len_inc1615, ptr %list_length_ptr1583, align 4
  %list_length_ptr_base1617 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1618 = getelementptr inbounds i32, ptr %list_length_ptr_base1617, i64 %25
  %list_len1619 = load i32, ptr %list_length_ptr1618, align 4
  %list_capacity_ptr_base1621 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1622 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1621, i64 %25
  %list_capacity1623 = load i32, ptr %list_capacity_ptr1622, align 4
  %list_needs_growth1624.not = icmp ult i32 %list_len1619, %list_capacity1623
  br i1 %list_needs_growth1624.not, label %list_grow_after1626, label %list_grow1625

list_grow1625:                                    ; preds = %list_grow_after1591
  %list_capacity_doubled1627 = shl i32 %list_capacity1623, 1
  %list_required_capacity1628 = add i32 %list_len1619, 1
  %list_new_capacity1630 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1627, i32 %list_required_capacity1628)
  %list_value_bytes1631 = shl i32 %list_new_capacity1630, 3
  %list_tag_bytes1632 = shl i32 %list_new_capacity1630, 2
  %old_list_values1637 = load ptr, ptr %list_value_base_slot1608, align 8
  %old_list_tags1638 = load ptr, ptr %list_tag_base_slot1612, align 8
  %new_list_values1639 = tail call ptr @realloc(ptr %old_list_values1637, i32 %list_value_bytes1631)
  %new_list_tags1640 = tail call ptr @realloc(ptr %old_list_tags1638, i32 %list_tag_bytes1632)
  store ptr %new_list_values1639, ptr %list_value_base_slot1608, align 8
  store ptr %new_list_tags1640, ptr %list_tag_base_slot1612, align 8
  store i32 %list_new_capacity1630, ptr %list_capacity_ptr1622, align 4
  br label %list_grow_after1626

list_grow_after1626:                              ; preds = %list_grow1625, %list_grow_after1591
  %list_value_base_slot_base1642 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1643 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1642, i64 %25
  %list_value_base1644 = load ptr, ptr %list_value_base_slot1643, align 8
  %27 = sext i32 %list_len1619 to i64
  %list_value_ptr1645 = getelementptr inbounds double, ptr %list_value_base1644, i64 %27
  %list_tag_base_slot_base1646 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1647 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1646, i64 %25
  %list_tag_base1648 = load ptr, ptr %list_tag_base_slot1647, align 8
  %list_tag_ptr1649 = getelementptr inbounds i32, ptr %list_tag_base1648, i64 %27
  store double 1.000000e+00, ptr %list_value_ptr1645, align 8
  store i32 4, ptr %list_tag_ptr1649, align 4
  %list_len_inc1650 = add i32 %list_len1619, 1
  store i32 %list_len_inc1650, ptr %list_length_ptr1618, align 4
  %dict_id = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id = add i32 %dict_id, 1
  store i32 %next_dict_id, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not = icmp ult i32 %dict_id, %dict_table_capacity
  br i1 %dict_table_needs_growth.not, label %dict_table_grow_after, label %dict_table_grow

dict_table_grow:                                  ; preds = %list_grow_after1626
  %dict_table_is_empty = icmp eq i32 %dict_table_capacity, 0
  %dict_table_doubled = shl i32 %dict_table_capacity, 1
  %dict_table_new_capacity = select i1 %dict_table_is_empty, i32 256, i32 %dict_table_doubled
  %dict_table_ptr_bytes = shl i32 %dict_table_new_capacity, 3
  %dict_table_i32_bytes = shl i32 %dict_table_new_capacity, 2
  %dict_table_old = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new = tail call ptr @realloc(ptr %dict_table_old, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new, ptr @pyib_dict_key_values, align 8
  %dict_table_old1673 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1674 = tail call ptr @realloc(ptr %dict_table_old1673, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1674, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1675 = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1676 = tail call ptr @realloc(ptr %dict_table_old1675, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1676, ptr @pyib_dict_values, align 8
  %dict_table_old1677 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1678 = tail call ptr @realloc(ptr %dict_table_old1677, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1678, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1679 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1680 = tail call ptr @realloc(ptr %dict_table_old1679, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new1680, ptr @pyib_dict_lengths, align 8
  %dict_table_old1681 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1682 = tail call ptr @realloc(ptr %dict_table_old1681, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new1682, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after

dict_table_grow_after:                            ; preds = %dict_table_grow, %list_grow_after1626
  %dict_length_ptr_base1683 = load ptr, ptr @pyib_dict_lengths, align 8
  %28 = sext i32 %dict_id to i64
  %dict_length_ptr1684 = getelementptr inbounds i32, ptr %dict_length_ptr_base1683, i64 %28
  store i32 0, ptr %dict_length_ptr1684, align 4
  %dict_capacity_ptr_base = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr = getelementptr inbounds i32, ptr %dict_capacity_ptr_base, i64 %28
  store i32 8, ptr %dict_capacity_ptr, align 4
  %dict_key_values_alloc = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_values_alloc = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1685 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1686 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1685, i64 %28
  store ptr %dict_key_values_alloc, ptr %dict_key_values_slot1686, align 8
  %dict_key_tags_slot_base1687 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1688 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1687, i64 %28
  store ptr %dict_key_tags_alloc, ptr %dict_key_tags_slot1688, align 8
  %dict_values_slot_base1689 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1690 = getelementptr inbounds ptr, ptr %dict_values_slot_base1689, i64 %28
  store ptr %dict_values_alloc, ptr %dict_values_slot1690, align 8
  %dict_value_tags_slot_base1691 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1692 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1691, i64 %28
  store ptr %dict_value_tags_alloc, ptr %dict_value_tags_slot1692, align 8
  %list_value_base_slot_base1694 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1695 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1694, i64 %25
  %list_value_base1696 = load ptr, ptr %list_value_base_slot1695, align 8
  %list_tag_base_slot_base1698 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1699 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1698, i64 %25
  %list_tag_base1700 = load ptr, ptr %list_tag_base_slot1699, align 8
  %list_value1702 = load double, ptr %list_value_base1696, align 8
  %list_tag1703 = load i32, ptr %list_tag_base1700, align 4
  %dict_length_ptr_base1704 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1705 = getelementptr inbounds i32, ptr %dict_length_ptr_base1704, i64 %28
  %dict_len1706 = load i32, ptr %dict_length_ptr1705, align 4
  %dict_find_keep_going2396.not = icmp eq i32 %dict_len1706, 0
  br i1 %dict_find_keep_going2396.not, label %dict_find_after, label %dict_find_body.lr.ph

dict_find_body.lr.ph:                             ; preds = %dict_table_grow_after
  %dict_key_values_base1710 = load ptr, ptr %dict_key_values_slot1686, align 8
  %dict_key_tags_base1714 = load ptr, ptr %dict_key_tags_slot1688, align 8
  br label %dict_find_body

dict_find_body:                                   ; preds = %dict_find_body.lr.ph, %dict_find_body
  %dict_find_next23942398 = phi i32 [ 0, %dict_find_body.lr.ph ], [ %dict_find_next, %dict_find_body ]
  %dict_find_next_result23952397 = phi i32 [ -1, %dict_find_body.lr.ph ], [ %dict_find_next_result, %dict_find_body ]
  %dict_find_not_found_yet = icmp eq i32 %dict_find_next_result23952397, -1
  %29 = sext i32 %dict_find_next23942398 to i64
  %dict_key_value_ptr1711 = getelementptr inbounds double, ptr %dict_key_values_base1710, i64 %29
  %dict_key_value = load double, ptr %dict_key_value_ptr1711, align 8
  %dict_key_tag_ptr1715 = getelementptr inbounds i32, ptr %dict_key_tags_base1714, i64 %29
  %dict_key_tag = load i32, ptr %dict_key_tag_ptr1715, align 4
  %value_tag_eq = icmp eq i32 %dict_key_tag, %list_tag1703
  %value_eq = fcmp oeq double %dict_key_value, %list_value1702
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %dict_find_should_store = and i1 %dict_find_not_found_yet, %runtime_eq
  %dict_find_next_result = select i1 %dict_find_should_store, i32 %dict_find_next23942398, i32 %dict_find_next_result23952397
  %dict_find_next = add nuw i32 %dict_find_next23942398, 1
  %dict_find_keep_going = icmp ult i32 %dict_find_next, %dict_len1706
  br i1 %dict_find_keep_going, label %dict_find_body, label %dict_find_after

dict_find_after:                                  ; preds = %dict_find_body, %dict_table_grow_after
  %dict_find_next_result2395.lcssa = phi i32 [ -1, %dict_table_grow_after ], [ %dict_find_next_result, %dict_find_body ]
  %dict_not_found = icmp eq i32 %dict_find_next_result2395.lcssa, -1
  %dict_capacity_ptr_base1718 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1719 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1718, i64 %28
  %dict_capacity = load i32, ptr %dict_capacity_ptr1719, align 4
  %dict_needs_growth.not = icmp ult i32 %dict_len1706, %dict_capacity
  br i1 %dict_needs_growth.not, label %dict_grow_after, label %dict_grow

dict_grow:                                        ; preds = %dict_find_after
  %dict_capacity_doubled = shl i32 %dict_capacity, 1
  %dict_value_bytes = shl i32 %dict_capacity, 4
  %dict_tag_bytes = shl i32 %dict_capacity, 3
  %dict_key_values = load ptr, ptr %dict_key_values_slot1686, align 8
  %dict_key_values1728 = tail call ptr @realloc(ptr %dict_key_values, i32 %dict_value_bytes)
  store ptr %dict_key_values1728, ptr %dict_key_values_slot1686, align 8
  %dict_key_tags = load ptr, ptr %dict_key_tags_slot1688, align 8
  %dict_key_tags1729 = tail call ptr @realloc(ptr %dict_key_tags, i32 %dict_tag_bytes)
  store ptr %dict_key_tags1729, ptr %dict_key_tags_slot1688, align 8
  %dict_values = load ptr, ptr %dict_values_slot1690, align 8
  %dict_values1730 = tail call ptr @realloc(ptr %dict_values, i32 %dict_value_bytes)
  store ptr %dict_values1730, ptr %dict_values_slot1690, align 8
  %dict_value_tags = load ptr, ptr %dict_value_tags_slot1692, align 8
  %dict_value_tags1731 = tail call ptr @realloc(ptr %dict_value_tags, i32 %dict_tag_bytes)
  store ptr %dict_value_tags1731, ptr %dict_value_tags_slot1692, align 8
  store i32 %dict_capacity_doubled, ptr %dict_capacity_ptr1719, align 4
  br label %dict_grow_after

dict_grow_after:                                  ; preds = %dict_grow, %dict_find_after
  %dict_store_index = select i1 %dict_not_found, i32 %dict_len1706, i32 %dict_find_next_result2395.lcssa
  %dict_key_values_slot_base1732 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1733 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1732, i64 %28
  %dict_key_values_base1734 = load ptr, ptr %dict_key_values_slot1733, align 8
  %30 = sext i32 %dict_store_index to i64
  %dict_key_value_ptr1735 = getelementptr inbounds double, ptr %dict_key_values_base1734, i64 %30
  store double %list_value1702, ptr %dict_key_value_ptr1735, align 8
  %dict_key_tags_slot_base1736 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1737 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1736, i64 %28
  %dict_key_tags_base1738 = load ptr, ptr %dict_key_tags_slot1737, align 8
  %dict_key_tag_ptr1739 = getelementptr inbounds i32, ptr %dict_key_tags_base1738, i64 %30
  store i32 %list_tag1703, ptr %dict_key_tag_ptr1739, align 4
  %dict_values_slot_base1740 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1741 = getelementptr inbounds ptr, ptr %dict_values_slot_base1740, i64 %28
  %dict_values_base1742 = load ptr, ptr %dict_values_slot1741, align 8
  %dict_value_ptr1743 = getelementptr inbounds double, ptr %dict_values_base1742, i64 %30
  store double %iter_next150424222429, ptr %dict_value_ptr1743, align 8
  %dict_value_tags_slot_base1744 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1745 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1744, i64 %28
  %dict_value_tags_base1746 = load ptr, ptr %dict_value_tags_slot1745, align 8
  %dict_value_tag_ptr1747 = getelementptr inbounds i32, ptr %dict_value_tags_base1746, i64 %30
  store i32 0, ptr %dict_value_tag_ptr1747, align 4
  %dict_len_inc = zext i1 %dict_not_found to i32
  %dict_next_len = add i32 %dict_len1706, %dict_len_inc
  store i32 %dict_next_len, ptr %dict_length_ptr1705, align 4
  %list_value_base_slot_base1749 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1750 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1749, i64 %25
  %list_value_base1751 = load ptr, ptr %list_value_base_slot1750, align 8
  %list_value_ptr1752 = getelementptr inbounds nuw i8, ptr %list_value_base1751, i64 8
  %list_tag_base_slot_base1753 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1754 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1753, i64 %25
  %list_tag_base1755 = load ptr, ptr %list_tag_base_slot1754, align 8
  %list_tag_ptr1756 = getelementptr inbounds nuw i8, ptr %list_tag_base1755, i64 4
  %list_value1757 = load double, ptr %list_value_ptr1752, align 8
  %list_tag1758 = load i32, ptr %list_tag_ptr1756, align 4
  %dict_length_ptr_base1760 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1761 = getelementptr inbounds i32, ptr %dict_length_ptr_base1760, i64 %28
  %dict_len1762 = load i32, ptr %dict_length_ptr1761, align 4
  %dict_find_keep_going17692403.not = icmp eq i32 %dict_len1762, 0
  br i1 %dict_find_keep_going17692403.not, label %dict_find_after1767, label %dict_find_body1766.lr.ph

dict_find_body1766.lr.ph:                         ; preds = %dict_grow_after
  %dict_key_values_base1775 = load ptr, ptr %dict_key_values_slot1733, align 8
  %dict_key_tags_base1780 = load ptr, ptr %dict_key_tags_slot1737, align 8
  br label %dict_find_body1766

dict_find_body1766:                               ; preds = %dict_find_body1766.lr.ph, %dict_find_body1766
  %dict_find_next178924012405 = phi i32 [ 0, %dict_find_body1766.lr.ph ], [ %dict_find_next1789, %dict_find_body1766 ]
  %dict_find_next_result178724022404 = phi i32 [ -1, %dict_find_body1766.lr.ph ], [ %dict_find_next_result1787, %dict_find_body1766 ]
  %dict_find_not_found_yet1772 = icmp eq i32 %dict_find_next_result178724022404, -1
  %31 = sext i32 %dict_find_next178924012405 to i64
  %dict_key_value_ptr1776 = getelementptr inbounds double, ptr %dict_key_values_base1775, i64 %31
  %dict_key_value1777 = load double, ptr %dict_key_value_ptr1776, align 8
  %dict_key_tag_ptr1781 = getelementptr inbounds i32, ptr %dict_key_tags_base1780, i64 %31
  %dict_key_tag1782 = load i32, ptr %dict_key_tag_ptr1781, align 4
  %value_tag_eq1783 = icmp eq i32 %dict_key_tag1782, %list_tag1758
  %value_eq1784 = fcmp oeq double %dict_key_value1777, %list_value1757
  %runtime_eq1785 = and i1 %value_eq1784, %value_tag_eq1783
  %dict_find_should_store1786 = and i1 %dict_find_not_found_yet1772, %runtime_eq1785
  %dict_find_next_result1787 = select i1 %dict_find_should_store1786, i32 %dict_find_next178924012405, i32 %dict_find_next_result178724022404
  %dict_find_next1789 = add nuw i32 %dict_find_next178924012405, 1
  %dict_find_keep_going1769 = icmp ult i32 %dict_find_next1789, %dict_len1762
  br i1 %dict_find_keep_going1769, label %dict_find_body1766, label %dict_find_after1767

dict_find_after1767:                              ; preds = %dict_find_body1766, %dict_grow_after
  %dict_find_next_result17872402.lcssa = phi i32 [ -1, %dict_grow_after ], [ %dict_find_next_result1787, %dict_find_body1766 ]
  %dict_not_found1791 = icmp eq i32 %dict_find_next_result17872402.lcssa, -1
  %dict_capacity_ptr_base1792 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1793 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1792, i64 %28
  %dict_capacity1794 = load i32, ptr %dict_capacity_ptr1793, align 4
  %dict_needs_growth1795.not = icmp ult i32 %dict_len1762, %dict_capacity1794
  br i1 %dict_needs_growth1795.not, label %dict_grow_after1797, label %dict_grow1796

dict_grow1796:                                    ; preds = %dict_find_after1767
  %dict_capacity_doubled1798 = shl i32 %dict_capacity1794, 1
  %dict_value_bytes1799 = shl i32 %dict_capacity1794, 4
  %dict_tag_bytes1800 = shl i32 %dict_capacity1794, 3
  %dict_key_values1809 = load ptr, ptr %dict_key_values_slot1733, align 8
  %dict_key_values1810 = tail call ptr @realloc(ptr %dict_key_values1809, i32 %dict_value_bytes1799)
  store ptr %dict_key_values1810, ptr %dict_key_values_slot1733, align 8
  %dict_key_tags1811 = load ptr, ptr %dict_key_tags_slot1737, align 8
  %dict_key_tags1812 = tail call ptr @realloc(ptr %dict_key_tags1811, i32 %dict_tag_bytes1800)
  store ptr %dict_key_tags1812, ptr %dict_key_tags_slot1737, align 8
  %dict_values1813 = load ptr, ptr %dict_values_slot1741, align 8
  %dict_values1814 = tail call ptr @realloc(ptr %dict_values1813, i32 %dict_value_bytes1799)
  store ptr %dict_values1814, ptr %dict_values_slot1741, align 8
  %dict_value_tags1815 = load ptr, ptr %dict_value_tags_slot1745, align 8
  %dict_value_tags1816 = tail call ptr @realloc(ptr %dict_value_tags1815, i32 %dict_tag_bytes1800)
  store ptr %dict_value_tags1816, ptr %dict_value_tags_slot1745, align 8
  store i32 %dict_capacity_doubled1798, ptr %dict_capacity_ptr1793, align 4
  br label %dict_grow_after1797

dict_grow_after1797:                              ; preds = %dict_grow1796, %dict_find_after1767
  %dict_store_index1817 = select i1 %dict_not_found1791, i32 %dict_len1762, i32 %dict_find_next_result17872402.lcssa
  %dict_key_values_slot_base1818 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1819 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1818, i64 %28
  %dict_key_values_base1820 = load ptr, ptr %dict_key_values_slot1819, align 8
  %32 = sext i32 %dict_store_index1817 to i64
  %dict_key_value_ptr1821 = getelementptr inbounds double, ptr %dict_key_values_base1820, i64 %32
  store double %list_value1757, ptr %dict_key_value_ptr1821, align 8
  %dict_key_tags_slot_base1822 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1823 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1822, i64 %28
  %dict_key_tags_base1824 = load ptr, ptr %dict_key_tags_slot1823, align 8
  %dict_key_tag_ptr1825 = getelementptr inbounds i32, ptr %dict_key_tags_base1824, i64 %32
  store i32 %list_tag1758, ptr %dict_key_tag_ptr1825, align 4
  %dict_values_slot_base1826 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1827 = getelementptr inbounds ptr, ptr %dict_values_slot_base1826, i64 %28
  %dict_values_base1828 = load ptr, ptr %dict_values_slot1827, align 8
  %dict_value_ptr1829 = getelementptr inbounds double, ptr %dict_values_base1828, i64 %32
  store double %fmul, ptr %dict_value_ptr1829, align 8
  %dict_value_tags_slot_base1830 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1831 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1830, i64 %28
  %dict_value_tags_base1832 = load ptr, ptr %dict_value_tags_slot1831, align 8
  %dict_value_tag_ptr1833 = getelementptr inbounds i32, ptr %dict_value_tags_base1832, i64 %32
  store i32 0, ptr %dict_value_tag_ptr1833, align 4
  %dict_len_inc1834 = zext i1 %dict_not_found1791 to i32
  %dict_next_len1835 = add i32 %dict_len1762, %dict_len_inc1834
  store i32 %dict_next_len1835, ptr %dict_length_ptr1761, align 4
  %dict_length_ptr_base1875 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1876 = getelementptr inbounds i32, ptr %dict_length_ptr_base1875, i64 %28
  %dict_len1877 = load i32, ptr %dict_length_ptr1876, align 4
  %dict_find_keep_going18842410.not = icmp eq i32 %dict_len1877, 0
  br i1 %dict_find_keep_going18842410.not, label %dict_find_after1882, label %dict_find_body1881.lr.ph

dict_find_body1881.lr.ph:                         ; preds = %dict_grow_after1797
  %dict_key_values_base1890 = load ptr, ptr %dict_key_values_slot1819, align 8
  %dict_key_tags_base1895 = load ptr, ptr %dict_key_tags_slot1823, align 8
  br label %dict_find_body1881

dict_find_body1881:                               ; preds = %dict_find_body1881.lr.ph, %dict_find_body1881
  %dict_find_next190424082412 = phi i32 [ 0, %dict_find_body1881.lr.ph ], [ %dict_find_next1904, %dict_find_body1881 ]
  %dict_find_next_result190224092411 = phi i32 [ -1, %dict_find_body1881.lr.ph ], [ %dict_find_next_result1902, %dict_find_body1881 ]
  %dict_find_not_found_yet1887 = icmp eq i32 %dict_find_next_result190224092411, -1
  %33 = sext i32 %dict_find_next190424082412 to i64
  %dict_key_value_ptr1891 = getelementptr inbounds double, ptr %dict_key_values_base1890, i64 %33
  %dict_key_value1892 = load double, ptr %dict_key_value_ptr1891, align 8
  %dict_key_tag_ptr1896 = getelementptr inbounds i32, ptr %dict_key_tags_base1895, i64 %33
  %dict_key_tag1897 = load i32, ptr %dict_key_tag_ptr1896, align 4
  %value_tag_eq1898 = icmp eq i32 %dict_key_tag1897, 4
  %value_eq1899 = fcmp oeq double %dict_key_value1892, 0.000000e+00
  %runtime_eq1900 = and i1 %value_eq1899, %value_tag_eq1898
  %dict_find_should_store1901 = and i1 %dict_find_not_found_yet1887, %runtime_eq1900
  %dict_find_next_result1902 = select i1 %dict_find_should_store1901, i32 %dict_find_next190424082412, i32 %dict_find_next_result190224092411
  %dict_find_next1904 = add nuw i32 %dict_find_next190424082412, 1
  %dict_find_keep_going1884 = icmp ult i32 %dict_find_next1904, %dict_len1877
  br i1 %dict_find_keep_going1884, label %dict_find_body1881, label %dict_find_after1882

dict_find_after1882:                              ; preds = %dict_find_body1881, %dict_grow_after1797
  %dict_find_next_result19022409.lcssa = phi i32 [ -1, %dict_grow_after1797 ], [ %dict_find_next_result1902, %dict_find_body1881 ]
  %dict_values_base1908 = load ptr, ptr %dict_values_slot1827, align 8
  %34 = sext i32 %dict_find_next_result19022409.lcssa to i64
  %dict_value_ptr1909 = getelementptr inbounds double, ptr %dict_values_base1908, i64 %34
  %dict_value = load double, ptr %dict_value_ptr1909, align 8
  %dict_find_keep_going19512417.not = icmp eq i32 %dict_len1877, 0
  br i1 %dict_find_keep_going19512417.not, label %dict_find_after1949, label %dict_find_body1948.lr.ph

dict_find_body1948.lr.ph:                         ; preds = %dict_find_after1882
  %dict_key_values_base1957 = load ptr, ptr %dict_key_values_slot1819, align 8
  %dict_key_tags_base1962 = load ptr, ptr %dict_key_tags_slot1823, align 8
  br label %dict_find_body1948

dict_find_body1948:                               ; preds = %dict_find_body1948.lr.ph, %dict_find_body1948
  %dict_find_next197124152419 = phi i32 [ 0, %dict_find_body1948.lr.ph ], [ %dict_find_next1971, %dict_find_body1948 ]
  %dict_find_next_result196924162418 = phi i32 [ -1, %dict_find_body1948.lr.ph ], [ %dict_find_next_result1969, %dict_find_body1948 ]
  %dict_find_not_found_yet1954 = icmp eq i32 %dict_find_next_result196924162418, -1
  %35 = sext i32 %dict_find_next197124152419 to i64
  %dict_key_value_ptr1958 = getelementptr inbounds double, ptr %dict_key_values_base1957, i64 %35
  %dict_key_value1959 = load double, ptr %dict_key_value_ptr1958, align 8
  %dict_key_tag_ptr1963 = getelementptr inbounds i32, ptr %dict_key_tags_base1962, i64 %35
  %dict_key_tag1964 = load i32, ptr %dict_key_tag_ptr1963, align 4
  %value_tag_eq1965 = icmp eq i32 %dict_key_tag1964, 4
  %value_eq1966 = fcmp oeq double %dict_key_value1959, 1.000000e+00
  %runtime_eq1967 = and i1 %value_eq1966, %value_tag_eq1965
  %dict_find_should_store1968 = and i1 %dict_find_not_found_yet1954, %runtime_eq1967
  %dict_find_next_result1969 = select i1 %dict_find_should_store1968, i32 %dict_find_next197124152419, i32 %dict_find_next_result196924162418
  %dict_find_next1971 = add nuw i32 %dict_find_next197124152419, 1
  %dict_find_keep_going1951 = icmp ult i32 %dict_find_next1971, %dict_len1877
  br i1 %dict_find_keep_going1951, label %dict_find_body1948, label %dict_find_after1949

dict_find_after1949:                              ; preds = %dict_find_body1948, %dict_find_after1882
  %dict_find_next_result19692416.lcssa = phi i32 [ -1, %dict_find_after1882 ], [ %dict_find_next_result1969, %dict_find_body1948 ]
  %36 = sext i32 %dict_find_next_result19692416.lcssa to i64
  %dict_value_ptr1976 = getelementptr inbounds double, ptr %dict_values_base1908, i64 %36
  %dict_value1981 = load double, ptr %dict_value_ptr1976, align 8
  %fadd1999 = fadd double %dict_value, %dict_value1981
  %fadd2016 = fadd double %d_sum_ptr.02430, %fadd1999
  %iter_end1498 = load double, ptr %iter172_end, align 8
  %iter_step1499 = load double, ptr %iter172_step, align 8
  %iter_step_positive1500 = fcmp ogt double %iter_step1499, 0.000000e+00
  %iter_has_next_pos1501 = fcmp olt double %iter_next1504, %iter_end1498
  %iter_has_next_neg1502 = fcmp ogt double %iter_next1504, %iter_end1498
  %iter_has_next1503 = select i1 %iter_step_positive1500, i1 %iter_has_next_pos1501, i1 %iter_has_next_neg1502
  br i1 %iter_has_next1503, label %for172_yield, label %b212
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
