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
@fmt_print.63 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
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

b68:                                              ; preds = %list_grow_after449
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.63, double %fadd576)
  %list_id660 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id661 = add i32 %list_id660, 1
  store i32 %next_list_id661, ptr @pyib_next_list_id, align 4
  %list_table_capacity662 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth663.not = icmp ult i32 %list_id660, %list_table_capacity662
  br i1 %list_table_needs_growth663.not, label %list_table_grow_after665, label %list_table_grow664

b106:                                             ; preds = %list_grow_after872
  %putchar = tail call i32 @putchar(i32 91)
  %list_length_ptr_base947 = load ptr, ptr @pyib_list_lengths, align 8
  %0 = sext i32 %list_id797 to i64
  %list_length_ptr948 = getelementptr inbounds i32, ptr %list_length_ptr_base947, i64 %0
  %list_len949 = load i32, ptr %list_length_ptr948, align 4
  %print_list_keep_going9552380.not = icmp eq i32 %list_len949, 0
  br i1 %print_list_keep_going9552380.not, label %print_list_after953, label %print_list_value959.peel

print_list_value959.peel:                         ; preds = %b106
  %list_value_base_slot_base962.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot963.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base962.peel, i64 %0
  %list_value_base964.peel = load ptr, ptr %list_value_base_slot963.peel, align 8
  %list_value970.peel = load double, ptr %list_value_base964.peel, align 8
  %print_inline_number_call972.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.12, double %list_value970.peel)
  %print_list_keep_going955.peel.not = icmp eq i32 %list_len949, 1
  br i1 %print_list_keep_going955.peel.not, label %print_list_after953, label %print_list_body952

b152:                                             ; preds = %list_copy_after
  %print_number_call1443 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.63, double %fadd1285)
  %iter172_end = alloca double, align 8
  %iter172_step = alloca double, align 8
  store double 6.000000e+02, ptr %iter172_end, align 8
  store double 1.000000e+00, ptr %iter172_step, align 8
  br label %for172_yield

b212:                                             ; preds = %dict_find_after1946
  %print_number_call2171 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.63, double %fadd2013)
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
  %list_extend_keep_going2366.not = icmp eq i32 %list_len167, 0
  br i1 %list_extend_keep_going2366.not, label %for20_yield.lr.ph, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after129
  %7 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after187
  %storemerge2367 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after187 ]
  %list_value_base_slot_base169 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot170 = getelementptr inbounds ptr, ptr %list_value_base_slot_base169, i64 %2
  %list_value_base171 = load ptr, ptr %list_value_base_slot170, align 8
  %8 = sext i32 %storemerge2367 to i64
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
  %list_extend_next = add nuw i32 %storemerge2367, 1
  %list_extend_keep_going = icmp ult i32 %list_extend_next, %list_len167
  br i1 %list_extend_keep_going, label %list_extend_body, label %for20_yield.lr.ph

for20_yield:                                      ; preds = %for20_yield.lr.ph, %list_grow_after449
  %total_ptr.02373 = phi double [ 0.000000e+00, %for20_yield.lr.ph ], [ %fadd576, %list_grow_after449 ]
  %iter_next23702372.int = phi i32 [ 0, %for20_yield.lr.ph ], [ %iter_next.int, %list_grow_after449 ]
  %indvar.conv = uitofp nneg i32 %iter_next23702372.int to double
  %iter_next.int = add nuw nsw i32 %iter_next23702372.int, 1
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
  %slice_in_range_pos2368 = icmp sgt i32 %list_len319, 1
  br i1 %slice_in_range_pos2368, label %slice_loop_body, label %slice_loop_after

slice_loop_body:                                  ; preds = %list_table_grow_after325, %list_grow_after370
  %storemerge23602369 = phi i32 [ %slice_next, %list_grow_after370 ], [ 1, %list_table_grow_after325 ]
  %list_value_base_slot_base350 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot351 = getelementptr inbounds ptr, ptr %list_value_base_slot_base350, i64 %9
  %list_value_base352 = load ptr, ptr %list_value_base_slot351, align 8
  %12 = zext nneg i32 %storemerge23602369 to i64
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
  %slice_next = add nuw nsw i32 %storemerge23602369, 1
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
  %fadd576 = fadd double %total_ptr.02373, %fadd
  %iter_has_next_pos = icmp samesign ult i32 %iter_next23702372.int, 999
  br i1 %iter_has_next_pos, label %for20_yield, label %b68

list_table_grow664:                               ; preds = %b68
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

list_table_grow_after665:                         ; preds = %list_table_grow664, %b68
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
  br label %for88_yield

for88_yield:                                      ; preds = %list_table_grow_after665, %list_grow_after872
  %iter_next73723752377 = phi double [ %iter_next737, %list_grow_after872 ], [ 0.000000e+00, %list_table_grow_after665 ]
  %iter_next737 = fadd double %iter_next73723752377, 1.000000e+00
  %list_id797 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id798 = add i32 %list_id797, 1
  store i32 %next_list_id798, ptr @pyib_next_list_id, align 4
  %list_table_capacity799 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth800.not = icmp ult i32 %list_id797, %list_table_capacity799
  br i1 %list_table_needs_growth800.not, label %list_table_grow_after802, label %list_table_grow801

list_table_grow801:                               ; preds = %for88_yield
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

list_table_grow_after802:                         ; preds = %list_table_grow801, %for88_yield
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
  store double %iter_next73723752377, ptr %list_value_ptr856, align 8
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
  br i1 %iter_has_next_pos734, label %for88_yield, label %b106

print_list_body952:                               ; preds = %print_list_value959.peel, %print_list_body952
  %storemerge23582381 = phi i32 [ %print_list_next974, %print_list_body952 ], [ 1, %print_list_value959.peel ]
  %print_list_comma_call960 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.11)
  %list_value_base_slot_base962 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot963 = getelementptr inbounds ptr, ptr %list_value_base_slot_base962, i64 %0
  %list_value_base964 = load ptr, ptr %list_value_base_slot963, align 8
  %19 = sext i32 %storemerge23582381 to i64
  %list_value_ptr965 = getelementptr inbounds double, ptr %list_value_base964, i64 %19
  %list_value970 = load double, ptr %list_value_ptr965, align 8
  %print_inline_number_call972 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.12, double %list_value970)
  %print_list_next974 = add nuw i32 %storemerge23582381, 1
  %print_list_keep_going955 = icmp ult i32 %print_list_next974, %list_len949
  br i1 %print_list_keep_going955, label %print_list_body952, label %print_list_after953, !llvm.loop !0

print_list_after953:                              ; preds = %print_list_body952, %print_list_value959.peel, %b106
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) @str)
  %20 = sext i32 %list_id to i64
  br label %for126_yield

for126_yield:                                     ; preds = %print_list_after953, %list_copy_after
  %copies_ptr.02387 = phi double [ 0.000000e+00, %print_list_after953 ], [ %fadd1285, %list_copy_after ]
  %iter_next111223842386.int = phi i32 [ 0, %print_list_after953 ], [ %iter_next1112.int, %list_copy_after ]
  %iter_next1112.int = add nuw nsw i32 %iter_next111223842386.int, 1
  %list_id1139 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1140 = add i32 %list_id1139, 1
  store i32 %next_list_id1140, ptr @pyib_next_list_id, align 4
  %list_table_capacity1141 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1142.not = icmp ult i32 %list_id1139, %list_table_capacity1141
  br i1 %list_table_needs_growth1142.not, label %list_table_grow_after1144, label %list_table_grow1143

list_table_grow1143:                              ; preds = %for126_yield
  %list_table_is_empty1145 = icmp eq i32 %list_table_capacity1141, 0
  %list_table_doubled1146 = shl i32 %list_table_capacity1141, 1
  %list_table_new_capacity1147 = select i1 %list_table_is_empty1145, i32 256, i32 %list_table_doubled1146
  %list_table_ptr_bytes1148 = shl i32 %list_table_new_capacity1147, 3
  %list_table_i32_bytes1149 = shl i32 %list_table_new_capacity1147, 2
  %list_table_old1150 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1151 = tail call ptr @realloc(ptr %list_table_old1150, i32 %list_table_ptr_bytes1148)
  store ptr %list_table_new1151, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1152 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1153 = tail call ptr @realloc(ptr %list_table_old1152, i32 %list_table_ptr_bytes1148)
  store ptr %list_table_new1153, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1154 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1155 = tail call ptr @realloc(ptr %list_table_old1154, i32 %list_table_i32_bytes1149)
  store ptr %list_table_new1155, ptr @pyib_list_lengths, align 8
  %list_table_old1156 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1157 = tail call ptr @realloc(ptr %list_table_old1156, i32 %list_table_i32_bytes1149)
  store ptr %list_table_new1157, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1147, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1144

list_table_grow_after1144:                        ; preds = %list_table_grow1143, %for126_yield
  %list_length_ptr_base1158 = load ptr, ptr @pyib_list_lengths, align 8
  %21 = sext i32 %list_id1139 to i64
  %list_length_ptr1159 = getelementptr inbounds i32, ptr %list_length_ptr_base1158, i64 %21
  store i32 0, ptr %list_length_ptr1159, align 4
  %list_capacity_ptr_base1160 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1161 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1160, i64 %21
  store i32 8, ptr %list_capacity_ptr1161, align 4
  %list_values_alloc1162 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1163 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1164 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1165 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1164, i64 %21
  %list_tag_base_slot_base1166 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1167 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1166, i64 %21
  store ptr %list_values_alloc1162, ptr %list_value_base_slot1165, align 8
  store ptr %list_tags_alloc1163, ptr %list_tag_base_slot1167, align 8
  %list_length_ptr_base1169 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1170 = getelementptr inbounds i32, ptr %list_length_ptr_base1169, i64 %20
  %list_len1171 = load i32, ptr %list_length_ptr1170, align 4
  %list_copy_keep_going2382.not = icmp eq i32 %list_len1171, 0
  br i1 %list_copy_keep_going2382.not, label %list_copy_after, label %list_copy_body

list_copy_body:                                   ; preds = %list_table_grow_after1144, %list_grow_after1194
  %storemerge23592383 = phi i32 [ %list_copy_next, %list_grow_after1194 ], [ 0, %list_table_grow_after1144 ]
  %list_value_base_slot_base1174 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1175 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1174, i64 %20
  %list_value_base1176 = load ptr, ptr %list_value_base_slot1175, align 8
  %22 = sext i32 %storemerge23592383 to i64
  %list_value_ptr1177 = getelementptr inbounds double, ptr %list_value_base1176, i64 %22
  %list_tag_base_slot_base1178 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1179 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1178, i64 %20
  %list_tag_base1180 = load ptr, ptr %list_tag_base_slot1179, align 8
  %list_tag_ptr1181 = getelementptr inbounds i32, ptr %list_tag_base1180, i64 %22
  %list_value1182 = load double, ptr %list_value_ptr1177, align 8
  %list_tag1183 = load i32, ptr %list_tag_ptr1181, align 4
  %list_length_ptr_base1185 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1186 = getelementptr inbounds i32, ptr %list_length_ptr_base1185, i64 %21
  %list_len1187 = load i32, ptr %list_length_ptr1186, align 4
  %list_capacity_ptr_base1189 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1190 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1189, i64 %21
  %list_capacity1191 = load i32, ptr %list_capacity_ptr1190, align 4
  %list_needs_growth1192.not = icmp ult i32 %list_len1187, %list_capacity1191
  br i1 %list_needs_growth1192.not, label %list_grow_after1194, label %list_grow1193

list_copy_after:                                  ; preds = %list_grow_after1194, %list_table_grow_after1144
  %list_value_base_slot_base1259 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %23 = sext i32 %list_id1139 to i64
  %list_value_base_slot1260 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1259, i64 %23
  %list_value_base1261 = load ptr, ptr %list_value_base_slot1260, align 8
  %list_value_ptr1262 = getelementptr inbounds nuw i8, ptr %list_value_base1261, i64 24
  %list_value1267 = load double, ptr %list_value_ptr1262, align 8
  %fadd1285 = fadd double %copies_ptr.02387, %list_value1267
  %iter_has_next_pos1109 = icmp samesign ult i32 %iter_next111223842386.int, 499
  br i1 %iter_has_next_pos1109, label %for126_yield, label %b152

list_grow1193:                                    ; preds = %list_copy_body
  %list_capacity_doubled1195 = shl i32 %list_capacity1191, 1
  %list_required_capacity1196 = add i32 %list_len1187, 1
  %list_new_capacity1198 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1195, i32 %list_required_capacity1196)
  %list_value_bytes1199 = shl i32 %list_new_capacity1198, 3
  %list_tag_bytes1200 = shl i32 %list_new_capacity1198, 2
  %list_value_base_slot1202 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1174, i64 %21
  %list_tag_base_slot1204 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1178, i64 %21
  %old_list_values1205 = load ptr, ptr %list_value_base_slot1202, align 8
  %old_list_tags1206 = load ptr, ptr %list_tag_base_slot1204, align 8
  %new_list_values1207 = tail call ptr @realloc(ptr %old_list_values1205, i32 %list_value_bytes1199)
  %new_list_tags1208 = tail call ptr @realloc(ptr %old_list_tags1206, i32 %list_tag_bytes1200)
  store ptr %new_list_values1207, ptr %list_value_base_slot1202, align 8
  store ptr %new_list_tags1208, ptr %list_tag_base_slot1204, align 8
  store i32 %list_new_capacity1198, ptr %list_capacity_ptr1190, align 4
  br label %list_grow_after1194

list_grow_after1194:                              ; preds = %list_grow1193, %list_copy_body
  %list_value_base_slot_base1210 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1211 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1210, i64 %21
  %list_value_base1212 = load ptr, ptr %list_value_base_slot1211, align 8
  %24 = sext i32 %list_len1187 to i64
  %list_value_ptr1213 = getelementptr inbounds double, ptr %list_value_base1212, i64 %24
  %list_tag_base_slot_base1214 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1215 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1214, i64 %21
  %list_tag_base1216 = load ptr, ptr %list_tag_base_slot1215, align 8
  %list_tag_ptr1217 = getelementptr inbounds i32, ptr %list_tag_base1216, i64 %24
  store double %list_value1182, ptr %list_value_ptr1213, align 8
  store i32 %list_tag1183, ptr %list_tag_ptr1217, align 4
  %list_len_inc1218 = add i32 %list_len1187, 1
  store i32 %list_len_inc1218, ptr %list_length_ptr1186, align 4
  %list_copy_next = add nuw i32 %storemerge23592383, 1
  %list_copy_keep_going = icmp ult i32 %list_copy_next, %list_len1171
  br i1 %list_copy_keep_going, label %list_copy_body, label %list_copy_after

for172_yield:                                     ; preds = %b152, %dict_find_after1946
  %iter_step14962427 = phi double [ %iter_step1496, %dict_find_after1946 ], [ 1.000000e+00, %b152 ]
  %d_sum_ptr.02426 = phi double [ %fadd2013, %dict_find_after1946 ], [ 0.000000e+00, %b152 ]
  %iter_next150124182425 = phi double [ %iter_next1501, %dict_find_after1946 ], [ 0.000000e+00, %b152 ]
  %iter_next1501 = fadd double %iter_next150124182425, %iter_step14962427
  %fmul = fmul double %iter_next150124182425, 2.000000e+00
  %list_id1548 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1549 = add i32 %list_id1548, 1
  store i32 %next_list_id1549, ptr @pyib_next_list_id, align 4
  %list_table_capacity1550 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1551.not = icmp ult i32 %list_id1548, %list_table_capacity1550
  br i1 %list_table_needs_growth1551.not, label %list_table_grow_after1553, label %list_table_grow1552

list_table_grow1552:                              ; preds = %for172_yield
  %list_table_is_empty1554 = icmp eq i32 %list_table_capacity1550, 0
  %list_table_doubled1555 = shl i32 %list_table_capacity1550, 1
  %list_table_new_capacity1556 = select i1 %list_table_is_empty1554, i32 256, i32 %list_table_doubled1555
  %list_table_ptr_bytes1557 = shl i32 %list_table_new_capacity1556, 3
  %list_table_i32_bytes1558 = shl i32 %list_table_new_capacity1556, 2
  %list_table_old1559 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1560 = tail call ptr @realloc(ptr %list_table_old1559, i32 %list_table_ptr_bytes1557)
  store ptr %list_table_new1560, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1561 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1562 = tail call ptr @realloc(ptr %list_table_old1561, i32 %list_table_ptr_bytes1557)
  store ptr %list_table_new1562, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1563 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1564 = tail call ptr @realloc(ptr %list_table_old1563, i32 %list_table_i32_bytes1558)
  store ptr %list_table_new1564, ptr @pyib_list_lengths, align 8
  %list_table_old1565 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1566 = tail call ptr @realloc(ptr %list_table_old1565, i32 %list_table_i32_bytes1558)
  store ptr %list_table_new1566, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1556, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1553

list_table_grow_after1553:                        ; preds = %list_table_grow1552, %for172_yield
  %list_length_ptr_base1567 = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_id1548 to i64
  %list_length_ptr1568 = getelementptr inbounds i32, ptr %list_length_ptr_base1567, i64 %25
  store i32 0, ptr %list_length_ptr1568, align 4
  %list_capacity_ptr_base1569 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1570 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1569, i64 %25
  store i32 8, ptr %list_capacity_ptr1570, align 4
  %list_values_alloc1571 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1572 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1573 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1574 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1573, i64 %25
  %list_tag_base_slot_base1575 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1576 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1575, i64 %25
  store ptr %list_values_alloc1571, ptr %list_value_base_slot1574, align 8
  store ptr %list_tags_alloc1572, ptr %list_tag_base_slot1576, align 8
  %list_length_ptr_base1579 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1580 = getelementptr inbounds i32, ptr %list_length_ptr_base1579, i64 %25
  %list_len1581 = load i32, ptr %list_length_ptr1580, align 4
  %list_capacity_ptr_base1583 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1584 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1583, i64 %25
  %list_capacity1585 = load i32, ptr %list_capacity_ptr1584, align 4
  %list_needs_growth1586.not = icmp ult i32 %list_len1581, %list_capacity1585
  br i1 %list_needs_growth1586.not, label %list_grow_after1588, label %list_grow1587

list_grow1587:                                    ; preds = %list_table_grow_after1553
  %list_capacity_doubled1589 = shl i32 %list_capacity1585, 1
  %list_required_capacity1590 = add i32 %list_len1581, 1
  %list_new_capacity1592 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1589, i32 %list_required_capacity1590)
  %list_value_bytes1593 = shl i32 %list_new_capacity1592, 3
  %list_tag_bytes1594 = shl i32 %list_new_capacity1592, 2
  %old_list_values1599 = load ptr, ptr %list_value_base_slot1574, align 8
  %new_list_values1601 = tail call ptr @realloc(ptr %old_list_values1599, i32 %list_value_bytes1593)
  %new_list_tags1602 = tail call ptr @realloc(ptr %list_tags_alloc1572, i32 %list_tag_bytes1594)
  store ptr %new_list_values1601, ptr %list_value_base_slot1574, align 8
  store ptr %new_list_tags1602, ptr %list_tag_base_slot1576, align 8
  store i32 %list_new_capacity1592, ptr %list_capacity_ptr1584, align 4
  br label %list_grow_after1588

list_grow_after1588:                              ; preds = %list_grow1587, %list_table_grow_after1553
  %list_value_base_slot_base1604 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1605 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1604, i64 %25
  %list_value_base1606 = load ptr, ptr %list_value_base_slot1605, align 8
  %26 = sext i32 %list_len1581 to i64
  %list_value_ptr1607 = getelementptr inbounds double, ptr %list_value_base1606, i64 %26
  %list_tag_base_slot_base1608 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1609 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1608, i64 %25
  %list_tag_base1610 = load ptr, ptr %list_tag_base_slot1609, align 8
  %list_tag_ptr1611 = getelementptr inbounds i32, ptr %list_tag_base1610, i64 %26
  store double 0.000000e+00, ptr %list_value_ptr1607, align 8
  store i32 4, ptr %list_tag_ptr1611, align 4
  %list_len_inc1612 = add i32 %list_len1581, 1
  store i32 %list_len_inc1612, ptr %list_length_ptr1580, align 4
  %list_length_ptr_base1614 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1615 = getelementptr inbounds i32, ptr %list_length_ptr_base1614, i64 %25
  %list_len1616 = load i32, ptr %list_length_ptr1615, align 4
  %list_capacity_ptr_base1618 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1619 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1618, i64 %25
  %list_capacity1620 = load i32, ptr %list_capacity_ptr1619, align 4
  %list_needs_growth1621.not = icmp ult i32 %list_len1616, %list_capacity1620
  br i1 %list_needs_growth1621.not, label %list_grow_after1623, label %list_grow1622

list_grow1622:                                    ; preds = %list_grow_after1588
  %list_capacity_doubled1624 = shl i32 %list_capacity1620, 1
  %list_required_capacity1625 = add i32 %list_len1616, 1
  %list_new_capacity1627 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1624, i32 %list_required_capacity1625)
  %list_value_bytes1628 = shl i32 %list_new_capacity1627, 3
  %list_tag_bytes1629 = shl i32 %list_new_capacity1627, 2
  %old_list_values1634 = load ptr, ptr %list_value_base_slot1605, align 8
  %old_list_tags1635 = load ptr, ptr %list_tag_base_slot1609, align 8
  %new_list_values1636 = tail call ptr @realloc(ptr %old_list_values1634, i32 %list_value_bytes1628)
  %new_list_tags1637 = tail call ptr @realloc(ptr %old_list_tags1635, i32 %list_tag_bytes1629)
  store ptr %new_list_values1636, ptr %list_value_base_slot1605, align 8
  store ptr %new_list_tags1637, ptr %list_tag_base_slot1609, align 8
  store i32 %list_new_capacity1627, ptr %list_capacity_ptr1619, align 4
  br label %list_grow_after1623

list_grow_after1623:                              ; preds = %list_grow1622, %list_grow_after1588
  %list_value_base_slot_base1639 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1640 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1639, i64 %25
  %list_value_base1641 = load ptr, ptr %list_value_base_slot1640, align 8
  %27 = sext i32 %list_len1616 to i64
  %list_value_ptr1642 = getelementptr inbounds double, ptr %list_value_base1641, i64 %27
  %list_tag_base_slot_base1643 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1644 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1643, i64 %25
  %list_tag_base1645 = load ptr, ptr %list_tag_base_slot1644, align 8
  %list_tag_ptr1646 = getelementptr inbounds i32, ptr %list_tag_base1645, i64 %27
  store double 1.000000e+00, ptr %list_value_ptr1642, align 8
  store i32 4, ptr %list_tag_ptr1646, align 4
  %list_len_inc1647 = add i32 %list_len1616, 1
  store i32 %list_len_inc1647, ptr %list_length_ptr1615, align 4
  %dict_id = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id = add i32 %dict_id, 1
  store i32 %next_dict_id, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not = icmp ult i32 %dict_id, %dict_table_capacity
  br i1 %dict_table_needs_growth.not, label %dict_table_grow_after, label %dict_table_grow

dict_table_grow:                                  ; preds = %list_grow_after1623
  %dict_table_is_empty = icmp eq i32 %dict_table_capacity, 0
  %dict_table_doubled = shl i32 %dict_table_capacity, 1
  %dict_table_new_capacity = select i1 %dict_table_is_empty, i32 256, i32 %dict_table_doubled
  %dict_table_ptr_bytes = shl i32 %dict_table_new_capacity, 3
  %dict_table_i32_bytes = shl i32 %dict_table_new_capacity, 2
  %dict_table_old = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new = tail call ptr @realloc(ptr %dict_table_old, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new, ptr @pyib_dict_key_values, align 8
  %dict_table_old1670 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1671 = tail call ptr @realloc(ptr %dict_table_old1670, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1671, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1672 = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1673 = tail call ptr @realloc(ptr %dict_table_old1672, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1673, ptr @pyib_dict_values, align 8
  %dict_table_old1674 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1675 = tail call ptr @realloc(ptr %dict_table_old1674, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1675, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1676 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1677 = tail call ptr @realloc(ptr %dict_table_old1676, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new1677, ptr @pyib_dict_lengths, align 8
  %dict_table_old1678 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1679 = tail call ptr @realloc(ptr %dict_table_old1678, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new1679, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after

dict_table_grow_after:                            ; preds = %dict_table_grow, %list_grow_after1623
  %dict_length_ptr_base1680 = load ptr, ptr @pyib_dict_lengths, align 8
  %28 = sext i32 %dict_id to i64
  %dict_length_ptr1681 = getelementptr inbounds i32, ptr %dict_length_ptr_base1680, i64 %28
  store i32 0, ptr %dict_length_ptr1681, align 4
  %dict_capacity_ptr_base = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr = getelementptr inbounds i32, ptr %dict_capacity_ptr_base, i64 %28
  store i32 8, ptr %dict_capacity_ptr, align 4
  %dict_key_values_alloc = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_values_alloc = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1682 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1683 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1682, i64 %28
  store ptr %dict_key_values_alloc, ptr %dict_key_values_slot1683, align 8
  %dict_key_tags_slot_base1684 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1685 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1684, i64 %28
  store ptr %dict_key_tags_alloc, ptr %dict_key_tags_slot1685, align 8
  %dict_values_slot_base1686 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1687 = getelementptr inbounds ptr, ptr %dict_values_slot_base1686, i64 %28
  store ptr %dict_values_alloc, ptr %dict_values_slot1687, align 8
  %dict_value_tags_slot_base1688 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1689 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1688, i64 %28
  store ptr %dict_value_tags_alloc, ptr %dict_value_tags_slot1689, align 8
  %list_value_base_slot_base1691 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1692 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1691, i64 %25
  %list_value_base1693 = load ptr, ptr %list_value_base_slot1692, align 8
  %list_tag_base_slot_base1695 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1696 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1695, i64 %25
  %list_tag_base1697 = load ptr, ptr %list_tag_base_slot1696, align 8
  %list_value1699 = load double, ptr %list_value_base1693, align 8
  %list_tag1700 = load i32, ptr %list_tag_base1697, align 4
  %dict_length_ptr_base1701 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1702 = getelementptr inbounds i32, ptr %dict_length_ptr_base1701, i64 %28
  %dict_len1703 = load i32, ptr %dict_length_ptr1702, align 4
  %dict_find_keep_going2392.not = icmp eq i32 %dict_len1703, 0
  br i1 %dict_find_keep_going2392.not, label %dict_find_after, label %dict_find_body.lr.ph

dict_find_body.lr.ph:                             ; preds = %dict_table_grow_after
  %dict_key_values_base1707 = load ptr, ptr %dict_key_values_slot1683, align 8
  %dict_key_tags_base1711 = load ptr, ptr %dict_key_tags_slot1685, align 8
  br label %dict_find_body

dict_find_body:                                   ; preds = %dict_find_body.lr.ph, %dict_find_body
  %dict_find_next23902394 = phi i32 [ 0, %dict_find_body.lr.ph ], [ %dict_find_next, %dict_find_body ]
  %dict_find_next_result23912393 = phi i32 [ -1, %dict_find_body.lr.ph ], [ %dict_find_next_result, %dict_find_body ]
  %dict_find_not_found_yet = icmp eq i32 %dict_find_next_result23912393, -1
  %29 = sext i32 %dict_find_next23902394 to i64
  %dict_key_value_ptr1708 = getelementptr inbounds double, ptr %dict_key_values_base1707, i64 %29
  %dict_key_value = load double, ptr %dict_key_value_ptr1708, align 8
  %dict_key_tag_ptr1712 = getelementptr inbounds i32, ptr %dict_key_tags_base1711, i64 %29
  %dict_key_tag = load i32, ptr %dict_key_tag_ptr1712, align 4
  %value_tag_eq = icmp eq i32 %dict_key_tag, %list_tag1700
  %value_eq = fcmp oeq double %dict_key_value, %list_value1699
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %dict_find_should_store = and i1 %dict_find_not_found_yet, %runtime_eq
  %dict_find_next_result = select i1 %dict_find_should_store, i32 %dict_find_next23902394, i32 %dict_find_next_result23912393
  %dict_find_next = add nuw i32 %dict_find_next23902394, 1
  %dict_find_keep_going = icmp ult i32 %dict_find_next, %dict_len1703
  br i1 %dict_find_keep_going, label %dict_find_body, label %dict_find_after

dict_find_after:                                  ; preds = %dict_find_body, %dict_table_grow_after
  %dict_find_next_result2391.lcssa = phi i32 [ -1, %dict_table_grow_after ], [ %dict_find_next_result, %dict_find_body ]
  %dict_not_found = icmp eq i32 %dict_find_next_result2391.lcssa, -1
  %dict_capacity_ptr_base1715 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1716 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1715, i64 %28
  %dict_capacity = load i32, ptr %dict_capacity_ptr1716, align 4
  %dict_needs_growth.not = icmp ult i32 %dict_len1703, %dict_capacity
  br i1 %dict_needs_growth.not, label %dict_grow_after, label %dict_grow

dict_grow:                                        ; preds = %dict_find_after
  %dict_capacity_doubled = shl i32 %dict_capacity, 1
  %dict_value_bytes = shl i32 %dict_capacity, 4
  %dict_tag_bytes = shl i32 %dict_capacity, 3
  %dict_key_values = load ptr, ptr %dict_key_values_slot1683, align 8
  %dict_key_values1725 = tail call ptr @realloc(ptr %dict_key_values, i32 %dict_value_bytes)
  store ptr %dict_key_values1725, ptr %dict_key_values_slot1683, align 8
  %dict_key_tags = load ptr, ptr %dict_key_tags_slot1685, align 8
  %dict_key_tags1726 = tail call ptr @realloc(ptr %dict_key_tags, i32 %dict_tag_bytes)
  store ptr %dict_key_tags1726, ptr %dict_key_tags_slot1685, align 8
  %dict_values = load ptr, ptr %dict_values_slot1687, align 8
  %dict_values1727 = tail call ptr @realloc(ptr %dict_values, i32 %dict_value_bytes)
  store ptr %dict_values1727, ptr %dict_values_slot1687, align 8
  %dict_value_tags = load ptr, ptr %dict_value_tags_slot1689, align 8
  %dict_value_tags1728 = tail call ptr @realloc(ptr %dict_value_tags, i32 %dict_tag_bytes)
  store ptr %dict_value_tags1728, ptr %dict_value_tags_slot1689, align 8
  store i32 %dict_capacity_doubled, ptr %dict_capacity_ptr1716, align 4
  br label %dict_grow_after

dict_grow_after:                                  ; preds = %dict_grow, %dict_find_after
  %dict_store_index = select i1 %dict_not_found, i32 %dict_len1703, i32 %dict_find_next_result2391.lcssa
  %dict_key_values_slot_base1729 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1730 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1729, i64 %28
  %dict_key_values_base1731 = load ptr, ptr %dict_key_values_slot1730, align 8
  %30 = sext i32 %dict_store_index to i64
  %dict_key_value_ptr1732 = getelementptr inbounds double, ptr %dict_key_values_base1731, i64 %30
  store double %list_value1699, ptr %dict_key_value_ptr1732, align 8
  %dict_key_tags_slot_base1733 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1734 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1733, i64 %28
  %dict_key_tags_base1735 = load ptr, ptr %dict_key_tags_slot1734, align 8
  %dict_key_tag_ptr1736 = getelementptr inbounds i32, ptr %dict_key_tags_base1735, i64 %30
  store i32 %list_tag1700, ptr %dict_key_tag_ptr1736, align 4
  %dict_values_slot_base1737 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1738 = getelementptr inbounds ptr, ptr %dict_values_slot_base1737, i64 %28
  %dict_values_base1739 = load ptr, ptr %dict_values_slot1738, align 8
  %dict_value_ptr1740 = getelementptr inbounds double, ptr %dict_values_base1739, i64 %30
  store double %iter_next150124182425, ptr %dict_value_ptr1740, align 8
  %dict_value_tags_slot_base1741 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1742 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1741, i64 %28
  %dict_value_tags_base1743 = load ptr, ptr %dict_value_tags_slot1742, align 8
  %dict_value_tag_ptr1744 = getelementptr inbounds i32, ptr %dict_value_tags_base1743, i64 %30
  store i32 0, ptr %dict_value_tag_ptr1744, align 4
  %dict_len_inc = zext i1 %dict_not_found to i32
  %dict_next_len = add i32 %dict_len1703, %dict_len_inc
  store i32 %dict_next_len, ptr %dict_length_ptr1702, align 4
  %list_value_base_slot_base1746 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1747 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1746, i64 %25
  %list_value_base1748 = load ptr, ptr %list_value_base_slot1747, align 8
  %list_value_ptr1749 = getelementptr inbounds nuw i8, ptr %list_value_base1748, i64 8
  %list_tag_base_slot_base1750 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1751 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1750, i64 %25
  %list_tag_base1752 = load ptr, ptr %list_tag_base_slot1751, align 8
  %list_tag_ptr1753 = getelementptr inbounds nuw i8, ptr %list_tag_base1752, i64 4
  %list_value1754 = load double, ptr %list_value_ptr1749, align 8
  %list_tag1755 = load i32, ptr %list_tag_ptr1753, align 4
  %dict_length_ptr_base1757 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1758 = getelementptr inbounds i32, ptr %dict_length_ptr_base1757, i64 %28
  %dict_len1759 = load i32, ptr %dict_length_ptr1758, align 4
  %dict_find_keep_going17662399.not = icmp eq i32 %dict_len1759, 0
  br i1 %dict_find_keep_going17662399.not, label %dict_find_after1764, label %dict_find_body1763.lr.ph

dict_find_body1763.lr.ph:                         ; preds = %dict_grow_after
  %dict_key_values_base1772 = load ptr, ptr %dict_key_values_slot1730, align 8
  %dict_key_tags_base1777 = load ptr, ptr %dict_key_tags_slot1734, align 8
  br label %dict_find_body1763

dict_find_body1763:                               ; preds = %dict_find_body1763.lr.ph, %dict_find_body1763
  %dict_find_next178623972401 = phi i32 [ 0, %dict_find_body1763.lr.ph ], [ %dict_find_next1786, %dict_find_body1763 ]
  %dict_find_next_result178423982400 = phi i32 [ -1, %dict_find_body1763.lr.ph ], [ %dict_find_next_result1784, %dict_find_body1763 ]
  %dict_find_not_found_yet1769 = icmp eq i32 %dict_find_next_result178423982400, -1
  %31 = sext i32 %dict_find_next178623972401 to i64
  %dict_key_value_ptr1773 = getelementptr inbounds double, ptr %dict_key_values_base1772, i64 %31
  %dict_key_value1774 = load double, ptr %dict_key_value_ptr1773, align 8
  %dict_key_tag_ptr1778 = getelementptr inbounds i32, ptr %dict_key_tags_base1777, i64 %31
  %dict_key_tag1779 = load i32, ptr %dict_key_tag_ptr1778, align 4
  %value_tag_eq1780 = icmp eq i32 %dict_key_tag1779, %list_tag1755
  %value_eq1781 = fcmp oeq double %dict_key_value1774, %list_value1754
  %runtime_eq1782 = and i1 %value_eq1781, %value_tag_eq1780
  %dict_find_should_store1783 = and i1 %dict_find_not_found_yet1769, %runtime_eq1782
  %dict_find_next_result1784 = select i1 %dict_find_should_store1783, i32 %dict_find_next178623972401, i32 %dict_find_next_result178423982400
  %dict_find_next1786 = add nuw i32 %dict_find_next178623972401, 1
  %dict_find_keep_going1766 = icmp ult i32 %dict_find_next1786, %dict_len1759
  br i1 %dict_find_keep_going1766, label %dict_find_body1763, label %dict_find_after1764

dict_find_after1764:                              ; preds = %dict_find_body1763, %dict_grow_after
  %dict_find_next_result17842398.lcssa = phi i32 [ -1, %dict_grow_after ], [ %dict_find_next_result1784, %dict_find_body1763 ]
  %dict_not_found1788 = icmp eq i32 %dict_find_next_result17842398.lcssa, -1
  %dict_capacity_ptr_base1789 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr1790 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base1789, i64 %28
  %dict_capacity1791 = load i32, ptr %dict_capacity_ptr1790, align 4
  %dict_needs_growth1792.not = icmp ult i32 %dict_len1759, %dict_capacity1791
  br i1 %dict_needs_growth1792.not, label %dict_grow_after1794, label %dict_grow1793

dict_grow1793:                                    ; preds = %dict_find_after1764
  %dict_capacity_doubled1795 = shl i32 %dict_capacity1791, 1
  %dict_value_bytes1796 = shl i32 %dict_capacity1791, 4
  %dict_tag_bytes1797 = shl i32 %dict_capacity1791, 3
  %dict_key_values1806 = load ptr, ptr %dict_key_values_slot1730, align 8
  %dict_key_values1807 = tail call ptr @realloc(ptr %dict_key_values1806, i32 %dict_value_bytes1796)
  store ptr %dict_key_values1807, ptr %dict_key_values_slot1730, align 8
  %dict_key_tags1808 = load ptr, ptr %dict_key_tags_slot1734, align 8
  %dict_key_tags1809 = tail call ptr @realloc(ptr %dict_key_tags1808, i32 %dict_tag_bytes1797)
  store ptr %dict_key_tags1809, ptr %dict_key_tags_slot1734, align 8
  %dict_values1810 = load ptr, ptr %dict_values_slot1738, align 8
  %dict_values1811 = tail call ptr @realloc(ptr %dict_values1810, i32 %dict_value_bytes1796)
  store ptr %dict_values1811, ptr %dict_values_slot1738, align 8
  %dict_value_tags1812 = load ptr, ptr %dict_value_tags_slot1742, align 8
  %dict_value_tags1813 = tail call ptr @realloc(ptr %dict_value_tags1812, i32 %dict_tag_bytes1797)
  store ptr %dict_value_tags1813, ptr %dict_value_tags_slot1742, align 8
  store i32 %dict_capacity_doubled1795, ptr %dict_capacity_ptr1790, align 4
  br label %dict_grow_after1794

dict_grow_after1794:                              ; preds = %dict_grow1793, %dict_find_after1764
  %dict_store_index1814 = select i1 %dict_not_found1788, i32 %dict_len1759, i32 %dict_find_next_result17842398.lcssa
  %dict_key_values_slot_base1815 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1816 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1815, i64 %28
  %dict_key_values_base1817 = load ptr, ptr %dict_key_values_slot1816, align 8
  %32 = sext i32 %dict_store_index1814 to i64
  %dict_key_value_ptr1818 = getelementptr inbounds double, ptr %dict_key_values_base1817, i64 %32
  store double %list_value1754, ptr %dict_key_value_ptr1818, align 8
  %dict_key_tags_slot_base1819 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1820 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1819, i64 %28
  %dict_key_tags_base1821 = load ptr, ptr %dict_key_tags_slot1820, align 8
  %dict_key_tag_ptr1822 = getelementptr inbounds i32, ptr %dict_key_tags_base1821, i64 %32
  store i32 %list_tag1755, ptr %dict_key_tag_ptr1822, align 4
  %dict_values_slot_base1823 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1824 = getelementptr inbounds ptr, ptr %dict_values_slot_base1823, i64 %28
  %dict_values_base1825 = load ptr, ptr %dict_values_slot1824, align 8
  %dict_value_ptr1826 = getelementptr inbounds double, ptr %dict_values_base1825, i64 %32
  store double %fmul, ptr %dict_value_ptr1826, align 8
  %dict_value_tags_slot_base1827 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1828 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1827, i64 %28
  %dict_value_tags_base1829 = load ptr, ptr %dict_value_tags_slot1828, align 8
  %dict_value_tag_ptr1830 = getelementptr inbounds i32, ptr %dict_value_tags_base1829, i64 %32
  store i32 0, ptr %dict_value_tag_ptr1830, align 4
  %dict_len_inc1831 = zext i1 %dict_not_found1788 to i32
  %dict_next_len1832 = add i32 %dict_len1759, %dict_len_inc1831
  store i32 %dict_next_len1832, ptr %dict_length_ptr1758, align 4
  %dict_length_ptr_base1872 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1873 = getelementptr inbounds i32, ptr %dict_length_ptr_base1872, i64 %28
  %dict_len1874 = load i32, ptr %dict_length_ptr1873, align 4
  %dict_find_keep_going18812406.not = icmp eq i32 %dict_len1874, 0
  br i1 %dict_find_keep_going18812406.not, label %dict_find_after1879, label %dict_find_body1878.lr.ph

dict_find_body1878.lr.ph:                         ; preds = %dict_grow_after1794
  %dict_key_values_base1887 = load ptr, ptr %dict_key_values_slot1816, align 8
  %dict_key_tags_base1892 = load ptr, ptr %dict_key_tags_slot1820, align 8
  br label %dict_find_body1878

dict_find_body1878:                               ; preds = %dict_find_body1878.lr.ph, %dict_find_body1878
  %dict_find_next190124042408 = phi i32 [ 0, %dict_find_body1878.lr.ph ], [ %dict_find_next1901, %dict_find_body1878 ]
  %dict_find_next_result189924052407 = phi i32 [ -1, %dict_find_body1878.lr.ph ], [ %dict_find_next_result1899, %dict_find_body1878 ]
  %dict_find_not_found_yet1884 = icmp eq i32 %dict_find_next_result189924052407, -1
  %33 = sext i32 %dict_find_next190124042408 to i64
  %dict_key_value_ptr1888 = getelementptr inbounds double, ptr %dict_key_values_base1887, i64 %33
  %dict_key_value1889 = load double, ptr %dict_key_value_ptr1888, align 8
  %dict_key_tag_ptr1893 = getelementptr inbounds i32, ptr %dict_key_tags_base1892, i64 %33
  %dict_key_tag1894 = load i32, ptr %dict_key_tag_ptr1893, align 4
  %value_tag_eq1895 = icmp eq i32 %dict_key_tag1894, 4
  %value_eq1896 = fcmp oeq double %dict_key_value1889, 0.000000e+00
  %runtime_eq1897 = and i1 %value_eq1896, %value_tag_eq1895
  %dict_find_should_store1898 = and i1 %dict_find_not_found_yet1884, %runtime_eq1897
  %dict_find_next_result1899 = select i1 %dict_find_should_store1898, i32 %dict_find_next190124042408, i32 %dict_find_next_result189924052407
  %dict_find_next1901 = add nuw i32 %dict_find_next190124042408, 1
  %dict_find_keep_going1881 = icmp ult i32 %dict_find_next1901, %dict_len1874
  br i1 %dict_find_keep_going1881, label %dict_find_body1878, label %dict_find_after1879

dict_find_after1879:                              ; preds = %dict_find_body1878, %dict_grow_after1794
  %dict_find_next_result18992405.lcssa = phi i32 [ -1, %dict_grow_after1794 ], [ %dict_find_next_result1899, %dict_find_body1878 ]
  %dict_values_base1905 = load ptr, ptr %dict_values_slot1824, align 8
  %34 = sext i32 %dict_find_next_result18992405.lcssa to i64
  %dict_value_ptr1906 = getelementptr inbounds double, ptr %dict_values_base1905, i64 %34
  %dict_value = load double, ptr %dict_value_ptr1906, align 8
  %dict_find_keep_going19482413.not = icmp eq i32 %dict_len1874, 0
  br i1 %dict_find_keep_going19482413.not, label %dict_find_after1946, label %dict_find_body1945.lr.ph

dict_find_body1945.lr.ph:                         ; preds = %dict_find_after1879
  %dict_key_values_base1954 = load ptr, ptr %dict_key_values_slot1816, align 8
  %dict_key_tags_base1959 = load ptr, ptr %dict_key_tags_slot1820, align 8
  br label %dict_find_body1945

dict_find_body1945:                               ; preds = %dict_find_body1945.lr.ph, %dict_find_body1945
  %dict_find_next196824112415 = phi i32 [ 0, %dict_find_body1945.lr.ph ], [ %dict_find_next1968, %dict_find_body1945 ]
  %dict_find_next_result196624122414 = phi i32 [ -1, %dict_find_body1945.lr.ph ], [ %dict_find_next_result1966, %dict_find_body1945 ]
  %dict_find_not_found_yet1951 = icmp eq i32 %dict_find_next_result196624122414, -1
  %35 = sext i32 %dict_find_next196824112415 to i64
  %dict_key_value_ptr1955 = getelementptr inbounds double, ptr %dict_key_values_base1954, i64 %35
  %dict_key_value1956 = load double, ptr %dict_key_value_ptr1955, align 8
  %dict_key_tag_ptr1960 = getelementptr inbounds i32, ptr %dict_key_tags_base1959, i64 %35
  %dict_key_tag1961 = load i32, ptr %dict_key_tag_ptr1960, align 4
  %value_tag_eq1962 = icmp eq i32 %dict_key_tag1961, 4
  %value_eq1963 = fcmp oeq double %dict_key_value1956, 1.000000e+00
  %runtime_eq1964 = and i1 %value_eq1963, %value_tag_eq1962
  %dict_find_should_store1965 = and i1 %dict_find_not_found_yet1951, %runtime_eq1964
  %dict_find_next_result1966 = select i1 %dict_find_should_store1965, i32 %dict_find_next196824112415, i32 %dict_find_next_result196624122414
  %dict_find_next1968 = add nuw i32 %dict_find_next196824112415, 1
  %dict_find_keep_going1948 = icmp ult i32 %dict_find_next1968, %dict_len1874
  br i1 %dict_find_keep_going1948, label %dict_find_body1945, label %dict_find_after1946

dict_find_after1946:                              ; preds = %dict_find_body1945, %dict_find_after1879
  %dict_find_next_result19662412.lcssa = phi i32 [ -1, %dict_find_after1879 ], [ %dict_find_next_result1966, %dict_find_body1945 ]
  %36 = sext i32 %dict_find_next_result19662412.lcssa to i64
  %dict_value_ptr1973 = getelementptr inbounds double, ptr %dict_values_base1905, i64 %36
  %dict_value1978 = load double, ptr %dict_value_ptr1973, align 8
  %fadd1996 = fadd double %dict_value, %dict_value1978
  %fadd2013 = fadd double %d_sum_ptr.02426, %fadd1996
  %iter_end1495 = load double, ptr %iter172_end, align 8
  %iter_step1496 = load double, ptr %iter172_step, align 8
  %iter_step_positive1497 = fcmp ogt double %iter_step1496, 0.000000e+00
  %iter_has_next_pos1498 = fcmp olt double %iter_next1501, %iter_end1495
  %iter_has_next_neg1499 = fcmp ogt double %iter_next1501, %iter_end1495
  %iter_has_next1500 = select i1 %iter_step_positive1497, i1 %iter_has_next_pos1498, i1 %iter_has_next_neg1499
  br i1 %iter_has_next1500, label %for172_yield, label %b212
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 32)
  %string_lengths_alloc = tail call ptr @malloc(i32 16)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 1, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 1, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 4, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 24
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 12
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
