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
@dict_comma.320 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.322 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.323 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.326 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [2 x i8] c"a\00", align 1
@str_data_1 = private unnamed_addr constant [2 x i8] c"b\00", align 1
@str_data_2 = private unnamed_addr constant [2 x i8] c"z\00", align 1
@str.388 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.389 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.390 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.391 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.392 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.393 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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

b82:                                              ; preds = %print_after, %dict_view_after
  %list_id633 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id634 = add i32 %list_id633, 1
  store i32 %next_list_id634, ptr @pyib_next_list_id, align 4
  %list_table_capacity635 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth636.not = icmp ult i32 %list_id633, %list_table_capacity635
  br i1 %list_table_needs_growth636.not, label %list_table_grow_after638, label %list_table_grow637

b150:                                             ; preds = %print_after831, %dict_view_after671
  %list_id996 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id997 = add i32 %list_id996, 1
  store i32 %next_list_id997, ptr @pyib_next_list_id, align 4
  %list_table_capacity998 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth999.not = icmp ult i32 %list_id996, %list_table_capacity998
  br i1 %list_table_needs_growth999.not, label %list_table_grow_after1001, label %list_table_grow1000

b550:                                             ; preds = %print_after2765, %dict_items_after2289
  %list_id2930 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2931 = add i32 %list_id2930, 1
  store i32 %next_list_id2931, ptr @pyib_next_list_id, align 4
  %list_table_capacity2932 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2933.not = icmp ult i32 %list_id2930, %list_table_capacity2932
  br i1 %list_table_needs_growth2933.not, label %list_table_grow_after2935, label %list_table_grow2934

list_table_grow:                                  ; preds = %entry
  %list_table_is_empty = icmp eq i32 %list_table_capacity, 0
  %list_table_doubled = shl i32 %list_table_capacity, 1
  %list_table_new_capacity = select i1 %list_table_is_empty, i32 256, i32 %list_table_doubled
  %list_table_ptr_bytes = shl i32 %list_table_new_capacity, 3
  %list_table_i32_bytes = shl i32 %list_table_new_capacity, 2
  %list_table_old = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new = tail call ptr @realloc(ptr %list_table_old, i32 %list_table_ptr_bytes)
  store ptr %list_table_new, ptr @pyib_list_value_ptrs, align 8
  %list_table_old10 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new11 = tail call ptr @realloc(ptr %list_table_old10, i32 %list_table_ptr_bytes)
  store ptr %list_table_new11, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old12 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new13 = tail call ptr @realloc(ptr %list_table_old12, i32 %list_table_i32_bytes)
  store ptr %list_table_new13, ptr @pyib_list_lengths, align 8
  %list_table_old14 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new15 = tail call ptr @realloc(ptr %list_table_old14, i32 %list_table_i32_bytes)
  store ptr %list_table_new15, ptr @pyib_list_capacities, align 8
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
  %list_length_ptr_base16 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr17 = getelementptr inbounds i32, ptr %list_length_ptr_base16, i64 %0
  %list_len = load i32, ptr %list_length_ptr17, align 4
  %list_capacity_ptr_base18 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr19 = getelementptr inbounds i32, ptr %list_capacity_ptr_base18, i64 %0
  %list_capacity = load i32, ptr %list_capacity_ptr19, align 4
  %list_needs_growth.not = icmp ult i32 %list_len, %list_capacity
  br i1 %list_needs_growth.not, label %list_grow_after, label %list_grow

list_grow:                                        ; preds = %list_table_grow_after
  %list_capacity_doubled = shl i32 %list_capacity, 1
  %list_required_capacity = add i32 %list_len, 1
  %list_new_capacity = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled, i32 %list_required_capacity)
  %list_value_bytes = shl i32 %list_new_capacity, 3
  %list_tag_bytes = shl i32 %list_new_capacity, 2
  %list_value_base_slot_base20 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot21 = getelementptr inbounds ptr, ptr %list_value_base_slot_base20, i64 %0
  %list_tag_base_slot_base22 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot23 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base22, i64 %0
  %old_list_values = load ptr, ptr %list_value_base_slot21, align 8
  %old_list_tags = load ptr, ptr %list_tag_base_slot23, align 8
  %new_list_values = tail call ptr @realloc(ptr %old_list_values, i32 %list_value_bytes)
  %new_list_tags = tail call ptr @realloc(ptr %old_list_tags, i32 %list_tag_bytes)
  store ptr %new_list_values, ptr %list_value_base_slot21, align 8
  store ptr %new_list_tags, ptr %list_tag_base_slot23, align 8
  store i32 %list_new_capacity, ptr %list_capacity_ptr19, align 4
  br label %list_grow_after

list_grow_after:                                  ; preds = %list_grow, %list_table_grow_after
  %list_value_base_slot_base24 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot25 = getelementptr inbounds ptr, ptr %list_value_base_slot_base24, i64 %0
  %list_value_base = load ptr, ptr %list_value_base_slot25, align 8
  %1 = sext i32 %list_len to i64
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i64 %1
  %list_tag_base_slot_base26 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot27 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base26, i64 %0
  %list_tag_base = load ptr, ptr %list_tag_base_slot27, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i64 %1
  store double 1.000000e+00, ptr %list_value_ptr, align 8
  store i32 0, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr17, align 4
  %list_length_ptr_base29 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr30 = getelementptr inbounds i32, ptr %list_length_ptr_base29, i64 %0
  %list_len31 = load i32, ptr %list_length_ptr30, align 4
  %list_capacity_ptr_base33 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr34 = getelementptr inbounds i32, ptr %list_capacity_ptr_base33, i64 %0
  %list_capacity35 = load i32, ptr %list_capacity_ptr34, align 4
  %list_needs_growth36.not = icmp ult i32 %list_len31, %list_capacity35
  br i1 %list_needs_growth36.not, label %list_grow_after38, label %list_grow37

list_grow37:                                      ; preds = %list_grow_after
  %list_capacity_doubled39 = shl i32 %list_capacity35, 1
  %list_required_capacity40 = add i32 %list_len31, 1
  %list_new_capacity42 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled39, i32 %list_required_capacity40)
  %list_value_bytes43 = shl i32 %list_new_capacity42, 3
  %list_tag_bytes44 = shl i32 %list_new_capacity42, 2
  %list_value_base_slot_base45 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot46 = getelementptr inbounds ptr, ptr %list_value_base_slot_base45, i64 %0
  %list_tag_base_slot_base47 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot48 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base47, i64 %0
  %old_list_values49 = load ptr, ptr %list_value_base_slot46, align 8
  %old_list_tags50 = load ptr, ptr %list_tag_base_slot48, align 8
  %new_list_values51 = tail call ptr @realloc(ptr %old_list_values49, i32 %list_value_bytes43)
  %new_list_tags52 = tail call ptr @realloc(ptr %old_list_tags50, i32 %list_tag_bytes44)
  store ptr %new_list_values51, ptr %list_value_base_slot46, align 8
  store ptr %new_list_tags52, ptr %list_tag_base_slot48, align 8
  store i32 %list_new_capacity42, ptr %list_capacity_ptr34, align 4
  br label %list_grow_after38

list_grow_after38:                                ; preds = %list_grow37, %list_grow_after
  %list_value_base_slot_base54 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot55 = getelementptr inbounds ptr, ptr %list_value_base_slot_base54, i64 %0
  %list_value_base56 = load ptr, ptr %list_value_base_slot55, align 8
  %2 = sext i32 %list_len31 to i64
  %list_value_ptr57 = getelementptr inbounds double, ptr %list_value_base56, i64 %2
  %list_tag_base_slot_base58 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot59 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base58, i64 %0
  %list_tag_base60 = load ptr, ptr %list_tag_base_slot59, align 8
  %list_tag_ptr61 = getelementptr inbounds i32, ptr %list_tag_base60, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr57, align 8
  store i32 0, ptr %list_tag_ptr61, align 4
  %list_len_inc62 = add i32 %list_len31, 1
  store i32 %list_len_inc62, ptr %list_length_ptr30, align 4
  %list_length_ptr_base64 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr65 = getelementptr inbounds i32, ptr %list_length_ptr_base64, i64 %0
  %list_len66 = load i32, ptr %list_length_ptr65, align 4
  %list_capacity_ptr_base68 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr69 = getelementptr inbounds i32, ptr %list_capacity_ptr_base68, i64 %0
  %list_capacity70 = load i32, ptr %list_capacity_ptr69, align 4
  %list_needs_growth71.not = icmp ult i32 %list_len66, %list_capacity70
  br i1 %list_needs_growth71.not, label %list_grow_after73, label %list_grow72

list_grow72:                                      ; preds = %list_grow_after38
  %list_capacity_doubled74 = shl i32 %list_capacity70, 1
  %list_required_capacity75 = add i32 %list_len66, 1
  %list_new_capacity77 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled74, i32 %list_required_capacity75)
  %list_value_bytes78 = shl i32 %list_new_capacity77, 3
  %list_tag_bytes79 = shl i32 %list_new_capacity77, 2
  %list_value_base_slot_base80 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot81 = getelementptr inbounds ptr, ptr %list_value_base_slot_base80, i64 %0
  %list_tag_base_slot_base82 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot83 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base82, i64 %0
  %old_list_values84 = load ptr, ptr %list_value_base_slot81, align 8
  %old_list_tags85 = load ptr, ptr %list_tag_base_slot83, align 8
  %new_list_values86 = tail call ptr @realloc(ptr %old_list_values84, i32 %list_value_bytes78)
  %new_list_tags87 = tail call ptr @realloc(ptr %old_list_tags85, i32 %list_tag_bytes79)
  store ptr %new_list_values86, ptr %list_value_base_slot81, align 8
  store ptr %new_list_tags87, ptr %list_tag_base_slot83, align 8
  store i32 %list_new_capacity77, ptr %list_capacity_ptr69, align 4
  br label %list_grow_after73

list_grow_after73:                                ; preds = %list_grow72, %list_grow_after38
  %list_value_base_slot_base89 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot90 = getelementptr inbounds ptr, ptr %list_value_base_slot_base89, i64 %0
  %list_value_base91 = load ptr, ptr %list_value_base_slot90, align 8
  %3 = sext i32 %list_len66 to i64
  %list_value_ptr92 = getelementptr inbounds double, ptr %list_value_base91, i64 %3
  %list_tag_base_slot_base93 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot94 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base93, i64 %0
  %list_tag_base95 = load ptr, ptr %list_tag_base_slot94, align 8
  %list_tag_ptr96 = getelementptr inbounds i32, ptr %list_tag_base95, i64 %3
  store double 3.000000e+00, ptr %list_value_ptr92, align 8
  store i32 0, ptr %list_tag_ptr96, align 4
  %list_len_inc97 = add i32 %list_len66, 1
  store i32 %list_len_inc97, ptr %list_length_ptr65, align 4
  %dict_id = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id = add i32 %dict_id, 1
  store i32 %next_dict_id, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not = icmp ult i32 %dict_id, %dict_table_capacity
  br i1 %dict_table_needs_growth.not, label %dict_table_grow_after, label %dict_table_grow

dict_table_grow:                                  ; preds = %list_grow_after73
  %dict_table_is_empty = icmp eq i32 %dict_table_capacity, 0
  %dict_table_doubled = shl i32 %dict_table_capacity, 1
  %dict_table_new_capacity = select i1 %dict_table_is_empty, i32 256, i32 %dict_table_doubled
  %dict_table_ptr_bytes = shl i32 %dict_table_new_capacity, 3
  %dict_table_i32_bytes = shl i32 %dict_table_new_capacity, 2
  %dict_table_old = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new = tail call ptr @realloc(ptr %dict_table_old, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new, ptr @pyib_dict_key_values, align 8
  %dict_table_old121 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new122 = tail call ptr @realloc(ptr %dict_table_old121, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new122, ptr @pyib_dict_key_tags, align 8
  %dict_table_old123 = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new124 = tail call ptr @realloc(ptr %dict_table_old123, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new124, ptr @pyib_dict_values, align 8
  %dict_table_old125 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new126 = tail call ptr @realloc(ptr %dict_table_old125, i32 %dict_table_ptr_bytes)
  store ptr %dict_table_new126, ptr @pyib_dict_value_tags, align 8
  %dict_table_old127 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new128 = tail call ptr @realloc(ptr %dict_table_old127, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new128, ptr @pyib_dict_lengths, align 8
  %dict_table_old129 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new130 = tail call ptr @realloc(ptr %dict_table_old129, i32 %dict_table_i32_bytes)
  store ptr %dict_table_new130, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after

dict_table_grow_after:                            ; preds = %dict_table_grow, %list_grow_after73
  %dict_length_ptr_base = load ptr, ptr @pyib_dict_lengths, align 8
  %4 = sext i32 %dict_id to i64
  %dict_length_ptr = getelementptr inbounds i32, ptr %dict_length_ptr_base, i64 %4
  store i32 0, ptr %dict_length_ptr, align 4
  %dict_capacity_ptr_base = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr = getelementptr inbounds i32, ptr %dict_capacity_ptr_base, i64 %4
  store i32 8, ptr %dict_capacity_ptr, align 4
  %dict_key_values_alloc = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_values_alloc = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot = getelementptr inbounds ptr, ptr %dict_key_values_slot_base, i64 %4
  store ptr %dict_key_values_alloc, ptr %dict_key_values_slot, align 8
  %dict_key_tags_slot_base = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base, i64 %4
  store ptr %dict_key_tags_alloc, ptr %dict_key_tags_slot, align 8
  %dict_values_slot_base = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot = getelementptr inbounds ptr, ptr %dict_values_slot_base, i64 %4
  store ptr %dict_values_alloc, ptr %dict_values_slot, align 8
  %dict_value_tags_slot_base = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base, i64 %4
  store ptr %dict_value_tags_alloc, ptr %dict_value_tags_slot, align 8
  %list_value_base_slot_base131 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot132 = getelementptr inbounds ptr, ptr %list_value_base_slot_base131, i64 %0
  %list_value_base133 = load ptr, ptr %list_value_base_slot132, align 8
  %list_tag_base_slot_base135 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot136 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base135, i64 %0
  %list_tag_base137 = load ptr, ptr %list_tag_base_slot136, align 8
  %list_value = load double, ptr %list_value_base133, align 8
  %list_tag = load i32, ptr %list_tag_base137, align 4
  %dict_length_ptr_base139 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr140 = getelementptr inbounds i32, ptr %dict_length_ptr_base139, i64 %4
  %dict_len = load i32, ptr %dict_length_ptr140, align 4
  %dict_find_keep_going6103.not = icmp eq i32 %dict_len, 0
  br i1 %dict_find_keep_going6103.not, label %dict_find_after, label %dict_find_body.lr.ph

dict_find_body.lr.ph:                             ; preds = %dict_table_grow_after
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %xtraiter = and i32 %dict_len, 1
  %5 = icmp eq i32 %dict_len, 1
  br i1 %5, label %dict_find_after.loopexit.unr-lcssa, label %dict_find_body.lr.ph.new

dict_find_body.lr.ph.new:                         ; preds = %dict_find_body.lr.ph
  %unroll_iter = and i32 %dict_len, -2
  br label %dict_find_body

dict_find_body:                                   ; preds = %dict_find_body, %dict_find_body.lr.ph.new
  %dict_find_next61016105 = phi i32 [ 0, %dict_find_body.lr.ph.new ], [ %dict_find_next.1, %dict_find_body ]
  %dict_find_next_result61026104 = phi i32 [ -1, %dict_find_body.lr.ph.new ], [ %dict_find_next_result.1, %dict_find_body ]
  %niter = phi i32 [ 0, %dict_find_body.lr.ph.new ], [ %niter.next.1, %dict_find_body ]
  %dict_find_not_found_yet = icmp eq i32 %dict_find_next_result61026104, -1
  %6 = sext i32 %dict_find_next61016105 to i64
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i64 %6
  %dict_key_value = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i64 %6
  %dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %value_tag_eq = icmp eq i32 %dict_key_tag, %list_tag
  %value_eq = fcmp oeq double %dict_key_value, %list_value
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %dict_find_should_store = and i1 %dict_find_not_found_yet, %runtime_eq
  %dict_find_next_result = select i1 %dict_find_should_store, i32 %dict_find_next61016105, i32 %dict_find_next_result61026104
  %dict_find_next = or disjoint i32 %dict_find_next61016105, 1
  %dict_find_not_found_yet.1 = icmp eq i32 %dict_find_next_result, -1
  %7 = sext i32 %dict_find_next to i64
  %dict_key_value_ptr.1 = getelementptr inbounds double, ptr %dict_key_values_base, i64 %7
  %dict_key_value.1 = load double, ptr %dict_key_value_ptr.1, align 8
  %dict_key_tag_ptr.1 = getelementptr inbounds i32, ptr %dict_key_tags_base, i64 %7
  %dict_key_tag.1 = load i32, ptr %dict_key_tag_ptr.1, align 4
  %value_tag_eq.1 = icmp eq i32 %dict_key_tag.1, %list_tag
  %value_eq.1 = fcmp oeq double %dict_key_value.1, %list_value
  %runtime_eq.1 = and i1 %value_eq.1, %value_tag_eq.1
  %dict_find_should_store.1 = and i1 %dict_find_not_found_yet.1, %runtime_eq.1
  %dict_find_next_result.1 = select i1 %dict_find_should_store.1, i32 %dict_find_next, i32 %dict_find_next_result
  %dict_find_next.1 = add nuw i32 %dict_find_next61016105, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.loopexit.unr-lcssa, label %dict_find_body

dict_find_after.loopexit.unr-lcssa:               ; preds = %dict_find_body, %dict_find_body.lr.ph
  %dict_find_next_result.lcssa.ph = phi i32 [ undef, %dict_find_body.lr.ph ], [ %dict_find_next_result.1, %dict_find_body ]
  %dict_find_next61016105.unr = phi i32 [ 0, %dict_find_body.lr.ph ], [ %dict_find_next.1, %dict_find_body ]
  %dict_find_next_result61026104.unr = phi i32 [ -1, %dict_find_body.lr.ph ], [ %dict_find_next_result.1, %dict_find_body ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after, label %dict_find_body.epil

dict_find_body.epil:                              ; preds = %dict_find_after.loopexit.unr-lcssa
  %dict_find_not_found_yet.epil = icmp eq i32 %dict_find_next_result61026104.unr, -1
  %8 = sext i32 %dict_find_next61016105.unr to i64
  %dict_key_value_ptr.epil = getelementptr inbounds double, ptr %dict_key_values_base, i64 %8
  %dict_key_value.epil = load double, ptr %dict_key_value_ptr.epil, align 8
  %dict_key_tag_ptr.epil = getelementptr inbounds i32, ptr %dict_key_tags_base, i64 %8
  %dict_key_tag.epil = load i32, ptr %dict_key_tag_ptr.epil, align 4
  %value_tag_eq.epil = icmp eq i32 %dict_key_tag.epil, %list_tag
  %value_eq.epil = fcmp oeq double %dict_key_value.epil, %list_value
  %runtime_eq.epil = and i1 %value_eq.epil, %value_tag_eq.epil
  %dict_find_should_store.epil = and i1 %dict_find_not_found_yet.epil, %runtime_eq.epil
  %dict_find_next_result.epil = select i1 %dict_find_should_store.epil, i32 %dict_find_next61016105.unr, i32 %dict_find_next_result61026104.unr
  br label %dict_find_after

dict_find_after:                                  ; preds = %dict_find_body.epil, %dict_find_after.loopexit.unr-lcssa, %dict_table_grow_after
  %dict_find_next_result6102.lcssa = phi i32 [ -1, %dict_table_grow_after ], [ %dict_find_next_result.lcssa.ph, %dict_find_after.loopexit.unr-lcssa ], [ %dict_find_next_result.epil, %dict_find_body.epil ]
  %dict_not_found = icmp eq i32 %dict_find_next_result6102.lcssa, -1
  %dict_capacity_ptr_base148 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr149 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base148, i64 %4
  %dict_capacity = load i32, ptr %dict_capacity_ptr149, align 4
  %dict_needs_growth.not = icmp ult i32 %dict_len, %dict_capacity
  br i1 %dict_needs_growth.not, label %dict_grow_after, label %dict_grow

dict_grow:                                        ; preds = %dict_find_after
  %dict_capacity_doubled = shl i32 %dict_capacity, 1
  %dict_value_bytes = shl i32 %dict_capacity, 4
  %dict_tag_bytes = shl i32 %dict_capacity, 3
  %dict_key_values_slot_base150 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot151 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base150, i64 %4
  %dict_key_tags_slot_base152 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot153 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base152, i64 %4
  %dict_values_slot_base154 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot155 = getelementptr inbounds ptr, ptr %dict_values_slot_base154, i64 %4
  %dict_value_tags_slot_base156 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot157 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base156, i64 %4
  %dict_key_values = load ptr, ptr %dict_key_values_slot151, align 8
  %dict_key_values158 = tail call ptr @realloc(ptr %dict_key_values, i32 %dict_value_bytes)
  store ptr %dict_key_values158, ptr %dict_key_values_slot151, align 8
  %dict_key_tags = load ptr, ptr %dict_key_tags_slot153, align 8
  %dict_key_tags159 = tail call ptr @realloc(ptr %dict_key_tags, i32 %dict_tag_bytes)
  store ptr %dict_key_tags159, ptr %dict_key_tags_slot153, align 8
  %dict_values = load ptr, ptr %dict_values_slot155, align 8
  %dict_values160 = tail call ptr @realloc(ptr %dict_values, i32 %dict_value_bytes)
  store ptr %dict_values160, ptr %dict_values_slot155, align 8
  %dict_value_tags = load ptr, ptr %dict_value_tags_slot157, align 8
  %dict_value_tags161 = tail call ptr @realloc(ptr %dict_value_tags, i32 %dict_tag_bytes)
  store ptr %dict_value_tags161, ptr %dict_value_tags_slot157, align 8
  store i32 %dict_capacity_doubled, ptr %dict_capacity_ptr149, align 4
  br label %dict_grow_after

dict_grow_after:                                  ; preds = %dict_grow, %dict_find_after
  %dict_store_index = select i1 %dict_not_found, i32 %dict_len, i32 %dict_find_next_result6102.lcssa
  %dict_key_values_slot_base162 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot163 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base162, i64 %4
  %dict_key_values_base164 = load ptr, ptr %dict_key_values_slot163, align 8
  %9 = sext i32 %dict_store_index to i64
  %dict_key_value_ptr165 = getelementptr inbounds double, ptr %dict_key_values_base164, i64 %9
  store double %list_value, ptr %dict_key_value_ptr165, align 8
  %dict_key_tags_slot_base166 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot167 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base166, i64 %4
  %dict_key_tags_base168 = load ptr, ptr %dict_key_tags_slot167, align 8
  %dict_key_tag_ptr169 = getelementptr inbounds i32, ptr %dict_key_tags_base168, i64 %9
  store i32 %list_tag, ptr %dict_key_tag_ptr169, align 4
  %dict_values_slot_base170 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot171 = getelementptr inbounds ptr, ptr %dict_values_slot_base170, i64 %4
  %dict_values_base = load ptr, ptr %dict_values_slot171, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i64 %9
  store double 1.000000e+01, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot_base172 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot173 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base172, i64 %4
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot173, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i64 %9
  store i32 0, ptr %dict_value_tag_ptr, align 4
  %dict_len_inc = zext i1 %dict_not_found to i32
  %dict_next_len = add i32 %dict_len, %dict_len_inc
  store i32 %dict_next_len, ptr %dict_length_ptr140, align 4
  %list_value_base_slot_base175 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot176 = getelementptr inbounds ptr, ptr %list_value_base_slot_base175, i64 %0
  %list_value_base177 = load ptr, ptr %list_value_base_slot176, align 8
  %list_value_ptr178 = getelementptr inbounds double, ptr %list_value_base177, i64 1
  %list_tag_base_slot_base179 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot180 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base179, i64 %0
  %list_tag_base181 = load ptr, ptr %list_tag_base_slot180, align 8
  %list_tag_ptr182 = getelementptr inbounds i32, ptr %list_tag_base181, i64 1
  %list_value183 = load double, ptr %list_value_ptr178, align 8
  %list_tag184 = load i32, ptr %list_tag_ptr182, align 4
  %dict_length_ptr_base186 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr187 = getelementptr inbounds i32, ptr %dict_length_ptr_base186, i64 %4
  %dict_len188 = load i32, ptr %dict_length_ptr187, align 4
  %dict_find_keep_going1956109.not = icmp eq i32 %dict_len188, 0
  br i1 %dict_find_keep_going1956109.not, label %dict_find_after193, label %dict_find_body192.lr.ph

dict_find_body192.lr.ph:                          ; preds = %dict_grow_after
  %dict_key_values_base201 = load ptr, ptr %dict_key_values_slot163, align 8
  %dict_key_tags_base206 = load ptr, ptr %dict_key_tags_slot167, align 8
  %xtraiter2 = and i32 %dict_len188, 1
  %10 = icmp eq i32 %dict_len188, 1
  br i1 %10, label %dict_find_after193.loopexit.unr-lcssa, label %dict_find_body192.lr.ph.new

dict_find_body192.lr.ph.new:                      ; preds = %dict_find_body192.lr.ph
  %unroll_iter5 = and i32 %dict_len188, -2
  br label %dict_find_body192

dict_find_body192:                                ; preds = %dict_find_body192, %dict_find_body192.lr.ph.new
  %dict_find_next21561076111 = phi i32 [ 0, %dict_find_body192.lr.ph.new ], [ %dict_find_next215.1, %dict_find_body192 ]
  %dict_find_next_result21361086110 = phi i32 [ -1, %dict_find_body192.lr.ph.new ], [ %dict_find_next_result213.1, %dict_find_body192 ]
  %niter6 = phi i32 [ 0, %dict_find_body192.lr.ph.new ], [ %niter6.next.1, %dict_find_body192 ]
  %dict_find_not_found_yet198 = icmp eq i32 %dict_find_next_result21361086110, -1
  %11 = sext i32 %dict_find_next21561076111 to i64
  %dict_key_value_ptr202 = getelementptr inbounds double, ptr %dict_key_values_base201, i64 %11
  %dict_key_value203 = load double, ptr %dict_key_value_ptr202, align 8
  %dict_key_tag_ptr207 = getelementptr inbounds i32, ptr %dict_key_tags_base206, i64 %11
  %dict_key_tag208 = load i32, ptr %dict_key_tag_ptr207, align 4
  %value_tag_eq209 = icmp eq i32 %dict_key_tag208, %list_tag184
  %value_eq210 = fcmp oeq double %dict_key_value203, %list_value183
  %runtime_eq211 = and i1 %value_eq210, %value_tag_eq209
  %dict_find_should_store212 = and i1 %dict_find_not_found_yet198, %runtime_eq211
  %dict_find_next_result213 = select i1 %dict_find_should_store212, i32 %dict_find_next21561076111, i32 %dict_find_next_result21361086110
  %dict_find_next215 = or disjoint i32 %dict_find_next21561076111, 1
  %dict_find_not_found_yet198.1 = icmp eq i32 %dict_find_next_result213, -1
  %12 = sext i32 %dict_find_next215 to i64
  %dict_key_value_ptr202.1 = getelementptr inbounds double, ptr %dict_key_values_base201, i64 %12
  %dict_key_value203.1 = load double, ptr %dict_key_value_ptr202.1, align 8
  %dict_key_tag_ptr207.1 = getelementptr inbounds i32, ptr %dict_key_tags_base206, i64 %12
  %dict_key_tag208.1 = load i32, ptr %dict_key_tag_ptr207.1, align 4
  %value_tag_eq209.1 = icmp eq i32 %dict_key_tag208.1, %list_tag184
  %value_eq210.1 = fcmp oeq double %dict_key_value203.1, %list_value183
  %runtime_eq211.1 = and i1 %value_eq210.1, %value_tag_eq209.1
  %dict_find_should_store212.1 = and i1 %dict_find_not_found_yet198.1, %runtime_eq211.1
  %dict_find_next_result213.1 = select i1 %dict_find_should_store212.1, i32 %dict_find_next215, i32 %dict_find_next_result213
  %dict_find_next215.1 = add nuw i32 %dict_find_next21561076111, 2
  %niter6.next.1 = add i32 %niter6, 2
  %niter6.ncmp.1.not = icmp eq i32 %niter6.next.1, %unroll_iter5
  br i1 %niter6.ncmp.1.not, label %dict_find_after193.loopexit.unr-lcssa, label %dict_find_body192

dict_find_after193.loopexit.unr-lcssa:            ; preds = %dict_find_body192, %dict_find_body192.lr.ph
  %dict_find_next_result213.lcssa.ph = phi i32 [ undef, %dict_find_body192.lr.ph ], [ %dict_find_next_result213.1, %dict_find_body192 ]
  %dict_find_next21561076111.unr = phi i32 [ 0, %dict_find_body192.lr.ph ], [ %dict_find_next215.1, %dict_find_body192 ]
  %dict_find_next_result21361086110.unr = phi i32 [ -1, %dict_find_body192.lr.ph ], [ %dict_find_next_result213.1, %dict_find_body192 ]
  %lcmp.mod3.not = icmp eq i32 %xtraiter2, 0
  br i1 %lcmp.mod3.not, label %dict_find_after193, label %dict_find_body192.epil

dict_find_body192.epil:                           ; preds = %dict_find_after193.loopexit.unr-lcssa
  %dict_find_not_found_yet198.epil = icmp eq i32 %dict_find_next_result21361086110.unr, -1
  %13 = sext i32 %dict_find_next21561076111.unr to i64
  %dict_key_value_ptr202.epil = getelementptr inbounds double, ptr %dict_key_values_base201, i64 %13
  %dict_key_value203.epil = load double, ptr %dict_key_value_ptr202.epil, align 8
  %dict_key_tag_ptr207.epil = getelementptr inbounds i32, ptr %dict_key_tags_base206, i64 %13
  %dict_key_tag208.epil = load i32, ptr %dict_key_tag_ptr207.epil, align 4
  %value_tag_eq209.epil = icmp eq i32 %dict_key_tag208.epil, %list_tag184
  %value_eq210.epil = fcmp oeq double %dict_key_value203.epil, %list_value183
  %runtime_eq211.epil = and i1 %value_eq210.epil, %value_tag_eq209.epil
  %dict_find_should_store212.epil = and i1 %dict_find_not_found_yet198.epil, %runtime_eq211.epil
  %dict_find_next_result213.epil = select i1 %dict_find_should_store212.epil, i32 %dict_find_next21561076111.unr, i32 %dict_find_next_result21361086110.unr
  br label %dict_find_after193

dict_find_after193:                               ; preds = %dict_find_body192.epil, %dict_find_after193.loopexit.unr-lcssa, %dict_grow_after
  %dict_find_next_result2136108.lcssa = phi i32 [ -1, %dict_grow_after ], [ %dict_find_next_result213.lcssa.ph, %dict_find_after193.loopexit.unr-lcssa ], [ %dict_find_next_result213.epil, %dict_find_body192.epil ]
  %dict_not_found217 = icmp eq i32 %dict_find_next_result2136108.lcssa, -1
  %dict_capacity_ptr_base218 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr219 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base218, i64 %4
  %dict_capacity220 = load i32, ptr %dict_capacity_ptr219, align 4
  %dict_needs_growth221.not = icmp ult i32 %dict_len188, %dict_capacity220
  br i1 %dict_needs_growth221.not, label %dict_grow_after223, label %dict_grow222

dict_grow222:                                     ; preds = %dict_find_after193
  %dict_capacity_doubled224 = shl i32 %dict_capacity220, 1
  %dict_value_bytes225 = shl i32 %dict_capacity220, 4
  %dict_tag_bytes226 = shl i32 %dict_capacity220, 3
  %dict_key_values_slot_base227 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot228 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base227, i64 %4
  %dict_key_tags_slot_base229 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot230 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base229, i64 %4
  %dict_values_slot_base231 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot232 = getelementptr inbounds ptr, ptr %dict_values_slot_base231, i64 %4
  %dict_value_tags_slot_base233 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot234 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base233, i64 %4
  %dict_key_values235 = load ptr, ptr %dict_key_values_slot228, align 8
  %dict_key_values236 = tail call ptr @realloc(ptr %dict_key_values235, i32 %dict_value_bytes225)
  store ptr %dict_key_values236, ptr %dict_key_values_slot228, align 8
  %dict_key_tags237 = load ptr, ptr %dict_key_tags_slot230, align 8
  %dict_key_tags238 = tail call ptr @realloc(ptr %dict_key_tags237, i32 %dict_tag_bytes226)
  store ptr %dict_key_tags238, ptr %dict_key_tags_slot230, align 8
  %dict_values239 = load ptr, ptr %dict_values_slot232, align 8
  %dict_values240 = tail call ptr @realloc(ptr %dict_values239, i32 %dict_value_bytes225)
  store ptr %dict_values240, ptr %dict_values_slot232, align 8
  %dict_value_tags241 = load ptr, ptr %dict_value_tags_slot234, align 8
  %dict_value_tags242 = tail call ptr @realloc(ptr %dict_value_tags241, i32 %dict_tag_bytes226)
  store ptr %dict_value_tags242, ptr %dict_value_tags_slot234, align 8
  store i32 %dict_capacity_doubled224, ptr %dict_capacity_ptr219, align 4
  br label %dict_grow_after223

dict_grow_after223:                               ; preds = %dict_grow222, %dict_find_after193
  %dict_store_index243 = select i1 %dict_not_found217, i32 %dict_len188, i32 %dict_find_next_result2136108.lcssa
  %dict_key_values_slot_base244 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot245 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base244, i64 %4
  %dict_key_values_base246 = load ptr, ptr %dict_key_values_slot245, align 8
  %14 = sext i32 %dict_store_index243 to i64
  %dict_key_value_ptr247 = getelementptr inbounds double, ptr %dict_key_values_base246, i64 %14
  store double %list_value183, ptr %dict_key_value_ptr247, align 8
  %dict_key_tags_slot_base248 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot249 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base248, i64 %4
  %dict_key_tags_base250 = load ptr, ptr %dict_key_tags_slot249, align 8
  %dict_key_tag_ptr251 = getelementptr inbounds i32, ptr %dict_key_tags_base250, i64 %14
  store i32 %list_tag184, ptr %dict_key_tag_ptr251, align 4
  %dict_values_slot_base252 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot253 = getelementptr inbounds ptr, ptr %dict_values_slot_base252, i64 %4
  %dict_values_base254 = load ptr, ptr %dict_values_slot253, align 8
  %dict_value_ptr255 = getelementptr inbounds double, ptr %dict_values_base254, i64 %14
  store double 2.000000e+01, ptr %dict_value_ptr255, align 8
  %dict_value_tags_slot_base256 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot257 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base256, i64 %4
  %dict_value_tags_base258 = load ptr, ptr %dict_value_tags_slot257, align 8
  %dict_value_tag_ptr259 = getelementptr inbounds i32, ptr %dict_value_tags_base258, i64 %14
  store i32 0, ptr %dict_value_tag_ptr259, align 4
  %dict_len_inc260 = zext i1 %dict_not_found217 to i32
  %dict_next_len261 = add i32 %dict_len188, %dict_len_inc260
  store i32 %dict_next_len261, ptr %dict_length_ptr187, align 4
  %list_value_base_slot_base263 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot264 = getelementptr inbounds ptr, ptr %list_value_base_slot_base263, i64 %0
  %list_value_base265 = load ptr, ptr %list_value_base_slot264, align 8
  %list_value_ptr266 = getelementptr inbounds double, ptr %list_value_base265, i64 2
  %list_tag_base_slot_base267 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot268 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base267, i64 %0
  %list_tag_base269 = load ptr, ptr %list_tag_base_slot268, align 8
  %list_tag_ptr270 = getelementptr inbounds i32, ptr %list_tag_base269, i64 2
  %list_value271 = load double, ptr %list_value_ptr266, align 8
  %list_tag272 = load i32, ptr %list_tag_ptr270, align 4
  %dict_length_ptr_base274 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr275 = getelementptr inbounds i32, ptr %dict_length_ptr_base274, i64 %4
  %dict_len276 = load i32, ptr %dict_length_ptr275, align 4
  %dict_find_keep_going2836116.not = icmp eq i32 %dict_len276, 0
  br i1 %dict_find_keep_going2836116.not, label %dict_find_after281, label %dict_find_body280.lr.ph

dict_find_body280.lr.ph:                          ; preds = %dict_grow_after223
  %dict_key_values_base289 = load ptr, ptr %dict_key_values_slot245, align 8
  %dict_key_tags_base294 = load ptr, ptr %dict_key_tags_slot249, align 8
  %xtraiter7 = and i32 %dict_len276, 1
  %15 = icmp eq i32 %dict_len276, 1
  br i1 %15, label %dict_find_after281.loopexit.unr-lcssa, label %dict_find_body280.lr.ph.new

dict_find_body280.lr.ph.new:                      ; preds = %dict_find_body280.lr.ph
  %unroll_iter10 = and i32 %dict_len276, -2
  br label %dict_find_body280

dict_find_body280:                                ; preds = %dict_find_body280, %dict_find_body280.lr.ph.new
  %dict_find_next30361146118 = phi i32 [ 0, %dict_find_body280.lr.ph.new ], [ %dict_find_next303.1, %dict_find_body280 ]
  %dict_find_next_result30161156117 = phi i32 [ -1, %dict_find_body280.lr.ph.new ], [ %dict_find_next_result301.1, %dict_find_body280 ]
  %niter11 = phi i32 [ 0, %dict_find_body280.lr.ph.new ], [ %niter11.next.1, %dict_find_body280 ]
  %dict_find_not_found_yet286 = icmp eq i32 %dict_find_next_result30161156117, -1
  %16 = sext i32 %dict_find_next30361146118 to i64
  %dict_key_value_ptr290 = getelementptr inbounds double, ptr %dict_key_values_base289, i64 %16
  %dict_key_value291 = load double, ptr %dict_key_value_ptr290, align 8
  %dict_key_tag_ptr295 = getelementptr inbounds i32, ptr %dict_key_tags_base294, i64 %16
  %dict_key_tag296 = load i32, ptr %dict_key_tag_ptr295, align 4
  %value_tag_eq297 = icmp eq i32 %dict_key_tag296, %list_tag272
  %value_eq298 = fcmp oeq double %dict_key_value291, %list_value271
  %runtime_eq299 = and i1 %value_eq298, %value_tag_eq297
  %dict_find_should_store300 = and i1 %dict_find_not_found_yet286, %runtime_eq299
  %dict_find_next_result301 = select i1 %dict_find_should_store300, i32 %dict_find_next30361146118, i32 %dict_find_next_result30161156117
  %dict_find_next303 = or disjoint i32 %dict_find_next30361146118, 1
  %dict_find_not_found_yet286.1 = icmp eq i32 %dict_find_next_result301, -1
  %17 = sext i32 %dict_find_next303 to i64
  %dict_key_value_ptr290.1 = getelementptr inbounds double, ptr %dict_key_values_base289, i64 %17
  %dict_key_value291.1 = load double, ptr %dict_key_value_ptr290.1, align 8
  %dict_key_tag_ptr295.1 = getelementptr inbounds i32, ptr %dict_key_tags_base294, i64 %17
  %dict_key_tag296.1 = load i32, ptr %dict_key_tag_ptr295.1, align 4
  %value_tag_eq297.1 = icmp eq i32 %dict_key_tag296.1, %list_tag272
  %value_eq298.1 = fcmp oeq double %dict_key_value291.1, %list_value271
  %runtime_eq299.1 = and i1 %value_eq298.1, %value_tag_eq297.1
  %dict_find_should_store300.1 = and i1 %dict_find_not_found_yet286.1, %runtime_eq299.1
  %dict_find_next_result301.1 = select i1 %dict_find_should_store300.1, i32 %dict_find_next303, i32 %dict_find_next_result301
  %dict_find_next303.1 = add nuw i32 %dict_find_next30361146118, 2
  %niter11.next.1 = add i32 %niter11, 2
  %niter11.ncmp.1.not = icmp eq i32 %niter11.next.1, %unroll_iter10
  br i1 %niter11.ncmp.1.not, label %dict_find_after281.loopexit.unr-lcssa, label %dict_find_body280

dict_find_after281.loopexit.unr-lcssa:            ; preds = %dict_find_body280, %dict_find_body280.lr.ph
  %dict_find_next_result301.lcssa.ph = phi i32 [ undef, %dict_find_body280.lr.ph ], [ %dict_find_next_result301.1, %dict_find_body280 ]
  %dict_find_next30361146118.unr = phi i32 [ 0, %dict_find_body280.lr.ph ], [ %dict_find_next303.1, %dict_find_body280 ]
  %dict_find_next_result30161156117.unr = phi i32 [ -1, %dict_find_body280.lr.ph ], [ %dict_find_next_result301.1, %dict_find_body280 ]
  %lcmp.mod8.not = icmp eq i32 %xtraiter7, 0
  br i1 %lcmp.mod8.not, label %dict_find_after281, label %dict_find_body280.epil

dict_find_body280.epil:                           ; preds = %dict_find_after281.loopexit.unr-lcssa
  %dict_find_not_found_yet286.epil = icmp eq i32 %dict_find_next_result30161156117.unr, -1
  %18 = sext i32 %dict_find_next30361146118.unr to i64
  %dict_key_value_ptr290.epil = getelementptr inbounds double, ptr %dict_key_values_base289, i64 %18
  %dict_key_value291.epil = load double, ptr %dict_key_value_ptr290.epil, align 8
  %dict_key_tag_ptr295.epil = getelementptr inbounds i32, ptr %dict_key_tags_base294, i64 %18
  %dict_key_tag296.epil = load i32, ptr %dict_key_tag_ptr295.epil, align 4
  %value_tag_eq297.epil = icmp eq i32 %dict_key_tag296.epil, %list_tag272
  %value_eq298.epil = fcmp oeq double %dict_key_value291.epil, %list_value271
  %runtime_eq299.epil = and i1 %value_eq298.epil, %value_tag_eq297.epil
  %dict_find_should_store300.epil = and i1 %dict_find_not_found_yet286.epil, %runtime_eq299.epil
  %dict_find_next_result301.epil = select i1 %dict_find_should_store300.epil, i32 %dict_find_next30361146118.unr, i32 %dict_find_next_result30161156117.unr
  br label %dict_find_after281

dict_find_after281:                               ; preds = %dict_find_body280.epil, %dict_find_after281.loopexit.unr-lcssa, %dict_grow_after223
  %dict_find_next_result3016115.lcssa = phi i32 [ -1, %dict_grow_after223 ], [ %dict_find_next_result301.lcssa.ph, %dict_find_after281.loopexit.unr-lcssa ], [ %dict_find_next_result301.epil, %dict_find_body280.epil ]
  %dict_not_found305 = icmp eq i32 %dict_find_next_result3016115.lcssa, -1
  %dict_capacity_ptr_base306 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr307 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base306, i64 %4
  %dict_capacity308 = load i32, ptr %dict_capacity_ptr307, align 4
  %dict_needs_growth309.not = icmp ult i32 %dict_len276, %dict_capacity308
  br i1 %dict_needs_growth309.not, label %dict_grow_after311, label %dict_grow310

dict_grow310:                                     ; preds = %dict_find_after281
  %dict_capacity_doubled312 = shl i32 %dict_capacity308, 1
  %dict_value_bytes313 = shl i32 %dict_capacity308, 4
  %dict_tag_bytes314 = shl i32 %dict_capacity308, 3
  %dict_key_values_slot_base315 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot316 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base315, i64 %4
  %dict_key_tags_slot_base317 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot318 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base317, i64 %4
  %dict_values_slot_base319 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot320 = getelementptr inbounds ptr, ptr %dict_values_slot_base319, i64 %4
  %dict_value_tags_slot_base321 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot322 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base321, i64 %4
  %dict_key_values323 = load ptr, ptr %dict_key_values_slot316, align 8
  %dict_key_values324 = tail call ptr @realloc(ptr %dict_key_values323, i32 %dict_value_bytes313)
  store ptr %dict_key_values324, ptr %dict_key_values_slot316, align 8
  %dict_key_tags325 = load ptr, ptr %dict_key_tags_slot318, align 8
  %dict_key_tags326 = tail call ptr @realloc(ptr %dict_key_tags325, i32 %dict_tag_bytes314)
  store ptr %dict_key_tags326, ptr %dict_key_tags_slot318, align 8
  %dict_values327 = load ptr, ptr %dict_values_slot320, align 8
  %dict_values328 = tail call ptr @realloc(ptr %dict_values327, i32 %dict_value_bytes313)
  store ptr %dict_values328, ptr %dict_values_slot320, align 8
  %dict_value_tags329 = load ptr, ptr %dict_value_tags_slot322, align 8
  %dict_value_tags330 = tail call ptr @realloc(ptr %dict_value_tags329, i32 %dict_tag_bytes314)
  store ptr %dict_value_tags330, ptr %dict_value_tags_slot322, align 8
  store i32 %dict_capacity_doubled312, ptr %dict_capacity_ptr307, align 4
  br label %dict_grow_after311

dict_grow_after311:                               ; preds = %dict_grow310, %dict_find_after281
  %dict_store_index331 = select i1 %dict_not_found305, i32 %dict_len276, i32 %dict_find_next_result3016115.lcssa
  %dict_key_values_slot_base332 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot333 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base332, i64 %4
  %dict_key_values_base334 = load ptr, ptr %dict_key_values_slot333, align 8
  %19 = sext i32 %dict_store_index331 to i64
  %dict_key_value_ptr335 = getelementptr inbounds double, ptr %dict_key_values_base334, i64 %19
  store double %list_value271, ptr %dict_key_value_ptr335, align 8
  %dict_key_tags_slot_base336 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot337 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base336, i64 %4
  %dict_key_tags_base338 = load ptr, ptr %dict_key_tags_slot337, align 8
  %dict_key_tag_ptr339 = getelementptr inbounds i32, ptr %dict_key_tags_base338, i64 %19
  store i32 %list_tag272, ptr %dict_key_tag_ptr339, align 4
  %dict_values_slot_base340 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot341 = getelementptr inbounds ptr, ptr %dict_values_slot_base340, i64 %4
  %dict_values_base342 = load ptr, ptr %dict_values_slot341, align 8
  %dict_value_ptr343 = getelementptr inbounds double, ptr %dict_values_base342, i64 %19
  store double 3.000000e+01, ptr %dict_value_ptr343, align 8
  %dict_value_tags_slot_base344 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot345 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base344, i64 %4
  %dict_value_tags_base346 = load ptr, ptr %dict_value_tags_slot345, align 8
  %dict_value_tag_ptr347 = getelementptr inbounds i32, ptr %dict_value_tags_base346, i64 %19
  store i32 0, ptr %dict_value_tag_ptr347, align 4
  %dict_len_inc348 = zext i1 %dict_not_found305 to i32
  %dict_next_len349 = add i32 %dict_len276, %dict_len_inc348
  store i32 %dict_next_len349, ptr %dict_length_ptr275, align 4
  %list_id380 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id381 = add i32 %list_id380, 1
  store i32 %next_list_id381, ptr @pyib_next_list_id, align 4
  %list_table_capacity382 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth383.not = icmp ult i32 %list_id380, %list_table_capacity382
  br i1 %list_table_needs_growth383.not, label %list_table_grow_after385, label %list_table_grow384

list_table_grow384:                               ; preds = %dict_grow_after311
  %list_table_is_empty386 = icmp eq i32 %list_table_capacity382, 0
  %list_table_doubled387 = shl i32 %list_table_capacity382, 1
  %list_table_new_capacity388 = select i1 %list_table_is_empty386, i32 256, i32 %list_table_doubled387
  %list_table_ptr_bytes389 = shl i32 %list_table_new_capacity388, 3
  %list_table_i32_bytes390 = shl i32 %list_table_new_capacity388, 2
  %list_table_old391 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new392 = tail call ptr @realloc(ptr %list_table_old391, i32 %list_table_ptr_bytes389)
  store ptr %list_table_new392, ptr @pyib_list_value_ptrs, align 8
  %list_table_old393 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new394 = tail call ptr @realloc(ptr %list_table_old393, i32 %list_table_ptr_bytes389)
  store ptr %list_table_new394, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old395 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new396 = tail call ptr @realloc(ptr %list_table_old395, i32 %list_table_i32_bytes390)
  store ptr %list_table_new396, ptr @pyib_list_lengths, align 8
  %list_table_old397 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new398 = tail call ptr @realloc(ptr %list_table_old397, i32 %list_table_i32_bytes390)
  store ptr %list_table_new398, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity388, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after385

list_table_grow_after385:                         ; preds = %list_table_grow384, %dict_grow_after311
  %list_length_ptr_base399 = load ptr, ptr @pyib_list_lengths, align 8
  %20 = sext i32 %list_id380 to i64
  %list_length_ptr400 = getelementptr inbounds i32, ptr %list_length_ptr_base399, i64 %20
  store i32 0, ptr %list_length_ptr400, align 4
  %list_capacity_ptr_base401 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr402 = getelementptr inbounds i32, ptr %list_capacity_ptr_base401, i64 %20
  store i32 8, ptr %list_capacity_ptr402, align 4
  %list_values_alloc403 = tail call ptr @malloc(i32 64)
  %list_tags_alloc404 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base405 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot406 = getelementptr inbounds ptr, ptr %list_value_base_slot_base405, i64 %20
  %list_tag_base_slot_base407 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot408 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base407, i64 %20
  store ptr %list_values_alloc403, ptr %list_value_base_slot406, align 8
  store ptr %list_tags_alloc404, ptr %list_tag_base_slot408, align 8
  %dict_length_ptr_base409 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr410 = getelementptr inbounds i32, ptr %dict_length_ptr_base409, i64 %4
  %dict_len411 = load i32, ptr %dict_length_ptr410, align 4
  %dict_view_keep_going6121.not = icmp eq i32 %dict_len411, 0
  br i1 %dict_view_keep_going6121.not, label %dict_view_after, label %dict_view_body

dict_view_body:                                   ; preds = %list_table_grow_after385, %list_grow_after431
  %storemerge6122 = phi i32 [ %dict_view_next, %list_grow_after431 ], [ 0, %list_table_grow_after385 ]
  %dict_key_values_slot_base413 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot414 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base413, i64 %4
  %dict_key_values_base415 = load ptr, ptr %dict_key_values_slot414, align 8
  %21 = sext i32 %storemerge6122 to i64
  %dict_key_value_ptr416 = getelementptr inbounds double, ptr %dict_key_values_base415, i64 %21
  %dict_iter_key = load double, ptr %dict_key_value_ptr416, align 8
  %dict_key_tags_slot_base417 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot418 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base417, i64 %4
  %dict_key_tags_base419 = load ptr, ptr %dict_key_tags_slot418, align 8
  %dict_key_tag_ptr420 = getelementptr inbounds i32, ptr %dict_key_tags_base419, i64 %21
  %dict_iter_key_tag = load i32, ptr %dict_key_tag_ptr420, align 4
  %list_length_ptr_base422 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr423 = getelementptr inbounds i32, ptr %list_length_ptr_base422, i64 %20
  %list_len424 = load i32, ptr %list_length_ptr423, align 4
  %list_capacity_ptr_base426 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr427 = getelementptr inbounds i32, ptr %list_capacity_ptr_base426, i64 %20
  %list_capacity428 = load i32, ptr %list_capacity_ptr427, align 4
  %list_needs_growth429.not = icmp ult i32 %list_len424, %list_capacity428
  br i1 %list_needs_growth429.not, label %list_grow_after431, label %list_grow430

dict_view_after:                                  ; preds = %list_grow_after431, %list_table_grow_after385
  %list_length_ptr_base466 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr467 = getelementptr inbounds i32, ptr %list_length_ptr_base466, i64 %20
  %list_len468 = load i32, ptr %list_length_ptr467, align 4
  %list_iter_len_f64 = uitofp i32 %list_len468 to double
  %iter_has_next_pos6130.not = icmp eq i32 %list_len468, 0
  br i1 %iter_has_next_pos6130.not, label %b82, label %for54_yield.lr.ph

for54_yield.lr.ph:                                ; preds = %dict_view_after
  %22 = sext i32 %list_id380 to i64
  br label %for54_yield

list_grow430:                                     ; preds = %dict_view_body
  %list_capacity_doubled432 = shl i32 %list_capacity428, 1
  %list_required_capacity433 = add i32 %list_len424, 1
  %list_new_capacity435 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled432, i32 %list_required_capacity433)
  %list_value_bytes436 = shl i32 %list_new_capacity435, 3
  %list_tag_bytes437 = shl i32 %list_new_capacity435, 2
  %list_value_base_slot_base438 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot439 = getelementptr inbounds ptr, ptr %list_value_base_slot_base438, i64 %20
  %list_tag_base_slot_base440 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot441 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base440, i64 %20
  %old_list_values442 = load ptr, ptr %list_value_base_slot439, align 8
  %old_list_tags443 = load ptr, ptr %list_tag_base_slot441, align 8
  %new_list_values444 = tail call ptr @realloc(ptr %old_list_values442, i32 %list_value_bytes436)
  %new_list_tags445 = tail call ptr @realloc(ptr %old_list_tags443, i32 %list_tag_bytes437)
  store ptr %new_list_values444, ptr %list_value_base_slot439, align 8
  store ptr %new_list_tags445, ptr %list_tag_base_slot441, align 8
  store i32 %list_new_capacity435, ptr %list_capacity_ptr427, align 4
  br label %list_grow_after431

list_grow_after431:                               ; preds = %list_grow430, %dict_view_body
  %list_value_base_slot_base447 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot448 = getelementptr inbounds ptr, ptr %list_value_base_slot_base447, i64 %20
  %list_value_base449 = load ptr, ptr %list_value_base_slot448, align 8
  %23 = sext i32 %list_len424 to i64
  %list_value_ptr450 = getelementptr inbounds double, ptr %list_value_base449, i64 %23
  %list_tag_base_slot_base451 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot452 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base451, i64 %20
  %list_tag_base453 = load ptr, ptr %list_tag_base_slot452, align 8
  %list_tag_ptr454 = getelementptr inbounds i32, ptr %list_tag_base453, i64 %23
  store double %dict_iter_key, ptr %list_value_ptr450, align 8
  store i32 %dict_iter_key_tag, ptr %list_tag_ptr454, align 4
  %list_len_inc455 = add i32 %list_len424, 1
  store i32 %list_len_inc455, ptr %list_length_ptr423, align 4
  %dict_view_next = add nuw i32 %storemerge6122, 1
  %dict_view_keep_going = icmp ult i32 %dict_view_next, %dict_len411
  br i1 %dict_view_keep_going, label %dict_view_body, label %dict_view_after

for54_yield:                                      ; preds = %for54_yield.lr.ph, %print_after
  %iter_next61296131 = phi double [ 0.000000e+00, %for54_yield.lr.ph ], [ %iter_next, %print_after ]
  %iter_next = fadd double %iter_next61296131, 1.000000e+00
  %container_iter_index = fptoui double %iter_next61296131 to i32
  %list_value_base_slot_base498 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot499 = getelementptr inbounds ptr, ptr %list_value_base_slot_base498, i64 %22
  %list_value_base500 = load ptr, ptr %list_value_base_slot499, align 8
  %24 = sext i32 %container_iter_index to i64
  %list_value_ptr501 = getelementptr inbounds double, ptr %list_value_base500, i64 %24
  %list_tag_base_slot_base502 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot503 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base502, i64 %22
  %list_tag_base504 = load ptr, ptr %list_tag_base_slot503, align 8
  %list_tag_ptr505 = getelementptr inbounds i32, ptr %list_tag_base504, i64 %24
  %list_value506 = load double, ptr %list_value_ptr501, align 8
  %list_tag507 = load i32, ptr %list_tag_ptr505, align 4
  switch i32 %list_tag507, label %print_number [
    i32 1, label %print_bool
    i32 5, label %print_list
    i32 7, label %print_tuple
    i32 6, label %print_dict
    i32 4, label %print_string
    i32 10, label %print_none
  ]

print_bool:                                       ; preds = %for54_yield
  %bool_true = fcmp ueq double %list_value506, 0.000000e+00
  br i1 %bool_true, label %print_false, label %print_true

print_string:                                     ; preds = %for54_yield
  %string_id = fptoui double %list_value506 to i32
  %string_ptrs_base = load ptr, ptr @pyib_string_ptrs, align 8
  %25 = sext i32 %string_id to i64
  %string_ptr_slot = getelementptr inbounds ptr, ptr %string_ptrs_base, i64 %25
  %string_ptr = load ptr, ptr %string_ptr_slot, align 8
  %puts6082 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr)
  br label %print_after

print_list:                                       ; preds = %for54_yield
  %putchar6090 = tail call i32 @putchar(i32 91)
  %list_len_id530 = fptoui double %list_value506 to i32
  %list_length_ptr_base531 = load ptr, ptr @pyib_list_lengths, align 8
  %26 = sext i32 %list_len_id530 to i64
  %list_length_ptr532 = getelementptr inbounds i32, ptr %list_length_ptr_base531, i64 %26
  %list_len533 = load i32, ptr %list_length_ptr532, align 4
  %print_list_keep_going6127.not = icmp eq i32 %list_len533, 0
  br i1 %print_list_keep_going6127.not, label %print_list_after, label %print_list_value.peel

print_list_value.peel:                            ; preds = %print_list
  %list_value_base_slot_base536.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot537.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base536.peel, i64 %26
  %list_value_base538.peel = load ptr, ptr %list_value_base_slot537.peel, align 8
  %list_value544.peel = load double, ptr %list_value_base538.peel, align 8
  %print_inline_number_call.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value544.peel)
  %print_list_keep_going.peel.not = icmp eq i32 %list_len533, 1
  br i1 %print_list_keep_going.peel.not, label %print_list_after, label %print_list_body

print_tuple:                                      ; preds = %for54_yield
  %putchar6086 = tail call i32 @putchar(i32 40)
  %list_len_id547 = fptoui double %list_value506 to i32
  %list_length_ptr_base548 = load ptr, ptr @pyib_list_lengths, align 8
  %27 = sext i32 %list_len_id547 to i64
  %list_length_ptr549 = getelementptr inbounds i32, ptr %list_length_ptr_base548, i64 %27
  %list_len550 = load i32, ptr %list_length_ptr549, align 4
  %cond = icmp eq i32 %list_len550, 0
  br i1 %cond, label %print_tuple_close, label %print_list_value560.peel

print_list_value560.peel:                         ; preds = %print_tuple
  %list_value_base_slot_base563.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot564.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base563.peel, i64 %27
  %list_value_base565.peel = load ptr, ptr %list_value_base_slot564.peel, align 8
  %list_value571.peel = load double, ptr %list_value_base565.peel, align 8
  %print_inline_number_call573.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value571.peel)
  %cond6348 = icmp eq i32 %list_len550, 1
  br i1 %cond6348, label %print_tuple_single_comma, label %print_list_body553

print_dict:                                       ; preds = %for54_yield
  %putchar6083 = tail call i32 @putchar(i32 123)
  %dict_len_id577 = fptoui double %list_value506 to i32
  %dict_length_ptr_base578 = load ptr, ptr @pyib_dict_lengths, align 8
  %28 = sext i32 %dict_len_id577 to i64
  %dict_length_ptr579 = getelementptr inbounds i32, ptr %dict_length_ptr_base578, i64 %28
  %dict_len580 = load i32, ptr %dict_length_ptr579, align 4
  %print_dict_keep_going6123.not = icmp eq i32 %dict_len580, 0
  br i1 %print_dict_keep_going6123.not, label %print_dict_after, label %print_dict_value.peel

print_dict_value.peel:                            ; preds = %print_dict
  %dict_key_values_slot_base582.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot583.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base582.peel, i64 %28
  %dict_key_values_base584.peel = load ptr, ptr %dict_key_values_slot583.peel, align 8
  %print_dict_key.peel = load double, ptr %dict_key_values_base584.peel, align 8
  %dict_values_slot_base590.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot591.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base590.peel, i64 %28
  %dict_values_base592.peel = load ptr, ptr %dict_values_slot591.peel, align 8
  %print_dict_value594.peel = load double, ptr %dict_values_base592.peel, align 8
  %print_inline_number_call599.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key.peel)
  %print_dict_colon.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call600.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value594.peel)
  %print_dict_keep_going.peel.not = icmp eq i32 %dict_len580, 1
  br i1 %print_dict_keep_going.peel.not, label %print_dict_after, label %print_dict_body

print_none:                                       ; preds = %for54_yield
  %puts6081 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after

print_number:                                     ; preds = %for54_yield
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_value506)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_none, %print_dict_after, %print_tuple_close, %print_list_after, %print_string, %print_false, %print_true
  %iter_has_next_pos = fcmp olt double %iter_next, %list_iter_len_f64
  br i1 %iter_has_next_pos, label %for54_yield, label %b82

print_true:                                       ; preds = %print_bool
  %puts6094 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after

print_false:                                      ; preds = %print_bool
  %puts6093 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after

print_list_body:                                  ; preds = %print_list_value.peel, %print_list_body
  %storemerge60916128 = phi i32 [ %print_list_next, %print_list_body ], [ 1, %print_list_value.peel ]
  %print_list_comma_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base536 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot537 = getelementptr inbounds ptr, ptr %list_value_base_slot_base536, i64 %26
  %list_value_base538 = load ptr, ptr %list_value_base_slot537, align 8
  %29 = sext i32 %storemerge60916128 to i64
  %list_value_ptr539 = getelementptr inbounds double, ptr %list_value_base538, i64 %29
  %list_value544 = load double, ptr %list_value_ptr539, align 8
  %print_inline_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value544)
  %print_list_next = add nuw i32 %storemerge60916128, 1
  %print_list_keep_going = icmp ult i32 %print_list_next, %list_len533
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after, !llvm.loop !0

print_list_after:                                 ; preds = %print_list_body, %print_list_value.peel, %print_list
  %puts6092 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after

print_list_body553:                               ; preds = %print_list_value560.peel, %print_list_body553
  %storemerge60876126 = phi i32 [ %print_list_next575, %print_list_body553 ], [ 1, %print_list_value560.peel ]
  %print_list_comma_call561 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base563 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot564 = getelementptr inbounds ptr, ptr %list_value_base_slot_base563, i64 %27
  %list_value_base565 = load ptr, ptr %list_value_base_slot564, align 8
  %30 = sext i32 %storemerge60876126 to i64
  %list_value_ptr566 = getelementptr inbounds double, ptr %list_value_base565, i64 %30
  %list_value571 = load double, ptr %list_value_ptr566, align 8
  %print_inline_number_call573 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value571)
  %print_list_next575 = add nuw i32 %storemerge60876126, 1
  %print_list_keep_going556 = icmp ult i32 %print_list_next575, %list_len550
  br i1 %print_list_keep_going556, label %print_list_body553, label %print_tuple_close, !llvm.loop !2

print_tuple_single_comma:                         ; preds = %print_list_value560.peel
  %putchar6088 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close

print_tuple_close:                                ; preds = %print_list_body553, %print_tuple, %print_tuple_single_comma
  %puts6089 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after

print_dict_body:                                  ; preds = %print_dict_value.peel, %print_dict_body
  %storemerge60846124 = phi i32 [ %print_dict_next, %print_dict_body ], [ 1, %print_dict_value.peel ]
  %print_dict_comma_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base582 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot583 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base582, i64 %28
  %dict_key_values_base584 = load ptr, ptr %dict_key_values_slot583, align 8
  %31 = sext i32 %storemerge60846124 to i64
  %dict_key_value_ptr585 = getelementptr inbounds double, ptr %dict_key_values_base584, i64 %31
  %print_dict_key = load double, ptr %dict_key_value_ptr585, align 8
  %dict_values_slot_base590 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot591 = getelementptr inbounds ptr, ptr %dict_values_slot_base590, i64 %28
  %dict_values_base592 = load ptr, ptr %dict_values_slot591, align 8
  %dict_value_ptr593 = getelementptr inbounds double, ptr %dict_values_base592, i64 %31
  %print_dict_value594 = load double, ptr %dict_value_ptr593, align 8
  %print_inline_number_call599 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key)
  %print_dict_colon = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call600 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value594)
  %print_dict_next = add nuw i32 %storemerge60846124, 1
  %print_dict_keep_going = icmp ult i32 %print_dict_next, %dict_len580
  br i1 %print_dict_keep_going, label %print_dict_body, label %print_dict_after, !llvm.loop !3

print_dict_after:                                 ; preds = %print_dict_body, %print_dict_value.peel, %print_dict
  %puts6085 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after

list_table_grow637:                               ; preds = %b82
  %list_table_is_empty639 = icmp eq i32 %list_table_capacity635, 0
  %list_table_doubled640 = shl i32 %list_table_capacity635, 1
  %list_table_new_capacity641 = select i1 %list_table_is_empty639, i32 256, i32 %list_table_doubled640
  %list_table_ptr_bytes642 = shl i32 %list_table_new_capacity641, 3
  %list_table_i32_bytes643 = shl i32 %list_table_new_capacity641, 2
  %list_table_old644 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new645 = tail call ptr @realloc(ptr %list_table_old644, i32 %list_table_ptr_bytes642)
  store ptr %list_table_new645, ptr @pyib_list_value_ptrs, align 8
  %list_table_old646 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new647 = tail call ptr @realloc(ptr %list_table_old646, i32 %list_table_ptr_bytes642)
  store ptr %list_table_new647, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old648 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new649 = tail call ptr @realloc(ptr %list_table_old648, i32 %list_table_i32_bytes643)
  store ptr %list_table_new649, ptr @pyib_list_lengths, align 8
  %list_table_old650 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new651 = tail call ptr @realloc(ptr %list_table_old650, i32 %list_table_i32_bytes643)
  store ptr %list_table_new651, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity641, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after638

list_table_grow_after638:                         ; preds = %list_table_grow637, %b82
  %list_length_ptr_base652 = load ptr, ptr @pyib_list_lengths, align 8
  %32 = sext i32 %list_id633 to i64
  %list_length_ptr653 = getelementptr inbounds i32, ptr %list_length_ptr_base652, i64 %32
  store i32 0, ptr %list_length_ptr653, align 4
  %list_capacity_ptr_base654 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr655 = getelementptr inbounds i32, ptr %list_capacity_ptr_base654, i64 %32
  store i32 8, ptr %list_capacity_ptr655, align 4
  %list_values_alloc656 = tail call ptr @malloc(i32 64)
  %list_tags_alloc657 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base658 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot659 = getelementptr inbounds ptr, ptr %list_value_base_slot_base658, i64 %32
  %list_tag_base_slot_base660 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot661 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base660, i64 %32
  store ptr %list_values_alloc656, ptr %list_value_base_slot659, align 8
  store ptr %list_tags_alloc657, ptr %list_tag_base_slot661, align 8
  %dict_length_ptr_base664 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr665 = getelementptr inbounds i32, ptr %dict_length_ptr_base664, i64 %4
  %dict_len666 = load i32, ptr %dict_length_ptr665, align 4
  %dict_view_keep_going6736133.not = icmp eq i32 %dict_len666, 0
  br i1 %dict_view_keep_going6736133.not, label %dict_view_after671, label %dict_view_body670

dict_view_body670:                                ; preds = %list_table_grow_after638, %list_grow_after693
  %storemerge59276134 = phi i32 [ %dict_view_next719, %list_grow_after693 ], [ 0, %list_table_grow_after638 ]
  %dict_values_slot_base675 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot676 = getelementptr inbounds ptr, ptr %dict_values_slot_base675, i64 %4
  %dict_values_base677 = load ptr, ptr %dict_values_slot676, align 8
  %33 = sext i32 %storemerge59276134 to i64
  %dict_value_ptr678 = getelementptr inbounds double, ptr %dict_values_base677, i64 %33
  %dict_iter_value = load double, ptr %dict_value_ptr678, align 8
  %dict_value_tags_slot_base679 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot680 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base679, i64 %4
  %dict_value_tags_base681 = load ptr, ptr %dict_value_tags_slot680, align 8
  %dict_value_tag_ptr682 = getelementptr inbounds i32, ptr %dict_value_tags_base681, i64 %33
  %dict_iter_value_tag = load i32, ptr %dict_value_tag_ptr682, align 4
  %list_length_ptr_base684 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr685 = getelementptr inbounds i32, ptr %list_length_ptr_base684, i64 %32
  %list_len686 = load i32, ptr %list_length_ptr685, align 4
  %list_capacity_ptr_base688 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr689 = getelementptr inbounds i32, ptr %list_capacity_ptr_base688, i64 %32
  %list_capacity690 = load i32, ptr %list_capacity_ptr689, align 4
  %list_needs_growth691.not = icmp ult i32 %list_len686, %list_capacity690
  br i1 %list_needs_growth691.not, label %list_grow_after693, label %list_grow692

dict_view_after671:                               ; preds = %list_grow_after693, %list_table_grow_after638
  %list_length_ptr_base731 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr732 = getelementptr inbounds i32, ptr %list_length_ptr_base731, i64 %32
  %list_len733 = load i32, ptr %list_length_ptr732, align 4
  %list_iter_len_f64734 = uitofp i32 %list_len733 to double
  %iter_has_next_pos7606142.not = icmp eq i32 %list_len733, 0
  br i1 %iter_has_next_pos7606142.not, label %b150, label %for122_yield.lr.ph

for122_yield.lr.ph:                               ; preds = %dict_view_after671
  %34 = sext i32 %list_id633 to i64
  br label %for122_yield

list_grow692:                                     ; preds = %dict_view_body670
  %list_capacity_doubled694 = shl i32 %list_capacity690, 1
  %list_required_capacity695 = add i32 %list_len686, 1
  %list_new_capacity697 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled694, i32 %list_required_capacity695)
  %list_value_bytes698 = shl i32 %list_new_capacity697, 3
  %list_tag_bytes699 = shl i32 %list_new_capacity697, 2
  %list_value_base_slot_base700 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot701 = getelementptr inbounds ptr, ptr %list_value_base_slot_base700, i64 %32
  %list_tag_base_slot_base702 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot703 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base702, i64 %32
  %old_list_values704 = load ptr, ptr %list_value_base_slot701, align 8
  %old_list_tags705 = load ptr, ptr %list_tag_base_slot703, align 8
  %new_list_values706 = tail call ptr @realloc(ptr %old_list_values704, i32 %list_value_bytes698)
  %new_list_tags707 = tail call ptr @realloc(ptr %old_list_tags705, i32 %list_tag_bytes699)
  store ptr %new_list_values706, ptr %list_value_base_slot701, align 8
  store ptr %new_list_tags707, ptr %list_tag_base_slot703, align 8
  store i32 %list_new_capacity697, ptr %list_capacity_ptr689, align 4
  br label %list_grow_after693

list_grow_after693:                               ; preds = %list_grow692, %dict_view_body670
  %list_value_base_slot_base709 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot710 = getelementptr inbounds ptr, ptr %list_value_base_slot_base709, i64 %32
  %list_value_base711 = load ptr, ptr %list_value_base_slot710, align 8
  %35 = sext i32 %list_len686 to i64
  %list_value_ptr712 = getelementptr inbounds double, ptr %list_value_base711, i64 %35
  %list_tag_base_slot_base713 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot714 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base713, i64 %32
  %list_tag_base715 = load ptr, ptr %list_tag_base_slot714, align 8
  %list_tag_ptr716 = getelementptr inbounds i32, ptr %list_tag_base715, i64 %35
  store double %dict_iter_value, ptr %list_value_ptr712, align 8
  store i32 %dict_iter_value_tag, ptr %list_tag_ptr716, align 4
  %list_len_inc717 = add i32 %list_len686, 1
  store i32 %list_len_inc717, ptr %list_length_ptr685, align 4
  %dict_view_next719 = add nuw i32 %storemerge59276134, 1
  %dict_view_keep_going673 = icmp ult i32 %dict_view_next719, %dict_len666
  br i1 %dict_view_keep_going673, label %dict_view_body670, label %dict_view_after671

for122_yield:                                     ; preds = %for122_yield.lr.ph, %print_after831
  %iter_next76361416143 = phi double [ 0.000000e+00, %for122_yield.lr.ph ], [ %iter_next763, %print_after831 ]
  %iter_next763 = fadd double %iter_next76361416143, 1.000000e+00
  %container_iter_index774 = fptoui double %iter_next76361416143 to i32
  %list_value_base_slot_base790 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot791 = getelementptr inbounds ptr, ptr %list_value_base_slot_base790, i64 %34
  %list_value_base792 = load ptr, ptr %list_value_base_slot791, align 8
  %36 = sext i32 %container_iter_index774 to i64
  %list_value_ptr793 = getelementptr inbounds double, ptr %list_value_base792, i64 %36
  %list_tag_base_slot_base794 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot795 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base794, i64 %34
  %list_tag_base796 = load ptr, ptr %list_tag_base_slot795, align 8
  %list_tag_ptr797 = getelementptr inbounds i32, ptr %list_tag_base796, i64 %36
  %list_value798 = load double, ptr %list_value_ptr793, align 8
  %list_tag799 = load i32, ptr %list_tag_ptr797, align 4
  switch i32 %list_tag799, label %print_number830 [
    i32 1, label %print_bool824
    i32 5, label %print_list826
    i32 7, label %print_tuple827
    i32 6, label %print_dict828
    i32 4, label %print_string825
    i32 10, label %print_none829
  ]

print_bool824:                                    ; preds = %for122_yield
  %bool_true843 = fcmp ueq double %list_value798, 0.000000e+00
  br i1 %bool_true843, label %print_false845, label %print_true844

print_string825:                                  ; preds = %for122_yield
  %string_id848 = fptoui double %list_value798 to i32
  %string_ptrs_base849 = load ptr, ptr @pyib_string_ptrs, align 8
  %37 = sext i32 %string_id848 to i64
  %string_ptr_slot850 = getelementptr inbounds ptr, ptr %string_ptrs_base849, i64 %37
  %string_ptr851 = load ptr, ptr %string_ptr_slot850, align 8
  %puts6068 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr851)
  br label %print_after831

print_list826:                                    ; preds = %for122_yield
  %putchar6076 = tail call i32 @putchar(i32 91)
  %list_len_id854 = fptoui double %list_value798 to i32
  %list_length_ptr_base855 = load ptr, ptr @pyib_list_lengths, align 8
  %38 = sext i32 %list_len_id854 to i64
  %list_length_ptr856 = getelementptr inbounds i32, ptr %list_length_ptr_base855, i64 %38
  %list_len857 = load i32, ptr %list_length_ptr856, align 4
  %print_list_keep_going8636139.not = icmp eq i32 %list_len857, 0
  br i1 %print_list_keep_going8636139.not, label %print_list_after861, label %print_list_value867.peel

print_list_value867.peel:                         ; preds = %print_list826
  %list_value_base_slot_base870.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot871.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base870.peel, i64 %38
  %list_value_base872.peel = load ptr, ptr %list_value_base_slot871.peel, align 8
  %list_value878.peel = load double, ptr %list_value_base872.peel, align 8
  %print_inline_number_call880.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value878.peel)
  %print_list_keep_going863.peel.not = icmp eq i32 %list_len857, 1
  br i1 %print_list_keep_going863.peel.not, label %print_list_after861, label %print_list_body860

print_tuple827:                                   ; preds = %for122_yield
  %putchar6072 = tail call i32 @putchar(i32 40)
  %list_len_id885 = fptoui double %list_value798 to i32
  %list_length_ptr_base886 = load ptr, ptr @pyib_list_lengths, align 8
  %39 = sext i32 %list_len_id885 to i64
  %list_length_ptr887 = getelementptr inbounds i32, ptr %list_length_ptr_base886, i64 %39
  %list_len888 = load i32, ptr %list_length_ptr887, align 4
  %cond6349 = icmp eq i32 %list_len888, 0
  br i1 %cond6349, label %print_tuple_close915, label %print_list_value898.peel

print_list_value898.peel:                         ; preds = %print_tuple827
  %list_value_base_slot_base901.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot902.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base901.peel, i64 %39
  %list_value_base903.peel = load ptr, ptr %list_value_base_slot902.peel, align 8
  %list_value909.peel = load double, ptr %list_value_base903.peel, align 8
  %print_inline_number_call911.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value909.peel)
  %cond6350 = icmp eq i32 %list_len888, 1
  br i1 %cond6350, label %print_tuple_single_comma914, label %print_list_body891

print_dict828:                                    ; preds = %for122_yield
  %putchar6069 = tail call i32 @putchar(i32 123)
  %dict_len_id920 = fptoui double %list_value798 to i32
  %dict_length_ptr_base921 = load ptr, ptr @pyib_dict_lengths, align 8
  %40 = sext i32 %dict_len_id920 to i64
  %dict_length_ptr922 = getelementptr inbounds i32, ptr %dict_length_ptr_base921, i64 %40
  %dict_len923 = load i32, ptr %dict_length_ptr922, align 4
  %print_dict_keep_going9306135.not = icmp eq i32 %dict_len923, 0
  br i1 %print_dict_keep_going9306135.not, label %print_dict_after928, label %print_dict_value934.peel

print_dict_value934.peel:                         ; preds = %print_dict828
  %dict_key_values_slot_base936.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot937.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base936.peel, i64 %40
  %dict_key_values_base938.peel = load ptr, ptr %dict_key_values_slot937.peel, align 8
  %print_dict_key940.peel = load double, ptr %dict_key_values_base938.peel, align 8
  %dict_values_slot_base946.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot947.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base946.peel, i64 %40
  %dict_values_base948.peel = load ptr, ptr %dict_values_slot947.peel, align 8
  %print_dict_value950.peel = load double, ptr %dict_values_base948.peel, align 8
  %print_inline_number_call956.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key940.peel)
  %print_dict_colon957.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call958.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value950.peel)
  %print_dict_keep_going930.peel.not = icmp eq i32 %dict_len923, 1
  br i1 %print_dict_keep_going930.peel.not, label %print_dict_after928, label %print_dict_body927

print_none829:                                    ; preds = %for122_yield
  %puts6067 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after831

print_number830:                                  ; preds = %for122_yield
  %print_number_call963 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_value798)
  br label %print_after831

print_after831:                                   ; preds = %print_number830, %print_none829, %print_dict_after928, %print_tuple_close915, %print_list_after861, %print_string825, %print_false845, %print_true844
  %iter_has_next_pos760 = fcmp olt double %iter_next763, %list_iter_len_f64734
  br i1 %iter_has_next_pos760, label %for122_yield, label %b150

print_true844:                                    ; preds = %print_bool824
  %puts6080 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after831

print_false845:                                   ; preds = %print_bool824
  %puts6079 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after831

print_list_body860:                               ; preds = %print_list_value867.peel, %print_list_body860
  %storemerge60776140 = phi i32 [ %print_list_next882, %print_list_body860 ], [ 1, %print_list_value867.peel ]
  %print_list_comma_call868 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base870 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot871 = getelementptr inbounds ptr, ptr %list_value_base_slot_base870, i64 %38
  %list_value_base872 = load ptr, ptr %list_value_base_slot871, align 8
  %41 = sext i32 %storemerge60776140 to i64
  %list_value_ptr873 = getelementptr inbounds double, ptr %list_value_base872, i64 %41
  %list_value878 = load double, ptr %list_value_ptr873, align 8
  %print_inline_number_call880 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value878)
  %print_list_next882 = add nuw i32 %storemerge60776140, 1
  %print_list_keep_going863 = icmp ult i32 %print_list_next882, %list_len857
  br i1 %print_list_keep_going863, label %print_list_body860, label %print_list_after861, !llvm.loop !4

print_list_after861:                              ; preds = %print_list_body860, %print_list_value867.peel, %print_list826
  %puts6078 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after831

print_list_body891:                               ; preds = %print_list_value898.peel, %print_list_body891
  %storemerge60736138 = phi i32 [ %print_list_next913, %print_list_body891 ], [ 1, %print_list_value898.peel ]
  %print_list_comma_call899 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base901 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot902 = getelementptr inbounds ptr, ptr %list_value_base_slot_base901, i64 %39
  %list_value_base903 = load ptr, ptr %list_value_base_slot902, align 8
  %42 = sext i32 %storemerge60736138 to i64
  %list_value_ptr904 = getelementptr inbounds double, ptr %list_value_base903, i64 %42
  %list_value909 = load double, ptr %list_value_ptr904, align 8
  %print_inline_number_call911 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value909)
  %print_list_next913 = add nuw i32 %storemerge60736138, 1
  %print_list_keep_going894 = icmp ult i32 %print_list_next913, %list_len888
  br i1 %print_list_keep_going894, label %print_list_body891, label %print_tuple_close915, !llvm.loop !5

print_tuple_single_comma914:                      ; preds = %print_list_value898.peel
  %putchar6074 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close915

print_tuple_close915:                             ; preds = %print_list_body891, %print_tuple827, %print_tuple_single_comma914
  %puts6075 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after831

print_dict_body927:                               ; preds = %print_dict_value934.peel, %print_dict_body927
  %storemerge60706136 = phi i32 [ %print_dict_next960, %print_dict_body927 ], [ 1, %print_dict_value934.peel ]
  %print_dict_comma_call935 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base936 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot937 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base936, i64 %40
  %dict_key_values_base938 = load ptr, ptr %dict_key_values_slot937, align 8
  %43 = sext i32 %storemerge60706136 to i64
  %dict_key_value_ptr939 = getelementptr inbounds double, ptr %dict_key_values_base938, i64 %43
  %print_dict_key940 = load double, ptr %dict_key_value_ptr939, align 8
  %dict_values_slot_base946 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot947 = getelementptr inbounds ptr, ptr %dict_values_slot_base946, i64 %40
  %dict_values_base948 = load ptr, ptr %dict_values_slot947, align 8
  %dict_value_ptr949 = getelementptr inbounds double, ptr %dict_values_base948, i64 %43
  %print_dict_value950 = load double, ptr %dict_value_ptr949, align 8
  %print_inline_number_call956 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key940)
  %print_dict_colon957 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call958 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value950)
  %print_dict_next960 = add nuw i32 %storemerge60706136, 1
  %print_dict_keep_going930 = icmp ult i32 %print_dict_next960, %dict_len923
  br i1 %print_dict_keep_going930, label %print_dict_body927, label %print_dict_after928, !llvm.loop !6

print_dict_after928:                              ; preds = %print_dict_body927, %print_dict_value934.peel, %print_dict828
  %puts6071 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after831

list_table_grow1000:                              ; preds = %b150
  %list_table_is_empty1002 = icmp eq i32 %list_table_capacity998, 0
  %list_table_doubled1003 = shl i32 %list_table_capacity998, 1
  %list_table_new_capacity1004 = select i1 %list_table_is_empty1002, i32 256, i32 %list_table_doubled1003
  %list_table_ptr_bytes1005 = shl i32 %list_table_new_capacity1004, 3
  %list_table_i32_bytes1006 = shl i32 %list_table_new_capacity1004, 2
  %list_table_old1007 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1008 = tail call ptr @realloc(ptr %list_table_old1007, i32 %list_table_ptr_bytes1005)
  store ptr %list_table_new1008, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1009 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1010 = tail call ptr @realloc(ptr %list_table_old1009, i32 %list_table_ptr_bytes1005)
  store ptr %list_table_new1010, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1011 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1012 = tail call ptr @realloc(ptr %list_table_old1011, i32 %list_table_i32_bytes1006)
  store ptr %list_table_new1012, ptr @pyib_list_lengths, align 8
  %list_table_old1013 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1014 = tail call ptr @realloc(ptr %list_table_old1013, i32 %list_table_i32_bytes1006)
  store ptr %list_table_new1014, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1004, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1001

list_table_grow_after1001:                        ; preds = %list_table_grow1000, %b150
  %list_length_ptr_base1015 = load ptr, ptr @pyib_list_lengths, align 8
  %44 = sext i32 %list_id996 to i64
  %list_length_ptr1016 = getelementptr inbounds i32, ptr %list_length_ptr_base1015, i64 %44
  store i32 0, ptr %list_length_ptr1016, align 4
  %list_capacity_ptr_base1017 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1018 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1017, i64 %44
  store i32 8, ptr %list_capacity_ptr1018, align 4
  %list_values_alloc1019 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1020 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1021 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1022 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1021, i64 %44
  %list_tag_base_slot_base1023 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1024 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1023, i64 %44
  store ptr %list_values_alloc1019, ptr %list_value_base_slot1022, align 8
  store ptr %list_tags_alloc1020, ptr %list_tag_base_slot1024, align 8
  %dict_length_ptr_base1027 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1028 = getelementptr inbounds i32, ptr %dict_length_ptr_base1027, i64 %4
  %dict_len1029 = load i32, ptr %dict_length_ptr1028, align 4
  %dict_view_keep_going10366145.not = icmp eq i32 %dict_len1029, 0
  br i1 %dict_view_keep_going10366145.not, label %dict_view_after1034, label %dict_view_body1033

dict_view_body1033:                               ; preds = %list_table_grow_after1001, %list_grow_after1058
  %storemerge59286146 = phi i32 [ %dict_view_next1084, %list_grow_after1058 ], [ 0, %list_table_grow_after1001 ]
  %dict_values_slot_base1038 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1039 = getelementptr inbounds ptr, ptr %dict_values_slot_base1038, i64 %4
  %dict_values_base1040 = load ptr, ptr %dict_values_slot1039, align 8
  %45 = sext i32 %storemerge59286146 to i64
  %dict_value_ptr1041 = getelementptr inbounds double, ptr %dict_values_base1040, i64 %45
  %dict_iter_value1042 = load double, ptr %dict_value_ptr1041, align 8
  %dict_value_tags_slot_base1043 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1044 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1043, i64 %4
  %dict_value_tags_base1045 = load ptr, ptr %dict_value_tags_slot1044, align 8
  %dict_value_tag_ptr1046 = getelementptr inbounds i32, ptr %dict_value_tags_base1045, i64 %45
  %dict_iter_value_tag1047 = load i32, ptr %dict_value_tag_ptr1046, align 4
  %list_length_ptr_base1049 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1050 = getelementptr inbounds i32, ptr %list_length_ptr_base1049, i64 %44
  %list_len1051 = load i32, ptr %list_length_ptr1050, align 4
  %list_capacity_ptr_base1053 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1054 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1053, i64 %44
  %list_capacity1055 = load i32, ptr %list_capacity_ptr1054, align 4
  %list_needs_growth1056.not = icmp ult i32 %list_len1051, %list_capacity1055
  br i1 %list_needs_growth1056.not, label %list_grow_after1058, label %list_grow1057

dict_view_after1034:                              ; preds = %list_grow_after1058, %list_table_grow_after1001
  %list_length_ptr_base1096 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1097 = getelementptr inbounds i32, ptr %list_length_ptr_base1096, i64 %44
  %list_len1098 = load i32, ptr %list_length_ptr1097, align 4
  %list_sum_keep_going6149.not = icmp eq i32 %list_len1098, 0
  br i1 %list_sum_keep_going6149.not, label %list_sum_after, label %list_sum_body.lr.ph

list_sum_body.lr.ph:                              ; preds = %dict_view_after1034
  %list_value_base_slot_base1101 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1102 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1101, i64 %44
  %list_value_base1103 = load ptr, ptr %list_value_base_slot1102, align 8
  %xtraiter12 = and i32 %list_len1098, 3
  %46 = icmp ult i32 %list_len1098, 4
  br i1 %46, label %list_sum_after.loopexit.unr-lcssa, label %list_sum_body.lr.ph.new

list_sum_body.lr.ph.new:                          ; preds = %list_sum_body.lr.ph
  %unroll_iter15 = and i32 %list_len1098, -4
  br label %list_sum_body

list_grow1057:                                    ; preds = %dict_view_body1033
  %list_capacity_doubled1059 = shl i32 %list_capacity1055, 1
  %list_required_capacity1060 = add i32 %list_len1051, 1
  %list_new_capacity1062 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1059, i32 %list_required_capacity1060)
  %list_value_bytes1063 = shl i32 %list_new_capacity1062, 3
  %list_tag_bytes1064 = shl i32 %list_new_capacity1062, 2
  %list_value_base_slot_base1065 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1066 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1065, i64 %44
  %list_tag_base_slot_base1067 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1068 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1067, i64 %44
  %old_list_values1069 = load ptr, ptr %list_value_base_slot1066, align 8
  %old_list_tags1070 = load ptr, ptr %list_tag_base_slot1068, align 8
  %new_list_values1071 = tail call ptr @realloc(ptr %old_list_values1069, i32 %list_value_bytes1063)
  %new_list_tags1072 = tail call ptr @realloc(ptr %old_list_tags1070, i32 %list_tag_bytes1064)
  store ptr %new_list_values1071, ptr %list_value_base_slot1066, align 8
  store ptr %new_list_tags1072, ptr %list_tag_base_slot1068, align 8
  store i32 %list_new_capacity1062, ptr %list_capacity_ptr1054, align 4
  br label %list_grow_after1058

list_grow_after1058:                              ; preds = %list_grow1057, %dict_view_body1033
  %list_value_base_slot_base1074 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1075 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1074, i64 %44
  %list_value_base1076 = load ptr, ptr %list_value_base_slot1075, align 8
  %47 = sext i32 %list_len1051 to i64
  %list_value_ptr1077 = getelementptr inbounds double, ptr %list_value_base1076, i64 %47
  %list_tag_base_slot_base1078 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1079 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1078, i64 %44
  %list_tag_base1080 = load ptr, ptr %list_tag_base_slot1079, align 8
  %list_tag_ptr1081 = getelementptr inbounds i32, ptr %list_tag_base1080, i64 %47
  store double %dict_iter_value1042, ptr %list_value_ptr1077, align 8
  store i32 %dict_iter_value_tag1047, ptr %list_tag_ptr1081, align 4
  %list_len_inc1082 = add i32 %list_len1051, 1
  store i32 %list_len_inc1082, ptr %list_length_ptr1050, align 4
  %dict_view_next1084 = add nuw i32 %storemerge59286146, 1
  %dict_view_keep_going1036 = icmp ult i32 %dict_view_next1084, %dict_len1029
  br i1 %dict_view_keep_going1036, label %dict_view_body1033, label %dict_view_after1034

list_sum_body:                                    ; preds = %list_sum_body, %list_sum_body.lr.ph.new
  %list_sum_next111261476151 = phi i32 [ 0, %list_sum_body.lr.ph.new ], [ %list_sum_next1112.3, %list_sum_body ]
  %list_sum_next61486150 = phi double [ 0.000000e+00, %list_sum_body.lr.ph.new ], [ %list_sum_next.3, %list_sum_body ]
  %niter16 = phi i32 [ 0, %list_sum_body.lr.ph.new ], [ %niter16.next.3, %list_sum_body ]
  %48 = sext i32 %list_sum_next111261476151 to i64
  %list_value_ptr1104 = getelementptr inbounds double, ptr %list_value_base1103, i64 %48
  %list_value1109 = load double, ptr %list_value_ptr1104, align 8
  %list_sum_next = fadd double %list_value1109, %list_sum_next61486150
  %list_sum_next1112 = or disjoint i32 %list_sum_next111261476151, 1
  %49 = sext i32 %list_sum_next1112 to i64
  %list_value_ptr1104.1 = getelementptr inbounds double, ptr %list_value_base1103, i64 %49
  %list_value1109.1 = load double, ptr %list_value_ptr1104.1, align 8
  %list_sum_next.1 = fadd double %list_value1109.1, %list_sum_next
  %list_sum_next1112.1 = or disjoint i32 %list_sum_next111261476151, 2
  %50 = sext i32 %list_sum_next1112.1 to i64
  %list_value_ptr1104.2 = getelementptr inbounds double, ptr %list_value_base1103, i64 %50
  %list_value1109.2 = load double, ptr %list_value_ptr1104.2, align 8
  %list_sum_next.2 = fadd double %list_value1109.2, %list_sum_next.1
  %list_sum_next1112.2 = or disjoint i32 %list_sum_next111261476151, 3
  %51 = sext i32 %list_sum_next1112.2 to i64
  %list_value_ptr1104.3 = getelementptr inbounds double, ptr %list_value_base1103, i64 %51
  %list_value1109.3 = load double, ptr %list_value_ptr1104.3, align 8
  %list_sum_next.3 = fadd double %list_value1109.3, %list_sum_next.2
  %list_sum_next1112.3 = add nuw i32 %list_sum_next111261476151, 4
  %niter16.next.3 = add i32 %niter16, 4
  %niter16.ncmp.3.not = icmp eq i32 %niter16.next.3, %unroll_iter15
  br i1 %niter16.ncmp.3.not, label %list_sum_after.loopexit.unr-lcssa, label %list_sum_body

list_sum_after.loopexit.unr-lcssa:                ; preds = %list_sum_body, %list_sum_body.lr.ph
  %list_sum_next.lcssa.ph = phi double [ undef, %list_sum_body.lr.ph ], [ %list_sum_next.3, %list_sum_body ]
  %list_sum_next111261476151.unr = phi i32 [ 0, %list_sum_body.lr.ph ], [ %list_sum_next1112.3, %list_sum_body ]
  %list_sum_next61486150.unr = phi double [ 0.000000e+00, %list_sum_body.lr.ph ], [ %list_sum_next.3, %list_sum_body ]
  %lcmp.mod13.not = icmp eq i32 %xtraiter12, 0
  br i1 %lcmp.mod13.not, label %list_sum_after, label %list_sum_body.epil

list_sum_body.epil:                               ; preds = %list_sum_after.loopexit.unr-lcssa, %list_sum_body.epil
  %list_sum_next111261476151.epil = phi i32 [ %list_sum_next1112.epil, %list_sum_body.epil ], [ %list_sum_next111261476151.unr, %list_sum_after.loopexit.unr-lcssa ]
  %list_sum_next61486150.epil = phi double [ %list_sum_next.epil, %list_sum_body.epil ], [ %list_sum_next61486150.unr, %list_sum_after.loopexit.unr-lcssa ]
  %epil.iter = phi i32 [ %epil.iter.next, %list_sum_body.epil ], [ 0, %list_sum_after.loopexit.unr-lcssa ]
  %52 = sext i32 %list_sum_next111261476151.epil to i64
  %list_value_ptr1104.epil = getelementptr inbounds double, ptr %list_value_base1103, i64 %52
  %list_value1109.epil = load double, ptr %list_value_ptr1104.epil, align 8
  %list_sum_next.epil = fadd double %list_value1109.epil, %list_sum_next61486150.epil
  %list_sum_next1112.epil = add nuw i32 %list_sum_next111261476151.epil, 1
  %epil.iter.next = add i32 %epil.iter, 1
  %epil.iter.cmp.not = icmp eq i32 %epil.iter.next, %xtraiter12
  br i1 %epil.iter.cmp.not, label %list_sum_after, label %list_sum_body.epil, !llvm.loop !7

list_sum_after:                                   ; preds = %list_sum_after.loopexit.unr-lcssa, %list_sum_body.epil, %dict_view_after1034
  %list_sum_next6148.lcssa = phi double [ 0.000000e+00, %dict_view_after1034 ], [ %list_sum_next.lcssa.ph, %list_sum_after.loopexit.unr-lcssa ], [ %list_sum_next.epil, %list_sum_body.epil ]
  %print_number_call1262 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_sum_next6148.lcssa)
  %list_id1295 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1296 = add i32 %list_id1295, 1
  store i32 %next_list_id1296, ptr @pyib_next_list_id, align 4
  %list_table_capacity1297 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1298.not = icmp ult i32 %list_id1295, %list_table_capacity1297
  br i1 %list_table_needs_growth1298.not, label %list_table_grow_after1300, label %list_table_grow1299

list_table_grow1299:                              ; preds = %list_sum_after
  %list_table_is_empty1301 = icmp eq i32 %list_table_capacity1297, 0
  %list_table_doubled1302 = shl i32 %list_table_capacity1297, 1
  %list_table_new_capacity1303 = select i1 %list_table_is_empty1301, i32 256, i32 %list_table_doubled1302
  %list_table_ptr_bytes1304 = shl i32 %list_table_new_capacity1303, 3
  %list_table_i32_bytes1305 = shl i32 %list_table_new_capacity1303, 2
  %list_table_old1306 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1307 = tail call ptr @realloc(ptr %list_table_old1306, i32 %list_table_ptr_bytes1304)
  store ptr %list_table_new1307, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1308 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1309 = tail call ptr @realloc(ptr %list_table_old1308, i32 %list_table_ptr_bytes1304)
  store ptr %list_table_new1309, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1310 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1311 = tail call ptr @realloc(ptr %list_table_old1310, i32 %list_table_i32_bytes1305)
  store ptr %list_table_new1311, ptr @pyib_list_lengths, align 8
  %list_table_old1312 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1313 = tail call ptr @realloc(ptr %list_table_old1312, i32 %list_table_i32_bytes1305)
  store ptr %list_table_new1313, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1303, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1300

list_table_grow_after1300:                        ; preds = %list_table_grow1299, %list_sum_after
  %list_length_ptr_base1314 = load ptr, ptr @pyib_list_lengths, align 8
  %53 = sext i32 %list_id1295 to i64
  %list_length_ptr1315 = getelementptr inbounds i32, ptr %list_length_ptr_base1314, i64 %53
  store i32 0, ptr %list_length_ptr1315, align 4
  %list_capacity_ptr_base1316 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1317 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1316, i64 %53
  store i32 8, ptr %list_capacity_ptr1317, align 4
  %list_values_alloc1318 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1319 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1320 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1321 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1320, i64 %53
  %list_tag_base_slot_base1322 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1323 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1322, i64 %53
  store ptr %list_values_alloc1318, ptr %list_value_base_slot1321, align 8
  store ptr %list_tags_alloc1319, ptr %list_tag_base_slot1323, align 8
  %dict_length_ptr_base1326 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1327 = getelementptr inbounds i32, ptr %dict_length_ptr_base1326, i64 %4
  %dict_len1328 = load i32, ptr %dict_length_ptr1327, align 4
  %dict_view_keep_going13356154.not = icmp eq i32 %dict_len1328, 0
  br i1 %dict_view_keep_going13356154.not, label %dict_view_after1333, label %dict_view_body1332

dict_view_body1332:                               ; preds = %list_table_grow_after1300, %list_grow_after1357
  %storemerge59296155 = phi i32 [ %dict_view_next1383, %list_grow_after1357 ], [ 0, %list_table_grow_after1300 ]
  %dict_key_values_slot_base1337 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1338 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1337, i64 %4
  %dict_key_values_base1339 = load ptr, ptr %dict_key_values_slot1338, align 8
  %54 = sext i32 %storemerge59296155 to i64
  %dict_key_value_ptr1340 = getelementptr inbounds double, ptr %dict_key_values_base1339, i64 %54
  %dict_iter_key1341 = load double, ptr %dict_key_value_ptr1340, align 8
  %dict_key_tags_slot_base1342 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1343 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1342, i64 %4
  %dict_key_tags_base1344 = load ptr, ptr %dict_key_tags_slot1343, align 8
  %dict_key_tag_ptr1345 = getelementptr inbounds i32, ptr %dict_key_tags_base1344, i64 %54
  %dict_iter_key_tag1346 = load i32, ptr %dict_key_tag_ptr1345, align 4
  %list_length_ptr_base1348 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1349 = getelementptr inbounds i32, ptr %list_length_ptr_base1348, i64 %53
  %list_len1350 = load i32, ptr %list_length_ptr1349, align 4
  %list_capacity_ptr_base1352 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1353 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1352, i64 %53
  %list_capacity1354 = load i32, ptr %list_capacity_ptr1353, align 4
  %list_needs_growth1355.not = icmp ult i32 %list_len1350, %list_capacity1354
  br i1 %list_needs_growth1355.not, label %list_grow_after1357, label %list_grow1356

dict_view_after1333:                              ; preds = %list_grow_after1357, %list_table_grow_after1300
  %list_length_ptr_base1395 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1396 = getelementptr inbounds i32, ptr %list_length_ptr_base1395, i64 %53
  %list_len1397 = load i32, ptr %list_length_ptr1396, align 4
  %len_f64 = uitofp i32 %list_len1397 to double
  %print_number_call1547 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %len_f64)
  %list_id1580 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1581 = add i32 %list_id1580, 1
  store i32 %next_list_id1581, ptr @pyib_next_list_id, align 4
  %list_table_capacity1582 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1583.not = icmp ult i32 %list_id1580, %list_table_capacity1582
  br i1 %list_table_needs_growth1583.not, label %list_table_grow_after1585, label %list_table_grow1584

list_grow1356:                                    ; preds = %dict_view_body1332
  %list_capacity_doubled1358 = shl i32 %list_capacity1354, 1
  %list_required_capacity1359 = add i32 %list_len1350, 1
  %list_new_capacity1361 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1358, i32 %list_required_capacity1359)
  %list_value_bytes1362 = shl i32 %list_new_capacity1361, 3
  %list_tag_bytes1363 = shl i32 %list_new_capacity1361, 2
  %list_value_base_slot_base1364 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1365 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1364, i64 %53
  %list_tag_base_slot_base1366 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1367 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1366, i64 %53
  %old_list_values1368 = load ptr, ptr %list_value_base_slot1365, align 8
  %old_list_tags1369 = load ptr, ptr %list_tag_base_slot1367, align 8
  %new_list_values1370 = tail call ptr @realloc(ptr %old_list_values1368, i32 %list_value_bytes1362)
  %new_list_tags1371 = tail call ptr @realloc(ptr %old_list_tags1369, i32 %list_tag_bytes1363)
  store ptr %new_list_values1370, ptr %list_value_base_slot1365, align 8
  store ptr %new_list_tags1371, ptr %list_tag_base_slot1367, align 8
  store i32 %list_new_capacity1361, ptr %list_capacity_ptr1353, align 4
  br label %list_grow_after1357

list_grow_after1357:                              ; preds = %list_grow1356, %dict_view_body1332
  %list_value_base_slot_base1373 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1374 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1373, i64 %53
  %list_value_base1375 = load ptr, ptr %list_value_base_slot1374, align 8
  %55 = sext i32 %list_len1350 to i64
  %list_value_ptr1376 = getelementptr inbounds double, ptr %list_value_base1375, i64 %55
  %list_tag_base_slot_base1377 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1378 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1377, i64 %53
  %list_tag_base1379 = load ptr, ptr %list_tag_base_slot1378, align 8
  %list_tag_ptr1380 = getelementptr inbounds i32, ptr %list_tag_base1379, i64 %55
  store double %dict_iter_key1341, ptr %list_value_ptr1376, align 8
  store i32 %dict_iter_key_tag1346, ptr %list_tag_ptr1380, align 4
  %list_len_inc1381 = add i32 %list_len1350, 1
  store i32 %list_len_inc1381, ptr %list_length_ptr1349, align 4
  %dict_view_next1383 = add nuw i32 %storemerge59296155, 1
  %dict_view_keep_going1335 = icmp ult i32 %dict_view_next1383, %dict_len1328
  br i1 %dict_view_keep_going1335, label %dict_view_body1332, label %dict_view_after1333

list_table_grow1584:                              ; preds = %dict_view_after1333
  %list_table_is_empty1586 = icmp eq i32 %list_table_capacity1582, 0
  %list_table_doubled1587 = shl i32 %list_table_capacity1582, 1
  %list_table_new_capacity1588 = select i1 %list_table_is_empty1586, i32 256, i32 %list_table_doubled1587
  %list_table_ptr_bytes1589 = shl i32 %list_table_new_capacity1588, 3
  %list_table_i32_bytes1590 = shl i32 %list_table_new_capacity1588, 2
  %list_table_old1591 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1592 = tail call ptr @realloc(ptr %list_table_old1591, i32 %list_table_ptr_bytes1589)
  store ptr %list_table_new1592, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1593 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1594 = tail call ptr @realloc(ptr %list_table_old1593, i32 %list_table_ptr_bytes1589)
  store ptr %list_table_new1594, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1595 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1596 = tail call ptr @realloc(ptr %list_table_old1595, i32 %list_table_i32_bytes1590)
  store ptr %list_table_new1596, ptr @pyib_list_lengths, align 8
  %list_table_old1597 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1598 = tail call ptr @realloc(ptr %list_table_old1597, i32 %list_table_i32_bytes1590)
  store ptr %list_table_new1598, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1588, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1585

list_table_grow_after1585:                        ; preds = %list_table_grow1584, %dict_view_after1333
  %list_length_ptr_base1599 = load ptr, ptr @pyib_list_lengths, align 8
  %56 = sext i32 %list_id1580 to i64
  %list_length_ptr1600 = getelementptr inbounds i32, ptr %list_length_ptr_base1599, i64 %56
  store i32 0, ptr %list_length_ptr1600, align 4
  %list_capacity_ptr_base1601 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1602 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1601, i64 %56
  store i32 8, ptr %list_capacity_ptr1602, align 4
  %list_values_alloc1603 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1604 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1605 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1606 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1605, i64 %56
  %list_tag_base_slot_base1607 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1608 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1607, i64 %56
  store ptr %list_values_alloc1603, ptr %list_value_base_slot1606, align 8
  store ptr %list_tags_alloc1604, ptr %list_tag_base_slot1608, align 8
  %dict_length_ptr_base1611 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1612 = getelementptr inbounds i32, ptr %dict_length_ptr_base1611, i64 %4
  %dict_len1613 = load i32, ptr %dict_length_ptr1612, align 4
  %dict_view_keep_going16206156.not = icmp eq i32 %dict_len1613, 0
  br i1 %dict_view_keep_going16206156.not, label %dict_view_after1618, label %dict_view_body1617

dict_view_body1617:                               ; preds = %list_table_grow_after1585, %list_grow_after1642
  %storemerge59306157 = phi i32 [ %dict_view_next1668, %list_grow_after1642 ], [ 0, %list_table_grow_after1585 ]
  %dict_values_slot_base1622 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1623 = getelementptr inbounds ptr, ptr %dict_values_slot_base1622, i64 %4
  %dict_values_base1624 = load ptr, ptr %dict_values_slot1623, align 8
  %57 = sext i32 %storemerge59306157 to i64
  %dict_value_ptr1625 = getelementptr inbounds double, ptr %dict_values_base1624, i64 %57
  %dict_iter_value1626 = load double, ptr %dict_value_ptr1625, align 8
  %dict_value_tags_slot_base1627 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1628 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1627, i64 %4
  %dict_value_tags_base1629 = load ptr, ptr %dict_value_tags_slot1628, align 8
  %dict_value_tag_ptr1630 = getelementptr inbounds i32, ptr %dict_value_tags_base1629, i64 %57
  %dict_iter_value_tag1631 = load i32, ptr %dict_value_tag_ptr1630, align 4
  %list_length_ptr_base1633 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1634 = getelementptr inbounds i32, ptr %list_length_ptr_base1633, i64 %56
  %list_len1635 = load i32, ptr %list_length_ptr1634, align 4
  %list_capacity_ptr_base1637 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1638 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1637, i64 %56
  %list_capacity1639 = load i32, ptr %list_capacity_ptr1638, align 4
  %list_needs_growth1640.not = icmp ult i32 %list_len1635, %list_capacity1639
  br i1 %list_needs_growth1640.not, label %list_grow_after1642, label %list_grow1641

dict_view_after1618:                              ; preds = %list_grow_after1642, %list_table_grow_after1585
  %list_length_ptr_base1680 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1681 = getelementptr inbounds i32, ptr %list_length_ptr_base1680, i64 %56
  %list_len1682 = load i32, ptr %list_length_ptr1681, align 4
  %len_f641683 = uitofp i32 %list_len1682 to double
  %print_number_call1833 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %len_f641683)
  %list_id1866 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1867 = add i32 %list_id1866, 1
  store i32 %next_list_id1867, ptr @pyib_next_list_id, align 4
  %list_table_capacity1868 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1869.not = icmp ult i32 %list_id1866, %list_table_capacity1868
  br i1 %list_table_needs_growth1869.not, label %list_table_grow_after1871, label %list_table_grow1870

list_grow1641:                                    ; preds = %dict_view_body1617
  %list_capacity_doubled1643 = shl i32 %list_capacity1639, 1
  %list_required_capacity1644 = add i32 %list_len1635, 1
  %list_new_capacity1646 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1643, i32 %list_required_capacity1644)
  %list_value_bytes1647 = shl i32 %list_new_capacity1646, 3
  %list_tag_bytes1648 = shl i32 %list_new_capacity1646, 2
  %list_value_base_slot_base1649 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1650 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1649, i64 %56
  %list_tag_base_slot_base1651 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1652 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1651, i64 %56
  %old_list_values1653 = load ptr, ptr %list_value_base_slot1650, align 8
  %old_list_tags1654 = load ptr, ptr %list_tag_base_slot1652, align 8
  %new_list_values1655 = tail call ptr @realloc(ptr %old_list_values1653, i32 %list_value_bytes1647)
  %new_list_tags1656 = tail call ptr @realloc(ptr %old_list_tags1654, i32 %list_tag_bytes1648)
  store ptr %new_list_values1655, ptr %list_value_base_slot1650, align 8
  store ptr %new_list_tags1656, ptr %list_tag_base_slot1652, align 8
  store i32 %list_new_capacity1646, ptr %list_capacity_ptr1638, align 4
  br label %list_grow_after1642

list_grow_after1642:                              ; preds = %list_grow1641, %dict_view_body1617
  %list_value_base_slot_base1658 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1659 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1658, i64 %56
  %list_value_base1660 = load ptr, ptr %list_value_base_slot1659, align 8
  %58 = sext i32 %list_len1635 to i64
  %list_value_ptr1661 = getelementptr inbounds double, ptr %list_value_base1660, i64 %58
  %list_tag_base_slot_base1662 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1663 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1662, i64 %56
  %list_tag_base1664 = load ptr, ptr %list_tag_base_slot1663, align 8
  %list_tag_ptr1665 = getelementptr inbounds i32, ptr %list_tag_base1664, i64 %58
  store double %dict_iter_value1626, ptr %list_value_ptr1661, align 8
  store i32 %dict_iter_value_tag1631, ptr %list_tag_ptr1665, align 4
  %list_len_inc1666 = add i32 %list_len1635, 1
  store i32 %list_len_inc1666, ptr %list_length_ptr1634, align 4
  %dict_view_next1668 = add nuw i32 %storemerge59306157, 1
  %dict_view_keep_going1620 = icmp ult i32 %dict_view_next1668, %dict_len1613
  br i1 %dict_view_keep_going1620, label %dict_view_body1617, label %dict_view_after1618

list_table_grow1870:                              ; preds = %dict_view_after1618
  %list_table_is_empty1872 = icmp eq i32 %list_table_capacity1868, 0
  %list_table_doubled1873 = shl i32 %list_table_capacity1868, 1
  %list_table_new_capacity1874 = select i1 %list_table_is_empty1872, i32 256, i32 %list_table_doubled1873
  %list_table_ptr_bytes1875 = shl i32 %list_table_new_capacity1874, 3
  %list_table_i32_bytes1876 = shl i32 %list_table_new_capacity1874, 2
  %list_table_old1877 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1878 = tail call ptr @realloc(ptr %list_table_old1877, i32 %list_table_ptr_bytes1875)
  store ptr %list_table_new1878, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1879 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1880 = tail call ptr @realloc(ptr %list_table_old1879, i32 %list_table_ptr_bytes1875)
  store ptr %list_table_new1880, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1881 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1882 = tail call ptr @realloc(ptr %list_table_old1881, i32 %list_table_i32_bytes1876)
  store ptr %list_table_new1882, ptr @pyib_list_lengths, align 8
  %list_table_old1883 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1884 = tail call ptr @realloc(ptr %list_table_old1883, i32 %list_table_i32_bytes1876)
  store ptr %list_table_new1884, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1874, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1871

list_table_grow_after1871:                        ; preds = %list_table_grow1870, %dict_view_after1618
  %list_length_ptr_base1885 = load ptr, ptr @pyib_list_lengths, align 8
  %59 = sext i32 %list_id1866 to i64
  %list_length_ptr1886 = getelementptr inbounds i32, ptr %list_length_ptr_base1885, i64 %59
  store i32 0, ptr %list_length_ptr1886, align 4
  %list_capacity_ptr_base1887 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1888 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1887, i64 %59
  store i32 8, ptr %list_capacity_ptr1888, align 4
  %list_values_alloc1889 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1890 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1891 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1892 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1891, i64 %59
  %list_tag_base_slot_base1893 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1894 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1893, i64 %59
  store ptr %list_values_alloc1889, ptr %list_value_base_slot1892, align 8
  store ptr %list_tags_alloc1890, ptr %list_tag_base_slot1894, align 8
  %dict_length_ptr_base1896 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr1897 = getelementptr inbounds i32, ptr %dict_length_ptr_base1896, i64 %4
  %dict_len1898 = load i32, ptr %dict_length_ptr1897, align 4
  %dict_items_keep_going6158.not = icmp eq i32 %dict_len1898, 0
  br i1 %dict_items_keep_going6158.not, label %dict_items_after, label %dict_items_body

dict_items_body:                                  ; preds = %list_table_grow_after1871, %list_grow_after2029
  %storemerge59316159 = phi i32 [ %dict_items_next, %list_grow_after2029 ], [ 0, %list_table_grow_after1871 ]
  %dict_key_values_slot_base1900 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1901 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1900, i64 %4
  %dict_key_values_base1902 = load ptr, ptr %dict_key_values_slot1901, align 8
  %60 = sext i32 %storemerge59316159 to i64
  %dict_key_value_ptr1903 = getelementptr inbounds double, ptr %dict_key_values_base1902, i64 %60
  %dict_iter_key1904 = load double, ptr %dict_key_value_ptr1903, align 8
  %dict_key_tags_slot_base1905 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1906 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1905, i64 %4
  %dict_key_tags_base1907 = load ptr, ptr %dict_key_tags_slot1906, align 8
  %dict_key_tag_ptr1908 = getelementptr inbounds i32, ptr %dict_key_tags_base1907, i64 %60
  %dict_iter_key_tag1909 = load i32, ptr %dict_key_tag_ptr1908, align 4
  %dict_values_slot_base1910 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1911 = getelementptr inbounds ptr, ptr %dict_values_slot_base1910, i64 %4
  %dict_values_base1912 = load ptr, ptr %dict_values_slot1911, align 8
  %dict_value_ptr1913 = getelementptr inbounds double, ptr %dict_values_base1912, i64 %60
  %dict_iter_value1914 = load double, ptr %dict_value_ptr1913, align 8
  %dict_value_tags_slot_base1915 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot1916 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base1915, i64 %4
  %dict_value_tags_base1917 = load ptr, ptr %dict_value_tags_slot1916, align 8
  %dict_value_tag_ptr1918 = getelementptr inbounds i32, ptr %dict_value_tags_base1917, i64 %60
  %dict_iter_value_tag1919 = load i32, ptr %dict_value_tag_ptr1918, align 4
  %list_id1920 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1921 = add i32 %list_id1920, 1
  store i32 %next_list_id1921, ptr @pyib_next_list_id, align 4
  %list_table_capacity1922 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1923.not = icmp ult i32 %list_id1920, %list_table_capacity1922
  br i1 %list_table_needs_growth1923.not, label %list_table_grow_after1925, label %list_table_grow1924

dict_items_after:                                 ; preds = %list_grow_after2029, %list_table_grow_after1871
  %list_length_ptr_base2065 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2066 = getelementptr inbounds i32, ptr %list_length_ptr_base2065, i64 %59
  %list_len2067 = load i32, ptr %list_length_ptr2066, align 4
  %len_f642068 = uitofp i32 %list_len2067 to double
  %print_number_call2218 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %len_f642068)
  %list_id2251 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2252 = add i32 %list_id2251, 1
  store i32 %next_list_id2252, ptr @pyib_next_list_id, align 4
  %list_table_capacity2253 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2254.not = icmp ult i32 %list_id2251, %list_table_capacity2253
  br i1 %list_table_needs_growth2254.not, label %list_table_grow_after2256, label %list_table_grow2255

list_table_grow1924:                              ; preds = %dict_items_body
  %list_table_is_empty1926 = icmp eq i32 %list_table_capacity1922, 0
  %list_table_doubled1927 = shl i32 %list_table_capacity1922, 1
  %list_table_new_capacity1928 = select i1 %list_table_is_empty1926, i32 256, i32 %list_table_doubled1927
  %list_table_ptr_bytes1929 = shl i32 %list_table_new_capacity1928, 3
  %list_table_i32_bytes1930 = shl i32 %list_table_new_capacity1928, 2
  %list_table_old1931 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1932 = tail call ptr @realloc(ptr %list_table_old1931, i32 %list_table_ptr_bytes1929)
  store ptr %list_table_new1932, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1933 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1934 = tail call ptr @realloc(ptr %list_table_old1933, i32 %list_table_ptr_bytes1929)
  store ptr %list_table_new1934, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1935 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1936 = tail call ptr @realloc(ptr %list_table_old1935, i32 %list_table_i32_bytes1930)
  store ptr %list_table_new1936, ptr @pyib_list_lengths, align 8
  %list_table_old1937 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1938 = tail call ptr @realloc(ptr %list_table_old1937, i32 %list_table_i32_bytes1930)
  store ptr %list_table_new1938, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1928, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1925

list_table_grow_after1925:                        ; preds = %list_table_grow1924, %dict_items_body
  %list_length_ptr_base1939 = load ptr, ptr @pyib_list_lengths, align 8
  %61 = sext i32 %list_id1920 to i64
  %list_length_ptr1940 = getelementptr inbounds i32, ptr %list_length_ptr_base1939, i64 %61
  store i32 0, ptr %list_length_ptr1940, align 4
  %list_capacity_ptr_base1941 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1942 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1941, i64 %61
  store i32 8, ptr %list_capacity_ptr1942, align 4
  %list_values_alloc1943 = tail call ptr @malloc(i32 64)
  %list_tags_alloc1944 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1945 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1946 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1945, i64 %61
  %list_tag_base_slot_base1947 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1948 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1947, i64 %61
  store ptr %list_values_alloc1943, ptr %list_value_base_slot1946, align 8
  store ptr %list_tags_alloc1944, ptr %list_tag_base_slot1948, align 8
  %dict_item_tuple_id_f64 = uitofp i32 %list_id1920 to double
  %list_length_ptr_base1950 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1951 = getelementptr inbounds i32, ptr %list_length_ptr_base1950, i64 %61
  %list_len1952 = load i32, ptr %list_length_ptr1951, align 4
  %list_capacity_ptr_base1954 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1955 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1954, i64 %61
  %list_capacity1956 = load i32, ptr %list_capacity_ptr1955, align 4
  %list_needs_growth1957.not = icmp ult i32 %list_len1952, %list_capacity1956
  br i1 %list_needs_growth1957.not, label %list_grow_after1959, label %list_grow1958

list_grow1958:                                    ; preds = %list_table_grow_after1925
  %list_capacity_doubled1960 = shl i32 %list_capacity1956, 1
  %list_required_capacity1961 = add i32 %list_len1952, 1
  %list_new_capacity1963 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1960, i32 %list_required_capacity1961)
  %list_value_bytes1964 = shl i32 %list_new_capacity1963, 3
  %list_tag_bytes1965 = shl i32 %list_new_capacity1963, 2
  %old_list_values1970 = load ptr, ptr %list_value_base_slot1946, align 8
  %new_list_values1972 = tail call ptr @realloc(ptr %old_list_values1970, i32 %list_value_bytes1964)
  %new_list_tags1973 = tail call ptr @realloc(ptr %list_tags_alloc1944, i32 %list_tag_bytes1965)
  store ptr %new_list_values1972, ptr %list_value_base_slot1946, align 8
  store ptr %new_list_tags1973, ptr %list_tag_base_slot1948, align 8
  store i32 %list_new_capacity1963, ptr %list_capacity_ptr1955, align 4
  br label %list_grow_after1959

list_grow_after1959:                              ; preds = %list_grow1958, %list_table_grow_after1925
  %list_value_base_slot_base1975 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1976 = getelementptr inbounds ptr, ptr %list_value_base_slot_base1975, i64 %61
  %list_value_base1977 = load ptr, ptr %list_value_base_slot1976, align 8
  %62 = sext i32 %list_len1952 to i64
  %list_value_ptr1978 = getelementptr inbounds double, ptr %list_value_base1977, i64 %62
  %list_tag_base_slot_base1979 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1980 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1979, i64 %61
  %list_tag_base1981 = load ptr, ptr %list_tag_base_slot1980, align 8
  %list_tag_ptr1982 = getelementptr inbounds i32, ptr %list_tag_base1981, i64 %62
  store double %dict_iter_key1904, ptr %list_value_ptr1978, align 8
  store i32 %dict_iter_key_tag1909, ptr %list_tag_ptr1982, align 4
  %list_len_inc1983 = add i32 %list_len1952, 1
  store i32 %list_len_inc1983, ptr %list_length_ptr1951, align 4
  %list_length_ptr_base1985 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1986 = getelementptr inbounds i32, ptr %list_length_ptr_base1985, i64 %61
  %list_len1987 = load i32, ptr %list_length_ptr1986, align 4
  %list_capacity_ptr_base1989 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1990 = getelementptr inbounds i32, ptr %list_capacity_ptr_base1989, i64 %61
  %list_capacity1991 = load i32, ptr %list_capacity_ptr1990, align 4
  %list_needs_growth1992.not = icmp ult i32 %list_len1987, %list_capacity1991
  br i1 %list_needs_growth1992.not, label %list_grow_after1994, label %list_grow1993

list_grow1993:                                    ; preds = %list_grow_after1959
  %list_capacity_doubled1995 = shl i32 %list_capacity1991, 1
  %list_required_capacity1996 = add i32 %list_len1987, 1
  %list_new_capacity1998 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1995, i32 %list_required_capacity1996)
  %list_value_bytes1999 = shl i32 %list_new_capacity1998, 3
  %list_tag_bytes2000 = shl i32 %list_new_capacity1998, 2
  %old_list_values2005 = load ptr, ptr %list_value_base_slot1976, align 8
  %old_list_tags2006 = load ptr, ptr %list_tag_base_slot1980, align 8
  %new_list_values2007 = tail call ptr @realloc(ptr %old_list_values2005, i32 %list_value_bytes1999)
  %new_list_tags2008 = tail call ptr @realloc(ptr %old_list_tags2006, i32 %list_tag_bytes2000)
  store ptr %new_list_values2007, ptr %list_value_base_slot1976, align 8
  store ptr %new_list_tags2008, ptr %list_tag_base_slot1980, align 8
  store i32 %list_new_capacity1998, ptr %list_capacity_ptr1990, align 4
  br label %list_grow_after1994

list_grow_after1994:                              ; preds = %list_grow1993, %list_grow_after1959
  %list_value_base_slot_base2010 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2011 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2010, i64 %61
  %list_value_base2012 = load ptr, ptr %list_value_base_slot2011, align 8
  %63 = sext i32 %list_len1987 to i64
  %list_value_ptr2013 = getelementptr inbounds double, ptr %list_value_base2012, i64 %63
  %list_tag_base_slot_base2014 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2015 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2014, i64 %61
  %list_tag_base2016 = load ptr, ptr %list_tag_base_slot2015, align 8
  %list_tag_ptr2017 = getelementptr inbounds i32, ptr %list_tag_base2016, i64 %63
  store double %dict_iter_value1914, ptr %list_value_ptr2013, align 8
  store i32 %dict_iter_value_tag1919, ptr %list_tag_ptr2017, align 4
  %list_len_inc2018 = add i32 %list_len1987, 1
  store i32 %list_len_inc2018, ptr %list_length_ptr1986, align 4
  %list_length_ptr_base2020 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2021 = getelementptr inbounds i32, ptr %list_length_ptr_base2020, i64 %59
  %list_len2022 = load i32, ptr %list_length_ptr2021, align 4
  %list_capacity_ptr_base2024 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2025 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2024, i64 %59
  %list_capacity2026 = load i32, ptr %list_capacity_ptr2025, align 4
  %list_needs_growth2027.not = icmp ult i32 %list_len2022, %list_capacity2026
  br i1 %list_needs_growth2027.not, label %list_grow_after2029, label %list_grow2028

list_grow2028:                                    ; preds = %list_grow_after1994
  %list_capacity_doubled2030 = shl i32 %list_capacity2026, 1
  %list_required_capacity2031 = add i32 %list_len2022, 1
  %list_new_capacity2033 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2030, i32 %list_required_capacity2031)
  %list_value_bytes2034 = shl i32 %list_new_capacity2033, 3
  %list_tag_bytes2035 = shl i32 %list_new_capacity2033, 2
  %list_value_base_slot2037 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2010, i64 %59
  %list_tag_base_slot2039 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2014, i64 %59
  %old_list_values2040 = load ptr, ptr %list_value_base_slot2037, align 8
  %old_list_tags2041 = load ptr, ptr %list_tag_base_slot2039, align 8
  %new_list_values2042 = tail call ptr @realloc(ptr %old_list_values2040, i32 %list_value_bytes2034)
  %new_list_tags2043 = tail call ptr @realloc(ptr %old_list_tags2041, i32 %list_tag_bytes2035)
  store ptr %new_list_values2042, ptr %list_value_base_slot2037, align 8
  store ptr %new_list_tags2043, ptr %list_tag_base_slot2039, align 8
  store i32 %list_new_capacity2033, ptr %list_capacity_ptr2025, align 4
  br label %list_grow_after2029

list_grow_after2029:                              ; preds = %list_grow2028, %list_grow_after1994
  %list_value_base_slot_base2045 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2046 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2045, i64 %59
  %list_value_base2047 = load ptr, ptr %list_value_base_slot2046, align 8
  %64 = sext i32 %list_len2022 to i64
  %list_value_ptr2048 = getelementptr inbounds double, ptr %list_value_base2047, i64 %64
  %list_tag_base_slot_base2049 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2050 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2049, i64 %59
  %list_tag_base2051 = load ptr, ptr %list_tag_base_slot2050, align 8
  %list_tag_ptr2052 = getelementptr inbounds i32, ptr %list_tag_base2051, i64 %64
  store double %dict_item_tuple_id_f64, ptr %list_value_ptr2048, align 8
  store i32 7, ptr %list_tag_ptr2052, align 4
  %list_len_inc2053 = add i32 %list_len2022, 1
  store i32 %list_len_inc2053, ptr %list_length_ptr2021, align 4
  %dict_items_next = add nuw i32 %storemerge59316159, 1
  %dict_items_keep_going = icmp ult i32 %dict_items_next, %dict_len1898
  br i1 %dict_items_keep_going, label %dict_items_body, label %dict_items_after

list_table_grow2255:                              ; preds = %dict_items_after
  %list_table_is_empty2257 = icmp eq i32 %list_table_capacity2253, 0
  %list_table_doubled2258 = shl i32 %list_table_capacity2253, 1
  %list_table_new_capacity2259 = select i1 %list_table_is_empty2257, i32 256, i32 %list_table_doubled2258
  %list_table_ptr_bytes2260 = shl i32 %list_table_new_capacity2259, 3
  %list_table_i32_bytes2261 = shl i32 %list_table_new_capacity2259, 2
  %list_table_old2262 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2263 = tail call ptr @realloc(ptr %list_table_old2262, i32 %list_table_ptr_bytes2260)
  store ptr %list_table_new2263, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2264 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2265 = tail call ptr @realloc(ptr %list_table_old2264, i32 %list_table_ptr_bytes2260)
  store ptr %list_table_new2265, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2266 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2267 = tail call ptr @realloc(ptr %list_table_old2266, i32 %list_table_i32_bytes2261)
  store ptr %list_table_new2267, ptr @pyib_list_lengths, align 8
  %list_table_old2268 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2269 = tail call ptr @realloc(ptr %list_table_old2268, i32 %list_table_i32_bytes2261)
  store ptr %list_table_new2269, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2259, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2256

list_table_grow_after2256:                        ; preds = %list_table_grow2255, %dict_items_after
  %list_length_ptr_base2270 = load ptr, ptr @pyib_list_lengths, align 8
  %65 = sext i32 %list_id2251 to i64
  %list_length_ptr2271 = getelementptr inbounds i32, ptr %list_length_ptr_base2270, i64 %65
  store i32 0, ptr %list_length_ptr2271, align 4
  %list_capacity_ptr_base2272 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2273 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2272, i64 %65
  store i32 8, ptr %list_capacity_ptr2273, align 4
  %list_values_alloc2274 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2275 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2276 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2277 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2276, i64 %65
  %list_tag_base_slot_base2278 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2279 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2278, i64 %65
  store ptr %list_values_alloc2274, ptr %list_value_base_slot2277, align 8
  store ptr %list_tags_alloc2275, ptr %list_tag_base_slot2279, align 8
  %dict_length_ptr_base2282 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2283 = getelementptr inbounds i32, ptr %dict_length_ptr_base2282, i64 %4
  %dict_len2284 = load i32, ptr %dict_length_ptr2283, align 4
  %dict_items_keep_going22916160.not = icmp eq i32 %dict_len2284, 0
  br i1 %dict_items_keep_going22916160.not, label %dict_items_after2289, label %dict_items_body2288

dict_items_body2288:                              ; preds = %list_table_grow_after2256, %list_grow_after2423
  %storemerge59326161 = phi i32 [ %dict_items_next2449, %list_grow_after2423 ], [ 0, %list_table_grow_after2256 ]
  %dict_key_values_slot_base2293 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2294 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2293, i64 %4
  %dict_key_values_base2295 = load ptr, ptr %dict_key_values_slot2294, align 8
  %66 = sext i32 %storemerge59326161 to i64
  %dict_key_value_ptr2296 = getelementptr inbounds double, ptr %dict_key_values_base2295, i64 %66
  %dict_iter_key2297 = load double, ptr %dict_key_value_ptr2296, align 8
  %dict_key_tags_slot_base2298 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2299 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2298, i64 %4
  %dict_key_tags_base2300 = load ptr, ptr %dict_key_tags_slot2299, align 8
  %dict_key_tag_ptr2301 = getelementptr inbounds i32, ptr %dict_key_tags_base2300, i64 %66
  %dict_iter_key_tag2302 = load i32, ptr %dict_key_tag_ptr2301, align 4
  %dict_values_slot_base2303 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2304 = getelementptr inbounds ptr, ptr %dict_values_slot_base2303, i64 %4
  %dict_values_base2305 = load ptr, ptr %dict_values_slot2304, align 8
  %dict_value_ptr2306 = getelementptr inbounds double, ptr %dict_values_base2305, i64 %66
  %dict_iter_value2307 = load double, ptr %dict_value_ptr2306, align 8
  %dict_value_tags_slot_base2308 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2309 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2308, i64 %4
  %dict_value_tags_base2310 = load ptr, ptr %dict_value_tags_slot2309, align 8
  %dict_value_tag_ptr2311 = getelementptr inbounds i32, ptr %dict_value_tags_base2310, i64 %66
  %dict_iter_value_tag2312 = load i32, ptr %dict_value_tag_ptr2311, align 4
  %list_id2313 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2314 = add i32 %list_id2313, 1
  store i32 %next_list_id2314, ptr @pyib_next_list_id, align 4
  %list_table_capacity2315 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2316.not = icmp ult i32 %list_id2313, %list_table_capacity2315
  br i1 %list_table_needs_growth2316.not, label %list_table_grow_after2318, label %list_table_grow2317

dict_items_after2289:                             ; preds = %list_grow_after2423, %list_table_grow_after2256
  %list_length_ptr_base2461 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2462 = getelementptr inbounds i32, ptr %list_length_ptr_base2461, i64 %65
  %list_len2463 = load i32, ptr %list_length_ptr2462, align 4
  %list_iter_len_f642464 = uitofp i32 %list_len2463 to double
  %iter_has_next_pos24906175.not = icmp eq i32 %list_len2463, 0
  br i1 %iter_has_next_pos24906175.not, label %b550, label %for494_yield.lr.ph

for494_yield.lr.ph:                               ; preds = %dict_items_after2289
  %67 = sext i32 %list_id2251 to i64
  br label %for494_yield

list_table_grow2317:                              ; preds = %dict_items_body2288
  %list_table_is_empty2319 = icmp eq i32 %list_table_capacity2315, 0
  %list_table_doubled2320 = shl i32 %list_table_capacity2315, 1
  %list_table_new_capacity2321 = select i1 %list_table_is_empty2319, i32 256, i32 %list_table_doubled2320
  %list_table_ptr_bytes2322 = shl i32 %list_table_new_capacity2321, 3
  %list_table_i32_bytes2323 = shl i32 %list_table_new_capacity2321, 2
  %list_table_old2324 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2325 = tail call ptr @realloc(ptr %list_table_old2324, i32 %list_table_ptr_bytes2322)
  store ptr %list_table_new2325, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2326 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2327 = tail call ptr @realloc(ptr %list_table_old2326, i32 %list_table_ptr_bytes2322)
  store ptr %list_table_new2327, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2328 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2329 = tail call ptr @realloc(ptr %list_table_old2328, i32 %list_table_i32_bytes2323)
  store ptr %list_table_new2329, ptr @pyib_list_lengths, align 8
  %list_table_old2330 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2331 = tail call ptr @realloc(ptr %list_table_old2330, i32 %list_table_i32_bytes2323)
  store ptr %list_table_new2331, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2321, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2318

list_table_grow_after2318:                        ; preds = %list_table_grow2317, %dict_items_body2288
  %list_length_ptr_base2332 = load ptr, ptr @pyib_list_lengths, align 8
  %68 = sext i32 %list_id2313 to i64
  %list_length_ptr2333 = getelementptr inbounds i32, ptr %list_length_ptr_base2332, i64 %68
  store i32 0, ptr %list_length_ptr2333, align 4
  %list_capacity_ptr_base2334 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2335 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2334, i64 %68
  store i32 8, ptr %list_capacity_ptr2335, align 4
  %list_values_alloc2336 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2337 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2338 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2339 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2338, i64 %68
  %list_tag_base_slot_base2340 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2341 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2340, i64 %68
  store ptr %list_values_alloc2336, ptr %list_value_base_slot2339, align 8
  store ptr %list_tags_alloc2337, ptr %list_tag_base_slot2341, align 8
  %dict_item_tuple_id_f642342 = uitofp i32 %list_id2313 to double
  %list_length_ptr_base2344 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2345 = getelementptr inbounds i32, ptr %list_length_ptr_base2344, i64 %68
  %list_len2346 = load i32, ptr %list_length_ptr2345, align 4
  %list_capacity_ptr_base2348 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2349 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2348, i64 %68
  %list_capacity2350 = load i32, ptr %list_capacity_ptr2349, align 4
  %list_needs_growth2351.not = icmp ult i32 %list_len2346, %list_capacity2350
  br i1 %list_needs_growth2351.not, label %list_grow_after2353, label %list_grow2352

list_grow2352:                                    ; preds = %list_table_grow_after2318
  %list_capacity_doubled2354 = shl i32 %list_capacity2350, 1
  %list_required_capacity2355 = add i32 %list_len2346, 1
  %list_new_capacity2357 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2354, i32 %list_required_capacity2355)
  %list_value_bytes2358 = shl i32 %list_new_capacity2357, 3
  %list_tag_bytes2359 = shl i32 %list_new_capacity2357, 2
  %old_list_values2364 = load ptr, ptr %list_value_base_slot2339, align 8
  %new_list_values2366 = tail call ptr @realloc(ptr %old_list_values2364, i32 %list_value_bytes2358)
  %new_list_tags2367 = tail call ptr @realloc(ptr %list_tags_alloc2337, i32 %list_tag_bytes2359)
  store ptr %new_list_values2366, ptr %list_value_base_slot2339, align 8
  store ptr %new_list_tags2367, ptr %list_tag_base_slot2341, align 8
  store i32 %list_new_capacity2357, ptr %list_capacity_ptr2349, align 4
  br label %list_grow_after2353

list_grow_after2353:                              ; preds = %list_grow2352, %list_table_grow_after2318
  %list_value_base_slot_base2369 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2370 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2369, i64 %68
  %list_value_base2371 = load ptr, ptr %list_value_base_slot2370, align 8
  %69 = sext i32 %list_len2346 to i64
  %list_value_ptr2372 = getelementptr inbounds double, ptr %list_value_base2371, i64 %69
  %list_tag_base_slot_base2373 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2374 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2373, i64 %68
  %list_tag_base2375 = load ptr, ptr %list_tag_base_slot2374, align 8
  %list_tag_ptr2376 = getelementptr inbounds i32, ptr %list_tag_base2375, i64 %69
  store double %dict_iter_key2297, ptr %list_value_ptr2372, align 8
  store i32 %dict_iter_key_tag2302, ptr %list_tag_ptr2376, align 4
  %list_len_inc2377 = add i32 %list_len2346, 1
  store i32 %list_len_inc2377, ptr %list_length_ptr2345, align 4
  %list_length_ptr_base2379 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2380 = getelementptr inbounds i32, ptr %list_length_ptr_base2379, i64 %68
  %list_len2381 = load i32, ptr %list_length_ptr2380, align 4
  %list_capacity_ptr_base2383 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2384 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2383, i64 %68
  %list_capacity2385 = load i32, ptr %list_capacity_ptr2384, align 4
  %list_needs_growth2386.not = icmp ult i32 %list_len2381, %list_capacity2385
  br i1 %list_needs_growth2386.not, label %list_grow_after2388, label %list_grow2387

list_grow2387:                                    ; preds = %list_grow_after2353
  %list_capacity_doubled2389 = shl i32 %list_capacity2385, 1
  %list_required_capacity2390 = add i32 %list_len2381, 1
  %list_new_capacity2392 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2389, i32 %list_required_capacity2390)
  %list_value_bytes2393 = shl i32 %list_new_capacity2392, 3
  %list_tag_bytes2394 = shl i32 %list_new_capacity2392, 2
  %old_list_values2399 = load ptr, ptr %list_value_base_slot2370, align 8
  %old_list_tags2400 = load ptr, ptr %list_tag_base_slot2374, align 8
  %new_list_values2401 = tail call ptr @realloc(ptr %old_list_values2399, i32 %list_value_bytes2393)
  %new_list_tags2402 = tail call ptr @realloc(ptr %old_list_tags2400, i32 %list_tag_bytes2394)
  store ptr %new_list_values2401, ptr %list_value_base_slot2370, align 8
  store ptr %new_list_tags2402, ptr %list_tag_base_slot2374, align 8
  store i32 %list_new_capacity2392, ptr %list_capacity_ptr2384, align 4
  br label %list_grow_after2388

list_grow_after2388:                              ; preds = %list_grow2387, %list_grow_after2353
  %list_value_base_slot_base2404 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2405 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2404, i64 %68
  %list_value_base2406 = load ptr, ptr %list_value_base_slot2405, align 8
  %70 = sext i32 %list_len2381 to i64
  %list_value_ptr2407 = getelementptr inbounds double, ptr %list_value_base2406, i64 %70
  %list_tag_base_slot_base2408 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2409 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2408, i64 %68
  %list_tag_base2410 = load ptr, ptr %list_tag_base_slot2409, align 8
  %list_tag_ptr2411 = getelementptr inbounds i32, ptr %list_tag_base2410, i64 %70
  store double %dict_iter_value2307, ptr %list_value_ptr2407, align 8
  store i32 %dict_iter_value_tag2312, ptr %list_tag_ptr2411, align 4
  %list_len_inc2412 = add i32 %list_len2381, 1
  store i32 %list_len_inc2412, ptr %list_length_ptr2380, align 4
  %list_length_ptr_base2414 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2415 = getelementptr inbounds i32, ptr %list_length_ptr_base2414, i64 %65
  %list_len2416 = load i32, ptr %list_length_ptr2415, align 4
  %list_capacity_ptr_base2418 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2419 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2418, i64 %65
  %list_capacity2420 = load i32, ptr %list_capacity_ptr2419, align 4
  %list_needs_growth2421.not = icmp ult i32 %list_len2416, %list_capacity2420
  br i1 %list_needs_growth2421.not, label %list_grow_after2423, label %list_grow2422

list_grow2422:                                    ; preds = %list_grow_after2388
  %list_capacity_doubled2424 = shl i32 %list_capacity2420, 1
  %list_required_capacity2425 = add i32 %list_len2416, 1
  %list_new_capacity2427 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2424, i32 %list_required_capacity2425)
  %list_value_bytes2428 = shl i32 %list_new_capacity2427, 3
  %list_tag_bytes2429 = shl i32 %list_new_capacity2427, 2
  %list_value_base_slot2431 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2404, i64 %65
  %list_tag_base_slot2433 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2408, i64 %65
  %old_list_values2434 = load ptr, ptr %list_value_base_slot2431, align 8
  %old_list_tags2435 = load ptr, ptr %list_tag_base_slot2433, align 8
  %new_list_values2436 = tail call ptr @realloc(ptr %old_list_values2434, i32 %list_value_bytes2428)
  %new_list_tags2437 = tail call ptr @realloc(ptr %old_list_tags2435, i32 %list_tag_bytes2429)
  store ptr %new_list_values2436, ptr %list_value_base_slot2431, align 8
  store ptr %new_list_tags2437, ptr %list_tag_base_slot2433, align 8
  store i32 %list_new_capacity2427, ptr %list_capacity_ptr2419, align 4
  br label %list_grow_after2423

list_grow_after2423:                              ; preds = %list_grow2422, %list_grow_after2388
  %list_value_base_slot_base2439 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2440 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2439, i64 %65
  %list_value_base2441 = load ptr, ptr %list_value_base_slot2440, align 8
  %71 = sext i32 %list_len2416 to i64
  %list_value_ptr2442 = getelementptr inbounds double, ptr %list_value_base2441, i64 %71
  %list_tag_base_slot_base2443 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2444 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2443, i64 %65
  %list_tag_base2445 = load ptr, ptr %list_tag_base_slot2444, align 8
  %list_tag_ptr2446 = getelementptr inbounds i32, ptr %list_tag_base2445, i64 %71
  store double %dict_item_tuple_id_f642342, ptr %list_value_ptr2442, align 8
  store i32 7, ptr %list_tag_ptr2446, align 4
  %list_len_inc2447 = add i32 %list_len2416, 1
  store i32 %list_len_inc2447, ptr %list_length_ptr2415, align 4
  %dict_items_next2449 = add nuw i32 %storemerge59326161, 1
  %dict_items_keep_going2291 = icmp ult i32 %dict_items_next2449, %dict_len2284
  br i1 %dict_items_keep_going2291, label %dict_items_body2288, label %dict_items_after2289

for494_yield:                                     ; preds = %for494_yield.lr.ph, %print_after2765
  %iter_next249361746176 = phi double [ 0.000000e+00, %for494_yield.lr.ph ], [ %iter_next2493, %print_after2765 ]
  %iter_next2493 = fadd double %iter_next249361746176, 1.000000e+00
  %container_iter_index2504 = fptoui double %iter_next249361746176 to i32
  %list_value_base_slot_base2520 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2521 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2520, i64 %67
  %list_value_base2522 = load ptr, ptr %list_value_base_slot2521, align 8
  %72 = sext i32 %container_iter_index2504 to i64
  %list_value_ptr2523 = getelementptr inbounds double, ptr %list_value_base2522, i64 %72
  %list_value2528 = load double, ptr %list_value_ptr2523, align 8
  %list_load_id2542 = fptoui double %list_value2528 to i32
  %list_value_base_slot_base2543 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %73 = sext i32 %list_load_id2542 to i64
  %list_value_base_slot2544 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2543, i64 %73
  %list_value_base2545 = load ptr, ptr %list_value_base_slot2544, align 8
  %list_value_ptr2546 = getelementptr inbounds double, ptr %list_value_base2545, i64 1
  %list_tag_base_slot_base2547 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2548 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2547, i64 %73
  %list_tag_base2549 = load ptr, ptr %list_tag_base_slot2548, align 8
  %list_tag_ptr2550 = getelementptr inbounds i32, ptr %list_tag_base2549, i64 1
  %list_value2551 = load double, ptr %list_value_ptr2546, align 8
  %list_tag2552 = load i32, ptr %list_tag_ptr2550, align 4
  %list_value2566 = load double, ptr %list_value_base2545, align 8
  %list_tag2567 = load i32, ptr %list_tag_base2549, align 4
  switch i32 %list_tag2567, label %print_number2602 [
    i32 1, label %print_bool2596
    i32 5, label %print_list2598
    i32 7, label %print_tuple2599
    i32 6, label %print_dict2600
    i32 4, label %print_string2597
    i32 10, label %print_none2601
  ]

print_bool2596:                                   ; preds = %for494_yield
  %bool_true2615 = fcmp ueq double %list_value2566, 0.000000e+00
  br i1 %bool_true2615, label %print_false2617, label %print_true2616

print_string2597:                                 ; preds = %for494_yield
  %string_id2620 = fptoui double %list_value2566 to i32
  %string_ptrs_base2621 = load ptr, ptr @pyib_string_ptrs, align 8
  %74 = sext i32 %string_id2620 to i64
  %string_ptr_slot2622 = getelementptr inbounds ptr, ptr %string_ptrs_base2621, i64 %74
  %string_ptr2623 = load ptr, ptr %string_ptr_slot2622, align 8
  %puts6040 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2623)
  br label %print_after2603

print_list2598:                                   ; preds = %for494_yield
  %putchar6048 = tail call i32 @putchar(i32 91)
  %list_len_id2626 = fptoui double %list_value2566 to i32
  %list_length_ptr_base2627 = load ptr, ptr @pyib_list_lengths, align 8
  %75 = sext i32 %list_len_id2626 to i64
  %list_length_ptr2628 = getelementptr inbounds i32, ptr %list_length_ptr_base2627, i64 %75
  %list_len2629 = load i32, ptr %list_length_ptr2628, align 4
  %print_list_keep_going26356166.not = icmp eq i32 %list_len2629, 0
  br i1 %print_list_keep_going26356166.not, label %print_list_after2633, label %print_list_value2639.peel

print_list_value2639.peel:                        ; preds = %print_list2598
  %list_value_base_slot_base2642.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2643.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2642.peel, i64 %75
  %list_value_base2644.peel = load ptr, ptr %list_value_base_slot2643.peel, align 8
  %list_value2650.peel = load double, ptr %list_value_base2644.peel, align 8
  %print_inline_number_call2652.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value2650.peel)
  %print_list_keep_going2635.peel.not = icmp eq i32 %list_len2629, 1
  br i1 %print_list_keep_going2635.peel.not, label %print_list_after2633, label %print_list_body2632

print_tuple2599:                                  ; preds = %for494_yield
  %putchar6044 = tail call i32 @putchar(i32 40)
  %list_len_id2657 = fptoui double %list_value2566 to i32
  %list_length_ptr_base2658 = load ptr, ptr @pyib_list_lengths, align 8
  %76 = sext i32 %list_len_id2657 to i64
  %list_length_ptr2659 = getelementptr inbounds i32, ptr %list_length_ptr_base2658, i64 %76
  %list_len2660 = load i32, ptr %list_length_ptr2659, align 4
  %cond6351 = icmp eq i32 %list_len2660, 0
  br i1 %cond6351, label %print_tuple_close2687, label %print_list_value2670.peel

print_list_value2670.peel:                        ; preds = %print_tuple2599
  %list_value_base_slot_base2673.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2674.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2673.peel, i64 %76
  %list_value_base2675.peel = load ptr, ptr %list_value_base_slot2674.peel, align 8
  %list_value2681.peel = load double, ptr %list_value_base2675.peel, align 8
  %print_inline_number_call2683.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value2681.peel)
  %cond6352 = icmp eq i32 %list_len2660, 1
  br i1 %cond6352, label %print_tuple_single_comma2686, label %print_list_body2663

print_dict2600:                                   ; preds = %for494_yield
  %putchar6041 = tail call i32 @putchar(i32 123)
  %dict_len_id2692 = fptoui double %list_value2566 to i32
  %dict_length_ptr_base2693 = load ptr, ptr @pyib_dict_lengths, align 8
  %77 = sext i32 %dict_len_id2692 to i64
  %dict_length_ptr2694 = getelementptr inbounds i32, ptr %dict_length_ptr_base2693, i64 %77
  %dict_len2695 = load i32, ptr %dict_length_ptr2694, align 4
  %print_dict_keep_going27026162.not = icmp eq i32 %dict_len2695, 0
  br i1 %print_dict_keep_going27026162.not, label %print_dict_after2700, label %print_dict_value2706.peel

print_dict_value2706.peel:                        ; preds = %print_dict2600
  %dict_key_values_slot_base2708.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2709.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2708.peel, i64 %77
  %dict_key_values_base2710.peel = load ptr, ptr %dict_key_values_slot2709.peel, align 8
  %print_dict_key2712.peel = load double, ptr %dict_key_values_base2710.peel, align 8
  %dict_values_slot_base2718.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2719.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base2718.peel, i64 %77
  %dict_values_base2720.peel = load ptr, ptr %dict_values_slot2719.peel, align 8
  %print_dict_value2722.peel = load double, ptr %dict_values_base2720.peel, align 8
  %print_inline_number_call2728.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key2712.peel)
  %print_dict_colon2729.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call2730.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value2722.peel)
  %print_dict_keep_going2702.peel.not = icmp eq i32 %dict_len2695, 1
  br i1 %print_dict_keep_going2702.peel.not, label %print_dict_after2700, label %print_dict_body2699

print_none2601:                                   ; preds = %for494_yield
  %puts6039 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after2603

print_number2602:                                 ; preds = %for494_yield
  %print_number_call2735 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_value2566)
  br label %print_after2603

print_after2603:                                  ; preds = %print_number2602, %print_none2601, %print_dict_after2700, %print_tuple_close2687, %print_list_after2633, %print_string2597, %print_false2617, %print_true2616
  switch i32 %list_tag2552, label %print_number2764 [
    i32 1, label %print_bool2758
    i32 5, label %print_list2760
    i32 7, label %print_tuple2761
    i32 6, label %print_dict2762
    i32 4, label %print_string2759
    i32 10, label %print_none2763
  ]

print_true2616:                                   ; preds = %print_bool2596
  %puts6052 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after2603

print_false2617:                                  ; preds = %print_bool2596
  %puts6051 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after2603

print_list_body2632:                              ; preds = %print_list_value2639.peel, %print_list_body2632
  %storemerge60496167 = phi i32 [ %print_list_next2654, %print_list_body2632 ], [ 1, %print_list_value2639.peel ]
  %print_list_comma_call2640 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base2642 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2643 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2642, i64 %75
  %list_value_base2644 = load ptr, ptr %list_value_base_slot2643, align 8
  %78 = sext i32 %storemerge60496167 to i64
  %list_value_ptr2645 = getelementptr inbounds double, ptr %list_value_base2644, i64 %78
  %list_value2650 = load double, ptr %list_value_ptr2645, align 8
  %print_inline_number_call2652 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value2650)
  %print_list_next2654 = add nuw i32 %storemerge60496167, 1
  %print_list_keep_going2635 = icmp ult i32 %print_list_next2654, %list_len2629
  br i1 %print_list_keep_going2635, label %print_list_body2632, label %print_list_after2633, !llvm.loop !9

print_list_after2633:                             ; preds = %print_list_body2632, %print_list_value2639.peel, %print_list2598
  %puts6050 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after2603

print_list_body2663:                              ; preds = %print_list_value2670.peel, %print_list_body2663
  %storemerge60456165 = phi i32 [ %print_list_next2685, %print_list_body2663 ], [ 1, %print_list_value2670.peel ]
  %print_list_comma_call2671 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base2673 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2674 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2673, i64 %76
  %list_value_base2675 = load ptr, ptr %list_value_base_slot2674, align 8
  %79 = sext i32 %storemerge60456165 to i64
  %list_value_ptr2676 = getelementptr inbounds double, ptr %list_value_base2675, i64 %79
  %list_value2681 = load double, ptr %list_value_ptr2676, align 8
  %print_inline_number_call2683 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value2681)
  %print_list_next2685 = add nuw i32 %storemerge60456165, 1
  %print_list_keep_going2666 = icmp ult i32 %print_list_next2685, %list_len2660
  br i1 %print_list_keep_going2666, label %print_list_body2663, label %print_tuple_close2687, !llvm.loop !10

print_tuple_single_comma2686:                     ; preds = %print_list_value2670.peel
  %putchar6046 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2687

print_tuple_close2687:                            ; preds = %print_list_body2663, %print_tuple2599, %print_tuple_single_comma2686
  %puts6047 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after2603

print_dict_body2699:                              ; preds = %print_dict_value2706.peel, %print_dict_body2699
  %storemerge60426163 = phi i32 [ %print_dict_next2732, %print_dict_body2699 ], [ 1, %print_dict_value2706.peel ]
  %print_dict_comma_call2707 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base2708 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2709 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2708, i64 %77
  %dict_key_values_base2710 = load ptr, ptr %dict_key_values_slot2709, align 8
  %80 = sext i32 %storemerge60426163 to i64
  %dict_key_value_ptr2711 = getelementptr inbounds double, ptr %dict_key_values_base2710, i64 %80
  %print_dict_key2712 = load double, ptr %dict_key_value_ptr2711, align 8
  %dict_values_slot_base2718 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2719 = getelementptr inbounds ptr, ptr %dict_values_slot_base2718, i64 %77
  %dict_values_base2720 = load ptr, ptr %dict_values_slot2719, align 8
  %dict_value_ptr2721 = getelementptr inbounds double, ptr %dict_values_base2720, i64 %80
  %print_dict_value2722 = load double, ptr %dict_value_ptr2721, align 8
  %print_inline_number_call2728 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key2712)
  %print_dict_colon2729 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call2730 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value2722)
  %print_dict_next2732 = add nuw i32 %storemerge60426163, 1
  %print_dict_keep_going2702 = icmp ult i32 %print_dict_next2732, %dict_len2695
  br i1 %print_dict_keep_going2702, label %print_dict_body2699, label %print_dict_after2700, !llvm.loop !11

print_dict_after2700:                             ; preds = %print_dict_body2699, %print_dict_value2706.peel, %print_dict2600
  %puts6043 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after2603

print_bool2758:                                   ; preds = %print_after2603
  %bool_true2777 = fcmp ueq double %list_value2551, 0.000000e+00
  br i1 %bool_true2777, label %print_false2779, label %print_true2778

print_string2759:                                 ; preds = %print_after2603
  %string_id2782 = fptoui double %list_value2551 to i32
  %string_ptrs_base2783 = load ptr, ptr @pyib_string_ptrs, align 8
  %81 = sext i32 %string_id2782 to i64
  %string_ptr_slot2784 = getelementptr inbounds ptr, ptr %string_ptrs_base2783, i64 %81
  %string_ptr2785 = load ptr, ptr %string_ptr_slot2784, align 8
  %puts6054 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2785)
  br label %print_after2765

print_list2760:                                   ; preds = %print_after2603
  %putchar6062 = tail call i32 @putchar(i32 91)
  %list_len_id2788 = fptoui double %list_value2551 to i32
  %list_length_ptr_base2789 = load ptr, ptr @pyib_list_lengths, align 8
  %82 = sext i32 %list_len_id2788 to i64
  %list_length_ptr2790 = getelementptr inbounds i32, ptr %list_length_ptr_base2789, i64 %82
  %list_len2791 = load i32, ptr %list_length_ptr2790, align 4
  %print_list_keep_going27976172.not = icmp eq i32 %list_len2791, 0
  br i1 %print_list_keep_going27976172.not, label %print_list_after2795, label %print_list_value2801.peel

print_list_value2801.peel:                        ; preds = %print_list2760
  %list_value_base_slot_base2804.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2805.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2804.peel, i64 %82
  %list_value_base2806.peel = load ptr, ptr %list_value_base_slot2805.peel, align 8
  %list_value2812.peel = load double, ptr %list_value_base2806.peel, align 8
  %print_inline_number_call2814.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value2812.peel)
  %print_list_keep_going2797.peel.not = icmp eq i32 %list_len2791, 1
  br i1 %print_list_keep_going2797.peel.not, label %print_list_after2795, label %print_list_body2794

print_tuple2761:                                  ; preds = %print_after2603
  %putchar6058 = tail call i32 @putchar(i32 40)
  %list_len_id2819 = fptoui double %list_value2551 to i32
  %list_length_ptr_base2820 = load ptr, ptr @pyib_list_lengths, align 8
  %83 = sext i32 %list_len_id2819 to i64
  %list_length_ptr2821 = getelementptr inbounds i32, ptr %list_length_ptr_base2820, i64 %83
  %list_len2822 = load i32, ptr %list_length_ptr2821, align 4
  %cond6353 = icmp eq i32 %list_len2822, 0
  br i1 %cond6353, label %print_tuple_close2849, label %print_list_value2832.peel

print_list_value2832.peel:                        ; preds = %print_tuple2761
  %list_value_base_slot_base2835.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2836.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base2835.peel, i64 %83
  %list_value_base2837.peel = load ptr, ptr %list_value_base_slot2836.peel, align 8
  %list_value2843.peel = load double, ptr %list_value_base2837.peel, align 8
  %print_inline_number_call2845.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value2843.peel)
  %cond6354 = icmp eq i32 %list_len2822, 1
  br i1 %cond6354, label %print_tuple_single_comma2848, label %print_list_body2825

print_dict2762:                                   ; preds = %print_after2603
  %putchar6055 = tail call i32 @putchar(i32 123)
  %dict_len_id2854 = fptoui double %list_value2551 to i32
  %dict_length_ptr_base2855 = load ptr, ptr @pyib_dict_lengths, align 8
  %84 = sext i32 %dict_len_id2854 to i64
  %dict_length_ptr2856 = getelementptr inbounds i32, ptr %dict_length_ptr_base2855, i64 %84
  %dict_len2857 = load i32, ptr %dict_length_ptr2856, align 4
  %print_dict_keep_going28646168.not = icmp eq i32 %dict_len2857, 0
  br i1 %print_dict_keep_going28646168.not, label %print_dict_after2862, label %print_dict_value2868.peel

print_dict_value2868.peel:                        ; preds = %print_dict2762
  %dict_key_values_slot_base2870.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2871.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2870.peel, i64 %84
  %dict_key_values_base2872.peel = load ptr, ptr %dict_key_values_slot2871.peel, align 8
  %print_dict_key2874.peel = load double, ptr %dict_key_values_base2872.peel, align 8
  %dict_values_slot_base2880.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2881.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base2880.peel, i64 %84
  %dict_values_base2882.peel = load ptr, ptr %dict_values_slot2881.peel, align 8
  %print_dict_value2884.peel = load double, ptr %dict_values_base2882.peel, align 8
  %print_inline_number_call2890.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key2874.peel)
  %print_dict_colon2891.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call2892.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value2884.peel)
  %print_dict_keep_going2864.peel.not = icmp eq i32 %dict_len2857, 1
  br i1 %print_dict_keep_going2864.peel.not, label %print_dict_after2862, label %print_dict_body2861

print_none2763:                                   ; preds = %print_after2603
  %puts6053 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after2765

print_number2764:                                 ; preds = %print_after2603
  %print_number_call2897 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_value2551)
  br label %print_after2765

print_after2765:                                  ; preds = %print_number2764, %print_none2763, %print_dict_after2862, %print_tuple_close2849, %print_list_after2795, %print_string2759, %print_false2779, %print_true2778
  %iter_has_next_pos2490 = fcmp olt double %iter_next2493, %list_iter_len_f642464
  br i1 %iter_has_next_pos2490, label %for494_yield, label %b550

print_true2778:                                   ; preds = %print_bool2758
  %puts6066 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after2765

print_false2779:                                  ; preds = %print_bool2758
  %puts6065 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after2765

print_list_body2794:                              ; preds = %print_list_value2801.peel, %print_list_body2794
  %storemerge60636173 = phi i32 [ %print_list_next2816, %print_list_body2794 ], [ 1, %print_list_value2801.peel ]
  %print_list_comma_call2802 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base2804 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2805 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2804, i64 %82
  %list_value_base2806 = load ptr, ptr %list_value_base_slot2805, align 8
  %85 = sext i32 %storemerge60636173 to i64
  %list_value_ptr2807 = getelementptr inbounds double, ptr %list_value_base2806, i64 %85
  %list_value2812 = load double, ptr %list_value_ptr2807, align 8
  %print_inline_number_call2814 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value2812)
  %print_list_next2816 = add nuw i32 %storemerge60636173, 1
  %print_list_keep_going2797 = icmp ult i32 %print_list_next2816, %list_len2791
  br i1 %print_list_keep_going2797, label %print_list_body2794, label %print_list_after2795, !llvm.loop !12

print_list_after2795:                             ; preds = %print_list_body2794, %print_list_value2801.peel, %print_list2760
  %puts6064 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after2765

print_list_body2825:                              ; preds = %print_list_value2832.peel, %print_list_body2825
  %storemerge60596171 = phi i32 [ %print_list_next2847, %print_list_body2825 ], [ 1, %print_list_value2832.peel ]
  %print_list_comma_call2833 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base2835 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2836 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2835, i64 %83
  %list_value_base2837 = load ptr, ptr %list_value_base_slot2836, align 8
  %86 = sext i32 %storemerge60596171 to i64
  %list_value_ptr2838 = getelementptr inbounds double, ptr %list_value_base2837, i64 %86
  %list_value2843 = load double, ptr %list_value_ptr2838, align 8
  %print_inline_number_call2845 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value2843)
  %print_list_next2847 = add nuw i32 %storemerge60596171, 1
  %print_list_keep_going2828 = icmp ult i32 %print_list_next2847, %list_len2822
  br i1 %print_list_keep_going2828, label %print_list_body2825, label %print_tuple_close2849, !llvm.loop !13

print_tuple_single_comma2848:                     ; preds = %print_list_value2832.peel
  %putchar6060 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2849

print_tuple_close2849:                            ; preds = %print_list_body2825, %print_tuple2761, %print_tuple_single_comma2848
  %puts6061 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after2765

print_dict_body2861:                              ; preds = %print_dict_value2868.peel, %print_dict_body2861
  %storemerge60566169 = phi i32 [ %print_dict_next2894, %print_dict_body2861 ], [ 1, %print_dict_value2868.peel ]
  %print_dict_comma_call2869 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base2870 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2871 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2870, i64 %84
  %dict_key_values_base2872 = load ptr, ptr %dict_key_values_slot2871, align 8
  %87 = sext i32 %storemerge60566169 to i64
  %dict_key_value_ptr2873 = getelementptr inbounds double, ptr %dict_key_values_base2872, i64 %87
  %print_dict_key2874 = load double, ptr %dict_key_value_ptr2873, align 8
  %dict_values_slot_base2880 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2881 = getelementptr inbounds ptr, ptr %dict_values_slot_base2880, i64 %84
  %dict_values_base2882 = load ptr, ptr %dict_values_slot2881, align 8
  %dict_value_ptr2883 = getelementptr inbounds double, ptr %dict_values_base2882, i64 %87
  %print_dict_value2884 = load double, ptr %dict_value_ptr2883, align 8
  %print_inline_number_call2890 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key2874)
  %print_dict_colon2891 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call2892 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value2884)
  %print_dict_next2894 = add nuw i32 %storemerge60566169, 1
  %print_dict_keep_going2864 = icmp ult i32 %print_dict_next2894, %dict_len2857
  br i1 %print_dict_keep_going2864, label %print_dict_body2861, label %print_dict_after2862, !llvm.loop !14

print_dict_after2862:                             ; preds = %print_dict_body2861, %print_dict_value2868.peel, %print_dict2762
  %puts6057 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after2765

list_table_grow2934:                              ; preds = %b550
  %list_table_is_empty2936 = icmp eq i32 %list_table_capacity2932, 0
  %list_table_doubled2937 = shl i32 %list_table_capacity2932, 1
  %list_table_new_capacity2938 = select i1 %list_table_is_empty2936, i32 256, i32 %list_table_doubled2937
  %list_table_ptr_bytes2939 = shl i32 %list_table_new_capacity2938, 3
  %list_table_i32_bytes2940 = shl i32 %list_table_new_capacity2938, 2
  %list_table_old2941 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2942 = tail call ptr @realloc(ptr %list_table_old2941, i32 %list_table_ptr_bytes2939)
  store ptr %list_table_new2942, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2943 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2944 = tail call ptr @realloc(ptr %list_table_old2943, i32 %list_table_ptr_bytes2939)
  store ptr %list_table_new2944, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2945 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2946 = tail call ptr @realloc(ptr %list_table_old2945, i32 %list_table_i32_bytes2940)
  store ptr %list_table_new2946, ptr @pyib_list_lengths, align 8
  %list_table_old2947 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2948 = tail call ptr @realloc(ptr %list_table_old2947, i32 %list_table_i32_bytes2940)
  store ptr %list_table_new2948, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2938, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2935

list_table_grow_after2935:                        ; preds = %list_table_grow2934, %b550
  %list_length_ptr_base2949 = load ptr, ptr @pyib_list_lengths, align 8
  %88 = sext i32 %list_id2930 to i64
  %list_length_ptr2950 = getelementptr inbounds i32, ptr %list_length_ptr_base2949, i64 %88
  store i32 0, ptr %list_length_ptr2950, align 4
  %list_capacity_ptr_base2951 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2952 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2951, i64 %88
  store i32 8, ptr %list_capacity_ptr2952, align 4
  %list_values_alloc2953 = tail call ptr @malloc(i32 64)
  %list_tags_alloc2954 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2955 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2956 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2955, i64 %88
  %list_tag_base_slot_base2957 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2958 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2957, i64 %88
  store ptr %list_values_alloc2953, ptr %list_value_base_slot2956, align 8
  store ptr %list_tags_alloc2954, ptr %list_tag_base_slot2958, align 8
  %dict_length_ptr_base2961 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2962 = getelementptr inbounds i32, ptr %dict_length_ptr_base2961, i64 %4
  %dict_len2963 = load i32, ptr %dict_length_ptr2962, align 4
  %dict_view_keep_going29706178.not = icmp eq i32 %dict_len2963, 0
  br i1 %dict_view_keep_going29706178.not, label %dict_view_after2968, label %dict_view_body2967

dict_view_body2967:                               ; preds = %list_table_grow_after2935, %list_grow_after2992
  %storemerge59336179 = phi i32 [ %dict_view_next3018, %list_grow_after2992 ], [ 0, %list_table_grow_after2935 ]
  %dict_key_values_slot_base2972 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2973 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2972, i64 %4
  %dict_key_values_base2974 = load ptr, ptr %dict_key_values_slot2973, align 8
  %89 = sext i32 %storemerge59336179 to i64
  %dict_key_value_ptr2975 = getelementptr inbounds double, ptr %dict_key_values_base2974, i64 %89
  %dict_iter_key2976 = load double, ptr %dict_key_value_ptr2975, align 8
  %dict_key_tags_slot_base2977 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2978 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2977, i64 %4
  %dict_key_tags_base2979 = load ptr, ptr %dict_key_tags_slot2978, align 8
  %dict_key_tag_ptr2980 = getelementptr inbounds i32, ptr %dict_key_tags_base2979, i64 %89
  %dict_iter_key_tag2981 = load i32, ptr %dict_key_tag_ptr2980, align 4
  %list_length_ptr_base2983 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2984 = getelementptr inbounds i32, ptr %list_length_ptr_base2983, i64 %88
  %list_len2985 = load i32, ptr %list_length_ptr2984, align 4
  %list_capacity_ptr_base2987 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2988 = getelementptr inbounds i32, ptr %list_capacity_ptr_base2987, i64 %88
  %list_capacity2989 = load i32, ptr %list_capacity_ptr2988, align 4
  %list_needs_growth2990.not = icmp ult i32 %list_len2985, %list_capacity2989
  br i1 %list_needs_growth2990.not, label %list_grow_after2992, label %list_grow2991

dict_view_after2968:                              ; preds = %list_grow_after2992, %list_table_grow_after2935
  %list_id3029 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3030 = add i32 %list_id3029, 1
  store i32 %next_list_id3030, ptr @pyib_next_list_id, align 4
  %list_table_capacity3031 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3032.not = icmp ult i32 %list_id3029, %list_table_capacity3031
  br i1 %list_table_needs_growth3032.not, label %list_table_grow_after3034, label %list_table_grow3033

list_grow2991:                                    ; preds = %dict_view_body2967
  %list_capacity_doubled2993 = shl i32 %list_capacity2989, 1
  %list_required_capacity2994 = add i32 %list_len2985, 1
  %list_new_capacity2996 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2993, i32 %list_required_capacity2994)
  %list_value_bytes2997 = shl i32 %list_new_capacity2996, 3
  %list_tag_bytes2998 = shl i32 %list_new_capacity2996, 2
  %list_value_base_slot_base2999 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3000 = getelementptr inbounds ptr, ptr %list_value_base_slot_base2999, i64 %88
  %list_tag_base_slot_base3001 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3002 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3001, i64 %88
  %old_list_values3003 = load ptr, ptr %list_value_base_slot3000, align 8
  %old_list_tags3004 = load ptr, ptr %list_tag_base_slot3002, align 8
  %new_list_values3005 = tail call ptr @realloc(ptr %old_list_values3003, i32 %list_value_bytes2997)
  %new_list_tags3006 = tail call ptr @realloc(ptr %old_list_tags3004, i32 %list_tag_bytes2998)
  store ptr %new_list_values3005, ptr %list_value_base_slot3000, align 8
  store ptr %new_list_tags3006, ptr %list_tag_base_slot3002, align 8
  store i32 %list_new_capacity2996, ptr %list_capacity_ptr2988, align 4
  br label %list_grow_after2992

list_grow_after2992:                              ; preds = %list_grow2991, %dict_view_body2967
  %list_value_base_slot_base3008 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3009 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3008, i64 %88
  %list_value_base3010 = load ptr, ptr %list_value_base_slot3009, align 8
  %90 = sext i32 %list_len2985 to i64
  %list_value_ptr3011 = getelementptr inbounds double, ptr %list_value_base3010, i64 %90
  %list_tag_base_slot_base3012 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3013 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3012, i64 %88
  %list_tag_base3014 = load ptr, ptr %list_tag_base_slot3013, align 8
  %list_tag_ptr3015 = getelementptr inbounds i32, ptr %list_tag_base3014, i64 %90
  store double %dict_iter_key2976, ptr %list_value_ptr3011, align 8
  store i32 %dict_iter_key_tag2981, ptr %list_tag_ptr3015, align 4
  %list_len_inc3016 = add i32 %list_len2985, 1
  store i32 %list_len_inc3016, ptr %list_length_ptr2984, align 4
  %dict_view_next3018 = add nuw i32 %storemerge59336179, 1
  %dict_view_keep_going2970 = icmp ult i32 %dict_view_next3018, %dict_len2963
  br i1 %dict_view_keep_going2970, label %dict_view_body2967, label %dict_view_after2968

list_table_grow3033:                              ; preds = %dict_view_after2968
  %list_table_is_empty3035 = icmp eq i32 %list_table_capacity3031, 0
  %list_table_doubled3036 = shl i32 %list_table_capacity3031, 1
  %list_table_new_capacity3037 = select i1 %list_table_is_empty3035, i32 256, i32 %list_table_doubled3036
  %list_table_ptr_bytes3038 = shl i32 %list_table_new_capacity3037, 3
  %list_table_i32_bytes3039 = shl i32 %list_table_new_capacity3037, 2
  %list_table_old3040 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3041 = tail call ptr @realloc(ptr %list_table_old3040, i32 %list_table_ptr_bytes3038)
  store ptr %list_table_new3041, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3042 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3043 = tail call ptr @realloc(ptr %list_table_old3042, i32 %list_table_ptr_bytes3038)
  store ptr %list_table_new3043, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3044 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3045 = tail call ptr @realloc(ptr %list_table_old3044, i32 %list_table_i32_bytes3039)
  store ptr %list_table_new3045, ptr @pyib_list_lengths, align 8
  %list_table_old3046 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3047 = tail call ptr @realloc(ptr %list_table_old3046, i32 %list_table_i32_bytes3039)
  store ptr %list_table_new3047, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3037, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3034

list_table_grow_after3034:                        ; preds = %list_table_grow3033, %dict_view_after2968
  %list_length_ptr_base3048 = load ptr, ptr @pyib_list_lengths, align 8
  %91 = sext i32 %list_id3029 to i64
  %list_length_ptr3049 = getelementptr inbounds i32, ptr %list_length_ptr_base3048, i64 %91
  store i32 0, ptr %list_length_ptr3049, align 4
  %list_capacity_ptr_base3050 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3051 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3050, i64 %91
  store i32 8, ptr %list_capacity_ptr3051, align 4
  %list_values_alloc3052 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3053 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3054 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3055 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3054, i64 %91
  %list_tag_base_slot_base3056 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3057 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3056, i64 %91
  store ptr %list_values_alloc3052, ptr %list_value_base_slot3055, align 8
  store ptr %list_tags_alloc3053, ptr %list_tag_base_slot3057, align 8
  %list_length_ptr_base3059 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3060 = getelementptr inbounds i32, ptr %list_length_ptr_base3059, i64 %88
  %list_len3061 = load i32, ptr %list_length_ptr3060, align 4
  %list_copy_keep_going6180.not = icmp eq i32 %list_len3061, 0
  br i1 %list_copy_keep_going6180.not, label %list_copy_after, label %list_copy_body

list_copy_body:                                   ; preds = %list_table_grow_after3034, %list_grow_after3084
  %storemerge59346181 = phi i32 [ %list_copy_next, %list_grow_after3084 ], [ 0, %list_table_grow_after3034 ]
  %list_value_base_slot_base3064 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3065 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3064, i64 %88
  %list_value_base3066 = load ptr, ptr %list_value_base_slot3065, align 8
  %92 = sext i32 %storemerge59346181 to i64
  %list_value_ptr3067 = getelementptr inbounds double, ptr %list_value_base3066, i64 %92
  %list_tag_base_slot_base3068 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3069 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3068, i64 %88
  %list_tag_base3070 = load ptr, ptr %list_tag_base_slot3069, align 8
  %list_tag_ptr3071 = getelementptr inbounds i32, ptr %list_tag_base3070, i64 %92
  %list_value3072 = load double, ptr %list_value_ptr3067, align 8
  %list_tag3073 = load i32, ptr %list_tag_ptr3071, align 4
  %list_length_ptr_base3075 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3076 = getelementptr inbounds i32, ptr %list_length_ptr_base3075, i64 %91
  %list_len3077 = load i32, ptr %list_length_ptr3076, align 4
  %list_capacity_ptr_base3079 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3080 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3079, i64 %91
  %list_capacity3081 = load i32, ptr %list_capacity_ptr3080, align 4
  %list_needs_growth3082.not = icmp ult i32 %list_len3077, %list_capacity3081
  br i1 %list_needs_growth3082.not, label %list_grow_after3084, label %list_grow3083

list_copy_after:                                  ; preds = %list_grow_after3084, %list_table_grow_after3034
  %putchar = tail call i32 @putchar(i32 91)
  %list_length_ptr_base3150 = load ptr, ptr @pyib_list_lengths, align 8
  %93 = sext i32 %list_id3029 to i64
  %list_length_ptr3151 = getelementptr inbounds i32, ptr %list_length_ptr_base3150, i64 %93
  %list_len3152 = load i32, ptr %list_length_ptr3151, align 4
  %print_list_keep_going31586182.not = icmp eq i32 %list_len3152, 0
  br i1 %print_list_keep_going31586182.not, label %print_list_after3156, label %print_list_value3162.peel

print_list_value3162.peel:                        ; preds = %list_copy_after
  %list_value_base_slot_base3165.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3166.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3165.peel, i64 %93
  %list_value_base3167.peel = load ptr, ptr %list_value_base_slot3166.peel, align 8
  %list_value3173.peel = load double, ptr %list_value_base3167.peel, align 8
  %print_inline_number_call3175.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value3173.peel)
  %print_list_keep_going3158.peel.not = icmp eq i32 %list_len3152, 1
  br i1 %print_list_keep_going3158.peel.not, label %print_list_after3156, label %print_list_body3155

list_grow3083:                                    ; preds = %list_copy_body
  %list_capacity_doubled3085 = shl i32 %list_capacity3081, 1
  %list_required_capacity3086 = add i32 %list_len3077, 1
  %list_new_capacity3088 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3085, i32 %list_required_capacity3086)
  %list_value_bytes3089 = shl i32 %list_new_capacity3088, 3
  %list_tag_bytes3090 = shl i32 %list_new_capacity3088, 2
  %list_value_base_slot3092 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3064, i64 %91
  %list_tag_base_slot3094 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3068, i64 %91
  %old_list_values3095 = load ptr, ptr %list_value_base_slot3092, align 8
  %old_list_tags3096 = load ptr, ptr %list_tag_base_slot3094, align 8
  %new_list_values3097 = tail call ptr @realloc(ptr %old_list_values3095, i32 %list_value_bytes3089)
  %new_list_tags3098 = tail call ptr @realloc(ptr %old_list_tags3096, i32 %list_tag_bytes3090)
  store ptr %new_list_values3097, ptr %list_value_base_slot3092, align 8
  store ptr %new_list_tags3098, ptr %list_tag_base_slot3094, align 8
  store i32 %list_new_capacity3088, ptr %list_capacity_ptr3080, align 4
  br label %list_grow_after3084

list_grow_after3084:                              ; preds = %list_grow3083, %list_copy_body
  %list_value_base_slot_base3100 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3101 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3100, i64 %91
  %list_value_base3102 = load ptr, ptr %list_value_base_slot3101, align 8
  %94 = sext i32 %list_len3077 to i64
  %list_value_ptr3103 = getelementptr inbounds double, ptr %list_value_base3102, i64 %94
  %list_tag_base_slot_base3104 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3105 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3104, i64 %91
  %list_tag_base3106 = load ptr, ptr %list_tag_base_slot3105, align 8
  %list_tag_ptr3107 = getelementptr inbounds i32, ptr %list_tag_base3106, i64 %94
  store double %list_value3072, ptr %list_value_ptr3103, align 8
  store i32 %list_tag3073, ptr %list_tag_ptr3107, align 4
  %list_len_inc3108 = add i32 %list_len3077, 1
  store i32 %list_len_inc3108, ptr %list_length_ptr3076, align 4
  %list_copy_next = add nuw i32 %storemerge59346181, 1
  %list_copy_keep_going = icmp ult i32 %list_copy_next, %list_len3061
  br i1 %list_copy_keep_going, label %list_copy_body, label %list_copy_after

print_list_body3155:                              ; preds = %print_list_value3162.peel, %print_list_body3155
  %storemerge59356183 = phi i32 [ %print_list_next3177, %print_list_body3155 ], [ 1, %print_list_value3162.peel ]
  %print_list_comma_call3163 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base3165 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3166 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3165, i64 %93
  %list_value_base3167 = load ptr, ptr %list_value_base_slot3166, align 8
  %95 = sext i32 %storemerge59356183 to i64
  %list_value_ptr3168 = getelementptr inbounds double, ptr %list_value_base3167, i64 %95
  %list_value3173 = load double, ptr %list_value_ptr3168, align 8
  %print_inline_number_call3175 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value3173)
  %print_list_next3177 = add nuw i32 %storemerge59356183, 1
  %print_list_keep_going3158 = icmp ult i32 %print_list_next3177, %list_len3152
  br i1 %print_list_keep_going3158, label %print_list_body3155, label %print_list_after3156, !llvm.loop !15

print_list_after3156:                             ; preds = %print_list_body3155, %print_list_value3162.peel, %list_copy_after
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  %list_id3291 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3292 = add i32 %list_id3291, 1
  store i32 %next_list_id3292, ptr @pyib_next_list_id, align 4
  %list_table_capacity3293 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3294.not = icmp ult i32 %list_id3291, %list_table_capacity3293
  br i1 %list_table_needs_growth3294.not, label %list_table_grow_after3296, label %list_table_grow3295

list_table_grow3295:                              ; preds = %print_list_after3156
  %list_table_is_empty3297 = icmp eq i32 %list_table_capacity3293, 0
  %list_table_doubled3298 = shl i32 %list_table_capacity3293, 1
  %list_table_new_capacity3299 = select i1 %list_table_is_empty3297, i32 256, i32 %list_table_doubled3298
  %list_table_ptr_bytes3300 = shl i32 %list_table_new_capacity3299, 3
  %list_table_i32_bytes3301 = shl i32 %list_table_new_capacity3299, 2
  %list_table_old3302 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3303 = tail call ptr @realloc(ptr %list_table_old3302, i32 %list_table_ptr_bytes3300)
  store ptr %list_table_new3303, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3304 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3305 = tail call ptr @realloc(ptr %list_table_old3304, i32 %list_table_ptr_bytes3300)
  store ptr %list_table_new3305, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3306 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3307 = tail call ptr @realloc(ptr %list_table_old3306, i32 %list_table_i32_bytes3301)
  store ptr %list_table_new3307, ptr @pyib_list_lengths, align 8
  %list_table_old3308 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3309 = tail call ptr @realloc(ptr %list_table_old3308, i32 %list_table_i32_bytes3301)
  store ptr %list_table_new3309, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3299, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3296

list_table_grow_after3296:                        ; preds = %list_table_grow3295, %print_list_after3156
  %list_length_ptr_base3310 = load ptr, ptr @pyib_list_lengths, align 8
  %96 = sext i32 %list_id3291 to i64
  %list_length_ptr3311 = getelementptr inbounds i32, ptr %list_length_ptr_base3310, i64 %96
  store i32 0, ptr %list_length_ptr3311, align 4
  %list_capacity_ptr_base3312 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3313 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3312, i64 %96
  store i32 8, ptr %list_capacity_ptr3313, align 4
  %list_values_alloc3314 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3315 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3316 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3317 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3316, i64 %96
  %list_tag_base_slot_base3318 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3319 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3318, i64 %96
  store ptr %list_values_alloc3314, ptr %list_value_base_slot3317, align 8
  store ptr %list_tags_alloc3315, ptr %list_tag_base_slot3319, align 8
  %dict_length_ptr_base3322 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr3323 = getelementptr inbounds i32, ptr %dict_length_ptr_base3322, i64 %4
  %dict_len3324 = load i32, ptr %dict_length_ptr3323, align 4
  %dict_view_keep_going33316184.not = icmp eq i32 %dict_len3324, 0
  br i1 %dict_view_keep_going33316184.not, label %dict_view_after3329, label %dict_view_body3328

dict_view_body3328:                               ; preds = %list_table_grow_after3296, %list_grow_after3353
  %storemerge59366185 = phi i32 [ %dict_view_next3379, %list_grow_after3353 ], [ 0, %list_table_grow_after3296 ]
  %dict_values_slot_base3333 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot3334 = getelementptr inbounds ptr, ptr %dict_values_slot_base3333, i64 %4
  %dict_values_base3335 = load ptr, ptr %dict_values_slot3334, align 8
  %97 = sext i32 %storemerge59366185 to i64
  %dict_value_ptr3336 = getelementptr inbounds double, ptr %dict_values_base3335, i64 %97
  %dict_iter_value3337 = load double, ptr %dict_value_ptr3336, align 8
  %dict_value_tags_slot_base3338 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot3339 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base3338, i64 %4
  %dict_value_tags_base3340 = load ptr, ptr %dict_value_tags_slot3339, align 8
  %dict_value_tag_ptr3341 = getelementptr inbounds i32, ptr %dict_value_tags_base3340, i64 %97
  %dict_iter_value_tag3342 = load i32, ptr %dict_value_tag_ptr3341, align 4
  %list_length_ptr_base3344 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3345 = getelementptr inbounds i32, ptr %list_length_ptr_base3344, i64 %96
  %list_len3346 = load i32, ptr %list_length_ptr3345, align 4
  %list_capacity_ptr_base3348 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3349 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3348, i64 %96
  %list_capacity3350 = load i32, ptr %list_capacity_ptr3349, align 4
  %list_needs_growth3351.not = icmp ult i32 %list_len3346, %list_capacity3350
  br i1 %list_needs_growth3351.not, label %list_grow_after3353, label %list_grow3352

dict_view_after3329:                              ; preds = %list_grow_after3353, %list_table_grow_after3296
  %list_id3390 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3391 = add i32 %list_id3390, 1
  store i32 %next_list_id3391, ptr @pyib_next_list_id, align 4
  %list_table_capacity3392 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3393.not = icmp ult i32 %list_id3390, %list_table_capacity3392
  br i1 %list_table_needs_growth3393.not, label %list_table_grow_after3395, label %list_table_grow3394

list_grow3352:                                    ; preds = %dict_view_body3328
  %list_capacity_doubled3354 = shl i32 %list_capacity3350, 1
  %list_required_capacity3355 = add i32 %list_len3346, 1
  %list_new_capacity3357 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3354, i32 %list_required_capacity3355)
  %list_value_bytes3358 = shl i32 %list_new_capacity3357, 3
  %list_tag_bytes3359 = shl i32 %list_new_capacity3357, 2
  %list_value_base_slot_base3360 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3361 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3360, i64 %96
  %list_tag_base_slot_base3362 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3363 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3362, i64 %96
  %old_list_values3364 = load ptr, ptr %list_value_base_slot3361, align 8
  %old_list_tags3365 = load ptr, ptr %list_tag_base_slot3363, align 8
  %new_list_values3366 = tail call ptr @realloc(ptr %old_list_values3364, i32 %list_value_bytes3358)
  %new_list_tags3367 = tail call ptr @realloc(ptr %old_list_tags3365, i32 %list_tag_bytes3359)
  store ptr %new_list_values3366, ptr %list_value_base_slot3361, align 8
  store ptr %new_list_tags3367, ptr %list_tag_base_slot3363, align 8
  store i32 %list_new_capacity3357, ptr %list_capacity_ptr3349, align 4
  br label %list_grow_after3353

list_grow_after3353:                              ; preds = %list_grow3352, %dict_view_body3328
  %list_value_base_slot_base3369 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3370 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3369, i64 %96
  %list_value_base3371 = load ptr, ptr %list_value_base_slot3370, align 8
  %98 = sext i32 %list_len3346 to i64
  %list_value_ptr3372 = getelementptr inbounds double, ptr %list_value_base3371, i64 %98
  %list_tag_base_slot_base3373 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3374 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3373, i64 %96
  %list_tag_base3375 = load ptr, ptr %list_tag_base_slot3374, align 8
  %list_tag_ptr3376 = getelementptr inbounds i32, ptr %list_tag_base3375, i64 %98
  store double %dict_iter_value3337, ptr %list_value_ptr3372, align 8
  store i32 %dict_iter_value_tag3342, ptr %list_tag_ptr3376, align 4
  %list_len_inc3377 = add i32 %list_len3346, 1
  store i32 %list_len_inc3377, ptr %list_length_ptr3345, align 4
  %dict_view_next3379 = add nuw i32 %storemerge59366185, 1
  %dict_view_keep_going3331 = icmp ult i32 %dict_view_next3379, %dict_len3324
  br i1 %dict_view_keep_going3331, label %dict_view_body3328, label %dict_view_after3329

list_table_grow3394:                              ; preds = %dict_view_after3329
  %list_table_is_empty3396 = icmp eq i32 %list_table_capacity3392, 0
  %list_table_doubled3397 = shl i32 %list_table_capacity3392, 1
  %list_table_new_capacity3398 = select i1 %list_table_is_empty3396, i32 256, i32 %list_table_doubled3397
  %list_table_ptr_bytes3399 = shl i32 %list_table_new_capacity3398, 3
  %list_table_i32_bytes3400 = shl i32 %list_table_new_capacity3398, 2
  %list_table_old3401 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3402 = tail call ptr @realloc(ptr %list_table_old3401, i32 %list_table_ptr_bytes3399)
  store ptr %list_table_new3402, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3403 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3404 = tail call ptr @realloc(ptr %list_table_old3403, i32 %list_table_ptr_bytes3399)
  store ptr %list_table_new3404, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3405 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3406 = tail call ptr @realloc(ptr %list_table_old3405, i32 %list_table_i32_bytes3400)
  store ptr %list_table_new3406, ptr @pyib_list_lengths, align 8
  %list_table_old3407 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3408 = tail call ptr @realloc(ptr %list_table_old3407, i32 %list_table_i32_bytes3400)
  store ptr %list_table_new3408, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3398, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3395

list_table_grow_after3395:                        ; preds = %list_table_grow3394, %dict_view_after3329
  %list_length_ptr_base3409 = load ptr, ptr @pyib_list_lengths, align 8
  %99 = sext i32 %list_id3390 to i64
  %list_length_ptr3410 = getelementptr inbounds i32, ptr %list_length_ptr_base3409, i64 %99
  store i32 0, ptr %list_length_ptr3410, align 4
  %list_capacity_ptr_base3411 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3412 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3411, i64 %99
  store i32 8, ptr %list_capacity_ptr3412, align 4
  %list_values_alloc3413 = tail call ptr @malloc(i32 64)
  %list_tags_alloc3414 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3415 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3416 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3415, i64 %99
  %list_tag_base_slot_base3417 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3418 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3417, i64 %99
  store ptr %list_values_alloc3413, ptr %list_value_base_slot3416, align 8
  store ptr %list_tags_alloc3414, ptr %list_tag_base_slot3418, align 8
  %list_length_ptr_base3421 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3422 = getelementptr inbounds i32, ptr %list_length_ptr_base3421, i64 %96
  %list_len3423 = load i32, ptr %list_length_ptr3422, align 4
  %list_copy_keep_going34296186.not = icmp eq i32 %list_len3423, 0
  br i1 %list_copy_keep_going34296186.not, label %list_copy_after3427, label %list_copy_body3426

list_copy_body3426:                               ; preds = %list_table_grow_after3395, %list_grow_after3452
  %storemerge59376187 = phi i32 [ %list_copy_next3478, %list_grow_after3452 ], [ 0, %list_table_grow_after3395 ]
  %list_value_base_slot_base3432 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3433 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3432, i64 %96
  %list_value_base3434 = load ptr, ptr %list_value_base_slot3433, align 8
  %100 = sext i32 %storemerge59376187 to i64
  %list_value_ptr3435 = getelementptr inbounds double, ptr %list_value_base3434, i64 %100
  %list_tag_base_slot_base3436 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3437 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3436, i64 %96
  %list_tag_base3438 = load ptr, ptr %list_tag_base_slot3437, align 8
  %list_tag_ptr3439 = getelementptr inbounds i32, ptr %list_tag_base3438, i64 %100
  %list_value3440 = load double, ptr %list_value_ptr3435, align 8
  %list_tag3441 = load i32, ptr %list_tag_ptr3439, align 4
  %list_length_ptr_base3443 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3444 = getelementptr inbounds i32, ptr %list_length_ptr_base3443, i64 %99
  %list_len3445 = load i32, ptr %list_length_ptr3444, align 4
  %list_capacity_ptr_base3447 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3448 = getelementptr inbounds i32, ptr %list_capacity_ptr_base3447, i64 %99
  %list_capacity3449 = load i32, ptr %list_capacity_ptr3448, align 4
  %list_needs_growth3450.not = icmp ult i32 %list_len3445, %list_capacity3449
  br i1 %list_needs_growth3450.not, label %list_grow_after3452, label %list_grow3451

list_copy_after3427:                              ; preds = %list_grow_after3452, %list_table_grow_after3395
  %putchar5938 = tail call i32 @putchar(i32 91)
  %list_length_ptr_base3520 = load ptr, ptr @pyib_list_lengths, align 8
  %101 = sext i32 %list_id3390 to i64
  %list_length_ptr3521 = getelementptr inbounds i32, ptr %list_length_ptr_base3520, i64 %101
  %list_len3522 = load i32, ptr %list_length_ptr3521, align 4
  %print_list_keep_going35286188.not = icmp eq i32 %list_len3522, 0
  br i1 %print_list_keep_going35286188.not, label %print_list_after3526, label %print_list_value3532.peel

print_list_value3532.peel:                        ; preds = %list_copy_after3427
  %list_value_base_slot_base3535.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3536.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3535.peel, i64 %101
  %list_value_base3537.peel = load ptr, ptr %list_value_base_slot3536.peel, align 8
  %list_value3543.peel = load double, ptr %list_value_base3537.peel, align 8
  %print_inline_number_call3545.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value3543.peel)
  %print_list_keep_going3528.peel.not = icmp eq i32 %list_len3522, 1
  br i1 %print_list_keep_going3528.peel.not, label %print_list_after3526, label %print_list_body3525

list_grow3451:                                    ; preds = %list_copy_body3426
  %list_capacity_doubled3453 = shl i32 %list_capacity3449, 1
  %list_required_capacity3454 = add i32 %list_len3445, 1
  %list_new_capacity3456 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3453, i32 %list_required_capacity3454)
  %list_value_bytes3457 = shl i32 %list_new_capacity3456, 3
  %list_tag_bytes3458 = shl i32 %list_new_capacity3456, 2
  %list_value_base_slot3460 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3432, i64 %99
  %list_tag_base_slot3462 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3436, i64 %99
  %old_list_values3463 = load ptr, ptr %list_value_base_slot3460, align 8
  %old_list_tags3464 = load ptr, ptr %list_tag_base_slot3462, align 8
  %new_list_values3465 = tail call ptr @realloc(ptr %old_list_values3463, i32 %list_value_bytes3457)
  %new_list_tags3466 = tail call ptr @realloc(ptr %old_list_tags3464, i32 %list_tag_bytes3458)
  store ptr %new_list_values3465, ptr %list_value_base_slot3460, align 8
  store ptr %new_list_tags3466, ptr %list_tag_base_slot3462, align 8
  store i32 %list_new_capacity3456, ptr %list_capacity_ptr3448, align 4
  br label %list_grow_after3452

list_grow_after3452:                              ; preds = %list_grow3451, %list_copy_body3426
  %list_value_base_slot_base3468 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3469 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3468, i64 %99
  %list_value_base3470 = load ptr, ptr %list_value_base_slot3469, align 8
  %102 = sext i32 %list_len3445 to i64
  %list_value_ptr3471 = getelementptr inbounds double, ptr %list_value_base3470, i64 %102
  %list_tag_base_slot_base3472 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3473 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3472, i64 %99
  %list_tag_base3474 = load ptr, ptr %list_tag_base_slot3473, align 8
  %list_tag_ptr3475 = getelementptr inbounds i32, ptr %list_tag_base3474, i64 %102
  store double %list_value3440, ptr %list_value_ptr3471, align 8
  store i32 %list_tag3441, ptr %list_tag_ptr3475, align 4
  %list_len_inc3476 = add i32 %list_len3445, 1
  store i32 %list_len_inc3476, ptr %list_length_ptr3444, align 4
  %list_copy_next3478 = add nuw i32 %storemerge59376187, 1
  %list_copy_keep_going3429 = icmp ult i32 %list_copy_next3478, %list_len3423
  br i1 %list_copy_keep_going3429, label %list_copy_body3426, label %list_copy_after3427

print_list_body3525:                              ; preds = %print_list_value3532.peel, %print_list_body3525
  %storemerge59396189 = phi i32 [ %print_list_next3547, %print_list_body3525 ], [ 1, %print_list_value3532.peel ]
  %print_list_comma_call3533 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base3535 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3536 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3535, i64 %101
  %list_value_base3537 = load ptr, ptr %list_value_base_slot3536, align 8
  %103 = sext i32 %storemerge59396189 to i64
  %list_value_ptr3538 = getelementptr inbounds double, ptr %list_value_base3537, i64 %103
  %list_value3543 = load double, ptr %list_value_ptr3538, align 8
  %print_inline_number_call3545 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value3543)
  %print_list_next3547 = add nuw i32 %storemerge59396189, 1
  %print_list_keep_going3528 = icmp ult i32 %print_list_next3547, %list_len3522
  br i1 %print_list_keep_going3528, label %print_list_body3525, label %print_list_after3526, !llvm.loop !16

print_list_after3526:                             ; preds = %print_list_body3525, %print_list_value3532.peel, %list_copy_after3427
  %puts5940 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  %dict_length_ptr_base3672 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr3673 = getelementptr inbounds i32, ptr %dict_length_ptr_base3672, i64 %4
  %dict_len3674 = load i32, ptr %dict_length_ptr3673, align 4
  %dict_find_keep_going36816192.not = icmp eq i32 %dict_len3674, 0
  br i1 %dict_find_keep_going36816192.not, label %dict_find_after3679, label %dict_find_body3678.lr.ph

dict_find_body3678.lr.ph:                         ; preds = %print_list_after3526
  %dict_key_values_slot_base3685 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot3686 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base3685, i64 %4
  %dict_key_values_base3687 = load ptr, ptr %dict_key_values_slot3686, align 8
  %dict_key_tags_slot_base3690 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot3691 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base3690, i64 %4
  %dict_key_tags_base3692 = load ptr, ptr %dict_key_tags_slot3691, align 8
  %xtraiter17 = and i32 %dict_len3674, 1
  %104 = icmp eq i32 %dict_len3674, 1
  br i1 %104, label %dict_find_after3679.loopexit.unr-lcssa, label %dict_find_body3678.lr.ph.new

dict_find_body3678.lr.ph.new:                     ; preds = %dict_find_body3678.lr.ph
  %unroll_iter21 = and i32 %dict_len3674, -2
  br label %dict_find_body3678

dict_find_body3678:                               ; preds = %dict_find_body3678, %dict_find_body3678.lr.ph.new
  %dict_find_next370161906194 = phi i32 [ 0, %dict_find_body3678.lr.ph.new ], [ %dict_find_next3701.1, %dict_find_body3678 ]
  %dict_find_next_result369961916193 = phi i32 [ -1, %dict_find_body3678.lr.ph.new ], [ %dict_find_next_result3699.1, %dict_find_body3678 ]
  %niter22 = phi i32 [ 0, %dict_find_body3678.lr.ph.new ], [ %niter22.next.1, %dict_find_body3678 ]
  %dict_find_not_found_yet3684 = icmp eq i32 %dict_find_next_result369961916193, -1
  %105 = sext i32 %dict_find_next370161906194 to i64
  %dict_key_value_ptr3688 = getelementptr inbounds double, ptr %dict_key_values_base3687, i64 %105
  %dict_key_value3689 = load double, ptr %dict_key_value_ptr3688, align 8
  %dict_key_tag_ptr3693 = getelementptr inbounds i32, ptr %dict_key_tags_base3692, i64 %105
  %dict_key_tag3694 = load i32, ptr %dict_key_tag_ptr3693, align 4
  %value_tag_eq3695 = icmp eq i32 %dict_key_tag3694, 0
  %value_eq3696 = fcmp oeq double %dict_key_value3689, 2.000000e+00
  %runtime_eq3697 = and i1 %value_eq3696, %value_tag_eq3695
  %dict_find_should_store3698 = and i1 %dict_find_not_found_yet3684, %runtime_eq3697
  %dict_find_next_result3699 = select i1 %dict_find_should_store3698, i32 %dict_find_next370161906194, i32 %dict_find_next_result369961916193
  %dict_find_next3701 = or disjoint i32 %dict_find_next370161906194, 1
  %dict_find_not_found_yet3684.1 = icmp eq i32 %dict_find_next_result3699, -1
  %106 = sext i32 %dict_find_next3701 to i64
  %dict_key_value_ptr3688.1 = getelementptr inbounds double, ptr %dict_key_values_base3687, i64 %106
  %dict_key_value3689.1 = load double, ptr %dict_key_value_ptr3688.1, align 8
  %dict_key_tag_ptr3693.1 = getelementptr inbounds i32, ptr %dict_key_tags_base3692, i64 %106
  %dict_key_tag3694.1 = load i32, ptr %dict_key_tag_ptr3693.1, align 4
  %value_tag_eq3695.1 = icmp eq i32 %dict_key_tag3694.1, 0
  %value_eq3696.1 = fcmp oeq double %dict_key_value3689.1, 2.000000e+00
  %runtime_eq3697.1 = and i1 %value_eq3696.1, %value_tag_eq3695.1
  %dict_find_should_store3698.1 = and i1 %dict_find_not_found_yet3684.1, %runtime_eq3697.1
  %dict_find_next_result3699.1 = select i1 %dict_find_should_store3698.1, i32 %dict_find_next3701, i32 %dict_find_next_result3699
  %dict_find_next3701.1 = add nuw i32 %dict_find_next370161906194, 2
  %niter22.next.1 = add i32 %niter22, 2
  %niter22.ncmp.1.not = icmp eq i32 %niter22.next.1, %unroll_iter21
  br i1 %niter22.ncmp.1.not, label %dict_find_after3679.loopexit.unr-lcssa, label %dict_find_body3678

dict_find_after3679.loopexit.unr-lcssa:           ; preds = %dict_find_body3678, %dict_find_body3678.lr.ph
  %dict_find_next_result3699.lcssa.ph = phi i32 [ undef, %dict_find_body3678.lr.ph ], [ %dict_find_next_result3699.1, %dict_find_body3678 ]
  %dict_find_next370161906194.unr = phi i32 [ 0, %dict_find_body3678.lr.ph ], [ %dict_find_next3701.1, %dict_find_body3678 ]
  %dict_find_next_result369961916193.unr = phi i32 [ -1, %dict_find_body3678.lr.ph ], [ %dict_find_next_result3699.1, %dict_find_body3678 ]
  %lcmp.mod19.not = icmp eq i32 %xtraiter17, 0
  br i1 %lcmp.mod19.not, label %dict_find_after3679, label %dict_find_body3678.epil

dict_find_body3678.epil:                          ; preds = %dict_find_after3679.loopexit.unr-lcssa
  %dict_find_not_found_yet3684.epil = icmp eq i32 %dict_find_next_result369961916193.unr, -1
  %107 = sext i32 %dict_find_next370161906194.unr to i64
  %dict_key_value_ptr3688.epil = getelementptr inbounds double, ptr %dict_key_values_base3687, i64 %107
  %dict_key_value3689.epil = load double, ptr %dict_key_value_ptr3688.epil, align 8
  %dict_key_tag_ptr3693.epil = getelementptr inbounds i32, ptr %dict_key_tags_base3692, i64 %107
  %dict_key_tag3694.epil = load i32, ptr %dict_key_tag_ptr3693.epil, align 4
  %value_tag_eq3695.epil = icmp eq i32 %dict_key_tag3694.epil, 0
  %value_eq3696.epil = fcmp oeq double %dict_key_value3689.epil, 2.000000e+00
  %runtime_eq3697.epil = and i1 %value_eq3696.epil, %value_tag_eq3695.epil
  %dict_find_should_store3698.epil = and i1 %dict_find_not_found_yet3684.epil, %runtime_eq3697.epil
  %dict_find_next_result3699.epil = select i1 %dict_find_should_store3698.epil, i32 %dict_find_next370161906194.unr, i32 %dict_find_next_result369961916193.unr
  br label %dict_find_after3679

dict_find_after3679:                              ; preds = %dict_find_body3678.epil, %dict_find_after3679.loopexit.unr-lcssa, %print_list_after3526
  %dict_find_next_result36996191.lcssa = phi i32 [ -1, %print_list_after3526 ], [ %dict_find_next_result3699.lcssa.ph, %dict_find_after3679.loopexit.unr-lcssa ], [ %dict_find_next_result3699.epil, %dict_find_body3678.epil ]
  %dict_get_not_found = icmp eq i32 %dict_find_next_result36996191.lcssa, -1
  %dict_get_index = select i1 %dict_get_not_found, i32 0, i32 %dict_find_next_result36996191.lcssa
  %dict_values_slot_base3703 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot3704 = getelementptr inbounds ptr, ptr %dict_values_slot_base3703, i64 %4
  %dict_values_base3705 = load ptr, ptr %dict_values_slot3704, align 8
  %108 = sext i32 %dict_get_index to i64
  %dict_value_ptr3706 = getelementptr inbounds double, ptr %dict_values_base3705, i64 %108
  %dict_iter_value3707 = load double, ptr %dict_value_ptr3706, align 8
  %dict_value_tags_slot_base3708 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot3709 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base3708, i64 %4
  %dict_value_tags_base3710 = load ptr, ptr %dict_value_tags_slot3709, align 8
  %dict_value_tag_ptr3711 = getelementptr inbounds i32, ptr %dict_value_tags_base3710, i64 %108
  %dict_iter_value_tag3712 = load i32, ptr %dict_value_tag_ptr3711, align 4
  %dict_get_value = select i1 %dict_get_not_found, double 0.000000e+00, double %dict_iter_value3707
  %dict_get_tag = select i1 %dict_get_not_found, i32 10, i32 %dict_iter_value_tag3712
  switch i32 %dict_get_tag, label %print_number3729 [
    i32 1, label %print_bool3723
    i32 5, label %print_list3725
    i32 7, label %print_tuple3726
    i32 6, label %print_dict3727
    i32 4, label %print_string3724
    i32 10, label %print_none3728
  ]

print_bool3723:                                   ; preds = %dict_find_after3679
  %bool_true3742 = fcmp ueq double %dict_get_value, 0.000000e+00
  br i1 %bool_true3742, label %print_false3744, label %print_true3743

print_string3724:                                 ; preds = %dict_find_after3679
  %string_id3747 = fptoui double %dict_get_value to i32
  %string_ptrs_base3748 = load ptr, ptr @pyib_string_ptrs, align 8
  %109 = sext i32 %string_id3747 to i64
  %string_ptr_slot3749 = getelementptr inbounds ptr, ptr %string_ptrs_base3748, i64 %109
  %string_ptr3750 = load ptr, ptr %string_ptr_slot3749, align 8
  %puts5942 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3750)
  br label %print_after3730

print_list3725:                                   ; preds = %dict_find_after3679
  %putchar5950 = tail call i32 @putchar(i32 91)
  %list_len_id3753 = fptoui double %dict_get_value to i32
  %list_length_ptr_base3754 = load ptr, ptr @pyib_list_lengths, align 8
  %110 = sext i32 %list_len_id3753 to i64
  %list_length_ptr3755 = getelementptr inbounds i32, ptr %list_length_ptr_base3754, i64 %110
  %list_len3756 = load i32, ptr %list_length_ptr3755, align 4
  %print_list_keep_going37626203.not = icmp eq i32 %list_len3756, 0
  br i1 %print_list_keep_going37626203.not, label %print_list_after3760, label %print_list_value3766.peel

print_list_value3766.peel:                        ; preds = %print_list3725
  %list_value_base_slot_base3769.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3770.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3769.peel, i64 %110
  %list_value_base3771.peel = load ptr, ptr %list_value_base_slot3770.peel, align 8
  %list_value3777.peel = load double, ptr %list_value_base3771.peel, align 8
  %print_inline_number_call3779.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value3777.peel)
  %print_list_keep_going3762.peel.not = icmp eq i32 %list_len3756, 1
  br i1 %print_list_keep_going3762.peel.not, label %print_list_after3760, label %print_list_body3759

print_tuple3726:                                  ; preds = %dict_find_after3679
  %putchar5946 = tail call i32 @putchar(i32 40)
  %list_len_id3784 = fptoui double %dict_get_value to i32
  %list_length_ptr_base3785 = load ptr, ptr @pyib_list_lengths, align 8
  %111 = sext i32 %list_len_id3784 to i64
  %list_length_ptr3786 = getelementptr inbounds i32, ptr %list_length_ptr_base3785, i64 %111
  %list_len3787 = load i32, ptr %list_length_ptr3786, align 4
  %cond6355 = icmp eq i32 %list_len3787, 0
  br i1 %cond6355, label %print_tuple_close3814, label %print_list_value3797.peel

print_list_value3797.peel:                        ; preds = %print_tuple3726
  %list_value_base_slot_base3800.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3801.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base3800.peel, i64 %111
  %list_value_base3802.peel = load ptr, ptr %list_value_base_slot3801.peel, align 8
  %list_value3808.peel = load double, ptr %list_value_base3802.peel, align 8
  %print_inline_number_call3810.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value3808.peel)
  %cond6356 = icmp eq i32 %list_len3787, 1
  br i1 %cond6356, label %print_tuple_single_comma3813, label %print_list_body3790

print_dict3727:                                   ; preds = %dict_find_after3679
  %putchar5943 = tail call i32 @putchar(i32 123)
  %dict_len_id3819 = fptoui double %dict_get_value to i32
  %dict_length_ptr_base3820 = load ptr, ptr @pyib_dict_lengths, align 8
  %112 = sext i32 %dict_len_id3819 to i64
  %dict_length_ptr3821 = getelementptr inbounds i32, ptr %dict_length_ptr_base3820, i64 %112
  %dict_len3822 = load i32, ptr %dict_length_ptr3821, align 4
  %print_dict_keep_going38296197.not = icmp eq i32 %dict_len3822, 0
  br i1 %print_dict_keep_going38296197.not, label %print_dict_after3827, label %print_dict_value3833.peel

print_dict_value3833.peel:                        ; preds = %print_dict3727
  %dict_key_values_slot_base3835.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot3836.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base3835.peel, i64 %112
  %dict_key_values_base3837.peel = load ptr, ptr %dict_key_values_slot3836.peel, align 8
  %print_dict_key3839.peel = load double, ptr %dict_key_values_base3837.peel, align 8
  %dict_values_slot_base3845.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot3846.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base3845.peel, i64 %112
  %dict_values_base3847.peel = load ptr, ptr %dict_values_slot3846.peel, align 8
  %print_dict_value3849.peel = load double, ptr %dict_values_base3847.peel, align 8
  %print_inline_number_call3855.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key3839.peel)
  %print_dict_colon3856.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call3857.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value3849.peel)
  %print_dict_keep_going3829.peel.not = icmp eq i32 %dict_len3822, 1
  br i1 %print_dict_keep_going3829.peel.not, label %print_dict_after3827, label %print_dict_body3826

print_none3728:                                   ; preds = %dict_find_after3679
  %puts5941 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after3730

print_number3729:                                 ; preds = %dict_find_after3679
  %print_number_call3862 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %dict_get_value)
  br label %print_after3730

print_after3730:                                  ; preds = %print_number3729, %print_none3728, %print_dict_after3827, %print_tuple_close3814, %print_list_after3760, %print_string3724, %print_false3744, %print_true3743
  %dict_length_ptr_base3907 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr3908 = getelementptr inbounds i32, ptr %dict_length_ptr_base3907, i64 %4
  %dict_len3909 = load i32, ptr %dict_length_ptr3908, align 4
  %dict_find_keep_going39166208.not = icmp eq i32 %dict_len3909, 0
  br i1 %dict_find_keep_going39166208.not, label %dict_find_after3914, label %dict_find_body3913.lr.ph

dict_find_body3913.lr.ph:                         ; preds = %print_after3730
  %dict_key_values_slot_base3920 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot3921 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base3920, i64 %4
  %dict_key_values_base3922 = load ptr, ptr %dict_key_values_slot3921, align 8
  %dict_key_tags_slot_base3925 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot3926 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base3925, i64 %4
  %dict_key_tags_base3927 = load ptr, ptr %dict_key_tags_slot3926, align 8
  %xtraiter23 = and i32 %dict_len3909, 1
  %113 = icmp eq i32 %dict_len3909, 1
  br i1 %113, label %dict_find_after3914.loopexit.unr-lcssa, label %dict_find_body3913.lr.ph.new

dict_find_body3913.lr.ph.new:                     ; preds = %dict_find_body3913.lr.ph
  %unroll_iter27 = and i32 %dict_len3909, -2
  br label %dict_find_body3913

print_true3743:                                   ; preds = %print_bool3723
  %puts5954 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after3730

print_false3744:                                  ; preds = %print_bool3723
  %puts5953 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after3730

print_list_body3759:                              ; preds = %print_list_value3766.peel, %print_list_body3759
  %storemerge59516204 = phi i32 [ %print_list_next3781, %print_list_body3759 ], [ 1, %print_list_value3766.peel ]
  %print_list_comma_call3767 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base3769 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3770 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3769, i64 %110
  %list_value_base3771 = load ptr, ptr %list_value_base_slot3770, align 8
  %114 = sext i32 %storemerge59516204 to i64
  %list_value_ptr3772 = getelementptr inbounds double, ptr %list_value_base3771, i64 %114
  %list_value3777 = load double, ptr %list_value_ptr3772, align 8
  %print_inline_number_call3779 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value3777)
  %print_list_next3781 = add nuw i32 %storemerge59516204, 1
  %print_list_keep_going3762 = icmp ult i32 %print_list_next3781, %list_len3756
  br i1 %print_list_keep_going3762, label %print_list_body3759, label %print_list_after3760, !llvm.loop !17

print_list_after3760:                             ; preds = %print_list_body3759, %print_list_value3766.peel, %print_list3725
  %puts5952 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after3730

print_list_body3790:                              ; preds = %print_list_value3797.peel, %print_list_body3790
  %storemerge59476201 = phi i32 [ %print_list_next3812, %print_list_body3790 ], [ 1, %print_list_value3797.peel ]
  %print_list_comma_call3798 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base3800 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3801 = getelementptr inbounds ptr, ptr %list_value_base_slot_base3800, i64 %111
  %list_value_base3802 = load ptr, ptr %list_value_base_slot3801, align 8
  %115 = sext i32 %storemerge59476201 to i64
  %list_value_ptr3803 = getelementptr inbounds double, ptr %list_value_base3802, i64 %115
  %list_value3808 = load double, ptr %list_value_ptr3803, align 8
  %print_inline_number_call3810 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value3808)
  %print_list_next3812 = add nuw i32 %storemerge59476201, 1
  %print_list_keep_going3793 = icmp ult i32 %print_list_next3812, %list_len3787
  br i1 %print_list_keep_going3793, label %print_list_body3790, label %print_tuple_close3814, !llvm.loop !18

print_tuple_single_comma3813:                     ; preds = %print_list_value3797.peel
  %putchar5948 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3814

print_tuple_close3814:                            ; preds = %print_list_body3790, %print_tuple3726, %print_tuple_single_comma3813
  %puts5949 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after3730

print_dict_body3826:                              ; preds = %print_dict_value3833.peel, %print_dict_body3826
  %storemerge59446198 = phi i32 [ %print_dict_next3859, %print_dict_body3826 ], [ 1, %print_dict_value3833.peel ]
  %print_dict_comma_call3834 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base3835 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot3836 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base3835, i64 %112
  %dict_key_values_base3837 = load ptr, ptr %dict_key_values_slot3836, align 8
  %116 = sext i32 %storemerge59446198 to i64
  %dict_key_value_ptr3838 = getelementptr inbounds double, ptr %dict_key_values_base3837, i64 %116
  %print_dict_key3839 = load double, ptr %dict_key_value_ptr3838, align 8
  %dict_values_slot_base3845 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot3846 = getelementptr inbounds ptr, ptr %dict_values_slot_base3845, i64 %112
  %dict_values_base3847 = load ptr, ptr %dict_values_slot3846, align 8
  %dict_value_ptr3848 = getelementptr inbounds double, ptr %dict_values_base3847, i64 %116
  %print_dict_value3849 = load double, ptr %dict_value_ptr3848, align 8
  %print_inline_number_call3855 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key3839)
  %print_dict_colon3856 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call3857 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value3849)
  %print_dict_next3859 = add nuw i32 %storemerge59446198, 1
  %print_dict_keep_going3829 = icmp ult i32 %print_dict_next3859, %dict_len3822
  br i1 %print_dict_keep_going3829, label %print_dict_body3826, label %print_dict_after3827, !llvm.loop !19

print_dict_after3827:                             ; preds = %print_dict_body3826, %print_dict_value3833.peel, %print_dict3727
  %puts5945 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after3730

dict_find_body3913:                               ; preds = %dict_find_body3913, %dict_find_body3913.lr.ph.new
  %dict_find_next393662066210 = phi i32 [ 0, %dict_find_body3913.lr.ph.new ], [ %dict_find_next3936.1, %dict_find_body3913 ]
  %dict_find_next_result393462076209 = phi i32 [ -1, %dict_find_body3913.lr.ph.new ], [ %dict_find_next_result3934.1, %dict_find_body3913 ]
  %niter28 = phi i32 [ 0, %dict_find_body3913.lr.ph.new ], [ %niter28.next.1, %dict_find_body3913 ]
  %dict_find_not_found_yet3919 = icmp eq i32 %dict_find_next_result393462076209, -1
  %117 = sext i32 %dict_find_next393662066210 to i64
  %dict_key_value_ptr3923 = getelementptr inbounds double, ptr %dict_key_values_base3922, i64 %117
  %dict_key_value3924 = load double, ptr %dict_key_value_ptr3923, align 8
  %dict_key_tag_ptr3928 = getelementptr inbounds i32, ptr %dict_key_tags_base3927, i64 %117
  %dict_key_tag3929 = load i32, ptr %dict_key_tag_ptr3928, align 4
  %value_tag_eq3930 = icmp eq i32 %dict_key_tag3929, 0
  %value_eq3931 = fcmp oeq double %dict_key_value3924, 9.900000e+01
  %runtime_eq3932 = and i1 %value_eq3931, %value_tag_eq3930
  %dict_find_should_store3933 = and i1 %dict_find_not_found_yet3919, %runtime_eq3932
  %dict_find_next_result3934 = select i1 %dict_find_should_store3933, i32 %dict_find_next393662066210, i32 %dict_find_next_result393462076209
  %dict_find_next3936 = or disjoint i32 %dict_find_next393662066210, 1
  %dict_find_not_found_yet3919.1 = icmp eq i32 %dict_find_next_result3934, -1
  %118 = sext i32 %dict_find_next3936 to i64
  %dict_key_value_ptr3923.1 = getelementptr inbounds double, ptr %dict_key_values_base3922, i64 %118
  %dict_key_value3924.1 = load double, ptr %dict_key_value_ptr3923.1, align 8
  %dict_key_tag_ptr3928.1 = getelementptr inbounds i32, ptr %dict_key_tags_base3927, i64 %118
  %dict_key_tag3929.1 = load i32, ptr %dict_key_tag_ptr3928.1, align 4
  %value_tag_eq3930.1 = icmp eq i32 %dict_key_tag3929.1, 0
  %value_eq3931.1 = fcmp oeq double %dict_key_value3924.1, 9.900000e+01
  %runtime_eq3932.1 = and i1 %value_eq3931.1, %value_tag_eq3930.1
  %dict_find_should_store3933.1 = and i1 %dict_find_not_found_yet3919.1, %runtime_eq3932.1
  %dict_find_next_result3934.1 = select i1 %dict_find_should_store3933.1, i32 %dict_find_next3936, i32 %dict_find_next_result3934
  %dict_find_next3936.1 = add nuw i32 %dict_find_next393662066210, 2
  %niter28.next.1 = add i32 %niter28, 2
  %niter28.ncmp.1.not = icmp eq i32 %niter28.next.1, %unroll_iter27
  br i1 %niter28.ncmp.1.not, label %dict_find_after3914.loopexit.unr-lcssa, label %dict_find_body3913

dict_find_after3914.loopexit.unr-lcssa:           ; preds = %dict_find_body3913, %dict_find_body3913.lr.ph
  %dict_find_next_result3934.lcssa.ph = phi i32 [ undef, %dict_find_body3913.lr.ph ], [ %dict_find_next_result3934.1, %dict_find_body3913 ]
  %dict_find_next393662066210.unr = phi i32 [ 0, %dict_find_body3913.lr.ph ], [ %dict_find_next3936.1, %dict_find_body3913 ]
  %dict_find_next_result393462076209.unr = phi i32 [ -1, %dict_find_body3913.lr.ph ], [ %dict_find_next_result3934.1, %dict_find_body3913 ]
  %lcmp.mod25.not = icmp eq i32 %xtraiter23, 0
  br i1 %lcmp.mod25.not, label %dict_find_after3914, label %dict_find_body3913.epil

dict_find_body3913.epil:                          ; preds = %dict_find_after3914.loopexit.unr-lcssa
  %dict_find_not_found_yet3919.epil = icmp eq i32 %dict_find_next_result393462076209.unr, -1
  %119 = sext i32 %dict_find_next393662066210.unr to i64
  %dict_key_value_ptr3923.epil = getelementptr inbounds double, ptr %dict_key_values_base3922, i64 %119
  %dict_key_value3924.epil = load double, ptr %dict_key_value_ptr3923.epil, align 8
  %dict_key_tag_ptr3928.epil = getelementptr inbounds i32, ptr %dict_key_tags_base3927, i64 %119
  %dict_key_tag3929.epil = load i32, ptr %dict_key_tag_ptr3928.epil, align 4
  %value_tag_eq3930.epil = icmp eq i32 %dict_key_tag3929.epil, 0
  %value_eq3931.epil = fcmp oeq double %dict_key_value3924.epil, 9.900000e+01
  %runtime_eq3932.epil = and i1 %value_eq3931.epil, %value_tag_eq3930.epil
  %dict_find_should_store3933.epil = and i1 %dict_find_not_found_yet3919.epil, %runtime_eq3932.epil
  %dict_find_next_result3934.epil = select i1 %dict_find_should_store3933.epil, i32 %dict_find_next393662066210.unr, i32 %dict_find_next_result393462076209.unr
  br label %dict_find_after3914

dict_find_after3914:                              ; preds = %dict_find_body3913.epil, %dict_find_after3914.loopexit.unr-lcssa, %print_after3730
  %dict_find_next_result39346207.lcssa = phi i32 [ -1, %print_after3730 ], [ %dict_find_next_result3934.lcssa.ph, %dict_find_after3914.loopexit.unr-lcssa ], [ %dict_find_next_result3934.epil, %dict_find_body3913.epil ]
  %dict_get_not_found3938 = icmp eq i32 %dict_find_next_result39346207.lcssa, -1
  %dict_get_index3939 = select i1 %dict_get_not_found3938, i32 0, i32 %dict_find_next_result39346207.lcssa
  %dict_values_slot_base3940 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot3941 = getelementptr inbounds ptr, ptr %dict_values_slot_base3940, i64 %4
  %dict_values_base3942 = load ptr, ptr %dict_values_slot3941, align 8
  %120 = sext i32 %dict_get_index3939 to i64
  %dict_value_ptr3943 = getelementptr inbounds double, ptr %dict_values_base3942, i64 %120
  %dict_iter_value3944 = load double, ptr %dict_value_ptr3943, align 8
  %dict_value_tags_slot_base3945 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot3946 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base3945, i64 %4
  %dict_value_tags_base3947 = load ptr, ptr %dict_value_tags_slot3946, align 8
  %dict_value_tag_ptr3948 = getelementptr inbounds i32, ptr %dict_value_tags_base3947, i64 %120
  %dict_iter_value_tag3949 = load i32, ptr %dict_value_tag_ptr3948, align 4
  %dict_get_value3950 = select i1 %dict_get_not_found3938, double 0.000000e+00, double %dict_iter_value3944
  %dict_get_tag3951 = select i1 %dict_get_not_found3938, i32 10, i32 %dict_iter_value_tag3949
  switch i32 %dict_get_tag3951, label %print_number3968 [
    i32 1, label %print_bool3962
    i32 5, label %print_list3964
    i32 7, label %print_tuple3965
    i32 6, label %print_dict3966
    i32 4, label %print_string3963
    i32 10, label %print_none3967
  ]

print_bool3962:                                   ; preds = %dict_find_after3914
  %bool_true3981 = fcmp ueq double %dict_get_value3950, 0.000000e+00
  br i1 %bool_true3981, label %print_false3983, label %print_true3982

print_string3963:                                 ; preds = %dict_find_after3914
  %string_id3986 = fptoui double %dict_get_value3950 to i32
  %string_ptrs_base3987 = load ptr, ptr @pyib_string_ptrs, align 8
  %121 = sext i32 %string_id3986 to i64
  %string_ptr_slot3988 = getelementptr inbounds ptr, ptr %string_ptrs_base3987, i64 %121
  %string_ptr3989 = load ptr, ptr %string_ptr_slot3988, align 8
  %puts5956 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3989)
  br label %print_after3969

print_list3964:                                   ; preds = %dict_find_after3914
  %putchar5964 = tail call i32 @putchar(i32 91)
  %list_len_id3992 = fptoui double %dict_get_value3950 to i32
  %list_length_ptr_base3993 = load ptr, ptr @pyib_list_lengths, align 8
  %122 = sext i32 %list_len_id3992 to i64
  %list_length_ptr3994 = getelementptr inbounds i32, ptr %list_length_ptr_base3993, i64 %122
  %list_len3995 = load i32, ptr %list_length_ptr3994, align 4
  %print_list_keep_going40016219.not = icmp eq i32 %list_len3995, 0
  br i1 %print_list_keep_going40016219.not, label %print_list_after3999, label %print_list_value4005.peel

print_list_value4005.peel:                        ; preds = %print_list3964
  %list_value_base_slot_base4008.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4009.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4008.peel, i64 %122
  %list_value_base4010.peel = load ptr, ptr %list_value_base_slot4009.peel, align 8
  %list_value4016.peel = load double, ptr %list_value_base4010.peel, align 8
  %print_inline_number_call4018.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4016.peel)
  %print_list_keep_going4001.peel.not = icmp eq i32 %list_len3995, 1
  br i1 %print_list_keep_going4001.peel.not, label %print_list_after3999, label %print_list_body3998

print_tuple3965:                                  ; preds = %dict_find_after3914
  %putchar5960 = tail call i32 @putchar(i32 40)
  %list_len_id4023 = fptoui double %dict_get_value3950 to i32
  %list_length_ptr_base4024 = load ptr, ptr @pyib_list_lengths, align 8
  %123 = sext i32 %list_len_id4023 to i64
  %list_length_ptr4025 = getelementptr inbounds i32, ptr %list_length_ptr_base4024, i64 %123
  %list_len4026 = load i32, ptr %list_length_ptr4025, align 4
  %cond6357 = icmp eq i32 %list_len4026, 0
  br i1 %cond6357, label %print_tuple_close4053, label %print_list_value4036.peel

print_list_value4036.peel:                        ; preds = %print_tuple3965
  %list_value_base_slot_base4039.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4040.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4039.peel, i64 %123
  %list_value_base4041.peel = load ptr, ptr %list_value_base_slot4040.peel, align 8
  %list_value4047.peel = load double, ptr %list_value_base4041.peel, align 8
  %print_inline_number_call4049.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4047.peel)
  %cond6358 = icmp eq i32 %list_len4026, 1
  br i1 %cond6358, label %print_tuple_single_comma4052, label %print_list_body4029

print_dict3966:                                   ; preds = %dict_find_after3914
  %putchar5957 = tail call i32 @putchar(i32 123)
  %dict_len_id4058 = fptoui double %dict_get_value3950 to i32
  %dict_length_ptr_base4059 = load ptr, ptr @pyib_dict_lengths, align 8
  %124 = sext i32 %dict_len_id4058 to i64
  %dict_length_ptr4060 = getelementptr inbounds i32, ptr %dict_length_ptr_base4059, i64 %124
  %dict_len4061 = load i32, ptr %dict_length_ptr4060, align 4
  %print_dict_keep_going40686213.not = icmp eq i32 %dict_len4061, 0
  br i1 %print_dict_keep_going40686213.not, label %print_dict_after4066, label %print_dict_value4072.peel

print_dict_value4072.peel:                        ; preds = %print_dict3966
  %dict_key_values_slot_base4074.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4075.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4074.peel, i64 %124
  %dict_key_values_base4076.peel = load ptr, ptr %dict_key_values_slot4075.peel, align 8
  %print_dict_key4078.peel = load double, ptr %dict_key_values_base4076.peel, align 8
  %dict_values_slot_base4084.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4085.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base4084.peel, i64 %124
  %dict_values_base4086.peel = load ptr, ptr %dict_values_slot4085.peel, align 8
  %print_dict_value4088.peel = load double, ptr %dict_values_base4086.peel, align 8
  %print_inline_number_call4094.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key4078.peel)
  %print_dict_colon4095.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call4096.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value4088.peel)
  %print_dict_keep_going4068.peel.not = icmp eq i32 %dict_len4061, 1
  br i1 %print_dict_keep_going4068.peel.not, label %print_dict_after4066, label %print_dict_body4065

print_none3967:                                   ; preds = %dict_find_after3914
  %puts5955 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after3969

print_number3968:                                 ; preds = %dict_find_after3914
  %print_number_call4101 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %dict_get_value3950)
  br label %print_after3969

print_after3969:                                  ; preds = %print_number3968, %print_none3967, %print_dict_after4066, %print_tuple_close4053, %print_list_after3999, %print_string3963, %print_false3983, %print_true3982
  %dict_length_ptr_base4156 = load ptr, ptr @pyib_dict_lengths, align 8
  %125 = sext i32 %dict_id to i64
  %dict_length_ptr4157 = getelementptr inbounds i32, ptr %dict_length_ptr_base4156, i64 %125
  %dict_len4158 = load i32, ptr %dict_length_ptr4157, align 4
  %dict_find_keep_going41656224.not = icmp eq i32 %dict_len4158, 0
  br i1 %dict_find_keep_going41656224.not, label %dict_find_after4163, label %dict_find_body4162.lr.ph

dict_find_body4162.lr.ph:                         ; preds = %print_after3969
  %dict_key_values_slot_base4169 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4170 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4169, i64 %125
  %dict_key_values_base4171 = load ptr, ptr %dict_key_values_slot4170, align 8
  %dict_key_tags_slot_base4174 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot4175 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base4174, i64 %125
  %dict_key_tags_base4176 = load ptr, ptr %dict_key_tags_slot4175, align 8
  %xtraiter29 = and i32 %dict_len4158, 1
  %126 = icmp eq i32 %dict_len4158, 1
  br i1 %126, label %dict_find_after4163.loopexit.unr-lcssa, label %dict_find_body4162.lr.ph.new

dict_find_body4162.lr.ph.new:                     ; preds = %dict_find_body4162.lr.ph
  %unroll_iter33 = and i32 %dict_len4158, -2
  br label %dict_find_body4162

print_true3982:                                   ; preds = %print_bool3962
  %puts5968 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after3969

print_false3983:                                  ; preds = %print_bool3962
  %puts5967 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after3969

print_list_body3998:                              ; preds = %print_list_value4005.peel, %print_list_body3998
  %storemerge59656220 = phi i32 [ %print_list_next4020, %print_list_body3998 ], [ 1, %print_list_value4005.peel ]
  %print_list_comma_call4006 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base4008 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4009 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4008, i64 %122
  %list_value_base4010 = load ptr, ptr %list_value_base_slot4009, align 8
  %127 = sext i32 %storemerge59656220 to i64
  %list_value_ptr4011 = getelementptr inbounds double, ptr %list_value_base4010, i64 %127
  %list_value4016 = load double, ptr %list_value_ptr4011, align 8
  %print_inline_number_call4018 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4016)
  %print_list_next4020 = add nuw i32 %storemerge59656220, 1
  %print_list_keep_going4001 = icmp ult i32 %print_list_next4020, %list_len3995
  br i1 %print_list_keep_going4001, label %print_list_body3998, label %print_list_after3999, !llvm.loop !20

print_list_after3999:                             ; preds = %print_list_body3998, %print_list_value4005.peel, %print_list3964
  %puts5966 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after3969

print_list_body4029:                              ; preds = %print_list_value4036.peel, %print_list_body4029
  %storemerge59616217 = phi i32 [ %print_list_next4051, %print_list_body4029 ], [ 1, %print_list_value4036.peel ]
  %print_list_comma_call4037 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base4039 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4040 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4039, i64 %123
  %list_value_base4041 = load ptr, ptr %list_value_base_slot4040, align 8
  %128 = sext i32 %storemerge59616217 to i64
  %list_value_ptr4042 = getelementptr inbounds double, ptr %list_value_base4041, i64 %128
  %list_value4047 = load double, ptr %list_value_ptr4042, align 8
  %print_inline_number_call4049 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4047)
  %print_list_next4051 = add nuw i32 %storemerge59616217, 1
  %print_list_keep_going4032 = icmp ult i32 %print_list_next4051, %list_len4026
  br i1 %print_list_keep_going4032, label %print_list_body4029, label %print_tuple_close4053, !llvm.loop !21

print_tuple_single_comma4052:                     ; preds = %print_list_value4036.peel
  %putchar5962 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4053

print_tuple_close4053:                            ; preds = %print_list_body4029, %print_tuple3965, %print_tuple_single_comma4052
  %puts5963 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after3969

print_dict_body4065:                              ; preds = %print_dict_value4072.peel, %print_dict_body4065
  %storemerge59586214 = phi i32 [ %print_dict_next4098, %print_dict_body4065 ], [ 1, %print_dict_value4072.peel ]
  %print_dict_comma_call4073 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base4074 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4075 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4074, i64 %124
  %dict_key_values_base4076 = load ptr, ptr %dict_key_values_slot4075, align 8
  %129 = sext i32 %storemerge59586214 to i64
  %dict_key_value_ptr4077 = getelementptr inbounds double, ptr %dict_key_values_base4076, i64 %129
  %print_dict_key4078 = load double, ptr %dict_key_value_ptr4077, align 8
  %dict_values_slot_base4084 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4085 = getelementptr inbounds ptr, ptr %dict_values_slot_base4084, i64 %124
  %dict_values_base4086 = load ptr, ptr %dict_values_slot4085, align 8
  %dict_value_ptr4087 = getelementptr inbounds double, ptr %dict_values_base4086, i64 %129
  %print_dict_value4088 = load double, ptr %dict_value_ptr4087, align 8
  %print_inline_number_call4094 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key4078)
  %print_dict_colon4095 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call4096 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value4088)
  %print_dict_next4098 = add nuw i32 %storemerge59586214, 1
  %print_dict_keep_going4068 = icmp ult i32 %print_dict_next4098, %dict_len4061
  br i1 %print_dict_keep_going4068, label %print_dict_body4065, label %print_dict_after4066, !llvm.loop !22

print_dict_after4066:                             ; preds = %print_dict_body4065, %print_dict_value4072.peel, %print_dict3966
  %puts5959 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after3969

dict_find_body4162:                               ; preds = %dict_find_body4162, %dict_find_body4162.lr.ph.new
  %dict_find_next418562226226 = phi i32 [ 0, %dict_find_body4162.lr.ph.new ], [ %dict_find_next4185.1, %dict_find_body4162 ]
  %dict_find_next_result418362236225 = phi i32 [ -1, %dict_find_body4162.lr.ph.new ], [ %dict_find_next_result4183.1, %dict_find_body4162 ]
  %niter34 = phi i32 [ 0, %dict_find_body4162.lr.ph.new ], [ %niter34.next.1, %dict_find_body4162 ]
  %dict_find_not_found_yet4168 = icmp eq i32 %dict_find_next_result418362236225, -1
  %130 = sext i32 %dict_find_next418562226226 to i64
  %dict_key_value_ptr4172 = getelementptr inbounds double, ptr %dict_key_values_base4171, i64 %130
  %dict_key_value4173 = load double, ptr %dict_key_value_ptr4172, align 8
  %dict_key_tag_ptr4177 = getelementptr inbounds i32, ptr %dict_key_tags_base4176, i64 %130
  %dict_key_tag4178 = load i32, ptr %dict_key_tag_ptr4177, align 4
  %value_tag_eq4179 = icmp eq i32 %dict_key_tag4178, 0
  %value_eq4180 = fcmp oeq double %dict_key_value4173, 9.900000e+01
  %runtime_eq4181 = and i1 %value_eq4180, %value_tag_eq4179
  %dict_find_should_store4182 = and i1 %dict_find_not_found_yet4168, %runtime_eq4181
  %dict_find_next_result4183 = select i1 %dict_find_should_store4182, i32 %dict_find_next418562226226, i32 %dict_find_next_result418362236225
  %dict_find_next4185 = or disjoint i32 %dict_find_next418562226226, 1
  %dict_find_not_found_yet4168.1 = icmp eq i32 %dict_find_next_result4183, -1
  %131 = sext i32 %dict_find_next4185 to i64
  %dict_key_value_ptr4172.1 = getelementptr inbounds double, ptr %dict_key_values_base4171, i64 %131
  %dict_key_value4173.1 = load double, ptr %dict_key_value_ptr4172.1, align 8
  %dict_key_tag_ptr4177.1 = getelementptr inbounds i32, ptr %dict_key_tags_base4176, i64 %131
  %dict_key_tag4178.1 = load i32, ptr %dict_key_tag_ptr4177.1, align 4
  %value_tag_eq4179.1 = icmp eq i32 %dict_key_tag4178.1, 0
  %value_eq4180.1 = fcmp oeq double %dict_key_value4173.1, 9.900000e+01
  %runtime_eq4181.1 = and i1 %value_eq4180.1, %value_tag_eq4179.1
  %dict_find_should_store4182.1 = and i1 %dict_find_not_found_yet4168.1, %runtime_eq4181.1
  %dict_find_next_result4183.1 = select i1 %dict_find_should_store4182.1, i32 %dict_find_next4185, i32 %dict_find_next_result4183
  %dict_find_next4185.1 = add nuw i32 %dict_find_next418562226226, 2
  %niter34.next.1 = add i32 %niter34, 2
  %niter34.ncmp.1.not = icmp eq i32 %niter34.next.1, %unroll_iter33
  br i1 %niter34.ncmp.1.not, label %dict_find_after4163.loopexit.unr-lcssa, label %dict_find_body4162

dict_find_after4163.loopexit.unr-lcssa:           ; preds = %dict_find_body4162, %dict_find_body4162.lr.ph
  %dict_find_next_result4183.lcssa.ph = phi i32 [ undef, %dict_find_body4162.lr.ph ], [ %dict_find_next_result4183.1, %dict_find_body4162 ]
  %dict_find_next418562226226.unr = phi i32 [ 0, %dict_find_body4162.lr.ph ], [ %dict_find_next4185.1, %dict_find_body4162 ]
  %dict_find_next_result418362236225.unr = phi i32 [ -1, %dict_find_body4162.lr.ph ], [ %dict_find_next_result4183.1, %dict_find_body4162 ]
  %lcmp.mod31.not = icmp eq i32 %xtraiter29, 0
  br i1 %lcmp.mod31.not, label %dict_find_after4163, label %dict_find_body4162.epil

dict_find_body4162.epil:                          ; preds = %dict_find_after4163.loopexit.unr-lcssa
  %dict_find_not_found_yet4168.epil = icmp eq i32 %dict_find_next_result418362236225.unr, -1
  %132 = sext i32 %dict_find_next418562226226.unr to i64
  %dict_key_value_ptr4172.epil = getelementptr inbounds double, ptr %dict_key_values_base4171, i64 %132
  %dict_key_value4173.epil = load double, ptr %dict_key_value_ptr4172.epil, align 8
  %dict_key_tag_ptr4177.epil = getelementptr inbounds i32, ptr %dict_key_tags_base4176, i64 %132
  %dict_key_tag4178.epil = load i32, ptr %dict_key_tag_ptr4177.epil, align 4
  %value_tag_eq4179.epil = icmp eq i32 %dict_key_tag4178.epil, 0
  %value_eq4180.epil = fcmp oeq double %dict_key_value4173.epil, 9.900000e+01
  %runtime_eq4181.epil = and i1 %value_eq4180.epil, %value_tag_eq4179.epil
  %dict_find_should_store4182.epil = and i1 %dict_find_not_found_yet4168.epil, %runtime_eq4181.epil
  %dict_find_next_result4183.epil = select i1 %dict_find_should_store4182.epil, i32 %dict_find_next418562226226.unr, i32 %dict_find_next_result418362236225.unr
  br label %dict_find_after4163

dict_find_after4163:                              ; preds = %dict_find_body4162.epil, %dict_find_after4163.loopexit.unr-lcssa, %print_after3969
  %dict_find_next_result41836223.lcssa = phi i32 [ -1, %print_after3969 ], [ %dict_find_next_result4183.lcssa.ph, %dict_find_after4163.loopexit.unr-lcssa ], [ %dict_find_next_result4183.epil, %dict_find_body4162.epil ]
  %dict_get_not_found4187 = icmp eq i32 %dict_find_next_result41836223.lcssa, -1
  %dict_get_index4188 = select i1 %dict_get_not_found4187, i32 0, i32 %dict_find_next_result41836223.lcssa
  %dict_values_slot_base4189 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4190 = getelementptr inbounds ptr, ptr %dict_values_slot_base4189, i64 %125
  %dict_values_base4191 = load ptr, ptr %dict_values_slot4190, align 8
  %133 = sext i32 %dict_get_index4188 to i64
  %dict_value_ptr4192 = getelementptr inbounds double, ptr %dict_values_base4191, i64 %133
  %dict_iter_value4193 = load double, ptr %dict_value_ptr4192, align 8
  %dict_value_tags_slot_base4194 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot4195 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base4194, i64 %125
  %dict_value_tags_base4196 = load ptr, ptr %dict_value_tags_slot4195, align 8
  %dict_value_tag_ptr4197 = getelementptr inbounds i32, ptr %dict_value_tags_base4196, i64 %133
  %dict_iter_value_tag4198 = load i32, ptr %dict_value_tag_ptr4197, align 4
  %dict_get_value4199 = select i1 %dict_get_not_found4187, double -1.000000e+00, double %dict_iter_value4193
  %dict_get_tag4200 = select i1 %dict_get_not_found4187, i32 0, i32 %dict_iter_value_tag4198
  switch i32 %dict_get_tag4200, label %print_number4217 [
    i32 1, label %print_bool4211
    i32 5, label %print_list4213
    i32 7, label %print_tuple4214
    i32 6, label %print_dict4215
    i32 4, label %print_string4212
    i32 10, label %print_none4216
  ]

print_bool4211:                                   ; preds = %dict_find_after4163
  %bool_true4230 = fcmp ueq double %dict_get_value4199, 0.000000e+00
  br i1 %bool_true4230, label %print_false4232, label %print_true4231

print_string4212:                                 ; preds = %dict_find_after4163
  %string_id4235 = fptoui double %dict_get_value4199 to i32
  %string_ptrs_base4236 = load ptr, ptr @pyib_string_ptrs, align 8
  %134 = sext i32 %string_id4235 to i64
  %string_ptr_slot4237 = getelementptr inbounds ptr, ptr %string_ptrs_base4236, i64 %134
  %string_ptr4238 = load ptr, ptr %string_ptr_slot4237, align 8
  %puts5970 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr4238)
  br label %print_after4218

print_list4213:                                   ; preds = %dict_find_after4163
  %putchar5978 = tail call i32 @putchar(i32 91)
  %list_len_id4241 = fptoui double %dict_get_value4199 to i32
  %list_length_ptr_base4242 = load ptr, ptr @pyib_list_lengths, align 8
  %135 = sext i32 %list_len_id4241 to i64
  %list_length_ptr4243 = getelementptr inbounds i32, ptr %list_length_ptr_base4242, i64 %135
  %list_len4244 = load i32, ptr %list_length_ptr4243, align 4
  %print_list_keep_going42506235.not = icmp eq i32 %list_len4244, 0
  br i1 %print_list_keep_going42506235.not, label %print_list_after4248, label %print_list_value4254.peel

print_list_value4254.peel:                        ; preds = %print_list4213
  %list_value_base_slot_base4257.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4258.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4257.peel, i64 %135
  %list_value_base4259.peel = load ptr, ptr %list_value_base_slot4258.peel, align 8
  %list_value4265.peel = load double, ptr %list_value_base4259.peel, align 8
  %print_inline_number_call4267.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4265.peel)
  %print_list_keep_going4250.peel.not = icmp eq i32 %list_len4244, 1
  br i1 %print_list_keep_going4250.peel.not, label %print_list_after4248, label %print_list_body4247

print_tuple4214:                                  ; preds = %dict_find_after4163
  %putchar5974 = tail call i32 @putchar(i32 40)
  %list_len_id4272 = fptoui double %dict_get_value4199 to i32
  %list_length_ptr_base4273 = load ptr, ptr @pyib_list_lengths, align 8
  %136 = sext i32 %list_len_id4272 to i64
  %list_length_ptr4274 = getelementptr inbounds i32, ptr %list_length_ptr_base4273, i64 %136
  %list_len4275 = load i32, ptr %list_length_ptr4274, align 4
  %cond6359 = icmp eq i32 %list_len4275, 0
  br i1 %cond6359, label %print_tuple_close4302, label %print_list_value4285.peel

print_list_value4285.peel:                        ; preds = %print_tuple4214
  %list_value_base_slot_base4288.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4289.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4288.peel, i64 %136
  %list_value_base4290.peel = load ptr, ptr %list_value_base_slot4289.peel, align 8
  %list_value4296.peel = load double, ptr %list_value_base4290.peel, align 8
  %print_inline_number_call4298.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4296.peel)
  %cond6360 = icmp eq i32 %list_len4275, 1
  br i1 %cond6360, label %print_tuple_single_comma4301, label %print_list_body4278

print_dict4215:                                   ; preds = %dict_find_after4163
  %putchar5971 = tail call i32 @putchar(i32 123)
  %dict_len_id4307 = fptoui double %dict_get_value4199 to i32
  %dict_length_ptr_base4308 = load ptr, ptr @pyib_dict_lengths, align 8
  %137 = sext i32 %dict_len_id4307 to i64
  %dict_length_ptr4309 = getelementptr inbounds i32, ptr %dict_length_ptr_base4308, i64 %137
  %dict_len4310 = load i32, ptr %dict_length_ptr4309, align 4
  %print_dict_keep_going43176229.not = icmp eq i32 %dict_len4310, 0
  br i1 %print_dict_keep_going43176229.not, label %print_dict_after4315, label %print_dict_value4321.peel

print_dict_value4321.peel:                        ; preds = %print_dict4215
  %dict_key_values_slot_base4323.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4324.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4323.peel, i64 %137
  %dict_key_values_base4325.peel = load ptr, ptr %dict_key_values_slot4324.peel, align 8
  %print_dict_key4327.peel = load double, ptr %dict_key_values_base4325.peel, align 8
  %dict_values_slot_base4333.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4334.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base4333.peel, i64 %137
  %dict_values_base4335.peel = load ptr, ptr %dict_values_slot4334.peel, align 8
  %print_dict_value4337.peel = load double, ptr %dict_values_base4335.peel, align 8
  %print_inline_number_call4343.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key4327.peel)
  %print_dict_colon4344.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call4345.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value4337.peel)
  %print_dict_keep_going4317.peel.not = icmp eq i32 %dict_len4310, 1
  br i1 %print_dict_keep_going4317.peel.not, label %print_dict_after4315, label %print_dict_body4314

print_none4216:                                   ; preds = %dict_find_after4163
  %puts5969 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after4218

print_number4217:                                 ; preds = %dict_find_after4163
  %print_number_call4350 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %dict_get_value4199)
  br label %print_after4218

print_after4218:                                  ; preds = %print_number4217, %print_none4216, %print_dict_after4315, %print_tuple_close4302, %print_list_after4248, %print_string4212, %print_false4232, %print_true4231
  %dict_length_ptr_base4405 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr4406 = getelementptr inbounds i32, ptr %dict_length_ptr_base4405, i64 %4
  %dict_len4407 = load i32, ptr %dict_length_ptr4406, align 4
  %dict_find_keep_going44146240.not = icmp eq i32 %dict_len4407, 0
  br i1 %dict_find_keep_going44146240.not, label %dict_find_after4412, label %dict_find_body4411.lr.ph

dict_find_body4411.lr.ph:                         ; preds = %print_after4218
  %dict_key_values_slot_base4418 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4419 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4418, i64 %4
  %dict_key_values_base4420 = load ptr, ptr %dict_key_values_slot4419, align 8
  %dict_key_tags_slot_base4423 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot4424 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base4423, i64 %4
  %dict_key_tags_base4425 = load ptr, ptr %dict_key_tags_slot4424, align 8
  %xtraiter35 = and i32 %dict_len4407, 1
  %138 = icmp eq i32 %dict_len4407, 1
  br i1 %138, label %dict_find_after4412.loopexit.unr-lcssa, label %dict_find_body4411.lr.ph.new

dict_find_body4411.lr.ph.new:                     ; preds = %dict_find_body4411.lr.ph
  %unroll_iter39 = and i32 %dict_len4407, -2
  br label %dict_find_body4411

print_true4231:                                   ; preds = %print_bool4211
  %puts5982 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after4218

print_false4232:                                  ; preds = %print_bool4211
  %puts5981 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after4218

print_list_body4247:                              ; preds = %print_list_value4254.peel, %print_list_body4247
  %storemerge59796236 = phi i32 [ %print_list_next4269, %print_list_body4247 ], [ 1, %print_list_value4254.peel ]
  %print_list_comma_call4255 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base4257 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4258 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4257, i64 %135
  %list_value_base4259 = load ptr, ptr %list_value_base_slot4258, align 8
  %139 = sext i32 %storemerge59796236 to i64
  %list_value_ptr4260 = getelementptr inbounds double, ptr %list_value_base4259, i64 %139
  %list_value4265 = load double, ptr %list_value_ptr4260, align 8
  %print_inline_number_call4267 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4265)
  %print_list_next4269 = add nuw i32 %storemerge59796236, 1
  %print_list_keep_going4250 = icmp ult i32 %print_list_next4269, %list_len4244
  br i1 %print_list_keep_going4250, label %print_list_body4247, label %print_list_after4248, !llvm.loop !23

print_list_after4248:                             ; preds = %print_list_body4247, %print_list_value4254.peel, %print_list4213
  %puts5980 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after4218

print_list_body4278:                              ; preds = %print_list_value4285.peel, %print_list_body4278
  %storemerge59756233 = phi i32 [ %print_list_next4300, %print_list_body4278 ], [ 1, %print_list_value4285.peel ]
  %print_list_comma_call4286 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base4288 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4289 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4288, i64 %136
  %list_value_base4290 = load ptr, ptr %list_value_base_slot4289, align 8
  %140 = sext i32 %storemerge59756233 to i64
  %list_value_ptr4291 = getelementptr inbounds double, ptr %list_value_base4290, i64 %140
  %list_value4296 = load double, ptr %list_value_ptr4291, align 8
  %print_inline_number_call4298 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4296)
  %print_list_next4300 = add nuw i32 %storemerge59756233, 1
  %print_list_keep_going4281 = icmp ult i32 %print_list_next4300, %list_len4275
  br i1 %print_list_keep_going4281, label %print_list_body4278, label %print_tuple_close4302, !llvm.loop !24

print_tuple_single_comma4301:                     ; preds = %print_list_value4285.peel
  %putchar5976 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4302

print_tuple_close4302:                            ; preds = %print_list_body4278, %print_tuple4214, %print_tuple_single_comma4301
  %puts5977 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after4218

print_dict_body4314:                              ; preds = %print_dict_value4321.peel, %print_dict_body4314
  %storemerge59726230 = phi i32 [ %print_dict_next4347, %print_dict_body4314 ], [ 1, %print_dict_value4321.peel ]
  %print_dict_comma_call4322 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base4323 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4324 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4323, i64 %137
  %dict_key_values_base4325 = load ptr, ptr %dict_key_values_slot4324, align 8
  %141 = sext i32 %storemerge59726230 to i64
  %dict_key_value_ptr4326 = getelementptr inbounds double, ptr %dict_key_values_base4325, i64 %141
  %print_dict_key4327 = load double, ptr %dict_key_value_ptr4326, align 8
  %dict_values_slot_base4333 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4334 = getelementptr inbounds ptr, ptr %dict_values_slot_base4333, i64 %137
  %dict_values_base4335 = load ptr, ptr %dict_values_slot4334, align 8
  %dict_value_ptr4336 = getelementptr inbounds double, ptr %dict_values_base4335, i64 %141
  %print_dict_value4337 = load double, ptr %dict_value_ptr4336, align 8
  %print_inline_number_call4343 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key4327)
  %print_dict_colon4344 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call4345 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value4337)
  %print_dict_next4347 = add nuw i32 %storemerge59726230, 1
  %print_dict_keep_going4317 = icmp ult i32 %print_dict_next4347, %dict_len4310
  br i1 %print_dict_keep_going4317, label %print_dict_body4314, label %print_dict_after4315, !llvm.loop !25

print_dict_after4315:                             ; preds = %print_dict_body4314, %print_dict_value4321.peel, %print_dict4215
  %puts5973 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after4218

dict_find_body4411:                               ; preds = %dict_find_body4411, %dict_find_body4411.lr.ph.new
  %dict_find_next443462386242 = phi i32 [ 0, %dict_find_body4411.lr.ph.new ], [ %dict_find_next4434.1, %dict_find_body4411 ]
  %dict_find_next_result443262396241 = phi i32 [ -1, %dict_find_body4411.lr.ph.new ], [ %dict_find_next_result4432.1, %dict_find_body4411 ]
  %niter40 = phi i32 [ 0, %dict_find_body4411.lr.ph.new ], [ %niter40.next.1, %dict_find_body4411 ]
  %dict_find_not_found_yet4417 = icmp eq i32 %dict_find_next_result443262396241, -1
  %142 = sext i32 %dict_find_next443462386242 to i64
  %dict_key_value_ptr4421 = getelementptr inbounds double, ptr %dict_key_values_base4420, i64 %142
  %dict_key_value4422 = load double, ptr %dict_key_value_ptr4421, align 8
  %dict_key_tag_ptr4426 = getelementptr inbounds i32, ptr %dict_key_tags_base4425, i64 %142
  %dict_key_tag4427 = load i32, ptr %dict_key_tag_ptr4426, align 4
  %value_tag_eq4428 = icmp eq i32 %dict_key_tag4427, 0
  %value_eq4429 = fcmp oeq double %dict_key_value4422, 1.000000e+00
  %runtime_eq4430 = and i1 %value_eq4429, %value_tag_eq4428
  %dict_find_should_store4431 = and i1 %dict_find_not_found_yet4417, %runtime_eq4430
  %dict_find_next_result4432 = select i1 %dict_find_should_store4431, i32 %dict_find_next443462386242, i32 %dict_find_next_result443262396241
  %dict_find_next4434 = or disjoint i32 %dict_find_next443462386242, 1
  %dict_find_not_found_yet4417.1 = icmp eq i32 %dict_find_next_result4432, -1
  %143 = sext i32 %dict_find_next4434 to i64
  %dict_key_value_ptr4421.1 = getelementptr inbounds double, ptr %dict_key_values_base4420, i64 %143
  %dict_key_value4422.1 = load double, ptr %dict_key_value_ptr4421.1, align 8
  %dict_key_tag_ptr4426.1 = getelementptr inbounds i32, ptr %dict_key_tags_base4425, i64 %143
  %dict_key_tag4427.1 = load i32, ptr %dict_key_tag_ptr4426.1, align 4
  %value_tag_eq4428.1 = icmp eq i32 %dict_key_tag4427.1, 0
  %value_eq4429.1 = fcmp oeq double %dict_key_value4422.1, 1.000000e+00
  %runtime_eq4430.1 = and i1 %value_eq4429.1, %value_tag_eq4428.1
  %dict_find_should_store4431.1 = and i1 %dict_find_not_found_yet4417.1, %runtime_eq4430.1
  %dict_find_next_result4432.1 = select i1 %dict_find_should_store4431.1, i32 %dict_find_next4434, i32 %dict_find_next_result4432
  %dict_find_next4434.1 = add nuw i32 %dict_find_next443462386242, 2
  %niter40.next.1 = add i32 %niter40, 2
  %niter40.ncmp.1.not = icmp eq i32 %niter40.next.1, %unroll_iter39
  br i1 %niter40.ncmp.1.not, label %dict_find_after4412.loopexit.unr-lcssa, label %dict_find_body4411

dict_find_after4412.loopexit.unr-lcssa:           ; preds = %dict_find_body4411, %dict_find_body4411.lr.ph
  %dict_find_next_result4432.lcssa.ph = phi i32 [ undef, %dict_find_body4411.lr.ph ], [ %dict_find_next_result4432.1, %dict_find_body4411 ]
  %dict_find_next443462386242.unr = phi i32 [ 0, %dict_find_body4411.lr.ph ], [ %dict_find_next4434.1, %dict_find_body4411 ]
  %dict_find_next_result443262396241.unr = phi i32 [ -1, %dict_find_body4411.lr.ph ], [ %dict_find_next_result4432.1, %dict_find_body4411 ]
  %lcmp.mod37.not = icmp eq i32 %xtraiter35, 0
  br i1 %lcmp.mod37.not, label %dict_find_after4412, label %dict_find_body4411.epil

dict_find_body4411.epil:                          ; preds = %dict_find_after4412.loopexit.unr-lcssa
  %dict_find_not_found_yet4417.epil = icmp eq i32 %dict_find_next_result443262396241.unr, -1
  %144 = sext i32 %dict_find_next443462386242.unr to i64
  %dict_key_value_ptr4421.epil = getelementptr inbounds double, ptr %dict_key_values_base4420, i64 %144
  %dict_key_value4422.epil = load double, ptr %dict_key_value_ptr4421.epil, align 8
  %dict_key_tag_ptr4426.epil = getelementptr inbounds i32, ptr %dict_key_tags_base4425, i64 %144
  %dict_key_tag4427.epil = load i32, ptr %dict_key_tag_ptr4426.epil, align 4
  %value_tag_eq4428.epil = icmp eq i32 %dict_key_tag4427.epil, 0
  %value_eq4429.epil = fcmp oeq double %dict_key_value4422.epil, 1.000000e+00
  %runtime_eq4430.epil = and i1 %value_eq4429.epil, %value_tag_eq4428.epil
  %dict_find_should_store4431.epil = and i1 %dict_find_not_found_yet4417.epil, %runtime_eq4430.epil
  %dict_find_next_result4432.epil = select i1 %dict_find_should_store4431.epil, i32 %dict_find_next443462386242.unr, i32 %dict_find_next_result443262396241.unr
  br label %dict_find_after4412

dict_find_after4412:                              ; preds = %dict_find_body4411.epil, %dict_find_after4412.loopexit.unr-lcssa, %print_after4218
  %dict_find_next_result44326239.lcssa = phi i32 [ -1, %print_after4218 ], [ %dict_find_next_result4432.lcssa.ph, %dict_find_after4412.loopexit.unr-lcssa ], [ %dict_find_next_result4432.epil, %dict_find_body4411.epil ]
  %dict_get_not_found4436 = icmp eq i32 %dict_find_next_result44326239.lcssa, -1
  %dict_get_index4437 = select i1 %dict_get_not_found4436, i32 0, i32 %dict_find_next_result44326239.lcssa
  %dict_values_slot_base4438 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4439 = getelementptr inbounds ptr, ptr %dict_values_slot_base4438, i64 %4
  %dict_values_base4440 = load ptr, ptr %dict_values_slot4439, align 8
  %145 = sext i32 %dict_get_index4437 to i64
  %dict_value_ptr4441 = getelementptr inbounds double, ptr %dict_values_base4440, i64 %145
  %dict_iter_value4442 = load double, ptr %dict_value_ptr4441, align 8
  %dict_value_tags_slot_base4443 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot4444 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base4443, i64 %4
  %dict_value_tags_base4445 = load ptr, ptr %dict_value_tags_slot4444, align 8
  %dict_value_tag_ptr4446 = getelementptr inbounds i32, ptr %dict_value_tags_base4445, i64 %145
  %dict_iter_value_tag4447 = load i32, ptr %dict_value_tag_ptr4446, align 4
  %dict_get_value4448 = select i1 %dict_get_not_found4436, double -1.000000e+00, double %dict_iter_value4442
  %dict_get_tag4449 = select i1 %dict_get_not_found4436, i32 0, i32 %dict_iter_value_tag4447
  switch i32 %dict_get_tag4449, label %print_number4466 [
    i32 1, label %print_bool4460
    i32 5, label %print_list4462
    i32 7, label %print_tuple4463
    i32 6, label %print_dict4464
    i32 4, label %print_string4461
    i32 10, label %print_none4465
  ]

print_bool4460:                                   ; preds = %dict_find_after4412
  %bool_true4479 = fcmp ueq double %dict_get_value4448, 0.000000e+00
  br i1 %bool_true4479, label %print_false4481, label %print_true4480

print_string4461:                                 ; preds = %dict_find_after4412
  %string_id4484 = fptoui double %dict_get_value4448 to i32
  %string_ptrs_base4485 = load ptr, ptr @pyib_string_ptrs, align 8
  %146 = sext i32 %string_id4484 to i64
  %string_ptr_slot4486 = getelementptr inbounds ptr, ptr %string_ptrs_base4485, i64 %146
  %string_ptr4487 = load ptr, ptr %string_ptr_slot4486, align 8
  %puts5984 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr4487)
  br label %print_after4467

print_list4462:                                   ; preds = %dict_find_after4412
  %putchar5992 = tail call i32 @putchar(i32 91)
  %list_len_id4490 = fptoui double %dict_get_value4448 to i32
  %list_length_ptr_base4491 = load ptr, ptr @pyib_list_lengths, align 8
  %147 = sext i32 %list_len_id4490 to i64
  %list_length_ptr4492 = getelementptr inbounds i32, ptr %list_length_ptr_base4491, i64 %147
  %list_len4493 = load i32, ptr %list_length_ptr4492, align 4
  %print_list_keep_going44996251.not = icmp eq i32 %list_len4493, 0
  br i1 %print_list_keep_going44996251.not, label %print_list_after4497, label %print_list_value4503.peel

print_list_value4503.peel:                        ; preds = %print_list4462
  %list_value_base_slot_base4506.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4507.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4506.peel, i64 %147
  %list_value_base4508.peel = load ptr, ptr %list_value_base_slot4507.peel, align 8
  %list_value4514.peel = load double, ptr %list_value_base4508.peel, align 8
  %print_inline_number_call4516.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4514.peel)
  %print_list_keep_going4499.peel.not = icmp eq i32 %list_len4493, 1
  br i1 %print_list_keep_going4499.peel.not, label %print_list_after4497, label %print_list_body4496

print_tuple4463:                                  ; preds = %dict_find_after4412
  %putchar5988 = tail call i32 @putchar(i32 40)
  %list_len_id4521 = fptoui double %dict_get_value4448 to i32
  %list_length_ptr_base4522 = load ptr, ptr @pyib_list_lengths, align 8
  %148 = sext i32 %list_len_id4521 to i64
  %list_length_ptr4523 = getelementptr inbounds i32, ptr %list_length_ptr_base4522, i64 %148
  %list_len4524 = load i32, ptr %list_length_ptr4523, align 4
  %cond6361 = icmp eq i32 %list_len4524, 0
  br i1 %cond6361, label %print_tuple_close4551, label %print_list_value4534.peel

print_list_value4534.peel:                        ; preds = %print_tuple4463
  %list_value_base_slot_base4537.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4538.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base4537.peel, i64 %148
  %list_value_base4539.peel = load ptr, ptr %list_value_base_slot4538.peel, align 8
  %list_value4545.peel = load double, ptr %list_value_base4539.peel, align 8
  %print_inline_number_call4547.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4545.peel)
  %cond6362 = icmp eq i32 %list_len4524, 1
  br i1 %cond6362, label %print_tuple_single_comma4550, label %print_list_body4527

print_dict4464:                                   ; preds = %dict_find_after4412
  %putchar5985 = tail call i32 @putchar(i32 123)
  %dict_len_id4556 = fptoui double %dict_get_value4448 to i32
  %dict_length_ptr_base4557 = load ptr, ptr @pyib_dict_lengths, align 8
  %149 = sext i32 %dict_len_id4556 to i64
  %dict_length_ptr4558 = getelementptr inbounds i32, ptr %dict_length_ptr_base4557, i64 %149
  %dict_len4559 = load i32, ptr %dict_length_ptr4558, align 4
  %print_dict_keep_going45666245.not = icmp eq i32 %dict_len4559, 0
  br i1 %print_dict_keep_going45666245.not, label %print_dict_after4564, label %print_dict_value4570.peel

print_dict_value4570.peel:                        ; preds = %print_dict4464
  %dict_key_values_slot_base4572.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4573.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4572.peel, i64 %149
  %dict_key_values_base4574.peel = load ptr, ptr %dict_key_values_slot4573.peel, align 8
  %print_dict_key4576.peel = load double, ptr %dict_key_values_base4574.peel, align 8
  %dict_values_slot_base4582.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4583.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base4582.peel, i64 %149
  %dict_values_base4584.peel = load ptr, ptr %dict_values_slot4583.peel, align 8
  %print_dict_value4586.peel = load double, ptr %dict_values_base4584.peel, align 8
  %print_inline_number_call4592.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key4576.peel)
  %print_dict_colon4593.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call4594.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value4586.peel)
  %print_dict_keep_going4566.peel.not = icmp eq i32 %dict_len4559, 1
  br i1 %print_dict_keep_going4566.peel.not, label %print_dict_after4564, label %print_dict_body4563

print_none4465:                                   ; preds = %dict_find_after4412
  %puts5983 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after4467

print_number4466:                                 ; preds = %dict_find_after4412
  %print_number_call4599 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %dict_get_value4448)
  br label %print_after4467

print_after4467:                                  ; preds = %print_number4466, %print_none4465, %print_dict_after4564, %print_tuple_close4551, %print_list_after4497, %print_string4461, %print_false4481, %print_true4480
  %list_id4618 = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id4619 = add i32 %list_id4618, 1
  store i32 %next_list_id4619, ptr @pyib_next_list_id, align 4
  %list_table_capacity4620 = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth4621.not = icmp ult i32 %list_id4618, %list_table_capacity4620
  br i1 %list_table_needs_growth4621.not, label %list_table_grow_after4623, label %list_table_grow4622

print_true4480:                                   ; preds = %print_bool4460
  %puts5996 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after4467

print_false4481:                                  ; preds = %print_bool4460
  %puts5995 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after4467

print_list_body4496:                              ; preds = %print_list_value4503.peel, %print_list_body4496
  %storemerge59936252 = phi i32 [ %print_list_next4518, %print_list_body4496 ], [ 1, %print_list_value4503.peel ]
  %print_list_comma_call4504 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base4506 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4507 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4506, i64 %147
  %list_value_base4508 = load ptr, ptr %list_value_base_slot4507, align 8
  %150 = sext i32 %storemerge59936252 to i64
  %list_value_ptr4509 = getelementptr inbounds double, ptr %list_value_base4508, i64 %150
  %list_value4514 = load double, ptr %list_value_ptr4509, align 8
  %print_inline_number_call4516 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4514)
  %print_list_next4518 = add nuw i32 %storemerge59936252, 1
  %print_list_keep_going4499 = icmp ult i32 %print_list_next4518, %list_len4493
  br i1 %print_list_keep_going4499, label %print_list_body4496, label %print_list_after4497, !llvm.loop !26

print_list_after4497:                             ; preds = %print_list_body4496, %print_list_value4503.peel, %print_list4462
  %puts5994 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after4467

print_list_body4527:                              ; preds = %print_list_value4534.peel, %print_list_body4527
  %storemerge59896249 = phi i32 [ %print_list_next4549, %print_list_body4527 ], [ 1, %print_list_value4534.peel ]
  %print_list_comma_call4535 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base4537 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4538 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4537, i64 %148
  %list_value_base4539 = load ptr, ptr %list_value_base_slot4538, align 8
  %151 = sext i32 %storemerge59896249 to i64
  %list_value_ptr4540 = getelementptr inbounds double, ptr %list_value_base4539, i64 %151
  %list_value4545 = load double, ptr %list_value_ptr4540, align 8
  %print_inline_number_call4547 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value4545)
  %print_list_next4549 = add nuw i32 %storemerge59896249, 1
  %print_list_keep_going4530 = icmp ult i32 %print_list_next4549, %list_len4524
  br i1 %print_list_keep_going4530, label %print_list_body4527, label %print_tuple_close4551, !llvm.loop !27

print_tuple_single_comma4550:                     ; preds = %print_list_value4534.peel
  %putchar5990 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close4551

print_tuple_close4551:                            ; preds = %print_list_body4527, %print_tuple4463, %print_tuple_single_comma4550
  %puts5991 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after4467

print_dict_body4563:                              ; preds = %print_dict_value4570.peel, %print_dict_body4563
  %storemerge59866246 = phi i32 [ %print_dict_next4596, %print_dict_body4563 ], [ 1, %print_dict_value4570.peel ]
  %print_dict_comma_call4571 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base4572 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4573 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4572, i64 %149
  %dict_key_values_base4574 = load ptr, ptr %dict_key_values_slot4573, align 8
  %152 = sext i32 %storemerge59866246 to i64
  %dict_key_value_ptr4575 = getelementptr inbounds double, ptr %dict_key_values_base4574, i64 %152
  %print_dict_key4576 = load double, ptr %dict_key_value_ptr4575, align 8
  %dict_values_slot_base4582 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4583 = getelementptr inbounds ptr, ptr %dict_values_slot_base4582, i64 %149
  %dict_values_base4584 = load ptr, ptr %dict_values_slot4583, align 8
  %dict_value_ptr4585 = getelementptr inbounds double, ptr %dict_values_base4584, i64 %152
  %print_dict_value4586 = load double, ptr %dict_value_ptr4585, align 8
  %print_inline_number_call4592 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key4576)
  %print_dict_colon4593 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call4594 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value4586)
  %print_dict_next4596 = add nuw i32 %storemerge59866246, 1
  %print_dict_keep_going4566 = icmp ult i32 %print_dict_next4596, %dict_len4559
  br i1 %print_dict_keep_going4566, label %print_dict_body4563, label %print_dict_after4564, !llvm.loop !28

print_dict_after4564:                             ; preds = %print_dict_body4563, %print_dict_value4570.peel, %print_dict4464
  %puts5987 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after4467

list_table_grow4622:                              ; preds = %print_after4467
  %list_table_is_empty4624 = icmp eq i32 %list_table_capacity4620, 0
  %list_table_doubled4625 = shl i32 %list_table_capacity4620, 1
  %list_table_new_capacity4626 = select i1 %list_table_is_empty4624, i32 256, i32 %list_table_doubled4625
  %list_table_ptr_bytes4627 = shl i32 %list_table_new_capacity4626, 3
  %list_table_i32_bytes4628 = shl i32 %list_table_new_capacity4626, 2
  %list_table_old4629 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new4630 = tail call ptr @realloc(ptr %list_table_old4629, i32 %list_table_ptr_bytes4627)
  store ptr %list_table_new4630, ptr @pyib_list_value_ptrs, align 8
  %list_table_old4631 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new4632 = tail call ptr @realloc(ptr %list_table_old4631, i32 %list_table_ptr_bytes4627)
  store ptr %list_table_new4632, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old4633 = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4634 = tail call ptr @realloc(ptr %list_table_old4633, i32 %list_table_i32_bytes4628)
  store ptr %list_table_new4634, ptr @pyib_list_lengths, align 8
  %list_table_old4635 = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new4636 = tail call ptr @realloc(ptr %list_table_old4635, i32 %list_table_i32_bytes4628)
  store ptr %list_table_new4636, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity4626, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after4623

list_table_grow_after4623:                        ; preds = %list_table_grow4622, %print_after4467
  %list_length_ptr_base4637 = load ptr, ptr @pyib_list_lengths, align 8
  %153 = sext i32 %list_id4618 to i64
  %list_length_ptr4638 = getelementptr inbounds i32, ptr %list_length_ptr_base4637, i64 %153
  store i32 0, ptr %list_length_ptr4638, align 4
  %list_capacity_ptr_base4639 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4640 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4639, i64 %153
  store i32 8, ptr %list_capacity_ptr4640, align 4
  %list_values_alloc4641 = tail call ptr @malloc(i32 64)
  %list_tags_alloc4642 = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base4643 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4644 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4643, i64 %153
  %list_tag_base_slot_base4645 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4646 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4645, i64 %153
  store ptr %list_values_alloc4641, ptr %list_value_base_slot4644, align 8
  store ptr %list_tags_alloc4642, ptr %list_tag_base_slot4646, align 8
  %list_length_ptr_base4649 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4650 = getelementptr inbounds i32, ptr %list_length_ptr_base4649, i64 %153
  %list_len4651 = load i32, ptr %list_length_ptr4650, align 4
  %list_capacity_ptr_base4653 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4654 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4653, i64 %153
  %list_capacity4655 = load i32, ptr %list_capacity_ptr4654, align 4
  %list_needs_growth4656.not = icmp ult i32 %list_len4651, %list_capacity4655
  br i1 %list_needs_growth4656.not, label %list_grow_after4658, label %list_grow4657

list_grow4657:                                    ; preds = %list_table_grow_after4623
  %list_capacity_doubled4659 = shl i32 %list_capacity4655, 1
  %list_required_capacity4660 = add i32 %list_len4651, 1
  %list_new_capacity4662 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4659, i32 %list_required_capacity4660)
  %list_value_bytes4663 = shl i32 %list_new_capacity4662, 3
  %list_tag_bytes4664 = shl i32 %list_new_capacity4662, 2
  %list_value_base_slot_base4665 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4666 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4665, i64 %153
  %list_tag_base_slot_base4667 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4668 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4667, i64 %153
  %old_list_values4669 = load ptr, ptr %list_value_base_slot4666, align 8
  %old_list_tags4670 = load ptr, ptr %list_tag_base_slot4668, align 8
  %new_list_values4671 = tail call ptr @realloc(ptr %old_list_values4669, i32 %list_value_bytes4663)
  %new_list_tags4672 = tail call ptr @realloc(ptr %old_list_tags4670, i32 %list_tag_bytes4664)
  store ptr %new_list_values4671, ptr %list_value_base_slot4666, align 8
  store ptr %new_list_tags4672, ptr %list_tag_base_slot4668, align 8
  store i32 %list_new_capacity4662, ptr %list_capacity_ptr4654, align 4
  br label %list_grow_after4658

list_grow_after4658:                              ; preds = %list_grow4657, %list_table_grow_after4623
  %list_value_base_slot_base4674 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4675 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4674, i64 %153
  %list_value_base4676 = load ptr, ptr %list_value_base_slot4675, align 8
  %154 = sext i32 %list_len4651 to i64
  %list_value_ptr4677 = getelementptr inbounds double, ptr %list_value_base4676, i64 %154
  %list_tag_base_slot_base4678 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4679 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4678, i64 %153
  %list_tag_base4680 = load ptr, ptr %list_tag_base_slot4679, align 8
  %list_tag_ptr4681 = getelementptr inbounds i32, ptr %list_tag_base4680, i64 %154
  store double 0.000000e+00, ptr %list_value_ptr4677, align 8
  store i32 4, ptr %list_tag_ptr4681, align 4
  %list_len_inc4682 = add i32 %list_len4651, 1
  store i32 %list_len_inc4682, ptr %list_length_ptr4650, align 4
  %list_length_ptr_base4684 = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4685 = getelementptr inbounds i32, ptr %list_length_ptr_base4684, i64 %153
  %list_len4686 = load i32, ptr %list_length_ptr4685, align 4
  %list_capacity_ptr_base4688 = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr4689 = getelementptr inbounds i32, ptr %list_capacity_ptr_base4688, i64 %153
  %list_capacity4690 = load i32, ptr %list_capacity_ptr4689, align 4
  %list_needs_growth4691.not = icmp ult i32 %list_len4686, %list_capacity4690
  br i1 %list_needs_growth4691.not, label %list_grow_after4693, label %list_grow4692

list_grow4692:                                    ; preds = %list_grow_after4658
  %list_capacity_doubled4694 = shl i32 %list_capacity4690, 1
  %list_required_capacity4695 = add i32 %list_len4686, 1
  %list_new_capacity4697 = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled4694, i32 %list_required_capacity4695)
  %list_value_bytes4698 = shl i32 %list_new_capacity4697, 3
  %list_tag_bytes4699 = shl i32 %list_new_capacity4697, 2
  %list_value_base_slot_base4700 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4701 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4700, i64 %153
  %list_tag_base_slot_base4702 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4703 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4702, i64 %153
  %old_list_values4704 = load ptr, ptr %list_value_base_slot4701, align 8
  %old_list_tags4705 = load ptr, ptr %list_tag_base_slot4703, align 8
  %new_list_values4706 = tail call ptr @realloc(ptr %old_list_values4704, i32 %list_value_bytes4698)
  %new_list_tags4707 = tail call ptr @realloc(ptr %old_list_tags4705, i32 %list_tag_bytes4699)
  store ptr %new_list_values4706, ptr %list_value_base_slot4701, align 8
  store ptr %new_list_tags4707, ptr %list_tag_base_slot4703, align 8
  store i32 %list_new_capacity4697, ptr %list_capacity_ptr4689, align 4
  br label %list_grow_after4693

list_grow_after4693:                              ; preds = %list_grow4692, %list_grow_after4658
  %list_value_base_slot_base4709 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4710 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4709, i64 %153
  %list_value_base4711 = load ptr, ptr %list_value_base_slot4710, align 8
  %155 = sext i32 %list_len4686 to i64
  %list_value_ptr4712 = getelementptr inbounds double, ptr %list_value_base4711, i64 %155
  %list_tag_base_slot_base4713 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4714 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4713, i64 %153
  %list_tag_base4715 = load ptr, ptr %list_tag_base_slot4714, align 8
  %list_tag_ptr4716 = getelementptr inbounds i32, ptr %list_tag_base4715, i64 %155
  store double 1.000000e+00, ptr %list_value_ptr4712, align 8
  store i32 4, ptr %list_tag_ptr4716, align 4
  %list_len_inc4717 = add i32 %list_len4686, 1
  store i32 %list_len_inc4717, ptr %list_length_ptr4685, align 4
  %dict_id4740 = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id4741 = add i32 %dict_id4740, 1
  store i32 %next_dict_id4741, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity4742 = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth4743.not = icmp ult i32 %dict_id4740, %dict_table_capacity4742
  br i1 %dict_table_needs_growth4743.not, label %dict_table_grow_after4745, label %dict_table_grow4744

dict_table_grow4744:                              ; preds = %list_grow_after4693
  %dict_table_is_empty4746 = icmp eq i32 %dict_table_capacity4742, 0
  %dict_table_doubled4747 = shl i32 %dict_table_capacity4742, 1
  %dict_table_new_capacity4748 = select i1 %dict_table_is_empty4746, i32 256, i32 %dict_table_doubled4747
  %dict_table_ptr_bytes4749 = shl i32 %dict_table_new_capacity4748, 3
  %dict_table_i32_bytes4750 = shl i32 %dict_table_new_capacity4748, 2
  %dict_table_old4751 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new4752 = tail call ptr @realloc(ptr %dict_table_old4751, i32 %dict_table_ptr_bytes4749)
  store ptr %dict_table_new4752, ptr @pyib_dict_key_values, align 8
  %dict_table_old4753 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new4754 = tail call ptr @realloc(ptr %dict_table_old4753, i32 %dict_table_ptr_bytes4749)
  store ptr %dict_table_new4754, ptr @pyib_dict_key_tags, align 8
  %dict_table_old4755 = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new4756 = tail call ptr @realloc(ptr %dict_table_old4755, i32 %dict_table_ptr_bytes4749)
  store ptr %dict_table_new4756, ptr @pyib_dict_values, align 8
  %dict_table_old4757 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new4758 = tail call ptr @realloc(ptr %dict_table_old4757, i32 %dict_table_ptr_bytes4749)
  store ptr %dict_table_new4758, ptr @pyib_dict_value_tags, align 8
  %dict_table_old4759 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new4760 = tail call ptr @realloc(ptr %dict_table_old4759, i32 %dict_table_i32_bytes4750)
  store ptr %dict_table_new4760, ptr @pyib_dict_lengths, align 8
  %dict_table_old4761 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new4762 = tail call ptr @realloc(ptr %dict_table_old4761, i32 %dict_table_i32_bytes4750)
  store ptr %dict_table_new4762, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity4748, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after4745

dict_table_grow_after4745:                        ; preds = %dict_table_grow4744, %list_grow_after4693
  %dict_length_ptr_base4763 = load ptr, ptr @pyib_dict_lengths, align 8
  %156 = sext i32 %dict_id4740 to i64
  %dict_length_ptr4764 = getelementptr inbounds i32, ptr %dict_length_ptr_base4763, i64 %156
  store i32 0, ptr %dict_length_ptr4764, align 4
  %dict_capacity_ptr_base4765 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr4766 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base4765, i64 %156
  store i32 8, ptr %dict_capacity_ptr4766, align 4
  %dict_key_values_alloc4767 = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc4768 = tail call ptr @malloc(i32 32)
  %dict_values_alloc4769 = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc4770 = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base4771 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4772 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4771, i64 %156
  store ptr %dict_key_values_alloc4767, ptr %dict_key_values_slot4772, align 8
  %dict_key_tags_slot_base4773 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot4774 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base4773, i64 %156
  store ptr %dict_key_tags_alloc4768, ptr %dict_key_tags_slot4774, align 8
  %dict_values_slot_base4775 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4776 = getelementptr inbounds ptr, ptr %dict_values_slot_base4775, i64 %156
  store ptr %dict_values_alloc4769, ptr %dict_values_slot4776, align 8
  %dict_value_tags_slot_base4777 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot4778 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base4777, i64 %156
  store ptr %dict_value_tags_alloc4770, ptr %dict_value_tags_slot4778, align 8
  %list_value_base_slot_base4781 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4782 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4781, i64 %153
  %list_value_base4783 = load ptr, ptr %list_value_base_slot4782, align 8
  %list_tag_base_slot_base4785 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4786 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4785, i64 %153
  %list_tag_base4787 = load ptr, ptr %list_tag_base_slot4786, align 8
  %list_value4789 = load double, ptr %list_value_base4783, align 8
  %list_tag4790 = load i32, ptr %list_tag_base4787, align 4
  %dict_length_ptr_base4792 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr4793 = getelementptr inbounds i32, ptr %dict_length_ptr_base4792, i64 %156
  %dict_len4794 = load i32, ptr %dict_length_ptr4793, align 4
  %dict_find_keep_going48016256.not = icmp eq i32 %dict_len4794, 0
  br i1 %dict_find_keep_going48016256.not, label %dict_find_after4799, label %dict_find_body4798.lr.ph

dict_find_body4798.lr.ph:                         ; preds = %dict_table_grow_after4745
  %dict_key_values_base4807 = load ptr, ptr %dict_key_values_slot4772, align 8
  %dict_key_tags_base4812 = load ptr, ptr %dict_key_tags_slot4774, align 8
  %xtraiter41 = and i32 %dict_len4794, 1
  %157 = icmp eq i32 %dict_len4794, 1
  br i1 %157, label %dict_find_after4799.loopexit.unr-lcssa, label %dict_find_body4798.lr.ph.new

dict_find_body4798.lr.ph.new:                     ; preds = %dict_find_body4798.lr.ph
  %unroll_iter45 = and i32 %dict_len4794, -2
  br label %dict_find_body4798

dict_find_body4798:                               ; preds = %dict_find_body4798, %dict_find_body4798.lr.ph.new
  %dict_find_next482162546258 = phi i32 [ 0, %dict_find_body4798.lr.ph.new ], [ %dict_find_next4821.1, %dict_find_body4798 ]
  %dict_find_next_result481962556257 = phi i32 [ -1, %dict_find_body4798.lr.ph.new ], [ %dict_find_next_result4819.1, %dict_find_body4798 ]
  %niter46 = phi i32 [ 0, %dict_find_body4798.lr.ph.new ], [ %niter46.next.1, %dict_find_body4798 ]
  %dict_find_not_found_yet4804 = icmp eq i32 %dict_find_next_result481962556257, -1
  %158 = sext i32 %dict_find_next482162546258 to i64
  %dict_key_value_ptr4808 = getelementptr inbounds double, ptr %dict_key_values_base4807, i64 %158
  %dict_key_value4809 = load double, ptr %dict_key_value_ptr4808, align 8
  %dict_key_tag_ptr4813 = getelementptr inbounds i32, ptr %dict_key_tags_base4812, i64 %158
  %dict_key_tag4814 = load i32, ptr %dict_key_tag_ptr4813, align 4
  %value_tag_eq4815 = icmp eq i32 %dict_key_tag4814, %list_tag4790
  %value_eq4816 = fcmp oeq double %dict_key_value4809, %list_value4789
  %runtime_eq4817 = and i1 %value_eq4816, %value_tag_eq4815
  %dict_find_should_store4818 = and i1 %dict_find_not_found_yet4804, %runtime_eq4817
  %dict_find_next_result4819 = select i1 %dict_find_should_store4818, i32 %dict_find_next482162546258, i32 %dict_find_next_result481962556257
  %dict_find_next4821 = or disjoint i32 %dict_find_next482162546258, 1
  %dict_find_not_found_yet4804.1 = icmp eq i32 %dict_find_next_result4819, -1
  %159 = sext i32 %dict_find_next4821 to i64
  %dict_key_value_ptr4808.1 = getelementptr inbounds double, ptr %dict_key_values_base4807, i64 %159
  %dict_key_value4809.1 = load double, ptr %dict_key_value_ptr4808.1, align 8
  %dict_key_tag_ptr4813.1 = getelementptr inbounds i32, ptr %dict_key_tags_base4812, i64 %159
  %dict_key_tag4814.1 = load i32, ptr %dict_key_tag_ptr4813.1, align 4
  %value_tag_eq4815.1 = icmp eq i32 %dict_key_tag4814.1, %list_tag4790
  %value_eq4816.1 = fcmp oeq double %dict_key_value4809.1, %list_value4789
  %runtime_eq4817.1 = and i1 %value_eq4816.1, %value_tag_eq4815.1
  %dict_find_should_store4818.1 = and i1 %dict_find_not_found_yet4804.1, %runtime_eq4817.1
  %dict_find_next_result4819.1 = select i1 %dict_find_should_store4818.1, i32 %dict_find_next4821, i32 %dict_find_next_result4819
  %dict_find_next4821.1 = add nuw i32 %dict_find_next482162546258, 2
  %niter46.next.1 = add i32 %niter46, 2
  %niter46.ncmp.1.not = icmp eq i32 %niter46.next.1, %unroll_iter45
  br i1 %niter46.ncmp.1.not, label %dict_find_after4799.loopexit.unr-lcssa, label %dict_find_body4798

dict_find_after4799.loopexit.unr-lcssa:           ; preds = %dict_find_body4798, %dict_find_body4798.lr.ph
  %dict_find_next_result4819.lcssa.ph = phi i32 [ undef, %dict_find_body4798.lr.ph ], [ %dict_find_next_result4819.1, %dict_find_body4798 ]
  %dict_find_next482162546258.unr = phi i32 [ 0, %dict_find_body4798.lr.ph ], [ %dict_find_next4821.1, %dict_find_body4798 ]
  %dict_find_next_result481962556257.unr = phi i32 [ -1, %dict_find_body4798.lr.ph ], [ %dict_find_next_result4819.1, %dict_find_body4798 ]
  %lcmp.mod43.not = icmp eq i32 %xtraiter41, 0
  br i1 %lcmp.mod43.not, label %dict_find_after4799, label %dict_find_body4798.epil

dict_find_body4798.epil:                          ; preds = %dict_find_after4799.loopexit.unr-lcssa
  %dict_find_not_found_yet4804.epil = icmp eq i32 %dict_find_next_result481962556257.unr, -1
  %160 = sext i32 %dict_find_next482162546258.unr to i64
  %dict_key_value_ptr4808.epil = getelementptr inbounds double, ptr %dict_key_values_base4807, i64 %160
  %dict_key_value4809.epil = load double, ptr %dict_key_value_ptr4808.epil, align 8
  %dict_key_tag_ptr4813.epil = getelementptr inbounds i32, ptr %dict_key_tags_base4812, i64 %160
  %dict_key_tag4814.epil = load i32, ptr %dict_key_tag_ptr4813.epil, align 4
  %value_tag_eq4815.epil = icmp eq i32 %dict_key_tag4814.epil, %list_tag4790
  %value_eq4816.epil = fcmp oeq double %dict_key_value4809.epil, %list_value4789
  %runtime_eq4817.epil = and i1 %value_eq4816.epil, %value_tag_eq4815.epil
  %dict_find_should_store4818.epil = and i1 %dict_find_not_found_yet4804.epil, %runtime_eq4817.epil
  %dict_find_next_result4819.epil = select i1 %dict_find_should_store4818.epil, i32 %dict_find_next482162546258.unr, i32 %dict_find_next_result481962556257.unr
  br label %dict_find_after4799

dict_find_after4799:                              ; preds = %dict_find_body4798.epil, %dict_find_after4799.loopexit.unr-lcssa, %dict_table_grow_after4745
  %dict_find_next_result48196255.lcssa = phi i32 [ -1, %dict_table_grow_after4745 ], [ %dict_find_next_result4819.lcssa.ph, %dict_find_after4799.loopexit.unr-lcssa ], [ %dict_find_next_result4819.epil, %dict_find_body4798.epil ]
  %dict_not_found4823 = icmp eq i32 %dict_find_next_result48196255.lcssa, -1
  %dict_capacity_ptr_base4824 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr4825 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base4824, i64 %156
  %dict_capacity4826 = load i32, ptr %dict_capacity_ptr4825, align 4
  %dict_needs_growth4827.not = icmp ult i32 %dict_len4794, %dict_capacity4826
  br i1 %dict_needs_growth4827.not, label %dict_grow_after4829, label %dict_grow4828

dict_grow4828:                                    ; preds = %dict_find_after4799
  %dict_capacity_doubled4830 = shl i32 %dict_capacity4826, 1
  %dict_value_bytes4831 = shl i32 %dict_capacity4826, 4
  %dict_tag_bytes4832 = shl i32 %dict_capacity4826, 3
  %dict_key_values_slot_base4833 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4834 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4833, i64 %156
  %dict_key_tags_slot_base4835 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot4836 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base4835, i64 %156
  %dict_values_slot_base4837 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4838 = getelementptr inbounds ptr, ptr %dict_values_slot_base4837, i64 %156
  %dict_value_tags_slot_base4839 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot4840 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base4839, i64 %156
  %dict_key_values4841 = load ptr, ptr %dict_key_values_slot4834, align 8
  %dict_key_values4842 = tail call ptr @realloc(ptr %dict_key_values4841, i32 %dict_value_bytes4831)
  store ptr %dict_key_values4842, ptr %dict_key_values_slot4834, align 8
  %dict_key_tags4843 = load ptr, ptr %dict_key_tags_slot4836, align 8
  %dict_key_tags4844 = tail call ptr @realloc(ptr %dict_key_tags4843, i32 %dict_tag_bytes4832)
  store ptr %dict_key_tags4844, ptr %dict_key_tags_slot4836, align 8
  %dict_values4845 = load ptr, ptr %dict_values_slot4838, align 8
  %dict_values4846 = tail call ptr @realloc(ptr %dict_values4845, i32 %dict_value_bytes4831)
  store ptr %dict_values4846, ptr %dict_values_slot4838, align 8
  %dict_value_tags4847 = load ptr, ptr %dict_value_tags_slot4840, align 8
  %dict_value_tags4848 = tail call ptr @realloc(ptr %dict_value_tags4847, i32 %dict_tag_bytes4832)
  store ptr %dict_value_tags4848, ptr %dict_value_tags_slot4840, align 8
  store i32 %dict_capacity_doubled4830, ptr %dict_capacity_ptr4825, align 4
  br label %dict_grow_after4829

dict_grow_after4829:                              ; preds = %dict_grow4828, %dict_find_after4799
  %dict_store_index4849 = select i1 %dict_not_found4823, i32 %dict_len4794, i32 %dict_find_next_result48196255.lcssa
  %dict_key_values_slot_base4850 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4851 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4850, i64 %156
  %dict_key_values_base4852 = load ptr, ptr %dict_key_values_slot4851, align 8
  %161 = sext i32 %dict_store_index4849 to i64
  %dict_key_value_ptr4853 = getelementptr inbounds double, ptr %dict_key_values_base4852, i64 %161
  store double %list_value4789, ptr %dict_key_value_ptr4853, align 8
  %dict_key_tags_slot_base4854 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot4855 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base4854, i64 %156
  %dict_key_tags_base4856 = load ptr, ptr %dict_key_tags_slot4855, align 8
  %dict_key_tag_ptr4857 = getelementptr inbounds i32, ptr %dict_key_tags_base4856, i64 %161
  store i32 %list_tag4790, ptr %dict_key_tag_ptr4857, align 4
  %dict_values_slot_base4858 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4859 = getelementptr inbounds ptr, ptr %dict_values_slot_base4858, i64 %156
  %dict_values_base4860 = load ptr, ptr %dict_values_slot4859, align 8
  %dict_value_ptr4861 = getelementptr inbounds double, ptr %dict_values_base4860, i64 %161
  store double 1.000000e+00, ptr %dict_value_ptr4861, align 8
  %dict_value_tags_slot_base4862 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot4863 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base4862, i64 %156
  %dict_value_tags_base4864 = load ptr, ptr %dict_value_tags_slot4863, align 8
  %dict_value_tag_ptr4865 = getelementptr inbounds i32, ptr %dict_value_tags_base4864, i64 %161
  store i32 0, ptr %dict_value_tag_ptr4865, align 4
  %dict_len_inc4866 = zext i1 %dict_not_found4823 to i32
  %dict_next_len4867 = add i32 %dict_len4794, %dict_len_inc4866
  store i32 %dict_next_len4867, ptr %dict_length_ptr4793, align 4
  %list_value_base_slot_base4869 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4870 = getelementptr inbounds ptr, ptr %list_value_base_slot_base4869, i64 %153
  %list_value_base4871 = load ptr, ptr %list_value_base_slot4870, align 8
  %list_value_ptr4872 = getelementptr inbounds double, ptr %list_value_base4871, i64 1
  %list_tag_base_slot_base4873 = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4874 = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4873, i64 %153
  %list_tag_base4875 = load ptr, ptr %list_tag_base_slot4874, align 8
  %list_tag_ptr4876 = getelementptr inbounds i32, ptr %list_tag_base4875, i64 1
  %list_value4877 = load double, ptr %list_value_ptr4872, align 8
  %list_tag4878 = load i32, ptr %list_tag_ptr4876, align 4
  %dict_length_ptr_base4880 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr4881 = getelementptr inbounds i32, ptr %dict_length_ptr_base4880, i64 %156
  %dict_len4882 = load i32, ptr %dict_length_ptr4881, align 4
  %dict_find_keep_going48896263.not = icmp eq i32 %dict_len4882, 0
  br i1 %dict_find_keep_going48896263.not, label %dict_find_after4887, label %dict_find_body4886.lr.ph

dict_find_body4886.lr.ph:                         ; preds = %dict_grow_after4829
  %dict_key_values_base4895 = load ptr, ptr %dict_key_values_slot4851, align 8
  %dict_key_tags_base4900 = load ptr, ptr %dict_key_tags_slot4855, align 8
  %xtraiter47 = and i32 %dict_len4882, 1
  %162 = icmp eq i32 %dict_len4882, 1
  br i1 %162, label %dict_find_after4887.loopexit.unr-lcssa, label %dict_find_body4886.lr.ph.new

dict_find_body4886.lr.ph.new:                     ; preds = %dict_find_body4886.lr.ph
  %unroll_iter51 = and i32 %dict_len4882, -2
  br label %dict_find_body4886

dict_find_body4886:                               ; preds = %dict_find_body4886, %dict_find_body4886.lr.ph.new
  %dict_find_next490962616265 = phi i32 [ 0, %dict_find_body4886.lr.ph.new ], [ %dict_find_next4909.1, %dict_find_body4886 ]
  %dict_find_next_result490762626264 = phi i32 [ -1, %dict_find_body4886.lr.ph.new ], [ %dict_find_next_result4907.1, %dict_find_body4886 ]
  %niter52 = phi i32 [ 0, %dict_find_body4886.lr.ph.new ], [ %niter52.next.1, %dict_find_body4886 ]
  %dict_find_not_found_yet4892 = icmp eq i32 %dict_find_next_result490762626264, -1
  %163 = sext i32 %dict_find_next490962616265 to i64
  %dict_key_value_ptr4896 = getelementptr inbounds double, ptr %dict_key_values_base4895, i64 %163
  %dict_key_value4897 = load double, ptr %dict_key_value_ptr4896, align 8
  %dict_key_tag_ptr4901 = getelementptr inbounds i32, ptr %dict_key_tags_base4900, i64 %163
  %dict_key_tag4902 = load i32, ptr %dict_key_tag_ptr4901, align 4
  %value_tag_eq4903 = icmp eq i32 %dict_key_tag4902, %list_tag4878
  %value_eq4904 = fcmp oeq double %dict_key_value4897, %list_value4877
  %runtime_eq4905 = and i1 %value_eq4904, %value_tag_eq4903
  %dict_find_should_store4906 = and i1 %dict_find_not_found_yet4892, %runtime_eq4905
  %dict_find_next_result4907 = select i1 %dict_find_should_store4906, i32 %dict_find_next490962616265, i32 %dict_find_next_result490762626264
  %dict_find_next4909 = or disjoint i32 %dict_find_next490962616265, 1
  %dict_find_not_found_yet4892.1 = icmp eq i32 %dict_find_next_result4907, -1
  %164 = sext i32 %dict_find_next4909 to i64
  %dict_key_value_ptr4896.1 = getelementptr inbounds double, ptr %dict_key_values_base4895, i64 %164
  %dict_key_value4897.1 = load double, ptr %dict_key_value_ptr4896.1, align 8
  %dict_key_tag_ptr4901.1 = getelementptr inbounds i32, ptr %dict_key_tags_base4900, i64 %164
  %dict_key_tag4902.1 = load i32, ptr %dict_key_tag_ptr4901.1, align 4
  %value_tag_eq4903.1 = icmp eq i32 %dict_key_tag4902.1, %list_tag4878
  %value_eq4904.1 = fcmp oeq double %dict_key_value4897.1, %list_value4877
  %runtime_eq4905.1 = and i1 %value_eq4904.1, %value_tag_eq4903.1
  %dict_find_should_store4906.1 = and i1 %dict_find_not_found_yet4892.1, %runtime_eq4905.1
  %dict_find_next_result4907.1 = select i1 %dict_find_should_store4906.1, i32 %dict_find_next4909, i32 %dict_find_next_result4907
  %dict_find_next4909.1 = add nuw i32 %dict_find_next490962616265, 2
  %niter52.next.1 = add i32 %niter52, 2
  %niter52.ncmp.1.not = icmp eq i32 %niter52.next.1, %unroll_iter51
  br i1 %niter52.ncmp.1.not, label %dict_find_after4887.loopexit.unr-lcssa, label %dict_find_body4886

dict_find_after4887.loopexit.unr-lcssa:           ; preds = %dict_find_body4886, %dict_find_body4886.lr.ph
  %dict_find_next_result4907.lcssa.ph = phi i32 [ undef, %dict_find_body4886.lr.ph ], [ %dict_find_next_result4907.1, %dict_find_body4886 ]
  %dict_find_next490962616265.unr = phi i32 [ 0, %dict_find_body4886.lr.ph ], [ %dict_find_next4909.1, %dict_find_body4886 ]
  %dict_find_next_result490762626264.unr = phi i32 [ -1, %dict_find_body4886.lr.ph ], [ %dict_find_next_result4907.1, %dict_find_body4886 ]
  %lcmp.mod49.not = icmp eq i32 %xtraiter47, 0
  br i1 %lcmp.mod49.not, label %dict_find_after4887, label %dict_find_body4886.epil

dict_find_body4886.epil:                          ; preds = %dict_find_after4887.loopexit.unr-lcssa
  %dict_find_not_found_yet4892.epil = icmp eq i32 %dict_find_next_result490762626264.unr, -1
  %165 = sext i32 %dict_find_next490962616265.unr to i64
  %dict_key_value_ptr4896.epil = getelementptr inbounds double, ptr %dict_key_values_base4895, i64 %165
  %dict_key_value4897.epil = load double, ptr %dict_key_value_ptr4896.epil, align 8
  %dict_key_tag_ptr4901.epil = getelementptr inbounds i32, ptr %dict_key_tags_base4900, i64 %165
  %dict_key_tag4902.epil = load i32, ptr %dict_key_tag_ptr4901.epil, align 4
  %value_tag_eq4903.epil = icmp eq i32 %dict_key_tag4902.epil, %list_tag4878
  %value_eq4904.epil = fcmp oeq double %dict_key_value4897.epil, %list_value4877
  %runtime_eq4905.epil = and i1 %value_eq4904.epil, %value_tag_eq4903.epil
  %dict_find_should_store4906.epil = and i1 %dict_find_not_found_yet4892.epil, %runtime_eq4905.epil
  %dict_find_next_result4907.epil = select i1 %dict_find_should_store4906.epil, i32 %dict_find_next490962616265.unr, i32 %dict_find_next_result490762626264.unr
  br label %dict_find_after4887

dict_find_after4887:                              ; preds = %dict_find_body4886.epil, %dict_find_after4887.loopexit.unr-lcssa, %dict_grow_after4829
  %dict_find_next_result49076262.lcssa = phi i32 [ -1, %dict_grow_after4829 ], [ %dict_find_next_result4907.lcssa.ph, %dict_find_after4887.loopexit.unr-lcssa ], [ %dict_find_next_result4907.epil, %dict_find_body4886.epil ]
  %dict_not_found4911 = icmp eq i32 %dict_find_next_result49076262.lcssa, -1
  %dict_capacity_ptr_base4912 = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr4913 = getelementptr inbounds i32, ptr %dict_capacity_ptr_base4912, i64 %156
  %dict_capacity4914 = load i32, ptr %dict_capacity_ptr4913, align 4
  %dict_needs_growth4915.not = icmp ult i32 %dict_len4882, %dict_capacity4914
  br i1 %dict_needs_growth4915.not, label %dict_grow_after4917, label %dict_grow4916

dict_grow4916:                                    ; preds = %dict_find_after4887
  %dict_capacity_doubled4918 = shl i32 %dict_capacity4914, 1
  %dict_value_bytes4919 = shl i32 %dict_capacity4914, 4
  %dict_tag_bytes4920 = shl i32 %dict_capacity4914, 3
  %dict_key_values_slot_base4921 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4922 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4921, i64 %156
  %dict_key_tags_slot_base4923 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot4924 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base4923, i64 %156
  %dict_values_slot_base4925 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4926 = getelementptr inbounds ptr, ptr %dict_values_slot_base4925, i64 %156
  %dict_value_tags_slot_base4927 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot4928 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base4927, i64 %156
  %dict_key_values4929 = load ptr, ptr %dict_key_values_slot4922, align 8
  %dict_key_values4930 = tail call ptr @realloc(ptr %dict_key_values4929, i32 %dict_value_bytes4919)
  store ptr %dict_key_values4930, ptr %dict_key_values_slot4922, align 8
  %dict_key_tags4931 = load ptr, ptr %dict_key_tags_slot4924, align 8
  %dict_key_tags4932 = tail call ptr @realloc(ptr %dict_key_tags4931, i32 %dict_tag_bytes4920)
  store ptr %dict_key_tags4932, ptr %dict_key_tags_slot4924, align 8
  %dict_values4933 = load ptr, ptr %dict_values_slot4926, align 8
  %dict_values4934 = tail call ptr @realloc(ptr %dict_values4933, i32 %dict_value_bytes4919)
  store ptr %dict_values4934, ptr %dict_values_slot4926, align 8
  %dict_value_tags4935 = load ptr, ptr %dict_value_tags_slot4928, align 8
  %dict_value_tags4936 = tail call ptr @realloc(ptr %dict_value_tags4935, i32 %dict_tag_bytes4920)
  store ptr %dict_value_tags4936, ptr %dict_value_tags_slot4928, align 8
  store i32 %dict_capacity_doubled4918, ptr %dict_capacity_ptr4913, align 4
  br label %dict_grow_after4917

dict_grow_after4917:                              ; preds = %dict_grow4916, %dict_find_after4887
  %dict_store_index4937 = select i1 %dict_not_found4911, i32 %dict_len4882, i32 %dict_find_next_result49076262.lcssa
  %dict_key_values_slot_base4938 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot4939 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base4938, i64 %156
  %dict_key_values_base4940 = load ptr, ptr %dict_key_values_slot4939, align 8
  %166 = sext i32 %dict_store_index4937 to i64
  %dict_key_value_ptr4941 = getelementptr inbounds double, ptr %dict_key_values_base4940, i64 %166
  store double %list_value4877, ptr %dict_key_value_ptr4941, align 8
  %dict_key_tags_slot_base4942 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot4943 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base4942, i64 %156
  %dict_key_tags_base4944 = load ptr, ptr %dict_key_tags_slot4943, align 8
  %dict_key_tag_ptr4945 = getelementptr inbounds i32, ptr %dict_key_tags_base4944, i64 %166
  store i32 %list_tag4878, ptr %dict_key_tag_ptr4945, align 4
  %dict_values_slot_base4946 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot4947 = getelementptr inbounds ptr, ptr %dict_values_slot_base4946, i64 %156
  %dict_values_base4948 = load ptr, ptr %dict_values_slot4947, align 8
  %dict_value_ptr4949 = getelementptr inbounds double, ptr %dict_values_base4948, i64 %166
  store double 2.000000e+00, ptr %dict_value_ptr4949, align 8
  %dict_value_tags_slot_base4950 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot4951 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base4950, i64 %156
  %dict_value_tags_base4952 = load ptr, ptr %dict_value_tags_slot4951, align 8
  %dict_value_tag_ptr4953 = getelementptr inbounds i32, ptr %dict_value_tags_base4952, i64 %166
  store i32 0, ptr %dict_value_tag_ptr4953, align 4
  %dict_len_inc4954 = zext i1 %dict_not_found4911 to i32
  %dict_next_len4955 = add i32 %dict_len4882, %dict_len_inc4954
  store i32 %dict_next_len4955, ptr %dict_length_ptr4881, align 4
  %dict_length_ptr_base5000 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr5001 = getelementptr inbounds i32, ptr %dict_length_ptr_base5000, i64 %156
  %dict_len5002 = load i32, ptr %dict_length_ptr5001, align 4
  %dict_find_keep_going50096270.not = icmp eq i32 %dict_len5002, 0
  br i1 %dict_find_keep_going50096270.not, label %dict_find_after5007, label %dict_find_body5006.lr.ph

dict_find_body5006.lr.ph:                         ; preds = %dict_grow_after4917
  %dict_key_values_base5015 = load ptr, ptr %dict_key_values_slot4939, align 8
  %dict_key_tags_base5020 = load ptr, ptr %dict_key_tags_slot4943, align 8
  %xtraiter53 = and i32 %dict_len5002, 1
  %167 = icmp eq i32 %dict_len5002, 1
  br i1 %167, label %dict_find_after5007.loopexit.unr-lcssa, label %dict_find_body5006.lr.ph.new

dict_find_body5006.lr.ph.new:                     ; preds = %dict_find_body5006.lr.ph
  %unroll_iter57 = and i32 %dict_len5002, -2
  br label %dict_find_body5006

dict_find_body5006:                               ; preds = %dict_find_body5006, %dict_find_body5006.lr.ph.new
  %dict_find_next502962686272 = phi i32 [ 0, %dict_find_body5006.lr.ph.new ], [ %dict_find_next5029.1, %dict_find_body5006 ]
  %dict_find_next_result502762696271 = phi i32 [ -1, %dict_find_body5006.lr.ph.new ], [ %dict_find_next_result5027.1, %dict_find_body5006 ]
  %niter58 = phi i32 [ 0, %dict_find_body5006.lr.ph.new ], [ %niter58.next.1, %dict_find_body5006 ]
  %dict_find_not_found_yet5012 = icmp eq i32 %dict_find_next_result502762696271, -1
  %168 = sext i32 %dict_find_next502962686272 to i64
  %dict_key_value_ptr5016 = getelementptr inbounds double, ptr %dict_key_values_base5015, i64 %168
  %dict_key_value5017 = load double, ptr %dict_key_value_ptr5016, align 8
  %dict_key_tag_ptr5021 = getelementptr inbounds i32, ptr %dict_key_tags_base5020, i64 %168
  %dict_key_tag5022 = load i32, ptr %dict_key_tag_ptr5021, align 4
  %value_tag_eq5023 = icmp eq i32 %dict_key_tag5022, 4
  %value_eq5024 = fcmp oeq double %dict_key_value5017, 0.000000e+00
  %runtime_eq5025 = and i1 %value_eq5024, %value_tag_eq5023
  %dict_find_should_store5026 = and i1 %dict_find_not_found_yet5012, %runtime_eq5025
  %dict_find_next_result5027 = select i1 %dict_find_should_store5026, i32 %dict_find_next502962686272, i32 %dict_find_next_result502762696271
  %dict_find_next5029 = or disjoint i32 %dict_find_next502962686272, 1
  %dict_find_not_found_yet5012.1 = icmp eq i32 %dict_find_next_result5027, -1
  %169 = sext i32 %dict_find_next5029 to i64
  %dict_key_value_ptr5016.1 = getelementptr inbounds double, ptr %dict_key_values_base5015, i64 %169
  %dict_key_value5017.1 = load double, ptr %dict_key_value_ptr5016.1, align 8
  %dict_key_tag_ptr5021.1 = getelementptr inbounds i32, ptr %dict_key_tags_base5020, i64 %169
  %dict_key_tag5022.1 = load i32, ptr %dict_key_tag_ptr5021.1, align 4
  %value_tag_eq5023.1 = icmp eq i32 %dict_key_tag5022.1, 4
  %value_eq5024.1 = fcmp oeq double %dict_key_value5017.1, 0.000000e+00
  %runtime_eq5025.1 = and i1 %value_eq5024.1, %value_tag_eq5023.1
  %dict_find_should_store5026.1 = and i1 %dict_find_not_found_yet5012.1, %runtime_eq5025.1
  %dict_find_next_result5027.1 = select i1 %dict_find_should_store5026.1, i32 %dict_find_next5029, i32 %dict_find_next_result5027
  %dict_find_next5029.1 = add nuw i32 %dict_find_next502962686272, 2
  %niter58.next.1 = add i32 %niter58, 2
  %niter58.ncmp.1.not = icmp eq i32 %niter58.next.1, %unroll_iter57
  br i1 %niter58.ncmp.1.not, label %dict_find_after5007.loopexit.unr-lcssa, label %dict_find_body5006

dict_find_after5007.loopexit.unr-lcssa:           ; preds = %dict_find_body5006, %dict_find_body5006.lr.ph
  %dict_find_next_result5027.lcssa.ph = phi i32 [ undef, %dict_find_body5006.lr.ph ], [ %dict_find_next_result5027.1, %dict_find_body5006 ]
  %dict_find_next502962686272.unr = phi i32 [ 0, %dict_find_body5006.lr.ph ], [ %dict_find_next5029.1, %dict_find_body5006 ]
  %dict_find_next_result502762696271.unr = phi i32 [ -1, %dict_find_body5006.lr.ph ], [ %dict_find_next_result5027.1, %dict_find_body5006 ]
  %lcmp.mod55.not = icmp eq i32 %xtraiter53, 0
  br i1 %lcmp.mod55.not, label %dict_find_after5007, label %dict_find_body5006.epil

dict_find_body5006.epil:                          ; preds = %dict_find_after5007.loopexit.unr-lcssa
  %dict_find_not_found_yet5012.epil = icmp eq i32 %dict_find_next_result502762696271.unr, -1
  %170 = sext i32 %dict_find_next502962686272.unr to i64
  %dict_key_value_ptr5016.epil = getelementptr inbounds double, ptr %dict_key_values_base5015, i64 %170
  %dict_key_value5017.epil = load double, ptr %dict_key_value_ptr5016.epil, align 8
  %dict_key_tag_ptr5021.epil = getelementptr inbounds i32, ptr %dict_key_tags_base5020, i64 %170
  %dict_key_tag5022.epil = load i32, ptr %dict_key_tag_ptr5021.epil, align 4
  %value_tag_eq5023.epil = icmp eq i32 %dict_key_tag5022.epil, 4
  %value_eq5024.epil = fcmp oeq double %dict_key_value5017.epil, 0.000000e+00
  %runtime_eq5025.epil = and i1 %value_eq5024.epil, %value_tag_eq5023.epil
  %dict_find_should_store5026.epil = and i1 %dict_find_not_found_yet5012.epil, %runtime_eq5025.epil
  %dict_find_next_result5027.epil = select i1 %dict_find_should_store5026.epil, i32 %dict_find_next502962686272.unr, i32 %dict_find_next_result502762696271.unr
  br label %dict_find_after5007

dict_find_after5007:                              ; preds = %dict_find_body5006.epil, %dict_find_after5007.loopexit.unr-lcssa, %dict_grow_after4917
  %dict_find_next_result50276269.lcssa = phi i32 [ -1, %dict_grow_after4917 ], [ %dict_find_next_result5027.lcssa.ph, %dict_find_after5007.loopexit.unr-lcssa ], [ %dict_find_next_result5027.epil, %dict_find_body5006.epil ]
  %dict_get_not_found5031 = icmp eq i32 %dict_find_next_result50276269.lcssa, -1
  %dict_get_index5032 = select i1 %dict_get_not_found5031, i32 0, i32 %dict_find_next_result50276269.lcssa
  %dict_values_base5035 = load ptr, ptr %dict_values_slot4947, align 8
  %171 = sext i32 %dict_get_index5032 to i64
  %dict_value_ptr5036 = getelementptr inbounds double, ptr %dict_values_base5035, i64 %171
  %dict_iter_value5037 = load double, ptr %dict_value_ptr5036, align 8
  %dict_value_tags_base5040 = load ptr, ptr %dict_value_tags_slot4951, align 8
  %dict_value_tag_ptr5041 = getelementptr inbounds i32, ptr %dict_value_tags_base5040, i64 %171
  %dict_iter_value_tag5042 = load i32, ptr %dict_value_tag_ptr5041, align 4
  %dict_get_value5043 = select i1 %dict_get_not_found5031, double 0.000000e+00, double %dict_iter_value5037
  %dict_get_tag5044 = select i1 %dict_get_not_found5031, i32 10, i32 %dict_iter_value_tag5042
  switch i32 %dict_get_tag5044, label %print_number5061 [
    i32 1, label %print_bool5055
    i32 5, label %print_list5057
    i32 7, label %print_tuple5058
    i32 6, label %print_dict5059
    i32 4, label %print_string5056
    i32 10, label %print_none5060
  ]

print_bool5055:                                   ; preds = %dict_find_after5007
  %bool_true5074 = fcmp ueq double %dict_get_value5043, 0.000000e+00
  br i1 %bool_true5074, label %print_false5076, label %print_true5075

print_string5056:                                 ; preds = %dict_find_after5007
  %string_id5079 = fptoui double %dict_get_value5043 to i32
  %string_ptrs_base5080 = load ptr, ptr @pyib_string_ptrs, align 8
  %172 = sext i32 %string_id5079 to i64
  %string_ptr_slot5081 = getelementptr inbounds ptr, ptr %string_ptrs_base5080, i64 %172
  %string_ptr5082 = load ptr, ptr %string_ptr_slot5081, align 8
  %puts5998 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr5082)
  br label %print_after5062

print_list5057:                                   ; preds = %dict_find_after5007
  %putchar6006 = tail call i32 @putchar(i32 91)
  %list_len_id5085 = fptoui double %dict_get_value5043 to i32
  %list_length_ptr_base5086 = load ptr, ptr @pyib_list_lengths, align 8
  %173 = sext i32 %list_len_id5085 to i64
  %list_length_ptr5087 = getelementptr inbounds i32, ptr %list_length_ptr_base5086, i64 %173
  %list_len5088 = load i32, ptr %list_length_ptr5087, align 4
  %print_list_keep_going50946281.not = icmp eq i32 %list_len5088, 0
  br i1 %print_list_keep_going50946281.not, label %print_list_after5092, label %print_list_value5098.peel

print_list_value5098.peel:                        ; preds = %print_list5057
  %list_value_base_slot_base5101.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5102.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5101.peel, i64 %173
  %list_value_base5103.peel = load ptr, ptr %list_value_base_slot5102.peel, align 8
  %list_value5109.peel = load double, ptr %list_value_base5103.peel, align 8
  %print_inline_number_call5111.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5109.peel)
  %print_list_keep_going5094.peel.not = icmp eq i32 %list_len5088, 1
  br i1 %print_list_keep_going5094.peel.not, label %print_list_after5092, label %print_list_body5091

print_tuple5058:                                  ; preds = %dict_find_after5007
  %putchar6002 = tail call i32 @putchar(i32 40)
  %list_len_id5116 = fptoui double %dict_get_value5043 to i32
  %list_length_ptr_base5117 = load ptr, ptr @pyib_list_lengths, align 8
  %174 = sext i32 %list_len_id5116 to i64
  %list_length_ptr5118 = getelementptr inbounds i32, ptr %list_length_ptr_base5117, i64 %174
  %list_len5119 = load i32, ptr %list_length_ptr5118, align 4
  %cond6363 = icmp eq i32 %list_len5119, 0
  br i1 %cond6363, label %print_tuple_close5146, label %print_list_value5129.peel

print_list_value5129.peel:                        ; preds = %print_tuple5058
  %list_value_base_slot_base5132.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5133.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5132.peel, i64 %174
  %list_value_base5134.peel = load ptr, ptr %list_value_base_slot5133.peel, align 8
  %list_value5140.peel = load double, ptr %list_value_base5134.peel, align 8
  %print_inline_number_call5142.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5140.peel)
  %cond6364 = icmp eq i32 %list_len5119, 1
  br i1 %cond6364, label %print_tuple_single_comma5145, label %print_list_body5122

print_dict5059:                                   ; preds = %dict_find_after5007
  %putchar5999 = tail call i32 @putchar(i32 123)
  %dict_len_id5151 = fptoui double %dict_get_value5043 to i32
  %dict_length_ptr_base5152 = load ptr, ptr @pyib_dict_lengths, align 8
  %175 = sext i32 %dict_len_id5151 to i64
  %dict_length_ptr5153 = getelementptr inbounds i32, ptr %dict_length_ptr_base5152, i64 %175
  %dict_len5154 = load i32, ptr %dict_length_ptr5153, align 4
  %print_dict_keep_going51616275.not = icmp eq i32 %dict_len5154, 0
  br i1 %print_dict_keep_going51616275.not, label %print_dict_after5159, label %print_dict_value5165.peel

print_dict_value5165.peel:                        ; preds = %print_dict5059
  %dict_key_values_slot_base5167.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot5168.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base5167.peel, i64 %175
  %dict_key_values_base5169.peel = load ptr, ptr %dict_key_values_slot5168.peel, align 8
  %print_dict_key5171.peel = load double, ptr %dict_key_values_base5169.peel, align 8
  %dict_values_slot_base5177.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot5178.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base5177.peel, i64 %175
  %dict_values_base5179.peel = load ptr, ptr %dict_values_slot5178.peel, align 8
  %print_dict_value5181.peel = load double, ptr %dict_values_base5179.peel, align 8
  %print_inline_number_call5187.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key5171.peel)
  %print_dict_colon5188.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call5189.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value5181.peel)
  %print_dict_keep_going5161.peel.not = icmp eq i32 %dict_len5154, 1
  br i1 %print_dict_keep_going5161.peel.not, label %print_dict_after5159, label %print_dict_body5158

print_none5060:                                   ; preds = %dict_find_after5007
  %puts5997 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after5062

print_number5061:                                 ; preds = %dict_find_after5007
  %print_number_call5194 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %dict_get_value5043)
  br label %print_after5062

print_after5062:                                  ; preds = %print_number5061, %print_none5060, %print_dict_after5159, %print_tuple_close5146, %print_list_after5092, %print_string5056, %print_false5076, %print_true5075
  %dict_length_ptr_base5239 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr5240 = getelementptr inbounds i32, ptr %dict_length_ptr_base5239, i64 %156
  %dict_len5241 = load i32, ptr %dict_length_ptr5240, align 4
  %dict_find_keep_going52486286.not = icmp eq i32 %dict_len5241, 0
  br i1 %dict_find_keep_going52486286.not, label %dict_find_after5246, label %dict_find_body5245.lr.ph

dict_find_body5245.lr.ph:                         ; preds = %print_after5062
  %dict_key_values_slot_base5252 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot5253 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base5252, i64 %156
  %dict_key_values_base5254 = load ptr, ptr %dict_key_values_slot5253, align 8
  %dict_key_tags_slot_base5257 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot5258 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base5257, i64 %156
  %dict_key_tags_base5259 = load ptr, ptr %dict_key_tags_slot5258, align 8
  %xtraiter59 = and i32 %dict_len5241, 1
  %176 = icmp eq i32 %dict_len5241, 1
  br i1 %176, label %dict_find_after5246.loopexit.unr-lcssa, label %dict_find_body5245.lr.ph.new

dict_find_body5245.lr.ph.new:                     ; preds = %dict_find_body5245.lr.ph
  %unroll_iter63 = and i32 %dict_len5241, -2
  br label %dict_find_body5245

print_true5075:                                   ; preds = %print_bool5055
  %puts6010 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after5062

print_false5076:                                  ; preds = %print_bool5055
  %puts6009 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after5062

print_list_body5091:                              ; preds = %print_list_value5098.peel, %print_list_body5091
  %storemerge60076282 = phi i32 [ %print_list_next5113, %print_list_body5091 ], [ 1, %print_list_value5098.peel ]
  %print_list_comma_call5099 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base5101 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5102 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5101, i64 %173
  %list_value_base5103 = load ptr, ptr %list_value_base_slot5102, align 8
  %177 = sext i32 %storemerge60076282 to i64
  %list_value_ptr5104 = getelementptr inbounds double, ptr %list_value_base5103, i64 %177
  %list_value5109 = load double, ptr %list_value_ptr5104, align 8
  %print_inline_number_call5111 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5109)
  %print_list_next5113 = add nuw i32 %storemerge60076282, 1
  %print_list_keep_going5094 = icmp ult i32 %print_list_next5113, %list_len5088
  br i1 %print_list_keep_going5094, label %print_list_body5091, label %print_list_after5092, !llvm.loop !29

print_list_after5092:                             ; preds = %print_list_body5091, %print_list_value5098.peel, %print_list5057
  %puts6008 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after5062

print_list_body5122:                              ; preds = %print_list_value5129.peel, %print_list_body5122
  %storemerge60036279 = phi i32 [ %print_list_next5144, %print_list_body5122 ], [ 1, %print_list_value5129.peel ]
  %print_list_comma_call5130 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base5132 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5133 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5132, i64 %174
  %list_value_base5134 = load ptr, ptr %list_value_base_slot5133, align 8
  %178 = sext i32 %storemerge60036279 to i64
  %list_value_ptr5135 = getelementptr inbounds double, ptr %list_value_base5134, i64 %178
  %list_value5140 = load double, ptr %list_value_ptr5135, align 8
  %print_inline_number_call5142 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5140)
  %print_list_next5144 = add nuw i32 %storemerge60036279, 1
  %print_list_keep_going5125 = icmp ult i32 %print_list_next5144, %list_len5119
  br i1 %print_list_keep_going5125, label %print_list_body5122, label %print_tuple_close5146, !llvm.loop !30

print_tuple_single_comma5145:                     ; preds = %print_list_value5129.peel
  %putchar6004 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close5146

print_tuple_close5146:                            ; preds = %print_list_body5122, %print_tuple5058, %print_tuple_single_comma5145
  %puts6005 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after5062

print_dict_body5158:                              ; preds = %print_dict_value5165.peel, %print_dict_body5158
  %storemerge60006276 = phi i32 [ %print_dict_next5191, %print_dict_body5158 ], [ 1, %print_dict_value5165.peel ]
  %print_dict_comma_call5166 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base5167 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot5168 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base5167, i64 %175
  %dict_key_values_base5169 = load ptr, ptr %dict_key_values_slot5168, align 8
  %179 = sext i32 %storemerge60006276 to i64
  %dict_key_value_ptr5170 = getelementptr inbounds double, ptr %dict_key_values_base5169, i64 %179
  %print_dict_key5171 = load double, ptr %dict_key_value_ptr5170, align 8
  %dict_values_slot_base5177 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot5178 = getelementptr inbounds ptr, ptr %dict_values_slot_base5177, i64 %175
  %dict_values_base5179 = load ptr, ptr %dict_values_slot5178, align 8
  %dict_value_ptr5180 = getelementptr inbounds double, ptr %dict_values_base5179, i64 %179
  %print_dict_value5181 = load double, ptr %dict_value_ptr5180, align 8
  %print_inline_number_call5187 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key5171)
  %print_dict_colon5188 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call5189 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value5181)
  %print_dict_next5191 = add nuw i32 %storemerge60006276, 1
  %print_dict_keep_going5161 = icmp ult i32 %print_dict_next5191, %dict_len5154
  br i1 %print_dict_keep_going5161, label %print_dict_body5158, label %print_dict_after5159, !llvm.loop !31

print_dict_after5159:                             ; preds = %print_dict_body5158, %print_dict_value5165.peel, %print_dict5059
  %puts6001 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after5062

dict_find_body5245:                               ; preds = %dict_find_body5245, %dict_find_body5245.lr.ph.new
  %dict_find_next526862846288 = phi i32 [ 0, %dict_find_body5245.lr.ph.new ], [ %dict_find_next5268.1, %dict_find_body5245 ]
  %dict_find_next_result526662856287 = phi i32 [ -1, %dict_find_body5245.lr.ph.new ], [ %dict_find_next_result5266.1, %dict_find_body5245 ]
  %niter64 = phi i32 [ 0, %dict_find_body5245.lr.ph.new ], [ %niter64.next.1, %dict_find_body5245 ]
  %dict_find_not_found_yet5251 = icmp eq i32 %dict_find_next_result526662856287, -1
  %180 = sext i32 %dict_find_next526862846288 to i64
  %dict_key_value_ptr5255 = getelementptr inbounds double, ptr %dict_key_values_base5254, i64 %180
  %dict_key_value5256 = load double, ptr %dict_key_value_ptr5255, align 8
  %dict_key_tag_ptr5260 = getelementptr inbounds i32, ptr %dict_key_tags_base5259, i64 %180
  %dict_key_tag5261 = load i32, ptr %dict_key_tag_ptr5260, align 4
  %value_tag_eq5262 = icmp eq i32 %dict_key_tag5261, 4
  %value_eq5263 = fcmp oeq double %dict_key_value5256, 2.000000e+00
  %runtime_eq5264 = and i1 %value_eq5263, %value_tag_eq5262
  %dict_find_should_store5265 = and i1 %dict_find_not_found_yet5251, %runtime_eq5264
  %dict_find_next_result5266 = select i1 %dict_find_should_store5265, i32 %dict_find_next526862846288, i32 %dict_find_next_result526662856287
  %dict_find_next5268 = or disjoint i32 %dict_find_next526862846288, 1
  %dict_find_not_found_yet5251.1 = icmp eq i32 %dict_find_next_result5266, -1
  %181 = sext i32 %dict_find_next5268 to i64
  %dict_key_value_ptr5255.1 = getelementptr inbounds double, ptr %dict_key_values_base5254, i64 %181
  %dict_key_value5256.1 = load double, ptr %dict_key_value_ptr5255.1, align 8
  %dict_key_tag_ptr5260.1 = getelementptr inbounds i32, ptr %dict_key_tags_base5259, i64 %181
  %dict_key_tag5261.1 = load i32, ptr %dict_key_tag_ptr5260.1, align 4
  %value_tag_eq5262.1 = icmp eq i32 %dict_key_tag5261.1, 4
  %value_eq5263.1 = fcmp oeq double %dict_key_value5256.1, 2.000000e+00
  %runtime_eq5264.1 = and i1 %value_eq5263.1, %value_tag_eq5262.1
  %dict_find_should_store5265.1 = and i1 %dict_find_not_found_yet5251.1, %runtime_eq5264.1
  %dict_find_next_result5266.1 = select i1 %dict_find_should_store5265.1, i32 %dict_find_next5268, i32 %dict_find_next_result5266
  %dict_find_next5268.1 = add nuw i32 %dict_find_next526862846288, 2
  %niter64.next.1 = add i32 %niter64, 2
  %niter64.ncmp.1.not = icmp eq i32 %niter64.next.1, %unroll_iter63
  br i1 %niter64.ncmp.1.not, label %dict_find_after5246.loopexit.unr-lcssa, label %dict_find_body5245

dict_find_after5246.loopexit.unr-lcssa:           ; preds = %dict_find_body5245, %dict_find_body5245.lr.ph
  %dict_find_next_result5266.lcssa.ph = phi i32 [ undef, %dict_find_body5245.lr.ph ], [ %dict_find_next_result5266.1, %dict_find_body5245 ]
  %dict_find_next526862846288.unr = phi i32 [ 0, %dict_find_body5245.lr.ph ], [ %dict_find_next5268.1, %dict_find_body5245 ]
  %dict_find_next_result526662856287.unr = phi i32 [ -1, %dict_find_body5245.lr.ph ], [ %dict_find_next_result5266.1, %dict_find_body5245 ]
  %lcmp.mod61.not = icmp eq i32 %xtraiter59, 0
  br i1 %lcmp.mod61.not, label %dict_find_after5246, label %dict_find_body5245.epil

dict_find_body5245.epil:                          ; preds = %dict_find_after5246.loopexit.unr-lcssa
  %dict_find_not_found_yet5251.epil = icmp eq i32 %dict_find_next_result526662856287.unr, -1
  %182 = sext i32 %dict_find_next526862846288.unr to i64
  %dict_key_value_ptr5255.epil = getelementptr inbounds double, ptr %dict_key_values_base5254, i64 %182
  %dict_key_value5256.epil = load double, ptr %dict_key_value_ptr5255.epil, align 8
  %dict_key_tag_ptr5260.epil = getelementptr inbounds i32, ptr %dict_key_tags_base5259, i64 %182
  %dict_key_tag5261.epil = load i32, ptr %dict_key_tag_ptr5260.epil, align 4
  %value_tag_eq5262.epil = icmp eq i32 %dict_key_tag5261.epil, 4
  %value_eq5263.epil = fcmp oeq double %dict_key_value5256.epil, 2.000000e+00
  %runtime_eq5264.epil = and i1 %value_eq5263.epil, %value_tag_eq5262.epil
  %dict_find_should_store5265.epil = and i1 %dict_find_not_found_yet5251.epil, %runtime_eq5264.epil
  %dict_find_next_result5266.epil = select i1 %dict_find_should_store5265.epil, i32 %dict_find_next526862846288.unr, i32 %dict_find_next_result526662856287.unr
  br label %dict_find_after5246

dict_find_after5246:                              ; preds = %dict_find_body5245.epil, %dict_find_after5246.loopexit.unr-lcssa, %print_after5062
  %dict_find_next_result52666285.lcssa = phi i32 [ -1, %print_after5062 ], [ %dict_find_next_result5266.lcssa.ph, %dict_find_after5246.loopexit.unr-lcssa ], [ %dict_find_next_result5266.epil, %dict_find_body5245.epil ]
  %dict_get_not_found5270 = icmp eq i32 %dict_find_next_result52666285.lcssa, -1
  %dict_get_index5271 = select i1 %dict_get_not_found5270, i32 0, i32 %dict_find_next_result52666285.lcssa
  %dict_values_slot_base5272 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot5273 = getelementptr inbounds ptr, ptr %dict_values_slot_base5272, i64 %156
  %dict_values_base5274 = load ptr, ptr %dict_values_slot5273, align 8
  %183 = sext i32 %dict_get_index5271 to i64
  %dict_value_ptr5275 = getelementptr inbounds double, ptr %dict_values_base5274, i64 %183
  %dict_iter_value5276 = load double, ptr %dict_value_ptr5275, align 8
  %dict_value_tags_slot_base5277 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot5278 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base5277, i64 %156
  %dict_value_tags_base5279 = load ptr, ptr %dict_value_tags_slot5278, align 8
  %dict_value_tag_ptr5280 = getelementptr inbounds i32, ptr %dict_value_tags_base5279, i64 %183
  %dict_iter_value_tag5281 = load i32, ptr %dict_value_tag_ptr5280, align 4
  %dict_get_value5282 = select i1 %dict_get_not_found5270, double 0.000000e+00, double %dict_iter_value5276
  %dict_get_tag5283 = select i1 %dict_get_not_found5270, i32 10, i32 %dict_iter_value_tag5281
  switch i32 %dict_get_tag5283, label %print_number5300 [
    i32 1, label %print_bool5294
    i32 5, label %print_list5296
    i32 7, label %print_tuple5297
    i32 6, label %print_dict5298
    i32 4, label %print_string5295
    i32 10, label %print_none5299
  ]

print_bool5294:                                   ; preds = %dict_find_after5246
  %bool_true5313 = fcmp ueq double %dict_get_value5282, 0.000000e+00
  br i1 %bool_true5313, label %print_false5315, label %print_true5314

print_string5295:                                 ; preds = %dict_find_after5246
  %string_id5318 = fptoui double %dict_get_value5282 to i32
  %string_ptrs_base5319 = load ptr, ptr @pyib_string_ptrs, align 8
  %184 = sext i32 %string_id5318 to i64
  %string_ptr_slot5320 = getelementptr inbounds ptr, ptr %string_ptrs_base5319, i64 %184
  %string_ptr5321 = load ptr, ptr %string_ptr_slot5320, align 8
  %puts6012 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr5321)
  br label %print_after5301

print_list5296:                                   ; preds = %dict_find_after5246
  %putchar6020 = tail call i32 @putchar(i32 91)
  %list_len_id5324 = fptoui double %dict_get_value5282 to i32
  %list_length_ptr_base5325 = load ptr, ptr @pyib_list_lengths, align 8
  %185 = sext i32 %list_len_id5324 to i64
  %list_length_ptr5326 = getelementptr inbounds i32, ptr %list_length_ptr_base5325, i64 %185
  %list_len5327 = load i32, ptr %list_length_ptr5326, align 4
  %print_list_keep_going53336297.not = icmp eq i32 %list_len5327, 0
  br i1 %print_list_keep_going53336297.not, label %print_list_after5331, label %print_list_value5337.peel

print_list_value5337.peel:                        ; preds = %print_list5296
  %list_value_base_slot_base5340.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5341.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5340.peel, i64 %185
  %list_value_base5342.peel = load ptr, ptr %list_value_base_slot5341.peel, align 8
  %list_value5348.peel = load double, ptr %list_value_base5342.peel, align 8
  %print_inline_number_call5350.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5348.peel)
  %print_list_keep_going5333.peel.not = icmp eq i32 %list_len5327, 1
  br i1 %print_list_keep_going5333.peel.not, label %print_list_after5331, label %print_list_body5330

print_tuple5297:                                  ; preds = %dict_find_after5246
  %putchar6016 = tail call i32 @putchar(i32 40)
  %list_len_id5355 = fptoui double %dict_get_value5282 to i32
  %list_length_ptr_base5356 = load ptr, ptr @pyib_list_lengths, align 8
  %186 = sext i32 %list_len_id5355 to i64
  %list_length_ptr5357 = getelementptr inbounds i32, ptr %list_length_ptr_base5356, i64 %186
  %list_len5358 = load i32, ptr %list_length_ptr5357, align 4
  %cond6365 = icmp eq i32 %list_len5358, 0
  br i1 %cond6365, label %print_tuple_close5385, label %print_list_value5368.peel

print_list_value5368.peel:                        ; preds = %print_tuple5297
  %list_value_base_slot_base5371.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5372.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5371.peel, i64 %186
  %list_value_base5373.peel = load ptr, ptr %list_value_base_slot5372.peel, align 8
  %list_value5379.peel = load double, ptr %list_value_base5373.peel, align 8
  %print_inline_number_call5381.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5379.peel)
  %cond6366 = icmp eq i32 %list_len5358, 1
  br i1 %cond6366, label %print_tuple_single_comma5384, label %print_list_body5361

print_dict5298:                                   ; preds = %dict_find_after5246
  %putchar6013 = tail call i32 @putchar(i32 123)
  %dict_len_id5390 = fptoui double %dict_get_value5282 to i32
  %dict_length_ptr_base5391 = load ptr, ptr @pyib_dict_lengths, align 8
  %187 = sext i32 %dict_len_id5390 to i64
  %dict_length_ptr5392 = getelementptr inbounds i32, ptr %dict_length_ptr_base5391, i64 %187
  %dict_len5393 = load i32, ptr %dict_length_ptr5392, align 4
  %print_dict_keep_going54006291.not = icmp eq i32 %dict_len5393, 0
  br i1 %print_dict_keep_going54006291.not, label %print_dict_after5398, label %print_dict_value5404.peel

print_dict_value5404.peel:                        ; preds = %print_dict5298
  %dict_key_values_slot_base5406.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot5407.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base5406.peel, i64 %187
  %dict_key_values_base5408.peel = load ptr, ptr %dict_key_values_slot5407.peel, align 8
  %print_dict_key5410.peel = load double, ptr %dict_key_values_base5408.peel, align 8
  %dict_values_slot_base5416.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot5417.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base5416.peel, i64 %187
  %dict_values_base5418.peel = load ptr, ptr %dict_values_slot5417.peel, align 8
  %print_dict_value5420.peel = load double, ptr %dict_values_base5418.peel, align 8
  %print_inline_number_call5426.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key5410.peel)
  %print_dict_colon5427.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call5428.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value5420.peel)
  %print_dict_keep_going5400.peel.not = icmp eq i32 %dict_len5393, 1
  br i1 %print_dict_keep_going5400.peel.not, label %print_dict_after5398, label %print_dict_body5397

print_none5299:                                   ; preds = %dict_find_after5246
  %puts6011 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after5301

print_number5300:                                 ; preds = %dict_find_after5246
  %print_number_call5433 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %dict_get_value5282)
  br label %print_after5301

print_after5301:                                  ; preds = %print_number5300, %print_none5299, %print_dict_after5398, %print_tuple_close5385, %print_list_after5331, %print_string5295, %print_false5315, %print_true5314
  %dict_length_ptr_base5488 = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr5489 = getelementptr inbounds i32, ptr %dict_length_ptr_base5488, i64 %156
  %dict_len5490 = load i32, ptr %dict_length_ptr5489, align 4
  %dict_find_keep_going54976302.not = icmp eq i32 %dict_len5490, 0
  br i1 %dict_find_keep_going54976302.not, label %dict_find_after5495, label %dict_find_body5494.lr.ph

dict_find_body5494.lr.ph:                         ; preds = %print_after5301
  %dict_key_values_slot_base5501 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot5502 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base5501, i64 %156
  %dict_key_values_base5503 = load ptr, ptr %dict_key_values_slot5502, align 8
  %dict_key_tags_slot_base5506 = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot5507 = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base5506, i64 %156
  %dict_key_tags_base5508 = load ptr, ptr %dict_key_tags_slot5507, align 8
  %xtraiter65 = and i32 %dict_len5490, 1
  %188 = icmp eq i32 %dict_len5490, 1
  br i1 %188, label %dict_find_after5495.loopexit.unr-lcssa, label %dict_find_body5494.lr.ph.new

dict_find_body5494.lr.ph.new:                     ; preds = %dict_find_body5494.lr.ph
  %unroll_iter69 = and i32 %dict_len5490, -2
  br label %dict_find_body5494

print_true5314:                                   ; preds = %print_bool5294
  %puts6024 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after5301

print_false5315:                                  ; preds = %print_bool5294
  %puts6023 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after5301

print_list_body5330:                              ; preds = %print_list_value5337.peel, %print_list_body5330
  %storemerge60216298 = phi i32 [ %print_list_next5352, %print_list_body5330 ], [ 1, %print_list_value5337.peel ]
  %print_list_comma_call5338 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base5340 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5341 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5340, i64 %185
  %list_value_base5342 = load ptr, ptr %list_value_base_slot5341, align 8
  %189 = sext i32 %storemerge60216298 to i64
  %list_value_ptr5343 = getelementptr inbounds double, ptr %list_value_base5342, i64 %189
  %list_value5348 = load double, ptr %list_value_ptr5343, align 8
  %print_inline_number_call5350 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5348)
  %print_list_next5352 = add nuw i32 %storemerge60216298, 1
  %print_list_keep_going5333 = icmp ult i32 %print_list_next5352, %list_len5327
  br i1 %print_list_keep_going5333, label %print_list_body5330, label %print_list_after5331, !llvm.loop !32

print_list_after5331:                             ; preds = %print_list_body5330, %print_list_value5337.peel, %print_list5296
  %puts6022 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after5301

print_list_body5361:                              ; preds = %print_list_value5368.peel, %print_list_body5361
  %storemerge60176295 = phi i32 [ %print_list_next5383, %print_list_body5361 ], [ 1, %print_list_value5368.peel ]
  %print_list_comma_call5369 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base5371 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5372 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5371, i64 %186
  %list_value_base5373 = load ptr, ptr %list_value_base_slot5372, align 8
  %190 = sext i32 %storemerge60176295 to i64
  %list_value_ptr5374 = getelementptr inbounds double, ptr %list_value_base5373, i64 %190
  %list_value5379 = load double, ptr %list_value_ptr5374, align 8
  %print_inline_number_call5381 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5379)
  %print_list_next5383 = add nuw i32 %storemerge60176295, 1
  %print_list_keep_going5364 = icmp ult i32 %print_list_next5383, %list_len5358
  br i1 %print_list_keep_going5364, label %print_list_body5361, label %print_tuple_close5385, !llvm.loop !33

print_tuple_single_comma5384:                     ; preds = %print_list_value5368.peel
  %putchar6018 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close5385

print_tuple_close5385:                            ; preds = %print_list_body5361, %print_tuple5297, %print_tuple_single_comma5384
  %puts6019 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after5301

print_dict_body5397:                              ; preds = %print_dict_value5404.peel, %print_dict_body5397
  %storemerge60146292 = phi i32 [ %print_dict_next5430, %print_dict_body5397 ], [ 1, %print_dict_value5404.peel ]
  %print_dict_comma_call5405 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base5406 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot5407 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base5406, i64 %187
  %dict_key_values_base5408 = load ptr, ptr %dict_key_values_slot5407, align 8
  %191 = sext i32 %storemerge60146292 to i64
  %dict_key_value_ptr5409 = getelementptr inbounds double, ptr %dict_key_values_base5408, i64 %191
  %print_dict_key5410 = load double, ptr %dict_key_value_ptr5409, align 8
  %dict_values_slot_base5416 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot5417 = getelementptr inbounds ptr, ptr %dict_values_slot_base5416, i64 %187
  %dict_values_base5418 = load ptr, ptr %dict_values_slot5417, align 8
  %dict_value_ptr5419 = getelementptr inbounds double, ptr %dict_values_base5418, i64 %191
  %print_dict_value5420 = load double, ptr %dict_value_ptr5419, align 8
  %print_inline_number_call5426 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key5410)
  %print_dict_colon5427 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call5428 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value5420)
  %print_dict_next5430 = add nuw i32 %storemerge60146292, 1
  %print_dict_keep_going5400 = icmp ult i32 %print_dict_next5430, %dict_len5393
  br i1 %print_dict_keep_going5400, label %print_dict_body5397, label %print_dict_after5398, !llvm.loop !34

print_dict_after5398:                             ; preds = %print_dict_body5397, %print_dict_value5404.peel, %print_dict5298
  %puts6015 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after5301

dict_find_body5494:                               ; preds = %dict_find_body5494, %dict_find_body5494.lr.ph.new
  %dict_find_next551763006304 = phi i32 [ 0, %dict_find_body5494.lr.ph.new ], [ %dict_find_next5517.1, %dict_find_body5494 ]
  %dict_find_next_result551563016303 = phi i32 [ -1, %dict_find_body5494.lr.ph.new ], [ %dict_find_next_result5515.1, %dict_find_body5494 ]
  %niter70 = phi i32 [ 0, %dict_find_body5494.lr.ph.new ], [ %niter70.next.1, %dict_find_body5494 ]
  %dict_find_not_found_yet5500 = icmp eq i32 %dict_find_next_result551563016303, -1
  %192 = sext i32 %dict_find_next551763006304 to i64
  %dict_key_value_ptr5504 = getelementptr inbounds double, ptr %dict_key_values_base5503, i64 %192
  %dict_key_value5505 = load double, ptr %dict_key_value_ptr5504, align 8
  %dict_key_tag_ptr5509 = getelementptr inbounds i32, ptr %dict_key_tags_base5508, i64 %192
  %dict_key_tag5510 = load i32, ptr %dict_key_tag_ptr5509, align 4
  %value_tag_eq5511 = icmp eq i32 %dict_key_tag5510, 4
  %value_eq5512 = fcmp oeq double %dict_key_value5505, 2.000000e+00
  %runtime_eq5513 = and i1 %value_eq5512, %value_tag_eq5511
  %dict_find_should_store5514 = and i1 %dict_find_not_found_yet5500, %runtime_eq5513
  %dict_find_next_result5515 = select i1 %dict_find_should_store5514, i32 %dict_find_next551763006304, i32 %dict_find_next_result551563016303
  %dict_find_next5517 = or disjoint i32 %dict_find_next551763006304, 1
  %dict_find_not_found_yet5500.1 = icmp eq i32 %dict_find_next_result5515, -1
  %193 = sext i32 %dict_find_next5517 to i64
  %dict_key_value_ptr5504.1 = getelementptr inbounds double, ptr %dict_key_values_base5503, i64 %193
  %dict_key_value5505.1 = load double, ptr %dict_key_value_ptr5504.1, align 8
  %dict_key_tag_ptr5509.1 = getelementptr inbounds i32, ptr %dict_key_tags_base5508, i64 %193
  %dict_key_tag5510.1 = load i32, ptr %dict_key_tag_ptr5509.1, align 4
  %value_tag_eq5511.1 = icmp eq i32 %dict_key_tag5510.1, 4
  %value_eq5512.1 = fcmp oeq double %dict_key_value5505.1, 2.000000e+00
  %runtime_eq5513.1 = and i1 %value_eq5512.1, %value_tag_eq5511.1
  %dict_find_should_store5514.1 = and i1 %dict_find_not_found_yet5500.1, %runtime_eq5513.1
  %dict_find_next_result5515.1 = select i1 %dict_find_should_store5514.1, i32 %dict_find_next5517, i32 %dict_find_next_result5515
  %dict_find_next5517.1 = add nuw i32 %dict_find_next551763006304, 2
  %niter70.next.1 = add i32 %niter70, 2
  %niter70.ncmp.1.not = icmp eq i32 %niter70.next.1, %unroll_iter69
  br i1 %niter70.ncmp.1.not, label %dict_find_after5495.loopexit.unr-lcssa, label %dict_find_body5494

dict_find_after5495.loopexit.unr-lcssa:           ; preds = %dict_find_body5494, %dict_find_body5494.lr.ph
  %dict_find_next_result5515.lcssa.ph = phi i32 [ undef, %dict_find_body5494.lr.ph ], [ %dict_find_next_result5515.1, %dict_find_body5494 ]
  %dict_find_next551763006304.unr = phi i32 [ 0, %dict_find_body5494.lr.ph ], [ %dict_find_next5517.1, %dict_find_body5494 ]
  %dict_find_next_result551563016303.unr = phi i32 [ -1, %dict_find_body5494.lr.ph ], [ %dict_find_next_result5515.1, %dict_find_body5494 ]
  %lcmp.mod67.not = icmp eq i32 %xtraiter65, 0
  br i1 %lcmp.mod67.not, label %dict_find_after5495, label %dict_find_body5494.epil

dict_find_body5494.epil:                          ; preds = %dict_find_after5495.loopexit.unr-lcssa
  %dict_find_not_found_yet5500.epil = icmp eq i32 %dict_find_next_result551563016303.unr, -1
  %194 = sext i32 %dict_find_next551763006304.unr to i64
  %dict_key_value_ptr5504.epil = getelementptr inbounds double, ptr %dict_key_values_base5503, i64 %194
  %dict_key_value5505.epil = load double, ptr %dict_key_value_ptr5504.epil, align 8
  %dict_key_tag_ptr5509.epil = getelementptr inbounds i32, ptr %dict_key_tags_base5508, i64 %194
  %dict_key_tag5510.epil = load i32, ptr %dict_key_tag_ptr5509.epil, align 4
  %value_tag_eq5511.epil = icmp eq i32 %dict_key_tag5510.epil, 4
  %value_eq5512.epil = fcmp oeq double %dict_key_value5505.epil, 2.000000e+00
  %runtime_eq5513.epil = and i1 %value_eq5512.epil, %value_tag_eq5511.epil
  %dict_find_should_store5514.epil = and i1 %dict_find_not_found_yet5500.epil, %runtime_eq5513.epil
  %dict_find_next_result5515.epil = select i1 %dict_find_should_store5514.epil, i32 %dict_find_next551763006304.unr, i32 %dict_find_next_result551563016303.unr
  br label %dict_find_after5495

dict_find_after5495:                              ; preds = %dict_find_body5494.epil, %dict_find_after5495.loopexit.unr-lcssa, %print_after5301
  %dict_find_next_result55156301.lcssa = phi i32 [ -1, %print_after5301 ], [ %dict_find_next_result5515.lcssa.ph, %dict_find_after5495.loopexit.unr-lcssa ], [ %dict_find_next_result5515.epil, %dict_find_body5494.epil ]
  %dict_get_not_found5519 = icmp eq i32 %dict_find_next_result55156301.lcssa, -1
  %dict_get_index5520 = select i1 %dict_get_not_found5519, i32 0, i32 %dict_find_next_result55156301.lcssa
  %dict_values_slot_base5521 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot5522 = getelementptr inbounds ptr, ptr %dict_values_slot_base5521, i64 %156
  %dict_values_base5523 = load ptr, ptr %dict_values_slot5522, align 8
  %195 = sext i32 %dict_get_index5520 to i64
  %dict_value_ptr5524 = getelementptr inbounds double, ptr %dict_values_base5523, i64 %195
  %dict_iter_value5525 = load double, ptr %dict_value_ptr5524, align 8
  %dict_value_tags_slot_base5526 = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot5527 = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base5526, i64 %156
  %dict_value_tags_base5528 = load ptr, ptr %dict_value_tags_slot5527, align 8
  %dict_value_tag_ptr5529 = getelementptr inbounds i32, ptr %dict_value_tags_base5528, i64 %195
  %dict_iter_value_tag5530 = load i32, ptr %dict_value_tag_ptr5529, align 4
  %dict_get_value5531 = select i1 %dict_get_not_found5519, double 0.000000e+00, double %dict_iter_value5525
  %dict_get_tag5532 = select i1 %dict_get_not_found5519, i32 0, i32 %dict_iter_value_tag5530
  switch i32 %dict_get_tag5532, label %print_number5549 [
    i32 1, label %print_bool5543
    i32 5, label %print_list5545
    i32 7, label %print_tuple5546
    i32 6, label %print_dict5547
    i32 4, label %print_string5544
    i32 10, label %print_none5548
  ]

print_bool5543:                                   ; preds = %dict_find_after5495
  %bool_true5562 = fcmp ueq double %dict_get_value5531, 0.000000e+00
  br i1 %bool_true5562, label %print_false5564, label %print_true5563

print_string5544:                                 ; preds = %dict_find_after5495
  %string_id5567 = fptoui double %dict_get_value5531 to i32
  %string_ptrs_base5568 = load ptr, ptr @pyib_string_ptrs, align 8
  %196 = sext i32 %string_id5567 to i64
  %string_ptr_slot5569 = getelementptr inbounds ptr, ptr %string_ptrs_base5568, i64 %196
  %string_ptr5570 = load ptr, ptr %string_ptr_slot5569, align 8
  %puts6026 = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr5570)
  br label %print_after5550

print_list5545:                                   ; preds = %dict_find_after5495
  %putchar6034 = tail call i32 @putchar(i32 91)
  %list_len_id5573 = fptoui double %dict_get_value5531 to i32
  %list_length_ptr_base5574 = load ptr, ptr @pyib_list_lengths, align 8
  %197 = sext i32 %list_len_id5573 to i64
  %list_length_ptr5575 = getelementptr inbounds i32, ptr %list_length_ptr_base5574, i64 %197
  %list_len5576 = load i32, ptr %list_length_ptr5575, align 4
  %print_list_keep_going55826311.not = icmp eq i32 %list_len5576, 0
  br i1 %print_list_keep_going55826311.not, label %print_list_after5580, label %print_list_value5586.peel

print_list_value5586.peel:                        ; preds = %print_list5545
  %list_value_base_slot_base5589.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5590.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5589.peel, i64 %197
  %list_value_base5591.peel = load ptr, ptr %list_value_base_slot5590.peel, align 8
  %list_value5597.peel = load double, ptr %list_value_base5591.peel, align 8
  %print_inline_number_call5599.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5597.peel)
  %print_list_keep_going5582.peel.not = icmp eq i32 %list_len5576, 1
  br i1 %print_list_keep_going5582.peel.not, label %print_list_after5580, label %print_list_body5579

print_tuple5546:                                  ; preds = %dict_find_after5495
  %putchar6030 = tail call i32 @putchar(i32 40)
  %list_len_id5604 = fptoui double %dict_get_value5531 to i32
  %list_length_ptr_base5605 = load ptr, ptr @pyib_list_lengths, align 8
  %198 = sext i32 %list_len_id5604 to i64
  %list_length_ptr5606 = getelementptr inbounds i32, ptr %list_length_ptr_base5605, i64 %198
  %list_len5607 = load i32, ptr %list_length_ptr5606, align 4
  %cond6367 = icmp eq i32 %list_len5607, 0
  br i1 %cond6367, label %print_tuple_close5634, label %print_list_value5617.peel

print_list_value5617.peel:                        ; preds = %print_tuple5546
  %list_value_base_slot_base5620.peel = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5621.peel = getelementptr inbounds ptr, ptr %list_value_base_slot_base5620.peel, i64 %198
  %list_value_base5622.peel = load ptr, ptr %list_value_base_slot5621.peel, align 8
  %list_value5628.peel = load double, ptr %list_value_base5622.peel, align 8
  %print_inline_number_call5630.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5628.peel)
  %cond6368 = icmp eq i32 %list_len5607, 1
  br i1 %cond6368, label %print_tuple_single_comma5633, label %print_list_body5610

print_dict5547:                                   ; preds = %dict_find_after5495
  %putchar6027 = tail call i32 @putchar(i32 123)
  %dict_len_id5639 = fptoui double %dict_get_value5531 to i32
  %dict_length_ptr_base5640 = load ptr, ptr @pyib_dict_lengths, align 8
  %199 = sext i32 %dict_len_id5639 to i64
  %dict_length_ptr5641 = getelementptr inbounds i32, ptr %dict_length_ptr_base5640, i64 %199
  %dict_len5642 = load i32, ptr %dict_length_ptr5641, align 4
  %print_dict_keep_going56496307.not = icmp eq i32 %dict_len5642, 0
  br i1 %print_dict_keep_going56496307.not, label %print_dict_after5647, label %print_dict_value5653.peel

print_dict_value5653.peel:                        ; preds = %print_dict5547
  %dict_key_values_slot_base5655.peel = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot5656.peel = getelementptr inbounds ptr, ptr %dict_key_values_slot_base5655.peel, i64 %199
  %dict_key_values_base5657.peel = load ptr, ptr %dict_key_values_slot5656.peel, align 8
  %print_dict_key5659.peel = load double, ptr %dict_key_values_base5657.peel, align 8
  %dict_values_slot_base5665.peel = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot5666.peel = getelementptr inbounds ptr, ptr %dict_values_slot_base5665.peel, i64 %199
  %dict_values_base5667.peel = load ptr, ptr %dict_values_slot5666.peel, align 8
  %print_dict_value5669.peel = load double, ptr %dict_values_base5667.peel, align 8
  %print_inline_number_call5675.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key5659.peel)
  %print_dict_colon5676.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call5677.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value5669.peel)
  %print_dict_keep_going5649.peel.not = icmp eq i32 %dict_len5642, 1
  br i1 %print_dict_keep_going5649.peel.not, label %print_dict_after5647, label %print_dict_body5646

print_none5548:                                   ; preds = %dict_find_after5495
  %puts6025 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.388)
  br label %print_after5550

print_number5549:                                 ; preds = %dict_find_after5495
  %print_number_call5682 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %dict_get_value5531)
  br label %print_after5550

print_after5550:                                  ; preds = %print_number5549, %print_none5548, %print_dict_after5647, %print_tuple_close5634, %print_list_after5580, %print_string5544, %print_false5564, %print_true5563
  ret void

print_true5563:                                   ; preds = %print_bool5543
  %puts6038 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.393)
  br label %print_after5550

print_false5564:                                  ; preds = %print_bool5543
  %puts6037 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.392)
  br label %print_after5550

print_list_body5579:                              ; preds = %print_list_value5586.peel, %print_list_body5579
  %storemerge60356312 = phi i32 [ %print_list_next5601, %print_list_body5579 ], [ 1, %print_list_value5586.peel ]
  %print_list_comma_call5587 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base5589 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5590 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5589, i64 %197
  %list_value_base5591 = load ptr, ptr %list_value_base_slot5590, align 8
  %200 = sext i32 %storemerge60356312 to i64
  %list_value_ptr5592 = getelementptr inbounds double, ptr %list_value_base5591, i64 %200
  %list_value5597 = load double, ptr %list_value_ptr5592, align 8
  %print_inline_number_call5599 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5597)
  %print_list_next5601 = add nuw i32 %storemerge60356312, 1
  %print_list_keep_going5582 = icmp ult i32 %print_list_next5601, %list_len5576
  br i1 %print_list_keep_going5582, label %print_list_body5579, label %print_list_after5580, !llvm.loop !35

print_list_after5580:                             ; preds = %print_list_body5579, %print_list_value5586.peel, %print_list5545
  %puts6036 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.391)
  br label %print_after5550

print_list_body5610:                              ; preds = %print_list_value5617.peel, %print_list_body5610
  %storemerge60316310 = phi i32 [ %print_list_next5632, %print_list_body5610 ], [ 1, %print_list_value5617.peel ]
  %print_list_comma_call5618 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %list_value_base_slot_base5620 = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot5621 = getelementptr inbounds ptr, ptr %list_value_base_slot_base5620, i64 %198
  %list_value_base5622 = load ptr, ptr %list_value_base_slot5621, align 8
  %201 = sext i32 %storemerge60316310 to i64
  %list_value_ptr5623 = getelementptr inbounds double, ptr %list_value_base5622, i64 %201
  %list_value5628 = load double, ptr %list_value_ptr5623, align 8
  %print_inline_number_call5630 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %list_value5628)
  %print_list_next5632 = add nuw i32 %storemerge60316310, 1
  %print_list_keep_going5613 = icmp ult i32 %print_list_next5632, %list_len5607
  br i1 %print_list_keep_going5613, label %print_list_body5610, label %print_tuple_close5634, !llvm.loop !36

print_tuple_single_comma5633:                     ; preds = %print_list_value5617.peel
  %putchar6032 = tail call i32 @putchar(i32 44)
  br label %print_tuple_close5634

print_tuple_close5634:                            ; preds = %print_list_body5610, %print_tuple5546, %print_tuple_single_comma5633
  %puts6033 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.390)
  br label %print_after5550

print_dict_body5646:                              ; preds = %print_dict_value5653.peel, %print_dict_body5646
  %storemerge60286308 = phi i32 [ %print_dict_next5679, %print_dict_body5646 ], [ 1, %print_dict_value5653.peel ]
  %print_dict_comma_call5654 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.320)
  %dict_key_values_slot_base5655 = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot5656 = getelementptr inbounds ptr, ptr %dict_key_values_slot_base5655, i64 %199
  %dict_key_values_base5657 = load ptr, ptr %dict_key_values_slot5656, align 8
  %202 = sext i32 %storemerge60286308 to i64
  %dict_key_value_ptr5658 = getelementptr inbounds double, ptr %dict_key_values_base5657, i64 %202
  %print_dict_key5659 = load double, ptr %dict_key_value_ptr5658, align 8
  %dict_values_slot_base5665 = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot5666 = getelementptr inbounds ptr, ptr %dict_values_slot_base5665, i64 %199
  %dict_values_base5667 = load ptr, ptr %dict_values_slot5666, align 8
  %dict_value_ptr5668 = getelementptr inbounds double, ptr %dict_values_base5667, i64 %202
  %print_dict_value5669 = load double, ptr %dict_value_ptr5668, align 8
  %print_inline_number_call5675 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_key5659)
  %print_dict_colon5676 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.322)
  %print_inline_number_call5677 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.323, double %print_dict_value5669)
  %print_dict_next5679 = add nuw i32 %storemerge60286308, 1
  %print_dict_keep_going5649 = icmp ult i32 %print_dict_next5679, %dict_len5642
  br i1 %print_dict_keep_going5649, label %print_dict_body5646, label %print_dict_after5647, !llvm.loop !37

print_dict_after5647:                             ; preds = %print_dict_body5646, %print_dict_value5653.peel, %print_dict5547
  %puts6029 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.389)
  br label %print_after5550
}

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 40)
  %string_lengths_alloc = tail call ptr @malloc(i32 20)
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
  store i32 1, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 3
  store ptr @str.393, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 3
  store i32 4, ptr %string_init_len_slot6, align 4
  %string_init_ptr_slot7 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 4
  store ptr @str.392, ptr %string_init_ptr_slot7, align 8
  %string_init_len_slot8 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 4
  store i32 5, ptr %string_init_len_slot8, align 4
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
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
!7 = distinct !{!7, !8}
!8 = !{!"llvm.loop.unroll.disable"}
!9 = distinct !{!9, !1}
!10 = distinct !{!10, !1}
!11 = distinct !{!11, !1}
!12 = distinct !{!12, !1}
!13 = distinct !{!13, !1}
!14 = distinct !{!14, !1}
!15 = distinct !{!15, !1}
!16 = distinct !{!16, !1}
!17 = distinct !{!17, !1}
!18 = distinct !{!18, !1}
!19 = distinct !{!19, !1}
!20 = distinct !{!20, !1}
!21 = distinct !{!21, !1}
!22 = distinct !{!22, !1}
!23 = distinct !{!23, !1}
!24 = distinct !{!24, !1}
!25 = distinct !{!25, !1}
!26 = distinct !{!26, !1}
!27 = distinct !{!27, !1}
!28 = distinct !{!28, !1}
!29 = distinct !{!29, !1}
!30 = distinct !{!30, !1}
!31 = distinct !{!31, !1}
!32 = distinct !{!32, !1}
!33 = distinct !{!33, !1}
!34 = distinct !{!34, !1}
!35 = distinct !{!35, !1}
!36 = distinct !{!36, !1}
!37 = distinct !{!37, !1}
