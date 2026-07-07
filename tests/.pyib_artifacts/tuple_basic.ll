; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@list_comma.266 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.267 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.294 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.318 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.319 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.322 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.324 = private unnamed_addr constant [2 x i8] c")\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

b320.i:                                           ; preds = %for302_yield.i, %list_grow_after2525.i
  %total_ptr.0.lcssa.i = phi double [ 0.000000e+00, %list_grow_after2525.i ], [ %fadd2623.i, %for302_yield.i ]
  %print_number_call2778.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %total_ptr.0.lcssa.i)
  %list_id2801.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2802.i = add i32 %list_id2801.i, 1
  store i32 %next_list_id2802.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity2803.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2804.not.i = icmp ult i32 %list_id2801.i, %list_table_capacity2803.i
  br i1 %list_table_needs_growth2804.not.i, label %list_table_grow_after2806.i, label %list_table_grow2805.i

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
  %print_inline_number_call140.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value138.peel.i)
  %cond4327.i = icmp eq i32 %list_len117.i, 1
  br i1 %cond4327.i, label %print_tuple_single_comma.i, label %print_list_body120.i

print_list_body120.i:                             ; preds = %print_list_value127.peel.i, %print_list_body120.i
  %storemerge4260.i = phi i32 [ %print_list_next142.i, %print_list_body120.i ], [ 1, %print_list_value127.peel.i ]
  %print_list_comma_call128.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base130.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot131.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base130.i, i64 %0
  %list_value_base132.i = load ptr, ptr %list_value_base_slot131.i, align 8
  %4 = sext i32 %storemerge4260.i to i64
  %list_value_ptr133.i = getelementptr inbounds double, ptr %list_value_base132.i, i64 %4
  %list_value138.i = load double, ptr %list_value_ptr133.i, align 8
  %print_inline_number_call140.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value138.i)
  %print_list_next142.i = add nuw i32 %storemerge4260.i, 1
  %print_list_keep_going123.i = icmp ult i32 %print_list_next142.i, %list_len117.i
  br i1 %print_list_keep_going123.i, label %print_list_body120.i, label %print_tuple_close.i, !llvm.loop !0

print_tuple_single_comma.i:                       ; preds = %print_list_value127.peel.i
  %putchar4166.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body120.i, %print_tuple_single_comma.i, %list_grow_after64.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  %list_value_base_slot_base181.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot182.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base181.i, i64 %0
  %list_value_base183.i = load ptr, ptr %list_value_base_slot182.i, align 8
  %list_tag_base_slot_base185.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot186.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base185.i, i64 %0
  %list_tag_base187.i = load ptr, ptr %list_tag_base_slot186.i, align 8
  %list_value189.i = load double, ptr %list_value_base183.i, align 8
  %list_tag190.i = load i32, ptr %list_tag_base187.i, align 4
  switch i32 %list_tag190.i, label %print_number206.i [
    i32 1, label %print_bool201.i
    i32 5, label %print_list203.i
    i32 7, label %print_tuple204.i
    i32 6, label %print_dict205.i
    i32 4, label %print_after207.i
  ]

print_bool201.i:                                  ; preds = %print_tuple_close.i
  %bool_true217.i = fcmp ueq double %list_value189.i, 0.000000e+00
  br i1 %bool_true217.i, label %print_false219.i, label %print_true218.i

print_list203.i:                                  ; preds = %print_tuple_close.i
  %putchar4172.i = tail call i32 @putchar(i32 91)
  %list_len_id225.i = fptoui double %list_value189.i to i32
  %list_length_ptr_base226.i = load ptr, ptr @pyib_list_lengths, align 8
  %5 = sext i32 %list_len_id225.i to i64
  %list_length_ptr227.i = getelementptr inbounds i32, ptr %list_length_ptr_base226.i, i64 %5
  %list_len228.i = load i32, ptr %list_length_ptr227.i, align 4
  %print_list_keep_going2344263.not.i = icmp eq i32 %list_len228.i, 0
  br i1 %print_list_keep_going2344263.not.i, label %print_list_after232.i, label %print_list_value238.peel.i

print_list_value238.peel.i:                       ; preds = %print_list203.i
  %list_value_base_slot_base241.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot242.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base241.peel.i, i64 %5
  %list_value_base243.peel.i = load ptr, ptr %list_value_base_slot242.peel.i, align 8
  %list_value249.peel.i = load double, ptr %list_value_base243.peel.i, align 8
  %print_inline_number_call251.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value249.peel.i)
  %print_list_keep_going234.peel.not.i = icmp eq i32 %list_len228.i, 1
  br i1 %print_list_keep_going234.peel.not.i, label %print_list_after232.i, label %print_list_body231.i

print_tuple204.i:                                 ; preds = %print_tuple_close.i
  %putchar4168.i = tail call i32 @putchar(i32 40)
  %list_len_id256.i = fptoui double %list_value189.i to i32
  %list_length_ptr_base257.i = load ptr, ptr @pyib_list_lengths, align 8
  %6 = sext i32 %list_len_id256.i to i64
  %list_length_ptr258.i = getelementptr inbounds i32, ptr %list_length_ptr_base257.i, i64 %6
  %list_len259.i = load i32, ptr %list_length_ptr258.i, align 4
  %cond4328.i = icmp eq i32 %list_len259.i, 0
  br i1 %cond4328.i, label %print_tuple_close286.i, label %print_list_value269.peel.i

print_list_value269.peel.i:                       ; preds = %print_tuple204.i
  %list_value_base_slot_base272.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot273.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base272.peel.i, i64 %6
  %list_value_base274.peel.i = load ptr, ptr %list_value_base_slot273.peel.i, align 8
  %list_value280.peel.i = load double, ptr %list_value_base274.peel.i, align 8
  %print_inline_number_call282.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value280.peel.i)
  %cond4329.i = icmp eq i32 %list_len259.i, 1
  br i1 %cond4329.i, label %print_tuple_single_comma285.i, label %print_list_body262.i

print_dict205.i:                                  ; preds = %print_tuple_close.i
  %putchar4167.i = tail call i32 @putchar(i32 123)
  unreachable

print_number206.i:                                ; preds = %print_tuple_close.i
  %print_number_call333.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value189.i)
  br label %print_after207.i

print_after207.i:                                 ; preds = %print_tuple_close286.i, %print_list_after232.i, %print_false219.i, %print_true218.i, %print_number206.i, %print_tuple_close.i
  %list_value_base_slot_base368.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot369.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base368.i, i64 %0
  %list_value_base370.i = load ptr, ptr %list_value_base_slot369.i, align 8
  %list_value_ptr371.i = getelementptr inbounds double, ptr %list_value_base370.i, i64 2
  %list_tag_base_slot_base372.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot373.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base372.i, i64 %0
  %list_tag_base374.i = load ptr, ptr %list_tag_base_slot373.i, align 8
  %list_tag_ptr375.i = getelementptr inbounds i32, ptr %list_tag_base374.i, i64 2
  %list_value376.i = load double, ptr %list_value_ptr371.i, align 8
  %list_tag377.i = load i32, ptr %list_tag_ptr375.i, align 4
  switch i32 %list_tag377.i, label %print_number393.i [
    i32 1, label %print_bool388.i
    i32 5, label %print_list390.i
    i32 7, label %print_tuple391.i
    i32 6, label %print_dict392.i
    i32 4, label %print_after394.i
  ]

print_true218.i:                                  ; preds = %print_bool201.i
  %puts4176.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.319)
  br label %print_after207.i

print_false219.i:                                 ; preds = %print_bool201.i
  %puts4175.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  br label %print_after207.i

print_list_body231.i:                             ; preds = %print_list_value238.peel.i, %print_list_body231.i
  %storemerge41734264.i = phi i32 [ %print_list_next253.i, %print_list_body231.i ], [ 1, %print_list_value238.peel.i ]
  %print_list_comma_call239.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base241.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot242.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base241.i, i64 %5
  %list_value_base243.i = load ptr, ptr %list_value_base_slot242.i, align 8
  %7 = sext i32 %storemerge41734264.i to i64
  %list_value_ptr244.i = getelementptr inbounds double, ptr %list_value_base243.i, i64 %7
  %list_value249.i = load double, ptr %list_value_ptr244.i, align 8
  %print_inline_number_call251.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value249.i)
  %print_list_next253.i = add nuw i32 %storemerge41734264.i, 1
  %print_list_keep_going234.i = icmp ult i32 %print_list_next253.i, %list_len228.i
  br i1 %print_list_keep_going234.i, label %print_list_body231.i, label %print_list_after232.i, !llvm.loop !2

print_list_after232.i:                            ; preds = %print_list_body231.i, %print_list_value238.peel.i, %print_list203.i
  %puts4174.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.322)
  br label %print_after207.i

print_list_body262.i:                             ; preds = %print_list_value269.peel.i, %print_list_body262.i
  %storemerge41694262.i = phi i32 [ %print_list_next284.i, %print_list_body262.i ], [ 1, %print_list_value269.peel.i ]
  %print_list_comma_call270.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base272.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot273.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base272.i, i64 %6
  %list_value_base274.i = load ptr, ptr %list_value_base_slot273.i, align 8
  %8 = sext i32 %storemerge41694262.i to i64
  %list_value_ptr275.i = getelementptr inbounds double, ptr %list_value_base274.i, i64 %8
  %list_value280.i = load double, ptr %list_value_ptr275.i, align 8
  %print_inline_number_call282.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value280.i)
  %print_list_next284.i = add nuw i32 %storemerge41694262.i, 1
  %print_list_keep_going265.i = icmp ult i32 %print_list_next284.i, %list_len259.i
  br i1 %print_list_keep_going265.i, label %print_list_body262.i, label %print_tuple_close286.i, !llvm.loop !3

print_tuple_single_comma285.i:                    ; preds = %print_list_value269.peel.i
  %putchar4170.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close286.i

print_tuple_close286.i:                           ; preds = %print_list_body262.i, %print_tuple_single_comma285.i, %print_tuple204.i
  %puts4171.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after207.i

print_bool388.i:                                  ; preds = %print_after207.i
  %bool_true404.i = fcmp ueq double %list_value376.i, 0.000000e+00
  br i1 %bool_true404.i, label %print_false406.i, label %print_true405.i

print_list390.i:                                  ; preds = %print_after207.i
  %putchar4182.i = tail call i32 @putchar(i32 91)
  %list_len_id412.i = fptoui double %list_value376.i to i32
  %list_length_ptr_base413.i = load ptr, ptr @pyib_list_lengths, align 8
  %9 = sext i32 %list_len_id412.i to i64
  %list_length_ptr414.i = getelementptr inbounds i32, ptr %list_length_ptr_base413.i, i64 %9
  %list_len415.i = load i32, ptr %list_length_ptr414.i, align 4
  %print_list_keep_going4214267.not.i = icmp eq i32 %list_len415.i, 0
  br i1 %print_list_keep_going4214267.not.i, label %print_list_after419.i, label %print_list_value425.peel.i

print_list_value425.peel.i:                       ; preds = %print_list390.i
  %list_value_base_slot_base428.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot429.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base428.peel.i, i64 %9
  %list_value_base430.peel.i = load ptr, ptr %list_value_base_slot429.peel.i, align 8
  %list_value436.peel.i = load double, ptr %list_value_base430.peel.i, align 8
  %print_inline_number_call438.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value436.peel.i)
  %print_list_keep_going421.peel.not.i = icmp eq i32 %list_len415.i, 1
  br i1 %print_list_keep_going421.peel.not.i, label %print_list_after419.i, label %print_list_body418.i

print_tuple391.i:                                 ; preds = %print_after207.i
  %putchar4178.i = tail call i32 @putchar(i32 40)
  %list_len_id443.i = fptoui double %list_value376.i to i32
  %list_length_ptr_base444.i = load ptr, ptr @pyib_list_lengths, align 8
  %10 = sext i32 %list_len_id443.i to i64
  %list_length_ptr445.i = getelementptr inbounds i32, ptr %list_length_ptr_base444.i, i64 %10
  %list_len446.i = load i32, ptr %list_length_ptr445.i, align 4
  %cond4330.i = icmp eq i32 %list_len446.i, 0
  br i1 %cond4330.i, label %print_tuple_close473.i, label %print_list_value456.peel.i

print_list_value456.peel.i:                       ; preds = %print_tuple391.i
  %list_value_base_slot_base459.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot460.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base459.peel.i, i64 %10
  %list_value_base461.peel.i = load ptr, ptr %list_value_base_slot460.peel.i, align 8
  %list_value467.peel.i = load double, ptr %list_value_base461.peel.i, align 8
  %print_inline_number_call469.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value467.peel.i)
  %cond4331.i = icmp eq i32 %list_len446.i, 1
  br i1 %cond4331.i, label %print_tuple_single_comma472.i, label %print_list_body449.i

print_dict392.i:                                  ; preds = %print_after207.i
  %putchar4177.i = tail call i32 @putchar(i32 123)
  unreachable

print_number393.i:                                ; preds = %print_after207.i
  %print_number_call520.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value376.i)
  br label %print_after394.i

print_after394.i:                                 ; preds = %print_tuple_close473.i, %print_list_after419.i, %print_false406.i, %print_true405.i, %print_number393.i, %print_after207.i
  %list_length_ptr_base544.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr545.i = getelementptr inbounds i32, ptr %list_length_ptr_base544.i, i64 %0
  %list_len546.i = load i32, ptr %list_length_ptr545.i, align 4
  %len_f64.i = uitofp i32 %list_len546.i to double
  %print_number_call689.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %len_f64.i)
  %list_value_base_slot_base724.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot725.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base724.i, i64 %0
  %list_value_base726.i = load ptr, ptr %list_value_base_slot725.i, align 8
  %list_value732.i = load double, ptr %list_value_base726.i, align 8
  %fadd.i = fadd double %list_value732.i, 1.000000e+01
  %list_value_ptr785.i = getelementptr inbounds double, ptr %list_value_base726.i, i64 1
  %list_value790.i = load double, ptr %list_value_ptr785.i, align 8
  %fmul.i = fmul double %list_value790.i, 2.000000e+00
  %list_id828.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id829.i = add i32 %list_id828.i, 1
  store i32 %next_list_id829.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity830.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth831.not.i = icmp ult i32 %list_id828.i, %list_table_capacity830.i
  br i1 %list_table_needs_growth831.not.i, label %list_table_grow_after833.i, label %list_table_grow832.i

print_true405.i:                                  ; preds = %print_bool388.i
  %puts4186.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.319)
  br label %print_after394.i

print_false406.i:                                 ; preds = %print_bool388.i
  %puts4185.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  br label %print_after394.i

print_list_body418.i:                             ; preds = %print_list_value425.peel.i, %print_list_body418.i
  %storemerge41834268.i = phi i32 [ %print_list_next440.i, %print_list_body418.i ], [ 1, %print_list_value425.peel.i ]
  %print_list_comma_call426.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base428.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot429.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base428.i, i64 %9
  %list_value_base430.i = load ptr, ptr %list_value_base_slot429.i, align 8
  %11 = sext i32 %storemerge41834268.i to i64
  %list_value_ptr431.i = getelementptr inbounds double, ptr %list_value_base430.i, i64 %11
  %list_value436.i = load double, ptr %list_value_ptr431.i, align 8
  %print_inline_number_call438.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value436.i)
  %print_list_next440.i = add nuw i32 %storemerge41834268.i, 1
  %print_list_keep_going421.i = icmp ult i32 %print_list_next440.i, %list_len415.i
  br i1 %print_list_keep_going421.i, label %print_list_body418.i, label %print_list_after419.i, !llvm.loop !4

print_list_after419.i:                            ; preds = %print_list_body418.i, %print_list_value425.peel.i, %print_list390.i
  %puts4184.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.322)
  br label %print_after394.i

print_list_body449.i:                             ; preds = %print_list_value456.peel.i, %print_list_body449.i
  %storemerge41794266.i = phi i32 [ %print_list_next471.i, %print_list_body449.i ], [ 1, %print_list_value456.peel.i ]
  %print_list_comma_call457.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base459.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot460.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base459.i, i64 %10
  %list_value_base461.i = load ptr, ptr %list_value_base_slot460.i, align 8
  %12 = sext i32 %storemerge41794266.i to i64
  %list_value_ptr462.i = getelementptr inbounds double, ptr %list_value_base461.i, i64 %12
  %list_value467.i = load double, ptr %list_value_ptr462.i, align 8
  %print_inline_number_call469.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value467.i)
  %print_list_next471.i = add nuw i32 %storemerge41794266.i, 1
  %print_list_keep_going452.i = icmp ult i32 %print_list_next471.i, %list_len446.i
  br i1 %print_list_keep_going452.i, label %print_list_body449.i, label %print_tuple_close473.i, !llvm.loop !5

print_tuple_single_comma472.i:                    ; preds = %print_list_value456.peel.i
  %putchar4180.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close473.i

print_tuple_close473.i:                           ; preds = %print_list_body449.i, %print_tuple_single_comma472.i, %print_tuple391.i
  %puts4181.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after394.i

list_table_grow832.i:                             ; preds = %print_after394.i
  %list_table_is_empty834.i = icmp eq i32 %list_table_capacity830.i, 0
  %list_table_doubled835.i = shl i32 %list_table_capacity830.i, 1
  %list_table_new_capacity836.i = select i1 %list_table_is_empty834.i, i32 256, i32 %list_table_doubled835.i
  %list_table_ptr_bytes837.i = shl i32 %list_table_new_capacity836.i, 3
  %list_table_i32_bytes838.i = shl i32 %list_table_new_capacity836.i, 2
  %list_table_new840.i = tail call ptr @realloc(ptr %list_value_base_slot_base724.i, i32 %list_table_ptr_bytes837.i)
  store ptr %list_table_new840.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old841.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new842.i = tail call ptr @realloc(ptr %list_table_old841.i, i32 %list_table_ptr_bytes837.i)
  store ptr %list_table_new842.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old843.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new844.i = tail call ptr @realloc(ptr %list_table_old843.i, i32 %list_table_i32_bytes838.i)
  store ptr %list_table_new844.i, ptr @pyib_list_lengths, align 8
  %list_table_old845.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new846.i = tail call ptr @realloc(ptr %list_table_old845.i, i32 %list_table_i32_bytes838.i)
  store ptr %list_table_new846.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity836.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after833.i

list_table_grow_after833.i:                       ; preds = %list_table_grow832.i, %print_after394.i
  %list_length_ptr_base847.i = load ptr, ptr @pyib_list_lengths, align 8
  %13 = sext i32 %list_id828.i to i64
  %list_length_ptr848.i = getelementptr inbounds i32, ptr %list_length_ptr_base847.i, i64 %13
  store i32 0, ptr %list_length_ptr848.i, align 4
  %list_capacity_ptr_base849.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr850.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base849.i, i64 %13
  store i32 8, ptr %list_capacity_ptr850.i, align 4
  %list_values_alloc851.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc852.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base853.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot854.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base853.i, i64 %13
  %list_tag_base_slot_base855.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot856.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base855.i, i64 %13
  store ptr %list_values_alloc851.i, ptr %list_value_base_slot854.i, align 8
  store ptr %list_tags_alloc852.i, ptr %list_tag_base_slot856.i, align 8
  %list_length_ptr_base858.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr859.i = getelementptr inbounds i32, ptr %list_length_ptr_base858.i, i64 %13
  %list_len860.i = load i32, ptr %list_length_ptr859.i, align 4
  %list_capacity_ptr_base862.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr863.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base862.i, i64 %13
  %list_capacity864.i = load i32, ptr %list_capacity_ptr863.i, align 4
  %list_needs_growth865.not.i = icmp ult i32 %list_len860.i, %list_capacity864.i
  br i1 %list_needs_growth865.not.i, label %list_grow_after867.i, label %list_grow866.i

list_grow866.i:                                   ; preds = %list_table_grow_after833.i
  %list_capacity_doubled868.i = shl i32 %list_capacity864.i, 1
  %list_required_capacity869.i = add i32 %list_len860.i, 1
  %list_new_capacity871.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled868.i, i32 %list_required_capacity869.i)
  %list_value_bytes872.i = shl i32 %list_new_capacity871.i, 3
  %list_tag_bytes873.i = shl i32 %list_new_capacity871.i, 2
  %old_list_values878.i = load ptr, ptr %list_value_base_slot854.i, align 8
  %new_list_values880.i = tail call ptr @realloc(ptr %old_list_values878.i, i32 %list_value_bytes872.i)
  %new_list_tags881.i = tail call ptr @realloc(ptr %list_tags_alloc852.i, i32 %list_tag_bytes873.i)
  store ptr %new_list_values880.i, ptr %list_value_base_slot854.i, align 8
  store ptr %new_list_tags881.i, ptr %list_tag_base_slot856.i, align 8
  store i32 %list_new_capacity871.i, ptr %list_capacity_ptr863.i, align 4
  br label %list_grow_after867.i

list_grow_after867.i:                             ; preds = %list_grow866.i, %list_table_grow_after833.i
  %list_value_base_slot_base883.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot884.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base883.i, i64 %13
  %list_value_base885.i = load ptr, ptr %list_value_base_slot884.i, align 8
  %14 = sext i32 %list_len860.i to i64
  %list_value_ptr886.i = getelementptr inbounds double, ptr %list_value_base885.i, i64 %14
  %list_tag_base_slot_base887.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot888.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base887.i, i64 %13
  %list_tag_base889.i = load ptr, ptr %list_tag_base_slot888.i, align 8
  %list_tag_ptr890.i = getelementptr inbounds i32, ptr %list_tag_base889.i, i64 %14
  store double %fadd.i, ptr %list_value_ptr886.i, align 8
  store i32 0, ptr %list_tag_ptr890.i, align 4
  %list_len_inc891.i = add i32 %list_len860.i, 1
  store i32 %list_len_inc891.i, ptr %list_length_ptr859.i, align 4
  %list_length_ptr_base893.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr894.i = getelementptr inbounds i32, ptr %list_length_ptr_base893.i, i64 %13
  %list_len895.i = load i32, ptr %list_length_ptr894.i, align 4
  %list_capacity_ptr_base897.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr898.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base897.i, i64 %13
  %list_capacity899.i = load i32, ptr %list_capacity_ptr898.i, align 4
  %list_needs_growth900.not.i = icmp ult i32 %list_len895.i, %list_capacity899.i
  br i1 %list_needs_growth900.not.i, label %list_grow_after902.i, label %list_grow901.i

list_grow901.i:                                   ; preds = %list_grow_after867.i
  %list_capacity_doubled903.i = shl i32 %list_capacity899.i, 1
  %list_required_capacity904.i = add i32 %list_len895.i, 1
  %list_new_capacity906.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled903.i, i32 %list_required_capacity904.i)
  %list_value_bytes907.i = shl i32 %list_new_capacity906.i, 3
  %list_tag_bytes908.i = shl i32 %list_new_capacity906.i, 2
  %old_list_values913.i = load ptr, ptr %list_value_base_slot884.i, align 8
  %old_list_tags914.i = load ptr, ptr %list_tag_base_slot888.i, align 8
  %new_list_values915.i = tail call ptr @realloc(ptr %old_list_values913.i, i32 %list_value_bytes907.i)
  %new_list_tags916.i = tail call ptr @realloc(ptr %old_list_tags914.i, i32 %list_tag_bytes908.i)
  store ptr %new_list_values915.i, ptr %list_value_base_slot884.i, align 8
  store ptr %new_list_tags916.i, ptr %list_tag_base_slot888.i, align 8
  store i32 %list_new_capacity906.i, ptr %list_capacity_ptr898.i, align 4
  br label %list_grow_after902.i

list_grow_after902.i:                             ; preds = %list_grow901.i, %list_grow_after867.i
  %list_value_base_slot_base918.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot919.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base918.i, i64 %13
  %list_value_base920.i = load ptr, ptr %list_value_base_slot919.i, align 8
  %15 = sext i32 %list_len895.i to i64
  %list_value_ptr921.i = getelementptr inbounds double, ptr %list_value_base920.i, i64 %15
  %list_tag_base_slot_base922.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot923.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base922.i, i64 %13
  %list_tag_base924.i = load ptr, ptr %list_tag_base_slot923.i, align 8
  %list_tag_ptr925.i = getelementptr inbounds i32, ptr %list_tag_base924.i, i64 %15
  store double %fmul.i, ptr %list_value_ptr921.i, align 8
  store i32 0, ptr %list_tag_ptr925.i, align 4
  %list_len_inc926.i = add i32 %list_len895.i, 1
  store i32 %list_len_inc926.i, ptr %list_length_ptr894.i, align 4
  %putchar4187.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base1005.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1006.i = getelementptr inbounds i32, ptr %list_length_ptr_base1005.i, i64 %13
  %list_len1007.i = load i32, ptr %list_length_ptr1006.i, align 4
  %cond4332.i = icmp eq i32 %list_len1007.i, 0
  br i1 %cond4332.i, label %print_tuple_close1034.i, label %print_list_value1017.peel.i

print_list_value1017.peel.i:                      ; preds = %list_grow_after902.i
  %list_value_base_slot_base1020.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1021.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1020.peel.i, i64 %13
  %list_value_base1022.peel.i = load ptr, ptr %list_value_base_slot1021.peel.i, align 8
  %list_value1028.peel.i = load double, ptr %list_value_base1022.peel.i, align 8
  %print_inline_number_call1030.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1028.peel.i)
  %cond4333.i = icmp eq i32 %list_len1007.i, 1
  br i1 %cond4333.i, label %print_tuple_single_comma1033.i, label %print_list_body1010.i

print_list_body1010.i:                            ; preds = %print_list_value1017.peel.i, %print_list_body1010.i
  %storemerge41884270.i = phi i32 [ %print_list_next1032.i, %print_list_body1010.i ], [ 1, %print_list_value1017.peel.i ]
  %print_list_comma_call1018.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base1020.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1021.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1020.i, i64 %13
  %list_value_base1022.i = load ptr, ptr %list_value_base_slot1021.i, align 8
  %16 = sext i32 %storemerge41884270.i to i64
  %list_value_ptr1023.i = getelementptr inbounds double, ptr %list_value_base1022.i, i64 %16
  %list_value1028.i = load double, ptr %list_value_ptr1023.i, align 8
  %print_inline_number_call1030.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1028.i)
  %print_list_next1032.i = add nuw i32 %storemerge41884270.i, 1
  %print_list_keep_going1013.i = icmp ult i32 %print_list_next1032.i, %list_len1007.i
  br i1 %print_list_keep_going1013.i, label %print_list_body1010.i, label %print_tuple_close1034.i, !llvm.loop !6

print_tuple_single_comma1033.i:                   ; preds = %print_list_value1017.peel.i
  %putchar4189.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1034.i

print_tuple_close1034.i:                          ; preds = %print_list_body1010.i, %print_tuple_single_comma1033.i, %list_grow_after902.i
  %puts4190.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  %list_value_base_slot_base1105.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1106.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1105.i, i64 %13
  %list_value_base1107.i = load ptr, ptr %list_value_base_slot1106.i, align 8
  %list_value_ptr1108.i = getelementptr inbounds double, ptr %list_value_base1107.i, i64 1
  %list_tag_base_slot_base1109.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1110.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1109.i, i64 %13
  %list_tag_base1111.i = load ptr, ptr %list_tag_base_slot1110.i, align 8
  %list_tag_ptr1112.i = getelementptr inbounds i32, ptr %list_tag_base1111.i, i64 1
  %list_value1113.i = load double, ptr %list_value_ptr1108.i, align 8
  %list_tag1114.i = load i32, ptr %list_tag_ptr1112.i, align 4
  %list_value1128.i = load double, ptr %list_value_base1107.i, align 8
  %list_tag1129.i = load i32, ptr %list_tag_base1111.i, align 4
  switch i32 %list_tag1129.i, label %print_number1163.i [
    i32 1, label %print_bool1158.i
    i32 5, label %print_list1160.i
    i32 7, label %print_tuple1161.i
    i32 6, label %print_dict1162.i
    i32 4, label %print_after1164.i
  ]

print_bool1158.i:                                 ; preds = %print_tuple_close1034.i
  %bool_true1174.i = fcmp ueq double %list_value1128.i, 0.000000e+00
  br i1 %bool_true1174.i, label %print_false1176.i, label %print_true1175.i

print_list1160.i:                                 ; preds = %print_tuple_close1034.i
  %putchar4196.i = tail call i32 @putchar(i32 91)
  %list_len_id1182.i = fptoui double %list_value1128.i to i32
  %list_length_ptr_base1183.i = load ptr, ptr @pyib_list_lengths, align 8
  %17 = sext i32 %list_len_id1182.i to i64
  %list_length_ptr1184.i = getelementptr inbounds i32, ptr %list_length_ptr_base1183.i, i64 %17
  %list_len1185.i = load i32, ptr %list_length_ptr1184.i, align 4
  %print_list_keep_going11914273.not.i = icmp eq i32 %list_len1185.i, 0
  br i1 %print_list_keep_going11914273.not.i, label %print_list_after1189.i, label %print_list_value1195.peel.i

print_list_value1195.peel.i:                      ; preds = %print_list1160.i
  %list_value_base_slot_base1198.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1199.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1198.peel.i, i64 %17
  %list_value_base1200.peel.i = load ptr, ptr %list_value_base_slot1199.peel.i, align 8
  %list_value1206.peel.i = load double, ptr %list_value_base1200.peel.i, align 8
  %print_inline_number_call1208.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1206.peel.i)
  %print_list_keep_going1191.peel.not.i = icmp eq i32 %list_len1185.i, 1
  br i1 %print_list_keep_going1191.peel.not.i, label %print_list_after1189.i, label %print_list_body1188.i

print_tuple1161.i:                                ; preds = %print_tuple_close1034.i
  %putchar4192.i = tail call i32 @putchar(i32 40)
  %list_len_id1213.i = fptoui double %list_value1128.i to i32
  %list_length_ptr_base1214.i = load ptr, ptr @pyib_list_lengths, align 8
  %18 = sext i32 %list_len_id1213.i to i64
  %list_length_ptr1215.i = getelementptr inbounds i32, ptr %list_length_ptr_base1214.i, i64 %18
  %list_len1216.i = load i32, ptr %list_length_ptr1215.i, align 4
  %cond4334.i = icmp eq i32 %list_len1216.i, 0
  br i1 %cond4334.i, label %print_tuple_close1243.i, label %print_list_value1226.peel.i

print_list_value1226.peel.i:                      ; preds = %print_tuple1161.i
  %list_value_base_slot_base1229.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1230.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1229.peel.i, i64 %18
  %list_value_base1231.peel.i = load ptr, ptr %list_value_base_slot1230.peel.i, align 8
  %list_value1237.peel.i = load double, ptr %list_value_base1231.peel.i, align 8
  %print_inline_number_call1239.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1237.peel.i)
  %cond4335.i = icmp eq i32 %list_len1216.i, 1
  br i1 %cond4335.i, label %print_tuple_single_comma1242.i, label %print_list_body1219.i

print_dict1162.i:                                 ; preds = %print_tuple_close1034.i
  %putchar4191.i = tail call i32 @putchar(i32 123)
  unreachable

print_number1163.i:                               ; preds = %print_tuple_close1034.i
  %print_number_call1290.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value1128.i)
  br label %print_after1164.i

print_after1164.i:                                ; preds = %print_tuple_close1243.i, %print_list_after1189.i, %print_false1176.i, %print_true1175.i, %print_number1163.i, %print_tuple_close1034.i
  switch i32 %list_tag1114.i, label %print_number1318.i [
    i32 1, label %print_bool1313.i
    i32 5, label %print_list1315.i
    i32 7, label %print_tuple1316.i
    i32 6, label %print_dict1317.i
    i32 4, label %print_after1518.i
  ]

print_true1175.i:                                 ; preds = %print_bool1158.i
  %puts4200.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.319)
  br label %print_after1164.i

print_false1176.i:                                ; preds = %print_bool1158.i
  %puts4199.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  br label %print_after1164.i

print_list_body1188.i:                            ; preds = %print_list_value1195.peel.i, %print_list_body1188.i
  %storemerge41974274.i = phi i32 [ %print_list_next1210.i, %print_list_body1188.i ], [ 1, %print_list_value1195.peel.i ]
  %print_list_comma_call1196.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base1198.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1199.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1198.i, i64 %17
  %list_value_base1200.i = load ptr, ptr %list_value_base_slot1199.i, align 8
  %19 = sext i32 %storemerge41974274.i to i64
  %list_value_ptr1201.i = getelementptr inbounds double, ptr %list_value_base1200.i, i64 %19
  %list_value1206.i = load double, ptr %list_value_ptr1201.i, align 8
  %print_inline_number_call1208.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1206.i)
  %print_list_next1210.i = add nuw i32 %storemerge41974274.i, 1
  %print_list_keep_going1191.i = icmp ult i32 %print_list_next1210.i, %list_len1185.i
  br i1 %print_list_keep_going1191.i, label %print_list_body1188.i, label %print_list_after1189.i, !llvm.loop !7

print_list_after1189.i:                           ; preds = %print_list_body1188.i, %print_list_value1195.peel.i, %print_list1160.i
  %puts4198.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.322)
  br label %print_after1164.i

print_list_body1219.i:                            ; preds = %print_list_value1226.peel.i, %print_list_body1219.i
  %storemerge41934272.i = phi i32 [ %print_list_next1241.i, %print_list_body1219.i ], [ 1, %print_list_value1226.peel.i ]
  %print_list_comma_call1227.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base1229.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1230.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1229.i, i64 %18
  %list_value_base1231.i = load ptr, ptr %list_value_base_slot1230.i, align 8
  %20 = sext i32 %storemerge41934272.i to i64
  %list_value_ptr1232.i = getelementptr inbounds double, ptr %list_value_base1231.i, i64 %20
  %list_value1237.i = load double, ptr %list_value_ptr1232.i, align 8
  %print_inline_number_call1239.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1237.i)
  %print_list_next1241.i = add nuw i32 %storemerge41934272.i, 1
  %print_list_keep_going1222.i = icmp ult i32 %print_list_next1241.i, %list_len1216.i
  br i1 %print_list_keep_going1222.i, label %print_list_body1219.i, label %print_tuple_close1243.i, !llvm.loop !8

print_tuple_single_comma1242.i:                   ; preds = %print_list_value1226.peel.i
  %putchar4194.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1243.i

print_tuple_close1243.i:                          ; preds = %print_list_body1219.i, %print_tuple_single_comma1242.i, %print_tuple1161.i
  %puts4195.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after1164.i

print_bool1313.i:                                 ; preds = %print_after1164.i
  %bool_true1329.i = fcmp ueq double %list_value1113.i, 0.000000e+00
  br i1 %bool_true1329.i, label %print_false1331.i, label %print_true1330.i

print_list1315.i:                                 ; preds = %print_after1164.i
  %putchar4206.i = tail call i32 @putchar(i32 91)
  %list_len_id1337.i = fptoui double %list_value1113.i to i32
  %list_length_ptr_base1338.i = load ptr, ptr @pyib_list_lengths, align 8
  %21 = sext i32 %list_len_id1337.i to i64
  %list_length_ptr1339.i = getelementptr inbounds i32, ptr %list_length_ptr_base1338.i, i64 %21
  %list_len1340.i = load i32, ptr %list_length_ptr1339.i, align 4
  %print_list_keep_going13464277.not.i = icmp eq i32 %list_len1340.i, 0
  br i1 %print_list_keep_going13464277.not.i, label %print_list_after1344.i, label %print_list_value1350.peel.i

print_list_value1350.peel.i:                      ; preds = %print_list1315.i
  %list_value_base_slot_base1353.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1354.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1353.peel.i, i64 %21
  %list_value_base1355.peel.i = load ptr, ptr %list_value_base_slot1354.peel.i, align 8
  %list_value1361.peel.i = load double, ptr %list_value_base1355.peel.i, align 8
  %print_inline_number_call1363.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1361.peel.i)
  %print_list_keep_going1346.peel.not.i = icmp eq i32 %list_len1340.i, 1
  br i1 %print_list_keep_going1346.peel.not.i, label %print_list_after1344.i, label %print_list_body1343.i

print_tuple1316.i:                                ; preds = %print_after1164.i
  %putchar4202.i = tail call i32 @putchar(i32 40)
  %list_len_id1368.i = fptoui double %list_value1113.i to i32
  %list_length_ptr_base1369.i = load ptr, ptr @pyib_list_lengths, align 8
  %22 = sext i32 %list_len_id1368.i to i64
  %list_length_ptr1370.i = getelementptr inbounds i32, ptr %list_length_ptr_base1369.i, i64 %22
  %list_len1371.i = load i32, ptr %list_length_ptr1370.i, align 4
  %cond4336.i = icmp eq i32 %list_len1371.i, 0
  br i1 %cond4336.i, label %print_tuple_close1398.i, label %print_list_value1381.peel.i

print_list_value1381.peel.i:                      ; preds = %print_tuple1316.i
  %list_value_base_slot_base1384.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1385.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1384.peel.i, i64 %22
  %list_value_base1386.peel.i = load ptr, ptr %list_value_base_slot1385.peel.i, align 8
  %list_value1392.peel.i = load double, ptr %list_value_base1386.peel.i, align 8
  %print_inline_number_call1394.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1392.peel.i)
  %cond4337.i = icmp eq i32 %list_len1371.i, 1
  br i1 %cond4337.i, label %print_tuple_single_comma1397.i, label %print_list_body1374.i

print_dict1317.i:                                 ; preds = %print_after1164.i
  %putchar4201.i = tail call i32 @putchar(i32 123)
  unreachable

print_number1318.i:                               ; preds = %print_after1164.i
  %print_number_call1445.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value1113.i)
  br label %print_after1319.i

print_after1319.i:                                ; preds = %print_tuple_close1398.i, %print_list_after1344.i, %print_false1331.i, %print_true1330.i, %print_number1318.i
  switch i32 %list_tag1114.i, label %print_number1517.i [
    i32 1, label %print_bool1512.i
    i32 5, label %print_list1514.i
    i32 7, label %print_tuple1515.i
    i32 6, label %print_dict1516.i
    i32 4, label %print_after1518.i
  ]

print_true1330.i:                                 ; preds = %print_bool1313.i
  %puts4210.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.319)
  br label %print_after1319.i

print_false1331.i:                                ; preds = %print_bool1313.i
  %puts4209.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  br label %print_after1319.i

print_list_body1343.i:                            ; preds = %print_list_value1350.peel.i, %print_list_body1343.i
  %storemerge42074278.i = phi i32 [ %print_list_next1365.i, %print_list_body1343.i ], [ 1, %print_list_value1350.peel.i ]
  %print_list_comma_call1351.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base1353.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1354.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1353.i, i64 %21
  %list_value_base1355.i = load ptr, ptr %list_value_base_slot1354.i, align 8
  %23 = sext i32 %storemerge42074278.i to i64
  %list_value_ptr1356.i = getelementptr inbounds double, ptr %list_value_base1355.i, i64 %23
  %list_value1361.i = load double, ptr %list_value_ptr1356.i, align 8
  %print_inline_number_call1363.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1361.i)
  %print_list_next1365.i = add nuw i32 %storemerge42074278.i, 1
  %print_list_keep_going1346.i = icmp ult i32 %print_list_next1365.i, %list_len1340.i
  br i1 %print_list_keep_going1346.i, label %print_list_body1343.i, label %print_list_after1344.i, !llvm.loop !9

print_list_after1344.i:                           ; preds = %print_list_body1343.i, %print_list_value1350.peel.i, %print_list1315.i
  %puts4208.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.322)
  br label %print_after1319.i

print_list_body1374.i:                            ; preds = %print_list_value1381.peel.i, %print_list_body1374.i
  %storemerge42034276.i = phi i32 [ %print_list_next1396.i, %print_list_body1374.i ], [ 1, %print_list_value1381.peel.i ]
  %print_list_comma_call1382.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base1384.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1385.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1384.i, i64 %22
  %list_value_base1386.i = load ptr, ptr %list_value_base_slot1385.i, align 8
  %24 = sext i32 %storemerge42034276.i to i64
  %list_value_ptr1387.i = getelementptr inbounds double, ptr %list_value_base1386.i, i64 %24
  %list_value1392.i = load double, ptr %list_value_ptr1387.i, align 8
  %print_inline_number_call1394.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1392.i)
  %print_list_next1396.i = add nuw i32 %storemerge42034276.i, 1
  %print_list_keep_going1377.i = icmp ult i32 %print_list_next1396.i, %list_len1371.i
  br i1 %print_list_keep_going1377.i, label %print_list_body1374.i, label %print_tuple_close1398.i, !llvm.loop !10

print_tuple_single_comma1397.i:                   ; preds = %print_list_value1381.peel.i
  %putchar4204.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1398.i

print_tuple_close1398.i:                          ; preds = %print_list_body1374.i, %print_tuple_single_comma1397.i, %print_tuple1316.i
  %puts4205.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after1319.i

print_bool1512.i:                                 ; preds = %print_after1319.i
  %bool_true1528.i = fcmp ueq double %list_value1113.i, 0.000000e+00
  br i1 %bool_true1528.i, label %print_false1530.i, label %print_true1529.i

print_list1514.i:                                 ; preds = %print_after1319.i
  %putchar4216.i = tail call i32 @putchar(i32 91)
  %list_len_id1536.i = fptoui double %list_value1113.i to i32
  %list_length_ptr_base1537.i = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_len_id1536.i to i64
  %list_length_ptr1538.i = getelementptr inbounds i32, ptr %list_length_ptr_base1537.i, i64 %25
  %list_len1539.i = load i32, ptr %list_length_ptr1538.i, align 4
  %print_list_keep_going15454281.not.i = icmp eq i32 %list_len1539.i, 0
  br i1 %print_list_keep_going15454281.not.i, label %print_list_after1543.i, label %print_list_value1549.peel.i

print_list_value1549.peel.i:                      ; preds = %print_list1514.i
  %list_value_base_slot_base1552.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1553.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1552.peel.i, i64 %25
  %list_value_base1554.peel.i = load ptr, ptr %list_value_base_slot1553.peel.i, align 8
  %list_value1560.peel.i = load double, ptr %list_value_base1554.peel.i, align 8
  %print_inline_number_call1562.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1560.peel.i)
  %print_list_keep_going1545.peel.not.i = icmp eq i32 %list_len1539.i, 1
  br i1 %print_list_keep_going1545.peel.not.i, label %print_list_after1543.i, label %print_list_body1542.i

print_tuple1515.i:                                ; preds = %print_after1319.i
  %putchar4212.i = tail call i32 @putchar(i32 40)
  %list_len_id1567.i = fptoui double %list_value1113.i to i32
  %list_length_ptr_base1568.i = load ptr, ptr @pyib_list_lengths, align 8
  %26 = sext i32 %list_len_id1567.i to i64
  %list_length_ptr1569.i = getelementptr inbounds i32, ptr %list_length_ptr_base1568.i, i64 %26
  %list_len1570.i = load i32, ptr %list_length_ptr1569.i, align 4
  %cond4338.i = icmp eq i32 %list_len1570.i, 0
  br i1 %cond4338.i, label %print_tuple_close1597.i, label %print_list_value1580.peel.i

print_list_value1580.peel.i:                      ; preds = %print_tuple1515.i
  %list_value_base_slot_base1583.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1584.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1583.peel.i, i64 %26
  %list_value_base1585.peel.i = load ptr, ptr %list_value_base_slot1584.peel.i, align 8
  %list_value1591.peel.i = load double, ptr %list_value_base1585.peel.i, align 8
  %print_inline_number_call1593.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1591.peel.i)
  %cond4339.i = icmp eq i32 %list_len1570.i, 1
  br i1 %cond4339.i, label %print_tuple_single_comma1596.i, label %print_list_body1573.i

print_dict1516.i:                                 ; preds = %print_after1319.i
  %putchar4211.i = tail call i32 @putchar(i32 123)
  unreachable

print_number1517.i:                               ; preds = %print_after1319.i
  %print_number_call1644.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value1113.i)
  br label %print_after1518.i

print_after1518.i:                                ; preds = %print_tuple_close1597.i, %print_list_after1543.i, %print_false1530.i, %print_true1529.i, %print_number1517.i, %print_after1319.i, %print_after1164.i
  switch i32 %list_tag1129.i, label %print_number1672.i [
    i32 1, label %print_bool1667.i
    i32 5, label %print_list1669.i
    i32 7, label %print_tuple1670.i
    i32 6, label %print_dict1671.i
    i32 4, label %print_after1673.i
  ]

print_true1529.i:                                 ; preds = %print_bool1512.i
  %puts4220.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.319)
  br label %print_after1518.i

print_false1530.i:                                ; preds = %print_bool1512.i
  %puts4219.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  br label %print_after1518.i

print_list_body1542.i:                            ; preds = %print_list_value1549.peel.i, %print_list_body1542.i
  %storemerge42174282.i = phi i32 [ %print_list_next1564.i, %print_list_body1542.i ], [ 1, %print_list_value1549.peel.i ]
  %print_list_comma_call1550.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base1552.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1553.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1552.i, i64 %25
  %list_value_base1554.i = load ptr, ptr %list_value_base_slot1553.i, align 8
  %27 = sext i32 %storemerge42174282.i to i64
  %list_value_ptr1555.i = getelementptr inbounds double, ptr %list_value_base1554.i, i64 %27
  %list_value1560.i = load double, ptr %list_value_ptr1555.i, align 8
  %print_inline_number_call1562.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1560.i)
  %print_list_next1564.i = add nuw i32 %storemerge42174282.i, 1
  %print_list_keep_going1545.i = icmp ult i32 %print_list_next1564.i, %list_len1539.i
  br i1 %print_list_keep_going1545.i, label %print_list_body1542.i, label %print_list_after1543.i, !llvm.loop !11

print_list_after1543.i:                           ; preds = %print_list_body1542.i, %print_list_value1549.peel.i, %print_list1514.i
  %puts4218.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.322)
  br label %print_after1518.i

print_list_body1573.i:                            ; preds = %print_list_value1580.peel.i, %print_list_body1573.i
  %storemerge42134280.i = phi i32 [ %print_list_next1595.i, %print_list_body1573.i ], [ 1, %print_list_value1580.peel.i ]
  %print_list_comma_call1581.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base1583.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1584.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1583.i, i64 %26
  %list_value_base1585.i = load ptr, ptr %list_value_base_slot1584.i, align 8
  %28 = sext i32 %storemerge42134280.i to i64
  %list_value_ptr1586.i = getelementptr inbounds double, ptr %list_value_base1585.i, i64 %28
  %list_value1591.i = load double, ptr %list_value_ptr1586.i, align 8
  %print_inline_number_call1593.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1591.i)
  %print_list_next1595.i = add nuw i32 %storemerge42134280.i, 1
  %print_list_keep_going1576.i = icmp ult i32 %print_list_next1595.i, %list_len1570.i
  br i1 %print_list_keep_going1576.i, label %print_list_body1573.i, label %print_tuple_close1597.i, !llvm.loop !12

print_tuple_single_comma1596.i:                   ; preds = %print_list_value1580.peel.i
  %putchar4214.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1597.i

print_tuple_close1597.i:                          ; preds = %print_list_body1573.i, %print_tuple_single_comma1596.i, %print_tuple1515.i
  %puts4215.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after1518.i

print_bool1667.i:                                 ; preds = %print_after1518.i
  %bool_true1683.i = fcmp ueq double %list_value1128.i, 0.000000e+00
  br i1 %bool_true1683.i, label %print_false1685.i, label %print_true1684.i

print_list1669.i:                                 ; preds = %print_after1518.i
  %putchar4226.i = tail call i32 @putchar(i32 91)
  %list_len_id1691.i = fptoui double %list_value1128.i to i32
  %list_length_ptr_base1692.i = load ptr, ptr @pyib_list_lengths, align 8
  %29 = sext i32 %list_len_id1691.i to i64
  %list_length_ptr1693.i = getelementptr inbounds i32, ptr %list_length_ptr_base1692.i, i64 %29
  %list_len1694.i = load i32, ptr %list_length_ptr1693.i, align 4
  %print_list_keep_going17004285.not.i = icmp eq i32 %list_len1694.i, 0
  br i1 %print_list_keep_going17004285.not.i, label %print_list_after1698.i, label %print_list_value1704.peel.i

print_list_value1704.peel.i:                      ; preds = %print_list1669.i
  %list_value_base_slot_base1707.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1708.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1707.peel.i, i64 %29
  %list_value_base1709.peel.i = load ptr, ptr %list_value_base_slot1708.peel.i, align 8
  %list_value1715.peel.i = load double, ptr %list_value_base1709.peel.i, align 8
  %print_inline_number_call1717.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1715.peel.i)
  %print_list_keep_going1700.peel.not.i = icmp eq i32 %list_len1694.i, 1
  br i1 %print_list_keep_going1700.peel.not.i, label %print_list_after1698.i, label %print_list_body1697.i

print_tuple1670.i:                                ; preds = %print_after1518.i
  %putchar4222.i = tail call i32 @putchar(i32 40)
  %list_len_id1722.i = fptoui double %list_value1128.i to i32
  %list_length_ptr_base1723.i = load ptr, ptr @pyib_list_lengths, align 8
  %30 = sext i32 %list_len_id1722.i to i64
  %list_length_ptr1724.i = getelementptr inbounds i32, ptr %list_length_ptr_base1723.i, i64 %30
  %list_len1725.i = load i32, ptr %list_length_ptr1724.i, align 4
  %cond4340.i = icmp eq i32 %list_len1725.i, 0
  br i1 %cond4340.i, label %print_tuple_close1752.i, label %print_list_value1735.peel.i

print_list_value1735.peel.i:                      ; preds = %print_tuple1670.i
  %list_value_base_slot_base1738.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1739.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1738.peel.i, i64 %30
  %list_value_base1740.peel.i = load ptr, ptr %list_value_base_slot1739.peel.i, align 8
  %list_value1746.peel.i = load double, ptr %list_value_base1740.peel.i, align 8
  %print_inline_number_call1748.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1746.peel.i)
  %cond4341.i = icmp eq i32 %list_len1725.i, 1
  br i1 %cond4341.i, label %print_tuple_single_comma1751.i, label %print_list_body1728.i

print_dict1671.i:                                 ; preds = %print_after1518.i
  %putchar4221.i = tail call i32 @putchar(i32 123)
  unreachable

print_number1672.i:                               ; preds = %print_after1518.i
  %print_number_call1799.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %list_value1128.i)
  br label %print_after1673.i

print_after1673.i:                                ; preds = %print_tuple_close1752.i, %print_list_after1698.i, %print_false1685.i, %print_true1684.i, %print_number1672.i, %print_after1518.i
  %list_id1810.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1811.i = add i32 %list_id1810.i, 1
  store i32 %next_list_id1811.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1812.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1813.not.i = icmp ult i32 %list_id1810.i, %list_table_capacity1812.i
  br i1 %list_table_needs_growth1813.not.i, label %list_table_grow_after1815.i, label %list_table_grow1814.i

print_true1684.i:                                 ; preds = %print_bool1667.i
  %puts4230.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.319)
  br label %print_after1673.i

print_false1685.i:                                ; preds = %print_bool1667.i
  %puts4229.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.318)
  br label %print_after1673.i

print_list_body1697.i:                            ; preds = %print_list_value1704.peel.i, %print_list_body1697.i
  %storemerge42274286.i = phi i32 [ %print_list_next1719.i, %print_list_body1697.i ], [ 1, %print_list_value1704.peel.i ]
  %print_list_comma_call1705.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base1707.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1708.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1707.i, i64 %29
  %list_value_base1709.i = load ptr, ptr %list_value_base_slot1708.i, align 8
  %31 = sext i32 %storemerge42274286.i to i64
  %list_value_ptr1710.i = getelementptr inbounds double, ptr %list_value_base1709.i, i64 %31
  %list_value1715.i = load double, ptr %list_value_ptr1710.i, align 8
  %print_inline_number_call1717.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1715.i)
  %print_list_next1719.i = add nuw i32 %storemerge42274286.i, 1
  %print_list_keep_going1700.i = icmp ult i32 %print_list_next1719.i, %list_len1694.i
  br i1 %print_list_keep_going1700.i, label %print_list_body1697.i, label %print_list_after1698.i, !llvm.loop !13

print_list_after1698.i:                           ; preds = %print_list_body1697.i, %print_list_value1704.peel.i, %print_list1669.i
  %puts4228.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.322)
  br label %print_after1673.i

print_list_body1728.i:                            ; preds = %print_list_value1735.peel.i, %print_list_body1728.i
  %storemerge42234284.i = phi i32 [ %print_list_next1750.i, %print_list_body1728.i ], [ 1, %print_list_value1735.peel.i ]
  %print_list_comma_call1736.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base1738.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1739.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1738.i, i64 %30
  %list_value_base1740.i = load ptr, ptr %list_value_base_slot1739.i, align 8
  %32 = sext i32 %storemerge42234284.i to i64
  %list_value_ptr1741.i = getelementptr inbounds double, ptr %list_value_base1740.i, i64 %32
  %list_value1746.i = load double, ptr %list_value_ptr1741.i, align 8
  %print_inline_number_call1748.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1746.i)
  %print_list_next1750.i = add nuw i32 %storemerge42234284.i, 1
  %print_list_keep_going1731.i = icmp ult i32 %print_list_next1750.i, %list_len1725.i
  br i1 %print_list_keep_going1731.i, label %print_list_body1728.i, label %print_tuple_close1752.i, !llvm.loop !14

print_tuple_single_comma1751.i:                   ; preds = %print_list_value1735.peel.i
  %putchar4224.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1752.i

print_tuple_close1752.i:                          ; preds = %print_list_body1728.i, %print_tuple_single_comma1751.i, %print_tuple1670.i
  %puts4225.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  br label %print_after1673.i

list_table_grow1814.i:                            ; preds = %print_after1673.i
  %list_table_is_empty1816.i = icmp eq i32 %list_table_capacity1812.i, 0
  %list_table_doubled1817.i = shl i32 %list_table_capacity1812.i, 1
  %list_table_new_capacity1818.i = select i1 %list_table_is_empty1816.i, i32 256, i32 %list_table_doubled1817.i
  %list_table_ptr_bytes1819.i = shl i32 %list_table_new_capacity1818.i, 3
  %list_table_i32_bytes1820.i = shl i32 %list_table_new_capacity1818.i, 2
  %list_table_old1821.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1822.i = tail call ptr @realloc(ptr %list_table_old1821.i, i32 %list_table_ptr_bytes1819.i)
  store ptr %list_table_new1822.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1823.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1824.i = tail call ptr @realloc(ptr %list_table_old1823.i, i32 %list_table_ptr_bytes1819.i)
  store ptr %list_table_new1824.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1825.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1826.i = tail call ptr @realloc(ptr %list_table_old1825.i, i32 %list_table_i32_bytes1820.i)
  store ptr %list_table_new1826.i, ptr @pyib_list_lengths, align 8
  %list_table_old1827.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1828.i = tail call ptr @realloc(ptr %list_table_old1827.i, i32 %list_table_i32_bytes1820.i)
  store ptr %list_table_new1828.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1818.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1815.i

list_table_grow_after1815.i:                      ; preds = %list_table_grow1814.i, %print_after1673.i
  %list_length_ptr_base1829.i = load ptr, ptr @pyib_list_lengths, align 8
  %33 = sext i32 %list_id1810.i to i64
  %list_length_ptr1830.i = getelementptr inbounds i32, ptr %list_length_ptr_base1829.i, i64 %33
  store i32 0, ptr %list_length_ptr1830.i, align 4
  %list_capacity_ptr_base1831.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1832.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1831.i, i64 %33
  store i32 8, ptr %list_capacity_ptr1832.i, align 4
  %list_values_alloc1833.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1834.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1835.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1836.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1835.i, i64 %33
  %list_tag_base_slot_base1837.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1838.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1837.i, i64 %33
  store ptr %list_values_alloc1833.i, ptr %list_value_base_slot1836.i, align 8
  store ptr %list_tags_alloc1834.i, ptr %list_tag_base_slot1838.i, align 8
  %list_length_ptr_base1841.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1842.i = getelementptr inbounds i32, ptr %list_length_ptr_base1841.i, i64 %33
  %list_len1843.i = load i32, ptr %list_length_ptr1842.i, align 4
  %list_capacity_ptr_base1845.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1846.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1845.i, i64 %33
  %list_capacity1847.i = load i32, ptr %list_capacity_ptr1846.i, align 4
  %list_needs_growth1848.not.i = icmp ult i32 %list_len1843.i, %list_capacity1847.i
  br i1 %list_needs_growth1848.not.i, label %list_grow_after1850.i, label %list_grow1849.i

list_grow1849.i:                                  ; preds = %list_table_grow_after1815.i
  %list_capacity_doubled1851.i = shl i32 %list_capacity1847.i, 1
  %list_required_capacity1852.i = add i32 %list_len1843.i, 1
  %list_new_capacity1854.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1851.i, i32 %list_required_capacity1852.i)
  %list_value_bytes1855.i = shl i32 %list_new_capacity1854.i, 3
  %list_tag_bytes1856.i = shl i32 %list_new_capacity1854.i, 2
  %old_list_values1861.i = load ptr, ptr %list_value_base_slot1836.i, align 8
  %new_list_values1863.i = tail call ptr @realloc(ptr %old_list_values1861.i, i32 %list_value_bytes1855.i)
  %new_list_tags1864.i = tail call ptr @realloc(ptr %list_tags_alloc1834.i, i32 %list_tag_bytes1856.i)
  store ptr %new_list_values1863.i, ptr %list_value_base_slot1836.i, align 8
  store ptr %new_list_tags1864.i, ptr %list_tag_base_slot1838.i, align 8
  store i32 %list_new_capacity1854.i, ptr %list_capacity_ptr1846.i, align 4
  br label %list_grow_after1850.i

list_grow_after1850.i:                            ; preds = %list_grow1849.i, %list_table_grow_after1815.i
  %list_value_base_slot_base1866.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1867.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1866.i, i64 %33
  %list_value_base1868.i = load ptr, ptr %list_value_base_slot1867.i, align 8
  %34 = sext i32 %list_len1843.i to i64
  %list_value_ptr1869.i = getelementptr inbounds double, ptr %list_value_base1868.i, i64 %34
  %list_tag_base_slot_base1870.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1871.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1870.i, i64 %33
  %list_tag_base1872.i = load ptr, ptr %list_tag_base_slot1871.i, align 8
  %list_tag_ptr1873.i = getelementptr inbounds i32, ptr %list_tag_base1872.i, i64 %34
  store double 7.000000e+00, ptr %list_value_ptr1869.i, align 8
  store i32 0, ptr %list_tag_ptr1873.i, align 4
  %list_len_inc1874.i = add i32 %list_len1843.i, 1
  store i32 %list_len_inc1874.i, ptr %list_length_ptr1842.i, align 4
  %putchar4231.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base1953.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1954.i = getelementptr inbounds i32, ptr %list_length_ptr_base1953.i, i64 %33
  %list_len1955.i = load i32, ptr %list_length_ptr1954.i, align 4
  %cond4342.i = icmp eq i32 %list_len1955.i, 0
  br i1 %cond4342.i, label %print_tuple_close1982.i, label %print_list_value1965.peel.i

print_list_value1965.peel.i:                      ; preds = %list_grow_after1850.i
  %list_value_base_slot_base1968.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1969.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1968.peel.i, i64 %33
  %list_value_base1970.peel.i = load ptr, ptr %list_value_base_slot1969.peel.i, align 8
  %list_value1976.peel.i = load double, ptr %list_value_base1970.peel.i, align 8
  %print_inline_number_call1978.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1976.peel.i)
  %cond4343.i = icmp eq i32 %list_len1955.i, 1
  br i1 %cond4343.i, label %print_tuple_single_comma1981.i, label %print_list_body1958.i

print_list_body1958.i:                            ; preds = %print_list_value1965.peel.i, %print_list_body1958.i
  %storemerge42324288.i = phi i32 [ %print_list_next1980.i, %print_list_body1958.i ], [ 1, %print_list_value1965.peel.i ]
  %print_list_comma_call1966.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base1968.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1969.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1968.i, i64 %33
  %list_value_base1970.i = load ptr, ptr %list_value_base_slot1969.i, align 8
  %35 = sext i32 %storemerge42324288.i to i64
  %list_value_ptr1971.i = getelementptr inbounds double, ptr %list_value_base1970.i, i64 %35
  %list_value1976.i = load double, ptr %list_value_ptr1971.i, align 8
  %print_inline_number_call1978.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value1976.i)
  %print_list_next1980.i = add nuw i32 %storemerge42324288.i, 1
  %print_list_keep_going1961.i = icmp ult i32 %print_list_next1980.i, %list_len1955.i
  br i1 %print_list_keep_going1961.i, label %print_list_body1958.i, label %print_tuple_close1982.i, !llvm.loop !15

print_tuple_single_comma1981.i:                   ; preds = %print_list_value1965.peel.i
  %putchar4233.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1982.i

print_tuple_close1982.i:                          ; preds = %print_list_body1958.i, %print_tuple_single_comma1981.i, %list_grow_after1850.i
  %puts4234.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  %list_id2040.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2041.i = add i32 %list_id2040.i, 1
  store i32 %next_list_id2041.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity2042.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2043.not.i = icmp ult i32 %list_id2040.i, %list_table_capacity2042.i
  br i1 %list_table_needs_growth2043.not.i, label %list_table_grow_after2045.i, label %list_table_grow2044.i

list_table_grow2044.i:                            ; preds = %print_tuple_close1982.i
  %list_table_is_empty2046.i = icmp eq i32 %list_table_capacity2042.i, 0
  %list_table_doubled2047.i = shl i32 %list_table_capacity2042.i, 1
  %list_table_new_capacity2048.i = select i1 %list_table_is_empty2046.i, i32 256, i32 %list_table_doubled2047.i
  %list_table_ptr_bytes2049.i = shl i32 %list_table_new_capacity2048.i, 3
  %list_table_i32_bytes2050.i = shl i32 %list_table_new_capacity2048.i, 2
  %list_table_old2051.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2052.i = tail call ptr @realloc(ptr %list_table_old2051.i, i32 %list_table_ptr_bytes2049.i)
  store ptr %list_table_new2052.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2053.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2054.i = tail call ptr @realloc(ptr %list_table_old2053.i, i32 %list_table_ptr_bytes2049.i)
  store ptr %list_table_new2054.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2055.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2056.i = tail call ptr @realloc(ptr %list_table_old2055.i, i32 %list_table_i32_bytes2050.i)
  store ptr %list_table_new2056.i, ptr @pyib_list_lengths, align 8
  %list_table_old2057.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2058.i = tail call ptr @realloc(ptr %list_table_old2057.i, i32 %list_table_i32_bytes2050.i)
  store ptr %list_table_new2058.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2048.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2045.i

list_table_grow_after2045.i:                      ; preds = %list_table_grow2044.i, %print_tuple_close1982.i
  %list_length_ptr_base2059.i = load ptr, ptr @pyib_list_lengths, align 8
  %36 = sext i32 %list_id2040.i to i64
  %list_length_ptr2060.i = getelementptr inbounds i32, ptr %list_length_ptr_base2059.i, i64 %36
  store i32 0, ptr %list_length_ptr2060.i, align 4
  %list_capacity_ptr_base2061.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2062.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2061.i, i64 %36
  store i32 8, ptr %list_capacity_ptr2062.i, align 4
  %list_values_alloc2063.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2064.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2065.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2066.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2065.i, i64 %36
  %list_tag_base_slot_base2067.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2068.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2067.i, i64 %36
  store ptr %list_values_alloc2063.i, ptr %list_value_base_slot2066.i, align 8
  store ptr %list_tags_alloc2064.i, ptr %list_tag_base_slot2068.i, align 8
  %putchar4235.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base2148.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2149.i = getelementptr inbounds i32, ptr %list_length_ptr_base2148.i, i64 %36
  %list_len2150.i = load i32, ptr %list_length_ptr2149.i, align 4
  %cond4344.i = icmp eq i32 %list_len2150.i, 0
  br i1 %cond4344.i, label %print_tuple_close2177.i, label %print_list_value2160.peel.i

print_list_value2160.peel.i:                      ; preds = %list_table_grow_after2045.i
  %list_value_base_slot_base2163.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2164.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2163.peel.i, i64 %36
  %list_value_base2165.peel.i = load ptr, ptr %list_value_base_slot2164.peel.i, align 8
  %list_value2171.peel.i = load double, ptr %list_value_base2165.peel.i, align 8
  %print_inline_number_call2173.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value2171.peel.i)
  %cond4345.i = icmp eq i32 %list_len2150.i, 1
  br i1 %cond4345.i, label %print_tuple_single_comma2176.i, label %print_list_body2153.i

print_list_body2153.i:                            ; preds = %print_list_value2160.peel.i, %print_list_body2153.i
  %storemerge42364290.i = phi i32 [ %print_list_next2175.i, %print_list_body2153.i ], [ 1, %print_list_value2160.peel.i ]
  %print_list_comma_call2161.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base2163.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2164.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2163.i, i64 %36
  %list_value_base2165.i = load ptr, ptr %list_value_base_slot2164.i, align 8
  %37 = sext i32 %storemerge42364290.i to i64
  %list_value_ptr2166.i = getelementptr inbounds double, ptr %list_value_base2165.i, i64 %37
  %list_value2171.i = load double, ptr %list_value_ptr2166.i, align 8
  %print_inline_number_call2173.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value2171.i)
  %print_list_next2175.i = add nuw i32 %storemerge42364290.i, 1
  %print_list_keep_going2156.i = icmp ult i32 %print_list_next2175.i, %list_len2150.i
  br i1 %print_list_keep_going2156.i, label %print_list_body2153.i, label %print_tuple_close2177.i, !llvm.loop !16

print_tuple_single_comma2176.i:                   ; preds = %print_list_value2160.peel.i
  %putchar4237.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2177.i

print_tuple_close2177.i:                          ; preds = %print_list_body2153.i, %print_tuple_single_comma2176.i, %list_table_grow_after2045.i
  %puts4238.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  %list_length_ptr_base2248.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2249.i = getelementptr inbounds i32, ptr %list_length_ptr_base2248.i, i64 %36
  %list_len2250.i = load i32, ptr %list_length_ptr2249.i, align 4
  %len_f642251.i = uitofp i32 %list_len2250.i to double
  %print_number_call2394.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %len_f642251.i)
  %list_id2415.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id2416.i = add i32 %list_id2415.i, 1
  store i32 %next_list_id2416.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity2417.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth2418.not.i = icmp ult i32 %list_id2415.i, %list_table_capacity2417.i
  br i1 %list_table_needs_growth2418.not.i, label %list_table_grow_after2420.i, label %list_table_grow2419.i

list_table_grow2419.i:                            ; preds = %print_tuple_close2177.i
  %list_table_is_empty2421.i = icmp eq i32 %list_table_capacity2417.i, 0
  %list_table_doubled2422.i = shl i32 %list_table_capacity2417.i, 1
  %list_table_new_capacity2423.i = select i1 %list_table_is_empty2421.i, i32 256, i32 %list_table_doubled2422.i
  %list_table_ptr_bytes2424.i = shl i32 %list_table_new_capacity2423.i, 3
  %list_table_i32_bytes2425.i = shl i32 %list_table_new_capacity2423.i, 2
  %list_table_old2426.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2427.i = tail call ptr @realloc(ptr %list_table_old2426.i, i32 %list_table_ptr_bytes2424.i)
  store ptr %list_table_new2427.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2428.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2429.i = tail call ptr @realloc(ptr %list_table_old2428.i, i32 %list_table_ptr_bytes2424.i)
  store ptr %list_table_new2429.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2430.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2431.i = tail call ptr @realloc(ptr %list_table_old2430.i, i32 %list_table_i32_bytes2425.i)
  store ptr %list_table_new2431.i, ptr @pyib_list_lengths, align 8
  %list_table_old2432.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2433.i = tail call ptr @realloc(ptr %list_table_old2432.i, i32 %list_table_i32_bytes2425.i)
  store ptr %list_table_new2433.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2423.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2420.i

list_table_grow_after2420.i:                      ; preds = %list_table_grow2419.i, %print_tuple_close2177.i
  %list_length_ptr_base2434.i = load ptr, ptr @pyib_list_lengths, align 8
  %38 = sext i32 %list_id2415.i to i64
  %list_length_ptr2435.i = getelementptr inbounds i32, ptr %list_length_ptr_base2434.i, i64 %38
  store i32 0, ptr %list_length_ptr2435.i, align 4
  %list_capacity_ptr_base2436.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2437.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2436.i, i64 %38
  store i32 8, ptr %list_capacity_ptr2437.i, align 4
  %list_values_alloc2438.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2439.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2440.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2441.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2440.i, i64 %38
  %list_tag_base_slot_base2442.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2443.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2442.i, i64 %38
  store ptr %list_values_alloc2438.i, ptr %list_value_base_slot2441.i, align 8
  store ptr %list_tags_alloc2439.i, ptr %list_tag_base_slot2443.i, align 8
  %list_length_ptr_base2446.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2447.i = getelementptr inbounds i32, ptr %list_length_ptr_base2446.i, i64 %38
  %list_len2448.i = load i32, ptr %list_length_ptr2447.i, align 4
  %list_capacity_ptr_base2450.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2451.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2450.i, i64 %38
  %list_capacity2452.i = load i32, ptr %list_capacity_ptr2451.i, align 4
  %list_needs_growth2453.not.i = icmp ult i32 %list_len2448.i, %list_capacity2452.i
  br i1 %list_needs_growth2453.not.i, label %list_grow_after2455.i, label %list_grow2454.i

list_grow2454.i:                                  ; preds = %list_table_grow_after2420.i
  %list_capacity_doubled2456.i = shl i32 %list_capacity2452.i, 1
  %list_required_capacity2457.i = add i32 %list_len2448.i, 1
  %list_new_capacity2459.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2456.i, i32 %list_required_capacity2457.i)
  %list_value_bytes2460.i = shl i32 %list_new_capacity2459.i, 3
  %list_tag_bytes2461.i = shl i32 %list_new_capacity2459.i, 2
  %old_list_values2466.i = load ptr, ptr %list_value_base_slot2441.i, align 8
  %new_list_values2468.i = tail call ptr @realloc(ptr %old_list_values2466.i, i32 %list_value_bytes2460.i)
  %new_list_tags2469.i = tail call ptr @realloc(ptr %list_tags_alloc2439.i, i32 %list_tag_bytes2461.i)
  store ptr %new_list_values2468.i, ptr %list_value_base_slot2441.i, align 8
  store ptr %new_list_tags2469.i, ptr %list_tag_base_slot2443.i, align 8
  store i32 %list_new_capacity2459.i, ptr %list_capacity_ptr2451.i, align 4
  br label %list_grow_after2455.i

list_grow_after2455.i:                            ; preds = %list_grow2454.i, %list_table_grow_after2420.i
  %list_value_base_slot_base2471.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2472.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2471.i, i64 %38
  %list_value_base2473.i = load ptr, ptr %list_value_base_slot2472.i, align 8
  %39 = sext i32 %list_len2448.i to i64
  %list_value_ptr2474.i = getelementptr inbounds double, ptr %list_value_base2473.i, i64 %39
  %list_tag_base_slot_base2475.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2476.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2475.i, i64 %38
  %list_tag_base2477.i = load ptr, ptr %list_tag_base_slot2476.i, align 8
  %list_tag_ptr2478.i = getelementptr inbounds i32, ptr %list_tag_base2477.i, i64 %39
  store double 4.000000e+00, ptr %list_value_ptr2474.i, align 8
  store i32 0, ptr %list_tag_ptr2478.i, align 4
  %list_len_inc2479.i = add i32 %list_len2448.i, 1
  store i32 %list_len_inc2479.i, ptr %list_length_ptr2447.i, align 4
  %list_length_ptr_base2481.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2482.i = getelementptr inbounds i32, ptr %list_length_ptr_base2481.i, i64 %38
  %list_len2483.i = load i32, ptr %list_length_ptr2482.i, align 4
  %list_capacity_ptr_base2485.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2486.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2485.i, i64 %38
  %list_capacity2487.i = load i32, ptr %list_capacity_ptr2486.i, align 4
  %list_needs_growth2488.not.i = icmp ult i32 %list_len2483.i, %list_capacity2487.i
  br i1 %list_needs_growth2488.not.i, label %list_grow_after2490.i, label %list_grow2489.i

list_grow2489.i:                                  ; preds = %list_grow_after2455.i
  %list_capacity_doubled2491.i = shl i32 %list_capacity2487.i, 1
  %list_required_capacity2492.i = add i32 %list_len2483.i, 1
  %list_new_capacity2494.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2491.i, i32 %list_required_capacity2492.i)
  %list_value_bytes2495.i = shl i32 %list_new_capacity2494.i, 3
  %list_tag_bytes2496.i = shl i32 %list_new_capacity2494.i, 2
  %old_list_values2501.i = load ptr, ptr %list_value_base_slot2472.i, align 8
  %old_list_tags2502.i = load ptr, ptr %list_tag_base_slot2476.i, align 8
  %new_list_values2503.i = tail call ptr @realloc(ptr %old_list_values2501.i, i32 %list_value_bytes2495.i)
  %new_list_tags2504.i = tail call ptr @realloc(ptr %old_list_tags2502.i, i32 %list_tag_bytes2496.i)
  store ptr %new_list_values2503.i, ptr %list_value_base_slot2472.i, align 8
  store ptr %new_list_tags2504.i, ptr %list_tag_base_slot2476.i, align 8
  store i32 %list_new_capacity2494.i, ptr %list_capacity_ptr2486.i, align 4
  br label %list_grow_after2490.i

list_grow_after2490.i:                            ; preds = %list_grow2489.i, %list_grow_after2455.i
  %list_value_base_slot_base2506.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2507.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2506.i, i64 %38
  %list_value_base2508.i = load ptr, ptr %list_value_base_slot2507.i, align 8
  %40 = sext i32 %list_len2483.i to i64
  %list_value_ptr2509.i = getelementptr inbounds double, ptr %list_value_base2508.i, i64 %40
  %list_tag_base_slot_base2510.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2511.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2510.i, i64 %38
  %list_tag_base2512.i = load ptr, ptr %list_tag_base_slot2511.i, align 8
  %list_tag_ptr2513.i = getelementptr inbounds i32, ptr %list_tag_base2512.i, i64 %40
  store double 5.000000e+00, ptr %list_value_ptr2509.i, align 8
  store i32 0, ptr %list_tag_ptr2513.i, align 4
  %list_len_inc2514.i = add i32 %list_len2483.i, 1
  store i32 %list_len_inc2514.i, ptr %list_length_ptr2482.i, align 4
  %list_length_ptr_base2516.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2517.i = getelementptr inbounds i32, ptr %list_length_ptr_base2516.i, i64 %38
  %list_len2518.i = load i32, ptr %list_length_ptr2517.i, align 4
  %list_capacity_ptr_base2520.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2521.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2520.i, i64 %38
  %list_capacity2522.i = load i32, ptr %list_capacity_ptr2521.i, align 4
  %list_needs_growth2523.not.i = icmp ult i32 %list_len2518.i, %list_capacity2522.i
  br i1 %list_needs_growth2523.not.i, label %list_grow_after2525.i, label %list_grow2524.i

list_grow2524.i:                                  ; preds = %list_grow_after2490.i
  %list_capacity_doubled2526.i = shl i32 %list_capacity2522.i, 1
  %list_required_capacity2527.i = add i32 %list_len2518.i, 1
  %list_new_capacity2529.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2526.i, i32 %list_required_capacity2527.i)
  %list_value_bytes2530.i = shl i32 %list_new_capacity2529.i, 3
  %list_tag_bytes2531.i = shl i32 %list_new_capacity2529.i, 2
  %old_list_values2536.i = load ptr, ptr %list_value_base_slot2507.i, align 8
  %old_list_tags2537.i = load ptr, ptr %list_tag_base_slot2511.i, align 8
  %new_list_values2538.i = tail call ptr @realloc(ptr %old_list_values2536.i, i32 %list_value_bytes2530.i)
  %new_list_tags2539.i = tail call ptr @realloc(ptr %old_list_tags2537.i, i32 %list_tag_bytes2531.i)
  store ptr %new_list_values2538.i, ptr %list_value_base_slot2507.i, align 8
  store ptr %new_list_tags2539.i, ptr %list_tag_base_slot2511.i, align 8
  store i32 %list_new_capacity2529.i, ptr %list_capacity_ptr2521.i, align 4
  br label %list_grow_after2525.i

list_grow_after2525.i:                            ; preds = %list_grow2524.i, %list_grow_after2490.i
  %list_value_base_slot_base2541.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2542.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2541.i, i64 %38
  %list_value_base2543.i = load ptr, ptr %list_value_base_slot2542.i, align 8
  %41 = sext i32 %list_len2518.i to i64
  %list_value_ptr2544.i = getelementptr inbounds double, ptr %list_value_base2543.i, i64 %41
  %list_tag_base_slot_base2545.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2546.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2545.i, i64 %38
  %list_tag_base2547.i = load ptr, ptr %list_tag_base_slot2546.i, align 8
  %list_tag_ptr2548.i = getelementptr inbounds i32, ptr %list_tag_base2547.i, i64 %41
  store double 6.000000e+00, ptr %list_value_ptr2544.i, align 8
  store i32 0, ptr %list_tag_ptr2548.i, align 4
  %list_len_inc2549.i = add i32 %list_len2518.i, 1
  store i32 %list_len_inc2549.i, ptr %list_length_ptr2517.i, align 4
  %list_length_ptr_base2561.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2562.i = getelementptr inbounds i32, ptr %list_length_ptr_base2561.i, i64 %38
  %list_len2563.i = load i32, ptr %list_length_ptr2562.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len2563.i to double
  %iter_has_next4292.not.i = icmp eq i32 %list_len2563.i, 0
  br i1 %iter_has_next4292.not.i, label %b320.i, label %for302_yield.lr.ph.i

for302_yield.lr.ph.i:                             ; preds = %list_grow_after2525.i
  %list_value_base2581.i = load ptr, ptr %list_value_base_slot2542.i, align 8
  br label %for302_yield.i

for302_yield.i:                                   ; preds = %for302_yield.i, %for302_yield.lr.ph.i
  %total_ptr.04294.i = phi double [ 0.000000e+00, %for302_yield.lr.ph.i ], [ %fadd2623.i, %for302_yield.i ]
  %iter_next42914293.i = phi double [ 0.000000e+00, %for302_yield.lr.ph.i ], [ %iter_next.i, %for302_yield.i ]
  %iter_next.i = fadd double %iter_next42914293.i, 1.000000e+00
  %list_iter_index.i = fptoui double %iter_next42914293.i to i32
  %42 = sext i32 %list_iter_index.i to i64
  %list_value_ptr2582.i = getelementptr inbounds double, ptr %list_value_base2581.i, i64 %42
  %list_value2587.i = load double, ptr %list_value_ptr2582.i, align 8
  %fadd2623.i = fadd double %total_ptr.04294.i, %list_value2587.i
  %iter_has_next.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next.i, label %for302_yield.i, label %b320.i

list_table_grow2805.i:                            ; preds = %b320.i
  %list_table_is_empty2807.i = icmp eq i32 %list_table_capacity2803.i, 0
  %list_table_doubled2808.i = shl i32 %list_table_capacity2803.i, 1
  %list_table_new_capacity2809.i = select i1 %list_table_is_empty2807.i, i32 256, i32 %list_table_doubled2808.i
  %list_table_ptr_bytes2810.i = shl i32 %list_table_new_capacity2809.i, 3
  %list_table_i32_bytes2811.i = shl i32 %list_table_new_capacity2809.i, 2
  %list_table_old2812.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new2813.i = tail call ptr @realloc(ptr %list_table_old2812.i, i32 %list_table_ptr_bytes2810.i)
  store ptr %list_table_new2813.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old2814.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new2815.i = tail call ptr @realloc(ptr %list_table_old2814.i, i32 %list_table_ptr_bytes2810.i)
  store ptr %list_table_new2815.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old2816.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new2817.i = tail call ptr @realloc(ptr %list_table_old2816.i, i32 %list_table_i32_bytes2811.i)
  store ptr %list_table_new2817.i, ptr @pyib_list_lengths, align 8
  %list_table_old2818.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new2819.i = tail call ptr @realloc(ptr %list_table_old2818.i, i32 %list_table_i32_bytes2811.i)
  store ptr %list_table_new2819.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity2809.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after2806.i

list_table_grow_after2806.i:                      ; preds = %list_table_grow2805.i, %b320.i
  %list_length_ptr_base2820.i = load ptr, ptr @pyib_list_lengths, align 8
  %43 = sext i32 %list_id2801.i to i64
  %list_length_ptr2821.i = getelementptr inbounds i32, ptr %list_length_ptr_base2820.i, i64 %43
  store i32 0, ptr %list_length_ptr2821.i, align 4
  %list_capacity_ptr_base2822.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2823.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2822.i, i64 %43
  store i32 8, ptr %list_capacity_ptr2823.i, align 4
  %list_values_alloc2824.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc2825.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base2826.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2827.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2826.i, i64 %43
  %list_tag_base_slot_base2828.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2829.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2828.i, i64 %43
  store ptr %list_values_alloc2824.i, ptr %list_value_base_slot2827.i, align 8
  store ptr %list_tags_alloc2825.i, ptr %list_tag_base_slot2829.i, align 8
  %list_length_ptr_base2831.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2832.i = getelementptr inbounds i32, ptr %list_length_ptr_base2831.i, i64 %0
  %list_len2833.i = load i32, ptr %list_length_ptr2832.i, align 4
  %list_copy_keep_going4296.not.i = icmp eq i32 %list_len2833.i, 0
  br i1 %list_copy_keep_going4296.not.i, label %list_copy_after.i, label %list_copy_body.i

list_copy_body.i:                                 ; preds = %list_table_grow_after2806.i, %list_grow_after2856.i
  %storemerge42394297.i = phi i32 [ %list_copy_next.i, %list_grow_after2856.i ], [ 0, %list_table_grow_after2806.i ]
  %list_value_base_slot_base2836.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2837.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2836.i, i64 %0
  %list_value_base2838.i = load ptr, ptr %list_value_base_slot2837.i, align 8
  %44 = sext i32 %storemerge42394297.i to i64
  %list_value_ptr2839.i = getelementptr inbounds double, ptr %list_value_base2838.i, i64 %44
  %list_tag_base_slot_base2840.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2841.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2840.i, i64 %0
  %list_tag_base2842.i = load ptr, ptr %list_tag_base_slot2841.i, align 8
  %list_tag_ptr2843.i = getelementptr inbounds i32, ptr %list_tag_base2842.i, i64 %44
  %list_value2844.i = load double, ptr %list_value_ptr2839.i, align 8
  %list_tag2845.i = load i32, ptr %list_tag_ptr2843.i, align 4
  %list_length_ptr_base2847.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2848.i = getelementptr inbounds i32, ptr %list_length_ptr_base2847.i, i64 %43
  %list_len2849.i = load i32, ptr %list_length_ptr2848.i, align 4
  %list_capacity_ptr_base2851.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr2852.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base2851.i, i64 %43
  %list_capacity2853.i = load i32, ptr %list_capacity_ptr2852.i, align 4
  %list_needs_growth2854.not.i = icmp ult i32 %list_len2849.i, %list_capacity2853.i
  br i1 %list_needs_growth2854.not.i, label %list_grow_after2856.i, label %list_grow2855.i

list_copy_after.i:                                ; preds = %list_grow_after2856.i, %list_table_grow_after2806.i
  %putchar4240.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base2928.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr2929.i = getelementptr inbounds i32, ptr %list_length_ptr_base2928.i, i64 %43
  %list_len2930.i = load i32, ptr %list_length_ptr2929.i, align 4
  %print_list_keep_going29364298.not.i = icmp eq i32 %list_len2930.i, 0
  br i1 %print_list_keep_going29364298.not.i, label %print_list_after2934.i, label %print_list_value2940.peel.i

print_list_value2940.peel.i:                      ; preds = %list_copy_after.i
  %list_value_base_slot_base2943.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2944.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2943.peel.i, i64 %43
  %list_value_base2945.peel.i = load ptr, ptr %list_value_base_slot2944.peel.i, align 8
  %list_value2951.peel.i = load double, ptr %list_value_base2945.peel.i, align 8
  %print_inline_number_call2953.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value2951.peel.i)
  %print_list_keep_going2936.peel.not.i = icmp eq i32 %list_len2930.i, 1
  br i1 %print_list_keep_going2936.peel.not.i, label %print_list_after2934.i, label %print_list_body2933.i

list_grow2855.i:                                  ; preds = %list_copy_body.i
  %list_capacity_doubled2857.i = shl i32 %list_capacity2853.i, 1
  %list_required_capacity2858.i = add i32 %list_len2849.i, 1
  %list_new_capacity2860.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled2857.i, i32 %list_required_capacity2858.i)
  %list_value_bytes2861.i = shl i32 %list_new_capacity2860.i, 3
  %list_tag_bytes2862.i = shl i32 %list_new_capacity2860.i, 2
  %list_value_base_slot2864.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2836.i, i64 %43
  %list_tag_base_slot2866.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2840.i, i64 %43
  %old_list_values2867.i = load ptr, ptr %list_value_base_slot2864.i, align 8
  %old_list_tags2868.i = load ptr, ptr %list_tag_base_slot2866.i, align 8
  %new_list_values2869.i = tail call ptr @realloc(ptr %old_list_values2867.i, i32 %list_value_bytes2861.i)
  %new_list_tags2870.i = tail call ptr @realloc(ptr %old_list_tags2868.i, i32 %list_tag_bytes2862.i)
  store ptr %new_list_values2869.i, ptr %list_value_base_slot2864.i, align 8
  store ptr %new_list_tags2870.i, ptr %list_tag_base_slot2866.i, align 8
  store i32 %list_new_capacity2860.i, ptr %list_capacity_ptr2852.i, align 4
  br label %list_grow_after2856.i

list_grow_after2856.i:                            ; preds = %list_grow2855.i, %list_copy_body.i
  %list_value_base_slot_base2872.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2873.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2872.i, i64 %43
  %list_value_base2874.i = load ptr, ptr %list_value_base_slot2873.i, align 8
  %45 = sext i32 %list_len2849.i to i64
  %list_value_ptr2875.i = getelementptr inbounds double, ptr %list_value_base2874.i, i64 %45
  %list_tag_base_slot_base2876.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot2877.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base2876.i, i64 %43
  %list_tag_base2878.i = load ptr, ptr %list_tag_base_slot2877.i, align 8
  %list_tag_ptr2879.i = getelementptr inbounds i32, ptr %list_tag_base2878.i, i64 %45
  store double %list_value2844.i, ptr %list_value_ptr2875.i, align 8
  store i32 %list_tag2845.i, ptr %list_tag_ptr2879.i, align 4
  %list_len_inc2880.i = add i32 %list_len2849.i, 1
  store i32 %list_len_inc2880.i, ptr %list_length_ptr2848.i, align 4
  %list_copy_next.i = add nuw i32 %storemerge42394297.i, 1
  %list_copy_keep_going.i = icmp ult i32 %list_copy_next.i, %list_len2833.i
  br i1 %list_copy_keep_going.i, label %list_copy_body.i, label %list_copy_after.i

print_list_body2933.i:                            ; preds = %print_list_value2940.peel.i, %print_list_body2933.i
  %storemerge42414299.i = phi i32 [ %print_list_next2955.i, %print_list_body2933.i ], [ 1, %print_list_value2940.peel.i ]
  %print_list_comma_call2941.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base2943.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot2944.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base2943.i, i64 %43
  %list_value_base2945.i = load ptr, ptr %list_value_base_slot2944.i, align 8
  %46 = sext i32 %storemerge42414299.i to i64
  %list_value_ptr2946.i = getelementptr inbounds double, ptr %list_value_base2945.i, i64 %46
  %list_value2951.i = load double, ptr %list_value_ptr2946.i, align 8
  %print_inline_number_call2953.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value2951.i)
  %print_list_next2955.i = add nuw i32 %storemerge42414299.i, 1
  %print_list_keep_going2936.i = icmp ult i32 %print_list_next2955.i, %list_len2930.i
  br i1 %print_list_keep_going2936.i, label %print_list_body2933.i, label %print_list_after2934.i, !llvm.loop !17

print_list_after2934.i:                           ; preds = %print_list_body2933.i, %print_list_value2940.peel.i, %list_copy_after.i
  %puts4242.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.322)
  %list_id3046.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3047.i = add i32 %list_id3046.i, 1
  store i32 %next_list_id3047.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity3048.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3049.not.i = icmp ult i32 %list_id3046.i, %list_table_capacity3048.i
  br i1 %list_table_needs_growth3049.not.i, label %list_table_grow_after3051.i, label %list_table_grow3050.i

list_table_grow3050.i:                            ; preds = %print_list_after2934.i
  %list_table_is_empty3052.i = icmp eq i32 %list_table_capacity3048.i, 0
  %list_table_doubled3053.i = shl i32 %list_table_capacity3048.i, 1
  %list_table_new_capacity3054.i = select i1 %list_table_is_empty3052.i, i32 256, i32 %list_table_doubled3053.i
  %list_table_ptr_bytes3055.i = shl i32 %list_table_new_capacity3054.i, 3
  %list_table_i32_bytes3056.i = shl i32 %list_table_new_capacity3054.i, 2
  %list_table_old3057.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3058.i = tail call ptr @realloc(ptr %list_table_old3057.i, i32 %list_table_ptr_bytes3055.i)
  store ptr %list_table_new3058.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3059.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3060.i = tail call ptr @realloc(ptr %list_table_old3059.i, i32 %list_table_ptr_bytes3055.i)
  store ptr %list_table_new3060.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3061.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3062.i = tail call ptr @realloc(ptr %list_table_old3061.i, i32 %list_table_i32_bytes3056.i)
  store ptr %list_table_new3062.i, ptr @pyib_list_lengths, align 8
  %list_table_old3063.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3064.i = tail call ptr @realloc(ptr %list_table_old3063.i, i32 %list_table_i32_bytes3056.i)
  store ptr %list_table_new3064.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3054.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3051.i

list_table_grow_after3051.i:                      ; preds = %list_table_grow3050.i, %print_list_after2934.i
  %list_length_ptr_base3065.i = load ptr, ptr @pyib_list_lengths, align 8
  %47 = sext i32 %list_id3046.i to i64
  %list_length_ptr3066.i = getelementptr inbounds i32, ptr %list_length_ptr_base3065.i, i64 %47
  store i32 0, ptr %list_length_ptr3066.i, align 4
  %list_capacity_ptr_base3067.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3068.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3067.i, i64 %47
  store i32 8, ptr %list_capacity_ptr3068.i, align 4
  %list_values_alloc3069.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc3070.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3071.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3072.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3071.i, i64 %47
  %list_tag_base_slot_base3073.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3074.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3073.i, i64 %47
  store ptr %list_values_alloc3069.i, ptr %list_value_base_slot3072.i, align 8
  store ptr %list_tags_alloc3070.i, ptr %list_tag_base_slot3074.i, align 8
  %list_id3080.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3081.i = add i32 %list_id3080.i, 1
  store i32 %next_list_id3081.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity3082.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3083.not.i = icmp ult i32 %list_id3080.i, %list_table_capacity3082.i
  br i1 %list_table_needs_growth3083.not.i, label %list_table_grow_after3085.i, label %list_table_grow3084.i

list_table_grow3084.i:                            ; preds = %list_table_grow_after3051.i
  %list_table_is_empty3086.i = icmp eq i32 %list_table_capacity3082.i, 0
  %list_table_doubled3087.i = shl i32 %list_table_capacity3082.i, 1
  %list_table_new_capacity3088.i = select i1 %list_table_is_empty3086.i, i32 256, i32 %list_table_doubled3087.i
  %list_table_ptr_bytes3089.i = shl i32 %list_table_new_capacity3088.i, 3
  %list_table_i32_bytes3090.i = shl i32 %list_table_new_capacity3088.i, 2
  %list_table_new3092.i = tail call ptr @realloc(ptr %list_value_base_slot_base3071.i, i32 %list_table_ptr_bytes3089.i)
  store ptr %list_table_new3092.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3093.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3094.i = tail call ptr @realloc(ptr %list_table_old3093.i, i32 %list_table_ptr_bytes3089.i)
  store ptr %list_table_new3094.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3095.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3096.i = tail call ptr @realloc(ptr %list_table_old3095.i, i32 %list_table_i32_bytes3090.i)
  store ptr %list_table_new3096.i, ptr @pyib_list_lengths, align 8
  %list_table_old3097.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3098.i = tail call ptr @realloc(ptr %list_table_old3097.i, i32 %list_table_i32_bytes3090.i)
  store ptr %list_table_new3098.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3088.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3085.i

list_table_grow_after3085.i:                      ; preds = %list_table_grow3084.i, %list_table_grow_after3051.i
  %list_length_ptr_base3099.i = load ptr, ptr @pyib_list_lengths, align 8
  %48 = sext i32 %list_id3080.i to i64
  %list_length_ptr3100.i = getelementptr inbounds i32, ptr %list_length_ptr_base3099.i, i64 %48
  store i32 0, ptr %list_length_ptr3100.i, align 4
  %list_capacity_ptr_base3101.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3102.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3101.i, i64 %48
  store i32 8, ptr %list_capacity_ptr3102.i, align 4
  %list_values_alloc3103.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc3104.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3105.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3106.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3105.i, i64 %48
  %list_tag_base_slot_base3107.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3108.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3107.i, i64 %48
  store ptr %list_values_alloc3103.i, ptr %list_value_base_slot3106.i, align 8
  store ptr %list_tags_alloc3104.i, ptr %list_tag_base_slot3108.i, align 8
  %list_length_ptr_base3111.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3112.i = getelementptr inbounds i32, ptr %list_length_ptr_base3111.i, i64 %48
  %list_len3113.i = load i32, ptr %list_length_ptr3112.i, align 4
  %list_capacity_ptr_base3115.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3116.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3115.i, i64 %48
  %list_capacity3117.i = load i32, ptr %list_capacity_ptr3116.i, align 4
  %list_needs_growth3118.not.i = icmp ult i32 %list_len3113.i, %list_capacity3117.i
  br i1 %list_needs_growth3118.not.i, label %list_grow_after3120.i, label %list_grow3119.i

list_grow3119.i:                                  ; preds = %list_table_grow_after3085.i
  %list_capacity_doubled3121.i = shl i32 %list_capacity3117.i, 1
  %list_required_capacity3122.i = add i32 %list_len3113.i, 1
  %list_new_capacity3124.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3121.i, i32 %list_required_capacity3122.i)
  %list_value_bytes3125.i = shl i32 %list_new_capacity3124.i, 3
  %list_tag_bytes3126.i = shl i32 %list_new_capacity3124.i, 2
  %old_list_values3131.i = load ptr, ptr %list_value_base_slot3106.i, align 8
  %new_list_values3133.i = tail call ptr @realloc(ptr %old_list_values3131.i, i32 %list_value_bytes3125.i)
  %new_list_tags3134.i = tail call ptr @realloc(ptr %list_tags_alloc3104.i, i32 %list_tag_bytes3126.i)
  store ptr %new_list_values3133.i, ptr %list_value_base_slot3106.i, align 8
  store ptr %new_list_tags3134.i, ptr %list_tag_base_slot3108.i, align 8
  store i32 %list_new_capacity3124.i, ptr %list_capacity_ptr3116.i, align 4
  br label %list_grow_after3120.i

list_grow_after3120.i:                            ; preds = %list_grow3119.i, %list_table_grow_after3085.i
  %list_value_base_slot_base3136.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3137.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3136.i, i64 %48
  %list_value_base3138.i = load ptr, ptr %list_value_base_slot3137.i, align 8
  %49 = sext i32 %list_len3113.i to i64
  %list_value_ptr3139.i = getelementptr inbounds double, ptr %list_value_base3138.i, i64 %49
  %list_tag_base_slot_base3140.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3141.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3140.i, i64 %48
  %list_tag_base3142.i = load ptr, ptr %list_tag_base_slot3141.i, align 8
  %list_tag_ptr3143.i = getelementptr inbounds i32, ptr %list_tag_base3142.i, i64 %49
  store double 9.000000e+00, ptr %list_value_ptr3139.i, align 8
  store i32 0, ptr %list_tag_ptr3143.i, align 4
  %list_len_inc3144.i = add i32 %list_len3113.i, 1
  store i32 %list_len_inc3144.i, ptr %list_length_ptr3112.i, align 4
  %list_length_ptr_base3146.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3147.i = getelementptr inbounds i32, ptr %list_length_ptr_base3146.i, i64 %48
  %list_len3148.i = load i32, ptr %list_length_ptr3147.i, align 4
  %list_capacity_ptr_base3150.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3151.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3150.i, i64 %48
  %list_capacity3152.i = load i32, ptr %list_capacity_ptr3151.i, align 4
  %list_needs_growth3153.not.i = icmp ult i32 %list_len3148.i, %list_capacity3152.i
  br i1 %list_needs_growth3153.not.i, label %list_grow_after3155.i, label %list_grow3154.i

list_grow3154.i:                                  ; preds = %list_grow_after3120.i
  %list_capacity_doubled3156.i = shl i32 %list_capacity3152.i, 1
  %list_required_capacity3157.i = add i32 %list_len3148.i, 1
  %list_new_capacity3159.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3156.i, i32 %list_required_capacity3157.i)
  %list_value_bytes3160.i = shl i32 %list_new_capacity3159.i, 3
  %list_tag_bytes3161.i = shl i32 %list_new_capacity3159.i, 2
  %old_list_values3166.i = load ptr, ptr %list_value_base_slot3137.i, align 8
  %old_list_tags3167.i = load ptr, ptr %list_tag_base_slot3141.i, align 8
  %new_list_values3168.i = tail call ptr @realloc(ptr %old_list_values3166.i, i32 %list_value_bytes3160.i)
  %new_list_tags3169.i = tail call ptr @realloc(ptr %old_list_tags3167.i, i32 %list_tag_bytes3161.i)
  store ptr %new_list_values3168.i, ptr %list_value_base_slot3137.i, align 8
  store ptr %new_list_tags3169.i, ptr %list_tag_base_slot3141.i, align 8
  store i32 %list_new_capacity3159.i, ptr %list_capacity_ptr3151.i, align 4
  br label %list_grow_after3155.i

list_grow_after3155.i:                            ; preds = %list_grow3154.i, %list_grow_after3120.i
  %list_value_base_slot_base3171.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3172.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3171.i, i64 %48
  %list_value_base3173.i = load ptr, ptr %list_value_base_slot3172.i, align 8
  %50 = sext i32 %list_len3148.i to i64
  %list_value_ptr3174.i = getelementptr inbounds double, ptr %list_value_base3173.i, i64 %50
  %list_tag_base_slot_base3175.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3176.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3175.i, i64 %48
  %list_tag_base3177.i = load ptr, ptr %list_tag_base_slot3176.i, align 8
  %list_tag_ptr3178.i = getelementptr inbounds i32, ptr %list_tag_base3177.i, i64 %50
  store double 8.000000e+00, ptr %list_value_ptr3174.i, align 8
  store i32 0, ptr %list_tag_ptr3178.i, align 4
  %list_len_inc3179.i = add i32 %list_len3148.i, 1
  store i32 %list_len_inc3179.i, ptr %list_length_ptr3147.i, align 4
  %list_length_ptr_base3181.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3182.i = getelementptr inbounds i32, ptr %list_length_ptr_base3181.i, i64 %48
  %list_len3183.i = load i32, ptr %list_length_ptr3182.i, align 4
  %list_capacity_ptr_base3185.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3186.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3185.i, i64 %48
  %list_capacity3187.i = load i32, ptr %list_capacity_ptr3186.i, align 4
  %list_needs_growth3188.not.i = icmp ult i32 %list_len3183.i, %list_capacity3187.i
  br i1 %list_needs_growth3188.not.i, label %list_grow_after3190.i, label %list_grow3189.i

list_grow3189.i:                                  ; preds = %list_grow_after3155.i
  %list_capacity_doubled3191.i = shl i32 %list_capacity3187.i, 1
  %list_required_capacity3192.i = add i32 %list_len3183.i, 1
  %list_new_capacity3194.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3191.i, i32 %list_required_capacity3192.i)
  %list_value_bytes3195.i = shl i32 %list_new_capacity3194.i, 3
  %list_tag_bytes3196.i = shl i32 %list_new_capacity3194.i, 2
  %old_list_values3201.i = load ptr, ptr %list_value_base_slot3172.i, align 8
  %old_list_tags3202.i = load ptr, ptr %list_tag_base_slot3176.i, align 8
  %new_list_values3203.i = tail call ptr @realloc(ptr %old_list_values3201.i, i32 %list_value_bytes3195.i)
  %new_list_tags3204.i = tail call ptr @realloc(ptr %old_list_tags3202.i, i32 %list_tag_bytes3196.i)
  store ptr %new_list_values3203.i, ptr %list_value_base_slot3172.i, align 8
  store ptr %new_list_tags3204.i, ptr %list_tag_base_slot3176.i, align 8
  store i32 %list_new_capacity3194.i, ptr %list_capacity_ptr3186.i, align 4
  br label %list_grow_after3190.i

list_grow_after3190.i:                            ; preds = %list_grow3189.i, %list_grow_after3155.i
  %list_value_base_slot_base3206.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3207.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3206.i, i64 %48
  %list_value_base3208.i = load ptr, ptr %list_value_base_slot3207.i, align 8
  %51 = sext i32 %list_len3183.i to i64
  %list_value_ptr3209.i = getelementptr inbounds double, ptr %list_value_base3208.i, i64 %51
  %list_tag_base_slot_base3210.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3211.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3210.i, i64 %48
  %list_tag_base3212.i = load ptr, ptr %list_tag_base_slot3211.i, align 8
  %list_tag_ptr3213.i = getelementptr inbounds i32, ptr %list_tag_base3212.i, i64 %51
  store double 7.000000e+00, ptr %list_value_ptr3209.i, align 8
  store i32 0, ptr %list_tag_ptr3213.i, align 4
  %list_len_inc3214.i = add i32 %list_len3183.i, 1
  store i32 %list_len_inc3214.i, ptr %list_length_ptr3182.i, align 4
  %list_length_ptr_base3232.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3233.i = getelementptr inbounds i32, ptr %list_length_ptr_base3232.i, i64 %48
  %list_len3234.i = load i32, ptr %list_length_ptr3233.i, align 4
  %list_extend_keep_going4300.not.i = icmp eq i32 %list_len3234.i, 0
  br i1 %list_extend_keep_going4300.not.i, label %list_extend_after.i, label %list_extend_body.i

list_extend_body.i:                               ; preds = %list_grow_after3190.i, %list_grow_after3257.i
  %storemerge42434301.i = phi i32 [ %list_extend_next.i, %list_grow_after3257.i ], [ 0, %list_grow_after3190.i ]
  %list_value_base_slot_base3237.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3238.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3237.i, i64 %48
  %list_value_base3239.i = load ptr, ptr %list_value_base_slot3238.i, align 8
  %52 = sext i32 %storemerge42434301.i to i64
  %list_value_ptr3240.i = getelementptr inbounds double, ptr %list_value_base3239.i, i64 %52
  %list_tag_base_slot_base3241.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3242.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3241.i, i64 %48
  %list_tag_base3243.i = load ptr, ptr %list_tag_base_slot3242.i, align 8
  %list_tag_ptr3244.i = getelementptr inbounds i32, ptr %list_tag_base3243.i, i64 %52
  %list_value3245.i = load double, ptr %list_value_ptr3240.i, align 8
  %list_tag3246.i = load i32, ptr %list_tag_ptr3244.i, align 4
  %list_length_ptr_base3248.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3249.i = getelementptr inbounds i32, ptr %list_length_ptr_base3248.i, i64 %47
  %list_len3250.i = load i32, ptr %list_length_ptr3249.i, align 4
  %list_capacity_ptr_base3252.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3253.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3252.i, i64 %47
  %list_capacity3254.i = load i32, ptr %list_capacity_ptr3253.i, align 4
  %list_needs_growth3255.not.i = icmp ult i32 %list_len3250.i, %list_capacity3254.i
  br i1 %list_needs_growth3255.not.i, label %list_grow_after3257.i, label %list_grow3256.i

list_extend_after.i:                              ; preds = %list_grow_after3257.i, %list_grow_after3190.i
  %list_id3292.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id3293.i = add i32 %list_id3292.i, 1
  store i32 %next_list_id3293.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity3294.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth3295.not.i = icmp ult i32 %list_id3292.i, %list_table_capacity3294.i
  br i1 %list_table_needs_growth3295.not.i, label %list_table_grow_after3297.i, label %list_table_grow3296.i

list_grow3256.i:                                  ; preds = %list_extend_body.i
  %list_capacity_doubled3258.i = shl i32 %list_capacity3254.i, 1
  %list_required_capacity3259.i = add i32 %list_len3250.i, 1
  %list_new_capacity3261.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3258.i, i32 %list_required_capacity3259.i)
  %list_value_bytes3262.i = shl i32 %list_new_capacity3261.i, 3
  %list_tag_bytes3263.i = shl i32 %list_new_capacity3261.i, 2
  %list_value_base_slot3265.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3237.i, i64 %47
  %list_tag_base_slot3267.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3241.i, i64 %47
  %old_list_values3268.i = load ptr, ptr %list_value_base_slot3265.i, align 8
  %old_list_tags3269.i = load ptr, ptr %list_tag_base_slot3267.i, align 8
  %new_list_values3270.i = tail call ptr @realloc(ptr %old_list_values3268.i, i32 %list_value_bytes3262.i)
  %new_list_tags3271.i = tail call ptr @realloc(ptr %old_list_tags3269.i, i32 %list_tag_bytes3263.i)
  store ptr %new_list_values3270.i, ptr %list_value_base_slot3265.i, align 8
  store ptr %new_list_tags3271.i, ptr %list_tag_base_slot3267.i, align 8
  store i32 %list_new_capacity3261.i, ptr %list_capacity_ptr3253.i, align 4
  br label %list_grow_after3257.i

list_grow_after3257.i:                            ; preds = %list_grow3256.i, %list_extend_body.i
  %list_value_base_slot_base3273.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3274.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3273.i, i64 %47
  %list_value_base3275.i = load ptr, ptr %list_value_base_slot3274.i, align 8
  %53 = sext i32 %list_len3250.i to i64
  %list_value_ptr3276.i = getelementptr inbounds double, ptr %list_value_base3275.i, i64 %53
  %list_tag_base_slot_base3277.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3278.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3277.i, i64 %47
  %list_tag_base3279.i = load ptr, ptr %list_tag_base_slot3278.i, align 8
  %list_tag_ptr3280.i = getelementptr inbounds i32, ptr %list_tag_base3279.i, i64 %53
  store double %list_value3245.i, ptr %list_value_ptr3276.i, align 8
  store i32 %list_tag3246.i, ptr %list_tag_ptr3280.i, align 4
  %list_len_inc3281.i = add i32 %list_len3250.i, 1
  store i32 %list_len_inc3281.i, ptr %list_length_ptr3249.i, align 4
  %list_extend_next.i = add nuw i32 %storemerge42434301.i, 1
  %list_extend_keep_going.i = icmp ult i32 %list_extend_next.i, %list_len3234.i
  br i1 %list_extend_keep_going.i, label %list_extend_body.i, label %list_extend_after.i

list_table_grow3296.i:                            ; preds = %list_extend_after.i
  %list_table_is_empty3298.i = icmp eq i32 %list_table_capacity3294.i, 0
  %list_table_doubled3299.i = shl i32 %list_table_capacity3294.i, 1
  %list_table_new_capacity3300.i = select i1 %list_table_is_empty3298.i, i32 256, i32 %list_table_doubled3299.i
  %list_table_ptr_bytes3301.i = shl i32 %list_table_new_capacity3300.i, 3
  %list_table_i32_bytes3302.i = shl i32 %list_table_new_capacity3300.i, 2
  %list_table_old3303.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new3304.i = tail call ptr @realloc(ptr %list_table_old3303.i, i32 %list_table_ptr_bytes3301.i)
  store ptr %list_table_new3304.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old3305.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new3306.i = tail call ptr @realloc(ptr %list_table_old3305.i, i32 %list_table_ptr_bytes3301.i)
  store ptr %list_table_new3306.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old3307.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new3308.i = tail call ptr @realloc(ptr %list_table_old3307.i, i32 %list_table_i32_bytes3302.i)
  store ptr %list_table_new3308.i, ptr @pyib_list_lengths, align 8
  %list_table_old3309.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new3310.i = tail call ptr @realloc(ptr %list_table_old3309.i, i32 %list_table_i32_bytes3302.i)
  store ptr %list_table_new3310.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity3300.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after3297.i

list_table_grow_after3297.i:                      ; preds = %list_table_grow3296.i, %list_extend_after.i
  %list_length_ptr_base3311.i = load ptr, ptr @pyib_list_lengths, align 8
  %54 = sext i32 %list_id3292.i to i64
  %list_length_ptr3312.i = getelementptr inbounds i32, ptr %list_length_ptr_base3311.i, i64 %54
  store i32 0, ptr %list_length_ptr3312.i, align 4
  %list_capacity_ptr_base3313.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3314.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3313.i, i64 %54
  store i32 8, ptr %list_capacity_ptr3314.i, align 4
  %list_values_alloc3315.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc3316.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base3317.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3318.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3317.i, i64 %54
  %list_tag_base_slot_base3319.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3320.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3319.i, i64 %54
  store ptr %list_values_alloc3315.i, ptr %list_value_base_slot3318.i, align 8
  store ptr %list_tags_alloc3316.i, ptr %list_tag_base_slot3320.i, align 8
  %list_length_ptr_base3323.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3324.i = getelementptr inbounds i32, ptr %list_length_ptr_base3323.i, i64 %47
  %list_len3325.i = load i32, ptr %list_length_ptr3324.i, align 4
  %list_copy_keep_going33314302.not.i = icmp eq i32 %list_len3325.i, 0
  br i1 %list_copy_keep_going33314302.not.i, label %list_copy_after3329.i, label %list_copy_body3328.i

list_copy_body3328.i:                             ; preds = %list_table_grow_after3297.i, %list_grow_after3354.i
  %storemerge42444303.i = phi i32 [ %list_copy_next3380.i, %list_grow_after3354.i ], [ 0, %list_table_grow_after3297.i ]
  %list_value_base_slot_base3334.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3335.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3334.i, i64 %47
  %list_value_base3336.i = load ptr, ptr %list_value_base_slot3335.i, align 8
  %55 = sext i32 %storemerge42444303.i to i64
  %list_value_ptr3337.i = getelementptr inbounds double, ptr %list_value_base3336.i, i64 %55
  %list_tag_base_slot_base3338.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3339.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3338.i, i64 %47
  %list_tag_base3340.i = load ptr, ptr %list_tag_base_slot3339.i, align 8
  %list_tag_ptr3341.i = getelementptr inbounds i32, ptr %list_tag_base3340.i, i64 %55
  %list_value3342.i = load double, ptr %list_value_ptr3337.i, align 8
  %list_tag3343.i = load i32, ptr %list_tag_ptr3341.i, align 4
  %list_length_ptr_base3345.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3346.i = getelementptr inbounds i32, ptr %list_length_ptr_base3345.i, i64 %54
  %list_len3347.i = load i32, ptr %list_length_ptr3346.i, align 4
  %list_capacity_ptr_base3349.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr3350.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base3349.i, i64 %54
  %list_capacity3351.i = load i32, ptr %list_capacity_ptr3350.i, align 4
  %list_needs_growth3352.not.i = icmp ult i32 %list_len3347.i, %list_capacity3351.i
  br i1 %list_needs_growth3352.not.i, label %list_grow_after3354.i, label %list_grow3353.i

list_copy_after3329.i:                            ; preds = %list_grow_after3354.i, %list_table_grow_after3297.i
  %putchar4245.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base3459.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3460.i = getelementptr inbounds i32, ptr %list_length_ptr_base3459.i, i64 %54
  %list_len3461.i = load i32, ptr %list_length_ptr3460.i, align 4
  %cond4346.i = icmp eq i32 %list_len3461.i, 0
  br i1 %cond4346.i, label %print_tuple_close3488.i, label %print_list_value3471.peel.i

print_list_value3471.peel.i:                      ; preds = %list_copy_after3329.i
  %list_value_base_slot_base3474.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3475.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3474.peel.i, i64 %54
  %list_value_base3476.peel.i = load ptr, ptr %list_value_base_slot3475.peel.i, align 8
  %list_value3482.peel.i = load double, ptr %list_value_base3476.peel.i, align 8
  %print_inline_number_call3484.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value3482.peel.i)
  %cond4347.i = icmp eq i32 %list_len3461.i, 1
  br i1 %cond4347.i, label %print_tuple_single_comma3487.i, label %print_list_body3464.i

list_grow3353.i:                                  ; preds = %list_copy_body3328.i
  %list_capacity_doubled3355.i = shl i32 %list_capacity3351.i, 1
  %list_required_capacity3356.i = add i32 %list_len3347.i, 1
  %list_new_capacity3358.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled3355.i, i32 %list_required_capacity3356.i)
  %list_value_bytes3359.i = shl i32 %list_new_capacity3358.i, 3
  %list_tag_bytes3360.i = shl i32 %list_new_capacity3358.i, 2
  %list_value_base_slot3362.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3334.i, i64 %54
  %list_tag_base_slot3364.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3338.i, i64 %54
  %old_list_values3365.i = load ptr, ptr %list_value_base_slot3362.i, align 8
  %old_list_tags3366.i = load ptr, ptr %list_tag_base_slot3364.i, align 8
  %new_list_values3367.i = tail call ptr @realloc(ptr %old_list_values3365.i, i32 %list_value_bytes3359.i)
  %new_list_tags3368.i = tail call ptr @realloc(ptr %old_list_tags3366.i, i32 %list_tag_bytes3360.i)
  store ptr %new_list_values3367.i, ptr %list_value_base_slot3362.i, align 8
  store ptr %new_list_tags3368.i, ptr %list_tag_base_slot3364.i, align 8
  store i32 %list_new_capacity3358.i, ptr %list_capacity_ptr3350.i, align 4
  br label %list_grow_after3354.i

list_grow_after3354.i:                            ; preds = %list_grow3353.i, %list_copy_body3328.i
  %list_value_base_slot_base3370.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3371.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3370.i, i64 %54
  %list_value_base3372.i = load ptr, ptr %list_value_base_slot3371.i, align 8
  %56 = sext i32 %list_len3347.i to i64
  %list_value_ptr3373.i = getelementptr inbounds double, ptr %list_value_base3372.i, i64 %56
  %list_tag_base_slot_base3374.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot3375.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base3374.i, i64 %54
  %list_tag_base3376.i = load ptr, ptr %list_tag_base_slot3375.i, align 8
  %list_tag_ptr3377.i = getelementptr inbounds i32, ptr %list_tag_base3376.i, i64 %56
  store double %list_value3342.i, ptr %list_value_ptr3373.i, align 8
  store i32 %list_tag3343.i, ptr %list_tag_ptr3377.i, align 4
  %list_len_inc3378.i = add i32 %list_len3347.i, 1
  store i32 %list_len_inc3378.i, ptr %list_length_ptr3346.i, align 4
  %list_copy_next3380.i = add nuw i32 %storemerge42444303.i, 1
  %list_copy_keep_going3331.i = icmp ult i32 %list_copy_next3380.i, %list_len3325.i
  br i1 %list_copy_keep_going3331.i, label %list_copy_body3328.i, label %list_copy_after3329.i

print_list_body3464.i:                            ; preds = %print_list_value3471.peel.i, %print_list_body3464.i
  %storemerge42464305.i = phi i32 [ %print_list_next3486.i, %print_list_body3464.i ], [ 1, %print_list_value3471.peel.i ]
  %print_list_comma_call3472.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base3474.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3475.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3474.i, i64 %54
  %list_value_base3476.i = load ptr, ptr %list_value_base_slot3475.i, align 8
  %57 = sext i32 %storemerge42464305.i to i64
  %list_value_ptr3477.i = getelementptr inbounds double, ptr %list_value_base3476.i, i64 %57
  %list_value3482.i = load double, ptr %list_value_ptr3477.i, align 8
  %print_inline_number_call3484.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value3482.i)
  %print_list_next3486.i = add nuw i32 %storemerge42464305.i, 1
  %print_list_keep_going3467.i = icmp ult i32 %print_list_next3486.i, %list_len3461.i
  br i1 %print_list_keep_going3467.i, label %print_list_body3464.i, label %print_tuple_close3488.i, !llvm.loop !18

print_tuple_single_comma3487.i:                   ; preds = %print_list_value3471.peel.i
  %putchar4247.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close3488.i

print_tuple_close3488.i:                          ; preds = %print_list_body3464.i, %print_tuple_single_comma3487.i, %list_copy_after3329.i
  %puts4248.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  %list_id.i.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i.i = add i32 %list_id.i.i, 1
  store i32 %next_list_id.i.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i.i = icmp ult i32 %list_id.i.i, %list_table_capacity.i.i
  br i1 %list_table_needs_growth.not.i.i, label %list_table_grow_after.i.i, label %list_table_grow.i.i

list_table_grow.i.i:                              ; preds = %print_tuple_close3488.i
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

list_table_grow_after.i.i:                        ; preds = %list_table_grow.i.i, %print_tuple_close3488.i
  %list_length_ptr_base.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %58 = sext i32 %list_id.i.i to i64
  %list_length_ptr.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base.i.i, i64 %58
  store i32 0, ptr %list_length_ptr.i.i, align 4
  %list_capacity_ptr_base.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base.i.i, i64 %58
  store i32 8, ptr %list_capacity_ptr.i.i, align 4
  %list_values_alloc.i.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base.i.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base.i.i, i64 %58
  %list_tag_base_slot_base.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base.i.i, i64 %58
  store ptr %list_values_alloc.i.i, ptr %list_value_base_slot.i.i, align 8
  store ptr %list_tags_alloc.i.i, ptr %list_tag_base_slot.i.i, align 8
  %list_length_ptr_base62.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr63.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base62.i.i, i64 %58
  %list_len.i.i = load i32, ptr %list_length_ptr63.i.i, align 4
  %list_capacity_ptr_base64.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr65.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base64.i.i, i64 %58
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
  %list_value_base_slot71.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base70.i.i, i64 %58
  %list_value_base.i.i = load ptr, ptr %list_value_base_slot71.i.i, align 8
  %59 = sext i32 %list_len.i.i to i64
  %list_value_ptr.i.i = getelementptr inbounds double, ptr %list_value_base.i.i, i64 %59
  %list_tag_base_slot_base72.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot73.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base72.i.i, i64 %58
  %list_tag_base.i.i = load ptr, ptr %list_tag_base_slot73.i.i, align 8
  %list_tag_ptr.i.i = getelementptr inbounds i32, ptr %list_tag_base.i.i, i64 %59
  store double 1.100000e+01, ptr %list_value_ptr.i.i, align 8
  store i32 0, ptr %list_tag_ptr.i.i, align 4
  %list_len_inc.i.i = add i32 %list_len.i.i, 1
  store i32 %list_len_inc.i.i, ptr %list_length_ptr63.i.i, align 4
  %list_length_ptr_base75.i.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr76.i.i = getelementptr inbounds i32, ptr %list_length_ptr_base75.i.i, i64 %58
  %list_len77.i.i = load i32, ptr %list_length_ptr76.i.i, align 4
  %list_capacity_ptr_base79.i.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr80.i.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base79.i.i, i64 %58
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
  %list_value_base_slot101.i.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base100.i.i, i64 %58
  %list_value_base102.i.i = load ptr, ptr %list_value_base_slot101.i.i, align 8
  %60 = sext i32 %list_len77.i.i to i64
  %list_value_ptr103.i.i = getelementptr inbounds double, ptr %list_value_base102.i.i, i64 %60
  %list_tag_base_slot_base104.i.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot105.i.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base104.i.i, i64 %58
  %list_tag_base106.i.i = load ptr, ptr %list_tag_base_slot105.i.i, align 8
  %list_tag_ptr107.i.i = getelementptr inbounds i32, ptr %list_tag_base106.i.i, i64 %60
  store double 2.100000e+01, ptr %list_value_ptr103.i.i, align 8
  store i32 0, ptr %list_tag_ptr107.i.i, align 4
  %list_len_inc108.i.i = add i32 %list_len77.i.i, 1
  store i32 %list_len_inc108.i.i, ptr %list_length_ptr76.i.i, align 4
  %putchar4249.i = tail call i32 @putchar(i32 40)
  %list_length_ptr_base3664.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr3665.i = getelementptr inbounds i32, ptr %list_length_ptr_base3664.i, i64 %58
  %list_len3666.i = load i32, ptr %list_length_ptr3665.i, align 4
  %cond4348.i = icmp eq i32 %list_len3666.i, 0
  br i1 %cond4348.i, label %py_main.exit, label %print_list_value3676.peel.i

print_list_value3676.peel.i:                      ; preds = %py_fn_make_pair.exit.i
  %list_value_base_slot_base3679.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3680.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3679.peel.i, i64 %58
  %list_value_base3681.peel.i = load ptr, ptr %list_value_base_slot3680.peel.i, align 8
  %list_value3687.peel.i = load double, ptr %list_value_base3681.peel.i, align 8
  %print_inline_number_call3689.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value3687.peel.i)
  %cond4349.i = icmp eq i32 %list_len3666.i, 1
  br i1 %cond4349.i, label %print_tuple_single_comma3692.i, label %print_list_body3669.i

print_list_body3669.i:                            ; preds = %print_list_value3676.peel.i, %print_list_body3669.i
  %storemerge42504307.i = phi i32 [ %print_list_next3691.i, %print_list_body3669.i ], [ 1, %print_list_value3676.peel.i ]
  %print_list_comma_call3677.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.266)
  %list_value_base_slot_base3679.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3680.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3679.i, i64 %58
  %list_value_base3681.i = load ptr, ptr %list_value_base_slot3680.i, align 8
  %61 = sext i32 %storemerge42504307.i to i64
  %list_value_ptr3682.i = getelementptr inbounds double, ptr %list_value_base3681.i, i64 %61
  %list_value3687.i = load double, ptr %list_value_ptr3682.i, align 8
  %print_inline_number_call3689.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.267, double %list_value3687.i)
  %print_list_next3691.i = add nuw i32 %storemerge42504307.i, 1
  %print_list_keep_going3672.i = icmp ult i32 %print_list_next3691.i, %list_len3666.i
  br i1 %print_list_keep_going3672.i, label %print_list_body3669.i, label %py_main.exit, !llvm.loop !19

print_tuple_single_comma3692.i:                   ; preds = %print_list_value3676.peel.i
  %putchar4251.i = tail call i32 @putchar(i32 44)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_list_body3669.i, %py_fn_make_pair.exit.i, %print_tuple_single_comma3692.i
  %puts4252.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.324)
  %list_value_base_slot_base3764.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot3765.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base3764.i, i64 %58
  %list_value_base3766.i = load ptr, ptr %list_value_base_slot3765.i, align 8
  %list_value_ptr3767.i = getelementptr inbounds double, ptr %list_value_base3766.i, i64 1
  %list_value3772.i = load double, ptr %list_value_ptr3767.i, align 8
  %list_value3787.i = load double, ptr %list_value_base3766.i, align 8
  %fadd3829.i = fadd double %list_value3772.i, %list_value3787.i
  %print_number_call3972.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.294, double %fadd3829.i)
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
