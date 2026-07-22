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
@list_comma.72 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.73 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.101 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.113 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.114 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.115 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.116 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  store ptr @str.116, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str.115, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 5, ptr %string_init_len_slot2, align 4
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

b28.i:                                            ; preds = %list_grow_after.i
  %list_length_ptr_base119.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr120.i = getelementptr inbounds i32, ptr %list_length_ptr_base119.i, i64 %0
  %list_len121.i = load i32, ptr %list_length_ptr120.i, align 4
  %len_f64.i = uitofp i32 %list_len121.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.101, double %len_f64.i)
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
    i32 4, label %print_string234.i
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
  br label %for12_yield.i

for12_yield.i:                                    ; preds = %list_grow_after.i, %list_table_grow_after.i
  %iter_next12561258.int.i = phi i32 [ 0, %list_table_grow_after.i ], [ %iter_next.int.i, %list_grow_after.i ]
  %indvar.conv.i = uitofp nneg i32 %iter_next12561258.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter_next12561258.int.i, 1
  %list_length_ptr_base85.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr86.i = getelementptr inbounds i32, ptr %list_length_ptr_base85.i, i64 %0
  %list_len.i = load i32, ptr %list_length_ptr86.i, align 4
  %list_capacity_ptr_base87.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr88.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base87.i, i64 %0
  %list_capacity.i = load i32, ptr %list_capacity_ptr88.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %for12_yield.i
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

list_grow_after.i:                                ; preds = %list_grow.i, %for12_yield.i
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
  %iter_has_next_pos.i = icmp samesign ult i32 %iter_next12561258.int.i, 44
  br i1 %iter_has_next_pos.i, label %for12_yield.i, label %b28.i

print_bool233.i:                                  ; preds = %b28.i
  %bool_true249.i = fcmp ueq double %list_value221.i, 0.000000e+00
  br i1 %bool_true249.i, label %print_false251.i, label %print_true250.i

print_string234.i:                                ; preds = %b28.i
  %string_id254.i = fptoui double %list_value221.i to i32
  %string_ptrs_base255.i = load ptr, ptr @pyib_string_ptrs, align 8
  %2 = sext i32 %string_id254.i to i64
  %string_ptr_slot256.i = getelementptr inbounds ptr, ptr %string_ptrs_base255.i, i64 %2
  %string_ptr257.i = load ptr, ptr %string_ptr_slot256.i, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr257.i)
  br label %print_after239.i

print_list235.i:                                  ; preds = %b28.i
  %putchar1218.i = tail call i32 @putchar(i32 91)
  %list_len_id260.i = fptoui double %list_value221.i to i32
  %list_length_ptr_base261.i = load ptr, ptr @pyib_list_lengths, align 8
  %3 = sext i32 %list_len_id260.i to i64
  %list_length_ptr262.i = getelementptr inbounds i32, ptr %list_length_ptr_base261.i, i64 %3
  %list_len263.i = load i32, ptr %list_length_ptr262.i, align 4
  %print_list_keep_going2691261.not.i = icmp eq i32 %list_len263.i, 0
  br i1 %print_list_keep_going2691261.not.i, label %print_list_after267.i, label %print_list_value273.peel.i

print_list_value273.peel.i:                       ; preds = %print_list235.i
  %list_value_base_slot_base276.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot277.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base276.peel.i, i64 %3
  %list_value_base278.peel.i = load ptr, ptr %list_value_base_slot277.peel.i, align 8
  %list_value284.peel.i = load double, ptr %list_value_base278.peel.i, align 8
  %print_inline_number_call286.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value284.peel.i)
  %print_list_keep_going269.peel.not.i = icmp eq i32 %list_len263.i, 1
  br i1 %print_list_keep_going269.peel.not.i, label %print_list_after267.i, label %print_list_body266.i

print_tuple236.i:                                 ; preds = %b28.i
  %putchar1215.i = tail call i32 @putchar(i32 40)
  %list_len_id291.i = fptoui double %list_value221.i to i32
  %list_length_ptr_base292.i = load ptr, ptr @pyib_list_lengths, align 8
  %4 = sext i32 %list_len_id291.i to i64
  %list_length_ptr293.i = getelementptr inbounds i32, ptr %list_length_ptr_base292.i, i64 %4
  %list_len294.i = load i32, ptr %list_length_ptr293.i, align 4
  %cond.i = icmp eq i32 %list_len294.i, 0
  br i1 %cond.i, label %print_tuple_close321.i, label %print_list_value304.peel.i

print_list_value304.peel.i:                       ; preds = %print_tuple236.i
  %list_value_base_slot_base307.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot308.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base307.peel.i, i64 %4
  %list_value_base309.peel.i = load ptr, ptr %list_value_base_slot308.peel.i, align 8
  %list_value315.peel.i = load double, ptr %list_value_base309.peel.i, align 8
  %print_inline_number_call317.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value315.peel.i)
  %cond1291.i = icmp eq i32 %list_len294.i, 1
  br i1 %cond1291.i, label %print_tuple_single_comma320.i, label %print_list_body297.i

print_dict237.i:                                  ; preds = %b28.i
  %putchar.i = tail call i32 @putchar(i32 123)
  unreachable

print_number238.i:                                ; preds = %b28.i
  %print_number_call368.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.101, double %list_value221.i)
  br label %print_after239.i

print_after239.i:                                 ; preds = %print_tuple_close321.i, %print_list_after267.i, %print_false251.i, %print_true250.i, %print_number238.i, %print_string234.i
  %list_value_base_slot_base403.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot404.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base403.i, i64 %0
  %list_value_base405.i = load ptr, ptr %list_value_base_slot404.i, align 8
  %list_value_ptr406.i = getelementptr inbounds nuw i8, ptr %list_value_base405.i, i64 248
  %list_tag_base_slot_base407.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot408.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base407.i, i64 %0
  %list_tag_base409.i = load ptr, ptr %list_tag_base_slot408.i, align 8
  %list_tag_ptr410.i = getelementptr inbounds nuw i8, ptr %list_tag_base409.i, i64 124
  %list_value411.i = load double, ptr %list_value_ptr406.i, align 8
  %list_tag412.i = load i32, ptr %list_tag_ptr410.i, align 4
  switch i32 %list_tag412.i, label %print_number428.i [
    i32 1, label %print_bool423.i
    i32 5, label %print_list425.i
    i32 7, label %print_tuple426.i
    i32 6, label %print_dict427.i
    i32 4, label %print_string424.i
  ]

print_true250.i:                                  ; preds = %print_bool233.i
  %puts1222.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.116)
  br label %print_after239.i

print_false251.i:                                 ; preds = %print_bool233.i
  %puts1221.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.115)
  br label %print_after239.i

print_list_body266.i:                             ; preds = %print_list_value273.peel.i, %print_list_body266.i
  %storemerge12191262.i = phi i32 [ %print_list_next288.i, %print_list_body266.i ], [ 1, %print_list_value273.peel.i ]
  %print_list_comma_call274.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.72)
  %list_value_base_slot_base276.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot277.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base276.i, i64 %3
  %list_value_base278.i = load ptr, ptr %list_value_base_slot277.i, align 8
  %5 = sext i32 %storemerge12191262.i to i64
  %list_value_ptr279.i = getelementptr inbounds double, ptr %list_value_base278.i, i64 %5
  %list_value284.i = load double, ptr %list_value_ptr279.i, align 8
  %print_inline_number_call286.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value284.i)
  %print_list_next288.i = add nuw i32 %storemerge12191262.i, 1
  %print_list_keep_going269.i = icmp ult i32 %print_list_next288.i, %list_len263.i
  br i1 %print_list_keep_going269.i, label %print_list_body266.i, label %print_list_after267.i, !llvm.loop !0

print_list_after267.i:                            ; preds = %print_list_body266.i, %print_list_value273.peel.i, %print_list235.i
  %puts1220.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.114)
  br label %print_after239.i

print_list_body297.i:                             ; preds = %print_list_value304.peel.i, %print_list_body297.i
  %storemerge1260.i = phi i32 [ %print_list_next319.i, %print_list_body297.i ], [ 1, %print_list_value304.peel.i ]
  %print_list_comma_call305.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.72)
  %list_value_base_slot_base307.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot308.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base307.i, i64 %4
  %list_value_base309.i = load ptr, ptr %list_value_base_slot308.i, align 8
  %6 = sext i32 %storemerge1260.i to i64
  %list_value_ptr310.i = getelementptr inbounds double, ptr %list_value_base309.i, i64 %6
  %list_value315.i = load double, ptr %list_value_ptr310.i, align 8
  %print_inline_number_call317.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value315.i)
  %print_list_next319.i = add nuw i32 %storemerge1260.i, 1
  %print_list_keep_going300.i = icmp ult i32 %print_list_next319.i, %list_len294.i
  br i1 %print_list_keep_going300.i, label %print_list_body297.i, label %print_tuple_close321.i, !llvm.loop !2

print_tuple_single_comma320.i:                    ; preds = %print_list_value304.peel.i
  %putchar1216.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close321.i

print_tuple_close321.i:                           ; preds = %print_list_body297.i, %print_tuple_single_comma320.i, %print_tuple236.i
  %puts1217.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.113)
  br label %print_after239.i

print_bool423.i:                                  ; preds = %print_after239.i
  %bool_true439.i = fcmp ueq double %list_value411.i, 0.000000e+00
  br i1 %bool_true439.i, label %print_false441.i, label %print_true440.i

print_string424.i:                                ; preds = %print_after239.i
  %string_id444.i = fptoui double %list_value411.i to i32
  %string_ptrs_base445.i = load ptr, ptr @pyib_string_ptrs, align 8
  %7 = sext i32 %string_id444.i to i64
  %string_ptr_slot446.i = getelementptr inbounds ptr, ptr %string_ptrs_base445.i, i64 %7
  %string_ptr447.i = load ptr, ptr %string_ptr_slot446.i, align 8
  %puts1223.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr447.i)
  br label %print_after429.i

print_list425.i:                                  ; preds = %print_after239.i
  %putchar1229.i = tail call i32 @putchar(i32 91)
  %list_len_id450.i = fptoui double %list_value411.i to i32
  %list_length_ptr_base451.i = load ptr, ptr @pyib_list_lengths, align 8
  %8 = sext i32 %list_len_id450.i to i64
  %list_length_ptr452.i = getelementptr inbounds i32, ptr %list_length_ptr_base451.i, i64 %8
  %list_len453.i = load i32, ptr %list_length_ptr452.i, align 4
  %print_list_keep_going4591265.not.i = icmp eq i32 %list_len453.i, 0
  br i1 %print_list_keep_going4591265.not.i, label %print_list_after457.i, label %print_list_value463.peel.i

print_list_value463.peel.i:                       ; preds = %print_list425.i
  %list_value_base_slot_base466.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot467.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base466.peel.i, i64 %8
  %list_value_base468.peel.i = load ptr, ptr %list_value_base_slot467.peel.i, align 8
  %list_value474.peel.i = load double, ptr %list_value_base468.peel.i, align 8
  %print_inline_number_call476.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value474.peel.i)
  %print_list_keep_going459.peel.not.i = icmp eq i32 %list_len453.i, 1
  br i1 %print_list_keep_going459.peel.not.i, label %print_list_after457.i, label %print_list_body456.i

print_tuple426.i:                                 ; preds = %print_after239.i
  %putchar1225.i = tail call i32 @putchar(i32 40)
  %list_len_id481.i = fptoui double %list_value411.i to i32
  %list_length_ptr_base482.i = load ptr, ptr @pyib_list_lengths, align 8
  %9 = sext i32 %list_len_id481.i to i64
  %list_length_ptr483.i = getelementptr inbounds i32, ptr %list_length_ptr_base482.i, i64 %9
  %list_len484.i = load i32, ptr %list_length_ptr483.i, align 4
  %cond1292.i = icmp eq i32 %list_len484.i, 0
  br i1 %cond1292.i, label %print_tuple_close511.i, label %print_list_value494.peel.i

print_list_value494.peel.i:                       ; preds = %print_tuple426.i
  %list_value_base_slot_base497.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot498.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base497.peel.i, i64 %9
  %list_value_base499.peel.i = load ptr, ptr %list_value_base_slot498.peel.i, align 8
  %list_value505.peel.i = load double, ptr %list_value_base499.peel.i, align 8
  %print_inline_number_call507.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value505.peel.i)
  %cond1293.i = icmp eq i32 %list_len484.i, 1
  br i1 %cond1293.i, label %print_tuple_single_comma510.i, label %print_list_body487.i

print_dict427.i:                                  ; preds = %print_after239.i
  %putchar1224.i = tail call i32 @putchar(i32 123)
  unreachable

print_number428.i:                                ; preds = %print_after239.i
  %print_number_call558.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.101, double %list_value411.i)
  br label %print_after429.i

print_after429.i:                                 ; preds = %print_tuple_close511.i, %print_list_after457.i, %print_false441.i, %print_true440.i, %print_number428.i, %print_string424.i
  %list_value_base_slot_base593.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot594.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base593.i, i64 %0
  %list_value_base595.i = load ptr, ptr %list_value_base_slot594.i, align 8
  %list_value_ptr596.i = getelementptr inbounds nuw i8, ptr %list_value_base595.i, i64 256
  %list_tag_base_slot_base597.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot598.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base597.i, i64 %0
  %list_tag_base599.i = load ptr, ptr %list_tag_base_slot598.i, align 8
  %list_tag_ptr600.i = getelementptr inbounds nuw i8, ptr %list_tag_base599.i, i64 128
  %list_value601.i = load double, ptr %list_value_ptr596.i, align 8
  %list_tag602.i = load i32, ptr %list_tag_ptr600.i, align 4
  switch i32 %list_tag602.i, label %print_number618.i [
    i32 1, label %print_bool613.i
    i32 5, label %print_list615.i
    i32 7, label %print_tuple616.i
    i32 6, label %print_dict617.i
    i32 4, label %print_string614.i
  ]

print_true440.i:                                  ; preds = %print_bool423.i
  %puts1233.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.116)
  br label %print_after429.i

print_false441.i:                                 ; preds = %print_bool423.i
  %puts1232.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.115)
  br label %print_after429.i

print_list_body456.i:                             ; preds = %print_list_value463.peel.i, %print_list_body456.i
  %storemerge12301266.i = phi i32 [ %print_list_next478.i, %print_list_body456.i ], [ 1, %print_list_value463.peel.i ]
  %print_list_comma_call464.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.72)
  %list_value_base_slot_base466.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot467.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base466.i, i64 %8
  %list_value_base468.i = load ptr, ptr %list_value_base_slot467.i, align 8
  %10 = sext i32 %storemerge12301266.i to i64
  %list_value_ptr469.i = getelementptr inbounds double, ptr %list_value_base468.i, i64 %10
  %list_value474.i = load double, ptr %list_value_ptr469.i, align 8
  %print_inline_number_call476.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value474.i)
  %print_list_next478.i = add nuw i32 %storemerge12301266.i, 1
  %print_list_keep_going459.i = icmp ult i32 %print_list_next478.i, %list_len453.i
  br i1 %print_list_keep_going459.i, label %print_list_body456.i, label %print_list_after457.i, !llvm.loop !3

print_list_after457.i:                            ; preds = %print_list_body456.i, %print_list_value463.peel.i, %print_list425.i
  %puts1231.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.114)
  br label %print_after429.i

print_list_body487.i:                             ; preds = %print_list_value494.peel.i, %print_list_body487.i
  %storemerge12261264.i = phi i32 [ %print_list_next509.i, %print_list_body487.i ], [ 1, %print_list_value494.peel.i ]
  %print_list_comma_call495.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.72)
  %list_value_base_slot_base497.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot498.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base497.i, i64 %9
  %list_value_base499.i = load ptr, ptr %list_value_base_slot498.i, align 8
  %11 = sext i32 %storemerge12261264.i to i64
  %list_value_ptr500.i = getelementptr inbounds double, ptr %list_value_base499.i, i64 %11
  %list_value505.i = load double, ptr %list_value_ptr500.i, align 8
  %print_inline_number_call507.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value505.i)
  %print_list_next509.i = add nuw i32 %storemerge12261264.i, 1
  %print_list_keep_going490.i = icmp ult i32 %print_list_next509.i, %list_len484.i
  br i1 %print_list_keep_going490.i, label %print_list_body487.i, label %print_tuple_close511.i, !llvm.loop !4

print_tuple_single_comma510.i:                    ; preds = %print_list_value494.peel.i
  %putchar1227.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close511.i

print_tuple_close511.i:                           ; preds = %print_list_body487.i, %print_tuple_single_comma510.i, %print_tuple426.i
  %puts1228.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.113)
  br label %print_after429.i

print_bool613.i:                                  ; preds = %print_after429.i
  %bool_true629.i = fcmp ueq double %list_value601.i, 0.000000e+00
  br i1 %bool_true629.i, label %print_false631.i, label %print_true630.i

print_string614.i:                                ; preds = %print_after429.i
  %string_id634.i = fptoui double %list_value601.i to i32
  %string_ptrs_base635.i = load ptr, ptr @pyib_string_ptrs, align 8
  %12 = sext i32 %string_id634.i to i64
  %string_ptr_slot636.i = getelementptr inbounds ptr, ptr %string_ptrs_base635.i, i64 %12
  %string_ptr637.i = load ptr, ptr %string_ptr_slot636.i, align 8
  %puts1234.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr637.i)
  br label %print_after619.i

print_list615.i:                                  ; preds = %print_after429.i
  %putchar1240.i = tail call i32 @putchar(i32 91)
  %list_len_id640.i = fptoui double %list_value601.i to i32
  %list_length_ptr_base641.i = load ptr, ptr @pyib_list_lengths, align 8
  %13 = sext i32 %list_len_id640.i to i64
  %list_length_ptr642.i = getelementptr inbounds i32, ptr %list_length_ptr_base641.i, i64 %13
  %list_len643.i = load i32, ptr %list_length_ptr642.i, align 4
  %print_list_keep_going6491269.not.i = icmp eq i32 %list_len643.i, 0
  br i1 %print_list_keep_going6491269.not.i, label %print_list_after647.i, label %print_list_value653.peel.i

print_list_value653.peel.i:                       ; preds = %print_list615.i
  %list_value_base_slot_base656.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot657.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base656.peel.i, i64 %13
  %list_value_base658.peel.i = load ptr, ptr %list_value_base_slot657.peel.i, align 8
  %list_value664.peel.i = load double, ptr %list_value_base658.peel.i, align 8
  %print_inline_number_call666.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value664.peel.i)
  %print_list_keep_going649.peel.not.i = icmp eq i32 %list_len643.i, 1
  br i1 %print_list_keep_going649.peel.not.i, label %print_list_after647.i, label %print_list_body646.i

print_tuple616.i:                                 ; preds = %print_after429.i
  %putchar1236.i = tail call i32 @putchar(i32 40)
  %list_len_id671.i = fptoui double %list_value601.i to i32
  %list_length_ptr_base672.i = load ptr, ptr @pyib_list_lengths, align 8
  %14 = sext i32 %list_len_id671.i to i64
  %list_length_ptr673.i = getelementptr inbounds i32, ptr %list_length_ptr_base672.i, i64 %14
  %list_len674.i = load i32, ptr %list_length_ptr673.i, align 4
  %cond1294.i = icmp eq i32 %list_len674.i, 0
  br i1 %cond1294.i, label %print_tuple_close701.i, label %print_list_value684.peel.i

print_list_value684.peel.i:                       ; preds = %print_tuple616.i
  %list_value_base_slot_base687.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot688.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base687.peel.i, i64 %14
  %list_value_base689.peel.i = load ptr, ptr %list_value_base_slot688.peel.i, align 8
  %list_value695.peel.i = load double, ptr %list_value_base689.peel.i, align 8
  %print_inline_number_call697.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value695.peel.i)
  %cond1295.i = icmp eq i32 %list_len674.i, 1
  br i1 %cond1295.i, label %print_tuple_single_comma700.i, label %print_list_body677.i

print_dict617.i:                                  ; preds = %print_after429.i
  %putchar1235.i = tail call i32 @putchar(i32 123)
  unreachable

print_number618.i:                                ; preds = %print_after429.i
  %print_number_call748.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.101, double %list_value601.i)
  br label %print_after619.i

print_after619.i:                                 ; preds = %print_tuple_close701.i, %print_list_after647.i, %print_false631.i, %print_true630.i, %print_number618.i, %print_string614.i
  %list_value_base_slot_base783.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot784.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base783.i, i64 %0
  %list_value_base785.i = load ptr, ptr %list_value_base_slot784.i, align 8
  %list_value_ptr786.i = getelementptr inbounds nuw i8, ptr %list_value_base785.i, i64 352
  %list_tag_base_slot_base787.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot788.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base787.i, i64 %0
  %list_tag_base789.i = load ptr, ptr %list_tag_base_slot788.i, align 8
  %list_tag_ptr790.i = getelementptr inbounds nuw i8, ptr %list_tag_base789.i, i64 176
  %list_value791.i = load double, ptr %list_value_ptr786.i, align 8
  %list_tag792.i = load i32, ptr %list_tag_ptr790.i, align 4
  switch i32 %list_tag792.i, label %print_number808.i [
    i32 1, label %print_bool803.i
    i32 5, label %print_list805.i
    i32 7, label %print_tuple806.i
    i32 6, label %print_dict807.i
    i32 4, label %print_string804.i
  ]

print_true630.i:                                  ; preds = %print_bool613.i
  %puts1244.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.116)
  br label %print_after619.i

print_false631.i:                                 ; preds = %print_bool613.i
  %puts1243.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.115)
  br label %print_after619.i

print_list_body646.i:                             ; preds = %print_list_value653.peel.i, %print_list_body646.i
  %storemerge12411270.i = phi i32 [ %print_list_next668.i, %print_list_body646.i ], [ 1, %print_list_value653.peel.i ]
  %print_list_comma_call654.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.72)
  %list_value_base_slot_base656.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot657.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base656.i, i64 %13
  %list_value_base658.i = load ptr, ptr %list_value_base_slot657.i, align 8
  %15 = sext i32 %storemerge12411270.i to i64
  %list_value_ptr659.i = getelementptr inbounds double, ptr %list_value_base658.i, i64 %15
  %list_value664.i = load double, ptr %list_value_ptr659.i, align 8
  %print_inline_number_call666.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value664.i)
  %print_list_next668.i = add nuw i32 %storemerge12411270.i, 1
  %print_list_keep_going649.i = icmp ult i32 %print_list_next668.i, %list_len643.i
  br i1 %print_list_keep_going649.i, label %print_list_body646.i, label %print_list_after647.i, !llvm.loop !5

print_list_after647.i:                            ; preds = %print_list_body646.i, %print_list_value653.peel.i, %print_list615.i
  %puts1242.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.114)
  br label %print_after619.i

print_list_body677.i:                             ; preds = %print_list_value684.peel.i, %print_list_body677.i
  %storemerge12371268.i = phi i32 [ %print_list_next699.i, %print_list_body677.i ], [ 1, %print_list_value684.peel.i ]
  %print_list_comma_call685.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.72)
  %list_value_base_slot_base687.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot688.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base687.i, i64 %14
  %list_value_base689.i = load ptr, ptr %list_value_base_slot688.i, align 8
  %16 = sext i32 %storemerge12371268.i to i64
  %list_value_ptr690.i = getelementptr inbounds double, ptr %list_value_base689.i, i64 %16
  %list_value695.i = load double, ptr %list_value_ptr690.i, align 8
  %print_inline_number_call697.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value695.i)
  %print_list_next699.i = add nuw i32 %storemerge12371268.i, 1
  %print_list_keep_going680.i = icmp ult i32 %print_list_next699.i, %list_len674.i
  br i1 %print_list_keep_going680.i, label %print_list_body677.i, label %print_tuple_close701.i, !llvm.loop !6

print_tuple_single_comma700.i:                    ; preds = %print_list_value684.peel.i
  %putchar1238.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close701.i

print_tuple_close701.i:                           ; preds = %print_list_body677.i, %print_tuple_single_comma700.i, %print_tuple616.i
  %puts1239.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.113)
  br label %print_after619.i

print_bool803.i:                                  ; preds = %print_after619.i
  %bool_true819.i = fcmp ueq double %list_value791.i, 0.000000e+00
  br i1 %bool_true819.i, label %print_false821.i, label %print_true820.i

print_string804.i:                                ; preds = %print_after619.i
  %string_id824.i = fptoui double %list_value791.i to i32
  %string_ptrs_base825.i = load ptr, ptr @pyib_string_ptrs, align 8
  %17 = sext i32 %string_id824.i to i64
  %string_ptr_slot826.i = getelementptr inbounds ptr, ptr %string_ptrs_base825.i, i64 %17
  %string_ptr827.i = load ptr, ptr %string_ptr_slot826.i, align 8
  %puts1245.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr827.i)
  br label %print_after809.i

print_list805.i:                                  ; preds = %print_after619.i
  %putchar1251.i = tail call i32 @putchar(i32 91)
  %list_len_id830.i = fptoui double %list_value791.i to i32
  %list_length_ptr_base831.i = load ptr, ptr @pyib_list_lengths, align 8
  %18 = sext i32 %list_len_id830.i to i64
  %list_length_ptr832.i = getelementptr inbounds i32, ptr %list_length_ptr_base831.i, i64 %18
  %list_len833.i = load i32, ptr %list_length_ptr832.i, align 4
  %print_list_keep_going8391273.not.i = icmp eq i32 %list_len833.i, 0
  br i1 %print_list_keep_going8391273.not.i, label %print_list_after837.i, label %print_list_value843.peel.i

print_list_value843.peel.i:                       ; preds = %print_list805.i
  %list_value_base_slot_base846.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot847.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base846.peel.i, i64 %18
  %list_value_base848.peel.i = load ptr, ptr %list_value_base_slot847.peel.i, align 8
  %list_value854.peel.i = load double, ptr %list_value_base848.peel.i, align 8
  %print_inline_number_call856.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value854.peel.i)
  %print_list_keep_going839.peel.not.i = icmp eq i32 %list_len833.i, 1
  br i1 %print_list_keep_going839.peel.not.i, label %print_list_after837.i, label %print_list_body836.i

print_tuple806.i:                                 ; preds = %print_after619.i
  %putchar1247.i = tail call i32 @putchar(i32 40)
  %list_len_id861.i = fptoui double %list_value791.i to i32
  %list_length_ptr_base862.i = load ptr, ptr @pyib_list_lengths, align 8
  %19 = sext i32 %list_len_id861.i to i64
  %list_length_ptr863.i = getelementptr inbounds i32, ptr %list_length_ptr_base862.i, i64 %19
  %list_len864.i = load i32, ptr %list_length_ptr863.i, align 4
  %cond1296.i = icmp eq i32 %list_len864.i, 0
  br i1 %cond1296.i, label %print_tuple_close891.i, label %print_list_value874.peel.i

print_list_value874.peel.i:                       ; preds = %print_tuple806.i
  %list_value_base_slot_base877.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot878.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base877.peel.i, i64 %19
  %list_value_base879.peel.i = load ptr, ptr %list_value_base_slot878.peel.i, align 8
  %list_value885.peel.i = load double, ptr %list_value_base879.peel.i, align 8
  %print_inline_number_call887.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value885.peel.i)
  %cond1297.i = icmp eq i32 %list_len864.i, 1
  br i1 %cond1297.i, label %print_tuple_single_comma890.i, label %print_list_body867.i

print_dict807.i:                                  ; preds = %print_after619.i
  %putchar1246.i = tail call i32 @putchar(i32 123)
  unreachable

print_number808.i:                                ; preds = %print_after619.i
  %print_number_call938.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.101, double %list_value791.i)
  br label %print_after809.i

print_after809.i:                                 ; preds = %print_tuple_close891.i, %print_list_after837.i, %print_false821.i, %print_true820.i, %print_number808.i, %print_string804.i
  %list_length_ptr_base962.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr963.i = getelementptr inbounds i32, ptr %list_length_ptr_base962.i, i64 %0
  %list_len964.i = load i32, ptr %list_length_ptr963.i, align 4
  %list_sum_keep_going1277.not.i = icmp eq i32 %list_len964.i, 0
  br i1 %list_sum_keep_going1277.not.i, label %py_main.exit, label %list_sum_body.lr.ph.i

list_sum_body.lr.ph.i:                            ; preds = %print_after809.i
  %list_value_base_slot_base967.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot968.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base967.i, i64 %0
  %list_value_base969.i = load ptr, ptr %list_value_base_slot968.i, align 8
  br label %list_sum_body.i

print_true820.i:                                  ; preds = %print_bool803.i
  %puts1255.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.116)
  br label %print_after809.i

print_false821.i:                                 ; preds = %print_bool803.i
  %puts1254.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.115)
  br label %print_after809.i

print_list_body836.i:                             ; preds = %print_list_value843.peel.i, %print_list_body836.i
  %storemerge12521274.i = phi i32 [ %print_list_next858.i, %print_list_body836.i ], [ 1, %print_list_value843.peel.i ]
  %print_list_comma_call844.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.72)
  %list_value_base_slot_base846.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot847.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base846.i, i64 %18
  %list_value_base848.i = load ptr, ptr %list_value_base_slot847.i, align 8
  %20 = sext i32 %storemerge12521274.i to i64
  %list_value_ptr849.i = getelementptr inbounds double, ptr %list_value_base848.i, i64 %20
  %list_value854.i = load double, ptr %list_value_ptr849.i, align 8
  %print_inline_number_call856.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value854.i)
  %print_list_next858.i = add nuw i32 %storemerge12521274.i, 1
  %print_list_keep_going839.i = icmp ult i32 %print_list_next858.i, %list_len833.i
  br i1 %print_list_keep_going839.i, label %print_list_body836.i, label %print_list_after837.i, !llvm.loop !7

print_list_after837.i:                            ; preds = %print_list_body836.i, %print_list_value843.peel.i, %print_list805.i
  %puts1253.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.114)
  br label %print_after809.i

print_list_body867.i:                             ; preds = %print_list_value874.peel.i, %print_list_body867.i
  %storemerge12481272.i = phi i32 [ %print_list_next889.i, %print_list_body867.i ], [ 1, %print_list_value874.peel.i ]
  %print_list_comma_call875.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.72)
  %list_value_base_slot_base877.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot878.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base877.i, i64 %19
  %list_value_base879.i = load ptr, ptr %list_value_base_slot878.i, align 8
  %21 = sext i32 %storemerge12481272.i to i64
  %list_value_ptr880.i = getelementptr inbounds double, ptr %list_value_base879.i, i64 %21
  %list_value885.i = load double, ptr %list_value_ptr880.i, align 8
  %print_inline_number_call887.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.73, double %list_value885.i)
  %print_list_next889.i = add nuw i32 %storemerge12481272.i, 1
  %print_list_keep_going870.i = icmp ult i32 %print_list_next889.i, %list_len864.i
  br i1 %print_list_keep_going870.i, label %print_list_body867.i, label %print_tuple_close891.i, !llvm.loop !8

print_tuple_single_comma890.i:                    ; preds = %print_list_value874.peel.i
  %putchar1249.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close891.i

print_tuple_close891.i:                           ; preds = %print_list_body867.i, %print_tuple_single_comma890.i, %print_tuple806.i
  %puts1250.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.113)
  br label %print_after809.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next97812751279.i = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next978.i, %list_sum_body.i ]
  %list_sum_next12761278.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i, %list_sum_body.i ]
  %22 = sext i32 %list_sum_next97812751279.i to i64
  %list_value_ptr970.i = getelementptr inbounds double, ptr %list_value_base969.i, i64 %22
  %list_value975.i = load double, ptr %list_value_ptr970.i, align 8
  %list_sum_next.i = fadd double %list_sum_next12761278.i, %list_value975.i
  %list_sum_next978.i = add nuw i32 %list_sum_next97812751279.i, 1
  %list_sum_keep_going.i = icmp ult i32 %list_sum_next978.i, %list_len964.i
  br i1 %list_sum_keep_going.i, label %list_sum_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %list_sum_body.i, %print_after809.i
  %list_sum_next1276.lcssa.i = phi double [ 0.000000e+00, %print_after809.i ], [ %list_sum_next.i, %list_sum_body.i ]
  %print_number_call1124.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.101, double %list_sum_next1276.lcssa.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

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
