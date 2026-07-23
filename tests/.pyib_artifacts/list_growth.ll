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
@list_comma.75 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.76 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.106 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.121 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.122 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.123 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.124 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.125 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  store ptr @str.125, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str.124, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 5, ptr %string_init_len_slot2, align 4
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

b76.i:                                            ; preds = %list_grow_after.i
  %list_length_ptr_base119.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr120.i = getelementptr inbounds i32, ptr %list_length_ptr_base119.i, i64 %0
  %list_len121.i = load i32, ptr %list_length_ptr120.i, align 4
  %len_f64.i = uitofp i32 %list_len121.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.106, double %len_f64.i)
  %list_value_base_slot_base213.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot214.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base213.i, i64 %0
  %list_value_base215.i = load ptr, ptr %list_value_base_slot214.i, align 8
  %list_tag_base_slot_base217.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot218.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base217.i, i64 %0
  %list_tag_base219.i = load ptr, ptr %list_tag_base_slot218.i, align 8
  %list_value221.i = load double, ptr %list_value_base215.i, align 8
  %list_tag222.i = load i32, ptr %list_tag_base219.i, align 4
  switch i32 %list_tag222.i, label %print_number239.i [
    i32 1, label %print_bool233.i
    i32 5, label %print_list235.i
    i32 7, label %print_tuple236.i
    i32 6, label %print_dict237.i
    i32 4, label %print_string234.i
    i32 10, label %print_none238.i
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
  br label %for28_yield.i

for28_yield.i:                                    ; preds = %list_grow_after.i, %list_table_grow_after.i
  %iter_next12801282.int.i = phi i32 [ 0, %list_table_grow_after.i ], [ %iter_next.int.i, %list_grow_after.i ]
  %indvar.conv.i = sitofp i32 %iter_next12801282.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter_next12801282.int.i, 1
  %list_length_ptr_base85.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr86.i = getelementptr inbounds i32, ptr %list_length_ptr_base85.i, i64 %0
  %list_len.i = load i32, ptr %list_length_ptr86.i, align 4
  %list_capacity_ptr_base87.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr88.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base87.i, i64 %0
  %list_capacity.i = load i32, ptr %list_capacity_ptr88.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %for28_yield.i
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

list_grow_after.i:                                ; preds = %list_grow.i, %for28_yield.i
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
  %iter_has_next_pos.i = icmp ult i32 %iter_next12801282.int.i, 44
  br i1 %iter_has_next_pos.i, label %for28_yield.i, label %b76.i

print_bool233.i:                                  ; preds = %b76.i
  %bool_true252.i = fcmp ueq double %list_value221.i, 0.000000e+00
  br i1 %bool_true252.i, label %print_false254.i, label %print_true253.i

print_string234.i:                                ; preds = %b76.i
  %string_id257.i = fptoui double %list_value221.i to i32
  %string_ptrs_base258.i = load ptr, ptr @pyib_string_ptrs, align 8
  %2 = sext i32 %string_id257.i to i64
  %string_ptr_slot259.i = getelementptr inbounds ptr, ptr %string_ptrs_base258.i, i64 %2
  %string_ptr260.i = load ptr, ptr %string_ptr_slot259.i, align 8
  %puts1235.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr260.i)
  br label %print_after240.i

print_list235.i:                                  ; preds = %b76.i
  %putchar1239.i = tail call i32 @putchar(i32 91)
  %list_len_id263.i = fptoui double %list_value221.i to i32
  %list_length_ptr_base264.i = load ptr, ptr @pyib_list_lengths, align 8
  %3 = sext i32 %list_len_id263.i to i64
  %list_length_ptr265.i = getelementptr inbounds i32, ptr %list_length_ptr_base264.i, i64 %3
  %list_len266.i = load i32, ptr %list_length_ptr265.i, align 4
  %print_list_keep_going2721285.not.i = icmp eq i32 %list_len266.i, 0
  br i1 %print_list_keep_going2721285.not.i, label %print_list_after270.i, label %print_list_value276.peel.i

print_list_value276.peel.i:                       ; preds = %print_list235.i
  %list_value_base_slot_base279.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot280.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base279.peel.i, i64 %3
  %list_value_base281.peel.i = load ptr, ptr %list_value_base_slot280.peel.i, align 8
  %list_value287.peel.i = load double, ptr %list_value_base281.peel.i, align 8
  %print_inline_number_call289.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value287.peel.i)
  %print_list_keep_going272.peel.not.i = icmp eq i32 %list_len266.i, 1
  br i1 %print_list_keep_going272.peel.not.i, label %print_list_after270.i, label %print_list_body269.i

print_tuple236.i:                                 ; preds = %b76.i
  %putchar1236.i = tail call i32 @putchar(i32 40)
  %list_len_id294.i = fptoui double %list_value221.i to i32
  %list_length_ptr_base295.i = load ptr, ptr @pyib_list_lengths, align 8
  %4 = sext i32 %list_len_id294.i to i64
  %list_length_ptr296.i = getelementptr inbounds i32, ptr %list_length_ptr_base295.i, i64 %4
  %list_len297.i = load i32, ptr %list_length_ptr296.i, align 4
  %cond.i = icmp eq i32 %list_len297.i, 0
  br i1 %cond.i, label %print_tuple_close324.i, label %print_list_value307.peel.i

print_list_value307.peel.i:                       ; preds = %print_tuple236.i
  %list_value_base_slot_base310.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot311.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base310.peel.i, i64 %4
  %list_value_base312.peel.i = load ptr, ptr %list_value_base_slot311.peel.i, align 8
  %list_value318.peel.i = load double, ptr %list_value_base312.peel.i, align 8
  %print_inline_number_call320.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value318.peel.i)
  %cond1315.i = icmp eq i32 %list_len297.i, 1
  br i1 %cond1315.i, label %print_tuple_single_comma323.i, label %print_list_body300.i

print_dict237.i:                                  ; preds = %b76.i
  %putchar.i = tail call i32 @putchar(i32 123)
  unreachable

print_none238.i:                                  ; preds = %b76.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.121)
  br label %print_after240.i

print_number239.i:                                ; preds = %b76.i
  %print_number_call372.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.106, double %list_value221.i)
  br label %print_after240.i

print_after240.i:                                 ; preds = %print_tuple_close324.i, %print_list_after270.i, %print_false254.i, %print_true253.i, %print_number239.i, %print_none238.i, %print_string234.i
  %list_value_base_slot_base407.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot408.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base407.i, i64 %0
  %list_value_base409.i = load ptr, ptr %list_value_base_slot408.i, align 8
  %list_value_ptr410.i = getelementptr inbounds double, ptr %list_value_base409.i, i64 31
  %list_tag_base_slot_base411.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot412.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base411.i, i64 %0
  %list_tag_base413.i = load ptr, ptr %list_tag_base_slot412.i, align 8
  %list_tag_ptr414.i = getelementptr inbounds i32, ptr %list_tag_base413.i, i64 31
  %list_value415.i = load double, ptr %list_value_ptr410.i, align 8
  %list_tag416.i = load i32, ptr %list_tag_ptr414.i, align 4
  switch i32 %list_tag416.i, label %print_number433.i [
    i32 1, label %print_bool427.i
    i32 5, label %print_list429.i
    i32 7, label %print_tuple430.i
    i32 6, label %print_dict431.i
    i32 4, label %print_string428.i
    i32 10, label %print_none432.i
  ]

print_true253.i:                                  ; preds = %print_bool233.i
  %puts1243.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.125)
  br label %print_after240.i

print_false254.i:                                 ; preds = %print_bool233.i
  %puts1242.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.124)
  br label %print_after240.i

print_list_body269.i:                             ; preds = %print_list_value276.peel.i, %print_list_body269.i
  %storemerge12401286.i = phi i32 [ %print_list_next291.i, %print_list_body269.i ], [ 1, %print_list_value276.peel.i ]
  %print_list_comma_call277.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.75)
  %list_value_base_slot_base279.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot280.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base279.i, i64 %3
  %list_value_base281.i = load ptr, ptr %list_value_base_slot280.i, align 8
  %5 = sext i32 %storemerge12401286.i to i64
  %list_value_ptr282.i = getelementptr inbounds double, ptr %list_value_base281.i, i64 %5
  %list_value287.i = load double, ptr %list_value_ptr282.i, align 8
  %print_inline_number_call289.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value287.i)
  %print_list_next291.i = add nuw i32 %storemerge12401286.i, 1
  %print_list_keep_going272.i = icmp ult i32 %print_list_next291.i, %list_len266.i
  br i1 %print_list_keep_going272.i, label %print_list_body269.i, label %print_list_after270.i, !llvm.loop !0

print_list_after270.i:                            ; preds = %print_list_body269.i, %print_list_value276.peel.i, %print_list235.i
  %puts1241.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.123)
  br label %print_after240.i

print_list_body300.i:                             ; preds = %print_list_value307.peel.i, %print_list_body300.i
  %storemerge1284.i = phi i32 [ %print_list_next322.i, %print_list_body300.i ], [ 1, %print_list_value307.peel.i ]
  %print_list_comma_call308.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.75)
  %list_value_base_slot_base310.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot311.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base310.i, i64 %4
  %list_value_base312.i = load ptr, ptr %list_value_base_slot311.i, align 8
  %6 = sext i32 %storemerge1284.i to i64
  %list_value_ptr313.i = getelementptr inbounds double, ptr %list_value_base312.i, i64 %6
  %list_value318.i = load double, ptr %list_value_ptr313.i, align 8
  %print_inline_number_call320.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value318.i)
  %print_list_next322.i = add nuw i32 %storemerge1284.i, 1
  %print_list_keep_going303.i = icmp ult i32 %print_list_next322.i, %list_len297.i
  br i1 %print_list_keep_going303.i, label %print_list_body300.i, label %print_tuple_close324.i, !llvm.loop !2

print_tuple_single_comma323.i:                    ; preds = %print_list_value307.peel.i
  %putchar1237.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close324.i

print_tuple_close324.i:                           ; preds = %print_list_body300.i, %print_tuple_single_comma323.i, %print_tuple236.i
  %puts1238.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.122)
  br label %print_after240.i

print_bool427.i:                                  ; preds = %print_after240.i
  %bool_true446.i = fcmp ueq double %list_value415.i, 0.000000e+00
  br i1 %bool_true446.i, label %print_false448.i, label %print_true447.i

print_string428.i:                                ; preds = %print_after240.i
  %string_id451.i = fptoui double %list_value415.i to i32
  %string_ptrs_base452.i = load ptr, ptr @pyib_string_ptrs, align 8
  %7 = sext i32 %string_id451.i to i64
  %string_ptr_slot453.i = getelementptr inbounds ptr, ptr %string_ptrs_base452.i, i64 %7
  %string_ptr454.i = load ptr, ptr %string_ptr_slot453.i, align 8
  %puts1245.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr454.i)
  br label %print_after434.i

print_list429.i:                                  ; preds = %print_after240.i
  %putchar1251.i = tail call i32 @putchar(i32 91)
  %list_len_id457.i = fptoui double %list_value415.i to i32
  %list_length_ptr_base458.i = load ptr, ptr @pyib_list_lengths, align 8
  %8 = sext i32 %list_len_id457.i to i64
  %list_length_ptr459.i = getelementptr inbounds i32, ptr %list_length_ptr_base458.i, i64 %8
  %list_len460.i = load i32, ptr %list_length_ptr459.i, align 4
  %print_list_keep_going4661289.not.i = icmp eq i32 %list_len460.i, 0
  br i1 %print_list_keep_going4661289.not.i, label %print_list_after464.i, label %print_list_value470.peel.i

print_list_value470.peel.i:                       ; preds = %print_list429.i
  %list_value_base_slot_base473.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot474.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base473.peel.i, i64 %8
  %list_value_base475.peel.i = load ptr, ptr %list_value_base_slot474.peel.i, align 8
  %list_value481.peel.i = load double, ptr %list_value_base475.peel.i, align 8
  %print_inline_number_call483.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value481.peel.i)
  %print_list_keep_going466.peel.not.i = icmp eq i32 %list_len460.i, 1
  br i1 %print_list_keep_going466.peel.not.i, label %print_list_after464.i, label %print_list_body463.i

print_tuple430.i:                                 ; preds = %print_after240.i
  %putchar1247.i = tail call i32 @putchar(i32 40)
  %list_len_id488.i = fptoui double %list_value415.i to i32
  %list_length_ptr_base489.i = load ptr, ptr @pyib_list_lengths, align 8
  %9 = sext i32 %list_len_id488.i to i64
  %list_length_ptr490.i = getelementptr inbounds i32, ptr %list_length_ptr_base489.i, i64 %9
  %list_len491.i = load i32, ptr %list_length_ptr490.i, align 4
  %cond1316.i = icmp eq i32 %list_len491.i, 0
  br i1 %cond1316.i, label %print_tuple_close518.i, label %print_list_value501.peel.i

print_list_value501.peel.i:                       ; preds = %print_tuple430.i
  %list_value_base_slot_base504.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot505.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base504.peel.i, i64 %9
  %list_value_base506.peel.i = load ptr, ptr %list_value_base_slot505.peel.i, align 8
  %list_value512.peel.i = load double, ptr %list_value_base506.peel.i, align 8
  %print_inline_number_call514.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value512.peel.i)
  %cond1317.i = icmp eq i32 %list_len491.i, 1
  br i1 %cond1317.i, label %print_tuple_single_comma517.i, label %print_list_body494.i

print_dict431.i:                                  ; preds = %print_after240.i
  %putchar1246.i = tail call i32 @putchar(i32 123)
  unreachable

print_none432.i:                                  ; preds = %print_after240.i
  %puts1244.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.121)
  br label %print_after434.i

print_number433.i:                                ; preds = %print_after240.i
  %print_number_call566.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.106, double %list_value415.i)
  br label %print_after434.i

print_after434.i:                                 ; preds = %print_tuple_close518.i, %print_list_after464.i, %print_false448.i, %print_true447.i, %print_number433.i, %print_none432.i, %print_string428.i
  %list_value_base_slot_base601.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot602.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base601.i, i64 %0
  %list_value_base603.i = load ptr, ptr %list_value_base_slot602.i, align 8
  %list_value_ptr604.i = getelementptr inbounds double, ptr %list_value_base603.i, i64 32
  %list_tag_base_slot_base605.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot606.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base605.i, i64 %0
  %list_tag_base607.i = load ptr, ptr %list_tag_base_slot606.i, align 8
  %list_tag_ptr608.i = getelementptr inbounds i32, ptr %list_tag_base607.i, i64 32
  %list_value609.i = load double, ptr %list_value_ptr604.i, align 8
  %list_tag610.i = load i32, ptr %list_tag_ptr608.i, align 4
  switch i32 %list_tag610.i, label %print_number627.i [
    i32 1, label %print_bool621.i
    i32 5, label %print_list623.i
    i32 7, label %print_tuple624.i
    i32 6, label %print_dict625.i
    i32 4, label %print_string622.i
    i32 10, label %print_none626.i
  ]

print_true447.i:                                  ; preds = %print_bool427.i
  %puts1255.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.125)
  br label %print_after434.i

print_false448.i:                                 ; preds = %print_bool427.i
  %puts1254.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.124)
  br label %print_after434.i

print_list_body463.i:                             ; preds = %print_list_value470.peel.i, %print_list_body463.i
  %storemerge12521290.i = phi i32 [ %print_list_next485.i, %print_list_body463.i ], [ 1, %print_list_value470.peel.i ]
  %print_list_comma_call471.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.75)
  %list_value_base_slot_base473.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot474.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base473.i, i64 %8
  %list_value_base475.i = load ptr, ptr %list_value_base_slot474.i, align 8
  %10 = sext i32 %storemerge12521290.i to i64
  %list_value_ptr476.i = getelementptr inbounds double, ptr %list_value_base475.i, i64 %10
  %list_value481.i = load double, ptr %list_value_ptr476.i, align 8
  %print_inline_number_call483.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value481.i)
  %print_list_next485.i = add nuw i32 %storemerge12521290.i, 1
  %print_list_keep_going466.i = icmp ult i32 %print_list_next485.i, %list_len460.i
  br i1 %print_list_keep_going466.i, label %print_list_body463.i, label %print_list_after464.i, !llvm.loop !3

print_list_after464.i:                            ; preds = %print_list_body463.i, %print_list_value470.peel.i, %print_list429.i
  %puts1253.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.123)
  br label %print_after434.i

print_list_body494.i:                             ; preds = %print_list_value501.peel.i, %print_list_body494.i
  %storemerge12481288.i = phi i32 [ %print_list_next516.i, %print_list_body494.i ], [ 1, %print_list_value501.peel.i ]
  %print_list_comma_call502.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.75)
  %list_value_base_slot_base504.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot505.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base504.i, i64 %9
  %list_value_base506.i = load ptr, ptr %list_value_base_slot505.i, align 8
  %11 = sext i32 %storemerge12481288.i to i64
  %list_value_ptr507.i = getelementptr inbounds double, ptr %list_value_base506.i, i64 %11
  %list_value512.i = load double, ptr %list_value_ptr507.i, align 8
  %print_inline_number_call514.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value512.i)
  %print_list_next516.i = add nuw i32 %storemerge12481288.i, 1
  %print_list_keep_going497.i = icmp ult i32 %print_list_next516.i, %list_len491.i
  br i1 %print_list_keep_going497.i, label %print_list_body494.i, label %print_tuple_close518.i, !llvm.loop !4

print_tuple_single_comma517.i:                    ; preds = %print_list_value501.peel.i
  %putchar1249.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close518.i

print_tuple_close518.i:                           ; preds = %print_list_body494.i, %print_tuple_single_comma517.i, %print_tuple430.i
  %puts1250.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.122)
  br label %print_after434.i

print_bool621.i:                                  ; preds = %print_after434.i
  %bool_true640.i = fcmp ueq double %list_value609.i, 0.000000e+00
  br i1 %bool_true640.i, label %print_false642.i, label %print_true641.i

print_string622.i:                                ; preds = %print_after434.i
  %string_id645.i = fptoui double %list_value609.i to i32
  %string_ptrs_base646.i = load ptr, ptr @pyib_string_ptrs, align 8
  %12 = sext i32 %string_id645.i to i64
  %string_ptr_slot647.i = getelementptr inbounds ptr, ptr %string_ptrs_base646.i, i64 %12
  %string_ptr648.i = load ptr, ptr %string_ptr_slot647.i, align 8
  %puts1257.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr648.i)
  br label %print_after628.i

print_list623.i:                                  ; preds = %print_after434.i
  %putchar1263.i = tail call i32 @putchar(i32 91)
  %list_len_id651.i = fptoui double %list_value609.i to i32
  %list_length_ptr_base652.i = load ptr, ptr @pyib_list_lengths, align 8
  %13 = sext i32 %list_len_id651.i to i64
  %list_length_ptr653.i = getelementptr inbounds i32, ptr %list_length_ptr_base652.i, i64 %13
  %list_len654.i = load i32, ptr %list_length_ptr653.i, align 4
  %print_list_keep_going6601293.not.i = icmp eq i32 %list_len654.i, 0
  br i1 %print_list_keep_going6601293.not.i, label %print_list_after658.i, label %print_list_value664.peel.i

print_list_value664.peel.i:                       ; preds = %print_list623.i
  %list_value_base_slot_base667.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot668.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base667.peel.i, i64 %13
  %list_value_base669.peel.i = load ptr, ptr %list_value_base_slot668.peel.i, align 8
  %list_value675.peel.i = load double, ptr %list_value_base669.peel.i, align 8
  %print_inline_number_call677.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value675.peel.i)
  %print_list_keep_going660.peel.not.i = icmp eq i32 %list_len654.i, 1
  br i1 %print_list_keep_going660.peel.not.i, label %print_list_after658.i, label %print_list_body657.i

print_tuple624.i:                                 ; preds = %print_after434.i
  %putchar1259.i = tail call i32 @putchar(i32 40)
  %list_len_id682.i = fptoui double %list_value609.i to i32
  %list_length_ptr_base683.i = load ptr, ptr @pyib_list_lengths, align 8
  %14 = sext i32 %list_len_id682.i to i64
  %list_length_ptr684.i = getelementptr inbounds i32, ptr %list_length_ptr_base683.i, i64 %14
  %list_len685.i = load i32, ptr %list_length_ptr684.i, align 4
  %cond1318.i = icmp eq i32 %list_len685.i, 0
  br i1 %cond1318.i, label %print_tuple_close712.i, label %print_list_value695.peel.i

print_list_value695.peel.i:                       ; preds = %print_tuple624.i
  %list_value_base_slot_base698.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot699.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base698.peel.i, i64 %14
  %list_value_base700.peel.i = load ptr, ptr %list_value_base_slot699.peel.i, align 8
  %list_value706.peel.i = load double, ptr %list_value_base700.peel.i, align 8
  %print_inline_number_call708.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value706.peel.i)
  %cond1319.i = icmp eq i32 %list_len685.i, 1
  br i1 %cond1319.i, label %print_tuple_single_comma711.i, label %print_list_body688.i

print_dict625.i:                                  ; preds = %print_after434.i
  %putchar1258.i = tail call i32 @putchar(i32 123)
  unreachable

print_none626.i:                                  ; preds = %print_after434.i
  %puts1256.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.121)
  br label %print_after628.i

print_number627.i:                                ; preds = %print_after434.i
  %print_number_call760.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.106, double %list_value609.i)
  br label %print_after628.i

print_after628.i:                                 ; preds = %print_tuple_close712.i, %print_list_after658.i, %print_false642.i, %print_true641.i, %print_number627.i, %print_none626.i, %print_string622.i
  %list_value_base_slot_base795.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot796.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base795.i, i64 %0
  %list_value_base797.i = load ptr, ptr %list_value_base_slot796.i, align 8
  %list_value_ptr798.i = getelementptr inbounds double, ptr %list_value_base797.i, i64 44
  %list_tag_base_slot_base799.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot800.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base799.i, i64 %0
  %list_tag_base801.i = load ptr, ptr %list_tag_base_slot800.i, align 8
  %list_tag_ptr802.i = getelementptr inbounds i32, ptr %list_tag_base801.i, i64 44
  %list_value803.i = load double, ptr %list_value_ptr798.i, align 8
  %list_tag804.i = load i32, ptr %list_tag_ptr802.i, align 4
  switch i32 %list_tag804.i, label %print_number821.i [
    i32 1, label %print_bool815.i
    i32 5, label %print_list817.i
    i32 7, label %print_tuple818.i
    i32 6, label %print_dict819.i
    i32 4, label %print_string816.i
    i32 10, label %print_none820.i
  ]

print_true641.i:                                  ; preds = %print_bool621.i
  %puts1267.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.125)
  br label %print_after628.i

print_false642.i:                                 ; preds = %print_bool621.i
  %puts1266.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.124)
  br label %print_after628.i

print_list_body657.i:                             ; preds = %print_list_value664.peel.i, %print_list_body657.i
  %storemerge12641294.i = phi i32 [ %print_list_next679.i, %print_list_body657.i ], [ 1, %print_list_value664.peel.i ]
  %print_list_comma_call665.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.75)
  %list_value_base_slot_base667.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot668.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base667.i, i64 %13
  %list_value_base669.i = load ptr, ptr %list_value_base_slot668.i, align 8
  %15 = sext i32 %storemerge12641294.i to i64
  %list_value_ptr670.i = getelementptr inbounds double, ptr %list_value_base669.i, i64 %15
  %list_value675.i = load double, ptr %list_value_ptr670.i, align 8
  %print_inline_number_call677.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value675.i)
  %print_list_next679.i = add nuw i32 %storemerge12641294.i, 1
  %print_list_keep_going660.i = icmp ult i32 %print_list_next679.i, %list_len654.i
  br i1 %print_list_keep_going660.i, label %print_list_body657.i, label %print_list_after658.i, !llvm.loop !5

print_list_after658.i:                            ; preds = %print_list_body657.i, %print_list_value664.peel.i, %print_list623.i
  %puts1265.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.123)
  br label %print_after628.i

print_list_body688.i:                             ; preds = %print_list_value695.peel.i, %print_list_body688.i
  %storemerge12601292.i = phi i32 [ %print_list_next710.i, %print_list_body688.i ], [ 1, %print_list_value695.peel.i ]
  %print_list_comma_call696.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.75)
  %list_value_base_slot_base698.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot699.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base698.i, i64 %14
  %list_value_base700.i = load ptr, ptr %list_value_base_slot699.i, align 8
  %16 = sext i32 %storemerge12601292.i to i64
  %list_value_ptr701.i = getelementptr inbounds double, ptr %list_value_base700.i, i64 %16
  %list_value706.i = load double, ptr %list_value_ptr701.i, align 8
  %print_inline_number_call708.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value706.i)
  %print_list_next710.i = add nuw i32 %storemerge12601292.i, 1
  %print_list_keep_going691.i = icmp ult i32 %print_list_next710.i, %list_len685.i
  br i1 %print_list_keep_going691.i, label %print_list_body688.i, label %print_tuple_close712.i, !llvm.loop !6

print_tuple_single_comma711.i:                    ; preds = %print_list_value695.peel.i
  %putchar1261.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close712.i

print_tuple_close712.i:                           ; preds = %print_list_body688.i, %print_tuple_single_comma711.i, %print_tuple624.i
  %puts1262.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.122)
  br label %print_after628.i

print_bool815.i:                                  ; preds = %print_after628.i
  %bool_true834.i = fcmp ueq double %list_value803.i, 0.000000e+00
  br i1 %bool_true834.i, label %print_false836.i, label %print_true835.i

print_string816.i:                                ; preds = %print_after628.i
  %string_id839.i = fptoui double %list_value803.i to i32
  %string_ptrs_base840.i = load ptr, ptr @pyib_string_ptrs, align 8
  %17 = sext i32 %string_id839.i to i64
  %string_ptr_slot841.i = getelementptr inbounds ptr, ptr %string_ptrs_base840.i, i64 %17
  %string_ptr842.i = load ptr, ptr %string_ptr_slot841.i, align 8
  %puts1269.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr842.i)
  br label %print_after822.i

print_list817.i:                                  ; preds = %print_after628.i
  %putchar1275.i = tail call i32 @putchar(i32 91)
  %list_len_id845.i = fptoui double %list_value803.i to i32
  %list_length_ptr_base846.i = load ptr, ptr @pyib_list_lengths, align 8
  %18 = sext i32 %list_len_id845.i to i64
  %list_length_ptr847.i = getelementptr inbounds i32, ptr %list_length_ptr_base846.i, i64 %18
  %list_len848.i = load i32, ptr %list_length_ptr847.i, align 4
  %print_list_keep_going8541297.not.i = icmp eq i32 %list_len848.i, 0
  br i1 %print_list_keep_going8541297.not.i, label %print_list_after852.i, label %print_list_value858.peel.i

print_list_value858.peel.i:                       ; preds = %print_list817.i
  %list_value_base_slot_base861.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot862.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base861.peel.i, i64 %18
  %list_value_base863.peel.i = load ptr, ptr %list_value_base_slot862.peel.i, align 8
  %list_value869.peel.i = load double, ptr %list_value_base863.peel.i, align 8
  %print_inline_number_call871.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value869.peel.i)
  %print_list_keep_going854.peel.not.i = icmp eq i32 %list_len848.i, 1
  br i1 %print_list_keep_going854.peel.not.i, label %print_list_after852.i, label %print_list_body851.i

print_tuple818.i:                                 ; preds = %print_after628.i
  %putchar1271.i = tail call i32 @putchar(i32 40)
  %list_len_id876.i = fptoui double %list_value803.i to i32
  %list_length_ptr_base877.i = load ptr, ptr @pyib_list_lengths, align 8
  %19 = sext i32 %list_len_id876.i to i64
  %list_length_ptr878.i = getelementptr inbounds i32, ptr %list_length_ptr_base877.i, i64 %19
  %list_len879.i = load i32, ptr %list_length_ptr878.i, align 4
  %cond1320.i = icmp eq i32 %list_len879.i, 0
  br i1 %cond1320.i, label %print_tuple_close906.i, label %print_list_value889.peel.i

print_list_value889.peel.i:                       ; preds = %print_tuple818.i
  %list_value_base_slot_base892.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot893.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base892.peel.i, i64 %19
  %list_value_base894.peel.i = load ptr, ptr %list_value_base_slot893.peel.i, align 8
  %list_value900.peel.i = load double, ptr %list_value_base894.peel.i, align 8
  %print_inline_number_call902.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value900.peel.i)
  %cond1321.i = icmp eq i32 %list_len879.i, 1
  br i1 %cond1321.i, label %print_tuple_single_comma905.i, label %print_list_body882.i

print_dict819.i:                                  ; preds = %print_after628.i
  %putchar1270.i = tail call i32 @putchar(i32 123)
  unreachable

print_none820.i:                                  ; preds = %print_after628.i
  %puts1268.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.121)
  br label %print_after822.i

print_number821.i:                                ; preds = %print_after628.i
  %print_number_call954.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.106, double %list_value803.i)
  br label %print_after822.i

print_after822.i:                                 ; preds = %print_tuple_close906.i, %print_list_after852.i, %print_false836.i, %print_true835.i, %print_number821.i, %print_none820.i, %print_string816.i
  %list_length_ptr_base978.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr979.i = getelementptr inbounds i32, ptr %list_length_ptr_base978.i, i64 %0
  %list_len980.i = load i32, ptr %list_length_ptr979.i, align 4
  %list_sum_keep_going1301.not.i = icmp eq i32 %list_len980.i, 0
  br i1 %list_sum_keep_going1301.not.i, label %py_main.exit, label %list_sum_body.lr.ph.i

list_sum_body.lr.ph.i:                            ; preds = %print_after822.i
  %list_value_base_slot_base983.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot984.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base983.i, i64 %0
  %list_value_base985.i = load ptr, ptr %list_value_base_slot984.i, align 8
  %xtraiter = and i32 %list_len980.i, 3
  %20 = icmp ult i32 %list_len980.i, 4
  br i1 %20, label %py_main.exit.loopexit.unr-lcssa, label %list_sum_body.lr.ph.i.new

list_sum_body.lr.ph.i.new:                        ; preds = %list_sum_body.lr.ph.i
  %unroll_iter = and i32 %list_len980.i, -4
  br label %list_sum_body.i

print_true835.i:                                  ; preds = %print_bool815.i
  %puts1279.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.125)
  br label %print_after822.i

print_false836.i:                                 ; preds = %print_bool815.i
  %puts1278.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.124)
  br label %print_after822.i

print_list_body851.i:                             ; preds = %print_list_value858.peel.i, %print_list_body851.i
  %storemerge12761298.i = phi i32 [ %print_list_next873.i, %print_list_body851.i ], [ 1, %print_list_value858.peel.i ]
  %print_list_comma_call859.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.75)
  %list_value_base_slot_base861.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot862.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base861.i, i64 %18
  %list_value_base863.i = load ptr, ptr %list_value_base_slot862.i, align 8
  %21 = sext i32 %storemerge12761298.i to i64
  %list_value_ptr864.i = getelementptr inbounds double, ptr %list_value_base863.i, i64 %21
  %list_value869.i = load double, ptr %list_value_ptr864.i, align 8
  %print_inline_number_call871.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value869.i)
  %print_list_next873.i = add nuw i32 %storemerge12761298.i, 1
  %print_list_keep_going854.i = icmp ult i32 %print_list_next873.i, %list_len848.i
  br i1 %print_list_keep_going854.i, label %print_list_body851.i, label %print_list_after852.i, !llvm.loop !7

print_list_after852.i:                            ; preds = %print_list_body851.i, %print_list_value858.peel.i, %print_list817.i
  %puts1277.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.123)
  br label %print_after822.i

print_list_body882.i:                             ; preds = %print_list_value889.peel.i, %print_list_body882.i
  %storemerge12721296.i = phi i32 [ %print_list_next904.i, %print_list_body882.i ], [ 1, %print_list_value889.peel.i ]
  %print_list_comma_call890.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.75)
  %list_value_base_slot_base892.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot893.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base892.i, i64 %19
  %list_value_base894.i = load ptr, ptr %list_value_base_slot893.i, align 8
  %22 = sext i32 %storemerge12721296.i to i64
  %list_value_ptr895.i = getelementptr inbounds double, ptr %list_value_base894.i, i64 %22
  %list_value900.i = load double, ptr %list_value_ptr895.i, align 8
  %print_inline_number_call902.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %list_value900.i)
  %print_list_next904.i = add nuw i32 %storemerge12721296.i, 1
  %print_list_keep_going885.i = icmp ult i32 %print_list_next904.i, %list_len879.i
  br i1 %print_list_keep_going885.i, label %print_list_body882.i, label %print_tuple_close906.i, !llvm.loop !8

print_tuple_single_comma905.i:                    ; preds = %print_list_value889.peel.i
  %putchar1273.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close906.i

print_tuple_close906.i:                           ; preds = %print_list_body882.i, %print_tuple_single_comma905.i, %print_tuple818.i
  %puts1274.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.122)
  br label %print_after822.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i.new
  %list_sum_next99412991303.i = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %list_sum_next994.i.3, %list_sum_body.i ]
  %list_sum_next13001302.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i.new ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %niter = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %niter.next.3, %list_sum_body.i ]
  %23 = sext i32 %list_sum_next99412991303.i to i64
  %list_value_ptr986.i = getelementptr inbounds double, ptr %list_value_base985.i, i64 %23
  %list_value991.i = load double, ptr %list_value_ptr986.i, align 8
  %list_sum_next.i = fadd double %list_sum_next13001302.i, %list_value991.i
  %list_sum_next994.i = or disjoint i32 %list_sum_next99412991303.i, 1
  %24 = sext i32 %list_sum_next994.i to i64
  %list_value_ptr986.i.1 = getelementptr inbounds double, ptr %list_value_base985.i, i64 %24
  %list_value991.i.1 = load double, ptr %list_value_ptr986.i.1, align 8
  %list_sum_next.i.1 = fadd double %list_sum_next.i, %list_value991.i.1
  %list_sum_next994.i.1 = or disjoint i32 %list_sum_next99412991303.i, 2
  %25 = sext i32 %list_sum_next994.i.1 to i64
  %list_value_ptr986.i.2 = getelementptr inbounds double, ptr %list_value_base985.i, i64 %25
  %list_value991.i.2 = load double, ptr %list_value_ptr986.i.2, align 8
  %list_sum_next.i.2 = fadd double %list_sum_next.i.1, %list_value991.i.2
  %list_sum_next994.i.2 = or disjoint i32 %list_sum_next99412991303.i, 3
  %26 = sext i32 %list_sum_next994.i.2 to i64
  %list_value_ptr986.i.3 = getelementptr inbounds double, ptr %list_value_base985.i, i64 %26
  %list_value991.i.3 = load double, ptr %list_value_ptr986.i.3, align 8
  %list_sum_next.i.3 = fadd double %list_sum_next.i.2, %list_value991.i.3
  %list_sum_next994.i.3 = add nuw i32 %list_sum_next99412991303.i, 4
  %niter.next.3 = add i32 %niter, 4
  %niter.ncmp.3.not = icmp eq i32 %niter.next.3, %unroll_iter
  br i1 %niter.ncmp.3.not, label %py_main.exit.loopexit.unr-lcssa, label %list_sum_body.i

py_main.exit.loopexit.unr-lcssa:                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next.i.lcssa.ph = phi double [ undef, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %list_sum_next99412991303.i.unr = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next994.i.3, %list_sum_body.i ]
  %list_sum_next13001302.i.unr = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %py_main.exit, label %list_sum_body.i.epil

list_sum_body.i.epil:                             ; preds = %py_main.exit.loopexit.unr-lcssa, %list_sum_body.i.epil
  %list_sum_next99412991303.i.epil = phi i32 [ %list_sum_next994.i.epil, %list_sum_body.i.epil ], [ %list_sum_next99412991303.i.unr, %py_main.exit.loopexit.unr-lcssa ]
  %list_sum_next13001302.i.epil = phi double [ %list_sum_next.i.epil, %list_sum_body.i.epil ], [ %list_sum_next13001302.i.unr, %py_main.exit.loopexit.unr-lcssa ]
  %epil.iter = phi i32 [ %epil.iter.next, %list_sum_body.i.epil ], [ 0, %py_main.exit.loopexit.unr-lcssa ]
  %27 = sext i32 %list_sum_next99412991303.i.epil to i64
  %list_value_ptr986.i.epil = getelementptr inbounds double, ptr %list_value_base985.i, i64 %27
  %list_value991.i.epil = load double, ptr %list_value_ptr986.i.epil, align 8
  %list_sum_next.i.epil = fadd double %list_sum_next13001302.i.epil, %list_value991.i.epil
  %list_sum_next994.i.epil = add nuw i32 %list_sum_next99412991303.i.epil, 1
  %epil.iter.next = add i32 %epil.iter, 1
  %epil.iter.cmp.not = icmp eq i32 %epil.iter.next, %xtraiter
  br i1 %epil.iter.cmp.not, label %py_main.exit, label %list_sum_body.i.epil, !llvm.loop !9

py_main.exit:                                     ; preds = %py_main.exit.loopexit.unr-lcssa, %list_sum_body.i.epil, %print_after822.i
  %list_sum_next1300.lcssa.i = phi double [ 0.000000e+00, %print_after822.i ], [ %list_sum_next.i.lcssa.ph, %py_main.exit.loopexit.unr-lcssa ], [ %list_sum_next.i.epil, %list_sum_body.i.epil ]
  %print_number_call1144.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.106, double %list_sum_next1300.lcssa.i)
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
!9 = distinct !{!9, !10}
!10 = !{!"llvm.loop.unroll.disable"}
