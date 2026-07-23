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
@fmt_print.266 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [11 x i8] c"found four\00", align 1
@str_data_1 = private unnamed_addr constant [15 x i8] c"no ninety-nine\00", align 1
@str.330 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.331 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 32)
  %string_lengths_alloc = tail call ptr @malloc(i32 16)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 10, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 14, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 2
  store ptr @str.331, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 2
  store i32 4, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 3
  store ptr @str.330, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 3
  store i32 5, ptr %string_init_len_slot6, align 4
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

b320.i:                                           ; preds = %list_count_after3145.i.loopexit
  %string_ptrs_base3216.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr3218.i = load ptr, ptr %string_ptrs_base3216.i, align 8
  %puts4571.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3218.i)
  br label %b342.i

b342.i:                                           ; preds = %print_after2972.i, %list_count_after3145.i.loopexit, %b320.i
  %list_length_ptr_base3364.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3365.i = getelementptr inbounds i32, ptr %list_length_ptr_base3364.i, i64 %2
  %list_len3366.i = load i32, ptr %list_length_ptr3365.i, align 4
  %list_count_keep_going33734687.not.i = icmp eq i32 %list_len3366.i, 0
  br i1 %list_count_keep_going33734687.not.i, label %b350.i, label %list_count_body3370.lr.ph.i

list_count_body3370.lr.ph.i:                      ; preds = %b342.i
  %list_value_base_slot_base3376.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3377.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3376.i, i64 %2
  %list_value_base3378.i = load ptr, ptr %list_value_base_slot3377.i, align 8
  %list_tag_base_slot_base3380.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3381.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3380.i, i64 %2
  %list_tag_base3382.i = load ptr, ptr %list_tag_base_slot3381.i, align 8
  %xtraiter80 = and i32 %list_len3366.i, 1
  %0 = icmp eq i32 %list_len3366.i, 1
  br i1 %0, label %list_count_after3371.loopexit.i.unr-lcssa, label %list_count_body3370.lr.ph.i.new

list_count_body3370.lr.ph.i.new:                  ; preds = %list_count_body3370.lr.ph.i
  %unroll_iter83 = and i32 %list_len3366.i, -2
  br label %list_count_body3370.i

b350.i:                                           ; preds = %list_count_after3371.loopexit.i, %b342.i
  %string_ptrs_base3444.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot3445.i = getelementptr inbounds ptr, ptr %string_ptrs_base3444.i, i64 1
  %string_ptr3446.i = load ptr, ptr %string_ptr_slot3445.i, align 8
  %puts4572.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3446.i)
  br label %for398_yield.lr.ph.i

for398_yield.lr.ph.i:                             ; preds = %list_count_after3371.loopexit.i, %b350.i
  %list_length_ptr_base3648.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3649.i = getelementptr inbounds i32, ptr %list_length_ptr_base3648.i, i64 %2
  %list_len3650.i = load i32, ptr %list_length_ptr3649.i, align 4
  %list_value_base_slot_base3660.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3661.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3660.i, i64 %2
  %list_tag_base_slot_base3664.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3665.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3664.i, i64 %2
  %list_count_keep_going36574694.not.i = icmp eq i32 %list_len3650.i, 0
  %xtraiter85 = and i32 %list_len3650.i, 1
  %1 = icmp eq i32 %list_len3650.i, 1
  %unroll_iter88 = and i32 %list_len3650.i, -2
  %lcmp.mod86.not = icmp eq i32 %xtraiter85, 0
  br label %for398_yield.i

b422.i:                                           ; preds = %list_count_after3655.i
  %print_number_call3872.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.266, double %present_num.1.i)
  %list_id3883.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3884.i = add i32 %list_id3883.i, 1
  store i32 %next_list_id3884.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity3885.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3886.not.i = icmp ult i32 %list_id3883.i, %list_table_capacity3885.i
  br i1 %list_table_needs_growth3886.not.i, label %list_table_grow_after3888.i, label %list_table_grow3887.i

list_table_grow.i:                                ; preds = %entry
  %list_table_is_empty.i = icmp eq i32 %list_table_capacity.i, 0
  %list_table_doubled.i = shl i32 %list_table_capacity.i, 1
  %list_table_new_capacity.i = select i1 %list_table_is_empty.i, i32 256, i32 %list_table_doubled.i
  %list_table_ptr_bytes.i = shl i32 %list_table_new_capacity.i, 3
  %list_table_i32_bytes.i = shl i32 %list_table_new_capacity.i, 2
  %list_table_old.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new.i = tail call ptr @realloc(ptr %list_table_old.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2.i = tail call ptr @realloc(ptr %list_table_old1.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new2.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new4.i = tail call ptr @realloc(ptr %list_table_old3.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new4.i, ptr @pyib_list_lengths, align 8
  %list_table_old5.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new6.i = tail call ptr @realloc(ptr %list_table_old5.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new6.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after.i

list_table_grow_after.i:                          ; preds = %list_table_grow.i, %entry
  %list_length_ptr_base.i = load ptr, ptr @pyib_list_lengths, align 8
  %2 = sext i32 %list_id.i to i64
  %list_length_ptr.i = getelementptr inbounds i32, ptr %list_length_ptr_base.i, i64 %2
  store i32 0, ptr %list_length_ptr.i, align 4
  %list_capacity_ptr_base.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base.i, i64 %2
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base.i, i64 %2
  %list_tag_base_slot_base.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base.i, i64 %2
  store ptr %list_values_alloc.i, ptr %list_value_base_slot.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_base_slot.i, align 8
  %list_id8.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id9.i = add i32 %list_id8.i, 1
  store i32 %next_list_id9.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity10.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth11.not.i = icmp ult i32 %list_id8.i, %list_table_capacity10.i
  br i1 %list_table_needs_growth11.not.i, label %list_table_grow_after13.i, label %list_table_grow12.i

list_table_grow12.i:                              ; preds = %list_table_grow_after.i
  %list_table_is_empty14.i = icmp eq i32 %list_table_capacity10.i, 0
  %list_table_doubled15.i = shl i32 %list_table_capacity10.i, 1
  %list_table_new_capacity16.i = select i1 %list_table_is_empty14.i, i32 256, i32 %list_table_doubled15.i
  %list_table_ptr_bytes17.i = shl i32 %list_table_new_capacity16.i, 3
  %list_table_i32_bytes18.i = shl i32 %list_table_new_capacity16.i, 2
  %list_table_new20.i = tail call ptr @realloc(ptr %list_value_base_slot_base.i, i32 %list_table_ptr_bytes17.i)
  store ptr %list_table_new20.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old21.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new22.i = tail call ptr @realloc(ptr %list_table_old21.i, i32 %list_table_ptr_bytes17.i)
  store ptr %list_table_new22.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old23.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new24.i = tail call ptr @realloc(ptr %list_table_old23.i, i32 %list_table_i32_bytes18.i)
  store ptr %list_table_new24.i, ptr @pyib_list_lengths, align 8
  %list_table_old25.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new26.i = tail call ptr @realloc(ptr %list_table_old25.i, i32 %list_table_i32_bytes18.i)
  store ptr %list_table_new26.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity16.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after13.i

list_table_grow_after13.i:                        ; preds = %list_table_grow12.i, %list_table_grow_after.i
  %list_length_ptr_base27.i = load ptr, ptr @pyib_list_lengths, align 8
  %3 = sext i32 %list_id8.i to i64
  %list_length_ptr28.i = getelementptr inbounds i32, ptr %list_length_ptr_base27.i, i64 %3
  store i32 0, ptr %list_length_ptr28.i, align 4
  %list_capacity_ptr_base29.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr30.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base29.i, i64 %3
  store i32 8, ptr %list_capacity_ptr30.i, align 4
  %list_values_alloc31.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc32.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base33.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot34.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base33.i, i64 %3
  %list_tag_base_slot_base35.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot36.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base35.i, i64 %3
  store ptr %list_values_alloc31.i, ptr %list_value_base_slot34.i, align 8
  store ptr %list_tags_alloc32.i, ptr %list_tag_base_slot36.i, align 8
  %list_length_ptr_base37.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr38.i = getelementptr inbounds i32, ptr %list_length_ptr_base37.i, i64 %3
  %list_len.i = load i32, ptr %list_length_ptr38.i, align 4
  %list_capacity_ptr_base39.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr40.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base39.i, i64 %3
  %list_capacity.i = load i32, ptr %list_capacity_ptr40.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %list_table_grow_after13.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %old_list_values.i = load ptr, ptr %list_value_base_slot34.i, align 8
  %new_list_values.i = tail call ptr @realloc(ptr %old_list_values.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc32.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot34.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot36.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr40.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %list_table_grow_after13.i
  %list_value_base_slot_base45.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot46.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base45.i, i64 %3
  %list_value_base.i = load ptr, ptr %list_value_base_slot46.i, align 8
  %4 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %4
  %list_tag_base_slot_base47.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot48.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base47.i, i64 %3
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot48.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %4
  store double 1.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr38.i, align 4
  %list_length_ptr_base50.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr51.i = getelementptr inbounds i32, ptr %list_length_ptr_base50.i, i64 %3
  %list_len52.i = load i32, ptr %list_length_ptr51.i, align 4
  %list_capacity_ptr_base54.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr55.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base54.i, i64 %3
  %list_capacity56.i = load i32, ptr %list_capacity_ptr55.i, align 4
  %list_needs_growth57.not.i = icmp ult i32 %list_len52.i, %list_capacity56.i
  br i1 %list_needs_growth57.not.i, label %list_grow_after59.i, label %list_grow58.i

list_grow58.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled60.i = shl i32 %list_capacity56.i, 1
  %list_required_capacity61.i = add i32 %list_len52.i, 1
  %list_new_capacity63.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled60.i, i32 %list_required_capacity61.i)
  %list_value_bytes64.i = shl i32 %list_new_capacity63.i, 3
  %list_tag_bytes65.i = shl i32 %list_new_capacity63.i, 2
  %old_list_values70.i = load ptr, ptr %list_value_base_slot46.i, align 8
  %old_list_tags71.i = load ptr, ptr %list_tag_base_slot48.i, align 8
  %new_list_values72.i = tail call ptr @realloc(ptr %old_list_values70.i, i32 %list_value_bytes64.i)
  %new_list_tags73.i = tail call ptr @realloc(ptr %old_list_tags71.i, i32 %list_tag_bytes65.i)
  store ptr %new_list_values72.i, ptr %list_value_base_slot46.i, align 8
  store ptr %new_list_tags73.i, ptr %list_tag_base_slot48.i, align 8
  store i32 %list_new_capacity63.i, ptr %list_capacity_ptr55.i, align 4
  br label %list_grow_after59.i

list_grow_after59.i:                              ; preds = %list_grow58.i, %list_grow_after.i
  %list_value_base_slot_base75.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot76.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base75.i, i64 %3
  %list_value_base77.i = load ptr, ptr %list_value_base_slot76.i, align 8
  %5 = sext i32 %list_len52.i to i64
  %list_value_ptr78.i = getelementptr inbounds double, ptr %list_value_base77.i, i64 %5
  %list_tag_base_slot_base79.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot80.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base79.i, i64 %3
  %list_tag_base81.i = load ptr, ptr %list_tag_base_slot80.i, align 8
  %list_tag_ptr82.i = getelementptr inbounds i32, ptr %list_tag_base81.i, i64 %5
  store double 2.000000e+00, ptr %list_value_ptr78.i, align 8
  store i32 0, ptr %list_tag_ptr82.i, align 4
  %list_len_inc83.i = add i32 %list_len52.i, 1
  store i32 %list_len_inc83.i, ptr %list_length_ptr51.i, align 4
  %list_length_ptr_base85.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr86.i = getelementptr inbounds i32, ptr %list_length_ptr_base85.i, i64 %3
  %list_len87.i = load i32, ptr %list_length_ptr86.i, align 4
  %list_capacity_ptr_base89.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr90.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base89.i, i64 %3
  %list_capacity91.i = load i32, ptr %list_capacity_ptr90.i, align 4
  %list_needs_growth92.not.i = icmp ult i32 %list_len87.i, %list_capacity91.i
  br i1 %list_needs_growth92.not.i, label %list_grow_after94.i, label %list_grow93.i

list_grow93.i:                                    ; preds = %list_grow_after59.i
  %list_capacity_doubled95.i = shl i32 %list_capacity91.i, 1
  %list_required_capacity96.i = add i32 %list_len87.i, 1
  %list_new_capacity98.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled95.i, i32 %list_required_capacity96.i)
  %list_value_bytes99.i = shl i32 %list_new_capacity98.i, 3
  %list_tag_bytes100.i = shl i32 %list_new_capacity98.i, 2
  %old_list_values105.i = load ptr, ptr %list_value_base_slot76.i, align 8
  %old_list_tags106.i = load ptr, ptr %list_tag_base_slot80.i, align 8
  %new_list_values107.i = tail call ptr @realloc(ptr %old_list_values105.i, i32 %list_value_bytes99.i)
  %new_list_tags108.i = tail call ptr @realloc(ptr %old_list_tags106.i, i32 %list_tag_bytes100.i)
  store ptr %new_list_values107.i, ptr %list_value_base_slot76.i, align 8
  store ptr %new_list_tags108.i, ptr %list_tag_base_slot80.i, align 8
  store i32 %list_new_capacity98.i, ptr %list_capacity_ptr90.i, align 4
  br label %list_grow_after94.i

list_grow_after94.i:                              ; preds = %list_grow93.i, %list_grow_after59.i
  %list_value_base_slot_base110.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot111.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base110.i, i64 %3
  %list_value_base112.i = load ptr, ptr %list_value_base_slot111.i, align 8
  %6 = sext i32 %list_len87.i to i64
  %list_value_ptr113.i = getelementptr inbounds double, ptr %list_value_base112.i, i64 %6
  %list_tag_base_slot_base114.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot115.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base114.i, i64 %3
  %list_tag_base116.i = load ptr, ptr %list_tag_base_slot115.i, align 8
  %list_tag_ptr117.i = getelementptr inbounds i32, ptr %list_tag_base116.i, i64 %6
  store double 3.000000e+00, ptr %list_value_ptr113.i, align 8
  store i32 0, ptr %list_tag_ptr117.i, align 4
  %list_len_inc118.i = add i32 %list_len87.i, 1
  store i32 %list_len_inc118.i, ptr %list_length_ptr86.i, align 4
  %list_length_ptr_base120.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr121.i = getelementptr inbounds i32, ptr %list_length_ptr_base120.i, i64 %3
  %list_len122.i = load i32, ptr %list_length_ptr121.i, align 4
  %list_capacity_ptr_base124.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr125.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base124.i, i64 %3
  %list_capacity126.i = load i32, ptr %list_capacity_ptr125.i, align 4
  %list_needs_growth127.not.i = icmp ult i32 %list_len122.i, %list_capacity126.i
  br i1 %list_needs_growth127.not.i, label %list_grow_after129.i, label %list_grow128.i

list_grow128.i:                                   ; preds = %list_grow_after94.i
  %list_capacity_doubled130.i = shl i32 %list_capacity126.i, 1
  %list_required_capacity131.i = add i32 %list_len122.i, 1
  %list_new_capacity133.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled130.i, i32 %list_required_capacity131.i)
  %list_value_bytes134.i = shl i32 %list_new_capacity133.i, 3
  %list_tag_bytes135.i = shl i32 %list_new_capacity133.i, 2
  %old_list_values140.i = load ptr, ptr %list_value_base_slot111.i, align 8
  %old_list_tags141.i = load ptr, ptr %list_tag_base_slot115.i, align 8
  %new_list_values142.i = tail call ptr @realloc(ptr %old_list_values140.i, i32 %list_value_bytes134.i)
  %new_list_tags143.i = tail call ptr @realloc(ptr %old_list_tags141.i, i32 %list_tag_bytes135.i)
  store ptr %new_list_values142.i, ptr %list_value_base_slot111.i, align 8
  store ptr %new_list_tags143.i, ptr %list_tag_base_slot115.i, align 8
  store i32 %list_new_capacity133.i, ptr %list_capacity_ptr125.i, align 4
  br label %list_grow_after129.i

list_grow_after129.i:                             ; preds = %list_grow128.i, %list_grow_after94.i
  %list_value_base_slot_base145.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot146.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base145.i, i64 %3
  %list_value_base147.i = load ptr, ptr %list_value_base_slot146.i, align 8
  %7 = sext i32 %list_len122.i to i64
  %list_value_ptr148.i = getelementptr inbounds double, ptr %list_value_base147.i, i64 %7
  %list_tag_base_slot_base149.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot150.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base149.i, i64 %3
  %list_tag_base151.i = load ptr, ptr %list_tag_base_slot150.i, align 8
  %list_tag_ptr152.i = getelementptr inbounds i32, ptr %list_tag_base151.i, i64 %7
  store double 4.000000e+00, ptr %list_value_ptr148.i, align 8
  store i32 0, ptr %list_tag_ptr152.i, align 4
  %list_len_inc153.i = add i32 %list_len122.i, 1
  store i32 %list_len_inc153.i, ptr %list_length_ptr121.i, align 4
  %list_length_ptr_base155.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr156.i = getelementptr inbounds i32, ptr %list_length_ptr_base155.i, i64 %3
  %list_len157.i = load i32, ptr %list_length_ptr156.i, align 4
  %list_capacity_ptr_base159.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr160.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base159.i, i64 %3
  %list_capacity161.i = load i32, ptr %list_capacity_ptr160.i, align 4
  %list_needs_growth162.not.i = icmp ult i32 %list_len157.i, %list_capacity161.i
  br i1 %list_needs_growth162.not.i, label %list_grow_after164.i, label %list_grow163.i

list_grow163.i:                                   ; preds = %list_grow_after129.i
  %list_capacity_doubled165.i = shl i32 %list_capacity161.i, 1
  %list_required_capacity166.i = add i32 %list_len157.i, 1
  %list_new_capacity168.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled165.i, i32 %list_required_capacity166.i)
  %list_value_bytes169.i = shl i32 %list_new_capacity168.i, 3
  %list_tag_bytes170.i = shl i32 %list_new_capacity168.i, 2
  %old_list_values175.i = load ptr, ptr %list_value_base_slot146.i, align 8
  %old_list_tags176.i = load ptr, ptr %list_tag_base_slot150.i, align 8
  %new_list_values177.i = tail call ptr @realloc(ptr %old_list_values175.i, i32 %list_value_bytes169.i)
  %new_list_tags178.i = tail call ptr @realloc(ptr %old_list_tags176.i, i32 %list_tag_bytes170.i)
  store ptr %new_list_values177.i, ptr %list_value_base_slot146.i, align 8
  store ptr %new_list_tags178.i, ptr %list_tag_base_slot150.i, align 8
  store i32 %list_new_capacity168.i, ptr %list_capacity_ptr160.i, align 4
  br label %list_grow_after164.i

list_grow_after164.i:                             ; preds = %list_grow163.i, %list_grow_after129.i
  %list_value_base_slot_base180.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot181.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base180.i, i64 %3
  %list_value_base182.i = load ptr, ptr %list_value_base_slot181.i, align 8
  %8 = sext i32 %list_len157.i to i64
  %list_value_ptr183.i = getelementptr inbounds double, ptr %list_value_base182.i, i64 %8
  %list_tag_base_slot_base184.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot185.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base184.i, i64 %3
  %list_tag_base186.i = load ptr, ptr %list_tag_base_slot185.i, align 8
  %list_tag_ptr187.i = getelementptr inbounds i32, ptr %list_tag_base186.i, i64 %8
  store double 5.000000e+00, ptr %list_value_ptr183.i, align 8
  store i32 0, ptr %list_tag_ptr187.i, align 4
  %list_len_inc188.i = add i32 %list_len157.i, 1
  store i32 %list_len_inc188.i, ptr %list_length_ptr156.i, align 4
  %list_length_ptr_base200.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr201.i = getelementptr inbounds i32, ptr %list_length_ptr_base200.i, i64 %3
  %list_len202.i = load i32, ptr %list_length_ptr201.i, align 4
  %list_extend_keep_going4579.not.i = icmp eq i32 %list_len202.i, 0
  br i1 %list_extend_keep_going4579.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after164.i, %list_grow_after222.i
  %storemerge4580.i = phi i32 [ %list_extend_next.i, %list_grow_after222.i ], [ 0, %list_grow_after164.i ]
  %list_value_base_slot_base204.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot205.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base204.i, i64 %3
  %list_value_base206.i = load ptr, ptr %list_value_base_slot205.i, align 8
  %9 = sext i32 %storemerge4580.i to i64
  %list_value_ptr207.i = getelementptr inbounds double, ptr %list_value_base206.i, i64 %9
  %list_tag_base_slot_base208.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot209.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base208.i, i64 %3
  %list_tag_base210.i = load ptr, ptr %list_tag_base_slot209.i, align 8
  %list_tag_ptr211.i = getelementptr inbounds i32, ptr %list_tag_base210.i, i64 %9
  %list_value.i = load double, ptr %list_value_ptr207.i, align 8
  %list_tag.i = load i32, ptr %list_tag_ptr211.i, align 4
  %list_length_ptr_base213.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr214.i = getelementptr inbounds i32, ptr %list_length_ptr_base213.i, i64 %2
  %list_len215.i = load i32, ptr %list_length_ptr214.i, align 4
  %list_capacity_ptr_base217.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr218.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base217.i, i64 %2
  %list_capacity219.i = load i32, ptr %list_capacity_ptr218.i, align 4
  %list_needs_growth220.not.i = icmp ult i32 %list_len215.i, %list_capacity219.i
  br i1 %list_needs_growth220.not.i, label %list_grow_after222.i, label %list_grow221.i

list_extend_after.i:                              ; preds = %list_grow_after222.i, %list_grow_after164.i
  %list_length_ptr_base278.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr279.i = getelementptr inbounds i32, ptr %list_length_ptr_base278.i, i64 %2
  %list_len280.i = load i32, ptr %list_length_ptr279.i, align 4
  %list_count_keep_going4583.not.i = icmp eq i32 %list_len280.i, 0
  br i1 %list_count_keep_going4583.not.i, label %list_count_after.i, label %list_count_body.lr.ph.i

list_count_body.lr.ph.i:                          ; preds = %list_extend_after.i
  %list_value_base_slot_base283.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot284.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base283.i, i64 %2
  %list_value_base285.i = load ptr, ptr %list_value_base_slot284.i, align 8
  %list_tag_base_slot_base287.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot288.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base287.i, i64 %2
  %list_tag_base289.i = load ptr, ptr %list_tag_base_slot288.i, align 8
  %xtraiter = and i32 %list_len280.i, 1
  %10 = icmp eq i32 %list_len280.i, 1
  br i1 %10, label %list_count_after.i.loopexit.unr-lcssa, label %list_count_body.lr.ph.i.new

list_count_body.lr.ph.i.new:                      ; preds = %list_count_body.lr.ph.i
  %unroll_iter = and i32 %list_len280.i, -2
  br label %list_count_body.i

list_grow221.i:                                   ; preds = %list_extend_body.i
  %list_capacity_doubled223.i = shl i32 %list_capacity219.i, 1
  %list_required_capacity224.i = add i32 %list_len215.i, 1
  %list_new_capacity226.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled223.i, i32 %list_required_capacity224.i)
  %list_value_bytes227.i = shl i32 %list_new_capacity226.i, 3
  %list_tag_bytes228.i = shl i32 %list_new_capacity226.i, 2
  %list_value_base_slot230.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base204.i, i64 %2
  %list_tag_base_slot232.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base208.i, i64 %2
  %old_list_values233.i = load ptr, ptr %list_value_base_slot230.i, align 8
  %old_list_tags234.i = load ptr, ptr %list_tag_base_slot232.i, align 8
  %new_list_values235.i = tail call ptr @realloc(ptr %old_list_values233.i, i32 %list_value_bytes227.i)
  %new_list_tags236.i = tail call ptr @realloc(ptr %old_list_tags234.i, i32 %list_tag_bytes228.i)
  store ptr %new_list_values235.i, ptr %list_value_base_slot230.i, align 8
  store ptr %new_list_tags236.i, ptr %list_tag_base_slot232.i, align 8
  store i32 %list_new_capacity226.i, ptr %list_capacity_ptr218.i, align 4
  br label %list_grow_after222.i

list_grow_after222.i:                             ; preds = %list_grow221.i, %list_extend_body.i
  %list_value_base_slot_base238.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot239.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base238.i, i64 %2
  %list_value_base240.i = load ptr, ptr %list_value_base_slot239.i, align 8
  %11 = sext i32 %list_len215.i to i64
  %list_value_ptr241.i = getelementptr inbounds double, ptr %list_value_base240.i, i64 %11
  %list_tag_base_slot_base242.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot243.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base242.i, i64 %2
  %list_tag_base244.i = load ptr, ptr %list_tag_base_slot243.i, align 8
  %list_tag_ptr245.i = getelementptr inbounds i32, ptr %list_tag_base244.i, i64 %11
  store double %list_value.i, ptr %list_value_ptr241.i, align 8
  store i32 %list_tag.i, ptr %list_tag_ptr245.i, align 4
  %list_len_inc246.i = add i32 %list_len215.i, 1
  store i32 %list_len_inc246.i, ptr %list_length_ptr214.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge4580.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len202.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_count_body.i:                                ; preds = %list_count_body.i, %list_count_body.lr.ph.i.new
  %list_count_next29445814585.i = phi i32 [ 0, %list_count_body.lr.ph.i.new ], [ %list_count_next294.i.1, %list_count_body.i ]
  %list_count_next45824584.i = phi double [ 0.000000e+00, %list_count_body.lr.ph.i.new ], [ %list_count_next.i.1, %list_count_body.i ]
  %niter = phi i32 [ 0, %list_count_body.lr.ph.i.new ], [ %niter.next.1, %list_count_body.i ]
  %12 = sext i32 %list_count_next29445814585.i to i64
  %list_value_ptr286.i = getelementptr inbounds double, ptr %list_value_base285.i, i64 %12
  %list_tag_ptr290.i = getelementptr inbounds i32, ptr %list_tag_base289.i, i64 %12
  %list_value291.i = load double, ptr %list_value_ptr286.i, align 8
  %list_tag292.i = load i32, ptr %list_tag_ptr290.i, align 4
  %value_tag_eq.i = icmp eq i32 %list_tag292.i, 0
  %value_eq.i = fcmp oeq double %list_value291.i, 3.000000e+00
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %list_count_addend.i = uitofp i1 %runtime_eq.i to double
  %list_count_next.i = fadd double %list_count_next45824584.i, %list_count_addend.i
  %list_count_next294.i = or disjoint i32 %list_count_next29445814585.i, 1
  %13 = sext i32 %list_count_next294.i to i64
  %list_value_ptr286.i.1 = getelementptr inbounds double, ptr %list_value_base285.i, i64 %13
  %list_tag_ptr290.i.1 = getelementptr inbounds i32, ptr %list_tag_base289.i, i64 %13
  %list_value291.i.1 = load double, ptr %list_value_ptr286.i.1, align 8
  %list_tag292.i.1 = load i32, ptr %list_tag_ptr290.i.1, align 4
  %value_tag_eq.i.1 = icmp eq i32 %list_tag292.i.1, 0
  %value_eq.i.1 = fcmp oeq double %list_value291.i.1, 3.000000e+00
  %runtime_eq.i.1 = and i1 %value_eq.i.1, %value_tag_eq.i.1
  %list_count_addend.i.1 = uitofp i1 %runtime_eq.i.1 to double
  %list_count_next.i.1 = fadd double %list_count_next.i, %list_count_addend.i.1
  %list_count_next294.i.1 = add nuw i32 %list_count_next29445814585.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %list_count_after.i.loopexit.unr-lcssa, label %list_count_body.i

list_count_after.i.loopexit.unr-lcssa:            ; preds = %list_count_body.i, %list_count_body.lr.ph.i
  %list_count_next.i.lcssa.ph = phi double [ undef, %list_count_body.lr.ph.i ], [ %list_count_next.i.1, %list_count_body.i ]
  %list_count_next29445814585.i.unr = phi i32 [ 0, %list_count_body.lr.ph.i ], [ %list_count_next294.i.1, %list_count_body.i ]
  %list_count_next45824584.i.unr = phi double [ 0.000000e+00, %list_count_body.lr.ph.i ], [ %list_count_next.i.1, %list_count_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %list_count_after.i, label %list_count_body.i.epil

list_count_body.i.epil:                           ; preds = %list_count_after.i.loopexit.unr-lcssa
  %14 = sext i32 %list_count_next29445814585.i.unr to i64
  %list_value_ptr286.i.epil = getelementptr inbounds double, ptr %list_value_base285.i, i64 %14
  %list_tag_ptr290.i.epil = getelementptr inbounds i32, ptr %list_tag_base289.i, i64 %14
  %list_value291.i.epil = load double, ptr %list_value_ptr286.i.epil, align 8
  %list_tag292.i.epil = load i32, ptr %list_tag_ptr290.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %list_tag292.i.epil, 0
  %value_eq.i.epil = fcmp oeq double %list_value291.i.epil, 3.000000e+00
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %list_count_addend.i.epil = uitofp i1 %runtime_eq.i.epil to double
  %list_count_next.i.epil = fadd double %list_count_next45824584.i.unr, %list_count_addend.i.epil
  br label %list_count_after.i

list_count_after.i:                               ; preds = %list_count_body.i.epil, %list_count_after.i.loopexit.unr-lcssa, %list_extend_after.i
  %list_count_next4582.lcssa.i = phi double [ 0.000000e+00, %list_extend_after.i ], [ %list_count_next.i.lcssa.ph, %list_count_after.i.loopexit.unr-lcssa ], [ %list_count_next.i.epil, %list_count_body.i.epil ]
  %seq_contains.i = fcmp ueq double %list_count_next4582.lcssa.i, 0.000000e+00
  %str.sink = select i1 %seq_contains.i, ptr @str.330, ptr @str.331
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.sink)
  %list_length_ptr_base389.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr390.i = getelementptr inbounds i32, ptr %list_length_ptr_base389.i, i64 %2
  %list_len391.i = load i32, ptr %list_length_ptr390.i, align 4
  %list_count_keep_going3984589.not.i = icmp eq i32 %list_len391.i, 0
  br i1 %list_count_keep_going3984589.not.i, label %list_count_after396.i, label %list_count_body395.lr.ph.i

list_count_body395.lr.ph.i:                       ; preds = %list_count_after.i
  %list_value_base_slot_base401.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot402.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base401.i, i64 %2
  %list_value_base403.i = load ptr, ptr %list_value_base_slot402.i, align 8
  %list_tag_base_slot_base405.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot406.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base405.i, i64 %2
  %list_tag_base407.i = load ptr, ptr %list_tag_base_slot406.i, align 8
  %xtraiter10 = and i32 %list_len391.i, 1
  %15 = icmp eq i32 %list_len391.i, 1
  br i1 %15, label %list_count_after396.i.loopexit.unr-lcssa, label %list_count_body395.lr.ph.i.new

list_count_body395.lr.ph.i.new:                   ; preds = %list_count_body395.lr.ph.i
  %unroll_iter13 = and i32 %list_len391.i, -2
  br label %list_count_body395.i

list_count_body395.i:                             ; preds = %list_count_body395.i, %list_count_body395.lr.ph.i.new
  %list_count_next41845874591.i = phi i32 [ 0, %list_count_body395.lr.ph.i.new ], [ %list_count_next418.i.1, %list_count_body395.i ]
  %list_count_next41645884590.i = phi double [ 0.000000e+00, %list_count_body395.lr.ph.i.new ], [ %list_count_next416.i.1, %list_count_body395.i ]
  %niter14 = phi i32 [ 0, %list_count_body395.lr.ph.i.new ], [ %niter14.next.1, %list_count_body395.i ]
  %16 = sext i32 %list_count_next41845874591.i to i64
  %list_value_ptr404.i = getelementptr inbounds double, ptr %list_value_base403.i, i64 %16
  %list_tag_ptr408.i = getelementptr inbounds i32, ptr %list_tag_base407.i, i64 %16
  %list_value409.i = load double, ptr %list_value_ptr404.i, align 8
  %list_tag410.i = load i32, ptr %list_tag_ptr408.i, align 4
  %value_tag_eq411.i = icmp eq i32 %list_tag410.i, 0
  %value_eq412.i = fcmp oeq double %list_value409.i, 6.000000e+00
  %runtime_eq413.i = and i1 %value_eq412.i, %value_tag_eq411.i
  %list_count_addend415.i = uitofp i1 %runtime_eq413.i to double
  %list_count_next416.i = fadd double %list_count_next41645884590.i, %list_count_addend415.i
  %list_count_next418.i = or disjoint i32 %list_count_next41845874591.i, 1
  %17 = sext i32 %list_count_next418.i to i64
  %list_value_ptr404.i.1 = getelementptr inbounds double, ptr %list_value_base403.i, i64 %17
  %list_tag_ptr408.i.1 = getelementptr inbounds i32, ptr %list_tag_base407.i, i64 %17
  %list_value409.i.1 = load double, ptr %list_value_ptr404.i.1, align 8
  %list_tag410.i.1 = load i32, ptr %list_tag_ptr408.i.1, align 4
  %value_tag_eq411.i.1 = icmp eq i32 %list_tag410.i.1, 0
  %value_eq412.i.1 = fcmp oeq double %list_value409.i.1, 6.000000e+00
  %runtime_eq413.i.1 = and i1 %value_eq412.i.1, %value_tag_eq411.i.1
  %list_count_addend415.i.1 = uitofp i1 %runtime_eq413.i.1 to double
  %list_count_next416.i.1 = fadd double %list_count_next416.i, %list_count_addend415.i.1
  %list_count_next418.i.1 = add nuw i32 %list_count_next41845874591.i, 2
  %niter14.next.1 = add i32 %niter14, 2
  %niter14.ncmp.1.not = icmp eq i32 %niter14.next.1, %unroll_iter13
  br i1 %niter14.ncmp.1.not, label %list_count_after396.i.loopexit.unr-lcssa, label %list_count_body395.i

list_count_after396.i.loopexit.unr-lcssa:         ; preds = %list_count_body395.i, %list_count_body395.lr.ph.i
  %list_count_next416.i.lcssa.ph = phi double [ undef, %list_count_body395.lr.ph.i ], [ %list_count_next416.i.1, %list_count_body395.i ]
  %list_count_next41845874591.i.unr = phi i32 [ 0, %list_count_body395.lr.ph.i ], [ %list_count_next418.i.1, %list_count_body395.i ]
  %list_count_next41645884590.i.unr = phi double [ 0.000000e+00, %list_count_body395.lr.ph.i ], [ %list_count_next416.i.1, %list_count_body395.i ]
  %lcmp.mod11.not = icmp eq i32 %xtraiter10, 0
  br i1 %lcmp.mod11.not, label %list_count_after396.i, label %list_count_body395.i.epil

list_count_body395.i.epil:                        ; preds = %list_count_after396.i.loopexit.unr-lcssa
  %18 = sext i32 %list_count_next41845874591.i.unr to i64
  %list_value_ptr404.i.epil = getelementptr inbounds double, ptr %list_value_base403.i, i64 %18
  %list_tag_ptr408.i.epil = getelementptr inbounds i32, ptr %list_tag_base407.i, i64 %18
  %list_value409.i.epil = load double, ptr %list_value_ptr404.i.epil, align 8
  %list_tag410.i.epil = load i32, ptr %list_tag_ptr408.i.epil, align 4
  %value_tag_eq411.i.epil = icmp eq i32 %list_tag410.i.epil, 0
  %value_eq412.i.epil = fcmp oeq double %list_value409.i.epil, 6.000000e+00
  %runtime_eq413.i.epil = and i1 %value_eq412.i.epil, %value_tag_eq411.i.epil
  %list_count_addend415.i.epil = uitofp i1 %runtime_eq413.i.epil to double
  %list_count_next416.i.epil = fadd double %list_count_next41645884590.i.unr, %list_count_addend415.i.epil
  br label %list_count_after396.i

list_count_after396.i:                            ; preds = %list_count_body395.i.epil, %list_count_after396.i.loopexit.unr-lcssa, %list_count_after.i
  %list_count_next4164588.lcssa.i = phi double [ 0.000000e+00, %list_count_after.i ], [ %list_count_next416.i.lcssa.ph, %list_count_after396.i.loopexit.unr-lcssa ], [ %list_count_next416.i.epil, %list_count_body395.i.epil ]
  %seq_contains420.i = fcmp ueq double %list_count_next4164588.lcssa.i, 0.000000e+00
  %str.308.sink = select i1 %seq_contains420.i, ptr @str.330, ptr @str.331
  %puts4551.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.308.sink)
  %list_length_ptr_base605.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr606.i = getelementptr inbounds i32, ptr %list_length_ptr_base605.i, i64 %2
  %list_len607.i = load i32, ptr %list_length_ptr606.i, align 4
  %list_count_keep_going6144596.not.i = icmp eq i32 %list_len607.i, 0
  br i1 %list_count_keep_going6144596.not.i, label %list_count_after612.i, label %list_count_body611.lr.ph.i

list_count_body611.lr.ph.i:                       ; preds = %list_count_after396.i
  %list_value_base_slot_base617.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot618.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base617.i, i64 %2
  %list_value_base619.i = load ptr, ptr %list_value_base_slot618.i, align 8
  %list_tag_base_slot_base621.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot622.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base621.i, i64 %2
  %list_tag_base623.i = load ptr, ptr %list_tag_base_slot622.i, align 8
  %xtraiter15 = and i32 %list_len607.i, 1
  %19 = icmp eq i32 %list_len607.i, 1
  br i1 %19, label %list_count_after612.i.loopexit.unr-lcssa, label %list_count_body611.lr.ph.i.new

list_count_body611.lr.ph.i.new:                   ; preds = %list_count_body611.lr.ph.i
  %unroll_iter18 = and i32 %list_len607.i, -2
  br label %list_count_body611.i

list_count_body611.i:                             ; preds = %list_count_body611.i, %list_count_body611.lr.ph.i.new
  %list_count_next63445944598.i = phi i32 [ 0, %list_count_body611.lr.ph.i.new ], [ %list_count_next634.i.1, %list_count_body611.i ]
  %list_count_next63245954597.i = phi double [ 0.000000e+00, %list_count_body611.lr.ph.i.new ], [ %list_count_next632.i.1, %list_count_body611.i ]
  %niter19 = phi i32 [ 0, %list_count_body611.lr.ph.i.new ], [ %niter19.next.1, %list_count_body611.i ]
  %20 = sext i32 %list_count_next63445944598.i to i64
  %list_value_ptr620.i = getelementptr inbounds double, ptr %list_value_base619.i, i64 %20
  %list_tag_ptr624.i = getelementptr inbounds i32, ptr %list_tag_base623.i, i64 %20
  %list_value625.i = load double, ptr %list_value_ptr620.i, align 8
  %list_tag626.i = load i32, ptr %list_tag_ptr624.i, align 4
  %value_tag_eq627.i = icmp eq i32 %list_tag626.i, 0
  %value_eq628.i = fcmp oeq double %list_value625.i, 6.000000e+00
  %runtime_eq629.i = and i1 %value_eq628.i, %value_tag_eq627.i
  %list_count_addend631.i = uitofp i1 %runtime_eq629.i to double
  %list_count_next632.i = fadd double %list_count_next63245954597.i, %list_count_addend631.i
  %list_count_next634.i = or disjoint i32 %list_count_next63445944598.i, 1
  %21 = sext i32 %list_count_next634.i to i64
  %list_value_ptr620.i.1 = getelementptr inbounds double, ptr %list_value_base619.i, i64 %21
  %list_tag_ptr624.i.1 = getelementptr inbounds i32, ptr %list_tag_base623.i, i64 %21
  %list_value625.i.1 = load double, ptr %list_value_ptr620.i.1, align 8
  %list_tag626.i.1 = load i32, ptr %list_tag_ptr624.i.1, align 4
  %value_tag_eq627.i.1 = icmp eq i32 %list_tag626.i.1, 0
  %value_eq628.i.1 = fcmp oeq double %list_value625.i.1, 6.000000e+00
  %runtime_eq629.i.1 = and i1 %value_eq628.i.1, %value_tag_eq627.i.1
  %list_count_addend631.i.1 = uitofp i1 %runtime_eq629.i.1 to double
  %list_count_next632.i.1 = fadd double %list_count_next632.i, %list_count_addend631.i.1
  %list_count_next634.i.1 = add nuw i32 %list_count_next63445944598.i, 2
  %niter19.next.1 = add i32 %niter19, 2
  %niter19.ncmp.1.not = icmp eq i32 %niter19.next.1, %unroll_iter18
  br i1 %niter19.ncmp.1.not, label %list_count_after612.i.loopexit.unr-lcssa, label %list_count_body611.i

list_count_after612.i.loopexit.unr-lcssa:         ; preds = %list_count_body611.i, %list_count_body611.lr.ph.i
  %list_count_next632.i.lcssa.ph = phi double [ undef, %list_count_body611.lr.ph.i ], [ %list_count_next632.i.1, %list_count_body611.i ]
  %list_count_next63445944598.i.unr = phi i32 [ 0, %list_count_body611.lr.ph.i ], [ %list_count_next634.i.1, %list_count_body611.i ]
  %list_count_next63245954597.i.unr = phi double [ 0.000000e+00, %list_count_body611.lr.ph.i ], [ %list_count_next632.i.1, %list_count_body611.i ]
  %lcmp.mod16.not = icmp eq i32 %xtraiter15, 0
  br i1 %lcmp.mod16.not, label %list_count_after612.i, label %list_count_body611.i.epil

list_count_body611.i.epil:                        ; preds = %list_count_after612.i.loopexit.unr-lcssa
  %22 = sext i32 %list_count_next63445944598.i.unr to i64
  %list_value_ptr620.i.epil = getelementptr inbounds double, ptr %list_value_base619.i, i64 %22
  %list_tag_ptr624.i.epil = getelementptr inbounds i32, ptr %list_tag_base623.i, i64 %22
  %list_value625.i.epil = load double, ptr %list_value_ptr620.i.epil, align 8
  %list_tag626.i.epil = load i32, ptr %list_tag_ptr624.i.epil, align 4
  %value_tag_eq627.i.epil = icmp eq i32 %list_tag626.i.epil, 0
  %value_eq628.i.epil = fcmp oeq double %list_value625.i.epil, 6.000000e+00
  %runtime_eq629.i.epil = and i1 %value_eq628.i.epil, %value_tag_eq627.i.epil
  %list_count_addend631.i.epil = uitofp i1 %runtime_eq629.i.epil to double
  %list_count_next632.i.epil = fadd double %list_count_next63245954597.i.unr, %list_count_addend631.i.epil
  br label %list_count_after612.i

list_count_after612.i:                            ; preds = %list_count_body611.i.epil, %list_count_after612.i.loopexit.unr-lcssa, %list_count_after396.i
  %list_count_next6324595.lcssa.i = phi double [ 0.000000e+00, %list_count_after396.i ], [ %list_count_next632.i.lcssa.ph, %list_count_after612.i.loopexit.unr-lcssa ], [ %list_count_next632.i.epil, %list_count_body611.i.epil ]
  %seq_contains636.i = fcmp ueq double %list_count_next6324595.lcssa.i, 0.000000e+00
  %str.310.sink = select i1 %seq_contains636.i, ptr @str.331, ptr @str.330
  %puts4553.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.310.sink)
  %list_length_ptr_base821.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr822.i = getelementptr inbounds i32, ptr %list_length_ptr_base821.i, i64 %2
  %list_len823.i = load i32, ptr %list_length_ptr822.i, align 4
  %list_count_keep_going8304603.not.i = icmp eq i32 %list_len823.i, 0
  br i1 %list_count_keep_going8304603.not.i, label %list_count_after828.i, label %list_count_body827.lr.ph.i

list_count_body827.lr.ph.i:                       ; preds = %list_count_after612.i
  %list_value_base_slot_base833.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot834.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base833.i, i64 %2
  %list_value_base835.i = load ptr, ptr %list_value_base_slot834.i, align 8
  %list_tag_base_slot_base837.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot838.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base837.i, i64 %2
  %list_tag_base839.i = load ptr, ptr %list_tag_base_slot838.i, align 8
  %xtraiter20 = and i32 %list_len823.i, 1
  %23 = icmp eq i32 %list_len823.i, 1
  br i1 %23, label %list_count_after828.i.loopexit.unr-lcssa, label %list_count_body827.lr.ph.i.new

list_count_body827.lr.ph.i.new:                   ; preds = %list_count_body827.lr.ph.i
  %unroll_iter23 = and i32 %list_len823.i, -2
  br label %list_count_body827.i

list_count_body827.i:                             ; preds = %list_count_body827.i, %list_count_body827.lr.ph.i.new
  %list_count_next85046014605.i = phi i32 [ 0, %list_count_body827.lr.ph.i.new ], [ %list_count_next850.i.1, %list_count_body827.i ]
  %list_count_next84846024604.i = phi double [ 0.000000e+00, %list_count_body827.lr.ph.i.new ], [ %list_count_next848.i.1, %list_count_body827.i ]
  %niter24 = phi i32 [ 0, %list_count_body827.lr.ph.i.new ], [ %niter24.next.1, %list_count_body827.i ]
  %24 = sext i32 %list_count_next85046014605.i to i64
  %list_value_ptr836.i = getelementptr inbounds double, ptr %list_value_base835.i, i64 %24
  %list_tag_ptr840.i = getelementptr inbounds i32, ptr %list_tag_base839.i, i64 %24
  %list_value841.i = load double, ptr %list_value_ptr836.i, align 8
  %list_tag842.i = load i32, ptr %list_tag_ptr840.i, align 4
  %value_tag_eq843.i = icmp eq i32 %list_tag842.i, 0
  %value_eq844.i = fcmp oeq double %list_value841.i, 1.000000e+00
  %runtime_eq845.i = and i1 %value_eq844.i, %value_tag_eq843.i
  %list_count_addend847.i = uitofp i1 %runtime_eq845.i to double
  %list_count_next848.i = fadd double %list_count_next84846024604.i, %list_count_addend847.i
  %list_count_next850.i = or disjoint i32 %list_count_next85046014605.i, 1
  %25 = sext i32 %list_count_next850.i to i64
  %list_value_ptr836.i.1 = getelementptr inbounds double, ptr %list_value_base835.i, i64 %25
  %list_tag_ptr840.i.1 = getelementptr inbounds i32, ptr %list_tag_base839.i, i64 %25
  %list_value841.i.1 = load double, ptr %list_value_ptr836.i.1, align 8
  %list_tag842.i.1 = load i32, ptr %list_tag_ptr840.i.1, align 4
  %value_tag_eq843.i.1 = icmp eq i32 %list_tag842.i.1, 0
  %value_eq844.i.1 = fcmp oeq double %list_value841.i.1, 1.000000e+00
  %runtime_eq845.i.1 = and i1 %value_eq844.i.1, %value_tag_eq843.i.1
  %list_count_addend847.i.1 = uitofp i1 %runtime_eq845.i.1 to double
  %list_count_next848.i.1 = fadd double %list_count_next848.i, %list_count_addend847.i.1
  %list_count_next850.i.1 = add nuw i32 %list_count_next85046014605.i, 2
  %niter24.next.1 = add i32 %niter24, 2
  %niter24.ncmp.1.not = icmp eq i32 %niter24.next.1, %unroll_iter23
  br i1 %niter24.ncmp.1.not, label %list_count_after828.i.loopexit.unr-lcssa, label %list_count_body827.i

list_count_after828.i.loopexit.unr-lcssa:         ; preds = %list_count_body827.i, %list_count_body827.lr.ph.i
  %list_count_next848.i.lcssa.ph = phi double [ undef, %list_count_body827.lr.ph.i ], [ %list_count_next848.i.1, %list_count_body827.i ]
  %list_count_next85046014605.i.unr = phi i32 [ 0, %list_count_body827.lr.ph.i ], [ %list_count_next850.i.1, %list_count_body827.i ]
  %list_count_next84846024604.i.unr = phi double [ 0.000000e+00, %list_count_body827.lr.ph.i ], [ %list_count_next848.i.1, %list_count_body827.i ]
  %lcmp.mod21.not = icmp eq i32 %xtraiter20, 0
  br i1 %lcmp.mod21.not, label %list_count_after828.i, label %list_count_body827.i.epil

list_count_body827.i.epil:                        ; preds = %list_count_after828.i.loopexit.unr-lcssa
  %26 = sext i32 %list_count_next85046014605.i.unr to i64
  %list_value_ptr836.i.epil = getelementptr inbounds double, ptr %list_value_base835.i, i64 %26
  %list_tag_ptr840.i.epil = getelementptr inbounds i32, ptr %list_tag_base839.i, i64 %26
  %list_value841.i.epil = load double, ptr %list_value_ptr836.i.epil, align 8
  %list_tag842.i.epil = load i32, ptr %list_tag_ptr840.i.epil, align 4
  %value_tag_eq843.i.epil = icmp eq i32 %list_tag842.i.epil, 0
  %value_eq844.i.epil = fcmp oeq double %list_value841.i.epil, 1.000000e+00
  %runtime_eq845.i.epil = and i1 %value_eq844.i.epil, %value_tag_eq843.i.epil
  %list_count_addend847.i.epil = uitofp i1 %runtime_eq845.i.epil to double
  %list_count_next848.i.epil = fadd double %list_count_next84846024604.i.unr, %list_count_addend847.i.epil
  br label %list_count_after828.i

list_count_after828.i:                            ; preds = %list_count_body827.i.epil, %list_count_after828.i.loopexit.unr-lcssa, %list_count_after612.i
  %list_count_next8484602.lcssa.i = phi double [ 0.000000e+00, %list_count_after612.i ], [ %list_count_next848.i.lcssa.ph, %list_count_after828.i.loopexit.unr-lcssa ], [ %list_count_next848.i.epil, %list_count_body827.i.epil ]
  %seq_contains852.i = fcmp ueq double %list_count_next8484602.lcssa.i, 0.000000e+00
  %str.312.sink = select i1 %seq_contains852.i, ptr @str.331, ptr @str.330
  %puts4555.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.312.sink)
  %list_id1015.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1016.i = add i32 %list_id1015.i, 1
  store i32 %next_list_id1016.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1017.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1018.not.i = icmp ult i32 %list_id1015.i, %list_table_capacity1017.i
  br i1 %list_table_needs_growth1018.not.i, label %list_table_grow_after1020.i, label %list_table_grow1019.i

list_table_grow1019.i:                            ; preds = %list_count_after828.i
  %list_table_is_empty1021.i = icmp eq i32 %list_table_capacity1017.i, 0
  %list_table_doubled1022.i = shl i32 %list_table_capacity1017.i, 1
  %list_table_new_capacity1023.i = select i1 %list_table_is_empty1021.i, i32 256, i32 %list_table_doubled1022.i
  %list_table_ptr_bytes1024.i = shl i32 %list_table_new_capacity1023.i, 3
  %list_table_i32_bytes1025.i = shl i32 %list_table_new_capacity1023.i, 2
  %list_table_old1026.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1027.i = tail call ptr @realloc(ptr %list_table_old1026.i, i32 %list_table_ptr_bytes1024.i)
  store ptr %list_table_new1027.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1028.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1029.i = tail call ptr @realloc(ptr %list_table_old1028.i, i32 %list_table_ptr_bytes1024.i)
  store ptr %list_table_new1029.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1030.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1031.i = tail call ptr @realloc(ptr %list_table_old1030.i, i32 %list_table_i32_bytes1025.i)
  store ptr %list_table_new1031.i, ptr @pyib_list_lengths, align 8
  %list_table_old1032.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1033.i = tail call ptr @realloc(ptr %list_table_old1032.i, i32 %list_table_i32_bytes1025.i)
  store ptr %list_table_new1033.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1023.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1020.i

list_table_grow_after1020.i:                      ; preds = %list_table_grow1019.i, %list_count_after828.i
  %list_length_ptr_base1034.i = load ptr, ptr @pyib_list_lengths, align 8
  %27 = sext i32 %list_id1015.i to i64
  %list_length_ptr1035.i = getelementptr inbounds i32, ptr %list_length_ptr_base1034.i, i64 %27
  store i32 0, ptr %list_length_ptr1035.i, align 4
  %list_capacity_ptr_base1036.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1037.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1036.i, i64 %27
  store i32 8, ptr %list_capacity_ptr1037.i, align 4
  %list_values_alloc1038.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1039.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1040.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1041.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1040.i, i64 %27
  %list_tag_base_slot_base1042.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1043.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1042.i, i64 %27
  store ptr %list_values_alloc1038.i, ptr %list_value_base_slot1041.i, align 8
  store ptr %list_tags_alloc1039.i, ptr %list_tag_base_slot1043.i, align 8
  %list_length_ptr_base1046.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1047.i = getelementptr inbounds i32, ptr %list_length_ptr_base1046.i, i64 %27
  %list_len1048.i = load i32, ptr %list_length_ptr1047.i, align 4
  %list_capacity_ptr_base1050.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1051.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1050.i, i64 %27
  %list_capacity1052.i = load i32, ptr %list_capacity_ptr1051.i, align 4
  %list_needs_growth1053.not.i = icmp ult i32 %list_len1048.i, %list_capacity1052.i
  br i1 %list_needs_growth1053.not.i, label %list_grow_after1055.i, label %list_grow1054.i

list_grow1054.i:                                  ; preds = %list_table_grow_after1020.i
  %list_capacity_doubled1056.i = shl i32 %list_capacity1052.i, 1
  %list_required_capacity1057.i = add i32 %list_len1048.i, 1
  %list_new_capacity1059.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1056.i, i32 %list_required_capacity1057.i)
  %list_value_bytes1060.i = shl i32 %list_new_capacity1059.i, 3
  %list_tag_bytes1061.i = shl i32 %list_new_capacity1059.i, 2
  %old_list_values1066.i = load ptr, ptr %list_value_base_slot1041.i, align 8
  %new_list_values1068.i = tail call ptr @realloc(ptr %old_list_values1066.i, i32 %list_value_bytes1060.i)
  %new_list_tags1069.i = tail call ptr @realloc(ptr %list_tags_alloc1039.i, i32 %list_tag_bytes1061.i)
  store ptr %new_list_values1068.i, ptr %list_value_base_slot1041.i, align 8
  store ptr %new_list_tags1069.i, ptr %list_tag_base_slot1043.i, align 8
  store i32 %list_new_capacity1059.i, ptr %list_capacity_ptr1051.i, align 4
  br label %list_grow_after1055.i

list_grow_after1055.i:                            ; preds = %list_grow1054.i, %list_table_grow_after1020.i
  %list_value_base_slot_base1071.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1072.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1071.i, i64 %27
  %list_value_base1073.i = load ptr, ptr %list_value_base_slot1072.i, align 8
  %28 = sext i32 %list_len1048.i to i64
  %list_value_ptr1074.i = getelementptr inbounds double, ptr %list_value_base1073.i, i64 %28
  %list_tag_base_slot_base1075.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1076.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1075.i, i64 %27
  %list_tag_base1077.i = load ptr, ptr %list_tag_base_slot1076.i, align 8
  %list_tag_ptr1078.i = getelementptr inbounds i32, ptr %list_tag_base1077.i, i64 %28
  store double 1.000000e+01, ptr %list_value_ptr1074.i, align 8
  store i32 0, ptr %list_tag_ptr1078.i, align 4
  %list_len_inc1079.i = add i32 %list_len1048.i, 1
  store i32 %list_len_inc1079.i, ptr %list_length_ptr1047.i, align 4
  %list_length_ptr_base1081.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1082.i = getelementptr inbounds i32, ptr %list_length_ptr_base1081.i, i64 %27
  %list_len1083.i = load i32, ptr %list_length_ptr1082.i, align 4
  %list_capacity_ptr_base1085.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1086.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1085.i, i64 %27
  %list_capacity1087.i = load i32, ptr %list_capacity_ptr1086.i, align 4
  %list_needs_growth1088.not.i = icmp ult i32 %list_len1083.i, %list_capacity1087.i
  br i1 %list_needs_growth1088.not.i, label %list_grow_after1090.i, label %list_grow1089.i

list_grow1089.i:                                  ; preds = %list_grow_after1055.i
  %list_capacity_doubled1091.i = shl i32 %list_capacity1087.i, 1
  %list_required_capacity1092.i = add i32 %list_len1083.i, 1
  %list_new_capacity1094.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1091.i, i32 %list_required_capacity1092.i)
  %list_value_bytes1095.i = shl i32 %list_new_capacity1094.i, 3
  %list_tag_bytes1096.i = shl i32 %list_new_capacity1094.i, 2
  %old_list_values1101.i = load ptr, ptr %list_value_base_slot1072.i, align 8
  %old_list_tags1102.i = load ptr, ptr %list_tag_base_slot1076.i, align 8
  %new_list_values1103.i = tail call ptr @realloc(ptr %old_list_values1101.i, i32 %list_value_bytes1095.i)
  %new_list_tags1104.i = tail call ptr @realloc(ptr %old_list_tags1102.i, i32 %list_tag_bytes1096.i)
  store ptr %new_list_values1103.i, ptr %list_value_base_slot1072.i, align 8
  store ptr %new_list_tags1104.i, ptr %list_tag_base_slot1076.i, align 8
  store i32 %list_new_capacity1094.i, ptr %list_capacity_ptr1086.i, align 4
  br label %list_grow_after1090.i

list_grow_after1090.i:                            ; preds = %list_grow1089.i, %list_grow_after1055.i
  %list_value_base_slot_base1106.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1107.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1106.i, i64 %27
  %list_value_base1108.i = load ptr, ptr %list_value_base_slot1107.i, align 8
  %29 = sext i32 %list_len1083.i to i64
  %list_value_ptr1109.i = getelementptr inbounds double, ptr %list_value_base1108.i, i64 %29
  %list_tag_base_slot_base1110.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1111.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1110.i, i64 %27
  %list_tag_base1112.i = load ptr, ptr %list_tag_base_slot1111.i, align 8
  %list_tag_ptr1113.i = getelementptr inbounds i32, ptr %list_tag_base1112.i, i64 %29
  store double 2.000000e+01, ptr %list_value_ptr1109.i, align 8
  store i32 0, ptr %list_tag_ptr1113.i, align 4
  %list_len_inc1114.i = add i32 %list_len1083.i, 1
  store i32 %list_len_inc1114.i, ptr %list_length_ptr1082.i, align 4
  %list_length_ptr_base1116.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1117.i = getelementptr inbounds i32, ptr %list_length_ptr_base1116.i, i64 %27
  %list_len1118.i = load i32, ptr %list_length_ptr1117.i, align 4
  %list_capacity_ptr_base1120.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1121.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1120.i, i64 %27
  %list_capacity1122.i = load i32, ptr %list_capacity_ptr1121.i, align 4
  %list_needs_growth1123.not.i = icmp ult i32 %list_len1118.i, %list_capacity1122.i
  br i1 %list_needs_growth1123.not.i, label %list_grow_after1125.i, label %list_grow1124.i

list_grow1124.i:                                  ; preds = %list_grow_after1090.i
  %list_capacity_doubled1126.i = shl i32 %list_capacity1122.i, 1
  %list_required_capacity1127.i = add i32 %list_len1118.i, 1
  %list_new_capacity1129.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1126.i, i32 %list_required_capacity1127.i)
  %list_value_bytes1130.i = shl i32 %list_new_capacity1129.i, 3
  %list_tag_bytes1131.i = shl i32 %list_new_capacity1129.i, 2
  %old_list_values1136.i = load ptr, ptr %list_value_base_slot1107.i, align 8
  %old_list_tags1137.i = load ptr, ptr %list_tag_base_slot1111.i, align 8
  %new_list_values1138.i = tail call ptr @realloc(ptr %old_list_values1136.i, i32 %list_value_bytes1130.i)
  %new_list_tags1139.i = tail call ptr @realloc(ptr %old_list_tags1137.i, i32 %list_tag_bytes1131.i)
  store ptr %new_list_values1138.i, ptr %list_value_base_slot1107.i, align 8
  store ptr %new_list_tags1139.i, ptr %list_tag_base_slot1111.i, align 8
  store i32 %list_new_capacity1129.i, ptr %list_capacity_ptr1121.i, align 4
  br label %list_grow_after1125.i

list_grow_after1125.i:                            ; preds = %list_grow1124.i, %list_grow_after1090.i
  %list_value_base_slot_base1141.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1142.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1141.i, i64 %27
  %list_value_base1143.i = load ptr, ptr %list_value_base_slot1142.i, align 8
  %30 = sext i32 %list_len1118.i to i64
  %list_value_ptr1144.i = getelementptr inbounds double, ptr %list_value_base1143.i, i64 %30
  %list_tag_base_slot_base1145.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1146.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1145.i, i64 %27
  %list_tag_base1147.i = load ptr, ptr %list_tag_base_slot1146.i, align 8
  %list_tag_ptr1148.i = getelementptr inbounds i32, ptr %list_tag_base1147.i, i64 %30
  store double 3.000000e+01, ptr %list_value_ptr1144.i, align 8
  store i32 0, ptr %list_tag_ptr1148.i, align 4
  %list_len_inc1149.i = add i32 %list_len1118.i, 1
  store i32 %list_len_inc1149.i, ptr %list_length_ptr1117.i, align 4
  %list_length_ptr_base1183.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1184.i = getelementptr inbounds i32, ptr %list_length_ptr_base1183.i, i64 %27
  %list_len1185.i = load i32, ptr %list_length_ptr1184.i, align 4
  %list_count_keep_going11924610.not.i = icmp eq i32 %list_len1185.i, 0
  br i1 %list_count_keep_going11924610.not.i, label %list_count_after1190.i, label %list_count_body1189.lr.ph.i

list_count_body1189.lr.ph.i:                      ; preds = %list_grow_after1125.i
  %list_value_base1197.i = load ptr, ptr %list_value_base_slot1142.i, align 8
  %list_tag_base1201.i = load ptr, ptr %list_tag_base_slot1146.i, align 8
  %xtraiter25 = and i32 %list_len1185.i, 1
  %31 = icmp eq i32 %list_len1185.i, 1
  br i1 %31, label %list_count_after1190.i.loopexit.unr-lcssa, label %list_count_body1189.lr.ph.i.new

list_count_body1189.lr.ph.i.new:                  ; preds = %list_count_body1189.lr.ph.i
  %unroll_iter28 = and i32 %list_len1185.i, -2
  br label %list_count_body1189.i

list_count_body1189.i:                            ; preds = %list_count_body1189.i, %list_count_body1189.lr.ph.i.new
  %list_count_next121246084612.i = phi i32 [ 0, %list_count_body1189.lr.ph.i.new ], [ %list_count_next1212.i.1, %list_count_body1189.i ]
  %list_count_next121046094611.i = phi double [ 0.000000e+00, %list_count_body1189.lr.ph.i.new ], [ %list_count_next1210.i.1, %list_count_body1189.i ]
  %niter29 = phi i32 [ 0, %list_count_body1189.lr.ph.i.new ], [ %niter29.next.1, %list_count_body1189.i ]
  %32 = sext i32 %list_count_next121246084612.i to i64
  %list_value_ptr1198.i = getelementptr inbounds double, ptr %list_value_base1197.i, i64 %32
  %list_tag_ptr1202.i = getelementptr inbounds i32, ptr %list_tag_base1201.i, i64 %32
  %list_value1203.i = load double, ptr %list_value_ptr1198.i, align 8
  %list_tag1204.i = load i32, ptr %list_tag_ptr1202.i, align 4
  %value_tag_eq1205.i = icmp eq i32 %list_tag1204.i, 0
  %value_eq1206.i = fcmp oeq double %list_value1203.i, 2.000000e+01
  %runtime_eq1207.i = and i1 %value_eq1206.i, %value_tag_eq1205.i
  %list_count_addend1209.i = uitofp i1 %runtime_eq1207.i to double
  %list_count_next1210.i = fadd double %list_count_next121046094611.i, %list_count_addend1209.i
  %list_count_next1212.i = or disjoint i32 %list_count_next121246084612.i, 1
  %33 = sext i32 %list_count_next1212.i to i64
  %list_value_ptr1198.i.1 = getelementptr inbounds double, ptr %list_value_base1197.i, i64 %33
  %list_tag_ptr1202.i.1 = getelementptr inbounds i32, ptr %list_tag_base1201.i, i64 %33
  %list_value1203.i.1 = load double, ptr %list_value_ptr1198.i.1, align 8
  %list_tag1204.i.1 = load i32, ptr %list_tag_ptr1202.i.1, align 4
  %value_tag_eq1205.i.1 = icmp eq i32 %list_tag1204.i.1, 0
  %value_eq1206.i.1 = fcmp oeq double %list_value1203.i.1, 2.000000e+01
  %runtime_eq1207.i.1 = and i1 %value_eq1206.i.1, %value_tag_eq1205.i.1
  %list_count_addend1209.i.1 = uitofp i1 %runtime_eq1207.i.1 to double
  %list_count_next1210.i.1 = fadd double %list_count_next1210.i, %list_count_addend1209.i.1
  %list_count_next1212.i.1 = add nuw i32 %list_count_next121246084612.i, 2
  %niter29.next.1 = add i32 %niter29, 2
  %niter29.ncmp.1.not = icmp eq i32 %niter29.next.1, %unroll_iter28
  br i1 %niter29.ncmp.1.not, label %list_count_after1190.i.loopexit.unr-lcssa, label %list_count_body1189.i

list_count_after1190.i.loopexit.unr-lcssa:        ; preds = %list_count_body1189.i, %list_count_body1189.lr.ph.i
  %list_count_next1210.i.lcssa.ph = phi double [ undef, %list_count_body1189.lr.ph.i ], [ %list_count_next1210.i.1, %list_count_body1189.i ]
  %list_count_next121246084612.i.unr = phi i32 [ 0, %list_count_body1189.lr.ph.i ], [ %list_count_next1212.i.1, %list_count_body1189.i ]
  %list_count_next121046094611.i.unr = phi double [ 0.000000e+00, %list_count_body1189.lr.ph.i ], [ %list_count_next1210.i.1, %list_count_body1189.i ]
  %lcmp.mod26.not = icmp eq i32 %xtraiter25, 0
  br i1 %lcmp.mod26.not, label %list_count_after1190.i, label %list_count_body1189.i.epil

list_count_body1189.i.epil:                       ; preds = %list_count_after1190.i.loopexit.unr-lcssa
  %34 = sext i32 %list_count_next121246084612.i.unr to i64
  %list_value_ptr1198.i.epil = getelementptr inbounds double, ptr %list_value_base1197.i, i64 %34
  %list_tag_ptr1202.i.epil = getelementptr inbounds i32, ptr %list_tag_base1201.i, i64 %34
  %list_value1203.i.epil = load double, ptr %list_value_ptr1198.i.epil, align 8
  %list_tag1204.i.epil = load i32, ptr %list_tag_ptr1202.i.epil, align 4
  %value_tag_eq1205.i.epil = icmp eq i32 %list_tag1204.i.epil, 0
  %value_eq1206.i.epil = fcmp oeq double %list_value1203.i.epil, 2.000000e+01
  %runtime_eq1207.i.epil = and i1 %value_eq1206.i.epil, %value_tag_eq1205.i.epil
  %list_count_addend1209.i.epil = uitofp i1 %runtime_eq1207.i.epil to double
  %list_count_next1210.i.epil = fadd double %list_count_next121046094611.i.unr, %list_count_addend1209.i.epil
  br label %list_count_after1190.i

list_count_after1190.i:                           ; preds = %list_count_body1189.i.epil, %list_count_after1190.i.loopexit.unr-lcssa, %list_grow_after1125.i
  %list_count_next12104609.lcssa.i = phi double [ 0.000000e+00, %list_grow_after1125.i ], [ %list_count_next1210.i.lcssa.ph, %list_count_after1190.i.loopexit.unr-lcssa ], [ %list_count_next1210.i.epil, %list_count_body1189.i.epil ]
  %seq_contains1214.i = fcmp ueq double %list_count_next12104609.lcssa.i, 0.000000e+00
  %str.314.sink = select i1 %seq_contains1214.i, ptr @str.330, ptr @str.331
  %puts4557.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.314.sink)
  %list_length_ptr_base1399.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1400.i = getelementptr inbounds i32, ptr %list_length_ptr_base1399.i, i64 %27
  %list_len1401.i = load i32, ptr %list_length_ptr1400.i, align 4
  %list_count_keep_going14084617.not.i = icmp eq i32 %list_len1401.i, 0
  br i1 %list_count_keep_going14084617.not.i, label %list_count_after1406.i, label %list_count_body1405.lr.ph.i

list_count_body1405.lr.ph.i:                      ; preds = %list_count_after1190.i
  %list_value_base_slot_base1411.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1412.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1411.i, i64 %27
  %list_value_base1413.i = load ptr, ptr %list_value_base_slot1412.i, align 8
  %list_tag_base_slot_base1415.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1416.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1415.i, i64 %27
  %list_tag_base1417.i = load ptr, ptr %list_tag_base_slot1416.i, align 8
  %xtraiter30 = and i32 %list_len1401.i, 1
  %35 = icmp eq i32 %list_len1401.i, 1
  br i1 %35, label %list_count_after1406.i.loopexit.unr-lcssa, label %list_count_body1405.lr.ph.i.new

list_count_body1405.lr.ph.i.new:                  ; preds = %list_count_body1405.lr.ph.i
  %unroll_iter33 = and i32 %list_len1401.i, -2
  br label %list_count_body1405.i

list_count_body1405.i:                            ; preds = %list_count_body1405.i, %list_count_body1405.lr.ph.i.new
  %list_count_next142846154619.i = phi i32 [ 0, %list_count_body1405.lr.ph.i.new ], [ %list_count_next1428.i.1, %list_count_body1405.i ]
  %list_count_next142646164618.i = phi double [ 0.000000e+00, %list_count_body1405.lr.ph.i.new ], [ %list_count_next1426.i.1, %list_count_body1405.i ]
  %niter34 = phi i32 [ 0, %list_count_body1405.lr.ph.i.new ], [ %niter34.next.1, %list_count_body1405.i ]
  %36 = sext i32 %list_count_next142846154619.i to i64
  %list_value_ptr1414.i = getelementptr inbounds double, ptr %list_value_base1413.i, i64 %36
  %list_tag_ptr1418.i = getelementptr inbounds i32, ptr %list_tag_base1417.i, i64 %36
  %list_value1419.i = load double, ptr %list_value_ptr1414.i, align 8
  %list_tag1420.i = load i32, ptr %list_tag_ptr1418.i, align 4
  %value_tag_eq1421.i = icmp eq i32 %list_tag1420.i, 0
  %value_eq1422.i = fcmp oeq double %list_value1419.i, 2.500000e+01
  %runtime_eq1423.i = and i1 %value_eq1422.i, %value_tag_eq1421.i
  %list_count_addend1425.i = uitofp i1 %runtime_eq1423.i to double
  %list_count_next1426.i = fadd double %list_count_next142646164618.i, %list_count_addend1425.i
  %list_count_next1428.i = or disjoint i32 %list_count_next142846154619.i, 1
  %37 = sext i32 %list_count_next1428.i to i64
  %list_value_ptr1414.i.1 = getelementptr inbounds double, ptr %list_value_base1413.i, i64 %37
  %list_tag_ptr1418.i.1 = getelementptr inbounds i32, ptr %list_tag_base1417.i, i64 %37
  %list_value1419.i.1 = load double, ptr %list_value_ptr1414.i.1, align 8
  %list_tag1420.i.1 = load i32, ptr %list_tag_ptr1418.i.1, align 4
  %value_tag_eq1421.i.1 = icmp eq i32 %list_tag1420.i.1, 0
  %value_eq1422.i.1 = fcmp oeq double %list_value1419.i.1, 2.500000e+01
  %runtime_eq1423.i.1 = and i1 %value_eq1422.i.1, %value_tag_eq1421.i.1
  %list_count_addend1425.i.1 = uitofp i1 %runtime_eq1423.i.1 to double
  %list_count_next1426.i.1 = fadd double %list_count_next1426.i, %list_count_addend1425.i.1
  %list_count_next1428.i.1 = add nuw i32 %list_count_next142846154619.i, 2
  %niter34.next.1 = add i32 %niter34, 2
  %niter34.ncmp.1.not = icmp eq i32 %niter34.next.1, %unroll_iter33
  br i1 %niter34.ncmp.1.not, label %list_count_after1406.i.loopexit.unr-lcssa, label %list_count_body1405.i

list_count_after1406.i.loopexit.unr-lcssa:        ; preds = %list_count_body1405.i, %list_count_body1405.lr.ph.i
  %list_count_next1426.i.lcssa.ph = phi double [ undef, %list_count_body1405.lr.ph.i ], [ %list_count_next1426.i.1, %list_count_body1405.i ]
  %list_count_next142846154619.i.unr = phi i32 [ 0, %list_count_body1405.lr.ph.i ], [ %list_count_next1428.i.1, %list_count_body1405.i ]
  %list_count_next142646164618.i.unr = phi double [ 0.000000e+00, %list_count_body1405.lr.ph.i ], [ %list_count_next1426.i.1, %list_count_body1405.i ]
  %lcmp.mod31.not = icmp eq i32 %xtraiter30, 0
  br i1 %lcmp.mod31.not, label %list_count_after1406.i, label %list_count_body1405.i.epil

list_count_body1405.i.epil:                       ; preds = %list_count_after1406.i.loopexit.unr-lcssa
  %38 = sext i32 %list_count_next142846154619.i.unr to i64
  %list_value_ptr1414.i.epil = getelementptr inbounds double, ptr %list_value_base1413.i, i64 %38
  %list_tag_ptr1418.i.epil = getelementptr inbounds i32, ptr %list_tag_base1417.i, i64 %38
  %list_value1419.i.epil = load double, ptr %list_value_ptr1414.i.epil, align 8
  %list_tag1420.i.epil = load i32, ptr %list_tag_ptr1418.i.epil, align 4
  %value_tag_eq1421.i.epil = icmp eq i32 %list_tag1420.i.epil, 0
  %value_eq1422.i.epil = fcmp oeq double %list_value1419.i.epil, 2.500000e+01
  %runtime_eq1423.i.epil = and i1 %value_eq1422.i.epil, %value_tag_eq1421.i.epil
  %list_count_addend1425.i.epil = uitofp i1 %runtime_eq1423.i.epil to double
  %list_count_next1426.i.epil = fadd double %list_count_next142646164618.i.unr, %list_count_addend1425.i.epil
  br label %list_count_after1406.i

list_count_after1406.i:                           ; preds = %list_count_body1405.i.epil, %list_count_after1406.i.loopexit.unr-lcssa, %list_count_after1190.i
  %list_count_next14264616.lcssa.i = phi double [ 0.000000e+00, %list_count_after1190.i ], [ %list_count_next1426.i.lcssa.ph, %list_count_after1406.i.loopexit.unr-lcssa ], [ %list_count_next1426.i.epil, %list_count_body1405.i.epil ]
  %seq_contains1430.i = fcmp ueq double %list_count_next14264616.lcssa.i, 0.000000e+00
  %str.316.sink = select i1 %seq_contains1430.i, ptr @str.330, ptr @str.331
  %puts4559.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.316.sink)
  %list_length_ptr_base1615.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1616.i = getelementptr inbounds i32, ptr %list_length_ptr_base1615.i, i64 %27
  %list_len1617.i = load i32, ptr %list_length_ptr1616.i, align 4
  %list_count_keep_going16244624.not.i = icmp eq i32 %list_len1617.i, 0
  br i1 %list_count_keep_going16244624.not.i, label %list_count_after1622.i, label %list_count_body1621.lr.ph.i

list_count_body1621.lr.ph.i:                      ; preds = %list_count_after1406.i
  %list_value_base_slot_base1627.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1628.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1627.i, i64 %27
  %list_value_base1629.i = load ptr, ptr %list_value_base_slot1628.i, align 8
  %list_tag_base_slot_base1631.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1632.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1631.i, i64 %27
  %list_tag_base1633.i = load ptr, ptr %list_tag_base_slot1632.i, align 8
  %xtraiter35 = and i32 %list_len1617.i, 1
  %39 = icmp eq i32 %list_len1617.i, 1
  br i1 %39, label %list_count_after1622.i.loopexit.unr-lcssa, label %list_count_body1621.lr.ph.i.new

list_count_body1621.lr.ph.i.new:                  ; preds = %list_count_body1621.lr.ph.i
  %unroll_iter38 = and i32 %list_len1617.i, -2
  br label %list_count_body1621.i

list_count_body1621.i:                            ; preds = %list_count_body1621.i, %list_count_body1621.lr.ph.i.new
  %list_count_next164446224626.i = phi i32 [ 0, %list_count_body1621.lr.ph.i.new ], [ %list_count_next1644.i.1, %list_count_body1621.i ]
  %list_count_next164246234625.i = phi double [ 0.000000e+00, %list_count_body1621.lr.ph.i.new ], [ %list_count_next1642.i.1, %list_count_body1621.i ]
  %niter39 = phi i32 [ 0, %list_count_body1621.lr.ph.i.new ], [ %niter39.next.1, %list_count_body1621.i ]
  %40 = sext i32 %list_count_next164446224626.i to i64
  %list_value_ptr1630.i = getelementptr inbounds double, ptr %list_value_base1629.i, i64 %40
  %list_tag_ptr1634.i = getelementptr inbounds i32, ptr %list_tag_base1633.i, i64 %40
  %list_value1635.i = load double, ptr %list_value_ptr1630.i, align 8
  %list_tag1636.i = load i32, ptr %list_tag_ptr1634.i, align 4
  %value_tag_eq1637.i = icmp eq i32 %list_tag1636.i, 0
  %value_eq1638.i = fcmp oeq double %list_value1635.i, 2.500000e+01
  %runtime_eq1639.i = and i1 %value_eq1638.i, %value_tag_eq1637.i
  %list_count_addend1641.i = uitofp i1 %runtime_eq1639.i to double
  %list_count_next1642.i = fadd double %list_count_next164246234625.i, %list_count_addend1641.i
  %list_count_next1644.i = or disjoint i32 %list_count_next164446224626.i, 1
  %41 = sext i32 %list_count_next1644.i to i64
  %list_value_ptr1630.i.1 = getelementptr inbounds double, ptr %list_value_base1629.i, i64 %41
  %list_tag_ptr1634.i.1 = getelementptr inbounds i32, ptr %list_tag_base1633.i, i64 %41
  %list_value1635.i.1 = load double, ptr %list_value_ptr1630.i.1, align 8
  %list_tag1636.i.1 = load i32, ptr %list_tag_ptr1634.i.1, align 4
  %value_tag_eq1637.i.1 = icmp eq i32 %list_tag1636.i.1, 0
  %value_eq1638.i.1 = fcmp oeq double %list_value1635.i.1, 2.500000e+01
  %runtime_eq1639.i.1 = and i1 %value_eq1638.i.1, %value_tag_eq1637.i.1
  %list_count_addend1641.i.1 = uitofp i1 %runtime_eq1639.i.1 to double
  %list_count_next1642.i.1 = fadd double %list_count_next1642.i, %list_count_addend1641.i.1
  %list_count_next1644.i.1 = add nuw i32 %list_count_next164446224626.i, 2
  %niter39.next.1 = add i32 %niter39, 2
  %niter39.ncmp.1.not = icmp eq i32 %niter39.next.1, %unroll_iter38
  br i1 %niter39.ncmp.1.not, label %list_count_after1622.i.loopexit.unr-lcssa, label %list_count_body1621.i

list_count_after1622.i.loopexit.unr-lcssa:        ; preds = %list_count_body1621.i, %list_count_body1621.lr.ph.i
  %list_count_next1642.i.lcssa.ph = phi double [ undef, %list_count_body1621.lr.ph.i ], [ %list_count_next1642.i.1, %list_count_body1621.i ]
  %list_count_next164446224626.i.unr = phi i32 [ 0, %list_count_body1621.lr.ph.i ], [ %list_count_next1644.i.1, %list_count_body1621.i ]
  %list_count_next164246234625.i.unr = phi double [ 0.000000e+00, %list_count_body1621.lr.ph.i ], [ %list_count_next1642.i.1, %list_count_body1621.i ]
  %lcmp.mod36.not = icmp eq i32 %xtraiter35, 0
  br i1 %lcmp.mod36.not, label %list_count_after1622.i, label %list_count_body1621.i.epil

list_count_body1621.i.epil:                       ; preds = %list_count_after1622.i.loopexit.unr-lcssa
  %42 = sext i32 %list_count_next164446224626.i.unr to i64
  %list_value_ptr1630.i.epil = getelementptr inbounds double, ptr %list_value_base1629.i, i64 %42
  %list_tag_ptr1634.i.epil = getelementptr inbounds i32, ptr %list_tag_base1633.i, i64 %42
  %list_value1635.i.epil = load double, ptr %list_value_ptr1630.i.epil, align 8
  %list_tag1636.i.epil = load i32, ptr %list_tag_ptr1634.i.epil, align 4
  %value_tag_eq1637.i.epil = icmp eq i32 %list_tag1636.i.epil, 0
  %value_eq1638.i.epil = fcmp oeq double %list_value1635.i.epil, 2.500000e+01
  %runtime_eq1639.i.epil = and i1 %value_eq1638.i.epil, %value_tag_eq1637.i.epil
  %list_count_addend1641.i.epil = uitofp i1 %runtime_eq1639.i.epil to double
  %list_count_next1642.i.epil = fadd double %list_count_next164246234625.i.unr, %list_count_addend1641.i.epil
  br label %list_count_after1622.i

list_count_after1622.i:                           ; preds = %list_count_body1621.i.epil, %list_count_after1622.i.loopexit.unr-lcssa, %list_count_after1406.i
  %list_count_next16424623.lcssa.i = phi double [ 0.000000e+00, %list_count_after1406.i ], [ %list_count_next1642.i.lcssa.ph, %list_count_after1622.i.loopexit.unr-lcssa ], [ %list_count_next1642.i.epil, %list_count_body1621.i.epil ]
  %seq_contains1646.i = fcmp ueq double %list_count_next16424623.lcssa.i, 0.000000e+00
  %str.318.sink = select i1 %seq_contains1646.i, ptr @str.331, ptr @str.330
  %puts4561.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.318.sink)
  %list_id1821.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1822.i = add i32 %list_id1821.i, 1
  store i32 %next_list_id1822.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1823.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1824.not.i = icmp ult i32 %list_id1821.i, %list_table_capacity1823.i
  br i1 %list_table_needs_growth1824.not.i, label %list_table_grow_after1826.i, label %list_table_grow1825.i

list_table_grow1825.i:                            ; preds = %list_count_after1622.i
  %list_table_is_empty1827.i = icmp eq i32 %list_table_capacity1823.i, 0
  %list_table_doubled1828.i = shl i32 %list_table_capacity1823.i, 1
  %list_table_new_capacity1829.i = select i1 %list_table_is_empty1827.i, i32 256, i32 %list_table_doubled1828.i
  %list_table_ptr_bytes1830.i = shl i32 %list_table_new_capacity1829.i, 3
  %list_table_i32_bytes1831.i = shl i32 %list_table_new_capacity1829.i, 2
  %list_table_old1832.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1833.i = tail call ptr @realloc(ptr %list_table_old1832.i, i32 %list_table_ptr_bytes1830.i)
  store ptr %list_table_new1833.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1834.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1835.i = tail call ptr @realloc(ptr %list_table_old1834.i, i32 %list_table_ptr_bytes1830.i)
  store ptr %list_table_new1835.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1836.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1837.i = tail call ptr @realloc(ptr %list_table_old1836.i, i32 %list_table_i32_bytes1831.i)
  store ptr %list_table_new1837.i, ptr @pyib_list_lengths, align 8
  %list_table_old1838.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1839.i = tail call ptr @realloc(ptr %list_table_old1838.i, i32 %list_table_i32_bytes1831.i)
  store ptr %list_table_new1839.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1829.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1826.i

list_table_grow_after1826.i:                      ; preds = %list_table_grow1825.i, %list_count_after1622.i
  %list_length_ptr_base1840.i = load ptr, ptr @pyib_list_lengths, align 8
  %43 = sext i32 %list_id1821.i to i64
  %list_length_ptr1841.i = getelementptr inbounds i32, ptr %list_length_ptr_base1840.i, i64 %43
  store i32 0, ptr %list_length_ptr1841.i, align 4
  %list_capacity_ptr_base1842.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1843.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1842.i, i64 %43
  store i32 8, ptr %list_capacity_ptr1843.i, align 4
  %list_values_alloc1844.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1845.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1846.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1847.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1846.i, i64 %43
  %list_tag_base_slot_base1848.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1849.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1848.i, i64 %43
  store ptr %list_values_alloc1844.i, ptr %list_value_base_slot1847.i, align 8
  store ptr %list_tags_alloc1845.i, ptr %list_tag_base_slot1849.i, align 8
  %list_length_ptr_base1852.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1853.i = getelementptr inbounds i32, ptr %list_length_ptr_base1852.i, i64 %43
  %list_len1854.i = load i32, ptr %list_length_ptr1853.i, align 4
  %list_capacity_ptr_base1856.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1857.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1856.i, i64 %43
  %list_capacity1858.i = load i32, ptr %list_capacity_ptr1857.i, align 4
  %list_needs_growth1859.not.i = icmp ult i32 %list_len1854.i, %list_capacity1858.i
  br i1 %list_needs_growth1859.not.i, label %list_grow_after1861.i, label %list_grow1860.i

list_grow1860.i:                                  ; preds = %list_table_grow_after1826.i
  %list_capacity_doubled1862.i = shl i32 %list_capacity1858.i, 1
  %list_required_capacity1863.i = add i32 %list_len1854.i, 1
  %list_new_capacity1865.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1862.i, i32 %list_required_capacity1863.i)
  %list_value_bytes1866.i = shl i32 %list_new_capacity1865.i, 3
  %list_tag_bytes1867.i = shl i32 %list_new_capacity1865.i, 2
  %old_list_values1872.i = load ptr, ptr %list_value_base_slot1847.i, align 8
  %new_list_values1874.i = tail call ptr @realloc(ptr %old_list_values1872.i, i32 %list_value_bytes1866.i)
  %new_list_tags1875.i = tail call ptr @realloc(ptr %list_tags_alloc1845.i, i32 %list_tag_bytes1867.i)
  store ptr %new_list_values1874.i, ptr %list_value_base_slot1847.i, align 8
  store ptr %new_list_tags1875.i, ptr %list_tag_base_slot1849.i, align 8
  store i32 %list_new_capacity1865.i, ptr %list_capacity_ptr1857.i, align 4
  br label %list_grow_after1861.i

list_grow_after1861.i:                            ; preds = %list_grow1860.i, %list_table_grow_after1826.i
  %list_value_base_slot_base1877.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1878.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1877.i, i64 %43
  %list_value_base1879.i = load ptr, ptr %list_value_base_slot1878.i, align 8
  %44 = sext i32 %list_len1854.i to i64
  %list_value_ptr1880.i = getelementptr inbounds double, ptr %list_value_base1879.i, i64 %44
  %list_tag_base_slot_base1881.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1882.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1881.i, i64 %43
  %list_tag_base1883.i = load ptr, ptr %list_tag_base_slot1882.i, align 8
  %list_tag_ptr1884.i = getelementptr inbounds i32, ptr %list_tag_base1883.i, i64 %44
  store double 1.000000e+00, ptr %list_value_ptr1880.i, align 8
  store i32 0, ptr %list_tag_ptr1884.i, align 4
  %list_len_inc1885.i = add i32 %list_len1854.i, 1
  store i32 %list_len_inc1885.i, ptr %list_length_ptr1853.i, align 4
  %list_length_ptr_base1887.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1888.i = getelementptr inbounds i32, ptr %list_length_ptr_base1887.i, i64 %43
  %list_len1889.i = load i32, ptr %list_length_ptr1888.i, align 4
  %list_capacity_ptr_base1891.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1892.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1891.i, i64 %43
  %list_capacity1893.i = load i32, ptr %list_capacity_ptr1892.i, align 4
  %list_needs_growth1894.not.i = icmp ult i32 %list_len1889.i, %list_capacity1893.i
  br i1 %list_needs_growth1894.not.i, label %list_grow_after1896.i, label %list_grow1895.i

list_grow1895.i:                                  ; preds = %list_grow_after1861.i
  %list_capacity_doubled1897.i = shl i32 %list_capacity1893.i, 1
  %list_required_capacity1898.i = add i32 %list_len1889.i, 1
  %list_new_capacity1900.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1897.i, i32 %list_required_capacity1898.i)
  %list_value_bytes1901.i = shl i32 %list_new_capacity1900.i, 3
  %list_tag_bytes1902.i = shl i32 %list_new_capacity1900.i, 2
  %old_list_values1907.i = load ptr, ptr %list_value_base_slot1878.i, align 8
  %old_list_tags1908.i = load ptr, ptr %list_tag_base_slot1882.i, align 8
  %new_list_values1909.i = tail call ptr @realloc(ptr %old_list_values1907.i, i32 %list_value_bytes1901.i)
  %new_list_tags1910.i = tail call ptr @realloc(ptr %old_list_tags1908.i, i32 %list_tag_bytes1902.i)
  store ptr %new_list_values1909.i, ptr %list_value_base_slot1878.i, align 8
  store ptr %new_list_tags1910.i, ptr %list_tag_base_slot1882.i, align 8
  store i32 %list_new_capacity1900.i, ptr %list_capacity_ptr1892.i, align 4
  br label %list_grow_after1896.i

list_grow_after1896.i:                            ; preds = %list_grow1895.i, %list_grow_after1861.i
  %list_value_base_slot_base1912.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1913.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1912.i, i64 %43
  %list_value_base1914.i = load ptr, ptr %list_value_base_slot1913.i, align 8
  %45 = sext i32 %list_len1889.i to i64
  %list_value_ptr1915.i = getelementptr inbounds double, ptr %list_value_base1914.i, i64 %45
  %list_tag_base_slot_base1916.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1917.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1916.i, i64 %43
  %list_tag_base1918.i = load ptr, ptr %list_tag_base_slot1917.i, align 8
  %list_tag_ptr1919.i = getelementptr inbounds i32, ptr %list_tag_base1918.i, i64 %45
  store double 2.000000e+00, ptr %list_value_ptr1915.i, align 8
  store i32 0, ptr %list_tag_ptr1919.i, align 4
  %list_len_inc1920.i = add i32 %list_len1889.i, 1
  store i32 %list_len_inc1920.i, ptr %list_length_ptr1888.i, align 4
  %list_length_ptr_base1922.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1923.i = getelementptr inbounds i32, ptr %list_length_ptr_base1922.i, i64 %43
  %list_len1924.i = load i32, ptr %list_length_ptr1923.i, align 4
  %list_capacity_ptr_base1926.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1927.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1926.i, i64 %43
  %list_capacity1928.i = load i32, ptr %list_capacity_ptr1927.i, align 4
  %list_needs_growth1929.not.i = icmp ult i32 %list_len1924.i, %list_capacity1928.i
  br i1 %list_needs_growth1929.not.i, label %list_grow_after1931.i, label %list_grow1930.i

list_grow1930.i:                                  ; preds = %list_grow_after1896.i
  %list_capacity_doubled1932.i = shl i32 %list_capacity1928.i, 1
  %list_required_capacity1933.i = add i32 %list_len1924.i, 1
  %list_new_capacity1935.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1932.i, i32 %list_required_capacity1933.i)
  %list_value_bytes1936.i = shl i32 %list_new_capacity1935.i, 3
  %list_tag_bytes1937.i = shl i32 %list_new_capacity1935.i, 2
  %old_list_values1942.i = load ptr, ptr %list_value_base_slot1913.i, align 8
  %old_list_tags1943.i = load ptr, ptr %list_tag_base_slot1917.i, align 8
  %new_list_values1944.i = tail call ptr @realloc(ptr %old_list_values1942.i, i32 %list_value_bytes1936.i)
  %new_list_tags1945.i = tail call ptr @realloc(ptr %old_list_tags1943.i, i32 %list_tag_bytes1937.i)
  store ptr %new_list_values1944.i, ptr %list_value_base_slot1913.i, align 8
  store ptr %new_list_tags1945.i, ptr %list_tag_base_slot1917.i, align 8
  store i32 %list_new_capacity1935.i, ptr %list_capacity_ptr1927.i, align 4
  br label %list_grow_after1931.i

list_grow_after1931.i:                            ; preds = %list_grow1930.i, %list_grow_after1896.i
  %list_value_base_slot_base1947.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1948.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1947.i, i64 %43
  %list_value_base1949.i = load ptr, ptr %list_value_base_slot1948.i, align 8
  %46 = sext i32 %list_len1924.i to i64
  %list_value_ptr1950.i = getelementptr inbounds double, ptr %list_value_base1949.i, i64 %46
  %list_tag_base_slot_base1951.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1952.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1951.i, i64 %43
  %list_tag_base1953.i = load ptr, ptr %list_tag_base_slot1952.i, align 8
  %list_tag_ptr1954.i = getelementptr inbounds i32, ptr %list_tag_base1953.i, i64 %46
  store double 3.000000e+00, ptr %list_value_ptr1950.i, align 8
  store i32 0, ptr %list_tag_ptr1954.i, align 4
  %list_len_inc1955.i = add i32 %list_len1924.i, 1
  store i32 %list_len_inc1955.i, ptr %list_length_ptr1923.i, align 4
  %dict_id.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id.i = add i32 %dict_id.i, 1
  store i32 %next_dict_id.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not.i = icmp ult i32 %dict_id.i, %dict_table_capacity.i
  br i1 %dict_table_needs_growth.not.i, label %dict_table_grow_after.i, label %dict_table_grow.i

dict_table_grow.i:                                ; preds = %list_grow_after1931.i
  %dict_table_is_empty.i = icmp eq i32 %dict_table_capacity.i, 0
  %dict_table_doubled.i = shl i32 %dict_table_capacity.i, 1
  %dict_table_new_capacity.i = select i1 %dict_table_is_empty.i, i32 256, i32 %dict_table_doubled.i
  %dict_table_ptr_bytes.i = shl i32 %dict_table_new_capacity.i, 3
  %dict_table_i32_bytes.i = shl i32 %dict_table_new_capacity.i, 2
  %dict_table_old.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new.i = tail call ptr @realloc(ptr %dict_table_old.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new.i, ptr @pyib_dict_key_values, align 8
  %dict_table_old1984.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new1985.i = tail call ptr @realloc(ptr %dict_table_old1984.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new1985.i, ptr @pyib_dict_key_tags, align 8
  %dict_table_old1986.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new1987.i = tail call ptr @realloc(ptr %dict_table_old1986.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new1987.i, ptr @pyib_dict_values, align 8
  %dict_table_old1988.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new1989.i = tail call ptr @realloc(ptr %dict_table_old1988.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new1989.i, ptr @pyib_dict_value_tags, align 8
  %dict_table_old1990.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new1991.i = tail call ptr @realloc(ptr %dict_table_old1990.i, i32 %dict_table_i32_bytes.i)
  store ptr %dict_table_new1991.i, ptr @pyib_dict_lengths, align 8
  %dict_table_old1992.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new1993.i = tail call ptr @realloc(ptr %dict_table_old1992.i, i32 %dict_table_i32_bytes.i)
  store ptr %dict_table_new1993.i, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity.i, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after.i

dict_table_grow_after.i:                          ; preds = %dict_table_grow.i, %list_grow_after1931.i
  %dict_length_ptr_base1994.i = load ptr, ptr @pyib_dict_lengths, align 8
  %47 = sext i32 %dict_id.i to i64
  %dict_length_ptr1995.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1994.i, i64 %47
  store i32 0, ptr %dict_length_ptr1995.i, align 4
  %dict_capacity_ptr_base.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base.i, i64 %47
  store i32 8, ptr %dict_capacity_ptr.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base1996.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1997.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1996.i, i64 %47
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values_slot1997.i, align 8
  %dict_key_tags_slot_base1998.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot1999.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base1998.i, i64 %47
  store ptr %dict_key_tags_alloc.i, ptr %dict_key_tags_slot1999.i, align 8
  %dict_values_slot_base2000.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2001.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2000.i, i64 %47
  store ptr %dict_values_alloc.i, ptr %dict_values_slot2001.i, align 8
  %dict_value_tags_slot_base2002.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2003.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2002.i, i64 %47
  store ptr %dict_value_tags_alloc.i, ptr %dict_value_tags_slot2003.i, align 8
  %list_value_base_slot_base2005.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2006.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2005.i, i64 %43
  %list_value_base2007.i = load ptr, ptr %list_value_base_slot2006.i, align 8
  %list_tag_base_slot_base2009.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2010.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2009.i, i64 %43
  %list_tag_base2011.i = load ptr, ptr %list_tag_base_slot2010.i, align 8
  %list_value2013.i = load double, ptr %list_value_base2007.i, align 8
  %list_tag2014.i = load i32, ptr %list_tag_base2011.i, align 4
  %dict_length_ptr_base2015.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2016.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2015.i, i64 %47
  %dict_len2017.i = load i32, ptr %dict_length_ptr2016.i, align 4
  %dict_find_keep_going4631.not.i = icmp eq i32 %dict_len2017.i, 0
  br i1 %dict_find_keep_going4631.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %dict_table_grow_after.i
  %dict_key_values_base2021.i = load ptr, ptr %dict_key_values_slot1997.i, align 8
  %dict_key_tags_base2025.i = load ptr, ptr %dict_key_tags_slot1999.i, align 8
  %xtraiter40 = and i32 %dict_len2017.i, 1
  %48 = icmp eq i32 %dict_len2017.i, 1
  br i1 %48, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.lr.ph.i.new

dict_find_body.lr.ph.i.new:                       ; preds = %dict_find_body.lr.ph.i
  %unroll_iter43 = and i32 %dict_len2017.i, -2
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i.new
  %dict_find_next46294633.i = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result46304632.i = phi i32 [ -1, %dict_find_body.lr.ph.i.new ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %niter44 = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %niter44.next.1, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result46304632.i, -1
  %49 = sext i32 %dict_find_next46294633.i to i64
  %dict_key_value_ptr2022.i = getelementptr inbounds double, ptr %dict_key_values_base2021.i, i64 %49
  %dict_key_value.i = load double, ptr %dict_key_value_ptr2022.i, align 8
  %dict_key_tag_ptr2026.i = getelementptr inbounds i32, ptr %dict_key_tags_base2025.i, i64 %49
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr2026.i, align 4
  %value_tag_eq2027.i = icmp eq i32 %dict_key_tag.i, %list_tag2014.i
  %value_eq2028.i = fcmp oeq double %dict_key_value.i, %list_value2013.i
  %runtime_eq2029.i = and i1 %value_eq2028.i, %value_tag_eq2027.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq2029.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next46294633.i, i32 %dict_find_next_result46304632.i
  %dict_find_next.i = or disjoint i32 %dict_find_next46294633.i, 1
  %dict_find_not_found_yet.i.1 = icmp eq i32 %dict_find_next_result.i, -1
  %50 = sext i32 %dict_find_next.i to i64
  %dict_key_value_ptr2022.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2021.i, i64 %50
  %dict_key_value.i.1 = load double, ptr %dict_key_value_ptr2022.i.1, align 8
  %dict_key_tag_ptr2026.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2025.i, i64 %50
  %dict_key_tag.i.1 = load i32, ptr %dict_key_tag_ptr2026.i.1, align 4
  %value_tag_eq2027.i.1 = icmp eq i32 %dict_key_tag.i.1, %list_tag2014.i
  %value_eq2028.i.1 = fcmp oeq double %dict_key_value.i.1, %list_value2013.i
  %runtime_eq2029.i.1 = and i1 %value_eq2028.i.1, %value_tag_eq2027.i.1
  %dict_find_should_store.i.1 = and i1 %dict_find_not_found_yet.i.1, %runtime_eq2029.i.1
  %dict_find_next_result.i.1 = select i1 %dict_find_should_store.i.1, i32 %dict_find_next.i, i32 %dict_find_next_result.i
  %dict_find_next.i.1 = add nuw i32 %dict_find_next46294633.i, 2
  %niter44.next.1 = add i32 %niter44, 2
  %niter44.ncmp.1.not = icmp eq i32 %niter44.next.1, %unroll_iter43
  br i1 %niter44.ncmp.1.not, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i

dict_find_after.i.loopexit.unr-lcssa:             ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next_result.i.lcssa.ph = phi i32 [ undef, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %dict_find_next46294633.i.unr = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result46304632.i.unr = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %lcmp.mod41.not = icmp eq i32 %xtraiter40, 0
  br i1 %lcmp.mod41.not, label %dict_find_after.i, label %dict_find_body.i.epil

dict_find_body.i.epil:                            ; preds = %dict_find_after.i.loopexit.unr-lcssa
  %dict_find_not_found_yet.i.epil = icmp eq i32 %dict_find_next_result46304632.i.unr, -1
  %51 = sext i32 %dict_find_next46294633.i.unr to i64
  %dict_key_value_ptr2022.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2021.i, i64 %51
  %dict_key_value.i.epil = load double, ptr %dict_key_value_ptr2022.i.epil, align 8
  %dict_key_tag_ptr2026.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2025.i, i64 %51
  %dict_key_tag.i.epil = load i32, ptr %dict_key_tag_ptr2026.i.epil, align 4
  %value_tag_eq2027.i.epil = icmp eq i32 %dict_key_tag.i.epil, %list_tag2014.i
  %value_eq2028.i.epil = fcmp oeq double %dict_key_value.i.epil, %list_value2013.i
  %runtime_eq2029.i.epil = and i1 %value_eq2028.i.epil, %value_tag_eq2027.i.epil
  %dict_find_should_store.i.epil = and i1 %dict_find_not_found_yet.i.epil, %runtime_eq2029.i.epil
  %dict_find_next_result.i.epil = select i1 %dict_find_should_store.i.epil, i32 %dict_find_next46294633.i.unr, i32 %dict_find_next_result46304632.i.unr
  br label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i.epil, %dict_find_after.i.loopexit.unr-lcssa, %dict_table_grow_after.i
  %dict_find_next_result4630.lcssa.i = phi i32 [ -1, %dict_table_grow_after.i ], [ %dict_find_next_result.i.lcssa.ph, %dict_find_after.i.loopexit.unr-lcssa ], [ %dict_find_next_result.i.epil, %dict_find_body.i.epil ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result4630.lcssa.i, -1
  %dict_capacity_ptr_base2032.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2033.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2032.i, i64 %47
  %dict_capacity.i = load i32, ptr %dict_capacity_ptr2033.i, align 4
  %dict_needs_growth.not.i = icmp ult i32 %dict_len2017.i, %dict_capacity.i
  br i1 %dict_needs_growth.not.i, label %dict_grow_after.i, label %dict_grow.i

dict_grow.i:                                      ; preds = %dict_find_after.i
  %dict_capacity_doubled.i = shl i32 %dict_capacity.i, 1
  %dict_value_bytes.i = shl i32 %dict_capacity.i, 4
  %dict_tag_bytes.i = shl i32 %dict_capacity.i, 3
  %dict_key_values.i = load ptr, ptr %dict_key_values_slot1997.i, align 8
  %dict_key_values2042.i = tail call ptr @realloc(ptr %dict_key_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_key_values2042.i, ptr %dict_key_values_slot1997.i, align 8
  %dict_key_tags.i = load ptr, ptr %dict_key_tags_slot1999.i, align 8
  %dict_key_tags2043.i = tail call ptr @realloc(ptr %dict_key_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_key_tags2043.i, ptr %dict_key_tags_slot1999.i, align 8
  %dict_values.i = load ptr, ptr %dict_values_slot2001.i, align 8
  %dict_values2044.i = tail call ptr @realloc(ptr %dict_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_values2044.i, ptr %dict_values_slot2001.i, align 8
  %dict_value_tags.i = load ptr, ptr %dict_value_tags_slot2003.i, align 8
  %dict_value_tags2045.i = tail call ptr @realloc(ptr %dict_value_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_value_tags2045.i, ptr %dict_value_tags_slot2003.i, align 8
  store i32 %dict_capacity_doubled.i, ptr %dict_capacity_ptr2033.i, align 4
  br label %dict_grow_after.i

dict_grow_after.i:                                ; preds = %dict_grow.i, %dict_find_after.i
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len2017.i, i32 %dict_find_next_result4630.lcssa.i
  %dict_key_values_slot_base2046.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2047.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2046.i, i64 %47
  %dict_key_values_base2048.i = load ptr, ptr %dict_key_values_slot2047.i, align 8
  %52 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr2049.i = getelementptr inbounds double, ptr %dict_key_values_base2048.i, i64 %52
  store double %list_value2013.i, ptr %dict_key_value_ptr2049.i, align 8
  %dict_key_tags_slot_base2050.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2051.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2050.i, i64 %47
  %dict_key_tags_base2052.i = load ptr, ptr %dict_key_tags_slot2051.i, align 8
  %dict_key_tag_ptr2053.i = getelementptr inbounds i32, ptr %dict_key_tags_base2052.i, i64 %52
  store i32 %list_tag2014.i, ptr %dict_key_tag_ptr2053.i, align 4
  %dict_values_slot_base2054.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2055.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2054.i, i64 %47
  %dict_values_base2056.i = load ptr, ptr %dict_values_slot2055.i, align 8
  %dict_value_ptr2057.i = getelementptr inbounds double, ptr %dict_values_base2056.i, i64 %52
  store double 1.000000e+02, ptr %dict_value_ptr2057.i, align 8
  %dict_value_tags_slot_base2058.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2059.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2058.i, i64 %47
  %dict_value_tags_base2060.i = load ptr, ptr %dict_value_tags_slot2059.i, align 8
  %dict_value_tag_ptr2061.i = getelementptr inbounds i32, ptr %dict_value_tags_base2060.i, i64 %52
  store i32 0, ptr %dict_value_tag_ptr2061.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len2017.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr2016.i, align 4
  %list_value_base_slot_base2063.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2064.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2063.i, i64 %43
  %list_value_base2065.i = load ptr, ptr %list_value_base_slot2064.i, align 8
  %list_value_ptr2066.i = getelementptr inbounds double, ptr %list_value_base2065.i, i64 1
  %list_tag_base_slot_base2067.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2068.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2067.i, i64 %43
  %list_tag_base2069.i = load ptr, ptr %list_tag_base_slot2068.i, align 8
  %list_tag_ptr2070.i = getelementptr inbounds i32, ptr %list_tag_base2069.i, i64 1
  %list_value2071.i = load double, ptr %list_value_ptr2066.i, align 8
  %list_tag2072.i = load i32, ptr %list_tag_ptr2070.i, align 4
  %dict_length_ptr_base2074.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2075.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2074.i, i64 %47
  %dict_len2076.i = load i32, ptr %dict_length_ptr2075.i, align 4
  %dict_find_keep_going20834638.not.i = icmp eq i32 %dict_len2076.i, 0
  br i1 %dict_find_keep_going20834638.not.i, label %dict_find_after2081.i, label %dict_find_body2080.lr.ph.i

dict_find_body2080.lr.ph.i:                       ; preds = %dict_grow_after.i
  %dict_key_values_base2089.i = load ptr, ptr %dict_key_values_slot2047.i, align 8
  %dict_key_tags_base2094.i = load ptr, ptr %dict_key_tags_slot2051.i, align 8
  %xtraiter45 = and i32 %dict_len2076.i, 1
  %53 = icmp eq i32 %dict_len2076.i, 1
  br i1 %53, label %dict_find_after2081.i.loopexit.unr-lcssa, label %dict_find_body2080.lr.ph.i.new

dict_find_body2080.lr.ph.i.new:                   ; preds = %dict_find_body2080.lr.ph.i
  %unroll_iter48 = and i32 %dict_len2076.i, -2
  br label %dict_find_body2080.i

dict_find_body2080.i:                             ; preds = %dict_find_body2080.i, %dict_find_body2080.lr.ph.i.new
  %dict_find_next210346364640.i = phi i32 [ 0, %dict_find_body2080.lr.ph.i.new ], [ %dict_find_next2103.i.1, %dict_find_body2080.i ]
  %dict_find_next_result210146374639.i = phi i32 [ -1, %dict_find_body2080.lr.ph.i.new ], [ %dict_find_next_result2101.i.1, %dict_find_body2080.i ]
  %niter49 = phi i32 [ 0, %dict_find_body2080.lr.ph.i.new ], [ %niter49.next.1, %dict_find_body2080.i ]
  %dict_find_not_found_yet2086.i = icmp eq i32 %dict_find_next_result210146374639.i, -1
  %54 = sext i32 %dict_find_next210346364640.i to i64
  %dict_key_value_ptr2090.i = getelementptr inbounds double, ptr %dict_key_values_base2089.i, i64 %54
  %dict_key_value2091.i = load double, ptr %dict_key_value_ptr2090.i, align 8
  %dict_key_tag_ptr2095.i = getelementptr inbounds i32, ptr %dict_key_tags_base2094.i, i64 %54
  %dict_key_tag2096.i = load i32, ptr %dict_key_tag_ptr2095.i, align 4
  %value_tag_eq2097.i = icmp eq i32 %dict_key_tag2096.i, %list_tag2072.i
  %value_eq2098.i = fcmp oeq double %dict_key_value2091.i, %list_value2071.i
  %runtime_eq2099.i = and i1 %value_eq2098.i, %value_tag_eq2097.i
  %dict_find_should_store2100.i = and i1 %dict_find_not_found_yet2086.i, %runtime_eq2099.i
  %dict_find_next_result2101.i = select i1 %dict_find_should_store2100.i, i32 %dict_find_next210346364640.i, i32 %dict_find_next_result210146374639.i
  %dict_find_next2103.i = or disjoint i32 %dict_find_next210346364640.i, 1
  %dict_find_not_found_yet2086.i.1 = icmp eq i32 %dict_find_next_result2101.i, -1
  %55 = sext i32 %dict_find_next2103.i to i64
  %dict_key_value_ptr2090.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2089.i, i64 %55
  %dict_key_value2091.i.1 = load double, ptr %dict_key_value_ptr2090.i.1, align 8
  %dict_key_tag_ptr2095.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2094.i, i64 %55
  %dict_key_tag2096.i.1 = load i32, ptr %dict_key_tag_ptr2095.i.1, align 4
  %value_tag_eq2097.i.1 = icmp eq i32 %dict_key_tag2096.i.1, %list_tag2072.i
  %value_eq2098.i.1 = fcmp oeq double %dict_key_value2091.i.1, %list_value2071.i
  %runtime_eq2099.i.1 = and i1 %value_eq2098.i.1, %value_tag_eq2097.i.1
  %dict_find_should_store2100.i.1 = and i1 %dict_find_not_found_yet2086.i.1, %runtime_eq2099.i.1
  %dict_find_next_result2101.i.1 = select i1 %dict_find_should_store2100.i.1, i32 %dict_find_next2103.i, i32 %dict_find_next_result2101.i
  %dict_find_next2103.i.1 = add nuw i32 %dict_find_next210346364640.i, 2
  %niter49.next.1 = add i32 %niter49, 2
  %niter49.ncmp.1.not = icmp eq i32 %niter49.next.1, %unroll_iter48
  br i1 %niter49.ncmp.1.not, label %dict_find_after2081.i.loopexit.unr-lcssa, label %dict_find_body2080.i

dict_find_after2081.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2080.i, %dict_find_body2080.lr.ph.i
  %dict_find_next_result2101.i.lcssa.ph = phi i32 [ undef, %dict_find_body2080.lr.ph.i ], [ %dict_find_next_result2101.i.1, %dict_find_body2080.i ]
  %dict_find_next210346364640.i.unr = phi i32 [ 0, %dict_find_body2080.lr.ph.i ], [ %dict_find_next2103.i.1, %dict_find_body2080.i ]
  %dict_find_next_result210146374639.i.unr = phi i32 [ -1, %dict_find_body2080.lr.ph.i ], [ %dict_find_next_result2101.i.1, %dict_find_body2080.i ]
  %lcmp.mod46.not = icmp eq i32 %xtraiter45, 0
  br i1 %lcmp.mod46.not, label %dict_find_after2081.i, label %dict_find_body2080.i.epil

dict_find_body2080.i.epil:                        ; preds = %dict_find_after2081.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2086.i.epil = icmp eq i32 %dict_find_next_result210146374639.i.unr, -1
  %56 = sext i32 %dict_find_next210346364640.i.unr to i64
  %dict_key_value_ptr2090.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2089.i, i64 %56
  %dict_key_value2091.i.epil = load double, ptr %dict_key_value_ptr2090.i.epil, align 8
  %dict_key_tag_ptr2095.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2094.i, i64 %56
  %dict_key_tag2096.i.epil = load i32, ptr %dict_key_tag_ptr2095.i.epil, align 4
  %value_tag_eq2097.i.epil = icmp eq i32 %dict_key_tag2096.i.epil, %list_tag2072.i
  %value_eq2098.i.epil = fcmp oeq double %dict_key_value2091.i.epil, %list_value2071.i
  %runtime_eq2099.i.epil = and i1 %value_eq2098.i.epil, %value_tag_eq2097.i.epil
  %dict_find_should_store2100.i.epil = and i1 %dict_find_not_found_yet2086.i.epil, %runtime_eq2099.i.epil
  %dict_find_next_result2101.i.epil = select i1 %dict_find_should_store2100.i.epil, i32 %dict_find_next210346364640.i.unr, i32 %dict_find_next_result210146374639.i.unr
  br label %dict_find_after2081.i

dict_find_after2081.i:                            ; preds = %dict_find_body2080.i.epil, %dict_find_after2081.i.loopexit.unr-lcssa, %dict_grow_after.i
  %dict_find_next_result21014637.lcssa.i = phi i32 [ -1, %dict_grow_after.i ], [ %dict_find_next_result2101.i.lcssa.ph, %dict_find_after2081.i.loopexit.unr-lcssa ], [ %dict_find_next_result2101.i.epil, %dict_find_body2080.i.epil ]
  %dict_not_found2105.i = icmp eq i32 %dict_find_next_result21014637.lcssa.i, -1
  %dict_capacity_ptr_base2106.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2107.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2106.i, i64 %47
  %dict_capacity2108.i = load i32, ptr %dict_capacity_ptr2107.i, align 4
  %dict_needs_growth2109.not.i = icmp ult i32 %dict_len2076.i, %dict_capacity2108.i
  br i1 %dict_needs_growth2109.not.i, label %dict_grow_after2111.i, label %dict_grow2110.i

dict_grow2110.i:                                  ; preds = %dict_find_after2081.i
  %dict_capacity_doubled2112.i = shl i32 %dict_capacity2108.i, 1
  %dict_value_bytes2113.i = shl i32 %dict_capacity2108.i, 4
  %dict_tag_bytes2114.i = shl i32 %dict_capacity2108.i, 3
  %dict_key_values2123.i = load ptr, ptr %dict_key_values_slot2047.i, align 8
  %dict_key_values2124.i = tail call ptr @realloc(ptr %dict_key_values2123.i, i32 %dict_value_bytes2113.i)
  store ptr %dict_key_values2124.i, ptr %dict_key_values_slot2047.i, align 8
  %dict_key_tags2125.i = load ptr, ptr %dict_key_tags_slot2051.i, align 8
  %dict_key_tags2126.i = tail call ptr @realloc(ptr %dict_key_tags2125.i, i32 %dict_tag_bytes2114.i)
  store ptr %dict_key_tags2126.i, ptr %dict_key_tags_slot2051.i, align 8
  %dict_values2127.i = load ptr, ptr %dict_values_slot2055.i, align 8
  %dict_values2128.i = tail call ptr @realloc(ptr %dict_values2127.i, i32 %dict_value_bytes2113.i)
  store ptr %dict_values2128.i, ptr %dict_values_slot2055.i, align 8
  %dict_value_tags2129.i = load ptr, ptr %dict_value_tags_slot2059.i, align 8
  %dict_value_tags2130.i = tail call ptr @realloc(ptr %dict_value_tags2129.i, i32 %dict_tag_bytes2114.i)
  store ptr %dict_value_tags2130.i, ptr %dict_value_tags_slot2059.i, align 8
  store i32 %dict_capacity_doubled2112.i, ptr %dict_capacity_ptr2107.i, align 4
  br label %dict_grow_after2111.i

dict_grow_after2111.i:                            ; preds = %dict_grow2110.i, %dict_find_after2081.i
  %dict_store_index2131.i = select i1 %dict_not_found2105.i, i32 %dict_len2076.i, i32 %dict_find_next_result21014637.lcssa.i
  %dict_key_values_slot_base2132.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2133.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2132.i, i64 %47
  %dict_key_values_base2134.i = load ptr, ptr %dict_key_values_slot2133.i, align 8
  %57 = sext i32 %dict_store_index2131.i to i64
  %dict_key_value_ptr2135.i = getelementptr inbounds double, ptr %dict_key_values_base2134.i, i64 %57
  store double %list_value2071.i, ptr %dict_key_value_ptr2135.i, align 8
  %dict_key_tags_slot_base2136.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2137.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2136.i, i64 %47
  %dict_key_tags_base2138.i = load ptr, ptr %dict_key_tags_slot2137.i, align 8
  %dict_key_tag_ptr2139.i = getelementptr inbounds i32, ptr %dict_key_tags_base2138.i, i64 %57
  store i32 %list_tag2072.i, ptr %dict_key_tag_ptr2139.i, align 4
  %dict_values_slot_base2140.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2141.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2140.i, i64 %47
  %dict_values_base2142.i = load ptr, ptr %dict_values_slot2141.i, align 8
  %dict_value_ptr2143.i = getelementptr inbounds double, ptr %dict_values_base2142.i, i64 %57
  store double 2.000000e+02, ptr %dict_value_ptr2143.i, align 8
  %dict_value_tags_slot_base2144.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2145.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2144.i, i64 %47
  %dict_value_tags_base2146.i = load ptr, ptr %dict_value_tags_slot2145.i, align 8
  %dict_value_tag_ptr2147.i = getelementptr inbounds i32, ptr %dict_value_tags_base2146.i, i64 %57
  store i32 0, ptr %dict_value_tag_ptr2147.i, align 4
  %dict_len_inc2148.i = zext i1 %dict_not_found2105.i to i32
  %dict_next_len2149.i = add i32 %dict_len2076.i, %dict_len_inc2148.i
  store i32 %dict_next_len2149.i, ptr %dict_length_ptr2075.i, align 4
  %list_value_base_slot_base2151.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2152.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2151.i, i64 %43
  %list_value_base2153.i = load ptr, ptr %list_value_base_slot2152.i, align 8
  %list_value_ptr2154.i = getelementptr inbounds double, ptr %list_value_base2153.i, i64 2
  %list_tag_base_slot_base2155.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2156.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2155.i, i64 %43
  %list_tag_base2157.i = load ptr, ptr %list_tag_base_slot2156.i, align 8
  %list_tag_ptr2158.i = getelementptr inbounds i32, ptr %list_tag_base2157.i, i64 2
  %list_value2159.i = load double, ptr %list_value_ptr2154.i, align 8
  %list_tag2160.i = load i32, ptr %list_tag_ptr2158.i, align 4
  %dict_length_ptr_base2162.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2163.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2162.i, i64 %47
  %dict_len2164.i = load i32, ptr %dict_length_ptr2163.i, align 4
  %dict_find_keep_going21714645.not.i = icmp eq i32 %dict_len2164.i, 0
  br i1 %dict_find_keep_going21714645.not.i, label %dict_find_after2169.i, label %dict_find_body2168.lr.ph.i

dict_find_body2168.lr.ph.i:                       ; preds = %dict_grow_after2111.i
  %dict_key_values_base2177.i = load ptr, ptr %dict_key_values_slot2133.i, align 8
  %dict_key_tags_base2182.i = load ptr, ptr %dict_key_tags_slot2137.i, align 8
  %xtraiter50 = and i32 %dict_len2164.i, 1
  %58 = icmp eq i32 %dict_len2164.i, 1
  br i1 %58, label %dict_find_after2169.i.loopexit.unr-lcssa, label %dict_find_body2168.lr.ph.i.new

dict_find_body2168.lr.ph.i.new:                   ; preds = %dict_find_body2168.lr.ph.i
  %unroll_iter53 = and i32 %dict_len2164.i, -2
  br label %dict_find_body2168.i

dict_find_body2168.i:                             ; preds = %dict_find_body2168.i, %dict_find_body2168.lr.ph.i.new
  %dict_find_next219146434647.i = phi i32 [ 0, %dict_find_body2168.lr.ph.i.new ], [ %dict_find_next2191.i.1, %dict_find_body2168.i ]
  %dict_find_next_result218946444646.i = phi i32 [ -1, %dict_find_body2168.lr.ph.i.new ], [ %dict_find_next_result2189.i.1, %dict_find_body2168.i ]
  %niter54 = phi i32 [ 0, %dict_find_body2168.lr.ph.i.new ], [ %niter54.next.1, %dict_find_body2168.i ]
  %dict_find_not_found_yet2174.i = icmp eq i32 %dict_find_next_result218946444646.i, -1
  %59 = sext i32 %dict_find_next219146434647.i to i64
  %dict_key_value_ptr2178.i = getelementptr inbounds double, ptr %dict_key_values_base2177.i, i64 %59
  %dict_key_value2179.i = load double, ptr %dict_key_value_ptr2178.i, align 8
  %dict_key_tag_ptr2183.i = getelementptr inbounds i32, ptr %dict_key_tags_base2182.i, i64 %59
  %dict_key_tag2184.i = load i32, ptr %dict_key_tag_ptr2183.i, align 4
  %value_tag_eq2185.i = icmp eq i32 %dict_key_tag2184.i, %list_tag2160.i
  %value_eq2186.i = fcmp oeq double %dict_key_value2179.i, %list_value2159.i
  %runtime_eq2187.i = and i1 %value_eq2186.i, %value_tag_eq2185.i
  %dict_find_should_store2188.i = and i1 %dict_find_not_found_yet2174.i, %runtime_eq2187.i
  %dict_find_next_result2189.i = select i1 %dict_find_should_store2188.i, i32 %dict_find_next219146434647.i, i32 %dict_find_next_result218946444646.i
  %dict_find_next2191.i = or disjoint i32 %dict_find_next219146434647.i, 1
  %dict_find_not_found_yet2174.i.1 = icmp eq i32 %dict_find_next_result2189.i, -1
  %60 = sext i32 %dict_find_next2191.i to i64
  %dict_key_value_ptr2178.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2177.i, i64 %60
  %dict_key_value2179.i.1 = load double, ptr %dict_key_value_ptr2178.i.1, align 8
  %dict_key_tag_ptr2183.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2182.i, i64 %60
  %dict_key_tag2184.i.1 = load i32, ptr %dict_key_tag_ptr2183.i.1, align 4
  %value_tag_eq2185.i.1 = icmp eq i32 %dict_key_tag2184.i.1, %list_tag2160.i
  %value_eq2186.i.1 = fcmp oeq double %dict_key_value2179.i.1, %list_value2159.i
  %runtime_eq2187.i.1 = and i1 %value_eq2186.i.1, %value_tag_eq2185.i.1
  %dict_find_should_store2188.i.1 = and i1 %dict_find_not_found_yet2174.i.1, %runtime_eq2187.i.1
  %dict_find_next_result2189.i.1 = select i1 %dict_find_should_store2188.i.1, i32 %dict_find_next2191.i, i32 %dict_find_next_result2189.i
  %dict_find_next2191.i.1 = add nuw i32 %dict_find_next219146434647.i, 2
  %niter54.next.1 = add i32 %niter54, 2
  %niter54.ncmp.1.not = icmp eq i32 %niter54.next.1, %unroll_iter53
  br i1 %niter54.ncmp.1.not, label %dict_find_after2169.i.loopexit.unr-lcssa, label %dict_find_body2168.i

dict_find_after2169.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2168.i, %dict_find_body2168.lr.ph.i
  %dict_find_next_result2189.i.lcssa.ph = phi i32 [ undef, %dict_find_body2168.lr.ph.i ], [ %dict_find_next_result2189.i.1, %dict_find_body2168.i ]
  %dict_find_next219146434647.i.unr = phi i32 [ 0, %dict_find_body2168.lr.ph.i ], [ %dict_find_next2191.i.1, %dict_find_body2168.i ]
  %dict_find_next_result218946444646.i.unr = phi i32 [ -1, %dict_find_body2168.lr.ph.i ], [ %dict_find_next_result2189.i.1, %dict_find_body2168.i ]
  %lcmp.mod51.not = icmp eq i32 %xtraiter50, 0
  br i1 %lcmp.mod51.not, label %dict_find_after2169.i, label %dict_find_body2168.i.epil

dict_find_body2168.i.epil:                        ; preds = %dict_find_after2169.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2174.i.epil = icmp eq i32 %dict_find_next_result218946444646.i.unr, -1
  %61 = sext i32 %dict_find_next219146434647.i.unr to i64
  %dict_key_value_ptr2178.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2177.i, i64 %61
  %dict_key_value2179.i.epil = load double, ptr %dict_key_value_ptr2178.i.epil, align 8
  %dict_key_tag_ptr2183.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2182.i, i64 %61
  %dict_key_tag2184.i.epil = load i32, ptr %dict_key_tag_ptr2183.i.epil, align 4
  %value_tag_eq2185.i.epil = icmp eq i32 %dict_key_tag2184.i.epil, %list_tag2160.i
  %value_eq2186.i.epil = fcmp oeq double %dict_key_value2179.i.epil, %list_value2159.i
  %runtime_eq2187.i.epil = and i1 %value_eq2186.i.epil, %value_tag_eq2185.i.epil
  %dict_find_should_store2188.i.epil = and i1 %dict_find_not_found_yet2174.i.epil, %runtime_eq2187.i.epil
  %dict_find_next_result2189.i.epil = select i1 %dict_find_should_store2188.i.epil, i32 %dict_find_next219146434647.i.unr, i32 %dict_find_next_result218946444646.i.unr
  br label %dict_find_after2169.i

dict_find_after2169.i:                            ; preds = %dict_find_body2168.i.epil, %dict_find_after2169.i.loopexit.unr-lcssa, %dict_grow_after2111.i
  %dict_find_next_result21894644.lcssa.i = phi i32 [ -1, %dict_grow_after2111.i ], [ %dict_find_next_result2189.i.lcssa.ph, %dict_find_after2169.i.loopexit.unr-lcssa ], [ %dict_find_next_result2189.i.epil, %dict_find_body2168.i.epil ]
  %dict_not_found2193.i = icmp eq i32 %dict_find_next_result21894644.lcssa.i, -1
  %dict_capacity_ptr_base2194.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr2195.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base2194.i, i64 %47
  %dict_capacity2196.i = load i32, ptr %dict_capacity_ptr2195.i, align 4
  %dict_needs_growth2197.not.i = icmp ult i32 %dict_len2164.i, %dict_capacity2196.i
  br i1 %dict_needs_growth2197.not.i, label %dict_grow_after2199.i, label %dict_grow2198.i

dict_grow2198.i:                                  ; preds = %dict_find_after2169.i
  %dict_capacity_doubled2200.i = shl i32 %dict_capacity2196.i, 1
  %dict_value_bytes2201.i = shl i32 %dict_capacity2196.i, 4
  %dict_tag_bytes2202.i = shl i32 %dict_capacity2196.i, 3
  %dict_key_values2211.i = load ptr, ptr %dict_key_values_slot2133.i, align 8
  %dict_key_values2212.i = tail call ptr @realloc(ptr %dict_key_values2211.i, i32 %dict_value_bytes2201.i)
  store ptr %dict_key_values2212.i, ptr %dict_key_values_slot2133.i, align 8
  %dict_key_tags2213.i = load ptr, ptr %dict_key_tags_slot2137.i, align 8
  %dict_key_tags2214.i = tail call ptr @realloc(ptr %dict_key_tags2213.i, i32 %dict_tag_bytes2202.i)
  store ptr %dict_key_tags2214.i, ptr %dict_key_tags_slot2137.i, align 8
  %dict_values2215.i = load ptr, ptr %dict_values_slot2141.i, align 8
  %dict_values2216.i = tail call ptr @realloc(ptr %dict_values2215.i, i32 %dict_value_bytes2201.i)
  store ptr %dict_values2216.i, ptr %dict_values_slot2141.i, align 8
  %dict_value_tags2217.i = load ptr, ptr %dict_value_tags_slot2145.i, align 8
  %dict_value_tags2218.i = tail call ptr @realloc(ptr %dict_value_tags2217.i, i32 %dict_tag_bytes2202.i)
  store ptr %dict_value_tags2218.i, ptr %dict_value_tags_slot2145.i, align 8
  store i32 %dict_capacity_doubled2200.i, ptr %dict_capacity_ptr2195.i, align 4
  br label %dict_grow_after2199.i

dict_grow_after2199.i:                            ; preds = %dict_grow2198.i, %dict_find_after2169.i
  %dict_store_index2219.i = select i1 %dict_not_found2193.i, i32 %dict_len2164.i, i32 %dict_find_next_result21894644.lcssa.i
  %dict_key_values_slot_base2220.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2221.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2220.i, i64 %47
  %dict_key_values_base2222.i = load ptr, ptr %dict_key_values_slot2221.i, align 8
  %62 = sext i32 %dict_store_index2219.i to i64
  %dict_key_value_ptr2223.i = getelementptr inbounds double, ptr %dict_key_values_base2222.i, i64 %62
  store double %list_value2159.i, ptr %dict_key_value_ptr2223.i, align 8
  %dict_key_tags_slot_base2224.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2225.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2224.i, i64 %47
  %dict_key_tags_base2226.i = load ptr, ptr %dict_key_tags_slot2225.i, align 8
  %dict_key_tag_ptr2227.i = getelementptr inbounds i32, ptr %dict_key_tags_base2226.i, i64 %62
  store i32 %list_tag2160.i, ptr %dict_key_tag_ptr2227.i, align 4
  %dict_values_slot_base2228.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot2229.i = getelementptr inbounds ptr, ptr %dict_values_slot_base2228.i, i64 %47
  %dict_values_base2230.i = load ptr, ptr %dict_values_slot2229.i, align 8
  %dict_value_ptr2231.i = getelementptr inbounds double, ptr %dict_values_base2230.i, i64 %62
  store double 3.000000e+02, ptr %dict_value_ptr2231.i, align 8
  %dict_value_tags_slot_base2232.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot2233.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base2232.i, i64 %47
  %dict_value_tags_base2234.i = load ptr, ptr %dict_value_tags_slot2233.i, align 8
  %dict_value_tag_ptr2235.i = getelementptr inbounds i32, ptr %dict_value_tags_base2234.i, i64 %62
  store i32 0, ptr %dict_value_tag_ptr2235.i, align 4
  %dict_len_inc2236.i = zext i1 %dict_not_found2193.i to i32
  %dict_next_len2237.i = add i32 %dict_len2164.i, %dict_len_inc2236.i
  store i32 %dict_next_len2237.i, ptr %dict_length_ptr2163.i, align 4
  %dict_length_ptr_base2271.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2272.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2271.i, i64 %47
  %dict_len2273.i = load i32, ptr %dict_length_ptr2272.i, align 4
  %dict_find_keep_going22804652.not.i = icmp eq i32 %dict_len2273.i, 0
  br i1 %dict_find_keep_going22804652.not.i, label %dict_find_after2278.i, label %dict_find_body2277.lr.ph.i

dict_find_body2277.lr.ph.i:                       ; preds = %dict_grow_after2199.i
  %dict_key_values_base2286.i = load ptr, ptr %dict_key_values_slot2221.i, align 8
  %dict_key_tags_base2291.i = load ptr, ptr %dict_key_tags_slot2225.i, align 8
  %xtraiter55 = and i32 %dict_len2273.i, 1
  %63 = icmp eq i32 %dict_len2273.i, 1
  br i1 %63, label %dict_find_after2278.i.loopexit.unr-lcssa, label %dict_find_body2277.lr.ph.i.new

dict_find_body2277.lr.ph.i.new:                   ; preds = %dict_find_body2277.lr.ph.i
  %unroll_iter58 = and i32 %dict_len2273.i, -2
  br label %dict_find_body2277.i

dict_find_body2277.i:                             ; preds = %dict_find_body2277.i, %dict_find_body2277.lr.ph.i.new
  %dict_find_next230046504654.i = phi i32 [ 0, %dict_find_body2277.lr.ph.i.new ], [ %dict_find_next2300.i.1, %dict_find_body2277.i ]
  %dict_find_next_result229846514653.i = phi i32 [ -1, %dict_find_body2277.lr.ph.i.new ], [ %dict_find_next_result2298.i.1, %dict_find_body2277.i ]
  %niter59 = phi i32 [ 0, %dict_find_body2277.lr.ph.i.new ], [ %niter59.next.1, %dict_find_body2277.i ]
  %dict_find_not_found_yet2283.i = icmp eq i32 %dict_find_next_result229846514653.i, -1
  %64 = sext i32 %dict_find_next230046504654.i to i64
  %dict_key_value_ptr2287.i = getelementptr inbounds double, ptr %dict_key_values_base2286.i, i64 %64
  %dict_key_value2288.i = load double, ptr %dict_key_value_ptr2287.i, align 8
  %dict_key_tag_ptr2292.i = getelementptr inbounds i32, ptr %dict_key_tags_base2291.i, i64 %64
  %dict_key_tag2293.i = load i32, ptr %dict_key_tag_ptr2292.i, align 4
  %value_tag_eq2294.i = icmp eq i32 %dict_key_tag2293.i, 0
  %value_eq2295.i = fcmp oeq double %dict_key_value2288.i, 2.000000e+00
  %runtime_eq2296.i = and i1 %value_eq2295.i, %value_tag_eq2294.i
  %dict_find_should_store2297.i = and i1 %dict_find_not_found_yet2283.i, %runtime_eq2296.i
  %dict_find_next_result2298.i = select i1 %dict_find_should_store2297.i, i32 %dict_find_next230046504654.i, i32 %dict_find_next_result229846514653.i
  %dict_find_next2300.i = or disjoint i32 %dict_find_next230046504654.i, 1
  %dict_find_not_found_yet2283.i.1 = icmp eq i32 %dict_find_next_result2298.i, -1
  %65 = sext i32 %dict_find_next2300.i to i64
  %dict_key_value_ptr2287.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2286.i, i64 %65
  %dict_key_value2288.i.1 = load double, ptr %dict_key_value_ptr2287.i.1, align 8
  %dict_key_tag_ptr2292.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2291.i, i64 %65
  %dict_key_tag2293.i.1 = load i32, ptr %dict_key_tag_ptr2292.i.1, align 4
  %value_tag_eq2294.i.1 = icmp eq i32 %dict_key_tag2293.i.1, 0
  %value_eq2295.i.1 = fcmp oeq double %dict_key_value2288.i.1, 2.000000e+00
  %runtime_eq2296.i.1 = and i1 %value_eq2295.i.1, %value_tag_eq2294.i.1
  %dict_find_should_store2297.i.1 = and i1 %dict_find_not_found_yet2283.i.1, %runtime_eq2296.i.1
  %dict_find_next_result2298.i.1 = select i1 %dict_find_should_store2297.i.1, i32 %dict_find_next2300.i, i32 %dict_find_next_result2298.i
  %dict_find_next2300.i.1 = add nuw i32 %dict_find_next230046504654.i, 2
  %niter59.next.1 = add i32 %niter59, 2
  %niter59.ncmp.1.not = icmp eq i32 %niter59.next.1, %unroll_iter58
  br i1 %niter59.ncmp.1.not, label %dict_find_after2278.i.loopexit.unr-lcssa, label %dict_find_body2277.i

dict_find_after2278.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2277.i, %dict_find_body2277.lr.ph.i
  %dict_find_next_result2298.i.lcssa.ph = phi i32 [ undef, %dict_find_body2277.lr.ph.i ], [ %dict_find_next_result2298.i.1, %dict_find_body2277.i ]
  %dict_find_next230046504654.i.unr = phi i32 [ 0, %dict_find_body2277.lr.ph.i ], [ %dict_find_next2300.i.1, %dict_find_body2277.i ]
  %dict_find_next_result229846514653.i.unr = phi i32 [ -1, %dict_find_body2277.lr.ph.i ], [ %dict_find_next_result2298.i.1, %dict_find_body2277.i ]
  %lcmp.mod56.not = icmp eq i32 %xtraiter55, 0
  br i1 %lcmp.mod56.not, label %dict_find_after2278.i, label %dict_find_body2277.i.epil

dict_find_body2277.i.epil:                        ; preds = %dict_find_after2278.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2283.i.epil = icmp eq i32 %dict_find_next_result229846514653.i.unr, -1
  %66 = sext i32 %dict_find_next230046504654.i.unr to i64
  %dict_key_value_ptr2287.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2286.i, i64 %66
  %dict_key_value2288.i.epil = load double, ptr %dict_key_value_ptr2287.i.epil, align 8
  %dict_key_tag_ptr2292.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2291.i, i64 %66
  %dict_key_tag2293.i.epil = load i32, ptr %dict_key_tag_ptr2292.i.epil, align 4
  %value_tag_eq2294.i.epil = icmp eq i32 %dict_key_tag2293.i.epil, 0
  %value_eq2295.i.epil = fcmp oeq double %dict_key_value2288.i.epil, 2.000000e+00
  %runtime_eq2296.i.epil = and i1 %value_eq2295.i.epil, %value_tag_eq2294.i.epil
  %dict_find_should_store2297.i.epil = and i1 %dict_find_not_found_yet2283.i.epil, %runtime_eq2296.i.epil
  %dict_find_next_result2298.i.epil = select i1 %dict_find_should_store2297.i.epil, i32 %dict_find_next230046504654.i.unr, i32 %dict_find_next_result229846514653.i.unr
  br label %dict_find_after2278.i

dict_find_after2278.i:                            ; preds = %dict_find_body2277.i.epil, %dict_find_after2278.i.loopexit.unr-lcssa, %dict_grow_after2199.i
  %dict_find_next_result22984651.lcssa.i = phi i32 [ -1, %dict_grow_after2199.i ], [ %dict_find_next_result2298.i.lcssa.ph, %dict_find_after2278.i.loopexit.unr-lcssa ], [ %dict_find_next_result2298.i.epil, %dict_find_body2277.i.epil ]
  %dict_contains_found.not.i = icmp eq i32 %dict_find_next_result22984651.lcssa.i, -1
  %spec.select = select i1 %dict_contains_found.not.i, ptr @str.330, ptr @str.331
  %puts4563.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %spec.select)
  %dict_length_ptr_base2487.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2488.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2487.i, i64 %47
  %dict_len2489.i = load i32, ptr %dict_length_ptr2488.i, align 4
  %dict_find_keep_going24964659.not.i = icmp eq i32 %dict_len2489.i, 0
  br i1 %dict_find_keep_going24964659.not.i, label %dict_find_after2494.i, label %dict_find_body2493.lr.ph.i

dict_find_body2493.lr.ph.i:                       ; preds = %dict_find_after2278.i
  %dict_key_values_slot_base2500.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2501.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2500.i, i64 %47
  %dict_key_values_base2502.i = load ptr, ptr %dict_key_values_slot2501.i, align 8
  %dict_key_tags_slot_base2505.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2506.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2505.i, i64 %47
  %dict_key_tags_base2507.i = load ptr, ptr %dict_key_tags_slot2506.i, align 8
  %xtraiter60 = and i32 %dict_len2489.i, 1
  %67 = icmp eq i32 %dict_len2489.i, 1
  br i1 %67, label %dict_find_after2494.i.loopexit.unr-lcssa, label %dict_find_body2493.lr.ph.i.new

dict_find_body2493.lr.ph.i.new:                   ; preds = %dict_find_body2493.lr.ph.i
  %unroll_iter63 = and i32 %dict_len2489.i, -2
  br label %dict_find_body2493.i

dict_find_body2493.i:                             ; preds = %dict_find_body2493.i, %dict_find_body2493.lr.ph.i.new
  %dict_find_next251646574661.i = phi i32 [ 0, %dict_find_body2493.lr.ph.i.new ], [ %dict_find_next2516.i.1, %dict_find_body2493.i ]
  %dict_find_next_result251446584660.i = phi i32 [ -1, %dict_find_body2493.lr.ph.i.new ], [ %dict_find_next_result2514.i.1, %dict_find_body2493.i ]
  %niter64 = phi i32 [ 0, %dict_find_body2493.lr.ph.i.new ], [ %niter64.next.1, %dict_find_body2493.i ]
  %dict_find_not_found_yet2499.i = icmp eq i32 %dict_find_next_result251446584660.i, -1
  %68 = sext i32 %dict_find_next251646574661.i to i64
  %dict_key_value_ptr2503.i = getelementptr inbounds double, ptr %dict_key_values_base2502.i, i64 %68
  %dict_key_value2504.i = load double, ptr %dict_key_value_ptr2503.i, align 8
  %dict_key_tag_ptr2508.i = getelementptr inbounds i32, ptr %dict_key_tags_base2507.i, i64 %68
  %dict_key_tag2509.i = load i32, ptr %dict_key_tag_ptr2508.i, align 4
  %value_tag_eq2510.i = icmp eq i32 %dict_key_tag2509.i, 0
  %value_eq2511.i = fcmp oeq double %dict_key_value2504.i, 9.000000e+00
  %runtime_eq2512.i = and i1 %value_eq2511.i, %value_tag_eq2510.i
  %dict_find_should_store2513.i = and i1 %dict_find_not_found_yet2499.i, %runtime_eq2512.i
  %dict_find_next_result2514.i = select i1 %dict_find_should_store2513.i, i32 %dict_find_next251646574661.i, i32 %dict_find_next_result251446584660.i
  %dict_find_next2516.i = or disjoint i32 %dict_find_next251646574661.i, 1
  %dict_find_not_found_yet2499.i.1 = icmp eq i32 %dict_find_next_result2514.i, -1
  %69 = sext i32 %dict_find_next2516.i to i64
  %dict_key_value_ptr2503.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2502.i, i64 %69
  %dict_key_value2504.i.1 = load double, ptr %dict_key_value_ptr2503.i.1, align 8
  %dict_key_tag_ptr2508.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2507.i, i64 %69
  %dict_key_tag2509.i.1 = load i32, ptr %dict_key_tag_ptr2508.i.1, align 4
  %value_tag_eq2510.i.1 = icmp eq i32 %dict_key_tag2509.i.1, 0
  %value_eq2511.i.1 = fcmp oeq double %dict_key_value2504.i.1, 9.000000e+00
  %runtime_eq2512.i.1 = and i1 %value_eq2511.i.1, %value_tag_eq2510.i.1
  %dict_find_should_store2513.i.1 = and i1 %dict_find_not_found_yet2499.i.1, %runtime_eq2512.i.1
  %dict_find_next_result2514.i.1 = select i1 %dict_find_should_store2513.i.1, i32 %dict_find_next2516.i, i32 %dict_find_next_result2514.i
  %dict_find_next2516.i.1 = add nuw i32 %dict_find_next251646574661.i, 2
  %niter64.next.1 = add i32 %niter64, 2
  %niter64.ncmp.1.not = icmp eq i32 %niter64.next.1, %unroll_iter63
  br i1 %niter64.ncmp.1.not, label %dict_find_after2494.i.loopexit.unr-lcssa, label %dict_find_body2493.i

dict_find_after2494.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2493.i, %dict_find_body2493.lr.ph.i
  %dict_find_next_result2514.i.lcssa.ph = phi i32 [ undef, %dict_find_body2493.lr.ph.i ], [ %dict_find_next_result2514.i.1, %dict_find_body2493.i ]
  %dict_find_next251646574661.i.unr = phi i32 [ 0, %dict_find_body2493.lr.ph.i ], [ %dict_find_next2516.i.1, %dict_find_body2493.i ]
  %dict_find_next_result251446584660.i.unr = phi i32 [ -1, %dict_find_body2493.lr.ph.i ], [ %dict_find_next_result2514.i.1, %dict_find_body2493.i ]
  %lcmp.mod61.not = icmp eq i32 %xtraiter60, 0
  br i1 %lcmp.mod61.not, label %dict_find_after2494.i, label %dict_find_body2493.i.epil

dict_find_body2493.i.epil:                        ; preds = %dict_find_after2494.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2499.i.epil = icmp eq i32 %dict_find_next_result251446584660.i.unr, -1
  %70 = sext i32 %dict_find_next251646574661.i.unr to i64
  %dict_key_value_ptr2503.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2502.i, i64 %70
  %dict_key_value2504.i.epil = load double, ptr %dict_key_value_ptr2503.i.epil, align 8
  %dict_key_tag_ptr2508.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2507.i, i64 %70
  %dict_key_tag2509.i.epil = load i32, ptr %dict_key_tag_ptr2508.i.epil, align 4
  %value_tag_eq2510.i.epil = icmp eq i32 %dict_key_tag2509.i.epil, 0
  %value_eq2511.i.epil = fcmp oeq double %dict_key_value2504.i.epil, 9.000000e+00
  %runtime_eq2512.i.epil = and i1 %value_eq2511.i.epil, %value_tag_eq2510.i.epil
  %dict_find_should_store2513.i.epil = and i1 %dict_find_not_found_yet2499.i.epil, %runtime_eq2512.i.epil
  %dict_find_next_result2514.i.epil = select i1 %dict_find_should_store2513.i.epil, i32 %dict_find_next251646574661.i.unr, i32 %dict_find_next_result251446584660.i.unr
  br label %dict_find_after2494.i

dict_find_after2494.i:                            ; preds = %dict_find_body2493.i.epil, %dict_find_after2494.i.loopexit.unr-lcssa, %dict_find_after2278.i
  %dict_find_next_result25144658.lcssa.i = phi i32 [ -1, %dict_find_after2278.i ], [ %dict_find_next_result2514.i.lcssa.ph, %dict_find_after2494.i.loopexit.unr-lcssa ], [ %dict_find_next_result2514.i.epil, %dict_find_body2493.i.epil ]
  %dict_contains_found2518.not.i = icmp eq i32 %dict_find_next_result25144658.lcssa.i, -1
  %spec.select7 = select i1 %dict_contains_found2518.not.i, ptr @str.330, ptr @str.331
  %puts4565.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %spec.select7)
  %dict_length_ptr_base2704.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2705.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2704.i, i64 %47
  %dict_len2706.i = load i32, ptr %dict_length_ptr2705.i, align 4
  %dict_find_keep_going27134666.not.i = icmp eq i32 %dict_len2706.i, 0
  br i1 %dict_find_keep_going27134666.not.i, label %dict_find_after2711.i, label %dict_find_body2710.lr.ph.i

dict_find_body2710.lr.ph.i:                       ; preds = %dict_find_after2494.i
  %dict_key_values_slot_base2717.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2718.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2717.i, i64 %47
  %dict_key_values_base2719.i = load ptr, ptr %dict_key_values_slot2718.i, align 8
  %dict_key_tags_slot_base2722.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2723.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2722.i, i64 %47
  %dict_key_tags_base2724.i = load ptr, ptr %dict_key_tags_slot2723.i, align 8
  %xtraiter65 = and i32 %dict_len2706.i, 1
  %71 = icmp eq i32 %dict_len2706.i, 1
  br i1 %71, label %dict_find_after2711.i.loopexit.unr-lcssa, label %dict_find_body2710.lr.ph.i.new

dict_find_body2710.lr.ph.i.new:                   ; preds = %dict_find_body2710.lr.ph.i
  %unroll_iter68 = and i32 %dict_len2706.i, -2
  br label %dict_find_body2710.i

dict_find_body2710.i:                             ; preds = %dict_find_body2710.i, %dict_find_body2710.lr.ph.i.new
  %dict_find_next273346644668.i = phi i32 [ 0, %dict_find_body2710.lr.ph.i.new ], [ %dict_find_next2733.i.1, %dict_find_body2710.i ]
  %dict_find_next_result273146654667.i = phi i32 [ -1, %dict_find_body2710.lr.ph.i.new ], [ %dict_find_next_result2731.i.1, %dict_find_body2710.i ]
  %niter69 = phi i32 [ 0, %dict_find_body2710.lr.ph.i.new ], [ %niter69.next.1, %dict_find_body2710.i ]
  %dict_find_not_found_yet2716.i = icmp eq i32 %dict_find_next_result273146654667.i, -1
  %72 = sext i32 %dict_find_next273346644668.i to i64
  %dict_key_value_ptr2720.i = getelementptr inbounds double, ptr %dict_key_values_base2719.i, i64 %72
  %dict_key_value2721.i = load double, ptr %dict_key_value_ptr2720.i, align 8
  %dict_key_tag_ptr2725.i = getelementptr inbounds i32, ptr %dict_key_tags_base2724.i, i64 %72
  %dict_key_tag2726.i = load i32, ptr %dict_key_tag_ptr2725.i, align 4
  %value_tag_eq2727.i = icmp eq i32 %dict_key_tag2726.i, 0
  %value_eq2728.i = fcmp oeq double %dict_key_value2721.i, 9.000000e+00
  %runtime_eq2729.i = and i1 %value_eq2728.i, %value_tag_eq2727.i
  %dict_find_should_store2730.i = and i1 %dict_find_not_found_yet2716.i, %runtime_eq2729.i
  %dict_find_next_result2731.i = select i1 %dict_find_should_store2730.i, i32 %dict_find_next273346644668.i, i32 %dict_find_next_result273146654667.i
  %dict_find_next2733.i = or disjoint i32 %dict_find_next273346644668.i, 1
  %dict_find_not_found_yet2716.i.1 = icmp eq i32 %dict_find_next_result2731.i, -1
  %73 = sext i32 %dict_find_next2733.i to i64
  %dict_key_value_ptr2720.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2719.i, i64 %73
  %dict_key_value2721.i.1 = load double, ptr %dict_key_value_ptr2720.i.1, align 8
  %dict_key_tag_ptr2725.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2724.i, i64 %73
  %dict_key_tag2726.i.1 = load i32, ptr %dict_key_tag_ptr2725.i.1, align 4
  %value_tag_eq2727.i.1 = icmp eq i32 %dict_key_tag2726.i.1, 0
  %value_eq2728.i.1 = fcmp oeq double %dict_key_value2721.i.1, 9.000000e+00
  %runtime_eq2729.i.1 = and i1 %value_eq2728.i.1, %value_tag_eq2727.i.1
  %dict_find_should_store2730.i.1 = and i1 %dict_find_not_found_yet2716.i.1, %runtime_eq2729.i.1
  %dict_find_next_result2731.i.1 = select i1 %dict_find_should_store2730.i.1, i32 %dict_find_next2733.i, i32 %dict_find_next_result2731.i
  %dict_find_next2733.i.1 = add nuw i32 %dict_find_next273346644668.i, 2
  %niter69.next.1 = add i32 %niter69, 2
  %niter69.ncmp.1.not = icmp eq i32 %niter69.next.1, %unroll_iter68
  br i1 %niter69.ncmp.1.not, label %dict_find_after2711.i.loopexit.unr-lcssa, label %dict_find_body2710.i

dict_find_after2711.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2710.i, %dict_find_body2710.lr.ph.i
  %dict_find_next_result2731.i.lcssa.ph = phi i32 [ undef, %dict_find_body2710.lr.ph.i ], [ %dict_find_next_result2731.i.1, %dict_find_body2710.i ]
  %dict_find_next273346644668.i.unr = phi i32 [ 0, %dict_find_body2710.lr.ph.i ], [ %dict_find_next2733.i.1, %dict_find_body2710.i ]
  %dict_find_next_result273146654667.i.unr = phi i32 [ -1, %dict_find_body2710.lr.ph.i ], [ %dict_find_next_result2731.i.1, %dict_find_body2710.i ]
  %lcmp.mod66.not = icmp eq i32 %xtraiter65, 0
  br i1 %lcmp.mod66.not, label %dict_find_after2711.i, label %dict_find_body2710.i.epil

dict_find_body2710.i.epil:                        ; preds = %dict_find_after2711.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2716.i.epil = icmp eq i32 %dict_find_next_result273146654667.i.unr, -1
  %74 = sext i32 %dict_find_next273346644668.i.unr to i64
  %dict_key_value_ptr2720.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2719.i, i64 %74
  %dict_key_value2721.i.epil = load double, ptr %dict_key_value_ptr2720.i.epil, align 8
  %dict_key_tag_ptr2725.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2724.i, i64 %74
  %dict_key_tag2726.i.epil = load i32, ptr %dict_key_tag_ptr2725.i.epil, align 4
  %value_tag_eq2727.i.epil = icmp eq i32 %dict_key_tag2726.i.epil, 0
  %value_eq2728.i.epil = fcmp oeq double %dict_key_value2721.i.epil, 9.000000e+00
  %runtime_eq2729.i.epil = and i1 %value_eq2728.i.epil, %value_tag_eq2727.i.epil
  %dict_find_should_store2730.i.epil = and i1 %dict_find_not_found_yet2716.i.epil, %runtime_eq2729.i.epil
  %dict_find_next_result2731.i.epil = select i1 %dict_find_should_store2730.i.epil, i32 %dict_find_next273346644668.i.unr, i32 %dict_find_next_result273146654667.i.unr
  br label %dict_find_after2711.i

dict_find_after2711.i:                            ; preds = %dict_find_body2710.i.epil, %dict_find_after2711.i.loopexit.unr-lcssa, %dict_find_after2494.i
  %dict_find_next_result27314665.lcssa.i = phi i32 [ -1, %dict_find_after2494.i ], [ %dict_find_next_result2731.i.lcssa.ph, %dict_find_after2711.i.loopexit.unr-lcssa ], [ %dict_find_next_result2731.i.epil, %dict_find_body2710.i.epil ]
  %dict_contains_found2735.not.not.i = icmp eq i32 %dict_find_next_result27314665.lcssa.i, -1
  %spec.select8 = select i1 %dict_contains_found2735.not.not.i, ptr @str.331, ptr @str.330
  %puts4567.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %spec.select8)
  %dict_length_ptr_base2922.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr2923.i = getelementptr inbounds i32, ptr %dict_length_ptr_base2922.i, i64 %47
  %dict_len2924.i = load i32, ptr %dict_length_ptr2923.i, align 4
  %dict_find_keep_going29314673.not.i = icmp eq i32 %dict_len2924.i, 0
  br i1 %dict_find_keep_going29314673.not.i, label %print_false2986.i, label %dict_find_body2928.lr.ph.i

dict_find_body2928.lr.ph.i:                       ; preds = %dict_find_after2711.i
  %dict_key_values_slot_base2935.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot2936.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base2935.i, i64 %47
  %dict_key_values_base2937.i = load ptr, ptr %dict_key_values_slot2936.i, align 8
  %dict_key_tags_slot_base2940.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot2941.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base2940.i, i64 %47
  %dict_key_tags_base2942.i = load ptr, ptr %dict_key_tags_slot2941.i, align 8
  %xtraiter70 = and i32 %dict_len2924.i, 1
  %75 = icmp eq i32 %dict_len2924.i, 1
  br i1 %75, label %dict_find_after2929.i.loopexit.unr-lcssa, label %dict_find_body2928.lr.ph.i.new

dict_find_body2928.lr.ph.i.new:                   ; preds = %dict_find_body2928.lr.ph.i
  %unroll_iter73 = and i32 %dict_len2924.i, -2
  br label %dict_find_body2928.i

dict_find_body2928.i:                             ; preds = %dict_find_body2928.i, %dict_find_body2928.lr.ph.i.new
  %dict_find_next295146714675.i = phi i32 [ 0, %dict_find_body2928.lr.ph.i.new ], [ %dict_find_next2951.i.1, %dict_find_body2928.i ]
  %dict_find_next_result294946724674.i = phi i32 [ -1, %dict_find_body2928.lr.ph.i.new ], [ %dict_find_next_result2949.i.1, %dict_find_body2928.i ]
  %niter74 = phi i32 [ 0, %dict_find_body2928.lr.ph.i.new ], [ %niter74.next.1, %dict_find_body2928.i ]
  %dict_find_not_found_yet2934.i = icmp eq i32 %dict_find_next_result294946724674.i, -1
  %76 = sext i32 %dict_find_next295146714675.i to i64
  %dict_key_value_ptr2938.i = getelementptr inbounds double, ptr %dict_key_values_base2937.i, i64 %76
  %dict_key_value2939.i = load double, ptr %dict_key_value_ptr2938.i, align 8
  %dict_key_tag_ptr2943.i = getelementptr inbounds i32, ptr %dict_key_tags_base2942.i, i64 %76
  %dict_key_tag2944.i = load i32, ptr %dict_key_tag_ptr2943.i, align 4
  %value_tag_eq2945.i = icmp eq i32 %dict_key_tag2944.i, 0
  %value_eq2946.i = fcmp oeq double %dict_key_value2939.i, 2.000000e+02
  %runtime_eq2947.i = and i1 %value_eq2946.i, %value_tag_eq2945.i
  %dict_find_should_store2948.i = and i1 %dict_find_not_found_yet2934.i, %runtime_eq2947.i
  %dict_find_next_result2949.i = select i1 %dict_find_should_store2948.i, i32 %dict_find_next295146714675.i, i32 %dict_find_next_result294946724674.i
  %dict_find_next2951.i = or disjoint i32 %dict_find_next295146714675.i, 1
  %dict_find_not_found_yet2934.i.1 = icmp eq i32 %dict_find_next_result2949.i, -1
  %77 = sext i32 %dict_find_next2951.i to i64
  %dict_key_value_ptr2938.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2937.i, i64 %77
  %dict_key_value2939.i.1 = load double, ptr %dict_key_value_ptr2938.i.1, align 8
  %dict_key_tag_ptr2943.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2942.i, i64 %77
  %dict_key_tag2944.i.1 = load i32, ptr %dict_key_tag_ptr2943.i.1, align 4
  %value_tag_eq2945.i.1 = icmp eq i32 %dict_key_tag2944.i.1, 0
  %value_eq2946.i.1 = fcmp oeq double %dict_key_value2939.i.1, 2.000000e+02
  %runtime_eq2947.i.1 = and i1 %value_eq2946.i.1, %value_tag_eq2945.i.1
  %dict_find_should_store2948.i.1 = and i1 %dict_find_not_found_yet2934.i.1, %runtime_eq2947.i.1
  %dict_find_next_result2949.i.1 = select i1 %dict_find_should_store2948.i.1, i32 %dict_find_next2951.i, i32 %dict_find_next_result2949.i
  %dict_find_next2951.i.1 = add nuw i32 %dict_find_next295146714675.i, 2
  %niter74.next.1 = add i32 %niter74, 2
  %niter74.ncmp.1.not = icmp eq i32 %niter74.next.1, %unroll_iter73
  br i1 %niter74.ncmp.1.not, label %dict_find_after2929.i.loopexit.unr-lcssa, label %dict_find_body2928.i

dict_find_after2929.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2928.i, %dict_find_body2928.lr.ph.i
  %dict_find_next_result2949.i.lcssa.ph = phi i32 [ undef, %dict_find_body2928.lr.ph.i ], [ %dict_find_next_result2949.i.1, %dict_find_body2928.i ]
  %dict_find_next295146714675.i.unr = phi i32 [ 0, %dict_find_body2928.lr.ph.i ], [ %dict_find_next2951.i.1, %dict_find_body2928.i ]
  %dict_find_next_result294946724674.i.unr = phi i32 [ -1, %dict_find_body2928.lr.ph.i ], [ %dict_find_next_result2949.i.1, %dict_find_body2928.i ]
  %lcmp.mod71.not = icmp eq i32 %xtraiter70, 0
  br i1 %lcmp.mod71.not, label %dict_find_after2929.i.loopexit, label %dict_find_body2928.i.epil

dict_find_body2928.i.epil:                        ; preds = %dict_find_after2929.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2934.i.epil = icmp eq i32 %dict_find_next_result294946724674.i.unr, -1
  %78 = sext i32 %dict_find_next295146714675.i.unr to i64
  %dict_key_value_ptr2938.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2937.i, i64 %78
  %dict_key_value2939.i.epil = load double, ptr %dict_key_value_ptr2938.i.epil, align 8
  %dict_key_tag_ptr2943.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2942.i, i64 %78
  %dict_key_tag2944.i.epil = load i32, ptr %dict_key_tag_ptr2943.i.epil, align 4
  %value_tag_eq2945.i.epil = icmp eq i32 %dict_key_tag2944.i.epil, 0
  %value_eq2946.i.epil = fcmp oeq double %dict_key_value2939.i.epil, 2.000000e+02
  %runtime_eq2947.i.epil = and i1 %value_eq2946.i.epil, %value_tag_eq2945.i.epil
  %dict_find_should_store2948.i.epil = and i1 %dict_find_not_found_yet2934.i.epil, %runtime_eq2947.i.epil
  %dict_find_next_result2949.i.epil = select i1 %dict_find_should_store2948.i.epil, i32 %dict_find_next295146714675.i.unr, i32 %dict_find_next_result294946724674.i.unr
  br label %dict_find_after2929.i.loopexit

dict_find_after2929.i.loopexit:                   ; preds = %dict_find_after2929.i.loopexit.unr-lcssa, %dict_find_body2928.i.epil
  %dict_find_next_result2949.i.lcssa = phi i32 [ %dict_find_next_result2949.i.lcssa.ph, %dict_find_after2929.i.loopexit.unr-lcssa ], [ %dict_find_next_result2949.i.epil, %dict_find_body2928.i.epil ]
  %79 = icmp eq i32 %dict_find_next_result2949.i.lcssa, -1
  br i1 %79, label %print_false2986.i, label %print_after2972.i

print_after2972.i:                                ; preds = %dict_find_after2929.i.loopexit, %print_false2986.i
  %str.326.sink = phi ptr [ @str.330, %print_false2986.i ], [ @str.331, %dict_find_after2929.i.loopexit ]
  %puts4569.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.326.sink)
  %list_length_ptr_base3138.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3139.i = getelementptr inbounds i32, ptr %list_length_ptr_base3138.i, i64 %2
  %list_len3140.i = load i32, ptr %list_length_ptr3139.i, align 4
  %list_count_keep_going31474680.not.i = icmp eq i32 %list_len3140.i, 0
  br i1 %list_count_keep_going31474680.not.i, label %b342.i, label %list_count_body3144.lr.ph.i

list_count_body3144.lr.ph.i:                      ; preds = %print_after2972.i
  %list_value_base_slot_base3150.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3151.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3150.i, i64 %2
  %list_value_base3152.i = load ptr, ptr %list_value_base_slot3151.i, align 8
  %list_tag_base_slot_base3154.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3155.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3154.i, i64 %2
  %list_tag_base3156.i = load ptr, ptr %list_tag_base_slot3155.i, align 8
  %xtraiter75 = and i32 %list_len3140.i, 1
  %80 = icmp eq i32 %list_len3140.i, 1
  br i1 %80, label %list_count_after3145.i.loopexit.unr-lcssa, label %list_count_body3144.lr.ph.i.new

list_count_body3144.lr.ph.i.new:                  ; preds = %list_count_body3144.lr.ph.i
  %unroll_iter78 = and i32 %list_len3140.i, -2
  br label %list_count_body3144.i

print_false2986.i:                                ; preds = %dict_find_after2711.i, %dict_find_after2929.i.loopexit
  br label %print_after2972.i

list_count_body3144.i:                            ; preds = %list_count_body3144.i, %list_count_body3144.lr.ph.i.new
  %list_count_next316746784682.i = phi i32 [ 0, %list_count_body3144.lr.ph.i.new ], [ %list_count_next3167.i.1, %list_count_body3144.i ]
  %list_count_next316546794681.i = phi double [ 0.000000e+00, %list_count_body3144.lr.ph.i.new ], [ %list_count_next3165.i.1, %list_count_body3144.i ]
  %niter79 = phi i32 [ 0, %list_count_body3144.lr.ph.i.new ], [ %niter79.next.1, %list_count_body3144.i ]
  %81 = sext i32 %list_count_next316746784682.i to i64
  %list_value_ptr3153.i = getelementptr inbounds double, ptr %list_value_base3152.i, i64 %81
  %list_tag_ptr3157.i = getelementptr inbounds i32, ptr %list_tag_base3156.i, i64 %81
  %list_value3158.i = load double, ptr %list_value_ptr3153.i, align 8
  %list_tag3159.i = load i32, ptr %list_tag_ptr3157.i, align 4
  %value_tag_eq3160.i = icmp eq i32 %list_tag3159.i, 0
  %value_eq3161.i = fcmp oeq double %list_value3158.i, 4.000000e+00
  %runtime_eq3162.i = and i1 %value_eq3161.i, %value_tag_eq3160.i
  %list_count_addend3164.i = uitofp i1 %runtime_eq3162.i to double
  %list_count_next3165.i = fadd double %list_count_next316546794681.i, %list_count_addend3164.i
  %list_count_next3167.i = or disjoint i32 %list_count_next316746784682.i, 1
  %82 = sext i32 %list_count_next3167.i to i64
  %list_value_ptr3153.i.1 = getelementptr inbounds double, ptr %list_value_base3152.i, i64 %82
  %list_tag_ptr3157.i.1 = getelementptr inbounds i32, ptr %list_tag_base3156.i, i64 %82
  %list_value3158.i.1 = load double, ptr %list_value_ptr3153.i.1, align 8
  %list_tag3159.i.1 = load i32, ptr %list_tag_ptr3157.i.1, align 4
  %value_tag_eq3160.i.1 = icmp eq i32 %list_tag3159.i.1, 0
  %value_eq3161.i.1 = fcmp oeq double %list_value3158.i.1, 4.000000e+00
  %runtime_eq3162.i.1 = and i1 %value_eq3161.i.1, %value_tag_eq3160.i.1
  %list_count_addend3164.i.1 = uitofp i1 %runtime_eq3162.i.1 to double
  %list_count_next3165.i.1 = fadd double %list_count_next3165.i, %list_count_addend3164.i.1
  %list_count_next3167.i.1 = add nuw i32 %list_count_next316746784682.i, 2
  %niter79.next.1 = add i32 %niter79, 2
  %niter79.ncmp.1.not = icmp eq i32 %niter79.next.1, %unroll_iter78
  br i1 %niter79.ncmp.1.not, label %list_count_after3145.i.loopexit.unr-lcssa, label %list_count_body3144.i

list_count_after3145.i.loopexit.unr-lcssa:        ; preds = %list_count_body3144.i, %list_count_body3144.lr.ph.i
  %list_count_next3165.i.lcssa.ph = phi double [ undef, %list_count_body3144.lr.ph.i ], [ %list_count_next3165.i.1, %list_count_body3144.i ]
  %list_count_next316746784682.i.unr = phi i32 [ 0, %list_count_body3144.lr.ph.i ], [ %list_count_next3167.i.1, %list_count_body3144.i ]
  %list_count_next316546794681.i.unr = phi double [ 0.000000e+00, %list_count_body3144.lr.ph.i ], [ %list_count_next3165.i.1, %list_count_body3144.i ]
  %lcmp.mod76.not = icmp eq i32 %xtraiter75, 0
  br i1 %lcmp.mod76.not, label %list_count_after3145.i.loopexit, label %list_count_body3144.i.epil

list_count_body3144.i.epil:                       ; preds = %list_count_after3145.i.loopexit.unr-lcssa
  %83 = sext i32 %list_count_next316746784682.i.unr to i64
  %list_value_ptr3153.i.epil = getelementptr inbounds double, ptr %list_value_base3152.i, i64 %83
  %list_tag_ptr3157.i.epil = getelementptr inbounds i32, ptr %list_tag_base3156.i, i64 %83
  %list_value3158.i.epil = load double, ptr %list_value_ptr3153.i.epil, align 8
  %list_tag3159.i.epil = load i32, ptr %list_tag_ptr3157.i.epil, align 4
  %value_tag_eq3160.i.epil = icmp eq i32 %list_tag3159.i.epil, 0
  %value_eq3161.i.epil = fcmp oeq double %list_value3158.i.epil, 4.000000e+00
  %runtime_eq3162.i.epil = and i1 %value_eq3161.i.epil, %value_tag_eq3160.i.epil
  %list_count_addend3164.i.epil = uitofp i1 %runtime_eq3162.i.epil to double
  %list_count_next3165.i.epil = fadd double %list_count_next316546794681.i.unr, %list_count_addend3164.i.epil
  br label %list_count_after3145.i.loopexit

list_count_after3145.i.loopexit:                  ; preds = %list_count_after3145.i.loopexit.unr-lcssa, %list_count_body3144.i.epil
  %list_count_next3165.i.lcssa = phi double [ %list_count_next3165.i.lcssa.ph, %list_count_after3145.i.loopexit.unr-lcssa ], [ %list_count_next3165.i.epil, %list_count_body3144.i.epil ]
  %84 = fcmp ueq double %list_count_next3165.i.lcssa, 0.000000e+00
  br i1 %84, label %b342.i, label %b320.i

list_count_body3370.i:                            ; preds = %list_count_body3370.i, %list_count_body3370.lr.ph.i.new
  %list_count_next339346854689.i = phi i32 [ 0, %list_count_body3370.lr.ph.i.new ], [ %list_count_next3393.i.1, %list_count_body3370.i ]
  %list_count_next339146864688.i = phi double [ 0.000000e+00, %list_count_body3370.lr.ph.i.new ], [ %list_count_next3391.i.1, %list_count_body3370.i ]
  %niter84 = phi i32 [ 0, %list_count_body3370.lr.ph.i.new ], [ %niter84.next.1, %list_count_body3370.i ]
  %85 = sext i32 %list_count_next339346854689.i to i64
  %list_value_ptr3379.i = getelementptr inbounds double, ptr %list_value_base3378.i, i64 %85
  %list_tag_ptr3383.i = getelementptr inbounds i32, ptr %list_tag_base3382.i, i64 %85
  %list_value3384.i = load double, ptr %list_value_ptr3379.i, align 8
  %list_tag3385.i = load i32, ptr %list_tag_ptr3383.i, align 4
  %value_tag_eq3386.i = icmp eq i32 %list_tag3385.i, 0
  %value_eq3387.i = fcmp oeq double %list_value3384.i, 9.900000e+01
  %runtime_eq3388.i = and i1 %value_eq3387.i, %value_tag_eq3386.i
  %list_count_addend3390.i = uitofp i1 %runtime_eq3388.i to double
  %list_count_next3391.i = fadd double %list_count_next339146864688.i, %list_count_addend3390.i
  %list_count_next3393.i = or disjoint i32 %list_count_next339346854689.i, 1
  %86 = sext i32 %list_count_next3393.i to i64
  %list_value_ptr3379.i.1 = getelementptr inbounds double, ptr %list_value_base3378.i, i64 %86
  %list_tag_ptr3383.i.1 = getelementptr inbounds i32, ptr %list_tag_base3382.i, i64 %86
  %list_value3384.i.1 = load double, ptr %list_value_ptr3379.i.1, align 8
  %list_tag3385.i.1 = load i32, ptr %list_tag_ptr3383.i.1, align 4
  %value_tag_eq3386.i.1 = icmp eq i32 %list_tag3385.i.1, 0
  %value_eq3387.i.1 = fcmp oeq double %list_value3384.i.1, 9.900000e+01
  %runtime_eq3388.i.1 = and i1 %value_eq3387.i.1, %value_tag_eq3386.i.1
  %list_count_addend3390.i.1 = uitofp i1 %runtime_eq3388.i.1 to double
  %list_count_next3391.i.1 = fadd double %list_count_next3391.i, %list_count_addend3390.i.1
  %list_count_next3393.i.1 = add nuw i32 %list_count_next339346854689.i, 2
  %niter84.next.1 = add i32 %niter84, 2
  %niter84.ncmp.1.not = icmp eq i32 %niter84.next.1, %unroll_iter83
  br i1 %niter84.ncmp.1.not, label %list_count_after3371.loopexit.i.unr-lcssa, label %list_count_body3370.i

list_count_after3371.loopexit.i.unr-lcssa:        ; preds = %list_count_body3370.i, %list_count_body3370.lr.ph.i
  %list_count_next3391.i.lcssa.ph = phi double [ undef, %list_count_body3370.lr.ph.i ], [ %list_count_next3391.i.1, %list_count_body3370.i ]
  %list_count_next339346854689.i.unr = phi i32 [ 0, %list_count_body3370.lr.ph.i ], [ %list_count_next3393.i.1, %list_count_body3370.i ]
  %list_count_next339146864688.i.unr = phi double [ 0.000000e+00, %list_count_body3370.lr.ph.i ], [ %list_count_next3391.i.1, %list_count_body3370.i ]
  %lcmp.mod81.not = icmp eq i32 %xtraiter80, 0
  br i1 %lcmp.mod81.not, label %list_count_after3371.loopexit.i, label %list_count_body3370.i.epil

list_count_body3370.i.epil:                       ; preds = %list_count_after3371.loopexit.i.unr-lcssa
  %87 = sext i32 %list_count_next339346854689.i.unr to i64
  %list_value_ptr3379.i.epil = getelementptr inbounds double, ptr %list_value_base3378.i, i64 %87
  %list_tag_ptr3383.i.epil = getelementptr inbounds i32, ptr %list_tag_base3382.i, i64 %87
  %list_value3384.i.epil = load double, ptr %list_value_ptr3379.i.epil, align 8
  %list_tag3385.i.epil = load i32, ptr %list_tag_ptr3383.i.epil, align 4
  %value_tag_eq3386.i.epil = icmp eq i32 %list_tag3385.i.epil, 0
  %value_eq3387.i.epil = fcmp oeq double %list_value3384.i.epil, 9.900000e+01
  %runtime_eq3388.i.epil = and i1 %value_eq3387.i.epil, %value_tag_eq3386.i.epil
  %list_count_addend3390.i.epil = uitofp i1 %runtime_eq3388.i.epil to double
  %list_count_next3391.i.epil = fadd double %list_count_next339146864688.i.unr, %list_count_addend3390.i.epil
  br label %list_count_after3371.loopexit.i

list_count_after3371.loopexit.i:                  ; preds = %list_count_after3371.loopexit.i.unr-lcssa, %list_count_body3370.i.epil
  %list_count_next3391.i.lcssa = phi double [ %list_count_next3391.i.lcssa.ph, %list_count_after3371.loopexit.i.unr-lcssa ], [ %list_count_next3391.i.epil, %list_count_body3370.i.epil ]
  %88 = fcmp ueq double %list_count_next3391.i.lcssa, 0.000000e+00
  br i1 %88, label %b350.i, label %for398_yield.lr.ph.i

for398_yield.i:                                   ; preds = %list_count_after3655.i, %for398_yield.lr.ph.i
  %present_num.04702.i = phi double [ 0.000000e+00, %for398_yield.lr.ph.i ], [ %present_num.1.i, %list_count_after3655.i ]
  %iter_next46994701.int.i = phi i32 [ 0, %for398_yield.lr.ph.i ], [ %iter_next.int.i, %list_count_after3655.i ]
  %indvar.conv.i = sitofp i32 %iter_next46994701.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter_next46994701.int.i, 1
  br i1 %list_count_keep_going36574694.not.i, label %list_count_after3655.i, label %list_count_body3654.lr.ph.i

list_count_body3654.lr.ph.i:                      ; preds = %for398_yield.i
  %list_value_base3662.i = load ptr, ptr %list_value_base_slot3661.i, align 8
  %list_tag_base3666.i = load ptr, ptr %list_tag_base_slot3665.i, align 8
  br i1 %1, label %list_count_after3655.i.loopexit.unr-lcssa, label %list_count_body3654.i

list_count_body3654.i:                            ; preds = %list_count_body3654.lr.ph.i, %list_count_body3654.i
  %list_count_next367746924696.i = phi i32 [ %list_count_next3677.i.1, %list_count_body3654.i ], [ 0, %list_count_body3654.lr.ph.i ]
  %list_count_next367546934695.i = phi double [ %list_count_next3675.i.1, %list_count_body3654.i ], [ 0.000000e+00, %list_count_body3654.lr.ph.i ]
  %niter89 = phi i32 [ %niter89.next.1, %list_count_body3654.i ], [ 0, %list_count_body3654.lr.ph.i ]
  %89 = sext i32 %list_count_next367746924696.i to i64
  %list_value_ptr3663.i = getelementptr inbounds double, ptr %list_value_base3662.i, i64 %89
  %list_tag_ptr3667.i = getelementptr inbounds i32, ptr %list_tag_base3666.i, i64 %89
  %list_value3668.i = load double, ptr %list_value_ptr3663.i, align 8
  %list_tag3669.i = load i32, ptr %list_tag_ptr3667.i, align 4
  %value_tag_eq3670.i = icmp eq i32 %list_tag3669.i, 0
  %value_eq3671.i = fcmp oeq double %list_value3668.i, %indvar.conv.i
  %runtime_eq3672.i = and i1 %value_eq3671.i, %value_tag_eq3670.i
  %list_count_addend3674.i = uitofp i1 %runtime_eq3672.i to double
  %list_count_next3675.i = fadd double %list_count_next367546934695.i, %list_count_addend3674.i
  %list_count_next3677.i = or disjoint i32 %list_count_next367746924696.i, 1
  %90 = sext i32 %list_count_next3677.i to i64
  %list_value_ptr3663.i.1 = getelementptr inbounds double, ptr %list_value_base3662.i, i64 %90
  %list_tag_ptr3667.i.1 = getelementptr inbounds i32, ptr %list_tag_base3666.i, i64 %90
  %list_value3668.i.1 = load double, ptr %list_value_ptr3663.i.1, align 8
  %list_tag3669.i.1 = load i32, ptr %list_tag_ptr3667.i.1, align 4
  %value_tag_eq3670.i.1 = icmp eq i32 %list_tag3669.i.1, 0
  %value_eq3671.i.1 = fcmp oeq double %list_value3668.i.1, %indvar.conv.i
  %runtime_eq3672.i.1 = and i1 %value_eq3671.i.1, %value_tag_eq3670.i.1
  %list_count_addend3674.i.1 = uitofp i1 %runtime_eq3672.i.1 to double
  %list_count_next3675.i.1 = fadd double %list_count_next3675.i, %list_count_addend3674.i.1
  %list_count_next3677.i.1 = add nuw i32 %list_count_next367746924696.i, 2
  %niter89.next.1 = add i32 %niter89, 2
  %niter89.ncmp.1.not = icmp eq i32 %niter89.next.1, %unroll_iter88
  br i1 %niter89.ncmp.1.not, label %list_count_after3655.i.loopexit.unr-lcssa, label %list_count_body3654.i

list_count_after3655.i.loopexit.unr-lcssa:        ; preds = %list_count_body3654.i, %list_count_body3654.lr.ph.i
  %list_count_next3675.i.lcssa.ph = phi double [ undef, %list_count_body3654.lr.ph.i ], [ %list_count_next3675.i.1, %list_count_body3654.i ]
  %list_count_next367746924696.i.unr = phi i32 [ 0, %list_count_body3654.lr.ph.i ], [ %list_count_next3677.i.1, %list_count_body3654.i ]
  %list_count_next367546934695.i.unr = phi double [ 0.000000e+00, %list_count_body3654.lr.ph.i ], [ %list_count_next3675.i.1, %list_count_body3654.i ]
  br i1 %lcmp.mod86.not, label %list_count_after3655.i, label %list_count_body3654.i.epil

list_count_body3654.i.epil:                       ; preds = %list_count_after3655.i.loopexit.unr-lcssa
  %91 = sext i32 %list_count_next367746924696.i.unr to i64
  %list_value_ptr3663.i.epil = getelementptr inbounds double, ptr %list_value_base3662.i, i64 %91
  %list_tag_ptr3667.i.epil = getelementptr inbounds i32, ptr %list_tag_base3666.i, i64 %91
  %list_value3668.i.epil = load double, ptr %list_value_ptr3663.i.epil, align 8
  %list_tag3669.i.epil = load i32, ptr %list_tag_ptr3667.i.epil, align 4
  %value_tag_eq3670.i.epil = icmp eq i32 %list_tag3669.i.epil, 0
  %value_eq3671.i.epil = fcmp oeq double %list_value3668.i.epil, %indvar.conv.i
  %runtime_eq3672.i.epil = and i1 %value_eq3671.i.epil, %value_tag_eq3670.i.epil
  %list_count_addend3674.i.epil = uitofp i1 %runtime_eq3672.i.epil to double
  %list_count_next3675.i.epil = fadd double %list_count_next367546934695.i.unr, %list_count_addend3674.i.epil
  br label %list_count_after3655.i

list_count_after3655.i:                           ; preds = %list_count_body3654.i.epil, %list_count_after3655.i.loopexit.unr-lcssa, %for398_yield.i
  %list_count_next36754693.lcssa.i = phi double [ 0.000000e+00, %for398_yield.i ], [ %list_count_next3675.i.lcssa.ph, %list_count_after3655.i.loopexit.unr-lcssa ], [ %list_count_next3675.i.epil, %list_count_body3654.i.epil ]
  %seq_contains3679.i = fcmp one double %list_count_next36754693.lcssa.i, 0.000000e+00
  %fadd.i = fadd double %present_num.04702.i, 1.000000e+00
  %present_num.1.i = select i1 %seq_contains3679.i, double %fadd.i, double %present_num.04702.i
  %iter_has_next_pos.i = icmp ult i32 %iter_next46994701.int.i, 7
  br i1 %iter_has_next_pos.i, label %for398_yield.i, label %b422.i

list_table_grow3887.i:                            ; preds = %b422.i
  %list_table_is_empty3889.i = icmp eq i32 %list_table_capacity3885.i, 0
  %list_table_doubled3890.i = shl i32 %list_table_capacity3885.i, 1
  %list_table_new_capacity3891.i = select i1 %list_table_is_empty3889.i, i32 256, i32 %list_table_doubled3890.i
  %list_table_ptr_bytes3892.i = shl i32 %list_table_new_capacity3891.i, 3
  %list_table_i32_bytes3893.i = shl i32 %list_table_new_capacity3891.i, 2
  %list_table_old3894.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3895.i = tail call ptr @realloc(ptr %list_table_old3894.i, i32 %list_table_ptr_bytes3892.i)
  store ptr %list_table_new3895.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3896.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3897.i = tail call ptr @realloc(ptr %list_table_old3896.i, i32 %list_table_ptr_bytes3892.i)
  store ptr %list_table_new3897.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3898.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3899.i = tail call ptr @realloc(ptr %list_table_old3898.i, i32 %list_table_i32_bytes3893.i)
  store ptr %list_table_new3899.i, ptr @pyib_list_lengths, align 8
  %list_table_old3900.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3901.i = tail call ptr @realloc(ptr %list_table_old3900.i, i32 %list_table_i32_bytes3893.i)
  store ptr %list_table_new3901.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3891.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3888.i

list_table_grow_after3888.i:                      ; preds = %list_table_grow3887.i, %b422.i
  %list_length_ptr_base3902.i = load ptr, ptr @pyib_list_lengths, align 8
  %92 = sext i32 %list_id3883.i to i64
  %list_length_ptr3903.i = getelementptr inbounds i32, ptr %list_length_ptr_base3902.i, i64 %92
  store i32 0, ptr %list_length_ptr3903.i, align 4
  %list_capacity_ptr_base3904.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3905.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3904.i, i64 %92
  store i32 8, ptr %list_capacity_ptr3905.i, align 4
  %list_values_alloc3906.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc3907.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3908.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3909.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3908.i, i64 %92
  %list_tag_base_slot_base3910.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3911.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3910.i, i64 %92
  store ptr %list_values_alloc3906.i, ptr %list_value_base_slot3909.i, align 8
  store ptr %list_tags_alloc3907.i, ptr %list_tag_base_slot3911.i, align 8
  %list_length_ptr_base3946.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3947.i = getelementptr inbounds i32, ptr %list_length_ptr_base3946.i, i64 %92
  %list_len3948.i = load i32, ptr %list_length_ptr3947.i, align 4
  %list_count_keep_going39554707.not.i = icmp eq i32 %list_len3948.i, 0
  br i1 %list_count_keep_going39554707.not.i, label %print_false4010.i, label %list_count_body3952.lr.ph.i

list_count_body3952.lr.ph.i:                      ; preds = %list_table_grow_after3888.i
  %list_value_base3960.i = load ptr, ptr %list_value_base_slot3909.i, align 8
  %xtraiter90 = and i32 %list_len3948.i, 1
  %93 = icmp eq i32 %list_len3948.i, 1
  br i1 %93, label %list_count_after3953.loopexit.i.unr-lcssa, label %list_count_body3952.lr.ph.i.new

list_count_body3952.lr.ph.i.new:                  ; preds = %list_count_body3952.lr.ph.i
  %unroll_iter93 = and i32 %list_len3948.i, -2
  br label %list_count_body3952.i

list_count_body3952.i:                            ; preds = %list_count_body3952.i, %list_count_body3952.lr.ph.i.new
  %list_count_next397547054709.i = phi i32 [ 0, %list_count_body3952.lr.ph.i.new ], [ %list_count_next3975.i.1, %list_count_body3952.i ]
  %list_count_next397347064708.i = phi double [ 0.000000e+00, %list_count_body3952.lr.ph.i.new ], [ %list_count_next3973.i.1, %list_count_body3952.i ]
  %niter94 = phi i32 [ 0, %list_count_body3952.lr.ph.i.new ], [ %niter94.next.1, %list_count_body3952.i ]
  %94 = sext i32 %list_count_next397547054709.i to i64
  %list_value_ptr3961.i = getelementptr inbounds double, ptr %list_value_base3960.i, i64 %94
  %list_tag_ptr3965.i = getelementptr inbounds i32, ptr %list_tags_alloc3907.i, i64 %94
  %list_value3966.i = load double, ptr %list_value_ptr3961.i, align 8
  %list_tag3967.i = load i32, ptr %list_tag_ptr3965.i, align 4
  %value_tag_eq3968.i = icmp eq i32 %list_tag3967.i, 0
  %value_eq3969.i = fcmp oeq double %list_value3966.i, 1.000000e+00
  %runtime_eq3970.i = and i1 %value_eq3969.i, %value_tag_eq3968.i
  %list_count_addend3972.i = uitofp i1 %runtime_eq3970.i to double
  %list_count_next3973.i = fadd double %list_count_next397347064708.i, %list_count_addend3972.i
  %list_count_next3975.i = or disjoint i32 %list_count_next397547054709.i, 1
  %95 = sext i32 %list_count_next3975.i to i64
  %list_value_ptr3961.i.1 = getelementptr inbounds double, ptr %list_value_base3960.i, i64 %95
  %list_tag_ptr3965.i.1 = getelementptr inbounds i32, ptr %list_tags_alloc3907.i, i64 %95
  %list_value3966.i.1 = load double, ptr %list_value_ptr3961.i.1, align 8
  %list_tag3967.i.1 = load i32, ptr %list_tag_ptr3965.i.1, align 4
  %value_tag_eq3968.i.1 = icmp eq i32 %list_tag3967.i.1, 0
  %value_eq3969.i.1 = fcmp oeq double %list_value3966.i.1, 1.000000e+00
  %runtime_eq3970.i.1 = and i1 %value_eq3969.i.1, %value_tag_eq3968.i.1
  %list_count_addend3972.i.1 = uitofp i1 %runtime_eq3970.i.1 to double
  %list_count_next3973.i.1 = fadd double %list_count_next3973.i, %list_count_addend3972.i.1
  %list_count_next3975.i.1 = add nuw i32 %list_count_next397547054709.i, 2
  %niter94.next.1 = add i32 %niter94, 2
  %niter94.ncmp.1.not = icmp eq i32 %niter94.next.1, %unroll_iter93
  br i1 %niter94.ncmp.1.not, label %list_count_after3953.loopexit.i.unr-lcssa, label %list_count_body3952.i

list_count_after3953.loopexit.i.unr-lcssa:        ; preds = %list_count_body3952.i, %list_count_body3952.lr.ph.i
  %list_count_next3973.i.lcssa.ph = phi double [ undef, %list_count_body3952.lr.ph.i ], [ %list_count_next3973.i.1, %list_count_body3952.i ]
  %list_count_next397547054709.i.unr = phi i32 [ 0, %list_count_body3952.lr.ph.i ], [ %list_count_next3975.i.1, %list_count_body3952.i ]
  %list_count_next397347064708.i.unr = phi double [ 0.000000e+00, %list_count_body3952.lr.ph.i ], [ %list_count_next3973.i.1, %list_count_body3952.i ]
  %lcmp.mod91.not = icmp eq i32 %xtraiter90, 0
  br i1 %lcmp.mod91.not, label %list_count_after3953.loopexit.i, label %list_count_body3952.i.epil

list_count_body3952.i.epil:                       ; preds = %list_count_after3953.loopexit.i.unr-lcssa
  %96 = sext i32 %list_count_next397547054709.i.unr to i64
  %list_value_ptr3961.i.epil = getelementptr inbounds double, ptr %list_value_base3960.i, i64 %96
  %list_tag_ptr3965.i.epil = getelementptr inbounds i32, ptr %list_tags_alloc3907.i, i64 %96
  %list_value3966.i.epil = load double, ptr %list_value_ptr3961.i.epil, align 8
  %list_tag3967.i.epil = load i32, ptr %list_tag_ptr3965.i.epil, align 4
  %value_tag_eq3968.i.epil = icmp eq i32 %list_tag3967.i.epil, 0
  %value_eq3969.i.epil = fcmp oeq double %list_value3966.i.epil, 1.000000e+00
  %runtime_eq3970.i.epil = and i1 %value_eq3969.i.epil, %value_tag_eq3968.i.epil
  %list_count_addend3972.i.epil = uitofp i1 %runtime_eq3970.i.epil to double
  %list_count_next3973.i.epil = fadd double %list_count_next397347064708.i.unr, %list_count_addend3972.i.epil
  br label %list_count_after3953.loopexit.i

list_count_after3953.loopexit.i:                  ; preds = %list_count_after3953.loopexit.i.unr-lcssa, %list_count_body3952.i.epil
  %list_count_next3973.i.lcssa = phi double [ %list_count_next3973.i.lcssa.ph, %list_count_after3953.loopexit.i.unr-lcssa ], [ %list_count_next3973.i.epil, %list_count_body3952.i.epil ]
  %97 = fcmp ueq double %list_count_next3973.i.lcssa, 0.000000e+00
  br i1 %97, label %print_false4010.i, label %print_after3996.i

print_after3996.i:                                ; preds = %list_count_after3953.loopexit.i, %print_false4010.i
  %str.328.sink = phi ptr [ @str.330, %print_false4010.i ], [ @str.331, %list_count_after3953.loopexit.i ]
  %puts4573.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.328.sink)
  %list_length_ptr_base4162.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr4163.i = getelementptr inbounds i32, ptr %list_length_ptr_base4162.i, i64 %92
  %list_len4164.i = load i32, ptr %list_length_ptr4163.i, align 4
  %list_count_keep_going41714714.not.i = icmp eq i32 %list_len4164.i, 0
  br i1 %list_count_keep_going41714714.not.i, label %py_main.exit, label %list_count_body4168.lr.ph.i

list_count_body4168.lr.ph.i:                      ; preds = %print_after3996.i
  %list_value_base_slot_base4174.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot4175.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base4174.i, i64 %92
  %list_value_base4176.i = load ptr, ptr %list_value_base_slot4175.i, align 8
  %list_tag_base_slot_base4178.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot4179.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base4178.i, i64 %92
  %list_tag_base4180.i = load ptr, ptr %list_tag_base_slot4179.i, align 8
  %xtraiter95 = and i32 %list_len4164.i, 1
  %98 = icmp eq i32 %list_len4164.i, 1
  br i1 %98, label %list_count_after4169.loopexit.i.unr-lcssa, label %list_count_body4168.lr.ph.i.new

list_count_body4168.lr.ph.i.new:                  ; preds = %list_count_body4168.lr.ph.i
  %unroll_iter98 = and i32 %list_len4164.i, -2
  br label %list_count_body4168.i

print_false4010.i:                                ; preds = %list_count_after3953.loopexit.i, %list_table_grow_after3888.i
  br label %print_after3996.i

list_count_body4168.i:                            ; preds = %list_count_body4168.i, %list_count_body4168.lr.ph.i.new
  %list_count_next419147124716.i = phi i32 [ 0, %list_count_body4168.lr.ph.i.new ], [ %list_count_next4191.i.1, %list_count_body4168.i ]
  %list_count_next418947134715.i = phi double [ 0.000000e+00, %list_count_body4168.lr.ph.i.new ], [ %list_count_next4189.i.1, %list_count_body4168.i ]
  %niter99 = phi i32 [ 0, %list_count_body4168.lr.ph.i.new ], [ %niter99.next.1, %list_count_body4168.i ]
  %99 = sext i32 %list_count_next419147124716.i to i64
  %list_value_ptr4177.i = getelementptr inbounds double, ptr %list_value_base4176.i, i64 %99
  %list_tag_ptr4181.i = getelementptr inbounds i32, ptr %list_tag_base4180.i, i64 %99
  %list_value4182.i = load double, ptr %list_value_ptr4177.i, align 8
  %list_tag4183.i = load i32, ptr %list_tag_ptr4181.i, align 4
  %value_tag_eq4184.i = icmp eq i32 %list_tag4183.i, 0
  %value_eq4185.i = fcmp oeq double %list_value4182.i, 1.000000e+00
  %runtime_eq4186.i = and i1 %value_eq4185.i, %value_tag_eq4184.i
  %list_count_addend4188.i = uitofp i1 %runtime_eq4186.i to double
  %list_count_next4189.i = fadd double %list_count_next418947134715.i, %list_count_addend4188.i
  %list_count_next4191.i = or disjoint i32 %list_count_next419147124716.i, 1
  %100 = sext i32 %list_count_next4191.i to i64
  %list_value_ptr4177.i.1 = getelementptr inbounds double, ptr %list_value_base4176.i, i64 %100
  %list_tag_ptr4181.i.1 = getelementptr inbounds i32, ptr %list_tag_base4180.i, i64 %100
  %list_value4182.i.1 = load double, ptr %list_value_ptr4177.i.1, align 8
  %list_tag4183.i.1 = load i32, ptr %list_tag_ptr4181.i.1, align 4
  %value_tag_eq4184.i.1 = icmp eq i32 %list_tag4183.i.1, 0
  %value_eq4185.i.1 = fcmp oeq double %list_value4182.i.1, 1.000000e+00
  %runtime_eq4186.i.1 = and i1 %value_eq4185.i.1, %value_tag_eq4184.i.1
  %list_count_addend4188.i.1 = uitofp i1 %runtime_eq4186.i.1 to double
  %list_count_next4189.i.1 = fadd double %list_count_next4189.i, %list_count_addend4188.i.1
  %list_count_next4191.i.1 = add nuw i32 %list_count_next419147124716.i, 2
  %niter99.next.1 = add i32 %niter99, 2
  %niter99.ncmp.1.not = icmp eq i32 %niter99.next.1, %unroll_iter98
  br i1 %niter99.ncmp.1.not, label %list_count_after4169.loopexit.i.unr-lcssa, label %list_count_body4168.i

list_count_after4169.loopexit.i.unr-lcssa:        ; preds = %list_count_body4168.i, %list_count_body4168.lr.ph.i
  %list_count_next4189.i.lcssa.ph = phi double [ undef, %list_count_body4168.lr.ph.i ], [ %list_count_next4189.i.1, %list_count_body4168.i ]
  %list_count_next419147124716.i.unr = phi i32 [ 0, %list_count_body4168.lr.ph.i ], [ %list_count_next4191.i.1, %list_count_body4168.i ]
  %list_count_next418947134715.i.unr = phi double [ 0.000000e+00, %list_count_body4168.lr.ph.i ], [ %list_count_next4189.i.1, %list_count_body4168.i ]
  %lcmp.mod96.not = icmp eq i32 %xtraiter95, 0
  br i1 %lcmp.mod96.not, label %list_count_after4169.loopexit.i, label %list_count_body4168.i.epil

list_count_body4168.i.epil:                       ; preds = %list_count_after4169.loopexit.i.unr-lcssa
  %101 = sext i32 %list_count_next419147124716.i.unr to i64
  %list_value_ptr4177.i.epil = getelementptr inbounds double, ptr %list_value_base4176.i, i64 %101
  %list_tag_ptr4181.i.epil = getelementptr inbounds i32, ptr %list_tag_base4180.i, i64 %101
  %list_value4182.i.epil = load double, ptr %list_value_ptr4177.i.epil, align 8
  %list_tag4183.i.epil = load i32, ptr %list_tag_ptr4181.i.epil, align 4
  %value_tag_eq4184.i.epil = icmp eq i32 %list_tag4183.i.epil, 0
  %value_eq4185.i.epil = fcmp oeq double %list_value4182.i.epil, 1.000000e+00
  %runtime_eq4186.i.epil = and i1 %value_eq4185.i.epil, %value_tag_eq4184.i.epil
  %list_count_addend4188.i.epil = uitofp i1 %runtime_eq4186.i.epil to double
  %list_count_next4189.i.epil = fadd double %list_count_next418947134715.i.unr, %list_count_addend4188.i.epil
  br label %list_count_after4169.loopexit.i

list_count_after4169.loopexit.i:                  ; preds = %list_count_after4169.loopexit.i.unr-lcssa, %list_count_body4168.i.epil
  %list_count_next4189.i.lcssa = phi double [ %list_count_next4189.i.lcssa.ph, %list_count_after4169.loopexit.i.unr-lcssa ], [ %list_count_next4189.i.epil, %list_count_body4168.i.epil ]
  %102 = fcmp ueq double %list_count_next4189.i.lcssa, 0.000000e+00
  br i1 %102, label %py_main.exit, label %print_false4227.i

print_false4227.i:                                ; preds = %list_count_after4169.loopexit.i
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_after3996.i, %list_count_after4169.loopexit.i, %print_false4227.i
  %str.331.sink = phi ptr [ @str.330, %print_false4227.i ], [ @str.331, %list_count_after4169.loopexit.i ], [ @str.331, %print_after3996.i ]
  %puts4576.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %str.331.sink)
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
