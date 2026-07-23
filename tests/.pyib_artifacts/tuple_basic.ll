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
@list_comma.295 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.296 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.326 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.353 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.356 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.357 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.360 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.362 = private unnamed_addr constant [2 x i8] c")\00", align 1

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
  store ptr @str.357, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str.356, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 5, ptr %string_init_len_slot2, align 4
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

b426.i:                                           ; preds = %for410_yield.i, %list_grow_after2602.i
  %total_ptr.0.lcssa.i = phi double [ 0.000000e+00, %list_grow_after2602.i ], [ %fadd2700.i, %for410_yield.i ]
  %print_number_call2862.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %total_ptr.0.lcssa.i)
  %list_id2885.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2886.i = add i32 %list_id2885.i, 1
  store i32 %next_list_id2886.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity2887.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2888.not.i = icmp ult i32 %list_id2885.i, %list_table_capacity2887.i
  br i1 %list_table_needs_growth2888.not.i, label %list_table_grow_after2890.i, label %list_table_grow2889.i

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
  %0 = sext i32 %list_id.i to i64
  %list_length_ptr.i = getelementptr inbounds i32, ptr %list_length_ptr_base.i, i64 %0
  store i32 0, ptr %list_length_ptr.i, align 4
  %list_capacity_ptr_base.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base.i, i64 %0
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base.i, i64 %0
  %list_tag_base_slot_base.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base.i, i64 %0
  store ptr %list_values_alloc.i, ptr %list_value_base_slot.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_base_slot.i, align 8
  %list_length_ptr_base7.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr8.i = getelementptr inbounds i32, ptr %list_length_ptr_base7.i, i64 %0
  %list_len.i = load i32, ptr %list_length_ptr8.i, align 4
  %list_capacity_ptr_base9.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr10.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base9.i, i64 %0
  %list_capacity.i = load i32, ptr %list_capacity_ptr10.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %list_table_grow_after.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %old_list_values.i = load ptr, ptr %list_value_base_slot.i, align 8
  %new_list_values.i = tail call ptr @realloc(ptr %old_list_values.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr10.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %list_table_grow_after.i
  %list_value_base_slot_base15.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot16.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base15.i, i64 %0
  %list_value_base.i = load ptr, ptr %list_value_base_slot16.i, align 8
  %1 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %1
  %list_tag_base_slot_base17.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot18.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base17.i, i64 %0
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot18.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %1
  store double 1.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr8.i, align 4
  %list_length_ptr_base20.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr21.i = getelementptr inbounds i32, ptr %list_length_ptr_base20.i, i64 %0
  %list_len22.i = load i32, ptr %list_length_ptr21.i, align 4
  %list_capacity_ptr_base24.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr25.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base24.i, i64 %0
  %list_capacity26.i = load i32, ptr %list_capacity_ptr25.i, align 4
  %list_needs_growth27.not.i = icmp ult i32 %list_len22.i, %list_capacity26.i
  br i1 %list_needs_growth27.not.i, label %list_grow_after29.i, label %list_grow28.i

list_grow28.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled30.i = shl i32 %list_capacity26.i, 1
  %list_required_capacity31.i = add i32 %list_len22.i, 1
  %list_new_capacity33.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled30.i, i32 %list_required_capacity31.i)
  %list_value_bytes34.i = shl i32 %list_new_capacity33.i, 3
  %list_tag_bytes35.i = shl i32 %list_new_capacity33.i, 2
  %old_list_values40.i = load ptr, ptr %list_value_base_slot16.i, align 8
  %old_list_tags41.i = load ptr, ptr %list_tag_base_slot18.i, align 8
  %new_list_values42.i = tail call ptr @realloc(ptr %old_list_values40.i, i32 %list_value_bytes34.i)
  %new_list_tags43.i = tail call ptr @realloc(ptr %old_list_tags41.i, i32 %list_tag_bytes35.i)
  store ptr %new_list_values42.i, ptr %list_value_base_slot16.i, align 8
  store ptr %new_list_tags43.i, ptr %list_tag_base_slot18.i, align 8
  store i32 %list_new_capacity33.i, ptr %list_capacity_ptr25.i, align 4
  br label %list_grow_after29.i

list_grow_after29.i:                              ; preds = %list_grow28.i, %list_grow_after.i
  %list_value_base_slot_base45.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot46.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base45.i, i64 %0
  %list_value_base47.i = load ptr, ptr %list_value_base_slot46.i, align 8
  %2 = sext i32 %list_len22.i to i64
  %list_value_ptr48.i = getelementptr inbounds double, ptr %list_value_base47.i, i64 %2
  %list_tag_base_slot_base49.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot50.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base49.i, i64 %0
  %list_tag_base51.i = load ptr, ptr %list_tag_base_slot50.i, align 8
  %list_tag_ptr52.i = getelementptr inbounds i32, ptr %list_tag_base51.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr48.i, align 8
  store i32 0, ptr %list_tag_ptr52.i, align 4
  %list_len_inc53.i = add i32 %list_len22.i, 1
  store i32 %list_len_inc53.i, ptr %list_length_ptr21.i, align 4
  %list_length_ptr_base55.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr56.i = getelementptr inbounds i32, ptr %list_length_ptr_base55.i, i64 %0
  %list_len57.i = load i32, ptr %list_length_ptr56.i, align 4
  %list_capacity_ptr_base59.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr60.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base59.i, i64 %0
  %list_capacity61.i = load i32, ptr %list_capacity_ptr60.i, align 4
  %list_needs_growth62.not.i = icmp ult i32 %list_len57.i, %list_capacity61.i
  br i1 %list_needs_growth62.not.i, label %list_grow_after64.i, label %list_grow63.i

list_grow63.i:                                    ; preds = %list_grow_after29.i
  %list_capacity_doubled65.i = shl i32 %list_capacity61.i, 1
  %list_required_capacity66.i = add i32 %list_len57.i, 1
  %list_new_capacity68.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled65.i, i32 %list_required_capacity66.i)
  %list_value_bytes69.i = shl i32 %list_new_capacity68.i, 3
  %list_tag_bytes70.i = shl i32 %list_new_capacity68.i, 2
  %old_list_values75.i = load ptr, ptr %list_value_base_slot46.i, align 8
  %old_list_tags76.i = load ptr, ptr %list_tag_base_slot50.i, align 8
  %new_list_values77.i = tail call ptr @realloc(ptr %old_list_values75.i, i32 %list_value_bytes69.i)
  %new_list_tags78.i = tail call ptr @realloc(ptr %old_list_tags76.i, i32 %list_tag_bytes70.i)
  store ptr %new_list_values77.i, ptr %list_value_base_slot46.i, align 8
  store ptr %new_list_tags78.i, ptr %list_tag_base_slot50.i, align 8
  store i32 %list_new_capacity68.i, ptr %list_capacity_ptr60.i, align 4
  br label %list_grow_after64.i

list_grow_after64.i:                              ; preds = %list_grow63.i, %list_grow_after29.i
  %list_value_base_slot_base80.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot81.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base80.i, i64 %0
  %list_value_base82.i = load ptr, ptr %list_value_base_slot81.i, align 8
  %3 = sext i32 %list_len57.i to i64
  %list_value_ptr83.i = getelementptr inbounds double, ptr %list_value_base82.i, i64 %3
  %list_tag_base_slot_base84.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot85.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base84.i, i64 %0
  %list_tag_base86.i = load ptr, ptr %list_tag_base_slot85.i, align 8
  %list_tag_ptr87.i = getelementptr inbounds i32, ptr %list_tag_base86.i, i64 %3
  store double 3.000000e+00, ptr %list_value_ptr83.i, align 8
  store i32 0, ptr %list_tag_ptr87.i, align 4
  %list_len_inc88.i = add i32 %list_len57.i, 1
  store i32 %list_len_inc88.i, ptr %list_length_ptr56.i, align 4
  %putchar.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base115.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr116.i = getelementptr inbounds i32, ptr %list_length_ptr_base115.i, i64 %0
  %list_len117.i = load i32, ptr %list_length_ptr116.i, align 4
  %cond.i = icmp eq i32 %list_len117.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_value127.peel.i

print_list_value127.peel.i:                       ; preds = %list_grow_after64.i
  %list_value_base_slot_base130.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot131.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base130.peel.i, i64 %0
  %list_value_base132.peel.i = load ptr, ptr %list_value_base_slot131.peel.i, align 8
  %list_value138.peel.i = load double, ptr %list_value_base132.peel.i, align 8
  %print_inline_number_call140.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value138.peel.i)
  %cond4463.i = icmp eq i32 %list_len117.i, 1
  br i1 %cond4463.i, label %print_tuple_single_comma.i, label %print_list_body120.i

print_list_body120.i:                             ; preds = %print_list_value127.peel.i, %print_list_body120.i
  %storemerge4396.i = phi i32 [ %print_list_next142.i, %print_list_body120.i ], [ 1, %print_list_value127.peel.i ]
  %print_list_comma_call128.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base130.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot131.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base130.i, i64 %0
  %list_value_base132.i = load ptr, ptr %list_value_base_slot131.i, align 8
  %4 = sext i32 %storemerge4396.i to i64
  %list_value_ptr133.i = getelementptr inbounds double, ptr %list_value_base132.i, i64 %4
  %list_value138.i = load double, ptr %list_value_ptr133.i, align 8
  %print_inline_number_call140.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value138.i)
  %print_list_next142.i = add nuw i32 %storemerge4396.i, 1
  %print_list_keep_going123.i = icmp ult i32 %print_list_next142.i, %list_len117.i
  br i1 %print_list_keep_going123.i, label %print_list_body120.i, label %print_tuple_close.i, !llvm.loop !0

print_tuple_single_comma.i:                       ; preds = %print_list_value127.peel.i
  %putchar4290.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body120.i, %print_tuple_single_comma.i, %list_grow_after64.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  %list_value_base_slot_base181.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot182.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base181.i, i64 %0
  %list_value_base183.i = load ptr, ptr %list_value_base_slot182.i, align 8
  %list_tag_base_slot_base185.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot186.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base185.i, i64 %0
  %list_tag_base187.i = load ptr, ptr %list_tag_base_slot186.i, align 8
  %list_value189.i = load double, ptr %list_value_base183.i, align 8
  %list_tag190.i = load i32, ptr %list_tag_base187.i, align 4
  switch i32 %list_tag190.i, label %print_number207.i [
    i32 1, label %print_bool201.i
    i32 5, label %print_list203.i
    i32 7, label %print_tuple204.i
    i32 6, label %print_dict205.i
    i32 4, label %print_string202.i
    i32 10, label %print_none206.i
  ]

print_bool201.i:                                  ; preds = %print_tuple_close.i
  %bool_true220.i = fcmp ueq double %list_value189.i, 0.000000e+00
  br i1 %bool_true220.i, label %print_false222.i, label %print_true221.i

print_string202.i:                                ; preds = %print_tuple_close.i
  %string_id225.i = fptoui double %list_value189.i to i32
  %string_ptrs_base226.i = load ptr, ptr @pyib_string_ptrs, align 8
  %5 = sext i32 %string_id225.i to i64
  %string_ptr_slot227.i = getelementptr inbounds ptr, ptr %string_ptrs_base226.i, i64 %5
  %string_ptr228.i = load ptr, ptr %string_ptr_slot227.i, align 8
  %puts4292.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr228.i)
  br label %print_after208.i

print_list203.i:                                  ; preds = %print_tuple_close.i
  %putchar4298.i = tail call i32 @putchar(i32 91)
  %list_len_id231.i = fptoui double %list_value189.i to i32
  %list_length_ptr_base232.i = load ptr, ptr @pyib_list_lengths, align 8
  %6 = sext i32 %list_len_id231.i to i64
  %list_length_ptr233.i = getelementptr inbounds i32, ptr %list_length_ptr_base232.i, i64 %6
  %list_len234.i = load i32, ptr %list_length_ptr233.i, align 4
  %print_list_keep_going2404399.not.i = icmp eq i32 %list_len234.i, 0
  br i1 %print_list_keep_going2404399.not.i, label %print_list_after238.i, label %print_list_value244.peel.i

print_list_value244.peel.i:                       ; preds = %print_list203.i
  %list_value_base_slot_base247.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot248.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base247.peel.i, i64 %6
  %list_value_base249.peel.i = load ptr, ptr %list_value_base_slot248.peel.i, align 8
  %list_value255.peel.i = load double, ptr %list_value_base249.peel.i, align 8
  %print_inline_number_call257.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value255.peel.i)
  %print_list_keep_going240.peel.not.i = icmp eq i32 %list_len234.i, 1
  br i1 %print_list_keep_going240.peel.not.i, label %print_list_after238.i, label %print_list_body237.i

print_tuple204.i:                                 ; preds = %print_tuple_close.i
  %putchar4294.i = tail call i32 @putchar(i32 40)
  %list_len_id262.i = fptoui double %list_value189.i to i32
  %list_length_ptr_base263.i = load ptr, ptr @pyib_list_lengths, align 8
  %7 = sext i32 %list_len_id262.i to i64
  %list_length_ptr264.i = getelementptr inbounds i32, ptr %list_length_ptr_base263.i, i64 %7
  %list_len265.i = load i32, ptr %list_length_ptr264.i, align 4
  %cond4464.i = icmp eq i32 %list_len265.i, 0
  br i1 %cond4464.i, label %print_tuple_close292.i, label %print_list_value275.peel.i

print_list_value275.peel.i:                       ; preds = %print_tuple204.i
  %list_value_base_slot_base278.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot279.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base278.peel.i, i64 %7
  %list_value_base280.peel.i = load ptr, ptr %list_value_base_slot279.peel.i, align 8
  %list_value286.peel.i = load double, ptr %list_value_base280.peel.i, align 8
  %print_inline_number_call288.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value286.peel.i)
  %cond4465.i = icmp eq i32 %list_len265.i, 1
  br i1 %cond4465.i, label %print_tuple_single_comma291.i, label %print_list_body268.i

print_dict205.i:                                  ; preds = %print_tuple_close.i
  %putchar4293.i = tail call i32 @putchar(i32 123)
  unreachable

print_none206.i:                                  ; preds = %print_tuple_close.i
  %puts4291.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.353)
  br label %print_after208.i

print_number207.i:                                ; preds = %print_tuple_close.i
  %print_number_call340.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_value189.i)
  br label %print_after208.i

print_after208.i:                                 ; preds = %print_tuple_close292.i, %print_list_after238.i, %print_false222.i, %print_true221.i, %print_number207.i, %print_none206.i, %print_string202.i
  %list_value_base_slot_base375.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot376.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base375.i, i64 %0
  %list_value_base377.i = load ptr, ptr %list_value_base_slot376.i, align 8
  %list_value_ptr378.i = getelementptr inbounds double, ptr %list_value_base377.i, i64 2
  %list_tag_base_slot_base379.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot380.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base379.i, i64 %0
  %list_tag_base381.i = load ptr, ptr %list_tag_base_slot380.i, align 8
  %list_tag_ptr382.i = getelementptr inbounds i32, ptr %list_tag_base381.i, i64 2
  %list_value383.i = load double, ptr %list_value_ptr378.i, align 8
  %list_tag384.i = load i32, ptr %list_tag_ptr382.i, align 4
  switch i32 %list_tag384.i, label %print_number401.i [
    i32 1, label %print_bool395.i
    i32 5, label %print_list397.i
    i32 7, label %print_tuple398.i
    i32 6, label %print_dict399.i
    i32 4, label %print_string396.i
    i32 10, label %print_none400.i
  ]

print_true221.i:                                  ; preds = %print_bool201.i
  %puts4302.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.357)
  br label %print_after208.i

print_false222.i:                                 ; preds = %print_bool201.i
  %puts4301.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.356)
  br label %print_after208.i

print_list_body237.i:                             ; preds = %print_list_value244.peel.i, %print_list_body237.i
  %storemerge42994400.i = phi i32 [ %print_list_next259.i, %print_list_body237.i ], [ 1, %print_list_value244.peel.i ]
  %print_list_comma_call245.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base247.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot248.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base247.i, i64 %6
  %list_value_base249.i = load ptr, ptr %list_value_base_slot248.i, align 8
  %8 = sext i32 %storemerge42994400.i to i64
  %list_value_ptr250.i = getelementptr inbounds double, ptr %list_value_base249.i, i64 %8
  %list_value255.i = load double, ptr %list_value_ptr250.i, align 8
  %print_inline_number_call257.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value255.i)
  %print_list_next259.i = add nuw i32 %storemerge42994400.i, 1
  %print_list_keep_going240.i = icmp ult i32 %print_list_next259.i, %list_len234.i
  br i1 %print_list_keep_going240.i, label %print_list_body237.i, label %print_list_after238.i, !llvm.loop !2

print_list_after238.i:                            ; preds = %print_list_body237.i, %print_list_value244.peel.i, %print_list203.i
  %puts4300.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.360)
  br label %print_after208.i

print_list_body268.i:                             ; preds = %print_list_value275.peel.i, %print_list_body268.i
  %storemerge42954398.i = phi i32 [ %print_list_next290.i, %print_list_body268.i ], [ 1, %print_list_value275.peel.i ]
  %print_list_comma_call276.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base278.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot279.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base278.i, i64 %7
  %list_value_base280.i = load ptr, ptr %list_value_base_slot279.i, align 8
  %9 = sext i32 %storemerge42954398.i to i64
  %list_value_ptr281.i = getelementptr inbounds double, ptr %list_value_base280.i, i64 %9
  %list_value286.i = load double, ptr %list_value_ptr281.i, align 8
  %print_inline_number_call288.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value286.i)
  %print_list_next290.i = add nuw i32 %storemerge42954398.i, 1
  %print_list_keep_going271.i = icmp ult i32 %print_list_next290.i, %list_len265.i
  br i1 %print_list_keep_going271.i, label %print_list_body268.i, label %print_tuple_close292.i, !llvm.loop !3

print_tuple_single_comma291.i:                    ; preds = %print_list_value275.peel.i
  %putchar4296.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close292.i

print_tuple_close292.i:                           ; preds = %print_list_body268.i, %print_tuple_single_comma291.i, %print_tuple204.i
  %puts4297.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  br label %print_after208.i

print_bool395.i:                                  ; preds = %print_after208.i
  %bool_true414.i = fcmp ueq double %list_value383.i, 0.000000e+00
  br i1 %bool_true414.i, label %print_false416.i, label %print_true415.i

print_string396.i:                                ; preds = %print_after208.i
  %string_id419.i = fptoui double %list_value383.i to i32
  %string_ptrs_base420.i = load ptr, ptr @pyib_string_ptrs, align 8
  %10 = sext i32 %string_id419.i to i64
  %string_ptr_slot421.i = getelementptr inbounds ptr, ptr %string_ptrs_base420.i, i64 %10
  %string_ptr422.i = load ptr, ptr %string_ptr_slot421.i, align 8
  %puts4304.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr422.i)
  br label %print_after402.i

print_list397.i:                                  ; preds = %print_after208.i
  %putchar4310.i = tail call i32 @putchar(i32 91)
  %list_len_id425.i = fptoui double %list_value383.i to i32
  %list_length_ptr_base426.i = load ptr, ptr @pyib_list_lengths, align 8
  %11 = sext i32 %list_len_id425.i to i64
  %list_length_ptr427.i = getelementptr inbounds i32, ptr %list_length_ptr_base426.i, i64 %11
  %list_len428.i = load i32, ptr %list_length_ptr427.i, align 4
  %print_list_keep_going4344403.not.i = icmp eq i32 %list_len428.i, 0
  br i1 %print_list_keep_going4344403.not.i, label %print_list_after432.i, label %print_list_value438.peel.i

print_list_value438.peel.i:                       ; preds = %print_list397.i
  %list_value_base_slot_base441.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot442.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base441.peel.i, i64 %11
  %list_value_base443.peel.i = load ptr, ptr %list_value_base_slot442.peel.i, align 8
  %list_value449.peel.i = load double, ptr %list_value_base443.peel.i, align 8
  %print_inline_number_call451.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value449.peel.i)
  %print_list_keep_going434.peel.not.i = icmp eq i32 %list_len428.i, 1
  br i1 %print_list_keep_going434.peel.not.i, label %print_list_after432.i, label %print_list_body431.i

print_tuple398.i:                                 ; preds = %print_after208.i
  %putchar4306.i = tail call i32 @putchar(i32 40)
  %list_len_id456.i = fptoui double %list_value383.i to i32
  %list_length_ptr_base457.i = load ptr, ptr @pyib_list_lengths, align 8
  %12 = sext i32 %list_len_id456.i to i64
  %list_length_ptr458.i = getelementptr inbounds i32, ptr %list_length_ptr_base457.i, i64 %12
  %list_len459.i = load i32, ptr %list_length_ptr458.i, align 4
  %cond4466.i = icmp eq i32 %list_len459.i, 0
  br i1 %cond4466.i, label %print_tuple_close486.i, label %print_list_value469.peel.i

print_list_value469.peel.i:                       ; preds = %print_tuple398.i
  %list_value_base_slot_base472.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot473.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base472.peel.i, i64 %12
  %list_value_base474.peel.i = load ptr, ptr %list_value_base_slot473.peel.i, align 8
  %list_value480.peel.i = load double, ptr %list_value_base474.peel.i, align 8
  %print_inline_number_call482.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value480.peel.i)
  %cond4467.i = icmp eq i32 %list_len459.i, 1
  br i1 %cond4467.i, label %print_tuple_single_comma485.i, label %print_list_body462.i

print_dict399.i:                                  ; preds = %print_after208.i
  %putchar4305.i = tail call i32 @putchar(i32 123)
  unreachable

print_none400.i:                                  ; preds = %print_after208.i
  %puts4303.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.353)
  br label %print_after402.i

print_number401.i:                                ; preds = %print_after208.i
  %print_number_call534.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_value383.i)
  br label %print_after402.i

print_after402.i:                                 ; preds = %print_tuple_close486.i, %print_list_after432.i, %print_false416.i, %print_true415.i, %print_number401.i, %print_none400.i, %print_string396.i
  %list_length_ptr_base558.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr559.i = getelementptr inbounds i32, ptr %list_length_ptr_base558.i, i64 %0
  %list_len560.i = load i32, ptr %list_length_ptr559.i, align 4
  %len_f64.i = uitofp i32 %list_len560.i to double
  %print_number_call710.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %len_f64.i)
  %list_value_base_slot_base745.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot746.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base745.i, i64 %0
  %list_value_base747.i = load ptr, ptr %list_value_base_slot746.i, align 8
  %list_value753.i = load double, ptr %list_value_base747.i, align 8
  %fadd.i = fadd double %list_value753.i, 1.000000e+01
  %list_value_ptr806.i = getelementptr inbounds double, ptr %list_value_base747.i, i64 1
  %list_value811.i = load double, ptr %list_value_ptr806.i, align 8
  %fmul.i = fmul double %list_value811.i, 2.000000e+00
  %list_id849.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id850.i = add i32 %list_id849.i, 1
  store i32 %next_list_id850.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity851.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth852.not.i = icmp ult i32 %list_id849.i, %list_table_capacity851.i
  br i1 %list_table_needs_growth852.not.i, label %list_table_grow_after854.i, label %list_table_grow853.i

print_true415.i:                                  ; preds = %print_bool395.i
  %puts4314.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.357)
  br label %print_after402.i

print_false416.i:                                 ; preds = %print_bool395.i
  %puts4313.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.356)
  br label %print_after402.i

print_list_body431.i:                             ; preds = %print_list_value438.peel.i, %print_list_body431.i
  %storemerge43114404.i = phi i32 [ %print_list_next453.i, %print_list_body431.i ], [ 1, %print_list_value438.peel.i ]
  %print_list_comma_call439.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base441.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot442.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base441.i, i64 %11
  %list_value_base443.i = load ptr, ptr %list_value_base_slot442.i, align 8
  %13 = sext i32 %storemerge43114404.i to i64
  %list_value_ptr444.i = getelementptr inbounds double, ptr %list_value_base443.i, i64 %13
  %list_value449.i = load double, ptr %list_value_ptr444.i, align 8
  %print_inline_number_call451.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value449.i)
  %print_list_next453.i = add nuw i32 %storemerge43114404.i, 1
  %print_list_keep_going434.i = icmp ult i32 %print_list_next453.i, %list_len428.i
  br i1 %print_list_keep_going434.i, label %print_list_body431.i, label %print_list_after432.i, !llvm.loop !4

print_list_after432.i:                            ; preds = %print_list_body431.i, %print_list_value438.peel.i, %print_list397.i
  %puts4312.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.360)
  br label %print_after402.i

print_list_body462.i:                             ; preds = %print_list_value469.peel.i, %print_list_body462.i
  %storemerge43074402.i = phi i32 [ %print_list_next484.i, %print_list_body462.i ], [ 1, %print_list_value469.peel.i ]
  %print_list_comma_call470.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base472.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot473.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base472.i, i64 %12
  %list_value_base474.i = load ptr, ptr %list_value_base_slot473.i, align 8
  %14 = sext i32 %storemerge43074402.i to i64
  %list_value_ptr475.i = getelementptr inbounds double, ptr %list_value_base474.i, i64 %14
  %list_value480.i = load double, ptr %list_value_ptr475.i, align 8
  %print_inline_number_call482.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value480.i)
  %print_list_next484.i = add nuw i32 %storemerge43074402.i, 1
  %print_list_keep_going465.i = icmp ult i32 %print_list_next484.i, %list_len459.i
  br i1 %print_list_keep_going465.i, label %print_list_body462.i, label %print_tuple_close486.i, !llvm.loop !5

print_tuple_single_comma485.i:                    ; preds = %print_list_value469.peel.i
  %putchar4308.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close486.i

print_tuple_close486.i:                           ; preds = %print_list_body462.i, %print_tuple_single_comma485.i, %print_tuple398.i
  %puts4309.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  br label %print_after402.i

list_table_grow853.i:                             ; preds = %print_after402.i
  %list_table_is_empty855.i = icmp eq i32 %list_table_capacity851.i, 0
  %list_table_doubled856.i = shl i32 %list_table_capacity851.i, 1
  %list_table_new_capacity857.i = select i1 %list_table_is_empty855.i, i32 256, i32 %list_table_doubled856.i
  %list_table_ptr_bytes858.i = shl i32 %list_table_new_capacity857.i, 3
  %list_table_i32_bytes859.i = shl i32 %list_table_new_capacity857.i, 2
  %list_table_new861.i = tail call ptr @realloc(ptr %list_value_base_slot_base745.i, i32 %list_table_ptr_bytes858.i)
  store ptr %list_table_new861.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old862.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new863.i = tail call ptr @realloc(ptr %list_table_old862.i, i32 %list_table_ptr_bytes858.i)
  store ptr %list_table_new863.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old864.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new865.i = tail call ptr @realloc(ptr %list_table_old864.i, i32 %list_table_i32_bytes859.i)
  store ptr %list_table_new865.i, ptr @pyib_list_lengths, align 8
  %list_table_old866.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new867.i = tail call ptr @realloc(ptr %list_table_old866.i, i32 %list_table_i32_bytes859.i)
  store ptr %list_table_new867.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity857.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after854.i

list_table_grow_after854.i:                       ; preds = %list_table_grow853.i, %print_after402.i
  %list_length_ptr_base868.i = load ptr, ptr @pyib_list_lengths, align 8
  %15 = sext i32 %list_id849.i to i64
  %list_length_ptr869.i = getelementptr inbounds i32, ptr %list_length_ptr_base868.i, i64 %15
  store i32 0, ptr %list_length_ptr869.i, align 4
  %list_capacity_ptr_base870.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr871.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base870.i, i64 %15
  store i32 8, ptr %list_capacity_ptr871.i, align 4
  %list_values_alloc872.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc873.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base874.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot875.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base874.i, i64 %15
  %list_tag_base_slot_base876.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot877.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base876.i, i64 %15
  store ptr %list_values_alloc872.i, ptr %list_value_base_slot875.i, align 8
  store ptr %list_tags_alloc873.i, ptr %list_tag_base_slot877.i, align 8
  %list_length_ptr_base879.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr880.i = getelementptr inbounds i32, ptr %list_length_ptr_base879.i, i64 %15
  %list_len881.i = load i32, ptr %list_length_ptr880.i, align 4
  %list_capacity_ptr_base883.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr884.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base883.i, i64 %15
  %list_capacity885.i = load i32, ptr %list_capacity_ptr884.i, align 4
  %list_needs_growth886.not.i = icmp ult i32 %list_len881.i, %list_capacity885.i
  br i1 %list_needs_growth886.not.i, label %list_grow_after888.i, label %list_grow887.i

list_grow887.i:                                   ; preds = %list_table_grow_after854.i
  %list_capacity_doubled889.i = shl i32 %list_capacity885.i, 1
  %list_required_capacity890.i = add i32 %list_len881.i, 1
  %list_new_capacity892.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled889.i, i32 %list_required_capacity890.i)
  %list_value_bytes893.i = shl i32 %list_new_capacity892.i, 3
  %list_tag_bytes894.i = shl i32 %list_new_capacity892.i, 2
  %old_list_values899.i = load ptr, ptr %list_value_base_slot875.i, align 8
  %new_list_values901.i = tail call ptr @realloc(ptr %old_list_values899.i, i32 %list_value_bytes893.i)
  %new_list_tags902.i = tail call ptr @realloc(ptr %list_tags_alloc873.i, i32 %list_tag_bytes894.i)
  store ptr %new_list_values901.i, ptr %list_value_base_slot875.i, align 8
  store ptr %new_list_tags902.i, ptr %list_tag_base_slot877.i, align 8
  store i32 %list_new_capacity892.i, ptr %list_capacity_ptr884.i, align 4
  br label %list_grow_after888.i

list_grow_after888.i:                             ; preds = %list_grow887.i, %list_table_grow_after854.i
  %list_value_base_slot_base904.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot905.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base904.i, i64 %15
  %list_value_base906.i = load ptr, ptr %list_value_base_slot905.i, align 8
  %16 = sext i32 %list_len881.i to i64
  %list_value_ptr907.i = getelementptr inbounds double, ptr %list_value_base906.i, i64 %16
  %list_tag_base_slot_base908.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot909.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base908.i, i64 %15
  %list_tag_base910.i = load ptr, ptr %list_tag_base_slot909.i, align 8
  %list_tag_ptr911.i = getelementptr inbounds i32, ptr %list_tag_base910.i, i64 %16
  store double %fadd.i, ptr %list_value_ptr907.i, align 8
  store i32 0, ptr %list_tag_ptr911.i, align 4
  %list_len_inc912.i = add i32 %list_len881.i, 1
  store i32 %list_len_inc912.i, ptr %list_length_ptr880.i, align 4
  %list_length_ptr_base914.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr915.i = getelementptr inbounds i32, ptr %list_length_ptr_base914.i, i64 %15
  %list_len916.i = load i32, ptr %list_length_ptr915.i, align 4
  %list_capacity_ptr_base918.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr919.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base918.i, i64 %15
  %list_capacity920.i = load i32, ptr %list_capacity_ptr919.i, align 4
  %list_needs_growth921.not.i = icmp ult i32 %list_len916.i, %list_capacity920.i
  br i1 %list_needs_growth921.not.i, label %list_grow_after923.i, label %list_grow922.i

list_grow922.i:                                   ; preds = %list_grow_after888.i
  %list_capacity_doubled924.i = shl i32 %list_capacity920.i, 1
  %list_required_capacity925.i = add i32 %list_len916.i, 1
  %list_new_capacity927.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled924.i, i32 %list_required_capacity925.i)
  %list_value_bytes928.i = shl i32 %list_new_capacity927.i, 3
  %list_tag_bytes929.i = shl i32 %list_new_capacity927.i, 2
  %old_list_values934.i = load ptr, ptr %list_value_base_slot905.i, align 8
  %old_list_tags935.i = load ptr, ptr %list_tag_base_slot909.i, align 8
  %new_list_values936.i = tail call ptr @realloc(ptr %old_list_values934.i, i32 %list_value_bytes928.i)
  %new_list_tags937.i = tail call ptr @realloc(ptr %old_list_tags935.i, i32 %list_tag_bytes929.i)
  store ptr %new_list_values936.i, ptr %list_value_base_slot905.i, align 8
  store ptr %new_list_tags937.i, ptr %list_tag_base_slot909.i, align 8
  store i32 %list_new_capacity927.i, ptr %list_capacity_ptr919.i, align 4
  br label %list_grow_after923.i

list_grow_after923.i:                             ; preds = %list_grow922.i, %list_grow_after888.i
  %list_value_base_slot_base939.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot940.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base939.i, i64 %15
  %list_value_base941.i = load ptr, ptr %list_value_base_slot940.i, align 8
  %17 = sext i32 %list_len916.i to i64
  %list_value_ptr942.i = getelementptr inbounds double, ptr %list_value_base941.i, i64 %17
  %list_tag_base_slot_base943.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot944.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base943.i, i64 %15
  %list_tag_base945.i = load ptr, ptr %list_tag_base_slot944.i, align 8
  %list_tag_ptr946.i = getelementptr inbounds i32, ptr %list_tag_base945.i, i64 %17
  store double %fmul.i, ptr %list_value_ptr942.i, align 8
  store i32 0, ptr %list_tag_ptr946.i, align 4
  %list_len_inc947.i = add i32 %list_len916.i, 1
  store i32 %list_len_inc947.i, ptr %list_length_ptr915.i, align 4
  %putchar4315.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base1032.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1033.i = getelementptr inbounds i32, ptr %list_length_ptr_base1032.i, i64 %15
  %list_len1034.i = load i32, ptr %list_length_ptr1033.i, align 4
  %cond4468.i = icmp eq i32 %list_len1034.i, 0
  br i1 %cond4468.i, label %print_tuple_close1061.i, label %print_list_value1044.peel.i

print_list_value1044.peel.i:                      ; preds = %list_grow_after923.i
  %list_value_base_slot_base1047.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1048.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1047.peel.i, i64 %15
  %list_value_base1049.peel.i = load ptr, ptr %list_value_base_slot1048.peel.i, align 8
  %list_value1055.peel.i = load double, ptr %list_value_base1049.peel.i, align 8
  %print_inline_number_call1057.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1055.peel.i)
  %cond4469.i = icmp eq i32 %list_len1034.i, 1
  br i1 %cond4469.i, label %print_tuple_single_comma1060.i, label %print_list_body1037.i

print_list_body1037.i:                            ; preds = %print_list_value1044.peel.i, %print_list_body1037.i
  %storemerge43164406.i = phi i32 [ %print_list_next1059.i, %print_list_body1037.i ], [ 1, %print_list_value1044.peel.i ]
  %print_list_comma_call1045.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base1047.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1048.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1047.i, i64 %15
  %list_value_base1049.i = load ptr, ptr %list_value_base_slot1048.i, align 8
  %18 = sext i32 %storemerge43164406.i to i64
  %list_value_ptr1050.i = getelementptr inbounds double, ptr %list_value_base1049.i, i64 %18
  %list_value1055.i = load double, ptr %list_value_ptr1050.i, align 8
  %print_inline_number_call1057.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1055.i)
  %print_list_next1059.i = add nuw i32 %storemerge43164406.i, 1
  %print_list_keep_going1040.i = icmp ult i32 %print_list_next1059.i, %list_len1034.i
  br i1 %print_list_keep_going1040.i, label %print_list_body1037.i, label %print_tuple_close1061.i, !llvm.loop !6

print_tuple_single_comma1060.i:                   ; preds = %print_list_value1044.peel.i
  %putchar4317.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1061.i

print_tuple_close1061.i:                          ; preds = %print_list_body1037.i, %print_tuple_single_comma1060.i, %list_grow_after923.i
  %puts4318.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  %list_value_base_slot_base1133.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1134.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1133.i, i64 %15
  %list_value_base1135.i = load ptr, ptr %list_value_base_slot1134.i, align 8
  %list_value_ptr1136.i = getelementptr inbounds double, ptr %list_value_base1135.i, i64 1
  %list_tag_base_slot_base1137.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1138.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1137.i, i64 %15
  %list_tag_base1139.i = load ptr, ptr %list_tag_base_slot1138.i, align 8
  %list_tag_ptr1140.i = getelementptr inbounds i32, ptr %list_tag_base1139.i, i64 1
  %list_value1141.i = load double, ptr %list_value_ptr1136.i, align 8
  %list_tag1142.i = load i32, ptr %list_tag_ptr1140.i, align 4
  %list_value1156.i = load double, ptr %list_value_base1135.i, align 8
  %list_tag1157.i = load i32, ptr %list_tag_base1139.i, align 4
  switch i32 %list_tag1157.i, label %print_number1192.i [
    i32 1, label %print_bool1186.i
    i32 5, label %print_list1188.i
    i32 7, label %print_tuple1189.i
    i32 6, label %print_dict1190.i
    i32 4, label %print_string1187.i
    i32 10, label %print_none1191.i
  ]

print_bool1186.i:                                 ; preds = %print_tuple_close1061.i
  %bool_true1205.i = fcmp ueq double %list_value1156.i, 0.000000e+00
  br i1 %bool_true1205.i, label %print_false1207.i, label %print_true1206.i

print_string1187.i:                               ; preds = %print_tuple_close1061.i
  %string_id1210.i = fptoui double %list_value1156.i to i32
  %string_ptrs_base1211.i = load ptr, ptr @pyib_string_ptrs, align 8
  %19 = sext i32 %string_id1210.i to i64
  %string_ptr_slot1212.i = getelementptr inbounds ptr, ptr %string_ptrs_base1211.i, i64 %19
  %string_ptr1213.i = load ptr, ptr %string_ptr_slot1212.i, align 8
  %puts4320.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1213.i)
  br label %print_after1193.i

print_list1188.i:                                 ; preds = %print_tuple_close1061.i
  %putchar4326.i = tail call i32 @putchar(i32 91)
  %list_len_id1216.i = fptoui double %list_value1156.i to i32
  %list_length_ptr_base1217.i = load ptr, ptr @pyib_list_lengths, align 8
  %20 = sext i32 %list_len_id1216.i to i64
  %list_length_ptr1218.i = getelementptr inbounds i32, ptr %list_length_ptr_base1217.i, i64 %20
  %list_len1219.i = load i32, ptr %list_length_ptr1218.i, align 4
  %print_list_keep_going12254409.not.i = icmp eq i32 %list_len1219.i, 0
  br i1 %print_list_keep_going12254409.not.i, label %print_list_after1223.i, label %print_list_value1229.peel.i

print_list_value1229.peel.i:                      ; preds = %print_list1188.i
  %list_value_base_slot_base1232.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1233.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1232.peel.i, i64 %20
  %list_value_base1234.peel.i = load ptr, ptr %list_value_base_slot1233.peel.i, align 8
  %list_value1240.peel.i = load double, ptr %list_value_base1234.peel.i, align 8
  %print_inline_number_call1242.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1240.peel.i)
  %print_list_keep_going1225.peel.not.i = icmp eq i32 %list_len1219.i, 1
  br i1 %print_list_keep_going1225.peel.not.i, label %print_list_after1223.i, label %print_list_body1222.i

print_tuple1189.i:                                ; preds = %print_tuple_close1061.i
  %putchar4322.i = tail call i32 @putchar(i32 40)
  %list_len_id1247.i = fptoui double %list_value1156.i to i32
  %list_length_ptr_base1248.i = load ptr, ptr @pyib_list_lengths, align 8
  %21 = sext i32 %list_len_id1247.i to i64
  %list_length_ptr1249.i = getelementptr inbounds i32, ptr %list_length_ptr_base1248.i, i64 %21
  %list_len1250.i = load i32, ptr %list_length_ptr1249.i, align 4
  %cond4470.i = icmp eq i32 %list_len1250.i, 0
  br i1 %cond4470.i, label %print_tuple_close1277.i, label %print_list_value1260.peel.i

print_list_value1260.peel.i:                      ; preds = %print_tuple1189.i
  %list_value_base_slot_base1263.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1264.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1263.peel.i, i64 %21
  %list_value_base1265.peel.i = load ptr, ptr %list_value_base_slot1264.peel.i, align 8
  %list_value1271.peel.i = load double, ptr %list_value_base1265.peel.i, align 8
  %print_inline_number_call1273.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1271.peel.i)
  %cond4471.i = icmp eq i32 %list_len1250.i, 1
  br i1 %cond4471.i, label %print_tuple_single_comma1276.i, label %print_list_body1253.i

print_dict1190.i:                                 ; preds = %print_tuple_close1061.i
  %putchar4321.i = tail call i32 @putchar(i32 123)
  unreachable

print_none1191.i:                                 ; preds = %print_tuple_close1061.i
  %puts4319.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.353)
  br label %print_after1193.i

print_number1192.i:                               ; preds = %print_tuple_close1061.i
  %print_number_call1325.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_value1156.i)
  br label %print_after1193.i

print_after1193.i:                                ; preds = %print_tuple_close1277.i, %print_list_after1223.i, %print_false1207.i, %print_true1206.i, %print_number1192.i, %print_none1191.i, %print_string1187.i
  switch i32 %list_tag1142.i, label %print_number1354.i [
    i32 1, label %print_bool1348.i
    i32 5, label %print_list1350.i
    i32 7, label %print_tuple1351.i
    i32 6, label %print_dict1352.i
    i32 4, label %print_string1349.i
    i32 10, label %print_none1353.i
  ]

print_true1206.i:                                 ; preds = %print_bool1186.i
  %puts4330.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.357)
  br label %print_after1193.i

print_false1207.i:                                ; preds = %print_bool1186.i
  %puts4329.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.356)
  br label %print_after1193.i

print_list_body1222.i:                            ; preds = %print_list_value1229.peel.i, %print_list_body1222.i
  %storemerge43274410.i = phi i32 [ %print_list_next1244.i, %print_list_body1222.i ], [ 1, %print_list_value1229.peel.i ]
  %print_list_comma_call1230.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base1232.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1233.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1232.i, i64 %20
  %list_value_base1234.i = load ptr, ptr %list_value_base_slot1233.i, align 8
  %22 = sext i32 %storemerge43274410.i to i64
  %list_value_ptr1235.i = getelementptr inbounds double, ptr %list_value_base1234.i, i64 %22
  %list_value1240.i = load double, ptr %list_value_ptr1235.i, align 8
  %print_inline_number_call1242.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1240.i)
  %print_list_next1244.i = add nuw i32 %storemerge43274410.i, 1
  %print_list_keep_going1225.i = icmp ult i32 %print_list_next1244.i, %list_len1219.i
  br i1 %print_list_keep_going1225.i, label %print_list_body1222.i, label %print_list_after1223.i, !llvm.loop !7

print_list_after1223.i:                           ; preds = %print_list_body1222.i, %print_list_value1229.peel.i, %print_list1188.i
  %puts4328.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.360)
  br label %print_after1193.i

print_list_body1253.i:                            ; preds = %print_list_value1260.peel.i, %print_list_body1253.i
  %storemerge43234408.i = phi i32 [ %print_list_next1275.i, %print_list_body1253.i ], [ 1, %print_list_value1260.peel.i ]
  %print_list_comma_call1261.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base1263.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1264.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1263.i, i64 %21
  %list_value_base1265.i = load ptr, ptr %list_value_base_slot1264.i, align 8
  %23 = sext i32 %storemerge43234408.i to i64
  %list_value_ptr1266.i = getelementptr inbounds double, ptr %list_value_base1265.i, i64 %23
  %list_value1271.i = load double, ptr %list_value_ptr1266.i, align 8
  %print_inline_number_call1273.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1271.i)
  %print_list_next1275.i = add nuw i32 %storemerge43234408.i, 1
  %print_list_keep_going1256.i = icmp ult i32 %print_list_next1275.i, %list_len1250.i
  br i1 %print_list_keep_going1256.i, label %print_list_body1253.i, label %print_tuple_close1277.i, !llvm.loop !8

print_tuple_single_comma1276.i:                   ; preds = %print_list_value1260.peel.i
  %putchar4324.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1277.i

print_tuple_close1277.i:                          ; preds = %print_list_body1253.i, %print_tuple_single_comma1276.i, %print_tuple1189.i
  %puts4325.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  br label %print_after1193.i

print_bool1348.i:                                 ; preds = %print_after1193.i
  %bool_true1367.i = fcmp ueq double %list_value1141.i, 0.000000e+00
  br i1 %bool_true1367.i, label %print_false1369.i, label %print_true1368.i

print_string1349.i:                               ; preds = %print_after1193.i
  %string_id1372.i = fptoui double %list_value1141.i to i32
  %string_ptrs_base1373.i = load ptr, ptr @pyib_string_ptrs, align 8
  %24 = sext i32 %string_id1372.i to i64
  %string_ptr_slot1374.i = getelementptr inbounds ptr, ptr %string_ptrs_base1373.i, i64 %24
  %string_ptr1375.i = load ptr, ptr %string_ptr_slot1374.i, align 8
  %puts4332.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1375.i)
  br label %print_after1355.i

print_list1350.i:                                 ; preds = %print_after1193.i
  %putchar4338.i = tail call i32 @putchar(i32 91)
  %list_len_id1378.i = fptoui double %list_value1141.i to i32
  %list_length_ptr_base1379.i = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_len_id1378.i to i64
  %list_length_ptr1380.i = getelementptr inbounds i32, ptr %list_length_ptr_base1379.i, i64 %25
  %list_len1381.i = load i32, ptr %list_length_ptr1380.i, align 4
  %print_list_keep_going13874413.not.i = icmp eq i32 %list_len1381.i, 0
  br i1 %print_list_keep_going13874413.not.i, label %print_list_after1385.i, label %print_list_value1391.peel.i

print_list_value1391.peel.i:                      ; preds = %print_list1350.i
  %list_value_base_slot_base1394.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1395.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1394.peel.i, i64 %25
  %list_value_base1396.peel.i = load ptr, ptr %list_value_base_slot1395.peel.i, align 8
  %list_value1402.peel.i = load double, ptr %list_value_base1396.peel.i, align 8
  %print_inline_number_call1404.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1402.peel.i)
  %print_list_keep_going1387.peel.not.i = icmp eq i32 %list_len1381.i, 1
  br i1 %print_list_keep_going1387.peel.not.i, label %print_list_after1385.i, label %print_list_body1384.i

print_tuple1351.i:                                ; preds = %print_after1193.i
  %putchar4334.i = tail call i32 @putchar(i32 40)
  %list_len_id1409.i = fptoui double %list_value1141.i to i32
  %list_length_ptr_base1410.i = load ptr, ptr @pyib_list_lengths, align 8
  %26 = sext i32 %list_len_id1409.i to i64
  %list_length_ptr1411.i = getelementptr inbounds i32, ptr %list_length_ptr_base1410.i, i64 %26
  %list_len1412.i = load i32, ptr %list_length_ptr1411.i, align 4
  %cond4472.i = icmp eq i32 %list_len1412.i, 0
  br i1 %cond4472.i, label %print_tuple_close1439.i, label %print_list_value1422.peel.i

print_list_value1422.peel.i:                      ; preds = %print_tuple1351.i
  %list_value_base_slot_base1425.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1426.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1425.peel.i, i64 %26
  %list_value_base1427.peel.i = load ptr, ptr %list_value_base_slot1426.peel.i, align 8
  %list_value1433.peel.i = load double, ptr %list_value_base1427.peel.i, align 8
  %print_inline_number_call1435.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1433.peel.i)
  %cond4473.i = icmp eq i32 %list_len1412.i, 1
  br i1 %cond4473.i, label %print_tuple_single_comma1438.i, label %print_list_body1415.i

print_dict1352.i:                                 ; preds = %print_after1193.i
  %putchar4333.i = tail call i32 @putchar(i32 123)
  unreachable

print_none1353.i:                                 ; preds = %print_after1193.i
  %puts4331.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.353)
  br label %print_after1355.i

print_number1354.i:                               ; preds = %print_after1193.i
  %print_number_call1487.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_value1141.i)
  br label %print_after1355.i

print_after1355.i:                                ; preds = %print_tuple_close1439.i, %print_list_after1385.i, %print_false1369.i, %print_true1368.i, %print_number1354.i, %print_none1353.i, %print_string1349.i
  switch i32 %list_tag1142.i, label %print_number1560.i [
    i32 1, label %print_bool1554.i
    i32 5, label %print_list1556.i
    i32 7, label %print_tuple1557.i
    i32 6, label %print_dict1558.i
    i32 4, label %print_string1555.i
    i32 10, label %print_none1559.i
  ]

print_true1368.i:                                 ; preds = %print_bool1348.i
  %puts4342.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.357)
  br label %print_after1355.i

print_false1369.i:                                ; preds = %print_bool1348.i
  %puts4341.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.356)
  br label %print_after1355.i

print_list_body1384.i:                            ; preds = %print_list_value1391.peel.i, %print_list_body1384.i
  %storemerge43394414.i = phi i32 [ %print_list_next1406.i, %print_list_body1384.i ], [ 1, %print_list_value1391.peel.i ]
  %print_list_comma_call1392.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base1394.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1395.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1394.i, i64 %25
  %list_value_base1396.i = load ptr, ptr %list_value_base_slot1395.i, align 8
  %27 = sext i32 %storemerge43394414.i to i64
  %list_value_ptr1397.i = getelementptr inbounds double, ptr %list_value_base1396.i, i64 %27
  %list_value1402.i = load double, ptr %list_value_ptr1397.i, align 8
  %print_inline_number_call1404.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1402.i)
  %print_list_next1406.i = add nuw i32 %storemerge43394414.i, 1
  %print_list_keep_going1387.i = icmp ult i32 %print_list_next1406.i, %list_len1381.i
  br i1 %print_list_keep_going1387.i, label %print_list_body1384.i, label %print_list_after1385.i, !llvm.loop !9

print_list_after1385.i:                           ; preds = %print_list_body1384.i, %print_list_value1391.peel.i, %print_list1350.i
  %puts4340.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.360)
  br label %print_after1355.i

print_list_body1415.i:                            ; preds = %print_list_value1422.peel.i, %print_list_body1415.i
  %storemerge43354412.i = phi i32 [ %print_list_next1437.i, %print_list_body1415.i ], [ 1, %print_list_value1422.peel.i ]
  %print_list_comma_call1423.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base1425.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1426.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1425.i, i64 %26
  %list_value_base1427.i = load ptr, ptr %list_value_base_slot1426.i, align 8
  %28 = sext i32 %storemerge43354412.i to i64
  %list_value_ptr1428.i = getelementptr inbounds double, ptr %list_value_base1427.i, i64 %28
  %list_value1433.i = load double, ptr %list_value_ptr1428.i, align 8
  %print_inline_number_call1435.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1433.i)
  %print_list_next1437.i = add nuw i32 %storemerge43354412.i, 1
  %print_list_keep_going1418.i = icmp ult i32 %print_list_next1437.i, %list_len1412.i
  br i1 %print_list_keep_going1418.i, label %print_list_body1415.i, label %print_tuple_close1439.i, !llvm.loop !10

print_tuple_single_comma1438.i:                   ; preds = %print_list_value1422.peel.i
  %putchar4336.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1439.i

print_tuple_close1439.i:                          ; preds = %print_list_body1415.i, %print_tuple_single_comma1438.i, %print_tuple1351.i
  %puts4337.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  br label %print_after1355.i

print_bool1554.i:                                 ; preds = %print_after1355.i
  %bool_true1573.i = fcmp ueq double %list_value1141.i, 0.000000e+00
  br i1 %bool_true1573.i, label %print_false1575.i, label %print_true1574.i

print_string1555.i:                               ; preds = %print_after1355.i
  %string_id1578.i = fptoui double %list_value1141.i to i32
  %string_ptrs_base1579.i = load ptr, ptr @pyib_string_ptrs, align 8
  %29 = sext i32 %string_id1578.i to i64
  %string_ptr_slot1580.i = getelementptr inbounds ptr, ptr %string_ptrs_base1579.i, i64 %29
  %string_ptr1581.i = load ptr, ptr %string_ptr_slot1580.i, align 8
  %puts4344.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1581.i)
  br label %print_after1561.i

print_list1556.i:                                 ; preds = %print_after1355.i
  %putchar4350.i = tail call i32 @putchar(i32 91)
  %list_len_id1584.i = fptoui double %list_value1141.i to i32
  %list_length_ptr_base1585.i = load ptr, ptr @pyib_list_lengths, align 8
  %30 = sext i32 %list_len_id1584.i to i64
  %list_length_ptr1586.i = getelementptr inbounds i32, ptr %list_length_ptr_base1585.i, i64 %30
  %list_len1587.i = load i32, ptr %list_length_ptr1586.i, align 4
  %print_list_keep_going15934417.not.i = icmp eq i32 %list_len1587.i, 0
  br i1 %print_list_keep_going15934417.not.i, label %print_list_after1591.i, label %print_list_value1597.peel.i

print_list_value1597.peel.i:                      ; preds = %print_list1556.i
  %list_value_base_slot_base1600.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1601.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1600.peel.i, i64 %30
  %list_value_base1602.peel.i = load ptr, ptr %list_value_base_slot1601.peel.i, align 8
  %list_value1608.peel.i = load double, ptr %list_value_base1602.peel.i, align 8
  %print_inline_number_call1610.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1608.peel.i)
  %print_list_keep_going1593.peel.not.i = icmp eq i32 %list_len1587.i, 1
  br i1 %print_list_keep_going1593.peel.not.i, label %print_list_after1591.i, label %print_list_body1590.i

print_tuple1557.i:                                ; preds = %print_after1355.i
  %putchar4346.i = tail call i32 @putchar(i32 40)
  %list_len_id1615.i = fptoui double %list_value1141.i to i32
  %list_length_ptr_base1616.i = load ptr, ptr @pyib_list_lengths, align 8
  %31 = sext i32 %list_len_id1615.i to i64
  %list_length_ptr1617.i = getelementptr inbounds i32, ptr %list_length_ptr_base1616.i, i64 %31
  %list_len1618.i = load i32, ptr %list_length_ptr1617.i, align 4
  %cond4474.i = icmp eq i32 %list_len1618.i, 0
  br i1 %cond4474.i, label %print_tuple_close1645.i, label %print_list_value1628.peel.i

print_list_value1628.peel.i:                      ; preds = %print_tuple1557.i
  %list_value_base_slot_base1631.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1632.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1631.peel.i, i64 %31
  %list_value_base1633.peel.i = load ptr, ptr %list_value_base_slot1632.peel.i, align 8
  %list_value1639.peel.i = load double, ptr %list_value_base1633.peel.i, align 8
  %print_inline_number_call1641.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1639.peel.i)
  %cond4475.i = icmp eq i32 %list_len1618.i, 1
  br i1 %cond4475.i, label %print_tuple_single_comma1644.i, label %print_list_body1621.i

print_dict1558.i:                                 ; preds = %print_after1355.i
  %putchar4345.i = tail call i32 @putchar(i32 123)
  unreachable

print_none1559.i:                                 ; preds = %print_after1355.i
  %puts4343.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.353)
  br label %print_after1561.i

print_number1560.i:                               ; preds = %print_after1355.i
  %print_number_call1693.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_value1141.i)
  br label %print_after1561.i

print_after1561.i:                                ; preds = %print_tuple_close1645.i, %print_list_after1591.i, %print_false1575.i, %print_true1574.i, %print_number1560.i, %print_none1559.i, %print_string1555.i
  switch i32 %list_tag1157.i, label %print_number1722.i [
    i32 1, label %print_bool1716.i
    i32 5, label %print_list1718.i
    i32 7, label %print_tuple1719.i
    i32 6, label %print_dict1720.i
    i32 4, label %print_string1717.i
    i32 10, label %print_none1721.i
  ]

print_true1574.i:                                 ; preds = %print_bool1554.i
  %puts4354.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.357)
  br label %print_after1561.i

print_false1575.i:                                ; preds = %print_bool1554.i
  %puts4353.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.356)
  br label %print_after1561.i

print_list_body1590.i:                            ; preds = %print_list_value1597.peel.i, %print_list_body1590.i
  %storemerge43514418.i = phi i32 [ %print_list_next1612.i, %print_list_body1590.i ], [ 1, %print_list_value1597.peel.i ]
  %print_list_comma_call1598.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base1600.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1601.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1600.i, i64 %30
  %list_value_base1602.i = load ptr, ptr %list_value_base_slot1601.i, align 8
  %32 = sext i32 %storemerge43514418.i to i64
  %list_value_ptr1603.i = getelementptr inbounds double, ptr %list_value_base1602.i, i64 %32
  %list_value1608.i = load double, ptr %list_value_ptr1603.i, align 8
  %print_inline_number_call1610.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1608.i)
  %print_list_next1612.i = add nuw i32 %storemerge43514418.i, 1
  %print_list_keep_going1593.i = icmp ult i32 %print_list_next1612.i, %list_len1587.i
  br i1 %print_list_keep_going1593.i, label %print_list_body1590.i, label %print_list_after1591.i, !llvm.loop !11

print_list_after1591.i:                           ; preds = %print_list_body1590.i, %print_list_value1597.peel.i, %print_list1556.i
  %puts4352.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.360)
  br label %print_after1561.i

print_list_body1621.i:                            ; preds = %print_list_value1628.peel.i, %print_list_body1621.i
  %storemerge43474416.i = phi i32 [ %print_list_next1643.i, %print_list_body1621.i ], [ 1, %print_list_value1628.peel.i ]
  %print_list_comma_call1629.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base1631.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1632.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1631.i, i64 %31
  %list_value_base1633.i = load ptr, ptr %list_value_base_slot1632.i, align 8
  %33 = sext i32 %storemerge43474416.i to i64
  %list_value_ptr1634.i = getelementptr inbounds double, ptr %list_value_base1633.i, i64 %33
  %list_value1639.i = load double, ptr %list_value_ptr1634.i, align 8
  %print_inline_number_call1641.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1639.i)
  %print_list_next1643.i = add nuw i32 %storemerge43474416.i, 1
  %print_list_keep_going1624.i = icmp ult i32 %print_list_next1643.i, %list_len1618.i
  br i1 %print_list_keep_going1624.i, label %print_list_body1621.i, label %print_tuple_close1645.i, !llvm.loop !12

print_tuple_single_comma1644.i:                   ; preds = %print_list_value1628.peel.i
  %putchar4348.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1645.i

print_tuple_close1645.i:                          ; preds = %print_list_body1621.i, %print_tuple_single_comma1644.i, %print_tuple1557.i
  %puts4349.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  br label %print_after1561.i

print_bool1716.i:                                 ; preds = %print_after1561.i
  %bool_true1735.i = fcmp ueq double %list_value1156.i, 0.000000e+00
  br i1 %bool_true1735.i, label %print_false1737.i, label %print_true1736.i

print_string1717.i:                               ; preds = %print_after1561.i
  %string_id1740.i = fptoui double %list_value1156.i to i32
  %string_ptrs_base1741.i = load ptr, ptr @pyib_string_ptrs, align 8
  %34 = sext i32 %string_id1740.i to i64
  %string_ptr_slot1742.i = getelementptr inbounds ptr, ptr %string_ptrs_base1741.i, i64 %34
  %string_ptr1743.i = load ptr, ptr %string_ptr_slot1742.i, align 8
  %puts4356.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1743.i)
  br label %print_after1723.i

print_list1718.i:                                 ; preds = %print_after1561.i
  %putchar4362.i = tail call i32 @putchar(i32 91)
  %list_len_id1746.i = fptoui double %list_value1156.i to i32
  %list_length_ptr_base1747.i = load ptr, ptr @pyib_list_lengths, align 8
  %35 = sext i32 %list_len_id1746.i to i64
  %list_length_ptr1748.i = getelementptr inbounds i32, ptr %list_length_ptr_base1747.i, i64 %35
  %list_len1749.i = load i32, ptr %list_length_ptr1748.i, align 4
  %print_list_keep_going17554421.not.i = icmp eq i32 %list_len1749.i, 0
  br i1 %print_list_keep_going17554421.not.i, label %print_list_after1753.i, label %print_list_value1759.peel.i

print_list_value1759.peel.i:                      ; preds = %print_list1718.i
  %list_value_base_slot_base1762.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1763.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1762.peel.i, i64 %35
  %list_value_base1764.peel.i = load ptr, ptr %list_value_base_slot1763.peel.i, align 8
  %list_value1770.peel.i = load double, ptr %list_value_base1764.peel.i, align 8
  %print_inline_number_call1772.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1770.peel.i)
  %print_list_keep_going1755.peel.not.i = icmp eq i32 %list_len1749.i, 1
  br i1 %print_list_keep_going1755.peel.not.i, label %print_list_after1753.i, label %print_list_body1752.i

print_tuple1719.i:                                ; preds = %print_after1561.i
  %putchar4358.i = tail call i32 @putchar(i32 40)
  %list_len_id1777.i = fptoui double %list_value1156.i to i32
  %list_length_ptr_base1778.i = load ptr, ptr @pyib_list_lengths, align 8
  %36 = sext i32 %list_len_id1777.i to i64
  %list_length_ptr1779.i = getelementptr inbounds i32, ptr %list_length_ptr_base1778.i, i64 %36
  %list_len1780.i = load i32, ptr %list_length_ptr1779.i, align 4
  %cond4476.i = icmp eq i32 %list_len1780.i, 0
  br i1 %cond4476.i, label %print_tuple_close1807.i, label %print_list_value1790.peel.i

print_list_value1790.peel.i:                      ; preds = %print_tuple1719.i
  %list_value_base_slot_base1793.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1794.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1793.peel.i, i64 %36
  %list_value_base1795.peel.i = load ptr, ptr %list_value_base_slot1794.peel.i, align 8
  %list_value1801.peel.i = load double, ptr %list_value_base1795.peel.i, align 8
  %print_inline_number_call1803.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1801.peel.i)
  %cond4477.i = icmp eq i32 %list_len1780.i, 1
  br i1 %cond4477.i, label %print_tuple_single_comma1806.i, label %print_list_body1783.i

print_dict1720.i:                                 ; preds = %print_after1561.i
  %putchar4357.i = tail call i32 @putchar(i32 123)
  unreachable

print_none1721.i:                                 ; preds = %print_after1561.i
  %puts4355.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.353)
  br label %print_after1723.i

print_number1722.i:                               ; preds = %print_after1561.i
  %print_number_call1855.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %list_value1156.i)
  br label %print_after1723.i

print_after1723.i:                                ; preds = %print_tuple_close1807.i, %print_list_after1753.i, %print_false1737.i, %print_true1736.i, %print_number1722.i, %print_none1721.i, %print_string1717.i
  %list_id1866.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1867.i = add i32 %list_id1866.i, 1
  store i32 %next_list_id1867.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1868.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1869.not.i = icmp ult i32 %list_id1866.i, %list_table_capacity1868.i
  br i1 %list_table_needs_growth1869.not.i, label %list_table_grow_after1871.i, label %list_table_grow1870.i

print_true1736.i:                                 ; preds = %print_bool1716.i
  %puts4366.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.357)
  br label %print_after1723.i

print_false1737.i:                                ; preds = %print_bool1716.i
  %puts4365.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.356)
  br label %print_after1723.i

print_list_body1752.i:                            ; preds = %print_list_value1759.peel.i, %print_list_body1752.i
  %storemerge43634422.i = phi i32 [ %print_list_next1774.i, %print_list_body1752.i ], [ 1, %print_list_value1759.peel.i ]
  %print_list_comma_call1760.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base1762.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1763.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1762.i, i64 %35
  %list_value_base1764.i = load ptr, ptr %list_value_base_slot1763.i, align 8
  %37 = sext i32 %storemerge43634422.i to i64
  %list_value_ptr1765.i = getelementptr inbounds double, ptr %list_value_base1764.i, i64 %37
  %list_value1770.i = load double, ptr %list_value_ptr1765.i, align 8
  %print_inline_number_call1772.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1770.i)
  %print_list_next1774.i = add nuw i32 %storemerge43634422.i, 1
  %print_list_keep_going1755.i = icmp ult i32 %print_list_next1774.i, %list_len1749.i
  br i1 %print_list_keep_going1755.i, label %print_list_body1752.i, label %print_list_after1753.i, !llvm.loop !13

print_list_after1753.i:                           ; preds = %print_list_body1752.i, %print_list_value1759.peel.i, %print_list1718.i
  %puts4364.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.360)
  br label %print_after1723.i

print_list_body1783.i:                            ; preds = %print_list_value1790.peel.i, %print_list_body1783.i
  %storemerge43594420.i = phi i32 [ %print_list_next1805.i, %print_list_body1783.i ], [ 1, %print_list_value1790.peel.i ]
  %print_list_comma_call1791.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base1793.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1794.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1793.i, i64 %36
  %list_value_base1795.i = load ptr, ptr %list_value_base_slot1794.i, align 8
  %38 = sext i32 %storemerge43594420.i to i64
  %list_value_ptr1796.i = getelementptr inbounds double, ptr %list_value_base1795.i, i64 %38
  %list_value1801.i = load double, ptr %list_value_ptr1796.i, align 8
  %print_inline_number_call1803.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value1801.i)
  %print_list_next1805.i = add nuw i32 %storemerge43594420.i, 1
  %print_list_keep_going1786.i = icmp ult i32 %print_list_next1805.i, %list_len1780.i
  br i1 %print_list_keep_going1786.i, label %print_list_body1783.i, label %print_tuple_close1807.i, !llvm.loop !14

print_tuple_single_comma1806.i:                   ; preds = %print_list_value1790.peel.i
  %putchar4360.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1807.i

print_tuple_close1807.i:                          ; preds = %print_list_body1783.i, %print_tuple_single_comma1806.i, %print_tuple1719.i
  %puts4361.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  br label %print_after1723.i

list_table_grow1870.i:                            ; preds = %print_after1723.i
  %list_table_is_empty1872.i = icmp eq i32 %list_table_capacity1868.i, 0
  %list_table_doubled1873.i = shl i32 %list_table_capacity1868.i, 1
  %list_table_new_capacity1874.i = select i1 %list_table_is_empty1872.i, i32 256, i32 %list_table_doubled1873.i
  %list_table_ptr_bytes1875.i = shl i32 %list_table_new_capacity1874.i, 3
  %list_table_i32_bytes1876.i = shl i32 %list_table_new_capacity1874.i, 2
  %list_table_old1877.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1878.i = tail call ptr @realloc(ptr %list_table_old1877.i, i32 %list_table_ptr_bytes1875.i)
  store ptr %list_table_new1878.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1879.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1880.i = tail call ptr @realloc(ptr %list_table_old1879.i, i32 %list_table_ptr_bytes1875.i)
  store ptr %list_table_new1880.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1881.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1882.i = tail call ptr @realloc(ptr %list_table_old1881.i, i32 %list_table_i32_bytes1876.i)
  store ptr %list_table_new1882.i, ptr @pyib_list_lengths, align 8
  %list_table_old1883.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1884.i = tail call ptr @realloc(ptr %list_table_old1883.i, i32 %list_table_i32_bytes1876.i)
  store ptr %list_table_new1884.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1874.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1871.i

list_table_grow_after1871.i:                      ; preds = %list_table_grow1870.i, %print_after1723.i
  %list_length_ptr_base1885.i = load ptr, ptr @pyib_list_lengths, align 8
  %39 = sext i32 %list_id1866.i to i64
  %list_length_ptr1886.i = getelementptr inbounds i32, ptr %list_length_ptr_base1885.i, i64 %39
  store i32 0, ptr %list_length_ptr1886.i, align 4
  %list_capacity_ptr_base1887.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1888.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1887.i, i64 %39
  store i32 8, ptr %list_capacity_ptr1888.i, align 4
  %list_values_alloc1889.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1890.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1891.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1892.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1891.i, i64 %39
  %list_tag_base_slot_base1893.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1894.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1893.i, i64 %39
  store ptr %list_values_alloc1889.i, ptr %list_value_base_slot1892.i, align 8
  store ptr %list_tags_alloc1890.i, ptr %list_tag_base_slot1894.i, align 8
  %list_length_ptr_base1897.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1898.i = getelementptr inbounds i32, ptr %list_length_ptr_base1897.i, i64 %39
  %list_len1899.i = load i32, ptr %list_length_ptr1898.i, align 4
  %list_capacity_ptr_base1901.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1902.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1901.i, i64 %39
  %list_capacity1903.i = load i32, ptr %list_capacity_ptr1902.i, align 4
  %list_needs_growth1904.not.i = icmp ult i32 %list_len1899.i, %list_capacity1903.i
  br i1 %list_needs_growth1904.not.i, label %list_grow_after1906.i, label %list_grow1905.i

list_grow1905.i:                                  ; preds = %list_table_grow_after1871.i
  %list_capacity_doubled1907.i = shl i32 %list_capacity1903.i, 1
  %list_required_capacity1908.i = add i32 %list_len1899.i, 1
  %list_new_capacity1910.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1907.i, i32 %list_required_capacity1908.i)
  %list_value_bytes1911.i = shl i32 %list_new_capacity1910.i, 3
  %list_tag_bytes1912.i = shl i32 %list_new_capacity1910.i, 2
  %old_list_values1917.i = load ptr, ptr %list_value_base_slot1892.i, align 8
  %new_list_values1919.i = tail call ptr @realloc(ptr %old_list_values1917.i, i32 %list_value_bytes1911.i)
  %new_list_tags1920.i = tail call ptr @realloc(ptr %list_tags_alloc1890.i, i32 %list_tag_bytes1912.i)
  store ptr %new_list_values1919.i, ptr %list_value_base_slot1892.i, align 8
  store ptr %new_list_tags1920.i, ptr %list_tag_base_slot1894.i, align 8
  store i32 %list_new_capacity1910.i, ptr %list_capacity_ptr1902.i, align 4
  br label %list_grow_after1906.i

list_grow_after1906.i:                            ; preds = %list_grow1905.i, %list_table_grow_after1871.i
  %list_value_base_slot_base1922.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1923.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1922.i, i64 %39
  %list_value_base1924.i = load ptr, ptr %list_value_base_slot1923.i, align 8
  %40 = sext i32 %list_len1899.i to i64
  %list_value_ptr1925.i = getelementptr inbounds double, ptr %list_value_base1924.i, i64 %40
  %list_tag_base_slot_base1926.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1927.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1926.i, i64 %39
  %list_tag_base1928.i = load ptr, ptr %list_tag_base_slot1927.i, align 8
  %list_tag_ptr1929.i = getelementptr inbounds i32, ptr %list_tag_base1928.i, i64 %40
  store double 7.000000e+00, ptr %list_value_ptr1925.i, align 8
  store i32 0, ptr %list_tag_ptr1929.i, align 4
  %list_len_inc1930.i = add i32 %list_len1899.i, 1
  store i32 %list_len_inc1930.i, ptr %list_length_ptr1898.i, align 4
  %putchar4367.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base2015.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2016.i = getelementptr inbounds i32, ptr %list_length_ptr_base2015.i, i64 %39
  %list_len2017.i = load i32, ptr %list_length_ptr2016.i, align 4
  %cond4478.i = icmp eq i32 %list_len2017.i, 0
  br i1 %cond4478.i, label %print_tuple_close2044.i, label %print_list_value2027.peel.i

print_list_value2027.peel.i:                      ; preds = %list_grow_after1906.i
  %list_value_base_slot_base2030.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2031.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2030.peel.i, i64 %39
  %list_value_base2032.peel.i = load ptr, ptr %list_value_base_slot2031.peel.i, align 8
  %list_value2038.peel.i = load double, ptr %list_value_base2032.peel.i, align 8
  %print_inline_number_call2040.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value2038.peel.i)
  %cond4479.i = icmp eq i32 %list_len2017.i, 1
  br i1 %cond4479.i, label %print_tuple_single_comma2043.i, label %print_list_body2020.i

print_list_body2020.i:                            ; preds = %print_list_value2027.peel.i, %print_list_body2020.i
  %storemerge43684424.i = phi i32 [ %print_list_next2042.i, %print_list_body2020.i ], [ 1, %print_list_value2027.peel.i ]
  %print_list_comma_call2028.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base2030.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2031.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2030.i, i64 %39
  %list_value_base2032.i = load ptr, ptr %list_value_base_slot2031.i, align 8
  %41 = sext i32 %storemerge43684424.i to i64
  %list_value_ptr2033.i = getelementptr inbounds double, ptr %list_value_base2032.i, i64 %41
  %list_value2038.i = load double, ptr %list_value_ptr2033.i, align 8
  %print_inline_number_call2040.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value2038.i)
  %print_list_next2042.i = add nuw i32 %storemerge43684424.i, 1
  %print_list_keep_going2023.i = icmp ult i32 %print_list_next2042.i, %list_len2017.i
  br i1 %print_list_keep_going2023.i, label %print_list_body2020.i, label %print_tuple_close2044.i, !llvm.loop !15

print_tuple_single_comma2043.i:                   ; preds = %print_list_value2027.peel.i
  %putchar4369.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2044.i

print_tuple_close2044.i:                          ; preds = %print_list_body2020.i, %print_tuple_single_comma2043.i, %list_grow_after1906.i
  %puts4370.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  %list_id2103.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2104.i = add i32 %list_id2103.i, 1
  store i32 %next_list_id2104.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity2105.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2106.not.i = icmp ult i32 %list_id2103.i, %list_table_capacity2105.i
  br i1 %list_table_needs_growth2106.not.i, label %list_table_grow_after2108.i, label %list_table_grow2107.i

list_table_grow2107.i:                            ; preds = %print_tuple_close2044.i
  %list_table_is_empty2109.i = icmp eq i32 %list_table_capacity2105.i, 0
  %list_table_doubled2110.i = shl i32 %list_table_capacity2105.i, 1
  %list_table_new_capacity2111.i = select i1 %list_table_is_empty2109.i, i32 256, i32 %list_table_doubled2110.i
  %list_table_ptr_bytes2112.i = shl i32 %list_table_new_capacity2111.i, 3
  %list_table_i32_bytes2113.i = shl i32 %list_table_new_capacity2111.i, 2
  %list_table_old2114.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2115.i = tail call ptr @realloc(ptr %list_table_old2114.i, i32 %list_table_ptr_bytes2112.i)
  store ptr %list_table_new2115.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2116.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2117.i = tail call ptr @realloc(ptr %list_table_old2116.i, i32 %list_table_ptr_bytes2112.i)
  store ptr %list_table_new2117.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2118.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2119.i = tail call ptr @realloc(ptr %list_table_old2118.i, i32 %list_table_i32_bytes2113.i)
  store ptr %list_table_new2119.i, ptr @pyib_list_lengths, align 8
  %list_table_old2120.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2121.i = tail call ptr @realloc(ptr %list_table_old2120.i, i32 %list_table_i32_bytes2113.i)
  store ptr %list_table_new2121.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2111.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2108.i

list_table_grow_after2108.i:                      ; preds = %list_table_grow2107.i, %print_tuple_close2044.i
  %list_length_ptr_base2122.i = load ptr, ptr @pyib_list_lengths, align 8
  %42 = sext i32 %list_id2103.i to i64
  %list_length_ptr2123.i = getelementptr inbounds i32, ptr %list_length_ptr_base2122.i, i64 %42
  store i32 0, ptr %list_length_ptr2123.i, align 4
  %list_capacity_ptr_base2124.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2125.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2124.i, i64 %42
  store i32 8, ptr %list_capacity_ptr2125.i, align 4
  %list_values_alloc2126.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2127.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2128.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2129.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2128.i, i64 %42
  %list_tag_base_slot_base2130.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2131.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2130.i, i64 %42
  store ptr %list_values_alloc2126.i, ptr %list_value_base_slot2129.i, align 8
  store ptr %list_tags_alloc2127.i, ptr %list_tag_base_slot2131.i, align 8
  %putchar4371.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base2217.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2218.i = getelementptr inbounds i32, ptr %list_length_ptr_base2217.i, i64 %42
  %list_len2219.i = load i32, ptr %list_length_ptr2218.i, align 4
  %cond4480.i = icmp eq i32 %list_len2219.i, 0
  br i1 %cond4480.i, label %print_tuple_close2246.i, label %print_list_value2229.peel.i

print_list_value2229.peel.i:                      ; preds = %list_table_grow_after2108.i
  %list_value_base_slot_base2232.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2233.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2232.peel.i, i64 %42
  %list_value_base2234.peel.i = load ptr, ptr %list_value_base_slot2233.peel.i, align 8
  %list_value2240.peel.i = load double, ptr %list_value_base2234.peel.i, align 8
  %print_inline_number_call2242.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value2240.peel.i)
  %cond4481.i = icmp eq i32 %list_len2219.i, 1
  br i1 %cond4481.i, label %print_tuple_single_comma2245.i, label %print_list_body2222.i

print_list_body2222.i:                            ; preds = %print_list_value2229.peel.i, %print_list_body2222.i
  %storemerge43724426.i = phi i32 [ %print_list_next2244.i, %print_list_body2222.i ], [ 1, %print_list_value2229.peel.i ]
  %print_list_comma_call2230.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base2232.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2233.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2232.i, i64 %42
  %list_value_base2234.i = load ptr, ptr %list_value_base_slot2233.i, align 8
  %43 = sext i32 %storemerge43724426.i to i64
  %list_value_ptr2235.i = getelementptr inbounds double, ptr %list_value_base2234.i, i64 %43
  %list_value2240.i = load double, ptr %list_value_ptr2235.i, align 8
  %print_inline_number_call2242.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value2240.i)
  %print_list_next2244.i = add nuw i32 %storemerge43724426.i, 1
  %print_list_keep_going2225.i = icmp ult i32 %print_list_next2244.i, %list_len2219.i
  br i1 %print_list_keep_going2225.i, label %print_list_body2222.i, label %print_tuple_close2246.i, !llvm.loop !16

print_tuple_single_comma2245.i:                   ; preds = %print_list_value2229.peel.i
  %putchar4373.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2246.i

print_tuple_close2246.i:                          ; preds = %print_list_body2222.i, %print_tuple_single_comma2245.i, %list_table_grow_after2108.i
  %puts4374.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  %list_length_ptr_base2318.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2319.i = getelementptr inbounds i32, ptr %list_length_ptr_base2318.i, i64 %42
  %list_len2320.i = load i32, ptr %list_length_ptr2319.i, align 4
  %len_f642321.i = uitofp i32 %list_len2320.i to double
  %print_number_call2471.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %len_f642321.i)
  %list_id2492.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2493.i = add i32 %list_id2492.i, 1
  store i32 %next_list_id2493.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity2494.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2495.not.i = icmp ult i32 %list_id2492.i, %list_table_capacity2494.i
  br i1 %list_table_needs_growth2495.not.i, label %list_table_grow_after2497.i, label %list_table_grow2496.i

list_table_grow2496.i:                            ; preds = %print_tuple_close2246.i
  %list_table_is_empty2498.i = icmp eq i32 %list_table_capacity2494.i, 0
  %list_table_doubled2499.i = shl i32 %list_table_capacity2494.i, 1
  %list_table_new_capacity2500.i = select i1 %list_table_is_empty2498.i, i32 256, i32 %list_table_doubled2499.i
  %list_table_ptr_bytes2501.i = shl i32 %list_table_new_capacity2500.i, 3
  %list_table_i32_bytes2502.i = shl i32 %list_table_new_capacity2500.i, 2
  %list_table_old2503.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2504.i = tail call ptr @realloc(ptr %list_table_old2503.i, i32 %list_table_ptr_bytes2501.i)
  store ptr %list_table_new2504.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2505.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2506.i = tail call ptr @realloc(ptr %list_table_old2505.i, i32 %list_table_ptr_bytes2501.i)
  store ptr %list_table_new2506.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2507.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2508.i = tail call ptr @realloc(ptr %list_table_old2507.i, i32 %list_table_i32_bytes2502.i)
  store ptr %list_table_new2508.i, ptr @pyib_list_lengths, align 8
  %list_table_old2509.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2510.i = tail call ptr @realloc(ptr %list_table_old2509.i, i32 %list_table_i32_bytes2502.i)
  store ptr %list_table_new2510.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2500.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2497.i

list_table_grow_after2497.i:                      ; preds = %list_table_grow2496.i, %print_tuple_close2246.i
  %list_length_ptr_base2511.i = load ptr, ptr @pyib_list_lengths, align 8
  %44 = sext i32 %list_id2492.i to i64
  %list_length_ptr2512.i = getelementptr inbounds i32, ptr %list_length_ptr_base2511.i, i64 %44
  store i32 0, ptr %list_length_ptr2512.i, align 4
  %list_capacity_ptr_base2513.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2514.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2513.i, i64 %44
  store i32 8, ptr %list_capacity_ptr2514.i, align 4
  %list_values_alloc2515.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2516.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2517.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2518.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2517.i, i64 %44
  %list_tag_base_slot_base2519.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2520.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2519.i, i64 %44
  store ptr %list_values_alloc2515.i, ptr %list_value_base_slot2518.i, align 8
  store ptr %list_tags_alloc2516.i, ptr %list_tag_base_slot2520.i, align 8
  %list_length_ptr_base2523.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2524.i = getelementptr inbounds i32, ptr %list_length_ptr_base2523.i, i64 %44
  %list_len2525.i = load i32, ptr %list_length_ptr2524.i, align 4
  %list_capacity_ptr_base2527.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2528.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2527.i, i64 %44
  %list_capacity2529.i = load i32, ptr %list_capacity_ptr2528.i, align 4
  %list_needs_growth2530.not.i = icmp ult i32 %list_len2525.i, %list_capacity2529.i
  br i1 %list_needs_growth2530.not.i, label %list_grow_after2532.i, label %list_grow2531.i

list_grow2531.i:                                  ; preds = %list_table_grow_after2497.i
  %list_capacity_doubled2533.i = shl i32 %list_capacity2529.i, 1
  %list_required_capacity2534.i = add i32 %list_len2525.i, 1
  %list_new_capacity2536.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2533.i, i32 %list_required_capacity2534.i)
  %list_value_bytes2537.i = shl i32 %list_new_capacity2536.i, 3
  %list_tag_bytes2538.i = shl i32 %list_new_capacity2536.i, 2
  %old_list_values2543.i = load ptr, ptr %list_value_base_slot2518.i, align 8
  %new_list_values2545.i = tail call ptr @realloc(ptr %old_list_values2543.i, i32 %list_value_bytes2537.i)
  %new_list_tags2546.i = tail call ptr @realloc(ptr %list_tags_alloc2516.i, i32 %list_tag_bytes2538.i)
  store ptr %new_list_values2545.i, ptr %list_value_base_slot2518.i, align 8
  store ptr %new_list_tags2546.i, ptr %list_tag_base_slot2520.i, align 8
  store i32 %list_new_capacity2536.i, ptr %list_capacity_ptr2528.i, align 4
  br label %list_grow_after2532.i

list_grow_after2532.i:                            ; preds = %list_grow2531.i, %list_table_grow_after2497.i
  %list_value_base_slot_base2548.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2549.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2548.i, i64 %44
  %list_value_base2550.i = load ptr, ptr %list_value_base_slot2549.i, align 8
  %45 = sext i32 %list_len2525.i to i64
  %list_value_ptr2551.i = getelementptr inbounds double, ptr %list_value_base2550.i, i64 %45
  %list_tag_base_slot_base2552.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2553.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2552.i, i64 %44
  %list_tag_base2554.i = load ptr, ptr %list_tag_base_slot2553.i, align 8
  %list_tag_ptr2555.i = getelementptr inbounds i32, ptr %list_tag_base2554.i, i64 %45
  store double 4.000000e+00, ptr %list_value_ptr2551.i, align 8
  store i32 0, ptr %list_tag_ptr2555.i, align 4
  %list_len_inc2556.i = add i32 %list_len2525.i, 1
  store i32 %list_len_inc2556.i, ptr %list_length_ptr2524.i, align 4
  %list_length_ptr_base2558.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2559.i = getelementptr inbounds i32, ptr %list_length_ptr_base2558.i, i64 %44
  %list_len2560.i = load i32, ptr %list_length_ptr2559.i, align 4
  %list_capacity_ptr_base2562.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2563.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2562.i, i64 %44
  %list_capacity2564.i = load i32, ptr %list_capacity_ptr2563.i, align 4
  %list_needs_growth2565.not.i = icmp ult i32 %list_len2560.i, %list_capacity2564.i
  br i1 %list_needs_growth2565.not.i, label %list_grow_after2567.i, label %list_grow2566.i

list_grow2566.i:                                  ; preds = %list_grow_after2532.i
  %list_capacity_doubled2568.i = shl i32 %list_capacity2564.i, 1
  %list_required_capacity2569.i = add i32 %list_len2560.i, 1
  %list_new_capacity2571.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2568.i, i32 %list_required_capacity2569.i)
  %list_value_bytes2572.i = shl i32 %list_new_capacity2571.i, 3
  %list_tag_bytes2573.i = shl i32 %list_new_capacity2571.i, 2
  %old_list_values2578.i = load ptr, ptr %list_value_base_slot2549.i, align 8
  %old_list_tags2579.i = load ptr, ptr %list_tag_base_slot2553.i, align 8
  %new_list_values2580.i = tail call ptr @realloc(ptr %old_list_values2578.i, i32 %list_value_bytes2572.i)
  %new_list_tags2581.i = tail call ptr @realloc(ptr %old_list_tags2579.i, i32 %list_tag_bytes2573.i)
  store ptr %new_list_values2580.i, ptr %list_value_base_slot2549.i, align 8
  store ptr %new_list_tags2581.i, ptr %list_tag_base_slot2553.i, align 8
  store i32 %list_new_capacity2571.i, ptr %list_capacity_ptr2563.i, align 4
  br label %list_grow_after2567.i

list_grow_after2567.i:                            ; preds = %list_grow2566.i, %list_grow_after2532.i
  %list_value_base_slot_base2583.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2584.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2583.i, i64 %44
  %list_value_base2585.i = load ptr, ptr %list_value_base_slot2584.i, align 8
  %46 = sext i32 %list_len2560.i to i64
  %list_value_ptr2586.i = getelementptr inbounds double, ptr %list_value_base2585.i, i64 %46
  %list_tag_base_slot_base2587.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2588.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2587.i, i64 %44
  %list_tag_base2589.i = load ptr, ptr %list_tag_base_slot2588.i, align 8
  %list_tag_ptr2590.i = getelementptr inbounds i32, ptr %list_tag_base2589.i, i64 %46
  store double 5.000000e+00, ptr %list_value_ptr2586.i, align 8
  store i32 0, ptr %list_tag_ptr2590.i, align 4
  %list_len_inc2591.i = add i32 %list_len2560.i, 1
  store i32 %list_len_inc2591.i, ptr %list_length_ptr2559.i, align 4
  %list_length_ptr_base2593.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2594.i = getelementptr inbounds i32, ptr %list_length_ptr_base2593.i, i64 %44
  %list_len2595.i = load i32, ptr %list_length_ptr2594.i, align 4
  %list_capacity_ptr_base2597.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2598.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2597.i, i64 %44
  %list_capacity2599.i = load i32, ptr %list_capacity_ptr2598.i, align 4
  %list_needs_growth2600.not.i = icmp ult i32 %list_len2595.i, %list_capacity2599.i
  br i1 %list_needs_growth2600.not.i, label %list_grow_after2602.i, label %list_grow2601.i

list_grow2601.i:                                  ; preds = %list_grow_after2567.i
  %list_capacity_doubled2603.i = shl i32 %list_capacity2599.i, 1
  %list_required_capacity2604.i = add i32 %list_len2595.i, 1
  %list_new_capacity2606.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2603.i, i32 %list_required_capacity2604.i)
  %list_value_bytes2607.i = shl i32 %list_new_capacity2606.i, 3
  %list_tag_bytes2608.i = shl i32 %list_new_capacity2606.i, 2
  %old_list_values2613.i = load ptr, ptr %list_value_base_slot2584.i, align 8
  %old_list_tags2614.i = load ptr, ptr %list_tag_base_slot2588.i, align 8
  %new_list_values2615.i = tail call ptr @realloc(ptr %old_list_values2613.i, i32 %list_value_bytes2607.i)
  %new_list_tags2616.i = tail call ptr @realloc(ptr %old_list_tags2614.i, i32 %list_tag_bytes2608.i)
  store ptr %new_list_values2615.i, ptr %list_value_base_slot2584.i, align 8
  store ptr %new_list_tags2616.i, ptr %list_tag_base_slot2588.i, align 8
  store i32 %list_new_capacity2606.i, ptr %list_capacity_ptr2598.i, align 4
  br label %list_grow_after2602.i

list_grow_after2602.i:                            ; preds = %list_grow2601.i, %list_grow_after2567.i
  %list_value_base_slot_base2618.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2619.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2618.i, i64 %44
  %list_value_base2620.i = load ptr, ptr %list_value_base_slot2619.i, align 8
  %47 = sext i32 %list_len2595.i to i64
  %list_value_ptr2621.i = getelementptr inbounds double, ptr %list_value_base2620.i, i64 %47
  %list_tag_base_slot_base2622.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2623.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2622.i, i64 %44
  %list_tag_base2624.i = load ptr, ptr %list_tag_base_slot2623.i, align 8
  %list_tag_ptr2625.i = getelementptr inbounds i32, ptr %list_tag_base2624.i, i64 %47
  store double 6.000000e+00, ptr %list_value_ptr2621.i, align 8
  store i32 0, ptr %list_tag_ptr2625.i, align 4
  %list_len_inc2626.i = add i32 %list_len2595.i, 1
  store i32 %list_len_inc2626.i, ptr %list_length_ptr2594.i, align 4
  %list_length_ptr_base2638.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2639.i = getelementptr inbounds i32, ptr %list_length_ptr_base2638.i, i64 %44
  %list_len2640.i = load i32, ptr %list_length_ptr2639.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len2640.i to double
  %iter_has_next_pos4428.not.i = icmp eq i32 %list_len2640.i, 0
  br i1 %iter_has_next_pos4428.not.i, label %b426.i, label %for410_yield.lr.ph.i

for410_yield.lr.ph.i:                             ; preds = %list_grow_after2602.i
  %list_value_base2658.i = load ptr, ptr %list_value_base_slot2619.i, align 8
  br label %for410_yield.i

for410_yield.i:                                   ; preds = %for410_yield.i, %for410_yield.lr.ph.i
  %total_ptr.04430.i = phi double [ 0.000000e+00, %for410_yield.lr.ph.i ], [ %fadd2700.i, %for410_yield.i ]
  %iter_next44274429.i = phi double [ 0.000000e+00, %for410_yield.lr.ph.i ], [ %iter_next.i, %for410_yield.i ]
  %iter_next.i = fadd double %iter_next44274429.i, 1.000000e+00
  %container_iter_index.i = fptoui double %iter_next44274429.i to i32
  %48 = sext i32 %container_iter_index.i to i64
  %list_value_ptr2659.i = getelementptr inbounds double, ptr %list_value_base2658.i, i64 %48
  %list_value2664.i = load double, ptr %list_value_ptr2659.i, align 8
  %fadd2700.i = fadd double %total_ptr.04430.i, %list_value2664.i
  %iter_has_next_pos.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next_pos.i, label %for410_yield.i, label %b426.i

list_table_grow2889.i:                            ; preds = %b426.i
  %list_table_is_empty2891.i = icmp eq i32 %list_table_capacity2887.i, 0
  %list_table_doubled2892.i = shl i32 %list_table_capacity2887.i, 1
  %list_table_new_capacity2893.i = select i1 %list_table_is_empty2891.i, i32 256, i32 %list_table_doubled2892.i
  %list_table_ptr_bytes2894.i = shl i32 %list_table_new_capacity2893.i, 3
  %list_table_i32_bytes2895.i = shl i32 %list_table_new_capacity2893.i, 2
  %list_table_old2896.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2897.i = tail call ptr @realloc(ptr %list_table_old2896.i, i32 %list_table_ptr_bytes2894.i)
  store ptr %list_table_new2897.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2898.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2899.i = tail call ptr @realloc(ptr %list_table_old2898.i, i32 %list_table_ptr_bytes2894.i)
  store ptr %list_table_new2899.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2900.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2901.i = tail call ptr @realloc(ptr %list_table_old2900.i, i32 %list_table_i32_bytes2895.i)
  store ptr %list_table_new2901.i, ptr @pyib_list_lengths, align 8
  %list_table_old2902.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2903.i = tail call ptr @realloc(ptr %list_table_old2902.i, i32 %list_table_i32_bytes2895.i)
  store ptr %list_table_new2903.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2893.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2890.i

list_table_grow_after2890.i:                      ; preds = %list_table_grow2889.i, %b426.i
  %list_length_ptr_base2904.i = load ptr, ptr @pyib_list_lengths, align 8
  %49 = sext i32 %list_id2885.i to i64
  %list_length_ptr2905.i = getelementptr inbounds i32, ptr %list_length_ptr_base2904.i, i64 %49
  store i32 0, ptr %list_length_ptr2905.i, align 4
  %list_capacity_ptr_base2906.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2907.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2906.i, i64 %49
  store i32 8, ptr %list_capacity_ptr2907.i, align 4
  %list_values_alloc2908.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2909.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2910.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2911.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2910.i, i64 %49
  %list_tag_base_slot_base2912.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2913.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2912.i, i64 %49
  store ptr %list_values_alloc2908.i, ptr %list_value_base_slot2911.i, align 8
  store ptr %list_tags_alloc2909.i, ptr %list_tag_base_slot2913.i, align 8
  %list_length_ptr_base2915.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2916.i = getelementptr inbounds i32, ptr %list_length_ptr_base2915.i, i64 %0
  %list_len2917.i = load i32, ptr %list_length_ptr2916.i, align 4
  %list_copy_keep_going4432.not.i = icmp eq i32 %list_len2917.i, 0
  br i1 %list_copy_keep_going4432.not.i, label %list_copy_after.i, label %list_copy_body.i

list_copy_body.i:                                 ; preds = %list_table_grow_after2890.i, %list_grow_after2940.i
  %storemerge43754433.i = phi i32 [ %list_copy_next.i, %list_grow_after2940.i ], [ 0, %list_table_grow_after2890.i ]
  %list_value_base_slot_base2920.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2921.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2920.i, i64 %0
  %list_value_base2922.i = load ptr, ptr %list_value_base_slot2921.i, align 8
  %50 = sext i32 %storemerge43754433.i to i64
  %list_value_ptr2923.i = getelementptr inbounds double, ptr %list_value_base2922.i, i64 %50
  %list_tag_base_slot_base2924.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2925.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2924.i, i64 %0
  %list_tag_base2926.i = load ptr, ptr %list_tag_base_slot2925.i, align 8
  %list_tag_ptr2927.i = getelementptr inbounds i32, ptr %list_tag_base2926.i, i64 %50
  %list_value2928.i = load double, ptr %list_value_ptr2923.i, align 8
  %list_tag2929.i = load i32, ptr %list_tag_ptr2927.i, align 4
  %list_length_ptr_base2931.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2932.i = getelementptr inbounds i32, ptr %list_length_ptr_base2931.i, i64 %49
  %list_len2933.i = load i32, ptr %list_length_ptr2932.i, align 4
  %list_capacity_ptr_base2935.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2936.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2935.i, i64 %49
  %list_capacity2937.i = load i32, ptr %list_capacity_ptr2936.i, align 4
  %list_needs_growth2938.not.i = icmp ult i32 %list_len2933.i, %list_capacity2937.i
  br i1 %list_needs_growth2938.not.i, label %list_grow_after2940.i, label %list_grow2939.i

list_copy_after.i:                                ; preds = %list_grow_after2940.i, %list_table_grow_after2890.i
  %putchar4376.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base3018.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3019.i = getelementptr inbounds i32, ptr %list_length_ptr_base3018.i, i64 %49
  %list_len3020.i = load i32, ptr %list_length_ptr3019.i, align 4
  %print_list_keep_going30264434.not.i = icmp eq i32 %list_len3020.i, 0
  br i1 %print_list_keep_going30264434.not.i, label %print_list_after3024.i, label %print_list_value3030.peel.i

print_list_value3030.peel.i:                      ; preds = %list_copy_after.i
  %list_value_base_slot_base3033.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3034.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3033.peel.i, i64 %49
  %list_value_base3035.peel.i = load ptr, ptr %list_value_base_slot3034.peel.i, align 8
  %list_value3041.peel.i = load double, ptr %list_value_base3035.peel.i, align 8
  %print_inline_number_call3043.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value3041.peel.i)
  %print_list_keep_going3026.peel.not.i = icmp eq i32 %list_len3020.i, 1
  br i1 %print_list_keep_going3026.peel.not.i, label %print_list_after3024.i, label %print_list_body3023.i

list_grow2939.i:                                  ; preds = %list_copy_body.i
  %list_capacity_doubled2941.i = shl i32 %list_capacity2937.i, 1
  %list_required_capacity2942.i = add i32 %list_len2933.i, 1
  %list_new_capacity2944.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2941.i, i32 %list_required_capacity2942.i)
  %list_value_bytes2945.i = shl i32 %list_new_capacity2944.i, 3
  %list_tag_bytes2946.i = shl i32 %list_new_capacity2944.i, 2
  %list_value_base_slot2948.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2920.i, i64 %49
  %list_tag_base_slot2950.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2924.i, i64 %49
  %old_list_values2951.i = load ptr, ptr %list_value_base_slot2948.i, align 8
  %old_list_tags2952.i = load ptr, ptr %list_tag_base_slot2950.i, align 8
  %new_list_values2953.i = tail call ptr @realloc(ptr %old_list_values2951.i, i32 %list_value_bytes2945.i)
  %new_list_tags2954.i = tail call ptr @realloc(ptr %old_list_tags2952.i, i32 %list_tag_bytes2946.i)
  store ptr %new_list_values2953.i, ptr %list_value_base_slot2948.i, align 8
  store ptr %new_list_tags2954.i, ptr %list_tag_base_slot2950.i, align 8
  store i32 %list_new_capacity2944.i, ptr %list_capacity_ptr2936.i, align 4
  br label %list_grow_after2940.i

list_grow_after2940.i:                            ; preds = %list_grow2939.i, %list_copy_body.i
  %list_value_base_slot_base2956.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2957.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2956.i, i64 %49
  %list_value_base2958.i = load ptr, ptr %list_value_base_slot2957.i, align 8
  %51 = sext i32 %list_len2933.i to i64
  %list_value_ptr2959.i = getelementptr inbounds double, ptr %list_value_base2958.i, i64 %51
  %list_tag_base_slot_base2960.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2961.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2960.i, i64 %49
  %list_tag_base2962.i = load ptr, ptr %list_tag_base_slot2961.i, align 8
  %list_tag_ptr2963.i = getelementptr inbounds i32, ptr %list_tag_base2962.i, i64 %51
  store double %list_value2928.i, ptr %list_value_ptr2959.i, align 8
  store i32 %list_tag2929.i, ptr %list_tag_ptr2963.i, align 4
  %list_len_inc2964.i = add i32 %list_len2933.i, 1
  store i32 %list_len_inc2964.i, ptr %list_length_ptr2932.i, align 4
  %list_copy_next.i = add nuw i32 %storemerge43754433.i, 1
  %list_copy_keep_going.i = icmp ult i32 %list_copy_next.i, %list_len2917.i
  br i1 %list_copy_keep_going.i, label %list_copy_body.i, label %list_copy_after.i

print_list_body3023.i:                            ; preds = %print_list_value3030.peel.i, %print_list_body3023.i
  %storemerge43774435.i = phi i32 [ %print_list_next3045.i, %print_list_body3023.i ], [ 1, %print_list_value3030.peel.i ]
  %print_list_comma_call3031.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base3033.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3034.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3033.i, i64 %49
  %list_value_base3035.i = load ptr, ptr %list_value_base_slot3034.i, align 8
  %52 = sext i32 %storemerge43774435.i to i64
  %list_value_ptr3036.i = getelementptr inbounds double, ptr %list_value_base3035.i, i64 %52
  %list_value3041.i = load double, ptr %list_value_ptr3036.i, align 8
  %print_inline_number_call3043.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value3041.i)
  %print_list_next3045.i = add nuw i32 %storemerge43774435.i, 1
  %print_list_keep_going3026.i = icmp ult i32 %print_list_next3045.i, %list_len3020.i
  br i1 %print_list_keep_going3026.i, label %print_list_body3023.i, label %print_list_after3024.i, !llvm.loop !17

print_list_after3024.i:                           ; preds = %print_list_body3023.i, %print_list_value3030.peel.i, %list_copy_after.i
  %puts4378.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.360)
  %list_id3137.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3138.i = add i32 %list_id3137.i, 1
  store i32 %next_list_id3138.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity3139.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3140.not.i = icmp ult i32 %list_id3137.i, %list_table_capacity3139.i
  br i1 %list_table_needs_growth3140.not.i, label %list_table_grow_after3142.i, label %list_table_grow3141.i

list_table_grow3141.i:                            ; preds = %print_list_after3024.i
  %list_table_is_empty3143.i = icmp eq i32 %list_table_capacity3139.i, 0
  %list_table_doubled3144.i = shl i32 %list_table_capacity3139.i, 1
  %list_table_new_capacity3145.i = select i1 %list_table_is_empty3143.i, i32 256, i32 %list_table_doubled3144.i
  %list_table_ptr_bytes3146.i = shl i32 %list_table_new_capacity3145.i, 3
  %list_table_i32_bytes3147.i = shl i32 %list_table_new_capacity3145.i, 2
  %list_table_old3148.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3149.i = tail call ptr @realloc(ptr %list_table_old3148.i, i32 %list_table_ptr_bytes3146.i)
  store ptr %list_table_new3149.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3150.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3151.i = tail call ptr @realloc(ptr %list_table_old3150.i, i32 %list_table_ptr_bytes3146.i)
  store ptr %list_table_new3151.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3152.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3153.i = tail call ptr @realloc(ptr %list_table_old3152.i, i32 %list_table_i32_bytes3147.i)
  store ptr %list_table_new3153.i, ptr @pyib_list_lengths, align 8
  %list_table_old3154.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3155.i = tail call ptr @realloc(ptr %list_table_old3154.i, i32 %list_table_i32_bytes3147.i)
  store ptr %list_table_new3155.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3145.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3142.i

list_table_grow_after3142.i:                      ; preds = %list_table_grow3141.i, %print_list_after3024.i
  %list_length_ptr_base3156.i = load ptr, ptr @pyib_list_lengths, align 8
  %53 = sext i32 %list_id3137.i to i64
  %list_length_ptr3157.i = getelementptr inbounds i32, ptr %list_length_ptr_base3156.i, i64 %53
  store i32 0, ptr %list_length_ptr3157.i, align 4
  %list_capacity_ptr_base3158.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3159.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3158.i, i64 %53
  store i32 8, ptr %list_capacity_ptr3159.i, align 4
  %list_values_alloc3160.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc3161.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3162.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3163.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3162.i, i64 %53
  %list_tag_base_slot_base3164.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3165.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3164.i, i64 %53
  store ptr %list_values_alloc3160.i, ptr %list_value_base_slot3163.i, align 8
  store ptr %list_tags_alloc3161.i, ptr %list_tag_base_slot3165.i, align 8
  %list_id3171.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3172.i = add i32 %list_id3171.i, 1
  store i32 %next_list_id3172.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity3173.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3174.not.i = icmp ult i32 %list_id3171.i, %list_table_capacity3173.i
  br i1 %list_table_needs_growth3174.not.i, label %list_table_grow_after3176.i, label %list_table_grow3175.i

list_table_grow3175.i:                            ; preds = %list_table_grow_after3142.i
  %list_table_is_empty3177.i = icmp eq i32 %list_table_capacity3173.i, 0
  %list_table_doubled3178.i = shl i32 %list_table_capacity3173.i, 1
  %list_table_new_capacity3179.i = select i1 %list_table_is_empty3177.i, i32 256, i32 %list_table_doubled3178.i
  %list_table_ptr_bytes3180.i = shl i32 %list_table_new_capacity3179.i, 3
  %list_table_i32_bytes3181.i = shl i32 %list_table_new_capacity3179.i, 2
  %list_table_new3183.i = tail call ptr @realloc(ptr %list_value_base_slot_base3162.i, i32 %list_table_ptr_bytes3180.i)
  store ptr %list_table_new3183.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3184.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3185.i = tail call ptr @realloc(ptr %list_table_old3184.i, i32 %list_table_ptr_bytes3180.i)
  store ptr %list_table_new3185.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3186.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3187.i = tail call ptr @realloc(ptr %list_table_old3186.i, i32 %list_table_i32_bytes3181.i)
  store ptr %list_table_new3187.i, ptr @pyib_list_lengths, align 8
  %list_table_old3188.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3189.i = tail call ptr @realloc(ptr %list_table_old3188.i, i32 %list_table_i32_bytes3181.i)
  store ptr %list_table_new3189.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3179.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3176.i

list_table_grow_after3176.i:                      ; preds = %list_table_grow3175.i, %list_table_grow_after3142.i
  %list_length_ptr_base3190.i = load ptr, ptr @pyib_list_lengths, align 8
  %54 = sext i32 %list_id3171.i to i64
  %list_length_ptr3191.i = getelementptr inbounds i32, ptr %list_length_ptr_base3190.i, i64 %54
  store i32 0, ptr %list_length_ptr3191.i, align 4
  %list_capacity_ptr_base3192.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3193.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3192.i, i64 %54
  store i32 8, ptr %list_capacity_ptr3193.i, align 4
  %list_values_alloc3194.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc3195.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3196.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3197.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3196.i, i64 %54
  %list_tag_base_slot_base3198.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3199.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3198.i, i64 %54
  store ptr %list_values_alloc3194.i, ptr %list_value_base_slot3197.i, align 8
  store ptr %list_tags_alloc3195.i, ptr %list_tag_base_slot3199.i, align 8
  %list_length_ptr_base3202.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3203.i = getelementptr inbounds i32, ptr %list_length_ptr_base3202.i, i64 %54
  %list_len3204.i = load i32, ptr %list_length_ptr3203.i, align 4
  %list_capacity_ptr_base3206.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3207.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3206.i, i64 %54
  %list_capacity3208.i = load i32, ptr %list_capacity_ptr3207.i, align 4
  %list_needs_growth3209.not.i = icmp ult i32 %list_len3204.i, %list_capacity3208.i
  br i1 %list_needs_growth3209.not.i, label %list_grow_after3211.i, label %list_grow3210.i

list_grow3210.i:                                  ; preds = %list_table_grow_after3176.i
  %list_capacity_doubled3212.i = shl i32 %list_capacity3208.i, 1
  %list_required_capacity3213.i = add i32 %list_len3204.i, 1
  %list_new_capacity3215.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3212.i, i32 %list_required_capacity3213.i)
  %list_value_bytes3216.i = shl i32 %list_new_capacity3215.i, 3
  %list_tag_bytes3217.i = shl i32 %list_new_capacity3215.i, 2
  %old_list_values3222.i = load ptr, ptr %list_value_base_slot3197.i, align 8
  %new_list_values3224.i = tail call ptr @realloc(ptr %old_list_values3222.i, i32 %list_value_bytes3216.i)
  %new_list_tags3225.i = tail call ptr @realloc(ptr %list_tags_alloc3195.i, i32 %list_tag_bytes3217.i)
  store ptr %new_list_values3224.i, ptr %list_value_base_slot3197.i, align 8
  store ptr %new_list_tags3225.i, ptr %list_tag_base_slot3199.i, align 8
  store i32 %list_new_capacity3215.i, ptr %list_capacity_ptr3207.i, align 4
  br label %list_grow_after3211.i

list_grow_after3211.i:                            ; preds = %list_grow3210.i, %list_table_grow_after3176.i
  %list_value_base_slot_base3227.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3228.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3227.i, i64 %54
  %list_value_base3229.i = load ptr, ptr %list_value_base_slot3228.i, align 8
  %55 = sext i32 %list_len3204.i to i64
  %list_value_ptr3230.i = getelementptr inbounds double, ptr %list_value_base3229.i, i64 %55
  %list_tag_base_slot_base3231.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3232.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3231.i, i64 %54
  %list_tag_base3233.i = load ptr, ptr %list_tag_base_slot3232.i, align 8
  %list_tag_ptr3234.i = getelementptr inbounds i32, ptr %list_tag_base3233.i, i64 %55
  store double 9.000000e+00, ptr %list_value_ptr3230.i, align 8
  store i32 0, ptr %list_tag_ptr3234.i, align 4
  %list_len_inc3235.i = add i32 %list_len3204.i, 1
  store i32 %list_len_inc3235.i, ptr %list_length_ptr3203.i, align 4
  %list_length_ptr_base3237.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3238.i = getelementptr inbounds i32, ptr %list_length_ptr_base3237.i, i64 %54
  %list_len3239.i = load i32, ptr %list_length_ptr3238.i, align 4
  %list_capacity_ptr_base3241.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3242.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3241.i, i64 %54
  %list_capacity3243.i = load i32, ptr %list_capacity_ptr3242.i, align 4
  %list_needs_growth3244.not.i = icmp ult i32 %list_len3239.i, %list_capacity3243.i
  br i1 %list_needs_growth3244.not.i, label %list_grow_after3246.i, label %list_grow3245.i

list_grow3245.i:                                  ; preds = %list_grow_after3211.i
  %list_capacity_doubled3247.i = shl i32 %list_capacity3243.i, 1
  %list_required_capacity3248.i = add i32 %list_len3239.i, 1
  %list_new_capacity3250.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3247.i, i32 %list_required_capacity3248.i)
  %list_value_bytes3251.i = shl i32 %list_new_capacity3250.i, 3
  %list_tag_bytes3252.i = shl i32 %list_new_capacity3250.i, 2
  %old_list_values3257.i = load ptr, ptr %list_value_base_slot3228.i, align 8
  %old_list_tags3258.i = load ptr, ptr %list_tag_base_slot3232.i, align 8
  %new_list_values3259.i = tail call ptr @realloc(ptr %old_list_values3257.i, i32 %list_value_bytes3251.i)
  %new_list_tags3260.i = tail call ptr @realloc(ptr %old_list_tags3258.i, i32 %list_tag_bytes3252.i)
  store ptr %new_list_values3259.i, ptr %list_value_base_slot3228.i, align 8
  store ptr %new_list_tags3260.i, ptr %list_tag_base_slot3232.i, align 8
  store i32 %list_new_capacity3250.i, ptr %list_capacity_ptr3242.i, align 4
  br label %list_grow_after3246.i

list_grow_after3246.i:                            ; preds = %list_grow3245.i, %list_grow_after3211.i
  %list_value_base_slot_base3262.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3263.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3262.i, i64 %54
  %list_value_base3264.i = load ptr, ptr %list_value_base_slot3263.i, align 8
  %56 = sext i32 %list_len3239.i to i64
  %list_value_ptr3265.i = getelementptr inbounds double, ptr %list_value_base3264.i, i64 %56
  %list_tag_base_slot_base3266.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3267.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3266.i, i64 %54
  %list_tag_base3268.i = load ptr, ptr %list_tag_base_slot3267.i, align 8
  %list_tag_ptr3269.i = getelementptr inbounds i32, ptr %list_tag_base3268.i, i64 %56
  store double 8.000000e+00, ptr %list_value_ptr3265.i, align 8
  store i32 0, ptr %list_tag_ptr3269.i, align 4
  %list_len_inc3270.i = add i32 %list_len3239.i, 1
  store i32 %list_len_inc3270.i, ptr %list_length_ptr3238.i, align 4
  %list_length_ptr_base3272.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3273.i = getelementptr inbounds i32, ptr %list_length_ptr_base3272.i, i64 %54
  %list_len3274.i = load i32, ptr %list_length_ptr3273.i, align 4
  %list_capacity_ptr_base3276.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3277.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3276.i, i64 %54
  %list_capacity3278.i = load i32, ptr %list_capacity_ptr3277.i, align 4
  %list_needs_growth3279.not.i = icmp ult i32 %list_len3274.i, %list_capacity3278.i
  br i1 %list_needs_growth3279.not.i, label %list_grow_after3281.i, label %list_grow3280.i

list_grow3280.i:                                  ; preds = %list_grow_after3246.i
  %list_capacity_doubled3282.i = shl i32 %list_capacity3278.i, 1
  %list_required_capacity3283.i = add i32 %list_len3274.i, 1
  %list_new_capacity3285.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3282.i, i32 %list_required_capacity3283.i)
  %list_value_bytes3286.i = shl i32 %list_new_capacity3285.i, 3
  %list_tag_bytes3287.i = shl i32 %list_new_capacity3285.i, 2
  %old_list_values3292.i = load ptr, ptr %list_value_base_slot3263.i, align 8
  %old_list_tags3293.i = load ptr, ptr %list_tag_base_slot3267.i, align 8
  %new_list_values3294.i = tail call ptr @realloc(ptr %old_list_values3292.i, i32 %list_value_bytes3286.i)
  %new_list_tags3295.i = tail call ptr @realloc(ptr %old_list_tags3293.i, i32 %list_tag_bytes3287.i)
  store ptr %new_list_values3294.i, ptr %list_value_base_slot3263.i, align 8
  store ptr %new_list_tags3295.i, ptr %list_tag_base_slot3267.i, align 8
  store i32 %list_new_capacity3285.i, ptr %list_capacity_ptr3277.i, align 4
  br label %list_grow_after3281.i

list_grow_after3281.i:                            ; preds = %list_grow3280.i, %list_grow_after3246.i
  %list_value_base_slot_base3297.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3298.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3297.i, i64 %54
  %list_value_base3299.i = load ptr, ptr %list_value_base_slot3298.i, align 8
  %57 = sext i32 %list_len3274.i to i64
  %list_value_ptr3300.i = getelementptr inbounds double, ptr %list_value_base3299.i, i64 %57
  %list_tag_base_slot_base3301.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3302.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3301.i, i64 %54
  %list_tag_base3303.i = load ptr, ptr %list_tag_base_slot3302.i, align 8
  %list_tag_ptr3304.i = getelementptr inbounds i32, ptr %list_tag_base3303.i, i64 %57
  store double 7.000000e+00, ptr %list_value_ptr3300.i, align 8
  store i32 0, ptr %list_tag_ptr3304.i, align 4
  %list_len_inc3305.i = add i32 %list_len3274.i, 1
  store i32 %list_len_inc3305.i, ptr %list_length_ptr3273.i, align 4
  %list_length_ptr_base3323.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3324.i = getelementptr inbounds i32, ptr %list_length_ptr_base3323.i, i64 %54
  %list_len3325.i = load i32, ptr %list_length_ptr3324.i, align 4
  %list_extend_keep_going4436.not.i = icmp eq i32 %list_len3325.i, 0
  br i1 %list_extend_keep_going4436.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after3281.i, %list_grow_after3348.i
  %storemerge43794437.i = phi i32 [ %list_extend_next.i, %list_grow_after3348.i ], [ 0, %list_grow_after3281.i ]
  %list_value_base_slot_base3328.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3329.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3328.i, i64 %54
  %list_value_base3330.i = load ptr, ptr %list_value_base_slot3329.i, align 8
  %58 = sext i32 %storemerge43794437.i to i64
  %list_value_ptr3331.i = getelementptr inbounds double, ptr %list_value_base3330.i, i64 %58
  %list_tag_base_slot_base3332.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3333.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3332.i, i64 %54
  %list_tag_base3334.i = load ptr, ptr %list_tag_base_slot3333.i, align 8
  %list_tag_ptr3335.i = getelementptr inbounds i32, ptr %list_tag_base3334.i, i64 %58
  %list_value3336.i = load double, ptr %list_value_ptr3331.i, align 8
  %list_tag3337.i = load i32, ptr %list_tag_ptr3335.i, align 4
  %list_length_ptr_base3339.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3340.i = getelementptr inbounds i32, ptr %list_length_ptr_base3339.i, i64 %53
  %list_len3341.i = load i32, ptr %list_length_ptr3340.i, align 4
  %list_capacity_ptr_base3343.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3344.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3343.i, i64 %53
  %list_capacity3345.i = load i32, ptr %list_capacity_ptr3344.i, align 4
  %list_needs_growth3346.not.i = icmp ult i32 %list_len3341.i, %list_capacity3345.i
  br i1 %list_needs_growth3346.not.i, label %list_grow_after3348.i, label %list_grow3347.i

list_extend_after.i:                              ; preds = %list_grow_after3348.i, %list_grow_after3281.i
  %list_id3383.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3384.i = add i32 %list_id3383.i, 1
  store i32 %next_list_id3384.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity3385.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3386.not.i = icmp ult i32 %list_id3383.i, %list_table_capacity3385.i
  br i1 %list_table_needs_growth3386.not.i, label %list_table_grow_after3388.i, label %list_table_grow3387.i

list_grow3347.i:                                  ; preds = %list_extend_body.i
  %list_capacity_doubled3349.i = shl i32 %list_capacity3345.i, 1
  %list_required_capacity3350.i = add i32 %list_len3341.i, 1
  %list_new_capacity3352.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3349.i, i32 %list_required_capacity3350.i)
  %list_value_bytes3353.i = shl i32 %list_new_capacity3352.i, 3
  %list_tag_bytes3354.i = shl i32 %list_new_capacity3352.i, 2
  %list_value_base_slot3356.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3328.i, i64 %53
  %list_tag_base_slot3358.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3332.i, i64 %53
  %old_list_values3359.i = load ptr, ptr %list_value_base_slot3356.i, align 8
  %old_list_tags3360.i = load ptr, ptr %list_tag_base_slot3358.i, align 8
  %new_list_values3361.i = tail call ptr @realloc(ptr %old_list_values3359.i, i32 %list_value_bytes3353.i)
  %new_list_tags3362.i = tail call ptr @realloc(ptr %old_list_tags3360.i, i32 %list_tag_bytes3354.i)
  store ptr %new_list_values3361.i, ptr %list_value_base_slot3356.i, align 8
  store ptr %new_list_tags3362.i, ptr %list_tag_base_slot3358.i, align 8
  store i32 %list_new_capacity3352.i, ptr %list_capacity_ptr3344.i, align 4
  br label %list_grow_after3348.i

list_grow_after3348.i:                            ; preds = %list_grow3347.i, %list_extend_body.i
  %list_value_base_slot_base3364.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3365.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3364.i, i64 %53
  %list_value_base3366.i = load ptr, ptr %list_value_base_slot3365.i, align 8
  %59 = sext i32 %list_len3341.i to i64
  %list_value_ptr3367.i = getelementptr inbounds double, ptr %list_value_base3366.i, i64 %59
  %list_tag_base_slot_base3368.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3369.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3368.i, i64 %53
  %list_tag_base3370.i = load ptr, ptr %list_tag_base_slot3369.i, align 8
  %list_tag_ptr3371.i = getelementptr inbounds i32, ptr %list_tag_base3370.i, i64 %59
  store double %list_value3336.i, ptr %list_value_ptr3367.i, align 8
  store i32 %list_tag3337.i, ptr %list_tag_ptr3371.i, align 4
  %list_len_inc3372.i = add i32 %list_len3341.i, 1
  store i32 %list_len_inc3372.i, ptr %list_length_ptr3340.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge43794437.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len3325.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_table_grow3387.i:                            ; preds = %list_extend_after.i
  %list_table_is_empty3389.i = icmp eq i32 %list_table_capacity3385.i, 0
  %list_table_doubled3390.i = shl i32 %list_table_capacity3385.i, 1
  %list_table_new_capacity3391.i = select i1 %list_table_is_empty3389.i, i32 256, i32 %list_table_doubled3390.i
  %list_table_ptr_bytes3392.i = shl i32 %list_table_new_capacity3391.i, 3
  %list_table_i32_bytes3393.i = shl i32 %list_table_new_capacity3391.i, 2
  %list_table_old3394.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3395.i = tail call ptr @realloc(ptr %list_table_old3394.i, i32 %list_table_ptr_bytes3392.i)
  store ptr %list_table_new3395.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3396.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3397.i = tail call ptr @realloc(ptr %list_table_old3396.i, i32 %list_table_ptr_bytes3392.i)
  store ptr %list_table_new3397.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3398.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3399.i = tail call ptr @realloc(ptr %list_table_old3398.i, i32 %list_table_i32_bytes3393.i)
  store ptr %list_table_new3399.i, ptr @pyib_list_lengths, align 8
  %list_table_old3400.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3401.i = tail call ptr @realloc(ptr %list_table_old3400.i, i32 %list_table_i32_bytes3393.i)
  store ptr %list_table_new3401.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3391.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3388.i

list_table_grow_after3388.i:                      ; preds = %list_table_grow3387.i, %list_extend_after.i
  %list_length_ptr_base3402.i = load ptr, ptr @pyib_list_lengths, align 8
  %60 = sext i32 %list_id3383.i to i64
  %list_length_ptr3403.i = getelementptr inbounds i32, ptr %list_length_ptr_base3402.i, i64 %60
  store i32 0, ptr %list_length_ptr3403.i, align 4
  %list_capacity_ptr_base3404.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3405.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3404.i, i64 %60
  store i32 8, ptr %list_capacity_ptr3405.i, align 4
  %list_values_alloc3406.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc3407.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3408.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3409.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3408.i, i64 %60
  %list_tag_base_slot_base3410.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3411.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3410.i, i64 %60
  store ptr %list_values_alloc3406.i, ptr %list_value_base_slot3409.i, align 8
  store ptr %list_tags_alloc3407.i, ptr %list_tag_base_slot3411.i, align 8
  %list_length_ptr_base3414.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3415.i = getelementptr inbounds i32, ptr %list_length_ptr_base3414.i, i64 %53
  %list_len3416.i = load i32, ptr %list_length_ptr3415.i, align 4
  %list_copy_keep_going34224438.not.i = icmp eq i32 %list_len3416.i, 0
  br i1 %list_copy_keep_going34224438.not.i, label %list_copy_after3420.i, label %list_copy_body3419.i

list_copy_body3419.i:                             ; preds = %list_table_grow_after3388.i, %list_grow_after3445.i
  %storemerge43804439.i = phi i32 [ %list_copy_next3471.i, %list_grow_after3445.i ], [ 0, %list_table_grow_after3388.i ]
  %list_value_base_slot_base3425.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3426.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3425.i, i64 %53
  %list_value_base3427.i = load ptr, ptr %list_value_base_slot3426.i, align 8
  %61 = sext i32 %storemerge43804439.i to i64
  %list_value_ptr3428.i = getelementptr inbounds double, ptr %list_value_base3427.i, i64 %61
  %list_tag_base_slot_base3429.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3430.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3429.i, i64 %53
  %list_tag_base3431.i = load ptr, ptr %list_tag_base_slot3430.i, align 8
  %list_tag_ptr3432.i = getelementptr inbounds i32, ptr %list_tag_base3431.i, i64 %61
  %list_value3433.i = load double, ptr %list_value_ptr3428.i, align 8
  %list_tag3434.i = load i32, ptr %list_tag_ptr3432.i, align 4
  %list_length_ptr_base3436.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3437.i = getelementptr inbounds i32, ptr %list_length_ptr_base3436.i, i64 %60
  %list_len3438.i = load i32, ptr %list_length_ptr3437.i, align 4
  %list_capacity_ptr_base3440.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3441.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3440.i, i64 %60
  %list_capacity3442.i = load i32, ptr %list_capacity_ptr3441.i, align 4
  %list_needs_growth3443.not.i = icmp ult i32 %list_len3438.i, %list_capacity3442.i
  br i1 %list_needs_growth3443.not.i, label %list_grow_after3445.i, label %list_grow3444.i

list_copy_after3420.i:                            ; preds = %list_grow_after3445.i, %list_table_grow_after3388.i
  %putchar4381.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base3556.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3557.i = getelementptr inbounds i32, ptr %list_length_ptr_base3556.i, i64 %60
  %list_len3558.i = load i32, ptr %list_length_ptr3557.i, align 4
  %cond4482.i = icmp eq i32 %list_len3558.i, 0
  br i1 %cond4482.i, label %print_tuple_close3585.i, label %print_list_value3568.peel.i

print_list_value3568.peel.i:                      ; preds = %list_copy_after3420.i
  %list_value_base_slot_base3571.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3572.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3571.peel.i, i64 %60
  %list_value_base3573.peel.i = load ptr, ptr %list_value_base_slot3572.peel.i, align 8
  %list_value3579.peel.i = load double, ptr %list_value_base3573.peel.i, align 8
  %print_inline_number_call3581.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value3579.peel.i)
  %cond4483.i = icmp eq i32 %list_len3558.i, 1
  br i1 %cond4483.i, label %print_tuple_single_comma3584.i, label %print_list_body3561.i

list_grow3444.i:                                  ; preds = %list_copy_body3419.i
  %list_capacity_doubled3446.i = shl i32 %list_capacity3442.i, 1
  %list_required_capacity3447.i = add i32 %list_len3438.i, 1
  %list_new_capacity3449.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3446.i, i32 %list_required_capacity3447.i)
  %list_value_bytes3450.i = shl i32 %list_new_capacity3449.i, 3
  %list_tag_bytes3451.i = shl i32 %list_new_capacity3449.i, 2
  %list_value_base_slot3453.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3425.i, i64 %60
  %list_tag_base_slot3455.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3429.i, i64 %60
  %old_list_values3456.i = load ptr, ptr %list_value_base_slot3453.i, align 8
  %old_list_tags3457.i = load ptr, ptr %list_tag_base_slot3455.i, align 8
  %new_list_values3458.i = tail call ptr @realloc(ptr %old_list_values3456.i, i32 %list_value_bytes3450.i)
  %new_list_tags3459.i = tail call ptr @realloc(ptr %old_list_tags3457.i, i32 %list_tag_bytes3451.i)
  store ptr %new_list_values3458.i, ptr %list_value_base_slot3453.i, align 8
  store ptr %new_list_tags3459.i, ptr %list_tag_base_slot3455.i, align 8
  store i32 %list_new_capacity3449.i, ptr %list_capacity_ptr3441.i, align 4
  br label %list_grow_after3445.i

list_grow_after3445.i:                            ; preds = %list_grow3444.i, %list_copy_body3419.i
  %list_value_base_slot_base3461.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3462.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3461.i, i64 %60
  %list_value_base3463.i = load ptr, ptr %list_value_base_slot3462.i, align 8
  %62 = sext i32 %list_len3438.i to i64
  %list_value_ptr3464.i = getelementptr inbounds double, ptr %list_value_base3463.i, i64 %62
  %list_tag_base_slot_base3465.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3466.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3465.i, i64 %60
  %list_tag_base3467.i = load ptr, ptr %list_tag_base_slot3466.i, align 8
  %list_tag_ptr3468.i = getelementptr inbounds i32, ptr %list_tag_base3467.i, i64 %62
  store double %list_value3433.i, ptr %list_value_ptr3464.i, align 8
  store i32 %list_tag3434.i, ptr %list_tag_ptr3468.i, align 4
  %list_len_inc3469.i = add i32 %list_len3438.i, 1
  store i32 %list_len_inc3469.i, ptr %list_length_ptr3437.i, align 4
  %list_copy_next3471.i = add nuw i32 %storemerge43804439.i, 1
  %list_copy_keep_going3422.i = icmp ult i32 %list_copy_next3471.i, %list_len3416.i
  br i1 %list_copy_keep_going3422.i, label %list_copy_body3419.i, label %list_copy_after3420.i

print_list_body3561.i:                            ; preds = %print_list_value3568.peel.i, %print_list_body3561.i
  %storemerge43824441.i = phi i32 [ %print_list_next3583.i, %print_list_body3561.i ], [ 1, %print_list_value3568.peel.i ]
  %print_list_comma_call3569.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base3571.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3572.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3571.i, i64 %60
  %list_value_base3573.i = load ptr, ptr %list_value_base_slot3572.i, align 8
  %63 = sext i32 %storemerge43824441.i to i64
  %list_value_ptr3574.i = getelementptr inbounds double, ptr %list_value_base3573.i, i64 %63
  %list_value3579.i = load double, ptr %list_value_ptr3574.i, align 8
  %print_inline_number_call3581.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value3579.i)
  %print_list_next3583.i = add nuw i32 %storemerge43824441.i, 1
  %print_list_keep_going3564.i = icmp ult i32 %print_list_next3583.i, %list_len3558.i
  br i1 %print_list_keep_going3564.i, label %print_list_body3561.i, label %print_tuple_close3585.i, !llvm.loop !18

print_tuple_single_comma3584.i:                   ; preds = %print_list_value3568.peel.i
  %putchar4383.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3585.i

print_tuple_close3585.i:                          ; preds = %print_list_body3561.i, %print_tuple_single_comma3584.i, %list_copy_after3420.i
  %puts4384.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  %list_id.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i.i = add i32 %list_id.i.i, 1
  store i32 %next_list_id.i.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i.i = icmp ult i32 %list_id.i.i, %list_table_capacity.i.i
  br i1 %list_table_needs_growth.not.i.i, label %list_table_grow_after.i.i, label %list_table_grow.i.i

list_table_grow.i.i:                              ; preds = %print_tuple_close3585.i
  %list_table_is_empty.i.i = icmp eq i32 %list_table_capacity.i.i, 0
  %list_table_doubled.i.i = shl i32 %list_table_capacity.i.i, 1
  %list_table_new_capacity.i.i = select i1 %list_table_is_empty.i.i, i32 256, i32 %list_table_doubled.i.i
  %list_table_ptr_bytes.i.i = shl i32 %list_table_new_capacity.i.i, 3
  %list_table_i32_bytes.i.i = shl i32 %list_table_new_capacity.i.i, 2
  %list_table_old.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new.i.i = tail call ptr @realloc(ptr %list_table_old.i.i, i32 %list_table_ptr_bytes.i.i)
  store ptr %list_table_new.i.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old56.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new57.i.i = tail call ptr @realloc(ptr %list_table_old56.i.i, i32 %list_table_ptr_bytes.i.i)
  store ptr %list_table_new57.i.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old58.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new59.i.i = tail call ptr @realloc(ptr %list_table_old58.i.i, i32 %list_table_i32_bytes.i.i)
  store ptr %list_table_new59.i.i, ptr @pyib_list_lengths, align 8
  %list_table_old60.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new61.i.i = tail call ptr @realloc(ptr %list_table_old60.i.i, i32 %list_table_i32_bytes.i.i)
  store ptr %list_table_new61.i.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity.i.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after.i.i

list_table_grow_after.i.i:                        ; preds = %list_table_grow.i.i, %print_tuple_close3585.i
  %list_length_ptr_base.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %64 = sext i32 %list_id.i.i to i64
  %list_length_ptr.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base.i.i, i64 %64
  store i32 0, ptr %list_length_ptr.i.i, align 4
  %list_capacity_ptr_base.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base.i.i, i64 %64
  store i32 8, ptr %list_capacity_ptr.i.i, align 4
  %list_values_alloc.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base.i.i, i64 %64
  %list_tag_base_slot_base.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base.i.i, i64 %64
  store ptr %list_values_alloc.i.i, ptr %list_value_base_slot.i.i, align 8
  store ptr %list_tags_alloc.i.i, ptr %list_tag_base_slot.i.i, align 8
  %list_length_ptr_base62.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr63.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base62.i.i, i64 %64
  %list_len.i.i = load i32, ptr %list_length_ptr63.i.i, align 4
  %list_capacity_ptr_base64.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr65.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base64.i.i, i64 %64
  %list_capacity.i.i = load i32, ptr %list_capacity_ptr65.i.i, align 4
  %list_needs_growth.not.i.i = icmp ult i32 %list_len.i.i, %list_capacity.i.i
  br i1 %list_needs_growth.not.i.i, label %list_grow_after.i.i, label %list_grow.i.i

list_grow.i.i:                                    ; preds = %list_table_grow_after.i.i
  %list_capacity_doubled.i.i = shl i32 %list_capacity.i.i, 1
  %list_required_capacity.i.i = add i32 %list_len.i.i, 1
  %list_new_capacity.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i.i, i32 %list_required_capacity.i.i)
  %list_value_bytes.i.i = shl i32 %list_new_capacity.i.i, 3
  %list_tag_bytes.i.i = shl i32 %list_new_capacity.i.i, 2
  %old_list_values.i.i = load ptr, ptr %list_value_base_slot.i.i, align 8
  %new_list_values.i.i = tail call ptr @realloc(ptr %old_list_values.i.i, i32 %list_value_bytes.i.i)
  %new_list_tags.i.i = tail call ptr @realloc(ptr %list_tags_alloc.i.i, i32 %list_tag_bytes.i.i)
  store ptr %new_list_values.i.i, ptr %list_value_base_slot.i.i, align 8
  store ptr %new_list_tags.i.i, ptr %list_tag_base_slot.i.i, align 8
  store i32 %list_new_capacity.i.i, ptr %list_capacity_ptr65.i.i, align 4
  br label %list_grow_after.i.i

list_grow_after.i.i:                              ; preds = %list_grow.i.i, %list_table_grow_after.i.i
  %list_value_base_slot_base70.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot71.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base70.i.i, i64 %64
  %list_value_base.i.i = load ptr, ptr %list_value_base_slot71.i.i, align 8
  %65 = sext i32 %list_len.i.i to i64
  %list_value_ptr.i.i = getelementptr inbounds double, ptr %list_value_base.i.i, i64 %65
  %list_tag_base_slot_base72.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot73.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base72.i.i, i64 %64
  %list_tag_base.i.i = load ptr, ptr %list_tag_base_slot73.i.i, align 8
  %list_tag_ptr.i.i = getelementptr inbounds i32, ptr %list_tag_base.i.i, i64 %65
  store double 1.100000e+01, ptr %list_value_ptr.i.i, align 8
  store i32 0, ptr %list_tag_ptr.i.i, align 4
  %list_len_inc.i.i = add i32 %list_len.i.i, 1
  store i32 %list_len_inc.i.i, ptr %list_length_ptr63.i.i, align 4
  %list_length_ptr_base75.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr76.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base75.i.i, i64 %64
  %list_len77.i.i = load i32, ptr %list_length_ptr76.i.i, align 4
  %list_capacity_ptr_base79.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr80.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base79.i.i, i64 %64
  %list_capacity81.i.i = load i32, ptr %list_capacity_ptr80.i.i, align 4
  %list_needs_growth82.not.i.i = icmp ult i32 %list_len77.i.i, %list_capacity81.i.i
  br i1 %list_needs_growth82.not.i.i, label %py_fn_make_pair.exit.i, label %list_grow83.i.i

list_grow83.i.i:                                  ; preds = %list_grow_after.i.i
  %list_capacity_doubled85.i.i = shl i32 %list_capacity81.i.i, 1
  %list_required_capacity86.i.i = add i32 %list_len77.i.i, 1
  %list_new_capacity88.i.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled85.i.i, i32 %list_required_capacity86.i.i)
  %list_value_bytes89.i.i = shl i32 %list_new_capacity88.i.i, 3
  %list_tag_bytes90.i.i = shl i32 %list_new_capacity88.i.i, 2
  %old_list_values95.i.i = load ptr, ptr %list_value_base_slot71.i.i, align 8
  %old_list_tags96.i.i = load ptr, ptr %list_tag_base_slot73.i.i, align 8
  %new_list_values97.i.i = tail call ptr @realloc(ptr %old_list_values95.i.i, i32 %list_value_bytes89.i.i)
  %new_list_tags98.i.i = tail call ptr @realloc(ptr %old_list_tags96.i.i, i32 %list_tag_bytes90.i.i)
  store ptr %new_list_values97.i.i, ptr %list_value_base_slot71.i.i, align 8
  store ptr %new_list_tags98.i.i, ptr %list_tag_base_slot73.i.i, align 8
  store i32 %list_new_capacity88.i.i, ptr %list_capacity_ptr80.i.i, align 4
  br label %py_fn_make_pair.exit.i

py_fn_make_pair.exit.i:                           ; preds = %list_grow83.i.i, %list_grow_after.i.i
  %list_value_base_slot_base100.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot101.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base100.i.i, i64 %64
  %list_value_base102.i.i = load ptr, ptr %list_value_base_slot101.i.i, align 8
  %66 = sext i32 %list_len77.i.i to i64
  %list_value_ptr103.i.i = getelementptr inbounds double, ptr %list_value_base102.i.i, i64 %66
  %list_tag_base_slot_base104.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot105.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base104.i.i, i64 %64
  %list_tag_base106.i.i = load ptr, ptr %list_tag_base_slot105.i.i, align 8
  %list_tag_ptr107.i.i = getelementptr inbounds i32, ptr %list_tag_base106.i.i, i64 %66
  store double 2.100000e+01, ptr %list_value_ptr103.i.i, align 8
  store i32 0, ptr %list_tag_ptr107.i.i, align 4
  %list_len_inc108.i.i = add i32 %list_len77.i.i, 1
  store i32 %list_len_inc108.i.i, ptr %list_length_ptr76.i.i, align 4
  %putchar4385.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base3768.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3769.i = getelementptr inbounds i32, ptr %list_length_ptr_base3768.i, i64 %64
  %list_len3770.i = load i32, ptr %list_length_ptr3769.i, align 4
  %cond4484.i = icmp eq i32 %list_len3770.i, 0
  br i1 %cond4484.i, label %py_main.exit, label %print_list_value3780.peel.i

print_list_value3780.peel.i:                      ; preds = %py_fn_make_pair.exit.i
  %list_value_base_slot_base3783.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3784.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3783.peel.i, i64 %64
  %list_value_base3785.peel.i = load ptr, ptr %list_value_base_slot3784.peel.i, align 8
  %list_value3791.peel.i = load double, ptr %list_value_base3785.peel.i, align 8
  %print_inline_number_call3793.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value3791.peel.i)
  %cond4485.i = icmp eq i32 %list_len3770.i, 1
  br i1 %cond4485.i, label %print_tuple_single_comma3796.i, label %print_list_body3773.i

print_list_body3773.i:                            ; preds = %print_list_value3780.peel.i, %print_list_body3773.i
  %storemerge43864443.i = phi i32 [ %print_list_next3795.i, %print_list_body3773.i ], [ 1, %print_list_value3780.peel.i ]
  %print_list_comma_call3781.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.295)
  %list_value_base_slot_base3783.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3784.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3783.i, i64 %64
  %list_value_base3785.i = load ptr, ptr %list_value_base_slot3784.i, align 8
  %67 = sext i32 %storemerge43864443.i to i64
  %list_value_ptr3786.i = getelementptr inbounds double, ptr %list_value_base3785.i, i64 %67
  %list_value3791.i = load double, ptr %list_value_ptr3786.i, align 8
  %print_inline_number_call3793.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.296, double %list_value3791.i)
  %print_list_next3795.i = add nuw i32 %storemerge43864443.i, 1
  %print_list_keep_going3776.i = icmp ult i32 %print_list_next3795.i, %list_len3770.i
  br i1 %print_list_keep_going3776.i, label %print_list_body3773.i, label %py_main.exit, !llvm.loop !19

print_tuple_single_comma3796.i:                   ; preds = %print_list_value3780.peel.i
  %putchar4387.i = tail call i32 @putchar(i32 44)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_list_body3773.i, %py_fn_make_pair.exit.i, %print_tuple_single_comma3796.i
  %puts4388.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.362)
  %list_value_base_slot_base3869.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3870.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3869.i, i64 %64
  %list_value_base3871.i = load ptr, ptr %list_value_base_slot3870.i, align 8
  %list_value_ptr3872.i = getelementptr inbounds double, ptr %list_value_base3871.i, i64 1
  %list_value3877.i = load double, ptr %list_value_ptr3872.i, align 8
  %list_value3892.i = load double, ptr %list_value_base3871.i, align 8
  %fadd3934.i = fadd double %list_value3877.i, %list_value3892.i
  %print_number_call4084.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.326, double %fadd3934.i)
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
!7 = distinct !{!7, !1}
!8 = distinct !{!8, !1}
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
