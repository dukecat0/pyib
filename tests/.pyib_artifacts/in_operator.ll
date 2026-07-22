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
@fmt_print.253 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [11 x i8] c"found four\00", align 1
@str_data_1 = private unnamed_addr constant [15 x i8] c"no ninety-nine\00", align 1
@str.315 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.316 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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

b164:                                             ; preds = %list_count_after3105.loopexit
  %string_ptrs_base3173 = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr3175 = load ptr, ptr %string_ptrs_base3173, align 8
  %puts4511 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3175)
  br label %b172

b172:                                             ; preds = %print_after2935, %b164, %list_count_after3105.loopexit
  %list_length_ptr_base3320 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3321 = getelementptr inbounds i32, ptr %list_length_ptr_base3320, i64 %9
  %list_len3322 = load i32, ptr %list_length_ptr3321, align 4
  %list_count_keep_going33294627.not = icmp eq i32 %list_len3322, 0
  br i1 %list_count_keep_going33294627.not, label %b180, label %list_count_body3326.lr.ph

list_count_body3326.lr.ph:                        ; preds = %b172
  %list_value_base_slot_base3332 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3333 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3332, i64 %9
  %list_value_base3334 = load ptr, ptr %list_value_base_slot3333, align 8
  %list_tag_base_slot_base3336 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3337 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3336, i64 %9
  %list_tag_base3338 = load ptr, ptr %list_tag_base_slot3337, align 8
  br label %list_count_body3326

b180:                                             ; preds = %b172, %list_count_after3327.loopexit
  %string_ptrs_base3397 = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot3398 = getelementptr inbounds nuw i8, ptr %string_ptrs_base3397, i64 8
  %string_ptr3399 = load ptr, ptr %string_ptr_slot3398, align 8
  %puts4512 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3399)
  br label %b188

b188:                                             ; preds = %b180, %list_count_after3327.loopexit
  %iter200_current = alloca double, align 8
  store double 0.000000e+00, ptr %iter200_current, align 8
  %list_length_ptr_base3600 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3601 = getelementptr inbounds i32, ptr %list_length_ptr_base3600, i64 %9
  %list_value_base_slot_base3612 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3613 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3612, i64 %9
  %list_tag_base_slot_base3616 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3617 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3616, i64 %9
  %iter200_current.promoted4640 = load double, ptr %iter200_current, align 8
  %iter_has_next_pos27 = fcmp olt double %iter200_current.promoted4640, 8.000000e+00
  br i1 %iter_has_next_pos27, label %for200_yield.lr.ph.preheader, label %b222

for200_yield.lr.ph.preheader:                     ; preds = %b188
  %list_len3602 = load i32, ptr %list_length_ptr3601, align 4
  %list_count_keep_going36094634.not = icmp eq i32 %list_len3602, 0
  br label %for200_yield.lr.ph

for200_yield.lr.ph:                               ; preds = %for200_yield.lr.ph.preheader, %b212
  %present_num.0.ph9 = phi double [ %fadd, %b212 ], [ 0.000000e+00, %for200_yield.lr.ph.preheader ]
  %iter_next.lcssa46418 = phi double [ %iter_next, %b212 ], [ %iter200_current.promoted4640, %for200_yield.lr.ph.preheader ]
  br label %for200_yield

b212:                                             ; preds = %list_count_after3607.loopexit
  %fadd = fadd double %present_num.0.ph9, 1.000000e+00
  %iter_has_next_pos2 = fcmp olt double %iter_next, 8.000000e+00
  br i1 %iter_has_next_pos2, label %for200_yield.lr.ph, label %b222

b222:                                             ; preds = %b212, %b200.backedge, %b188
  %present_num.0.ph.lcssa = phi double [ 0.000000e+00, %b188 ], [ %present_num.0.ph9, %b200.backedge ], [ %fadd, %b212 ]
  %iter_next4639.lcssa = phi double [ %iter200_current.promoted4640, %b188 ], [ %iter_next, %b200.backedge ], [ %iter_next, %b212 ]
  store double %iter_next4639.lcssa, ptr %iter200_current, align 8
  %print_number_call3820 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.253, double %present_num.0.ph.lcssa)
  %list_id3831 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3832 = add i32 %list_id3831, 1
  store i32 %next_list_id3832, ptr @pyib_next_list_id, align 4
  %list_table_capacity3833 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3834.not = icmp ult i32 %list_id3831, %list_table_capacity3833
  br i1 %list_table_needs_growth3834.not, label %list_table_grow_after3836, label %list_table_grow3835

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
  %list_length_ptr_base120 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr121 = getelementptr inbounds i32, ptr %list_length_ptr_base120, i64 %1
  %list_len122 = load i32, ptr %list_length_ptr121, align 4
  %list_capacity_ptr_base124 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr125 = getelementptr inbounds i32, ptr %list_capacity_ptr_base124, i64 %1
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
  %list_value_base_slot146 = getelementptr inbounds ptr, ptr %list_value_base_slot_base145, i64 %1
  %list_value_base147 = load ptr, ptr %list_value_base_slot146, align 8
  %5 = sext i32 %list_len122 to i64
  %list_value_ptr148 = getelementptr inbounds double, ptr %list_value_base147, i64 %5
  %list_tag_base_slot_base149 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot150 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base149, i64 %1
  %list_tag_base151 = load ptr, ptr %list_tag_base_slot150, align 8
  %list_tag_ptr152 = getelementptr inbounds i32, ptr %list_tag_base151, i64 %5
  store double 4.000000e+00, ptr %list_value_ptr148, align 8
  store i32 0, ptr %list_tag_ptr152, align 4
  %list_len_inc153 = add i32 %list_len122, 1
  store i32 %list_len_inc153, ptr %list_length_ptr121, align 4
  %list_length_ptr_base155 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr156 = getelementptr inbounds i32, ptr %list_length_ptr_base155, i64 %1
  %list_len157 = load i32, ptr %list_length_ptr156, align 4
  %list_capacity_ptr_base159 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr160 = getelementptr inbounds i32, ptr %list_capacity_ptr_base159, i64 %1
  %list_capacity161 = load i32, ptr %list_capacity_ptr160, align 4
  %list_needs_growth162.not = icmp ult i32 %list_len157, %list_capacity161
  br i1 %list_needs_growth162.not, label %list_grow_after164, label %list_grow163

list_grow163:                                     ; preds = %list_grow_after129
  %list_capacity_doubled165 = shl i32 %list_capacity161, 1
  %list_required_capacity166 = add i32 %list_len157, 1
  %list_new_capacity168 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled165, i32 %list_required_capacity166)
  %list_value_bytes169 = shl i32 %list_new_capacity168, 3
  %list_tag_bytes170 = shl i32 %list_new_capacity168, 2
  %old_list_values175 = load ptr, ptr %list_value_base_slot146, align 8
  %old_list_tags176 = load ptr, ptr %list_tag_base_slot150, align 8
  %new_list_values177 = tail call ptr @realloc(ptr %old_list_values175, i32 %list_value_bytes169)
  %new_list_tags178 = tail call ptr @realloc(ptr %old_list_tags176, i32 %list_tag_bytes170)
  store ptr %new_list_values177, ptr %list_value_base_slot146, align 8
  store ptr %new_list_tags178, ptr %list_tag_base_slot150, align 8
  store i32 %list_new_capacity168, ptr %list_capacity_ptr160, align 4
  br label %list_grow_after164

list_grow_after164:                               ; preds = %list_grow163, %list_grow_after129
  %list_value_base_slot_base180 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot181 = getelementptr inbounds ptr, ptr %list_value_base_slot_base180, i64 %1
  %list_value_base182 = load ptr, ptr %list_value_base_slot181, align 8
  %6 = sext i32 %list_len157 to i64
  %list_value_ptr183 = getelementptr inbounds double, ptr %list_value_base182, i64 %6
  %list_tag_base_slot_base184 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot185 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base184, i64 %1
  %list_tag_base186 = load ptr, ptr %list_tag_base_slot185, align 8
  %list_tag_ptr187 = getelementptr inbounds i32, ptr %list_tag_base186, i64 %6
  store double 5.000000e+00, ptr %list_value_ptr183, align 8
  store i32 0, ptr %list_tag_ptr187, align 4
  %list_len_inc188 = add i32 %list_len157, 1
  store i32 %list_len_inc188, ptr %list_length_ptr156, align 4
  %list_length_ptr_base200 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr201 = getelementptr inbounds i32, ptr %list_length_ptr_base200, i64 %1
  %list_len202 = load i32, ptr %list_length_ptr201, align 4
  %list_extend_keep_going4519.not = icmp eq i32 %list_len202, 0
  br i1 %list_extend_keep_going4519.not, label %list_extend_after, label %list_extend_body.lr.ph

list_extend_body.lr.ph:                           ; preds = %list_grow_after164
  %7 = sext i32 %list_id to i64
  br label %list_extend_body

list_extend_body:                                 ; preds = %list_extend_body.lr.ph, %list_grow_after222
  %storemerge4520 = phi i32 [ 0, %list_extend_body.lr.ph ], [ %list_extend_next, %list_grow_after222 ]
  %list_value_base_slot_base204 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot205 = getelementptr inbounds ptr, ptr %list_value_base_slot_base204, i64 %1
  %list_value_base206 = load ptr, ptr %list_value_base_slot205, align 8
  %8 = sext i32 %storemerge4520 to i64
  %list_value_ptr207 = getelementptr inbounds double, ptr %list_value_base206, i64 %8
  %list_tag_base_slot_base208 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot209 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base208, i64 %1
  %list_tag_base210 = load ptr, ptr %list_tag_base_slot209, align 8
  %list_tag_ptr211 = getelementptr inbounds i32, ptr %list_tag_base210, i64 %8
  %list_value = load double, ptr %list_value_ptr207, align 8
  %list_tag = load i32, ptr %list_tag_ptr211, align 4
  %list_length_ptr_base213 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr214 = getelementptr inbounds i32, ptr %list_length_ptr_base213, i64 %7
  %list_len215 = load i32, ptr %list_length_ptr214, align 4
  %list_capacity_ptr_base217 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr218 = getelementptr inbounds i32, ptr %list_capacity_ptr_base217, i64 %7
  %list_capacity219 = load i32, ptr %list_capacity_ptr218, align 4
  %list_needs_growth220.not = icmp ult i32 %list_len215, %list_capacity219
  br i1 %list_needs_growth220.not, label %list_grow_after222, label %list_grow221

list_extend_after:                                ; preds = %list_grow_after222, %list_grow_after164
  %list_length_ptr_base278 = load ptr, ptr @pyib_list_lengths, align 8
  %9 = sext i32 %list_id to i64
  %list_length_ptr279 = getelementptr inbounds i32, ptr %list_length_ptr_base278, i64 %9
  %list_len280 = load i32, ptr %list_length_ptr279, align 4
  %list_count_keep_going4523.not = icmp eq i32 %list_len280, 0
  br i1 %list_count_keep_going4523.not, label %print_false, label %list_count_body.lr.ph

list_count_body.lr.ph:                            ; preds = %list_extend_after
  %list_value_base_slot_base283 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot284 = getelementptr inbounds ptr, ptr %list_value_base_slot_base283, i64 %9
  %list_value_base285 = load ptr, ptr %list_value_base_slot284, align 8
  %list_tag_base_slot_base287 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot288 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base287, i64 %9
  %list_tag_base289 = load ptr, ptr %list_tag_base_slot288, align 8
  br label %list_count_body

list_grow221:                                     ; preds = %list_extend_body
  %list_capacity_doubled223 = shl i32 %list_capacity219, 1
  %list_required_capacity224 = add i32 %list_len215, 1
  %list_new_capacity226 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled223, i32 %list_required_capacity224)
  %list_value_bytes227 = shl i32 %list_new_capacity226, 3
  %list_tag_bytes228 = shl i32 %list_new_capacity226, 2
  %list_value_base_slot230 = getelementptr inbounds ptr, ptr %list_value_base_slot_base204, i64 %7
  %list_tag_base_slot232 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base208, i64 %7
  %old_list_values233 = load ptr, ptr %list_value_base_slot230, align 8
  %old_list_tags234 = load ptr, ptr %list_tag_base_slot232, align 8
  %new_list_values235 = tail call ptr @realloc(ptr %old_list_values233, i32 %list_value_bytes227)
  %new_list_tags236 = tail call ptr @realloc(ptr %old_list_tags234, i32 %list_tag_bytes228)
  store ptr %new_list_values235, ptr %list_value_base_slot230, align 8
  store ptr %new_list_tags236, ptr %list_tag_base_slot232, align 8
  store i32 %list_new_capacity226, ptr %list_capacity_ptr218, align 4
  br label %list_grow_after222

list_grow_after222:                               ; preds = %list_grow221, %list_extend_body
  %list_value_base_slot_base238 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot239 = getelementptr inbounds ptr, ptr %list_value_base_slot_base238, i64 %7
  %list_value_base240 = load ptr, ptr %list_value_base_slot239, align 8
  %10 = sext i32 %list_len215 to i64
  %list_value_ptr241 = getelementptr inbounds double, ptr %list_value_base240, i64 %10
  %list_tag_base_slot_base242 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot243 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base242, i64 %7
  %list_tag_base244 = load ptr, ptr %list_tag_base_slot243, align 8
  %list_tag_ptr245 = getelementptr inbounds i32, ptr %list_tag_base244, i64 %10
  store double %list_value, ptr %list_value_ptr241, align 8
  store i32 %list_tag, ptr %list_tag_ptr245, align 4
  %list_len_inc246 = add i32 %list_len215, 1
  store i32 %list_len_inc246, ptr %list_length_ptr214, align 4
  %list_extend_next = add nuw i32 %storemerge4520, 1
  %list_extend_keep_going = icmp ult i32 %list_extend_next, %list_len202
  br i1 %list_extend_keep_going, label %list_extend_body, label %list_extend_after

list_count_body:                                  ; preds = %list_count_body.lr.ph, %list_count_body
  %list_count_next29445214525 = phi i32 [ 0, %list_count_body.lr.ph ], [ %list_count_next294, %list_count_body ]
  %list_count_next45224524 = phi double [ 0.000000e+00, %list_count_body.lr.ph ], [ %list_count_next, %list_count_body ]
  %11 = sext i32 %list_count_next29445214525 to i64
  %list_value_ptr286 = getelementptr inbounds double, ptr %list_value_base285, i64 %11
  %list_tag_ptr290 = getelementptr inbounds i32, ptr %list_tag_base289, i64 %11
  %list_value291 = load double, ptr %list_value_ptr286, align 8
  %list_tag292 = load i32, ptr %list_tag_ptr290, align 4
  %value_tag_eq = icmp eq i32 %list_tag292, 0
  %value_eq = fcmp oeq double %list_value291, 3.000000e+00
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %list_count_addend = uitofp i1 %runtime_eq to double
  %list_count_next = fadd double %list_count_next45224524, %list_count_addend
  %list_count_next294 = add nuw i32 %list_count_next29445214525, 1
  %list_count_keep_going = icmp ult i32 %list_count_next294, %list_len280
  br i1 %list_count_keep_going, label %list_count_body, label %list_count_after.loopexit

list_count_after.loopexit:                        ; preds = %list_count_body
  %12 = fcmp ueq double %list_count_next, 0.000000e+00
  br i1 %12, label %print_false, label %print_after

print_after:                                      ; preds = %list_count_after.loopexit, %print_false
  %str.sink = phi ptr [ @str.315, %print_false ], [ @str.316, %list_count_after.loopexit ]
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.sink)
  %list_length_ptr_base389 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr390 = getelementptr inbounds i32, ptr %list_length_ptr_base389, i64 %9
  %list_len391 = load i32, ptr %list_length_ptr390, align 4
  %list_count_keep_going3984529.not = icmp eq i32 %list_len391, 0
  br i1 %list_count_keep_going3984529.not, label %print_false450, label %list_count_body395.lr.ph

list_count_body395.lr.ph:                         ; preds = %print_after
  %list_value_base_slot_base401 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot402 = getelementptr inbounds ptr, ptr %list_value_base_slot_base401, i64 %9
  %list_value_base403 = load ptr, ptr %list_value_base_slot402, align 8
  %list_tag_base_slot_base405 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot406 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base405, i64 %9
  %list_tag_base407 = load ptr, ptr %list_tag_base_slot406, align 8
  br label %list_count_body395

print_false:                                      ; preds = %list_extend_after, %list_count_after.loopexit
  br label %print_after

list_count_body395:                               ; preds = %list_count_body395.lr.ph, %list_count_body395
  %list_count_next41845274531 = phi i32 [ 0, %list_count_body395.lr.ph ], [ %list_count_next418, %list_count_body395 ]
  %list_count_next41645284530 = phi double [ 0.000000e+00, %list_count_body395.lr.ph ], [ %list_count_next416, %list_count_body395 ]
  %13 = sext i32 %list_count_next41845274531 to i64
  %list_value_ptr404 = getelementptr inbounds double, ptr %list_value_base403, i64 %13
  %list_tag_ptr408 = getelementptr inbounds i32, ptr %list_tag_base407, i64 %13
  %list_value409 = load double, ptr %list_value_ptr404, align 8
  %list_tag410 = load i32, ptr %list_tag_ptr408, align 4
  %value_tag_eq411 = icmp eq i32 %list_tag410, 0
  %value_eq412 = fcmp oeq double %list_value409, 6.000000e+00
  %runtime_eq413 = and i1 %value_eq412, %value_tag_eq411
  %list_count_addend415 = uitofp i1 %runtime_eq413 to double
  %list_count_next416 = fadd double %list_count_next41645284530, %list_count_addend415
  %list_count_next418 = add nuw i32 %list_count_next41845274531, 1
  %list_count_keep_going398 = icmp ult i32 %list_count_next418, %list_len391
  br i1 %list_count_keep_going398, label %list_count_body395, label %list_count_after396.loopexit

list_count_after396.loopexit:                     ; preds = %list_count_body395
  %14 = fcmp ueq double %list_count_next416, 0.000000e+00
  br i1 %14, label %print_false450, label %print_after438

print_after438:                                   ; preds = %list_count_after396.loopexit, %print_false450
  %str.293.sink = phi ptr [ @str.315, %print_false450 ], [ @str.316, %list_count_after396.loopexit ]
  %puts4491 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.293.sink)
  %list_length_ptr_base601 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr602 = getelementptr inbounds i32, ptr %list_length_ptr_base601, i64 %9
  %list_len603 = load i32, ptr %list_length_ptr602, align 4
  %list_count_keep_going6104536.not = icmp eq i32 %list_len603, 0
  br i1 %list_count_keep_going6104536.not, label %print_after650, label %list_count_body607.lr.ph

list_count_body607.lr.ph:                         ; preds = %print_after438
  %list_value_base_slot_base613 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot614 = getelementptr inbounds ptr, ptr %list_value_base_slot_base613, i64 %9
  %list_value_base615 = load ptr, ptr %list_value_base_slot614, align 8
  %list_tag_base_slot_base617 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot618 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base617, i64 %9
  %list_tag_base619 = load ptr, ptr %list_tag_base_slot618, align 8
  br label %list_count_body607

print_false450:                                   ; preds = %print_after, %list_count_after396.loopexit
  br label %print_after438

list_count_body607:                               ; preds = %list_count_body607.lr.ph, %list_count_body607
  %list_count_next63045344538 = phi i32 [ 0, %list_count_body607.lr.ph ], [ %list_count_next630, %list_count_body607 ]
  %list_count_next62845354537 = phi double [ 0.000000e+00, %list_count_body607.lr.ph ], [ %list_count_next628, %list_count_body607 ]
  %15 = sext i32 %list_count_next63045344538 to i64
  %list_value_ptr616 = getelementptr inbounds double, ptr %list_value_base615, i64 %15
  %list_tag_ptr620 = getelementptr inbounds i32, ptr %list_tag_base619, i64 %15
  %list_value621 = load double, ptr %list_value_ptr616, align 8
  %list_tag622 = load i32, ptr %list_tag_ptr620, align 4
  %value_tag_eq623 = icmp eq i32 %list_tag622, 0
  %value_eq624 = fcmp oeq double %list_value621, 6.000000e+00
  %runtime_eq625 = and i1 %value_eq624, %value_tag_eq623
  %list_count_addend627 = uitofp i1 %runtime_eq625 to double
  %list_count_next628 = fadd double %list_count_next62845354537, %list_count_addend627
  %list_count_next630 = add nuw i32 %list_count_next63045344538, 1
  %list_count_keep_going610 = icmp ult i32 %list_count_next630, %list_len603
  br i1 %list_count_keep_going610, label %list_count_body607, label %list_count_after608.loopexit

list_count_after608.loopexit:                     ; preds = %list_count_body607
  %16 = fcmp ueq double %list_count_next628, 0.000000e+00
  br i1 %16, label %print_after650, label %print_false662

print_after650:                                   ; preds = %list_count_after608.loopexit, %print_after438, %print_false662
  %str.295.sink = phi ptr [ @str.315, %print_false662 ], [ @str.316, %print_after438 ], [ @str.316, %list_count_after608.loopexit ]
  %puts4493 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.295.sink)
  %list_length_ptr_base813 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr814 = getelementptr inbounds i32, ptr %list_length_ptr_base813, i64 %9
  %list_len815 = load i32, ptr %list_length_ptr814, align 4
  %list_count_keep_going8224543.not = icmp eq i32 %list_len815, 0
  br i1 %list_count_keep_going8224543.not, label %print_after863, label %list_count_body819.lr.ph

list_count_body819.lr.ph:                         ; preds = %print_after650
  %list_value_base_slot_base825 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot826 = getelementptr inbounds ptr, ptr %list_value_base_slot_base825, i64 %9
  %list_value_base827 = load ptr, ptr %list_value_base_slot826, align 8
  %list_tag_base_slot_base829 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot830 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base829, i64 %9
  %list_tag_base831 = load ptr, ptr %list_tag_base_slot830, align 8
  br label %list_count_body819

print_false662:                                   ; preds = %list_count_after608.loopexit
  br label %print_after650

list_count_body819:                               ; preds = %list_count_body819.lr.ph, %list_count_body819
  %list_count_next84245414545 = phi i32 [ 0, %list_count_body819.lr.ph ], [ %list_count_next842, %list_count_body819 ]
  %list_count_next84045424544 = phi double [ 0.000000e+00, %list_count_body819.lr.ph ], [ %list_count_next840, %list_count_body819 ]
  %17 = sext i32 %list_count_next84245414545 to i64
  %list_value_ptr828 = getelementptr inbounds double, ptr %list_value_base827, i64 %17
  %list_tag_ptr832 = getelementptr inbounds i32, ptr %list_tag_base831, i64 %17
  %list_value833 = load double, ptr %list_value_ptr828, align 8
  %list_tag834 = load i32, ptr %list_tag_ptr832, align 4
  %value_tag_eq835 = icmp eq i32 %list_tag834, 0
  %value_eq836 = fcmp oeq double %list_value833, 1.000000e+00
  %runtime_eq837 = and i1 %value_eq836, %value_tag_eq835
  %list_count_addend839 = uitofp i1 %runtime_eq837 to double
  %list_count_next840 = fadd double %list_count_next84045424544, %list_count_addend839
  %list_count_next842 = add nuw i32 %list_count_next84245414545, 1
  %list_count_keep_going822 = icmp ult i32 %list_count_next842, %list_len815
  br i1 %list_count_keep_going822, label %list_count_body819, label %list_count_after820.loopexit

list_count_after820.loopexit:                     ; preds = %list_count_body819
  %18 = fcmp ueq double %list_count_next840, 0.000000e+00
  br i1 %18, label %print_after863, label %print_false875

print_after863:                                   ; preds = %list_count_after820.loopexit, %print_after650, %print_false875
  %str.297.sink = phi ptr [ @str.315, %print_false875 ], [ @str.316, %print_after650 ], [ @str.316, %list_count_after820.loopexit ]
  %puts4495 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.297.sink)
  %list_id1003 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1004 = add i32 %list_id1003, 1
  store i32 %next_list_id1004, ptr @pyib_next_list_id, align 4
  %list_table_capacity1005 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1006.not = icmp ult i32 %list_id1003, %list_table_capacity1005
  br i1 %list_table_needs_growth1006.not, label %list_table_grow_after1008, label %list_table_grow1007

print_false875:                                   ; preds = %list_count_after820.loopexit
  br label %print_after863

list_table_grow1007:                              ; preds = %print_after863
  %list_table_is_empty1009 = icmp eq i32 %list_table_capacity1005, 0
  %list_table_doubled1010 = shl i32 %list_table_capacity1005, 1
  %list_table_new_capacity1011 = select i1 %list_table_is_empty1009, i32 256, i32 %list_table_doubled1010
  %list_table_ptr_bytes1012 = shl i32 %list_table_new_capacity1011, 3
  %list_table_i32_bytes1013 = shl i32 %list_table_new_capacity1011, 2
  %list_table_old1014 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1015 = tail call ptr @realloc(ptr %list_table_old1014, i32 %list_table_ptr_bytes1012)
  store ptr %list_table_new1015, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1016 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1017 = tail call ptr @realloc(ptr %list_table_old1016, i32 %list_table_ptr_bytes1012)
  store ptr %list_table_new1017, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1018 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1019 = tail call ptr @realloc(ptr %list_table_old1018, i32 %list_table_i32_bytes1013)
  store ptr %list_table_new1019, ptr @pyib_list_lengths, align 8
  %list_table_old1020 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1021 = tail call ptr @realloc(ptr %list_table_old1020, i32 %list_table_i32_bytes1013)
  store ptr %list_table_new1021, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1011, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1008

list_table_grow_after1008:                        ; preds = %list_table_grow1007, %print_after863
  %list_length_ptr_base1022 = load ptr, ptr @pyib_list_lengths, align 8
  %19 = sext i32 %list_id1003 to i64
  %list_length_ptr1023 = getelementptr inbounds i32, ptr %list_length_ptr_base1022, i64 %19
  store i32 0, ptr %list_length_ptr1023, align 4
  %list_capacity_ptr_base1024 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1025 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1024, i64 %19
  store i32 8, ptr %list_capacity_ptr1025, align 4
  %list_values_alloc1026 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1027 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1028 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1029 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1028, i64 %19
  %list_tag_base_slot_base1030 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1031 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1030, i64 %19
  store ptr %list_values_alloc1026, ptr %list_value_base_slot1029, align 8
  store ptr %list_tags_alloc1027, ptr %list_tag_base_slot1031, align 8
  %list_length_ptr_base1034 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1035 = getelementptr inbounds i32, ptr %list_length_ptr_base1034, i64 %19
  %list_len1036 = load i32, ptr %list_length_ptr1035, align 4
  %list_capacity_ptr_base1038 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1039 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1038, i64 %19
  %list_capacity1040 = load i32, ptr %list_capacity_ptr1039, align 4
  %list_needs_growth1041.not = icmp ult i32 %list_len1036, %list_capacity1040
  br i1 %list_needs_growth1041.not, label %list_grow_after1043, label %list_grow1042

list_grow1042:                                    ; preds = %list_table_grow_after1008
  %list_capacity_doubled1044 = shl i32 %list_capacity1040, 1
  %list_required_capacity1045 = add i32 %list_len1036, 1
  %list_new_capacity1047 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1044, i32 %list_required_capacity1045)
  %list_value_bytes1048 = shl i32 %list_new_capacity1047, 3
  %list_tag_bytes1049 = shl i32 %list_new_capacity1047, 2
  %old_list_values1054 = load ptr, ptr %list_value_base_slot1029, align 8
  %new_list_values1056 = tail call ptr @realloc(ptr %old_list_values1054, i32 %list_value_bytes1048)
  %new_list_tags1057 = tail call ptr @realloc(ptr %list_tags_alloc1027, i32 %list_tag_bytes1049)
  store ptr %new_list_values1056, ptr %list_value_base_slot1029, align 8
  store ptr %new_list_tags1057, ptr %list_tag_base_slot1031, align 8
  store i32 %list_new_capacity1047, ptr %list_capacity_ptr1039, align 4
  br label %list_grow_after1043

list_grow_after1043:                              ; preds = %list_grow1042, %list_table_grow_after1008
  %list_value_base_slot_base1059 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1060 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1059, i64 %19
  %list_value_base1061 = load ptr, ptr %list_value_base_slot1060, align 8
  %20 = sext i32 %list_len1036 to i64
  %list_value_ptr1062 = getelementptr inbounds double, ptr %list_value_base1061, i64 %20
  %list_tag_base_slot_base1063 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1064 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1063, i64 %19
  %list_tag_base1065 = load ptr, ptr %list_tag_base_slot1064, align 8
  %list_tag_ptr1066 = getelementptr inbounds i32, ptr %list_tag_base1065, i64 %20
  store double 1.000000e+01, ptr %list_value_ptr1062, align 8
  store i32 0, ptr %list_tag_ptr1066, align 4
  %list_len_inc1067 = add i32 %list_len1036, 1
  store i32 %list_len_inc1067, ptr %list_length_ptr1035, align 4
  %list_length_ptr_base1069 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1070 = getelementptr inbounds i32, ptr %list_length_ptr_base1069, i64 %19
  %list_len1071 = load i32, ptr %list_length_ptr1070, align 4
  %list_capacity_ptr_base1073 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1074 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1073, i64 %19
  %list_capacity1075 = load i32, ptr %list_capacity_ptr1074, align 4
  %list_needs_growth1076.not = icmp ult i32 %list_len1071, %list_capacity1075
  br i1 %list_needs_growth1076.not, label %list_grow_after1078, label %list_grow1077

list_grow1077:                                    ; preds = %list_grow_after1043
  %list_capacity_doubled1079 = shl i32 %list_capacity1075, 1
  %list_required_capacity1080 = add i32 %list_len1071, 1
  %list_new_capacity1082 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1079, i32 %list_required_capacity1080)
  %list_value_bytes1083 = shl i32 %list_new_capacity1082, 3
  %list_tag_bytes1084 = shl i32 %list_new_capacity1082, 2
  %old_list_values1089 = load ptr, ptr %list_value_base_slot1060, align 8
  %old_list_tags1090 = load ptr, ptr %list_tag_base_slot1064, align 8
  %new_list_values1091 = tail call ptr @realloc(ptr %old_list_values1089, i32 %list_value_bytes1083)
  %new_list_tags1092 = tail call ptr @realloc(ptr %old_list_tags1090, i32 %list_tag_bytes1084)
  store ptr %new_list_values1091, ptr %list_value_base_slot1060, align 8
  store ptr %new_list_tags1092, ptr %list_tag_base_slot1064, align 8
  store i32 %list_new_capacity1082, ptr %list_capacity_ptr1074, align 4
  br label %list_grow_after1078

list_grow_after1078:                              ; preds = %list_grow1077, %list_grow_after1043
  %list_value_base_slot_base1094 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1095 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1094, i64 %19
  %list_value_base1096 = load ptr, ptr %list_value_base_slot1095, align 8
  %21 = sext i32 %list_len1071 to i64
  %list_value_ptr1097 = getelementptr inbounds double, ptr %list_value_base1096, i64 %21
  %list_tag_base_slot_base1098 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1099 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1098, i64 %19
  %list_tag_base1100 = load ptr, ptr %list_tag_base_slot1099, align 8
  %list_tag_ptr1101 = getelementptr inbounds i32, ptr %list_tag_base1100, i64 %21
  store double 2.000000e+01, ptr %list_value_ptr1097, align 8
  store i32 0, ptr %list_tag_ptr1101, align 4
  %list_len_inc1102 = add i32 %list_len1071, 1
  store i32 %list_len_inc1102, ptr %list_length_ptr1070, align 4
  %list_length_ptr_base1104 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1105 = getelementptr inbounds i32, ptr %list_length_ptr_base1104, i64 %19
  %list_len1106 = load i32, ptr %list_length_ptr1105, align 4
  %list_capacity_ptr_base1108 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1109 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1108, i64 %19
  %list_capacity1110 = load i32, ptr %list_capacity_ptr1109, align 4
  %list_needs_growth1111.not = icmp ult i32 %list_len1106, %list_capacity1110
  br i1 %list_needs_growth1111.not, label %list_grow_after1113, label %list_grow1112

list_grow1112:                                    ; preds = %list_grow_after1078
  %list_capacity_doubled1114 = shl i32 %list_capacity1110, 1
  %list_required_capacity1115 = add i32 %list_len1106, 1
  %list_new_capacity1117 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1114, i32 %list_required_capacity1115)
  %list_value_bytes1118 = shl i32 %list_new_capacity1117, 3
  %list_tag_bytes1119 = shl i32 %list_new_capacity1117, 2
  %old_list_values1124 = load ptr, ptr %list_value_base_slot1095, align 8
  %old_list_tags1125 = load ptr, ptr %list_tag_base_slot1099, align 8
  %new_list_values1126 = tail call ptr @realloc(ptr %old_list_values1124, i32 %list_value_bytes1118)
  %new_list_tags1127 = tail call ptr @realloc(ptr %old_list_tags1125, i32 %list_tag_bytes1119)
  store ptr %new_list_values1126, ptr %list_value_base_slot1095, align 8
  store ptr %new_list_tags1127, ptr %list_tag_base_slot1099, align 8
  store i32 %list_new_capacity1117, ptr %list_capacity_ptr1109, align 4
  br label %list_grow_after1113

list_grow_after1113:                              ; preds = %list_grow1112, %list_grow_after1078
  %list_value_base_slot_base1129 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1130 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1129, i64 %19
  %list_value_base1131 = load ptr, ptr %list_value_base_slot1130, align 8
  %22 = sext i32 %list_len1106 to i64
  %list_value_ptr1132 = getelementptr inbounds double, ptr %list_value_base1131, i64 %22
  %list_tag_base_slot_base1133 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1134 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1133, i64 %19
  %list_tag_base1135 = load ptr, ptr %list_tag_base_slot1134, align 8
  %list_tag_ptr1136 = getelementptr inbounds i32, ptr %list_tag_base1135, i64 %22
  store double 3.000000e+01, ptr %list_value_ptr1132, align 8
  store i32 0, ptr %list_tag_ptr1136, align 4
  %list_len_inc1137 = add i32 %list_len1106, 1
  store i32 %list_len_inc1137, ptr %list_length_ptr1105, align 4
  %list_length_ptr_base1171 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1172 = getelementptr inbounds i32, ptr %list_length_ptr_base1171, i64 %19
  %list_len1173 = load i32, ptr %list_length_ptr1172, align 4
  %list_count_keep_going11804550.not = icmp eq i32 %list_len1173, 0
  br i1 %list_count_keep_going11804550.not, label %print_false1232, label %list_count_body1177.lr.ph

list_count_body1177.lr.ph:                        ; preds = %list_grow_after1113
  %list_value_base1185 = load ptr, ptr %list_value_base_slot1130, align 8
  %list_tag_base1189 = load ptr, ptr %list_tag_base_slot1134, align 8
  br label %list_count_body1177

list_count_body1177:                              ; preds = %list_count_body1177.lr.ph, %list_count_body1177
  %list_count_next120045484552 = phi i32 [ 0, %list_count_body1177.lr.ph ], [ %list_count_next1200, %list_count_body1177 ]
  %list_count_next119845494551 = phi double [ 0.000000e+00, %list_count_body1177.lr.ph ], [ %list_count_next1198, %list_count_body1177 ]
  %23 = sext i32 %list_count_next120045484552 to i64
  %list_value_ptr1186 = getelementptr inbounds double, ptr %list_value_base1185, i64 %23
  %list_tag_ptr1190 = getelementptr inbounds i32, ptr %list_tag_base1189, i64 %23
  %list_value1191 = load double, ptr %list_value_ptr1186, align 8
  %list_tag1192 = load i32, ptr %list_tag_ptr1190, align 4
  %value_tag_eq1193 = icmp eq i32 %list_tag1192, 0
  %value_eq1194 = fcmp oeq double %list_value1191, 2.000000e+01
  %runtime_eq1195 = and i1 %value_eq1194, %value_tag_eq1193
  %list_count_addend1197 = uitofp i1 %runtime_eq1195 to double
  %list_count_next1198 = fadd double %list_count_next119845494551, %list_count_addend1197
  %list_count_next1200 = add nuw i32 %list_count_next120045484552, 1
  %list_count_keep_going1180 = icmp ult i32 %list_count_next1200, %list_len1173
  br i1 %list_count_keep_going1180, label %list_count_body1177, label %list_count_after1178.loopexit

list_count_after1178.loopexit:                    ; preds = %list_count_body1177
  %24 = fcmp ueq double %list_count_next1198, 0.000000e+00
  br i1 %24, label %print_false1232, label %print_after1220

print_after1220:                                  ; preds = %list_count_after1178.loopexit, %print_false1232
  %str.299.sink = phi ptr [ @str.315, %print_false1232 ], [ @str.316, %list_count_after1178.loopexit ]
  %puts4497 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.299.sink)
  %list_length_ptr_base1383 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1384 = getelementptr inbounds i32, ptr %list_length_ptr_base1383, i64 %19
  %list_len1385 = load i32, ptr %list_length_ptr1384, align 4
  %list_count_keep_going13924557.not = icmp eq i32 %list_len1385, 0
  br i1 %list_count_keep_going13924557.not, label %print_false1444, label %list_count_body1389.lr.ph

list_count_body1389.lr.ph:                        ; preds = %print_after1220
  %list_value_base_slot_base1395 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1396 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1395, i64 %19
  %list_value_base1397 = load ptr, ptr %list_value_base_slot1396, align 8
  %list_tag_base_slot_base1399 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1400 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1399, i64 %19
  %list_tag_base1401 = load ptr, ptr %list_tag_base_slot1400, align 8
  br label %list_count_body1389

print_false1232:                                  ; preds = %list_grow_after1113, %list_count_after1178.loopexit
  br label %print_after1220

list_count_body1389:                              ; preds = %list_count_body1389.lr.ph, %list_count_body1389
  %list_count_next141245554559 = phi i32 [ 0, %list_count_body1389.lr.ph ], [ %list_count_next1412, %list_count_body1389 ]
  %list_count_next141045564558 = phi double [ 0.000000e+00, %list_count_body1389.lr.ph ], [ %list_count_next1410, %list_count_body1389 ]
  %25 = sext i32 %list_count_next141245554559 to i64
  %list_value_ptr1398 = getelementptr inbounds double, ptr %list_value_base1397, i64 %25
  %list_tag_ptr1402 = getelementptr inbounds i32, ptr %list_tag_base1401, i64 %25
  %list_value1403 = load double, ptr %list_value_ptr1398, align 8
  %list_tag1404 = load i32, ptr %list_tag_ptr1402, align 4
  %value_tag_eq1405 = icmp eq i32 %list_tag1404, 0
  %value_eq1406 = fcmp oeq double %list_value1403, 2.500000e+01
  %runtime_eq1407 = and i1 %value_eq1406, %value_tag_eq1405
  %list_count_addend1409 = uitofp i1 %runtime_eq1407 to double
  %list_count_next1410 = fadd double %list_count_next141045564558, %list_count_addend1409
  %list_count_next1412 = add nuw i32 %list_count_next141245554559, 1
  %list_count_keep_going1392 = icmp ult i32 %list_count_next1412, %list_len1385
  br i1 %list_count_keep_going1392, label %list_count_body1389, label %list_count_after1390.loopexit

list_count_after1390.loopexit:                    ; preds = %list_count_body1389
  %26 = fcmp ueq double %list_count_next1410, 0.000000e+00
  br i1 %26, label %print_false1444, label %print_after1432

print_after1432:                                  ; preds = %list_count_after1390.loopexit, %print_false1444
  %str.301.sink = phi ptr [ @str.315, %print_false1444 ], [ @str.316, %list_count_after1390.loopexit ]
  %puts4499 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.301.sink)
  %list_length_ptr_base1595 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1596 = getelementptr inbounds i32, ptr %list_length_ptr_base1595, i64 %19
  %list_len1597 = load i32, ptr %list_length_ptr1596, align 4
  %list_count_keep_going16044564.not = icmp eq i32 %list_len1597, 0
  br i1 %list_count_keep_going16044564.not, label %print_after1645, label %list_count_body1601.lr.ph

list_count_body1601.lr.ph:                        ; preds = %print_after1432
  %list_value_base_slot_base1607 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1608 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1607, i64 %19
  %list_value_base1609 = load ptr, ptr %list_value_base_slot1608, align 8
  %list_tag_base_slot_base1611 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1612 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1611, i64 %19
  %list_tag_base1613 = load ptr, ptr %list_tag_base_slot1612, align 8
  br label %list_count_body1601

print_false1444:                                  ; preds = %print_after1220, %list_count_after1390.loopexit
  br label %print_after1432

list_count_body1601:                              ; preds = %list_count_body1601.lr.ph, %list_count_body1601
  %list_count_next162445624566 = phi i32 [ 0, %list_count_body1601.lr.ph ], [ %list_count_next1624, %list_count_body1601 ]
  %list_count_next162245634565 = phi double [ 0.000000e+00, %list_count_body1601.lr.ph ], [ %list_count_next1622, %list_count_body1601 ]
  %27 = sext i32 %list_count_next162445624566 to i64
  %list_value_ptr1610 = getelementptr inbounds double, ptr %list_value_base1609, i64 %27
  %list_tag_ptr1614 = getelementptr inbounds i32, ptr %list_tag_base1613, i64 %27
  %list_value1615 = load double, ptr %list_value_ptr1610, align 8
  %list_tag1616 = load i32, ptr %list_tag_ptr1614, align 4
  %value_tag_eq1617 = icmp eq i32 %list_tag1616, 0
  %value_eq1618 = fcmp oeq double %list_value1615, 2.500000e+01
  %runtime_eq1619 = and i1 %value_eq1618, %value_tag_eq1617
  %list_count_addend1621 = uitofp i1 %runtime_eq1619 to double
  %list_count_next1622 = fadd double %list_count_next162245634565, %list_count_addend1621
  %list_count_next1624 = add nuw i32 %list_count_next162445624566, 1
  %list_count_keep_going1604 = icmp ult i32 %list_count_next1624, %list_len1597
  br i1 %list_count_keep_going1604, label %list_count_body1601, label %list_count_after1602.loopexit

list_count_after1602.loopexit:                    ; preds = %list_count_body1601
  %28 = fcmp ueq double %list_count_next1622, 0.000000e+00
  br i1 %28, label %print_after1645, label %print_false1657

print_after1645:                                  ; preds = %list_count_after1602.loopexit, %print_after1432, %print_false1657
  %str.303.sink = phi ptr [ @str.315, %print_false1657 ], [ @str.316, %print_after1432 ], [ @str.316, %list_count_after1602.loopexit ]
  %puts4501 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.303.sink)
  %list_id1797 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1798 = add i32 %list_id1797, 1
  store i32 %next_list_id1798, ptr @pyib_next_list_id, align 4
  %list_table_capacity1799 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1800.not = icmp ult i32 %list_id1797, %list_table_capacity1799
  br i1 %list_table_needs_growth1800.not, label %list_table_grow_after1802, label %list_table_grow1801

print_false1657:                                  ; preds = %list_count_after1602.loopexit
  br label %print_after1645

list_table_grow1801:                              ; preds = %print_after1645
  %list_table_is_empty1803 = icmp eq i32 %list_table_capacity1799, 0
  %list_table_doubled1804 = shl i32 %list_table_capacity1799, 1
  %list_table_new_capacity1805 = select i1 %list_table_is_empty1803, i32 256, i32 %list_table_doubled1804
  %list_table_ptr_bytes1806 = shl i32 %list_table_new_capacity1805, 3
  %list_table_i32_bytes1807 = shl i32 %list_table_new_capacity1805, 2
  %list_table_old1808 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1809 = tail call ptr @realloc(ptr %list_table_old1808, i32 %list_table_ptr_bytes1806)
  store ptr %list_table_new1809, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1810 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1811 = tail call ptr @realloc(ptr %list_table_old1810, i32 %list_table_ptr_bytes1806)
  store ptr %list_table_new1811, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1812 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1813 = tail call ptr @realloc(ptr %list_table_old1812, i32 %list_table_i32_bytes1807)
  store ptr %list_table_new1813, ptr @pyib_list_lengths, align 8
  %list_table_old1814 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1815 = tail call ptr @realloc(ptr %list_table_old1814, i32 %list_table_i32_bytes1807)
  store ptr %list_table_new1815, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1805, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1802

list_table_grow_after1802:                        ; preds = %list_table_grow1801, %print_after1645
  %list_length_ptr_base1816 = load ptr, ptr @pyib_list_lengths, align 8
  %29 = sext i32 %list_id1797 to i64
  %list_length_ptr1817 = getelementptr inbounds i32, ptr %list_length_ptr_base1816, i64 %29
  store i32 0, ptr %list_length_ptr1817, align 4
  %list_capacity_ptr_base1818 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1819 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1818, i64 %29
  store i32 8, ptr %list_capacity_ptr1819, align 4
  %list_values_alloc1820 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1821 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1822 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1823 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1822, i64 %29
  %list_tag_base_slot_base1824 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1825 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1824, i64 %29
  store ptr %list_values_alloc1820, ptr %list_value_base_slot1823, align 8
  store ptr %list_tags_alloc1821, ptr %list_tag_base_slot1825, align 8
  %list_length_ptr_base1828 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1829 = getelementptr inbounds i32, ptr %list_length_ptr_base1828, i64 %29
  %list_len1830 = load i32, ptr %list_length_ptr1829, align 4
  %list_capacity_ptr_base1832 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1833 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1832, i64 %29
  %list_capacity1834 = load i32, ptr %list_capacity_ptr1833, align 4
  %list_needs_growth1835.not = icmp ult i32 %list_len1830, %list_capacity1834
  br i1 %list_needs_growth1835.not, label %list_grow_after1837, label %list_grow1836

list_grow1836:                                    ; preds = %list_table_grow_after1802
  %list_capacity_doubled1838 = shl i32 %list_capacity1834, 1
  %list_required_capacity1839 = add i32 %list_len1830, 1
  %list_new_capacity1841 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1838, i32 %list_required_capacity1839)
  %list_value_bytes1842 = shl i32 %list_new_capacity1841, 3
  %list_tag_bytes1843 = shl i32 %list_new_capacity1841, 2
  %old_list_values1848 = load ptr, ptr %list_value_base_slot1823, align 8
  %new_list_values1850 = tail call ptr @realloc(ptr %old_list_values1848, i32 %list_value_bytes1842)
  %new_list_tags1851 = tail call ptr @realloc(ptr %list_tags_alloc1821, i32 %list_tag_bytes1843)
  store ptr %new_list_values1850, ptr %list_value_base_slot1823, align 8
  store ptr %new_list_tags1851, ptr %list_tag_base_slot1825, align 8
  store i32 %list_new_capacity1841, ptr %list_capacity_ptr1833, align 4
  br label %list_grow_after1837

list_grow_after1837:                              ; preds = %list_grow1836, %list_table_grow_after1802
  %list_value_base_slot_base1853 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1854 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1853, i64 %29
  %list_value_base1855 = load ptr, ptr %list_value_base_slot1854, align 8
  %30 = sext i32 %list_len1830 to i64
  %list_value_ptr1856 = getelementptr inbounds double, ptr %list_value_base1855, i64 %30
  %list_tag_base_slot_base1857 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1858 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1857, i64 %29
  %list_tag_base1859 = load ptr, ptr %list_tag_base_slot1858, align 8
  %list_tag_ptr1860 = getelementptr inbounds i32, ptr %list_tag_base1859, i64 %30
  store double 1.000000e+00, ptr %list_value_ptr1856, align 8
  store i32 0, ptr %list_tag_ptr1860, align 4
  %list_len_inc1861 = add i32 %list_len1830, 1
  store i32 %list_len_inc1861, ptr %list_length_ptr1829, align 4
  %list_length_ptr_base1863 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1864 = getelementptr inbounds i32, ptr %list_length_ptr_base1863, i64 %29
  %list_len1865 = load i32, ptr %list_length_ptr1864, align 4
  %list_capacity_ptr_base1867 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1868 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1867, i64 %29
  %list_capacity1869 = load i32, ptr %list_capacity_ptr1868, align 4
  %list_needs_growth1870.not = icmp ult i32 %list_len1865, %list_capacity1869
  br i1 %list_needs_growth1870.not, label %list_grow_after1872, label %list_grow1871

list_grow1871:                                    ; preds = %list_grow_after1837
  %list_capacity_doubled1873 = shl i32 %list_capacity1869, 1
  %list_required_capacity1874 = add i32 %list_len1865, 1
  %list_new_capacity1876 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1873, i32 %list_required_capacity1874)
  %list_value_bytes1877 = shl i32 %list_new_capacity1876, 3
  %list_tag_bytes1878 = shl i32 %list_new_capacity1876, 2
  %old_list_values1883 = load ptr, ptr %list_value_base_slot1854, align 8
  %old_list_tags1884 = load ptr, ptr %list_tag_base_slot1858, align 8
  %new_list_values1885 = tail call ptr @realloc(ptr %old_list_values1883, i32 %list_value_bytes1877)
  %new_list_tags1886 = tail call ptr @realloc(ptr %old_list_tags1884, i32 %list_tag_bytes1878)
  store ptr %new_list_values1885, ptr %list_value_base_slot1854, align 8
  store ptr %new_list_tags1886, ptr %list_tag_base_slot1858, align 8
  store i32 %list_new_capacity1876, ptr %list_capacity_ptr1868, align 4
  br label %list_grow_after1872

list_grow_after1872:                              ; preds = %list_grow1871, %list_grow_after1837
  %list_value_base_slot_base1888 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1889 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1888, i64 %29
  %list_value_base1890 = load ptr, ptr %list_value_base_slot1889, align 8
  %31 = sext i32 %list_len1865 to i64
  %list_value_ptr1891 = getelementptr inbounds double, ptr %list_value_base1890, i64 %31
  %list_tag_base_slot_base1892 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1893 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1892, i64 %29
  %list_tag_base1894 = load ptr, ptr %list_tag_base_slot1893, align 8
  %list_tag_ptr1895 = getelementptr inbounds i32, ptr %list_tag_base1894, i64 %31
  store double 2.000000e+00, ptr %list_value_ptr1891, align 8
  store i32 0, ptr %list_tag_ptr1895, align 4
  %list_len_inc1896 = add i32 %list_len1865, 1
  store i32 %list_len_inc1896, ptr %list_length_ptr1864, align 4
  %list_length_ptr_base1898 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1899 = getelementptr inbounds i32, ptr %list_length_ptr_base1898, i64 %29
  %list_len1900 = load i32, ptr %list_length_ptr1899, align 4
  %list_capacity_ptr_base1902 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1903 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1902, i64 %29
  %list_capacity1904 = load i32, ptr %list_capacity_ptr1903, align 4
  %list_needs_growth1905.not = icmp ult i32 %list_len1900, %list_capacity1904
  br i1 %list_needs_growth1905.not, label %list_grow_after1907, label %list_grow1906

list_grow1906:                                    ; preds = %list_grow_after1872
  %list_capacity_doubled1908 = shl i32 %list_capacity1904, 1
  %list_required_capacity1909 = add i32 %list_len1900, 1
  %list_new_capacity1911 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1908, i32 %list_required_capacity1909)
  %list_value_bytes1912 = shl i32 %list_new_capacity1911, 3
  %list_tag_bytes1913 = shl i32 %list_new_capacity1911, 2
  %old_list_values1918 = load ptr, ptr %list_value_base_slot1889, align 8
  %old_list_tags1919 = load ptr, ptr %list_tag_base_slot1893, align 8
  %new_list_values1920 = tail call ptr @realloc(ptr %old_list_values1918, i32 %list_value_bytes1912)
  %new_list_tags1921 = tail call ptr @realloc(ptr %old_list_tags1919, i32 %list_tag_bytes1913)
  store ptr %new_list_values1920, ptr %list_value_base_slot1889, align 8
  store ptr %new_list_tags1921, ptr %list_tag_base_slot1893, align 8
  store i32 %list_new_capacity1911, ptr %list_capacity_ptr1903, align 4
  br label %list_grow_after1907

list_grow_after1907:                              ; preds = %list_grow1906, %list_grow_after1872
  %list_value_base_slot_base1923 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1924 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1923, i64 %29
  %list_value_base1925 = load ptr, ptr %list_value_base_slot1924, align 8
  %32 = sext i32 %list_len1900 to i64
  %list_value_ptr1926 = getelementptr inbounds double, ptr %list_value_base1925, i64 %32
  %list_tag_base_slot_base1927 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1928 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1927, i64 %29
  %list_tag_base1929 = load ptr, ptr %list_tag_base_slot1928, align 8
  %list_tag_ptr1930 = getelementptr inbounds i32, ptr %list_tag_base1929, i64 %32
  store double 3.000000e+00, ptr %list_value_ptr1926, align 8
  store i32 0, ptr %list_tag_ptr1930, align 4
  %list_len_inc1931 = add i32 %list_len1900, 1
  store i32 %list_len_inc1931, ptr %list_length_ptr1899, align 4
  %dict_id = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id = add i32 %dict_id, 1
  store i32 %next_dict_id, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not = icmp ult i32 %dict_id, %dict_table_capacity
  br i1 %dict_table_needs_growth.not, label %dict_table_grow_after, label %dict_table_grow

dict_table_grow:                                  ; preds = %list_grow_after1907
  %dict_table_is_empty = icmp eq i32 %dict_table_capacity, 0
  %dict_table_doubled = shl i32 %dict_table_capacity, 1
  %dict_table_new_capacity = select i1 %dict_table_is_empty, i32 256, i32 %dict_table_doubled
  %dict_table_ptr_bytes = shl i32 %dict_table_new_capacity, 3
  %dict_table_i32_bytes = shl i32 %dict_table_new_capacity, 2
  %dict_table_old = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new = tail call ptr @realloc(ptr %dict_table_old, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new, ptr @pyib_dict_key_values, align 8
  %dict_table_old1960 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1961 = tail call ptr @realloc(ptr %dict_table_old1960, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1961, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1962 = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1963 = tail call ptr @realloc(ptr %dict_table_old1962, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1963, ptr @pyib_dict_values, align 8
  %dict_table_old1964 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1965 = tail call ptr @realloc(ptr %dict_table_old1964, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new1965, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1966 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1967 = tail call ptr @realloc(ptr %dict_table_old1966, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new1967, ptr @pyib_dict_lengths, align 8
  %dict_table_old1968 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1969 = tail call ptr @realloc(ptr %dict_table_old1968, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new1969, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after

dict_table_grow_after:                            ; preds = %dict_table_grow, %list_grow_after1907
  %dict_length_ptr_base1970 = load ptr, ptr @pyib_dict_lengths, align 8
  %33 = sext i32 %dict_id to i64
  %dict_length_ptr1971 = getelementptr inbounds i32, ptr %dict_length_ptr_base1970, i64 %33
  store i32 0, ptr %dict_length_ptr1971, align 4
  %dict_capacity_ptr_base = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr = getelementptr inbounds i32, ptr %dict_capacity_ptr_base, i64 %33
  store i32 8, ptr %dict_capacity_ptr, align 4
  %dict_key_values_alloc = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_values_alloc = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1972 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1973 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1972, i64 %33
  store ptr %dict_key_values_alloc, ptr %dict_key_values_slot1973, align 8
  %dict_key_tags_slot_base1974 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1975 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1974, i64 %33
  store ptr %dict_key_tags_alloc, ptr %dict_key_tags_slot1975, align 8
  %dict_values_slot_base1976 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1977 = getelementptr inbounds ptr, ptr %dict_values_slot_base1976, i64 %33
  store ptr %dict_values_alloc, ptr %dict_values_slot1977, align 8
  %dict_value_tags_slot_base1978 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1979 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1978, i64 %33
  store ptr %dict_value_tags_alloc, ptr %dict_value_tags_slot1979, align 8
  %list_value_base_slot_base1981 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1982 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1981, i64 %29
  %list_value_base1983 = load ptr, ptr %list_value_base_slot1982, align 8
  %list_tag_base_slot_base1985 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1986 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1985, i64 %29
  %list_tag_base1987 = load ptr, ptr %list_tag_base_slot1986, align 8
  %list_value1989 = load double, ptr %list_value_base1983, align 8
  %list_tag1990 = load i32, ptr %list_tag_base1987, align 4
  %dict_length_ptr_base1991 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1992 = getelementptr inbounds i32, ptr %dict_length_ptr_base1991, i64 %33
  %dict_len1993 = load i32, ptr %dict_length_ptr1992, align 4
  %dict_find_keep_going4571.not = icmp eq i32 %dict_len1993, 0
  br i1 %dict_find_keep_going4571.not, label %dict_find_after, label %dict_find_body.lr.ph

dict_find_body.lr.ph:                             ; preds = %dict_table_grow_after
  %dict_key_values_base1997 = load ptr, ptr %dict_key_values_slot1973, align 8
  %dict_key_tags_base2001 = load ptr, ptr %dict_key_tags_slot1975, align 8
  br label %dict_find_body

dict_find_body:                                   ; preds = %dict_find_body.lr.ph, %dict_find_body
  %dict_find_next45694573 = phi i32 [ 0, %dict_find_body.lr.ph ], [ %dict_find_next, %dict_find_body ]
  %dict_find_next_result45704572 = phi i32 [ -1, %dict_find_body.lr.ph ], [ %dict_find_next_result, %dict_find_body ]
  %dict_find_not_found_yet = icmp eq i32 %dict_find_next_result45704572, -1
  %34 = sext i32 %dict_find_next45694573 to i64
  %dict_key_value_ptr1998 = getelementptr inbounds double, ptr %dict_key_values_base1997, i64 %34
  %dict_key_value = load double, ptr %dict_key_value_ptr1998, align 8
  %dict_key_tag_ptr2002 = getelementptr inbounds i32, ptr %dict_key_tags_base2001, i64 %34
  %dict_key_tag = load i32, ptr %dict_key_tag_ptr2002, align 4
  %value_tag_eq2003 = icmp eq i32 %dict_key_tag, %list_tag1990
  %value_eq2004 = fcmp oeq double %dict_key_value, %list_value1989
  %runtime_eq2005 = and i1 %value_eq2004, %value_tag_eq2003
  %dict_find_should_store = and i1 %dict_find_not_found_yet, %runtime_eq2005
  %dict_find_next_result = select i1 %dict_find_should_store, i32 %dict_find_next45694573, i32 %dict_find_next_result45704572
  %dict_find_next = add nuw i32 %dict_find_next45694573, 1
  %dict_find_keep_going = icmp ult i32 %dict_find_next, %dict_len1993
  br i1 %dict_find_keep_going, label %dict_find_body, label %dict_find_after

dict_find_after:                                  ; preds = %dict_find_body, %dict_table_grow_after
  %dict_find_next_result4570.lcssa = phi i32 [ -1, %dict_table_grow_after ], [ %dict_find_next_result, %dict_find_body ]
  %dict_not_found = icmp eq i32 %dict_find_next_result4570.lcssa, -1
  %dict_capacity_ptr_base2008 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2009 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2008, i64 %33
  %dict_capacity = load i32, ptr %dict_capacity_ptr2009, align 4
  %dict_needs_growth.not = icmp ult i32 %dict_len1993, %dict_capacity
  br i1 %dict_needs_growth.not, label %dict_grow_after, label %dict_grow

dict_grow:                                        ; preds = %dict_find_after
  %dict_capacity_doubled = shl i32 %dict_capacity, 1
  %dict_value_bytes = shl i32 %dict_capacity, 4
  %dict_tag_bytes = shl i32 %dict_capacity, 3
  %dict_key_values = load ptr, ptr %dict_key_values_slot1973, align 8
  %dict_key_values2018 = tail call ptr @realloc(ptr %dict_key_values, i32 %dict_value_bytes)
  store ptr %dict_key_values2018, ptr %dict_key_values_slot1973, align 8
  %dict_key_tags = load ptr, ptr %dict_key_tags_slot1975, align 8
  %dict_key_tags2019 = tail call ptr @realloc(ptr %dict_key_tags, i32 %dict_tag_bytes)
  store ptr %dict_key_tags2019, ptr %dict_key_tags_slot1975, align 8
  %dict_values = load ptr, ptr %dict_values_slot1977, align 8
  %dict_values2020 = tail call ptr @realloc(ptr %dict_values, i32 %dict_value_bytes)
  store ptr %dict_values2020, ptr %dict_values_slot1977, align 8
  %dict_value_tags = load ptr, ptr %dict_value_tags_slot1979, align 8
  %dict_value_tags2021 = tail call ptr @realloc(ptr %dict_value_tags, i32 %dict_tag_bytes)
  store ptr %dict_value_tags2021, ptr %dict_value_tags_slot1979, align 8
  store i32 %dict_capacity_doubled, ptr %dict_capacity_ptr2009, align 4
  br label %dict_grow_after

dict_grow_after:                                  ; preds = %dict_grow, %dict_find_after
  %dict_store_index = select i1 %dict_not_found, i32 %dict_len1993, i32 %dict_find_next_result4570.lcssa
  %dict_key_values_slot_base2022 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2023 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2022, i64 %33
  %dict_key_values_base2024 = load ptr, ptr %dict_key_values_slot2023, align 8
  %35 = sext i32 %dict_store_index to i64
  %dict_key_value_ptr2025 = getelementptr inbounds double, ptr %dict_key_values_base2024, i64 %35
  store double %list_value1989, ptr %dict_key_value_ptr2025, align 8
  %dict_key_tags_slot_base2026 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2027 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2026, i64 %33
  %dict_key_tags_base2028 = load ptr, ptr %dict_key_tags_slot2027, align 8
  %dict_key_tag_ptr2029 = getelementptr inbounds i32, ptr %dict_key_tags_base2028, i64 %35
  store i32 %list_tag1990, ptr %dict_key_tag_ptr2029, align 4
  %dict_values_slot_base2030 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2031 = getelementptr inbounds ptr, ptr %dict_values_slot_base2030, i64 %33
  %dict_values_base2032 = load ptr, ptr %dict_values_slot2031, align 8
  %dict_value_ptr2033 = getelementptr inbounds double, ptr %dict_values_base2032, i64 %35
  store double 1.000000e+02, ptr %dict_value_ptr2033, align 8
  %dict_value_tags_slot_base2034 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2035 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2034, i64 %33
  %dict_value_tags_base2036 = load ptr, ptr %dict_value_tags_slot2035, align 8
  %dict_value_tag_ptr2037 = getelementptr inbounds i32, ptr %dict_value_tags_base2036, i64 %35
  store i32 0, ptr %dict_value_tag_ptr2037, align 4
  %dict_len_inc = zext i1 %dict_not_found to i32
  %dict_next_len = add i32 %dict_len1993, %dict_len_inc
  store i32 %dict_next_len, ptr %dict_length_ptr1992, align 4
  %list_value_base_slot_base2039 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2040 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2039, i64 %29
  %list_value_base2041 = load ptr, ptr %list_value_base_slot2040, align 8
  %list_value_ptr2042 = getelementptr inbounds nuw i8, ptr %list_value_base2041, i64 8
  %list_tag_base_slot_base2043 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2044 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2043, i64 %29
  %list_tag_base2045 = load ptr, ptr %list_tag_base_slot2044, align 8
  %list_tag_ptr2046 = getelementptr inbounds nuw i8, ptr %list_tag_base2045, i64 4
  %list_value2047 = load double, ptr %list_value_ptr2042, align 8
  %list_tag2048 = load i32, ptr %list_tag_ptr2046, align 4
  %dict_length_ptr_base2050 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2051 = getelementptr inbounds i32, ptr %dict_length_ptr_base2050, i64 %33
  %dict_len2052 = load i32, ptr %dict_length_ptr2051, align 4
  %dict_find_keep_going20594578.not = icmp eq i32 %dict_len2052, 0
  br i1 %dict_find_keep_going20594578.not, label %dict_find_after2057, label %dict_find_body2056.lr.ph

dict_find_body2056.lr.ph:                         ; preds = %dict_grow_after
  %dict_key_values_base2065 = load ptr, ptr %dict_key_values_slot2023, align 8
  %dict_key_tags_base2070 = load ptr, ptr %dict_key_tags_slot2027, align 8
  br label %dict_find_body2056

dict_find_body2056:                               ; preds = %dict_find_body2056.lr.ph, %dict_find_body2056
  %dict_find_next207945764580 = phi i32 [ 0, %dict_find_body2056.lr.ph ], [ %dict_find_next2079, %dict_find_body2056 ]
  %dict_find_next_result207745774579 = phi i32 [ -1, %dict_find_body2056.lr.ph ], [ %dict_find_next_result2077, %dict_find_body2056 ]
  %dict_find_not_found_yet2062 = icmp eq i32 %dict_find_next_result207745774579, -1
  %36 = sext i32 %dict_find_next207945764580 to i64
  %dict_key_value_ptr2066 = getelementptr inbounds double, ptr %dict_key_values_base2065, i64 %36
  %dict_key_value2067 = load double, ptr %dict_key_value_ptr2066, align 8
  %dict_key_tag_ptr2071 = getelementptr inbounds i32, ptr %dict_key_tags_base2070, i64 %36
  %dict_key_tag2072 = load i32, ptr %dict_key_tag_ptr2071, align 4
  %value_tag_eq2073 = icmp eq i32 %dict_key_tag2072, %list_tag2048
  %value_eq2074 = fcmp oeq double %dict_key_value2067, %list_value2047
  %runtime_eq2075 = and i1 %value_eq2074, %value_tag_eq2073
  %dict_find_should_store2076 = and i1 %dict_find_not_found_yet2062, %runtime_eq2075
  %dict_find_next_result2077 = select i1 %dict_find_should_store2076, i32 %dict_find_next207945764580, i32 %dict_find_next_result207745774579
  %dict_find_next2079 = add nuw i32 %dict_find_next207945764580, 1
  %dict_find_keep_going2059 = icmp ult i32 %dict_find_next2079, %dict_len2052
  br i1 %dict_find_keep_going2059, label %dict_find_body2056, label %dict_find_after2057

dict_find_after2057:                              ; preds = %dict_find_body2056, %dict_grow_after
  %dict_find_next_result20774577.lcssa = phi i32 [ -1, %dict_grow_after ], [ %dict_find_next_result2077, %dict_find_body2056 ]
  %dict_not_found2081 = icmp eq i32 %dict_find_next_result20774577.lcssa, -1
  %dict_capacity_ptr_base2082 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2083 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2082, i64 %33
  %dict_capacity2084 = load i32, ptr %dict_capacity_ptr2083, align 4
  %dict_needs_growth2085.not = icmp ult i32 %dict_len2052, %dict_capacity2084
  br i1 %dict_needs_growth2085.not, label %dict_grow_after2087, label %dict_grow2086

dict_grow2086:                                    ; preds = %dict_find_after2057
  %dict_capacity_doubled2088 = shl i32 %dict_capacity2084, 1
  %dict_value_bytes2089 = shl i32 %dict_capacity2084, 4
  %dict_tag_bytes2090 = shl i32 %dict_capacity2084, 3
  %dict_key_values2099 = load ptr, ptr %dict_key_values_slot2023, align 8
  %dict_key_values2100 = tail call ptr @realloc(ptr %dict_key_values2099, i32 %dict_value_bytes2089)
  store ptr %dict_key_values2100, ptr %dict_key_values_slot2023, align 8
  %dict_key_tags2101 = load ptr, ptr %dict_key_tags_slot2027, align 8
  %dict_key_tags2102 = tail call ptr @realloc(ptr %dict_key_tags2101, i32 %dict_tag_bytes2090)
  store ptr %dict_key_tags2102, ptr %dict_key_tags_slot2027, align 8
  %dict_values2103 = load ptr, ptr %dict_values_slot2031, align 8
  %dict_values2104 = tail call ptr @realloc(ptr %dict_values2103, i32 %dict_value_bytes2089)
  store ptr %dict_values2104, ptr %dict_values_slot2031, align 8
  %dict_value_tags2105 = load ptr, ptr %dict_value_tags_slot2035, align 8
  %dict_value_tags2106 = tail call ptr @realloc(ptr %dict_value_tags2105, i32 %dict_tag_bytes2090)
  store ptr %dict_value_tags2106, ptr %dict_value_tags_slot2035, align 8
  store i32 %dict_capacity_doubled2088, ptr %dict_capacity_ptr2083, align 4
  br label %dict_grow_after2087

dict_grow_after2087:                              ; preds = %dict_grow2086, %dict_find_after2057
  %dict_store_index2107 = select i1 %dict_not_found2081, i32 %dict_len2052, i32 %dict_find_next_result20774577.lcssa
  %dict_key_values_slot_base2108 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2109 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2108, i64 %33
  %dict_key_values_base2110 = load ptr, ptr %dict_key_values_slot2109, align 8
  %37 = sext i32 %dict_store_index2107 to i64
  %dict_key_value_ptr2111 = getelementptr inbounds double, ptr %dict_key_values_base2110, i64 %37
  store double %list_value2047, ptr %dict_key_value_ptr2111, align 8
  %dict_key_tags_slot_base2112 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2113 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2112, i64 %33
  %dict_key_tags_base2114 = load ptr, ptr %dict_key_tags_slot2113, align 8
  %dict_key_tag_ptr2115 = getelementptr inbounds i32, ptr %dict_key_tags_base2114, i64 %37
  store i32 %list_tag2048, ptr %dict_key_tag_ptr2115, align 4
  %dict_values_slot_base2116 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2117 = getelementptr inbounds ptr, ptr %dict_values_slot_base2116, i64 %33
  %dict_values_base2118 = load ptr, ptr %dict_values_slot2117, align 8
  %dict_value_ptr2119 = getelementptr inbounds double, ptr %dict_values_base2118, i64 %37
  store double 2.000000e+02, ptr %dict_value_ptr2119, align 8
  %dict_value_tags_slot_base2120 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2121 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2120, i64 %33
  %dict_value_tags_base2122 = load ptr, ptr %dict_value_tags_slot2121, align 8
  %dict_value_tag_ptr2123 = getelementptr inbounds i32, ptr %dict_value_tags_base2122, i64 %37
  store i32 0, ptr %dict_value_tag_ptr2123, align 4
  %dict_len_inc2124 = zext i1 %dict_not_found2081 to i32
  %dict_next_len2125 = add i32 %dict_len2052, %dict_len_inc2124
  store i32 %dict_next_len2125, ptr %dict_length_ptr2051, align 4
  %list_value_base_slot_base2127 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2128 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2127, i64 %29
  %list_value_base2129 = load ptr, ptr %list_value_base_slot2128, align 8
  %list_value_ptr2130 = getelementptr inbounds nuw i8, ptr %list_value_base2129, i64 16
  %list_tag_base_slot_base2131 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2132 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2131, i64 %29
  %list_tag_base2133 = load ptr, ptr %list_tag_base_slot2132, align 8
  %list_tag_ptr2134 = getelementptr inbounds nuw i8, ptr %list_tag_base2133, i64 8
  %list_value2135 = load double, ptr %list_value_ptr2130, align 8
  %list_tag2136 = load i32, ptr %list_tag_ptr2134, align 4
  %dict_length_ptr_base2138 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2139 = getelementptr inbounds i32, ptr %dict_length_ptr_base2138, i64 %33
  %dict_len2140 = load i32, ptr %dict_length_ptr2139, align 4
  %dict_find_keep_going21474585.not = icmp eq i32 %dict_len2140, 0
  br i1 %dict_find_keep_going21474585.not, label %dict_find_after2145, label %dict_find_body2144.lr.ph

dict_find_body2144.lr.ph:                         ; preds = %dict_grow_after2087
  %dict_key_values_base2153 = load ptr, ptr %dict_key_values_slot2109, align 8
  %dict_key_tags_base2158 = load ptr, ptr %dict_key_tags_slot2113, align 8
  br label %dict_find_body2144

dict_find_body2144:                               ; preds = %dict_find_body2144.lr.ph, %dict_find_body2144
  %dict_find_next216745834587 = phi i32 [ 0, %dict_find_body2144.lr.ph ], [ %dict_find_next2167, %dict_find_body2144 ]
  %dict_find_next_result216545844586 = phi i32 [ -1, %dict_find_body2144.lr.ph ], [ %dict_find_next_result2165, %dict_find_body2144 ]
  %dict_find_not_found_yet2150 = icmp eq i32 %dict_find_next_result216545844586, -1
  %38 = sext i32 %dict_find_next216745834587 to i64
  %dict_key_value_ptr2154 = getelementptr inbounds double, ptr %dict_key_values_base2153, i64 %38
  %dict_key_value2155 = load double, ptr %dict_key_value_ptr2154, align 8
  %dict_key_tag_ptr2159 = getelementptr inbounds i32, ptr %dict_key_tags_base2158, i64 %38
  %dict_key_tag2160 = load i32, ptr %dict_key_tag_ptr2159, align 4
  %value_tag_eq2161 = icmp eq i32 %dict_key_tag2160, %list_tag2136
  %value_eq2162 = fcmp oeq double %dict_key_value2155, %list_value2135
  %runtime_eq2163 = and i1 %value_eq2162, %value_tag_eq2161
  %dict_find_should_store2164 = and i1 %dict_find_not_found_yet2150, %runtime_eq2163
  %dict_find_next_result2165 = select i1 %dict_find_should_store2164, i32 %dict_find_next216745834587, i32 %dict_find_next_result216545844586
  %dict_find_next2167 = add nuw i32 %dict_find_next216745834587, 1
  %dict_find_keep_going2147 = icmp ult i32 %dict_find_next2167, %dict_len2140
  br i1 %dict_find_keep_going2147, label %dict_find_body2144, label %dict_find_after2145

dict_find_after2145:                              ; preds = %dict_find_body2144, %dict_grow_after2087
  %dict_find_next_result21654584.lcssa = phi i32 [ -1, %dict_grow_after2087 ], [ %dict_find_next_result2165, %dict_find_body2144 ]
  %dict_not_found2169 = icmp eq i32 %dict_find_next_result21654584.lcssa, -1
  %dict_capacity_ptr_base2170 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2171 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2170, i64 %33
  %dict_capacity2172 = load i32, ptr %dict_capacity_ptr2171, align 4
  %dict_needs_growth2173.not = icmp ult i32 %dict_len2140, %dict_capacity2172
  br i1 %dict_needs_growth2173.not, label %dict_grow_after2175, label %dict_grow2174

dict_grow2174:                                    ; preds = %dict_find_after2145
  %dict_capacity_doubled2176 = shl i32 %dict_capacity2172, 1
  %dict_value_bytes2177 = shl i32 %dict_capacity2172, 4
  %dict_tag_bytes2178 = shl i32 %dict_capacity2172, 3
  %dict_key_values2187 = load ptr, ptr %dict_key_values_slot2109, align 8
  %dict_key_values2188 = tail call ptr @realloc(ptr %dict_key_values2187, i32 %dict_value_bytes2177)
  store ptr %dict_key_values2188, ptr %dict_key_values_slot2109, align 8
  %dict_key_tags2189 = load ptr, ptr %dict_key_tags_slot2113, align 8
  %dict_key_tags2190 = tail call ptr @realloc(ptr %dict_key_tags2189, i32 %dict_tag_bytes2178)
  store ptr %dict_key_tags2190, ptr %dict_key_tags_slot2113, align 8
  %dict_values2191 = load ptr, ptr %dict_values_slot2117, align 8
  %dict_values2192 = tail call ptr @realloc(ptr %dict_values2191, i32 %dict_value_bytes2177)
  store ptr %dict_values2192, ptr %dict_values_slot2117, align 8
  %dict_value_tags2193 = load ptr, ptr %dict_value_tags_slot2121, align 8
  %dict_value_tags2194 = tail call ptr @realloc(ptr %dict_value_tags2193, i32 %dict_tag_bytes2178)
  store ptr %dict_value_tags2194, ptr %dict_value_tags_slot2121, align 8
  store i32 %dict_capacity_doubled2176, ptr %dict_capacity_ptr2171, align 4
  br label %dict_grow_after2175

dict_grow_after2175:                              ; preds = %dict_grow2174, %dict_find_after2145
  %dict_store_index2195 = select i1 %dict_not_found2169, i32 %dict_len2140, i32 %dict_find_next_result21654584.lcssa
  %dict_key_values_slot_base2196 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2197 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2196, i64 %33
  %dict_key_values_base2198 = load ptr, ptr %dict_key_values_slot2197, align 8
  %39 = sext i32 %dict_store_index2195 to i64
  %dict_key_value_ptr2199 = getelementptr inbounds double, ptr %dict_key_values_base2198, i64 %39
  store double %list_value2135, ptr %dict_key_value_ptr2199, align 8
  %dict_key_tags_slot_base2200 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2201 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2200, i64 %33
  %dict_key_tags_base2202 = load ptr, ptr %dict_key_tags_slot2201, align 8
  %dict_key_tag_ptr2203 = getelementptr inbounds i32, ptr %dict_key_tags_base2202, i64 %39
  store i32 %list_tag2136, ptr %dict_key_tag_ptr2203, align 4
  %dict_values_slot_base2204 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2205 = getelementptr inbounds ptr, ptr %dict_values_slot_base2204, i64 %33
  %dict_values_base2206 = load ptr, ptr %dict_values_slot2205, align 8
  %dict_value_ptr2207 = getelementptr inbounds double, ptr %dict_values_base2206, i64 %39
  store double 3.000000e+02, ptr %dict_value_ptr2207, align 8
  %dict_value_tags_slot_base2208 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2209 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2208, i64 %33
  %dict_value_tags_base2210 = load ptr, ptr %dict_value_tags_slot2209, align 8
  %dict_value_tag_ptr2211 = getelementptr inbounds i32, ptr %dict_value_tags_base2210, i64 %39
  store i32 0, ptr %dict_value_tag_ptr2211, align 4
  %dict_len_inc2212 = zext i1 %dict_not_found2169 to i32
  %dict_next_len2213 = add i32 %dict_len2140, %dict_len_inc2212
  store i32 %dict_next_len2213, ptr %dict_length_ptr2139, align 4
  %dict_length_ptr_base2247 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2248 = getelementptr inbounds i32, ptr %dict_length_ptr_base2247, i64 %33
  %dict_len2249 = load i32, ptr %dict_length_ptr2248, align 4
  %dict_find_keep_going22564592.not = icmp eq i32 %dict_len2249, 0
  br i1 %dict_find_keep_going22564592.not, label %print_false2307, label %dict_find_body2253.lr.ph

dict_find_body2253.lr.ph:                         ; preds = %dict_grow_after2175
  %dict_key_values_base2262 = load ptr, ptr %dict_key_values_slot2197, align 8
  %dict_key_tags_base2267 = load ptr, ptr %dict_key_tags_slot2201, align 8
  br label %dict_find_body2253

dict_find_body2253:                               ; preds = %dict_find_body2253.lr.ph, %dict_find_body2253
  %dict_find_next227645904594 = phi i32 [ 0, %dict_find_body2253.lr.ph ], [ %dict_find_next2276, %dict_find_body2253 ]
  %dict_find_next_result227445914593 = phi i32 [ -1, %dict_find_body2253.lr.ph ], [ %dict_find_next_result2274, %dict_find_body2253 ]
  %dict_find_not_found_yet2259 = icmp eq i32 %dict_find_next_result227445914593, -1
  %40 = sext i32 %dict_find_next227645904594 to i64
  %dict_key_value_ptr2263 = getelementptr inbounds double, ptr %dict_key_values_base2262, i64 %40
  %dict_key_value2264 = load double, ptr %dict_key_value_ptr2263, align 8
  %dict_key_tag_ptr2268 = getelementptr inbounds i32, ptr %dict_key_tags_base2267, i64 %40
  %dict_key_tag2269 = load i32, ptr %dict_key_tag_ptr2268, align 4
  %value_tag_eq2270 = icmp eq i32 %dict_key_tag2269, 0
  %value_eq2271 = fcmp oeq double %dict_key_value2264, 2.000000e+00
  %runtime_eq2272 = and i1 %value_eq2271, %value_tag_eq2270
  %dict_find_should_store2273 = and i1 %dict_find_not_found_yet2259, %runtime_eq2272
  %dict_find_next_result2274 = select i1 %dict_find_should_store2273, i32 %dict_find_next227645904594, i32 %dict_find_next_result227445914593
  %dict_find_next2276 = add nuw i32 %dict_find_next227645904594, 1
  %dict_find_keep_going2256 = icmp ult i32 %dict_find_next2276, %dict_len2249
  br i1 %dict_find_keep_going2256, label %dict_find_body2253, label %dict_find_after2254.loopexit

dict_find_after2254.loopexit:                     ; preds = %dict_find_body2253
  %41 = icmp eq i32 %dict_find_next_result2274, -1
  br i1 %41, label %print_false2307, label %print_after2295

print_after2295:                                  ; preds = %dict_find_after2254.loopexit, %print_false2307
  %str.305.sink = phi ptr [ @str.315, %print_false2307 ], [ @str.316, %dict_find_after2254.loopexit ]
  %puts4503 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.305.sink)
  %dict_length_ptr_base2459 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2460 = getelementptr inbounds i32, ptr %dict_length_ptr_base2459, i64 %33
  %dict_len2461 = load i32, ptr %dict_length_ptr2460, align 4
  %dict_find_keep_going24684599.not = icmp eq i32 %dict_len2461, 0
  br i1 %dict_find_keep_going24684599.not, label %print_false2520, label %dict_find_body2465.lr.ph

dict_find_body2465.lr.ph:                         ; preds = %print_after2295
  %dict_key_values_slot_base2472 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2473 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2472, i64 %33
  %dict_key_values_base2474 = load ptr, ptr %dict_key_values_slot2473, align 8
  %dict_key_tags_slot_base2477 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2478 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2477, i64 %33
  %dict_key_tags_base2479 = load ptr, ptr %dict_key_tags_slot2478, align 8
  br label %dict_find_body2465

print_false2307:                                  ; preds = %dict_grow_after2175, %dict_find_after2254.loopexit
  br label %print_after2295

dict_find_body2465:                               ; preds = %dict_find_body2465.lr.ph, %dict_find_body2465
  %dict_find_next248845974601 = phi i32 [ 0, %dict_find_body2465.lr.ph ], [ %dict_find_next2488, %dict_find_body2465 ]
  %dict_find_next_result248645984600 = phi i32 [ -1, %dict_find_body2465.lr.ph ], [ %dict_find_next_result2486, %dict_find_body2465 ]
  %dict_find_not_found_yet2471 = icmp eq i32 %dict_find_next_result248645984600, -1
  %42 = sext i32 %dict_find_next248845974601 to i64
  %dict_key_value_ptr2475 = getelementptr inbounds double, ptr %dict_key_values_base2474, i64 %42
  %dict_key_value2476 = load double, ptr %dict_key_value_ptr2475, align 8
  %dict_key_tag_ptr2480 = getelementptr inbounds i32, ptr %dict_key_tags_base2479, i64 %42
  %dict_key_tag2481 = load i32, ptr %dict_key_tag_ptr2480, align 4
  %value_tag_eq2482 = icmp eq i32 %dict_key_tag2481, 0
  %value_eq2483 = fcmp oeq double %dict_key_value2476, 9.000000e+00
  %runtime_eq2484 = and i1 %value_eq2483, %value_tag_eq2482
  %dict_find_should_store2485 = and i1 %dict_find_not_found_yet2471, %runtime_eq2484
  %dict_find_next_result2486 = select i1 %dict_find_should_store2485, i32 %dict_find_next248845974601, i32 %dict_find_next_result248645984600
  %dict_find_next2488 = add nuw i32 %dict_find_next248845974601, 1
  %dict_find_keep_going2468 = icmp ult i32 %dict_find_next2488, %dict_len2461
  br i1 %dict_find_keep_going2468, label %dict_find_body2465, label %dict_find_after2466.loopexit

dict_find_after2466.loopexit:                     ; preds = %dict_find_body2465
  %43 = icmp eq i32 %dict_find_next_result2486, -1
  br i1 %43, label %print_false2520, label %print_after2508

print_after2508:                                  ; preds = %dict_find_after2466.loopexit, %print_false2520
  %str.307.sink = phi ptr [ @str.315, %print_false2520 ], [ @str.316, %dict_find_after2466.loopexit ]
  %puts4505 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.307.sink)
  %dict_length_ptr_base2672 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2673 = getelementptr inbounds i32, ptr %dict_length_ptr_base2672, i64 %33
  %dict_len2674 = load i32, ptr %dict_length_ptr2673, align 4
  %dict_find_keep_going26814606.not = icmp eq i32 %dict_len2674, 0
  br i1 %dict_find_keep_going26814606.not, label %print_after2722, label %dict_find_body2678.lr.ph

dict_find_body2678.lr.ph:                         ; preds = %print_after2508
  %dict_key_values_slot_base2685 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2686 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2685, i64 %33
  %dict_key_values_base2687 = load ptr, ptr %dict_key_values_slot2686, align 8
  %dict_key_tags_slot_base2690 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2691 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2690, i64 %33
  %dict_key_tags_base2692 = load ptr, ptr %dict_key_tags_slot2691, align 8
  br label %dict_find_body2678

print_false2520:                                  ; preds = %print_after2295, %dict_find_after2466.loopexit
  br label %print_after2508

dict_find_body2678:                               ; preds = %dict_find_body2678.lr.ph, %dict_find_body2678
  %dict_find_next270146044608 = phi i32 [ 0, %dict_find_body2678.lr.ph ], [ %dict_find_next2701, %dict_find_body2678 ]
  %dict_find_next_result269946054607 = phi i32 [ -1, %dict_find_body2678.lr.ph ], [ %dict_find_next_result2699, %dict_find_body2678 ]
  %dict_find_not_found_yet2684 = icmp eq i32 %dict_find_next_result269946054607, -1
  %44 = sext i32 %dict_find_next270146044608 to i64
  %dict_key_value_ptr2688 = getelementptr inbounds double, ptr %dict_key_values_base2687, i64 %44
  %dict_key_value2689 = load double, ptr %dict_key_value_ptr2688, align 8
  %dict_key_tag_ptr2693 = getelementptr inbounds i32, ptr %dict_key_tags_base2692, i64 %44
  %dict_key_tag2694 = load i32, ptr %dict_key_tag_ptr2693, align 4
  %value_tag_eq2695 = icmp eq i32 %dict_key_tag2694, 0
  %value_eq2696 = fcmp oeq double %dict_key_value2689, 9.000000e+00
  %runtime_eq2697 = and i1 %value_eq2696, %value_tag_eq2695
  %dict_find_should_store2698 = and i1 %dict_find_not_found_yet2684, %runtime_eq2697
  %dict_find_next_result2699 = select i1 %dict_find_should_store2698, i32 %dict_find_next270146044608, i32 %dict_find_next_result269946054607
  %dict_find_next2701 = add nuw i32 %dict_find_next270146044608, 1
  %dict_find_keep_going2681 = icmp ult i32 %dict_find_next2701, %dict_len2674
  br i1 %dict_find_keep_going2681, label %dict_find_body2678, label %dict_find_after2679.loopexit

dict_find_after2679.loopexit:                     ; preds = %dict_find_body2678
  %45 = icmp eq i32 %dict_find_next_result2699, -1
  %spec.select = select i1 %45, ptr @str.316, ptr @str.315
  br label %print_after2722

print_after2722:                                  ; preds = %dict_find_after2679.loopexit, %print_after2508
  %str.309.sink = phi ptr [ @str.316, %print_after2508 ], [ %spec.select, %dict_find_after2679.loopexit ]
  %puts4507 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.309.sink)
  %dict_length_ptr_base2886 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2887 = getelementptr inbounds i32, ptr %dict_length_ptr_base2886, i64 %33
  %dict_len2888 = load i32, ptr %dict_length_ptr2887, align 4
  %dict_find_keep_going28954613.not = icmp eq i32 %dict_len2888, 0
  br i1 %dict_find_keep_going28954613.not, label %print_false2947, label %dict_find_body2892.lr.ph

dict_find_body2892.lr.ph:                         ; preds = %print_after2722
  %dict_key_values_slot_base2899 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2900 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2899, i64 %33
  %dict_key_values_base2901 = load ptr, ptr %dict_key_values_slot2900, align 8
  %dict_key_tags_slot_base2904 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2905 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2904, i64 %33
  %dict_key_tags_base2906 = load ptr, ptr %dict_key_tags_slot2905, align 8
  br label %dict_find_body2892

dict_find_body2892:                               ; preds = %dict_find_body2892.lr.ph, %dict_find_body2892
  %dict_find_next291546114615 = phi i32 [ 0, %dict_find_body2892.lr.ph ], [ %dict_find_next2915, %dict_find_body2892 ]
  %dict_find_next_result291346124614 = phi i32 [ -1, %dict_find_body2892.lr.ph ], [ %dict_find_next_result2913, %dict_find_body2892 ]
  %dict_find_not_found_yet2898 = icmp eq i32 %dict_find_next_result291346124614, -1
  %46 = sext i32 %dict_find_next291546114615 to i64
  %dict_key_value_ptr2902 = getelementptr inbounds double, ptr %dict_key_values_base2901, i64 %46
  %dict_key_value2903 = load double, ptr %dict_key_value_ptr2902, align 8
  %dict_key_tag_ptr2907 = getelementptr inbounds i32, ptr %dict_key_tags_base2906, i64 %46
  %dict_key_tag2908 = load i32, ptr %dict_key_tag_ptr2907, align 4
  %value_tag_eq2909 = icmp eq i32 %dict_key_tag2908, 0
  %value_eq2910 = fcmp oeq double %dict_key_value2903, 2.000000e+02
  %runtime_eq2911 = and i1 %value_eq2910, %value_tag_eq2909
  %dict_find_should_store2912 = and i1 %dict_find_not_found_yet2898, %runtime_eq2911
  %dict_find_next_result2913 = select i1 %dict_find_should_store2912, i32 %dict_find_next291546114615, i32 %dict_find_next_result291346124614
  %dict_find_next2915 = add nuw i32 %dict_find_next291546114615, 1
  %dict_find_keep_going2895 = icmp ult i32 %dict_find_next2915, %dict_len2888
  br i1 %dict_find_keep_going2895, label %dict_find_body2892, label %dict_find_after2893.loopexit

dict_find_after2893.loopexit:                     ; preds = %dict_find_body2892
  %47 = icmp eq i32 %dict_find_next_result2913, -1
  br i1 %47, label %print_false2947, label %print_after2935

print_after2935:                                  ; preds = %dict_find_after2893.loopexit, %print_false2947
  %str.311.sink = phi ptr [ @str.315, %print_false2947 ], [ @str.316, %dict_find_after2893.loopexit ]
  %puts4509 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.311.sink)
  %list_length_ptr_base3098 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3099 = getelementptr inbounds i32, ptr %list_length_ptr_base3098, i64 %9
  %list_len3100 = load i32, ptr %list_length_ptr3099, align 4
  %list_count_keep_going31074620.not = icmp eq i32 %list_len3100, 0
  br i1 %list_count_keep_going31074620.not, label %b172, label %list_count_body3104.lr.ph

list_count_body3104.lr.ph:                        ; preds = %print_after2935
  %list_value_base_slot_base3110 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3111 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3110, i64 %9
  %list_value_base3112 = load ptr, ptr %list_value_base_slot3111, align 8
  %list_tag_base_slot_base3114 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3115 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3114, i64 %9
  %list_tag_base3116 = load ptr, ptr %list_tag_base_slot3115, align 8
  br label %list_count_body3104

print_false2947:                                  ; preds = %print_after2722, %dict_find_after2893.loopexit
  br label %print_after2935

list_count_body3104:                              ; preds = %list_count_body3104.lr.ph, %list_count_body3104
  %list_count_next312746184622 = phi i32 [ 0, %list_count_body3104.lr.ph ], [ %list_count_next3127, %list_count_body3104 ]
  %list_count_next312546194621 = phi double [ 0.000000e+00, %list_count_body3104.lr.ph ], [ %list_count_next3125, %list_count_body3104 ]
  %48 = sext i32 %list_count_next312746184622 to i64
  %list_value_ptr3113 = getelementptr inbounds double, ptr %list_value_base3112, i64 %48
  %list_tag_ptr3117 = getelementptr inbounds i32, ptr %list_tag_base3116, i64 %48
  %list_value3118 = load double, ptr %list_value_ptr3113, align 8
  %list_tag3119 = load i32, ptr %list_tag_ptr3117, align 4
  %value_tag_eq3120 = icmp eq i32 %list_tag3119, 0
  %value_eq3121 = fcmp oeq double %list_value3118, 4.000000e+00
  %runtime_eq3122 = and i1 %value_eq3121, %value_tag_eq3120
  %list_count_addend3124 = uitofp i1 %runtime_eq3122 to double
  %list_count_next3125 = fadd double %list_count_next312546194621, %list_count_addend3124
  %list_count_next3127 = add nuw i32 %list_count_next312746184622, 1
  %list_count_keep_going3107 = icmp ult i32 %list_count_next3127, %list_len3100
  br i1 %list_count_keep_going3107, label %list_count_body3104, label %list_count_after3105.loopexit

list_count_after3105.loopexit:                    ; preds = %list_count_body3104
  %49 = fcmp ueq double %list_count_next3125, 0.000000e+00
  br i1 %49, label %b172, label %b164

list_count_body3326:                              ; preds = %list_count_body3326.lr.ph, %list_count_body3326
  %list_count_next334946254629 = phi i32 [ 0, %list_count_body3326.lr.ph ], [ %list_count_next3349, %list_count_body3326 ]
  %list_count_next334746264628 = phi double [ 0.000000e+00, %list_count_body3326.lr.ph ], [ %list_count_next3347, %list_count_body3326 ]
  %50 = sext i32 %list_count_next334946254629 to i64
  %list_value_ptr3335 = getelementptr inbounds double, ptr %list_value_base3334, i64 %50
  %list_tag_ptr3339 = getelementptr inbounds i32, ptr %list_tag_base3338, i64 %50
  %list_value3340 = load double, ptr %list_value_ptr3335, align 8
  %list_tag3341 = load i32, ptr %list_tag_ptr3339, align 4
  %value_tag_eq3342 = icmp eq i32 %list_tag3341, 0
  %value_eq3343 = fcmp oeq double %list_value3340, 9.900000e+01
  %runtime_eq3344 = and i1 %value_eq3343, %value_tag_eq3342
  %list_count_addend3346 = uitofp i1 %runtime_eq3344 to double
  %list_count_next3347 = fadd double %list_count_next334746264628, %list_count_addend3346
  %list_count_next3349 = add nuw i32 %list_count_next334946254629, 1
  %list_count_keep_going3329 = icmp ult i32 %list_count_next3349, %list_len3322
  br i1 %list_count_keep_going3329, label %list_count_body3326, label %list_count_after3327.loopexit

list_count_after3327.loopexit:                    ; preds = %list_count_body3326
  %51 = fcmp ueq double %list_count_next3347, 0.000000e+00
  br i1 %51, label %b180, label %b188

for200_yield:                                     ; preds = %for200_yield.lr.ph, %b200.backedge
  %iter_next46393 = phi double [ %iter_next.lcssa46418, %for200_yield.lr.ph ], [ %iter_next, %b200.backedge ]
  %iter_next = fadd double %iter_next46393, 1.000000e+00
  br i1 %list_count_keep_going36094634.not, label %b200.backedge, label %list_count_body3606.lr.ph

list_count_body3606.lr.ph:                        ; preds = %for200_yield
  %list_value_base3614 = load ptr, ptr %list_value_base_slot3613, align 8
  %list_tag_base3618 = load ptr, ptr %list_tag_base_slot3617, align 8
  br label %list_count_body3606

list_count_body3606:                              ; preds = %list_count_body3606.lr.ph, %list_count_body3606
  %list_count_next362946324636 = phi i32 [ 0, %list_count_body3606.lr.ph ], [ %list_count_next3629, %list_count_body3606 ]
  %list_count_next362746334635 = phi double [ 0.000000e+00, %list_count_body3606.lr.ph ], [ %list_count_next3627, %list_count_body3606 ]
  %52 = sext i32 %list_count_next362946324636 to i64
  %list_value_ptr3615 = getelementptr inbounds double, ptr %list_value_base3614, i64 %52
  %list_tag_ptr3619 = getelementptr inbounds i32, ptr %list_tag_base3618, i64 %52
  %list_value3620 = load double, ptr %list_value_ptr3615, align 8
  %list_tag3621 = load i32, ptr %list_tag_ptr3619, align 4
  %value_tag_eq3622 = icmp eq i32 %list_tag3621, 0
  %value_eq3623 = fcmp oeq double %list_value3620, %iter_next46393
  %runtime_eq3624 = and i1 %value_eq3623, %value_tag_eq3622
  %list_count_addend3626 = uitofp i1 %runtime_eq3624 to double
  %list_count_next3627 = fadd double %list_count_next362746334635, %list_count_addend3626
  %list_count_next3629 = add nuw i32 %list_count_next362946324636, 1
  %list_count_keep_going3609 = icmp ult i32 %list_count_next3629, %list_len3602
  br i1 %list_count_keep_going3609, label %list_count_body3606, label %list_count_after3607.loopexit

list_count_after3607.loopexit:                    ; preds = %list_count_body3606
  %53 = fcmp ueq double %list_count_next3627, 0.000000e+00
  br i1 %53, label %b200.backedge, label %b212

b200.backedge:                                    ; preds = %list_count_after3607.loopexit, %for200_yield
  %iter_has_next_pos = fcmp olt double %iter_next, 8.000000e+00
  br i1 %iter_has_next_pos, label %for200_yield, label %b222

list_table_grow3835:                              ; preds = %b222
  %list_table_is_empty3837 = icmp eq i32 %list_table_capacity3833, 0
  %list_table_doubled3838 = shl i32 %list_table_capacity3833, 1
  %list_table_new_capacity3839 = select i1 %list_table_is_empty3837, i32 256, i32 %list_table_doubled3838
  %list_table_ptr_bytes3840 = shl i32 %list_table_new_capacity3839, 3
  %list_table_i32_bytes3841 = shl i32 %list_table_new_capacity3839, 2
  %list_table_old3842 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3843 = tail call ptr @realloc(ptr %list_table_old3842, i32 %list_table_ptr_bytes3840)
  store ptr %list_table_new3843, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3844 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3845 = tail call ptr @realloc(ptr %list_table_old3844, i32 %list_table_ptr_bytes3840)
  store ptr %list_table_new3845, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3846 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3847 = tail call ptr @realloc(ptr %list_table_old3846, i32 %list_table_i32_bytes3841)
  store ptr %list_table_new3847, ptr @pyib_list_lengths, align 8
  %list_table_old3848 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3849 = tail call ptr @realloc(ptr %list_table_old3848, i32 %list_table_i32_bytes3841)
  store ptr %list_table_new3849, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3839, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3836

list_table_grow_after3836:                        ; preds = %list_table_grow3835, %b222
  %list_length_ptr_base3850 = load ptr, ptr @pyib_list_lengths, align 8
  %54 = sext i32 %list_id3831 to i64
  %list_length_ptr3851 = getelementptr inbounds i32, ptr %list_length_ptr_base3850, i64 %54
  store i32 0, ptr %list_length_ptr3851, align 4
  %list_capacity_ptr_base3852 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3853 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3852, i64 %54
  store i32 8, ptr %list_capacity_ptr3853, align 4
  %list_values_alloc3854 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3855 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3856 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3857 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3856, i64 %54
  %list_tag_base_slot_base3858 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3859 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3858, i64 %54
  store ptr %list_values_alloc3854, ptr %list_value_base_slot3857, align 8
  store ptr %list_tags_alloc3855, ptr %list_tag_base_slot3859, align 8
  %list_length_ptr_base3894 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3895 = getelementptr inbounds i32, ptr %list_length_ptr_base3894, i64 %54
  %list_len3896 = load i32, ptr %list_length_ptr3895, align 4
  %list_count_keep_going39034644.not = icmp eq i32 %list_len3896, 0
  br i1 %list_count_keep_going39034644.not, label %print_false3955, label %list_count_body3900.lr.ph

list_count_body3900.lr.ph:                        ; preds = %list_table_grow_after3836
  %list_value_base3908 = load ptr, ptr %list_value_base_slot3857, align 8
  br label %list_count_body3900

list_count_body3900:                              ; preds = %list_count_body3900.lr.ph, %list_count_body3900
  %list_count_next392346424646 = phi i32 [ 0, %list_count_body3900.lr.ph ], [ %list_count_next3923, %list_count_body3900 ]
  %list_count_next392146434645 = phi double [ 0.000000e+00, %list_count_body3900.lr.ph ], [ %list_count_next3921, %list_count_body3900 ]
  %55 = sext i32 %list_count_next392346424646 to i64
  %list_value_ptr3909 = getelementptr inbounds double, ptr %list_value_base3908, i64 %55
  %list_tag_ptr3913 = getelementptr inbounds i32, ptr %list_tags_alloc3855, i64 %55
  %list_value3914 = load double, ptr %list_value_ptr3909, align 8
  %list_tag3915 = load i32, ptr %list_tag_ptr3913, align 4
  %value_tag_eq3916 = icmp eq i32 %list_tag3915, 0
  %value_eq3917 = fcmp oeq double %list_value3914, 1.000000e+00
  %runtime_eq3918 = and i1 %value_eq3917, %value_tag_eq3916
  %list_count_addend3920 = uitofp i1 %runtime_eq3918 to double
  %list_count_next3921 = fadd double %list_count_next392146434645, %list_count_addend3920
  %list_count_next3923 = add nuw i32 %list_count_next392346424646, 1
  %list_count_keep_going3903 = icmp ult i32 %list_count_next3923, %list_len3896
  br i1 %list_count_keep_going3903, label %list_count_body3900, label %list_count_after3901.loopexit

list_count_after3901.loopexit:                    ; preds = %list_count_body3900
  %56 = fcmp ueq double %list_count_next3921, 0.000000e+00
  br i1 %56, label %print_false3955, label %print_after3943

print_after3943:                                  ; preds = %list_count_after3901.loopexit, %print_false3955
  %str.313.sink = phi ptr [ @str.315, %print_false3955 ], [ @str.316, %list_count_after3901.loopexit ]
  %puts4513 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.313.sink)
  %list_length_ptr_base4106 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4107 = getelementptr inbounds i32, ptr %list_length_ptr_base4106, i64 %54
  %list_len4108 = load i32, ptr %list_length_ptr4107, align 4
  %list_count_keep_going41154651.not = icmp eq i32 %list_len4108, 0
  br i1 %list_count_keep_going41154651.not, label %print_after4156, label %list_count_body4112.lr.ph

list_count_body4112.lr.ph:                        ; preds = %print_after3943
  %list_value_base_slot_base4118 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4119 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4118, i64 %54
  %list_value_base4120 = load ptr, ptr %list_value_base_slot4119, align 8
  %list_tag_base_slot_base4122 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4123 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4122, i64 %54
  %list_tag_base4124 = load ptr, ptr %list_tag_base_slot4123, align 8
  br label %list_count_body4112

print_false3955:                                  ; preds = %list_table_grow_after3836, %list_count_after3901.loopexit
  br label %print_after3943

list_count_body4112:                              ; preds = %list_count_body4112.lr.ph, %list_count_body4112
  %list_count_next413546494653 = phi i32 [ 0, %list_count_body4112.lr.ph ], [ %list_count_next4135, %list_count_body4112 ]
  %list_count_next413346504652 = phi double [ 0.000000e+00, %list_count_body4112.lr.ph ], [ %list_count_next4133, %list_count_body4112 ]
  %57 = sext i32 %list_count_next413546494653 to i64
  %list_value_ptr4121 = getelementptr inbounds double, ptr %list_value_base4120, i64 %57
  %list_tag_ptr4125 = getelementptr inbounds i32, ptr %list_tag_base4124, i64 %57
  %list_value4126 = load double, ptr %list_value_ptr4121, align 8
  %list_tag4127 = load i32, ptr %list_tag_ptr4125, align 4
  %value_tag_eq4128 = icmp eq i32 %list_tag4127, 0
  %value_eq4129 = fcmp oeq double %list_value4126, 1.000000e+00
  %runtime_eq4130 = and i1 %value_eq4129, %value_tag_eq4128
  %list_count_addend4132 = uitofp i1 %runtime_eq4130 to double
  %list_count_next4133 = fadd double %list_count_next413346504652, %list_count_addend4132
  %list_count_next4135 = add nuw i32 %list_count_next413546494653, 1
  %list_count_keep_going4115 = icmp ult i32 %list_count_next4135, %list_len4108
  br i1 %list_count_keep_going4115, label %list_count_body4112, label %list_count_after4113.loopexit

list_count_after4113.loopexit:                    ; preds = %list_count_body4112
  %58 = fcmp ueq double %list_count_next4133, 0.000000e+00
  br i1 %58, label %print_after4156, label %print_false4168

print_after4156:                                  ; preds = %list_count_after4113.loopexit, %print_after3943, %print_false4168
  %str.315.sink = phi ptr [ @str.315, %print_false4168 ], [ @str.316, %print_after3943 ], [ @str.316, %list_count_after4113.loopexit ]
  %puts4515 = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.315.sink)
  ret void

print_false4168:                                  ; preds = %list_count_after4113.loopexit
  br label %print_after4156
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
  store i32 14, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str.316, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 4, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 24
  store ptr @str.315, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 12
  store i32 5, ptr %string_init_len_slot6, align 4
  tail call fastcc void @py_main()
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
