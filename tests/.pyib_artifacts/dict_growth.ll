; ModuleID = 'pyib'
source_filename = "pyib"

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
@dict_comma.77 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.79 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.80 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.82 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.91 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.92 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.93 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 16)
  %string_lengths_alloc = tail call ptr @malloc(i32 8)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str.93, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str.92, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 5, ptr %string_init_len_slot2, align 4
  %dict_id.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id.i = add i32 %dict_id.i, 1
  store i32 %next_dict_id.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not.i = icmp ult i32 %dict_id.i, %dict_table_capacity.i
  br i1 %dict_table_needs_growth.not.i, label %dict_table_grow_after.i, label %dict_table_grow.i

b30.i:                                            ; preds = %dict_grow_after.i
  %dict_length_ptr_base158.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr159.i = getelementptr inbounds i32, ptr %dict_length_ptr_base158.i, i64 %0
  %dict_len160.i = load i32, ptr %dict_length_ptr159.i, align 4
  %len_f64.i = uitofp i32 %dict_len160.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.82, double %len_f64.i)
  %dict_length_ptr_base260.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr261.i = getelementptr inbounds i32, ptr %dict_length_ptr_base260.i, i64 %0
  %dict_len262.i = load i32, ptr %dict_length_ptr261.i, align 4
  %dict_find_keep_going2691235.not.i = icmp eq i32 %dict_len262.i, 0
  br i1 %dict_find_keep_going2691235.not.i, label %dict_find_after267.i, label %dict_find_body266.lr.ph.i

dict_find_body266.lr.ph.i:                        ; preds = %b30.i
  %dict_key_values_slot_base273.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot274.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base273.i, i64 %0
  %dict_key_values_base275.i = load ptr, ptr %dict_key_values_slot274.i, align 8
  %dict_key_tags_slot_base278.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot279.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base278.i, i64 %0
  %dict_key_tags_base280.i = load ptr, ptr %dict_key_tags_slot279.i, align 8
  br label %dict_find_body266.i

dict_table_grow.i:                                ; preds = %entry
  %dict_table_is_empty.i = icmp eq i32 %dict_table_capacity.i, 0
  %dict_table_doubled.i = shl i32 %dict_table_capacity.i, 1
  %dict_table_new_capacity.i = select i1 %dict_table_is_empty.i, i32 256, i32 %dict_table_doubled.i
  %dict_table_ptr_bytes.i = shl i32 %dict_table_new_capacity.i, 3
  %dict_table_i32_bytes.i = shl i32 %dict_table_new_capacity.i, 2
  %dict_table_old.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new.i = tail call ptr @realloc(ptr %dict_table_old.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new.i, ptr @pyib_dict_key_values, align 8
  %dict_table_old1.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new2.i = tail call ptr @realloc(ptr %dict_table_old1.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new2.i, ptr @pyib_dict_key_tags, align 8
  %dict_table_old3.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new4.i = tail call ptr @realloc(ptr %dict_table_old3.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new4.i, ptr @pyib_dict_values, align 8
  %dict_table_old5.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new6.i = tail call ptr @realloc(ptr %dict_table_old5.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new6.i, ptr @pyib_dict_value_tags, align 8
  %dict_table_old7.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new8.i = tail call ptr @realloc(ptr %dict_table_old7.i, i32 %dict_table_i32_bytes.i)
  store ptr %dict_table_new8.i, ptr @pyib_dict_lengths, align 8
  %dict_table_old9.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new10.i = tail call ptr @realloc(ptr %dict_table_old9.i, i32 %dict_table_i32_bytes.i)
  store ptr %dict_table_new10.i, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity.i, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after.i

dict_table_grow_after.i:                          ; preds = %dict_table_grow.i, %entry
  %dict_length_ptr_base.i = load ptr, ptr @pyib_dict_lengths, align 8
  %0 = sext i32 %dict_id.i to i64
  %dict_length_ptr.i = getelementptr inbounds i32, ptr %dict_length_ptr_base.i, i64 %0
  store i32 0, ptr %dict_length_ptr.i, align 4
  %dict_capacity_ptr_base.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base.i, i64 %0
  store i32 8, ptr %dict_capacity_ptr.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base.i, i64 %0
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot_base.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base.i, i64 %0
  store ptr %dict_key_tags_alloc.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot_base.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot.i = getelementptr inbounds ptr, ptr %dict_values_slot_base.i, i64 %0
  store ptr %dict_values_alloc.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot_base.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base.i, i64 %0
  store ptr %dict_value_tags_alloc.i, ptr %dict_value_tags_slot.i, align 8
  br label %for12_yield.i

for12_yield.i:                                    ; preds = %dict_grow_after.i, %dict_table_grow_after.i
  %iter_next12291231.i = phi double [ %iter_next.i, %dict_grow_after.i ], [ 0.000000e+00, %dict_table_grow_after.i ]
  %iter_next.i = fadd double %iter_next12291231.i, 1.000000e+00
  %dict_length_ptr_base111.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr112.i = getelementptr inbounds i32, ptr %dict_length_ptr_base111.i, i64 %0
  %dict_len.i = load i32, ptr %dict_length_ptr112.i, align 4
  %dict_find_keep_going1225.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going1225.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %for12_yield.i
  %dict_key_values_slot_base114.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot115.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base114.i, i64 %0
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot115.i, align 8
  %dict_key_tags_slot_base116.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot117.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base116.i, i64 %0
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot117.i, align 8
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next12231227.i = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i, %dict_find_body.i ]
  %dict_find_next_result12241226.i = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result12241226.i, -1
  %1 = sext i32 %dict_find_next12231227.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %1
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %1
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, 0
  %value_eq.i = fcmp oeq double %dict_key_value.i, %iter_next12291231.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next12231227.i, i32 %dict_find_next_result12241226.i
  %dict_find_next.i = add nuw i32 %dict_find_next12231227.i, 1
  %dict_find_keep_going.i = icmp ult i32 %dict_find_next.i, %dict_len.i
  br i1 %dict_find_keep_going.i, label %dict_find_body.i, label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i, %for12_yield.i
  %dict_find_next_result1224.lcssa.i = phi i32 [ -1, %for12_yield.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result1224.lcssa.i, -1
  %dict_capacity_ptr_base120.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr121.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base120.i, i64 %0
  %dict_capacity.i = load i32, ptr %dict_capacity_ptr121.i, align 4
  %dict_needs_growth.not.i = icmp ult i32 %dict_len.i, %dict_capacity.i
  br i1 %dict_needs_growth.not.i, label %dict_grow_after.i, label %dict_grow.i

dict_grow.i:                                      ; preds = %dict_find_after.i
  %dict_capacity_doubled.i = shl i32 %dict_capacity.i, 1
  %dict_value_bytes.i = shl i32 %dict_capacity.i, 4
  %dict_tag_bytes.i = shl i32 %dict_capacity.i, 3
  %dict_key_values_slot_base122.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot123.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base122.i, i64 %0
  %dict_key_tags_slot_base124.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot125.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base124.i, i64 %0
  %dict_values_slot_base126.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot127.i = getelementptr inbounds ptr, ptr %dict_values_slot_base126.i, i64 %0
  %dict_value_tags_slot_base128.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot129.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base128.i, i64 %0
  %dict_key_values.i = load ptr, ptr %dict_key_values_slot123.i, align 8
  %dict_key_values130.i = tail call ptr @realloc(ptr %dict_key_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_key_values130.i, ptr %dict_key_values_slot123.i, align 8
  %dict_key_tags.i = load ptr, ptr %dict_key_tags_slot125.i, align 8
  %dict_key_tags131.i = tail call ptr @realloc(ptr %dict_key_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_key_tags131.i, ptr %dict_key_tags_slot125.i, align 8
  %dict_values.i = load ptr, ptr %dict_values_slot127.i, align 8
  %dict_values132.i = tail call ptr @realloc(ptr %dict_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_values132.i, ptr %dict_values_slot127.i, align 8
  %dict_value_tags.i = load ptr, ptr %dict_value_tags_slot129.i, align 8
  %dict_value_tags133.i = tail call ptr @realloc(ptr %dict_value_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_value_tags133.i, ptr %dict_value_tags_slot129.i, align 8
  store i32 %dict_capacity_doubled.i, ptr %dict_capacity_ptr121.i, align 4
  br label %dict_grow_after.i

dict_grow_after.i:                                ; preds = %dict_grow.i, %dict_find_after.i
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result1224.lcssa.i
  %dict_key_values_slot_base134.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot135.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base134.i, i64 %0
  %dict_key_values_base136.i = load ptr, ptr %dict_key_values_slot135.i, align 8
  %2 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr137.i = getelementptr inbounds double, ptr %dict_key_values_base136.i, i64 %2
  store double %iter_next12291231.i, ptr %dict_key_value_ptr137.i, align 8
  %dict_key_tags_slot_base138.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot139.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base138.i, i64 %0
  %dict_key_tags_base140.i = load ptr, ptr %dict_key_tags_slot139.i, align 8
  %dict_key_tag_ptr141.i = getelementptr inbounds i32, ptr %dict_key_tags_base140.i, i64 %2
  store i32 0, ptr %dict_key_tag_ptr141.i, align 4
  %dict_values_slot_base142.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot143.i = getelementptr inbounds ptr, ptr %dict_values_slot_base142.i, i64 %0
  %dict_values_base.i = load ptr, ptr %dict_values_slot143.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %2
  store double %iter_next.i, ptr %dict_value_ptr.i, align 8
  %dict_value_tags_slot_base144.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot145.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base144.i, i64 %0
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot145.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %2
  store i32 0, ptr %dict_value_tag_ptr.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr112.i, align 4
  %iter_has_next_pos.i = fcmp olt double %iter_next.i, 2.500000e+01
  br i1 %iter_has_next_pos.i, label %for12_yield.i, label %b30.i

dict_find_body266.i:                              ; preds = %dict_find_body266.i, %dict_find_body266.lr.ph.i
  %dict_find_next28912331237.i = phi i32 [ 0, %dict_find_body266.lr.ph.i ], [ %dict_find_next289.i, %dict_find_body266.i ]
  %dict_find_next_result28712341236.i = phi i32 [ -1, %dict_find_body266.lr.ph.i ], [ %dict_find_next_result287.i, %dict_find_body266.i ]
  %dict_find_not_found_yet272.i = icmp eq i32 %dict_find_next_result28712341236.i, -1
  %3 = sext i32 %dict_find_next28912331237.i to i64
  %dict_key_value_ptr276.i = getelementptr inbounds double, ptr %dict_key_values_base275.i, i64 %3
  %dict_key_value277.i = load double, ptr %dict_key_value_ptr276.i, align 8
  %dict_key_tag_ptr281.i = getelementptr inbounds i32, ptr %dict_key_tags_base280.i, i64 %3
  %dict_key_tag282.i = load i32, ptr %dict_key_tag_ptr281.i, align 4
  %value_tag_eq283.i = icmp eq i32 %dict_key_tag282.i, 0
  %value_eq284.i = fcmp oeq double %dict_key_value277.i, 0.000000e+00
  %runtime_eq285.i = and i1 %value_eq284.i, %value_tag_eq283.i
  %dict_find_should_store286.i = and i1 %dict_find_not_found_yet272.i, %runtime_eq285.i
  %dict_find_next_result287.i = select i1 %dict_find_should_store286.i, i32 %dict_find_next28912331237.i, i32 %dict_find_next_result28712341236.i
  %dict_find_next289.i = add nuw i32 %dict_find_next28912331237.i, 1
  %dict_find_keep_going269.i = icmp ult i32 %dict_find_next289.i, %dict_len262.i
  br i1 %dict_find_keep_going269.i, label %dict_find_body266.i, label %dict_find_after267.i

dict_find_after267.i:                             ; preds = %dict_find_body266.i, %b30.i
  %dict_find_next_result2871234.lcssa.i = phi i32 [ -1, %b30.i ], [ %dict_find_next_result287.i, %dict_find_body266.i ]
  %dict_values_slot_base291.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot292.i = getelementptr inbounds ptr, ptr %dict_values_slot_base291.i, i64 %0
  %dict_values_base293.i = load ptr, ptr %dict_values_slot292.i, align 8
  %4 = sext i32 %dict_find_next_result2871234.lcssa.i to i64
  %dict_value_ptr294.i = getelementptr inbounds double, ptr %dict_values_base293.i, i64 %4
  %dict_value_tags_slot_base295.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot296.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base295.i, i64 %0
  %dict_value_tags_base297.i = load ptr, ptr %dict_value_tags_slot296.i, align 8
  %dict_value_tag_ptr298.i = getelementptr inbounds i32, ptr %dict_value_tags_base297.i, i64 %4
  %dict_value.i = load double, ptr %dict_value_ptr294.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr298.i, align 4
  switch i32 %dict_value_tag.i, label %print_number314.i [
    i32 1, label %print_bool309.i
    i32 5, label %print_list311.i
    i32 7, label %print_tuple312.i
    i32 6, label %print_dict313.i
    i32 4, label %print_string310.i
  ]

print_bool309.i:                                  ; preds = %dict_find_after267.i
  %bool_true325.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true325.i, label %print_false327.i, label %print_true326.i

print_string310.i:                                ; preds = %dict_find_after267.i
  %string_id330.i = fptoui double %dict_value.i to i32
  %string_ptrs_base331.i = load ptr, ptr @pyib_string_ptrs, align 8
  %5 = sext i32 %string_id330.i to i64
  %string_ptr_slot332.i = getelementptr inbounds ptr, ptr %string_ptrs_base331.i, i64 %5
  %string_ptr333.i = load ptr, ptr %string_ptr_slot332.i, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr333.i)
  br label %print_after315.i

print_list311.i:                                  ; preds = %dict_find_after267.i
  %putchar1196.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple312.i:                                 ; preds = %dict_find_after267.i
  %putchar1195.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict313.i:                                  ; preds = %dict_find_after267.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id402.i = fptoui double %dict_value.i to i32
  %dict_length_ptr_base403.i = load ptr, ptr @pyib_dict_lengths, align 8
  %6 = sext i32 %dict_len_id402.i to i64
  %dict_length_ptr404.i = getelementptr inbounds i32, ptr %dict_length_ptr_base403.i, i64 %6
  %dict_len405.i = load i32, ptr %dict_length_ptr404.i, align 4
  %print_dict_keep_going4121240.not.i = icmp eq i32 %dict_len405.i, 0
  br i1 %print_dict_keep_going4121240.not.i, label %print_dict_after410.i, label %print_dict_value416.peel.i

print_dict_value416.peel.i:                       ; preds = %print_dict313.i
  %dict_key_values_slot_base418.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot419.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base418.peel.i, i64 %6
  %dict_key_values_base420.peel.i = load ptr, ptr %dict_key_values_slot419.peel.i, align 8
  %print_dict_key422.peel.i = load double, ptr %dict_key_values_base420.peel.i, align 8
  %dict_values_slot_base428.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot429.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base428.peel.i, i64 %6
  %dict_values_base430.peel.i = load ptr, ptr %dict_values_slot429.peel.i, align 8
  %print_dict_value432.peel.i = load double, ptr %dict_values_base430.peel.i, align 8
  %print_inline_number_call438.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_key422.peel.i)
  %print_dict_colon439.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.79)
  %print_inline_number_call440.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_value432.peel.i)
  %print_dict_keep_going412.peel.not.i = icmp eq i32 %dict_len405.i, 1
  br i1 %print_dict_keep_going412.peel.not.i, label %print_dict_after410.i, label %print_dict_body409.i

print_number314.i:                                ; preds = %dict_find_after267.i
  %print_number_call444.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.82, double %dict_value.i)
  br label %print_after315.i

print_after315.i:                                 ; preds = %print_dict_after410.i, %print_false327.i, %print_true326.i, %print_number314.i, %print_string310.i
  %dict_length_ptr_base479.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr480.i = getelementptr inbounds i32, ptr %dict_length_ptr_base479.i, i64 %0
  %dict_len481.i = load i32, ptr %dict_length_ptr480.i, align 4
  %dict_find_keep_going4881244.not.i = icmp eq i32 %dict_len481.i, 0
  br i1 %dict_find_keep_going4881244.not.i, label %dict_find_after486.i, label %dict_find_body485.lr.ph.i

dict_find_body485.lr.ph.i:                        ; preds = %print_after315.i
  %dict_key_values_slot_base492.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot493.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base492.i, i64 %0
  %dict_key_values_base494.i = load ptr, ptr %dict_key_values_slot493.i, align 8
  %dict_key_tags_slot_base497.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot498.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base497.i, i64 %0
  %dict_key_tags_base499.i = load ptr, ptr %dict_key_tags_slot498.i, align 8
  br label %dict_find_body485.i

print_true326.i:                                  ; preds = %print_bool309.i
  %puts1198.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.93)
  br label %print_after315.i

print_false327.i:                                 ; preds = %print_bool309.i
  %puts1197.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.92)
  br label %print_after315.i

print_dict_body409.i:                             ; preds = %print_dict_value416.peel.i, %print_dict_body409.i
  %storemerge1241.i = phi i32 [ %print_dict_next442.i, %print_dict_body409.i ], [ 1, %print_dict_value416.peel.i ]
  %print_dict_comma_call417.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.77)
  %dict_key_values_slot_base418.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot419.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base418.i, i64 %6
  %dict_key_values_base420.i = load ptr, ptr %dict_key_values_slot419.i, align 8
  %7 = sext i32 %storemerge1241.i to i64
  %dict_key_value_ptr421.i = getelementptr inbounds double, ptr %dict_key_values_base420.i, i64 %7
  %print_dict_key422.i = load double, ptr %dict_key_value_ptr421.i, align 8
  %dict_values_slot_base428.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot429.i = getelementptr inbounds ptr, ptr %dict_values_slot_base428.i, i64 %6
  %dict_values_base430.i = load ptr, ptr %dict_values_slot429.i, align 8
  %dict_value_ptr431.i = getelementptr inbounds double, ptr %dict_values_base430.i, i64 %7
  %print_dict_value432.i = load double, ptr %dict_value_ptr431.i, align 8
  %print_inline_number_call438.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_key422.i)
  %print_dict_colon439.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.79)
  %print_inline_number_call440.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_value432.i)
  %print_dict_next442.i = add nuw i32 %storemerge1241.i, 1
  %print_dict_keep_going412.i = icmp ult i32 %print_dict_next442.i, %dict_len405.i
  br i1 %print_dict_keep_going412.i, label %print_dict_body409.i, label %print_dict_after410.i, !llvm.loop !0

print_dict_after410.i:                            ; preds = %print_dict_body409.i, %print_dict_value416.peel.i, %print_dict313.i
  %puts1194.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.91)
  br label %print_after315.i

dict_find_body485.i:                              ; preds = %dict_find_body485.i, %dict_find_body485.lr.ph.i
  %dict_find_next50812421246.i = phi i32 [ 0, %dict_find_body485.lr.ph.i ], [ %dict_find_next508.i, %dict_find_body485.i ]
  %dict_find_next_result50612431245.i = phi i32 [ -1, %dict_find_body485.lr.ph.i ], [ %dict_find_next_result506.i, %dict_find_body485.i ]
  %dict_find_not_found_yet491.i = icmp eq i32 %dict_find_next_result50612431245.i, -1
  %8 = sext i32 %dict_find_next50812421246.i to i64
  %dict_key_value_ptr495.i = getelementptr inbounds double, ptr %dict_key_values_base494.i, i64 %8
  %dict_key_value496.i = load double, ptr %dict_key_value_ptr495.i, align 8
  %dict_key_tag_ptr500.i = getelementptr inbounds i32, ptr %dict_key_tags_base499.i, i64 %8
  %dict_key_tag501.i = load i32, ptr %dict_key_tag_ptr500.i, align 4
  %value_tag_eq502.i = icmp eq i32 %dict_key_tag501.i, 0
  %value_eq503.i = fcmp oeq double %dict_key_value496.i, 7.000000e+00
  %runtime_eq504.i = and i1 %value_eq503.i, %value_tag_eq502.i
  %dict_find_should_store505.i = and i1 %dict_find_not_found_yet491.i, %runtime_eq504.i
  %dict_find_next_result506.i = select i1 %dict_find_should_store505.i, i32 %dict_find_next50812421246.i, i32 %dict_find_next_result50612431245.i
  %dict_find_next508.i = add nuw i32 %dict_find_next50812421246.i, 1
  %dict_find_keep_going488.i = icmp ult i32 %dict_find_next508.i, %dict_len481.i
  br i1 %dict_find_keep_going488.i, label %dict_find_body485.i, label %dict_find_after486.i

dict_find_after486.i:                             ; preds = %dict_find_body485.i, %print_after315.i
  %dict_find_next_result5061243.lcssa.i = phi i32 [ -1, %print_after315.i ], [ %dict_find_next_result506.i, %dict_find_body485.i ]
  %dict_values_slot_base510.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot511.i = getelementptr inbounds ptr, ptr %dict_values_slot_base510.i, i64 %0
  %dict_values_base512.i = load ptr, ptr %dict_values_slot511.i, align 8
  %9 = sext i32 %dict_find_next_result5061243.lcssa.i to i64
  %dict_value_ptr513.i = getelementptr inbounds double, ptr %dict_values_base512.i, i64 %9
  %dict_value_tags_slot_base514.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot515.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base514.i, i64 %0
  %dict_value_tags_base516.i = load ptr, ptr %dict_value_tags_slot515.i, align 8
  %dict_value_tag_ptr517.i = getelementptr inbounds i32, ptr %dict_value_tags_base516.i, i64 %9
  %dict_value518.i = load double, ptr %dict_value_ptr513.i, align 8
  %dict_value_tag519.i = load i32, ptr %dict_value_tag_ptr517.i, align 4
  switch i32 %dict_value_tag519.i, label %print_number535.i [
    i32 1, label %print_bool530.i
    i32 5, label %print_list532.i
    i32 7, label %print_tuple533.i
    i32 6, label %print_dict534.i
    i32 4, label %print_string531.i
  ]

print_bool530.i:                                  ; preds = %dict_find_after486.i
  %bool_true546.i = fcmp ueq double %dict_value518.i, 0.000000e+00
  br i1 %bool_true546.i, label %print_false548.i, label %print_true547.i

print_string531.i:                                ; preds = %dict_find_after486.i
  %string_id551.i = fptoui double %dict_value518.i to i32
  %string_ptrs_base552.i = load ptr, ptr @pyib_string_ptrs, align 8
  %10 = sext i32 %string_id551.i to i64
  %string_ptr_slot553.i = getelementptr inbounds ptr, ptr %string_ptrs_base552.i, i64 %10
  %string_ptr554.i = load ptr, ptr %string_ptr_slot553.i, align 8
  %puts1199.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr554.i)
  br label %print_after536.i

print_list532.i:                                  ; preds = %dict_find_after486.i
  %putchar1204.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple533.i:                                 ; preds = %dict_find_after486.i
  %putchar1203.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict534.i:                                  ; preds = %dict_find_after486.i
  %putchar1200.i = tail call i32 @putchar(i32 123)
  %dict_len_id623.i = fptoui double %dict_value518.i to i32
  %dict_length_ptr_base624.i = load ptr, ptr @pyib_dict_lengths, align 8
  %11 = sext i32 %dict_len_id623.i to i64
  %dict_length_ptr625.i = getelementptr inbounds i32, ptr %dict_length_ptr_base624.i, i64 %11
  %dict_len626.i = load i32, ptr %dict_length_ptr625.i, align 4
  %print_dict_keep_going6331249.not.i = icmp eq i32 %dict_len626.i, 0
  br i1 %print_dict_keep_going6331249.not.i, label %print_dict_after631.i, label %print_dict_value637.peel.i

print_dict_value637.peel.i:                       ; preds = %print_dict534.i
  %dict_key_values_slot_base639.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot640.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base639.peel.i, i64 %11
  %dict_key_values_base641.peel.i = load ptr, ptr %dict_key_values_slot640.peel.i, align 8
  %print_dict_key643.peel.i = load double, ptr %dict_key_values_base641.peel.i, align 8
  %dict_values_slot_base649.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot650.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base649.peel.i, i64 %11
  %dict_values_base651.peel.i = load ptr, ptr %dict_values_slot650.peel.i, align 8
  %print_dict_value653.peel.i = load double, ptr %dict_values_base651.peel.i, align 8
  %print_inline_number_call659.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_key643.peel.i)
  %print_dict_colon660.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.79)
  %print_inline_number_call661.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_value653.peel.i)
  %print_dict_keep_going633.peel.not.i = icmp eq i32 %dict_len626.i, 1
  br i1 %print_dict_keep_going633.peel.not.i, label %print_dict_after631.i, label %print_dict_body630.i

print_number535.i:                                ; preds = %dict_find_after486.i
  %print_number_call665.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.82, double %dict_value518.i)
  br label %print_after536.i

print_after536.i:                                 ; preds = %print_dict_after631.i, %print_false548.i, %print_true547.i, %print_number535.i, %print_string531.i
  %dict_length_ptr_base700.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr701.i = getelementptr inbounds i32, ptr %dict_length_ptr_base700.i, i64 %0
  %dict_len702.i = load i32, ptr %dict_length_ptr701.i, align 4
  %dict_find_keep_going7091253.not.i = icmp eq i32 %dict_len702.i, 0
  br i1 %dict_find_keep_going7091253.not.i, label %dict_find_after707.i, label %dict_find_body706.lr.ph.i

dict_find_body706.lr.ph.i:                        ; preds = %print_after536.i
  %dict_key_values_slot_base713.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot714.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base713.i, i64 %0
  %dict_key_values_base715.i = load ptr, ptr %dict_key_values_slot714.i, align 8
  %dict_key_tags_slot_base718.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot719.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base718.i, i64 %0
  %dict_key_tags_base720.i = load ptr, ptr %dict_key_tags_slot719.i, align 8
  br label %dict_find_body706.i

print_true547.i:                                  ; preds = %print_bool530.i
  %puts1206.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.93)
  br label %print_after536.i

print_false548.i:                                 ; preds = %print_bool530.i
  %puts1205.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.92)
  br label %print_after536.i

print_dict_body630.i:                             ; preds = %print_dict_value637.peel.i, %print_dict_body630.i
  %storemerge12011250.i = phi i32 [ %print_dict_next663.i, %print_dict_body630.i ], [ 1, %print_dict_value637.peel.i ]
  %print_dict_comma_call638.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.77)
  %dict_key_values_slot_base639.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot640.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base639.i, i64 %11
  %dict_key_values_base641.i = load ptr, ptr %dict_key_values_slot640.i, align 8
  %12 = sext i32 %storemerge12011250.i to i64
  %dict_key_value_ptr642.i = getelementptr inbounds double, ptr %dict_key_values_base641.i, i64 %12
  %print_dict_key643.i = load double, ptr %dict_key_value_ptr642.i, align 8
  %dict_values_slot_base649.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot650.i = getelementptr inbounds ptr, ptr %dict_values_slot_base649.i, i64 %11
  %dict_values_base651.i = load ptr, ptr %dict_values_slot650.i, align 8
  %dict_value_ptr652.i = getelementptr inbounds double, ptr %dict_values_base651.i, i64 %12
  %print_dict_value653.i = load double, ptr %dict_value_ptr652.i, align 8
  %print_inline_number_call659.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_key643.i)
  %print_dict_colon660.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.79)
  %print_inline_number_call661.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_value653.i)
  %print_dict_next663.i = add nuw i32 %storemerge12011250.i, 1
  %print_dict_keep_going633.i = icmp ult i32 %print_dict_next663.i, %dict_len626.i
  br i1 %print_dict_keep_going633.i, label %print_dict_body630.i, label %print_dict_after631.i, !llvm.loop !2

print_dict_after631.i:                            ; preds = %print_dict_body630.i, %print_dict_value637.peel.i, %print_dict534.i
  %puts1202.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.91)
  br label %print_after536.i

dict_find_body706.i:                              ; preds = %dict_find_body706.i, %dict_find_body706.lr.ph.i
  %dict_find_next72912511255.i = phi i32 [ 0, %dict_find_body706.lr.ph.i ], [ %dict_find_next729.i, %dict_find_body706.i ]
  %dict_find_next_result72712521254.i = phi i32 [ -1, %dict_find_body706.lr.ph.i ], [ %dict_find_next_result727.i, %dict_find_body706.i ]
  %dict_find_not_found_yet712.i = icmp eq i32 %dict_find_next_result72712521254.i, -1
  %13 = sext i32 %dict_find_next72912511255.i to i64
  %dict_key_value_ptr716.i = getelementptr inbounds double, ptr %dict_key_values_base715.i, i64 %13
  %dict_key_value717.i = load double, ptr %dict_key_value_ptr716.i, align 8
  %dict_key_tag_ptr721.i = getelementptr inbounds i32, ptr %dict_key_tags_base720.i, i64 %13
  %dict_key_tag722.i = load i32, ptr %dict_key_tag_ptr721.i, align 4
  %value_tag_eq723.i = icmp eq i32 %dict_key_tag722.i, 0
  %value_eq724.i = fcmp oeq double %dict_key_value717.i, 8.000000e+00
  %runtime_eq725.i = and i1 %value_eq724.i, %value_tag_eq723.i
  %dict_find_should_store726.i = and i1 %dict_find_not_found_yet712.i, %runtime_eq725.i
  %dict_find_next_result727.i = select i1 %dict_find_should_store726.i, i32 %dict_find_next72912511255.i, i32 %dict_find_next_result72712521254.i
  %dict_find_next729.i = add nuw i32 %dict_find_next72912511255.i, 1
  %dict_find_keep_going709.i = icmp ult i32 %dict_find_next729.i, %dict_len702.i
  br i1 %dict_find_keep_going709.i, label %dict_find_body706.i, label %dict_find_after707.i

dict_find_after707.i:                             ; preds = %dict_find_body706.i, %print_after536.i
  %dict_find_next_result7271252.lcssa.i = phi i32 [ -1, %print_after536.i ], [ %dict_find_next_result727.i, %dict_find_body706.i ]
  %dict_values_slot_base731.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot732.i = getelementptr inbounds ptr, ptr %dict_values_slot_base731.i, i64 %0
  %dict_values_base733.i = load ptr, ptr %dict_values_slot732.i, align 8
  %14 = sext i32 %dict_find_next_result7271252.lcssa.i to i64
  %dict_value_ptr734.i = getelementptr inbounds double, ptr %dict_values_base733.i, i64 %14
  %dict_value_tags_slot_base735.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot736.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base735.i, i64 %0
  %dict_value_tags_base737.i = load ptr, ptr %dict_value_tags_slot736.i, align 8
  %dict_value_tag_ptr738.i = getelementptr inbounds i32, ptr %dict_value_tags_base737.i, i64 %14
  %dict_value739.i = load double, ptr %dict_value_ptr734.i, align 8
  %dict_value_tag740.i = load i32, ptr %dict_value_tag_ptr738.i, align 4
  switch i32 %dict_value_tag740.i, label %print_number756.i [
    i32 1, label %print_bool751.i
    i32 5, label %print_list753.i
    i32 7, label %print_tuple754.i
    i32 6, label %print_dict755.i
    i32 4, label %print_string752.i
  ]

print_bool751.i:                                  ; preds = %dict_find_after707.i
  %bool_true767.i = fcmp ueq double %dict_value739.i, 0.000000e+00
  br i1 %bool_true767.i, label %print_false769.i, label %print_true768.i

print_string752.i:                                ; preds = %dict_find_after707.i
  %string_id772.i = fptoui double %dict_value739.i to i32
  %string_ptrs_base773.i = load ptr, ptr @pyib_string_ptrs, align 8
  %15 = sext i32 %string_id772.i to i64
  %string_ptr_slot774.i = getelementptr inbounds ptr, ptr %string_ptrs_base773.i, i64 %15
  %string_ptr775.i = load ptr, ptr %string_ptr_slot774.i, align 8
  %puts1207.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr775.i)
  br label %print_after757.i

print_list753.i:                                  ; preds = %dict_find_after707.i
  %putchar1212.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple754.i:                                 ; preds = %dict_find_after707.i
  %putchar1211.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict755.i:                                  ; preds = %dict_find_after707.i
  %putchar1208.i = tail call i32 @putchar(i32 123)
  %dict_len_id844.i = fptoui double %dict_value739.i to i32
  %dict_length_ptr_base845.i = load ptr, ptr @pyib_dict_lengths, align 8
  %16 = sext i32 %dict_len_id844.i to i64
  %dict_length_ptr846.i = getelementptr inbounds i32, ptr %dict_length_ptr_base845.i, i64 %16
  %dict_len847.i = load i32, ptr %dict_length_ptr846.i, align 4
  %print_dict_keep_going8541258.not.i = icmp eq i32 %dict_len847.i, 0
  br i1 %print_dict_keep_going8541258.not.i, label %print_dict_after852.i, label %print_dict_value858.peel.i

print_dict_value858.peel.i:                       ; preds = %print_dict755.i
  %dict_key_values_slot_base860.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot861.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base860.peel.i, i64 %16
  %dict_key_values_base862.peel.i = load ptr, ptr %dict_key_values_slot861.peel.i, align 8
  %print_dict_key864.peel.i = load double, ptr %dict_key_values_base862.peel.i, align 8
  %dict_values_slot_base870.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot871.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base870.peel.i, i64 %16
  %dict_values_base872.peel.i = load ptr, ptr %dict_values_slot871.peel.i, align 8
  %print_dict_value874.peel.i = load double, ptr %dict_values_base872.peel.i, align 8
  %print_inline_number_call880.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_key864.peel.i)
  %print_dict_colon881.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.79)
  %print_inline_number_call882.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_value874.peel.i)
  %print_dict_keep_going854.peel.not.i = icmp eq i32 %dict_len847.i, 1
  br i1 %print_dict_keep_going854.peel.not.i, label %print_dict_after852.i, label %print_dict_body851.i

print_number756.i:                                ; preds = %dict_find_after707.i
  %print_number_call886.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.82, double %dict_value739.i)
  br label %print_after757.i

print_after757.i:                                 ; preds = %print_dict_after852.i, %print_false769.i, %print_true768.i, %print_number756.i, %print_string752.i
  %dict_length_ptr_base921.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr922.i = getelementptr inbounds i32, ptr %dict_length_ptr_base921.i, i64 %0
  %dict_len923.i = load i32, ptr %dict_length_ptr922.i, align 4
  %dict_find_keep_going9301262.not.i = icmp eq i32 %dict_len923.i, 0
  br i1 %dict_find_keep_going9301262.not.i, label %dict_find_after928.i, label %dict_find_body927.lr.ph.i

dict_find_body927.lr.ph.i:                        ; preds = %print_after757.i
  %dict_key_values_slot_base934.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot935.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base934.i, i64 %0
  %dict_key_values_base936.i = load ptr, ptr %dict_key_values_slot935.i, align 8
  %dict_key_tags_slot_base939.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot940.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base939.i, i64 %0
  %dict_key_tags_base941.i = load ptr, ptr %dict_key_tags_slot940.i, align 8
  br label %dict_find_body927.i

print_true768.i:                                  ; preds = %print_bool751.i
  %puts1214.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.93)
  br label %print_after757.i

print_false769.i:                                 ; preds = %print_bool751.i
  %puts1213.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.92)
  br label %print_after757.i

print_dict_body851.i:                             ; preds = %print_dict_value858.peel.i, %print_dict_body851.i
  %storemerge12091259.i = phi i32 [ %print_dict_next884.i, %print_dict_body851.i ], [ 1, %print_dict_value858.peel.i ]
  %print_dict_comma_call859.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.77)
  %dict_key_values_slot_base860.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot861.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base860.i, i64 %16
  %dict_key_values_base862.i = load ptr, ptr %dict_key_values_slot861.i, align 8
  %17 = sext i32 %storemerge12091259.i to i64
  %dict_key_value_ptr863.i = getelementptr inbounds double, ptr %dict_key_values_base862.i, i64 %17
  %print_dict_key864.i = load double, ptr %dict_key_value_ptr863.i, align 8
  %dict_values_slot_base870.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot871.i = getelementptr inbounds ptr, ptr %dict_values_slot_base870.i, i64 %16
  %dict_values_base872.i = load ptr, ptr %dict_values_slot871.i, align 8
  %dict_value_ptr873.i = getelementptr inbounds double, ptr %dict_values_base872.i, i64 %17
  %print_dict_value874.i = load double, ptr %dict_value_ptr873.i, align 8
  %print_inline_number_call880.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_key864.i)
  %print_dict_colon881.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.79)
  %print_inline_number_call882.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_value874.i)
  %print_dict_next884.i = add nuw i32 %storemerge12091259.i, 1
  %print_dict_keep_going854.i = icmp ult i32 %print_dict_next884.i, %dict_len847.i
  br i1 %print_dict_keep_going854.i, label %print_dict_body851.i, label %print_dict_after852.i, !llvm.loop !3

print_dict_after852.i:                            ; preds = %print_dict_body851.i, %print_dict_value858.peel.i, %print_dict755.i
  %puts1210.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.91)
  br label %print_after757.i

dict_find_body927.i:                              ; preds = %dict_find_body927.i, %dict_find_body927.lr.ph.i
  %dict_find_next95012601264.i = phi i32 [ 0, %dict_find_body927.lr.ph.i ], [ %dict_find_next950.i, %dict_find_body927.i ]
  %dict_find_next_result94812611263.i = phi i32 [ -1, %dict_find_body927.lr.ph.i ], [ %dict_find_next_result948.i, %dict_find_body927.i ]
  %dict_find_not_found_yet933.i = icmp eq i32 %dict_find_next_result94812611263.i, -1
  %18 = sext i32 %dict_find_next95012601264.i to i64
  %dict_key_value_ptr937.i = getelementptr inbounds double, ptr %dict_key_values_base936.i, i64 %18
  %dict_key_value938.i = load double, ptr %dict_key_value_ptr937.i, align 8
  %dict_key_tag_ptr942.i = getelementptr inbounds i32, ptr %dict_key_tags_base941.i, i64 %18
  %dict_key_tag943.i = load i32, ptr %dict_key_tag_ptr942.i, align 4
  %value_tag_eq944.i = icmp eq i32 %dict_key_tag943.i, 0
  %value_eq945.i = fcmp oeq double %dict_key_value938.i, 2.400000e+01
  %runtime_eq946.i = and i1 %value_eq945.i, %value_tag_eq944.i
  %dict_find_should_store947.i = and i1 %dict_find_not_found_yet933.i, %runtime_eq946.i
  %dict_find_next_result948.i = select i1 %dict_find_should_store947.i, i32 %dict_find_next95012601264.i, i32 %dict_find_next_result94812611263.i
  %dict_find_next950.i = add nuw i32 %dict_find_next95012601264.i, 1
  %dict_find_keep_going930.i = icmp ult i32 %dict_find_next950.i, %dict_len923.i
  br i1 %dict_find_keep_going930.i, label %dict_find_body927.i, label %dict_find_after928.i

dict_find_after928.i:                             ; preds = %dict_find_body927.i, %print_after757.i
  %dict_find_next_result9481261.lcssa.i = phi i32 [ -1, %print_after757.i ], [ %dict_find_next_result948.i, %dict_find_body927.i ]
  %dict_values_slot_base952.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot953.i = getelementptr inbounds ptr, ptr %dict_values_slot_base952.i, i64 %0
  %dict_values_base954.i = load ptr, ptr %dict_values_slot953.i, align 8
  %19 = sext i32 %dict_find_next_result9481261.lcssa.i to i64
  %dict_value_ptr955.i = getelementptr inbounds double, ptr %dict_values_base954.i, i64 %19
  %dict_value_tags_slot_base956.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot957.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base956.i, i64 %0
  %dict_value_tags_base958.i = load ptr, ptr %dict_value_tags_slot957.i, align 8
  %dict_value_tag_ptr959.i = getelementptr inbounds i32, ptr %dict_value_tags_base958.i, i64 %19
  %dict_value960.i = load double, ptr %dict_value_ptr955.i, align 8
  %dict_value_tag961.i = load i32, ptr %dict_value_tag_ptr959.i, align 4
  switch i32 %dict_value_tag961.i, label %print_number977.i [
    i32 1, label %print_bool972.i
    i32 5, label %print_list974.i
    i32 7, label %print_tuple975.i
    i32 6, label %print_dict976.i
    i32 4, label %print_string973.i
  ]

print_bool972.i:                                  ; preds = %dict_find_after928.i
  %bool_true988.i = fcmp ueq double %dict_value960.i, 0.000000e+00
  br i1 %bool_true988.i, label %print_false990.i, label %print_true989.i

print_string973.i:                                ; preds = %dict_find_after928.i
  %string_id993.i = fptoui double %dict_value960.i to i32
  %string_ptrs_base994.i = load ptr, ptr @pyib_string_ptrs, align 8
  %20 = sext i32 %string_id993.i to i64
  %string_ptr_slot995.i = getelementptr inbounds ptr, ptr %string_ptrs_base994.i, i64 %20
  %string_ptr996.i = load ptr, ptr %string_ptr_slot995.i, align 8
  %puts1215.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr996.i)
  br label %py_main.exit

print_list974.i:                                  ; preds = %dict_find_after928.i
  %putchar1220.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple975.i:                                 ; preds = %dict_find_after928.i
  %putchar1219.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict976.i:                                  ; preds = %dict_find_after928.i
  %putchar1216.i = tail call i32 @putchar(i32 123)
  %dict_len_id1065.i = fptoui double %dict_value960.i to i32
  %dict_length_ptr_base1066.i = load ptr, ptr @pyib_dict_lengths, align 8
  %21 = sext i32 %dict_len_id1065.i to i64
  %dict_length_ptr1067.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1066.i, i64 %21
  %dict_len1068.i = load i32, ptr %dict_length_ptr1067.i, align 4
  %print_dict_keep_going10751267.not.i = icmp eq i32 %dict_len1068.i, 0
  br i1 %print_dict_keep_going10751267.not.i, label %print_dict_after1073.i, label %print_dict_value1079.peel.i

print_dict_value1079.peel.i:                      ; preds = %print_dict976.i
  %dict_key_values_slot_base1081.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1082.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1081.peel.i, i64 %21
  %dict_key_values_base1083.peel.i = load ptr, ptr %dict_key_values_slot1082.peel.i, align 8
  %print_dict_key1085.peel.i = load double, ptr %dict_key_values_base1083.peel.i, align 8
  %dict_values_slot_base1091.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1092.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1091.peel.i, i64 %21
  %dict_values_base1093.peel.i = load ptr, ptr %dict_values_slot1092.peel.i, align 8
  %print_dict_value1095.peel.i = load double, ptr %dict_values_base1093.peel.i, align 8
  %print_inline_number_call1101.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_key1085.peel.i)
  %print_dict_colon1102.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.79)
  %print_inline_number_call1103.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_value1095.peel.i)
  %print_dict_keep_going1075.peel.not.i = icmp eq i32 %dict_len1068.i, 1
  br i1 %print_dict_keep_going1075.peel.not.i, label %print_dict_after1073.i, label %print_dict_body1072.i

print_number977.i:                                ; preds = %dict_find_after928.i
  %print_number_call1107.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.82, double %dict_value960.i)
  br label %py_main.exit

print_true989.i:                                  ; preds = %print_bool972.i
  %puts1222.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.93)
  br label %py_main.exit

print_false990.i:                                 ; preds = %print_bool972.i
  %puts1221.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.92)
  br label %py_main.exit

print_dict_body1072.i:                            ; preds = %print_dict_value1079.peel.i, %print_dict_body1072.i
  %storemerge12171268.i = phi i32 [ %print_dict_next1105.i, %print_dict_body1072.i ], [ 1, %print_dict_value1079.peel.i ]
  %print_dict_comma_call1080.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.77)
  %dict_key_values_slot_base1081.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1082.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1081.i, i64 %21
  %dict_key_values_base1083.i = load ptr, ptr %dict_key_values_slot1082.i, align 8
  %22 = sext i32 %storemerge12171268.i to i64
  %dict_key_value_ptr1084.i = getelementptr inbounds double, ptr %dict_key_values_base1083.i, i64 %22
  %print_dict_key1085.i = load double, ptr %dict_key_value_ptr1084.i, align 8
  %dict_values_slot_base1091.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1092.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1091.i, i64 %21
  %dict_values_base1093.i = load ptr, ptr %dict_values_slot1092.i, align 8
  %dict_value_ptr1094.i = getelementptr inbounds double, ptr %dict_values_base1093.i, i64 %22
  %print_dict_value1095.i = load double, ptr %dict_value_ptr1094.i, align 8
  %print_inline_number_call1101.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_key1085.i)
  %print_dict_colon1102.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.79)
  %print_inline_number_call1103.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.80, double %print_dict_value1095.i)
  %print_dict_next1105.i = add nuw i32 %storemerge12171268.i, 1
  %print_dict_keep_going1075.i = icmp ult i32 %print_dict_next1105.i, %dict_len1068.i
  br i1 %print_dict_keep_going1075.i, label %print_dict_body1072.i, label %print_dict_after1073.i, !llvm.loop !4

print_dict_after1073.i:                           ; preds = %print_dict_body1072.i, %print_dict_value1079.peel.i, %print_dict976.i
  %puts1218.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.91)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_string973.i, %print_number977.i, %print_true989.i, %print_false990.i, %print_dict_after1073.i
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

attributes #0 = { nofree nounwind }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
