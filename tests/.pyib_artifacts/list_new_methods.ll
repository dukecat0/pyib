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
@fmt_print.206 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.251 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.252 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str.291 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.292 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.294 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.295 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.318 = private unnamed_addr constant [2 x i8] c"]\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

declare void @exit(i32) local_unnamed_addr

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
  %list_table_old19 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new20 = tail call ptr @realloc(ptr %list_table_old19, i32 %list_table_ptr_bytes17)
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
  %list_value_base_slot_base41 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot42 = getelementptr inbounds ptr, ptr %list_value_base_slot_base41, i64 %1
  %list_tag_base_slot_base43 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot44 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base43, i64 %1
  %old_list_values = load ptr, ptr %list_value_base_slot42, align 8
  %old_list_tags = load ptr, ptr %list_tag_base_slot44, align 8
  %new_list_values = tail call ptr @realloc(ptr %old_list_values, i32 %list_value_bytes)
  %new_list_tags = tail call ptr @realloc(ptr %old_list_tags, i32 %list_tag_bytes)
  store ptr %new_list_values, ptr %list_value_base_slot42, align 8
  store ptr %new_list_tags, ptr %list_tag_base_slot44, align 8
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
  %list_value_base_slot_base66 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot67 = getelementptr inbounds ptr, ptr %list_value_base_slot_base66, i64 %1
  %list_tag_base_slot_base68 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot69 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base68, i64 %1
  %old_list_values70 = load ptr, ptr %list_value_base_slot67, align 8
  %old_list_tags71 = load ptr, ptr %list_tag_base_slot69, align 8
  %new_list_values72 = tail call ptr @realloc(ptr %old_list_values70, i32 %list_value_bytes64)
  %new_list_tags73 = tail call ptr @realloc(ptr %old_list_tags71, i32 %list_tag_bytes65)
  store ptr %new_list_values72, ptr %list_value_base_slot67, align 8
  store ptr %new_list_tags73, ptr %list_tag_base_slot69, align 8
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
  %list_extend_keep_going5311.not = icmp eq i32 %list_len132, 0
  br i1 %list_extend_keep_going5311.not, label %list_extend_after, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after94
  %5 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after152
  %storemerge5312 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after152 ]
  %list_value_base_slot_base134 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot135 = getelementptr inbounds ptr, ptr %list_value_base_slot_base134, i64 %1
  %list_value_base136 = load ptr, ptr %list_value_base_slot135, align 8
  %6 = sext i32 %storemerge5312 to i64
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
  %list_extend_next = add nuw i32 %storemerge5312, 1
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
  %storemerge51675313 = add i32 %list_len229, -1
  %insert_shift_keep_going5314 = icmp sgt i32 %storemerge51675313, -1
  br i1 %insert_shift_keep_going5314, label %insert_shift_body.lr.ph, label %insert_after_shift

insert_shift_body.lr.ph:                          ; preds = %insert_shift_cond.preheader
  %list_value_base_slot_base253 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot254 = getelementptr inbounds ptr, ptr %list_value_base_slot_base253, i64 %7
  %list_tag_base_slot_base257 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot258 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base257, i64 %7
  %xtraiter = and i32 %list_len229, 1
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %insert_shift_body.prol.loopexit, label %insert_shift_body.prol

insert_shift_body.prol:                           ; preds = %insert_shift_body.lr.ph
  %list_value_base255.prol = load ptr, ptr %list_value_base_slot254, align 8
  %9 = zext nneg i32 %storemerge51675313 to i64
  %list_value_ptr256.prol = getelementptr inbounds double, ptr %list_value_base255.prol, i64 %9
  %list_tag_base259.prol = load ptr, ptr %list_tag_base_slot258, align 8
  %list_tag_ptr260.prol = getelementptr inbounds i32, ptr %list_tag_base259.prol, i64 %9
  %list_value261.prol = load double, ptr %list_value_ptr256.prol, align 8
  %list_tag262.prol = load i32, ptr %list_tag_ptr260.prol, align 4
  %10 = sext i32 %list_len229 to i64
  %list_value_ptr267.prol = getelementptr inbounds double, ptr %list_value_base255.prol, i64 %10
  %list_tag_ptr271.prol = getelementptr inbounds i32, ptr %list_tag_base259.prol, i64 %10
  store double %list_value261.prol, ptr %list_value_ptr267.prol, align 8
  store i32 %list_tag262.prol, ptr %list_tag_ptr271.prol, align 4
  %storemerge5167.prol = add i32 %list_len229, -2
  br label %insert_shift_body.prol.loopexit

insert_shift_body.prol.loopexit:                  ; preds = %insert_shift_body.prol, %insert_shift_body.lr.ph
  %storemerge51675316.unr = phi i32 [ %storemerge51675313, %insert_shift_body.lr.ph ], [ %storemerge5167.prol, %insert_shift_body.prol ]
  %storemerge5167.in5315.unr = phi i32 [ %list_len229, %insert_shift_body.lr.ph ], [ %storemerge51675313, %insert_shift_body.prol ]
  %11 = icmp eq i32 %storemerge51675313, 0
  br i1 %11, label %insert_after_shift, label %insert_shift_body

insert_after_shift:                               ; preds = %insert_shift_body.prol.loopexit, %insert_shift_body, %insert_shift_cond.preheader, %list_grow_after236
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
  %putchar5173 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base305 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr306 = getelementptr inbounds i32, ptr %list_length_ptr_base305, i64 %7
  %list_len307 = load i32, ptr %list_length_ptr306, align 4
  %print_list_keep_going5317.not = icmp eq i32 %list_len307, 0
  br i1 %print_list_keep_going5317.not, label %print_list_after, label %print_list_value.peel

print_list_value.peel:                            ; preds = %insert_after_shift
  %list_value_base_slot_base310.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot311.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base310.peel, i64 %7
  %list_value_base312.peel = load ptr, ptr %list_value_base_slot311.peel, align 8
  %list_value318.peel = load double, ptr %list_value_base312.peel, align 8
  %print_inline_number_call.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value318.peel)
  %print_list_keep_going.peel.not = icmp eq i32 %list_len307, 1
  br i1 %print_list_keep_going.peel.not, label %print_list_after, label %print_list_body

insert_shift_body:                                ; preds = %insert_shift_body.prol.loopexit, %insert_shift_body
  %storemerge51675316 = phi i32 [ %storemerge5167.1, %insert_shift_body ], [ %storemerge51675316.unr, %insert_shift_body.prol.loopexit ]
  %storemerge5167.in5315 = phi i32 [ %storemerge5167, %insert_shift_body ], [ %storemerge5167.in5315.unr, %insert_shift_body.prol.loopexit ]
  %list_value_base255 = load ptr, ptr %list_value_base_slot254, align 8
  %12 = zext nneg i32 %storemerge51675316 to i64
  %list_value_ptr256 = getelementptr inbounds double, ptr %list_value_base255, i64 %12
  %list_tag_base259 = load ptr, ptr %list_tag_base_slot258, align 8
  %list_tag_ptr260 = getelementptr inbounds i32, ptr %list_tag_base259, i64 %12
  %list_value261 = load double, ptr %list_value_ptr256, align 8
  %list_tag262 = load i32, ptr %list_tag_ptr260, align 4
  %13 = sext i32 %storemerge5167.in5315 to i64
  %list_value_ptr267 = getelementptr inbounds double, ptr %list_value_base255, i64 %13
  %list_tag_ptr271 = getelementptr inbounds i32, ptr %list_tag_base259, i64 %13
  store double %list_value261, ptr %list_value_ptr267, align 8
  store i32 %list_tag262, ptr %list_tag_ptr271, align 4
  %storemerge5167 = add nsw i32 %storemerge51675316, -1
  %list_value_base255.1 = load ptr, ptr %list_value_base_slot254, align 8
  %14 = zext nneg i32 %storemerge5167 to i64
  %list_value_ptr256.1 = getelementptr inbounds double, ptr %list_value_base255.1, i64 %14
  %list_tag_base259.1 = load ptr, ptr %list_tag_base_slot258, align 8
  %list_tag_ptr260.1 = getelementptr inbounds i32, ptr %list_tag_base259.1, i64 %14
  %list_value261.1 = load double, ptr %list_value_ptr256.1, align 8
  %list_tag262.1 = load i32, ptr %list_tag_ptr260.1, align 4
  %15 = sext i32 %storemerge51675316 to i64
  %list_value_ptr267.1 = getelementptr inbounds double, ptr %list_value_base255.1, i64 %15
  %list_tag_ptr271.1 = getelementptr inbounds i32, ptr %list_tag_base259.1, i64 %15
  store double %list_value261.1, ptr %list_value_ptr267.1, align 8
  store i32 %list_tag262.1, ptr %list_tag_ptr271.1, align 4
  %storemerge5167.1 = add nsw i32 %storemerge51675316, -2
  %insert_shift_keep_going.1 = icmp sgt i32 %storemerge51675316, 1
  br i1 %insert_shift_keep_going.1, label %insert_shift_body, label %insert_after_shift

print_list_body:                                  ; preds = %print_list_value.peel, %print_list_body
  %storemerge51745318 = phi i32 [ %print_list_next, %print_list_body ], [ 1, %print_list_value.peel ]
  %print_list_comma_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base310 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot311 = getelementptr inbounds ptr, ptr %list_value_base_slot_base310, i64 %7
  %list_value_base312 = load ptr, ptr %list_value_base_slot311, align 8
  %16 = sext i32 %storemerge51745318 to i64
  %list_value_ptr313 = getelementptr inbounds double, ptr %list_value_base312, i64 %16
  %list_value318 = load double, ptr %list_value_ptr313, align 8
  %print_inline_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value318)
  %print_list_next = add nuw i32 %storemerge51745318, 1
  %print_list_keep_going = icmp ult i32 %print_list_next, %list_len307
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after, !llvm.loop !0

print_list_after:                                 ; preds = %print_list_body, %print_list_value.peel, %insert_after_shift
  %puts5175 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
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
  %storemerge51785319 = add i32 %list_len411, -1
  %insert_shift_keep_going4425320 = icmp sgt i32 %storemerge51785319, 1
  br i1 %insert_shift_keep_going4425320, label %insert_shift_body439.lr.ph, label %insert_after_shift434

insert_shift_body439.lr.ph:                       ; preds = %insert_shift_cond438.preheader
  %list_value_base_slot_base445 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot446 = getelementptr inbounds ptr, ptr %list_value_base_slot_base445, i64 %7
  %list_tag_base_slot_base449 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot450 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base449, i64 %7
  %xtraiter1 = and i32 %list_len411, 1
  %lcmp.mod2.not = icmp eq i32 %xtraiter1, 0
  br i1 %lcmp.mod2.not, label %insert_shift_body439.prol.loopexit, label %insert_shift_body439.prol

insert_shift_body439.prol:                        ; preds = %insert_shift_body439.lr.ph
  %list_value_base447.prol = load ptr, ptr %list_value_base_slot446, align 8
  %17 = zext nneg i32 %storemerge51785319 to i64
  %list_value_ptr448.prol = getelementptr inbounds double, ptr %list_value_base447.prol, i64 %17
  %list_tag_base451.prol = load ptr, ptr %list_tag_base_slot450, align 8
  %list_tag_ptr452.prol = getelementptr inbounds i32, ptr %list_tag_base451.prol, i64 %17
  %list_value453.prol = load double, ptr %list_value_ptr448.prol, align 8
  %list_tag454.prol = load i32, ptr %list_tag_ptr452.prol, align 4
  %18 = sext i32 %list_len411 to i64
  %list_value_ptr460.prol = getelementptr inbounds double, ptr %list_value_base447.prol, i64 %18
  %list_tag_ptr464.prol = getelementptr inbounds i32, ptr %list_tag_base451.prol, i64 %18
  store double %list_value453.prol, ptr %list_value_ptr460.prol, align 8
  store i32 %list_tag454.prol, ptr %list_tag_ptr464.prol, align 4
  %storemerge5178.prol = add i32 %list_len411, -2
  br label %insert_shift_body439.prol.loopexit

insert_shift_body439.prol.loopexit:               ; preds = %insert_shift_body439.prol, %insert_shift_body439.lr.ph
  %storemerge51785322.unr = phi i32 [ %storemerge51785319, %insert_shift_body439.lr.ph ], [ %storemerge5178.prol, %insert_shift_body439.prol ]
  %storemerge5178.in5321.unr = phi i32 [ %list_len411, %insert_shift_body439.lr.ph ], [ %storemerge51785319, %insert_shift_body439.prol ]
  %19 = icmp eq i32 %list_len411, 3
  br i1 %19, label %insert_after_shift434, label %insert_shift_body439

insert_after_shift434:                            ; preds = %insert_shift_body439.prol.loopexit, %insert_shift_body439, %insert_shift_cond438.preheader, %list_grow_after418
  %list_value_base_slot_base468 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot469 = getelementptr inbounds ptr, ptr %list_value_base_slot_base468, i64 %7
  %list_value_base470 = load ptr, ptr %list_value_base_slot469, align 8
  %list_value_ptr471 = getelementptr inbounds double, ptr %list_value_base470, i64 2
  %list_tag_base_slot_base472 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot473 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base472, i64 %7
  %list_tag_base474 = load ptr, ptr %list_tag_base_slot473, align 8
  %list_tag_ptr475 = getelementptr inbounds i32, ptr %list_tag_base474, i64 2
  store double 2.000000e+01, ptr %list_value_ptr471, align 8
  store i32 0, ptr %list_tag_ptr475, align 4
  %list_len_inc476 = add i32 %list_len411, 1
  store i32 %list_len_inc476, ptr %list_length_ptr410, align 4
  %putchar5186 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base530 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr531 = getelementptr inbounds i32, ptr %list_length_ptr_base530, i64 %7
  %list_len532 = load i32, ptr %list_length_ptr531, align 4
  %print_list_keep_going5385323.not = icmp eq i32 %list_len532, 0
  br i1 %print_list_keep_going5385323.not, label %print_list_after536, label %print_list_value542.peel

print_list_value542.peel:                         ; preds = %insert_after_shift434
  %list_value_base_slot_base545.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot546.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base545.peel, i64 %7
  %list_value_base547.peel = load ptr, ptr %list_value_base_slot546.peel, align 8
  %list_value553.peel = load double, ptr %list_value_base547.peel, align 8
  %print_inline_number_call555.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value553.peel)
  %print_list_keep_going538.peel.not = icmp eq i32 %list_len532, 1
  br i1 %print_list_keep_going538.peel.not, label %print_list_after536, label %print_list_body535

insert_shift_body439:                             ; preds = %insert_shift_body439.prol.loopexit, %insert_shift_body439
  %storemerge51785322 = phi i32 [ %storemerge5178.1, %insert_shift_body439 ], [ %storemerge51785322.unr, %insert_shift_body439.prol.loopexit ]
  %storemerge5178.in5321 = phi i32 [ %storemerge5178, %insert_shift_body439 ], [ %storemerge5178.in5321.unr, %insert_shift_body439.prol.loopexit ]
  %list_value_base447 = load ptr, ptr %list_value_base_slot446, align 8
  %20 = zext nneg i32 %storemerge51785322 to i64
  %list_value_ptr448 = getelementptr inbounds double, ptr %list_value_base447, i64 %20
  %list_tag_base451 = load ptr, ptr %list_tag_base_slot450, align 8
  %list_tag_ptr452 = getelementptr inbounds i32, ptr %list_tag_base451, i64 %20
  %list_value453 = load double, ptr %list_value_ptr448, align 8
  %list_tag454 = load i32, ptr %list_tag_ptr452, align 4
  %21 = sext i32 %storemerge5178.in5321 to i64
  %list_value_ptr460 = getelementptr inbounds double, ptr %list_value_base447, i64 %21
  %list_tag_ptr464 = getelementptr inbounds i32, ptr %list_tag_base451, i64 %21
  store double %list_value453, ptr %list_value_ptr460, align 8
  store i32 %list_tag454, ptr %list_tag_ptr464, align 4
  %storemerge5178 = add nsw i32 %storemerge51785322, -1
  %list_value_base447.1 = load ptr, ptr %list_value_base_slot446, align 8
  %22 = zext nneg i32 %storemerge5178 to i64
  %list_value_ptr448.1 = getelementptr inbounds double, ptr %list_value_base447.1, i64 %22
  %list_tag_base451.1 = load ptr, ptr %list_tag_base_slot450, align 8
  %list_tag_ptr452.1 = getelementptr inbounds i32, ptr %list_tag_base451.1, i64 %22
  %list_value453.1 = load double, ptr %list_value_ptr448.1, align 8
  %list_tag454.1 = load i32, ptr %list_tag_ptr452.1, align 4
  %23 = sext i32 %storemerge51785322 to i64
  %list_value_ptr460.1 = getelementptr inbounds double, ptr %list_value_base447.1, i64 %23
  %list_tag_ptr464.1 = getelementptr inbounds i32, ptr %list_tag_base451.1, i64 %23
  store double %list_value453.1, ptr %list_value_ptr460.1, align 8
  store i32 %list_tag454.1, ptr %list_tag_ptr464.1, align 4
  %storemerge5178.1 = add nsw i32 %storemerge51785322, -2
  %insert_shift_keep_going442.1 = icmp sgt i32 %storemerge51785322, 3
  br i1 %insert_shift_keep_going442.1, label %insert_shift_body439, label %insert_after_shift434

print_list_body535:                               ; preds = %print_list_value542.peel, %print_list_body535
  %storemerge51875324 = phi i32 [ %print_list_next557, %print_list_body535 ], [ 1, %print_list_value542.peel ]
  %print_list_comma_call543 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base545 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot546 = getelementptr inbounds ptr, ptr %list_value_base_slot_base545, i64 %7
  %list_value_base547 = load ptr, ptr %list_value_base_slot546, align 8
  %24 = sext i32 %storemerge51875324 to i64
  %list_value_ptr548 = getelementptr inbounds double, ptr %list_value_base547, i64 %24
  %list_value553 = load double, ptr %list_value_ptr548, align 8
  %print_inline_number_call555 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value553)
  %print_list_next557 = add nuw i32 %storemerge51875324, 1
  %print_list_keep_going538 = icmp ult i32 %print_list_next557, %list_len532
  br i1 %print_list_keep_going538, label %print_list_body535, label %print_list_after536, !llvm.loop !2

print_list_after536:                              ; preds = %print_list_body535, %print_list_value542.peel, %insert_after_shift434
  %puts5188 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  %list_length_ptr_base678 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr679 = getelementptr inbounds i32, ptr %list_length_ptr_base678, i64 %7
  %list_len680 = load i32, ptr %list_length_ptr679, align 4
  %list_capacity_ptr_base713 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr714 = getelementptr inbounds i32, ptr %list_capacity_ptr_base713, i64 %7
  %list_capacity715 = load i32, ptr %list_capacity_ptr714, align 4
  %list_needs_growth716.not = icmp ult i32 %list_len680, %list_capacity715
  br i1 %list_needs_growth716.not, label %insert_after_shift734, label %list_grow717

list_grow717:                                     ; preds = %print_list_after536
  %list_capacity_doubled719 = shl i32 %list_capacity715, 1
  %list_required_capacity720 = add i32 %list_len680, 1
  %list_new_capacity722 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled719, i32 %list_required_capacity720)
  %list_value_bytes723 = shl i32 %list_new_capacity722, 3
  %list_tag_bytes724 = shl i32 %list_new_capacity722, 2
  %list_value_base_slot_base725 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot726 = getelementptr inbounds ptr, ptr %list_value_base_slot_base725, i64 %7
  %list_tag_base_slot_base727 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot728 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base727, i64 %7
  %old_list_values729 = load ptr, ptr %list_value_base_slot726, align 8
  %old_list_tags730 = load ptr, ptr %list_tag_base_slot728, align 8
  %new_list_values731 = tail call ptr @realloc(ptr %old_list_values729, i32 %list_value_bytes723)
  %new_list_tags732 = tail call ptr @realloc(ptr %old_list_tags730, i32 %list_tag_bytes724)
  store ptr %new_list_values731, ptr %list_value_base_slot726, align 8
  store ptr %new_list_tags732, ptr %list_tag_base_slot728, align 8
  store i32 %list_new_capacity722, ptr %list_capacity_ptr714, align 4
  br label %insert_after_shift734

insert_after_shift734:                            ; preds = %print_list_after536, %list_grow717
  %list_value_base_slot_base768 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot769 = getelementptr inbounds ptr, ptr %list_value_base_slot_base768, i64 %7
  %list_value_base770 = load ptr, ptr %list_value_base_slot769, align 8
  %25 = sext i32 %list_len680 to i64
  %list_value_ptr771 = getelementptr inbounds double, ptr %list_value_base770, i64 %25
  %list_tag_base_slot_base772 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot773 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base772, i64 %7
  %list_tag_base774 = load ptr, ptr %list_tag_base_slot773, align 8
  %list_tag_ptr775 = getelementptr inbounds i32, ptr %list_tag_base774, i64 %25
  store double 3.000000e+01, ptr %list_value_ptr771, align 8
  store i32 0, ptr %list_tag_ptr775, align 4
  %list_len_inc776 = add i32 %list_len680, 1
  store i32 %list_len_inc776, ptr %list_length_ptr679, align 4
  %putchar5199 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base830 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr831 = getelementptr inbounds i32, ptr %list_length_ptr_base830, i64 %7
  %list_len832 = load i32, ptr %list_length_ptr831, align 4
  %print_list_keep_going8385325.not = icmp eq i32 %list_len832, 0
  br i1 %print_list_keep_going8385325.not, label %print_list_after836, label %print_list_value842.peel

print_list_value842.peel:                         ; preds = %insert_after_shift734
  %list_value_base_slot_base845.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot846.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base845.peel, i64 %7
  %list_value_base847.peel = load ptr, ptr %list_value_base_slot846.peel, align 8
  %list_value853.peel = load double, ptr %list_value_base847.peel, align 8
  %print_inline_number_call855.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value853.peel)
  %print_list_keep_going838.peel.not = icmp eq i32 %list_len832, 1
  br i1 %print_list_keep_going838.peel.not, label %print_list_after836, label %print_list_body835

print_list_body835:                               ; preds = %print_list_value842.peel, %print_list_body835
  %storemerge52005326 = phi i32 [ %print_list_next857, %print_list_body835 ], [ 1, %print_list_value842.peel ]
  %print_list_comma_call843 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base845 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot846 = getelementptr inbounds ptr, ptr %list_value_base_slot_base845, i64 %7
  %list_value_base847 = load ptr, ptr %list_value_base_slot846, align 8
  %26 = sext i32 %storemerge52005326 to i64
  %list_value_ptr848 = getelementptr inbounds double, ptr %list_value_base847, i64 %26
  %list_value853 = load double, ptr %list_value_ptr848, align 8
  %print_inline_number_call855 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value853)
  %print_list_next857 = add nuw i32 %storemerge52005326, 1
  %print_list_keep_going838 = icmp ult i32 %print_list_next857, %list_len832
  br i1 %print_list_keep_going838, label %print_list_body835, label %print_list_after836, !llvm.loop !3

print_list_after836:                              ; preds = %print_list_body835, %print_list_value842.peel, %insert_after_shift734
  %puts5201 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  %list_id949 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id950 = add i32 %list_id949, 1
  store i32 %next_list_id950, ptr @pyib_next_list_id, align 4
  %list_table_capacity951 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth952.not = icmp ult i32 %list_id949, %list_table_capacity951
  br i1 %list_table_needs_growth952.not, label %list_table_grow_after954, label %list_table_grow953

list_table_grow953:                               ; preds = %print_list_after836
  %list_table_is_empty955 = icmp eq i32 %list_table_capacity951, 0
  %list_table_doubled956 = shl i32 %list_table_capacity951, 1
  %list_table_new_capacity957 = select i1 %list_table_is_empty955, i32 256, i32 %list_table_doubled956
  %list_table_ptr_bytes958 = shl i32 %list_table_new_capacity957, 3
  %list_table_i32_bytes959 = shl i32 %list_table_new_capacity957, 2
  %list_table_old960 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new961 = tail call ptr @realloc(ptr %list_table_old960, i32 %list_table_ptr_bytes958)
  store ptr %list_table_new961, ptr @pyib_list_value_ptrs, align 8
  %list_table_old962 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new963 = tail call ptr @realloc(ptr %list_table_old962, i32 %list_table_ptr_bytes958)
  store ptr %list_table_new963, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old964 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new965 = tail call ptr @realloc(ptr %list_table_old964, i32 %list_table_i32_bytes959)
  store ptr %list_table_new965, ptr @pyib_list_lengths, align 8
  %list_table_old966 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new967 = tail call ptr @realloc(ptr %list_table_old966, i32 %list_table_i32_bytes959)
  store ptr %list_table_new967, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity957, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after954

list_table_grow_after954:                         ; preds = %list_table_grow953, %print_list_after836
  %list_length_ptr_base968 = load ptr, ptr @pyib_list_lengths, align 8
  %27 = sext i32 %list_id949 to i64
  %list_length_ptr969 = getelementptr inbounds i32, ptr %list_length_ptr_base968, i64 %27
  store i32 0, ptr %list_length_ptr969, align 4
  %list_capacity_ptr_base970 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr971 = getelementptr inbounds i32, ptr %list_capacity_ptr_base970, i64 %27
  store i32 8, ptr %list_capacity_ptr971, align 4
  %list_values_alloc972 = tail call ptr @malloc(i32 64)
  %list_tags_alloc973 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base974 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot975 = getelementptr inbounds ptr, ptr %list_value_base_slot_base974, i64 %27
  %list_tag_base_slot_base976 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot977 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base976, i64 %27
  store ptr %list_values_alloc972, ptr %list_value_base_slot975, align 8
  store ptr %list_tags_alloc973, ptr %list_tag_base_slot977, align 8
  %list_id983 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id984 = add i32 %list_id983, 1
  store i32 %next_list_id984, ptr @pyib_next_list_id, align 4
  %list_table_capacity985 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth986.not = icmp ult i32 %list_id983, %list_table_capacity985
  br i1 %list_table_needs_growth986.not, label %list_table_grow_after988, label %list_table_grow987

list_table_grow987:                               ; preds = %list_table_grow_after954
  %list_table_is_empty989 = icmp eq i32 %list_table_capacity985, 0
  %list_table_doubled990 = shl i32 %list_table_capacity985, 1
  %list_table_new_capacity991 = select i1 %list_table_is_empty989, i32 256, i32 %list_table_doubled990
  %list_table_ptr_bytes992 = shl i32 %list_table_new_capacity991, 3
  %list_table_i32_bytes993 = shl i32 %list_table_new_capacity991, 2
  %list_table_new995 = tail call ptr @realloc(ptr %list_value_base_slot_base974, i32 %list_table_ptr_bytes992)
  store ptr %list_table_new995, ptr @pyib_list_value_ptrs, align 8
  %list_table_old996 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new997 = tail call ptr @realloc(ptr %list_table_old996, i32 %list_table_ptr_bytes992)
  store ptr %list_table_new997, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old998 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new999 = tail call ptr @realloc(ptr %list_table_old998, i32 %list_table_i32_bytes993)
  store ptr %list_table_new999, ptr @pyib_list_lengths, align 8
  %list_table_old1000 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1001 = tail call ptr @realloc(ptr %list_table_old1000, i32 %list_table_i32_bytes993)
  store ptr %list_table_new1001, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity991, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after988

list_table_grow_after988:                         ; preds = %list_table_grow987, %list_table_grow_after954
  %list_length_ptr_base1002 = load ptr, ptr @pyib_list_lengths, align 8
  %28 = sext i32 %list_id983 to i64
  %list_length_ptr1003 = getelementptr inbounds i32, ptr %list_length_ptr_base1002, i64 %28
  store i32 0, ptr %list_length_ptr1003, align 4
  %list_capacity_ptr_base1004 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1005 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1004, i64 %28
  store i32 8, ptr %list_capacity_ptr1005, align 4
  %list_values_alloc1006 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1007 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1008 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1009 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1008, i64 %28
  %list_tag_base_slot_base1010 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1011 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1010, i64 %28
  store ptr %list_values_alloc1006, ptr %list_value_base_slot1009, align 8
  store ptr %list_tags_alloc1007, ptr %list_tag_base_slot1011, align 8
  %list_length_ptr_base1014 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1015 = getelementptr inbounds i32, ptr %list_length_ptr_base1014, i64 %28
  %list_len1016 = load i32, ptr %list_length_ptr1015, align 4
  %list_capacity_ptr_base1018 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1019 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1018, i64 %28
  %list_capacity1020 = load i32, ptr %list_capacity_ptr1019, align 4
  %list_needs_growth1021.not = icmp ult i32 %list_len1016, %list_capacity1020
  br i1 %list_needs_growth1021.not, label %list_grow_after1023, label %list_grow1022

list_grow1022:                                    ; preds = %list_table_grow_after988
  %list_capacity_doubled1024 = shl i32 %list_capacity1020, 1
  %list_required_capacity1025 = add i32 %list_len1016, 1
  %list_new_capacity1027 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1024, i32 %list_required_capacity1025)
  %list_value_bytes1028 = shl i32 %list_new_capacity1027, 3
  %list_tag_bytes1029 = shl i32 %list_new_capacity1027, 2
  %old_list_values1034 = load ptr, ptr %list_value_base_slot1009, align 8
  %new_list_values1036 = tail call ptr @realloc(ptr %old_list_values1034, i32 %list_value_bytes1028)
  %new_list_tags1037 = tail call ptr @realloc(ptr %list_tags_alloc1007, i32 %list_tag_bytes1029)
  store ptr %new_list_values1036, ptr %list_value_base_slot1009, align 8
  store ptr %new_list_tags1037, ptr %list_tag_base_slot1011, align 8
  store i32 %list_new_capacity1027, ptr %list_capacity_ptr1019, align 4
  br label %list_grow_after1023

list_grow_after1023:                              ; preds = %list_grow1022, %list_table_grow_after988
  %list_value_base_slot_base1039 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1040 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1039, i64 %28
  %list_value_base1041 = load ptr, ptr %list_value_base_slot1040, align 8
  %29 = sext i32 %list_len1016 to i64
  %list_value_ptr1042 = getelementptr inbounds double, ptr %list_value_base1041, i64 %29
  %list_tag_base_slot_base1043 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1044 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1043, i64 %28
  %list_tag_base1045 = load ptr, ptr %list_tag_base_slot1044, align 8
  %list_tag_ptr1046 = getelementptr inbounds i32, ptr %list_tag_base1045, i64 %29
  store double 1.000000e+01, ptr %list_value_ptr1042, align 8
  store i32 0, ptr %list_tag_ptr1046, align 4
  %list_len_inc1047 = add i32 %list_len1016, 1
  store i32 %list_len_inc1047, ptr %list_length_ptr1015, align 4
  %list_length_ptr_base1049 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1050 = getelementptr inbounds i32, ptr %list_length_ptr_base1049, i64 %28
  %list_len1051 = load i32, ptr %list_length_ptr1050, align 4
  %list_capacity_ptr_base1053 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1054 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1053, i64 %28
  %list_capacity1055 = load i32, ptr %list_capacity_ptr1054, align 4
  %list_needs_growth1056.not = icmp ult i32 %list_len1051, %list_capacity1055
  br i1 %list_needs_growth1056.not, label %list_grow_after1058, label %list_grow1057

list_grow1057:                                    ; preds = %list_grow_after1023
  %list_capacity_doubled1059 = shl i32 %list_capacity1055, 1
  %list_required_capacity1060 = add i32 %list_len1051, 1
  %list_new_capacity1062 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1059, i32 %list_required_capacity1060)
  %list_value_bytes1063 = shl i32 %list_new_capacity1062, 3
  %list_tag_bytes1064 = shl i32 %list_new_capacity1062, 2
  %old_list_values1069 = load ptr, ptr %list_value_base_slot1040, align 8
  %old_list_tags1070 = load ptr, ptr %list_tag_base_slot1044, align 8
  %new_list_values1071 = tail call ptr @realloc(ptr %old_list_values1069, i32 %list_value_bytes1063)
  %new_list_tags1072 = tail call ptr @realloc(ptr %old_list_tags1070, i32 %list_tag_bytes1064)
  store ptr %new_list_values1071, ptr %list_value_base_slot1040, align 8
  store ptr %new_list_tags1072, ptr %list_tag_base_slot1044, align 8
  store i32 %list_new_capacity1062, ptr %list_capacity_ptr1054, align 4
  br label %list_grow_after1058

list_grow_after1058:                              ; preds = %list_grow1057, %list_grow_after1023
  %list_value_base_slot_base1074 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1075 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1074, i64 %28
  %list_value_base1076 = load ptr, ptr %list_value_base_slot1075, align 8
  %30 = sext i32 %list_len1051 to i64
  %list_value_ptr1077 = getelementptr inbounds double, ptr %list_value_base1076, i64 %30
  %list_tag_base_slot_base1078 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1079 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1078, i64 %28
  %list_tag_base1080 = load ptr, ptr %list_tag_base_slot1079, align 8
  %list_tag_ptr1081 = getelementptr inbounds i32, ptr %list_tag_base1080, i64 %30
  store double 2.000000e+01, ptr %list_value_ptr1077, align 8
  store i32 0, ptr %list_tag_ptr1081, align 4
  %list_len_inc1082 = add i32 %list_len1051, 1
  store i32 %list_len_inc1082, ptr %list_length_ptr1050, align 4
  %list_length_ptr_base1084 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1085 = getelementptr inbounds i32, ptr %list_length_ptr_base1084, i64 %28
  %list_len1086 = load i32, ptr %list_length_ptr1085, align 4
  %list_capacity_ptr_base1088 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1089 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1088, i64 %28
  %list_capacity1090 = load i32, ptr %list_capacity_ptr1089, align 4
  %list_needs_growth1091.not = icmp ult i32 %list_len1086, %list_capacity1090
  br i1 %list_needs_growth1091.not, label %list_grow_after1093, label %list_grow1092

list_grow1092:                                    ; preds = %list_grow_after1058
  %list_capacity_doubled1094 = shl i32 %list_capacity1090, 1
  %list_required_capacity1095 = add i32 %list_len1086, 1
  %list_new_capacity1097 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1094, i32 %list_required_capacity1095)
  %list_value_bytes1098 = shl i32 %list_new_capacity1097, 3
  %list_tag_bytes1099 = shl i32 %list_new_capacity1097, 2
  %old_list_values1104 = load ptr, ptr %list_value_base_slot1075, align 8
  %old_list_tags1105 = load ptr, ptr %list_tag_base_slot1079, align 8
  %new_list_values1106 = tail call ptr @realloc(ptr %old_list_values1104, i32 %list_value_bytes1098)
  %new_list_tags1107 = tail call ptr @realloc(ptr %old_list_tags1105, i32 %list_tag_bytes1099)
  store ptr %new_list_values1106, ptr %list_value_base_slot1075, align 8
  store ptr %new_list_tags1107, ptr %list_tag_base_slot1079, align 8
  store i32 %list_new_capacity1097, ptr %list_capacity_ptr1089, align 4
  br label %list_grow_after1093

list_grow_after1093:                              ; preds = %list_grow1092, %list_grow_after1058
  %list_value_base_slot_base1109 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1110 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1109, i64 %28
  %list_value_base1111 = load ptr, ptr %list_value_base_slot1110, align 8
  %31 = sext i32 %list_len1086 to i64
  %list_value_ptr1112 = getelementptr inbounds double, ptr %list_value_base1111, i64 %31
  %list_tag_base_slot_base1113 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1114 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1113, i64 %28
  %list_tag_base1115 = load ptr, ptr %list_tag_base_slot1114, align 8
  %list_tag_ptr1116 = getelementptr inbounds i32, ptr %list_tag_base1115, i64 %31
  store double 3.000000e+01, ptr %list_value_ptr1112, align 8
  store i32 0, ptr %list_tag_ptr1116, align 4
  %list_len_inc1117 = add i32 %list_len1086, 1
  store i32 %list_len_inc1117, ptr %list_length_ptr1085, align 4
  %list_length_ptr_base1119 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1120 = getelementptr inbounds i32, ptr %list_length_ptr_base1119, i64 %28
  %list_len1121 = load i32, ptr %list_length_ptr1120, align 4
  %list_capacity_ptr_base1123 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1124 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1123, i64 %28
  %list_capacity1125 = load i32, ptr %list_capacity_ptr1124, align 4
  %list_needs_growth1126.not = icmp ult i32 %list_len1121, %list_capacity1125
  br i1 %list_needs_growth1126.not, label %list_grow_after1128, label %list_grow1127

list_grow1127:                                    ; preds = %list_grow_after1093
  %list_capacity_doubled1129 = shl i32 %list_capacity1125, 1
  %list_required_capacity1130 = add i32 %list_len1121, 1
  %list_new_capacity1132 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1129, i32 %list_required_capacity1130)
  %list_value_bytes1133 = shl i32 %list_new_capacity1132, 3
  %list_tag_bytes1134 = shl i32 %list_new_capacity1132, 2
  %old_list_values1139 = load ptr, ptr %list_value_base_slot1110, align 8
  %old_list_tags1140 = load ptr, ptr %list_tag_base_slot1114, align 8
  %new_list_values1141 = tail call ptr @realloc(ptr %old_list_values1139, i32 %list_value_bytes1133)
  %new_list_tags1142 = tail call ptr @realloc(ptr %old_list_tags1140, i32 %list_tag_bytes1134)
  store ptr %new_list_values1141, ptr %list_value_base_slot1110, align 8
  store ptr %new_list_tags1142, ptr %list_tag_base_slot1114, align 8
  store i32 %list_new_capacity1132, ptr %list_capacity_ptr1124, align 4
  br label %list_grow_after1128

list_grow_after1128:                              ; preds = %list_grow1127, %list_grow_after1093
  %list_value_base_slot_base1144 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1145 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1144, i64 %28
  %list_value_base1146 = load ptr, ptr %list_value_base_slot1145, align 8
  %32 = sext i32 %list_len1121 to i64
  %list_value_ptr1147 = getelementptr inbounds double, ptr %list_value_base1146, i64 %32
  %list_tag_base_slot_base1148 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1149 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1148, i64 %28
  %list_tag_base1150 = load ptr, ptr %list_tag_base_slot1149, align 8
  %list_tag_ptr1151 = getelementptr inbounds i32, ptr %list_tag_base1150, i64 %32
  store double 4.000000e+01, ptr %list_value_ptr1147, align 8
  store i32 0, ptr %list_tag_ptr1151, align 4
  %list_len_inc1152 = add i32 %list_len1121, 1
  store i32 %list_len_inc1152, ptr %list_length_ptr1120, align 4
  %list_length_ptr_base1154 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1155 = getelementptr inbounds i32, ptr %list_length_ptr_base1154, i64 %28
  %list_len1156 = load i32, ptr %list_length_ptr1155, align 4
  %list_capacity_ptr_base1158 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1159 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1158, i64 %28
  %list_capacity1160 = load i32, ptr %list_capacity_ptr1159, align 4
  %list_needs_growth1161.not = icmp ult i32 %list_len1156, %list_capacity1160
  br i1 %list_needs_growth1161.not, label %list_grow_after1163, label %list_grow1162

list_grow1162:                                    ; preds = %list_grow_after1128
  %list_capacity_doubled1164 = shl i32 %list_capacity1160, 1
  %list_required_capacity1165 = add i32 %list_len1156, 1
  %list_new_capacity1167 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1164, i32 %list_required_capacity1165)
  %list_value_bytes1168 = shl i32 %list_new_capacity1167, 3
  %list_tag_bytes1169 = shl i32 %list_new_capacity1167, 2
  %old_list_values1174 = load ptr, ptr %list_value_base_slot1145, align 8
  %old_list_tags1175 = load ptr, ptr %list_tag_base_slot1149, align 8
  %new_list_values1176 = tail call ptr @realloc(ptr %old_list_values1174, i32 %list_value_bytes1168)
  %new_list_tags1177 = tail call ptr @realloc(ptr %old_list_tags1175, i32 %list_tag_bytes1169)
  store ptr %new_list_values1176, ptr %list_value_base_slot1145, align 8
  store ptr %new_list_tags1177, ptr %list_tag_base_slot1149, align 8
  store i32 %list_new_capacity1167, ptr %list_capacity_ptr1159, align 4
  br label %list_grow_after1163

list_grow_after1163:                              ; preds = %list_grow1162, %list_grow_after1128
  %list_value_base_slot_base1179 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1180 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1179, i64 %28
  %list_value_base1181 = load ptr, ptr %list_value_base_slot1180, align 8
  %33 = sext i32 %list_len1156 to i64
  %list_value_ptr1182 = getelementptr inbounds double, ptr %list_value_base1181, i64 %33
  %list_tag_base_slot_base1183 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1184 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1183, i64 %28
  %list_tag_base1185 = load ptr, ptr %list_tag_base_slot1184, align 8
  %list_tag_ptr1186 = getelementptr inbounds i32, ptr %list_tag_base1185, i64 %33
  store double 5.000000e+01, ptr %list_value_ptr1182, align 8
  store i32 0, ptr %list_tag_ptr1186, align 4
  %list_len_inc1187 = add i32 %list_len1156, 1
  store i32 %list_len_inc1187, ptr %list_length_ptr1155, align 4
  %list_length_ptr_base1205 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1206 = getelementptr inbounds i32, ptr %list_length_ptr_base1205, i64 %28
  %list_len1207 = load i32, ptr %list_length_ptr1206, align 4
  %list_extend_keep_going12135327.not = icmp eq i32 %list_len1207, 0
  br i1 %list_extend_keep_going12135327.not, label %list_extend_after1211, label %list_extend_body1210.lr.ph

list_extend_body1210.lr.ph:                       ; preds = %list_grow_after1163
  %34 = sext i32 %list_id949 to i64
  br label %list_extend_body1210

list_extend_body1210:                             ; preds = %list_extend_body1210.lr.ph, %list_grow_after1236
  %storemerge52045328 = phi i32 [ 0, %list_extend_body1210.lr.ph ], [ %list_extend_next1262, %list_grow_after1236 ]
  %list_value_base_slot_base1216 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1217 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1216, i64 %28
  %list_value_base1218 = load ptr, ptr %list_value_base_slot1217, align 8
  %35 = sext i32 %storemerge52045328 to i64
  %list_value_ptr1219 = getelementptr inbounds double, ptr %list_value_base1218, i64 %35
  %list_tag_base_slot_base1220 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1221 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1220, i64 %28
  %list_tag_base1222 = load ptr, ptr %list_tag_base_slot1221, align 8
  %list_tag_ptr1223 = getelementptr inbounds i32, ptr %list_tag_base1222, i64 %35
  %list_value1224 = load double, ptr %list_value_ptr1219, align 8
  %list_tag1225 = load i32, ptr %list_tag_ptr1223, align 4
  %list_length_ptr_base1227 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1228 = getelementptr inbounds i32, ptr %list_length_ptr_base1227, i64 %34
  %list_len1229 = load i32, ptr %list_length_ptr1228, align 4
  %list_capacity_ptr_base1231 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1232 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1231, i64 %34
  %list_capacity1233 = load i32, ptr %list_capacity_ptr1232, align 4
  %list_needs_growth1234.not = icmp ult i32 %list_len1229, %list_capacity1233
  br i1 %list_needs_growth1234.not, label %list_grow_after1236, label %list_grow1235

list_extend_after1211:                            ; preds = %list_grow_after1236, %list_grow_after1163
  %list_length_ptr_base1305 = load ptr, ptr @pyib_list_lengths, align 8
  %36 = sext i32 %list_id949 to i64
  %list_length_ptr1306 = getelementptr inbounds i32, ptr %list_length_ptr_base1305, i64 %36
  %list_len1307 = load i32, ptr %list_length_ptr1306, align 4
  %list_value_base_slot_base1309 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1310 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1309, i64 %36
  %list_value_base1311 = load ptr, ptr %list_value_base_slot1310, align 8
  %list_tag_base_slot_base1313 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1314 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1313, i64 %36
  %list_tag_base1315 = load ptr, ptr %list_tag_base_slot1314, align 8
  %list_value1317 = load double, ptr %list_value_base1311, align 8
  %list_tag1318 = load i32, ptr %list_tag_base1315, align 4
  %pop_idx_next_len = add i32 %list_len1307, -1
  %pop_idx_shift_keep_going5329.not = icmp eq i32 %pop_idx_next_len, 0
  br i1 %pop_idx_shift_keep_going5329.not, label %pop_idx_shift_after, label %pop_idx_shift_body.preheader

pop_idx_shift_body.preheader:                     ; preds = %list_extend_after1211
  %xtraiter3 = and i32 %pop_idx_next_len, 1
  %37 = icmp eq i32 %list_len1307, 2
  br i1 %37, label %pop_idx_shift_after.loopexit.unr-lcssa, label %pop_idx_shift_body.preheader.new

pop_idx_shift_body.preheader.new:                 ; preds = %pop_idx_shift_body.preheader
  %unroll_iter = and i32 %pop_idx_next_len, -2
  br label %pop_idx_shift_body

list_grow1235:                                    ; preds = %list_extend_body1210
  %list_capacity_doubled1237 = shl i32 %list_capacity1233, 1
  %list_required_capacity1238 = add i32 %list_len1229, 1
  %list_new_capacity1240 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1237, i32 %list_required_capacity1238)
  %list_value_bytes1241 = shl i32 %list_new_capacity1240, 3
  %list_tag_bytes1242 = shl i32 %list_new_capacity1240, 2
  %list_value_base_slot1244 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1216, i64 %34
  %list_tag_base_slot1246 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1220, i64 %34
  %old_list_values1247 = load ptr, ptr %list_value_base_slot1244, align 8
  %old_list_tags1248 = load ptr, ptr %list_tag_base_slot1246, align 8
  %new_list_values1249 = tail call ptr @realloc(ptr %old_list_values1247, i32 %list_value_bytes1241)
  %new_list_tags1250 = tail call ptr @realloc(ptr %old_list_tags1248, i32 %list_tag_bytes1242)
  store ptr %new_list_values1249, ptr %list_value_base_slot1244, align 8
  store ptr %new_list_tags1250, ptr %list_tag_base_slot1246, align 8
  store i32 %list_new_capacity1240, ptr %list_capacity_ptr1232, align 4
  br label %list_grow_after1236

list_grow_after1236:                              ; preds = %list_grow1235, %list_extend_body1210
  %list_value_base_slot_base1252 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1253 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1252, i64 %34
  %list_value_base1254 = load ptr, ptr %list_value_base_slot1253, align 8
  %38 = sext i32 %list_len1229 to i64
  %list_value_ptr1255 = getelementptr inbounds double, ptr %list_value_base1254, i64 %38
  %list_tag_base_slot_base1256 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1257 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1256, i64 %34
  %list_tag_base1258 = load ptr, ptr %list_tag_base_slot1257, align 8
  %list_tag_ptr1259 = getelementptr inbounds i32, ptr %list_tag_base1258, i64 %38
  store double %list_value1224, ptr %list_value_ptr1255, align 8
  store i32 %list_tag1225, ptr %list_tag_ptr1259, align 4
  %list_len_inc1260 = add i32 %list_len1229, 1
  store i32 %list_len_inc1260, ptr %list_length_ptr1228, align 4
  %list_extend_next1262 = add nuw i32 %storemerge52045328, 1
  %list_extend_keep_going1213 = icmp ult i32 %list_extend_next1262, %list_len1207
  br i1 %list_extend_keep_going1213, label %list_extend_body1210, label %list_extend_after1211

pop_idx_shift_body:                               ; preds = %pop_idx_shift_body, %pop_idx_shift_body.preheader.new
  %storemerge52055330 = phi i32 [ 0, %pop_idx_shift_body.preheader.new ], [ %pop_idx_shift_src.1, %pop_idx_shift_body ]
  %niter = phi i32 [ 0, %pop_idx_shift_body.preheader.new ], [ %niter.next.1, %pop_idx_shift_body ]
  %pop_idx_shift_src = or disjoint i32 %storemerge52055330, 1
  %list_value_base1323 = load ptr, ptr %list_value_base_slot1310, align 8
  %39 = sext i32 %pop_idx_shift_src to i64
  %list_value_ptr1324 = getelementptr inbounds double, ptr %list_value_base1323, i64 %39
  %list_tag_base1327 = load ptr, ptr %list_tag_base_slot1314, align 8
  %list_tag_ptr1328 = getelementptr inbounds i32, ptr %list_tag_base1327, i64 %39
  %list_value1329 = load double, ptr %list_value_ptr1324, align 8
  %list_tag1330 = load i32, ptr %list_tag_ptr1328, align 4
  %40 = sext i32 %storemerge52055330 to i64
  %list_value_ptr1335 = getelementptr inbounds double, ptr %list_value_base1323, i64 %40
  %list_tag_ptr1339 = getelementptr inbounds i32, ptr %list_tag_base1327, i64 %40
  store double %list_value1329, ptr %list_value_ptr1335, align 8
  store i32 %list_tag1330, ptr %list_tag_ptr1339, align 4
  %pop_idx_shift_src.1 = add nuw i32 %storemerge52055330, 2
  %list_value_base1323.1 = load ptr, ptr %list_value_base_slot1310, align 8
  %41 = sext i32 %pop_idx_shift_src.1 to i64
  %list_value_ptr1324.1 = getelementptr inbounds double, ptr %list_value_base1323.1, i64 %41
  %list_tag_base1327.1 = load ptr, ptr %list_tag_base_slot1314, align 8
  %list_tag_ptr1328.1 = getelementptr inbounds i32, ptr %list_tag_base1327.1, i64 %41
  %list_value1329.1 = load double, ptr %list_value_ptr1324.1, align 8
  %list_tag1330.1 = load i32, ptr %list_tag_ptr1328.1, align 4
  %42 = sext i32 %pop_idx_shift_src to i64
  %list_value_ptr1335.1 = getelementptr inbounds double, ptr %list_value_base1323.1, i64 %42
  %list_tag_ptr1339.1 = getelementptr inbounds i32, ptr %list_tag_base1327.1, i64 %42
  store double %list_value1329.1, ptr %list_value_ptr1335.1, align 8
  store i32 %list_tag1330.1, ptr %list_tag_ptr1339.1, align 4
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %pop_idx_shift_after.loopexit.unr-lcssa, label %pop_idx_shift_body

pop_idx_shift_after.loopexit.unr-lcssa:           ; preds = %pop_idx_shift_body, %pop_idx_shift_body.preheader
  %storemerge52055330.unr = phi i32 [ 0, %pop_idx_shift_body.preheader ], [ %pop_idx_shift_src.1, %pop_idx_shift_body ]
  %lcmp.mod4.not = icmp eq i32 %xtraiter3, 0
  br i1 %lcmp.mod4.not, label %pop_idx_shift_after, label %pop_idx_shift_body.epil

pop_idx_shift_body.epil:                          ; preds = %pop_idx_shift_after.loopexit.unr-lcssa
  %pop_idx_shift_src.epil = add nuw i32 %storemerge52055330.unr, 1
  %list_value_base1323.epil = load ptr, ptr %list_value_base_slot1310, align 8
  %43 = sext i32 %pop_idx_shift_src.epil to i64
  %list_value_ptr1324.epil = getelementptr inbounds double, ptr %list_value_base1323.epil, i64 %43
  %list_tag_base1327.epil = load ptr, ptr %list_tag_base_slot1314, align 8
  %list_tag_ptr1328.epil = getelementptr inbounds i32, ptr %list_tag_base1327.epil, i64 %43
  %list_value1329.epil = load double, ptr %list_value_ptr1324.epil, align 8
  %list_tag1330.epil = load i32, ptr %list_tag_ptr1328.epil, align 4
  %44 = sext i32 %storemerge52055330.unr to i64
  %list_value_ptr1335.epil = getelementptr inbounds double, ptr %list_value_base1323.epil, i64 %44
  %list_tag_ptr1339.epil = getelementptr inbounds i32, ptr %list_tag_base1327.epil, i64 %44
  store double %list_value1329.epil, ptr %list_value_ptr1335.epil, align 8
  store i32 %list_tag1330.epil, ptr %list_tag_ptr1339.epil, align 4
  br label %pop_idx_shift_after

pop_idx_shift_after:                              ; preds = %pop_idx_shift_body.epil, %pop_idx_shift_after.loopexit.unr-lcssa, %list_extend_after1211
  store i32 %pop_idx_next_len, ptr %list_length_ptr1306, align 4
  switch i32 %list_tag1318, label %print_number1368 [
    i32 1, label %print_bool1362
    i32 5, label %print_list1364
    i32 7, label %print_tuple1365
    i32 6, label %print_dict1366
    i32 4, label %print_string1363
    i32 10, label %print_none1367
  ]

print_bool1362:                                   ; preds = %pop_idx_shift_after
  %bool_true1381 = fcmp ueq double %list_value1317, 0.000000e+00
  br i1 %bool_true1381, label %print_false1383, label %print_true1382

print_string1363:                                 ; preds = %pop_idx_shift_after
  %string_id1386 = fptoui double %list_value1317 to i32
  %string_ptrs_base1387 = load ptr, ptr @pyib_string_ptrs, align 8
  %45 = sext i32 %string_id1386 to i64
  %string_ptr_slot1388 = getelementptr inbounds ptr, ptr %string_ptrs_base1387, i64 %45
  %string_ptr1389 = load ptr, ptr %string_ptr_slot1388, align 8
  %puts5207 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1389)
  br label %print_list1526

print_list1364:                                   ; preds = %pop_idx_shift_after
  %putchar5213 = tail call i32 @putchar(i32 91)
  %list_len_id1392 = fptoui double %list_value1317 to i32
  %list_length_ptr_base1393 = load ptr, ptr @pyib_list_lengths, align 8
  %46 = sext i32 %list_len_id1392 to i64
  %list_length_ptr1394 = getelementptr inbounds i32, ptr %list_length_ptr_base1393, i64 %46
  %list_len1395 = load i32, ptr %list_length_ptr1394, align 4
  %print_list_keep_going14015333.not = icmp eq i32 %list_len1395, 0
  br i1 %print_list_keep_going14015333.not, label %print_list_after1399, label %print_list_value1405.peel

print_list_value1405.peel:                        ; preds = %print_list1364
  %list_value_base_slot_base1408.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1409.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1408.peel, i64 %46
  %list_value_base1410.peel = load ptr, ptr %list_value_base_slot1409.peel, align 8
  %list_value1416.peel = load double, ptr %list_value_base1410.peel, align 8
  %print_inline_number_call1418.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1416.peel)
  %print_list_keep_going1401.peel.not = icmp eq i32 %list_len1395, 1
  br i1 %print_list_keep_going1401.peel.not, label %print_list_after1399, label %print_list_body1398

print_tuple1365:                                  ; preds = %pop_idx_shift_after
  %putchar5209 = tail call i32 @putchar(i32 40)
  %list_len_id1423 = fptoui double %list_value1317 to i32
  %list_length_ptr_base1424 = load ptr, ptr @pyib_list_lengths, align 8
  %47 = sext i32 %list_len_id1423 to i64
  %list_length_ptr1425 = getelementptr inbounds i32, ptr %list_length_ptr_base1424, i64 %47
  %list_len1426 = load i32, ptr %list_length_ptr1425, align 4
  %cond = icmp eq i32 %list_len1426, 0
  br i1 %cond, label %print_tuple_close1453, label %print_list_value1436.peel

print_list_value1436.peel:                        ; preds = %print_tuple1365
  %list_value_base_slot_base1439.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1440.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1439.peel, i64 %47
  %list_value_base1441.peel = load ptr, ptr %list_value_base_slot1440.peel, align 8
  %list_value1447.peel = load double, ptr %list_value_base1441.peel, align 8
  %print_inline_number_call1449.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1447.peel)
  %cond5405 = icmp eq i32 %list_len1426, 1
  br i1 %cond5405, label %print_tuple_single_comma1452, label %print_list_body1429

print_dict1366:                                   ; preds = %pop_idx_shift_after
  %putchar5208 = tail call i32 @putchar(i32 123)
  unreachable

print_none1367:                                   ; preds = %pop_idx_shift_after
  %puts5206 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.291)
  br label %print_list1526

print_number1368:                                 ; preds = %pop_idx_shift_after
  %print_number_call1501 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double %list_value1317)
  br label %print_list1526

print_true1382:                                   ; preds = %print_bool1362
  %puts5217 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.295)
  br label %print_list1526

print_false1383:                                  ; preds = %print_bool1362
  %puts5216 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.294)
  br label %print_list1526

print_list_body1398:                              ; preds = %print_list_value1405.peel, %print_list_body1398
  %storemerge52145334 = phi i32 [ %print_list_next1420, %print_list_body1398 ], [ 1, %print_list_value1405.peel ]
  %print_list_comma_call1406 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base1408 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1409 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1408, i64 %46
  %list_value_base1410 = load ptr, ptr %list_value_base_slot1409, align 8
  %48 = sext i32 %storemerge52145334 to i64
  %list_value_ptr1411 = getelementptr inbounds double, ptr %list_value_base1410, i64 %48
  %list_value1416 = load double, ptr %list_value_ptr1411, align 8
  %print_inline_number_call1418 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1416)
  %print_list_next1420 = add nuw i32 %storemerge52145334, 1
  %print_list_keep_going1401 = icmp ult i32 %print_list_next1420, %list_len1395
  br i1 %print_list_keep_going1401, label %print_list_body1398, label %print_list_after1399, !llvm.loop !4

print_list_after1399:                             ; preds = %print_list_body1398, %print_list_value1405.peel, %print_list1364
  %puts5215 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  br label %print_list1526

print_list_body1429:                              ; preds = %print_list_value1436.peel, %print_list_body1429
  %storemerge52105332 = phi i32 [ %print_list_next1451, %print_list_body1429 ], [ 1, %print_list_value1436.peel ]
  %print_list_comma_call1437 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base1439 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1440 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1439, i64 %47
  %list_value_base1441 = load ptr, ptr %list_value_base_slot1440, align 8
  %49 = sext i32 %storemerge52105332 to i64
  %list_value_ptr1442 = getelementptr inbounds double, ptr %list_value_base1441, i64 %49
  %list_value1447 = load double, ptr %list_value_ptr1442, align 8
  %print_inline_number_call1449 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1447)
  %print_list_next1451 = add nuw i32 %storemerge52105332, 1
  %print_list_keep_going1432 = icmp ult i32 %print_list_next1451, %list_len1426
  br i1 %print_list_keep_going1432, label %print_list_body1429, label %print_tuple_close1453, !llvm.loop !5

print_tuple_single_comma1452:                     ; preds = %print_list_value1436.peel
  %putchar5211 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1453

print_tuple_close1453:                            ; preds = %print_list_body1429, %print_tuple1365, %print_tuple_single_comma1452
  %puts5212 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.292)
  br label %print_list1526

print_list1526:                                   ; preds = %print_true1382, %print_false1383, %print_string1363, %print_list_after1399, %print_tuple_close1453, %print_none1367, %print_number1368
  %putchar5225 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base1555 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1556 = getelementptr inbounds i32, ptr %list_length_ptr_base1555, i64 %36
  %list_len1557 = load i32, ptr %list_length_ptr1556, align 4
  %print_list_keep_going15635335.not = icmp eq i32 %list_len1557, 0
  br i1 %print_list_keep_going15635335.not, label %print_list_after1561, label %print_list_value1567.peel

print_list_value1567.peel:                        ; preds = %print_list1526
  %list_value_base_slot_base1570.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1571.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1570.peel, i64 %36
  %list_value_base1572.peel = load ptr, ptr %list_value_base_slot1571.peel, align 8
  %list_value1578.peel = load double, ptr %list_value_base1572.peel, align 8
  %print_inline_number_call1580.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1578.peel)
  %print_list_keep_going1563.peel.not = icmp eq i32 %list_len1557, 1
  br i1 %print_list_keep_going1563.peel.not, label %print_list_after1561, label %print_list_body1560

print_list_body1560:                              ; preds = %print_list_value1567.peel, %print_list_body1560
  %storemerge52265336 = phi i32 [ %print_list_next1582, %print_list_body1560 ], [ 1, %print_list_value1567.peel ]
  %print_list_comma_call1568 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base1570 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1571 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1570, i64 %36
  %list_value_base1572 = load ptr, ptr %list_value_base_slot1571, align 8
  %50 = sext i32 %storemerge52265336 to i64
  %list_value_ptr1573 = getelementptr inbounds double, ptr %list_value_base1572, i64 %50
  %list_value1578 = load double, ptr %list_value_ptr1573, align 8
  %print_inline_number_call1580 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1578)
  %print_list_next1582 = add nuw i32 %storemerge52265336, 1
  %print_list_keep_going1563 = icmp ult i32 %print_list_next1582, %list_len1557
  br i1 %print_list_keep_going1563, label %print_list_body1560, label %print_list_after1561, !llvm.loop !6

print_list_after1561:                             ; preds = %print_list_body1560, %print_list_value1567.peel, %print_list1526
  %puts5227 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  %list_length_ptr_base1708 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1709 = getelementptr inbounds i32, ptr %list_length_ptr_base1708, i64 %36
  %list_len1710 = load i32, ptr %list_length_ptr1709, align 4
  %list_value_base_slot_base1712 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1713 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1712, i64 %36
  %list_value_base1714 = load ptr, ptr %list_value_base_slot1713, align 8
  %list_value_ptr1715 = getelementptr inbounds double, ptr %list_value_base1714, i64 2
  %list_tag_base_slot_base1716 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1717 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1716, i64 %36
  %list_tag_base1718 = load ptr, ptr %list_tag_base_slot1717, align 8
  %list_tag_ptr1719 = getelementptr inbounds i32, ptr %list_tag_base1718, i64 2
  %list_value1720 = load double, ptr %list_value_ptr1715, align 8
  %list_tag1721 = load i32, ptr %list_tag_ptr1719, align 4
  %pop_idx_next_len1722 = add i32 %list_len1710, -1
  %pop_idx_shift_keep_going17285337 = icmp ugt i32 %pop_idx_next_len1722, 2
  br i1 %pop_idx_shift_keep_going17285337, label %pop_idx_shift_body1725.preheader, label %pop_idx_shift_after1726

pop_idx_shift_body1725.preheader:                 ; preds = %print_list_after1561
  %51 = add i32 %list_len1710, -3
  %xtraiter5 = and i32 %51, 1
  %52 = icmp eq i32 %list_len1710, 4
  br i1 %52, label %pop_idx_shift_after1726.loopexit.unr-lcssa, label %pop_idx_shift_body1725.preheader.new

pop_idx_shift_body1725.preheader.new:             ; preds = %pop_idx_shift_body1725.preheader
  %unroll_iter7 = and i32 %51, -2
  br label %pop_idx_shift_body1725

pop_idx_shift_body1725:                           ; preds = %pop_idx_shift_body1725, %pop_idx_shift_body1725.preheader.new
  %storemerge52305338 = phi i32 [ 2, %pop_idx_shift_body1725.preheader.new ], [ %pop_idx_shift_src1730.1, %pop_idx_shift_body1725 ]
  %niter8 = phi i32 [ 0, %pop_idx_shift_body1725.preheader.new ], [ %niter8.next.1, %pop_idx_shift_body1725 ]
  %pop_idx_shift_src1730 = or disjoint i32 %storemerge52305338, 1
  %list_value_base1734 = load ptr, ptr %list_value_base_slot1713, align 8
  %53 = sext i32 %pop_idx_shift_src1730 to i64
  %list_value_ptr1735 = getelementptr inbounds double, ptr %list_value_base1734, i64 %53
  %list_tag_base1738 = load ptr, ptr %list_tag_base_slot1717, align 8
  %list_tag_ptr1739 = getelementptr inbounds i32, ptr %list_tag_base1738, i64 %53
  %list_value1740 = load double, ptr %list_value_ptr1735, align 8
  %list_tag1741 = load i32, ptr %list_tag_ptr1739, align 4
  %54 = sext i32 %storemerge52305338 to i64
  %list_value_ptr1746 = getelementptr inbounds double, ptr %list_value_base1734, i64 %54
  %list_tag_ptr1750 = getelementptr inbounds i32, ptr %list_tag_base1738, i64 %54
  store double %list_value1740, ptr %list_value_ptr1746, align 8
  store i32 %list_tag1741, ptr %list_tag_ptr1750, align 4
  %pop_idx_shift_src1730.1 = add nuw i32 %storemerge52305338, 2
  %list_value_base1734.1 = load ptr, ptr %list_value_base_slot1713, align 8
  %55 = sext i32 %pop_idx_shift_src1730.1 to i64
  %list_value_ptr1735.1 = getelementptr inbounds double, ptr %list_value_base1734.1, i64 %55
  %list_tag_base1738.1 = load ptr, ptr %list_tag_base_slot1717, align 8
  %list_tag_ptr1739.1 = getelementptr inbounds i32, ptr %list_tag_base1738.1, i64 %55
  %list_value1740.1 = load double, ptr %list_value_ptr1735.1, align 8
  %list_tag1741.1 = load i32, ptr %list_tag_ptr1739.1, align 4
  %56 = sext i32 %pop_idx_shift_src1730 to i64
  %list_value_ptr1746.1 = getelementptr inbounds double, ptr %list_value_base1734.1, i64 %56
  %list_tag_ptr1750.1 = getelementptr inbounds i32, ptr %list_tag_base1738.1, i64 %56
  store double %list_value1740.1, ptr %list_value_ptr1746.1, align 8
  store i32 %list_tag1741.1, ptr %list_tag_ptr1750.1, align 4
  %niter8.next.1 = add i32 %niter8, 2
  %niter8.ncmp.1.not = icmp eq i32 %niter8.next.1, %unroll_iter7
  br i1 %niter8.ncmp.1.not, label %pop_idx_shift_after1726.loopexit.unr-lcssa, label %pop_idx_shift_body1725

pop_idx_shift_after1726.loopexit.unr-lcssa:       ; preds = %pop_idx_shift_body1725, %pop_idx_shift_body1725.preheader
  %storemerge52305338.unr = phi i32 [ 2, %pop_idx_shift_body1725.preheader ], [ %pop_idx_shift_src1730.1, %pop_idx_shift_body1725 ]
  %lcmp.mod6.not = icmp eq i32 %xtraiter5, 0
  br i1 %lcmp.mod6.not, label %pop_idx_shift_after1726, label %pop_idx_shift_body1725.epil

pop_idx_shift_body1725.epil:                      ; preds = %pop_idx_shift_after1726.loopexit.unr-lcssa
  %pop_idx_shift_src1730.epil = add nuw i32 %storemerge52305338.unr, 1
  %list_value_base1734.epil = load ptr, ptr %list_value_base_slot1713, align 8
  %57 = sext i32 %pop_idx_shift_src1730.epil to i64
  %list_value_ptr1735.epil = getelementptr inbounds double, ptr %list_value_base1734.epil, i64 %57
  %list_tag_base1738.epil = load ptr, ptr %list_tag_base_slot1717, align 8
  %list_tag_ptr1739.epil = getelementptr inbounds i32, ptr %list_tag_base1738.epil, i64 %57
  %list_value1740.epil = load double, ptr %list_value_ptr1735.epil, align 8
  %list_tag1741.epil = load i32, ptr %list_tag_ptr1739.epil, align 4
  %58 = sext i32 %storemerge52305338.unr to i64
  %list_value_ptr1746.epil = getelementptr inbounds double, ptr %list_value_base1734.epil, i64 %58
  %list_tag_ptr1750.epil = getelementptr inbounds i32, ptr %list_tag_base1738.epil, i64 %58
  store double %list_value1740.epil, ptr %list_value_ptr1746.epil, align 8
  store i32 %list_tag1741.epil, ptr %list_tag_ptr1750.epil, align 4
  br label %pop_idx_shift_after1726

pop_idx_shift_after1726:                          ; preds = %pop_idx_shift_body1725.epil, %pop_idx_shift_after1726.loopexit.unr-lcssa, %print_list_after1561
  store i32 %pop_idx_next_len1722, ptr %list_length_ptr1709, align 4
  switch i32 %list_tag1721, label %print_number1781 [
    i32 1, label %print_bool1775
    i32 5, label %print_list1777
    i32 7, label %print_tuple1778
    i32 6, label %print_dict1779
    i32 4, label %print_string1776
    i32 10, label %print_none1780
  ]

print_bool1775:                                   ; preds = %pop_idx_shift_after1726
  %bool_true1794 = fcmp ueq double %list_value1720, 0.000000e+00
  br i1 %bool_true1794, label %print_false1796, label %print_true1795

print_string1776:                                 ; preds = %pop_idx_shift_after1726
  %string_id1799 = fptoui double %list_value1720 to i32
  %string_ptrs_base1800 = load ptr, ptr @pyib_string_ptrs, align 8
  %59 = sext i32 %string_id1799 to i64
  %string_ptr_slot1801 = getelementptr inbounds ptr, ptr %string_ptrs_base1800, i64 %59
  %string_ptr1802 = load ptr, ptr %string_ptr_slot1801, align 8
  %puts5232 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1802)
  br label %print_list1939

print_list1777:                                   ; preds = %pop_idx_shift_after1726
  %putchar5238 = tail call i32 @putchar(i32 91)
  %list_len_id1805 = fptoui double %list_value1720 to i32
  %list_length_ptr_base1806 = load ptr, ptr @pyib_list_lengths, align 8
  %60 = sext i32 %list_len_id1805 to i64
  %list_length_ptr1807 = getelementptr inbounds i32, ptr %list_length_ptr_base1806, i64 %60
  %list_len1808 = load i32, ptr %list_length_ptr1807, align 4
  %print_list_keep_going18145341.not = icmp eq i32 %list_len1808, 0
  br i1 %print_list_keep_going18145341.not, label %print_list_after1812, label %print_list_value1818.peel

print_list_value1818.peel:                        ; preds = %print_list1777
  %list_value_base_slot_base1821.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1822.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1821.peel, i64 %60
  %list_value_base1823.peel = load ptr, ptr %list_value_base_slot1822.peel, align 8
  %list_value1829.peel = load double, ptr %list_value_base1823.peel, align 8
  %print_inline_number_call1831.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1829.peel)
  %print_list_keep_going1814.peel.not = icmp eq i32 %list_len1808, 1
  br i1 %print_list_keep_going1814.peel.not, label %print_list_after1812, label %print_list_body1811

print_tuple1778:                                  ; preds = %pop_idx_shift_after1726
  %putchar5234 = tail call i32 @putchar(i32 40)
  %list_len_id1836 = fptoui double %list_value1720 to i32
  %list_length_ptr_base1837 = load ptr, ptr @pyib_list_lengths, align 8
  %61 = sext i32 %list_len_id1836 to i64
  %list_length_ptr1838 = getelementptr inbounds i32, ptr %list_length_ptr_base1837, i64 %61
  %list_len1839 = load i32, ptr %list_length_ptr1838, align 4
  %cond5406 = icmp eq i32 %list_len1839, 0
  br i1 %cond5406, label %print_tuple_close1866, label %print_list_value1849.peel

print_list_value1849.peel:                        ; preds = %print_tuple1778
  %list_value_base_slot_base1852.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1853.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1852.peel, i64 %61
  %list_value_base1854.peel = load ptr, ptr %list_value_base_slot1853.peel, align 8
  %list_value1860.peel = load double, ptr %list_value_base1854.peel, align 8
  %print_inline_number_call1862.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1860.peel)
  %cond5407 = icmp eq i32 %list_len1839, 1
  br i1 %cond5407, label %print_tuple_single_comma1865, label %print_list_body1842

print_dict1779:                                   ; preds = %pop_idx_shift_after1726
  %putchar5233 = tail call i32 @putchar(i32 123)
  unreachable

print_none1780:                                   ; preds = %pop_idx_shift_after1726
  %puts5231 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.291)
  br label %print_list1939

print_number1781:                                 ; preds = %pop_idx_shift_after1726
  %print_number_call1914 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double %list_value1720)
  br label %print_list1939

print_true1795:                                   ; preds = %print_bool1775
  %puts5242 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.295)
  br label %print_list1939

print_false1796:                                  ; preds = %print_bool1775
  %puts5241 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.294)
  br label %print_list1939

print_list_body1811:                              ; preds = %print_list_value1818.peel, %print_list_body1811
  %storemerge52395342 = phi i32 [ %print_list_next1833, %print_list_body1811 ], [ 1, %print_list_value1818.peel ]
  %print_list_comma_call1819 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base1821 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1822 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1821, i64 %60
  %list_value_base1823 = load ptr, ptr %list_value_base_slot1822, align 8
  %62 = sext i32 %storemerge52395342 to i64
  %list_value_ptr1824 = getelementptr inbounds double, ptr %list_value_base1823, i64 %62
  %list_value1829 = load double, ptr %list_value_ptr1824, align 8
  %print_inline_number_call1831 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1829)
  %print_list_next1833 = add nuw i32 %storemerge52395342, 1
  %print_list_keep_going1814 = icmp ult i32 %print_list_next1833, %list_len1808
  br i1 %print_list_keep_going1814, label %print_list_body1811, label %print_list_after1812, !llvm.loop !7

print_list_after1812:                             ; preds = %print_list_body1811, %print_list_value1818.peel, %print_list1777
  %puts5240 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  br label %print_list1939

print_list_body1842:                              ; preds = %print_list_value1849.peel, %print_list_body1842
  %storemerge52355340 = phi i32 [ %print_list_next1864, %print_list_body1842 ], [ 1, %print_list_value1849.peel ]
  %print_list_comma_call1850 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base1852 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1853 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1852, i64 %61
  %list_value_base1854 = load ptr, ptr %list_value_base_slot1853, align 8
  %63 = sext i32 %storemerge52355340 to i64
  %list_value_ptr1855 = getelementptr inbounds double, ptr %list_value_base1854, i64 %63
  %list_value1860 = load double, ptr %list_value_ptr1855, align 8
  %print_inline_number_call1862 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1860)
  %print_list_next1864 = add nuw i32 %storemerge52355340, 1
  %print_list_keep_going1845 = icmp ult i32 %print_list_next1864, %list_len1839
  br i1 %print_list_keep_going1845, label %print_list_body1842, label %print_tuple_close1866, !llvm.loop !8

print_tuple_single_comma1865:                     ; preds = %print_list_value1849.peel
  %putchar5236 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1866

print_tuple_close1866:                            ; preds = %print_list_body1842, %print_tuple1778, %print_tuple_single_comma1865
  %puts5237 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.292)
  br label %print_list1939

print_list1939:                                   ; preds = %print_true1795, %print_false1796, %print_string1776, %print_list_after1812, %print_tuple_close1866, %print_none1780, %print_number1781
  %putchar5250 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base1968 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1969 = getelementptr inbounds i32, ptr %list_length_ptr_base1968, i64 %36
  %list_len1970 = load i32, ptr %list_length_ptr1969, align 4
  %print_list_keep_going19765343.not = icmp eq i32 %list_len1970, 0
  br i1 %print_list_keep_going19765343.not, label %print_list_after1974, label %print_list_value1980.peel

print_list_value1980.peel:                        ; preds = %print_list1939
  %list_value_base_slot_base1983.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1984.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base1983.peel, i64 %36
  %list_value_base1985.peel = load ptr, ptr %list_value_base_slot1984.peel, align 8
  %list_value1991.peel = load double, ptr %list_value_base1985.peel, align 8
  %print_inline_number_call1993.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1991.peel)
  %print_list_keep_going1976.peel.not = icmp eq i32 %list_len1970, 1
  br i1 %print_list_keep_going1976.peel.not, label %print_list_after1974, label %print_list_body1973

print_list_body1973:                              ; preds = %print_list_value1980.peel, %print_list_body1973
  %storemerge52515344 = phi i32 [ %print_list_next1995, %print_list_body1973 ], [ 1, %print_list_value1980.peel ]
  %print_list_comma_call1981 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base1983 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1984 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1983, i64 %36
  %list_value_base1985 = load ptr, ptr %list_value_base_slot1984, align 8
  %64 = sext i32 %storemerge52515344 to i64
  %list_value_ptr1986 = getelementptr inbounds double, ptr %list_value_base1985, i64 %64
  %list_value1991 = load double, ptr %list_value_ptr1986, align 8
  %print_inline_number_call1993 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value1991)
  %print_list_next1995 = add nuw i32 %storemerge52515344, 1
  %print_list_keep_going1976 = icmp ult i32 %print_list_next1995, %list_len1970
  br i1 %print_list_keep_going1976, label %print_list_body1973, label %print_list_after1974, !llvm.loop !9

print_list_after1974:                             ; preds = %print_list_body1973, %print_list_value1980.peel, %print_list1939
  %puts5252 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  %list_id2087 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2088 = add i32 %list_id2087, 1
  store i32 %next_list_id2088, ptr @pyib_next_list_id, align 4
  %list_table_capacity2089 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2090.not = icmp ult i32 %list_id2087, %list_table_capacity2089
  br i1 %list_table_needs_growth2090.not, label %list_table_grow_after2092, label %list_table_grow2091

list_table_grow2091:                              ; preds = %print_list_after1974
  %list_table_is_empty2093 = icmp eq i32 %list_table_capacity2089, 0
  %list_table_doubled2094 = shl i32 %list_table_capacity2089, 1
  %list_table_new_capacity2095 = select i1 %list_table_is_empty2093, i32 256, i32 %list_table_doubled2094
  %list_table_ptr_bytes2096 = shl i32 %list_table_new_capacity2095, 3
  %list_table_i32_bytes2097 = shl i32 %list_table_new_capacity2095, 2
  %list_table_old2098 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2099 = tail call ptr @realloc(ptr %list_table_old2098, i32 %list_table_ptr_bytes2096)
  store ptr %list_table_new2099, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2100 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2101 = tail call ptr @realloc(ptr %list_table_old2100, i32 %list_table_ptr_bytes2096)
  store ptr %list_table_new2101, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2102 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2103 = tail call ptr @realloc(ptr %list_table_old2102, i32 %list_table_i32_bytes2097)
  store ptr %list_table_new2103, ptr @pyib_list_lengths, align 8
  %list_table_old2104 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2105 = tail call ptr @realloc(ptr %list_table_old2104, i32 %list_table_i32_bytes2097)
  store ptr %list_table_new2105, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2095, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2092

list_table_grow_after2092:                        ; preds = %list_table_grow2091, %print_list_after1974
  %list_length_ptr_base2106 = load ptr, ptr @pyib_list_lengths, align 8
  %65 = sext i32 %list_id2087 to i64
  %list_length_ptr2107 = getelementptr inbounds i32, ptr %list_length_ptr_base2106, i64 %65
  store i32 0, ptr %list_length_ptr2107, align 4
  %list_capacity_ptr_base2108 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2109 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2108, i64 %65
  store i32 8, ptr %list_capacity_ptr2109, align 4
  %list_values_alloc2110 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2111 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2112 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2113 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2112, i64 %65
  %list_tag_base_slot_base2114 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2115 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2114, i64 %65
  store ptr %list_values_alloc2110, ptr %list_value_base_slot2113, align 8
  store ptr %list_tags_alloc2111, ptr %list_tag_base_slot2115, align 8
  %list_id2121 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2122 = add i32 %list_id2121, 1
  store i32 %next_list_id2122, ptr @pyib_next_list_id, align 4
  %list_table_capacity2123 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2124.not = icmp ult i32 %list_id2121, %list_table_capacity2123
  br i1 %list_table_needs_growth2124.not, label %list_table_grow_after2126, label %list_table_grow2125

list_table_grow2125:                              ; preds = %list_table_grow_after2092
  %list_table_is_empty2127 = icmp eq i32 %list_table_capacity2123, 0
  %list_table_doubled2128 = shl i32 %list_table_capacity2123, 1
  %list_table_new_capacity2129 = select i1 %list_table_is_empty2127, i32 256, i32 %list_table_doubled2128
  %list_table_ptr_bytes2130 = shl i32 %list_table_new_capacity2129, 3
  %list_table_i32_bytes2131 = shl i32 %list_table_new_capacity2129, 2
  %list_table_new2133 = tail call ptr @realloc(ptr %list_value_base_slot_base2112, i32 %list_table_ptr_bytes2130)
  store ptr %list_table_new2133, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2134 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2135 = tail call ptr @realloc(ptr %list_table_old2134, i32 %list_table_ptr_bytes2130)
  store ptr %list_table_new2135, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2136 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2137 = tail call ptr @realloc(ptr %list_table_old2136, i32 %list_table_i32_bytes2131)
  store ptr %list_table_new2137, ptr @pyib_list_lengths, align 8
  %list_table_old2138 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2139 = tail call ptr @realloc(ptr %list_table_old2138, i32 %list_table_i32_bytes2131)
  store ptr %list_table_new2139, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2129, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2126

list_table_grow_after2126:                        ; preds = %list_table_grow2125, %list_table_grow_after2092
  %list_length_ptr_base2140 = load ptr, ptr @pyib_list_lengths, align 8
  %66 = sext i32 %list_id2121 to i64
  %list_length_ptr2141 = getelementptr inbounds i32, ptr %list_length_ptr_base2140, i64 %66
  store i32 0, ptr %list_length_ptr2141, align 4
  %list_capacity_ptr_base2142 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2143 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2142, i64 %66
  store i32 8, ptr %list_capacity_ptr2143, align 4
  %list_values_alloc2144 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2145 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2146 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2147 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2146, i64 %66
  %list_tag_base_slot_base2148 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2149 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2148, i64 %66
  store ptr %list_values_alloc2144, ptr %list_value_base_slot2147, align 8
  store ptr %list_tags_alloc2145, ptr %list_tag_base_slot2149, align 8
  %list_length_ptr_base2152 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2153 = getelementptr inbounds i32, ptr %list_length_ptr_base2152, i64 %66
  %list_len2154 = load i32, ptr %list_length_ptr2153, align 4
  %list_capacity_ptr_base2156 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2157 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2156, i64 %66
  %list_capacity2158 = load i32, ptr %list_capacity_ptr2157, align 4
  %list_needs_growth2159.not = icmp ult i32 %list_len2154, %list_capacity2158
  br i1 %list_needs_growth2159.not, label %list_grow_after2161, label %list_grow2160

list_grow2160:                                    ; preds = %list_table_grow_after2126
  %list_capacity_doubled2162 = shl i32 %list_capacity2158, 1
  %list_required_capacity2163 = add i32 %list_len2154, 1
  %list_new_capacity2165 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2162, i32 %list_required_capacity2163)
  %list_value_bytes2166 = shl i32 %list_new_capacity2165, 3
  %list_tag_bytes2167 = shl i32 %list_new_capacity2165, 2
  %old_list_values2172 = load ptr, ptr %list_value_base_slot2147, align 8
  %new_list_values2174 = tail call ptr @realloc(ptr %old_list_values2172, i32 %list_value_bytes2166)
  %new_list_tags2175 = tail call ptr @realloc(ptr %list_tags_alloc2145, i32 %list_tag_bytes2167)
  store ptr %new_list_values2174, ptr %list_value_base_slot2147, align 8
  store ptr %new_list_tags2175, ptr %list_tag_base_slot2149, align 8
  store i32 %list_new_capacity2165, ptr %list_capacity_ptr2157, align 4
  br label %list_grow_after2161

list_grow_after2161:                              ; preds = %list_grow2160, %list_table_grow_after2126
  %list_value_base_slot_base2177 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2178 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2177, i64 %66
  %list_value_base2179 = load ptr, ptr %list_value_base_slot2178, align 8
  %67 = sext i32 %list_len2154 to i64
  %list_value_ptr2180 = getelementptr inbounds double, ptr %list_value_base2179, i64 %67
  %list_tag_base_slot_base2181 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2182 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2181, i64 %66
  %list_tag_base2183 = load ptr, ptr %list_tag_base_slot2182, align 8
  %list_tag_ptr2184 = getelementptr inbounds i32, ptr %list_tag_base2183, i64 %67
  store double 1.000000e+00, ptr %list_value_ptr2180, align 8
  store i32 0, ptr %list_tag_ptr2184, align 4
  %list_len_inc2185 = add i32 %list_len2154, 1
  store i32 %list_len_inc2185, ptr %list_length_ptr2153, align 4
  %list_length_ptr_base2187 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2188 = getelementptr inbounds i32, ptr %list_length_ptr_base2187, i64 %66
  %list_len2189 = load i32, ptr %list_length_ptr2188, align 4
  %list_capacity_ptr_base2191 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2192 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2191, i64 %66
  %list_capacity2193 = load i32, ptr %list_capacity_ptr2192, align 4
  %list_needs_growth2194.not = icmp ult i32 %list_len2189, %list_capacity2193
  br i1 %list_needs_growth2194.not, label %list_grow_after2196, label %list_grow2195

list_grow2195:                                    ; preds = %list_grow_after2161
  %list_capacity_doubled2197 = shl i32 %list_capacity2193, 1
  %list_required_capacity2198 = add i32 %list_len2189, 1
  %list_new_capacity2200 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2197, i32 %list_required_capacity2198)
  %list_value_bytes2201 = shl i32 %list_new_capacity2200, 3
  %list_tag_bytes2202 = shl i32 %list_new_capacity2200, 2
  %old_list_values2207 = load ptr, ptr %list_value_base_slot2178, align 8
  %old_list_tags2208 = load ptr, ptr %list_tag_base_slot2182, align 8
  %new_list_values2209 = tail call ptr @realloc(ptr %old_list_values2207, i32 %list_value_bytes2201)
  %new_list_tags2210 = tail call ptr @realloc(ptr %old_list_tags2208, i32 %list_tag_bytes2202)
  store ptr %new_list_values2209, ptr %list_value_base_slot2178, align 8
  store ptr %new_list_tags2210, ptr %list_tag_base_slot2182, align 8
  store i32 %list_new_capacity2200, ptr %list_capacity_ptr2192, align 4
  br label %list_grow_after2196

list_grow_after2196:                              ; preds = %list_grow2195, %list_grow_after2161
  %list_value_base_slot_base2212 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2213 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2212, i64 %66
  %list_value_base2214 = load ptr, ptr %list_value_base_slot2213, align 8
  %68 = sext i32 %list_len2189 to i64
  %list_value_ptr2215 = getelementptr inbounds double, ptr %list_value_base2214, i64 %68
  %list_tag_base_slot_base2216 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2217 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2216, i64 %66
  %list_tag_base2218 = load ptr, ptr %list_tag_base_slot2217, align 8
  %list_tag_ptr2219 = getelementptr inbounds i32, ptr %list_tag_base2218, i64 %68
  store double 2.000000e+00, ptr %list_value_ptr2215, align 8
  store i32 0, ptr %list_tag_ptr2219, align 4
  %list_len_inc2220 = add i32 %list_len2189, 1
  store i32 %list_len_inc2220, ptr %list_length_ptr2188, align 4
  %list_length_ptr_base2222 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2223 = getelementptr inbounds i32, ptr %list_length_ptr_base2222, i64 %66
  %list_len2224 = load i32, ptr %list_length_ptr2223, align 4
  %list_capacity_ptr_base2226 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2227 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2226, i64 %66
  %list_capacity2228 = load i32, ptr %list_capacity_ptr2227, align 4
  %list_needs_growth2229.not = icmp ult i32 %list_len2224, %list_capacity2228
  br i1 %list_needs_growth2229.not, label %list_grow_after2231, label %list_grow2230

list_grow2230:                                    ; preds = %list_grow_after2196
  %list_capacity_doubled2232 = shl i32 %list_capacity2228, 1
  %list_required_capacity2233 = add i32 %list_len2224, 1
  %list_new_capacity2235 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2232, i32 %list_required_capacity2233)
  %list_value_bytes2236 = shl i32 %list_new_capacity2235, 3
  %list_tag_bytes2237 = shl i32 %list_new_capacity2235, 2
  %old_list_values2242 = load ptr, ptr %list_value_base_slot2213, align 8
  %old_list_tags2243 = load ptr, ptr %list_tag_base_slot2217, align 8
  %new_list_values2244 = tail call ptr @realloc(ptr %old_list_values2242, i32 %list_value_bytes2236)
  %new_list_tags2245 = tail call ptr @realloc(ptr %old_list_tags2243, i32 %list_tag_bytes2237)
  store ptr %new_list_values2244, ptr %list_value_base_slot2213, align 8
  store ptr %new_list_tags2245, ptr %list_tag_base_slot2217, align 8
  store i32 %list_new_capacity2235, ptr %list_capacity_ptr2227, align 4
  br label %list_grow_after2231

list_grow_after2231:                              ; preds = %list_grow2230, %list_grow_after2196
  %list_value_base_slot_base2247 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2248 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2247, i64 %66
  %list_value_base2249 = load ptr, ptr %list_value_base_slot2248, align 8
  %69 = sext i32 %list_len2224 to i64
  %list_value_ptr2250 = getelementptr inbounds double, ptr %list_value_base2249, i64 %69
  %list_tag_base_slot_base2251 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2252 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2251, i64 %66
  %list_tag_base2253 = load ptr, ptr %list_tag_base_slot2252, align 8
  %list_tag_ptr2254 = getelementptr inbounds i32, ptr %list_tag_base2253, i64 %69
  store double 3.000000e+00, ptr %list_value_ptr2250, align 8
  store i32 0, ptr %list_tag_ptr2254, align 4
  %list_len_inc2255 = add i32 %list_len2224, 1
  store i32 %list_len_inc2255, ptr %list_length_ptr2223, align 4
  %list_length_ptr_base2257 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2258 = getelementptr inbounds i32, ptr %list_length_ptr_base2257, i64 %66
  %list_len2259 = load i32, ptr %list_length_ptr2258, align 4
  %list_capacity_ptr_base2261 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2262 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2261, i64 %66
  %list_capacity2263 = load i32, ptr %list_capacity_ptr2262, align 4
  %list_needs_growth2264.not = icmp ult i32 %list_len2259, %list_capacity2263
  br i1 %list_needs_growth2264.not, label %list_grow_after2266, label %list_grow2265

list_grow2265:                                    ; preds = %list_grow_after2231
  %list_capacity_doubled2267 = shl i32 %list_capacity2263, 1
  %list_required_capacity2268 = add i32 %list_len2259, 1
  %list_new_capacity2270 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2267, i32 %list_required_capacity2268)
  %list_value_bytes2271 = shl i32 %list_new_capacity2270, 3
  %list_tag_bytes2272 = shl i32 %list_new_capacity2270, 2
  %old_list_values2277 = load ptr, ptr %list_value_base_slot2248, align 8
  %old_list_tags2278 = load ptr, ptr %list_tag_base_slot2252, align 8
  %new_list_values2279 = tail call ptr @realloc(ptr %old_list_values2277, i32 %list_value_bytes2271)
  %new_list_tags2280 = tail call ptr @realloc(ptr %old_list_tags2278, i32 %list_tag_bytes2272)
  store ptr %new_list_values2279, ptr %list_value_base_slot2248, align 8
  store ptr %new_list_tags2280, ptr %list_tag_base_slot2252, align 8
  store i32 %list_new_capacity2270, ptr %list_capacity_ptr2262, align 4
  br label %list_grow_after2266

list_grow_after2266:                              ; preds = %list_grow2265, %list_grow_after2231
  %list_value_base_slot_base2282 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2283 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2282, i64 %66
  %list_value_base2284 = load ptr, ptr %list_value_base_slot2283, align 8
  %70 = sext i32 %list_len2259 to i64
  %list_value_ptr2285 = getelementptr inbounds double, ptr %list_value_base2284, i64 %70
  %list_tag_base_slot_base2286 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2287 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2286, i64 %66
  %list_tag_base2288 = load ptr, ptr %list_tag_base_slot2287, align 8
  %list_tag_ptr2289 = getelementptr inbounds i32, ptr %list_tag_base2288, i64 %70
  store double 2.000000e+00, ptr %list_value_ptr2285, align 8
  store i32 0, ptr %list_tag_ptr2289, align 4
  %list_len_inc2290 = add i32 %list_len2259, 1
  store i32 %list_len_inc2290, ptr %list_length_ptr2258, align 4
  %list_length_ptr_base2292 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2293 = getelementptr inbounds i32, ptr %list_length_ptr_base2292, i64 %66
  %list_len2294 = load i32, ptr %list_length_ptr2293, align 4
  %list_capacity_ptr_base2296 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2297 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2296, i64 %66
  %list_capacity2298 = load i32, ptr %list_capacity_ptr2297, align 4
  %list_needs_growth2299.not = icmp ult i32 %list_len2294, %list_capacity2298
  br i1 %list_needs_growth2299.not, label %list_grow_after2301, label %list_grow2300

list_grow2300:                                    ; preds = %list_grow_after2266
  %list_capacity_doubled2302 = shl i32 %list_capacity2298, 1
  %list_required_capacity2303 = add i32 %list_len2294, 1
  %list_new_capacity2305 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2302, i32 %list_required_capacity2303)
  %list_value_bytes2306 = shl i32 %list_new_capacity2305, 3
  %list_tag_bytes2307 = shl i32 %list_new_capacity2305, 2
  %old_list_values2312 = load ptr, ptr %list_value_base_slot2283, align 8
  %old_list_tags2313 = load ptr, ptr %list_tag_base_slot2287, align 8
  %new_list_values2314 = tail call ptr @realloc(ptr %old_list_values2312, i32 %list_value_bytes2306)
  %new_list_tags2315 = tail call ptr @realloc(ptr %old_list_tags2313, i32 %list_tag_bytes2307)
  store ptr %new_list_values2314, ptr %list_value_base_slot2283, align 8
  store ptr %new_list_tags2315, ptr %list_tag_base_slot2287, align 8
  store i32 %list_new_capacity2305, ptr %list_capacity_ptr2297, align 4
  br label %list_grow_after2301

list_grow_after2301:                              ; preds = %list_grow2300, %list_grow_after2266
  %list_value_base_slot_base2317 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2318 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2317, i64 %66
  %list_value_base2319 = load ptr, ptr %list_value_base_slot2318, align 8
  %71 = sext i32 %list_len2294 to i64
  %list_value_ptr2320 = getelementptr inbounds double, ptr %list_value_base2319, i64 %71
  %list_tag_base_slot_base2321 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2322 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2321, i64 %66
  %list_tag_base2323 = load ptr, ptr %list_tag_base_slot2322, align 8
  %list_tag_ptr2324 = getelementptr inbounds i32, ptr %list_tag_base2323, i64 %71
  store double 4.000000e+00, ptr %list_value_ptr2320, align 8
  store i32 0, ptr %list_tag_ptr2324, align 4
  %list_len_inc2325 = add i32 %list_len2294, 1
  store i32 %list_len_inc2325, ptr %list_length_ptr2293, align 4
  %list_length_ptr_base2343 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2344 = getelementptr inbounds i32, ptr %list_length_ptr_base2343, i64 %66
  %list_len2345 = load i32, ptr %list_length_ptr2344, align 4
  %list_extend_keep_going23515345.not = icmp eq i32 %list_len2345, 0
  br i1 %list_extend_keep_going23515345.not, label %list_extend_after2349, label %list_extend_body2348.lr.ph

list_extend_body2348.lr.ph:                       ; preds = %list_grow_after2301
  %72 = sext i32 %list_id2087 to i64
  br label %list_extend_body2348

list_extend_body2348:                             ; preds = %list_extend_body2348.lr.ph, %list_grow_after2374
  %storemerge52555346 = phi i32 [ 0, %list_extend_body2348.lr.ph ], [ %list_extend_next2400, %list_grow_after2374 ]
  %list_value_base_slot_base2354 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2355 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2354, i64 %66
  %list_value_base2356 = load ptr, ptr %list_value_base_slot2355, align 8
  %73 = sext i32 %storemerge52555346 to i64
  %list_value_ptr2357 = getelementptr inbounds double, ptr %list_value_base2356, i64 %73
  %list_tag_base_slot_base2358 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2359 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2358, i64 %66
  %list_tag_base2360 = load ptr, ptr %list_tag_base_slot2359, align 8
  %list_tag_ptr2361 = getelementptr inbounds i32, ptr %list_tag_base2360, i64 %73
  %list_value2362 = load double, ptr %list_value_ptr2357, align 8
  %list_tag2363 = load i32, ptr %list_tag_ptr2361, align 4
  %list_length_ptr_base2365 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2366 = getelementptr inbounds i32, ptr %list_length_ptr_base2365, i64 %72
  %list_len2367 = load i32, ptr %list_length_ptr2366, align 4
  %list_capacity_ptr_base2369 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2370 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2369, i64 %72
  %list_capacity2371 = load i32, ptr %list_capacity_ptr2370, align 4
  %list_needs_growth2372.not = icmp ult i32 %list_len2367, %list_capacity2371
  br i1 %list_needs_growth2372.not, label %list_grow_after2374, label %list_grow2373

list_extend_after2349:                            ; preds = %list_grow_after2374, %list_grow_after2301
  %list_length_ptr_base2443 = load ptr, ptr @pyib_list_lengths, align 8
  %74 = sext i32 %list_id2087 to i64
  %list_length_ptr2444 = getelementptr inbounds i32, ptr %list_length_ptr_base2443, i64 %74
  %list_len2445 = load i32, ptr %list_length_ptr2444, align 4
  %remove_scan_keep_going5349.not = icmp eq i32 %list_len2445, 0
  br i1 %remove_scan_keep_going5349.not, label %remove_scan_after, label %remove_scan_body.lr.ph

remove_scan_body.lr.ph:                           ; preds = %list_extend_after2349
  %list_value_base_slot_base2448 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2449 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2448, i64 %74
  %list_value_base2450 = load ptr, ptr %list_value_base_slot2449, align 8
  %list_tag_base_slot_base2452 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2453 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2452, i64 %74
  %list_tag_base2454 = load ptr, ptr %list_tag_base_slot2453, align 8
  %xtraiter9 = and i32 %list_len2445, 1
  %75 = icmp eq i32 %list_len2445, 1
  br i1 %75, label %remove_scan_after.loopexit.unr-lcssa, label %remove_scan_body.lr.ph.new

remove_scan_body.lr.ph.new:                       ; preds = %remove_scan_body.lr.ph
  %unroll_iter12 = and i32 %list_len2445, -2
  br label %remove_scan_body

list_grow2373:                                    ; preds = %list_extend_body2348
  %list_capacity_doubled2375 = shl i32 %list_capacity2371, 1
  %list_required_capacity2376 = add i32 %list_len2367, 1
  %list_new_capacity2378 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2375, i32 %list_required_capacity2376)
  %list_value_bytes2379 = shl i32 %list_new_capacity2378, 3
  %list_tag_bytes2380 = shl i32 %list_new_capacity2378, 2
  %list_value_base_slot2382 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2354, i64 %72
  %list_tag_base_slot2384 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2358, i64 %72
  %old_list_values2385 = load ptr, ptr %list_value_base_slot2382, align 8
  %old_list_tags2386 = load ptr, ptr %list_tag_base_slot2384, align 8
  %new_list_values2387 = tail call ptr @realloc(ptr %old_list_values2385, i32 %list_value_bytes2379)
  %new_list_tags2388 = tail call ptr @realloc(ptr %old_list_tags2386, i32 %list_tag_bytes2380)
  store ptr %new_list_values2387, ptr %list_value_base_slot2382, align 8
  store ptr %new_list_tags2388, ptr %list_tag_base_slot2384, align 8
  store i32 %list_new_capacity2378, ptr %list_capacity_ptr2370, align 4
  br label %list_grow_after2374

list_grow_after2374:                              ; preds = %list_grow2373, %list_extend_body2348
  %list_value_base_slot_base2390 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2391 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2390, i64 %72
  %list_value_base2392 = load ptr, ptr %list_value_base_slot2391, align 8
  %76 = sext i32 %list_len2367 to i64
  %list_value_ptr2393 = getelementptr inbounds double, ptr %list_value_base2392, i64 %76
  %list_tag_base_slot_base2394 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2395 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2394, i64 %72
  %list_tag_base2396 = load ptr, ptr %list_tag_base_slot2395, align 8
  %list_tag_ptr2397 = getelementptr inbounds i32, ptr %list_tag_base2396, i64 %76
  store double %list_value2362, ptr %list_value_ptr2393, align 8
  store i32 %list_tag2363, ptr %list_tag_ptr2397, align 4
  %list_len_inc2398 = add i32 %list_len2367, 1
  store i32 %list_len_inc2398, ptr %list_length_ptr2366, align 4
  %list_extend_next2400 = add nuw i32 %storemerge52555346, 1
  %list_extend_keep_going2351 = icmp ult i32 %list_extend_next2400, %list_len2345
  br i1 %list_extend_keep_going2351, label %list_extend_body2348, label %list_extend_after2349

remove_scan_body:                                 ; preds = %remove_scan_body, %remove_scan_body.lr.ph.new
  %remove_scan_next53475351 = phi i32 [ 0, %remove_scan_body.lr.ph.new ], [ %remove_scan_next.1, %remove_scan_body ]
  %remove_new_pos53485350 = phi i32 [ -1, %remove_scan_body.lr.ph.new ], [ %remove_new_pos.1, %remove_scan_body ]
  %niter13 = phi i32 [ 0, %remove_scan_body.lr.ph.new ], [ %niter13.next.1, %remove_scan_body ]
  %77 = sext i32 %remove_scan_next53475351 to i64
  %list_value_ptr2451 = getelementptr inbounds double, ptr %list_value_base2450, i64 %77
  %list_tag_ptr2455 = getelementptr inbounds i32, ptr %list_tag_base2454, i64 %77
  %list_value2456 = load double, ptr %list_value_ptr2451, align 8
  %list_tag2457 = load i32, ptr %list_tag_ptr2455, align 4
  %value_tag_eq = icmp eq i32 %list_tag2457, 0
  %value_eq = fcmp oeq double %list_value2456, 2.000000e+00
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %remove_not_yet_found = icmp eq i32 %remove_new_pos53485350, -1
  %remove_should_store = and i1 %remove_not_yet_found, %runtime_eq
  %remove_new_pos = select i1 %remove_should_store, i32 %remove_scan_next53475351, i32 %remove_new_pos53485350
  %remove_scan_next = or disjoint i32 %remove_scan_next53475351, 1
  %78 = sext i32 %remove_scan_next to i64
  %list_value_ptr2451.1 = getelementptr inbounds double, ptr %list_value_base2450, i64 %78
  %list_tag_ptr2455.1 = getelementptr inbounds i32, ptr %list_tag_base2454, i64 %78
  %list_value2456.1 = load double, ptr %list_value_ptr2451.1, align 8
  %list_tag2457.1 = load i32, ptr %list_tag_ptr2455.1, align 4
  %value_tag_eq.1 = icmp eq i32 %list_tag2457.1, 0
  %value_eq.1 = fcmp oeq double %list_value2456.1, 2.000000e+00
  %runtime_eq.1 = and i1 %value_eq.1, %value_tag_eq.1
  %remove_not_yet_found.1 = icmp eq i32 %remove_new_pos, -1
  %remove_should_store.1 = and i1 %remove_not_yet_found.1, %runtime_eq.1
  %remove_new_pos.1 = select i1 %remove_should_store.1, i32 %remove_scan_next, i32 %remove_new_pos
  %remove_scan_next.1 = add nuw i32 %remove_scan_next53475351, 2
  %niter13.next.1 = add i32 %niter13, 2
  %niter13.ncmp.1.not = icmp eq i32 %niter13.next.1, %unroll_iter12
  br i1 %niter13.ncmp.1.not, label %remove_scan_after.loopexit.unr-lcssa, label %remove_scan_body

remove_scan_after.loopexit.unr-lcssa:             ; preds = %remove_scan_body, %remove_scan_body.lr.ph
  %remove_new_pos.lcssa.ph = phi i32 [ undef, %remove_scan_body.lr.ph ], [ %remove_new_pos.1, %remove_scan_body ]
  %remove_scan_next53475351.unr = phi i32 [ 0, %remove_scan_body.lr.ph ], [ %remove_scan_next.1, %remove_scan_body ]
  %remove_new_pos53485350.unr = phi i32 [ -1, %remove_scan_body.lr.ph ], [ %remove_new_pos.1, %remove_scan_body ]
  %lcmp.mod10.not = icmp eq i32 %xtraiter9, 0
  br i1 %lcmp.mod10.not, label %remove_scan_after, label %remove_scan_body.epil

remove_scan_body.epil:                            ; preds = %remove_scan_after.loopexit.unr-lcssa
  %79 = sext i32 %remove_scan_next53475351.unr to i64
  %list_value_ptr2451.epil = getelementptr inbounds double, ptr %list_value_base2450, i64 %79
  %list_tag_ptr2455.epil = getelementptr inbounds i32, ptr %list_tag_base2454, i64 %79
  %list_value2456.epil = load double, ptr %list_value_ptr2451.epil, align 8
  %list_tag2457.epil = load i32, ptr %list_tag_ptr2455.epil, align 4
  %value_tag_eq.epil = icmp eq i32 %list_tag2457.epil, 0
  %value_eq.epil = fcmp oeq double %list_value2456.epil, 2.000000e+00
  %runtime_eq.epil = and i1 %value_eq.epil, %value_tag_eq.epil
  %remove_not_yet_found.epil = icmp eq i32 %remove_new_pos53485350.unr, -1
  %remove_should_store.epil = and i1 %remove_not_yet_found.epil, %runtime_eq.epil
  %remove_new_pos.epil = select i1 %remove_should_store.epil, i32 %remove_scan_next53475351.unr, i32 %remove_new_pos53485350.unr
  br label %remove_scan_after

remove_scan_after:                                ; preds = %remove_scan_body.epil, %remove_scan_after.loopexit.unr-lcssa, %list_extend_after2349
  %remove_new_pos5348.lcssa = phi i32 [ -1, %list_extend_after2349 ], [ %remove_new_pos.lcssa.ph, %remove_scan_after.loopexit.unr-lcssa ], [ %remove_new_pos.epil, %remove_scan_body.epil ]
  %remove_not_found_final = icmp eq i32 %remove_new_pos5348.lcssa, -1
  br i1 %remove_not_found_final, label %remove_not_found, label %remove_shift

remove_not_found:                                 ; preds = %remove_scan_after
  tail call void @exit(i32 1)
  unreachable

remove_shift:                                     ; preds = %remove_scan_after
  %remove_next_len = add i32 %list_len2445, -1
  %storemerge52565353 = add i32 %remove_new_pos5348.lcssa, 1
  %remove_shift_keep_going5354 = icmp ult i32 %storemerge52565353, %list_len2445
  br i1 %remove_shift_keep_going5354, label %remove_shift_body.lr.ph, label %remove_shift_after

remove_shift_body.lr.ph:                          ; preds = %remove_shift
  %list_value_base_slot_base2462 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2463 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2462, i64 %74
  %list_tag_base_slot_base2466 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2467 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2466, i64 %74
  %80 = xor i32 %remove_new_pos5348.lcssa, -1
  %81 = add i32 %list_len2445, %80
  %82 = add i32 %list_len2445, -2
  %xtraiter14 = and i32 %81, 1
  %lcmp.mod15.not = icmp eq i32 %xtraiter14, 0
  br i1 %lcmp.mod15.not, label %remove_shift_body.prol.loopexit, label %remove_shift_body.prol

remove_shift_body.prol:                           ; preds = %remove_shift_body.lr.ph
  %list_value_base2464.prol = load ptr, ptr %list_value_base_slot2463, align 8
  %83 = sext i32 %storemerge52565353 to i64
  %list_value_ptr2465.prol = getelementptr inbounds double, ptr %list_value_base2464.prol, i64 %83
  %list_tag_base2468.prol = load ptr, ptr %list_tag_base_slot2467, align 8
  %list_tag_ptr2469.prol = getelementptr inbounds i32, ptr %list_tag_base2468.prol, i64 %83
  %list_value2470.prol = load double, ptr %list_value_ptr2465.prol, align 8
  %list_tag2471.prol = load i32, ptr %list_tag_ptr2469.prol, align 4
  %84 = sext i32 %remove_new_pos5348.lcssa to i64
  %list_value_ptr2476.prol = getelementptr inbounds double, ptr %list_value_base2464.prol, i64 %84
  %list_tag_ptr2480.prol = getelementptr inbounds i32, ptr %list_tag_base2468.prol, i64 %84
  store double %list_value2470.prol, ptr %list_value_ptr2476.prol, align 8
  store i32 %list_tag2471.prol, ptr %list_tag_ptr2480.prol, align 4
  %storemerge5256.prol = add i32 %remove_new_pos5348.lcssa, 2
  br label %remove_shift_body.prol.loopexit

remove_shift_body.prol.loopexit:                  ; preds = %remove_shift_body.prol, %remove_shift_body.lr.ph
  %storemerge52565356.unr = phi i32 [ %storemerge52565353, %remove_shift_body.lr.ph ], [ %storemerge5256.prol, %remove_shift_body.prol ]
  %storemerge5256.in5355.unr = phi i32 [ %remove_new_pos5348.lcssa, %remove_shift_body.lr.ph ], [ %storemerge52565353, %remove_shift_body.prol ]
  %85 = icmp eq i32 %82, %remove_new_pos5348.lcssa
  br i1 %85, label %remove_shift_after, label %remove_shift_body

remove_shift_body:                                ; preds = %remove_shift_body.prol.loopexit, %remove_shift_body
  %storemerge52565356 = phi i32 [ %storemerge5256.1, %remove_shift_body ], [ %storemerge52565356.unr, %remove_shift_body.prol.loopexit ]
  %storemerge5256.in5355 = phi i32 [ %storemerge5256, %remove_shift_body ], [ %storemerge5256.in5355.unr, %remove_shift_body.prol.loopexit ]
  %list_value_base2464 = load ptr, ptr %list_value_base_slot2463, align 8
  %86 = sext i32 %storemerge52565356 to i64
  %list_value_ptr2465 = getelementptr inbounds double, ptr %list_value_base2464, i64 %86
  %list_tag_base2468 = load ptr, ptr %list_tag_base_slot2467, align 8
  %list_tag_ptr2469 = getelementptr inbounds i32, ptr %list_tag_base2468, i64 %86
  %list_value2470 = load double, ptr %list_value_ptr2465, align 8
  %list_tag2471 = load i32, ptr %list_tag_ptr2469, align 4
  %87 = sext i32 %storemerge5256.in5355 to i64
  %list_value_ptr2476 = getelementptr inbounds double, ptr %list_value_base2464, i64 %87
  %list_tag_ptr2480 = getelementptr inbounds i32, ptr %list_tag_base2468, i64 %87
  store double %list_value2470, ptr %list_value_ptr2476, align 8
  store i32 %list_tag2471, ptr %list_tag_ptr2480, align 4
  %storemerge5256 = add nuw i32 %storemerge52565356, 1
  %list_value_base2464.1 = load ptr, ptr %list_value_base_slot2463, align 8
  %88 = sext i32 %storemerge5256 to i64
  %list_value_ptr2465.1 = getelementptr inbounds double, ptr %list_value_base2464.1, i64 %88
  %list_tag_base2468.1 = load ptr, ptr %list_tag_base_slot2467, align 8
  %list_tag_ptr2469.1 = getelementptr inbounds i32, ptr %list_tag_base2468.1, i64 %88
  %list_value2470.1 = load double, ptr %list_value_ptr2465.1, align 8
  %list_tag2471.1 = load i32, ptr %list_tag_ptr2469.1, align 4
  %89 = sext i32 %storemerge52565356 to i64
  %list_value_ptr2476.1 = getelementptr inbounds double, ptr %list_value_base2464.1, i64 %89
  %list_tag_ptr2480.1 = getelementptr inbounds i32, ptr %list_tag_base2468.1, i64 %89
  store double %list_value2470.1, ptr %list_value_ptr2476.1, align 8
  store i32 %list_tag2471.1, ptr %list_tag_ptr2480.1, align 4
  %storemerge5256.1 = add nuw i32 %storemerge52565356, 2
  %remove_shift_keep_going.1 = icmp ult i32 %storemerge5256.1, %list_len2445
  br i1 %remove_shift_keep_going.1, label %remove_shift_body, label %remove_shift_after

remove_shift_after:                               ; preds = %remove_shift_body.prol.loopexit, %remove_shift_body, %remove_shift
  store i32 %remove_next_len, ptr %list_length_ptr2444, align 4
  %putchar5264 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base2534 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2535 = getelementptr inbounds i32, ptr %list_length_ptr_base2534, i64 %74
  %list_len2536 = load i32, ptr %list_length_ptr2535, align 4
  %print_list_keep_going25425357.not = icmp eq i32 %list_len2536, 0
  br i1 %print_list_keep_going25425357.not, label %print_list_after2540, label %print_list_value2546.peel

print_list_value2546.peel:                        ; preds = %remove_shift_after
  %list_value_base_slot_base2549.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2550.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2549.peel, i64 %74
  %list_value_base2551.peel = load ptr, ptr %list_value_base_slot2550.peel, align 8
  %list_value2557.peel = load double, ptr %list_value_base2551.peel, align 8
  %print_inline_number_call2559.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value2557.peel)
  %print_list_keep_going2542.peel.not = icmp eq i32 %list_len2536, 1
  br i1 %print_list_keep_going2542.peel.not, label %print_list_after2540, label %print_list_body2539

print_list_body2539:                              ; preds = %print_list_value2546.peel, %print_list_body2539
  %storemerge52655358 = phi i32 [ %print_list_next2561, %print_list_body2539 ], [ 1, %print_list_value2546.peel ]
  %print_list_comma_call2547 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base2549 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2550 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2549, i64 %74
  %list_value_base2551 = load ptr, ptr %list_value_base_slot2550, align 8
  %90 = sext i32 %storemerge52655358 to i64
  %list_value_ptr2552 = getelementptr inbounds double, ptr %list_value_base2551, i64 %90
  %list_value2557 = load double, ptr %list_value_ptr2552, align 8
  %print_inline_number_call2559 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value2557)
  %print_list_next2561 = add nuw i32 %storemerge52655358, 1
  %print_list_keep_going2542 = icmp ult i32 %print_list_next2561, %list_len2536
  br i1 %print_list_keep_going2542, label %print_list_body2539, label %print_list_after2540, !llvm.loop !10

print_list_after2540:                             ; preds = %print_list_body2539, %print_list_value2546.peel, %remove_shift_after
  %puts5266 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  %list_length_ptr_base2686 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2687 = getelementptr inbounds i32, ptr %list_length_ptr_base2686, i64 %74
  %list_len2688 = load i32, ptr %list_length_ptr2687, align 4
  %remove_scan_keep_going26955361.not = icmp eq i32 %list_len2688, 0
  br i1 %remove_scan_keep_going26955361.not, label %remove_scan_after2693, label %remove_scan_body2692.lr.ph

remove_scan_body2692.lr.ph:                       ; preds = %print_list_after2540
  %list_value_base_slot_base2698 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2699 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2698, i64 %74
  %list_value_base2700 = load ptr, ptr %list_value_base_slot2699, align 8
  %list_tag_base_slot_base2702 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2703 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2702, i64 %74
  %list_tag_base2704 = load ptr, ptr %list_tag_base_slot2703, align 8
  %xtraiter16 = and i32 %list_len2688, 1
  %91 = icmp eq i32 %list_len2688, 1
  br i1 %91, label %remove_scan_after2693.loopexit.unr-lcssa, label %remove_scan_body2692.lr.ph.new

remove_scan_body2692.lr.ph.new:                   ; preds = %remove_scan_body2692.lr.ph
  %unroll_iter19 = and i32 %list_len2688, -2
  br label %remove_scan_body2692

remove_scan_body2692:                             ; preds = %remove_scan_body2692, %remove_scan_body2692.lr.ph.new
  %remove_scan_next271653595363 = phi i32 [ 0, %remove_scan_body2692.lr.ph.new ], [ %remove_scan_next2716.1, %remove_scan_body2692 ]
  %remove_new_pos271453605362 = phi i32 [ -1, %remove_scan_body2692.lr.ph.new ], [ %remove_new_pos2714.1, %remove_scan_body2692 ]
  %niter20 = phi i32 [ 0, %remove_scan_body2692.lr.ph.new ], [ %niter20.next.1, %remove_scan_body2692 ]
  %92 = sext i32 %remove_scan_next271653595363 to i64
  %list_value_ptr2701 = getelementptr inbounds double, ptr %list_value_base2700, i64 %92
  %list_tag_ptr2705 = getelementptr inbounds i32, ptr %list_tag_base2704, i64 %92
  %list_value2706 = load double, ptr %list_value_ptr2701, align 8
  %list_tag2707 = load i32, ptr %list_tag_ptr2705, align 4
  %value_tag_eq2708 = icmp eq i32 %list_tag2707, 0
  %value_eq2709 = fcmp oeq double %list_value2706, 4.000000e+00
  %runtime_eq2710 = and i1 %value_eq2709, %value_tag_eq2708
  %remove_not_yet_found2712 = icmp eq i32 %remove_new_pos271453605362, -1
  %remove_should_store2713 = and i1 %remove_not_yet_found2712, %runtime_eq2710
  %remove_new_pos2714 = select i1 %remove_should_store2713, i32 %remove_scan_next271653595363, i32 %remove_new_pos271453605362
  %remove_scan_next2716 = or disjoint i32 %remove_scan_next271653595363, 1
  %93 = sext i32 %remove_scan_next2716 to i64
  %list_value_ptr2701.1 = getelementptr inbounds double, ptr %list_value_base2700, i64 %93
  %list_tag_ptr2705.1 = getelementptr inbounds i32, ptr %list_tag_base2704, i64 %93
  %list_value2706.1 = load double, ptr %list_value_ptr2701.1, align 8
  %list_tag2707.1 = load i32, ptr %list_tag_ptr2705.1, align 4
  %value_tag_eq2708.1 = icmp eq i32 %list_tag2707.1, 0
  %value_eq2709.1 = fcmp oeq double %list_value2706.1, 4.000000e+00
  %runtime_eq2710.1 = and i1 %value_eq2709.1, %value_tag_eq2708.1
  %remove_not_yet_found2712.1 = icmp eq i32 %remove_new_pos2714, -1
  %remove_should_store2713.1 = and i1 %remove_not_yet_found2712.1, %runtime_eq2710.1
  %remove_new_pos2714.1 = select i1 %remove_should_store2713.1, i32 %remove_scan_next2716, i32 %remove_new_pos2714
  %remove_scan_next2716.1 = add nuw i32 %remove_scan_next271653595363, 2
  %niter20.next.1 = add i32 %niter20, 2
  %niter20.ncmp.1.not = icmp eq i32 %niter20.next.1, %unroll_iter19
  br i1 %niter20.ncmp.1.not, label %remove_scan_after2693.loopexit.unr-lcssa, label %remove_scan_body2692

remove_scan_after2693.loopexit.unr-lcssa:         ; preds = %remove_scan_body2692, %remove_scan_body2692.lr.ph
  %remove_new_pos2714.lcssa.ph = phi i32 [ undef, %remove_scan_body2692.lr.ph ], [ %remove_new_pos2714.1, %remove_scan_body2692 ]
  %remove_scan_next271653595363.unr = phi i32 [ 0, %remove_scan_body2692.lr.ph ], [ %remove_scan_next2716.1, %remove_scan_body2692 ]
  %remove_new_pos271453605362.unr = phi i32 [ -1, %remove_scan_body2692.lr.ph ], [ %remove_new_pos2714.1, %remove_scan_body2692 ]
  %lcmp.mod17.not = icmp eq i32 %xtraiter16, 0
  br i1 %lcmp.mod17.not, label %remove_scan_after2693, label %remove_scan_body2692.epil

remove_scan_body2692.epil:                        ; preds = %remove_scan_after2693.loopexit.unr-lcssa
  %94 = sext i32 %remove_scan_next271653595363.unr to i64
  %list_value_ptr2701.epil = getelementptr inbounds double, ptr %list_value_base2700, i64 %94
  %list_tag_ptr2705.epil = getelementptr inbounds i32, ptr %list_tag_base2704, i64 %94
  %list_value2706.epil = load double, ptr %list_value_ptr2701.epil, align 8
  %list_tag2707.epil = load i32, ptr %list_tag_ptr2705.epil, align 4
  %value_tag_eq2708.epil = icmp eq i32 %list_tag2707.epil, 0
  %value_eq2709.epil = fcmp oeq double %list_value2706.epil, 4.000000e+00
  %runtime_eq2710.epil = and i1 %value_eq2709.epil, %value_tag_eq2708.epil
  %remove_not_yet_found2712.epil = icmp eq i32 %remove_new_pos271453605362.unr, -1
  %remove_should_store2713.epil = and i1 %remove_not_yet_found2712.epil, %runtime_eq2710.epil
  %remove_new_pos2714.epil = select i1 %remove_should_store2713.epil, i32 %remove_scan_next271653595363.unr, i32 %remove_new_pos271453605362.unr
  br label %remove_scan_after2693

remove_scan_after2693:                            ; preds = %remove_scan_body2692.epil, %remove_scan_after2693.loopexit.unr-lcssa, %print_list_after2540
  %remove_new_pos27145360.lcssa = phi i32 [ -1, %print_list_after2540 ], [ %remove_new_pos2714.lcssa.ph, %remove_scan_after2693.loopexit.unr-lcssa ], [ %remove_new_pos2714.epil, %remove_scan_body2692.epil ]
  %remove_not_found_final2718 = icmp eq i32 %remove_new_pos27145360.lcssa, -1
  br i1 %remove_not_found_final2718, label %remove_not_found2719, label %remove_shift2720

remove_not_found2719:                             ; preds = %remove_scan_after2693
  tail call void @exit(i32 1)
  unreachable

remove_shift2720:                                 ; preds = %remove_scan_after2693
  %remove_next_len2724 = add i32 %list_len2688, -1
  %storemerge52695366 = add i32 %remove_new_pos27145360.lcssa, 1
  %remove_shift_keep_going27305367 = icmp ult i32 %storemerge52695366, %list_len2688
  br i1 %remove_shift_keep_going27305367, label %remove_shift_body2727.lr.ph, label %remove_shift_after2728

remove_shift_body2727.lr.ph:                      ; preds = %remove_shift2720
  %list_value_base_slot_base2733 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2734 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2733, i64 %74
  %list_tag_base_slot_base2737 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2738 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2737, i64 %74
  %95 = xor i32 %remove_new_pos27145360.lcssa, -1
  %96 = add i32 %list_len2688, %95
  %97 = add i32 %list_len2688, -2
  %xtraiter21 = and i32 %96, 1
  %lcmp.mod22.not = icmp eq i32 %xtraiter21, 0
  br i1 %lcmp.mod22.not, label %remove_shift_body2727.prol.loopexit, label %remove_shift_body2727.prol

remove_shift_body2727.prol:                       ; preds = %remove_shift_body2727.lr.ph
  %list_value_base2735.prol = load ptr, ptr %list_value_base_slot2734, align 8
  %98 = sext i32 %storemerge52695366 to i64
  %list_value_ptr2736.prol = getelementptr inbounds double, ptr %list_value_base2735.prol, i64 %98
  %list_tag_base2739.prol = load ptr, ptr %list_tag_base_slot2738, align 8
  %list_tag_ptr2740.prol = getelementptr inbounds i32, ptr %list_tag_base2739.prol, i64 %98
  %list_value2741.prol = load double, ptr %list_value_ptr2736.prol, align 8
  %list_tag2742.prol = load i32, ptr %list_tag_ptr2740.prol, align 4
  %99 = sext i32 %remove_new_pos27145360.lcssa to i64
  %list_value_ptr2748.prol = getelementptr inbounds double, ptr %list_value_base2735.prol, i64 %99
  %list_tag_ptr2752.prol = getelementptr inbounds i32, ptr %list_tag_base2739.prol, i64 %99
  store double %list_value2741.prol, ptr %list_value_ptr2748.prol, align 8
  store i32 %list_tag2742.prol, ptr %list_tag_ptr2752.prol, align 4
  %storemerge5269.prol = add i32 %remove_new_pos27145360.lcssa, 2
  br label %remove_shift_body2727.prol.loopexit

remove_shift_body2727.prol.loopexit:              ; preds = %remove_shift_body2727.prol, %remove_shift_body2727.lr.ph
  %storemerge52695369.unr = phi i32 [ %storemerge52695366, %remove_shift_body2727.lr.ph ], [ %storemerge5269.prol, %remove_shift_body2727.prol ]
  %storemerge5269.in5368.unr = phi i32 [ %remove_new_pos27145360.lcssa, %remove_shift_body2727.lr.ph ], [ %storemerge52695366, %remove_shift_body2727.prol ]
  %100 = icmp eq i32 %97, %remove_new_pos27145360.lcssa
  br i1 %100, label %remove_shift_after2728, label %remove_shift_body2727

remove_shift_body2727:                            ; preds = %remove_shift_body2727.prol.loopexit, %remove_shift_body2727
  %storemerge52695369 = phi i32 [ %storemerge5269.1, %remove_shift_body2727 ], [ %storemerge52695369.unr, %remove_shift_body2727.prol.loopexit ]
  %storemerge5269.in5368 = phi i32 [ %storemerge5269, %remove_shift_body2727 ], [ %storemerge5269.in5368.unr, %remove_shift_body2727.prol.loopexit ]
  %list_value_base2735 = load ptr, ptr %list_value_base_slot2734, align 8
  %101 = sext i32 %storemerge52695369 to i64
  %list_value_ptr2736 = getelementptr inbounds double, ptr %list_value_base2735, i64 %101
  %list_tag_base2739 = load ptr, ptr %list_tag_base_slot2738, align 8
  %list_tag_ptr2740 = getelementptr inbounds i32, ptr %list_tag_base2739, i64 %101
  %list_value2741 = load double, ptr %list_value_ptr2736, align 8
  %list_tag2742 = load i32, ptr %list_tag_ptr2740, align 4
  %102 = sext i32 %storemerge5269.in5368 to i64
  %list_value_ptr2748 = getelementptr inbounds double, ptr %list_value_base2735, i64 %102
  %list_tag_ptr2752 = getelementptr inbounds i32, ptr %list_tag_base2739, i64 %102
  store double %list_value2741, ptr %list_value_ptr2748, align 8
  store i32 %list_tag2742, ptr %list_tag_ptr2752, align 4
  %storemerge5269 = add nuw i32 %storemerge52695369, 1
  %list_value_base2735.1 = load ptr, ptr %list_value_base_slot2734, align 8
  %103 = sext i32 %storemerge5269 to i64
  %list_value_ptr2736.1 = getelementptr inbounds double, ptr %list_value_base2735.1, i64 %103
  %list_tag_base2739.1 = load ptr, ptr %list_tag_base_slot2738, align 8
  %list_tag_ptr2740.1 = getelementptr inbounds i32, ptr %list_tag_base2739.1, i64 %103
  %list_value2741.1 = load double, ptr %list_value_ptr2736.1, align 8
  %list_tag2742.1 = load i32, ptr %list_tag_ptr2740.1, align 4
  %104 = sext i32 %storemerge52695369 to i64
  %list_value_ptr2748.1 = getelementptr inbounds double, ptr %list_value_base2735.1, i64 %104
  %list_tag_ptr2752.1 = getelementptr inbounds i32, ptr %list_tag_base2739.1, i64 %104
  store double %list_value2741.1, ptr %list_value_ptr2748.1, align 8
  store i32 %list_tag2742.1, ptr %list_tag_ptr2752.1, align 4
  %storemerge5269.1 = add nuw i32 %storemerge52695369, 2
  %remove_shift_keep_going2730.1 = icmp ult i32 %storemerge5269.1, %list_len2688
  br i1 %remove_shift_keep_going2730.1, label %remove_shift_body2727, label %remove_shift_after2728

remove_shift_after2728:                           ; preds = %remove_shift_body2727.prol.loopexit, %remove_shift_body2727, %remove_shift2720
  store i32 %remove_next_len2724, ptr %list_length_ptr2687, align 4
  %putchar5277 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base2808 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2809 = getelementptr inbounds i32, ptr %list_length_ptr_base2808, i64 %74
  %list_len2810 = load i32, ptr %list_length_ptr2809, align 4
  %print_list_keep_going28165370.not = icmp eq i32 %list_len2810, 0
  br i1 %print_list_keep_going28165370.not, label %print_list_after2814, label %print_list_value2820.peel

print_list_value2820.peel:                        ; preds = %remove_shift_after2728
  %list_value_base_slot_base2823.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2824.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2823.peel, i64 %74
  %list_value_base2825.peel = load ptr, ptr %list_value_base_slot2824.peel, align 8
  %list_value2831.peel = load double, ptr %list_value_base2825.peel, align 8
  %print_inline_number_call2833.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value2831.peel)
  %print_list_keep_going2816.peel.not = icmp eq i32 %list_len2810, 1
  br i1 %print_list_keep_going2816.peel.not, label %print_list_after2814, label %print_list_body2813

print_list_body2813:                              ; preds = %print_list_value2820.peel, %print_list_body2813
  %storemerge52785371 = phi i32 [ %print_list_next2835, %print_list_body2813 ], [ 1, %print_list_value2820.peel ]
  %print_list_comma_call2821 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base2823 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2824 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2823, i64 %74
  %list_value_base2825 = load ptr, ptr %list_value_base_slot2824, align 8
  %105 = sext i32 %storemerge52785371 to i64
  %list_value_ptr2826 = getelementptr inbounds double, ptr %list_value_base2825, i64 %105
  %list_value2831 = load double, ptr %list_value_ptr2826, align 8
  %print_inline_number_call2833 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value2831)
  %print_list_next2835 = add nuw i32 %storemerge52785371, 1
  %print_list_keep_going2816 = icmp ult i32 %print_list_next2835, %list_len2810
  br i1 %print_list_keep_going2816, label %print_list_body2813, label %print_list_after2814, !llvm.loop !11

print_list_after2814:                             ; preds = %print_list_body2813, %print_list_value2820.peel, %remove_shift_after2728
  %puts5279 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  %list_id2927 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2928 = add i32 %list_id2927, 1
  store i32 %next_list_id2928, ptr @pyib_next_list_id, align 4
  %list_table_capacity2929 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2930.not = icmp ult i32 %list_id2927, %list_table_capacity2929
  br i1 %list_table_needs_growth2930.not, label %list_table_grow_after2932, label %list_table_grow2931

list_table_grow2931:                              ; preds = %print_list_after2814
  %list_table_is_empty2933 = icmp eq i32 %list_table_capacity2929, 0
  %list_table_doubled2934 = shl i32 %list_table_capacity2929, 1
  %list_table_new_capacity2935 = select i1 %list_table_is_empty2933, i32 256, i32 %list_table_doubled2934
  %list_table_ptr_bytes2936 = shl i32 %list_table_new_capacity2935, 3
  %list_table_i32_bytes2937 = shl i32 %list_table_new_capacity2935, 2
  %list_table_old2938 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2939 = tail call ptr @realloc(ptr %list_table_old2938, i32 %list_table_ptr_bytes2936)
  store ptr %list_table_new2939, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2940 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2941 = tail call ptr @realloc(ptr %list_table_old2940, i32 %list_table_ptr_bytes2936)
  store ptr %list_table_new2941, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2942 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2943 = tail call ptr @realloc(ptr %list_table_old2942, i32 %list_table_i32_bytes2937)
  store ptr %list_table_new2943, ptr @pyib_list_lengths, align 8
  %list_table_old2944 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2945 = tail call ptr @realloc(ptr %list_table_old2944, i32 %list_table_i32_bytes2937)
  store ptr %list_table_new2945, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2935, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2932

list_table_grow_after2932:                        ; preds = %list_table_grow2931, %print_list_after2814
  %list_length_ptr_base2946 = load ptr, ptr @pyib_list_lengths, align 8
  %106 = sext i32 %list_id2927 to i64
  %list_length_ptr2947 = getelementptr inbounds i32, ptr %list_length_ptr_base2946, i64 %106
  store i32 0, ptr %list_length_ptr2947, align 4
  %list_capacity_ptr_base2948 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2949 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2948, i64 %106
  store i32 8, ptr %list_capacity_ptr2949, align 4
  %list_values_alloc2950 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2951 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2952 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2953 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2952, i64 %106
  %list_tag_base_slot_base2954 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2955 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2954, i64 %106
  store ptr %list_values_alloc2950, ptr %list_value_base_slot2953, align 8
  store ptr %list_tags_alloc2951, ptr %list_tag_base_slot2955, align 8
  %list_id2961 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2962 = add i32 %list_id2961, 1
  store i32 %next_list_id2962, ptr @pyib_next_list_id, align 4
  %list_table_capacity2963 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2964.not = icmp ult i32 %list_id2961, %list_table_capacity2963
  br i1 %list_table_needs_growth2964.not, label %list_table_grow_after2966, label %list_table_grow2965

list_table_grow2965:                              ; preds = %list_table_grow_after2932
  %list_table_is_empty2967 = icmp eq i32 %list_table_capacity2963, 0
  %list_table_doubled2968 = shl i32 %list_table_capacity2963, 1
  %list_table_new_capacity2969 = select i1 %list_table_is_empty2967, i32 256, i32 %list_table_doubled2968
  %list_table_ptr_bytes2970 = shl i32 %list_table_new_capacity2969, 3
  %list_table_i32_bytes2971 = shl i32 %list_table_new_capacity2969, 2
  %list_table_new2973 = tail call ptr @realloc(ptr %list_value_base_slot_base2952, i32 %list_table_ptr_bytes2970)
  store ptr %list_table_new2973, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2974 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2975 = tail call ptr @realloc(ptr %list_table_old2974, i32 %list_table_ptr_bytes2970)
  store ptr %list_table_new2975, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2976 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2977 = tail call ptr @realloc(ptr %list_table_old2976, i32 %list_table_i32_bytes2971)
  store ptr %list_table_new2977, ptr @pyib_list_lengths, align 8
  %list_table_old2978 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2979 = tail call ptr @realloc(ptr %list_table_old2978, i32 %list_table_i32_bytes2971)
  store ptr %list_table_new2979, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2969, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2966

list_table_grow_after2966:                        ; preds = %list_table_grow2965, %list_table_grow_after2932
  %list_length_ptr_base2980 = load ptr, ptr @pyib_list_lengths, align 8
  %107 = sext i32 %list_id2961 to i64
  %list_length_ptr2981 = getelementptr inbounds i32, ptr %list_length_ptr_base2980, i64 %107
  store i32 0, ptr %list_length_ptr2981, align 4
  %list_capacity_ptr_base2982 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2983 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2982, i64 %107
  store i32 8, ptr %list_capacity_ptr2983, align 4
  %list_values_alloc2984 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2985 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2986 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2987 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2986, i64 %107
  %list_tag_base_slot_base2988 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2989 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2988, i64 %107
  store ptr %list_values_alloc2984, ptr %list_value_base_slot2987, align 8
  store ptr %list_tags_alloc2985, ptr %list_tag_base_slot2989, align 8
  %list_length_ptr_base2992 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2993 = getelementptr inbounds i32, ptr %list_length_ptr_base2992, i64 %107
  %list_len2994 = load i32, ptr %list_length_ptr2993, align 4
  %list_capacity_ptr_base2996 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2997 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2996, i64 %107
  %list_capacity2998 = load i32, ptr %list_capacity_ptr2997, align 4
  %list_needs_growth2999.not = icmp ult i32 %list_len2994, %list_capacity2998
  br i1 %list_needs_growth2999.not, label %list_grow_after3001, label %list_grow3000

list_grow3000:                                    ; preds = %list_table_grow_after2966
  %list_capacity_doubled3002 = shl i32 %list_capacity2998, 1
  %list_required_capacity3003 = add i32 %list_len2994, 1
  %list_new_capacity3005 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3002, i32 %list_required_capacity3003)
  %list_value_bytes3006 = shl i32 %list_new_capacity3005, 3
  %list_tag_bytes3007 = shl i32 %list_new_capacity3005, 2
  %old_list_values3012 = load ptr, ptr %list_value_base_slot2987, align 8
  %new_list_values3014 = tail call ptr @realloc(ptr %old_list_values3012, i32 %list_value_bytes3006)
  %new_list_tags3015 = tail call ptr @realloc(ptr %list_tags_alloc2985, i32 %list_tag_bytes3007)
  store ptr %new_list_values3014, ptr %list_value_base_slot2987, align 8
  store ptr %new_list_tags3015, ptr %list_tag_base_slot2989, align 8
  store i32 %list_new_capacity3005, ptr %list_capacity_ptr2997, align 4
  br label %list_grow_after3001

list_grow_after3001:                              ; preds = %list_grow3000, %list_table_grow_after2966
  %list_value_base_slot_base3017 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3018 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3017, i64 %107
  %list_value_base3019 = load ptr, ptr %list_value_base_slot3018, align 8
  %108 = sext i32 %list_len2994 to i64
  %list_value_ptr3020 = getelementptr inbounds double, ptr %list_value_base3019, i64 %108
  %list_tag_base_slot_base3021 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3022 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3021, i64 %107
  %list_tag_base3023 = load ptr, ptr %list_tag_base_slot3022, align 8
  %list_tag_ptr3024 = getelementptr inbounds i32, ptr %list_tag_base3023, i64 %108
  store double 1.000000e+00, ptr %list_value_ptr3020, align 8
  store i32 0, ptr %list_tag_ptr3024, align 4
  %list_len_inc3025 = add i32 %list_len2994, 1
  store i32 %list_len_inc3025, ptr %list_length_ptr2993, align 4
  %list_length_ptr_base3027 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3028 = getelementptr inbounds i32, ptr %list_length_ptr_base3027, i64 %107
  %list_len3029 = load i32, ptr %list_length_ptr3028, align 4
  %list_capacity_ptr_base3031 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3032 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3031, i64 %107
  %list_capacity3033 = load i32, ptr %list_capacity_ptr3032, align 4
  %list_needs_growth3034.not = icmp ult i32 %list_len3029, %list_capacity3033
  br i1 %list_needs_growth3034.not, label %list_grow_after3036, label %list_grow3035

list_grow3035:                                    ; preds = %list_grow_after3001
  %list_capacity_doubled3037 = shl i32 %list_capacity3033, 1
  %list_required_capacity3038 = add i32 %list_len3029, 1
  %list_new_capacity3040 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3037, i32 %list_required_capacity3038)
  %list_value_bytes3041 = shl i32 %list_new_capacity3040, 3
  %list_tag_bytes3042 = shl i32 %list_new_capacity3040, 2
  %old_list_values3047 = load ptr, ptr %list_value_base_slot3018, align 8
  %old_list_tags3048 = load ptr, ptr %list_tag_base_slot3022, align 8
  %new_list_values3049 = tail call ptr @realloc(ptr %old_list_values3047, i32 %list_value_bytes3041)
  %new_list_tags3050 = tail call ptr @realloc(ptr %old_list_tags3048, i32 %list_tag_bytes3042)
  store ptr %new_list_values3049, ptr %list_value_base_slot3018, align 8
  store ptr %new_list_tags3050, ptr %list_tag_base_slot3022, align 8
  store i32 %list_new_capacity3040, ptr %list_capacity_ptr3032, align 4
  br label %list_grow_after3036

list_grow_after3036:                              ; preds = %list_grow3035, %list_grow_after3001
  %list_value_base_slot_base3052 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3053 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3052, i64 %107
  %list_value_base3054 = load ptr, ptr %list_value_base_slot3053, align 8
  %109 = sext i32 %list_len3029 to i64
  %list_value_ptr3055 = getelementptr inbounds double, ptr %list_value_base3054, i64 %109
  %list_tag_base_slot_base3056 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3057 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3056, i64 %107
  %list_tag_base3058 = load ptr, ptr %list_tag_base_slot3057, align 8
  %list_tag_ptr3059 = getelementptr inbounds i32, ptr %list_tag_base3058, i64 %109
  store double 2.000000e+00, ptr %list_value_ptr3055, align 8
  store i32 0, ptr %list_tag_ptr3059, align 4
  %list_len_inc3060 = add i32 %list_len3029, 1
  store i32 %list_len_inc3060, ptr %list_length_ptr3028, align 4
  %list_length_ptr_base3062 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3063 = getelementptr inbounds i32, ptr %list_length_ptr_base3062, i64 %107
  %list_len3064 = load i32, ptr %list_length_ptr3063, align 4
  %list_capacity_ptr_base3066 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3067 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3066, i64 %107
  %list_capacity3068 = load i32, ptr %list_capacity_ptr3067, align 4
  %list_needs_growth3069.not = icmp ult i32 %list_len3064, %list_capacity3068
  br i1 %list_needs_growth3069.not, label %list_grow_after3071, label %list_grow3070

list_grow3070:                                    ; preds = %list_grow_after3036
  %list_capacity_doubled3072 = shl i32 %list_capacity3068, 1
  %list_required_capacity3073 = add i32 %list_len3064, 1
  %list_new_capacity3075 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3072, i32 %list_required_capacity3073)
  %list_value_bytes3076 = shl i32 %list_new_capacity3075, 3
  %list_tag_bytes3077 = shl i32 %list_new_capacity3075, 2
  %old_list_values3082 = load ptr, ptr %list_value_base_slot3053, align 8
  %old_list_tags3083 = load ptr, ptr %list_tag_base_slot3057, align 8
  %new_list_values3084 = tail call ptr @realloc(ptr %old_list_values3082, i32 %list_value_bytes3076)
  %new_list_tags3085 = tail call ptr @realloc(ptr %old_list_tags3083, i32 %list_tag_bytes3077)
  store ptr %new_list_values3084, ptr %list_value_base_slot3053, align 8
  store ptr %new_list_tags3085, ptr %list_tag_base_slot3057, align 8
  store i32 %list_new_capacity3075, ptr %list_capacity_ptr3067, align 4
  br label %list_grow_after3071

list_grow_after3071:                              ; preds = %list_grow3070, %list_grow_after3036
  %list_value_base_slot_base3087 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3088 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3087, i64 %107
  %list_value_base3089 = load ptr, ptr %list_value_base_slot3088, align 8
  %110 = sext i32 %list_len3064 to i64
  %list_value_ptr3090 = getelementptr inbounds double, ptr %list_value_base3089, i64 %110
  %list_tag_base_slot_base3091 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3092 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3091, i64 %107
  %list_tag_base3093 = load ptr, ptr %list_tag_base_slot3092, align 8
  %list_tag_ptr3094 = getelementptr inbounds i32, ptr %list_tag_base3093, i64 %110
  store double 3.000000e+00, ptr %list_value_ptr3090, align 8
  store i32 0, ptr %list_tag_ptr3094, align 4
  %list_len_inc3095 = add i32 %list_len3064, 1
  store i32 %list_len_inc3095, ptr %list_length_ptr3063, align 4
  %list_length_ptr_base3113 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3114 = getelementptr inbounds i32, ptr %list_length_ptr_base3113, i64 %107
  %list_len3115 = load i32, ptr %list_length_ptr3114, align 4
  %list_extend_keep_going31215372.not = icmp eq i32 %list_len3115, 0
  br i1 %list_extend_keep_going31215372.not, label %list_extend_after3119, label %list_extend_body3118.lr.ph

list_extend_body3118.lr.ph:                       ; preds = %list_grow_after3071
  %111 = sext i32 %list_id2927 to i64
  br label %list_extend_body3118

list_extend_body3118:                             ; preds = %list_extend_body3118.lr.ph, %list_grow_after3144
  %storemerge52825373 = phi i32 [ 0, %list_extend_body3118.lr.ph ], [ %list_extend_next3170, %list_grow_after3144 ]
  %list_value_base_slot_base3124 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3125 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3124, i64 %107
  %list_value_base3126 = load ptr, ptr %list_value_base_slot3125, align 8
  %112 = sext i32 %storemerge52825373 to i64
  %list_value_ptr3127 = getelementptr inbounds double, ptr %list_value_base3126, i64 %112
  %list_tag_base_slot_base3128 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3129 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3128, i64 %107
  %list_tag_base3130 = load ptr, ptr %list_tag_base_slot3129, align 8
  %list_tag_ptr3131 = getelementptr inbounds i32, ptr %list_tag_base3130, i64 %112
  %list_value3132 = load double, ptr %list_value_ptr3127, align 8
  %list_tag3133 = load i32, ptr %list_tag_ptr3131, align 4
  %list_length_ptr_base3135 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3136 = getelementptr inbounds i32, ptr %list_length_ptr_base3135, i64 %111
  %list_len3137 = load i32, ptr %list_length_ptr3136, align 4
  %list_capacity_ptr_base3139 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3140 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3139, i64 %111
  %list_capacity3141 = load i32, ptr %list_capacity_ptr3140, align 4
  %list_needs_growth3142.not = icmp ult i32 %list_len3137, %list_capacity3141
  br i1 %list_needs_growth3142.not, label %list_grow_after3144, label %list_grow3143

list_extend_after3119:                            ; preds = %list_grow_after3144, %list_grow_after3071
  %list_length_ptr_base3203 = load ptr, ptr @pyib_list_lengths, align 8
  %113 = sext i32 %list_id2927 to i64
  %list_length_ptr3204 = getelementptr inbounds i32, ptr %list_length_ptr_base3203, i64 %113
  store i32 0, ptr %list_length_ptr3204, align 4
  %putchar5290 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base3258 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3259 = getelementptr inbounds i32, ptr %list_length_ptr_base3258, i64 %113
  %list_len3260 = load i32, ptr %list_length_ptr3259, align 4
  %print_list_keep_going32665374.not = icmp eq i32 %list_len3260, 0
  br i1 %print_list_keep_going32665374.not, label %print_list_after3264, label %print_list_value3270.peel

print_list_value3270.peel:                        ; preds = %list_extend_after3119
  %list_value_base_slot_base3273.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3274.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3273.peel, i64 %113
  %list_value_base3275.peel = load ptr, ptr %list_value_base_slot3274.peel, align 8
  %list_value3281.peel = load double, ptr %list_value_base3275.peel, align 8
  %print_inline_number_call3283.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value3281.peel)
  %print_list_keep_going3266.peel.not = icmp eq i32 %list_len3260, 1
  br i1 %print_list_keep_going3266.peel.not, label %print_list_after3264, label %print_list_body3263

list_grow3143:                                    ; preds = %list_extend_body3118
  %list_capacity_doubled3145 = shl i32 %list_capacity3141, 1
  %list_required_capacity3146 = add i32 %list_len3137, 1
  %list_new_capacity3148 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3145, i32 %list_required_capacity3146)
  %list_value_bytes3149 = shl i32 %list_new_capacity3148, 3
  %list_tag_bytes3150 = shl i32 %list_new_capacity3148, 2
  %list_value_base_slot3152 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3124, i64 %111
  %list_tag_base_slot3154 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3128, i64 %111
  %old_list_values3155 = load ptr, ptr %list_value_base_slot3152, align 8
  %old_list_tags3156 = load ptr, ptr %list_tag_base_slot3154, align 8
  %new_list_values3157 = tail call ptr @realloc(ptr %old_list_values3155, i32 %list_value_bytes3149)
  %new_list_tags3158 = tail call ptr @realloc(ptr %old_list_tags3156, i32 %list_tag_bytes3150)
  store ptr %new_list_values3157, ptr %list_value_base_slot3152, align 8
  store ptr %new_list_tags3158, ptr %list_tag_base_slot3154, align 8
  store i32 %list_new_capacity3148, ptr %list_capacity_ptr3140, align 4
  br label %list_grow_after3144

list_grow_after3144:                              ; preds = %list_grow3143, %list_extend_body3118
  %list_value_base_slot_base3160 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3161 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3160, i64 %111
  %list_value_base3162 = load ptr, ptr %list_value_base_slot3161, align 8
  %114 = sext i32 %list_len3137 to i64
  %list_value_ptr3163 = getelementptr inbounds double, ptr %list_value_base3162, i64 %114
  %list_tag_base_slot_base3164 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3165 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3164, i64 %111
  %list_tag_base3166 = load ptr, ptr %list_tag_base_slot3165, align 8
  %list_tag_ptr3167 = getelementptr inbounds i32, ptr %list_tag_base3166, i64 %114
  store double %list_value3132, ptr %list_value_ptr3163, align 8
  store i32 %list_tag3133, ptr %list_tag_ptr3167, align 4
  %list_len_inc3168 = add i32 %list_len3137, 1
  store i32 %list_len_inc3168, ptr %list_length_ptr3136, align 4
  %list_extend_next3170 = add nuw i32 %storemerge52825373, 1
  %list_extend_keep_going3121 = icmp ult i32 %list_extend_next3170, %list_len3115
  br i1 %list_extend_keep_going3121, label %list_extend_body3118, label %list_extend_after3119

print_list_body3263:                              ; preds = %print_list_value3270.peel, %print_list_body3263
  %storemerge52915375 = phi i32 [ %print_list_next3285, %print_list_body3263 ], [ 1, %print_list_value3270.peel ]
  %print_list_comma_call3271 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base3273 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3274 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3273, i64 %113
  %list_value_base3275 = load ptr, ptr %list_value_base_slot3274, align 8
  %115 = sext i32 %storemerge52915375 to i64
  %list_value_ptr3276 = getelementptr inbounds double, ptr %list_value_base3275, i64 %115
  %list_value3281 = load double, ptr %list_value_ptr3276, align 8
  %print_inline_number_call3283 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value3281)
  %print_list_next3285 = add nuw i32 %storemerge52915375, 1
  %print_list_keep_going3266 = icmp ult i32 %print_list_next3285, %list_len3260
  br i1 %print_list_keep_going3266, label %print_list_body3263, label %print_list_after3264, !llvm.loop !12

print_list_after3264:                             ; preds = %print_list_body3263, %print_list_value3270.peel, %list_extend_after3119
  %puts5292 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  %list_length_ptr_base3390 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3391 = getelementptr inbounds i32, ptr %list_length_ptr_base3390, i64 %113
  %list_len3392 = load i32, ptr %list_length_ptr3391, align 4
  %len_f643393 = uitofp i32 %list_len3392 to double
  %print_number_call3543 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double %len_f643393)
  %list_id3574 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3575 = add i32 %list_id3574, 1
  store i32 %next_list_id3575, ptr @pyib_next_list_id, align 4
  %list_table_capacity3576 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3577.not = icmp ult i32 %list_id3574, %list_table_capacity3576
  br i1 %list_table_needs_growth3577.not, label %list_table_grow_after3579, label %list_table_grow3578

list_table_grow3578:                              ; preds = %print_list_after3264
  %list_table_is_empty3580 = icmp eq i32 %list_table_capacity3576, 0
  %list_table_doubled3581 = shl i32 %list_table_capacity3576, 1
  %list_table_new_capacity3582 = select i1 %list_table_is_empty3580, i32 256, i32 %list_table_doubled3581
  %list_table_ptr_bytes3583 = shl i32 %list_table_new_capacity3582, 3
  %list_table_i32_bytes3584 = shl i32 %list_table_new_capacity3582, 2
  %list_table_old3585 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3586 = tail call ptr @realloc(ptr %list_table_old3585, i32 %list_table_ptr_bytes3583)
  store ptr %list_table_new3586, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3587 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3588 = tail call ptr @realloc(ptr %list_table_old3587, i32 %list_table_ptr_bytes3583)
  store ptr %list_table_new3588, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3589 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3590 = tail call ptr @realloc(ptr %list_table_old3589, i32 %list_table_i32_bytes3584)
  store ptr %list_table_new3590, ptr @pyib_list_lengths, align 8
  %list_table_old3591 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3592 = tail call ptr @realloc(ptr %list_table_old3591, i32 %list_table_i32_bytes3584)
  store ptr %list_table_new3592, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3582, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3579

list_table_grow_after3579:                        ; preds = %list_table_grow3578, %print_list_after3264
  %list_length_ptr_base3593 = load ptr, ptr @pyib_list_lengths, align 8
  %116 = sext i32 %list_id3574 to i64
  %list_length_ptr3594 = getelementptr inbounds i32, ptr %list_length_ptr_base3593, i64 %116
  store i32 0, ptr %list_length_ptr3594, align 4
  %list_capacity_ptr_base3595 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3596 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3595, i64 %116
  store i32 8, ptr %list_capacity_ptr3596, align 4
  %list_values_alloc3597 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3598 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3599 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3600 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3599, i64 %116
  %list_tag_base_slot_base3601 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3602 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3601, i64 %116
  store ptr %list_values_alloc3597, ptr %list_value_base_slot3600, align 8
  store ptr %list_tags_alloc3598, ptr %list_tag_base_slot3602, align 8
  %list_length_ptr_base3605 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3606 = getelementptr inbounds i32, ptr %list_length_ptr_base3605, i64 %116
  %list_len3607 = load i32, ptr %list_length_ptr3606, align 4
  %list_capacity_ptr_base3609 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3610 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3609, i64 %116
  %list_capacity3611 = load i32, ptr %list_capacity_ptr3610, align 4
  %list_needs_growth3612.not = icmp ult i32 %list_len3607, %list_capacity3611
  br i1 %list_needs_growth3612.not, label %list_grow_after3614, label %list_grow3613

list_grow3613:                                    ; preds = %list_table_grow_after3579
  %list_capacity_doubled3615 = shl i32 %list_capacity3611, 1
  %list_required_capacity3616 = add i32 %list_len3607, 1
  %list_new_capacity3618 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3615, i32 %list_required_capacity3616)
  %list_value_bytes3619 = shl i32 %list_new_capacity3618, 3
  %list_tag_bytes3620 = shl i32 %list_new_capacity3618, 2
  %old_list_values3625 = load ptr, ptr %list_value_base_slot3600, align 8
  %new_list_values3627 = tail call ptr @realloc(ptr %old_list_values3625, i32 %list_value_bytes3619)
  %new_list_tags3628 = tail call ptr @realloc(ptr %list_tags_alloc3598, i32 %list_tag_bytes3620)
  store ptr %new_list_values3627, ptr %list_value_base_slot3600, align 8
  store ptr %new_list_tags3628, ptr %list_tag_base_slot3602, align 8
  store i32 %list_new_capacity3618, ptr %list_capacity_ptr3610, align 4
  br label %list_grow_after3614

list_grow_after3614:                              ; preds = %list_grow3613, %list_table_grow_after3579
  %list_value_base_slot_base3630 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3631 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3630, i64 %116
  %list_value_base3632 = load ptr, ptr %list_value_base_slot3631, align 8
  %117 = sext i32 %list_len3607 to i64
  %list_value_ptr3633 = getelementptr inbounds double, ptr %list_value_base3632, i64 %117
  %list_tag_base_slot_base3634 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3635 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3634, i64 %116
  %list_tag_base3636 = load ptr, ptr %list_tag_base_slot3635, align 8
  %list_tag_ptr3637 = getelementptr inbounds i32, ptr %list_tag_base3636, i64 %117
  store double 1.000000e+00, ptr %list_value_ptr3633, align 8
  store i32 0, ptr %list_tag_ptr3637, align 4
  %list_len_inc3638 = add i32 %list_len3607, 1
  store i32 %list_len_inc3638, ptr %list_length_ptr3606, align 4
  %list_length_ptr_base3640 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3641 = getelementptr inbounds i32, ptr %list_length_ptr_base3640, i64 %116
  %list_len3642 = load i32, ptr %list_length_ptr3641, align 4
  %list_capacity_ptr_base3644 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3645 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3644, i64 %116
  %list_capacity3646 = load i32, ptr %list_capacity_ptr3645, align 4
  %list_needs_growth3647.not = icmp ult i32 %list_len3642, %list_capacity3646
  br i1 %list_needs_growth3647.not, label %list_grow_after3649, label %list_grow3648

list_grow3648:                                    ; preds = %list_grow_after3614
  %list_capacity_doubled3650 = shl i32 %list_capacity3646, 1
  %list_required_capacity3651 = add i32 %list_len3642, 1
  %list_new_capacity3653 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3650, i32 %list_required_capacity3651)
  %list_value_bytes3654 = shl i32 %list_new_capacity3653, 3
  %list_tag_bytes3655 = shl i32 %list_new_capacity3653, 2
  %old_list_values3660 = load ptr, ptr %list_value_base_slot3631, align 8
  %old_list_tags3661 = load ptr, ptr %list_tag_base_slot3635, align 8
  %new_list_values3662 = tail call ptr @realloc(ptr %old_list_values3660, i32 %list_value_bytes3654)
  %new_list_tags3663 = tail call ptr @realloc(ptr %old_list_tags3661, i32 %list_tag_bytes3655)
  store ptr %new_list_values3662, ptr %list_value_base_slot3631, align 8
  store ptr %new_list_tags3663, ptr %list_tag_base_slot3635, align 8
  store i32 %list_new_capacity3653, ptr %list_capacity_ptr3645, align 4
  br label %list_grow_after3649

list_grow_after3649:                              ; preds = %list_grow3648, %list_grow_after3614
  %list_value_base_slot_base3665 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3666 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3665, i64 %116
  %list_value_base3667 = load ptr, ptr %list_value_base_slot3666, align 8
  %118 = sext i32 %list_len3642 to i64
  %list_value_ptr3668 = getelementptr inbounds double, ptr %list_value_base3667, i64 %118
  %list_tag_base_slot_base3669 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3670 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3669, i64 %116
  %list_tag_base3671 = load ptr, ptr %list_tag_base_slot3670, align 8
  %list_tag_ptr3672 = getelementptr inbounds i32, ptr %list_tag_base3671, i64 %118
  store double 2.000000e+00, ptr %list_value_ptr3668, align 8
  store i32 0, ptr %list_tag_ptr3672, align 4
  %list_len_inc3673 = add i32 %list_len3642, 1
  store i32 %list_len_inc3673, ptr %list_length_ptr3641, align 4
  %list_id3700 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3701 = add i32 %list_id3700, 1
  store i32 %next_list_id3701, ptr @pyib_next_list_id, align 4
  %list_table_capacity3702 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3703.not = icmp ult i32 %list_id3700, %list_table_capacity3702
  br i1 %list_table_needs_growth3703.not, label %list_table_grow_after3705, label %list_table_grow3704

list_table_grow3704:                              ; preds = %list_grow_after3649
  %list_table_is_empty3706 = icmp eq i32 %list_table_capacity3702, 0
  %list_table_doubled3707 = shl i32 %list_table_capacity3702, 1
  %list_table_new_capacity3708 = select i1 %list_table_is_empty3706, i32 256, i32 %list_table_doubled3707
  %list_table_ptr_bytes3709 = shl i32 %list_table_new_capacity3708, 3
  %list_table_i32_bytes3710 = shl i32 %list_table_new_capacity3708, 2
  %list_table_new3712 = tail call ptr @realloc(ptr %list_value_base_slot_base3665, i32 %list_table_ptr_bytes3709)
  store ptr %list_table_new3712, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3713 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3714 = tail call ptr @realloc(ptr %list_table_old3713, i32 %list_table_ptr_bytes3709)
  store ptr %list_table_new3714, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3715 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3716 = tail call ptr @realloc(ptr %list_table_old3715, i32 %list_table_i32_bytes3710)
  store ptr %list_table_new3716, ptr @pyib_list_lengths, align 8
  %list_table_old3717 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3718 = tail call ptr @realloc(ptr %list_table_old3717, i32 %list_table_i32_bytes3710)
  store ptr %list_table_new3718, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3708, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3705

list_table_grow_after3705:                        ; preds = %list_table_grow3704, %list_grow_after3649
  %list_length_ptr_base3719 = load ptr, ptr @pyib_list_lengths, align 8
  %119 = sext i32 %list_id3700 to i64
  %list_length_ptr3720 = getelementptr inbounds i32, ptr %list_length_ptr_base3719, i64 %119
  store i32 0, ptr %list_length_ptr3720, align 4
  %list_capacity_ptr_base3721 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3722 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3721, i64 %119
  store i32 8, ptr %list_capacity_ptr3722, align 4
  %list_values_alloc3723 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3724 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3725 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3726 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3725, i64 %119
  %list_tag_base_slot_base3727 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3728 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3727, i64 %119
  store ptr %list_values_alloc3723, ptr %list_value_base_slot3726, align 8
  store ptr %list_tags_alloc3724, ptr %list_tag_base_slot3728, align 8
  %list_id3734 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3735 = add i32 %list_id3734, 1
  store i32 %next_list_id3735, ptr @pyib_next_list_id, align 4
  %list_table_capacity3736 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3737.not = icmp ult i32 %list_id3734, %list_table_capacity3736
  br i1 %list_table_needs_growth3737.not, label %list_table_grow_after3739, label %list_table_grow3738

list_table_grow3738:                              ; preds = %list_table_grow_after3705
  %list_table_is_empty3740 = icmp eq i32 %list_table_capacity3736, 0
  %list_table_doubled3741 = shl i32 %list_table_capacity3736, 1
  %list_table_new_capacity3742 = select i1 %list_table_is_empty3740, i32 256, i32 %list_table_doubled3741
  %list_table_ptr_bytes3743 = shl i32 %list_table_new_capacity3742, 3
  %list_table_i32_bytes3744 = shl i32 %list_table_new_capacity3742, 2
  %list_table_new3746 = tail call ptr @realloc(ptr %list_value_base_slot_base3725, i32 %list_table_ptr_bytes3743)
  store ptr %list_table_new3746, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3747 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3748 = tail call ptr @realloc(ptr %list_table_old3747, i32 %list_table_ptr_bytes3743)
  store ptr %list_table_new3748, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3749 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3750 = tail call ptr @realloc(ptr %list_table_old3749, i32 %list_table_i32_bytes3744)
  store ptr %list_table_new3750, ptr @pyib_list_lengths, align 8
  %list_table_old3751 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3752 = tail call ptr @realloc(ptr %list_table_old3751, i32 %list_table_i32_bytes3744)
  store ptr %list_table_new3752, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3742, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3739

list_table_grow_after3739:                        ; preds = %list_table_grow3738, %list_table_grow_after3705
  %list_length_ptr_base3753 = load ptr, ptr @pyib_list_lengths, align 8
  %120 = sext i32 %list_id3734 to i64
  %list_length_ptr3754 = getelementptr inbounds i32, ptr %list_length_ptr_base3753, i64 %120
  store i32 0, ptr %list_length_ptr3754, align 4
  %list_capacity_ptr_base3755 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3756 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3755, i64 %120
  store i32 8, ptr %list_capacity_ptr3756, align 4
  %list_values_alloc3757 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3758 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3759 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3760 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3759, i64 %120
  %list_tag_base_slot_base3761 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3762 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3761, i64 %120
  store ptr %list_values_alloc3757, ptr %list_value_base_slot3760, align 8
  store ptr %list_tags_alloc3758, ptr %list_tag_base_slot3762, align 8
  %list_length_ptr_base3765 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3766 = getelementptr inbounds i32, ptr %list_length_ptr_base3765, i64 %120
  %list_len3767 = load i32, ptr %list_length_ptr3766, align 4
  %list_capacity_ptr_base3769 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3770 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3769, i64 %120
  %list_capacity3771 = load i32, ptr %list_capacity_ptr3770, align 4
  %list_needs_growth3772.not = icmp ult i32 %list_len3767, %list_capacity3771
  br i1 %list_needs_growth3772.not, label %list_grow_after3774, label %list_grow3773

list_grow3773:                                    ; preds = %list_table_grow_after3739
  %list_capacity_doubled3775 = shl i32 %list_capacity3771, 1
  %list_required_capacity3776 = add i32 %list_len3767, 1
  %list_new_capacity3778 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3775, i32 %list_required_capacity3776)
  %list_value_bytes3779 = shl i32 %list_new_capacity3778, 3
  %list_tag_bytes3780 = shl i32 %list_new_capacity3778, 2
  %old_list_values3785 = load ptr, ptr %list_value_base_slot3760, align 8
  %new_list_values3787 = tail call ptr @realloc(ptr %old_list_values3785, i32 %list_value_bytes3779)
  %new_list_tags3788 = tail call ptr @realloc(ptr %list_tags_alloc3758, i32 %list_tag_bytes3780)
  store ptr %new_list_values3787, ptr %list_value_base_slot3760, align 8
  store ptr %new_list_tags3788, ptr %list_tag_base_slot3762, align 8
  store i32 %list_new_capacity3778, ptr %list_capacity_ptr3770, align 4
  br label %list_grow_after3774

list_grow_after3774:                              ; preds = %list_grow3773, %list_table_grow_after3739
  %list_value_base_slot_base3790 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3791 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3790, i64 %120
  %list_value_base3792 = load ptr, ptr %list_value_base_slot3791, align 8
  %121 = sext i32 %list_len3767 to i64
  %list_value_ptr3793 = getelementptr inbounds double, ptr %list_value_base3792, i64 %121
  %list_tag_base_slot_base3794 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3795 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3794, i64 %120
  %list_tag_base3796 = load ptr, ptr %list_tag_base_slot3795, align 8
  %list_tag_ptr3797 = getelementptr inbounds i32, ptr %list_tag_base3796, i64 %121
  store double 3.000000e+00, ptr %list_value_ptr3793, align 8
  store i32 0, ptr %list_tag_ptr3797, align 4
  %list_len_inc3798 = add i32 %list_len3767, 1
  store i32 %list_len_inc3798, ptr %list_length_ptr3766, align 4
  %list_length_ptr_base3800 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3801 = getelementptr inbounds i32, ptr %list_length_ptr_base3800, i64 %120
  %list_len3802 = load i32, ptr %list_length_ptr3801, align 4
  %list_capacity_ptr_base3804 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3805 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3804, i64 %120
  %list_capacity3806 = load i32, ptr %list_capacity_ptr3805, align 4
  %list_needs_growth3807.not = icmp ult i32 %list_len3802, %list_capacity3806
  br i1 %list_needs_growth3807.not, label %list_grow_after3809, label %list_grow3808

list_grow3808:                                    ; preds = %list_grow_after3774
  %list_capacity_doubled3810 = shl i32 %list_capacity3806, 1
  %list_required_capacity3811 = add i32 %list_len3802, 1
  %list_new_capacity3813 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3810, i32 %list_required_capacity3811)
  %list_value_bytes3814 = shl i32 %list_new_capacity3813, 3
  %list_tag_bytes3815 = shl i32 %list_new_capacity3813, 2
  %old_list_values3820 = load ptr, ptr %list_value_base_slot3791, align 8
  %old_list_tags3821 = load ptr, ptr %list_tag_base_slot3795, align 8
  %new_list_values3822 = tail call ptr @realloc(ptr %old_list_values3820, i32 %list_value_bytes3814)
  %new_list_tags3823 = tail call ptr @realloc(ptr %old_list_tags3821, i32 %list_tag_bytes3815)
  store ptr %new_list_values3822, ptr %list_value_base_slot3791, align 8
  store ptr %new_list_tags3823, ptr %list_tag_base_slot3795, align 8
  store i32 %list_new_capacity3813, ptr %list_capacity_ptr3805, align 4
  br label %list_grow_after3809

list_grow_after3809:                              ; preds = %list_grow3808, %list_grow_after3774
  %list_value_base_slot_base3825 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3826 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3825, i64 %120
  %list_value_base3827 = load ptr, ptr %list_value_base_slot3826, align 8
  %122 = sext i32 %list_len3802 to i64
  %list_value_ptr3828 = getelementptr inbounds double, ptr %list_value_base3827, i64 %122
  %list_tag_base_slot_base3829 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3830 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3829, i64 %120
  %list_tag_base3831 = load ptr, ptr %list_tag_base_slot3830, align 8
  %list_tag_ptr3832 = getelementptr inbounds i32, ptr %list_tag_base3831, i64 %122
  store double 4.000000e+00, ptr %list_value_ptr3828, align 8
  store i32 0, ptr %list_tag_ptr3832, align 4
  %list_len_inc3833 = add i32 %list_len3802, 1
  store i32 %list_len_inc3833, ptr %list_length_ptr3801, align 4
  %list_length_ptr_base3835 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3836 = getelementptr inbounds i32, ptr %list_length_ptr_base3835, i64 %120
  %list_len3837 = load i32, ptr %list_length_ptr3836, align 4
  %list_capacity_ptr_base3839 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3840 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3839, i64 %120
  %list_capacity3841 = load i32, ptr %list_capacity_ptr3840, align 4
  %list_needs_growth3842.not = icmp ult i32 %list_len3837, %list_capacity3841
  br i1 %list_needs_growth3842.not, label %list_grow_after3844, label %list_grow3843

list_grow3843:                                    ; preds = %list_grow_after3809
  %list_capacity_doubled3845 = shl i32 %list_capacity3841, 1
  %list_required_capacity3846 = add i32 %list_len3837, 1
  %list_new_capacity3848 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3845, i32 %list_required_capacity3846)
  %list_value_bytes3849 = shl i32 %list_new_capacity3848, 3
  %list_tag_bytes3850 = shl i32 %list_new_capacity3848, 2
  %old_list_values3855 = load ptr, ptr %list_value_base_slot3826, align 8
  %old_list_tags3856 = load ptr, ptr %list_tag_base_slot3830, align 8
  %new_list_values3857 = tail call ptr @realloc(ptr %old_list_values3855, i32 %list_value_bytes3849)
  %new_list_tags3858 = tail call ptr @realloc(ptr %old_list_tags3856, i32 %list_tag_bytes3850)
  store ptr %new_list_values3857, ptr %list_value_base_slot3826, align 8
  store ptr %new_list_tags3858, ptr %list_tag_base_slot3830, align 8
  store i32 %list_new_capacity3848, ptr %list_capacity_ptr3840, align 4
  br label %list_grow_after3844

list_grow_after3844:                              ; preds = %list_grow3843, %list_grow_after3809
  %list_value_base_slot_base3860 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3861 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3860, i64 %120
  %list_value_base3862 = load ptr, ptr %list_value_base_slot3861, align 8
  %123 = sext i32 %list_len3837 to i64
  %list_value_ptr3863 = getelementptr inbounds double, ptr %list_value_base3862, i64 %123
  %list_tag_base_slot_base3864 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3865 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3864, i64 %120
  %list_tag_base3866 = load ptr, ptr %list_tag_base_slot3865, align 8
  %list_tag_ptr3867 = getelementptr inbounds i32, ptr %list_tag_base3866, i64 %123
  store double 5.000000e+00, ptr %list_value_ptr3863, align 8
  store i32 0, ptr %list_tag_ptr3867, align 4
  %list_len_inc3868 = add i32 %list_len3837, 1
  store i32 %list_len_inc3868, ptr %list_length_ptr3836, align 4
  %list_length_ptr_base3886 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3887 = getelementptr inbounds i32, ptr %list_length_ptr_base3886, i64 %120
  %list_len3888 = load i32, ptr %list_length_ptr3887, align 4
  %list_extend_keep_going38945376.not = icmp eq i32 %list_len3888, 0
  br i1 %list_extend_keep_going38945376.not, label %list_extend_after3892, label %list_extend_body3891.lr.ph

list_extend_body3891.lr.ph:                       ; preds = %list_grow_after3844
  %124 = sext i32 %list_id3700 to i64
  br label %list_extend_body3891

list_extend_body3891:                             ; preds = %list_extend_body3891.lr.ph, %list_grow_after3917
  %storemerge52955377 = phi i32 [ 0, %list_extend_body3891.lr.ph ], [ %list_extend_next3943, %list_grow_after3917 ]
  %list_value_base_slot_base3897 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3898 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3897, i64 %120
  %list_value_base3899 = load ptr, ptr %list_value_base_slot3898, align 8
  %125 = sext i32 %storemerge52955377 to i64
  %list_value_ptr3900 = getelementptr inbounds double, ptr %list_value_base3899, i64 %125
  %list_tag_base_slot_base3901 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3902 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3901, i64 %120
  %list_tag_base3903 = load ptr, ptr %list_tag_base_slot3902, align 8
  %list_tag_ptr3904 = getelementptr inbounds i32, ptr %list_tag_base3903, i64 %125
  %list_value3905 = load double, ptr %list_value_ptr3900, align 8
  %list_tag3906 = load i32, ptr %list_tag_ptr3904, align 4
  %list_length_ptr_base3908 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3909 = getelementptr inbounds i32, ptr %list_length_ptr_base3908, i64 %124
  %list_len3910 = load i32, ptr %list_length_ptr3909, align 4
  %list_capacity_ptr_base3912 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3913 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3912, i64 %124
  %list_capacity3914 = load i32, ptr %list_capacity_ptr3913, align 4
  %list_needs_growth3915.not = icmp ult i32 %list_len3910, %list_capacity3914
  br i1 %list_needs_growth3915.not, label %list_grow_after3917, label %list_grow3916

list_extend_after3892:                            ; preds = %list_grow_after3917, %list_grow_after3844
  %list_length_ptr_base3961 = load ptr, ptr @pyib_list_lengths, align 8
  %126 = sext i32 %list_id3700 to i64
  %list_length_ptr3962 = getelementptr inbounds i32, ptr %list_length_ptr_base3961, i64 %126
  %list_len3963 = load i32, ptr %list_length_ptr3962, align 4
  %extend_loop_keep_going5378.not = icmp eq i32 %list_len3963, 0
  br i1 %extend_loop_keep_going5378.not, label %extend_loop_after, label %extend_loop_body.lr.ph

extend_loop_body.lr.ph:                           ; preds = %list_extend_after3892
  %127 = sext i32 %list_id3574 to i64
  br label %extend_loop_body

list_grow3916:                                    ; preds = %list_extend_body3891
  %list_capacity_doubled3918 = shl i32 %list_capacity3914, 1
  %list_required_capacity3919 = add i32 %list_len3910, 1
  %list_new_capacity3921 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3918, i32 %list_required_capacity3919)
  %list_value_bytes3922 = shl i32 %list_new_capacity3921, 3
  %list_tag_bytes3923 = shl i32 %list_new_capacity3921, 2
  %list_value_base_slot3925 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3897, i64 %124
  %list_tag_base_slot3927 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3901, i64 %124
  %old_list_values3928 = load ptr, ptr %list_value_base_slot3925, align 8
  %old_list_tags3929 = load ptr, ptr %list_tag_base_slot3927, align 8
  %new_list_values3930 = tail call ptr @realloc(ptr %old_list_values3928, i32 %list_value_bytes3922)
  %new_list_tags3931 = tail call ptr @realloc(ptr %old_list_tags3929, i32 %list_tag_bytes3923)
  store ptr %new_list_values3930, ptr %list_value_base_slot3925, align 8
  store ptr %new_list_tags3931, ptr %list_tag_base_slot3927, align 8
  store i32 %list_new_capacity3921, ptr %list_capacity_ptr3913, align 4
  br label %list_grow_after3917

list_grow_after3917:                              ; preds = %list_grow3916, %list_extend_body3891
  %list_value_base_slot_base3933 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3934 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3933, i64 %124
  %list_value_base3935 = load ptr, ptr %list_value_base_slot3934, align 8
  %128 = sext i32 %list_len3910 to i64
  %list_value_ptr3936 = getelementptr inbounds double, ptr %list_value_base3935, i64 %128
  %list_tag_base_slot_base3937 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3938 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3937, i64 %124
  %list_tag_base3939 = load ptr, ptr %list_tag_base_slot3938, align 8
  %list_tag_ptr3940 = getelementptr inbounds i32, ptr %list_tag_base3939, i64 %128
  store double %list_value3905, ptr %list_value_ptr3936, align 8
  store i32 %list_tag3906, ptr %list_tag_ptr3940, align 4
  %list_len_inc3941 = add i32 %list_len3910, 1
  store i32 %list_len_inc3941, ptr %list_length_ptr3909, align 4
  %list_extend_next3943 = add nuw i32 %storemerge52955377, 1
  %list_extend_keep_going3894 = icmp ult i32 %list_extend_next3943, %list_len3888
  br i1 %list_extend_keep_going3894, label %list_extend_body3891, label %list_extend_after3892

extend_loop_body:                                 ; preds = %extend_loop_body.lr.ph, %list_grow_after3985
  %storemerge52965379 = phi i32 [ 0, %extend_loop_body.lr.ph ], [ %extend_loop_next, %list_grow_after3985 ]
  %list_value_base_slot_base3965 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3966 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3965, i64 %126
  %list_value_base3967 = load ptr, ptr %list_value_base_slot3966, align 8
  %129 = sext i32 %storemerge52965379 to i64
  %list_value_ptr3968 = getelementptr inbounds double, ptr %list_value_base3967, i64 %129
  %list_tag_base_slot_base3969 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3970 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3969, i64 %126
  %list_tag_base3971 = load ptr, ptr %list_tag_base_slot3970, align 8
  %list_tag_ptr3972 = getelementptr inbounds i32, ptr %list_tag_base3971, i64 %129
  %list_value3973 = load double, ptr %list_value_ptr3968, align 8
  %list_tag3974 = load i32, ptr %list_tag_ptr3972, align 4
  %list_length_ptr_base3976 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3977 = getelementptr inbounds i32, ptr %list_length_ptr_base3976, i64 %127
  %list_len3978 = load i32, ptr %list_length_ptr3977, align 4
  %list_capacity_ptr_base3980 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3981 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3980, i64 %127
  %list_capacity3982 = load i32, ptr %list_capacity_ptr3981, align 4
  %list_needs_growth3983.not = icmp ult i32 %list_len3978, %list_capacity3982
  br i1 %list_needs_growth3983.not, label %list_grow_after3985, label %list_grow3984

extend_loop_after:                                ; preds = %list_grow_after3985, %list_extend_after3892
  %putchar5297 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base4063 = load ptr, ptr @pyib_list_lengths, align 8
  %130 = sext i32 %list_id3574 to i64
  %list_length_ptr4064 = getelementptr inbounds i32, ptr %list_length_ptr_base4063, i64 %130
  %list_len4065 = load i32, ptr %list_length_ptr4064, align 4
  %print_list_keep_going40715380.not = icmp eq i32 %list_len4065, 0
  br i1 %print_list_keep_going40715380.not, label %print_list_after4069, label %print_list_value4075.peel

print_list_value4075.peel:                        ; preds = %extend_loop_after
  %list_value_base_slot_base4078.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4079.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4078.peel, i64 %130
  %list_value_base4080.peel = load ptr, ptr %list_value_base_slot4079.peel, align 8
  %list_value4086.peel = load double, ptr %list_value_base4080.peel, align 8
  %print_inline_number_call4088.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value4086.peel)
  %print_list_keep_going4071.peel.not = icmp eq i32 %list_len4065, 1
  br i1 %print_list_keep_going4071.peel.not, label %print_list_after4069, label %print_list_body4068

list_grow3984:                                    ; preds = %extend_loop_body
  %list_capacity_doubled3986 = shl i32 %list_capacity3982, 1
  %list_required_capacity3987 = add i32 %list_len3978, 1
  %list_new_capacity3989 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3986, i32 %list_required_capacity3987)
  %list_value_bytes3990 = shl i32 %list_new_capacity3989, 3
  %list_tag_bytes3991 = shl i32 %list_new_capacity3989, 2
  %list_value_base_slot3993 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3965, i64 %127
  %list_tag_base_slot3995 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3969, i64 %127
  %old_list_values3996 = load ptr, ptr %list_value_base_slot3993, align 8
  %old_list_tags3997 = load ptr, ptr %list_tag_base_slot3995, align 8
  %new_list_values3998 = tail call ptr @realloc(ptr %old_list_values3996, i32 %list_value_bytes3990)
  %new_list_tags3999 = tail call ptr @realloc(ptr %old_list_tags3997, i32 %list_tag_bytes3991)
  store ptr %new_list_values3998, ptr %list_value_base_slot3993, align 8
  store ptr %new_list_tags3999, ptr %list_tag_base_slot3995, align 8
  store i32 %list_new_capacity3989, ptr %list_capacity_ptr3981, align 4
  br label %list_grow_after3985

list_grow_after3985:                              ; preds = %list_grow3984, %extend_loop_body
  %list_value_base_slot_base4001 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4002 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4001, i64 %127
  %list_value_base4003 = load ptr, ptr %list_value_base_slot4002, align 8
  %131 = sext i32 %list_len3978 to i64
  %list_value_ptr4004 = getelementptr inbounds double, ptr %list_value_base4003, i64 %131
  %list_tag_base_slot_base4005 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4006 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4005, i64 %127
  %list_tag_base4007 = load ptr, ptr %list_tag_base_slot4006, align 8
  %list_tag_ptr4008 = getelementptr inbounds i32, ptr %list_tag_base4007, i64 %131
  store double %list_value3973, ptr %list_value_ptr4004, align 8
  store i32 %list_tag3974, ptr %list_tag_ptr4008, align 4
  %list_len_inc4009 = add i32 %list_len3978, 1
  store i32 %list_len_inc4009, ptr %list_length_ptr3977, align 4
  %extend_loop_next = add nuw i32 %storemerge52965379, 1
  %extend_loop_keep_going = icmp ult i32 %extend_loop_next, %list_len3963
  br i1 %extend_loop_keep_going, label %extend_loop_body, label %extend_loop_after

print_list_body4068:                              ; preds = %print_list_value4075.peel, %print_list_body4068
  %storemerge52985381 = phi i32 [ %print_list_next4090, %print_list_body4068 ], [ 1, %print_list_value4075.peel ]
  %print_list_comma_call4076 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base4078 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4079 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4078, i64 %130
  %list_value_base4080 = load ptr, ptr %list_value_base_slot4079, align 8
  %132 = sext i32 %storemerge52985381 to i64
  %list_value_ptr4081 = getelementptr inbounds double, ptr %list_value_base4080, i64 %132
  %list_value4086 = load double, ptr %list_value_ptr4081, align 8
  %print_inline_number_call4088 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value4086)
  %print_list_next4090 = add nuw i32 %storemerge52985381, 1
  %print_list_keep_going4071 = icmp ult i32 %print_list_next4090, %list_len4065
  br i1 %print_list_keep_going4071, label %print_list_body4068, label %print_list_after4069, !llvm.loop !13

print_list_after4069:                             ; preds = %print_list_body4068, %print_list_value4075.peel, %extend_loop_after
  %puts5299 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  %list_id4208 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4209 = add i32 %list_id4208, 1
  store i32 %next_list_id4209, ptr @pyib_next_list_id, align 4
  %list_table_capacity4210 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4211.not = icmp ult i32 %list_id4208, %list_table_capacity4210
  br i1 %list_table_needs_growth4211.not, label %list_table_grow_after4213, label %list_table_grow4212

list_table_grow4212:                              ; preds = %print_list_after4069
  %list_table_is_empty4214 = icmp eq i32 %list_table_capacity4210, 0
  %list_table_doubled4215 = shl i32 %list_table_capacity4210, 1
  %list_table_new_capacity4216 = select i1 %list_table_is_empty4214, i32 256, i32 %list_table_doubled4215
  %list_table_ptr_bytes4217 = shl i32 %list_table_new_capacity4216, 3
  %list_table_i32_bytes4218 = shl i32 %list_table_new_capacity4216, 2
  %list_table_old4219 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4220 = tail call ptr @realloc(ptr %list_table_old4219, i32 %list_table_ptr_bytes4217)
  store ptr %list_table_new4220, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4221 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4222 = tail call ptr @realloc(ptr %list_table_old4221, i32 %list_table_ptr_bytes4217)
  store ptr %list_table_new4222, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4223 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4224 = tail call ptr @realloc(ptr %list_table_old4223, i32 %list_table_i32_bytes4218)
  store ptr %list_table_new4224, ptr @pyib_list_lengths, align 8
  %list_table_old4225 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4226 = tail call ptr @realloc(ptr %list_table_old4225, i32 %list_table_i32_bytes4218)
  store ptr %list_table_new4226, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4216, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4213

list_table_grow_after4213:                        ; preds = %list_table_grow4212, %print_list_after4069
  %list_length_ptr_base4227 = load ptr, ptr @pyib_list_lengths, align 8
  %133 = sext i32 %list_id4208 to i64
  %list_length_ptr4228 = getelementptr inbounds i32, ptr %list_length_ptr_base4227, i64 %133
  store i32 0, ptr %list_length_ptr4228, align 4
  %list_capacity_ptr_base4229 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4230 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4229, i64 %133
  store i32 8, ptr %list_capacity_ptr4230, align 4
  %list_values_alloc4231 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4232 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4233 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4234 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4233, i64 %133
  %list_tag_base_slot_base4235 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4236 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4235, i64 %133
  store ptr %list_values_alloc4231, ptr %list_value_base_slot4234, align 8
  store ptr %list_tags_alloc4232, ptr %list_tag_base_slot4236, align 8
  %list_length_ptr_base4239 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4240 = getelementptr inbounds i32, ptr %list_length_ptr_base4239, i64 %133
  %list_len4241 = load i32, ptr %list_length_ptr4240, align 4
  %list_capacity_ptr_base4243 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4244 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4243, i64 %133
  %list_capacity4245 = load i32, ptr %list_capacity_ptr4244, align 4
  %list_needs_growth4246.not = icmp ult i32 %list_len4241, %list_capacity4245
  br i1 %list_needs_growth4246.not, label %list_grow_after4248, label %list_grow4247

list_grow4247:                                    ; preds = %list_table_grow_after4213
  %list_capacity_doubled4249 = shl i32 %list_capacity4245, 1
  %list_required_capacity4250 = add i32 %list_len4241, 1
  %list_new_capacity4252 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4249, i32 %list_required_capacity4250)
  %list_value_bytes4253 = shl i32 %list_new_capacity4252, 3
  %list_tag_bytes4254 = shl i32 %list_new_capacity4252, 2
  %old_list_values4259 = load ptr, ptr %list_value_base_slot4234, align 8
  %new_list_values4261 = tail call ptr @realloc(ptr %old_list_values4259, i32 %list_value_bytes4253)
  %new_list_tags4262 = tail call ptr @realloc(ptr %list_tags_alloc4232, i32 %list_tag_bytes4254)
  store ptr %new_list_values4261, ptr %list_value_base_slot4234, align 8
  store ptr %new_list_tags4262, ptr %list_tag_base_slot4236, align 8
  store i32 %list_new_capacity4252, ptr %list_capacity_ptr4244, align 4
  br label %list_grow_after4248

list_grow_after4248:                              ; preds = %list_grow4247, %list_table_grow_after4213
  %list_value_base_slot_base4264 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4265 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4264, i64 %133
  %list_value_base4266 = load ptr, ptr %list_value_base_slot4265, align 8
  %134 = sext i32 %list_len4241 to i64
  %list_value_ptr4267 = getelementptr inbounds double, ptr %list_value_base4266, i64 %134
  %list_tag_base_slot_base4268 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4269 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4268, i64 %133
  %list_tag_base4270 = load ptr, ptr %list_tag_base_slot4269, align 8
  %list_tag_ptr4271 = getelementptr inbounds i32, ptr %list_tag_base4270, i64 %134
  store double 6.000000e+00, ptr %list_value_ptr4267, align 8
  store i32 0, ptr %list_tag_ptr4271, align 4
  %list_len_inc4272 = add i32 %list_len4241, 1
  store i32 %list_len_inc4272, ptr %list_length_ptr4240, align 4
  %list_length_ptr_base4290 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4291 = getelementptr inbounds i32, ptr %list_length_ptr_base4290, i64 %133
  %list_len4292 = load i32, ptr %list_length_ptr4291, align 4
  %extend_loop_keep_going42985382.not = icmp eq i32 %list_len4292, 0
  br i1 %extend_loop_keep_going42985382.not, label %extend_loop_after4296, label %extend_loop_body4295

extend_loop_body4295:                             ; preds = %list_grow_after4248, %list_grow_after4321
  %storemerge53005383 = phi i32 [ %extend_loop_next4347, %list_grow_after4321 ], [ 0, %list_grow_after4248 ]
  %list_value_base_slot_base4301 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4302 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4301, i64 %133
  %list_value_base4303 = load ptr, ptr %list_value_base_slot4302, align 8
  %135 = sext i32 %storemerge53005383 to i64
  %list_value_ptr4304 = getelementptr inbounds double, ptr %list_value_base4303, i64 %135
  %list_tag_base_slot_base4305 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4306 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4305, i64 %133
  %list_tag_base4307 = load ptr, ptr %list_tag_base_slot4306, align 8
  %list_tag_ptr4308 = getelementptr inbounds i32, ptr %list_tag_base4307, i64 %135
  %list_value4309 = load double, ptr %list_value_ptr4304, align 8
  %list_tag4310 = load i32, ptr %list_tag_ptr4308, align 4
  %list_length_ptr_base4312 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4313 = getelementptr inbounds i32, ptr %list_length_ptr_base4312, i64 %130
  %list_len4314 = load i32, ptr %list_length_ptr4313, align 4
  %list_capacity_ptr_base4316 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4317 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4316, i64 %130
  %list_capacity4318 = load i32, ptr %list_capacity_ptr4317, align 4
  %list_needs_growth4319.not = icmp ult i32 %list_len4314, %list_capacity4318
  br i1 %list_needs_growth4319.not, label %list_grow_after4321, label %list_grow4320

extend_loop_after4296:                            ; preds = %list_grow_after4321, %list_grow_after4248
  %putchar5301 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base4401 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4402 = getelementptr inbounds i32, ptr %list_length_ptr_base4401, i64 %130
  %list_len4403 = load i32, ptr %list_length_ptr4402, align 4
  %print_list_keep_going44095384.not = icmp eq i32 %list_len4403, 0
  br i1 %print_list_keep_going44095384.not, label %print_list_after4407, label %print_list_value4413.peel

print_list_value4413.peel:                        ; preds = %extend_loop_after4296
  %list_value_base_slot_base4416.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4417.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4416.peel, i64 %130
  %list_value_base4418.peel = load ptr, ptr %list_value_base_slot4417.peel, align 8
  %list_value4424.peel = load double, ptr %list_value_base4418.peel, align 8
  %print_inline_number_call4426.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value4424.peel)
  %print_list_keep_going4409.peel.not = icmp eq i32 %list_len4403, 1
  br i1 %print_list_keep_going4409.peel.not, label %print_list_after4407, label %print_list_body4406

list_grow4320:                                    ; preds = %extend_loop_body4295
  %list_capacity_doubled4322 = shl i32 %list_capacity4318, 1
  %list_required_capacity4323 = add i32 %list_len4314, 1
  %list_new_capacity4325 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4322, i32 %list_required_capacity4323)
  %list_value_bytes4326 = shl i32 %list_new_capacity4325, 3
  %list_tag_bytes4327 = shl i32 %list_new_capacity4325, 2
  %list_value_base_slot4329 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4301, i64 %130
  %list_tag_base_slot4331 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4305, i64 %130
  %old_list_values4332 = load ptr, ptr %list_value_base_slot4329, align 8
  %old_list_tags4333 = load ptr, ptr %list_tag_base_slot4331, align 8
  %new_list_values4334 = tail call ptr @realloc(ptr %old_list_values4332, i32 %list_value_bytes4326)
  %new_list_tags4335 = tail call ptr @realloc(ptr %old_list_tags4333, i32 %list_tag_bytes4327)
  store ptr %new_list_values4334, ptr %list_value_base_slot4329, align 8
  store ptr %new_list_tags4335, ptr %list_tag_base_slot4331, align 8
  store i32 %list_new_capacity4325, ptr %list_capacity_ptr4317, align 4
  br label %list_grow_after4321

list_grow_after4321:                              ; preds = %list_grow4320, %extend_loop_body4295
  %list_value_base_slot_base4337 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4338 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4337, i64 %130
  %list_value_base4339 = load ptr, ptr %list_value_base_slot4338, align 8
  %136 = sext i32 %list_len4314 to i64
  %list_value_ptr4340 = getelementptr inbounds double, ptr %list_value_base4339, i64 %136
  %list_tag_base_slot_base4341 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4342 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4341, i64 %130
  %list_tag_base4343 = load ptr, ptr %list_tag_base_slot4342, align 8
  %list_tag_ptr4344 = getelementptr inbounds i32, ptr %list_tag_base4343, i64 %136
  store double %list_value4309, ptr %list_value_ptr4340, align 8
  store i32 %list_tag4310, ptr %list_tag_ptr4344, align 4
  %list_len_inc4345 = add i32 %list_len4314, 1
  store i32 %list_len_inc4345, ptr %list_length_ptr4313, align 4
  %extend_loop_next4347 = add nuw i32 %storemerge53005383, 1
  %extend_loop_keep_going4298 = icmp ult i32 %extend_loop_next4347, %list_len4292
  br i1 %extend_loop_keep_going4298, label %extend_loop_body4295, label %extend_loop_after4296

print_list_body4406:                              ; preds = %print_list_value4413.peel, %print_list_body4406
  %storemerge53025385 = phi i32 [ %print_list_next4428, %print_list_body4406 ], [ 1, %print_list_value4413.peel ]
  %print_list_comma_call4414 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base4416 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4417 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4416, i64 %130
  %list_value_base4418 = load ptr, ptr %list_value_base_slot4417, align 8
  %137 = sext i32 %storemerge53025385 to i64
  %list_value_ptr4419 = getelementptr inbounds double, ptr %list_value_base4418, i64 %137
  %list_value4424 = load double, ptr %list_value_ptr4419, align 8
  %print_inline_number_call4426 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value4424)
  %print_list_next4428 = add nuw i32 %storemerge53025385, 1
  %print_list_keep_going4409 = icmp ult i32 %print_list_next4428, %list_len4403
  br i1 %print_list_keep_going4409, label %print_list_body4406, label %print_list_after4407, !llvm.loop !14

print_list_after4407:                             ; preds = %print_list_body4406, %print_list_value4413.peel, %extend_loop_after4296
  %puts5303 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  %list_id4520 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4521 = add i32 %list_id4520, 1
  store i32 %next_list_id4521, ptr @pyib_next_list_id, align 4
  %list_table_capacity4522 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4523.not = icmp ult i32 %list_id4520, %list_table_capacity4522
  br i1 %list_table_needs_growth4523.not, label %list_table_grow_after4525, label %list_table_grow4524

list_table_grow4524:                              ; preds = %print_list_after4407
  %list_table_is_empty4526 = icmp eq i32 %list_table_capacity4522, 0
  %list_table_doubled4527 = shl i32 %list_table_capacity4522, 1
  %list_table_new_capacity4528 = select i1 %list_table_is_empty4526, i32 256, i32 %list_table_doubled4527
  %list_table_ptr_bytes4529 = shl i32 %list_table_new_capacity4528, 3
  %list_table_i32_bytes4530 = shl i32 %list_table_new_capacity4528, 2
  %list_table_old4531 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4532 = tail call ptr @realloc(ptr %list_table_old4531, i32 %list_table_ptr_bytes4529)
  store ptr %list_table_new4532, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4533 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4534 = tail call ptr @realloc(ptr %list_table_old4533, i32 %list_table_ptr_bytes4529)
  store ptr %list_table_new4534, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4535 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4536 = tail call ptr @realloc(ptr %list_table_old4535, i32 %list_table_i32_bytes4530)
  store ptr %list_table_new4536, ptr @pyib_list_lengths, align 8
  %list_table_old4537 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4538 = tail call ptr @realloc(ptr %list_table_old4537, i32 %list_table_i32_bytes4530)
  store ptr %list_table_new4538, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4528, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4525

list_table_grow_after4525:                        ; preds = %list_table_grow4524, %print_list_after4407
  %list_length_ptr_base4539 = load ptr, ptr @pyib_list_lengths, align 8
  %138 = sext i32 %list_id4520 to i64
  %list_length_ptr4540 = getelementptr inbounds i32, ptr %list_length_ptr_base4539, i64 %138
  store i32 0, ptr %list_length_ptr4540, align 4
  %list_capacity_ptr_base4541 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4542 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4541, i64 %138
  store i32 8, ptr %list_capacity_ptr4542, align 4
  %list_values_alloc4543 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4544 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4545 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4546 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4545, i64 %138
  %list_tag_base_slot_base4547 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4548 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4547, i64 %138
  store ptr %list_values_alloc4543, ptr %list_value_base_slot4546, align 8
  store ptr %list_tags_alloc4544, ptr %list_tag_base_slot4548, align 8
  %list_id4596 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4597 = add i32 %list_id4596, 1
  store i32 %next_list_id4597, ptr @pyib_next_list_id, align 4
  %list_table_capacity4598 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4599.not = icmp ult i32 %list_id4596, %list_table_capacity4598
  br i1 %list_table_needs_growth4599.not, label %list_table_grow_after4601, label %list_table_grow4600

list_table_grow4600:                              ; preds = %list_table_grow_after4525
  %list_table_is_empty4602 = icmp eq i32 %list_table_capacity4598, 0
  %list_table_doubled4603 = shl i32 %list_table_capacity4598, 1
  %list_table_new_capacity4604 = select i1 %list_table_is_empty4602, i32 256, i32 %list_table_doubled4603
  %list_table_ptr_bytes4605 = shl i32 %list_table_new_capacity4604, 3
  %list_table_i32_bytes4606 = shl i32 %list_table_new_capacity4604, 2
  %list_table_new4608 = tail call ptr @realloc(ptr %list_value_base_slot_base4545, i32 %list_table_ptr_bytes4605)
  store ptr %list_table_new4608, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4609 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4610 = tail call ptr @realloc(ptr %list_table_old4609, i32 %list_table_ptr_bytes4605)
  store ptr %list_table_new4610, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4611 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4612 = tail call ptr @realloc(ptr %list_table_old4611, i32 %list_table_i32_bytes4606)
  store ptr %list_table_new4612, ptr @pyib_list_lengths, align 8
  %list_table_old4613 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4614 = tail call ptr @realloc(ptr %list_table_old4613, i32 %list_table_i32_bytes4606)
  store ptr %list_table_new4614, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4604, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4601

list_table_grow_after4601:                        ; preds = %list_table_grow4600, %list_table_grow_after4525
  %list_length_ptr_base4615 = load ptr, ptr @pyib_list_lengths, align 8
  %139 = sext i32 %list_id4596 to i64
  %list_length_ptr4616 = getelementptr inbounds i32, ptr %list_length_ptr_base4615, i64 %139
  store i32 0, ptr %list_length_ptr4616, align 4
  %list_capacity_ptr_base4617 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4618 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4617, i64 %139
  store i32 8, ptr %list_capacity_ptr4618, align 4
  %list_values_alloc4619 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4620 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4621 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4622 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4621, i64 %139
  %list_tag_base_slot_base4623 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4624 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4623, i64 %139
  store ptr %list_values_alloc4619, ptr %list_value_base_slot4622, align 8
  store ptr %list_tags_alloc4620, ptr %list_tag_base_slot4624, align 8
  %list_length_ptr_base4627 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4628 = getelementptr inbounds i32, ptr %list_length_ptr_base4627, i64 %139
  %list_len4629 = load i32, ptr %list_length_ptr4628, align 4
  %list_capacity_ptr_base4631 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4632 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4631, i64 %139
  %list_capacity4633 = load i32, ptr %list_capacity_ptr4632, align 4
  %list_needs_growth4634.not = icmp ult i32 %list_len4629, %list_capacity4633
  br i1 %list_needs_growth4634.not, label %list_grow_after4636, label %list_grow4635

list_grow4635:                                    ; preds = %list_table_grow_after4601
  %list_capacity_doubled4637 = shl i32 %list_capacity4633, 1
  %list_required_capacity4638 = add i32 %list_len4629, 1
  %list_new_capacity4640 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4637, i32 %list_required_capacity4638)
  %list_value_bytes4641 = shl i32 %list_new_capacity4640, 3
  %list_tag_bytes4642 = shl i32 %list_new_capacity4640, 2
  %old_list_values4647 = load ptr, ptr %list_value_base_slot4622, align 8
  %new_list_values4649 = tail call ptr @realloc(ptr %old_list_values4647, i32 %list_value_bytes4641)
  %new_list_tags4650 = tail call ptr @realloc(ptr %list_tags_alloc4620, i32 %list_tag_bytes4642)
  store ptr %new_list_values4649, ptr %list_value_base_slot4622, align 8
  store ptr %new_list_tags4650, ptr %list_tag_base_slot4624, align 8
  store i32 %list_new_capacity4640, ptr %list_capacity_ptr4632, align 4
  br label %list_grow_after4636

list_grow_after4636:                              ; preds = %list_grow4635, %list_table_grow_after4601
  %list_value_base_slot_base4652 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4653 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4652, i64 %139
  %list_value_base4654 = load ptr, ptr %list_value_base_slot4653, align 8
  %140 = sext i32 %list_len4629 to i64
  %list_value_ptr4655 = getelementptr inbounds double, ptr %list_value_base4654, i64 %140
  %list_tag_base_slot_base4656 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4657 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4656, i64 %139
  %list_tag_base4658 = load ptr, ptr %list_tag_base_slot4657, align 8
  %list_tag_ptr4659 = getelementptr inbounds i32, ptr %list_tag_base4658, i64 %140
  store double 1.000000e+01, ptr %list_value_ptr4655, align 8
  store i32 0, ptr %list_tag_ptr4659, align 4
  %list_len_inc4660 = add i32 %list_len4629, 1
  store i32 %list_len_inc4660, ptr %list_length_ptr4628, align 4
  %list_length_ptr_base4662 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4663 = getelementptr inbounds i32, ptr %list_length_ptr_base4662, i64 %139
  %list_len4664 = load i32, ptr %list_length_ptr4663, align 4
  %list_capacity_ptr_base4666 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4667 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4666, i64 %139
  %list_capacity4668 = load i32, ptr %list_capacity_ptr4667, align 4
  %list_needs_growth4669.not = icmp ult i32 %list_len4664, %list_capacity4668
  br i1 %list_needs_growth4669.not, label %list_grow_after4671, label %list_grow4670

list_grow4670:                                    ; preds = %list_grow_after4636
  %list_capacity_doubled4672 = shl i32 %list_capacity4668, 1
  %list_required_capacity4673 = add i32 %list_len4664, 1
  %list_new_capacity4675 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4672, i32 %list_required_capacity4673)
  %list_value_bytes4676 = shl i32 %list_new_capacity4675, 3
  %list_tag_bytes4677 = shl i32 %list_new_capacity4675, 2
  %old_list_values4682 = load ptr, ptr %list_value_base_slot4653, align 8
  %old_list_tags4683 = load ptr, ptr %list_tag_base_slot4657, align 8
  %new_list_values4684 = tail call ptr @realloc(ptr %old_list_values4682, i32 %list_value_bytes4676)
  %new_list_tags4685 = tail call ptr @realloc(ptr %old_list_tags4683, i32 %list_tag_bytes4677)
  store ptr %new_list_values4684, ptr %list_value_base_slot4653, align 8
  store ptr %new_list_tags4685, ptr %list_tag_base_slot4657, align 8
  store i32 %list_new_capacity4675, ptr %list_capacity_ptr4667, align 4
  br label %list_grow_after4671

list_grow_after4671:                              ; preds = %list_grow4670, %list_grow_after4636
  %list_value_base_slot_base4687 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4688 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4687, i64 %139
  %list_value_base4689 = load ptr, ptr %list_value_base_slot4688, align 8
  %141 = sext i32 %list_len4664 to i64
  %list_value_ptr4690 = getelementptr inbounds double, ptr %list_value_base4689, i64 %141
  %list_tag_base_slot_base4691 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4692 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4691, i64 %139
  %list_tag_base4693 = load ptr, ptr %list_tag_base_slot4692, align 8
  %list_tag_ptr4694 = getelementptr inbounds i32, ptr %list_tag_base4693, i64 %141
  store double 2.000000e+01, ptr %list_value_ptr4690, align 8
  store i32 0, ptr %list_tag_ptr4694, align 4
  %list_len_inc4695 = add i32 %list_len4664, 1
  store i32 %list_len_inc4695, ptr %list_length_ptr4663, align 4
  %list_length_ptr_base4713 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4714 = getelementptr inbounds i32, ptr %list_length_ptr_base4713, i64 %139
  %list_len4715 = load i32, ptr %list_length_ptr4714, align 4
  %extend_loop_keep_going47215386.not = icmp eq i32 %list_len4715, 0
  br i1 %extend_loop_keep_going47215386.not, label %extend_loop_after4719, label %extend_loop_body4718.lr.ph

extend_loop_body4718.lr.ph:                       ; preds = %list_grow_after4671
  %142 = sext i32 %list_id4520 to i64
  br label %extend_loop_body4718

extend_loop_body4718:                             ; preds = %extend_loop_body4718.lr.ph, %list_grow_after4744
  %storemerge53045387 = phi i32 [ 0, %extend_loop_body4718.lr.ph ], [ %extend_loop_next4770, %list_grow_after4744 ]
  %list_value_base_slot_base4724 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4725 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4724, i64 %139
  %list_value_base4726 = load ptr, ptr %list_value_base_slot4725, align 8
  %143 = sext i32 %storemerge53045387 to i64
  %list_value_ptr4727 = getelementptr inbounds double, ptr %list_value_base4726, i64 %143
  %list_tag_base_slot_base4728 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4729 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4728, i64 %139
  %list_tag_base4730 = load ptr, ptr %list_tag_base_slot4729, align 8
  %list_tag_ptr4731 = getelementptr inbounds i32, ptr %list_tag_base4730, i64 %143
  %list_value4732 = load double, ptr %list_value_ptr4727, align 8
  %list_tag4733 = load i32, ptr %list_tag_ptr4731, align 4
  %list_length_ptr_base4735 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4736 = getelementptr inbounds i32, ptr %list_length_ptr_base4735, i64 %142
  %list_len4737 = load i32, ptr %list_length_ptr4736, align 4
  %list_capacity_ptr_base4739 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4740 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4739, i64 %142
  %list_capacity4741 = load i32, ptr %list_capacity_ptr4740, align 4
  %list_needs_growth4742.not = icmp ult i32 %list_len4737, %list_capacity4741
  br i1 %list_needs_growth4742.not, label %list_grow_after4744, label %list_grow4743

extend_loop_after4719:                            ; preds = %list_grow_after4744, %list_grow_after4671
  %putchar5305 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base4824 = load ptr, ptr @pyib_list_lengths, align 8
  %144 = sext i32 %list_id4520 to i64
  %list_length_ptr4825 = getelementptr inbounds i32, ptr %list_length_ptr_base4824, i64 %144
  %list_len4826 = load i32, ptr %list_length_ptr4825, align 4
  %print_list_keep_going48325388.not = icmp eq i32 %list_len4826, 0
  br i1 %print_list_keep_going48325388.not, label %print_list_after4830, label %print_list_value4836.peel

print_list_value4836.peel:                        ; preds = %extend_loop_after4719
  %list_value_base_slot_base4839.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4840.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4839.peel, i64 %144
  %list_value_base4841.peel = load ptr, ptr %list_value_base_slot4840.peel, align 8
  %list_value4847.peel = load double, ptr %list_value_base4841.peel, align 8
  %print_inline_number_call4849.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value4847.peel)
  %print_list_keep_going4832.peel.not = icmp eq i32 %list_len4826, 1
  br i1 %print_list_keep_going4832.peel.not, label %print_list_after4830, label %print_list_body4829

list_grow4743:                                    ; preds = %extend_loop_body4718
  %list_capacity_doubled4745 = shl i32 %list_capacity4741, 1
  %list_required_capacity4746 = add i32 %list_len4737, 1
  %list_new_capacity4748 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4745, i32 %list_required_capacity4746)
  %list_value_bytes4749 = shl i32 %list_new_capacity4748, 3
  %list_tag_bytes4750 = shl i32 %list_new_capacity4748, 2
  %list_value_base_slot4752 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4724, i64 %142
  %list_tag_base_slot4754 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4728, i64 %142
  %old_list_values4755 = load ptr, ptr %list_value_base_slot4752, align 8
  %old_list_tags4756 = load ptr, ptr %list_tag_base_slot4754, align 8
  %new_list_values4757 = tail call ptr @realloc(ptr %old_list_values4755, i32 %list_value_bytes4749)
  %new_list_tags4758 = tail call ptr @realloc(ptr %old_list_tags4756, i32 %list_tag_bytes4750)
  store ptr %new_list_values4757, ptr %list_value_base_slot4752, align 8
  store ptr %new_list_tags4758, ptr %list_tag_base_slot4754, align 8
  store i32 %list_new_capacity4748, ptr %list_capacity_ptr4740, align 4
  br label %list_grow_after4744

list_grow_after4744:                              ; preds = %list_grow4743, %extend_loop_body4718
  %list_value_base_slot_base4760 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4761 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4760, i64 %142
  %list_value_base4762 = load ptr, ptr %list_value_base_slot4761, align 8
  %145 = sext i32 %list_len4737 to i64
  %list_value_ptr4763 = getelementptr inbounds double, ptr %list_value_base4762, i64 %145
  %list_tag_base_slot_base4764 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4765 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4764, i64 %142
  %list_tag_base4766 = load ptr, ptr %list_tag_base_slot4765, align 8
  %list_tag_ptr4767 = getelementptr inbounds i32, ptr %list_tag_base4766, i64 %145
  store double %list_value4732, ptr %list_value_ptr4763, align 8
  store i32 %list_tag4733, ptr %list_tag_ptr4767, align 4
  %list_len_inc4768 = add i32 %list_len4737, 1
  store i32 %list_len_inc4768, ptr %list_length_ptr4736, align 4
  %extend_loop_next4770 = add nuw i32 %storemerge53045387, 1
  %extend_loop_keep_going4721 = icmp ult i32 %extend_loop_next4770, %list_len4715
  br i1 %extend_loop_keep_going4721, label %extend_loop_body4718, label %extend_loop_after4719

print_list_body4829:                              ; preds = %print_list_value4836.peel, %print_list_body4829
  %storemerge53065389 = phi i32 [ %print_list_next4851, %print_list_body4829 ], [ 1, %print_list_value4836.peel ]
  %print_list_comma_call4837 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.251)
  %list_value_base_slot_base4839 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4840 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4839, i64 %144
  %list_value_base4841 = load ptr, ptr %list_value_base_slot4840, align 8
  %146 = sext i32 %storemerge53065389 to i64
  %list_value_ptr4842 = getelementptr inbounds double, ptr %list_value_base4841, i64 %146
  %list_value4847 = load double, ptr %list_value_ptr4842, align 8
  %print_inline_number_call4849 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.252, double %list_value4847)
  %print_list_next4851 = add nuw i32 %storemerge53065389, 1
  %print_list_keep_going4832 = icmp ult i32 %print_list_next4851, %list_len4826
  br i1 %print_list_keep_going4832, label %print_list_body4829, label %print_list_after4830, !llvm.loop !15

print_list_after4830:                             ; preds = %print_list_body4829, %print_list_value4836.peel, %extend_loop_after4719
  %puts5307 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  ret void
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 16)
  %string_lengths_alloc = tail call ptr @malloc(i32 8)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str.295, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str.294, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 5, ptr %string_init_len_slot2, align 4
  tail call fastcc void @py_main()
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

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
!12 = distinct !{!12, !1}
!13 = distinct !{!13, !1}
!14 = distinct !{!14, !1}
!15 = distinct !{!15, !1}
