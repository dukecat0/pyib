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
  %list_extend_keep_going5226.not = icmp eq i32 %list_len132, 0
  br i1 %list_extend_keep_going5226.not, label %list_extend_after, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after94
  %5 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after152
  %storemerge5227 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after152 ]
  %list_value_base_slot_base134 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot135 = getelementptr inbounds ptr, ptr %list_value_base_slot_base134, i64 %1
  %list_value_base136 = load ptr, ptr %list_value_base_slot135, align 8
  %6 = sext i32 %storemerge5227 to i64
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
  %list_extend_next = add nuw i32 %storemerge5227, 1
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
  %storemerge51145228 = add i32 %list_len229, -1
  %insert_shift_keep_going5229 = icmp sgt i32 %storemerge51145228, -1
  br i1 %insert_shift_keep_going5229, label %insert_shift_body.lr.ph, label %insert_after_shift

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
  %putchar5119 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base305 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr306 = getelementptr inbounds i32, ptr %list_length_ptr_base305, i64 %7
  %list_len307 = load i32, ptr %list_length_ptr306, align 4
  %print_list_keep_going5232.not = icmp eq i32 %list_len307, 0
  br i1 %print_list_keep_going5232.not, label %print_list_after, label %print_list_value.peel

print_list_value.peel:                            ; preds = %insert_after_shift
  %list_value_base_slot_base310.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot311.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base310.peel, i64 %7
  %list_value_base312.peel = load ptr, ptr %list_value_base_slot311.peel, align 8
  %list_value318.peel = load double, ptr %list_value_base312.peel, align 8
  %print_inline_number_call.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value318.peel)
  %print_list_keep_going.peel.not = icmp eq i32 %list_len307, 1
  br i1 %print_list_keep_going.peel.not, label %print_list_after, label %print_list_body

insert_shift_body:                                ; preds = %insert_shift_body.lr.ph, %insert_shift_body
  %storemerge51145231 = phi i32 [ %storemerge51145228, %insert_shift_body.lr.ph ], [ %storemerge5114, %insert_shift_body ]
  %storemerge5114.in5230 = phi i32 [ %list_len229, %insert_shift_body.lr.ph ], [ %storemerge51145231, %insert_shift_body ]
  %list_value_base255 = load ptr, ptr %list_value_base_slot254, align 8
  %9 = zext nneg i32 %storemerge51145231 to i64
  %list_value_ptr256 = getelementptr inbounds nuw double, ptr %list_value_base255, i64 %9
  %list_tag_base259 = load ptr, ptr %list_tag_base_slot258, align 8
  %list_tag_ptr260 = getelementptr inbounds nuw i32, ptr %list_tag_base259, i64 %9
  %list_value261 = load double, ptr %list_value_ptr256, align 8
  %list_tag262 = load i32, ptr %list_tag_ptr260, align 4
  %10 = sext i32 %storemerge5114.in5230 to i64
  %list_value_ptr267 = getelementptr inbounds double, ptr %list_value_base255, i64 %10
  %list_tag_ptr271 = getelementptr inbounds i32, ptr %list_tag_base259, i64 %10
  store double %list_value261, ptr %list_value_ptr267, align 8
  store i32 %list_tag262, ptr %list_tag_ptr271, align 4
  %storemerge5114 = add nsw i32 %storemerge51145231, -1
  %insert_shift_keep_going = icmp sgt i32 %storemerge51145231, 0
  br i1 %insert_shift_keep_going, label %insert_shift_body, label %insert_after_shift

print_list_body:                                  ; preds = %print_list_value.peel, %print_list_body
  %storemerge51205233 = phi i32 [ %print_list_next, %print_list_body ], [ 1, %print_list_value.peel ]
  %print_list_comma_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base310 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot311 = getelementptr inbounds ptr, ptr %list_value_base_slot_base310, i64 %7
  %list_value_base312 = load ptr, ptr %list_value_base_slot311, align 8
  %11 = sext i32 %storemerge51205233 to i64
  %list_value_ptr313 = getelementptr inbounds double, ptr %list_value_base312, i64 %11
  %list_value318 = load double, ptr %list_value_ptr313, align 8
  %print_inline_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value318)
  %print_list_next = add nuw i32 %storemerge51205233, 1
  %print_list_keep_going = icmp ult i32 %print_list_next, %list_len307
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after, !llvm.loop !0

print_list_after:                                 ; preds = %print_list_body, %print_list_value.peel, %insert_after_shift
  %puts5121 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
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
  %storemerge51245234 = add i32 %list_len411, -1
  %insert_shift_keep_going4425235 = icmp sgt i32 %storemerge51245234, 1
  br i1 %insert_shift_keep_going4425235, label %insert_shift_body439.lr.ph, label %insert_after_shift434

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
  %putchar5131 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base527 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr528 = getelementptr inbounds i32, ptr %list_length_ptr_base527, i64 %7
  %list_len529 = load i32, ptr %list_length_ptr528, align 4
  %print_list_keep_going5355238.not = icmp eq i32 %list_len529, 0
  br i1 %print_list_keep_going5355238.not, label %print_list_after533, label %print_list_value539.peel

print_list_value539.peel:                         ; preds = %insert_after_shift434
  %list_value_base_slot_base542.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot543.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base542.peel, i64 %7
  %list_value_base544.peel = load ptr, ptr %list_value_base_slot543.peel, align 8
  %list_value550.peel = load double, ptr %list_value_base544.peel, align 8
  %print_inline_number_call552.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value550.peel)
  %print_list_keep_going535.peel.not = icmp eq i32 %list_len529, 1
  br i1 %print_list_keep_going535.peel.not, label %print_list_after533, label %print_list_body532

insert_shift_body439:                             ; preds = %insert_shift_body439.lr.ph, %insert_shift_body439
  %storemerge51245237 = phi i32 [ %storemerge51245234, %insert_shift_body439.lr.ph ], [ %storemerge5124, %insert_shift_body439 ]
  %storemerge5124.in5236 = phi i32 [ %list_len411, %insert_shift_body439.lr.ph ], [ %storemerge51245237, %insert_shift_body439 ]
  %list_value_base447 = load ptr, ptr %list_value_base_slot446, align 8
  %12 = zext nneg i32 %storemerge51245237 to i64
  %list_value_ptr448 = getelementptr inbounds nuw double, ptr %list_value_base447, i64 %12
  %list_tag_base451 = load ptr, ptr %list_tag_base_slot450, align 8
  %list_tag_ptr452 = getelementptr inbounds nuw i32, ptr %list_tag_base451, i64 %12
  %list_value453 = load double, ptr %list_value_ptr448, align 8
  %list_tag454 = load i32, ptr %list_tag_ptr452, align 4
  %13 = sext i32 %storemerge5124.in5236 to i64
  %list_value_ptr460 = getelementptr inbounds double, ptr %list_value_base447, i64 %13
  %list_tag_ptr464 = getelementptr inbounds i32, ptr %list_tag_base451, i64 %13
  store double %list_value453, ptr %list_value_ptr460, align 8
  store i32 %list_tag454, ptr %list_tag_ptr464, align 4
  %storemerge5124 = add nsw i32 %storemerge51245237, -1
  %insert_shift_keep_going442 = icmp sgt i32 %storemerge51245237, 2
  br i1 %insert_shift_keep_going442, label %insert_shift_body439, label %insert_after_shift434

print_list_body532:                               ; preds = %print_list_value539.peel, %print_list_body532
  %storemerge51325239 = phi i32 [ %print_list_next554, %print_list_body532 ], [ 1, %print_list_value539.peel ]
  %print_list_comma_call540 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base542 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot543 = getelementptr inbounds ptr, ptr %list_value_base_slot_base542, i64 %7
  %list_value_base544 = load ptr, ptr %list_value_base_slot543, align 8
  %14 = sext i32 %storemerge51325239 to i64
  %list_value_ptr545 = getelementptr inbounds double, ptr %list_value_base544, i64 %14
  %list_value550 = load double, ptr %list_value_ptr545, align 8
  %print_inline_number_call552 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value550)
  %print_list_next554 = add nuw i32 %storemerge51325239, 1
  %print_list_keep_going535 = icmp ult i32 %print_list_next554, %list_len529
  br i1 %print_list_keep_going535, label %print_list_body532, label %print_list_after533, !llvm.loop !2

print_list_after533:                              ; preds = %print_list_body532, %print_list_value539.peel, %insert_after_shift434
  %puts5133 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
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
  %putchar5143 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base823 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr824 = getelementptr inbounds i32, ptr %list_length_ptr_base823, i64 %7
  %list_len825 = load i32, ptr %list_length_ptr824, align 4
  %print_list_keep_going8315240.not = icmp eq i32 %list_len825, 0
  br i1 %print_list_keep_going8315240.not, label %print_list_after829, label %print_list_value835.peel

print_list_value835.peel:                         ; preds = %insert_after_shift730
  %list_value_base_slot_base838.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot839.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base838.peel, i64 %7
  %list_value_base840.peel = load ptr, ptr %list_value_base_slot839.peel, align 8
  %list_value846.peel = load double, ptr %list_value_base840.peel, align 8
  %print_inline_number_call848.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value846.peel)
  %print_list_keep_going831.peel.not = icmp eq i32 %list_len825, 1
  br i1 %print_list_keep_going831.peel.not, label %print_list_after829, label %print_list_body828

print_list_body828:                               ; preds = %print_list_value835.peel, %print_list_body828
  %storemerge51445241 = phi i32 [ %print_list_next850, %print_list_body828 ], [ 1, %print_list_value835.peel ]
  %print_list_comma_call836 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base838 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot839 = getelementptr inbounds ptr, ptr %list_value_base_slot_base838, i64 %7
  %list_value_base840 = load ptr, ptr %list_value_base_slot839, align 8
  %16 = sext i32 %storemerge51445241 to i64
  %list_value_ptr841 = getelementptr inbounds double, ptr %list_value_base840, i64 %16
  %list_value846 = load double, ptr %list_value_ptr841, align 8
  %print_inline_number_call848 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value846)
  %print_list_next850 = add nuw i32 %storemerge51445241, 1
  %print_list_keep_going831 = icmp ult i32 %print_list_next850, %list_len825
  br i1 %print_list_keep_going831, label %print_list_body828, label %print_list_after829, !llvm.loop !3

print_list_after829:                              ; preds = %print_list_body828, %print_list_value835.peel, %insert_after_shift730
  %puts5145 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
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
  %list_extend_keep_going12055242.not = icmp eq i32 %list_len1199, 0
  br i1 %list_extend_keep_going12055242.not, label %list_extend_after1203, label %list_extend_body1202.lr.ph

list_extend_body1202.lr.ph:                       ; preds = %list_grow_after1155
  %24 = sext i32 %list_id941 to i64
  br label %list_extend_body1202

list_extend_body1202:                             ; preds = %list_extend_body1202.lr.ph, %list_grow_after1228
  %storemerge51485243 = phi i32 [ 0, %list_extend_body1202.lr.ph ], [ %list_extend_next1254, %list_grow_after1228 ]
  %list_value_base_slot_base1208 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1209 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1208, i64 %18
  %list_value_base1210 = load ptr, ptr %list_value_base_slot1209, align 8
  %25 = sext i32 %storemerge51485243 to i64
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
  %pop_idx_shift_keep_going5244.not = icmp eq i32 %pop_idx_next_len, 0
  br i1 %pop_idx_shift_keep_going5244.not, label %pop_idx_shift_after, label %pop_idx_shift_body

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
  %list_extend_next1254 = add nuw i32 %storemerge51485243, 1
  %list_extend_keep_going1205 = icmp ult i32 %list_extend_next1254, %list_len1199
  br i1 %list_extend_keep_going1205, label %list_extend_body1202, label %list_extend_after1203

pop_idx_shift_body:                               ; preds = %list_extend_after1203, %pop_idx_shift_body
  %storemerge51495245 = phi i32 [ %pop_idx_shift_src, %pop_idx_shift_body ], [ 0, %list_extend_after1203 ]
  %pop_idx_shift_src = add nuw i32 %storemerge51495245, 1
  %list_value_base1315 = load ptr, ptr %list_value_base_slot1302, align 8
  %28 = sext i32 %pop_idx_shift_src to i64
  %list_value_ptr1316 = getelementptr inbounds double, ptr %list_value_base1315, i64 %28
  %list_tag_base1319 = load ptr, ptr %list_tag_base_slot1306, align 8
  %list_tag_ptr1320 = getelementptr inbounds i32, ptr %list_tag_base1319, i64 %28
  %list_value1321 = load double, ptr %list_value_ptr1316, align 8
  %list_tag1322 = load i32, ptr %list_tag_ptr1320, align 4
  %29 = sext i32 %storemerge51495245 to i64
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
  %putchar5156 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base1538 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1539 = getelementptr inbounds i32, ptr %list_length_ptr_base1538, i64 %26
  %list_len1540 = load i32, ptr %list_length_ptr1539, align 4
  %print_list_keep_going15465246.not = icmp eq i32 %list_len1540, 0
  br i1 %print_list_keep_going15465246.not, label %print_list_after1544, label %print_list_value1550.peel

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
  %storemerge51575247 = phi i32 [ %print_list_next1565, %print_list_body1543 ], [ 1, %print_list_value1550.peel ]
  %print_list_comma_call1551 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base1553 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1554 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1553, i64 %26
  %list_value_base1555 = load ptr, ptr %list_value_base_slot1554, align 8
  %30 = sext i32 %storemerge51575247 to i64
  %list_value_ptr1556 = getelementptr inbounds double, ptr %list_value_base1555, i64 %30
  %list_value1561 = load double, ptr %list_value_ptr1556, align 8
  %print_inline_number_call1563 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value1561)
  %print_list_next1565 = add nuw i32 %storemerge51575247, 1
  %print_list_keep_going1546 = icmp ult i32 %print_list_next1565, %list_len1540
  br i1 %print_list_keep_going1546, label %print_list_body1543, label %print_list_after1544, !llvm.loop !4

print_list_after1544:                             ; preds = %print_list_body1543, %print_list_value1550.peel, %num_guard_ok
  %puts5158 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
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
  %pop_idx_shift_keep_going17105248 = icmp ugt i32 %pop_idx_next_len1704, 2
  br i1 %pop_idx_shift_keep_going17105248, label %pop_idx_shift_body1707, label %pop_idx_shift_after1708

pop_idx_shift_body1707:                           ; preds = %print_list_after1544, %pop_idx_shift_body1707
  %storemerge51615249 = phi i32 [ %pop_idx_shift_src1712, %pop_idx_shift_body1707 ], [ 2, %print_list_after1544 ]
  %pop_idx_shift_src1712 = add nuw i32 %storemerge51615249, 1
  %list_value_base1716 = load ptr, ptr %list_value_base_slot1695, align 8
  %31 = sext i32 %pop_idx_shift_src1712 to i64
  %list_value_ptr1717 = getelementptr inbounds double, ptr %list_value_base1716, i64 %31
  %list_tag_base1720 = load ptr, ptr %list_tag_base_slot1699, align 8
  %list_tag_ptr1721 = getelementptr inbounds i32, ptr %list_tag_base1720, i64 %31
  %list_value1722 = load double, ptr %list_value_ptr1717, align 8
  %list_tag1723 = load i32, ptr %list_tag_ptr1721, align 4
  %32 = sext i32 %storemerge51615249 to i64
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
  %putchar5168 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base1945 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1946 = getelementptr inbounds i32, ptr %list_length_ptr_base1945, i64 %26
  %list_len1947 = load i32, ptr %list_length_ptr1946, align 4
  %print_list_keep_going19535250.not = icmp eq i32 %list_len1947, 0
  br i1 %print_list_keep_going19535250.not, label %print_list_after1951, label %print_list_value1957.peel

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
  %storemerge51695251 = phi i32 [ %print_list_next1972, %print_list_body1950 ], [ 1, %print_list_value1957.peel ]
  %print_list_comma_call1958 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base1960 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1961 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1960, i64 %26
  %list_value_base1962 = load ptr, ptr %list_value_base_slot1961, align 8
  %33 = sext i32 %storemerge51695251 to i64
  %list_value_ptr1963 = getelementptr inbounds double, ptr %list_value_base1962, i64 %33
  %list_value1968 = load double, ptr %list_value_ptr1963, align 8
  %print_inline_number_call1970 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value1968)
  %print_list_next1972 = add nuw i32 %storemerge51695251, 1
  %print_list_keep_going1953 = icmp ult i32 %print_list_next1972, %list_len1947
  br i1 %print_list_keep_going1953, label %print_list_body1950, label %print_list_after1951, !llvm.loop !5

print_list_after1951:                             ; preds = %print_list_body1950, %print_list_value1957.peel, %num_guard_ok1745
  %puts5170 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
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
  %list_extend_keep_going23275252.not = icmp eq i32 %list_len2321, 0
  br i1 %list_extend_keep_going23275252.not, label %list_extend_after2325, label %list_extend_body2324.lr.ph

list_extend_body2324.lr.ph:                       ; preds = %list_grow_after2277
  %41 = sext i32 %list_id2063 to i64
  br label %list_extend_body2324

list_extend_body2324:                             ; preds = %list_extend_body2324.lr.ph, %list_grow_after2350
  %storemerge51735253 = phi i32 [ 0, %list_extend_body2324.lr.ph ], [ %list_extend_next2376, %list_grow_after2350 ]
  %list_value_base_slot_base2330 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2331 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2330, i64 %35
  %list_value_base2332 = load ptr, ptr %list_value_base_slot2331, align 8
  %42 = sext i32 %storemerge51735253 to i64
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
  %remove_scan_keep_going5256.not = icmp eq i32 %list_len2421, 0
  br i1 %remove_scan_keep_going5256.not, label %remove_scan_after, label %remove_scan_body.lr.ph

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
  %list_extend_next2376 = add nuw i32 %storemerge51735253, 1
  %list_extend_keep_going2327 = icmp ult i32 %list_extend_next2376, %list_len2321
  br i1 %list_extend_keep_going2327, label %list_extend_body2324, label %list_extend_after2325

remove_scan_body:                                 ; preds = %remove_scan_body.lr.ph, %remove_scan_body
  %remove_scan_next52545258 = phi i32 [ 0, %remove_scan_body.lr.ph ], [ %remove_scan_next, %remove_scan_body ]
  %remove_new_pos52555257 = phi i32 [ -1, %remove_scan_body.lr.ph ], [ %remove_new_pos, %remove_scan_body ]
  %45 = sext i32 %remove_scan_next52545258 to i64
  %list_value_ptr2427 = getelementptr inbounds double, ptr %list_value_base2426, i64 %45
  %list_tag_ptr2431 = getelementptr inbounds i32, ptr %list_tag_base2430, i64 %45
  %list_value2432 = load double, ptr %list_value_ptr2427, align 8
  %list_tag2433 = load i32, ptr %list_tag_ptr2431, align 4
  %value_tag_eq = icmp eq i32 %list_tag2433, 0
  %value_eq = fcmp oeq double %list_value2432, 2.000000e+00
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %remove_not_yet_found = icmp eq i32 %remove_new_pos52555257, -1
  %remove_should_store = and i1 %remove_not_yet_found, %runtime_eq
  %remove_new_pos = select i1 %remove_should_store, i32 %remove_scan_next52545258, i32 %remove_new_pos52555257
  %remove_scan_next = add nuw i32 %remove_scan_next52545258, 1
  %remove_scan_keep_going = icmp ult i32 %remove_scan_next, %list_len2421
  br i1 %remove_scan_keep_going, label %remove_scan_body, label %remove_scan_after

remove_scan_after:                                ; preds = %remove_scan_body, %list_extend_after2325
  %remove_new_pos5255.lcssa = phi i32 [ -1, %list_extend_after2325 ], [ %remove_new_pos, %remove_scan_body ]
  %remove_not_found_final = icmp eq i32 %remove_new_pos5255.lcssa, -1
  br i1 %remove_not_found_final, label %remove_not_found, label %remove_shift

remove_not_found:                                 ; preds = %remove_scan_after
  tail call void @exit(i32 1) #3
  unreachable

remove_shift:                                     ; preds = %remove_scan_after
  %remove_next_len = add i32 %list_len2421, -1
  %storemerge51745260 = add i32 %remove_new_pos5255.lcssa, 1
  %remove_shift_keep_going5261 = icmp ult i32 %storemerge51745260, %remove_next_len
  br i1 %remove_shift_keep_going5261, label %remove_shift_body.lr.ph, label %remove_shift_after

remove_shift_body.lr.ph:                          ; preds = %remove_shift
  %list_value_base_slot_base2438 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2439 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2438, i64 %43
  %list_tag_base_slot_base2442 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2443 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2442, i64 %43
  br label %remove_shift_body

remove_shift_body:                                ; preds = %remove_shift_body.lr.ph, %remove_shift_body
  %storemerge51745263 = phi i32 [ %storemerge51745260, %remove_shift_body.lr.ph ], [ %storemerge5174, %remove_shift_body ]
  %storemerge5174.in5262 = phi i32 [ %remove_new_pos5255.lcssa, %remove_shift_body.lr.ph ], [ %storemerge51745263, %remove_shift_body ]
  %list_value_base2440 = load ptr, ptr %list_value_base_slot2439, align 8
  %46 = sext i32 %storemerge51745263 to i64
  %list_value_ptr2441 = getelementptr inbounds double, ptr %list_value_base2440, i64 %46
  %list_tag_base2444 = load ptr, ptr %list_tag_base_slot2443, align 8
  %list_tag_ptr2445 = getelementptr inbounds i32, ptr %list_tag_base2444, i64 %46
  %list_value2446 = load double, ptr %list_value_ptr2441, align 8
  %list_tag2447 = load i32, ptr %list_tag_ptr2445, align 4
  %47 = sext i32 %storemerge5174.in5262 to i64
  %list_value_ptr2452 = getelementptr inbounds double, ptr %list_value_base2440, i64 %47
  %list_tag_ptr2456 = getelementptr inbounds i32, ptr %list_tag_base2444, i64 %47
  store double %list_value2446, ptr %list_value_ptr2452, align 8
  store i32 %list_tag2447, ptr %list_tag_ptr2456, align 4
  %storemerge5174 = add nuw i32 %storemerge51745263, 1
  %remove_shift_keep_going = icmp ult i32 %storemerge5174, %remove_next_len
  br i1 %remove_shift_keep_going, label %remove_shift_body, label %remove_shift_after

remove_shift_after:                               ; preds = %remove_shift_body, %remove_shift
  store i32 %remove_next_len, ptr %list_length_ptr2420, align 4
  %putchar5181 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base2507 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2508 = getelementptr inbounds i32, ptr %list_length_ptr_base2507, i64 %43
  %list_len2509 = load i32, ptr %list_length_ptr2508, align 4
  %print_list_keep_going25155264.not = icmp eq i32 %list_len2509, 0
  br i1 %print_list_keep_going25155264.not, label %print_list_after2513, label %print_list_value2519.peel

print_list_value2519.peel:                        ; preds = %remove_shift_after
  %list_value_base_slot_base2522.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2523.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2522.peel, i64 %43
  %list_value_base2524.peel = load ptr, ptr %list_value_base_slot2523.peel, align 8
  %list_value2530.peel = load double, ptr %list_value_base2524.peel, align 8
  %print_inline_number_call2532.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value2530.peel)
  %print_list_keep_going2515.peel.not = icmp eq i32 %list_len2509, 1
  br i1 %print_list_keep_going2515.peel.not, label %print_list_after2513, label %print_list_body2512

print_list_body2512:                              ; preds = %print_list_value2519.peel, %print_list_body2512
  %storemerge51825265 = phi i32 [ %print_list_next2534, %print_list_body2512 ], [ 1, %print_list_value2519.peel ]
  %print_list_comma_call2520 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base2522 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2523 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2522, i64 %43
  %list_value_base2524 = load ptr, ptr %list_value_base_slot2523, align 8
  %48 = sext i32 %storemerge51825265 to i64
  %list_value_ptr2525 = getelementptr inbounds double, ptr %list_value_base2524, i64 %48
  %list_value2530 = load double, ptr %list_value_ptr2525, align 8
  %print_inline_number_call2532 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value2530)
  %print_list_next2534 = add nuw i32 %storemerge51825265, 1
  %print_list_keep_going2515 = icmp ult i32 %print_list_next2534, %list_len2509
  br i1 %print_list_keep_going2515, label %print_list_body2512, label %print_list_after2513, !llvm.loop !6

print_list_after2513:                             ; preds = %print_list_body2512, %print_list_value2519.peel, %remove_shift_after
  %puts5183 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_length_ptr_base2658 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2659 = getelementptr inbounds i32, ptr %list_length_ptr_base2658, i64 %43
  %list_len2660 = load i32, ptr %list_length_ptr2659, align 4
  %remove_scan_keep_going26675268.not = icmp eq i32 %list_len2660, 0
  br i1 %remove_scan_keep_going26675268.not, label %remove_scan_after2665, label %remove_scan_body2664.lr.ph

remove_scan_body2664.lr.ph:                       ; preds = %print_list_after2513
  %list_value_base_slot_base2670 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2671 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2670, i64 %43
  %list_value_base2672 = load ptr, ptr %list_value_base_slot2671, align 8
  %list_tag_base_slot_base2674 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2675 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2674, i64 %43
  %list_tag_base2676 = load ptr, ptr %list_tag_base_slot2675, align 8
  br label %remove_scan_body2664

remove_scan_body2664:                             ; preds = %remove_scan_body2664.lr.ph, %remove_scan_body2664
  %remove_scan_next268852665270 = phi i32 [ 0, %remove_scan_body2664.lr.ph ], [ %remove_scan_next2688, %remove_scan_body2664 ]
  %remove_new_pos268652675269 = phi i32 [ -1, %remove_scan_body2664.lr.ph ], [ %remove_new_pos2686, %remove_scan_body2664 ]
  %49 = sext i32 %remove_scan_next268852665270 to i64
  %list_value_ptr2673 = getelementptr inbounds double, ptr %list_value_base2672, i64 %49
  %list_tag_ptr2677 = getelementptr inbounds i32, ptr %list_tag_base2676, i64 %49
  %list_value2678 = load double, ptr %list_value_ptr2673, align 8
  %list_tag2679 = load i32, ptr %list_tag_ptr2677, align 4
  %value_tag_eq2680 = icmp eq i32 %list_tag2679, 0
  %value_eq2681 = fcmp oeq double %list_value2678, 4.000000e+00
  %runtime_eq2682 = and i1 %value_eq2681, %value_tag_eq2680
  %remove_not_yet_found2684 = icmp eq i32 %remove_new_pos268652675269, -1
  %remove_should_store2685 = and i1 %remove_not_yet_found2684, %runtime_eq2682
  %remove_new_pos2686 = select i1 %remove_should_store2685, i32 %remove_scan_next268852665270, i32 %remove_new_pos268652675269
  %remove_scan_next2688 = add nuw i32 %remove_scan_next268852665270, 1
  %remove_scan_keep_going2667 = icmp ult i32 %remove_scan_next2688, %list_len2660
  br i1 %remove_scan_keep_going2667, label %remove_scan_body2664, label %remove_scan_after2665

remove_scan_after2665:                            ; preds = %remove_scan_body2664, %print_list_after2513
  %remove_new_pos26865267.lcssa = phi i32 [ -1, %print_list_after2513 ], [ %remove_new_pos2686, %remove_scan_body2664 ]
  %remove_not_found_final2690 = icmp eq i32 %remove_new_pos26865267.lcssa, -1
  br i1 %remove_not_found_final2690, label %remove_not_found2691, label %remove_shift2692

remove_not_found2691:                             ; preds = %remove_scan_after2665
  tail call void @exit(i32 1) #3
  unreachable

remove_shift2692:                                 ; preds = %remove_scan_after2665
  %remove_next_len2696 = add i32 %list_len2660, -1
  %storemerge51865273 = add i32 %remove_new_pos26865267.lcssa, 1
  %remove_shift_keep_going27025274 = icmp ult i32 %storemerge51865273, %remove_next_len2696
  br i1 %remove_shift_keep_going27025274, label %remove_shift_body2699.lr.ph, label %remove_shift_after2700

remove_shift_body2699.lr.ph:                      ; preds = %remove_shift2692
  %list_value_base_slot_base2705 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2706 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2705, i64 %43
  %list_tag_base_slot_base2709 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2710 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2709, i64 %43
  br label %remove_shift_body2699

remove_shift_body2699:                            ; preds = %remove_shift_body2699.lr.ph, %remove_shift_body2699
  %storemerge51865276 = phi i32 [ %storemerge51865273, %remove_shift_body2699.lr.ph ], [ %storemerge5186, %remove_shift_body2699 ]
  %storemerge5186.in5275 = phi i32 [ %remove_new_pos26865267.lcssa, %remove_shift_body2699.lr.ph ], [ %storemerge51865276, %remove_shift_body2699 ]
  %list_value_base2707 = load ptr, ptr %list_value_base_slot2706, align 8
  %50 = sext i32 %storemerge51865276 to i64
  %list_value_ptr2708 = getelementptr inbounds double, ptr %list_value_base2707, i64 %50
  %list_tag_base2711 = load ptr, ptr %list_tag_base_slot2710, align 8
  %list_tag_ptr2712 = getelementptr inbounds i32, ptr %list_tag_base2711, i64 %50
  %list_value2713 = load double, ptr %list_value_ptr2708, align 8
  %list_tag2714 = load i32, ptr %list_tag_ptr2712, align 4
  %51 = sext i32 %storemerge5186.in5275 to i64
  %list_value_ptr2720 = getelementptr inbounds double, ptr %list_value_base2707, i64 %51
  %list_tag_ptr2724 = getelementptr inbounds i32, ptr %list_tag_base2711, i64 %51
  store double %list_value2713, ptr %list_value_ptr2720, align 8
  store i32 %list_tag2714, ptr %list_tag_ptr2724, align 4
  %storemerge5186 = add nuw i32 %storemerge51865276, 1
  %remove_shift_keep_going2702 = icmp ult i32 %storemerge5186, %remove_next_len2696
  br i1 %remove_shift_keep_going2702, label %remove_shift_body2699, label %remove_shift_after2700

remove_shift_after2700:                           ; preds = %remove_shift_body2699, %remove_shift2692
  store i32 %remove_next_len2696, ptr %list_length_ptr2659, align 4
  %putchar5193 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base2777 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2778 = getelementptr inbounds i32, ptr %list_length_ptr_base2777, i64 %43
  %list_len2779 = load i32, ptr %list_length_ptr2778, align 4
  %print_list_keep_going27855277.not = icmp eq i32 %list_len2779, 0
  br i1 %print_list_keep_going27855277.not, label %print_list_after2783, label %print_list_value2789.peel

print_list_value2789.peel:                        ; preds = %remove_shift_after2700
  %list_value_base_slot_base2792.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2793.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2792.peel, i64 %43
  %list_value_base2794.peel = load ptr, ptr %list_value_base_slot2793.peel, align 8
  %list_value2800.peel = load double, ptr %list_value_base2794.peel, align 8
  %print_inline_number_call2802.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value2800.peel)
  %print_list_keep_going2785.peel.not = icmp eq i32 %list_len2779, 1
  br i1 %print_list_keep_going2785.peel.not, label %print_list_after2783, label %print_list_body2782

print_list_body2782:                              ; preds = %print_list_value2789.peel, %print_list_body2782
  %storemerge51945278 = phi i32 [ %print_list_next2804, %print_list_body2782 ], [ 1, %print_list_value2789.peel ]
  %print_list_comma_call2790 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base2792 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2793 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2792, i64 %43
  %list_value_base2794 = load ptr, ptr %list_value_base_slot2793, align 8
  %52 = sext i32 %storemerge51945278 to i64
  %list_value_ptr2795 = getelementptr inbounds double, ptr %list_value_base2794, i64 %52
  %list_value2800 = load double, ptr %list_value_ptr2795, align 8
  %print_inline_number_call2802 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value2800)
  %print_list_next2804 = add nuw i32 %storemerge51945278, 1
  %print_list_keep_going2785 = icmp ult i32 %print_list_next2804, %list_len2779
  br i1 %print_list_keep_going2785, label %print_list_body2782, label %print_list_after2783, !llvm.loop !7

print_list_after2783:                             ; preds = %print_list_body2782, %print_list_value2789.peel, %remove_shift_after2700
  %puts5195 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_id2895 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2896 = add i32 %list_id2895, 1
  store i32 %next_list_id2896, ptr @pyib_next_list_id, align 4
  %list_table_capacity2897 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2898.not = icmp ult i32 %list_id2895, %list_table_capacity2897
  br i1 %list_table_needs_growth2898.not, label %list_table_grow_after2900, label %list_table_grow2899

list_table_grow2899:                              ; preds = %print_list_after2783
  %list_table_is_empty2901 = icmp eq i32 %list_table_capacity2897, 0
  %list_table_doubled2902 = shl i32 %list_table_capacity2897, 1
  %list_table_new_capacity2903 = select i1 %list_table_is_empty2901, i32 256, i32 %list_table_doubled2902
  %list_table_ptr_bytes2904 = shl i32 %list_table_new_capacity2903, 3
  %list_table_i32_bytes2905 = shl i32 %list_table_new_capacity2903, 2
  %list_table_old2906 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2907 = tail call ptr @realloc(ptr %list_table_old2906, i32 %list_table_ptr_bytes2904)
  store ptr %list_table_new2907, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2908 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2909 = tail call ptr @realloc(ptr %list_table_old2908, i32 %list_table_ptr_bytes2904)
  store ptr %list_table_new2909, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2910 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2911 = tail call ptr @realloc(ptr %list_table_old2910, i32 %list_table_i32_bytes2905)
  store ptr %list_table_new2911, ptr @pyib_list_lengths, align 8
  %list_table_old2912 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2913 = tail call ptr @realloc(ptr %list_table_old2912, i32 %list_table_i32_bytes2905)
  store ptr %list_table_new2913, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2903, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2900

list_table_grow_after2900:                        ; preds = %list_table_grow2899, %print_list_after2783
  %list_length_ptr_base2914 = load ptr, ptr @pyib_list_lengths, align 8
  %53 = sext i32 %list_id2895 to i64
  %list_length_ptr2915 = getelementptr inbounds i32, ptr %list_length_ptr_base2914, i64 %53
  store i32 0, ptr %list_length_ptr2915, align 4
  %list_capacity_ptr_base2916 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2917 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2916, i64 %53
  store i32 8, ptr %list_capacity_ptr2917, align 4
  %list_values_alloc2918 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2919 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2920 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2921 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2920, i64 %53
  %list_tag_base_slot_base2922 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2923 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2922, i64 %53
  store ptr %list_values_alloc2918, ptr %list_value_base_slot2921, align 8
  store ptr %list_tags_alloc2919, ptr %list_tag_base_slot2923, align 8
  %list_id2929 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2930 = add i32 %list_id2929, 1
  store i32 %next_list_id2930, ptr @pyib_next_list_id, align 4
  %list_table_capacity2931 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2932.not = icmp ult i32 %list_id2929, %list_table_capacity2931
  br i1 %list_table_needs_growth2932.not, label %list_table_grow_after2934, label %list_table_grow2933

list_table_grow2933:                              ; preds = %list_table_grow_after2900
  %list_table_is_empty2935 = icmp eq i32 %list_table_capacity2931, 0
  %list_table_doubled2936 = shl i32 %list_table_capacity2931, 1
  %list_table_new_capacity2937 = select i1 %list_table_is_empty2935, i32 256, i32 %list_table_doubled2936
  %list_table_ptr_bytes2938 = shl i32 %list_table_new_capacity2937, 3
  %list_table_i32_bytes2939 = shl i32 %list_table_new_capacity2937, 2
  %list_table_new2941 = tail call ptr @realloc(ptr %list_value_base_slot_base2920, i32 %list_table_ptr_bytes2938)
  store ptr %list_table_new2941, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2942 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2943 = tail call ptr @realloc(ptr %list_table_old2942, i32 %list_table_ptr_bytes2938)
  store ptr %list_table_new2943, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2944 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2945 = tail call ptr @realloc(ptr %list_table_old2944, i32 %list_table_i32_bytes2939)
  store ptr %list_table_new2945, ptr @pyib_list_lengths, align 8
  %list_table_old2946 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2947 = tail call ptr @realloc(ptr %list_table_old2946, i32 %list_table_i32_bytes2939)
  store ptr %list_table_new2947, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2937, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2934

list_table_grow_after2934:                        ; preds = %list_table_grow2933, %list_table_grow_after2900
  %list_length_ptr_base2948 = load ptr, ptr @pyib_list_lengths, align 8
  %54 = sext i32 %list_id2929 to i64
  %list_length_ptr2949 = getelementptr inbounds i32, ptr %list_length_ptr_base2948, i64 %54
  store i32 0, ptr %list_length_ptr2949, align 4
  %list_capacity_ptr_base2950 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2951 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2950, i64 %54
  store i32 8, ptr %list_capacity_ptr2951, align 4
  %list_values_alloc2952 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2953 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2954 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2955 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2954, i64 %54
  %list_tag_base_slot_base2956 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2957 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2956, i64 %54
  store ptr %list_values_alloc2952, ptr %list_value_base_slot2955, align 8
  store ptr %list_tags_alloc2953, ptr %list_tag_base_slot2957, align 8
  %list_length_ptr_base2960 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2961 = getelementptr inbounds i32, ptr %list_length_ptr_base2960, i64 %54
  %list_len2962 = load i32, ptr %list_length_ptr2961, align 4
  %list_capacity_ptr_base2964 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2965 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2964, i64 %54
  %list_capacity2966 = load i32, ptr %list_capacity_ptr2965, align 4
  %list_needs_growth2967.not = icmp ult i32 %list_len2962, %list_capacity2966
  br i1 %list_needs_growth2967.not, label %list_grow_after2969, label %list_grow2968

list_grow2968:                                    ; preds = %list_table_grow_after2934
  %list_capacity_doubled2970 = shl i32 %list_capacity2966, 1
  %list_required_capacity2971 = add i32 %list_len2962, 1
  %list_new_capacity2973 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2970, i32 %list_required_capacity2971)
  %list_value_bytes2974 = shl i32 %list_new_capacity2973, 3
  %list_tag_bytes2975 = shl i32 %list_new_capacity2973, 2
  %old_list_values2980 = load ptr, ptr %list_value_base_slot2955, align 8
  %new_list_values2982 = tail call ptr @realloc(ptr %old_list_values2980, i32 %list_value_bytes2974)
  %new_list_tags2983 = tail call ptr @realloc(ptr %list_tags_alloc2953, i32 %list_tag_bytes2975)
  store ptr %new_list_values2982, ptr %list_value_base_slot2955, align 8
  store ptr %new_list_tags2983, ptr %list_tag_base_slot2957, align 8
  store i32 %list_new_capacity2973, ptr %list_capacity_ptr2965, align 4
  br label %list_grow_after2969

list_grow_after2969:                              ; preds = %list_grow2968, %list_table_grow_after2934
  %list_value_base_slot_base2985 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2986 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2985, i64 %54
  %list_value_base2987 = load ptr, ptr %list_value_base_slot2986, align 8
  %55 = sext i32 %list_len2962 to i64
  %list_value_ptr2988 = getelementptr inbounds double, ptr %list_value_base2987, i64 %55
  %list_tag_base_slot_base2989 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2990 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2989, i64 %54
  %list_tag_base2991 = load ptr, ptr %list_tag_base_slot2990, align 8
  %list_tag_ptr2992 = getelementptr inbounds i32, ptr %list_tag_base2991, i64 %55
  store double 1.000000e+00, ptr %list_value_ptr2988, align 8
  store i32 0, ptr %list_tag_ptr2992, align 4
  %list_len_inc2993 = add i32 %list_len2962, 1
  store i32 %list_len_inc2993, ptr %list_length_ptr2961, align 4
  %list_length_ptr_base2995 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2996 = getelementptr inbounds i32, ptr %list_length_ptr_base2995, i64 %54
  %list_len2997 = load i32, ptr %list_length_ptr2996, align 4
  %list_capacity_ptr_base2999 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3000 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2999, i64 %54
  %list_capacity3001 = load i32, ptr %list_capacity_ptr3000, align 4
  %list_needs_growth3002.not = icmp ult i32 %list_len2997, %list_capacity3001
  br i1 %list_needs_growth3002.not, label %list_grow_after3004, label %list_grow3003

list_grow3003:                                    ; preds = %list_grow_after2969
  %list_capacity_doubled3005 = shl i32 %list_capacity3001, 1
  %list_required_capacity3006 = add i32 %list_len2997, 1
  %list_new_capacity3008 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3005, i32 %list_required_capacity3006)
  %list_value_bytes3009 = shl i32 %list_new_capacity3008, 3
  %list_tag_bytes3010 = shl i32 %list_new_capacity3008, 2
  %old_list_values3015 = load ptr, ptr %list_value_base_slot2986, align 8
  %old_list_tags3016 = load ptr, ptr %list_tag_base_slot2990, align 8
  %new_list_values3017 = tail call ptr @realloc(ptr %old_list_values3015, i32 %list_value_bytes3009)
  %new_list_tags3018 = tail call ptr @realloc(ptr %old_list_tags3016, i32 %list_tag_bytes3010)
  store ptr %new_list_values3017, ptr %list_value_base_slot2986, align 8
  store ptr %new_list_tags3018, ptr %list_tag_base_slot2990, align 8
  store i32 %list_new_capacity3008, ptr %list_capacity_ptr3000, align 4
  br label %list_grow_after3004

list_grow_after3004:                              ; preds = %list_grow3003, %list_grow_after2969
  %list_value_base_slot_base3020 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3021 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3020, i64 %54
  %list_value_base3022 = load ptr, ptr %list_value_base_slot3021, align 8
  %56 = sext i32 %list_len2997 to i64
  %list_value_ptr3023 = getelementptr inbounds double, ptr %list_value_base3022, i64 %56
  %list_tag_base_slot_base3024 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3025 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3024, i64 %54
  %list_tag_base3026 = load ptr, ptr %list_tag_base_slot3025, align 8
  %list_tag_ptr3027 = getelementptr inbounds i32, ptr %list_tag_base3026, i64 %56
  store double 2.000000e+00, ptr %list_value_ptr3023, align 8
  store i32 0, ptr %list_tag_ptr3027, align 4
  %list_len_inc3028 = add i32 %list_len2997, 1
  store i32 %list_len_inc3028, ptr %list_length_ptr2996, align 4
  %list_length_ptr_base3030 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3031 = getelementptr inbounds i32, ptr %list_length_ptr_base3030, i64 %54
  %list_len3032 = load i32, ptr %list_length_ptr3031, align 4
  %list_capacity_ptr_base3034 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3035 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3034, i64 %54
  %list_capacity3036 = load i32, ptr %list_capacity_ptr3035, align 4
  %list_needs_growth3037.not = icmp ult i32 %list_len3032, %list_capacity3036
  br i1 %list_needs_growth3037.not, label %list_grow_after3039, label %list_grow3038

list_grow3038:                                    ; preds = %list_grow_after3004
  %list_capacity_doubled3040 = shl i32 %list_capacity3036, 1
  %list_required_capacity3041 = add i32 %list_len3032, 1
  %list_new_capacity3043 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3040, i32 %list_required_capacity3041)
  %list_value_bytes3044 = shl i32 %list_new_capacity3043, 3
  %list_tag_bytes3045 = shl i32 %list_new_capacity3043, 2
  %old_list_values3050 = load ptr, ptr %list_value_base_slot3021, align 8
  %old_list_tags3051 = load ptr, ptr %list_tag_base_slot3025, align 8
  %new_list_values3052 = tail call ptr @realloc(ptr %old_list_values3050, i32 %list_value_bytes3044)
  %new_list_tags3053 = tail call ptr @realloc(ptr %old_list_tags3051, i32 %list_tag_bytes3045)
  store ptr %new_list_values3052, ptr %list_value_base_slot3021, align 8
  store ptr %new_list_tags3053, ptr %list_tag_base_slot3025, align 8
  store i32 %list_new_capacity3043, ptr %list_capacity_ptr3035, align 4
  br label %list_grow_after3039

list_grow_after3039:                              ; preds = %list_grow3038, %list_grow_after3004
  %list_value_base_slot_base3055 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3056 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3055, i64 %54
  %list_value_base3057 = load ptr, ptr %list_value_base_slot3056, align 8
  %57 = sext i32 %list_len3032 to i64
  %list_value_ptr3058 = getelementptr inbounds double, ptr %list_value_base3057, i64 %57
  %list_tag_base_slot_base3059 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3060 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3059, i64 %54
  %list_tag_base3061 = load ptr, ptr %list_tag_base_slot3060, align 8
  %list_tag_ptr3062 = getelementptr inbounds i32, ptr %list_tag_base3061, i64 %57
  store double 3.000000e+00, ptr %list_value_ptr3058, align 8
  store i32 0, ptr %list_tag_ptr3062, align 4
  %list_len_inc3063 = add i32 %list_len3032, 1
  store i32 %list_len_inc3063, ptr %list_length_ptr3031, align 4
  %list_length_ptr_base3081 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3082 = getelementptr inbounds i32, ptr %list_length_ptr_base3081, i64 %54
  %list_len3083 = load i32, ptr %list_length_ptr3082, align 4
  %list_extend_keep_going30895279.not = icmp eq i32 %list_len3083, 0
  br i1 %list_extend_keep_going30895279.not, label %list_extend_after3087, label %list_extend_body3086.lr.ph

list_extend_body3086.lr.ph:                       ; preds = %list_grow_after3039
  %58 = sext i32 %list_id2895 to i64
  br label %list_extend_body3086

list_extend_body3086:                             ; preds = %list_extend_body3086.lr.ph, %list_grow_after3112
  %storemerge51985280 = phi i32 [ 0, %list_extend_body3086.lr.ph ], [ %list_extend_next3138, %list_grow_after3112 ]
  %list_value_base_slot_base3092 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3093 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3092, i64 %54
  %list_value_base3094 = load ptr, ptr %list_value_base_slot3093, align 8
  %59 = sext i32 %storemerge51985280 to i64
  %list_value_ptr3095 = getelementptr inbounds double, ptr %list_value_base3094, i64 %59
  %list_tag_base_slot_base3096 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3097 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3096, i64 %54
  %list_tag_base3098 = load ptr, ptr %list_tag_base_slot3097, align 8
  %list_tag_ptr3099 = getelementptr inbounds i32, ptr %list_tag_base3098, i64 %59
  %list_value3100 = load double, ptr %list_value_ptr3095, align 8
  %list_tag3101 = load i32, ptr %list_tag_ptr3099, align 4
  %list_length_ptr_base3103 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3104 = getelementptr inbounds i32, ptr %list_length_ptr_base3103, i64 %58
  %list_len3105 = load i32, ptr %list_length_ptr3104, align 4
  %list_capacity_ptr_base3107 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3108 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3107, i64 %58
  %list_capacity3109 = load i32, ptr %list_capacity_ptr3108, align 4
  %list_needs_growth3110.not = icmp ult i32 %list_len3105, %list_capacity3109
  br i1 %list_needs_growth3110.not, label %list_grow_after3112, label %list_grow3111

list_extend_after3087:                            ; preds = %list_grow_after3112, %list_grow_after3039
  %list_length_ptr_base3171 = load ptr, ptr @pyib_list_lengths, align 8
  %60 = sext i32 %list_id2895 to i64
  %list_length_ptr3172 = getelementptr inbounds i32, ptr %list_length_ptr_base3171, i64 %60
  store i32 0, ptr %list_length_ptr3172, align 4
  %putchar5205 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base3223 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3224 = getelementptr inbounds i32, ptr %list_length_ptr_base3223, i64 %60
  %list_len3225 = load i32, ptr %list_length_ptr3224, align 4
  %print_list_keep_going32315281.not = icmp eq i32 %list_len3225, 0
  br i1 %print_list_keep_going32315281.not, label %print_list_after3229, label %print_list_value3235.peel

print_list_value3235.peel:                        ; preds = %list_extend_after3087
  %list_value_base_slot_base3238.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3239.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3238.peel, i64 %60
  %list_value_base3240.peel = load ptr, ptr %list_value_base_slot3239.peel, align 8
  %list_value3246.peel = load double, ptr %list_value_base3240.peel, align 8
  %print_inline_number_call3248.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value3246.peel)
  %print_list_keep_going3231.peel.not = icmp eq i32 %list_len3225, 1
  br i1 %print_list_keep_going3231.peel.not, label %print_list_after3229, label %print_list_body3228

list_grow3111:                                    ; preds = %list_extend_body3086
  %list_capacity_doubled3113 = shl i32 %list_capacity3109, 1
  %list_required_capacity3114 = add i32 %list_len3105, 1
  %list_new_capacity3116 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3113, i32 %list_required_capacity3114)
  %list_value_bytes3117 = shl i32 %list_new_capacity3116, 3
  %list_tag_bytes3118 = shl i32 %list_new_capacity3116, 2
  %list_value_base_slot3120 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3092, i64 %58
  %list_tag_base_slot3122 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3096, i64 %58
  %old_list_values3123 = load ptr, ptr %list_value_base_slot3120, align 8
  %old_list_tags3124 = load ptr, ptr %list_tag_base_slot3122, align 8
  %new_list_values3125 = tail call ptr @realloc(ptr %old_list_values3123, i32 %list_value_bytes3117)
  %new_list_tags3126 = tail call ptr @realloc(ptr %old_list_tags3124, i32 %list_tag_bytes3118)
  store ptr %new_list_values3125, ptr %list_value_base_slot3120, align 8
  store ptr %new_list_tags3126, ptr %list_tag_base_slot3122, align 8
  store i32 %list_new_capacity3116, ptr %list_capacity_ptr3108, align 4
  br label %list_grow_after3112

list_grow_after3112:                              ; preds = %list_grow3111, %list_extend_body3086
  %list_value_base_slot_base3128 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3129 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3128, i64 %58
  %list_value_base3130 = load ptr, ptr %list_value_base_slot3129, align 8
  %61 = sext i32 %list_len3105 to i64
  %list_value_ptr3131 = getelementptr inbounds double, ptr %list_value_base3130, i64 %61
  %list_tag_base_slot_base3132 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3133 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3132, i64 %58
  %list_tag_base3134 = load ptr, ptr %list_tag_base_slot3133, align 8
  %list_tag_ptr3135 = getelementptr inbounds i32, ptr %list_tag_base3134, i64 %61
  store double %list_value3100, ptr %list_value_ptr3131, align 8
  store i32 %list_tag3101, ptr %list_tag_ptr3135, align 4
  %list_len_inc3136 = add i32 %list_len3105, 1
  store i32 %list_len_inc3136, ptr %list_length_ptr3104, align 4
  %list_extend_next3138 = add nuw i32 %storemerge51985280, 1
  %list_extend_keep_going3089 = icmp ult i32 %list_extend_next3138, %list_len3083
  br i1 %list_extend_keep_going3089, label %list_extend_body3086, label %list_extend_after3087

print_list_body3228:                              ; preds = %print_list_value3235.peel, %print_list_body3228
  %storemerge52065282 = phi i32 [ %print_list_next3250, %print_list_body3228 ], [ 1, %print_list_value3235.peel ]
  %print_list_comma_call3236 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base3238 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3239 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3238, i64 %60
  %list_value_base3240 = load ptr, ptr %list_value_base_slot3239, align 8
  %62 = sext i32 %storemerge52065282 to i64
  %list_value_ptr3241 = getelementptr inbounds double, ptr %list_value_base3240, i64 %62
  %list_value3246 = load double, ptr %list_value_ptr3241, align 8
  %print_inline_number_call3248 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value3246)
  %print_list_next3250 = add nuw i32 %storemerge52065282, 1
  %print_list_keep_going3231 = icmp ult i32 %print_list_next3250, %list_len3225
  br i1 %print_list_keep_going3231, label %print_list_body3228, label %print_list_after3229, !llvm.loop !8

print_list_after3229:                             ; preds = %print_list_body3228, %print_list_value3235.peel, %list_extend_after3087
  %puts5207 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_length_ptr_base3354 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3355 = getelementptr inbounds i32, ptr %list_length_ptr_base3354, i64 %60
  %list_len3356 = load i32, ptr %list_length_ptr3355, align 4
  %len_f643357 = uitofp i32 %list_len3356 to double
  %print_number_call3503 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.196, double %len_f643357)
  %list_id3534 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3535 = add i32 %list_id3534, 1
  store i32 %next_list_id3535, ptr @pyib_next_list_id, align 4
  %list_table_capacity3536 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3537.not = icmp ult i32 %list_id3534, %list_table_capacity3536
  br i1 %list_table_needs_growth3537.not, label %list_table_grow_after3539, label %list_table_grow3538

list_table_grow3538:                              ; preds = %print_list_after3229
  %list_table_is_empty3540 = icmp eq i32 %list_table_capacity3536, 0
  %list_table_doubled3541 = shl i32 %list_table_capacity3536, 1
  %list_table_new_capacity3542 = select i1 %list_table_is_empty3540, i32 256, i32 %list_table_doubled3541
  %list_table_ptr_bytes3543 = shl i32 %list_table_new_capacity3542, 3
  %list_table_i32_bytes3544 = shl i32 %list_table_new_capacity3542, 2
  %list_table_old3545 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3546 = tail call ptr @realloc(ptr %list_table_old3545, i32 %list_table_ptr_bytes3543)
  store ptr %list_table_new3546, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3547 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3548 = tail call ptr @realloc(ptr %list_table_old3547, i32 %list_table_ptr_bytes3543)
  store ptr %list_table_new3548, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3549 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3550 = tail call ptr @realloc(ptr %list_table_old3549, i32 %list_table_i32_bytes3544)
  store ptr %list_table_new3550, ptr @pyib_list_lengths, align 8
  %list_table_old3551 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3552 = tail call ptr @realloc(ptr %list_table_old3551, i32 %list_table_i32_bytes3544)
  store ptr %list_table_new3552, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3542, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3539

list_table_grow_after3539:                        ; preds = %list_table_grow3538, %print_list_after3229
  %list_length_ptr_base3553 = load ptr, ptr @pyib_list_lengths, align 8
  %63 = sext i32 %list_id3534 to i64
  %list_length_ptr3554 = getelementptr inbounds i32, ptr %list_length_ptr_base3553, i64 %63
  store i32 0, ptr %list_length_ptr3554, align 4
  %list_capacity_ptr_base3555 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3556 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3555, i64 %63
  store i32 8, ptr %list_capacity_ptr3556, align 4
  %list_values_alloc3557 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3558 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3559 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3560 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3559, i64 %63
  %list_tag_base_slot_base3561 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3562 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3561, i64 %63
  store ptr %list_values_alloc3557, ptr %list_value_base_slot3560, align 8
  store ptr %list_tags_alloc3558, ptr %list_tag_base_slot3562, align 8
  %list_length_ptr_base3565 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3566 = getelementptr inbounds i32, ptr %list_length_ptr_base3565, i64 %63
  %list_len3567 = load i32, ptr %list_length_ptr3566, align 4
  %list_capacity_ptr_base3569 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3570 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3569, i64 %63
  %list_capacity3571 = load i32, ptr %list_capacity_ptr3570, align 4
  %list_needs_growth3572.not = icmp ult i32 %list_len3567, %list_capacity3571
  br i1 %list_needs_growth3572.not, label %list_grow_after3574, label %list_grow3573

list_grow3573:                                    ; preds = %list_table_grow_after3539
  %list_capacity_doubled3575 = shl i32 %list_capacity3571, 1
  %list_required_capacity3576 = add i32 %list_len3567, 1
  %list_new_capacity3578 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3575, i32 %list_required_capacity3576)
  %list_value_bytes3579 = shl i32 %list_new_capacity3578, 3
  %list_tag_bytes3580 = shl i32 %list_new_capacity3578, 2
  %old_list_values3585 = load ptr, ptr %list_value_base_slot3560, align 8
  %new_list_values3587 = tail call ptr @realloc(ptr %old_list_values3585, i32 %list_value_bytes3579)
  %new_list_tags3588 = tail call ptr @realloc(ptr %list_tags_alloc3558, i32 %list_tag_bytes3580)
  store ptr %new_list_values3587, ptr %list_value_base_slot3560, align 8
  store ptr %new_list_tags3588, ptr %list_tag_base_slot3562, align 8
  store i32 %list_new_capacity3578, ptr %list_capacity_ptr3570, align 4
  br label %list_grow_after3574

list_grow_after3574:                              ; preds = %list_grow3573, %list_table_grow_after3539
  %list_value_base_slot_base3590 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3591 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3590, i64 %63
  %list_value_base3592 = load ptr, ptr %list_value_base_slot3591, align 8
  %64 = sext i32 %list_len3567 to i64
  %list_value_ptr3593 = getelementptr inbounds double, ptr %list_value_base3592, i64 %64
  %list_tag_base_slot_base3594 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3595 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3594, i64 %63
  %list_tag_base3596 = load ptr, ptr %list_tag_base_slot3595, align 8
  %list_tag_ptr3597 = getelementptr inbounds i32, ptr %list_tag_base3596, i64 %64
  store double 1.000000e+00, ptr %list_value_ptr3593, align 8
  store i32 0, ptr %list_tag_ptr3597, align 4
  %list_len_inc3598 = add i32 %list_len3567, 1
  store i32 %list_len_inc3598, ptr %list_length_ptr3566, align 4
  %list_length_ptr_base3600 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3601 = getelementptr inbounds i32, ptr %list_length_ptr_base3600, i64 %63
  %list_len3602 = load i32, ptr %list_length_ptr3601, align 4
  %list_capacity_ptr_base3604 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3605 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3604, i64 %63
  %list_capacity3606 = load i32, ptr %list_capacity_ptr3605, align 4
  %list_needs_growth3607.not = icmp ult i32 %list_len3602, %list_capacity3606
  br i1 %list_needs_growth3607.not, label %list_grow_after3609, label %list_grow3608

list_grow3608:                                    ; preds = %list_grow_after3574
  %list_capacity_doubled3610 = shl i32 %list_capacity3606, 1
  %list_required_capacity3611 = add i32 %list_len3602, 1
  %list_new_capacity3613 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3610, i32 %list_required_capacity3611)
  %list_value_bytes3614 = shl i32 %list_new_capacity3613, 3
  %list_tag_bytes3615 = shl i32 %list_new_capacity3613, 2
  %old_list_values3620 = load ptr, ptr %list_value_base_slot3591, align 8
  %old_list_tags3621 = load ptr, ptr %list_tag_base_slot3595, align 8
  %new_list_values3622 = tail call ptr @realloc(ptr %old_list_values3620, i32 %list_value_bytes3614)
  %new_list_tags3623 = tail call ptr @realloc(ptr %old_list_tags3621, i32 %list_tag_bytes3615)
  store ptr %new_list_values3622, ptr %list_value_base_slot3591, align 8
  store ptr %new_list_tags3623, ptr %list_tag_base_slot3595, align 8
  store i32 %list_new_capacity3613, ptr %list_capacity_ptr3605, align 4
  br label %list_grow_after3609

list_grow_after3609:                              ; preds = %list_grow3608, %list_grow_after3574
  %list_value_base_slot_base3625 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3626 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3625, i64 %63
  %list_value_base3627 = load ptr, ptr %list_value_base_slot3626, align 8
  %65 = sext i32 %list_len3602 to i64
  %list_value_ptr3628 = getelementptr inbounds double, ptr %list_value_base3627, i64 %65
  %list_tag_base_slot_base3629 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3630 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3629, i64 %63
  %list_tag_base3631 = load ptr, ptr %list_tag_base_slot3630, align 8
  %list_tag_ptr3632 = getelementptr inbounds i32, ptr %list_tag_base3631, i64 %65
  store double 2.000000e+00, ptr %list_value_ptr3628, align 8
  store i32 0, ptr %list_tag_ptr3632, align 4
  %list_len_inc3633 = add i32 %list_len3602, 1
  store i32 %list_len_inc3633, ptr %list_length_ptr3601, align 4
  %list_id3660 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3661 = add i32 %list_id3660, 1
  store i32 %next_list_id3661, ptr @pyib_next_list_id, align 4
  %list_table_capacity3662 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3663.not = icmp ult i32 %list_id3660, %list_table_capacity3662
  br i1 %list_table_needs_growth3663.not, label %list_table_grow_after3665, label %list_table_grow3664

list_table_grow3664:                              ; preds = %list_grow_after3609
  %list_table_is_empty3666 = icmp eq i32 %list_table_capacity3662, 0
  %list_table_doubled3667 = shl i32 %list_table_capacity3662, 1
  %list_table_new_capacity3668 = select i1 %list_table_is_empty3666, i32 256, i32 %list_table_doubled3667
  %list_table_ptr_bytes3669 = shl i32 %list_table_new_capacity3668, 3
  %list_table_i32_bytes3670 = shl i32 %list_table_new_capacity3668, 2
  %list_table_new3672 = tail call ptr @realloc(ptr %list_value_base_slot_base3625, i32 %list_table_ptr_bytes3669)
  store ptr %list_table_new3672, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3673 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3674 = tail call ptr @realloc(ptr %list_table_old3673, i32 %list_table_ptr_bytes3669)
  store ptr %list_table_new3674, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3675 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3676 = tail call ptr @realloc(ptr %list_table_old3675, i32 %list_table_i32_bytes3670)
  store ptr %list_table_new3676, ptr @pyib_list_lengths, align 8
  %list_table_old3677 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3678 = tail call ptr @realloc(ptr %list_table_old3677, i32 %list_table_i32_bytes3670)
  store ptr %list_table_new3678, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3668, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3665

list_table_grow_after3665:                        ; preds = %list_table_grow3664, %list_grow_after3609
  %list_length_ptr_base3679 = load ptr, ptr @pyib_list_lengths, align 8
  %66 = sext i32 %list_id3660 to i64
  %list_length_ptr3680 = getelementptr inbounds i32, ptr %list_length_ptr_base3679, i64 %66
  store i32 0, ptr %list_length_ptr3680, align 4
  %list_capacity_ptr_base3681 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3682 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3681, i64 %66
  store i32 8, ptr %list_capacity_ptr3682, align 4
  %list_values_alloc3683 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3684 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3685 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3686 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3685, i64 %66
  %list_tag_base_slot_base3687 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3688 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3687, i64 %66
  store ptr %list_values_alloc3683, ptr %list_value_base_slot3686, align 8
  store ptr %list_tags_alloc3684, ptr %list_tag_base_slot3688, align 8
  %list_id3694 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3695 = add i32 %list_id3694, 1
  store i32 %next_list_id3695, ptr @pyib_next_list_id, align 4
  %list_table_capacity3696 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3697.not = icmp ult i32 %list_id3694, %list_table_capacity3696
  br i1 %list_table_needs_growth3697.not, label %list_table_grow_after3699, label %list_table_grow3698

list_table_grow3698:                              ; preds = %list_table_grow_after3665
  %list_table_is_empty3700 = icmp eq i32 %list_table_capacity3696, 0
  %list_table_doubled3701 = shl i32 %list_table_capacity3696, 1
  %list_table_new_capacity3702 = select i1 %list_table_is_empty3700, i32 256, i32 %list_table_doubled3701
  %list_table_ptr_bytes3703 = shl i32 %list_table_new_capacity3702, 3
  %list_table_i32_bytes3704 = shl i32 %list_table_new_capacity3702, 2
  %list_table_new3706 = tail call ptr @realloc(ptr %list_value_base_slot_base3685, i32 %list_table_ptr_bytes3703)
  store ptr %list_table_new3706, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3707 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3708 = tail call ptr @realloc(ptr %list_table_old3707, i32 %list_table_ptr_bytes3703)
  store ptr %list_table_new3708, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3709 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3710 = tail call ptr @realloc(ptr %list_table_old3709, i32 %list_table_i32_bytes3704)
  store ptr %list_table_new3710, ptr @pyib_list_lengths, align 8
  %list_table_old3711 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3712 = tail call ptr @realloc(ptr %list_table_old3711, i32 %list_table_i32_bytes3704)
  store ptr %list_table_new3712, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3702, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3699

list_table_grow_after3699:                        ; preds = %list_table_grow3698, %list_table_grow_after3665
  %list_length_ptr_base3713 = load ptr, ptr @pyib_list_lengths, align 8
  %67 = sext i32 %list_id3694 to i64
  %list_length_ptr3714 = getelementptr inbounds i32, ptr %list_length_ptr_base3713, i64 %67
  store i32 0, ptr %list_length_ptr3714, align 4
  %list_capacity_ptr_base3715 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3716 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3715, i64 %67
  store i32 8, ptr %list_capacity_ptr3716, align 4
  %list_values_alloc3717 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3718 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3719 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3720 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3719, i64 %67
  %list_tag_base_slot_base3721 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3722 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3721, i64 %67
  store ptr %list_values_alloc3717, ptr %list_value_base_slot3720, align 8
  store ptr %list_tags_alloc3718, ptr %list_tag_base_slot3722, align 8
  %list_length_ptr_base3725 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3726 = getelementptr inbounds i32, ptr %list_length_ptr_base3725, i64 %67
  %list_len3727 = load i32, ptr %list_length_ptr3726, align 4
  %list_capacity_ptr_base3729 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3730 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3729, i64 %67
  %list_capacity3731 = load i32, ptr %list_capacity_ptr3730, align 4
  %list_needs_growth3732.not = icmp ult i32 %list_len3727, %list_capacity3731
  br i1 %list_needs_growth3732.not, label %list_grow_after3734, label %list_grow3733

list_grow3733:                                    ; preds = %list_table_grow_after3699
  %list_capacity_doubled3735 = shl i32 %list_capacity3731, 1
  %list_required_capacity3736 = add i32 %list_len3727, 1
  %list_new_capacity3738 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3735, i32 %list_required_capacity3736)
  %list_value_bytes3739 = shl i32 %list_new_capacity3738, 3
  %list_tag_bytes3740 = shl i32 %list_new_capacity3738, 2
  %old_list_values3745 = load ptr, ptr %list_value_base_slot3720, align 8
  %new_list_values3747 = tail call ptr @realloc(ptr %old_list_values3745, i32 %list_value_bytes3739)
  %new_list_tags3748 = tail call ptr @realloc(ptr %list_tags_alloc3718, i32 %list_tag_bytes3740)
  store ptr %new_list_values3747, ptr %list_value_base_slot3720, align 8
  store ptr %new_list_tags3748, ptr %list_tag_base_slot3722, align 8
  store i32 %list_new_capacity3738, ptr %list_capacity_ptr3730, align 4
  br label %list_grow_after3734

list_grow_after3734:                              ; preds = %list_grow3733, %list_table_grow_after3699
  %list_value_base_slot_base3750 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3751 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3750, i64 %67
  %list_value_base3752 = load ptr, ptr %list_value_base_slot3751, align 8
  %68 = sext i32 %list_len3727 to i64
  %list_value_ptr3753 = getelementptr inbounds double, ptr %list_value_base3752, i64 %68
  %list_tag_base_slot_base3754 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3755 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3754, i64 %67
  %list_tag_base3756 = load ptr, ptr %list_tag_base_slot3755, align 8
  %list_tag_ptr3757 = getelementptr inbounds i32, ptr %list_tag_base3756, i64 %68
  store double 3.000000e+00, ptr %list_value_ptr3753, align 8
  store i32 0, ptr %list_tag_ptr3757, align 4
  %list_len_inc3758 = add i32 %list_len3727, 1
  store i32 %list_len_inc3758, ptr %list_length_ptr3726, align 4
  %list_length_ptr_base3760 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3761 = getelementptr inbounds i32, ptr %list_length_ptr_base3760, i64 %67
  %list_len3762 = load i32, ptr %list_length_ptr3761, align 4
  %list_capacity_ptr_base3764 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3765 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3764, i64 %67
  %list_capacity3766 = load i32, ptr %list_capacity_ptr3765, align 4
  %list_needs_growth3767.not = icmp ult i32 %list_len3762, %list_capacity3766
  br i1 %list_needs_growth3767.not, label %list_grow_after3769, label %list_grow3768

list_grow3768:                                    ; preds = %list_grow_after3734
  %list_capacity_doubled3770 = shl i32 %list_capacity3766, 1
  %list_required_capacity3771 = add i32 %list_len3762, 1
  %list_new_capacity3773 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3770, i32 %list_required_capacity3771)
  %list_value_bytes3774 = shl i32 %list_new_capacity3773, 3
  %list_tag_bytes3775 = shl i32 %list_new_capacity3773, 2
  %old_list_values3780 = load ptr, ptr %list_value_base_slot3751, align 8
  %old_list_tags3781 = load ptr, ptr %list_tag_base_slot3755, align 8
  %new_list_values3782 = tail call ptr @realloc(ptr %old_list_values3780, i32 %list_value_bytes3774)
  %new_list_tags3783 = tail call ptr @realloc(ptr %old_list_tags3781, i32 %list_tag_bytes3775)
  store ptr %new_list_values3782, ptr %list_value_base_slot3751, align 8
  store ptr %new_list_tags3783, ptr %list_tag_base_slot3755, align 8
  store i32 %list_new_capacity3773, ptr %list_capacity_ptr3765, align 4
  br label %list_grow_after3769

list_grow_after3769:                              ; preds = %list_grow3768, %list_grow_after3734
  %list_value_base_slot_base3785 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3786 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3785, i64 %67
  %list_value_base3787 = load ptr, ptr %list_value_base_slot3786, align 8
  %69 = sext i32 %list_len3762 to i64
  %list_value_ptr3788 = getelementptr inbounds double, ptr %list_value_base3787, i64 %69
  %list_tag_base_slot_base3789 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3790 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3789, i64 %67
  %list_tag_base3791 = load ptr, ptr %list_tag_base_slot3790, align 8
  %list_tag_ptr3792 = getelementptr inbounds i32, ptr %list_tag_base3791, i64 %69
  store double 4.000000e+00, ptr %list_value_ptr3788, align 8
  store i32 0, ptr %list_tag_ptr3792, align 4
  %list_len_inc3793 = add i32 %list_len3762, 1
  store i32 %list_len_inc3793, ptr %list_length_ptr3761, align 4
  %list_length_ptr_base3795 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3796 = getelementptr inbounds i32, ptr %list_length_ptr_base3795, i64 %67
  %list_len3797 = load i32, ptr %list_length_ptr3796, align 4
  %list_capacity_ptr_base3799 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3800 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3799, i64 %67
  %list_capacity3801 = load i32, ptr %list_capacity_ptr3800, align 4
  %list_needs_growth3802.not = icmp ult i32 %list_len3797, %list_capacity3801
  br i1 %list_needs_growth3802.not, label %list_grow_after3804, label %list_grow3803

list_grow3803:                                    ; preds = %list_grow_after3769
  %list_capacity_doubled3805 = shl i32 %list_capacity3801, 1
  %list_required_capacity3806 = add i32 %list_len3797, 1
  %list_new_capacity3808 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3805, i32 %list_required_capacity3806)
  %list_value_bytes3809 = shl i32 %list_new_capacity3808, 3
  %list_tag_bytes3810 = shl i32 %list_new_capacity3808, 2
  %old_list_values3815 = load ptr, ptr %list_value_base_slot3786, align 8
  %old_list_tags3816 = load ptr, ptr %list_tag_base_slot3790, align 8
  %new_list_values3817 = tail call ptr @realloc(ptr %old_list_values3815, i32 %list_value_bytes3809)
  %new_list_tags3818 = tail call ptr @realloc(ptr %old_list_tags3816, i32 %list_tag_bytes3810)
  store ptr %new_list_values3817, ptr %list_value_base_slot3786, align 8
  store ptr %new_list_tags3818, ptr %list_tag_base_slot3790, align 8
  store i32 %list_new_capacity3808, ptr %list_capacity_ptr3800, align 4
  br label %list_grow_after3804

list_grow_after3804:                              ; preds = %list_grow3803, %list_grow_after3769
  %list_value_base_slot_base3820 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3821 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3820, i64 %67
  %list_value_base3822 = load ptr, ptr %list_value_base_slot3821, align 8
  %70 = sext i32 %list_len3797 to i64
  %list_value_ptr3823 = getelementptr inbounds double, ptr %list_value_base3822, i64 %70
  %list_tag_base_slot_base3824 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3825 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3824, i64 %67
  %list_tag_base3826 = load ptr, ptr %list_tag_base_slot3825, align 8
  %list_tag_ptr3827 = getelementptr inbounds i32, ptr %list_tag_base3826, i64 %70
  store double 5.000000e+00, ptr %list_value_ptr3823, align 8
  store i32 0, ptr %list_tag_ptr3827, align 4
  %list_len_inc3828 = add i32 %list_len3797, 1
  store i32 %list_len_inc3828, ptr %list_length_ptr3796, align 4
  %list_length_ptr_base3846 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3847 = getelementptr inbounds i32, ptr %list_length_ptr_base3846, i64 %67
  %list_len3848 = load i32, ptr %list_length_ptr3847, align 4
  %list_extend_keep_going38545283.not = icmp eq i32 %list_len3848, 0
  br i1 %list_extend_keep_going38545283.not, label %list_extend_after3852, label %list_extend_body3851.lr.ph

list_extend_body3851.lr.ph:                       ; preds = %list_grow_after3804
  %71 = sext i32 %list_id3660 to i64
  br label %list_extend_body3851

list_extend_body3851:                             ; preds = %list_extend_body3851.lr.ph, %list_grow_after3877
  %storemerge52105284 = phi i32 [ 0, %list_extend_body3851.lr.ph ], [ %list_extend_next3903, %list_grow_after3877 ]
  %list_value_base_slot_base3857 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3858 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3857, i64 %67
  %list_value_base3859 = load ptr, ptr %list_value_base_slot3858, align 8
  %72 = sext i32 %storemerge52105284 to i64
  %list_value_ptr3860 = getelementptr inbounds double, ptr %list_value_base3859, i64 %72
  %list_tag_base_slot_base3861 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3862 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3861, i64 %67
  %list_tag_base3863 = load ptr, ptr %list_tag_base_slot3862, align 8
  %list_tag_ptr3864 = getelementptr inbounds i32, ptr %list_tag_base3863, i64 %72
  %list_value3865 = load double, ptr %list_value_ptr3860, align 8
  %list_tag3866 = load i32, ptr %list_tag_ptr3864, align 4
  %list_length_ptr_base3868 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3869 = getelementptr inbounds i32, ptr %list_length_ptr_base3868, i64 %71
  %list_len3870 = load i32, ptr %list_length_ptr3869, align 4
  %list_capacity_ptr_base3872 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3873 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3872, i64 %71
  %list_capacity3874 = load i32, ptr %list_capacity_ptr3873, align 4
  %list_needs_growth3875.not = icmp ult i32 %list_len3870, %list_capacity3874
  br i1 %list_needs_growth3875.not, label %list_grow_after3877, label %list_grow3876

list_extend_after3852:                            ; preds = %list_grow_after3877, %list_grow_after3804
  %list_length_ptr_base3921 = load ptr, ptr @pyib_list_lengths, align 8
  %73 = sext i32 %list_id3660 to i64
  %list_length_ptr3922 = getelementptr inbounds i32, ptr %list_length_ptr_base3921, i64 %73
  %list_len3923 = load i32, ptr %list_length_ptr3922, align 4
  %extend_loop_keep_going5285.not = icmp eq i32 %list_len3923, 0
  br i1 %extend_loop_keep_going5285.not, label %extend_loop_after, label %extend_loop_body.lr.ph

extend_loop_body.lr.ph:                           ; preds = %list_extend_after3852
  %74 = sext i32 %list_id3534 to i64
  br label %extend_loop_body

list_grow3876:                                    ; preds = %list_extend_body3851
  %list_capacity_doubled3878 = shl i32 %list_capacity3874, 1
  %list_required_capacity3879 = add i32 %list_len3870, 1
  %list_new_capacity3881 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3878, i32 %list_required_capacity3879)
  %list_value_bytes3882 = shl i32 %list_new_capacity3881, 3
  %list_tag_bytes3883 = shl i32 %list_new_capacity3881, 2
  %list_value_base_slot3885 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3857, i64 %71
  %list_tag_base_slot3887 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3861, i64 %71
  %old_list_values3888 = load ptr, ptr %list_value_base_slot3885, align 8
  %old_list_tags3889 = load ptr, ptr %list_tag_base_slot3887, align 8
  %new_list_values3890 = tail call ptr @realloc(ptr %old_list_values3888, i32 %list_value_bytes3882)
  %new_list_tags3891 = tail call ptr @realloc(ptr %old_list_tags3889, i32 %list_tag_bytes3883)
  store ptr %new_list_values3890, ptr %list_value_base_slot3885, align 8
  store ptr %new_list_tags3891, ptr %list_tag_base_slot3887, align 8
  store i32 %list_new_capacity3881, ptr %list_capacity_ptr3873, align 4
  br label %list_grow_after3877

list_grow_after3877:                              ; preds = %list_grow3876, %list_extend_body3851
  %list_value_base_slot_base3893 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3894 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3893, i64 %71
  %list_value_base3895 = load ptr, ptr %list_value_base_slot3894, align 8
  %75 = sext i32 %list_len3870 to i64
  %list_value_ptr3896 = getelementptr inbounds double, ptr %list_value_base3895, i64 %75
  %list_tag_base_slot_base3897 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3898 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3897, i64 %71
  %list_tag_base3899 = load ptr, ptr %list_tag_base_slot3898, align 8
  %list_tag_ptr3900 = getelementptr inbounds i32, ptr %list_tag_base3899, i64 %75
  store double %list_value3865, ptr %list_value_ptr3896, align 8
  store i32 %list_tag3866, ptr %list_tag_ptr3900, align 4
  %list_len_inc3901 = add i32 %list_len3870, 1
  store i32 %list_len_inc3901, ptr %list_length_ptr3869, align 4
  %list_extend_next3903 = add nuw i32 %storemerge52105284, 1
  %list_extend_keep_going3854 = icmp ult i32 %list_extend_next3903, %list_len3848
  br i1 %list_extend_keep_going3854, label %list_extend_body3851, label %list_extend_after3852

extend_loop_body:                                 ; preds = %extend_loop_body.lr.ph, %list_grow_after3945
  %storemerge52115286 = phi i32 [ 0, %extend_loop_body.lr.ph ], [ %extend_loop_next, %list_grow_after3945 ]
  %list_value_base_slot_base3925 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3926 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3925, i64 %73
  %list_value_base3927 = load ptr, ptr %list_value_base_slot3926, align 8
  %76 = sext i32 %storemerge52115286 to i64
  %list_value_ptr3928 = getelementptr inbounds double, ptr %list_value_base3927, i64 %76
  %list_tag_base_slot_base3929 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3930 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3929, i64 %73
  %list_tag_base3931 = load ptr, ptr %list_tag_base_slot3930, align 8
  %list_tag_ptr3932 = getelementptr inbounds i32, ptr %list_tag_base3931, i64 %76
  %list_value3933 = load double, ptr %list_value_ptr3928, align 8
  %list_tag3934 = load i32, ptr %list_tag_ptr3932, align 4
  %list_length_ptr_base3936 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3937 = getelementptr inbounds i32, ptr %list_length_ptr_base3936, i64 %74
  %list_len3938 = load i32, ptr %list_length_ptr3937, align 4
  %list_capacity_ptr_base3940 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3941 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3940, i64 %74
  %list_capacity3942 = load i32, ptr %list_capacity_ptr3941, align 4
  %list_needs_growth3943.not = icmp ult i32 %list_len3938, %list_capacity3942
  br i1 %list_needs_growth3943.not, label %list_grow_after3945, label %list_grow3944

extend_loop_after:                                ; preds = %list_grow_after3945, %list_extend_after3852
  %putchar5212 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base4020 = load ptr, ptr @pyib_list_lengths, align 8
  %77 = sext i32 %list_id3534 to i64
  %list_length_ptr4021 = getelementptr inbounds i32, ptr %list_length_ptr_base4020, i64 %77
  %list_len4022 = load i32, ptr %list_length_ptr4021, align 4
  %print_list_keep_going40285287.not = icmp eq i32 %list_len4022, 0
  br i1 %print_list_keep_going40285287.not, label %print_list_after4026, label %print_list_value4032.peel

print_list_value4032.peel:                        ; preds = %extend_loop_after
  %list_value_base_slot_base4035.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4036.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4035.peel, i64 %77
  %list_value_base4037.peel = load ptr, ptr %list_value_base_slot4036.peel, align 8
  %list_value4043.peel = load double, ptr %list_value_base4037.peel, align 8
  %print_inline_number_call4045.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4043.peel)
  %print_list_keep_going4028.peel.not = icmp eq i32 %list_len4022, 1
  br i1 %print_list_keep_going4028.peel.not, label %print_list_after4026, label %print_list_body4025

list_grow3944:                                    ; preds = %extend_loop_body
  %list_capacity_doubled3946 = shl i32 %list_capacity3942, 1
  %list_required_capacity3947 = add i32 %list_len3938, 1
  %list_new_capacity3949 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3946, i32 %list_required_capacity3947)
  %list_value_bytes3950 = shl i32 %list_new_capacity3949, 3
  %list_tag_bytes3951 = shl i32 %list_new_capacity3949, 2
  %list_value_base_slot3953 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3925, i64 %74
  %list_tag_base_slot3955 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3929, i64 %74
  %old_list_values3956 = load ptr, ptr %list_value_base_slot3953, align 8
  %old_list_tags3957 = load ptr, ptr %list_tag_base_slot3955, align 8
  %new_list_values3958 = tail call ptr @realloc(ptr %old_list_values3956, i32 %list_value_bytes3950)
  %new_list_tags3959 = tail call ptr @realloc(ptr %old_list_tags3957, i32 %list_tag_bytes3951)
  store ptr %new_list_values3958, ptr %list_value_base_slot3953, align 8
  store ptr %new_list_tags3959, ptr %list_tag_base_slot3955, align 8
  store i32 %list_new_capacity3949, ptr %list_capacity_ptr3941, align 4
  br label %list_grow_after3945

list_grow_after3945:                              ; preds = %list_grow3944, %extend_loop_body
  %list_value_base_slot_base3961 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3962 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3961, i64 %74
  %list_value_base3963 = load ptr, ptr %list_value_base_slot3962, align 8
  %78 = sext i32 %list_len3938 to i64
  %list_value_ptr3964 = getelementptr inbounds double, ptr %list_value_base3963, i64 %78
  %list_tag_base_slot_base3965 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3966 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3965, i64 %74
  %list_tag_base3967 = load ptr, ptr %list_tag_base_slot3966, align 8
  %list_tag_ptr3968 = getelementptr inbounds i32, ptr %list_tag_base3967, i64 %78
  store double %list_value3933, ptr %list_value_ptr3964, align 8
  store i32 %list_tag3934, ptr %list_tag_ptr3968, align 4
  %list_len_inc3969 = add i32 %list_len3938, 1
  store i32 %list_len_inc3969, ptr %list_length_ptr3937, align 4
  %extend_loop_next = add nuw i32 %storemerge52115286, 1
  %extend_loop_keep_going = icmp ult i32 %extend_loop_next, %list_len3923
  br i1 %extend_loop_keep_going, label %extend_loop_body, label %extend_loop_after

print_list_body4025:                              ; preds = %print_list_value4032.peel, %print_list_body4025
  %storemerge52135288 = phi i32 [ %print_list_next4047, %print_list_body4025 ], [ 1, %print_list_value4032.peel ]
  %print_list_comma_call4033 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base4035 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4036 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4035, i64 %77
  %list_value_base4037 = load ptr, ptr %list_value_base_slot4036, align 8
  %79 = sext i32 %storemerge52135288 to i64
  %list_value_ptr4038 = getelementptr inbounds double, ptr %list_value_base4037, i64 %79
  %list_value4043 = load double, ptr %list_value_ptr4038, align 8
  %print_inline_number_call4045 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4043)
  %print_list_next4047 = add nuw i32 %storemerge52135288, 1
  %print_list_keep_going4028 = icmp ult i32 %print_list_next4047, %list_len4022
  br i1 %print_list_keep_going4028, label %print_list_body4025, label %print_list_after4026, !llvm.loop !9

print_list_after4026:                             ; preds = %print_list_body4025, %print_list_value4032.peel, %extend_loop_after
  %puts5214 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_id4164 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4165 = add i32 %list_id4164, 1
  store i32 %next_list_id4165, ptr @pyib_next_list_id, align 4
  %list_table_capacity4166 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4167.not = icmp ult i32 %list_id4164, %list_table_capacity4166
  br i1 %list_table_needs_growth4167.not, label %list_table_grow_after4169, label %list_table_grow4168

list_table_grow4168:                              ; preds = %print_list_after4026
  %list_table_is_empty4170 = icmp eq i32 %list_table_capacity4166, 0
  %list_table_doubled4171 = shl i32 %list_table_capacity4166, 1
  %list_table_new_capacity4172 = select i1 %list_table_is_empty4170, i32 256, i32 %list_table_doubled4171
  %list_table_ptr_bytes4173 = shl i32 %list_table_new_capacity4172, 3
  %list_table_i32_bytes4174 = shl i32 %list_table_new_capacity4172, 2
  %list_table_old4175 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4176 = tail call ptr @realloc(ptr %list_table_old4175, i32 %list_table_ptr_bytes4173)
  store ptr %list_table_new4176, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4177 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4178 = tail call ptr @realloc(ptr %list_table_old4177, i32 %list_table_ptr_bytes4173)
  store ptr %list_table_new4178, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4179 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4180 = tail call ptr @realloc(ptr %list_table_old4179, i32 %list_table_i32_bytes4174)
  store ptr %list_table_new4180, ptr @pyib_list_lengths, align 8
  %list_table_old4181 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4182 = tail call ptr @realloc(ptr %list_table_old4181, i32 %list_table_i32_bytes4174)
  store ptr %list_table_new4182, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4172, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4169

list_table_grow_after4169:                        ; preds = %list_table_grow4168, %print_list_after4026
  %list_length_ptr_base4183 = load ptr, ptr @pyib_list_lengths, align 8
  %80 = sext i32 %list_id4164 to i64
  %list_length_ptr4184 = getelementptr inbounds i32, ptr %list_length_ptr_base4183, i64 %80
  store i32 0, ptr %list_length_ptr4184, align 4
  %list_capacity_ptr_base4185 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4186 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4185, i64 %80
  store i32 8, ptr %list_capacity_ptr4186, align 4
  %list_values_alloc4187 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4188 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4189 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4190 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4189, i64 %80
  %list_tag_base_slot_base4191 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4192 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4191, i64 %80
  store ptr %list_values_alloc4187, ptr %list_value_base_slot4190, align 8
  store ptr %list_tags_alloc4188, ptr %list_tag_base_slot4192, align 8
  %list_length_ptr_base4195 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4196 = getelementptr inbounds i32, ptr %list_length_ptr_base4195, i64 %80
  %list_len4197 = load i32, ptr %list_length_ptr4196, align 4
  %list_capacity_ptr_base4199 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4200 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4199, i64 %80
  %list_capacity4201 = load i32, ptr %list_capacity_ptr4200, align 4
  %list_needs_growth4202.not = icmp ult i32 %list_len4197, %list_capacity4201
  br i1 %list_needs_growth4202.not, label %list_grow_after4204, label %list_grow4203

list_grow4203:                                    ; preds = %list_table_grow_after4169
  %list_capacity_doubled4205 = shl i32 %list_capacity4201, 1
  %list_required_capacity4206 = add i32 %list_len4197, 1
  %list_new_capacity4208 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4205, i32 %list_required_capacity4206)
  %list_value_bytes4209 = shl i32 %list_new_capacity4208, 3
  %list_tag_bytes4210 = shl i32 %list_new_capacity4208, 2
  %old_list_values4215 = load ptr, ptr %list_value_base_slot4190, align 8
  %new_list_values4217 = tail call ptr @realloc(ptr %old_list_values4215, i32 %list_value_bytes4209)
  %new_list_tags4218 = tail call ptr @realloc(ptr %list_tags_alloc4188, i32 %list_tag_bytes4210)
  store ptr %new_list_values4217, ptr %list_value_base_slot4190, align 8
  store ptr %new_list_tags4218, ptr %list_tag_base_slot4192, align 8
  store i32 %list_new_capacity4208, ptr %list_capacity_ptr4200, align 4
  br label %list_grow_after4204

list_grow_after4204:                              ; preds = %list_grow4203, %list_table_grow_after4169
  %list_value_base_slot_base4220 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4221 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4220, i64 %80
  %list_value_base4222 = load ptr, ptr %list_value_base_slot4221, align 8
  %81 = sext i32 %list_len4197 to i64
  %list_value_ptr4223 = getelementptr inbounds double, ptr %list_value_base4222, i64 %81
  %list_tag_base_slot_base4224 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4225 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4224, i64 %80
  %list_tag_base4226 = load ptr, ptr %list_tag_base_slot4225, align 8
  %list_tag_ptr4227 = getelementptr inbounds i32, ptr %list_tag_base4226, i64 %81
  store double 6.000000e+00, ptr %list_value_ptr4223, align 8
  store i32 0, ptr %list_tag_ptr4227, align 4
  %list_len_inc4228 = add i32 %list_len4197, 1
  store i32 %list_len_inc4228, ptr %list_length_ptr4196, align 4
  %list_length_ptr_base4246 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4247 = getelementptr inbounds i32, ptr %list_length_ptr_base4246, i64 %80
  %list_len4248 = load i32, ptr %list_length_ptr4247, align 4
  %extend_loop_keep_going42545289.not = icmp eq i32 %list_len4248, 0
  br i1 %extend_loop_keep_going42545289.not, label %extend_loop_after4252, label %extend_loop_body4251

extend_loop_body4251:                             ; preds = %list_grow_after4204, %list_grow_after4277
  %storemerge52155290 = phi i32 [ %extend_loop_next4303, %list_grow_after4277 ], [ 0, %list_grow_after4204 ]
  %list_value_base_slot_base4257 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4258 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4257, i64 %80
  %list_value_base4259 = load ptr, ptr %list_value_base_slot4258, align 8
  %82 = sext i32 %storemerge52155290 to i64
  %list_value_ptr4260 = getelementptr inbounds double, ptr %list_value_base4259, i64 %82
  %list_tag_base_slot_base4261 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4262 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4261, i64 %80
  %list_tag_base4263 = load ptr, ptr %list_tag_base_slot4262, align 8
  %list_tag_ptr4264 = getelementptr inbounds i32, ptr %list_tag_base4263, i64 %82
  %list_value4265 = load double, ptr %list_value_ptr4260, align 8
  %list_tag4266 = load i32, ptr %list_tag_ptr4264, align 4
  %list_length_ptr_base4268 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4269 = getelementptr inbounds i32, ptr %list_length_ptr_base4268, i64 %77
  %list_len4270 = load i32, ptr %list_length_ptr4269, align 4
  %list_capacity_ptr_base4272 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4273 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4272, i64 %77
  %list_capacity4274 = load i32, ptr %list_capacity_ptr4273, align 4
  %list_needs_growth4275.not = icmp ult i32 %list_len4270, %list_capacity4274
  br i1 %list_needs_growth4275.not, label %list_grow_after4277, label %list_grow4276

extend_loop_after4252:                            ; preds = %list_grow_after4277, %list_grow_after4204
  %putchar5216 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base4354 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4355 = getelementptr inbounds i32, ptr %list_length_ptr_base4354, i64 %77
  %list_len4356 = load i32, ptr %list_length_ptr4355, align 4
  %print_list_keep_going43625291.not = icmp eq i32 %list_len4356, 0
  br i1 %print_list_keep_going43625291.not, label %print_list_after4360, label %print_list_value4366.peel

print_list_value4366.peel:                        ; preds = %extend_loop_after4252
  %list_value_base_slot_base4369.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4370.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4369.peel, i64 %77
  %list_value_base4371.peel = load ptr, ptr %list_value_base_slot4370.peel, align 8
  %list_value4377.peel = load double, ptr %list_value_base4371.peel, align 8
  %print_inline_number_call4379.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4377.peel)
  %print_list_keep_going4362.peel.not = icmp eq i32 %list_len4356, 1
  br i1 %print_list_keep_going4362.peel.not, label %print_list_after4360, label %print_list_body4359

list_grow4276:                                    ; preds = %extend_loop_body4251
  %list_capacity_doubled4278 = shl i32 %list_capacity4274, 1
  %list_required_capacity4279 = add i32 %list_len4270, 1
  %list_new_capacity4281 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4278, i32 %list_required_capacity4279)
  %list_value_bytes4282 = shl i32 %list_new_capacity4281, 3
  %list_tag_bytes4283 = shl i32 %list_new_capacity4281, 2
  %list_value_base_slot4285 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4257, i64 %77
  %list_tag_base_slot4287 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4261, i64 %77
  %old_list_values4288 = load ptr, ptr %list_value_base_slot4285, align 8
  %old_list_tags4289 = load ptr, ptr %list_tag_base_slot4287, align 8
  %new_list_values4290 = tail call ptr @realloc(ptr %old_list_values4288, i32 %list_value_bytes4282)
  %new_list_tags4291 = tail call ptr @realloc(ptr %old_list_tags4289, i32 %list_tag_bytes4283)
  store ptr %new_list_values4290, ptr %list_value_base_slot4285, align 8
  store ptr %new_list_tags4291, ptr %list_tag_base_slot4287, align 8
  store i32 %list_new_capacity4281, ptr %list_capacity_ptr4273, align 4
  br label %list_grow_after4277

list_grow_after4277:                              ; preds = %list_grow4276, %extend_loop_body4251
  %list_value_base_slot_base4293 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4294 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4293, i64 %77
  %list_value_base4295 = load ptr, ptr %list_value_base_slot4294, align 8
  %83 = sext i32 %list_len4270 to i64
  %list_value_ptr4296 = getelementptr inbounds double, ptr %list_value_base4295, i64 %83
  %list_tag_base_slot_base4297 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4298 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4297, i64 %77
  %list_tag_base4299 = load ptr, ptr %list_tag_base_slot4298, align 8
  %list_tag_ptr4300 = getelementptr inbounds i32, ptr %list_tag_base4299, i64 %83
  store double %list_value4265, ptr %list_value_ptr4296, align 8
  store i32 %list_tag4266, ptr %list_tag_ptr4300, align 4
  %list_len_inc4301 = add i32 %list_len4270, 1
  store i32 %list_len_inc4301, ptr %list_length_ptr4269, align 4
  %extend_loop_next4303 = add nuw i32 %storemerge52155290, 1
  %extend_loop_keep_going4254 = icmp ult i32 %extend_loop_next4303, %list_len4248
  br i1 %extend_loop_keep_going4254, label %extend_loop_body4251, label %extend_loop_after4252

print_list_body4359:                              ; preds = %print_list_value4366.peel, %print_list_body4359
  %storemerge52175292 = phi i32 [ %print_list_next4381, %print_list_body4359 ], [ 1, %print_list_value4366.peel ]
  %print_list_comma_call4367 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base4369 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4370 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4369, i64 %77
  %list_value_base4371 = load ptr, ptr %list_value_base_slot4370, align 8
  %84 = sext i32 %storemerge52175292 to i64
  %list_value_ptr4372 = getelementptr inbounds double, ptr %list_value_base4371, i64 %84
  %list_value4377 = load double, ptr %list_value_ptr4372, align 8
  %print_inline_number_call4379 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4377)
  %print_list_next4381 = add nuw i32 %storemerge52175292, 1
  %print_list_keep_going4362 = icmp ult i32 %print_list_next4381, %list_len4356
  br i1 %print_list_keep_going4362, label %print_list_body4359, label %print_list_after4360, !llvm.loop !10

print_list_after4360:                             ; preds = %print_list_body4359, %print_list_value4366.peel, %extend_loop_after4252
  %puts5218 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
  %list_id4472 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4473 = add i32 %list_id4472, 1
  store i32 %next_list_id4473, ptr @pyib_next_list_id, align 4
  %list_table_capacity4474 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4475.not = icmp ult i32 %list_id4472, %list_table_capacity4474
  br i1 %list_table_needs_growth4475.not, label %list_table_grow_after4477, label %list_table_grow4476

list_table_grow4476:                              ; preds = %print_list_after4360
  %list_table_is_empty4478 = icmp eq i32 %list_table_capacity4474, 0
  %list_table_doubled4479 = shl i32 %list_table_capacity4474, 1
  %list_table_new_capacity4480 = select i1 %list_table_is_empty4478, i32 256, i32 %list_table_doubled4479
  %list_table_ptr_bytes4481 = shl i32 %list_table_new_capacity4480, 3
  %list_table_i32_bytes4482 = shl i32 %list_table_new_capacity4480, 2
  %list_table_old4483 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4484 = tail call ptr @realloc(ptr %list_table_old4483, i32 %list_table_ptr_bytes4481)
  store ptr %list_table_new4484, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4485 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4486 = tail call ptr @realloc(ptr %list_table_old4485, i32 %list_table_ptr_bytes4481)
  store ptr %list_table_new4486, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4487 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4488 = tail call ptr @realloc(ptr %list_table_old4487, i32 %list_table_i32_bytes4482)
  store ptr %list_table_new4488, ptr @pyib_list_lengths, align 8
  %list_table_old4489 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4490 = tail call ptr @realloc(ptr %list_table_old4489, i32 %list_table_i32_bytes4482)
  store ptr %list_table_new4490, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4480, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4477

list_table_grow_after4477:                        ; preds = %list_table_grow4476, %print_list_after4360
  %list_length_ptr_base4491 = load ptr, ptr @pyib_list_lengths, align 8
  %85 = sext i32 %list_id4472 to i64
  %list_length_ptr4492 = getelementptr inbounds i32, ptr %list_length_ptr_base4491, i64 %85
  store i32 0, ptr %list_length_ptr4492, align 4
  %list_capacity_ptr_base4493 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4494 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4493, i64 %85
  store i32 8, ptr %list_capacity_ptr4494, align 4
  %list_values_alloc4495 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4496 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4497 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4498 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4497, i64 %85
  %list_tag_base_slot_base4499 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4500 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4499, i64 %85
  store ptr %list_values_alloc4495, ptr %list_value_base_slot4498, align 8
  store ptr %list_tags_alloc4496, ptr %list_tag_base_slot4500, align 8
  %list_id4548 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4549 = add i32 %list_id4548, 1
  store i32 %next_list_id4549, ptr @pyib_next_list_id, align 4
  %list_table_capacity4550 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4551.not = icmp ult i32 %list_id4548, %list_table_capacity4550
  br i1 %list_table_needs_growth4551.not, label %list_table_grow_after4553, label %list_table_grow4552

list_table_grow4552:                              ; preds = %list_table_grow_after4477
  %list_table_is_empty4554 = icmp eq i32 %list_table_capacity4550, 0
  %list_table_doubled4555 = shl i32 %list_table_capacity4550, 1
  %list_table_new_capacity4556 = select i1 %list_table_is_empty4554, i32 256, i32 %list_table_doubled4555
  %list_table_ptr_bytes4557 = shl i32 %list_table_new_capacity4556, 3
  %list_table_i32_bytes4558 = shl i32 %list_table_new_capacity4556, 2
  %list_table_new4560 = tail call ptr @realloc(ptr %list_value_base_slot_base4497, i32 %list_table_ptr_bytes4557)
  store ptr %list_table_new4560, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4561 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4562 = tail call ptr @realloc(ptr %list_table_old4561, i32 %list_table_ptr_bytes4557)
  store ptr %list_table_new4562, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4563 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4564 = tail call ptr @realloc(ptr %list_table_old4563, i32 %list_table_i32_bytes4558)
  store ptr %list_table_new4564, ptr @pyib_list_lengths, align 8
  %list_table_old4565 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4566 = tail call ptr @realloc(ptr %list_table_old4565, i32 %list_table_i32_bytes4558)
  store ptr %list_table_new4566, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4556, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4553

list_table_grow_after4553:                        ; preds = %list_table_grow4552, %list_table_grow_after4477
  %list_length_ptr_base4567 = load ptr, ptr @pyib_list_lengths, align 8
  %86 = sext i32 %list_id4548 to i64
  %list_length_ptr4568 = getelementptr inbounds i32, ptr %list_length_ptr_base4567, i64 %86
  store i32 0, ptr %list_length_ptr4568, align 4
  %list_capacity_ptr_base4569 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4570 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4569, i64 %86
  store i32 8, ptr %list_capacity_ptr4570, align 4
  %list_values_alloc4571 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4572 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4573 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4574 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4573, i64 %86
  %list_tag_base_slot_base4575 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4576 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4575, i64 %86
  store ptr %list_values_alloc4571, ptr %list_value_base_slot4574, align 8
  store ptr %list_tags_alloc4572, ptr %list_tag_base_slot4576, align 8
  %list_length_ptr_base4579 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4580 = getelementptr inbounds i32, ptr %list_length_ptr_base4579, i64 %86
  %list_len4581 = load i32, ptr %list_length_ptr4580, align 4
  %list_capacity_ptr_base4583 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4584 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4583, i64 %86
  %list_capacity4585 = load i32, ptr %list_capacity_ptr4584, align 4
  %list_needs_growth4586.not = icmp ult i32 %list_len4581, %list_capacity4585
  br i1 %list_needs_growth4586.not, label %list_grow_after4588, label %list_grow4587

list_grow4587:                                    ; preds = %list_table_grow_after4553
  %list_capacity_doubled4589 = shl i32 %list_capacity4585, 1
  %list_required_capacity4590 = add i32 %list_len4581, 1
  %list_new_capacity4592 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4589, i32 %list_required_capacity4590)
  %list_value_bytes4593 = shl i32 %list_new_capacity4592, 3
  %list_tag_bytes4594 = shl i32 %list_new_capacity4592, 2
  %old_list_values4599 = load ptr, ptr %list_value_base_slot4574, align 8
  %new_list_values4601 = tail call ptr @realloc(ptr %old_list_values4599, i32 %list_value_bytes4593)
  %new_list_tags4602 = tail call ptr @realloc(ptr %list_tags_alloc4572, i32 %list_tag_bytes4594)
  store ptr %new_list_values4601, ptr %list_value_base_slot4574, align 8
  store ptr %new_list_tags4602, ptr %list_tag_base_slot4576, align 8
  store i32 %list_new_capacity4592, ptr %list_capacity_ptr4584, align 4
  br label %list_grow_after4588

list_grow_after4588:                              ; preds = %list_grow4587, %list_table_grow_after4553
  %list_value_base_slot_base4604 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4605 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4604, i64 %86
  %list_value_base4606 = load ptr, ptr %list_value_base_slot4605, align 8
  %87 = sext i32 %list_len4581 to i64
  %list_value_ptr4607 = getelementptr inbounds double, ptr %list_value_base4606, i64 %87
  %list_tag_base_slot_base4608 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4609 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4608, i64 %86
  %list_tag_base4610 = load ptr, ptr %list_tag_base_slot4609, align 8
  %list_tag_ptr4611 = getelementptr inbounds i32, ptr %list_tag_base4610, i64 %87
  store double 1.000000e+01, ptr %list_value_ptr4607, align 8
  store i32 0, ptr %list_tag_ptr4611, align 4
  %list_len_inc4612 = add i32 %list_len4581, 1
  store i32 %list_len_inc4612, ptr %list_length_ptr4580, align 4
  %list_length_ptr_base4614 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4615 = getelementptr inbounds i32, ptr %list_length_ptr_base4614, i64 %86
  %list_len4616 = load i32, ptr %list_length_ptr4615, align 4
  %list_capacity_ptr_base4618 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4619 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4618, i64 %86
  %list_capacity4620 = load i32, ptr %list_capacity_ptr4619, align 4
  %list_needs_growth4621.not = icmp ult i32 %list_len4616, %list_capacity4620
  br i1 %list_needs_growth4621.not, label %list_grow_after4623, label %list_grow4622

list_grow4622:                                    ; preds = %list_grow_after4588
  %list_capacity_doubled4624 = shl i32 %list_capacity4620, 1
  %list_required_capacity4625 = add i32 %list_len4616, 1
  %list_new_capacity4627 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4624, i32 %list_required_capacity4625)
  %list_value_bytes4628 = shl i32 %list_new_capacity4627, 3
  %list_tag_bytes4629 = shl i32 %list_new_capacity4627, 2
  %old_list_values4634 = load ptr, ptr %list_value_base_slot4605, align 8
  %old_list_tags4635 = load ptr, ptr %list_tag_base_slot4609, align 8
  %new_list_values4636 = tail call ptr @realloc(ptr %old_list_values4634, i32 %list_value_bytes4628)
  %new_list_tags4637 = tail call ptr @realloc(ptr %old_list_tags4635, i32 %list_tag_bytes4629)
  store ptr %new_list_values4636, ptr %list_value_base_slot4605, align 8
  store ptr %new_list_tags4637, ptr %list_tag_base_slot4609, align 8
  store i32 %list_new_capacity4627, ptr %list_capacity_ptr4619, align 4
  br label %list_grow_after4623

list_grow_after4623:                              ; preds = %list_grow4622, %list_grow_after4588
  %list_value_base_slot_base4639 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4640 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4639, i64 %86
  %list_value_base4641 = load ptr, ptr %list_value_base_slot4640, align 8
  %88 = sext i32 %list_len4616 to i64
  %list_value_ptr4642 = getelementptr inbounds double, ptr %list_value_base4641, i64 %88
  %list_tag_base_slot_base4643 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4644 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4643, i64 %86
  %list_tag_base4645 = load ptr, ptr %list_tag_base_slot4644, align 8
  %list_tag_ptr4646 = getelementptr inbounds i32, ptr %list_tag_base4645, i64 %88
  store double 2.000000e+01, ptr %list_value_ptr4642, align 8
  store i32 0, ptr %list_tag_ptr4646, align 4
  %list_len_inc4647 = add i32 %list_len4616, 1
  store i32 %list_len_inc4647, ptr %list_length_ptr4615, align 4
  %list_length_ptr_base4665 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4666 = getelementptr inbounds i32, ptr %list_length_ptr_base4665, i64 %86
  %list_len4667 = load i32, ptr %list_length_ptr4666, align 4
  %extend_loop_keep_going46735293.not = icmp eq i32 %list_len4667, 0
  br i1 %extend_loop_keep_going46735293.not, label %extend_loop_after4671, label %extend_loop_body4670.lr.ph

extend_loop_body4670.lr.ph:                       ; preds = %list_grow_after4623
  %89 = sext i32 %list_id4472 to i64
  br label %extend_loop_body4670

extend_loop_body4670:                             ; preds = %extend_loop_body4670.lr.ph, %list_grow_after4696
  %storemerge52195294 = phi i32 [ 0, %extend_loop_body4670.lr.ph ], [ %extend_loop_next4722, %list_grow_after4696 ]
  %list_value_base_slot_base4676 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4677 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4676, i64 %86
  %list_value_base4678 = load ptr, ptr %list_value_base_slot4677, align 8
  %90 = sext i32 %storemerge52195294 to i64
  %list_value_ptr4679 = getelementptr inbounds double, ptr %list_value_base4678, i64 %90
  %list_tag_base_slot_base4680 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4681 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4680, i64 %86
  %list_tag_base4682 = load ptr, ptr %list_tag_base_slot4681, align 8
  %list_tag_ptr4683 = getelementptr inbounds i32, ptr %list_tag_base4682, i64 %90
  %list_value4684 = load double, ptr %list_value_ptr4679, align 8
  %list_tag4685 = load i32, ptr %list_tag_ptr4683, align 4
  %list_length_ptr_base4687 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4688 = getelementptr inbounds i32, ptr %list_length_ptr_base4687, i64 %89
  %list_len4689 = load i32, ptr %list_length_ptr4688, align 4
  %list_capacity_ptr_base4691 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4692 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4691, i64 %89
  %list_capacity4693 = load i32, ptr %list_capacity_ptr4692, align 4
  %list_needs_growth4694.not = icmp ult i32 %list_len4689, %list_capacity4693
  br i1 %list_needs_growth4694.not, label %list_grow_after4696, label %list_grow4695

extend_loop_after4671:                            ; preds = %list_grow_after4696, %list_grow_after4623
  %putchar5220 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base4773 = load ptr, ptr @pyib_list_lengths, align 8
  %91 = sext i32 %list_id4472 to i64
  %list_length_ptr4774 = getelementptr inbounds i32, ptr %list_length_ptr_base4773, i64 %91
  %list_len4775 = load i32, ptr %list_length_ptr4774, align 4
  %print_list_keep_going47815295.not = icmp eq i32 %list_len4775, 0
  br i1 %print_list_keep_going47815295.not, label %print_list_after4779, label %print_list_value4785.peel

print_list_value4785.peel:                        ; preds = %extend_loop_after4671
  %list_value_base_slot_base4788.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4789.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4788.peel, i64 %91
  %list_value_base4790.peel = load ptr, ptr %list_value_base_slot4789.peel, align 8
  %list_value4796.peel = load double, ptr %list_value_base4790.peel, align 8
  %print_inline_number_call4798.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4796.peel)
  %print_list_keep_going4781.peel.not = icmp eq i32 %list_len4775, 1
  br i1 %print_list_keep_going4781.peel.not, label %print_list_after4779, label %print_list_body4778

list_grow4695:                                    ; preds = %extend_loop_body4670
  %list_capacity_doubled4697 = shl i32 %list_capacity4693, 1
  %list_required_capacity4698 = add i32 %list_len4689, 1
  %list_new_capacity4700 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4697, i32 %list_required_capacity4698)
  %list_value_bytes4701 = shl i32 %list_new_capacity4700, 3
  %list_tag_bytes4702 = shl i32 %list_new_capacity4700, 2
  %list_value_base_slot4704 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4676, i64 %89
  %list_tag_base_slot4706 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4680, i64 %89
  %old_list_values4707 = load ptr, ptr %list_value_base_slot4704, align 8
  %old_list_tags4708 = load ptr, ptr %list_tag_base_slot4706, align 8
  %new_list_values4709 = tail call ptr @realloc(ptr %old_list_values4707, i32 %list_value_bytes4701)
  %new_list_tags4710 = tail call ptr @realloc(ptr %old_list_tags4708, i32 %list_tag_bytes4702)
  store ptr %new_list_values4709, ptr %list_value_base_slot4704, align 8
  store ptr %new_list_tags4710, ptr %list_tag_base_slot4706, align 8
  store i32 %list_new_capacity4700, ptr %list_capacity_ptr4692, align 4
  br label %list_grow_after4696

list_grow_after4696:                              ; preds = %list_grow4695, %extend_loop_body4670
  %list_value_base_slot_base4712 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4713 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4712, i64 %89
  %list_value_base4714 = load ptr, ptr %list_value_base_slot4713, align 8
  %92 = sext i32 %list_len4689 to i64
  %list_value_ptr4715 = getelementptr inbounds double, ptr %list_value_base4714, i64 %92
  %list_tag_base_slot_base4716 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4717 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4716, i64 %89
  %list_tag_base4718 = load ptr, ptr %list_tag_base_slot4717, align 8
  %list_tag_ptr4719 = getelementptr inbounds i32, ptr %list_tag_base4718, i64 %92
  store double %list_value4684, ptr %list_value_ptr4715, align 8
  store i32 %list_tag4685, ptr %list_tag_ptr4719, align 4
  %list_len_inc4720 = add i32 %list_len4689, 1
  store i32 %list_len_inc4720, ptr %list_length_ptr4688, align 4
  %extend_loop_next4722 = add nuw i32 %storemerge52195294, 1
  %extend_loop_keep_going4673 = icmp ult i32 %extend_loop_next4722, %list_len4667
  br i1 %extend_loop_keep_going4673, label %extend_loop_body4670, label %extend_loop_after4671

print_list_body4778:                              ; preds = %print_list_value4785.peel, %print_list_body4778
  %storemerge52215296 = phi i32 [ %print_list_next4800, %print_list_body4778 ], [ 1, %print_list_value4785.peel ]
  %print_list_comma_call4786 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.239)
  %list_value_base_slot_base4788 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4789 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4788, i64 %91
  %list_value_base4790 = load ptr, ptr %list_value_base_slot4789, align 8
  %93 = sext i32 %storemerge52215296 to i64
  %list_value_ptr4791 = getelementptr inbounds double, ptr %list_value_base4790, i64 %93
  %list_value4796 = load double, ptr %list_value_ptr4791, align 8
  %print_inline_number_call4798 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.240, double %list_value4796)
  %print_list_next4800 = add nuw i32 %storemerge52215296, 1
  %print_list_keep_going4781 = icmp ult i32 %print_list_next4800, %list_len4775
  br i1 %print_list_keep_going4781, label %print_list_body4778, label %print_list_after4779, !llvm.loop !11

print_list_after4779:                             ; preds = %print_list_body4778, %print_list_value4785.peel, %extend_loop_after4671
  %puts5222 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.287)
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
