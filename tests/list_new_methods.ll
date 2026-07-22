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
@fmt_print.196 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.239 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.240 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str_data_0 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_1 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.287 = private unnamed_addr constant [2 x i8] c"]\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

; Function Attrs: nofree
declare void @exit(i32) local_unnamed_addr #1

define internal fastcc void @py_main() unnamed_addr {
entry:
  %list_id = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id = add i32 %list_id, 1
  store i32 %next_list_id, ptr @pyib_next_list_id, align 4
  %list_table_capacity = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not = icmp ult i32 %list_id, %list_table_capacity
  br i1 %list_table_needs_growth.not, label %list_table_grow_after, label %list_table_grow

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
  %0 = sext i32 %list_id to i64
  %list_length_ptr = getelementptr inbounds i32, ptr %list_length_ptr_base, i64 %0
  store i32 0, ptr %list_length_ptr, align 4
  %list_capacity_ptr_base = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr = getelementptr inbounds i32, ptr %list_capacity_ptr_base, i64 %0
  store i32 8, ptr %list_capacity_ptr, align 4
  %list_values_alloc = tail call ptr @malloc(i32 64)
  %list_tags_alloc = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot = getelementptr inbounds ptr, ptr %list_value_base_slot_base, i64 %0
  %list_tag_base_slot_base = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot = getelementptr inbounds ptr, ptr %list_tag_base_slot_base, i64 %0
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
  %1 = sext i32 %list_id8 to i64
  %list_length_ptr28 = getelementptr inbounds i32, ptr %list_length_ptr_base27, i64 %1
  store i32 0, ptr %list_length_ptr28, align 4
  %list_capacity_ptr_base29 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr30 = getelementptr inbounds i32, ptr %list_capacity_ptr_base29, i64 %1
  store i32 8, ptr %list_capacity_ptr30, align 4
  %list_values_alloc31 = tail call ptr @malloc(i32 64)
  %list_tags_alloc32 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base33 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot34 = getelementptr inbounds ptr, ptr %list_value_base_slot_base33, i64 %1
  %list_tag_base_slot_base35 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot36 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base35, i64 %1
  store ptr %list_values_alloc31, ptr %list_value_base_slot34, align 8
  store ptr %list_tags_alloc32, ptr %list_tag_base_slot36, align 8
  %list_length_ptr_base37 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr38 = getelementptr inbounds i32, ptr %list_length_ptr_base37, i64 %1
  %list_len = load i32, ptr %list_length_ptr38, align 4
  %list_capacity_ptr_base39 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr40 = getelementptr inbounds i32, ptr %list_capacity_ptr_base39, i64 %1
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
  %list_value_base_slot46 = getelementptr inbounds ptr, ptr %list_value_base_slot_base45, i64 %1
  %list_value_base = load ptr, ptr %list_value_base_slot46, align 8
  %2 = sext i32 %list_len to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %2
  %list_tag_base_slot_base47 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot48 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base47, i64 %1
  %list_tag_base = load ptr, ptr %list_tag_base_slot48, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %2
  store double 1.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr38, align 4
  %list_length_ptr_base50 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr51 = getelementptr inbounds i32, ptr %list_length_ptr_base50, i64 %1
  %list_len52 = load i32, ptr %list_length_ptr51, align 4
  %list_capacity_ptr_base54 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr55 = getelementptr inbounds i32, ptr %list_capacity_ptr_base54, i64 %1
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
  %list_value_base_slot76 = getelementptr inbounds ptr, ptr %list_value_base_slot_base75, i64 %1
  %list_value_base77 = load ptr, ptr %list_value_base_slot76, align 8
  %3 = sext i32 %list_len52 to i64
  %list_value_ptr78 = getelementptr inbounds double, ptr %list_value_base77, i64 %3
  %list_tag_base_slot_base79 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot80 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base79, i64 %1
  %list_tag_base81 = load ptr, ptr %list_tag_base_slot80, align 8
  %list_tag_ptr82 = getelementptr inbounds i32, ptr %list_tag_base81, i64 %3
  store double 2.000000e+00, ptr %list_value_ptr78, align 8
  store i32 0, ptr %list_tag_ptr82, align 4
  %list_len_inc83 = add i32 %list_len52, 1
  store i32 %list_len_inc83, ptr %list_length_ptr51, align 4
  %list_length_ptr_base85 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr86 = getelementptr inbounds i32, ptr %list_length_ptr_base85, i64 %1
  %list_len87 = load i32, ptr %list_length_ptr86, align 4
  %list_capacity_ptr_base89 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr90 = getelementptr inbounds i32, ptr %list_capacity_ptr_base89, i64 %1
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
  %list_value_base_slot111 = getelementptr inbounds ptr, ptr %list_value_base_slot_base110, i64 %1
  %list_value_base112 = load ptr, ptr %list_value_base_slot111, align 8
  %4 = sext i32 %list_len87 to i64
  %list_value_ptr113 = getelementptr inbounds double, ptr %list_value_base112, i64 %4
  %list_tag_base_slot_base114 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot115 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base114, i64 %1
  %list_tag_base116 = load ptr, ptr %list_tag_base_slot115, align 8
  %list_tag_ptr117 = getelementptr inbounds i32, ptr %list_tag_base116, i64 %4
  store double 3.000000e+00, ptr %list_value_ptr113, align 8
  store i32 0, ptr %list_tag_ptr117, align 4
  %list_len_inc118 = add i32 %list_len87, 1
  store i32 %list_len_inc118, ptr %list_length_ptr86, align 4
  %list_length_ptr_base130 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr131 = getelementptr inbounds i32, ptr %list_length_ptr_base130, i64 %1
  %list_len132 = load i32, ptr %list_length_ptr131, align 4
  %list_extend_keep_going5228.not = icmp eq i32 %list_len132, 0
  br i1 %list_extend_keep_going5228.not, label %list_extend_after, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after94
  %5 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after152
  %storemerge5229 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after152 ]
  %list_value_base_slot_base134 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot135 = getelementptr inbounds ptr, ptr %list_value_base_slot_base134, i64 %1
  %list_value_base136 = load ptr, ptr %list_value_base_slot135, align 8
  %6 = sext i32 %storemerge5229 to i64
  %list_value_ptr137 = getelementptr inbounds double, ptr %list_value_base136, i64 %6
  %list_tag_base_slot_base138 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot139 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base138, i64 %1
  %list_tag_base140 = load ptr, ptr %list_tag_base_slot139, align 8
  %list_tag_ptr141 = getelementptr inbounds i32, ptr %list_tag_base140, i64 %6
  %list_value = load double, ptr %list_value_ptr137, align 8
  %list_tag = load i32, ptr %list_tag_ptr141, align 4
  %list_length_ptr_base143 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr144 = getelementptr inbounds i32, ptr %list_length_ptr_base143, i64 %5
  %list_len145 = load i32, ptr %list_length_ptr144, align 4
  %list_capacity_ptr_base147 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr148 = getelementptr inbounds i32, ptr %list_capacity_ptr_base147, i64 %5
  %list_capacity149 = load i32, ptr %list_capacity_ptr148, align 4
  %list_needs_growth150.not = icmp ult i32 %list_len145, %list_capacity149
  br i1 %list_needs_growth150.not, label %list_grow_after152, label %list_grow151

list_extend_after:                                ; preds = %list_grow_after152, %list_grow_after94
  %list_length_ptr_base227 = load ptr, ptr @pyib_list_lengths, align 8
  %7 = sext i32 %list_id to i64
  %list_length_ptr228 = getelementptr inbounds i32, ptr %list_length_ptr_base227, i64 %7
  %list_len229 = load i32, ptr %list_length_ptr228, align 4
  %list_capacity_ptr_base231 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr232 = getelementptr inbounds i32, ptr %list_capacity_ptr_base231, i64 %7
  %list_capacity233 = load i32, ptr %list_capacity_ptr232, align 4
  %list_needs_growth234.not = icmp ult i32 %list_len229, %list_capacity233
  br i1 %list_needs_growth234.not, label %list_grow_after236, label %list_grow235

list_grow151:                                     ; preds = %list_extend_body
  %list_capacity_doubled153 = shl i32 %list_capacity149, 1
  %list_required_capacity154 = add i32 %list_len145, 1
  %list_new_capacity156 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled153, i32 %list_required_capacity154)
  %list_value_bytes157 = shl i32 %list_new_capacity156, 3
  %list_tag_bytes158 = shl i32 %list_new_capacity156, 2
  %list_value_base_slot160 = getelementptr inbounds ptr, ptr %list_value_base_slot_base134, i64 %5
  %list_tag_base_slot162 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base138, i64 %5
  %old_list_values163 = load ptr, ptr %list_value_base_slot160, align 8
  %old_list_tags164 = load ptr, ptr %list_tag_base_slot162, align 8
  %new_list_values165 = tail call ptr @realloc(ptr %old_list_values163, i32 %list_value_bytes157)
  %new_list_tags166 = tail call ptr @realloc(ptr %old_list_tags164, i32 %list_tag_bytes158)
  store ptr %new_list_values165, ptr %list_value_base_slot160, align 8
  store ptr %new_list_tags166, ptr %list_tag_base_slot162, align 8
  store i32 %list_new_capacity156, ptr %list_capacity_ptr148, align 4
  br label %list_grow_after152

list_grow_after152:                               ; preds = %list_grow151, %list_extend_body
  %list_value_base_slot_base168 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot169 = getelementptr inbounds ptr, ptr %list_value_base_slot_base168, i64 %5
  %list_value_base170 = load ptr, ptr %list_value_base_slot169, align 8
  %8 = sext i32 %list_len145 to i64
  %list_value_ptr171 = getelementptr inbounds double, ptr %list_value_base170, i64 %8
  %list_tag_base_slot_base172 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot173 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base172, i64 %5
  %list_tag_base174 = load ptr, ptr %list_tag_base_slot173, align 8
  %list_tag_ptr175 = getelementptr inbounds i32, ptr %list_tag_base174, i64 %8
  store double %list_value, ptr %list_value_ptr171, align 8
  store i32 %list_tag, ptr %list_tag_ptr175, align 4
  %list_len_inc176 = add i32 %list_len145, 1
  store i32 %list_len_inc176, ptr %list_length_ptr144, align 4
  %list_extend_next = add nuw i32 %storemerge5229, 1
  %list_extend_keep_going = icmp ult i32 %list_extend_next, %list_len132
  br i1 %list_extend_keep_going, label %list_extend_body, label %list_extend_after

list_grow235:                                     ; preds = %list_extend_after
  %list_capacity_doubled237 = shl i32 %list_capacity233, 1
  %list_required_capacity238 = add i32 %list_len229, 1
  %list_new_capacity240 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled237, i32 %list_required_capacity238)
  %list_value_bytes241 = shl i32 %list_new_capacity240, 3
  %list_tag_bytes242 = shl i32 %list_new_capacity240, 2
  %list_value_base_slot_base243 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot244 = getelementptr inbounds ptr, ptr %list_value_base_slot_base243, i64 %7
  %list_tag_base_slot_base245 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot246 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base245, i64 %7
  %old_list_values247 = load ptr, ptr %list_value_base_slot244, align 8
  %old_list_tags248 = load ptr, ptr %list_tag_base_slot246, align 8
  %new_list_values249 = tail call ptr @realloc(ptr %old_list_values247, i32 %list_value_bytes241)
  %new_list_tags250 = tail call ptr @realloc(ptr %old_list_tags248, i32 %list_tag_bytes242)
  store ptr %new_list_values249, ptr %list_value_base_slot244, align 8
  store ptr %new_list_tags250, ptr %list_tag_base_slot246, align 8
  store i32 %list_new_capacity240, ptr %list_capacity_ptr232, align 4
  br label %list_grow_after236

list_grow_after236:                               ; preds = %list_grow235, %list_extend_after
  %insert_at_end = icmp eq i32 %list_len229, 0
  br i1 %insert_at_end, label %insert_after_shift, label %insert_shift_cond.preheader

insert_shift_cond.preheader:                      ; preds = %list_grow_after236
  %storemerge51165230 = add i32 %list_len229, -1
  %insert_shift_keep_going5231 = icmp sgt i32 %storemerge51165230, -1
  br i1 %insert_shift_keep_going5231, label %insert_shift_body.lr.ph, label %insert_after_shift

insert_shift_body.lr.ph:                          ; preds = %insert_shift_cond.preheader
  %list_value_base_slot_base253 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot254 = getelementptr inbounds ptr, ptr %list_value_base_slot_base253, i64 %7
  %list_tag_base_slot_base257 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot258 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base257, i64 %7
  br label %insert_shift_body

insert_after_shift:                               ; preds = %insert_shift_body, %insert_shift_cond.preheader, %list_grow_after236
  %list_value_base_slot_base273 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot274 = getelementptr inbounds ptr, ptr %list_value_base_slot_base273, i64 %7
  %list_value_base275 = load ptr, ptr %list_value_base_slot274, align 8
  %list_tag_base_slot_base277 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot278 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base277, i64 %7
  %list_tag_base279 = load ptr, ptr %list_tag_base_slot278, align 8
  store double 1.000000e+01, ptr %list_value_base275, align 8
  store i32 0, ptr %list_tag_base279, align 4
  %list_len_inc281 = add i32 %list_len229, 1
  store i32 %list_len_inc281, ptr %list_length_ptr228, align 4
  %putchar5121 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base305 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr306 = getelementptr inbounds i32, ptr %list_length_ptr_base305, i64 %7
  %list_len307 = load i32, ptr %list_length_ptr306, align 4
  %print_list_keep_going5234.not = icmp eq i32 %list_len307, 0
  br i1 %print_list_keep_going5234.not, label %print_list_after, label %print_list_value.peel

print_list_value.peel:                            ; preds = %insert_after_shift
  %list_value_base_slot_base310.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot311.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base310.peel, i64 %7
  %list_value_base312.peel = load ptr, ptr %list_value_base_slot311.peel, align 8
  %list_value318.peel = load double, ptr %list_value_base312.peel, align 8
  %print_inline_number_call.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value318.peel)
  %print_list_keep_going.peel.not = icmp eq i32 %list_len307, 1
  br i1 %print_list_keep_going.peel.not, label %print_list_after, label %print_list_body

insert_shift_body:                                ; preds = %insert_shift_body.lr.ph, %insert_shift_body
  %storemerge51165233 = phi i32 [ %storemerge51165230, %insert_shift_body.lr.ph ], [ %storemerge5116, %insert_shift_body ]
  %storemerge5116.in5232 = phi i32 [ %list_len229, %insert_shift_body.lr.ph ], [ %storemerge51165233, %insert_shift_body ]
  %list_value_base255 = load ptr, ptr %list_value_base_slot254, align 8
  %9 = zext nneg i32 %storemerge51165233 to i64
  %list_value_ptr256 = getelementptr inbounds nuw double, ptr %list_value_base255, i64 %9
  %list_tag_base259 = load ptr, ptr %list_tag_base_slot258, align 8
  %list_tag_ptr260 = getelementptr inbounds nuw i32, ptr %list_tag_base259, i64 %9
  %list_value261 = load double, ptr %list_value_ptr256, align 8
  %list_tag262 = load i32, ptr %list_tag_ptr260, align 4
  %10 = sext i32 %storemerge5116.in5232 to i64
  %list_value_ptr267 = getelementptr inbounds double, ptr %list_value_base255, i64 %10
  %list_tag_ptr271 = getelementptr inbounds i32, ptr %list_tag_base259, i64 %10
  store double %list_value261, ptr %list_value_ptr267, align 8
  store i32 %list_tag262, ptr %list_tag_ptr271, align 4
  %storemerge5116 = add nsw i32 %storemerge51165233, -1
  %insert_shift_keep_going = icmp sgt i32 %storemerge51165233, 0
  br i1 %insert_shift_keep_going, label %insert_shift_body, label %insert_after_shift

print_list_body:                                  ; preds = %print_list_value.peel, %print_list_body
  %storemerge51225235 = phi i32 [ %print_list_next, %print_list_body ], [ 1, %print_list_value.peel ]
  %print_list_comma_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base310 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot311 = getelementptr inbounds ptr, ptr %list_value_base_slot_base310, i64 %7
  %list_value_base312 = load ptr, ptr %list_value_base_slot311, align 8
  %11 = sext i32 %storemerge51225235 to i64
  %list_value_ptr313 = getelementptr inbounds double, ptr %list_value_base312, i64 %11
  %list_value318 = load double, ptr %list_value_ptr313, align 8
  %print_inline_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value318)
  %print_list_next = add nuw i32 %storemerge51225235, 1
  %print_list_keep_going = icmp ult i32 %print_list_next, %list_len307
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after, !llvm.loop !0

print_list_after:                                 ; preds = %print_list_body, %print_list_value.peel, %insert_after_shift
  %puts5123 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_length_ptr_base409 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr410 = getelementptr inbounds i32, ptr %list_length_ptr_base409, i64 %7
  %list_len411 = load i32, ptr %list_length_ptr410, align 4
  %list_capacity_ptr_base413 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr414 = getelementptr inbounds i32, ptr %list_capacity_ptr_base413, i64 %7
  %list_capacity415 = load i32, ptr %list_capacity_ptr414, align 4
  %list_needs_growth416.not = icmp ult i32 %list_len411, %list_capacity415
  br i1 %list_needs_growth416.not, label %list_grow_after418, label %list_grow417

list_grow417:                                     ; preds = %print_list_after
  %list_capacity_doubled419 = shl i32 %list_capacity415, 1
  %list_required_capacity420 = add i32 %list_len411, 1
  %list_new_capacity422 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled419, i32 %list_required_capacity420)
  %list_value_bytes423 = shl i32 %list_new_capacity422, 3
  %list_tag_bytes424 = shl i32 %list_new_capacity422, 2
  %list_value_base_slot_base425 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot426 = getelementptr inbounds ptr, ptr %list_value_base_slot_base425, i64 %7
  %list_tag_base_slot_base427 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot428 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base427, i64 %7
  %old_list_values429 = load ptr, ptr %list_value_base_slot426, align 8
  %old_list_tags430 = load ptr, ptr %list_tag_base_slot428, align 8
  %new_list_values431 = tail call ptr @realloc(ptr %old_list_values429, i32 %list_value_bytes423)
  %new_list_tags432 = tail call ptr @realloc(ptr %old_list_tags430, i32 %list_tag_bytes424)
  store ptr %new_list_values431, ptr %list_value_base_slot426, align 8
  store ptr %new_list_tags432, ptr %list_tag_base_slot428, align 8
  store i32 %list_new_capacity422, ptr %list_capacity_ptr414, align 4
  br label %list_grow_after418

list_grow_after418:                               ; preds = %list_grow417, %print_list_after
  %insert_at_end435 = icmp eq i32 %list_len411, 2
  br i1 %insert_at_end435, label %insert_after_shift434, label %insert_shift_cond438.preheader

insert_shift_cond438.preheader:                   ; preds = %list_grow_after418
  %storemerge51265236 = add i32 %list_len411, -1
  %insert_shift_keep_going4425237 = icmp sgt i32 %storemerge51265236, 1
  br i1 %insert_shift_keep_going4425237, label %insert_shift_body439.lr.ph, label %insert_after_shift434

insert_shift_body439.lr.ph:                       ; preds = %insert_shift_cond438.preheader
  %list_value_base_slot_base445 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot446 = getelementptr inbounds ptr, ptr %list_value_base_slot_base445, i64 %7
  %list_tag_base_slot_base449 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot450 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base449, i64 %7
  br label %insert_shift_body439

insert_after_shift434:                            ; preds = %insert_shift_body439, %insert_shift_cond438.preheader, %list_grow_after418
  %list_value_base_slot_base468 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot469 = getelementptr inbounds ptr, ptr %list_value_base_slot_base468, i64 %7
  %list_value_base470 = load ptr, ptr %list_value_base_slot469, align 8
  %list_value_ptr471 = getelementptr inbounds nuw i8, ptr %list_value_base470, i64 16
  %list_tag_base_slot_base472 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot473 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base472, i64 %7
  %list_tag_base474 = load ptr, ptr %list_tag_base_slot473, align 8
  %list_tag_ptr475 = getelementptr inbounds nuw i8, ptr %list_tag_base474, i64 8
  store double 2.000000e+01, ptr %list_value_ptr471, align 8
  store i32 0, ptr %list_tag_ptr475, align 4
  %list_len_inc476 = add i32 %list_len411, 1
  store i32 %list_len_inc476, ptr %list_length_ptr410, align 4
  %putchar5133 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base527 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr528 = getelementptr inbounds i32, ptr %list_length_ptr_base527, i64 %7
  %list_len529 = load i32, ptr %list_length_ptr528, align 4
  %print_list_keep_going5355240.not = icmp eq i32 %list_len529, 0
  br i1 %print_list_keep_going5355240.not, label %print_list_after533, label %print_list_value539.peel

print_list_value539.peel:                         ; preds = %insert_after_shift434
  %list_value_base_slot_base542.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot543.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base542.peel, i64 %7
  %list_value_base544.peel = load ptr, ptr %list_value_base_slot543.peel, align 8
  %list_value550.peel = load double, ptr %list_value_base544.peel, align 8
  %print_inline_number_call552.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value550.peel)
  %print_list_keep_going535.peel.not = icmp eq i32 %list_len529, 1
  br i1 %print_list_keep_going535.peel.not, label %print_list_after533, label %print_list_body532

insert_shift_body439:                             ; preds = %insert_shift_body439.lr.ph, %insert_shift_body439
  %storemerge51265239 = phi i32 [ %storemerge51265236, %insert_shift_body439.lr.ph ], [ %storemerge5126, %insert_shift_body439 ]
  %storemerge5126.in5238 = phi i32 [ %list_len411, %insert_shift_body439.lr.ph ], [ %storemerge51265239, %insert_shift_body439 ]
  %list_value_base447 = load ptr, ptr %list_value_base_slot446, align 8
  %12 = zext nneg i32 %storemerge51265239 to i64
  %list_value_ptr448 = getelementptr inbounds nuw double, ptr %list_value_base447, i64 %12
  %list_tag_base451 = load ptr, ptr %list_tag_base_slot450, align 8
  %list_tag_ptr452 = getelementptr inbounds nuw i32, ptr %list_tag_base451, i64 %12
  %list_value453 = load double, ptr %list_value_ptr448, align 8
  %list_tag454 = load i32, ptr %list_tag_ptr452, align 4
  %13 = sext i32 %storemerge5126.in5238 to i64
  %list_value_ptr460 = getelementptr inbounds double, ptr %list_value_base447, i64 %13
  %list_tag_ptr464 = getelementptr inbounds i32, ptr %list_tag_base451, i64 %13
  store double %list_value453, ptr %list_value_ptr460, align 8
  store i32 %list_tag454, ptr %list_tag_ptr464, align 4
  %storemerge5126 = add nsw i32 %storemerge51265239, -1
  %insert_shift_keep_going442 = icmp sgt i32 %storemerge51265239, 2
  br i1 %insert_shift_keep_going442, label %insert_shift_body439, label %insert_after_shift434

print_list_body532:                               ; preds = %print_list_value539.peel, %print_list_body532
  %storemerge51345241 = phi i32 [ %print_list_next554, %print_list_body532 ], [ 1, %print_list_value539.peel ]
  %print_list_comma_call540 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base542 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot543 = getelementptr inbounds ptr, ptr %list_value_base_slot_base542, i64 %7
  %list_value_base544 = load ptr, ptr %list_value_base_slot543, align 8
  %14 = sext i32 %storemerge51345241 to i64
  %list_value_ptr545 = getelementptr inbounds double, ptr %list_value_base544, i64 %14
  %list_value550 = load double, ptr %list_value_ptr545, align 8
  %print_inline_number_call552 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value550)
  %print_list_next554 = add nuw i32 %storemerge51345241, 1
  %print_list_keep_going535 = icmp ult i32 %print_list_next554, %list_len529
  br i1 %print_list_keep_going535, label %print_list_body532, label %print_list_after533, !llvm.loop !2

print_list_after533:                              ; preds = %print_list_body532, %print_list_value539.peel, %insert_after_shift434
  %puts5135 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_length_ptr_base674 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr675 = getelementptr inbounds i32, ptr %list_length_ptr_base674, i64 %7
  %list_len676 = load i32, ptr %list_length_ptr675, align 4
  %list_capacity_ptr_base709 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr710 = getelementptr inbounds i32, ptr %list_capacity_ptr_base709, i64 %7
  %list_capacity711 = load i32, ptr %list_capacity_ptr710, align 4
  %list_needs_growth712.not = icmp ult i32 %list_len676, %list_capacity711
  br i1 %list_needs_growth712.not, label %insert_after_shift730, label %list_grow713

list_grow713:                                     ; preds = %print_list_after533
  %list_capacity_doubled715 = shl i32 %list_capacity711, 1
  %list_required_capacity716 = add i32 %list_len676, 1
  %list_new_capacity718 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled715, i32 %list_required_capacity716)
  %list_value_bytes719 = shl i32 %list_new_capacity718, 3
  %list_tag_bytes720 = shl i32 %list_new_capacity718, 2
  %list_value_base_slot_base721 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot722 = getelementptr inbounds ptr, ptr %list_value_base_slot_base721, i64 %7
  %list_tag_base_slot_base723 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot724 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base723, i64 %7
  %old_list_values725 = load ptr, ptr %list_value_base_slot722, align 8
  %old_list_tags726 = load ptr, ptr %list_tag_base_slot724, align 8
  %new_list_values727 = tail call ptr @realloc(ptr %old_list_values725, i32 %list_value_bytes719)
  %new_list_tags728 = tail call ptr @realloc(ptr %old_list_tags726, i32 %list_tag_bytes720)
  store ptr %new_list_values727, ptr %list_value_base_slot722, align 8
  store ptr %new_list_tags728, ptr %list_tag_base_slot724, align 8
  store i32 %list_new_capacity718, ptr %list_capacity_ptr710, align 4
  br label %insert_after_shift730

insert_after_shift730:                            ; preds = %print_list_after533, %list_grow713
  %list_value_base_slot_base764 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot765 = getelementptr inbounds ptr, ptr %list_value_base_slot_base764, i64 %7
  %list_value_base766 = load ptr, ptr %list_value_base_slot765, align 8
  %15 = sext i32 %list_len676 to i64
  %list_value_ptr767 = getelementptr inbounds double, ptr %list_value_base766, i64 %15
  %list_tag_base_slot_base768 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot769 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base768, i64 %7
  %list_tag_base770 = load ptr, ptr %list_tag_base_slot769, align 8
  %list_tag_ptr771 = getelementptr inbounds i32, ptr %list_tag_base770, i64 %15
  store double 3.000000e+01, ptr %list_value_ptr767, align 8
  store i32 0, ptr %list_tag_ptr771, align 4
  %list_len_inc772 = add i32 %list_len676, 1
  store i32 %list_len_inc772, ptr %list_length_ptr675, align 4
  %putchar5145 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base823 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr824 = getelementptr inbounds i32, ptr %list_length_ptr_base823, i64 %7
  %list_len825 = load i32, ptr %list_length_ptr824, align 4
  %print_list_keep_going8315242.not = icmp eq i32 %list_len825, 0
  br i1 %print_list_keep_going8315242.not, label %print_list_after829, label %print_list_value835.peel

print_list_value835.peel:                         ; preds = %insert_after_shift730
  %list_value_base_slot_base838.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot839.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base838.peel, i64 %7
  %list_value_base840.peel = load ptr, ptr %list_value_base_slot839.peel, align 8
  %list_value846.peel = load double, ptr %list_value_base840.peel, align 8
  %print_inline_number_call848.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value846.peel)
  %print_list_keep_going831.peel.not = icmp eq i32 %list_len825, 1
  br i1 %print_list_keep_going831.peel.not, label %print_list_after829, label %print_list_body828

print_list_body828:                               ; preds = %print_list_value835.peel, %print_list_body828
  %storemerge51465243 = phi i32 [ %print_list_next850, %print_list_body828 ], [ 1, %print_list_value835.peel ]
  %print_list_comma_call836 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base838 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot839 = getelementptr inbounds ptr, ptr %list_value_base_slot_base838, i64 %7
  %list_value_base840 = load ptr, ptr %list_value_base_slot839, align 8
  %16 = sext i32 %storemerge51465243 to i64
  %list_value_ptr841 = getelementptr inbounds double, ptr %list_value_base840, i64 %16
  %list_value846 = load double, ptr %list_value_ptr841, align 8
  %print_inline_number_call848 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value846)
  %print_list_next850 = add nuw i32 %storemerge51465243, 1
  %print_list_keep_going831 = icmp ult i32 %print_list_next850, %list_len825
  br i1 %print_list_keep_going831, label %print_list_body828, label %print_list_after829, !llvm.loop !3

print_list_after829:                              ; preds = %print_list_body828, %print_list_value835.peel, %insert_after_shift730
  %puts5147 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_id941 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id942 = add i32 %list_id941, 1
  store i32 %next_list_id942, ptr @pyib_next_list_id, align 4
  %list_table_capacity943 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth944.not = icmp ult i32 %list_id941, %list_table_capacity943
  br i1 %list_table_needs_growth944.not, label %list_table_grow_after946, label %list_table_grow945

list_table_grow945:                               ; preds = %print_list_after829
  %list_table_is_empty947 = icmp eq i32 %list_table_capacity943, 0
  %list_table_doubled948 = shl i32 %list_table_capacity943, 1
  %list_table_new_capacity949 = select i1 %list_table_is_empty947, i32 256, i32 %list_table_doubled948
  %list_table_ptr_bytes950 = shl i32 %list_table_new_capacity949, 3
  %list_table_i32_bytes951 = shl i32 %list_table_new_capacity949, 2
  %list_table_old952 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new953 = tail call ptr @realloc(ptr %list_table_old952, i32 %list_table_ptr_bytes950)
  store ptr %list_table_new953, ptr @pyib_list_value_ptrs, align 8
  %list_table_old954 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new955 = tail call ptr @realloc(ptr %list_table_old954, i32 %list_table_ptr_bytes950)
  store ptr %list_table_new955, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old956 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new957 = tail call ptr @realloc(ptr %list_table_old956, i32 %list_table_i32_bytes951)
  store ptr %list_table_new957, ptr @pyib_list_lengths, align 8
  %list_table_old958 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new959 = tail call ptr @realloc(ptr %list_table_old958, i32 %list_table_i32_bytes951)
  store ptr %list_table_new959, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity949, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after946

list_table_grow_after946:                         ; preds = %list_table_grow945, %print_list_after829
  %list_length_ptr_base960 = load ptr, ptr @pyib_list_lengths, align 8
  %17 = sext i32 %list_id941 to i64
  %list_length_ptr961 = getelementptr inbounds i32, ptr %list_length_ptr_base960, i64 %17
  store i32 0, ptr %list_length_ptr961, align 4
  %list_capacity_ptr_base962 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr963 = getelementptr inbounds i32, ptr %list_capacity_ptr_base962, i64 %17
  store i32 8, ptr %list_capacity_ptr963, align 4
  %list_values_alloc964 = tail call ptr @malloc(i32 64)
  %list_tags_alloc965 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base966 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot967 = getelementptr inbounds ptr, ptr %list_value_base_slot_base966, i64 %17
  %list_tag_base_slot_base968 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot969 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base968, i64 %17
  store ptr %list_values_alloc964, ptr %list_value_base_slot967, align 8
  store ptr %list_tags_alloc965, ptr %list_tag_base_slot969, align 8
  %list_id975 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id976 = add i32 %list_id975, 1
  store i32 %next_list_id976, ptr @pyib_next_list_id, align 4
  %list_table_capacity977 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth978.not = icmp ult i32 %list_id975, %list_table_capacity977
  br i1 %list_table_needs_growth978.not, label %list_table_grow_after980, label %list_table_grow979

list_table_grow979:                               ; preds = %list_table_grow_after946
  %list_table_is_empty981 = icmp eq i32 %list_table_capacity977, 0
  %list_table_doubled982 = shl i32 %list_table_capacity977, 1
  %list_table_new_capacity983 = select i1 %list_table_is_empty981, i32 256, i32 %list_table_doubled982
  %list_table_ptr_bytes984 = shl i32 %list_table_new_capacity983, 3
  %list_table_i32_bytes985 = shl i32 %list_table_new_capacity983, 2
  %list_table_new987 = tail call ptr @realloc(ptr %list_value_base_slot_base966, i32 %list_table_ptr_bytes984)
  store ptr %list_table_new987, ptr @pyib_list_value_ptrs, align 8
  %list_table_old988 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new989 = tail call ptr @realloc(ptr %list_table_old988, i32 %list_table_ptr_bytes984)
  store ptr %list_table_new989, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old990 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new991 = tail call ptr @realloc(ptr %list_table_old990, i32 %list_table_i32_bytes985)
  store ptr %list_table_new991, ptr @pyib_list_lengths, align 8
  %list_table_old992 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new993 = tail call ptr @realloc(ptr %list_table_old992, i32 %list_table_i32_bytes985)
  store ptr %list_table_new993, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity983, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after980

list_table_grow_after980:                         ; preds = %list_table_grow979, %list_table_grow_after946
  %list_length_ptr_base994 = load ptr, ptr @pyib_list_lengths, align 8
  %18 = sext i32 %list_id975 to i64
  %list_length_ptr995 = getelementptr inbounds i32, ptr %list_length_ptr_base994, i64 %18
  store i32 0, ptr %list_length_ptr995, align 4
  %list_capacity_ptr_base996 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr997 = getelementptr inbounds i32, ptr %list_capacity_ptr_base996, i64 %18
  store i32 8, ptr %list_capacity_ptr997, align 4
  %list_values_alloc998 = tail call ptr @malloc(i32 64)
  %list_tags_alloc999 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1000 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1001 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1000, i64 %18
  %list_tag_base_slot_base1002 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1003 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1002, i64 %18
  store ptr %list_values_alloc998, ptr %list_value_base_slot1001, align 8
  store ptr %list_tags_alloc999, ptr %list_tag_base_slot1003, align 8
  %list_length_ptr_base1006 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1007 = getelementptr inbounds i32, ptr %list_length_ptr_base1006, i64 %18
  %list_len1008 = load i32, ptr %list_length_ptr1007, align 4
  %list_capacity_ptr_base1010 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1011 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1010, i64 %18
  %list_capacity1012 = load i32, ptr %list_capacity_ptr1011, align 4
  %list_needs_growth1013.not = icmp ult i32 %list_len1008, %list_capacity1012
  br i1 %list_needs_growth1013.not, label %list_grow_after1015, label %list_grow1014

list_grow1014:                                    ; preds = %list_table_grow_after980
  %list_capacity_doubled1016 = shl i32 %list_capacity1012, 1
  %list_required_capacity1017 = add i32 %list_len1008, 1
  %list_new_capacity1019 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1016, i32 %list_required_capacity1017)
  %list_value_bytes1020 = shl i32 %list_new_capacity1019, 3
  %list_tag_bytes1021 = shl i32 %list_new_capacity1019, 2
  %old_list_values1026 = load ptr, ptr %list_value_base_slot1001, align 8
  %new_list_values1028 = tail call ptr @realloc(ptr %old_list_values1026, i32 %list_value_bytes1020)
  %new_list_tags1029 = tail call ptr @realloc(ptr %list_tags_alloc999, i32 %list_tag_bytes1021)
  store ptr %new_list_values1028, ptr %list_value_base_slot1001, align 8
  store ptr %new_list_tags1029, ptr %list_tag_base_slot1003, align 8
  store i32 %list_new_capacity1019, ptr %list_capacity_ptr1011, align 4
  br label %list_grow_after1015

list_grow_after1015:                              ; preds = %list_grow1014, %list_table_grow_after980
  %list_value_base_slot_base1031 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1032 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1031, i64 %18
  %list_value_base1033 = load ptr, ptr %list_value_base_slot1032, align 8
  %19 = sext i32 %list_len1008 to i64
  %list_value_ptr1034 = getelementptr inbounds double, ptr %list_value_base1033, i64 %19
  %list_tag_base_slot_base1035 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1036 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1035, i64 %18
  %list_tag_base1037 = load ptr, ptr %list_tag_base_slot1036, align 8
  %list_tag_ptr1038 = getelementptr inbounds i32, ptr %list_tag_base1037, i64 %19
  store double 1.000000e+01, ptr %list_value_ptr1034, align 8
  store i32 0, ptr %list_tag_ptr1038, align 4
  %list_len_inc1039 = add i32 %list_len1008, 1
  store i32 %list_len_inc1039, ptr %list_length_ptr1007, align 4
  %list_length_ptr_base1041 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1042 = getelementptr inbounds i32, ptr %list_length_ptr_base1041, i64 %18
  %list_len1043 = load i32, ptr %list_length_ptr1042, align 4
  %list_capacity_ptr_base1045 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1046 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1045, i64 %18
  %list_capacity1047 = load i32, ptr %list_capacity_ptr1046, align 4
  %list_needs_growth1048.not = icmp ult i32 %list_len1043, %list_capacity1047
  br i1 %list_needs_growth1048.not, label %list_grow_after1050, label %list_grow1049

list_grow1049:                                    ; preds = %list_grow_after1015
  %list_capacity_doubled1051 = shl i32 %list_capacity1047, 1
  %list_required_capacity1052 = add i32 %list_len1043, 1
  %list_new_capacity1054 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1051, i32 %list_required_capacity1052)
  %list_value_bytes1055 = shl i32 %list_new_capacity1054, 3
  %list_tag_bytes1056 = shl i32 %list_new_capacity1054, 2
  %old_list_values1061 = load ptr, ptr %list_value_base_slot1032, align 8
  %old_list_tags1062 = load ptr, ptr %list_tag_base_slot1036, align 8
  %new_list_values1063 = tail call ptr @realloc(ptr %old_list_values1061, i32 %list_value_bytes1055)
  %new_list_tags1064 = tail call ptr @realloc(ptr %old_list_tags1062, i32 %list_tag_bytes1056)
  store ptr %new_list_values1063, ptr %list_value_base_slot1032, align 8
  store ptr %new_list_tags1064, ptr %list_tag_base_slot1036, align 8
  store i32 %list_new_capacity1054, ptr %list_capacity_ptr1046, align 4
  br label %list_grow_after1050

list_grow_after1050:                              ; preds = %list_grow1049, %list_grow_after1015
  %list_value_base_slot_base1066 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1067 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1066, i64 %18
  %list_value_base1068 = load ptr, ptr %list_value_base_slot1067, align 8
  %20 = sext i32 %list_len1043 to i64
  %list_value_ptr1069 = getelementptr inbounds double, ptr %list_value_base1068, i64 %20
  %list_tag_base_slot_base1070 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1071 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1070, i64 %18
  %list_tag_base1072 = load ptr, ptr %list_tag_base_slot1071, align 8
  %list_tag_ptr1073 = getelementptr inbounds i32, ptr %list_tag_base1072, i64 %20
  store double 2.000000e+01, ptr %list_value_ptr1069, align 8
  store i32 0, ptr %list_tag_ptr1073, align 4
  %list_len_inc1074 = add i32 %list_len1043, 1
  store i32 %list_len_inc1074, ptr %list_length_ptr1042, align 4
  %list_length_ptr_base1076 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1077 = getelementptr inbounds i32, ptr %list_length_ptr_base1076, i64 %18
  %list_len1078 = load i32, ptr %list_length_ptr1077, align 4
  %list_capacity_ptr_base1080 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1081 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1080, i64 %18
  %list_capacity1082 = load i32, ptr %list_capacity_ptr1081, align 4
  %list_needs_growth1083.not = icmp ult i32 %list_len1078, %list_capacity1082
  br i1 %list_needs_growth1083.not, label %list_grow_after1085, label %list_grow1084

list_grow1084:                                    ; preds = %list_grow_after1050
  %list_capacity_doubled1086 = shl i32 %list_capacity1082, 1
  %list_required_capacity1087 = add i32 %list_len1078, 1
  %list_new_capacity1089 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1086, i32 %list_required_capacity1087)
  %list_value_bytes1090 = shl i32 %list_new_capacity1089, 3
  %list_tag_bytes1091 = shl i32 %list_new_capacity1089, 2
  %old_list_values1096 = load ptr, ptr %list_value_base_slot1067, align 8
  %old_list_tags1097 = load ptr, ptr %list_tag_base_slot1071, align 8
  %new_list_values1098 = tail call ptr @realloc(ptr %old_list_values1096, i32 %list_value_bytes1090)
  %new_list_tags1099 = tail call ptr @realloc(ptr %old_list_tags1097, i32 %list_tag_bytes1091)
  store ptr %new_list_values1098, ptr %list_value_base_slot1067, align 8
  store ptr %new_list_tags1099, ptr %list_tag_base_slot1071, align 8
  store i32 %list_new_capacity1089, ptr %list_capacity_ptr1081, align 4
  br label %list_grow_after1085

list_grow_after1085:                              ; preds = %list_grow1084, %list_grow_after1050
  %list_value_base_slot_base1101 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1102 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1101, i64 %18
  %list_value_base1103 = load ptr, ptr %list_value_base_slot1102, align 8
  %21 = sext i32 %list_len1078 to i64
  %list_value_ptr1104 = getelementptr inbounds double, ptr %list_value_base1103, i64 %21
  %list_tag_base_slot_base1105 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1106 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1105, i64 %18
  %list_tag_base1107 = load ptr, ptr %list_tag_base_slot1106, align 8
  %list_tag_ptr1108 = getelementptr inbounds i32, ptr %list_tag_base1107, i64 %21
  store double 3.000000e+01, ptr %list_value_ptr1104, align 8
  store i32 0, ptr %list_tag_ptr1108, align 4
  %list_len_inc1109 = add i32 %list_len1078, 1
  store i32 %list_len_inc1109, ptr %list_length_ptr1077, align 4
  %list_length_ptr_base1111 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1112 = getelementptr inbounds i32, ptr %list_length_ptr_base1111, i64 %18
  %list_len1113 = load i32, ptr %list_length_ptr1112, align 4
  %list_capacity_ptr_base1115 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1116 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1115, i64 %18
  %list_capacity1117 = load i32, ptr %list_capacity_ptr1116, align 4
  %list_needs_growth1118.not = icmp ult i32 %list_len1113, %list_capacity1117
  br i1 %list_needs_growth1118.not, label %list_grow_after1120, label %list_grow1119

list_grow1119:                                    ; preds = %list_grow_after1085
  %list_capacity_doubled1121 = shl i32 %list_capacity1117, 1
  %list_required_capacity1122 = add i32 %list_len1113, 1
  %list_new_capacity1124 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1121, i32 %list_required_capacity1122)
  %list_value_bytes1125 = shl i32 %list_new_capacity1124, 3
  %list_tag_bytes1126 = shl i32 %list_new_capacity1124, 2
  %old_list_values1131 = load ptr, ptr %list_value_base_slot1102, align 8
  %old_list_tags1132 = load ptr, ptr %list_tag_base_slot1106, align 8
  %new_list_values1133 = tail call ptr @realloc(ptr %old_list_values1131, i32 %list_value_bytes1125)
  %new_list_tags1134 = tail call ptr @realloc(ptr %old_list_tags1132, i32 %list_tag_bytes1126)
  store ptr %new_list_values1133, ptr %list_value_base_slot1102, align 8
  store ptr %new_list_tags1134, ptr %list_tag_base_slot1106, align 8
  store i32 %list_new_capacity1124, ptr %list_capacity_ptr1116, align 4
  br label %list_grow_after1120

list_grow_after1120:                              ; preds = %list_grow1119, %list_grow_after1085
  %list_value_base_slot_base1136 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1137 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1136, i64 %18
  %list_value_base1138 = load ptr, ptr %list_value_base_slot1137, align 8
  %22 = sext i32 %list_len1113 to i64
  %list_value_ptr1139 = getelementptr inbounds double, ptr %list_value_base1138, i64 %22
  %list_tag_base_slot_base1140 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1141 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1140, i64 %18
  %list_tag_base1142 = load ptr, ptr %list_tag_base_slot1141, align 8
  %list_tag_ptr1143 = getelementptr inbounds i32, ptr %list_tag_base1142, i64 %22
  store double 4.000000e+01, ptr %list_value_ptr1139, align 8
  store i32 0, ptr %list_tag_ptr1143, align 4
  %list_len_inc1144 = add i32 %list_len1113, 1
  store i32 %list_len_inc1144, ptr %list_length_ptr1112, align 4
  %list_length_ptr_base1146 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1147 = getelementptr inbounds i32, ptr %list_length_ptr_base1146, i64 %18
  %list_len1148 = load i32, ptr %list_length_ptr1147, align 4
  %list_capacity_ptr_base1150 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1151 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1150, i64 %18
  %list_capacity1152 = load i32, ptr %list_capacity_ptr1151, align 4
  %list_needs_growth1153.not = icmp ult i32 %list_len1148, %list_capacity1152
  br i1 %list_needs_growth1153.not, label %list_grow_after1155, label %list_grow1154

list_grow1154:                                    ; preds = %list_grow_after1120
  %list_capacity_doubled1156 = shl i32 %list_capacity1152, 1
  %list_required_capacity1157 = add i32 %list_len1148, 1
  %list_new_capacity1159 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1156, i32 %list_required_capacity1157)
  %list_value_bytes1160 = shl i32 %list_new_capacity1159, 3
  %list_tag_bytes1161 = shl i32 %list_new_capacity1159, 2
  %old_list_values1166 = load ptr, ptr %list_value_base_slot1137, align 8
  %old_list_tags1167 = load ptr, ptr %list_tag_base_slot1141, align 8
  %new_list_values1168 = tail call ptr @realloc(ptr %old_list_values1166, i32 %list_value_bytes1160)
  %new_list_tags1169 = tail call ptr @realloc(ptr %old_list_tags1167, i32 %list_tag_bytes1161)
  store ptr %new_list_values1168, ptr %list_value_base_slot1137, align 8
  store ptr %new_list_tags1169, ptr %list_tag_base_slot1141, align 8
  store i32 %list_new_capacity1159, ptr %list_capacity_ptr1151, align 4
  br label %list_grow_after1155

list_grow_after1155:                              ; preds = %list_grow1154, %list_grow_after1120
  %list_value_base_slot_base1171 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1172 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1171, i64 %18
  %list_value_base1173 = load ptr, ptr %list_value_base_slot1172, align 8
  %23 = sext i32 %list_len1148 to i64
  %list_value_ptr1174 = getelementptr inbounds double, ptr %list_value_base1173, i64 %23
  %list_tag_base_slot_base1175 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1176 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1175, i64 %18
  %list_tag_base1177 = load ptr, ptr %list_tag_base_slot1176, align 8
  %list_tag_ptr1178 = getelementptr inbounds i32, ptr %list_tag_base1177, i64 %23
  store double 5.000000e+01, ptr %list_value_ptr1174, align 8
  store i32 0, ptr %list_tag_ptr1178, align 4
  %list_len_inc1179 = add i32 %list_len1148, 1
  store i32 %list_len_inc1179, ptr %list_length_ptr1147, align 4
  %list_length_ptr_base1197 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1198 = getelementptr inbounds i32, ptr %list_length_ptr_base1197, i64 %18
  %list_len1199 = load i32, ptr %list_length_ptr1198, align 4
  %list_extend_keep_going12055244.not = icmp eq i32 %list_len1199, 0
  br i1 %list_extend_keep_going12055244.not, label %list_extend_after1203, label %list_extend_body1202.lr.ph

list_extend_body1202.lr.ph:                       ; preds = %list_grow_after1155
  %24 = sext i32 %list_id941 to i64
  br label %list_extend_body1202

list_extend_body1202:                             ; preds = %list_extend_body1202.lr.ph, %list_grow_after1228
  %storemerge51505245 = phi i32 [ 0, %list_extend_body1202.lr.ph ], [ %list_extend_next1254, %list_grow_after1228 ]
  %list_value_base_slot_base1208 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1209 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1208, i64 %18
  %list_value_base1210 = load ptr, ptr %list_value_base_slot1209, align 8
  %25 = sext i32 %storemerge51505245 to i64
  %list_value_ptr1211 = getelementptr inbounds double, ptr %list_value_base1210, i64 %25
  %list_tag_base_slot_base1212 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1213 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1212, i64 %18
  %list_tag_base1214 = load ptr, ptr %list_tag_base_slot1213, align 8
  %list_tag_ptr1215 = getelementptr inbounds i32, ptr %list_tag_base1214, i64 %25
  %list_value1216 = load double, ptr %list_value_ptr1211, align 8
  %list_tag1217 = load i32, ptr %list_tag_ptr1215, align 4
  %list_length_ptr_base1219 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1220 = getelementptr inbounds i32, ptr %list_length_ptr_base1219, i64 %24
  %list_len1221 = load i32, ptr %list_length_ptr1220, align 4
  %list_capacity_ptr_base1223 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1224 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1223, i64 %24
  %list_capacity1225 = load i32, ptr %list_capacity_ptr1224, align 4
  %list_needs_growth1226.not = icmp ult i32 %list_len1221, %list_capacity1225
  br i1 %list_needs_growth1226.not, label %list_grow_after1228, label %list_grow1227

list_extend_after1203:                            ; preds = %list_grow_after1228, %list_grow_after1155
  %list_length_ptr_base1297 = load ptr, ptr @pyib_list_lengths, align 8
  %26 = sext i32 %list_id941 to i64
  %list_length_ptr1298 = getelementptr inbounds i32, ptr %list_length_ptr_base1297, i64 %26
  %list_len1299 = load i32, ptr %list_length_ptr1298, align 4
  %list_value_base_slot_base1301 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1302 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1301, i64 %26
  %list_value_base1303 = load ptr, ptr %list_value_base_slot1302, align 8
  %list_tag_base_slot_base1305 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1306 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1305, i64 %26
  %list_tag_base1307 = load ptr, ptr %list_tag_base_slot1306, align 8
  %list_value1309 = load double, ptr %list_value_base1303, align 8
  %list_tag1310 = load i32, ptr %list_tag_base1307, align 4
  %pop_idx_next_len = add i32 %list_len1299, -1
  %pop_idx_shift_keep_going5246.not = icmp eq i32 %pop_idx_next_len, 0
  br i1 %pop_idx_shift_keep_going5246.not, label %pop_idx_shift_after, label %pop_idx_shift_body

list_grow1227:                                    ; preds = %list_extend_body1202
  %list_capacity_doubled1229 = shl i32 %list_capacity1225, 1
  %list_required_capacity1230 = add i32 %list_len1221, 1
  %list_new_capacity1232 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1229, i32 %list_required_capacity1230)
  %list_value_bytes1233 = shl i32 %list_new_capacity1232, 3
  %list_tag_bytes1234 = shl i32 %list_new_capacity1232, 2
  %list_value_base_slot1236 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1208, i64 %24
  %list_tag_base_slot1238 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1212, i64 %24
  %old_list_values1239 = load ptr, ptr %list_value_base_slot1236, align 8
  %old_list_tags1240 = load ptr, ptr %list_tag_base_slot1238, align 8
  %new_list_values1241 = tail call ptr @realloc(ptr %old_list_values1239, i32 %list_value_bytes1233)
  %new_list_tags1242 = tail call ptr @realloc(ptr %old_list_tags1240, i32 %list_tag_bytes1234)
  store ptr %new_list_values1241, ptr %list_value_base_slot1236, align 8
  store ptr %new_list_tags1242, ptr %list_tag_base_slot1238, align 8
  store i32 %list_new_capacity1232, ptr %list_capacity_ptr1224, align 4
  br label %list_grow_after1228

list_grow_after1228:                              ; preds = %list_grow1227, %list_extend_body1202
  %list_value_base_slot_base1244 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1245 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1244, i64 %24
  %list_value_base1246 = load ptr, ptr %list_value_base_slot1245, align 8
  %27 = sext i32 %list_len1221 to i64
  %list_value_ptr1247 = getelementptr inbounds double, ptr %list_value_base1246, i64 %27
  %list_tag_base_slot_base1248 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1249 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1248, i64 %24
  %list_tag_base1250 = load ptr, ptr %list_tag_base_slot1249, align 8
  %list_tag_ptr1251 = getelementptr inbounds i32, ptr %list_tag_base1250, i64 %27
  store double %list_value1216, ptr %list_value_ptr1247, align 8
  store i32 %list_tag1217, ptr %list_tag_ptr1251, align 4
  %list_len_inc1252 = add i32 %list_len1221, 1
  store i32 %list_len_inc1252, ptr %list_length_ptr1220, align 4
  %list_extend_next1254 = add nuw i32 %storemerge51505245, 1
  %list_extend_keep_going1205 = icmp ult i32 %list_extend_next1254, %list_len1199
  br i1 %list_extend_keep_going1205, label %list_extend_body1202, label %list_extend_after1203

pop_idx_shift_body:                               ; preds = %list_extend_after1203, %pop_idx_shift_body
  %storemerge51515247 = phi i32 [ %pop_idx_shift_src, %pop_idx_shift_body ], [ 0, %list_extend_after1203 ]
  %pop_idx_shift_src = add nuw i32 %storemerge51515247, 1
  %list_value_base1315 = load ptr, ptr %list_value_base_slot1302, align 8
  %28 = sext i32 %pop_idx_shift_src to i64
  %list_value_ptr1316 = getelementptr inbounds double, ptr %list_value_base1315, i64 %28
  %list_tag_base1319 = load ptr, ptr %list_tag_base_slot1306, align 8
  %list_tag_ptr1320 = getelementptr inbounds i32, ptr %list_tag_base1319, i64 %28
  %list_value1321 = load double, ptr %list_value_ptr1316, align 8
  %list_tag1322 = load i32, ptr %list_tag_ptr1320, align 4
  %29 = sext i32 %storemerge51515247 to i64
  %list_value_ptr1327 = getelementptr inbounds double, ptr %list_value_base1315, i64 %29
  %list_tag_ptr1331 = getelementptr inbounds i32, ptr %list_tag_base1319, i64 %29
  store double %list_value1321, ptr %list_value_ptr1327, align 8
  store i32 %list_tag1322, ptr %list_tag_ptr1331, align 4
  %pop_idx_shift_keep_going = icmp ult i32 %pop_idx_shift_src, %pop_idx_next_len
  br i1 %pop_idx_shift_keep_going, label %pop_idx_shift_body, label %pop_idx_shift_after

pop_idx_shift_after:                              ; preds = %pop_idx_shift_body, %list_extend_after1203
  store i32 %pop_idx_next_len, ptr %list_length_ptr1298, align 4
  %is_number_tag = icmp eq i32 %list_tag1310, 0
  br i1 %is_number_tag, label %num_guard_ok, label %num_guard_fail

num_guard_ok:                                     ; preds = %pop_idx_shift_after
  %print_number_call1487 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.196, double %list_value1309)
  %putchar5158 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base1538 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1539 = getelementptr inbounds i32, ptr %list_length_ptr_base1538, i64 %26
  %list_len1540 = load i32, ptr %list_length_ptr1539, align 4
  %print_list_keep_going15465248.not = icmp eq i32 %list_len1540, 0
  br i1 %print_list_keep_going15465248.not, label %print_list_after1544, label %print_list_value1550.peel

print_list_value1550.peel:                        ; preds = %num_guard_ok
  %list_value_base_slot_base1553.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1554.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1553.peel, i64 %26
  %list_value_base1555.peel = load ptr, ptr %list_value_base_slot1554.peel, align 8
  %list_value1561.peel = load double, ptr %list_value_base1555.peel, align 8
  %print_inline_number_call1563.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value1561.peel)
  %print_list_keep_going1546.peel.not = icmp eq i32 %list_len1540, 1
  br i1 %print_list_keep_going1546.peel.not, label %print_list_after1544, label %print_list_body1543

num_guard_fail:                                   ; preds = %pop_idx_shift_after
  tail call void @exit(i32 1) #3
  unreachable

print_list_body1543:                              ; preds = %print_list_value1550.peel, %print_list_body1543
  %storemerge51595249 = phi i32 [ %print_list_next1565, %print_list_body1543 ], [ 1, %print_list_value1550.peel ]
  %print_list_comma_call1551 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base1553 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1554 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1553, i64 %26
  %list_value_base1555 = load ptr, ptr %list_value_base_slot1554, align 8
  %30 = sext i32 %storemerge51595249 to i64
  %list_value_ptr1556 = getelementptr inbounds double, ptr %list_value_base1555, i64 %30
  %list_value1561 = load double, ptr %list_value_ptr1556, align 8
  %print_inline_number_call1563 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value1561)
  %print_list_next1565 = add nuw i32 %storemerge51595249, 1
  %print_list_keep_going1546 = icmp ult i32 %print_list_next1565, %list_len1540
  br i1 %print_list_keep_going1546, label %print_list_body1543, label %print_list_after1544, !llvm.loop !4

print_list_after1544:                             ; preds = %print_list_body1543, %print_list_value1550.peel, %num_guard_ok
  %puts5160 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_length_ptr_base1690 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1691 = getelementptr inbounds i32, ptr %list_length_ptr_base1690, i64 %26
  %list_len1692 = load i32, ptr %list_length_ptr1691, align 4
  %list_value_base_slot_base1694 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1695 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1694, i64 %26
  %list_value_base1696 = load ptr, ptr %list_value_base_slot1695, align 8
  %list_value_ptr1697 = getelementptr inbounds nuw i8, ptr %list_value_base1696, i64 16
  %list_tag_base_slot_base1698 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1699 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1698, i64 %26
  %list_tag_base1700 = load ptr, ptr %list_tag_base_slot1699, align 8
  %list_tag_ptr1701 = getelementptr inbounds nuw i8, ptr %list_tag_base1700, i64 8
  %list_value1702 = load double, ptr %list_value_ptr1697, align 8
  %list_tag1703 = load i32, ptr %list_tag_ptr1701, align 4
  %pop_idx_next_len1704 = add i32 %list_len1692, -1
  %pop_idx_shift_keep_going17105250 = icmp ugt i32 %pop_idx_next_len1704, 2
  br i1 %pop_idx_shift_keep_going17105250, label %pop_idx_shift_body1707, label %pop_idx_shift_after1708

pop_idx_shift_body1707:                           ; preds = %print_list_after1544, %pop_idx_shift_body1707
  %storemerge51635251 = phi i32 [ %pop_idx_shift_src1712, %pop_idx_shift_body1707 ], [ 2, %print_list_after1544 ]
  %pop_idx_shift_src1712 = add nuw i32 %storemerge51635251, 1
  %list_value_base1716 = load ptr, ptr %list_value_base_slot1695, align 8
  %31 = sext i32 %pop_idx_shift_src1712 to i64
  %list_value_ptr1717 = getelementptr inbounds double, ptr %list_value_base1716, i64 %31
  %list_tag_base1720 = load ptr, ptr %list_tag_base_slot1699, align 8
  %list_tag_ptr1721 = getelementptr inbounds i32, ptr %list_tag_base1720, i64 %31
  %list_value1722 = load double, ptr %list_value_ptr1717, align 8
  %list_tag1723 = load i32, ptr %list_tag_ptr1721, align 4
  %32 = sext i32 %storemerge51635251 to i64
  %list_value_ptr1728 = getelementptr inbounds double, ptr %list_value_base1716, i64 %32
  %list_tag_ptr1732 = getelementptr inbounds i32, ptr %list_tag_base1720, i64 %32
  store double %list_value1722, ptr %list_value_ptr1728, align 8
  store i32 %list_tag1723, ptr %list_tag_ptr1732, align 4
  %pop_idx_shift_keep_going1710 = icmp ult i32 %pop_idx_shift_src1712, %pop_idx_next_len1704
  br i1 %pop_idx_shift_keep_going1710, label %pop_idx_shift_body1707, label %pop_idx_shift_after1708

pop_idx_shift_after1708:                          ; preds = %pop_idx_shift_body1707, %print_list_after1544
  store i32 %pop_idx_next_len1704, ptr %list_length_ptr1691, align 4
  %is_number_tag1747 = icmp eq i32 %list_tag1703, 0
  br i1 %is_number_tag1747, label %num_guard_ok1745, label %num_guard_fail1746

num_guard_ok1745:                                 ; preds = %pop_idx_shift_after1708
  %print_number_call1894 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.196, double %list_value1702)
  %putchar5170 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base1945 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1946 = getelementptr inbounds i32, ptr %list_length_ptr_base1945, i64 %26
  %list_len1947 = load i32, ptr %list_length_ptr1946, align 4
  %print_list_keep_going19535252.not = icmp eq i32 %list_len1947, 0
  br i1 %print_list_keep_going19535252.not, label %print_list_after1951, label %print_list_value1957.peel

print_list_value1957.peel:                        ; preds = %num_guard_ok1745
  %list_value_base_slot_base1960.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1961.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1960.peel, i64 %26
  %list_value_base1962.peel = load ptr, ptr %list_value_base_slot1961.peel, align 8
  %list_value1968.peel = load double, ptr %list_value_base1962.peel, align 8
  %print_inline_number_call1970.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value1968.peel)
  %print_list_keep_going1953.peel.not = icmp eq i32 %list_len1947, 1
  br i1 %print_list_keep_going1953.peel.not, label %print_list_after1951, label %print_list_body1950

num_guard_fail1746:                               ; preds = %pop_idx_shift_after1708
  tail call void @exit(i32 1) #3
  unreachable

print_list_body1950:                              ; preds = %print_list_value1957.peel, %print_list_body1950
  %storemerge51715253 = phi i32 [ %print_list_next1972, %print_list_body1950 ], [ 1, %print_list_value1957.peel ]
  %print_list_comma_call1958 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base1960 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1961 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1960, i64 %26
  %list_value_base1962 = load ptr, ptr %list_value_base_slot1961, align 8
  %33 = sext i32 %storemerge51715253 to i64
  %list_value_ptr1963 = getelementptr inbounds double, ptr %list_value_base1962, i64 %33
  %list_value1968 = load double, ptr %list_value_ptr1963, align 8
  %print_inline_number_call1970 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value1968)
  %print_list_next1972 = add nuw i32 %storemerge51715253, 1
  %print_list_keep_going1953 = icmp ult i32 %print_list_next1972, %list_len1947
  br i1 %print_list_keep_going1953, label %print_list_body1950, label %print_list_after1951, !llvm.loop !5

print_list_after1951:                             ; preds = %print_list_body1950, %print_list_value1957.peel, %num_guard_ok1745
  %puts5172 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_id2063 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2064 = add i32 %list_id2063, 1
  store i32 %next_list_id2064, ptr @pyib_next_list_id, align 4
  %list_table_capacity2065 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2066.not = icmp ult i32 %list_id2063, %list_table_capacity2065
  br i1 %list_table_needs_growth2066.not, label %list_table_grow_after2068, label %list_table_grow2067

list_table_grow2067:                              ; preds = %print_list_after1951
  %list_table_is_empty2069 = icmp eq i32 %list_table_capacity2065, 0
  %list_table_doubled2070 = shl i32 %list_table_capacity2065, 1
  %list_table_new_capacity2071 = select i1 %list_table_is_empty2069, i32 256, i32 %list_table_doubled2070
  %list_table_ptr_bytes2072 = shl i32 %list_table_new_capacity2071, 3
  %list_table_i32_bytes2073 = shl i32 %list_table_new_capacity2071, 2
  %list_table_old2074 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2075 = tail call ptr @realloc(ptr %list_table_old2074, i32 %list_table_ptr_bytes2072)
  store ptr %list_table_new2075, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2076 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2077 = tail call ptr @realloc(ptr %list_table_old2076, i32 %list_table_ptr_bytes2072)
  store ptr %list_table_new2077, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2078 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2079 = tail call ptr @realloc(ptr %list_table_old2078, i32 %list_table_i32_bytes2073)
  store ptr %list_table_new2079, ptr @pyib_list_lengths, align 8
  %list_table_old2080 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2081 = tail call ptr @realloc(ptr %list_table_old2080, i32 %list_table_i32_bytes2073)
  store ptr %list_table_new2081, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2071, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2068

list_table_grow_after2068:                        ; preds = %list_table_grow2067, %print_list_after1951
  %list_length_ptr_base2082 = load ptr, ptr @pyib_list_lengths, align 8
  %34 = sext i32 %list_id2063 to i64
  %list_length_ptr2083 = getelementptr inbounds i32, ptr %list_length_ptr_base2082, i64 %34
  store i32 0, ptr %list_length_ptr2083, align 4
  %list_capacity_ptr_base2084 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2085 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2084, i64 %34
  store i32 8, ptr %list_capacity_ptr2085, align 4
  %list_values_alloc2086 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2087 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2088 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2089 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2088, i64 %34
  %list_tag_base_slot_base2090 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2091 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2090, i64 %34
  store ptr %list_values_alloc2086, ptr %list_value_base_slot2089, align 8
  store ptr %list_tags_alloc2087, ptr %list_tag_base_slot2091, align 8
  %list_id2097 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2098 = add i32 %list_id2097, 1
  store i32 %next_list_id2098, ptr @pyib_next_list_id, align 4
  %list_table_capacity2099 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2100.not = icmp ult i32 %list_id2097, %list_table_capacity2099
  br i1 %list_table_needs_growth2100.not, label %list_table_grow_after2102, label %list_table_grow2101

list_table_grow2101:                              ; preds = %list_table_grow_after2068
  %list_table_is_empty2103 = icmp eq i32 %list_table_capacity2099, 0
  %list_table_doubled2104 = shl i32 %list_table_capacity2099, 1
  %list_table_new_capacity2105 = select i1 %list_table_is_empty2103, i32 256, i32 %list_table_doubled2104
  %list_table_ptr_bytes2106 = shl i32 %list_table_new_capacity2105, 3
  %list_table_i32_bytes2107 = shl i32 %list_table_new_capacity2105, 2
  %list_table_new2109 = tail call ptr @realloc(ptr %list_value_base_slot_base2088, i32 %list_table_ptr_bytes2106)
  store ptr %list_table_new2109, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2110 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2111 = tail call ptr @realloc(ptr %list_table_old2110, i32 %list_table_ptr_bytes2106)
  store ptr %list_table_new2111, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2112 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2113 = tail call ptr @realloc(ptr %list_table_old2112, i32 %list_table_i32_bytes2107)
  store ptr %list_table_new2113, ptr @pyib_list_lengths, align 8
  %list_table_old2114 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2115 = tail call ptr @realloc(ptr %list_table_old2114, i32 %list_table_i32_bytes2107)
  store ptr %list_table_new2115, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2105, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2102

list_table_grow_after2102:                        ; preds = %list_table_grow2101, %list_table_grow_after2068
  %list_length_ptr_base2116 = load ptr, ptr @pyib_list_lengths, align 8
  %35 = sext i32 %list_id2097 to i64
  %list_length_ptr2117 = getelementptr inbounds i32, ptr %list_length_ptr_base2116, i64 %35
  store i32 0, ptr %list_length_ptr2117, align 4
  %list_capacity_ptr_base2118 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2119 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2118, i64 %35
  store i32 8, ptr %list_capacity_ptr2119, align 4
  %list_values_alloc2120 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2121 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2122 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2123 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2122, i64 %35
  %list_tag_base_slot_base2124 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2125 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2124, i64 %35
  store ptr %list_values_alloc2120, ptr %list_value_base_slot2123, align 8
  store ptr %list_tags_alloc2121, ptr %list_tag_base_slot2125, align 8
  %list_length_ptr_base2128 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2129 = getelementptr inbounds i32, ptr %list_length_ptr_base2128, i64 %35
  %list_len2130 = load i32, ptr %list_length_ptr2129, align 4
  %list_capacity_ptr_base2132 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2133 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2132, i64 %35
  %list_capacity2134 = load i32, ptr %list_capacity_ptr2133, align 4
  %list_needs_growth2135.not = icmp ult i32 %list_len2130, %list_capacity2134
  br i1 %list_needs_growth2135.not, label %list_grow_after2137, label %list_grow2136

list_grow2136:                                    ; preds = %list_table_grow_after2102
  %list_capacity_doubled2138 = shl i32 %list_capacity2134, 1
  %list_required_capacity2139 = add i32 %list_len2130, 1
  %list_new_capacity2141 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2138, i32 %list_required_capacity2139)
  %list_value_bytes2142 = shl i32 %list_new_capacity2141, 3
  %list_tag_bytes2143 = shl i32 %list_new_capacity2141, 2
  %old_list_values2148 = load ptr, ptr %list_value_base_slot2123, align 8
  %new_list_values2150 = tail call ptr @realloc(ptr %old_list_values2148, i32 %list_value_bytes2142)
  %new_list_tags2151 = tail call ptr @realloc(ptr %list_tags_alloc2121, i32 %list_tag_bytes2143)
  store ptr %new_list_values2150, ptr %list_value_base_slot2123, align 8
  store ptr %new_list_tags2151, ptr %list_tag_base_slot2125, align 8
  store i32 %list_new_capacity2141, ptr %list_capacity_ptr2133, align 4
  br label %list_grow_after2137

list_grow_after2137:                              ; preds = %list_grow2136, %list_table_grow_after2102
  %list_value_base_slot_base2153 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2154 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2153, i64 %35
  %list_value_base2155 = load ptr, ptr %list_value_base_slot2154, align 8
  %36 = sext i32 %list_len2130 to i64
  %list_value_ptr2156 = getelementptr inbounds double, ptr %list_value_base2155, i64 %36
  %list_tag_base_slot_base2157 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2158 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2157, i64 %35
  %list_tag_base2159 = load ptr, ptr %list_tag_base_slot2158, align 8
  %list_tag_ptr2160 = getelementptr inbounds i32, ptr %list_tag_base2159, i64 %36
  store double 1.000000e+00, ptr %list_value_ptr2156, align 8
  store i32 0, ptr %list_tag_ptr2160, align 4
  %list_len_inc2161 = add i32 %list_len2130, 1
  store i32 %list_len_inc2161, ptr %list_length_ptr2129, align 4
  %list_length_ptr_base2163 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2164 = getelementptr inbounds i32, ptr %list_length_ptr_base2163, i64 %35
  %list_len2165 = load i32, ptr %list_length_ptr2164, align 4
  %list_capacity_ptr_base2167 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2168 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2167, i64 %35
  %list_capacity2169 = load i32, ptr %list_capacity_ptr2168, align 4
  %list_needs_growth2170.not = icmp ult i32 %list_len2165, %list_capacity2169
  br i1 %list_needs_growth2170.not, label %list_grow_after2172, label %list_grow2171

list_grow2171:                                    ; preds = %list_grow_after2137
  %list_capacity_doubled2173 = shl i32 %list_capacity2169, 1
  %list_required_capacity2174 = add i32 %list_len2165, 1
  %list_new_capacity2176 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2173, i32 %list_required_capacity2174)
  %list_value_bytes2177 = shl i32 %list_new_capacity2176, 3
  %list_tag_bytes2178 = shl i32 %list_new_capacity2176, 2
  %old_list_values2183 = load ptr, ptr %list_value_base_slot2154, align 8
  %old_list_tags2184 = load ptr, ptr %list_tag_base_slot2158, align 8
  %new_list_values2185 = tail call ptr @realloc(ptr %old_list_values2183, i32 %list_value_bytes2177)
  %new_list_tags2186 = tail call ptr @realloc(ptr %old_list_tags2184, i32 %list_tag_bytes2178)
  store ptr %new_list_values2185, ptr %list_value_base_slot2154, align 8
  store ptr %new_list_tags2186, ptr %list_tag_base_slot2158, align 8
  store i32 %list_new_capacity2176, ptr %list_capacity_ptr2168, align 4
  br label %list_grow_after2172

list_grow_after2172:                              ; preds = %list_grow2171, %list_grow_after2137
  %list_value_base_slot_base2188 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2189 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2188, i64 %35
  %list_value_base2190 = load ptr, ptr %list_value_base_slot2189, align 8
  %37 = sext i32 %list_len2165 to i64
  %list_value_ptr2191 = getelementptr inbounds double, ptr %list_value_base2190, i64 %37
  %list_tag_base_slot_base2192 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2193 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2192, i64 %35
  %list_tag_base2194 = load ptr, ptr %list_tag_base_slot2193, align 8
  %list_tag_ptr2195 = getelementptr inbounds i32, ptr %list_tag_base2194, i64 %37
  store double 2.000000e+00, ptr %list_value_ptr2191, align 8
  store i32 0, ptr %list_tag_ptr2195, align 4
  %list_len_inc2196 = add i32 %list_len2165, 1
  store i32 %list_len_inc2196, ptr %list_length_ptr2164, align 4
  %list_length_ptr_base2198 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2199 = getelementptr inbounds i32, ptr %list_length_ptr_base2198, i64 %35
  %list_len2200 = load i32, ptr %list_length_ptr2199, align 4
  %list_capacity_ptr_base2202 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2203 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2202, i64 %35
  %list_capacity2204 = load i32, ptr %list_capacity_ptr2203, align 4
  %list_needs_growth2205.not = icmp ult i32 %list_len2200, %list_capacity2204
  br i1 %list_needs_growth2205.not, label %list_grow_after2207, label %list_grow2206

list_grow2206:                                    ; preds = %list_grow_after2172
  %list_capacity_doubled2208 = shl i32 %list_capacity2204, 1
  %list_required_capacity2209 = add i32 %list_len2200, 1
  %list_new_capacity2211 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2208, i32 %list_required_capacity2209)
  %list_value_bytes2212 = shl i32 %list_new_capacity2211, 3
  %list_tag_bytes2213 = shl i32 %list_new_capacity2211, 2
  %old_list_values2218 = load ptr, ptr %list_value_base_slot2189, align 8
  %old_list_tags2219 = load ptr, ptr %list_tag_base_slot2193, align 8
  %new_list_values2220 = tail call ptr @realloc(ptr %old_list_values2218, i32 %list_value_bytes2212)
  %new_list_tags2221 = tail call ptr @realloc(ptr %old_list_tags2219, i32 %list_tag_bytes2213)
  store ptr %new_list_values2220, ptr %list_value_base_slot2189, align 8
  store ptr %new_list_tags2221, ptr %list_tag_base_slot2193, align 8
  store i32 %list_new_capacity2211, ptr %list_capacity_ptr2203, align 4
  br label %list_grow_after2207

list_grow_after2207:                              ; preds = %list_grow2206, %list_grow_after2172
  %list_value_base_slot_base2223 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2224 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2223, i64 %35
  %list_value_base2225 = load ptr, ptr %list_value_base_slot2224, align 8
  %38 = sext i32 %list_len2200 to i64
  %list_value_ptr2226 = getelementptr inbounds double, ptr %list_value_base2225, i64 %38
  %list_tag_base_slot_base2227 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2228 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2227, i64 %35
  %list_tag_base2229 = load ptr, ptr %list_tag_base_slot2228, align 8
  %list_tag_ptr2230 = getelementptr inbounds i32, ptr %list_tag_base2229, i64 %38
  store double 3.000000e+00, ptr %list_value_ptr2226, align 8
  store i32 0, ptr %list_tag_ptr2230, align 4
  %list_len_inc2231 = add i32 %list_len2200, 1
  store i32 %list_len_inc2231, ptr %list_length_ptr2199, align 4
  %list_length_ptr_base2233 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2234 = getelementptr inbounds i32, ptr %list_length_ptr_base2233, i64 %35
  %list_len2235 = load i32, ptr %list_length_ptr2234, align 4
  %list_capacity_ptr_base2237 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2238 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2237, i64 %35
  %list_capacity2239 = load i32, ptr %list_capacity_ptr2238, align 4
  %list_needs_growth2240.not = icmp ult i32 %list_len2235, %list_capacity2239
  br i1 %list_needs_growth2240.not, label %list_grow_after2242, label %list_grow2241

list_grow2241:                                    ; preds = %list_grow_after2207
  %list_capacity_doubled2243 = shl i32 %list_capacity2239, 1
  %list_required_capacity2244 = add i32 %list_len2235, 1
  %list_new_capacity2246 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2243, i32 %list_required_capacity2244)
  %list_value_bytes2247 = shl i32 %list_new_capacity2246, 3
  %list_tag_bytes2248 = shl i32 %list_new_capacity2246, 2
  %old_list_values2253 = load ptr, ptr %list_value_base_slot2224, align 8
  %old_list_tags2254 = load ptr, ptr %list_tag_base_slot2228, align 8
  %new_list_values2255 = tail call ptr @realloc(ptr %old_list_values2253, i32 %list_value_bytes2247)
  %new_list_tags2256 = tail call ptr @realloc(ptr %old_list_tags2254, i32 %list_tag_bytes2248)
  store ptr %new_list_values2255, ptr %list_value_base_slot2224, align 8
  store ptr %new_list_tags2256, ptr %list_tag_base_slot2228, align 8
  store i32 %list_new_capacity2246, ptr %list_capacity_ptr2238, align 4
  br label %list_grow_after2242

list_grow_after2242:                              ; preds = %list_grow2241, %list_grow_after2207
  %list_value_base_slot_base2258 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2259 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2258, i64 %35
  %list_value_base2260 = load ptr, ptr %list_value_base_slot2259, align 8
  %39 = sext i32 %list_len2235 to i64
  %list_value_ptr2261 = getelementptr inbounds double, ptr %list_value_base2260, i64 %39
  %list_tag_base_slot_base2262 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2263 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2262, i64 %35
  %list_tag_base2264 = load ptr, ptr %list_tag_base_slot2263, align 8
  %list_tag_ptr2265 = getelementptr inbounds i32, ptr %list_tag_base2264, i64 %39
  store double 2.000000e+00, ptr %list_value_ptr2261, align 8
  store i32 0, ptr %list_tag_ptr2265, align 4
  %list_len_inc2266 = add i32 %list_len2235, 1
  store i32 %list_len_inc2266, ptr %list_length_ptr2234, align 4
  %list_length_ptr_base2268 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2269 = getelementptr inbounds i32, ptr %list_length_ptr_base2268, i64 %35
  %list_len2270 = load i32, ptr %list_length_ptr2269, align 4
  %list_capacity_ptr_base2272 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2273 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2272, i64 %35
  %list_capacity2274 = load i32, ptr %list_capacity_ptr2273, align 4
  %list_needs_growth2275.not = icmp ult i32 %list_len2270, %list_capacity2274
  br i1 %list_needs_growth2275.not, label %list_grow_after2277, label %list_grow2276

list_grow2276:                                    ; preds = %list_grow_after2242
  %list_capacity_doubled2278 = shl i32 %list_capacity2274, 1
  %list_required_capacity2279 = add i32 %list_len2270, 1
  %list_new_capacity2281 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2278, i32 %list_required_capacity2279)
  %list_value_bytes2282 = shl i32 %list_new_capacity2281, 3
  %list_tag_bytes2283 = shl i32 %list_new_capacity2281, 2
  %old_list_values2288 = load ptr, ptr %list_value_base_slot2259, align 8
  %old_list_tags2289 = load ptr, ptr %list_tag_base_slot2263, align 8
  %new_list_values2290 = tail call ptr @realloc(ptr %old_list_values2288, i32 %list_value_bytes2282)
  %new_list_tags2291 = tail call ptr @realloc(ptr %old_list_tags2289, i32 %list_tag_bytes2283)
  store ptr %new_list_values2290, ptr %list_value_base_slot2259, align 8
  store ptr %new_list_tags2291, ptr %list_tag_base_slot2263, align 8
  store i32 %list_new_capacity2281, ptr %list_capacity_ptr2273, align 4
  br label %list_grow_after2277

list_grow_after2277:                              ; preds = %list_grow2276, %list_grow_after2242
  %list_value_base_slot_base2293 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2294 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2293, i64 %35
  %list_value_base2295 = load ptr, ptr %list_value_base_slot2294, align 8
  %40 = sext i32 %list_len2270 to i64
  %list_value_ptr2296 = getelementptr inbounds double, ptr %list_value_base2295, i64 %40
  %list_tag_base_slot_base2297 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2298 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2297, i64 %35
  %list_tag_base2299 = load ptr, ptr %list_tag_base_slot2298, align 8
  %list_tag_ptr2300 = getelementptr inbounds i32, ptr %list_tag_base2299, i64 %40
  store double 4.000000e+00, ptr %list_value_ptr2296, align 8
  store i32 0, ptr %list_tag_ptr2300, align 4
  %list_len_inc2301 = add i32 %list_len2270, 1
  store i32 %list_len_inc2301, ptr %list_length_ptr2269, align 4
  %list_length_ptr_base2319 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2320 = getelementptr inbounds i32, ptr %list_length_ptr_base2319, i64 %35
  %list_len2321 = load i32, ptr %list_length_ptr2320, align 4
  %list_extend_keep_going23275254.not = icmp eq i32 %list_len2321, 0
  br i1 %list_extend_keep_going23275254.not, label %list_extend_after2325, label %list_extend_body2324.lr.ph

list_extend_body2324.lr.ph:                       ; preds = %list_grow_after2277
  %41 = sext i32 %list_id2063 to i64
  br label %list_extend_body2324

list_extend_body2324:                             ; preds = %list_extend_body2324.lr.ph, %list_grow_after2350
  %storemerge51755255 = phi i32 [ 0, %list_extend_body2324.lr.ph ], [ %list_extend_next2376, %list_grow_after2350 ]
  %list_value_base_slot_base2330 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2331 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2330, i64 %35
  %list_value_base2332 = load ptr, ptr %list_value_base_slot2331, align 8
  %42 = sext i32 %storemerge51755255 to i64
  %list_value_ptr2333 = getelementptr inbounds double, ptr %list_value_base2332, i64 %42
  %list_tag_base_slot_base2334 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2335 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2334, i64 %35
  %list_tag_base2336 = load ptr, ptr %list_tag_base_slot2335, align 8
  %list_tag_ptr2337 = getelementptr inbounds i32, ptr %list_tag_base2336, i64 %42
  %list_value2338 = load double, ptr %list_value_ptr2333, align 8
  %list_tag2339 = load i32, ptr %list_tag_ptr2337, align 4
  %list_length_ptr_base2341 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2342 = getelementptr inbounds i32, ptr %list_length_ptr_base2341, i64 %41
  %list_len2343 = load i32, ptr %list_length_ptr2342, align 4
  %list_capacity_ptr_base2345 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2346 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2345, i64 %41
  %list_capacity2347 = load i32, ptr %list_capacity_ptr2346, align 4
  %list_needs_growth2348.not = icmp ult i32 %list_len2343, %list_capacity2347
  br i1 %list_needs_growth2348.not, label %list_grow_after2350, label %list_grow2349

list_extend_after2325:                            ; preds = %list_grow_after2350, %list_grow_after2277
  %list_length_ptr_base2419 = load ptr, ptr @pyib_list_lengths, align 8
  %43 = sext i32 %list_id2063 to i64
  %list_length_ptr2420 = getelementptr inbounds i32, ptr %list_length_ptr_base2419, i64 %43
  %list_len2421 = load i32, ptr %list_length_ptr2420, align 4
  %remove_found = alloca i32, align 4
  %remove_found_pos = alloca i32, align 4
  store i32 0, ptr %remove_found, align 4
  store i32 -1, ptr %remove_found_pos, align 4
  %remove_scan_keep_going5258.not = icmp eq i32 %list_len2421, 0
  br i1 %remove_scan_keep_going5258.not, label %remove_scan_after, label %remove_scan_body.lr.ph

remove_scan_body.lr.ph:                           ; preds = %list_extend_after2325
  %list_value_base_slot_base2424 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2425 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2424, i64 %43
  %list_value_base2426 = load ptr, ptr %list_value_base_slot2425, align 8
  %list_tag_base_slot_base2428 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2429 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2428, i64 %43
  %list_tag_base2430 = load ptr, ptr %list_tag_base_slot2429, align 8
  br label %remove_scan_body

list_grow2349:                                    ; preds = %list_extend_body2324
  %list_capacity_doubled2351 = shl i32 %list_capacity2347, 1
  %list_required_capacity2352 = add i32 %list_len2343, 1
  %list_new_capacity2354 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2351, i32 %list_required_capacity2352)
  %list_value_bytes2355 = shl i32 %list_new_capacity2354, 3
  %list_tag_bytes2356 = shl i32 %list_new_capacity2354, 2
  %list_value_base_slot2358 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2330, i64 %41
  %list_tag_base_slot2360 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2334, i64 %41
  %old_list_values2361 = load ptr, ptr %list_value_base_slot2358, align 8
  %old_list_tags2362 = load ptr, ptr %list_tag_base_slot2360, align 8
  %new_list_values2363 = tail call ptr @realloc(ptr %old_list_values2361, i32 %list_value_bytes2355)
  %new_list_tags2364 = tail call ptr @realloc(ptr %old_list_tags2362, i32 %list_tag_bytes2356)
  store ptr %new_list_values2363, ptr %list_value_base_slot2358, align 8
  store ptr %new_list_tags2364, ptr %list_tag_base_slot2360, align 8
  store i32 %list_new_capacity2354, ptr %list_capacity_ptr2346, align 4
  br label %list_grow_after2350

list_grow_after2350:                              ; preds = %list_grow2349, %list_extend_body2324
  %list_value_base_slot_base2366 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2367 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2366, i64 %41
  %list_value_base2368 = load ptr, ptr %list_value_base_slot2367, align 8
  %44 = sext i32 %list_len2343 to i64
  %list_value_ptr2369 = getelementptr inbounds double, ptr %list_value_base2368, i64 %44
  %list_tag_base_slot_base2370 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2371 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2370, i64 %41
  %list_tag_base2372 = load ptr, ptr %list_tag_base_slot2371, align 8
  %list_tag_ptr2373 = getelementptr inbounds i32, ptr %list_tag_base2372, i64 %44
  store double %list_value2338, ptr %list_value_ptr2369, align 8
  store i32 %list_tag2339, ptr %list_tag_ptr2373, align 4
  %list_len_inc2374 = add i32 %list_len2343, 1
  store i32 %list_len_inc2374, ptr %list_length_ptr2342, align 4
  %list_extend_next2376 = add nuw i32 %storemerge51755255, 1
  %list_extend_keep_going2327 = icmp ult i32 %list_extend_next2376, %list_len2321
  br i1 %list_extend_keep_going2327, label %list_extend_body2324, label %list_extend_after2325

remove_scan_body:                                 ; preds = %remove_scan_body.lr.ph, %remove_scan_body
  %remove_scan_next52565260 = phi i32 [ 0, %remove_scan_body.lr.ph ], [ %remove_scan_next, %remove_scan_body ]
  %remove_new_pos52575259 = phi i32 [ -1, %remove_scan_body.lr.ph ], [ %remove_new_pos, %remove_scan_body ]
  %45 = sext i32 %remove_scan_next52565260 to i64
  %list_value_ptr2427 = getelementptr inbounds double, ptr %list_value_base2426, i64 %45
  %list_tag_ptr2431 = getelementptr inbounds i32, ptr %list_tag_base2430, i64 %45
  %list_value2432 = load double, ptr %list_value_ptr2427, align 8
  %list_tag2433 = load i32, ptr %list_tag_ptr2431, align 4
  %value_eq = fcmp oeq double %list_value2432, 2.000000e+00
  %remove_current_found = load i32, ptr %remove_found, align 4
  %46 = or i32 %remove_current_found, %list_tag2433
  %47 = icmp eq i32 %46, 0
  %remove_should_store = and i1 %value_eq, %47
  store i1 %remove_should_store, ptr %remove_found, align 4
  %remove_new_pos = select i1 %remove_should_store, i32 %remove_scan_next52565260, i32 %remove_new_pos52575259
  %remove_scan_next = add nuw i32 %remove_scan_next52565260, 1
  %remove_scan_keep_going = icmp ult i32 %remove_scan_next, %list_len2421
  br i1 %remove_scan_keep_going, label %remove_scan_body, label %remove_scan_after

remove_scan_after:                                ; preds = %remove_scan_body, %list_extend_after2325
  %remove_new_pos5257.lcssa = phi i32 [ -1, %list_extend_after2325 ], [ %remove_new_pos, %remove_scan_body ]
  store i32 %remove_new_pos5257.lcssa, ptr %remove_found_pos, align 4
  %remove_found_final = load i32, ptr %remove_found, align 4
  %remove_not_found = icmp eq i32 %remove_found_final, 0
  br i1 %remove_not_found, label %remove_not_found2434, label %remove_shift

remove_not_found2434:                             ; preds = %remove_scan_after
  tail call void @exit(i32 1) #3
  unreachable

remove_shift:                                     ; preds = %remove_scan_after
  %remove_next_len = add i32 %list_len2421, -1
  %remove_shift_i = alloca i32, align 4
  %storemerge5176.in5262 = load i32, ptr %remove_found_pos, align 4
  %storemerge51765263 = add i32 %storemerge5176.in5262, 1
  store i32 %storemerge51765263, ptr %remove_shift_i, align 4
  %remove_shift_keep_going5264 = icmp ult i32 %storemerge51765263, %remove_next_len
  br i1 %remove_shift_keep_going5264, label %remove_shift_body.lr.ph, label %remove_shift_after

remove_shift_body.lr.ph:                          ; preds = %remove_shift
  %list_value_base_slot_base2438 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2439 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2438, i64 %43
  %list_tag_base_slot_base2442 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2443 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2442, i64 %43
  %remove_shift_i.promoted = load i32, ptr %remove_shift_i, align 4
  br label %remove_shift_body

remove_shift_body:                                ; preds = %remove_shift_body.lr.ph, %remove_shift_body
  %storemerge5176.in5267 = phi i32 [ %remove_shift_i.promoted, %remove_shift_body.lr.ph ], [ %storemerge5176, %remove_shift_body ]
  %storemerge51765266 = phi i32 [ %storemerge51765263, %remove_shift_body.lr.ph ], [ %storemerge5176, %remove_shift_body ]
  %storemerge5176.in5265 = phi i32 [ %storemerge5176.in5262, %remove_shift_body.lr.ph ], [ %storemerge5176.in5267, %remove_shift_body ]
  %list_value_base2440 = load ptr, ptr %list_value_base_slot2439, align 8
  %48 = sext i32 %storemerge51765266 to i64
  %list_value_ptr2441 = getelementptr inbounds double, ptr %list_value_base2440, i64 %48
  %list_tag_base2444 = load ptr, ptr %list_tag_base_slot2443, align 8
  %list_tag_ptr2445 = getelementptr inbounds i32, ptr %list_tag_base2444, i64 %48
  %list_value2446 = load double, ptr %list_value_ptr2441, align 8
  %list_tag2447 = load i32, ptr %list_tag_ptr2445, align 4
  %49 = sext i32 %storemerge5176.in5265 to i64
  %list_value_ptr2452 = getelementptr inbounds double, ptr %list_value_base2440, i64 %49
  %list_tag_ptr2456 = getelementptr inbounds i32, ptr %list_tag_base2444, i64 %49
  store double %list_value2446, ptr %list_value_ptr2452, align 8
  store i32 %list_tag2447, ptr %list_tag_ptr2456, align 4
  %storemerge5176 = add i32 %storemerge5176.in5267, 1
  %remove_shift_keep_going = icmp ult i32 %storemerge5176, %remove_next_len
  br i1 %remove_shift_keep_going, label %remove_shift_body, label %remove_shift_cond.remove_shift_after_crit_edge

remove_shift_cond.remove_shift_after_crit_edge:   ; preds = %remove_shift_body
  store i32 %storemerge5176, ptr %remove_shift_i, align 4
  br label %remove_shift_after

remove_shift_after:                               ; preds = %remove_shift_cond.remove_shift_after_crit_edge, %remove_shift
  store i32 %remove_next_len, ptr %list_length_ptr2420, align 4
  %putchar5183 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base2507 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2508 = getelementptr inbounds i32, ptr %list_length_ptr_base2507, i64 %43
  %list_len2509 = load i32, ptr %list_length_ptr2508, align 4
  %print_list_keep_going25155268.not = icmp eq i32 %list_len2509, 0
  br i1 %print_list_keep_going25155268.not, label %print_list_after2513, label %print_list_value2519.peel

print_list_value2519.peel:                        ; preds = %remove_shift_after
  %list_value_base_slot_base2522.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2523.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2522.peel, i64 %43
  %list_value_base2524.peel = load ptr, ptr %list_value_base_slot2523.peel, align 8
  %list_value2530.peel = load double, ptr %list_value_base2524.peel, align 8
  %print_inline_number_call2532.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value2530.peel)
  %print_list_keep_going2515.peel.not = icmp eq i32 %list_len2509, 1
  br i1 %print_list_keep_going2515.peel.not, label %print_list_after2513, label %print_list_body2512

print_list_body2512:                              ; preds = %print_list_value2519.peel, %print_list_body2512
  %storemerge51845269 = phi i32 [ %print_list_next2534, %print_list_body2512 ], [ 1, %print_list_value2519.peel ]
  %print_list_comma_call2520 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base2522 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2523 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2522, i64 %43
  %list_value_base2524 = load ptr, ptr %list_value_base_slot2523, align 8
  %50 = sext i32 %storemerge51845269 to i64
  %list_value_ptr2525 = getelementptr inbounds double, ptr %list_value_base2524, i64 %50
  %list_value2530 = load double, ptr %list_value_ptr2525, align 8
  %print_inline_number_call2532 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value2530)
  %print_list_next2534 = add nuw i32 %storemerge51845269, 1
  %print_list_keep_going2515 = icmp ult i32 %print_list_next2534, %list_len2509
  br i1 %print_list_keep_going2515, label %print_list_body2512, label %print_list_after2513, !llvm.loop !6

print_list_after2513:                             ; preds = %print_list_body2512, %print_list_value2519.peel, %remove_shift_after
  %puts5185 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_length_ptr_base2658 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2659 = getelementptr inbounds i32, ptr %list_length_ptr_base2658, i64 %43
  %list_len2660 = load i32, ptr %list_length_ptr2659, align 4
  %remove_found2662 = alloca i32, align 4
  %remove_found_pos2663 = alloca i32, align 4
  store i32 0, ptr %remove_found2662, align 4
  store i32 -1, ptr %remove_found_pos2663, align 4
  %remove_scan_keep_going26685272.not = icmp eq i32 %list_len2660, 0
  br i1 %remove_scan_keep_going26685272.not, label %remove_scan_after2666, label %remove_scan_body2665.lr.ph

remove_scan_body2665.lr.ph:                       ; preds = %print_list_after2513
  %list_value_base_slot_base2671 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2672 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2671, i64 %43
  %list_value_base2673 = load ptr, ptr %list_value_base_slot2672, align 8
  %list_tag_base_slot_base2675 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2676 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2675, i64 %43
  %list_tag_base2677 = load ptr, ptr %list_tag_base_slot2676, align 8
  br label %remove_scan_body2665

remove_scan_body2665:                             ; preds = %remove_scan_body2665.lr.ph, %remove_scan_body2665
  %remove_scan_next269052705274 = phi i32 [ 0, %remove_scan_body2665.lr.ph ], [ %remove_scan_next2690, %remove_scan_body2665 ]
  %remove_new_pos268852715273 = phi i32 [ -1, %remove_scan_body2665.lr.ph ], [ %remove_new_pos2688, %remove_scan_body2665 ]
  %51 = sext i32 %remove_scan_next269052705274 to i64
  %list_value_ptr2674 = getelementptr inbounds double, ptr %list_value_base2673, i64 %51
  %list_tag_ptr2678 = getelementptr inbounds i32, ptr %list_tag_base2677, i64 %51
  %list_value2679 = load double, ptr %list_value_ptr2674, align 8
  %list_tag2680 = load i32, ptr %list_tag_ptr2678, align 4
  %value_eq2682 = fcmp oeq double %list_value2679, 4.000000e+00
  %remove_current_found2684 = load i32, ptr %remove_found2662, align 4
  %52 = or i32 %remove_current_found2684, %list_tag2680
  %53 = icmp eq i32 %52, 0
  %remove_should_store2686 = and i1 %value_eq2682, %53
  store i1 %remove_should_store2686, ptr %remove_found2662, align 4
  %remove_new_pos2688 = select i1 %remove_should_store2686, i32 %remove_scan_next269052705274, i32 %remove_new_pos268852715273
  %remove_scan_next2690 = add nuw i32 %remove_scan_next269052705274, 1
  %remove_scan_keep_going2668 = icmp ult i32 %remove_scan_next2690, %list_len2660
  br i1 %remove_scan_keep_going2668, label %remove_scan_body2665, label %remove_scan_after2666

remove_scan_after2666:                            ; preds = %remove_scan_body2665, %print_list_after2513
  %remove_new_pos26885271.lcssa = phi i32 [ -1, %print_list_after2513 ], [ %remove_new_pos2688, %remove_scan_body2665 ]
  store i32 %remove_new_pos26885271.lcssa, ptr %remove_found_pos2663, align 4
  %remove_found_final2691 = load i32, ptr %remove_found2662, align 4
  %remove_not_found2692 = icmp eq i32 %remove_found_final2691, 0
  br i1 %remove_not_found2692, label %remove_not_found2693, label %remove_shift2694

remove_not_found2693:                             ; preds = %remove_scan_after2666
  tail call void @exit(i32 1) #3
  unreachable

remove_shift2694:                                 ; preds = %remove_scan_after2666
  %remove_next_len2698 = add i32 %list_len2660, -1
  %remove_shift_i2699 = alloca i32, align 4
  %storemerge5188.in5277 = load i32, ptr %remove_found_pos2663, align 4
  %storemerge51885278 = add i32 %storemerge5188.in5277, 1
  store i32 %storemerge51885278, ptr %remove_shift_i2699, align 4
  %remove_shift_keep_going27045279 = icmp ult i32 %storemerge51885278, %remove_next_len2698
  br i1 %remove_shift_keep_going27045279, label %remove_shift_body2701.lr.ph, label %remove_shift_after2702

remove_shift_body2701.lr.ph:                      ; preds = %remove_shift2694
  %list_value_base_slot_base2707 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2708 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2707, i64 %43
  %list_tag_base_slot_base2711 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2712 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2711, i64 %43
  %remove_shift_i2699.promoted = load i32, ptr %remove_shift_i2699, align 4
  br label %remove_shift_body2701

remove_shift_body2701:                            ; preds = %remove_shift_body2701.lr.ph, %remove_shift_body2701
  %storemerge5188.in5282 = phi i32 [ %remove_shift_i2699.promoted, %remove_shift_body2701.lr.ph ], [ %storemerge5188, %remove_shift_body2701 ]
  %storemerge51885281 = phi i32 [ %storemerge51885278, %remove_shift_body2701.lr.ph ], [ %storemerge5188, %remove_shift_body2701 ]
  %storemerge5188.in5280 = phi i32 [ %storemerge5188.in5277, %remove_shift_body2701.lr.ph ], [ %storemerge5188.in5282, %remove_shift_body2701 ]
  %list_value_base2709 = load ptr, ptr %list_value_base_slot2708, align 8
  %54 = sext i32 %storemerge51885281 to i64
  %list_value_ptr2710 = getelementptr inbounds double, ptr %list_value_base2709, i64 %54
  %list_tag_base2713 = load ptr, ptr %list_tag_base_slot2712, align 8
  %list_tag_ptr2714 = getelementptr inbounds i32, ptr %list_tag_base2713, i64 %54
  %list_value2715 = load double, ptr %list_value_ptr2710, align 8
  %list_tag2716 = load i32, ptr %list_tag_ptr2714, align 4
  %55 = sext i32 %storemerge5188.in5280 to i64
  %list_value_ptr2722 = getelementptr inbounds double, ptr %list_value_base2709, i64 %55
  %list_tag_ptr2726 = getelementptr inbounds i32, ptr %list_tag_base2713, i64 %55
  store double %list_value2715, ptr %list_value_ptr2722, align 8
  store i32 %list_tag2716, ptr %list_tag_ptr2726, align 4
  %storemerge5188 = add i32 %storemerge5188.in5282, 1
  %remove_shift_keep_going2704 = icmp ult i32 %storemerge5188, %remove_next_len2698
  br i1 %remove_shift_keep_going2704, label %remove_shift_body2701, label %remove_shift_cond2700.remove_shift_after2702_crit_edge

remove_shift_cond2700.remove_shift_after2702_crit_edge: ; preds = %remove_shift_body2701
  store i32 %storemerge5188, ptr %remove_shift_i2699, align 4
  br label %remove_shift_after2702

remove_shift_after2702:                           ; preds = %remove_shift_cond2700.remove_shift_after2702_crit_edge, %remove_shift2694
  store i32 %remove_next_len2698, ptr %list_length_ptr2659, align 4
  %putchar5195 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base2779 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2780 = getelementptr inbounds i32, ptr %list_length_ptr_base2779, i64 %43
  %list_len2781 = load i32, ptr %list_length_ptr2780, align 4
  %print_list_keep_going27875283.not = icmp eq i32 %list_len2781, 0
  br i1 %print_list_keep_going27875283.not, label %print_list_after2785, label %print_list_value2791.peel

print_list_value2791.peel:                        ; preds = %remove_shift_after2702
  %list_value_base_slot_base2794.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2795.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2794.peel, i64 %43
  %list_value_base2796.peel = load ptr, ptr %list_value_base_slot2795.peel, align 8
  %list_value2802.peel = load double, ptr %list_value_base2796.peel, align 8
  %print_inline_number_call2804.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value2802.peel)
  %print_list_keep_going2787.peel.not = icmp eq i32 %list_len2781, 1
  br i1 %print_list_keep_going2787.peel.not, label %print_list_after2785, label %print_list_body2784

print_list_body2784:                              ; preds = %print_list_value2791.peel, %print_list_body2784
  %storemerge51965284 = phi i32 [ %print_list_next2806, %print_list_body2784 ], [ 1, %print_list_value2791.peel ]
  %print_list_comma_call2792 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base2794 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2795 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2794, i64 %43
  %list_value_base2796 = load ptr, ptr %list_value_base_slot2795, align 8
  %56 = sext i32 %storemerge51965284 to i64
  %list_value_ptr2797 = getelementptr inbounds double, ptr %list_value_base2796, i64 %56
  %list_value2802 = load double, ptr %list_value_ptr2797, align 8
  %print_inline_number_call2804 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value2802)
  %print_list_next2806 = add nuw i32 %storemerge51965284, 1
  %print_list_keep_going2787 = icmp ult i32 %print_list_next2806, %list_len2781
  br i1 %print_list_keep_going2787, label %print_list_body2784, label %print_list_after2785, !llvm.loop !7

print_list_after2785:                             ; preds = %print_list_body2784, %print_list_value2791.peel, %remove_shift_after2702
  %puts5197 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_id2897 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2898 = add i32 %list_id2897, 1
  store i32 %next_list_id2898, ptr @pyib_next_list_id, align 4
  %list_table_capacity2899 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2900.not = icmp ult i32 %list_id2897, %list_table_capacity2899
  br i1 %list_table_needs_growth2900.not, label %list_table_grow_after2902, label %list_table_grow2901

list_table_grow2901:                              ; preds = %print_list_after2785
  %list_table_is_empty2903 = icmp eq i32 %list_table_capacity2899, 0
  %list_table_doubled2904 = shl i32 %list_table_capacity2899, 1
  %list_table_new_capacity2905 = select i1 %list_table_is_empty2903, i32 256, i32 %list_table_doubled2904
  %list_table_ptr_bytes2906 = shl i32 %list_table_new_capacity2905, 3
  %list_table_i32_bytes2907 = shl i32 %list_table_new_capacity2905, 2
  %list_table_old2908 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2909 = tail call ptr @realloc(ptr %list_table_old2908, i32 %list_table_ptr_bytes2906)
  store ptr %list_table_new2909, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2910 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2911 = tail call ptr @realloc(ptr %list_table_old2910, i32 %list_table_ptr_bytes2906)
  store ptr %list_table_new2911, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2912 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2913 = tail call ptr @realloc(ptr %list_table_old2912, i32 %list_table_i32_bytes2907)
  store ptr %list_table_new2913, ptr @pyib_list_lengths, align 8
  %list_table_old2914 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2915 = tail call ptr @realloc(ptr %list_table_old2914, i32 %list_table_i32_bytes2907)
  store ptr %list_table_new2915, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2905, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2902

list_table_grow_after2902:                        ; preds = %list_table_grow2901, %print_list_after2785
  %list_length_ptr_base2916 = load ptr, ptr @pyib_list_lengths, align 8
  %57 = sext i32 %list_id2897 to i64
  %list_length_ptr2917 = getelementptr inbounds i32, ptr %list_length_ptr_base2916, i64 %57
  store i32 0, ptr %list_length_ptr2917, align 4
  %list_capacity_ptr_base2918 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2919 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2918, i64 %57
  store i32 8, ptr %list_capacity_ptr2919, align 4
  %list_values_alloc2920 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2921 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2922 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2923 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2922, i64 %57
  %list_tag_base_slot_base2924 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2925 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2924, i64 %57
  store ptr %list_values_alloc2920, ptr %list_value_base_slot2923, align 8
  store ptr %list_tags_alloc2921, ptr %list_tag_base_slot2925, align 8
  %list_id2931 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2932 = add i32 %list_id2931, 1
  store i32 %next_list_id2932, ptr @pyib_next_list_id, align 4
  %list_table_capacity2933 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2934.not = icmp ult i32 %list_id2931, %list_table_capacity2933
  br i1 %list_table_needs_growth2934.not, label %list_table_grow_after2936, label %list_table_grow2935

list_table_grow2935:                              ; preds = %list_table_grow_after2902
  %list_table_is_empty2937 = icmp eq i32 %list_table_capacity2933, 0
  %list_table_doubled2938 = shl i32 %list_table_capacity2933, 1
  %list_table_new_capacity2939 = select i1 %list_table_is_empty2937, i32 256, i32 %list_table_doubled2938
  %list_table_ptr_bytes2940 = shl i32 %list_table_new_capacity2939, 3
  %list_table_i32_bytes2941 = shl i32 %list_table_new_capacity2939, 2
  %list_table_new2943 = tail call ptr @realloc(ptr %list_value_base_slot_base2922, i32 %list_table_ptr_bytes2940)
  store ptr %list_table_new2943, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2944 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2945 = tail call ptr @realloc(ptr %list_table_old2944, i32 %list_table_ptr_bytes2940)
  store ptr %list_table_new2945, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2946 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2947 = tail call ptr @realloc(ptr %list_table_old2946, i32 %list_table_i32_bytes2941)
  store ptr %list_table_new2947, ptr @pyib_list_lengths, align 8
  %list_table_old2948 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2949 = tail call ptr @realloc(ptr %list_table_old2948, i32 %list_table_i32_bytes2941)
  store ptr %list_table_new2949, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2939, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2936

list_table_grow_after2936:                        ; preds = %list_table_grow2935, %list_table_grow_after2902
  %list_length_ptr_base2950 = load ptr, ptr @pyib_list_lengths, align 8
  %58 = sext i32 %list_id2931 to i64
  %list_length_ptr2951 = getelementptr inbounds i32, ptr %list_length_ptr_base2950, i64 %58
  store i32 0, ptr %list_length_ptr2951, align 4
  %list_capacity_ptr_base2952 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2953 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2952, i64 %58
  store i32 8, ptr %list_capacity_ptr2953, align 4
  %list_values_alloc2954 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2955 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2956 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2957 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2956, i64 %58
  %list_tag_base_slot_base2958 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2959 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2958, i64 %58
  store ptr %list_values_alloc2954, ptr %list_value_base_slot2957, align 8
  store ptr %list_tags_alloc2955, ptr %list_tag_base_slot2959, align 8
  %list_length_ptr_base2962 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2963 = getelementptr inbounds i32, ptr %list_length_ptr_base2962, i64 %58
  %list_len2964 = load i32, ptr %list_length_ptr2963, align 4
  %list_capacity_ptr_base2966 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2967 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2966, i64 %58
  %list_capacity2968 = load i32, ptr %list_capacity_ptr2967, align 4
  %list_needs_growth2969.not = icmp ult i32 %list_len2964, %list_capacity2968
  br i1 %list_needs_growth2969.not, label %list_grow_after2971, label %list_grow2970

list_grow2970:                                    ; preds = %list_table_grow_after2936
  %list_capacity_doubled2972 = shl i32 %list_capacity2968, 1
  %list_required_capacity2973 = add i32 %list_len2964, 1
  %list_new_capacity2975 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2972, i32 %list_required_capacity2973)
  %list_value_bytes2976 = shl i32 %list_new_capacity2975, 3
  %list_tag_bytes2977 = shl i32 %list_new_capacity2975, 2
  %old_list_values2982 = load ptr, ptr %list_value_base_slot2957, align 8
  %new_list_values2984 = tail call ptr @realloc(ptr %old_list_values2982, i32 %list_value_bytes2976)
  %new_list_tags2985 = tail call ptr @realloc(ptr %list_tags_alloc2955, i32 %list_tag_bytes2977)
  store ptr %new_list_values2984, ptr %list_value_base_slot2957, align 8
  store ptr %new_list_tags2985, ptr %list_tag_base_slot2959, align 8
  store i32 %list_new_capacity2975, ptr %list_capacity_ptr2967, align 4
  br label %list_grow_after2971

list_grow_after2971:                              ; preds = %list_grow2970, %list_table_grow_after2936
  %list_value_base_slot_base2987 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2988 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2987, i64 %58
  %list_value_base2989 = load ptr, ptr %list_value_base_slot2988, align 8
  %59 = sext i32 %list_len2964 to i64
  %list_value_ptr2990 = getelementptr inbounds double, ptr %list_value_base2989, i64 %59
  %list_tag_base_slot_base2991 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2992 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2991, i64 %58
  %list_tag_base2993 = load ptr, ptr %list_tag_base_slot2992, align 8
  %list_tag_ptr2994 = getelementptr inbounds i32, ptr %list_tag_base2993, i64 %59
  store double 1.000000e+00, ptr %list_value_ptr2990, align 8
  store i32 0, ptr %list_tag_ptr2994, align 4
  %list_len_inc2995 = add i32 %list_len2964, 1
  store i32 %list_len_inc2995, ptr %list_length_ptr2963, align 4
  %list_length_ptr_base2997 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2998 = getelementptr inbounds i32, ptr %list_length_ptr_base2997, i64 %58
  %list_len2999 = load i32, ptr %list_length_ptr2998, align 4
  %list_capacity_ptr_base3001 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3002 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3001, i64 %58
  %list_capacity3003 = load i32, ptr %list_capacity_ptr3002, align 4
  %list_needs_growth3004.not = icmp ult i32 %list_len2999, %list_capacity3003
  br i1 %list_needs_growth3004.not, label %list_grow_after3006, label %list_grow3005

list_grow3005:                                    ; preds = %list_grow_after2971
  %list_capacity_doubled3007 = shl i32 %list_capacity3003, 1
  %list_required_capacity3008 = add i32 %list_len2999, 1
  %list_new_capacity3010 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3007, i32 %list_required_capacity3008)
  %list_value_bytes3011 = shl i32 %list_new_capacity3010, 3
  %list_tag_bytes3012 = shl i32 %list_new_capacity3010, 2
  %old_list_values3017 = load ptr, ptr %list_value_base_slot2988, align 8
  %old_list_tags3018 = load ptr, ptr %list_tag_base_slot2992, align 8
  %new_list_values3019 = tail call ptr @realloc(ptr %old_list_values3017, i32 %list_value_bytes3011)
  %new_list_tags3020 = tail call ptr @realloc(ptr %old_list_tags3018, i32 %list_tag_bytes3012)
  store ptr %new_list_values3019, ptr %list_value_base_slot2988, align 8
  store ptr %new_list_tags3020, ptr %list_tag_base_slot2992, align 8
  store i32 %list_new_capacity3010, ptr %list_capacity_ptr3002, align 4
  br label %list_grow_after3006

list_grow_after3006:                              ; preds = %list_grow3005, %list_grow_after2971
  %list_value_base_slot_base3022 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3023 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3022, i64 %58
  %list_value_base3024 = load ptr, ptr %list_value_base_slot3023, align 8
  %60 = sext i32 %list_len2999 to i64
  %list_value_ptr3025 = getelementptr inbounds double, ptr %list_value_base3024, i64 %60
  %list_tag_base_slot_base3026 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3027 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3026, i64 %58
  %list_tag_base3028 = load ptr, ptr %list_tag_base_slot3027, align 8
  %list_tag_ptr3029 = getelementptr inbounds i32, ptr %list_tag_base3028, i64 %60
  store double 2.000000e+00, ptr %list_value_ptr3025, align 8
  store i32 0, ptr %list_tag_ptr3029, align 4
  %list_len_inc3030 = add i32 %list_len2999, 1
  store i32 %list_len_inc3030, ptr %list_length_ptr2998, align 4
  %list_length_ptr_base3032 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3033 = getelementptr inbounds i32, ptr %list_length_ptr_base3032, i64 %58
  %list_len3034 = load i32, ptr %list_length_ptr3033, align 4
  %list_capacity_ptr_base3036 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3037 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3036, i64 %58
  %list_capacity3038 = load i32, ptr %list_capacity_ptr3037, align 4
  %list_needs_growth3039.not = icmp ult i32 %list_len3034, %list_capacity3038
  br i1 %list_needs_growth3039.not, label %list_grow_after3041, label %list_grow3040

list_grow3040:                                    ; preds = %list_grow_after3006
  %list_capacity_doubled3042 = shl i32 %list_capacity3038, 1
  %list_required_capacity3043 = add i32 %list_len3034, 1
  %list_new_capacity3045 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3042, i32 %list_required_capacity3043)
  %list_value_bytes3046 = shl i32 %list_new_capacity3045, 3
  %list_tag_bytes3047 = shl i32 %list_new_capacity3045, 2
  %old_list_values3052 = load ptr, ptr %list_value_base_slot3023, align 8
  %old_list_tags3053 = load ptr, ptr %list_tag_base_slot3027, align 8
  %new_list_values3054 = tail call ptr @realloc(ptr %old_list_values3052, i32 %list_value_bytes3046)
  %new_list_tags3055 = tail call ptr @realloc(ptr %old_list_tags3053, i32 %list_tag_bytes3047)
  store ptr %new_list_values3054, ptr %list_value_base_slot3023, align 8
  store ptr %new_list_tags3055, ptr %list_tag_base_slot3027, align 8
  store i32 %list_new_capacity3045, ptr %list_capacity_ptr3037, align 4
  br label %list_grow_after3041

list_grow_after3041:                              ; preds = %list_grow3040, %list_grow_after3006
  %list_value_base_slot_base3057 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3058 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3057, i64 %58
  %list_value_base3059 = load ptr, ptr %list_value_base_slot3058, align 8
  %61 = sext i32 %list_len3034 to i64
  %list_value_ptr3060 = getelementptr inbounds double, ptr %list_value_base3059, i64 %61
  %list_tag_base_slot_base3061 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3062 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3061, i64 %58
  %list_tag_base3063 = load ptr, ptr %list_tag_base_slot3062, align 8
  %list_tag_ptr3064 = getelementptr inbounds i32, ptr %list_tag_base3063, i64 %61
  store double 3.000000e+00, ptr %list_value_ptr3060, align 8
  store i32 0, ptr %list_tag_ptr3064, align 4
  %list_len_inc3065 = add i32 %list_len3034, 1
  store i32 %list_len_inc3065, ptr %list_length_ptr3033, align 4
  %list_length_ptr_base3083 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3084 = getelementptr inbounds i32, ptr %list_length_ptr_base3083, i64 %58
  %list_len3085 = load i32, ptr %list_length_ptr3084, align 4
  %list_extend_keep_going30915285.not = icmp eq i32 %list_len3085, 0
  br i1 %list_extend_keep_going30915285.not, label %list_extend_after3089, label %list_extend_body3088.lr.ph

list_extend_body3088.lr.ph:                       ; preds = %list_grow_after3041
  %62 = sext i32 %list_id2897 to i64
  br label %list_extend_body3088

list_extend_body3088:                             ; preds = %list_extend_body3088.lr.ph, %list_grow_after3114
  %storemerge52005286 = phi i32 [ 0, %list_extend_body3088.lr.ph ], [ %list_extend_next3140, %list_grow_after3114 ]
  %list_value_base_slot_base3094 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3095 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3094, i64 %58
  %list_value_base3096 = load ptr, ptr %list_value_base_slot3095, align 8
  %63 = sext i32 %storemerge52005286 to i64
  %list_value_ptr3097 = getelementptr inbounds double, ptr %list_value_base3096, i64 %63
  %list_tag_base_slot_base3098 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3099 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3098, i64 %58
  %list_tag_base3100 = load ptr, ptr %list_tag_base_slot3099, align 8
  %list_tag_ptr3101 = getelementptr inbounds i32, ptr %list_tag_base3100, i64 %63
  %list_value3102 = load double, ptr %list_value_ptr3097, align 8
  %list_tag3103 = load i32, ptr %list_tag_ptr3101, align 4
  %list_length_ptr_base3105 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3106 = getelementptr inbounds i32, ptr %list_length_ptr_base3105, i64 %62
  %list_len3107 = load i32, ptr %list_length_ptr3106, align 4
  %list_capacity_ptr_base3109 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3110 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3109, i64 %62
  %list_capacity3111 = load i32, ptr %list_capacity_ptr3110, align 4
  %list_needs_growth3112.not = icmp ult i32 %list_len3107, %list_capacity3111
  br i1 %list_needs_growth3112.not, label %list_grow_after3114, label %list_grow3113

list_extend_after3089:                            ; preds = %list_grow_after3114, %list_grow_after3041
  %list_length_ptr_base3173 = load ptr, ptr @pyib_list_lengths, align 8
  %64 = sext i32 %list_id2897 to i64
  %list_length_ptr3174 = getelementptr inbounds i32, ptr %list_length_ptr_base3173, i64 %64
  store i32 0, ptr %list_length_ptr3174, align 4
  %putchar5207 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base3225 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3226 = getelementptr inbounds i32, ptr %list_length_ptr_base3225, i64 %64
  %list_len3227 = load i32, ptr %list_length_ptr3226, align 4
  %print_list_keep_going32335287.not = icmp eq i32 %list_len3227, 0
  br i1 %print_list_keep_going32335287.not, label %print_list_after3231, label %print_list_value3237.peel

print_list_value3237.peel:                        ; preds = %list_extend_after3089
  %list_value_base_slot_base3240.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3241.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3240.peel, i64 %64
  %list_value_base3242.peel = load ptr, ptr %list_value_base_slot3241.peel, align 8
  %list_value3248.peel = load double, ptr %list_value_base3242.peel, align 8
  %print_inline_number_call3250.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value3248.peel)
  %print_list_keep_going3233.peel.not = icmp eq i32 %list_len3227, 1
  br i1 %print_list_keep_going3233.peel.not, label %print_list_after3231, label %print_list_body3230

list_grow3113:                                    ; preds = %list_extend_body3088
  %list_capacity_doubled3115 = shl i32 %list_capacity3111, 1
  %list_required_capacity3116 = add i32 %list_len3107, 1
  %list_new_capacity3118 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3115, i32 %list_required_capacity3116)
  %list_value_bytes3119 = shl i32 %list_new_capacity3118, 3
  %list_tag_bytes3120 = shl i32 %list_new_capacity3118, 2
  %list_value_base_slot3122 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3094, i64 %62
  %list_tag_base_slot3124 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3098, i64 %62
  %old_list_values3125 = load ptr, ptr %list_value_base_slot3122, align 8
  %old_list_tags3126 = load ptr, ptr %list_tag_base_slot3124, align 8
  %new_list_values3127 = tail call ptr @realloc(ptr %old_list_values3125, i32 %list_value_bytes3119)
  %new_list_tags3128 = tail call ptr @realloc(ptr %old_list_tags3126, i32 %list_tag_bytes3120)
  store ptr %new_list_values3127, ptr %list_value_base_slot3122, align 8
  store ptr %new_list_tags3128, ptr %list_tag_base_slot3124, align 8
  store i32 %list_new_capacity3118, ptr %list_capacity_ptr3110, align 4
  br label %list_grow_after3114

list_grow_after3114:                              ; preds = %list_grow3113, %list_extend_body3088
  %list_value_base_slot_base3130 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3131 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3130, i64 %62
  %list_value_base3132 = load ptr, ptr %list_value_base_slot3131, align 8
  %65 = sext i32 %list_len3107 to i64
  %list_value_ptr3133 = getelementptr inbounds double, ptr %list_value_base3132, i64 %65
  %list_tag_base_slot_base3134 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3135 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3134, i64 %62
  %list_tag_base3136 = load ptr, ptr %list_tag_base_slot3135, align 8
  %list_tag_ptr3137 = getelementptr inbounds i32, ptr %list_tag_base3136, i64 %65
  store double %list_value3102, ptr %list_value_ptr3133, align 8
  store i32 %list_tag3103, ptr %list_tag_ptr3137, align 4
  %list_len_inc3138 = add i32 %list_len3107, 1
  store i32 %list_len_inc3138, ptr %list_length_ptr3106, align 4
  %list_extend_next3140 = add nuw i32 %storemerge52005286, 1
  %list_extend_keep_going3091 = icmp ult i32 %list_extend_next3140, %list_len3085
  br i1 %list_extend_keep_going3091, label %list_extend_body3088, label %list_extend_after3089

print_list_body3230:                              ; preds = %print_list_value3237.peel, %print_list_body3230
  %storemerge52085288 = phi i32 [ %print_list_next3252, %print_list_body3230 ], [ 1, %print_list_value3237.peel ]
  %print_list_comma_call3238 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base3240 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3241 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3240, i64 %64
  %list_value_base3242 = load ptr, ptr %list_value_base_slot3241, align 8
  %66 = sext i32 %storemerge52085288 to i64
  %list_value_ptr3243 = getelementptr inbounds double, ptr %list_value_base3242, i64 %66
  %list_value3248 = load double, ptr %list_value_ptr3243, align 8
  %print_inline_number_call3250 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value3248)
  %print_list_next3252 = add nuw i32 %storemerge52085288, 1
  %print_list_keep_going3233 = icmp ult i32 %print_list_next3252, %list_len3227
  br i1 %print_list_keep_going3233, label %print_list_body3230, label %print_list_after3231, !llvm.loop !8

print_list_after3231:                             ; preds = %print_list_body3230, %print_list_value3237.peel, %list_extend_after3089
  %puts5209 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_length_ptr_base3356 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3357 = getelementptr inbounds i32, ptr %list_length_ptr_base3356, i64 %64
  %list_len3358 = load i32, ptr %list_length_ptr3357, align 4
  %len_f643359 = uitofp i32 %list_len3358 to double
  %print_number_call3505 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.196, double %len_f643359)
  %list_id3536 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3537 = add i32 %list_id3536, 1
  store i32 %next_list_id3537, ptr @pyib_next_list_id, align 4
  %list_table_capacity3538 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3539.not = icmp ult i32 %list_id3536, %list_table_capacity3538
  br i1 %list_table_needs_growth3539.not, label %list_table_grow_after3541, label %list_table_grow3540

list_table_grow3540:                              ; preds = %print_list_after3231
  %list_table_is_empty3542 = icmp eq i32 %list_table_capacity3538, 0
  %list_table_doubled3543 = shl i32 %list_table_capacity3538, 1
  %list_table_new_capacity3544 = select i1 %list_table_is_empty3542, i32 256, i32 %list_table_doubled3543
  %list_table_ptr_bytes3545 = shl i32 %list_table_new_capacity3544, 3
  %list_table_i32_bytes3546 = shl i32 %list_table_new_capacity3544, 2
  %list_table_old3547 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3548 = tail call ptr @realloc(ptr %list_table_old3547, i32 %list_table_ptr_bytes3545)
  store ptr %list_table_new3548, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3549 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3550 = tail call ptr @realloc(ptr %list_table_old3549, i32 %list_table_ptr_bytes3545)
  store ptr %list_table_new3550, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3551 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3552 = tail call ptr @realloc(ptr %list_table_old3551, i32 %list_table_i32_bytes3546)
  store ptr %list_table_new3552, ptr @pyib_list_lengths, align 8
  %list_table_old3553 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3554 = tail call ptr @realloc(ptr %list_table_old3553, i32 %list_table_i32_bytes3546)
  store ptr %list_table_new3554, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3544, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3541

list_table_grow_after3541:                        ; preds = %list_table_grow3540, %print_list_after3231
  %list_length_ptr_base3555 = load ptr, ptr @pyib_list_lengths, align 8
  %67 = sext i32 %list_id3536 to i64
  %list_length_ptr3556 = getelementptr inbounds i32, ptr %list_length_ptr_base3555, i64 %67
  store i32 0, ptr %list_length_ptr3556, align 4
  %list_capacity_ptr_base3557 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3558 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3557, i64 %67
  store i32 8, ptr %list_capacity_ptr3558, align 4
  %list_values_alloc3559 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3560 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3561 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3562 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3561, i64 %67
  %list_tag_base_slot_base3563 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3564 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3563, i64 %67
  store ptr %list_values_alloc3559, ptr %list_value_base_slot3562, align 8
  store ptr %list_tags_alloc3560, ptr %list_tag_base_slot3564, align 8
  %list_length_ptr_base3567 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3568 = getelementptr inbounds i32, ptr %list_length_ptr_base3567, i64 %67
  %list_len3569 = load i32, ptr %list_length_ptr3568, align 4
  %list_capacity_ptr_base3571 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3572 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3571, i64 %67
  %list_capacity3573 = load i32, ptr %list_capacity_ptr3572, align 4
  %list_needs_growth3574.not = icmp ult i32 %list_len3569, %list_capacity3573
  br i1 %list_needs_growth3574.not, label %list_grow_after3576, label %list_grow3575

list_grow3575:                                    ; preds = %list_table_grow_after3541
  %list_capacity_doubled3577 = shl i32 %list_capacity3573, 1
  %list_required_capacity3578 = add i32 %list_len3569, 1
  %list_new_capacity3580 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3577, i32 %list_required_capacity3578)
  %list_value_bytes3581 = shl i32 %list_new_capacity3580, 3
  %list_tag_bytes3582 = shl i32 %list_new_capacity3580, 2
  %old_list_values3587 = load ptr, ptr %list_value_base_slot3562, align 8
  %new_list_values3589 = tail call ptr @realloc(ptr %old_list_values3587, i32 %list_value_bytes3581)
  %new_list_tags3590 = tail call ptr @realloc(ptr %list_tags_alloc3560, i32 %list_tag_bytes3582)
  store ptr %new_list_values3589, ptr %list_value_base_slot3562, align 8
  store ptr %new_list_tags3590, ptr %list_tag_base_slot3564, align 8
  store i32 %list_new_capacity3580, ptr %list_capacity_ptr3572, align 4
  br label %list_grow_after3576

list_grow_after3576:                              ; preds = %list_grow3575, %list_table_grow_after3541
  %list_value_base_slot_base3592 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3593 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3592, i64 %67
  %list_value_base3594 = load ptr, ptr %list_value_base_slot3593, align 8
  %68 = sext i32 %list_len3569 to i64
  %list_value_ptr3595 = getelementptr inbounds double, ptr %list_value_base3594, i64 %68
  %list_tag_base_slot_base3596 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3597 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3596, i64 %67
  %list_tag_base3598 = load ptr, ptr %list_tag_base_slot3597, align 8
  %list_tag_ptr3599 = getelementptr inbounds i32, ptr %list_tag_base3598, i64 %68
  store double 1.000000e+00, ptr %list_value_ptr3595, align 8
  store i32 0, ptr %list_tag_ptr3599, align 4
  %list_len_inc3600 = add i32 %list_len3569, 1
  store i32 %list_len_inc3600, ptr %list_length_ptr3568, align 4
  %list_length_ptr_base3602 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3603 = getelementptr inbounds i32, ptr %list_length_ptr_base3602, i64 %67
  %list_len3604 = load i32, ptr %list_length_ptr3603, align 4
  %list_capacity_ptr_base3606 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3607 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3606, i64 %67
  %list_capacity3608 = load i32, ptr %list_capacity_ptr3607, align 4
  %list_needs_growth3609.not = icmp ult i32 %list_len3604, %list_capacity3608
  br i1 %list_needs_growth3609.not, label %list_grow_after3611, label %list_grow3610

list_grow3610:                                    ; preds = %list_grow_after3576
  %list_capacity_doubled3612 = shl i32 %list_capacity3608, 1
  %list_required_capacity3613 = add i32 %list_len3604, 1
  %list_new_capacity3615 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3612, i32 %list_required_capacity3613)
  %list_value_bytes3616 = shl i32 %list_new_capacity3615, 3
  %list_tag_bytes3617 = shl i32 %list_new_capacity3615, 2
  %old_list_values3622 = load ptr, ptr %list_value_base_slot3593, align 8
  %old_list_tags3623 = load ptr, ptr %list_tag_base_slot3597, align 8
  %new_list_values3624 = tail call ptr @realloc(ptr %old_list_values3622, i32 %list_value_bytes3616)
  %new_list_tags3625 = tail call ptr @realloc(ptr %old_list_tags3623, i32 %list_tag_bytes3617)
  store ptr %new_list_values3624, ptr %list_value_base_slot3593, align 8
  store ptr %new_list_tags3625, ptr %list_tag_base_slot3597, align 8
  store i32 %list_new_capacity3615, ptr %list_capacity_ptr3607, align 4
  br label %list_grow_after3611

list_grow_after3611:                              ; preds = %list_grow3610, %list_grow_after3576
  %list_value_base_slot_base3627 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3628 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3627, i64 %67
  %list_value_base3629 = load ptr, ptr %list_value_base_slot3628, align 8
  %69 = sext i32 %list_len3604 to i64
  %list_value_ptr3630 = getelementptr inbounds double, ptr %list_value_base3629, i64 %69
  %list_tag_base_slot_base3631 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3632 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3631, i64 %67
  %list_tag_base3633 = load ptr, ptr %list_tag_base_slot3632, align 8
  %list_tag_ptr3634 = getelementptr inbounds i32, ptr %list_tag_base3633, i64 %69
  store double 2.000000e+00, ptr %list_value_ptr3630, align 8
  store i32 0, ptr %list_tag_ptr3634, align 4
  %list_len_inc3635 = add i32 %list_len3604, 1
  store i32 %list_len_inc3635, ptr %list_length_ptr3603, align 4
  %list_id3662 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3663 = add i32 %list_id3662, 1
  store i32 %next_list_id3663, ptr @pyib_next_list_id, align 4
  %list_table_capacity3664 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3665.not = icmp ult i32 %list_id3662, %list_table_capacity3664
  br i1 %list_table_needs_growth3665.not, label %list_table_grow_after3667, label %list_table_grow3666

list_table_grow3666:                              ; preds = %list_grow_after3611
  %list_table_is_empty3668 = icmp eq i32 %list_table_capacity3664, 0
  %list_table_doubled3669 = shl i32 %list_table_capacity3664, 1
  %list_table_new_capacity3670 = select i1 %list_table_is_empty3668, i32 256, i32 %list_table_doubled3669
  %list_table_ptr_bytes3671 = shl i32 %list_table_new_capacity3670, 3
  %list_table_i32_bytes3672 = shl i32 %list_table_new_capacity3670, 2
  %list_table_new3674 = tail call ptr @realloc(ptr %list_value_base_slot_base3627, i32 %list_table_ptr_bytes3671)
  store ptr %list_table_new3674, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3675 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3676 = tail call ptr @realloc(ptr %list_table_old3675, i32 %list_table_ptr_bytes3671)
  store ptr %list_table_new3676, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3677 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3678 = tail call ptr @realloc(ptr %list_table_old3677, i32 %list_table_i32_bytes3672)
  store ptr %list_table_new3678, ptr @pyib_list_lengths, align 8
  %list_table_old3679 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3680 = tail call ptr @realloc(ptr %list_table_old3679, i32 %list_table_i32_bytes3672)
  store ptr %list_table_new3680, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3670, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3667

list_table_grow_after3667:                        ; preds = %list_table_grow3666, %list_grow_after3611
  %list_length_ptr_base3681 = load ptr, ptr @pyib_list_lengths, align 8
  %70 = sext i32 %list_id3662 to i64
  %list_length_ptr3682 = getelementptr inbounds i32, ptr %list_length_ptr_base3681, i64 %70
  store i32 0, ptr %list_length_ptr3682, align 4
  %list_capacity_ptr_base3683 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3684 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3683, i64 %70
  store i32 8, ptr %list_capacity_ptr3684, align 4
  %list_values_alloc3685 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3686 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3687 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3688 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3687, i64 %70
  %list_tag_base_slot_base3689 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3690 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3689, i64 %70
  store ptr %list_values_alloc3685, ptr %list_value_base_slot3688, align 8
  store ptr %list_tags_alloc3686, ptr %list_tag_base_slot3690, align 8
  %list_id3696 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3697 = add i32 %list_id3696, 1
  store i32 %next_list_id3697, ptr @pyib_next_list_id, align 4
  %list_table_capacity3698 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3699.not = icmp ult i32 %list_id3696, %list_table_capacity3698
  br i1 %list_table_needs_growth3699.not, label %list_table_grow_after3701, label %list_table_grow3700

list_table_grow3700:                              ; preds = %list_table_grow_after3667
  %list_table_is_empty3702 = icmp eq i32 %list_table_capacity3698, 0
  %list_table_doubled3703 = shl i32 %list_table_capacity3698, 1
  %list_table_new_capacity3704 = select i1 %list_table_is_empty3702, i32 256, i32 %list_table_doubled3703
  %list_table_ptr_bytes3705 = shl i32 %list_table_new_capacity3704, 3
  %list_table_i32_bytes3706 = shl i32 %list_table_new_capacity3704, 2
  %list_table_new3708 = tail call ptr @realloc(ptr %list_value_base_slot_base3687, i32 %list_table_ptr_bytes3705)
  store ptr %list_table_new3708, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3709 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3710 = tail call ptr @realloc(ptr %list_table_old3709, i32 %list_table_ptr_bytes3705)
  store ptr %list_table_new3710, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3711 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3712 = tail call ptr @realloc(ptr %list_table_old3711, i32 %list_table_i32_bytes3706)
  store ptr %list_table_new3712, ptr @pyib_list_lengths, align 8
  %list_table_old3713 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3714 = tail call ptr @realloc(ptr %list_table_old3713, i32 %list_table_i32_bytes3706)
  store ptr %list_table_new3714, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3704, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3701

list_table_grow_after3701:                        ; preds = %list_table_grow3700, %list_table_grow_after3667
  %list_length_ptr_base3715 = load ptr, ptr @pyib_list_lengths, align 8
  %71 = sext i32 %list_id3696 to i64
  %list_length_ptr3716 = getelementptr inbounds i32, ptr %list_length_ptr_base3715, i64 %71
  store i32 0, ptr %list_length_ptr3716, align 4
  %list_capacity_ptr_base3717 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3718 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3717, i64 %71
  store i32 8, ptr %list_capacity_ptr3718, align 4
  %list_values_alloc3719 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3720 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3721 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3722 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3721, i64 %71
  %list_tag_base_slot_base3723 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3724 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3723, i64 %71
  store ptr %list_values_alloc3719, ptr %list_value_base_slot3722, align 8
  store ptr %list_tags_alloc3720, ptr %list_tag_base_slot3724, align 8
  %list_length_ptr_base3727 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3728 = getelementptr inbounds i32, ptr %list_length_ptr_base3727, i64 %71
  %list_len3729 = load i32, ptr %list_length_ptr3728, align 4
  %list_capacity_ptr_base3731 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3732 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3731, i64 %71
  %list_capacity3733 = load i32, ptr %list_capacity_ptr3732, align 4
  %list_needs_growth3734.not = icmp ult i32 %list_len3729, %list_capacity3733
  br i1 %list_needs_growth3734.not, label %list_grow_after3736, label %list_grow3735

list_grow3735:                                    ; preds = %list_table_grow_after3701
  %list_capacity_doubled3737 = shl i32 %list_capacity3733, 1
  %list_required_capacity3738 = add i32 %list_len3729, 1
  %list_new_capacity3740 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3737, i32 %list_required_capacity3738)
  %list_value_bytes3741 = shl i32 %list_new_capacity3740, 3
  %list_tag_bytes3742 = shl i32 %list_new_capacity3740, 2
  %old_list_values3747 = load ptr, ptr %list_value_base_slot3722, align 8
  %new_list_values3749 = tail call ptr @realloc(ptr %old_list_values3747, i32 %list_value_bytes3741)
  %new_list_tags3750 = tail call ptr @realloc(ptr %list_tags_alloc3720, i32 %list_tag_bytes3742)
  store ptr %new_list_values3749, ptr %list_value_base_slot3722, align 8
  store ptr %new_list_tags3750, ptr %list_tag_base_slot3724, align 8
  store i32 %list_new_capacity3740, ptr %list_capacity_ptr3732, align 4
  br label %list_grow_after3736

list_grow_after3736:                              ; preds = %list_grow3735, %list_table_grow_after3701
  %list_value_base_slot_base3752 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3753 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3752, i64 %71
  %list_value_base3754 = load ptr, ptr %list_value_base_slot3753, align 8
  %72 = sext i32 %list_len3729 to i64
  %list_value_ptr3755 = getelementptr inbounds double, ptr %list_value_base3754, i64 %72
  %list_tag_base_slot_base3756 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3757 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3756, i64 %71
  %list_tag_base3758 = load ptr, ptr %list_tag_base_slot3757, align 8
  %list_tag_ptr3759 = getelementptr inbounds i32, ptr %list_tag_base3758, i64 %72
  store double 3.000000e+00, ptr %list_value_ptr3755, align 8
  store i32 0, ptr %list_tag_ptr3759, align 4
  %list_len_inc3760 = add i32 %list_len3729, 1
  store i32 %list_len_inc3760, ptr %list_length_ptr3728, align 4
  %list_length_ptr_base3762 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3763 = getelementptr inbounds i32, ptr %list_length_ptr_base3762, i64 %71
  %list_len3764 = load i32, ptr %list_length_ptr3763, align 4
  %list_capacity_ptr_base3766 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3767 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3766, i64 %71
  %list_capacity3768 = load i32, ptr %list_capacity_ptr3767, align 4
  %list_needs_growth3769.not = icmp ult i32 %list_len3764, %list_capacity3768
  br i1 %list_needs_growth3769.not, label %list_grow_after3771, label %list_grow3770

list_grow3770:                                    ; preds = %list_grow_after3736
  %list_capacity_doubled3772 = shl i32 %list_capacity3768, 1
  %list_required_capacity3773 = add i32 %list_len3764, 1
  %list_new_capacity3775 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3772, i32 %list_required_capacity3773)
  %list_value_bytes3776 = shl i32 %list_new_capacity3775, 3
  %list_tag_bytes3777 = shl i32 %list_new_capacity3775, 2
  %old_list_values3782 = load ptr, ptr %list_value_base_slot3753, align 8
  %old_list_tags3783 = load ptr, ptr %list_tag_base_slot3757, align 8
  %new_list_values3784 = tail call ptr @realloc(ptr %old_list_values3782, i32 %list_value_bytes3776)
  %new_list_tags3785 = tail call ptr @realloc(ptr %old_list_tags3783, i32 %list_tag_bytes3777)
  store ptr %new_list_values3784, ptr %list_value_base_slot3753, align 8
  store ptr %new_list_tags3785, ptr %list_tag_base_slot3757, align 8
  store i32 %list_new_capacity3775, ptr %list_capacity_ptr3767, align 4
  br label %list_grow_after3771

list_grow_after3771:                              ; preds = %list_grow3770, %list_grow_after3736
  %list_value_base_slot_base3787 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3788 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3787, i64 %71
  %list_value_base3789 = load ptr, ptr %list_value_base_slot3788, align 8
  %73 = sext i32 %list_len3764 to i64
  %list_value_ptr3790 = getelementptr inbounds double, ptr %list_value_base3789, i64 %73
  %list_tag_base_slot_base3791 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3792 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3791, i64 %71
  %list_tag_base3793 = load ptr, ptr %list_tag_base_slot3792, align 8
  %list_tag_ptr3794 = getelementptr inbounds i32, ptr %list_tag_base3793, i64 %73
  store double 4.000000e+00, ptr %list_value_ptr3790, align 8
  store i32 0, ptr %list_tag_ptr3794, align 4
  %list_len_inc3795 = add i32 %list_len3764, 1
  store i32 %list_len_inc3795, ptr %list_length_ptr3763, align 4
  %list_length_ptr_base3797 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3798 = getelementptr inbounds i32, ptr %list_length_ptr_base3797, i64 %71
  %list_len3799 = load i32, ptr %list_length_ptr3798, align 4
  %list_capacity_ptr_base3801 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3802 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3801, i64 %71
  %list_capacity3803 = load i32, ptr %list_capacity_ptr3802, align 4
  %list_needs_growth3804.not = icmp ult i32 %list_len3799, %list_capacity3803
  br i1 %list_needs_growth3804.not, label %list_grow_after3806, label %list_grow3805

list_grow3805:                                    ; preds = %list_grow_after3771
  %list_capacity_doubled3807 = shl i32 %list_capacity3803, 1
  %list_required_capacity3808 = add i32 %list_len3799, 1
  %list_new_capacity3810 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3807, i32 %list_required_capacity3808)
  %list_value_bytes3811 = shl i32 %list_new_capacity3810, 3
  %list_tag_bytes3812 = shl i32 %list_new_capacity3810, 2
  %old_list_values3817 = load ptr, ptr %list_value_base_slot3788, align 8
  %old_list_tags3818 = load ptr, ptr %list_tag_base_slot3792, align 8
  %new_list_values3819 = tail call ptr @realloc(ptr %old_list_values3817, i32 %list_value_bytes3811)
  %new_list_tags3820 = tail call ptr @realloc(ptr %old_list_tags3818, i32 %list_tag_bytes3812)
  store ptr %new_list_values3819, ptr %list_value_base_slot3788, align 8
  store ptr %new_list_tags3820, ptr %list_tag_base_slot3792, align 8
  store i32 %list_new_capacity3810, ptr %list_capacity_ptr3802, align 4
  br label %list_grow_after3806

list_grow_after3806:                              ; preds = %list_grow3805, %list_grow_after3771
  %list_value_base_slot_base3822 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3823 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3822, i64 %71
  %list_value_base3824 = load ptr, ptr %list_value_base_slot3823, align 8
  %74 = sext i32 %list_len3799 to i64
  %list_value_ptr3825 = getelementptr inbounds double, ptr %list_value_base3824, i64 %74
  %list_tag_base_slot_base3826 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3827 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3826, i64 %71
  %list_tag_base3828 = load ptr, ptr %list_tag_base_slot3827, align 8
  %list_tag_ptr3829 = getelementptr inbounds i32, ptr %list_tag_base3828, i64 %74
  store double 5.000000e+00, ptr %list_value_ptr3825, align 8
  store i32 0, ptr %list_tag_ptr3829, align 4
  %list_len_inc3830 = add i32 %list_len3799, 1
  store i32 %list_len_inc3830, ptr %list_length_ptr3798, align 4
  %list_length_ptr_base3848 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3849 = getelementptr inbounds i32, ptr %list_length_ptr_base3848, i64 %71
  %list_len3850 = load i32, ptr %list_length_ptr3849, align 4
  %list_extend_keep_going38565289.not = icmp eq i32 %list_len3850, 0
  br i1 %list_extend_keep_going38565289.not, label %list_extend_after3854, label %list_extend_body3853.lr.ph

list_extend_body3853.lr.ph:                       ; preds = %list_grow_after3806
  %75 = sext i32 %list_id3662 to i64
  br label %list_extend_body3853

list_extend_body3853:                             ; preds = %list_extend_body3853.lr.ph, %list_grow_after3879
  %storemerge52125290 = phi i32 [ 0, %list_extend_body3853.lr.ph ], [ %list_extend_next3905, %list_grow_after3879 ]
  %list_value_base_slot_base3859 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3860 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3859, i64 %71
  %list_value_base3861 = load ptr, ptr %list_value_base_slot3860, align 8
  %76 = sext i32 %storemerge52125290 to i64
  %list_value_ptr3862 = getelementptr inbounds double, ptr %list_value_base3861, i64 %76
  %list_tag_base_slot_base3863 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3864 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3863, i64 %71
  %list_tag_base3865 = load ptr, ptr %list_tag_base_slot3864, align 8
  %list_tag_ptr3866 = getelementptr inbounds i32, ptr %list_tag_base3865, i64 %76
  %list_value3867 = load double, ptr %list_value_ptr3862, align 8
  %list_tag3868 = load i32, ptr %list_tag_ptr3866, align 4
  %list_length_ptr_base3870 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3871 = getelementptr inbounds i32, ptr %list_length_ptr_base3870, i64 %75
  %list_len3872 = load i32, ptr %list_length_ptr3871, align 4
  %list_capacity_ptr_base3874 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3875 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3874, i64 %75
  %list_capacity3876 = load i32, ptr %list_capacity_ptr3875, align 4
  %list_needs_growth3877.not = icmp ult i32 %list_len3872, %list_capacity3876
  br i1 %list_needs_growth3877.not, label %list_grow_after3879, label %list_grow3878

list_extend_after3854:                            ; preds = %list_grow_after3879, %list_grow_after3806
  %list_length_ptr_base3923 = load ptr, ptr @pyib_list_lengths, align 8
  %77 = sext i32 %list_id3662 to i64
  %list_length_ptr3924 = getelementptr inbounds i32, ptr %list_length_ptr_base3923, i64 %77
  %list_len3925 = load i32, ptr %list_length_ptr3924, align 4
  %extend_loop_keep_going5291.not = icmp eq i32 %list_len3925, 0
  br i1 %extend_loop_keep_going5291.not, label %extend_loop_after, label %extend_loop_body.lr.ph

extend_loop_body.lr.ph:                           ; preds = %list_extend_after3854
  %78 = sext i32 %list_id3536 to i64
  br label %extend_loop_body

list_grow3878:                                    ; preds = %list_extend_body3853
  %list_capacity_doubled3880 = shl i32 %list_capacity3876, 1
  %list_required_capacity3881 = add i32 %list_len3872, 1
  %list_new_capacity3883 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3880, i32 %list_required_capacity3881)
  %list_value_bytes3884 = shl i32 %list_new_capacity3883, 3
  %list_tag_bytes3885 = shl i32 %list_new_capacity3883, 2
  %list_value_base_slot3887 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3859, i64 %75
  %list_tag_base_slot3889 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3863, i64 %75
  %old_list_values3890 = load ptr, ptr %list_value_base_slot3887, align 8
  %old_list_tags3891 = load ptr, ptr %list_tag_base_slot3889, align 8
  %new_list_values3892 = tail call ptr @realloc(ptr %old_list_values3890, i32 %list_value_bytes3884)
  %new_list_tags3893 = tail call ptr @realloc(ptr %old_list_tags3891, i32 %list_tag_bytes3885)
  store ptr %new_list_values3892, ptr %list_value_base_slot3887, align 8
  store ptr %new_list_tags3893, ptr %list_tag_base_slot3889, align 8
  store i32 %list_new_capacity3883, ptr %list_capacity_ptr3875, align 4
  br label %list_grow_after3879

list_grow_after3879:                              ; preds = %list_grow3878, %list_extend_body3853
  %list_value_base_slot_base3895 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3896 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3895, i64 %75
  %list_value_base3897 = load ptr, ptr %list_value_base_slot3896, align 8
  %79 = sext i32 %list_len3872 to i64
  %list_value_ptr3898 = getelementptr inbounds double, ptr %list_value_base3897, i64 %79
  %list_tag_base_slot_base3899 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3900 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3899, i64 %75
  %list_tag_base3901 = load ptr, ptr %list_tag_base_slot3900, align 8
  %list_tag_ptr3902 = getelementptr inbounds i32, ptr %list_tag_base3901, i64 %79
  store double %list_value3867, ptr %list_value_ptr3898, align 8
  store i32 %list_tag3868, ptr %list_tag_ptr3902, align 4
  %list_len_inc3903 = add i32 %list_len3872, 1
  store i32 %list_len_inc3903, ptr %list_length_ptr3871, align 4
  %list_extend_next3905 = add nuw i32 %storemerge52125290, 1
  %list_extend_keep_going3856 = icmp ult i32 %list_extend_next3905, %list_len3850
  br i1 %list_extend_keep_going3856, label %list_extend_body3853, label %list_extend_after3854

extend_loop_body:                                 ; preds = %extend_loop_body.lr.ph, %list_grow_after3947
  %storemerge52135292 = phi i32 [ 0, %extend_loop_body.lr.ph ], [ %extend_loop_next, %list_grow_after3947 ]
  %list_value_base_slot_base3927 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3928 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3927, i64 %77
  %list_value_base3929 = load ptr, ptr %list_value_base_slot3928, align 8
  %80 = sext i32 %storemerge52135292 to i64
  %list_value_ptr3930 = getelementptr inbounds double, ptr %list_value_base3929, i64 %80
  %list_tag_base_slot_base3931 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3932 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3931, i64 %77
  %list_tag_base3933 = load ptr, ptr %list_tag_base_slot3932, align 8
  %list_tag_ptr3934 = getelementptr inbounds i32, ptr %list_tag_base3933, i64 %80
  %list_value3935 = load double, ptr %list_value_ptr3930, align 8
  %list_tag3936 = load i32, ptr %list_tag_ptr3934, align 4
  %list_length_ptr_base3938 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3939 = getelementptr inbounds i32, ptr %list_length_ptr_base3938, i64 %78
  %list_len3940 = load i32, ptr %list_length_ptr3939, align 4
  %list_capacity_ptr_base3942 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3943 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3942, i64 %78
  %list_capacity3944 = load i32, ptr %list_capacity_ptr3943, align 4
  %list_needs_growth3945.not = icmp ult i32 %list_len3940, %list_capacity3944
  br i1 %list_needs_growth3945.not, label %list_grow_after3947, label %list_grow3946

extend_loop_after:                                ; preds = %list_grow_after3947, %list_extend_after3854
  %putchar5214 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base4022 = load ptr, ptr @pyib_list_lengths, align 8
  %81 = sext i32 %list_id3536 to i64
  %list_length_ptr4023 = getelementptr inbounds i32, ptr %list_length_ptr_base4022, i64 %81
  %list_len4024 = load i32, ptr %list_length_ptr4023, align 4
  %print_list_keep_going40305293.not = icmp eq i32 %list_len4024, 0
  br i1 %print_list_keep_going40305293.not, label %print_list_after4028, label %print_list_value4034.peel

print_list_value4034.peel:                        ; preds = %extend_loop_after
  %list_value_base_slot_base4037.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4038.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4037.peel, i64 %81
  %list_value_base4039.peel = load ptr, ptr %list_value_base_slot4038.peel, align 8
  %list_value4045.peel = load double, ptr %list_value_base4039.peel, align 8
  %print_inline_number_call4047.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4045.peel)
  %print_list_keep_going4030.peel.not = icmp eq i32 %list_len4024, 1
  br i1 %print_list_keep_going4030.peel.not, label %print_list_after4028, label %print_list_body4027

list_grow3946:                                    ; preds = %extend_loop_body
  %list_capacity_doubled3948 = shl i32 %list_capacity3944, 1
  %list_required_capacity3949 = add i32 %list_len3940, 1
  %list_new_capacity3951 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3948, i32 %list_required_capacity3949)
  %list_value_bytes3952 = shl i32 %list_new_capacity3951, 3
  %list_tag_bytes3953 = shl i32 %list_new_capacity3951, 2
  %list_value_base_slot3955 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3927, i64 %78
  %list_tag_base_slot3957 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3931, i64 %78
  %old_list_values3958 = load ptr, ptr %list_value_base_slot3955, align 8
  %old_list_tags3959 = load ptr, ptr %list_tag_base_slot3957, align 8
  %new_list_values3960 = tail call ptr @realloc(ptr %old_list_values3958, i32 %list_value_bytes3952)
  %new_list_tags3961 = tail call ptr @realloc(ptr %old_list_tags3959, i32 %list_tag_bytes3953)
  store ptr %new_list_values3960, ptr %list_value_base_slot3955, align 8
  store ptr %new_list_tags3961, ptr %list_tag_base_slot3957, align 8
  store i32 %list_new_capacity3951, ptr %list_capacity_ptr3943, align 4
  br label %list_grow_after3947

list_grow_after3947:                              ; preds = %list_grow3946, %extend_loop_body
  %list_value_base_slot_base3963 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3964 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3963, i64 %78
  %list_value_base3965 = load ptr, ptr %list_value_base_slot3964, align 8
  %82 = sext i32 %list_len3940 to i64
  %list_value_ptr3966 = getelementptr inbounds double, ptr %list_value_base3965, i64 %82
  %list_tag_base_slot_base3967 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3968 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3967, i64 %78
  %list_tag_base3969 = load ptr, ptr %list_tag_base_slot3968, align 8
  %list_tag_ptr3970 = getelementptr inbounds i32, ptr %list_tag_base3969, i64 %82
  store double %list_value3935, ptr %list_value_ptr3966, align 8
  store i32 %list_tag3936, ptr %list_tag_ptr3970, align 4
  %list_len_inc3971 = add i32 %list_len3940, 1
  store i32 %list_len_inc3971, ptr %list_length_ptr3939, align 4
  %extend_loop_next = add nuw i32 %storemerge52135292, 1
  %extend_loop_keep_going = icmp ult i32 %extend_loop_next, %list_len3925
  br i1 %extend_loop_keep_going, label %extend_loop_body, label %extend_loop_after

print_list_body4027:                              ; preds = %print_list_value4034.peel, %print_list_body4027
  %storemerge52155294 = phi i32 [ %print_list_next4049, %print_list_body4027 ], [ 1, %print_list_value4034.peel ]
  %print_list_comma_call4035 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base4037 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4038 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4037, i64 %81
  %list_value_base4039 = load ptr, ptr %list_value_base_slot4038, align 8
  %83 = sext i32 %storemerge52155294 to i64
  %list_value_ptr4040 = getelementptr inbounds double, ptr %list_value_base4039, i64 %83
  %list_value4045 = load double, ptr %list_value_ptr4040, align 8
  %print_inline_number_call4047 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4045)
  %print_list_next4049 = add nuw i32 %storemerge52155294, 1
  %print_list_keep_going4030 = icmp ult i32 %print_list_next4049, %list_len4024
  br i1 %print_list_keep_going4030, label %print_list_body4027, label %print_list_after4028, !llvm.loop !9

print_list_after4028:                             ; preds = %print_list_body4027, %print_list_value4034.peel, %extend_loop_after
  %puts5216 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_id4166 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4167 = add i32 %list_id4166, 1
  store i32 %next_list_id4167, ptr @pyib_next_list_id, align 4
  %list_table_capacity4168 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4169.not = icmp ult i32 %list_id4166, %list_table_capacity4168
  br i1 %list_table_needs_growth4169.not, label %list_table_grow_after4171, label %list_table_grow4170

list_table_grow4170:                              ; preds = %print_list_after4028
  %list_table_is_empty4172 = icmp eq i32 %list_table_capacity4168, 0
  %list_table_doubled4173 = shl i32 %list_table_capacity4168, 1
  %list_table_new_capacity4174 = select i1 %list_table_is_empty4172, i32 256, i32 %list_table_doubled4173
  %list_table_ptr_bytes4175 = shl i32 %list_table_new_capacity4174, 3
  %list_table_i32_bytes4176 = shl i32 %list_table_new_capacity4174, 2
  %list_table_old4177 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4178 = tail call ptr @realloc(ptr %list_table_old4177, i32 %list_table_ptr_bytes4175)
  store ptr %list_table_new4178, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4179 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4180 = tail call ptr @realloc(ptr %list_table_old4179, i32 %list_table_ptr_bytes4175)
  store ptr %list_table_new4180, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4181 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4182 = tail call ptr @realloc(ptr %list_table_old4181, i32 %list_table_i32_bytes4176)
  store ptr %list_table_new4182, ptr @pyib_list_lengths, align 8
  %list_table_old4183 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4184 = tail call ptr @realloc(ptr %list_table_old4183, i32 %list_table_i32_bytes4176)
  store ptr %list_table_new4184, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4174, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4171

list_table_grow_after4171:                        ; preds = %list_table_grow4170, %print_list_after4028
  %list_length_ptr_base4185 = load ptr, ptr @pyib_list_lengths, align 8
  %84 = sext i32 %list_id4166 to i64
  %list_length_ptr4186 = getelementptr inbounds i32, ptr %list_length_ptr_base4185, i64 %84
  store i32 0, ptr %list_length_ptr4186, align 4
  %list_capacity_ptr_base4187 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4188 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4187, i64 %84
  store i32 8, ptr %list_capacity_ptr4188, align 4
  %list_values_alloc4189 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4190 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4191 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4192 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4191, i64 %84
  %list_tag_base_slot_base4193 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4194 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4193, i64 %84
  store ptr %list_values_alloc4189, ptr %list_value_base_slot4192, align 8
  store ptr %list_tags_alloc4190, ptr %list_tag_base_slot4194, align 8
  %list_length_ptr_base4197 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4198 = getelementptr inbounds i32, ptr %list_length_ptr_base4197, i64 %84
  %list_len4199 = load i32, ptr %list_length_ptr4198, align 4
  %list_capacity_ptr_base4201 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4202 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4201, i64 %84
  %list_capacity4203 = load i32, ptr %list_capacity_ptr4202, align 4
  %list_needs_growth4204.not = icmp ult i32 %list_len4199, %list_capacity4203
  br i1 %list_needs_growth4204.not, label %list_grow_after4206, label %list_grow4205

list_grow4205:                                    ; preds = %list_table_grow_after4171
  %list_capacity_doubled4207 = shl i32 %list_capacity4203, 1
  %list_required_capacity4208 = add i32 %list_len4199, 1
  %list_new_capacity4210 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4207, i32 %list_required_capacity4208)
  %list_value_bytes4211 = shl i32 %list_new_capacity4210, 3
  %list_tag_bytes4212 = shl i32 %list_new_capacity4210, 2
  %old_list_values4217 = load ptr, ptr %list_value_base_slot4192, align 8
  %new_list_values4219 = tail call ptr @realloc(ptr %old_list_values4217, i32 %list_value_bytes4211)
  %new_list_tags4220 = tail call ptr @realloc(ptr %list_tags_alloc4190, i32 %list_tag_bytes4212)
  store ptr %new_list_values4219, ptr %list_value_base_slot4192, align 8
  store ptr %new_list_tags4220, ptr %list_tag_base_slot4194, align 8
  store i32 %list_new_capacity4210, ptr %list_capacity_ptr4202, align 4
  br label %list_grow_after4206

list_grow_after4206:                              ; preds = %list_grow4205, %list_table_grow_after4171
  %list_value_base_slot_base4222 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4223 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4222, i64 %84
  %list_value_base4224 = load ptr, ptr %list_value_base_slot4223, align 8
  %85 = sext i32 %list_len4199 to i64
  %list_value_ptr4225 = getelementptr inbounds double, ptr %list_value_base4224, i64 %85
  %list_tag_base_slot_base4226 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4227 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4226, i64 %84
  %list_tag_base4228 = load ptr, ptr %list_tag_base_slot4227, align 8
  %list_tag_ptr4229 = getelementptr inbounds i32, ptr %list_tag_base4228, i64 %85
  store double 6.000000e+00, ptr %list_value_ptr4225, align 8
  store i32 0, ptr %list_tag_ptr4229, align 4
  %list_len_inc4230 = add i32 %list_len4199, 1
  store i32 %list_len_inc4230, ptr %list_length_ptr4198, align 4
  %list_length_ptr_base4248 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4249 = getelementptr inbounds i32, ptr %list_length_ptr_base4248, i64 %84
  %list_len4250 = load i32, ptr %list_length_ptr4249, align 4
  %extend_loop_keep_going42565295.not = icmp eq i32 %list_len4250, 0
  br i1 %extend_loop_keep_going42565295.not, label %extend_loop_after4254, label %extend_loop_body4253

extend_loop_body4253:                             ; preds = %list_grow_after4206, %list_grow_after4279
  %storemerge52175296 = phi i32 [ %extend_loop_next4305, %list_grow_after4279 ], [ 0, %list_grow_after4206 ]
  %list_value_base_slot_base4259 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4260 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4259, i64 %84
  %list_value_base4261 = load ptr, ptr %list_value_base_slot4260, align 8
  %86 = sext i32 %storemerge52175296 to i64
  %list_value_ptr4262 = getelementptr inbounds double, ptr %list_value_base4261, i64 %86
  %list_tag_base_slot_base4263 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4264 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4263, i64 %84
  %list_tag_base4265 = load ptr, ptr %list_tag_base_slot4264, align 8
  %list_tag_ptr4266 = getelementptr inbounds i32, ptr %list_tag_base4265, i64 %86
  %list_value4267 = load double, ptr %list_value_ptr4262, align 8
  %list_tag4268 = load i32, ptr %list_tag_ptr4266, align 4
  %list_length_ptr_base4270 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4271 = getelementptr inbounds i32, ptr %list_length_ptr_base4270, i64 %81
  %list_len4272 = load i32, ptr %list_length_ptr4271, align 4
  %list_capacity_ptr_base4274 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4275 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4274, i64 %81
  %list_capacity4276 = load i32, ptr %list_capacity_ptr4275, align 4
  %list_needs_growth4277.not = icmp ult i32 %list_len4272, %list_capacity4276
  br i1 %list_needs_growth4277.not, label %list_grow_after4279, label %list_grow4278

extend_loop_after4254:                            ; preds = %list_grow_after4279, %list_grow_after4206
  %putchar5218 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base4356 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4357 = getelementptr inbounds i32, ptr %list_length_ptr_base4356, i64 %81
  %list_len4358 = load i32, ptr %list_length_ptr4357, align 4
  %print_list_keep_going43645297.not = icmp eq i32 %list_len4358, 0
  br i1 %print_list_keep_going43645297.not, label %print_list_after4362, label %print_list_value4368.peel

print_list_value4368.peel:                        ; preds = %extend_loop_after4254
  %list_value_base_slot_base4371.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4372.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4371.peel, i64 %81
  %list_value_base4373.peel = load ptr, ptr %list_value_base_slot4372.peel, align 8
  %list_value4379.peel = load double, ptr %list_value_base4373.peel, align 8
  %print_inline_number_call4381.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4379.peel)
  %print_list_keep_going4364.peel.not = icmp eq i32 %list_len4358, 1
  br i1 %print_list_keep_going4364.peel.not, label %print_list_after4362, label %print_list_body4361

list_grow4278:                                    ; preds = %extend_loop_body4253
  %list_capacity_doubled4280 = shl i32 %list_capacity4276, 1
  %list_required_capacity4281 = add i32 %list_len4272, 1
  %list_new_capacity4283 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4280, i32 %list_required_capacity4281)
  %list_value_bytes4284 = shl i32 %list_new_capacity4283, 3
  %list_tag_bytes4285 = shl i32 %list_new_capacity4283, 2
  %list_value_base_slot4287 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4259, i64 %81
  %list_tag_base_slot4289 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4263, i64 %81
  %old_list_values4290 = load ptr, ptr %list_value_base_slot4287, align 8
  %old_list_tags4291 = load ptr, ptr %list_tag_base_slot4289, align 8
  %new_list_values4292 = tail call ptr @realloc(ptr %old_list_values4290, i32 %list_value_bytes4284)
  %new_list_tags4293 = tail call ptr @realloc(ptr %old_list_tags4291, i32 %list_tag_bytes4285)
  store ptr %new_list_values4292, ptr %list_value_base_slot4287, align 8
  store ptr %new_list_tags4293, ptr %list_tag_base_slot4289, align 8
  store i32 %list_new_capacity4283, ptr %list_capacity_ptr4275, align 4
  br label %list_grow_after4279

list_grow_after4279:                              ; preds = %list_grow4278, %extend_loop_body4253
  %list_value_base_slot_base4295 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4296 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4295, i64 %81
  %list_value_base4297 = load ptr, ptr %list_value_base_slot4296, align 8
  %87 = sext i32 %list_len4272 to i64
  %list_value_ptr4298 = getelementptr inbounds double, ptr %list_value_base4297, i64 %87
  %list_tag_base_slot_base4299 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4300 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4299, i64 %81
  %list_tag_base4301 = load ptr, ptr %list_tag_base_slot4300, align 8
  %list_tag_ptr4302 = getelementptr inbounds i32, ptr %list_tag_base4301, i64 %87
  store double %list_value4267, ptr %list_value_ptr4298, align 8
  store i32 %list_tag4268, ptr %list_tag_ptr4302, align 4
  %list_len_inc4303 = add i32 %list_len4272, 1
  store i32 %list_len_inc4303, ptr %list_length_ptr4271, align 4
  %extend_loop_next4305 = add nuw i32 %storemerge52175296, 1
  %extend_loop_keep_going4256 = icmp ult i32 %extend_loop_next4305, %list_len4250
  br i1 %extend_loop_keep_going4256, label %extend_loop_body4253, label %extend_loop_after4254

print_list_body4361:                              ; preds = %print_list_value4368.peel, %print_list_body4361
  %storemerge52195298 = phi i32 [ %print_list_next4383, %print_list_body4361 ], [ 1, %print_list_value4368.peel ]
  %print_list_comma_call4369 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base4371 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4372 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4371, i64 %81
  %list_value_base4373 = load ptr, ptr %list_value_base_slot4372, align 8
  %88 = sext i32 %storemerge52195298 to i64
  %list_value_ptr4374 = getelementptr inbounds double, ptr %list_value_base4373, i64 %88
  %list_value4379 = load double, ptr %list_value_ptr4374, align 8
  %print_inline_number_call4381 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4379)
  %print_list_next4383 = add nuw i32 %storemerge52195298, 1
  %print_list_keep_going4364 = icmp ult i32 %print_list_next4383, %list_len4358
  br i1 %print_list_keep_going4364, label %print_list_body4361, label %print_list_after4362, !llvm.loop !10

print_list_after4362:                             ; preds = %print_list_body4361, %print_list_value4368.peel, %extend_loop_after4254
  %puts5220 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_id4474 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4475 = add i32 %list_id4474, 1
  store i32 %next_list_id4475, ptr @pyib_next_list_id, align 4
  %list_table_capacity4476 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4477.not = icmp ult i32 %list_id4474, %list_table_capacity4476
  br i1 %list_table_needs_growth4477.not, label %list_table_grow_after4479, label %list_table_grow4478

list_table_grow4478:                              ; preds = %print_list_after4362
  %list_table_is_empty4480 = icmp eq i32 %list_table_capacity4476, 0
  %list_table_doubled4481 = shl i32 %list_table_capacity4476, 1
  %list_table_new_capacity4482 = select i1 %list_table_is_empty4480, i32 256, i32 %list_table_doubled4481
  %list_table_ptr_bytes4483 = shl i32 %list_table_new_capacity4482, 3
  %list_table_i32_bytes4484 = shl i32 %list_table_new_capacity4482, 2
  %list_table_old4485 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4486 = tail call ptr @realloc(ptr %list_table_old4485, i32 %list_table_ptr_bytes4483)
  store ptr %list_table_new4486, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4487 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4488 = tail call ptr @realloc(ptr %list_table_old4487, i32 %list_table_ptr_bytes4483)
  store ptr %list_table_new4488, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4489 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4490 = tail call ptr @realloc(ptr %list_table_old4489, i32 %list_table_i32_bytes4484)
  store ptr %list_table_new4490, ptr @pyib_list_lengths, align 8
  %list_table_old4491 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4492 = tail call ptr @realloc(ptr %list_table_old4491, i32 %list_table_i32_bytes4484)
  store ptr %list_table_new4492, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4482, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4479

list_table_grow_after4479:                        ; preds = %list_table_grow4478, %print_list_after4362
  %list_length_ptr_base4493 = load ptr, ptr @pyib_list_lengths, align 8
  %89 = sext i32 %list_id4474 to i64
  %list_length_ptr4494 = getelementptr inbounds i32, ptr %list_length_ptr_base4493, i64 %89
  store i32 0, ptr %list_length_ptr4494, align 4
  %list_capacity_ptr_base4495 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4496 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4495, i64 %89
  store i32 8, ptr %list_capacity_ptr4496, align 4
  %list_values_alloc4497 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4498 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4499 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4500 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4499, i64 %89
  %list_tag_base_slot_base4501 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4502 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4501, i64 %89
  store ptr %list_values_alloc4497, ptr %list_value_base_slot4500, align 8
  store ptr %list_tags_alloc4498, ptr %list_tag_base_slot4502, align 8
  %list_id4550 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4551 = add i32 %list_id4550, 1
  store i32 %next_list_id4551, ptr @pyib_next_list_id, align 4
  %list_table_capacity4552 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4553.not = icmp ult i32 %list_id4550, %list_table_capacity4552
  br i1 %list_table_needs_growth4553.not, label %list_table_grow_after4555, label %list_table_grow4554

list_table_grow4554:                              ; preds = %list_table_grow_after4479
  %list_table_is_empty4556 = icmp eq i32 %list_table_capacity4552, 0
  %list_table_doubled4557 = shl i32 %list_table_capacity4552, 1
  %list_table_new_capacity4558 = select i1 %list_table_is_empty4556, i32 256, i32 %list_table_doubled4557
  %list_table_ptr_bytes4559 = shl i32 %list_table_new_capacity4558, 3
  %list_table_i32_bytes4560 = shl i32 %list_table_new_capacity4558, 2
  %list_table_new4562 = tail call ptr @realloc(ptr %list_value_base_slot_base4499, i32 %list_table_ptr_bytes4559)
  store ptr %list_table_new4562, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4563 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4564 = tail call ptr @realloc(ptr %list_table_old4563, i32 %list_table_ptr_bytes4559)
  store ptr %list_table_new4564, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4565 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4566 = tail call ptr @realloc(ptr %list_table_old4565, i32 %list_table_i32_bytes4560)
  store ptr %list_table_new4566, ptr @pyib_list_lengths, align 8
  %list_table_old4567 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4568 = tail call ptr @realloc(ptr %list_table_old4567, i32 %list_table_i32_bytes4560)
  store ptr %list_table_new4568, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4558, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4555

list_table_grow_after4555:                        ; preds = %list_table_grow4554, %list_table_grow_after4479
  %list_length_ptr_base4569 = load ptr, ptr @pyib_list_lengths, align 8
  %90 = sext i32 %list_id4550 to i64
  %list_length_ptr4570 = getelementptr inbounds i32, ptr %list_length_ptr_base4569, i64 %90
  store i32 0, ptr %list_length_ptr4570, align 4
  %list_capacity_ptr_base4571 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4572 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4571, i64 %90
  store i32 8, ptr %list_capacity_ptr4572, align 4
  %list_values_alloc4573 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4574 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4575 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4576 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4575, i64 %90
  %list_tag_base_slot_base4577 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4578 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4577, i64 %90
  store ptr %list_values_alloc4573, ptr %list_value_base_slot4576, align 8
  store ptr %list_tags_alloc4574, ptr %list_tag_base_slot4578, align 8
  %list_length_ptr_base4581 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4582 = getelementptr inbounds i32, ptr %list_length_ptr_base4581, i64 %90
  %list_len4583 = load i32, ptr %list_length_ptr4582, align 4
  %list_capacity_ptr_base4585 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4586 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4585, i64 %90
  %list_capacity4587 = load i32, ptr %list_capacity_ptr4586, align 4
  %list_needs_growth4588.not = icmp ult i32 %list_len4583, %list_capacity4587
  br i1 %list_needs_growth4588.not, label %list_grow_after4590, label %list_grow4589

list_grow4589:                                    ; preds = %list_table_grow_after4555
  %list_capacity_doubled4591 = shl i32 %list_capacity4587, 1
  %list_required_capacity4592 = add i32 %list_len4583, 1
  %list_new_capacity4594 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4591, i32 %list_required_capacity4592)
  %list_value_bytes4595 = shl i32 %list_new_capacity4594, 3
  %list_tag_bytes4596 = shl i32 %list_new_capacity4594, 2
  %old_list_values4601 = load ptr, ptr %list_value_base_slot4576, align 8
  %new_list_values4603 = tail call ptr @realloc(ptr %old_list_values4601, i32 %list_value_bytes4595)
  %new_list_tags4604 = tail call ptr @realloc(ptr %list_tags_alloc4574, i32 %list_tag_bytes4596)
  store ptr %new_list_values4603, ptr %list_value_base_slot4576, align 8
  store ptr %new_list_tags4604, ptr %list_tag_base_slot4578, align 8
  store i32 %list_new_capacity4594, ptr %list_capacity_ptr4586, align 4
  br label %list_grow_after4590

list_grow_after4590:                              ; preds = %list_grow4589, %list_table_grow_after4555
  %list_value_base_slot_base4606 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4607 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4606, i64 %90
  %list_value_base4608 = load ptr, ptr %list_value_base_slot4607, align 8
  %91 = sext i32 %list_len4583 to i64
  %list_value_ptr4609 = getelementptr inbounds double, ptr %list_value_base4608, i64 %91
  %list_tag_base_slot_base4610 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4611 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4610, i64 %90
  %list_tag_base4612 = load ptr, ptr %list_tag_base_slot4611, align 8
  %list_tag_ptr4613 = getelementptr inbounds i32, ptr %list_tag_base4612, i64 %91
  store double 1.000000e+01, ptr %list_value_ptr4609, align 8
  store i32 0, ptr %list_tag_ptr4613, align 4
  %list_len_inc4614 = add i32 %list_len4583, 1
  store i32 %list_len_inc4614, ptr %list_length_ptr4582, align 4
  %list_length_ptr_base4616 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4617 = getelementptr inbounds i32, ptr %list_length_ptr_base4616, i64 %90
  %list_len4618 = load i32, ptr %list_length_ptr4617, align 4
  %list_capacity_ptr_base4620 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4621 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4620, i64 %90
  %list_capacity4622 = load i32, ptr %list_capacity_ptr4621, align 4
  %list_needs_growth4623.not = icmp ult i32 %list_len4618, %list_capacity4622
  br i1 %list_needs_growth4623.not, label %list_grow_after4625, label %list_grow4624

list_grow4624:                                    ; preds = %list_grow_after4590
  %list_capacity_doubled4626 = shl i32 %list_capacity4622, 1
  %list_required_capacity4627 = add i32 %list_len4618, 1
  %list_new_capacity4629 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4626, i32 %list_required_capacity4627)
  %list_value_bytes4630 = shl i32 %list_new_capacity4629, 3
  %list_tag_bytes4631 = shl i32 %list_new_capacity4629, 2
  %old_list_values4636 = load ptr, ptr %list_value_base_slot4607, align 8
  %old_list_tags4637 = load ptr, ptr %list_tag_base_slot4611, align 8
  %new_list_values4638 = tail call ptr @realloc(ptr %old_list_values4636, i32 %list_value_bytes4630)
  %new_list_tags4639 = tail call ptr @realloc(ptr %old_list_tags4637, i32 %list_tag_bytes4631)
  store ptr %new_list_values4638, ptr %list_value_base_slot4607, align 8
  store ptr %new_list_tags4639, ptr %list_tag_base_slot4611, align 8
  store i32 %list_new_capacity4629, ptr %list_capacity_ptr4621, align 4
  br label %list_grow_after4625

list_grow_after4625:                              ; preds = %list_grow4624, %list_grow_after4590
  %list_value_base_slot_base4641 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4642 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4641, i64 %90
  %list_value_base4643 = load ptr, ptr %list_value_base_slot4642, align 8
  %92 = sext i32 %list_len4618 to i64
  %list_value_ptr4644 = getelementptr inbounds double, ptr %list_value_base4643, i64 %92
  %list_tag_base_slot_base4645 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4646 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4645, i64 %90
  %list_tag_base4647 = load ptr, ptr %list_tag_base_slot4646, align 8
  %list_tag_ptr4648 = getelementptr inbounds i32, ptr %list_tag_base4647, i64 %92
  store double 2.000000e+01, ptr %list_value_ptr4644, align 8
  store i32 0, ptr %list_tag_ptr4648, align 4
  %list_len_inc4649 = add i32 %list_len4618, 1
  store i32 %list_len_inc4649, ptr %list_length_ptr4617, align 4
  %list_length_ptr_base4667 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4668 = getelementptr inbounds i32, ptr %list_length_ptr_base4667, i64 %90
  %list_len4669 = load i32, ptr %list_length_ptr4668, align 4
  %extend_loop_keep_going46755299.not = icmp eq i32 %list_len4669, 0
  br i1 %extend_loop_keep_going46755299.not, label %extend_loop_after4673, label %extend_loop_body4672.lr.ph

extend_loop_body4672.lr.ph:                       ; preds = %list_grow_after4625
  %93 = sext i32 %list_id4474 to i64
  br label %extend_loop_body4672

extend_loop_body4672:                             ; preds = %extend_loop_body4672.lr.ph, %list_grow_after4698
  %storemerge52215300 = phi i32 [ 0, %extend_loop_body4672.lr.ph ], [ %extend_loop_next4724, %list_grow_after4698 ]
  %list_value_base_slot_base4678 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4679 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4678, i64 %90
  %list_value_base4680 = load ptr, ptr %list_value_base_slot4679, align 8
  %94 = sext i32 %storemerge52215300 to i64
  %list_value_ptr4681 = getelementptr inbounds double, ptr %list_value_base4680, i64 %94
  %list_tag_base_slot_base4682 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4683 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4682, i64 %90
  %list_tag_base4684 = load ptr, ptr %list_tag_base_slot4683, align 8
  %list_tag_ptr4685 = getelementptr inbounds i32, ptr %list_tag_base4684, i64 %94
  %list_value4686 = load double, ptr %list_value_ptr4681, align 8
  %list_tag4687 = load i32, ptr %list_tag_ptr4685, align 4
  %list_length_ptr_base4689 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4690 = getelementptr inbounds i32, ptr %list_length_ptr_base4689, i64 %93
  %list_len4691 = load i32, ptr %list_length_ptr4690, align 4
  %list_capacity_ptr_base4693 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4694 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4693, i64 %93
  %list_capacity4695 = load i32, ptr %list_capacity_ptr4694, align 4
  %list_needs_growth4696.not = icmp ult i32 %list_len4691, %list_capacity4695
  br i1 %list_needs_growth4696.not, label %list_grow_after4698, label %list_grow4697

extend_loop_after4673:                            ; preds = %list_grow_after4698, %list_grow_after4625
  %putchar5222 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base4775 = load ptr, ptr @pyib_list_lengths, align 8
  %95 = sext i32 %list_id4474 to i64
  %list_length_ptr4776 = getelementptr inbounds i32, ptr %list_length_ptr_base4775, i64 %95
  %list_len4777 = load i32, ptr %list_length_ptr4776, align 4
  %print_list_keep_going47835301.not = icmp eq i32 %list_len4777, 0
  br i1 %print_list_keep_going47835301.not, label %print_list_after4781, label %print_list_value4787.peel

print_list_value4787.peel:                        ; preds = %extend_loop_after4673
  %list_value_base_slot_base4790.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4791.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4790.peel, i64 %95
  %list_value_base4792.peel = load ptr, ptr %list_value_base_slot4791.peel, align 8
  %list_value4798.peel = load double, ptr %list_value_base4792.peel, align 8
  %print_inline_number_call4800.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4798.peel)
  %print_list_keep_going4783.peel.not = icmp eq i32 %list_len4777, 1
  br i1 %print_list_keep_going4783.peel.not, label %print_list_after4781, label %print_list_body4780

list_grow4697:                                    ; preds = %extend_loop_body4672
  %list_capacity_doubled4699 = shl i32 %list_capacity4695, 1
  %list_required_capacity4700 = add i32 %list_len4691, 1
  %list_new_capacity4702 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4699, i32 %list_required_capacity4700)
  %list_value_bytes4703 = shl i32 %list_new_capacity4702, 3
  %list_tag_bytes4704 = shl i32 %list_new_capacity4702, 2
  %list_value_base_slot4706 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4678, i64 %93
  %list_tag_base_slot4708 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4682, i64 %93
  %old_list_values4709 = load ptr, ptr %list_value_base_slot4706, align 8
  %old_list_tags4710 = load ptr, ptr %list_tag_base_slot4708, align 8
  %new_list_values4711 = tail call ptr @realloc(ptr %old_list_values4709, i32 %list_value_bytes4703)
  %new_list_tags4712 = tail call ptr @realloc(ptr %old_list_tags4710, i32 %list_tag_bytes4704)
  store ptr %new_list_values4711, ptr %list_value_base_slot4706, align 8
  store ptr %new_list_tags4712, ptr %list_tag_base_slot4708, align 8
  store i32 %list_new_capacity4702, ptr %list_capacity_ptr4694, align 4
  br label %list_grow_after4698

list_grow_after4698:                              ; preds = %list_grow4697, %extend_loop_body4672
  %list_value_base_slot_base4714 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4715 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4714, i64 %93
  %list_value_base4716 = load ptr, ptr %list_value_base_slot4715, align 8
  %96 = sext i32 %list_len4691 to i64
  %list_value_ptr4717 = getelementptr inbounds double, ptr %list_value_base4716, i64 %96
  %list_tag_base_slot_base4718 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4719 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4718, i64 %93
  %list_tag_base4720 = load ptr, ptr %list_tag_base_slot4719, align 8
  %list_tag_ptr4721 = getelementptr inbounds i32, ptr %list_tag_base4720, i64 %96
  store double %list_value4686, ptr %list_value_ptr4717, align 8
  store i32 %list_tag4687, ptr %list_tag_ptr4721, align 4
  %list_len_inc4722 = add i32 %list_len4691, 1
  store i32 %list_len_inc4722, ptr %list_length_ptr4690, align 4
  %extend_loop_next4724 = add nuw i32 %storemerge52215300, 1
  %extend_loop_keep_going4675 = icmp ult i32 %extend_loop_next4724, %list_len4669
  br i1 %extend_loop_keep_going4675, label %extend_loop_body4672, label %extend_loop_after4673

print_list_body4780:                              ; preds = %print_list_value4787.peel, %print_list_body4780
  %storemerge52235302 = phi i32 [ %print_list_next4802, %print_list_body4780 ], [ 1, %print_list_value4787.peel ]
  %print_list_comma_call4788 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base4790 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4791 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4790, i64 %95
  %list_value_base4792 = load ptr, ptr %list_value_base_slot4791, align 8
  %97 = sext i32 %storemerge52235302 to i64
  %list_value_ptr4793 = getelementptr inbounds double, ptr %list_value_base4792, i64 %97
  %list_value4798 = load double, ptr %list_value_ptr4793, align 8
  %print_inline_number_call4800 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4798)
  %print_list_next4802 = add nuw i32 %storemerge52235302, 1
  %print_list_keep_going4783 = icmp ult i32 %print_list_next4802, %list_len4777
  br i1 %print_list_keep_going4783, label %print_list_body4780, label %print_list_after4781, !llvm.loop !11

print_list_after4781:                             ; preds = %print_list_body4780, %print_list_value4787.peel, %extend_loop_after4673
  %puts5224 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  ret void
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 16)
  %string_lengths_alloc = tail call ptr @malloc(i32 8)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 5, ptr %string_init_len_slot2, align 4
  tail call fastcc void @py_main()
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nofree }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #3 = { cold }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
!7 = distinct !{!7, !1}
!8 = distinct !{!8, !1}
!9 = distinct !{!9, !1}
!10 = distinct !{!10, !1}
!11 = distinct !{!11, !1}
