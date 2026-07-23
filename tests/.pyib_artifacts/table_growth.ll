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
@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@list_comma.11 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.12 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.66 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [2 x i8] c"x\00", align 1
@str_data_1 = private unnamed_addr constant [2 x i8] c"y\00", align 1
@str_data_2 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_3 = private unnamed_addr constant [6 x i8] c"False\00", align 1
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

b150:                                             ; preds = %list_grow_after449
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.66, double %fadd576)
  %list_id660 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id661 = add i32 %list_id660, 1
  store i32 %next_list_id661, ptr @pyib_next_list_id, align 4
  %list_table_capacity662 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth663.not = icmp ult i32 %list_id660, %list_table_capacity662
  br i1 %list_table_needs_growth663.not, label %list_table_grow_after665, label %list_table_grow664

b218:                                             ; preds = %list_grow_after872
  %putchar = tail call i32 @putchar(i32 91)
  %list_length_ptr_base950 = load ptr, ptr @pyib_list_lengths, align 8
  %0 = sext i32 %list_id797 to i64
  %list_length_ptr951 = getelementptr inbounds i32, ptr %list_length_ptr_base950, i64 %0
  %list_len952 = load i32, ptr %list_length_ptr951, align 4
  %print_list_keep_going9582392.not = icmp eq i32 %list_len952, 0
  br i1 %print_list_keep_going9582392.not, label %print_list_after956, label %print_list_value962.peel

print_list_value962.peel:                         ; preds = %b218
  %list_value_base_slot_base965.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot966.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base965.peel, i64 %0
  %list_value_base967.peel = load ptr, ptr %list_value_base_slot966.peel, align 8
  %list_value973.peel = load double, ptr %list_value_base967.peel, align 8
  %print_inline_number_call975.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.12, double %list_value973.peel)
  %print_list_keep_going958.peel.not = icmp eq i32 %list_len952, 1
  br i1 %print_list_keep_going958.peel.not, label %print_list_after956, label %print_list_body955

b316:                                             ; preds = %list_copy_after
  %print_number_call1451 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.66, double %fadd1289)
  %iter364_end = alloca double, align 8
  %iter364_step = alloca double, align 8
  store double 6.000000e+02, ptr %iter364_end, align 8
  store double 1.000000e+00, ptr %iter364_step, align 8
  br label %for364_yield

b426:                                             ; preds = %dict_find_after1954
  %print_number_call2183 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.66, double %fadd2021)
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
  %list_extend_keep_going2378.not = icmp eq i32 %list_len167, 0
  br i1 %list_extend_keep_going2378.not, label %for36_yield.lr.ph, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after129
  %7 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after187
  %storemerge2379 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after187 ]
  %list_value_base_slot_base169 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot170 = getelementptr inbounds ptr, ptr %list_value_base_slot_base169, i64 %2
  %list_value_base171 = load ptr, ptr %list_value_base_slot170, align 8
  %8 = sext i32 %storemerge2379 to i64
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

for36_yield.lr.ph:                                ; preds = %list_grow_after187, %list_grow_after129
  %9 = sext i32 %list_id to i64
  br label %for36_yield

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
  %list_extend_next = add nuw i32 %storemerge2379, 1
  %list_extend_keep_going = icmp ult i32 %list_extend_next, %list_len167
  br i1 %list_extend_keep_going, label %list_extend_body, label %for36_yield.lr.ph

for36_yield:                                      ; preds = %for36_yield.lr.ph, %list_grow_after449
  %total_ptr.02385 = phi double [ 0.000000e+00, %for36_yield.lr.ph ], [ %fadd576, %list_grow_after449 ]
  %iter_next23822384.int = phi i32 [ 0, %for36_yield.lr.ph ], [ %iter_next.int, %list_grow_after449 ]
  %indvar.conv = sitofp i32 %iter_next23822384.int to double
  %iter_next.int = add nuw nsw i32 %iter_next23822384.int, 1
  %list_length_ptr_base317 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr318 = getelementptr inbounds i32, ptr %list_length_ptr_base317, i64 %9
  %list_len319 = load i32, ptr %list_length_ptr318, align 4
  %list_id320 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id321 = add i32 %list_id320, 1
  store i32 %next_list_id321, ptr @pyib_next_list_id, align 4
  %list_table_capacity322 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth323.not = icmp ult i32 %list_id320, %list_table_capacity322
  br i1 %list_table_needs_growth323.not, label %list_table_grow_after325, label %list_table_grow324

list_table_grow324:                               ; preds = %for36_yield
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

list_table_grow_after325:                         ; preds = %list_table_grow324, %for36_yield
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
  %slice_in_range_pos2380 = icmp sgt i32 %list_len319, 1
  br i1 %slice_in_range_pos2380, label %slice_loop_body, label %slice_loop_after

slice_loop_body:                                  ; preds = %list_table_grow_after325, %list_grow_after370
  %storemerge23722381 = phi i32 [ %slice_next, %list_grow_after370 ], [ 1, %list_table_grow_after325 ]
  %list_value_base_slot_base350 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot351 = getelementptr inbounds ptr, ptr %list_value_base_slot_base350, i64 %9
  %list_value_base352 = load ptr, ptr %list_value_base_slot351, align 8
  %12 = zext nneg i32 %storemerge23722381 to i64
  %list_value_ptr353 = getelementptr inbounds double, ptr %list_value_base352, i64 %12
  %list_tag_base_slot_base354 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot355 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base354, i64 %9
  %list_tag_base356 = load ptr, ptr %list_tag_base_slot355, align 8
  %list_tag_ptr357 = getelementptr inbounds i32, ptr %list_tag_base356, i64 %12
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
  %slice_next = add nuw nsw i32 %storemerge23722381, 1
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
  %fadd576 = fadd double %total_ptr.02385, %fadd
  %iter_has_next_pos = icmp ult i32 %iter_next23822384.int, 999
  br i1 %iter_has_next_pos, label %for36_yield, label %b150

list_table_grow664:                               ; preds = %b150
  %list_table_is_empty666 = icmp eq i32 %list_table_capacity662, 0
  %list_table_doubled667 = shl i32 %list_table_capacity662, 1
  %list_table_new_capacity668 = select i1 %list_table_is_empty666, i32 256, i32 %list_table_doubled667
  %list_table_ptr_bytes669 = shl i32 %list_table_new_capacity668, 3
  %list_table_i32_bytes670 = shl i32 %list_table_new_capacity668, 2
  %list_table_old671 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new672 = tail call ptr @realloc(ptr %list_table_old671, i32 %list_table_ptr_bytes669)
  store ptr %list_table_new672, ptr @pyib_list_value_ptrs, align 8
  %list_table_old673 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new674 = tail call ptr @realloc(ptr %list_table_old673, i32 %list_table_ptr_bytes669)
  store ptr %list_table_new674, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old675 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new676 = tail call ptr @realloc(ptr %list_table_old675, i32 %list_table_i32_bytes670)
  store ptr %list_table_new676, ptr @pyib_list_lengths, align 8
  %list_table_old677 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new678 = tail call ptr @realloc(ptr %list_table_old677, i32 %list_table_i32_bytes670)
  store ptr %list_table_new678, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity668, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after665

list_table_grow_after665:                         ; preds = %list_table_grow664, %b150
  %list_length_ptr_base679 = load ptr, ptr @pyib_list_lengths, align 8
  %15 = sext i32 %list_id660 to i64
  %list_length_ptr680 = getelementptr inbounds i32, ptr %list_length_ptr_base679, i64 %15
  store i32 0, ptr %list_length_ptr680, align 4
  %list_capacity_ptr_base681 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr682 = getelementptr inbounds i32, ptr %list_capacity_ptr_base681, i64 %15
  store i32 8, ptr %list_capacity_ptr682, align 4
  %list_values_alloc683 = tail call ptr @malloc(i32 64)
  %list_tags_alloc684 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base685 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot686 = getelementptr inbounds ptr, ptr %list_value_base_slot_base685, i64 %15
  %list_tag_base_slot_base687 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot688 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base687, i64 %15
  store ptr %list_values_alloc683, ptr %list_value_base_slot686, align 8
  store ptr %list_tags_alloc684, ptr %list_tag_base_slot688, align 8
  br label %for198_yield

for198_yield:                                     ; preds = %list_table_grow_after665, %list_grow_after872
  %iter_next73723872389 = phi double [ %iter_next737, %list_grow_after872 ], [ 0.000000e+00, %list_table_grow_after665 ]
  %iter_next737 = fadd double %iter_next73723872389, 1.000000e+00
  %list_id797 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id798 = add i32 %list_id797, 1
  store i32 %next_list_id798, ptr @pyib_next_list_id, align 4
  %list_table_capacity799 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth800.not = icmp ult i32 %list_id797, %list_table_capacity799
  br i1 %list_table_needs_growth800.not, label %list_table_grow_after802, label %list_table_grow801

list_table_grow801:                               ; preds = %for198_yield
  %list_table_is_empty803 = icmp eq i32 %list_table_capacity799, 0
  %list_table_doubled804 = shl i32 %list_table_capacity799, 1
  %list_table_new_capacity805 = select i1 %list_table_is_empty803, i32 256, i32 %list_table_doubled804
  %list_table_ptr_bytes806 = shl i32 %list_table_new_capacity805, 3
  %list_table_i32_bytes807 = shl i32 %list_table_new_capacity805, 2
  %list_table_old808 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new809 = tail call ptr @realloc(ptr %list_table_old808, i32 %list_table_ptr_bytes806)
  store ptr %list_table_new809, ptr @pyib_list_value_ptrs, align 8
  %list_table_old810 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new811 = tail call ptr @realloc(ptr %list_table_old810, i32 %list_table_ptr_bytes806)
  store ptr %list_table_new811, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old812 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new813 = tail call ptr @realloc(ptr %list_table_old812, i32 %list_table_i32_bytes807)
  store ptr %list_table_new813, ptr @pyib_list_lengths, align 8
  %list_table_old814 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new815 = tail call ptr @realloc(ptr %list_table_old814, i32 %list_table_i32_bytes807)
  store ptr %list_table_new815, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity805, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after802

list_table_grow_after802:                         ; preds = %list_table_grow801, %for198_yield
  %list_length_ptr_base816 = load ptr, ptr @pyib_list_lengths, align 8
  %16 = sext i32 %list_id797 to i64
  %list_length_ptr817 = getelementptr inbounds i32, ptr %list_length_ptr_base816, i64 %16
  store i32 0, ptr %list_length_ptr817, align 4
  %list_capacity_ptr_base818 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr819 = getelementptr inbounds i32, ptr %list_capacity_ptr_base818, i64 %16
  store i32 8, ptr %list_capacity_ptr819, align 4
  %list_values_alloc820 = tail call ptr @malloc(i32 64)
  %list_tags_alloc821 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base822 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot823 = getelementptr inbounds ptr, ptr %list_value_base_slot_base822, i64 %16
  %list_tag_base_slot_base824 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot825 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base824, i64 %16
  store ptr %list_values_alloc820, ptr %list_value_base_slot823, align 8
  store ptr %list_tags_alloc821, ptr %list_tag_base_slot825, align 8
  %list_length_ptr_base828 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr829 = getelementptr inbounds i32, ptr %list_length_ptr_base828, i64 %16
  %list_len830 = load i32, ptr %list_length_ptr829, align 4
  %list_capacity_ptr_base832 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr833 = getelementptr inbounds i32, ptr %list_capacity_ptr_base832, i64 %16
  %list_capacity834 = load i32, ptr %list_capacity_ptr833, align 4
  %list_needs_growth835.not = icmp ult i32 %list_len830, %list_capacity834
  br i1 %list_needs_growth835.not, label %list_grow_after837, label %list_grow836

list_grow836:                                     ; preds = %list_table_grow_after802
  %list_capacity_doubled838 = shl i32 %list_capacity834, 1
  %list_required_capacity839 = add i32 %list_len830, 1
  %list_new_capacity841 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled838, i32 %list_required_capacity839)
  %list_value_bytes842 = shl i32 %list_new_capacity841, 3
  %list_tag_bytes843 = shl i32 %list_new_capacity841, 2
  %old_list_values848 = load ptr, ptr %list_value_base_slot823, align 8
  %new_list_values850 = tail call ptr @realloc(ptr %old_list_values848, i32 %list_value_bytes842)
  %new_list_tags851 = tail call ptr @realloc(ptr %list_tags_alloc821, i32 %list_tag_bytes843)
  store ptr %new_list_values850, ptr %list_value_base_slot823, align 8
  store ptr %new_list_tags851, ptr %list_tag_base_slot825, align 8
  store i32 %list_new_capacity841, ptr %list_capacity_ptr833, align 4
  br label %list_grow_after837

list_grow_after837:                               ; preds = %list_grow836, %list_table_grow_after802
  %list_value_base_slot_base853 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot854 = getelementptr inbounds ptr, ptr %list_value_base_slot_base853, i64 %16
  %list_value_base855 = load ptr, ptr %list_value_base_slot854, align 8
  %17 = sext i32 %list_len830 to i64
  %list_value_ptr856 = getelementptr inbounds double, ptr %list_value_base855, i64 %17
  %list_tag_base_slot_base857 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot858 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base857, i64 %16
  %list_tag_base859 = load ptr, ptr %list_tag_base_slot858, align 8
  %list_tag_ptr860 = getelementptr inbounds i32, ptr %list_tag_base859, i64 %17
  store double %iter_next73723872389, ptr %list_value_ptr856, align 8
  store i32 0, ptr %list_tag_ptr860, align 4
  %list_len_inc861 = add i32 %list_len830, 1
  store i32 %list_len_inc861, ptr %list_length_ptr829, align 4
  %list_length_ptr_base863 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr864 = getelementptr inbounds i32, ptr %list_length_ptr_base863, i64 %16
  %list_len865 = load i32, ptr %list_length_ptr864, align 4
  %list_capacity_ptr_base867 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr868 = getelementptr inbounds i32, ptr %list_capacity_ptr_base867, i64 %16
  %list_capacity869 = load i32, ptr %list_capacity_ptr868, align 4
  %list_needs_growth870.not = icmp ult i32 %list_len865, %list_capacity869
  br i1 %list_needs_growth870.not, label %list_grow_after872, label %list_grow871

list_grow871:                                     ; preds = %list_grow_after837
  %list_capacity_doubled873 = shl i32 %list_capacity869, 1
  %list_required_capacity874 = add i32 %list_len865, 1
  %list_new_capacity876 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled873, i32 %list_required_capacity874)
  %list_value_bytes877 = shl i32 %list_new_capacity876, 3
  %list_tag_bytes878 = shl i32 %list_new_capacity876, 2
  %old_list_values883 = load ptr, ptr %list_value_base_slot854, align 8
  %old_list_tags884 = load ptr, ptr %list_tag_base_slot858, align 8
  %new_list_values885 = tail call ptr @realloc(ptr %old_list_values883, i32 %list_value_bytes877)
  %new_list_tags886 = tail call ptr @realloc(ptr %old_list_tags884, i32 %list_tag_bytes878)
  store ptr %new_list_values885, ptr %list_value_base_slot854, align 8
  store ptr %new_list_tags886, ptr %list_tag_base_slot858, align 8
  store i32 %list_new_capacity876, ptr %list_capacity_ptr868, align 4
  br label %list_grow_after872

list_grow_after872:                               ; preds = %list_grow871, %list_grow_after837
  %list_value_base_slot_base888 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot889 = getelementptr inbounds ptr, ptr %list_value_base_slot_base888, i64 %16
  %list_value_base890 = load ptr, ptr %list_value_base_slot889, align 8
  %18 = sext i32 %list_len865 to i64
  %list_value_ptr891 = getelementptr inbounds double, ptr %list_value_base890, i64 %18
  %list_tag_base_slot_base892 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot893 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base892, i64 %16
  %list_tag_base894 = load ptr, ptr %list_tag_base_slot893, align 8
  %list_tag_ptr895 = getelementptr inbounds i32, ptr %list_tag_base894, i64 %18
  store double %iter_next737, ptr %list_value_ptr891, align 8
  store i32 0, ptr %list_tag_ptr895, align 4
  %list_len_inc896 = add i32 %list_len865, 1
  store i32 %list_len_inc896, ptr %list_length_ptr864, align 4
  %iter_has_next_pos734 = fcmp olt double %iter_next737, 3.000000e+02
  br i1 %iter_has_next_pos734, label %for198_yield, label %b218

print_list_body955:                               ; preds = %print_list_value962.peel, %print_list_body955
  %storemerge23702393 = phi i32 [ %print_list_next977, %print_list_body955 ], [ 1, %print_list_value962.peel ]
  %print_list_comma_call963 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.11)
  %list_value_base_slot_base965 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot966 = getelementptr inbounds ptr, ptr %list_value_base_slot_base965, i64 %0
  %list_value_base967 = load ptr, ptr %list_value_base_slot966, align 8
  %19 = sext i32 %storemerge23702393 to i64
  %list_value_ptr968 = getelementptr inbounds double, ptr %list_value_base967, i64 %19
  %list_value973 = load double, ptr %list_value_ptr968, align 8
  %print_inline_number_call975 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.12, double %list_value973)
  %print_list_next977 = add nuw i32 %storemerge23702393, 1
  %print_list_keep_going958 = icmp ult i32 %print_list_next977, %list_len952
  br i1 %print_list_keep_going958, label %print_list_body955, label %print_list_after956, !llvm.loop !0

print_list_after956:                              ; preds = %print_list_body955, %print_list_value962.peel, %b218
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) @str)
  %20 = sext i32 %list_id to i64
  br label %for266_yield

for266_yield:                                     ; preds = %print_list_after956, %list_copy_after
  %copies_ptr.02399 = phi double [ 0.000000e+00, %print_list_after956 ], [ %fadd1289, %list_copy_after ]
  %iter_next111623962398.int = phi i32 [ 0, %print_list_after956 ], [ %iter_next1116.int, %list_copy_after ]
  %iter_next1116.int = add nuw nsw i32 %iter_next111623962398.int, 1
  %list_id1143 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1144 = add i32 %list_id1143, 1
  store i32 %next_list_id1144, ptr @pyib_next_list_id, align 4
  %list_table_capacity1145 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1146.not = icmp ult i32 %list_id1143, %list_table_capacity1145
  br i1 %list_table_needs_growth1146.not, label %list_table_grow_after1148, label %list_table_grow1147

list_table_grow1147:                              ; preds = %for266_yield
  %list_table_is_empty1149 = icmp eq i32 %list_table_capacity1145, 0
  %list_table_doubled1150 = shl i32 %list_table_capacity1145, 1
  %list_table_new_capacity1151 = select i1 %list_table_is_empty1149, i32 256, i32 %list_table_doubled1150
  %list_table_ptr_bytes1152 = shl i32 %list_table_new_capacity1151, 3
  %list_table_i32_bytes1153 = shl i32 %list_table_new_capacity1151, 2
  %list_table_old1154 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1155 = tail call ptr @realloc(ptr %list_table_old1154, i32 %list_table_ptr_bytes1152)
  store ptr %list_table_new1155, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1156 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1157 = tail call ptr @realloc(ptr %list_table_old1156, i32 %list_table_ptr_bytes1152)
  store ptr %list_table_new1157, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1158 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1159 = tail call ptr @realloc(ptr %list_table_old1158, i32 %list_table_i32_bytes1153)
  store ptr %list_table_new1159, ptr @pyib_list_lengths, align 8
  %list_table_old1160 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1161 = tail call ptr @realloc(ptr %list_table_old1160, i32 %list_table_i32_bytes1153)
  store ptr %list_table_new1161, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1151, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1148

list_table_grow_after1148:                        ; preds = %list_table_grow1147, %for266_yield
  %list_length_ptr_base1162 = load ptr, ptr @pyib_list_lengths, align 8
  %21 = sext i32 %list_id1143 to i64
  %list_length_ptr1163 = getelementptr inbounds i32, ptr %list_length_ptr_base1162, i64 %21
  store i32 0, ptr %list_length_ptr1163, align 4
  %list_capacity_ptr_base1164 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1165 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1164, i64 %21
  store i32 8, ptr %list_capacity_ptr1165, align 4
  %list_values_alloc1166 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1167 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1168 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1169 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1168, i64 %21
  %list_tag_base_slot_base1170 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1171 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1170, i64 %21
  store ptr %list_values_alloc1166, ptr %list_value_base_slot1169, align 8
  store ptr %list_tags_alloc1167, ptr %list_tag_base_slot1171, align 8
  %list_length_ptr_base1173 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1174 = getelementptr inbounds i32, ptr %list_length_ptr_base1173, i64 %20
  %list_len1175 = load i32, ptr %list_length_ptr1174, align 4
  %list_copy_keep_going2394.not = icmp eq i32 %list_len1175, 0
  br i1 %list_copy_keep_going2394.not, label %list_copy_after, label %list_copy_body

list_copy_body:                                   ; preds = %list_table_grow_after1148, %list_grow_after1198
  %storemerge23712395 = phi i32 [ %list_copy_next, %list_grow_after1198 ], [ 0, %list_table_grow_after1148 ]
  %list_value_base_slot_base1178 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1179 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1178, i64 %20
  %list_value_base1180 = load ptr, ptr %list_value_base_slot1179, align 8
  %22 = sext i32 %storemerge23712395 to i64
  %list_value_ptr1181 = getelementptr inbounds double, ptr %list_value_base1180, i64 %22
  %list_tag_base_slot_base1182 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1183 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1182, i64 %20
  %list_tag_base1184 = load ptr, ptr %list_tag_base_slot1183, align 8
  %list_tag_ptr1185 = getelementptr inbounds i32, ptr %list_tag_base1184, i64 %22
  %list_value1186 = load double, ptr %list_value_ptr1181, align 8
  %list_tag1187 = load i32, ptr %list_tag_ptr1185, align 4
  %list_length_ptr_base1189 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1190 = getelementptr inbounds i32, ptr %list_length_ptr_base1189, i64 %21
  %list_len1191 = load i32, ptr %list_length_ptr1190, align 4
  %list_capacity_ptr_base1193 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1194 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1193, i64 %21
  %list_capacity1195 = load i32, ptr %list_capacity_ptr1194, align 4
  %list_needs_growth1196.not = icmp ult i32 %list_len1191, %list_capacity1195
  br i1 %list_needs_growth1196.not, label %list_grow_after1198, label %list_grow1197

list_copy_after:                                  ; preds = %list_grow_after1198, %list_table_grow_after1148
  %list_value_base_slot_base1263 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %23 = sext i32 %list_id1143 to i64
  %list_value_base_slot1264 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1263, i64 %23
  %list_value_base1265 = load ptr, ptr %list_value_base_slot1264, align 8
  %list_value_ptr1266 = getelementptr inbounds double, ptr %list_value_base1265, i64 3
  %list_value1271 = load double, ptr %list_value_ptr1266, align 8
  %fadd1289 = fadd double %copies_ptr.02399, %list_value1271
  %iter_has_next_pos1113 = icmp ult i32 %iter_next111623962398.int, 499
  br i1 %iter_has_next_pos1113, label %for266_yield, label %b316

list_grow1197:                                    ; preds = %list_copy_body
  %list_capacity_doubled1199 = shl i32 %list_capacity1195, 1
  %list_required_capacity1200 = add i32 %list_len1191, 1
  %list_new_capacity1202 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1199, i32 %list_required_capacity1200)
  %list_value_bytes1203 = shl i32 %list_new_capacity1202, 3
  %list_tag_bytes1204 = shl i32 %list_new_capacity1202, 2
  %list_value_base_slot1206 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1178, i64 %21
  %list_tag_base_slot1208 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1182, i64 %21
  %old_list_values1209 = load ptr, ptr %list_value_base_slot1206, align 8
  %old_list_tags1210 = load ptr, ptr %list_tag_base_slot1208, align 8
  %new_list_values1211 = tail call ptr @realloc(ptr %old_list_values1209, i32 %list_value_bytes1203)
  %new_list_tags1212 = tail call ptr @realloc(ptr %old_list_tags1210, i32 %list_tag_bytes1204)
  store ptr %new_list_values1211, ptr %list_value_base_slot1206, align 8
  store ptr %new_list_tags1212, ptr %list_tag_base_slot1208, align 8
  store i32 %list_new_capacity1202, ptr %list_capacity_ptr1194, align 4
  br label %list_grow_after1198

list_grow_after1198:                              ; preds = %list_grow1197, %list_copy_body
  %list_value_base_slot_base1214 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1215 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1214, i64 %21
  %list_value_base1216 = load ptr, ptr %list_value_base_slot1215, align 8
  %24 = sext i32 %list_len1191 to i64
  %list_value_ptr1217 = getelementptr inbounds double, ptr %list_value_base1216, i64 %24
  %list_tag_base_slot_base1218 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1219 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1218, i64 %21
  %list_tag_base1220 = load ptr, ptr %list_tag_base_slot1219, align 8
  %list_tag_ptr1221 = getelementptr inbounds i32, ptr %list_tag_base1220, i64 %24
  store double %list_value1186, ptr %list_value_ptr1217, align 8
  store i32 %list_tag1187, ptr %list_tag_ptr1221, align 4
  %list_len_inc1222 = add i32 %list_len1191, 1
  store i32 %list_len_inc1222, ptr %list_length_ptr1190, align 4
  %list_copy_next = add nuw i32 %storemerge23712395, 1
  %list_copy_keep_going = icmp ult i32 %list_copy_next, %list_len1175
  br i1 %list_copy_keep_going, label %list_copy_body, label %list_copy_after

for364_yield:                                     ; preds = %b316, %dict_find_after1954
  %iter_step15042439 = phi double [ %iter_step1504, %dict_find_after1954 ], [ 1.000000e+00, %b316 ]
  %d_sum_ptr.02438 = phi double [ %fadd2021, %dict_find_after1954 ], [ 0.000000e+00, %b316 ]
  %iter_next150924302437 = phi double [ %iter_next1509, %dict_find_after1954 ], [ 0.000000e+00, %b316 ]
  %iter_next1509 = fadd double %iter_next150924302437, %iter_step15042439
  %fmul = fmul double %iter_next150924302437, 2.000000e+00
  %list_id1556 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1557 = add i32 %list_id1556, 1
  store i32 %next_list_id1557, ptr @pyib_next_list_id, align 4
  %list_table_capacity1558 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1559.not = icmp ult i32 %list_id1556, %list_table_capacity1558
  br i1 %list_table_needs_growth1559.not, label %list_table_grow_after1561, label %list_table_grow1560

list_table_grow1560:                              ; preds = %for364_yield
  %list_table_is_empty1562 = icmp eq i32 %list_table_capacity1558, 0
  %list_table_doubled1563 = shl i32 %list_table_capacity1558, 1
  %list_table_new_capacity1564 = select i1 %list_table_is_empty1562, i32 256, i32 %list_table_doubled1563
  %list_table_ptr_bytes1565 = shl i32 %list_table_new_capacity1564, 3
  %list_table_i32_bytes1566 = shl i32 %list_table_new_capacity1564, 2
  %list_table_old1567 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1568 = tail call ptr @realloc(ptr %list_table_old1567, i32 %list_table_ptr_bytes1565)
  store ptr %list_table_new1568, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1569 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1570 = tail call ptr @realloc(ptr %list_table_old1569, i32 %list_table_ptr_bytes1565)
  store ptr %list_table_new1570, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1571 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1572 = tail call ptr @realloc(ptr %list_table_old1571, i32 %list_table_i32_bytes1566)
  store ptr %list_table_new1572, ptr @pyib_list_lengths, align 8
  %list_table_old1573 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1574 = tail call ptr @realloc(ptr %list_table_old1573, i32 %list_table_i32_bytes1566)
  store ptr %list_table_new1574, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1564, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1561

list_table_grow_after1561:                        ; preds = %list_table_grow1560, %for364_yield
  %list_length_ptr_base1575 = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_id1556 to i64
  %list_length_ptr1576 = getelementptr inbounds i32, ptr %list_length_ptr_base1575, i64 %25
  store i32 0, ptr %list_length_ptr1576, align 4
  %list_capacity_ptr_base1577 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1578 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1577, i64 %25
  store i32 8, ptr %list_capacity_ptr1578, align 4
  %list_values_alloc1579 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1580 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1581 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1582 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1581, i64 %25
  %list_tag_base_slot_base1583 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1584 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1583, i64 %25
  store ptr %list_values_alloc1579, ptr %list_value_base_slot1582, align 8
  store ptr %list_tags_alloc1580, ptr %list_tag_base_slot1584, align 8
  %list_length_ptr_base1587 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1588 = getelementptr inbounds i32, ptr %list_length_ptr_base1587, i64 %25
  %list_len1589 = load i32, ptr %list_length_ptr1588, align 4
  %list_capacity_ptr_base1591 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1592 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1591, i64 %25
  %list_capacity1593 = load i32, ptr %list_capacity_ptr1592, align 4
  %list_needs_growth1594.not = icmp ult i32 %list_len1589, %list_capacity1593
  br i1 %list_needs_growth1594.not, label %list_grow_after1596, label %list_grow1595

list_grow1595:                                    ; preds = %list_table_grow_after1561
  %list_capacity_doubled1597 = shl i32 %list_capacity1593, 1
  %list_required_capacity1598 = add i32 %list_len1589, 1
  %list_new_capacity1600 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1597, i32 %list_required_capacity1598)
  %list_value_bytes1601 = shl i32 %list_new_capacity1600, 3
  %list_tag_bytes1602 = shl i32 %list_new_capacity1600, 2
  %old_list_values1607 = load ptr, ptr %list_value_base_slot1582, align 8
  %new_list_values1609 = tail call ptr @realloc(ptr %old_list_values1607, i32 %list_value_bytes1601)
  %new_list_tags1610 = tail call ptr @realloc(ptr %list_tags_alloc1580, i32 %list_tag_bytes1602)
  store ptr %new_list_values1609, ptr %list_value_base_slot1582, align 8
  store ptr %new_list_tags1610, ptr %list_tag_base_slot1584, align 8
  store i32 %list_new_capacity1600, ptr %list_capacity_ptr1592, align 4
  br label %list_grow_after1596

list_grow_after1596:                              ; preds = %list_grow1595, %list_table_grow_after1561
  %list_value_base_slot_base1612 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1613 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1612, i64 %25
  %list_value_base1614 = load ptr, ptr %list_value_base_slot1613, align 8
  %26 = sext i32 %list_len1589 to i64
  %list_value_ptr1615 = getelementptr inbounds double, ptr %list_value_base1614, i64 %26
  %list_tag_base_slot_base1616 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1617 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1616, i64 %25
  %list_tag_base1618 = load ptr, ptr %list_tag_base_slot1617, align 8
  %list_tag_ptr1619 = getelementptr inbounds i32, ptr %list_tag_base1618, i64 %26
  store double 0.000000e+00, ptr %list_value_ptr1615, align 8
  store i32 4, ptr %list_tag_ptr1619, align 4
  %list_len_inc1620 = add i32 %list_len1589, 1
  store i32 %list_len_inc1620, ptr %list_length_ptr1588, align 4
  %list_length_ptr_base1622 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1623 = getelementptr inbounds i32, ptr %list_length_ptr_base1622, i64 %25
  %list_len1624 = load i32, ptr %list_length_ptr1623, align 4
  %list_capacity_ptr_base1626 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1627 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1626, i64 %25
  %list_capacity1628 = load i32, ptr %list_capacity_ptr1627, align 4
  %list_needs_growth1629.not = icmp ult i32 %list_len1624, %list_capacity1628
  br i1 %list_needs_growth1629.not, label %list_grow_after1631, label %list_grow1630

list_grow1630:                                    ; preds = %list_grow_after1596
  %list_capacity_doubled1632 = shl i32 %list_capacity1628, 1
  %list_required_capacity1633 = add i32 %list_len1624, 1
  %list_new_capacity1635 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1632, i32 %list_required_capacity1633)
  %list_value_bytes1636 = shl i32 %list_new_capacity1635, 3
  %list_tag_bytes1637 = shl i32 %list_new_capacity1635, 2
  %old_list_values1642 = load ptr, ptr %list_value_base_slot1613, align 8
  %old_list_tags1643 = load ptr, ptr %list_tag_base_slot1617, align 8
  %new_list_values1644 = tail call ptr @realloc(ptr %old_list_values1642, i32 %list_value_bytes1636)
  %new_list_tags1645 = tail call ptr @realloc(ptr %old_list_tags1643, i32 %list_tag_bytes1637)
  store ptr %new_list_values1644, ptr %list_value_base_slot1613, align 8
  store ptr %new_list_tags1645, ptr %list_tag_base_slot1617, align 8
  store i32 %list_new_capacity1635, ptr %list_capacity_ptr1627, align 4
  br label %list_grow_after1631

list_grow_after1631:                              ; preds = %list_grow1630, %list_grow_after1596
  %list_value_base_slot_base1647 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1648 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1647, i64 %25
  %list_value_base1649 = load ptr, ptr %list_value_base_slot1648, align 8
  %27 = sext i32 %list_len1624 to i64
  %list_value_ptr1650 = getelementptr inbounds double, ptr %list_value_base1649, i64 %27
  %list_tag_base_slot_base1651 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1652 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1651, i64 %25
  %list_tag_base1653 = load ptr, ptr %list_tag_base_slot1652, align 8
  %list_tag_ptr1654 = getelementptr inbounds i32, ptr %list_tag_base1653, i64 %27
  store double 1.000000e+00, ptr %list_value_ptr1650, align 8
  store i32 4, ptr %list_tag_ptr1654, align 4
  %list_len_inc1655 = add i32 %list_len1624, 1
  store i32 %list_len_inc1655, ptr %list_length_ptr1623, align 4
  %dict_id = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id = add i32 %dict_id, 1
  store i32 %next_dict_id, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not = icmp ult i32 %dict_id, %dict_table_capacity
  br i1 %dict_table_needs_growth.not, label %dict_table_grow_after, label %dict_table_grow

dict_table_grow:                                  ; preds = %list_grow_after1631
  %dict_table_is_empty = icmp eq i32 %dict_table_capacity, 0
  %dict_table_doubled = shl i32 %dict_table_capacity, 1
  %dict_table_new_capacity = select i1 %dict_table_is_empty, i32 256, i32 %dict_table_doubled
  %dict_table_ptr_bytes = shl i32 %dict_table_new_capacity, 3
  %dict_table_i32_bytes = shl i32 %dict_table_new_capacity, 2
  %dict_table_old = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new = tail call ptr @realloc(ptr %dict_table_old, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new, ptr @pyib_dict_key_values, align 8
  %dict_table_old1678 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1679 = tail call ptr @realloc(ptr %dict_table_old1678, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1679, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1680 = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1681 = tail call ptr @realloc(ptr %dict_table_old1680, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1681, ptr @pyib_dict_values, align 8
  %dict_table_old1682 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1683 = tail call ptr @realloc(ptr %dict_table_old1682, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1683, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1684 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1685 = tail call ptr @realloc(ptr %dict_table_old1684, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new1685, ptr @pyib_dict_lengths, align 8
  %dict_table_old1686 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1687 = tail call ptr @realloc(ptr %dict_table_old1686, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new1687, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after

dict_table_grow_after:                            ; preds = %dict_table_grow, %list_grow_after1631
  %dict_length_ptr_base1688 = load ptr, ptr @pyib_dict_lengths, align 8
  %28 = sext i32 %dict_id to i64
  %dict_length_ptr1689 = getelementptr inbounds i32, ptr %dict_length_ptr_base1688, i64 %28
  store i32 0, ptr %dict_length_ptr1689, align 4
  %dict_capacity_ptr_base = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr = getelementptr inbounds i32, ptr %dict_capacity_ptr_base, i64 %28
  store i32 8, ptr %dict_capacity_ptr, align 4
  %dict_key_values_alloc = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_values_alloc = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1690 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1691 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1690, i64 %28
  store ptr %dict_key_values_alloc, ptr %dict_key_values_slot1691, align 8
  %dict_key_tags_slot_base1692 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1693 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1692, i64 %28
  store ptr %dict_key_tags_alloc, ptr %dict_key_tags_slot1693, align 8
  %dict_values_slot_base1694 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1695 = getelementptr inbounds ptr, ptr %dict_values_slot_base1694, i64 %28
  store ptr %dict_values_alloc, ptr %dict_values_slot1695, align 8
  %dict_value_tags_slot_base1696 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1697 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1696, i64 %28
  store ptr %dict_value_tags_alloc, ptr %dict_value_tags_slot1697, align 8
  %list_value_base_slot_base1699 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1700 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1699, i64 %25
  %list_value_base1701 = load ptr, ptr %list_value_base_slot1700, align 8
  %list_tag_base_slot_base1703 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1704 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1703, i64 %25
  %list_tag_base1705 = load ptr, ptr %list_tag_base_slot1704, align 8
  %list_value1707 = load double, ptr %list_value_base1701, align 8
  %list_tag1708 = load i32, ptr %list_tag_base1705, align 4
  %dict_length_ptr_base1709 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1710 = getelementptr inbounds i32, ptr %dict_length_ptr_base1709, i64 %28
  %dict_len1711 = load i32, ptr %dict_length_ptr1710, align 4
  %dict_find_keep_going2404.not = icmp eq i32 %dict_len1711, 0
  br i1 %dict_find_keep_going2404.not, label %dict_find_after, label %dict_find_body.lr.ph

dict_find_body.lr.ph:                             ; preds = %dict_table_grow_after
  %dict_key_values_base1715 = load ptr, ptr %dict_key_values_slot1691, align 8
  %dict_key_tags_base1719 = load ptr, ptr %dict_key_tags_slot1693, align 8
  %xtraiter = and i32 %dict_len1711, 1
  %29 = icmp eq i32 %dict_len1711, 1
  br i1 %29, label %dict_find_after.loopexit.unr-lcssa, label %dict_find_body.lr.ph.new

dict_find_body.lr.ph.new:                         ; preds = %dict_find_body.lr.ph
  %unroll_iter = and i32 %dict_len1711, -2
  br label %dict_find_body

dict_find_body:                                   ; preds = %dict_find_body, %dict_find_body.lr.ph.new
  %dict_find_next24022406 = phi i32 [ 0, %dict_find_body.lr.ph.new ], [ %dict_find_next.1, %dict_find_body ]
  %dict_find_next_result24032405 = phi i32 [ -1, %dict_find_body.lr.ph.new ], [ %dict_find_next_result.1, %dict_find_body ]
  %niter = phi i32 [ 0, %dict_find_body.lr.ph.new ], [ %niter.next.1, %dict_find_body ]
  %dict_find_not_found_yet = icmp eq i32 %dict_find_next_result24032405, -1
  %30 = sext i32 %dict_find_next24022406 to i64
  %dict_key_value_ptr1716 = getelementptr inbounds double, ptr %dict_key_values_base1715, i64 %30
  %dict_key_value = load double, ptr %dict_key_value_ptr1716, align 8
  %dict_key_tag_ptr1720 = getelementptr inbounds i32, ptr %dict_key_tags_base1719, i64 %30
  %dict_key_tag = load i32, ptr %dict_key_tag_ptr1720, align 4
  %value_tag_eq = icmp eq i32 %dict_key_tag, %list_tag1708
  %value_eq = fcmp oeq double %dict_key_value, %list_value1707
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %dict_find_should_store = and i1 %dict_find_not_found_yet, %runtime_eq
  %dict_find_next_result = select i1 %dict_find_should_store, i32 %dict_find_next24022406, i32 %dict_find_next_result24032405
  %dict_find_next = or disjoint i32 %dict_find_next24022406, 1
  %dict_find_not_found_yet.1 = icmp eq i32 %dict_find_next_result, -1
  %31 = sext i32 %dict_find_next to i64
  %dict_key_value_ptr1716.1 = getelementptr inbounds double, ptr %dict_key_values_base1715, i64 %31
  %dict_key_value.1 = load double, ptr %dict_key_value_ptr1716.1, align 8
  %dict_key_tag_ptr1720.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1719, i64 %31
  %dict_key_tag.1 = load i32, ptr %dict_key_tag_ptr1720.1, align 4
  %value_tag_eq.1 = icmp eq i32 %dict_key_tag.1, %list_tag1708
  %value_eq.1 = fcmp oeq double %dict_key_value.1, %list_value1707
  %runtime_eq.1 = and i1 %value_eq.1, %value_tag_eq.1
  %dict_find_should_store.1 = and i1 %dict_find_not_found_yet.1, %runtime_eq.1
  %dict_find_next_result.1 = select i1 %dict_find_should_store.1, i32 %dict_find_next, i32 %dict_find_next_result
  %dict_find_next.1 = add nuw i32 %dict_find_next24022406, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.loopexit.unr-lcssa, label %dict_find_body

dict_find_after.loopexit.unr-lcssa:               ; preds = %dict_find_body, %dict_find_body.lr.ph
  %dict_find_next_result.lcssa.ph = phi i32 [ undef, %dict_find_body.lr.ph ], [ %dict_find_next_result.1, %dict_find_body ]
  %dict_find_next24022406.unr = phi i32 [ 0, %dict_find_body.lr.ph ], [ %dict_find_next.1, %dict_find_body ]
  %dict_find_next_result24032405.unr = phi i32 [ -1, %dict_find_body.lr.ph ], [ %dict_find_next_result.1, %dict_find_body ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after, label %dict_find_body.epil

dict_find_body.epil:                              ; preds = %dict_find_after.loopexit.unr-lcssa
  %dict_find_not_found_yet.epil = icmp eq i32 %dict_find_next_result24032405.unr, -1
  %32 = sext i32 %dict_find_next24022406.unr to i64
  %dict_key_value_ptr1716.epil = getelementptr inbounds double, ptr %dict_key_values_base1715, i64 %32
  %dict_key_value.epil = load double, ptr %dict_key_value_ptr1716.epil, align 8
  %dict_key_tag_ptr1720.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1719, i64 %32
  %dict_key_tag.epil = load i32, ptr %dict_key_tag_ptr1720.epil, align 4
  %value_tag_eq.epil = icmp eq i32 %dict_key_tag.epil, %list_tag1708
  %value_eq.epil = fcmp oeq double %dict_key_value.epil, %list_value1707
  %runtime_eq.epil = and i1 %value_eq.epil, %value_tag_eq.epil
  %dict_find_should_store.epil = and i1 %dict_find_not_found_yet.epil, %runtime_eq.epil
  %dict_find_next_result.epil = select i1 %dict_find_should_store.epil, i32 %dict_find_next24022406.unr, i32 %dict_find_next_result24032405.unr
  br label %dict_find_after

dict_find_after:                                  ; preds = %dict_find_body.epil, %dict_find_after.loopexit.unr-lcssa, %dict_table_grow_after
  %dict_find_next_result2403.lcssa = phi i32 [ -1, %dict_table_grow_after ], [ %dict_find_next_result.lcssa.ph, %dict_find_after.loopexit.unr-lcssa ], [ %dict_find_next_result.epil, %dict_find_body.epil ]
  %dict_not_found = icmp eq i32 %dict_find_next_result2403.lcssa, -1
  %dict_capacity_ptr_base1723 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1724 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1723, i64 %28
  %dict_capacity = load i32, ptr %dict_capacity_ptr1724, align 4
  %dict_needs_growth.not = icmp ult i32 %dict_len1711, %dict_capacity
  br i1 %dict_needs_growth.not, label %dict_grow_after, label %dict_grow

dict_grow:                                        ; preds = %dict_find_after
  %dict_capacity_doubled = shl i32 %dict_capacity, 1
  %dict_value_bytes = shl i32 %dict_capacity, 4
  %dict_tag_bytes = shl i32 %dict_capacity, 3
  %dict_key_values = load ptr, ptr %dict_key_values_slot1691, align 8
  %dict_key_values1733 = tail call ptr @realloc(ptr %dict_key_values, i32 %dict_value_bytes)
  store ptr %dict_key_values1733, ptr %dict_key_values_slot1691, align 8
  %dict_key_tags = load ptr, ptr %dict_key_tags_slot1693, align 8
  %dict_key_tags1734 = tail call ptr @realloc(ptr %dict_key_tags, i32 %dict_tag_bytes)
  store ptr %dict_key_tags1734, ptr %dict_key_tags_slot1693, align 8
  %dict_values = load ptr, ptr %dict_values_slot1695, align 8
  %dict_values1735 = tail call ptr @realloc(ptr %dict_values, i32 %dict_value_bytes)
  store ptr %dict_values1735, ptr %dict_values_slot1695, align 8
  %dict_value_tags = load ptr, ptr %dict_value_tags_slot1697, align 8
  %dict_value_tags1736 = tail call ptr @realloc(ptr %dict_value_tags, i32 %dict_tag_bytes)
  store ptr %dict_value_tags1736, ptr %dict_value_tags_slot1697, align 8
  store i32 %dict_capacity_doubled, ptr %dict_capacity_ptr1724, align 4
  br label %dict_grow_after

dict_grow_after:                                  ; preds = %dict_grow, %dict_find_after
  %dict_store_index = select i1 %dict_not_found, i32 %dict_len1711, i32 %dict_find_next_result2403.lcssa
  %dict_key_values_slot_base1737 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1738 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1737, i64 %28
  %dict_key_values_base1739 = load ptr, ptr %dict_key_values_slot1738, align 8
  %33 = sext i32 %dict_store_index to i64
  %dict_key_value_ptr1740 = getelementptr inbounds double, ptr %dict_key_values_base1739, i64 %33
  store double %list_value1707, ptr %dict_key_value_ptr1740, align 8
  %dict_key_tags_slot_base1741 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1742 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1741, i64 %28
  %dict_key_tags_base1743 = load ptr, ptr %dict_key_tags_slot1742, align 8
  %dict_key_tag_ptr1744 = getelementptr inbounds i32, ptr %dict_key_tags_base1743, i64 %33
  store i32 %list_tag1708, ptr %dict_key_tag_ptr1744, align 4
  %dict_values_slot_base1745 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1746 = getelementptr inbounds ptr, ptr %dict_values_slot_base1745, i64 %28
  %dict_values_base1747 = load ptr, ptr %dict_values_slot1746, align 8
  %dict_value_ptr1748 = getelementptr inbounds double, ptr %dict_values_base1747, i64 %33
  store double %iter_next150924302437, ptr %dict_value_ptr1748, align 8
  %dict_value_tags_slot_base1749 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1750 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1749, i64 %28
  %dict_value_tags_base1751 = load ptr, ptr %dict_value_tags_slot1750, align 8
  %dict_value_tag_ptr1752 = getelementptr inbounds i32, ptr %dict_value_tags_base1751, i64 %33
  store i32 0, ptr %dict_value_tag_ptr1752, align 4
  %dict_len_inc = zext i1 %dict_not_found to i32
  %dict_next_len = add i32 %dict_len1711, %dict_len_inc
  store i32 %dict_next_len, ptr %dict_length_ptr1710, align 4
  %list_value_base_slot_base1754 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1755 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1754, i64 %25
  %list_value_base1756 = load ptr, ptr %list_value_base_slot1755, align 8
  %list_value_ptr1757 = getelementptr inbounds double, ptr %list_value_base1756, i64 1
  %list_tag_base_slot_base1758 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1759 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1758, i64 %25
  %list_tag_base1760 = load ptr, ptr %list_tag_base_slot1759, align 8
  %list_tag_ptr1761 = getelementptr inbounds i32, ptr %list_tag_base1760, i64 1
  %list_value1762 = load double, ptr %list_value_ptr1757, align 8
  %list_tag1763 = load i32, ptr %list_tag_ptr1761, align 4
  %dict_length_ptr_base1765 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1766 = getelementptr inbounds i32, ptr %dict_length_ptr_base1765, i64 %28
  %dict_len1767 = load i32, ptr %dict_length_ptr1766, align 4
  %dict_find_keep_going17742411.not = icmp eq i32 %dict_len1767, 0
  br i1 %dict_find_keep_going17742411.not, label %dict_find_after1772, label %dict_find_body1771.lr.ph

dict_find_body1771.lr.ph:                         ; preds = %dict_grow_after
  %dict_key_values_base1780 = load ptr, ptr %dict_key_values_slot1738, align 8
  %dict_key_tags_base1785 = load ptr, ptr %dict_key_tags_slot1742, align 8
  %xtraiter2 = and i32 %dict_len1767, 1
  %34 = icmp eq i32 %dict_len1767, 1
  br i1 %34, label %dict_find_after1772.loopexit.unr-lcssa, label %dict_find_body1771.lr.ph.new

dict_find_body1771.lr.ph.new:                     ; preds = %dict_find_body1771.lr.ph
  %unroll_iter5 = and i32 %dict_len1767, -2
  br label %dict_find_body1771

dict_find_body1771:                               ; preds = %dict_find_body1771, %dict_find_body1771.lr.ph.new
  %dict_find_next179424092413 = phi i32 [ 0, %dict_find_body1771.lr.ph.new ], [ %dict_find_next1794.1, %dict_find_body1771 ]
  %dict_find_next_result179224102412 = phi i32 [ -1, %dict_find_body1771.lr.ph.new ], [ %dict_find_next_result1792.1, %dict_find_body1771 ]
  %niter6 = phi i32 [ 0, %dict_find_body1771.lr.ph.new ], [ %niter6.next.1, %dict_find_body1771 ]
  %dict_find_not_found_yet1777 = icmp eq i32 %dict_find_next_result179224102412, -1
  %35 = sext i32 %dict_find_next179424092413 to i64
  %dict_key_value_ptr1781 = getelementptr inbounds double, ptr %dict_key_values_base1780, i64 %35
  %dict_key_value1782 = load double, ptr %dict_key_value_ptr1781, align 8
  %dict_key_tag_ptr1786 = getelementptr inbounds i32, ptr %dict_key_tags_base1785, i64 %35
  %dict_key_tag1787 = load i32, ptr %dict_key_tag_ptr1786, align 4
  %value_tag_eq1788 = icmp eq i32 %dict_key_tag1787, %list_tag1763
  %value_eq1789 = fcmp oeq double %dict_key_value1782, %list_value1762
  %runtime_eq1790 = and i1 %value_eq1789, %value_tag_eq1788
  %dict_find_should_store1791 = and i1 %dict_find_not_found_yet1777, %runtime_eq1790
  %dict_find_next_result1792 = select i1 %dict_find_should_store1791, i32 %dict_find_next179424092413, i32 %dict_find_next_result179224102412
  %dict_find_next1794 = or disjoint i32 %dict_find_next179424092413, 1
  %dict_find_not_found_yet1777.1 = icmp eq i32 %dict_find_next_result1792, -1
  %36 = sext i32 %dict_find_next1794 to i64
  %dict_key_value_ptr1781.1 = getelementptr inbounds double, ptr %dict_key_values_base1780, i64 %36
  %dict_key_value1782.1 = load double, ptr %dict_key_value_ptr1781.1, align 8
  %dict_key_tag_ptr1786.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1785, i64 %36
  %dict_key_tag1787.1 = load i32, ptr %dict_key_tag_ptr1786.1, align 4
  %value_tag_eq1788.1 = icmp eq i32 %dict_key_tag1787.1, %list_tag1763
  %value_eq1789.1 = fcmp oeq double %dict_key_value1782.1, %list_value1762
  %runtime_eq1790.1 = and i1 %value_eq1789.1, %value_tag_eq1788.1
  %dict_find_should_store1791.1 = and i1 %dict_find_not_found_yet1777.1, %runtime_eq1790.1
  %dict_find_next_result1792.1 = select i1 %dict_find_should_store1791.1, i32 %dict_find_next1794, i32 %dict_find_next_result1792
  %dict_find_next1794.1 = add nuw i32 %dict_find_next179424092413, 2
  %niter6.next.1 = add i32 %niter6, 2
  %niter6.ncmp.1.not = icmp eq i32 %niter6.next.1, %unroll_iter5
  br i1 %niter6.ncmp.1.not, label %dict_find_after1772.loopexit.unr-lcssa, label %dict_find_body1771

dict_find_after1772.loopexit.unr-lcssa:           ; preds = %dict_find_body1771, %dict_find_body1771.lr.ph
  %dict_find_next_result1792.lcssa.ph = phi i32 [ undef, %dict_find_body1771.lr.ph ], [ %dict_find_next_result1792.1, %dict_find_body1771 ]
  %dict_find_next179424092413.unr = phi i32 [ 0, %dict_find_body1771.lr.ph ], [ %dict_find_next1794.1, %dict_find_body1771 ]
  %dict_find_next_result179224102412.unr = phi i32 [ -1, %dict_find_body1771.lr.ph ], [ %dict_find_next_result1792.1, %dict_find_body1771 ]
  %lcmp.mod3.not = icmp eq i32 %xtraiter2, 0
  br i1 %lcmp.mod3.not, label %dict_find_after1772, label %dict_find_body1771.epil

dict_find_body1771.epil:                          ; preds = %dict_find_after1772.loopexit.unr-lcssa
  %dict_find_not_found_yet1777.epil = icmp eq i32 %dict_find_next_result179224102412.unr, -1
  %37 = sext i32 %dict_find_next179424092413.unr to i64
  %dict_key_value_ptr1781.epil = getelementptr inbounds double, ptr %dict_key_values_base1780, i64 %37
  %dict_key_value1782.epil = load double, ptr %dict_key_value_ptr1781.epil, align 8
  %dict_key_tag_ptr1786.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1785, i64 %37
  %dict_key_tag1787.epil = load i32, ptr %dict_key_tag_ptr1786.epil, align 4
  %value_tag_eq1788.epil = icmp eq i32 %dict_key_tag1787.epil, %list_tag1763
  %value_eq1789.epil = fcmp oeq double %dict_key_value1782.epil, %list_value1762
  %runtime_eq1790.epil = and i1 %value_eq1789.epil, %value_tag_eq1788.epil
  %dict_find_should_store1791.epil = and i1 %dict_find_not_found_yet1777.epil, %runtime_eq1790.epil
  %dict_find_next_result1792.epil = select i1 %dict_find_should_store1791.epil, i32 %dict_find_next179424092413.unr, i32 %dict_find_next_result179224102412.unr
  br label %dict_find_after1772

dict_find_after1772:                              ; preds = %dict_find_body1771.epil, %dict_find_after1772.loopexit.unr-lcssa, %dict_grow_after
  %dict_find_next_result17922410.lcssa = phi i32 [ -1, %dict_grow_after ], [ %dict_find_next_result1792.lcssa.ph, %dict_find_after1772.loopexit.unr-lcssa ], [ %dict_find_next_result1792.epil, %dict_find_body1771.epil ]
  %dict_not_found1796 = icmp eq i32 %dict_find_next_result17922410.lcssa, -1
  %dict_capacity_ptr_base1797 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1798 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1797, i64 %28
  %dict_capacity1799 = load i32, ptr %dict_capacity_ptr1798, align 4
  %dict_needs_growth1800.not = icmp ult i32 %dict_len1767, %dict_capacity1799
  br i1 %dict_needs_growth1800.not, label %dict_grow_after1802, label %dict_grow1801

dict_grow1801:                                    ; preds = %dict_find_after1772
  %dict_capacity_doubled1803 = shl i32 %dict_capacity1799, 1
  %dict_value_bytes1804 = shl i32 %dict_capacity1799, 4
  %dict_tag_bytes1805 = shl i32 %dict_capacity1799, 3
  %dict_key_values1814 = load ptr, ptr %dict_key_values_slot1738, align 8
  %dict_key_values1815 = tail call ptr @realloc(ptr %dict_key_values1814, i32 %dict_value_bytes1804)
  store ptr %dict_key_values1815, ptr %dict_key_values_slot1738, align 8
  %dict_key_tags1816 = load ptr, ptr %dict_key_tags_slot1742, align 8
  %dict_key_tags1817 = tail call ptr @realloc(ptr %dict_key_tags1816, i32 %dict_tag_bytes1805)
  store ptr %dict_key_tags1817, ptr %dict_key_tags_slot1742, align 8
  %dict_values1818 = load ptr, ptr %dict_values_slot1746, align 8
  %dict_values1819 = tail call ptr @realloc(ptr %dict_values1818, i32 %dict_value_bytes1804)
  store ptr %dict_values1819, ptr %dict_values_slot1746, align 8
  %dict_value_tags1820 = load ptr, ptr %dict_value_tags_slot1750, align 8
  %dict_value_tags1821 = tail call ptr @realloc(ptr %dict_value_tags1820, i32 %dict_tag_bytes1805)
  store ptr %dict_value_tags1821, ptr %dict_value_tags_slot1750, align 8
  store i32 %dict_capacity_doubled1803, ptr %dict_capacity_ptr1798, align 4
  br label %dict_grow_after1802

dict_grow_after1802:                              ; preds = %dict_grow1801, %dict_find_after1772
  %dict_store_index1822 = select i1 %dict_not_found1796, i32 %dict_len1767, i32 %dict_find_next_result17922410.lcssa
  %dict_key_values_slot_base1823 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1824 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1823, i64 %28
  %dict_key_values_base1825 = load ptr, ptr %dict_key_values_slot1824, align 8
  %38 = sext i32 %dict_store_index1822 to i64
  %dict_key_value_ptr1826 = getelementptr inbounds double, ptr %dict_key_values_base1825, i64 %38
  store double %list_value1762, ptr %dict_key_value_ptr1826, align 8
  %dict_key_tags_slot_base1827 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1828 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1827, i64 %28
  %dict_key_tags_base1829 = load ptr, ptr %dict_key_tags_slot1828, align 8
  %dict_key_tag_ptr1830 = getelementptr inbounds i32, ptr %dict_key_tags_base1829, i64 %38
  store i32 %list_tag1763, ptr %dict_key_tag_ptr1830, align 4
  %dict_values_slot_base1831 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1832 = getelementptr inbounds ptr, ptr %dict_values_slot_base1831, i64 %28
  %dict_values_base1833 = load ptr, ptr %dict_values_slot1832, align 8
  %dict_value_ptr1834 = getelementptr inbounds double, ptr %dict_values_base1833, i64 %38
  store double %fmul, ptr %dict_value_ptr1834, align 8
  %dict_value_tags_slot_base1835 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1836 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1835, i64 %28
  %dict_value_tags_base1837 = load ptr, ptr %dict_value_tags_slot1836, align 8
  %dict_value_tag_ptr1838 = getelementptr inbounds i32, ptr %dict_value_tags_base1837, i64 %38
  store i32 0, ptr %dict_value_tag_ptr1838, align 4
  %dict_len_inc1839 = zext i1 %dict_not_found1796 to i32
  %dict_next_len1840 = add i32 %dict_len1767, %dict_len_inc1839
  store i32 %dict_next_len1840, ptr %dict_length_ptr1766, align 4
  %dict_length_ptr_base1880 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1881 = getelementptr inbounds i32, ptr %dict_length_ptr_base1880, i64 %28
  %dict_len1882 = load i32, ptr %dict_length_ptr1881, align 4
  %dict_find_keep_going18892418.not = icmp eq i32 %dict_len1882, 0
  br i1 %dict_find_keep_going18892418.not, label %dict_find_after1887, label %dict_find_body1886.lr.ph

dict_find_body1886.lr.ph:                         ; preds = %dict_grow_after1802
  %dict_key_values_base1895 = load ptr, ptr %dict_key_values_slot1824, align 8
  %dict_key_tags_base1900 = load ptr, ptr %dict_key_tags_slot1828, align 8
  %xtraiter7 = and i32 %dict_len1882, 1
  %39 = icmp eq i32 %dict_len1882, 1
  br i1 %39, label %dict_find_after1887.loopexit.unr-lcssa, label %dict_find_body1886.lr.ph.new

dict_find_body1886.lr.ph.new:                     ; preds = %dict_find_body1886.lr.ph
  %unroll_iter10 = and i32 %dict_len1882, -2
  br label %dict_find_body1886

dict_find_body1886:                               ; preds = %dict_find_body1886, %dict_find_body1886.lr.ph.new
  %dict_find_next190924162420 = phi i32 [ 0, %dict_find_body1886.lr.ph.new ], [ %dict_find_next1909.1, %dict_find_body1886 ]
  %dict_find_next_result190724172419 = phi i32 [ -1, %dict_find_body1886.lr.ph.new ], [ %dict_find_next_result1907.1, %dict_find_body1886 ]
  %niter11 = phi i32 [ 0, %dict_find_body1886.lr.ph.new ], [ %niter11.next.1, %dict_find_body1886 ]
  %dict_find_not_found_yet1892 = icmp eq i32 %dict_find_next_result190724172419, -1
  %40 = sext i32 %dict_find_next190924162420 to i64
  %dict_key_value_ptr1896 = getelementptr inbounds double, ptr %dict_key_values_base1895, i64 %40
  %dict_key_value1897 = load double, ptr %dict_key_value_ptr1896, align 8
  %dict_key_tag_ptr1901 = getelementptr inbounds i32, ptr %dict_key_tags_base1900, i64 %40
  %dict_key_tag1902 = load i32, ptr %dict_key_tag_ptr1901, align 4
  %value_tag_eq1903 = icmp eq i32 %dict_key_tag1902, 4
  %value_eq1904 = fcmp oeq double %dict_key_value1897, 0.000000e+00
  %runtime_eq1905 = and i1 %value_eq1904, %value_tag_eq1903
  %dict_find_should_store1906 = and i1 %dict_find_not_found_yet1892, %runtime_eq1905
  %dict_find_next_result1907 = select i1 %dict_find_should_store1906, i32 %dict_find_next190924162420, i32 %dict_find_next_result190724172419
  %dict_find_next1909 = or disjoint i32 %dict_find_next190924162420, 1
  %dict_find_not_found_yet1892.1 = icmp eq i32 %dict_find_next_result1907, -1
  %41 = sext i32 %dict_find_next1909 to i64
  %dict_key_value_ptr1896.1 = getelementptr inbounds double, ptr %dict_key_values_base1895, i64 %41
  %dict_key_value1897.1 = load double, ptr %dict_key_value_ptr1896.1, align 8
  %dict_key_tag_ptr1901.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1900, i64 %41
  %dict_key_tag1902.1 = load i32, ptr %dict_key_tag_ptr1901.1, align 4
  %value_tag_eq1903.1 = icmp eq i32 %dict_key_tag1902.1, 4
  %value_eq1904.1 = fcmp oeq double %dict_key_value1897.1, 0.000000e+00
  %runtime_eq1905.1 = and i1 %value_eq1904.1, %value_tag_eq1903.1
  %dict_find_should_store1906.1 = and i1 %dict_find_not_found_yet1892.1, %runtime_eq1905.1
  %dict_find_next_result1907.1 = select i1 %dict_find_should_store1906.1, i32 %dict_find_next1909, i32 %dict_find_next_result1907
  %dict_find_next1909.1 = add nuw i32 %dict_find_next190924162420, 2
  %niter11.next.1 = add i32 %niter11, 2
  %niter11.ncmp.1.not = icmp eq i32 %niter11.next.1, %unroll_iter10
  br i1 %niter11.ncmp.1.not, label %dict_find_after1887.loopexit.unr-lcssa, label %dict_find_body1886

dict_find_after1887.loopexit.unr-lcssa:           ; preds = %dict_find_body1886, %dict_find_body1886.lr.ph
  %dict_find_next_result1907.lcssa.ph = phi i32 [ undef, %dict_find_body1886.lr.ph ], [ %dict_find_next_result1907.1, %dict_find_body1886 ]
  %dict_find_next190924162420.unr = phi i32 [ 0, %dict_find_body1886.lr.ph ], [ %dict_find_next1909.1, %dict_find_body1886 ]
  %dict_find_next_result190724172419.unr = phi i32 [ -1, %dict_find_body1886.lr.ph ], [ %dict_find_next_result1907.1, %dict_find_body1886 ]
  %lcmp.mod8.not = icmp eq i32 %xtraiter7, 0
  br i1 %lcmp.mod8.not, label %dict_find_after1887, label %dict_find_body1886.epil

dict_find_body1886.epil:                          ; preds = %dict_find_after1887.loopexit.unr-lcssa
  %dict_find_not_found_yet1892.epil = icmp eq i32 %dict_find_next_result190724172419.unr, -1
  %42 = sext i32 %dict_find_next190924162420.unr to i64
  %dict_key_value_ptr1896.epil = getelementptr inbounds double, ptr %dict_key_values_base1895, i64 %42
  %dict_key_value1897.epil = load double, ptr %dict_key_value_ptr1896.epil, align 8
  %dict_key_tag_ptr1901.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1900, i64 %42
  %dict_key_tag1902.epil = load i32, ptr %dict_key_tag_ptr1901.epil, align 4
  %value_tag_eq1903.epil = icmp eq i32 %dict_key_tag1902.epil, 4
  %value_eq1904.epil = fcmp oeq double %dict_key_value1897.epil, 0.000000e+00
  %runtime_eq1905.epil = and i1 %value_eq1904.epil, %value_tag_eq1903.epil
  %dict_find_should_store1906.epil = and i1 %dict_find_not_found_yet1892.epil, %runtime_eq1905.epil
  %dict_find_next_result1907.epil = select i1 %dict_find_should_store1906.epil, i32 %dict_find_next190924162420.unr, i32 %dict_find_next_result190724172419.unr
  br label %dict_find_after1887

dict_find_after1887:                              ; preds = %dict_find_body1886.epil, %dict_find_after1887.loopexit.unr-lcssa, %dict_grow_after1802
  %dict_find_next_result19072417.lcssa = phi i32 [ -1, %dict_grow_after1802 ], [ %dict_find_next_result1907.lcssa.ph, %dict_find_after1887.loopexit.unr-lcssa ], [ %dict_find_next_result1907.epil, %dict_find_body1886.epil ]
  %dict_values_base1913 = load ptr, ptr %dict_values_slot1832, align 8
  %43 = sext i32 %dict_find_next_result19072417.lcssa to i64
  %dict_value_ptr1914 = getelementptr inbounds double, ptr %dict_values_base1913, i64 %43
  %dict_value = load double, ptr %dict_value_ptr1914, align 8
  %dict_find_keep_going19562425.not = icmp eq i32 %dict_len1882, 0
  br i1 %dict_find_keep_going19562425.not, label %dict_find_after1954, label %dict_find_body1953.lr.ph

dict_find_body1953.lr.ph:                         ; preds = %dict_find_after1887
  %dict_key_values_base1962 = load ptr, ptr %dict_key_values_slot1824, align 8
  %dict_key_tags_base1967 = load ptr, ptr %dict_key_tags_slot1828, align 8
  %xtraiter12 = and i32 %dict_len1882, 1
  %44 = icmp eq i32 %dict_len1882, 1
  br i1 %44, label %dict_find_after1954.loopexit.unr-lcssa, label %dict_find_body1953.lr.ph.new

dict_find_body1953.lr.ph.new:                     ; preds = %dict_find_body1953.lr.ph
  %unroll_iter15 = and i32 %dict_len1882, -2
  br label %dict_find_body1953

dict_find_body1953:                               ; preds = %dict_find_body1953, %dict_find_body1953.lr.ph.new
  %dict_find_next197624232427 = phi i32 [ 0, %dict_find_body1953.lr.ph.new ], [ %dict_find_next1976.1, %dict_find_body1953 ]
  %dict_find_next_result197424242426 = phi i32 [ -1, %dict_find_body1953.lr.ph.new ], [ %dict_find_next_result1974.1, %dict_find_body1953 ]
  %niter16 = phi i32 [ 0, %dict_find_body1953.lr.ph.new ], [ %niter16.next.1, %dict_find_body1953 ]
  %dict_find_not_found_yet1959 = icmp eq i32 %dict_find_next_result197424242426, -1
  %45 = sext i32 %dict_find_next197624232427 to i64
  %dict_key_value_ptr1963 = getelementptr inbounds double, ptr %dict_key_values_base1962, i64 %45
  %dict_key_value1964 = load double, ptr %dict_key_value_ptr1963, align 8
  %dict_key_tag_ptr1968 = getelementptr inbounds i32, ptr %dict_key_tags_base1967, i64 %45
  %dict_key_tag1969 = load i32, ptr %dict_key_tag_ptr1968, align 4
  %value_tag_eq1970 = icmp eq i32 %dict_key_tag1969, 4
  %value_eq1971 = fcmp oeq double %dict_key_value1964, 1.000000e+00
  %runtime_eq1972 = and i1 %value_eq1971, %value_tag_eq1970
  %dict_find_should_store1973 = and i1 %dict_find_not_found_yet1959, %runtime_eq1972
  %dict_find_next_result1974 = select i1 %dict_find_should_store1973, i32 %dict_find_next197624232427, i32 %dict_find_next_result197424242426
  %dict_find_next1976 = or disjoint i32 %dict_find_next197624232427, 1
  %dict_find_not_found_yet1959.1 = icmp eq i32 %dict_find_next_result1974, -1
  %46 = sext i32 %dict_find_next1976 to i64
  %dict_key_value_ptr1963.1 = getelementptr inbounds double, ptr %dict_key_values_base1962, i64 %46
  %dict_key_value1964.1 = load double, ptr %dict_key_value_ptr1963.1, align 8
  %dict_key_tag_ptr1968.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1967, i64 %46
  %dict_key_tag1969.1 = load i32, ptr %dict_key_tag_ptr1968.1, align 4
  %value_tag_eq1970.1 = icmp eq i32 %dict_key_tag1969.1, 4
  %value_eq1971.1 = fcmp oeq double %dict_key_value1964.1, 1.000000e+00
  %runtime_eq1972.1 = and i1 %value_eq1971.1, %value_tag_eq1970.1
  %dict_find_should_store1973.1 = and i1 %dict_find_not_found_yet1959.1, %runtime_eq1972.1
  %dict_find_next_result1974.1 = select i1 %dict_find_should_store1973.1, i32 %dict_find_next1976, i32 %dict_find_next_result1974
  %dict_find_next1976.1 = add nuw i32 %dict_find_next197624232427, 2
  %niter16.next.1 = add i32 %niter16, 2
  %niter16.ncmp.1.not = icmp eq i32 %niter16.next.1, %unroll_iter15
  br i1 %niter16.ncmp.1.not, label %dict_find_after1954.loopexit.unr-lcssa, label %dict_find_body1953

dict_find_after1954.loopexit.unr-lcssa:           ; preds = %dict_find_body1953, %dict_find_body1953.lr.ph
  %dict_find_next_result1974.lcssa.ph = phi i32 [ undef, %dict_find_body1953.lr.ph ], [ %dict_find_next_result1974.1, %dict_find_body1953 ]
  %dict_find_next197624232427.unr = phi i32 [ 0, %dict_find_body1953.lr.ph ], [ %dict_find_next1976.1, %dict_find_body1953 ]
  %dict_find_next_result197424242426.unr = phi i32 [ -1, %dict_find_body1953.lr.ph ], [ %dict_find_next_result1974.1, %dict_find_body1953 ]
  %lcmp.mod13.not = icmp eq i32 %xtraiter12, 0
  br i1 %lcmp.mod13.not, label %dict_find_after1954, label %dict_find_body1953.epil

dict_find_body1953.epil:                          ; preds = %dict_find_after1954.loopexit.unr-lcssa
  %dict_find_not_found_yet1959.epil = icmp eq i32 %dict_find_next_result197424242426.unr, -1
  %47 = sext i32 %dict_find_next197624232427.unr to i64
  %dict_key_value_ptr1963.epil = getelementptr inbounds double, ptr %dict_key_values_base1962, i64 %47
  %dict_key_value1964.epil = load double, ptr %dict_key_value_ptr1963.epil, align 8
  %dict_key_tag_ptr1968.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1967, i64 %47
  %dict_key_tag1969.epil = load i32, ptr %dict_key_tag_ptr1968.epil, align 4
  %value_tag_eq1970.epil = icmp eq i32 %dict_key_tag1969.epil, 4
  %value_eq1971.epil = fcmp oeq double %dict_key_value1964.epil, 1.000000e+00
  %runtime_eq1972.epil = and i1 %value_eq1971.epil, %value_tag_eq1970.epil
  %dict_find_should_store1973.epil = and i1 %dict_find_not_found_yet1959.epil, %runtime_eq1972.epil
  %dict_find_next_result1974.epil = select i1 %dict_find_should_store1973.epil, i32 %dict_find_next197624232427.unr, i32 %dict_find_next_result197424242426.unr
  br label %dict_find_after1954

dict_find_after1954:                              ; preds = %dict_find_body1953.epil, %dict_find_after1954.loopexit.unr-lcssa, %dict_find_after1887
  %dict_find_next_result19742424.lcssa = phi i32 [ -1, %dict_find_after1887 ], [ %dict_find_next_result1974.lcssa.ph, %dict_find_after1954.loopexit.unr-lcssa ], [ %dict_find_next_result1974.epil, %dict_find_body1953.epil ]
  %48 = sext i32 %dict_find_next_result19742424.lcssa to i64
  %dict_value_ptr1981 = getelementptr inbounds double, ptr %dict_values_base1913, i64 %48
  %dict_value1986 = load double, ptr %dict_value_ptr1981, align 8
  %fadd2004 = fadd double %dict_value, %dict_value1986
  %fadd2021 = fadd double %d_sum_ptr.02438, %fadd2004
  %iter_end1503 = load double, ptr %iter364_end, align 8
  %iter_step1504 = load double, ptr %iter364_step, align 8
  %iter_step_positive1505 = fcmp ogt double %iter_step1504, 0.000000e+00
  %iter_has_next_pos1506 = fcmp olt double %iter_next1509, %iter_end1503
  %iter_has_next_neg1507 = fcmp ogt double %iter_next1509, %iter_end1503
  %iter_has_next1508 = select i1 %iter_step_positive1505, i1 %iter_has_next_pos1506, i1 %iter_has_next_neg1507
  br i1 %iter_has_next1508, label %for364_yield, label %b426
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 32)
  %string_lengths_alloc = tail call ptr @malloc(i32 16)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 1, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 1, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 2
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 2
  store i32 4, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 3
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 3
  store i32 5, ptr %string_init_len_slot6, align 4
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
