; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@list_comma.68 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.69 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.96 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.108 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.109 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.110 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.111 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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

b64.i:                                            ; preds = %list_grow_after.i
  %list_length_ptr_base119.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr120.i = getelementptr inbounds i32, ptr %list_length_ptr_base119.i, i64 %0
  %list_len121.i = load i32, ptr %list_length_ptr120.i, align 4
  %len_f64.i = uitofp i32 %list_len121.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %len_f64.i)
  %list_value_base_slot_base213.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot214.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base213.i, i64 %0
  %list_value_base215.i = load ptr, ptr %list_value_base_slot214.i, align 8
  %list_tag_base_slot_base217.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot218.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base217.i, i64 %0
  %list_tag_base219.i = load ptr, ptr %list_tag_base_slot218.i, align 8
  %list_value221.i = load double, ptr %list_value_base215.i, align 8
  %list_tag222.i = load i32, ptr %list_tag_base219.i, align 4
  switch i32 %list_tag222.i, label %print_number238.i [
    i32 1, label %print_bool233.i
    i32 5, label %print_list235.i
    i32 7, label %print_tuple236.i
    i32 6, label %print_dict237.i
    i32 4, label %print_after239.i
  ]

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
  br label %for22_yield.i

for22_yield.i:                                    ; preds = %list_grow_after.i, %list_table_grow_after.i
  %iter_next12251227.int.i = phi i32 [ 0, %list_table_grow_after.i ], [ %iter_next.int.i, %list_grow_after.i ]
  %indvar.conv.i = sitofp i32 %iter_next12251227.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter_next12251227.int.i, 1
  %list_length_ptr_base85.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr86.i = getelementptr inbounds i32, ptr %list_length_ptr_base85.i, i64 %0
  %list_len.i = load i32, ptr %list_length_ptr86.i, align 4
  %list_capacity_ptr_base87.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr88.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base87.i, i64 %0
  %list_capacity.i = load i32, ptr %list_capacity_ptr88.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %for22_yield.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %list_value_base_slot_base89.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot90.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base89.i, i64 %0
  %list_tag_base_slot_base91.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot92.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base91.i, i64 %0
  %old_list_values.i = load ptr, ptr %list_value_base_slot90.i, align 8
  %old_list_tags.i = load ptr, ptr %list_tag_base_slot92.i, align 8
  %new_list_values.i = tail call ptr @realloc(ptr %old_list_values.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %old_list_tags.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot90.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot92.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr88.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %for22_yield.i
  %list_value_base_slot_base93.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot94.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base93.i, i64 %0
  %list_value_base.i = load ptr, ptr %list_value_base_slot94.i, align 8
  %1 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %1
  %list_tag_base_slot_base95.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot96.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base95.i, i64 %0
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot96.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %1
  store double %indvar.conv.i, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr86.i, align 4
  %iter_has_next.i = icmp ult i32 %iter_next12251227.int.i, 44
  br i1 %iter_has_next.i, label %for22_yield.i, label %b64.i

print_bool233.i:                                  ; preds = %b64.i
  %bool_true249.i = fcmp ueq double %list_value221.i, 0.000000e+00
  br i1 %bool_true249.i, label %print_false251.i, label %print_true250.i

print_list235.i:                                  ; preds = %b64.i
  %putchar1190.i = tail call i32 @putchar(i32 91)
  %list_len_id257.i = fptoui double %list_value221.i to i32
  %list_length_ptr_base258.i = load ptr, ptr @pyib_list_lengths, align 8
  %2 = sext i32 %list_len_id257.i to i64
  %list_length_ptr259.i = getelementptr inbounds i32, ptr %list_length_ptr_base258.i, i64 %2
  %list_len260.i = load i32, ptr %list_length_ptr259.i, align 4
  %print_list_keep_going2661230.not.i = icmp eq i32 %list_len260.i, 0
  br i1 %print_list_keep_going2661230.not.i, label %print_list_after264.i, label %print_list_value270.peel.i

print_list_value270.peel.i:                       ; preds = %print_list235.i
  %list_value_base_slot_base273.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot274.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base273.peel.i, i64 %2
  %list_value_base275.peel.i = load ptr, ptr %list_value_base_slot274.peel.i, align 8
  %list_value281.peel.i = load double, ptr %list_value_base275.peel.i, align 8
  %print_inline_number_call283.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value281.peel.i)
  %print_list_keep_going266.peel.not.i = icmp eq i32 %list_len260.i, 1
  br i1 %print_list_keep_going266.peel.not.i, label %print_list_after264.i, label %print_list_body263.i

print_tuple236.i:                                 ; preds = %b64.i
  %putchar1188.i = tail call i32 @putchar(i32 40)
  %list_len_id288.i = fptoui double %list_value221.i to i32
  %list_length_ptr_base289.i = load ptr, ptr @pyib_list_lengths, align 8
  %3 = sext i32 %list_len_id288.i to i64
  %list_length_ptr290.i = getelementptr inbounds i32, ptr %list_length_ptr_base289.i, i64 %3
  %list_len291.i = load i32, ptr %list_length_ptr290.i, align 4
  %cond.i = icmp eq i32 %list_len291.i, 0
  br i1 %cond.i, label %print_tuple_close318.i, label %print_list_value301.peel.i

print_list_value301.peel.i:                       ; preds = %print_tuple236.i
  %list_value_base_slot_base304.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot305.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base304.peel.i, i64 %3
  %list_value_base306.peel.i = load ptr, ptr %list_value_base_slot305.peel.i, align 8
  %list_value312.peel.i = load double, ptr %list_value_base306.peel.i, align 8
  %print_inline_number_call314.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value312.peel.i)
  %cond1260.i = icmp eq i32 %list_len291.i, 1
  br i1 %cond1260.i, label %print_tuple_single_comma317.i, label %print_list_body294.i

print_dict237.i:                                  ; preds = %b64.i
  %putchar.i = tail call i32 @putchar(i32 123)
  unreachable

print_number238.i:                                ; preds = %b64.i
  %print_number_call365.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %list_value221.i)
  br label %print_after239.i

print_after239.i:                                 ; preds = %print_tuple_close318.i, %print_list_after264.i, %print_false251.i, %print_true250.i, %print_number238.i, %b64.i
  %list_value_base_slot_base400.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot401.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base400.i, i64 %0
  %list_value_base402.i = load ptr, ptr %list_value_base_slot401.i, align 8
  %list_value_ptr403.i = getelementptr inbounds double, ptr %list_value_base402.i, i64 31
  %list_tag_base_slot_base404.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot405.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base404.i, i64 %0
  %list_tag_base406.i = load ptr, ptr %list_tag_base_slot405.i, align 8
  %list_tag_ptr407.i = getelementptr inbounds i32, ptr %list_tag_base406.i, i64 31
  %list_value408.i = load double, ptr %list_value_ptr403.i, align 8
  %list_tag409.i = load i32, ptr %list_tag_ptr407.i, align 4
  switch i32 %list_tag409.i, label %print_number425.i [
    i32 1, label %print_bool420.i
    i32 5, label %print_list422.i
    i32 7, label %print_tuple423.i
    i32 6, label %print_dict424.i
    i32 4, label %print_after426.i
  ]

print_true250.i:                                  ; preds = %print_bool233.i
  %puts1194.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.111)
  br label %print_after239.i

print_false251.i:                                 ; preds = %print_bool233.i
  %puts1193.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.110)
  br label %print_after239.i

print_list_body263.i:                             ; preds = %print_list_value270.peel.i, %print_list_body263.i
  %storemerge11911231.i = phi i32 [ %print_list_next285.i, %print_list_body263.i ], [ 1, %print_list_value270.peel.i ]
  %print_list_comma_call271.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base273.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot274.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base273.i, i64 %2
  %list_value_base275.i = load ptr, ptr %list_value_base_slot274.i, align 8
  %4 = sext i32 %storemerge11911231.i to i64
  %list_value_ptr276.i = getelementptr inbounds double, ptr %list_value_base275.i, i64 %4
  %list_value281.i = load double, ptr %list_value_ptr276.i, align 8
  %print_inline_number_call283.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value281.i)
  %print_list_next285.i = add nuw i32 %storemerge11911231.i, 1
  %print_list_keep_going266.i = icmp ult i32 %print_list_next285.i, %list_len260.i
  br i1 %print_list_keep_going266.i, label %print_list_body263.i, label %print_list_after264.i, !llvm.loop !0

print_list_after264.i:                            ; preds = %print_list_body263.i, %print_list_value270.peel.i, %print_list235.i
  %puts1192.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.109)
  br label %print_after239.i

print_list_body294.i:                             ; preds = %print_list_value301.peel.i, %print_list_body294.i
  %storemerge1229.i = phi i32 [ %print_list_next316.i, %print_list_body294.i ], [ 1, %print_list_value301.peel.i ]
  %print_list_comma_call302.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base304.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot305.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base304.i, i64 %3
  %list_value_base306.i = load ptr, ptr %list_value_base_slot305.i, align 8
  %5 = sext i32 %storemerge1229.i to i64
  %list_value_ptr307.i = getelementptr inbounds double, ptr %list_value_base306.i, i64 %5
  %list_value312.i = load double, ptr %list_value_ptr307.i, align 8
  %print_inline_number_call314.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value312.i)
  %print_list_next316.i = add nuw i32 %storemerge1229.i, 1
  %print_list_keep_going297.i = icmp ult i32 %print_list_next316.i, %list_len291.i
  br i1 %print_list_keep_going297.i, label %print_list_body294.i, label %print_tuple_close318.i, !llvm.loop !2

print_tuple_single_comma317.i:                    ; preds = %print_list_value301.peel.i
  %putchar1189.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close318.i

print_tuple_close318.i:                           ; preds = %print_list_body294.i, %print_tuple_single_comma317.i, %print_tuple236.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.108)
  br label %print_after239.i

print_bool420.i:                                  ; preds = %print_after239.i
  %bool_true436.i = fcmp ueq double %list_value408.i, 0.000000e+00
  br i1 %bool_true436.i, label %print_false438.i, label %print_true437.i

print_list422.i:                                  ; preds = %print_after239.i
  %putchar1200.i = tail call i32 @putchar(i32 91)
  %list_len_id444.i = fptoui double %list_value408.i to i32
  %list_length_ptr_base445.i = load ptr, ptr @pyib_list_lengths, align 8
  %6 = sext i32 %list_len_id444.i to i64
  %list_length_ptr446.i = getelementptr inbounds i32, ptr %list_length_ptr_base445.i, i64 %6
  %list_len447.i = load i32, ptr %list_length_ptr446.i, align 4
  %print_list_keep_going4531234.not.i = icmp eq i32 %list_len447.i, 0
  br i1 %print_list_keep_going4531234.not.i, label %print_list_after451.i, label %print_list_value457.peel.i

print_list_value457.peel.i:                       ; preds = %print_list422.i
  %list_value_base_slot_base460.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot461.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base460.peel.i, i64 %6
  %list_value_base462.peel.i = load ptr, ptr %list_value_base_slot461.peel.i, align 8
  %list_value468.peel.i = load double, ptr %list_value_base462.peel.i, align 8
  %print_inline_number_call470.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value468.peel.i)
  %print_list_keep_going453.peel.not.i = icmp eq i32 %list_len447.i, 1
  br i1 %print_list_keep_going453.peel.not.i, label %print_list_after451.i, label %print_list_body450.i

print_tuple423.i:                                 ; preds = %print_after239.i
  %putchar1196.i = tail call i32 @putchar(i32 40)
  %list_len_id475.i = fptoui double %list_value408.i to i32
  %list_length_ptr_base476.i = load ptr, ptr @pyib_list_lengths, align 8
  %7 = sext i32 %list_len_id475.i to i64
  %list_length_ptr477.i = getelementptr inbounds i32, ptr %list_length_ptr_base476.i, i64 %7
  %list_len478.i = load i32, ptr %list_length_ptr477.i, align 4
  %cond1261.i = icmp eq i32 %list_len478.i, 0
  br i1 %cond1261.i, label %print_tuple_close505.i, label %print_list_value488.peel.i

print_list_value488.peel.i:                       ; preds = %print_tuple423.i
  %list_value_base_slot_base491.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot492.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base491.peel.i, i64 %7
  %list_value_base493.peel.i = load ptr, ptr %list_value_base_slot492.peel.i, align 8
  %list_value499.peel.i = load double, ptr %list_value_base493.peel.i, align 8
  %print_inline_number_call501.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value499.peel.i)
  %cond1262.i = icmp eq i32 %list_len478.i, 1
  br i1 %cond1262.i, label %print_tuple_single_comma504.i, label %print_list_body481.i

print_dict424.i:                                  ; preds = %print_after239.i
  %putchar1195.i = tail call i32 @putchar(i32 123)
  unreachable

print_number425.i:                                ; preds = %print_after239.i
  %print_number_call552.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %list_value408.i)
  br label %print_after426.i

print_after426.i:                                 ; preds = %print_tuple_close505.i, %print_list_after451.i, %print_false438.i, %print_true437.i, %print_number425.i, %print_after239.i
  %list_value_base_slot_base587.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot588.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base587.i, i64 %0
  %list_value_base589.i = load ptr, ptr %list_value_base_slot588.i, align 8
  %list_value_ptr590.i = getelementptr inbounds double, ptr %list_value_base589.i, i64 32
  %list_tag_base_slot_base591.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot592.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base591.i, i64 %0
  %list_tag_base593.i = load ptr, ptr %list_tag_base_slot592.i, align 8
  %list_tag_ptr594.i = getelementptr inbounds i32, ptr %list_tag_base593.i, i64 32
  %list_value595.i = load double, ptr %list_value_ptr590.i, align 8
  %list_tag596.i = load i32, ptr %list_tag_ptr594.i, align 4
  switch i32 %list_tag596.i, label %print_number612.i [
    i32 1, label %print_bool607.i
    i32 5, label %print_list609.i
    i32 7, label %print_tuple610.i
    i32 6, label %print_dict611.i
    i32 4, label %print_after613.i
  ]

print_true437.i:                                  ; preds = %print_bool420.i
  %puts1204.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.111)
  br label %print_after426.i

print_false438.i:                                 ; preds = %print_bool420.i
  %puts1203.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.110)
  br label %print_after426.i

print_list_body450.i:                             ; preds = %print_list_value457.peel.i, %print_list_body450.i
  %storemerge12011235.i = phi i32 [ %print_list_next472.i, %print_list_body450.i ], [ 1, %print_list_value457.peel.i ]
  %print_list_comma_call458.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base460.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot461.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base460.i, i64 %6
  %list_value_base462.i = load ptr, ptr %list_value_base_slot461.i, align 8
  %8 = sext i32 %storemerge12011235.i to i64
  %list_value_ptr463.i = getelementptr inbounds double, ptr %list_value_base462.i, i64 %8
  %list_value468.i = load double, ptr %list_value_ptr463.i, align 8
  %print_inline_number_call470.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value468.i)
  %print_list_next472.i = add nuw i32 %storemerge12011235.i, 1
  %print_list_keep_going453.i = icmp ult i32 %print_list_next472.i, %list_len447.i
  br i1 %print_list_keep_going453.i, label %print_list_body450.i, label %print_list_after451.i, !llvm.loop !3

print_list_after451.i:                            ; preds = %print_list_body450.i, %print_list_value457.peel.i, %print_list422.i
  %puts1202.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.109)
  br label %print_after426.i

print_list_body481.i:                             ; preds = %print_list_value488.peel.i, %print_list_body481.i
  %storemerge11971233.i = phi i32 [ %print_list_next503.i, %print_list_body481.i ], [ 1, %print_list_value488.peel.i ]
  %print_list_comma_call489.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base491.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot492.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base491.i, i64 %7
  %list_value_base493.i = load ptr, ptr %list_value_base_slot492.i, align 8
  %9 = sext i32 %storemerge11971233.i to i64
  %list_value_ptr494.i = getelementptr inbounds double, ptr %list_value_base493.i, i64 %9
  %list_value499.i = load double, ptr %list_value_ptr494.i, align 8
  %print_inline_number_call501.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value499.i)
  %print_list_next503.i = add nuw i32 %storemerge11971233.i, 1
  %print_list_keep_going484.i = icmp ult i32 %print_list_next503.i, %list_len478.i
  br i1 %print_list_keep_going484.i, label %print_list_body481.i, label %print_tuple_close505.i, !llvm.loop !4

print_tuple_single_comma504.i:                    ; preds = %print_list_value488.peel.i
  %putchar1198.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close505.i

print_tuple_close505.i:                           ; preds = %print_list_body481.i, %print_tuple_single_comma504.i, %print_tuple423.i
  %puts1199.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.108)
  br label %print_after426.i

print_bool607.i:                                  ; preds = %print_after426.i
  %bool_true623.i = fcmp ueq double %list_value595.i, 0.000000e+00
  br i1 %bool_true623.i, label %print_false625.i, label %print_true624.i

print_list609.i:                                  ; preds = %print_after426.i
  %putchar1210.i = tail call i32 @putchar(i32 91)
  %list_len_id631.i = fptoui double %list_value595.i to i32
  %list_length_ptr_base632.i = load ptr, ptr @pyib_list_lengths, align 8
  %10 = sext i32 %list_len_id631.i to i64
  %list_length_ptr633.i = getelementptr inbounds i32, ptr %list_length_ptr_base632.i, i64 %10
  %list_len634.i = load i32, ptr %list_length_ptr633.i, align 4
  %print_list_keep_going6401238.not.i = icmp eq i32 %list_len634.i, 0
  br i1 %print_list_keep_going6401238.not.i, label %print_list_after638.i, label %print_list_value644.peel.i

print_list_value644.peel.i:                       ; preds = %print_list609.i
  %list_value_base_slot_base647.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot648.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base647.peel.i, i64 %10
  %list_value_base649.peel.i = load ptr, ptr %list_value_base_slot648.peel.i, align 8
  %list_value655.peel.i = load double, ptr %list_value_base649.peel.i, align 8
  %print_inline_number_call657.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value655.peel.i)
  %print_list_keep_going640.peel.not.i = icmp eq i32 %list_len634.i, 1
  br i1 %print_list_keep_going640.peel.not.i, label %print_list_after638.i, label %print_list_body637.i

print_tuple610.i:                                 ; preds = %print_after426.i
  %putchar1206.i = tail call i32 @putchar(i32 40)
  %list_len_id662.i = fptoui double %list_value595.i to i32
  %list_length_ptr_base663.i = load ptr, ptr @pyib_list_lengths, align 8
  %11 = sext i32 %list_len_id662.i to i64
  %list_length_ptr664.i = getelementptr inbounds i32, ptr %list_length_ptr_base663.i, i64 %11
  %list_len665.i = load i32, ptr %list_length_ptr664.i, align 4
  %cond1263.i = icmp eq i32 %list_len665.i, 0
  br i1 %cond1263.i, label %print_tuple_close692.i, label %print_list_value675.peel.i

print_list_value675.peel.i:                       ; preds = %print_tuple610.i
  %list_value_base_slot_base678.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot679.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base678.peel.i, i64 %11
  %list_value_base680.peel.i = load ptr, ptr %list_value_base_slot679.peel.i, align 8
  %list_value686.peel.i = load double, ptr %list_value_base680.peel.i, align 8
  %print_inline_number_call688.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value686.peel.i)
  %cond1264.i = icmp eq i32 %list_len665.i, 1
  br i1 %cond1264.i, label %print_tuple_single_comma691.i, label %print_list_body668.i

print_dict611.i:                                  ; preds = %print_after426.i
  %putchar1205.i = tail call i32 @putchar(i32 123)
  unreachable

print_number612.i:                                ; preds = %print_after426.i
  %print_number_call739.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %list_value595.i)
  br label %print_after613.i

print_after613.i:                                 ; preds = %print_tuple_close692.i, %print_list_after638.i, %print_false625.i, %print_true624.i, %print_number612.i, %print_after426.i
  %list_value_base_slot_base774.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot775.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base774.i, i64 %0
  %list_value_base776.i = load ptr, ptr %list_value_base_slot775.i, align 8
  %list_value_ptr777.i = getelementptr inbounds double, ptr %list_value_base776.i, i64 44
  %list_tag_base_slot_base778.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot779.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base778.i, i64 %0
  %list_tag_base780.i = load ptr, ptr %list_tag_base_slot779.i, align 8
  %list_tag_ptr781.i = getelementptr inbounds i32, ptr %list_tag_base780.i, i64 44
  %list_value782.i = load double, ptr %list_value_ptr777.i, align 8
  %list_tag783.i = load i32, ptr %list_tag_ptr781.i, align 4
  switch i32 %list_tag783.i, label %print_number799.i [
    i32 1, label %print_bool794.i
    i32 5, label %print_list796.i
    i32 7, label %print_tuple797.i
    i32 6, label %print_dict798.i
    i32 4, label %print_after800.i
  ]

print_true624.i:                                  ; preds = %print_bool607.i
  %puts1214.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.111)
  br label %print_after613.i

print_false625.i:                                 ; preds = %print_bool607.i
  %puts1213.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.110)
  br label %print_after613.i

print_list_body637.i:                             ; preds = %print_list_value644.peel.i, %print_list_body637.i
  %storemerge12111239.i = phi i32 [ %print_list_next659.i, %print_list_body637.i ], [ 1, %print_list_value644.peel.i ]
  %print_list_comma_call645.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base647.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot648.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base647.i, i64 %10
  %list_value_base649.i = load ptr, ptr %list_value_base_slot648.i, align 8
  %12 = sext i32 %storemerge12111239.i to i64
  %list_value_ptr650.i = getelementptr inbounds double, ptr %list_value_base649.i, i64 %12
  %list_value655.i = load double, ptr %list_value_ptr650.i, align 8
  %print_inline_number_call657.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value655.i)
  %print_list_next659.i = add nuw i32 %storemerge12111239.i, 1
  %print_list_keep_going640.i = icmp ult i32 %print_list_next659.i, %list_len634.i
  br i1 %print_list_keep_going640.i, label %print_list_body637.i, label %print_list_after638.i, !llvm.loop !5

print_list_after638.i:                            ; preds = %print_list_body637.i, %print_list_value644.peel.i, %print_list609.i
  %puts1212.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.109)
  br label %print_after613.i

print_list_body668.i:                             ; preds = %print_list_value675.peel.i, %print_list_body668.i
  %storemerge12071237.i = phi i32 [ %print_list_next690.i, %print_list_body668.i ], [ 1, %print_list_value675.peel.i ]
  %print_list_comma_call676.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base678.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot679.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base678.i, i64 %11
  %list_value_base680.i = load ptr, ptr %list_value_base_slot679.i, align 8
  %13 = sext i32 %storemerge12071237.i to i64
  %list_value_ptr681.i = getelementptr inbounds double, ptr %list_value_base680.i, i64 %13
  %list_value686.i = load double, ptr %list_value_ptr681.i, align 8
  %print_inline_number_call688.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value686.i)
  %print_list_next690.i = add nuw i32 %storemerge12071237.i, 1
  %print_list_keep_going671.i = icmp ult i32 %print_list_next690.i, %list_len665.i
  br i1 %print_list_keep_going671.i, label %print_list_body668.i, label %print_tuple_close692.i, !llvm.loop !6

print_tuple_single_comma691.i:                    ; preds = %print_list_value675.peel.i
  %putchar1208.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close692.i

print_tuple_close692.i:                           ; preds = %print_list_body668.i, %print_tuple_single_comma691.i, %print_tuple610.i
  %puts1209.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.108)
  br label %print_after613.i

print_bool794.i:                                  ; preds = %print_after613.i
  %bool_true810.i = fcmp ueq double %list_value782.i, 0.000000e+00
  br i1 %bool_true810.i, label %print_false812.i, label %print_true811.i

print_list796.i:                                  ; preds = %print_after613.i
  %putchar1220.i = tail call i32 @putchar(i32 91)
  %list_len_id818.i = fptoui double %list_value782.i to i32
  %list_length_ptr_base819.i = load ptr, ptr @pyib_list_lengths, align 8
  %14 = sext i32 %list_len_id818.i to i64
  %list_length_ptr820.i = getelementptr inbounds i32, ptr %list_length_ptr_base819.i, i64 %14
  %list_len821.i = load i32, ptr %list_length_ptr820.i, align 4
  %print_list_keep_going8271242.not.i = icmp eq i32 %list_len821.i, 0
  br i1 %print_list_keep_going8271242.not.i, label %print_list_after825.i, label %print_list_value831.peel.i

print_list_value831.peel.i:                       ; preds = %print_list796.i
  %list_value_base_slot_base834.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot835.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base834.peel.i, i64 %14
  %list_value_base836.peel.i = load ptr, ptr %list_value_base_slot835.peel.i, align 8
  %list_value842.peel.i = load double, ptr %list_value_base836.peel.i, align 8
  %print_inline_number_call844.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value842.peel.i)
  %print_list_keep_going827.peel.not.i = icmp eq i32 %list_len821.i, 1
  br i1 %print_list_keep_going827.peel.not.i, label %print_list_after825.i, label %print_list_body824.i

print_tuple797.i:                                 ; preds = %print_after613.i
  %putchar1216.i = tail call i32 @putchar(i32 40)
  %list_len_id849.i = fptoui double %list_value782.i to i32
  %list_length_ptr_base850.i = load ptr, ptr @pyib_list_lengths, align 8
  %15 = sext i32 %list_len_id849.i to i64
  %list_length_ptr851.i = getelementptr inbounds i32, ptr %list_length_ptr_base850.i, i64 %15
  %list_len852.i = load i32, ptr %list_length_ptr851.i, align 4
  %cond1265.i = icmp eq i32 %list_len852.i, 0
  br i1 %cond1265.i, label %print_tuple_close879.i, label %print_list_value862.peel.i

print_list_value862.peel.i:                       ; preds = %print_tuple797.i
  %list_value_base_slot_base865.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot866.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base865.peel.i, i64 %15
  %list_value_base867.peel.i = load ptr, ptr %list_value_base_slot866.peel.i, align 8
  %list_value873.peel.i = load double, ptr %list_value_base867.peel.i, align 8
  %print_inline_number_call875.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value873.peel.i)
  %cond1266.i = icmp eq i32 %list_len852.i, 1
  br i1 %cond1266.i, label %print_tuple_single_comma878.i, label %print_list_body855.i

print_dict798.i:                                  ; preds = %print_after613.i
  %putchar1215.i = tail call i32 @putchar(i32 123)
  unreachable

print_number799.i:                                ; preds = %print_after613.i
  %print_number_call926.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %list_value782.i)
  br label %print_after800.i

print_after800.i:                                 ; preds = %print_tuple_close879.i, %print_list_after825.i, %print_false812.i, %print_true811.i, %print_number799.i, %print_after613.i
  %list_length_ptr_base950.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr951.i = getelementptr inbounds i32, ptr %list_length_ptr_base950.i, i64 %0
  %list_len952.i = load i32, ptr %list_length_ptr951.i, align 4
  %list_sum_keep_going1246.not.i = icmp eq i32 %list_len952.i, 0
  br i1 %list_sum_keep_going1246.not.i, label %py_main.exit, label %list_sum_body.lr.ph.i

list_sum_body.lr.ph.i:                            ; preds = %print_after800.i
  %list_value_base_slot_base955.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot956.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base955.i, i64 %0
  %list_value_base957.i = load ptr, ptr %list_value_base_slot956.i, align 8
  %xtraiter = and i32 %list_len952.i, 3
  %16 = icmp ult i32 %list_len952.i, 4
  br i1 %16, label %py_main.exit.loopexit.unr-lcssa, label %list_sum_body.lr.ph.i.new

list_sum_body.lr.ph.i.new:                        ; preds = %list_sum_body.lr.ph.i
  %unroll_iter = and i32 %list_len952.i, -4
  br label %list_sum_body.i

print_true811.i:                                  ; preds = %print_bool794.i
  %puts1224.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.111)
  br label %print_after800.i

print_false812.i:                                 ; preds = %print_bool794.i
  %puts1223.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.110)
  br label %print_after800.i

print_list_body824.i:                             ; preds = %print_list_value831.peel.i, %print_list_body824.i
  %storemerge12211243.i = phi i32 [ %print_list_next846.i, %print_list_body824.i ], [ 1, %print_list_value831.peel.i ]
  %print_list_comma_call832.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base834.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot835.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base834.i, i64 %14
  %list_value_base836.i = load ptr, ptr %list_value_base_slot835.i, align 8
  %17 = sext i32 %storemerge12211243.i to i64
  %list_value_ptr837.i = getelementptr inbounds double, ptr %list_value_base836.i, i64 %17
  %list_value842.i = load double, ptr %list_value_ptr837.i, align 8
  %print_inline_number_call844.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value842.i)
  %print_list_next846.i = add nuw i32 %storemerge12211243.i, 1
  %print_list_keep_going827.i = icmp ult i32 %print_list_next846.i, %list_len821.i
  br i1 %print_list_keep_going827.i, label %print_list_body824.i, label %print_list_after825.i, !llvm.loop !7

print_list_after825.i:                            ; preds = %print_list_body824.i, %print_list_value831.peel.i, %print_list796.i
  %puts1222.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.109)
  br label %print_after800.i

print_list_body855.i:                             ; preds = %print_list_value862.peel.i, %print_list_body855.i
  %storemerge12171241.i = phi i32 [ %print_list_next877.i, %print_list_body855.i ], [ 1, %print_list_value862.peel.i ]
  %print_list_comma_call863.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.68)
  %list_value_base_slot_base865.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot866.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base865.i, i64 %15
  %list_value_base867.i = load ptr, ptr %list_value_base_slot866.i, align 8
  %18 = sext i32 %storemerge12171241.i to i64
  %list_value_ptr868.i = getelementptr inbounds double, ptr %list_value_base867.i, i64 %18
  %list_value873.i = load double, ptr %list_value_ptr868.i, align 8
  %print_inline_number_call875.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.69, double %list_value873.i)
  %print_list_next877.i = add nuw i32 %storemerge12171241.i, 1
  %print_list_keep_going858.i = icmp ult i32 %print_list_next877.i, %list_len852.i
  br i1 %print_list_keep_going858.i, label %print_list_body855.i, label %print_tuple_close879.i, !llvm.loop !8

print_tuple_single_comma878.i:                    ; preds = %print_list_value862.peel.i
  %putchar1218.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close879.i

print_tuple_close879.i:                           ; preds = %print_list_body855.i, %print_tuple_single_comma878.i, %print_tuple797.i
  %puts1219.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.108)
  br label %print_after800.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i.new
  %list_sum_next96612441248.i = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %list_sum_next966.i.3, %list_sum_body.i ]
  %list_sum_next12451247.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i.new ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %niter = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %niter.next.3, %list_sum_body.i ]
  %19 = sext i32 %list_sum_next96612441248.i to i64
  %list_value_ptr958.i = getelementptr inbounds double, ptr %list_value_base957.i, i64 %19
  %list_value963.i = load double, ptr %list_value_ptr958.i, align 8
  %list_sum_next.i = fadd double %list_sum_next12451247.i, %list_value963.i
  %list_sum_next966.i = or disjoint i32 %list_sum_next96612441248.i, 1
  %20 = sext i32 %list_sum_next966.i to i64
  %list_value_ptr958.i.1 = getelementptr inbounds double, ptr %list_value_base957.i, i64 %20
  %list_value963.i.1 = load double, ptr %list_value_ptr958.i.1, align 8
  %list_sum_next.i.1 = fadd double %list_sum_next.i, %list_value963.i.1
  %list_sum_next966.i.1 = or disjoint i32 %list_sum_next96612441248.i, 2
  %21 = sext i32 %list_sum_next966.i.1 to i64
  %list_value_ptr958.i.2 = getelementptr inbounds double, ptr %list_value_base957.i, i64 %21
  %list_value963.i.2 = load double, ptr %list_value_ptr958.i.2, align 8
  %list_sum_next.i.2 = fadd double %list_sum_next.i.1, %list_value963.i.2
  %list_sum_next966.i.2 = or disjoint i32 %list_sum_next96612441248.i, 3
  %22 = sext i32 %list_sum_next966.i.2 to i64
  %list_value_ptr958.i.3 = getelementptr inbounds double, ptr %list_value_base957.i, i64 %22
  %list_value963.i.3 = load double, ptr %list_value_ptr958.i.3, align 8
  %list_sum_next.i.3 = fadd double %list_sum_next.i.2, %list_value963.i.3
  %list_sum_next966.i.3 = add nuw i32 %list_sum_next96612441248.i, 4
  %niter.next.3 = add i32 %niter, 4
  %niter.ncmp.3.not = icmp eq i32 %niter.next.3, %unroll_iter
  br i1 %niter.ncmp.3.not, label %py_main.exit.loopexit.unr-lcssa, label %list_sum_body.i

py_main.exit.loopexit.unr-lcssa:                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next.i.lcssa.ph = phi double [ undef, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %list_sum_next96612441248.i.unr = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next966.i.3, %list_sum_body.i ]
  %list_sum_next12451247.i.unr = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %py_main.exit, label %list_sum_body.i.epil

list_sum_body.i.epil:                             ; preds = %py_main.exit.loopexit.unr-lcssa, %list_sum_body.i.epil
  %list_sum_next96612441248.i.epil = phi i32 [ %list_sum_next966.i.epil, %list_sum_body.i.epil ], [ %list_sum_next96612441248.i.unr, %py_main.exit.loopexit.unr-lcssa ]
  %list_sum_next12451247.i.epil = phi double [ %list_sum_next.i.epil, %list_sum_body.i.epil ], [ %list_sum_next12451247.i.unr, %py_main.exit.loopexit.unr-lcssa ]
  %epil.iter = phi i32 [ %epil.iter.next, %list_sum_body.i.epil ], [ 0, %py_main.exit.loopexit.unr-lcssa ]
  %23 = sext i32 %list_sum_next96612441248.i.epil to i64
  %list_value_ptr958.i.epil = getelementptr inbounds double, ptr %list_value_base957.i, i64 %23
  %list_value963.i.epil = load double, ptr %list_value_ptr958.i.epil, align 8
  %list_sum_next.i.epil = fadd double %list_sum_next12451247.i.epil, %list_value963.i.epil
  %list_sum_next966.i.epil = add nuw i32 %list_sum_next96612441248.i.epil, 1
  %epil.iter.next = add i32 %epil.iter, 1
  %epil.iter.cmp.not = icmp eq i32 %epil.iter.next, %xtraiter
  br i1 %epil.iter.cmp.not, label %py_main.exit, label %list_sum_body.i.epil, !llvm.loop !9

py_main.exit:                                     ; preds = %py_main.exit.loopexit.unr-lcssa, %list_sum_body.i.epil, %print_after800.i
  %list_sum_next1245.lcssa.i = phi double [ 0.000000e+00, %print_after800.i ], [ %list_sum_next.i.lcssa.ph, %py_main.exit.loopexit.unr-lcssa ], [ %list_sum_next.i.epil, %list_sum_body.i.epil ]
  %print_number_call1109.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.96, double %list_sum_next1245.lcssa.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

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
!9 = distinct !{!9, !10}
!10 = !{!"llvm.loop.unroll.disable"}
