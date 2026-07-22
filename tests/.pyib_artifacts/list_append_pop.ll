; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@fmt_print.24 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.46 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.47 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str.61 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.63 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.64 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.66 = private unnamed_addr constant [2 x i8] c"]\00", align 1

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
  %list_length_ptr_base39.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr40.i = getelementptr inbounds i32, ptr %list_length_ptr_base39.i, i64 %0
  %list_len.i = load i32, ptr %list_length_ptr40.i, align 4
  %list_capacity_ptr_base41.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr42.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base41.i, i64 %0
  %list_capacity.i = load i32, ptr %list_capacity_ptr42.i, align 4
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
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr42.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %list_table_grow_after.i
  %list_value_base_slot_base47.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot48.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base47.i, i64 %0
  %list_value_base.i = load ptr, ptr %list_value_base_slot48.i, align 8
  %1 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %1
  %list_tag_base_slot_base49.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot50.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base49.i, i64 %0
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot50.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %1
  store double 1.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr40.i, align 4
  %list_length_ptr_base94.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr95.i = getelementptr inbounds i32, ptr %list_length_ptr_base94.i, i64 %0
  %list_len96.i = load i32, ptr %list_length_ptr95.i, align 4
  %list_capacity_ptr_base98.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr99.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base98.i, i64 %0
  %list_capacity100.i = load i32, ptr %list_capacity_ptr99.i, align 4
  %list_needs_growth101.not.i = icmp ult i32 %list_len96.i, %list_capacity100.i
  br i1 %list_needs_growth101.not.i, label %list_grow_after103.i, label %list_grow102.i

list_grow102.i:                                   ; preds = %list_grow_after.i
  %list_capacity_doubled104.i = shl i32 %list_capacity100.i, 1
  %list_required_capacity105.i = add i32 %list_len96.i, 1
  %list_new_capacity107.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled104.i, i32 %list_required_capacity105.i)
  %list_value_bytes108.i = shl i32 %list_new_capacity107.i, 3
  %list_tag_bytes109.i = shl i32 %list_new_capacity107.i, 2
  %old_list_values114.i = load ptr, ptr %list_value_base_slot48.i, align 8
  %old_list_tags115.i = load ptr, ptr %list_tag_base_slot50.i, align 8
  %new_list_values116.i = tail call ptr @realloc(ptr %old_list_values114.i, i32 %list_value_bytes108.i)
  %new_list_tags117.i = tail call ptr @realloc(ptr %old_list_tags115.i, i32 %list_tag_bytes109.i)
  store ptr %new_list_values116.i, ptr %list_value_base_slot48.i, align 8
  store ptr %new_list_tags117.i, ptr %list_tag_base_slot50.i, align 8
  store i32 %list_new_capacity107.i, ptr %list_capacity_ptr99.i, align 4
  br label %list_grow_after103.i

list_grow_after103.i:                             ; preds = %list_grow102.i, %list_grow_after.i
  %list_value_base_slot_base119.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot120.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base119.i, i64 %0
  %list_value_base121.i = load ptr, ptr %list_value_base_slot120.i, align 8
  %2 = sext i32 %list_len96.i to i64
  %list_value_ptr122.i = getelementptr inbounds double, ptr %list_value_base121.i, i64 %2
  %list_tag_base_slot_base123.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot124.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base123.i, i64 %0
  %list_tag_base125.i = load ptr, ptr %list_tag_base_slot124.i, align 8
  %list_tag_ptr126.i = getelementptr inbounds i32, ptr %list_tag_base125.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr122.i, align 8
  store i32 0, ptr %list_tag_ptr126.i, align 4
  %list_len_inc127.i = add i32 %list_len96.i, 1
  store i32 %list_len_inc127.i, ptr %list_length_ptr95.i, align 4
  %list_length_ptr_base171.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr172.i = getelementptr inbounds i32, ptr %list_length_ptr_base171.i, i64 %0
  %list_len173.i = load i32, ptr %list_length_ptr172.i, align 4
  %list_capacity_ptr_base175.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr176.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base175.i, i64 %0
  %list_capacity177.i = load i32, ptr %list_capacity_ptr176.i, align 4
  %list_needs_growth178.not.i = icmp ult i32 %list_len173.i, %list_capacity177.i
  br i1 %list_needs_growth178.not.i, label %list_grow_after180.i, label %list_grow179.i

list_grow179.i:                                   ; preds = %list_grow_after103.i
  %list_capacity_doubled181.i = shl i32 %list_capacity177.i, 1
  %list_required_capacity182.i = add i32 %list_len173.i, 1
  %list_new_capacity184.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled181.i, i32 %list_required_capacity182.i)
  %list_value_bytes185.i = shl i32 %list_new_capacity184.i, 3
  %list_tag_bytes186.i = shl i32 %list_new_capacity184.i, 2
  %old_list_values191.i = load ptr, ptr %list_value_base_slot120.i, align 8
  %old_list_tags192.i = load ptr, ptr %list_tag_base_slot124.i, align 8
  %new_list_values193.i = tail call ptr @realloc(ptr %old_list_values191.i, i32 %list_value_bytes185.i)
  %new_list_tags194.i = tail call ptr @realloc(ptr %old_list_tags192.i, i32 %list_tag_bytes186.i)
  store ptr %new_list_values193.i, ptr %list_value_base_slot120.i, align 8
  store ptr %new_list_tags194.i, ptr %list_tag_base_slot124.i, align 8
  store i32 %list_new_capacity184.i, ptr %list_capacity_ptr176.i, align 4
  br label %list_grow_after180.i

list_grow_after180.i:                             ; preds = %list_grow179.i, %list_grow_after103.i
  %list_value_base_slot_base196.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot197.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base196.i, i64 %0
  %list_value_base198.i = load ptr, ptr %list_value_base_slot197.i, align 8
  %3 = sext i32 %list_len173.i to i64
  %list_value_ptr199.i = getelementptr inbounds double, ptr %list_value_base198.i, i64 %3
  %list_tag_base_slot_base200.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot201.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base200.i, i64 %0
  %list_tag_base202.i = load ptr, ptr %list_tag_base_slot201.i, align 8
  %list_tag_ptr203.i = getelementptr inbounds i32, ptr %list_tag_base202.i, i64 %3
  store double 3.000000e+00, ptr %list_value_ptr199.i, align 8
  store i32 0, ptr %list_tag_ptr203.i, align 4
  %list_len_inc204.i = add i32 %list_len173.i, 1
  store i32 %list_len_inc204.i, ptr %list_length_ptr172.i, align 4
  %putchar.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base227.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr228.i = getelementptr inbounds i32, ptr %list_length_ptr_base227.i, i64 %0
  %list_len229.i = load i32, ptr %list_length_ptr228.i, align 4
  %print_list_keep_going1048.not.i = icmp eq i32 %list_len229.i, 0
  br i1 %print_list_keep_going1048.not.i, label %print_list_after.i, label %print_list_value.peel.i

print_list_value.peel.i:                          ; preds = %list_grow_after180.i
  %list_value_base_slot_base231.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot232.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base231.peel.i, i64 %0
  %list_value_base233.peel.i = load ptr, ptr %list_value_base_slot232.peel.i, align 8
  %list_value.peel.i = load double, ptr %list_value_base233.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len229.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_list_body.i:                                ; preds = %print_list_value.peel.i, %print_list_body.i
  %storemerge1049.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_value.peel.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.46)
  %list_value_base_slot_base231.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot232.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base231.i, i64 %0
  %list_value_base233.i = load ptr, ptr %list_value_base_slot232.i, align 8
  %4 = sext i32 %storemerge1049.i to i64
  %list_value_ptr234.i = getelementptr inbounds double, ptr %list_value_base233.i, i64 %4
  %list_value.i = load double, ptr %list_value_ptr234.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value.i)
  %print_list_next.i = add nuw i32 %storemerge1049.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len229.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_value.peel.i, %list_grow_after180.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  %list_length_ptr_base306.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr307.i = getelementptr inbounds i32, ptr %list_length_ptr_base306.i, i64 %0
  %list_len308.i = load i32, ptr %list_length_ptr307.i, align 4
  %pop_index.i = add i32 %list_len308.i, -1
  %list_value_base_slot_base310.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot311.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base310.i, i64 %0
  %list_value_base312.i = load ptr, ptr %list_value_base_slot311.i, align 8
  %5 = sext i32 %pop_index.i to i64
  %list_value_ptr313.i = getelementptr inbounds double, ptr %list_value_base312.i, i64 %5
  %list_tag_base_slot_base314.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot315.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base314.i, i64 %0
  %list_tag_base316.i = load ptr, ptr %list_tag_base_slot315.i, align 8
  %list_tag_ptr317.i = getelementptr inbounds i32, ptr %list_tag_base316.i, i64 %5
  %list_value318.i = load double, ptr %list_value_ptr313.i, align 8
  %list_tag319.i = load i32, ptr %list_tag_ptr317.i, align 4
  store i32 %pop_index.i, ptr %list_length_ptr307.i, align 4
  switch i32 %list_tag319.i, label %print_number347.i [
    i32 1, label %print_bool342.i
    i32 5, label %print_list344.i
    i32 7, label %print_tuple345.i
    i32 6, label %print_dict346.i
    i32 4, label %print_after348.i
  ]

print_bool342.i:                                  ; preds = %print_list_after.i
  %bool_true358.i = fcmp ueq double %list_value318.i, 0.000000e+00
  br i1 %bool_true358.i, label %print_false360.i, label %print_true359.i

print_list344.i:                                  ; preds = %print_list_after.i
  %putchar1037.i = tail call i32 @putchar(i32 91)
  %list_len_id366.i = fptoui double %list_value318.i to i32
  %list_length_ptr_base367.i = load ptr, ptr @pyib_list_lengths, align 8
  %6 = sext i32 %list_len_id366.i to i64
  %list_length_ptr368.i = getelementptr inbounds i32, ptr %list_length_ptr_base367.i, i64 %6
  %list_len369.i = load i32, ptr %list_length_ptr368.i, align 4
  %print_list_keep_going3751052.not.i = icmp eq i32 %list_len369.i, 0
  br i1 %print_list_keep_going3751052.not.i, label %print_list_after373.i, label %print_list_value379.peel.i

print_list_value379.peel.i:                       ; preds = %print_list344.i
  %list_value_base_slot_base382.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot383.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base382.peel.i, i64 %6
  %list_value_base384.peel.i = load ptr, ptr %list_value_base_slot383.peel.i, align 8
  %list_value390.peel.i = load double, ptr %list_value_base384.peel.i, align 8
  %print_inline_number_call392.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value390.peel.i)
  %print_list_keep_going375.peel.not.i = icmp eq i32 %list_len369.i, 1
  br i1 %print_list_keep_going375.peel.not.i, label %print_list_after373.i, label %print_list_body372.i

print_tuple345.i:                                 ; preds = %print_list_after.i
  %putchar1033.i = tail call i32 @putchar(i32 40)
  %list_len_id397.i = fptoui double %list_value318.i to i32
  %list_length_ptr_base398.i = load ptr, ptr @pyib_list_lengths, align 8
  %7 = sext i32 %list_len_id397.i to i64
  %list_length_ptr399.i = getelementptr inbounds i32, ptr %list_length_ptr_base398.i, i64 %7
  %list_len400.i = load i32, ptr %list_length_ptr399.i, align 4
  %cond.i = icmp eq i32 %list_len400.i, 0
  br i1 %cond.i, label %print_tuple_close427.i, label %print_list_value410.peel.i

print_list_value410.peel.i:                       ; preds = %print_tuple345.i
  %list_value_base_slot_base413.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot414.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base413.peel.i, i64 %7
  %list_value_base415.peel.i = load ptr, ptr %list_value_base_slot414.peel.i, align 8
  %list_value421.peel.i = load double, ptr %list_value_base415.peel.i, align 8
  %print_inline_number_call423.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value421.peel.i)
  %cond1063.i = icmp eq i32 %list_len400.i, 1
  br i1 %cond1063.i, label %print_tuple_single_comma426.i, label %print_list_body403.i

print_dict346.i:                                  ; preds = %print_list_after.i
  %putchar1032.i = tail call i32 @putchar(i32 123)
  unreachable

print_number347.i:                                ; preds = %print_list_after.i
  %print_number_call474.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.24, double %list_value318.i)
  br label %print_after348.i

print_after348.i:                                 ; preds = %print_tuple_close427.i, %print_list_after373.i, %print_false360.i, %print_true359.i, %print_number347.i, %print_list_after.i
  %putchar1042.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base522.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr523.i = getelementptr inbounds i32, ptr %list_length_ptr_base522.i, i64 %0
  %list_len524.i = load i32, ptr %list_length_ptr523.i, align 4
  %print_list_keep_going5301054.not.i = icmp eq i32 %list_len524.i, 0
  br i1 %print_list_keep_going5301054.not.i, label %print_list_after528.i, label %print_list_value534.peel.i

print_list_value534.peel.i:                       ; preds = %print_after348.i
  %list_value_base_slot_base537.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot538.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base537.peel.i, i64 %0
  %list_value_base539.peel.i = load ptr, ptr %list_value_base_slot538.peel.i, align 8
  %list_value545.peel.i = load double, ptr %list_value_base539.peel.i, align 8
  %print_inline_number_call547.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value545.peel.i)
  %print_list_keep_going530.peel.not.i = icmp eq i32 %list_len524.i, 1
  br i1 %print_list_keep_going530.peel.not.i, label %print_list_after528.i, label %print_list_body527.i

print_true359.i:                                  ; preds = %print_bool342.i
  %puts1041.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.64)
  br label %print_after348.i

print_false360.i:                                 ; preds = %print_bool342.i
  %puts1040.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.63)
  br label %print_after348.i

print_list_body372.i:                             ; preds = %print_list_value379.peel.i, %print_list_body372.i
  %storemerge10381053.i = phi i32 [ %print_list_next394.i, %print_list_body372.i ], [ 1, %print_list_value379.peel.i ]
  %print_list_comma_call380.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.46)
  %list_value_base_slot_base382.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot383.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base382.i, i64 %6
  %list_value_base384.i = load ptr, ptr %list_value_base_slot383.i, align 8
  %8 = sext i32 %storemerge10381053.i to i64
  %list_value_ptr385.i = getelementptr inbounds double, ptr %list_value_base384.i, i64 %8
  %list_value390.i = load double, ptr %list_value_ptr385.i, align 8
  %print_inline_number_call392.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value390.i)
  %print_list_next394.i = add nuw i32 %storemerge10381053.i, 1
  %print_list_keep_going375.i = icmp ult i32 %print_list_next394.i, %list_len369.i
  br i1 %print_list_keep_going375.i, label %print_list_body372.i, label %print_list_after373.i, !llvm.loop !2

print_list_after373.i:                            ; preds = %print_list_body372.i, %print_list_value379.peel.i, %print_list344.i
  %puts1039.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after348.i

print_list_body403.i:                             ; preds = %print_list_value410.peel.i, %print_list_body403.i
  %storemerge10341051.i = phi i32 [ %print_list_next425.i, %print_list_body403.i ], [ 1, %print_list_value410.peel.i ]
  %print_list_comma_call411.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.46)
  %list_value_base_slot_base413.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot414.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base413.i, i64 %7
  %list_value_base415.i = load ptr, ptr %list_value_base_slot414.i, align 8
  %9 = sext i32 %storemerge10341051.i to i64
  %list_value_ptr416.i = getelementptr inbounds double, ptr %list_value_base415.i, i64 %9
  %list_value421.i = load double, ptr %list_value_ptr416.i, align 8
  %print_inline_number_call423.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value421.i)
  %print_list_next425.i = add nuw i32 %storemerge10341051.i, 1
  %print_list_keep_going406.i = icmp ult i32 %print_list_next425.i, %list_len400.i
  br i1 %print_list_keep_going406.i, label %print_list_body403.i, label %print_tuple_close427.i, !llvm.loop !3

print_tuple_single_comma426.i:                    ; preds = %print_list_value410.peel.i
  %putchar1035.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close427.i

print_tuple_close427.i:                           ; preds = %print_list_body403.i, %print_tuple_single_comma426.i, %print_tuple345.i
  %puts1036.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.61)
  br label %print_after348.i

print_list_body527.i:                             ; preds = %print_list_value534.peel.i, %print_list_body527.i
  %storemerge10431055.i = phi i32 [ %print_list_next549.i, %print_list_body527.i ], [ 1, %print_list_value534.peel.i ]
  %print_list_comma_call535.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.46)
  %list_value_base_slot_base537.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot538.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base537.i, i64 %0
  %list_value_base539.i = load ptr, ptr %list_value_base_slot538.i, align 8
  %10 = sext i32 %storemerge10431055.i to i64
  %list_value_ptr540.i = getelementptr inbounds double, ptr %list_value_base539.i, i64 %10
  %list_value545.i = load double, ptr %list_value_ptr540.i, align 8
  %print_inline_number_call547.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value545.i)
  %print_list_next549.i = add nuw i32 %storemerge10431055.i, 1
  %print_list_keep_going530.i = icmp ult i32 %print_list_next549.i, %list_len524.i
  br i1 %print_list_keep_going530.i, label %print_list_body527.i, label %print_list_after528.i, !llvm.loop !4

print_list_after528.i:                            ; preds = %print_list_body527.i, %print_list_value534.peel.i, %print_after348.i
  %puts1044.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  %list_length_ptr_base673.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr674.i = getelementptr inbounds i32, ptr %list_length_ptr_base673.i, i64 %0
  %list_len675.i = load i32, ptr %list_length_ptr674.i, align 4
  %list_capacity_ptr_base677.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr678.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base677.i, i64 %0
  %list_capacity679.i = load i32, ptr %list_capacity_ptr678.i, align 4
  %list_needs_growth680.not.i = icmp ult i32 %list_len675.i, %list_capacity679.i
  br i1 %list_needs_growth680.not.i, label %list_grow_after682.i, label %list_grow681.i

list_grow681.i:                                   ; preds = %print_list_after528.i
  %list_capacity_doubled683.i = shl i32 %list_capacity679.i, 1
  %list_required_capacity684.i = add i32 %list_len675.i, 1
  %list_new_capacity686.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled683.i, i32 %list_required_capacity684.i)
  %list_value_bytes687.i = shl i32 %list_new_capacity686.i, 3
  %list_tag_bytes688.i = shl i32 %list_new_capacity686.i, 2
  %list_value_base_slot_base689.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot690.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base689.i, i64 %0
  %list_tag_base_slot_base691.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot692.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base691.i, i64 %0
  %old_list_values693.i = load ptr, ptr %list_value_base_slot690.i, align 8
  %old_list_tags694.i = load ptr, ptr %list_tag_base_slot692.i, align 8
  %new_list_values695.i = tail call ptr @realloc(ptr %old_list_values693.i, i32 %list_value_bytes687.i)
  %new_list_tags696.i = tail call ptr @realloc(ptr %old_list_tags694.i, i32 %list_tag_bytes688.i)
  store ptr %new_list_values695.i, ptr %list_value_base_slot690.i, align 8
  store ptr %new_list_tags696.i, ptr %list_tag_base_slot692.i, align 8
  store i32 %list_new_capacity686.i, ptr %list_capacity_ptr678.i, align 4
  br label %list_grow_after682.i

list_grow_after682.i:                             ; preds = %list_grow681.i, %print_list_after528.i
  %list_value_base_slot_base698.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot699.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base698.i, i64 %0
  %list_value_base700.i = load ptr, ptr %list_value_base_slot699.i, align 8
  %11 = sext i32 %list_len675.i to i64
  %list_value_ptr701.i = getelementptr inbounds double, ptr %list_value_base700.i, i64 %11
  %list_tag_base_slot_base702.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot703.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base702.i, i64 %0
  %list_tag_base704.i = load ptr, ptr %list_tag_base_slot703.i, align 8
  %list_tag_ptr705.i = getelementptr inbounds i32, ptr %list_tag_base704.i, i64 %11
  store double 7.000000e+00, ptr %list_value_ptr701.i, align 8
  store i32 0, ptr %list_tag_ptr705.i, align 4
  %list_len_inc706.i = add i32 %list_len675.i, 1
  store i32 %list_len_inc706.i, ptr %list_length_ptr674.i, align 4
  %list_length_ptr_base750.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr751.i = getelementptr inbounds i32, ptr %list_length_ptr_base750.i, i64 %0
  %list_len752.i = load i32, ptr %list_length_ptr751.i, align 4
  %list_capacity_ptr_base754.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr755.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base754.i, i64 %0
  %list_capacity756.i = load i32, ptr %list_capacity_ptr755.i, align 4
  %list_needs_growth757.not.i = icmp ult i32 %list_len752.i, %list_capacity756.i
  br i1 %list_needs_growth757.not.i, label %list_grow_after759.i, label %list_grow758.i

list_grow758.i:                                   ; preds = %list_grow_after682.i
  %list_capacity_doubled760.i = shl i32 %list_capacity756.i, 1
  %list_required_capacity761.i = add i32 %list_len752.i, 1
  %list_new_capacity763.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled760.i, i32 %list_required_capacity761.i)
  %list_value_bytes764.i = shl i32 %list_new_capacity763.i, 3
  %list_tag_bytes765.i = shl i32 %list_new_capacity763.i, 2
  %old_list_values770.i = load ptr, ptr %list_value_base_slot699.i, align 8
  %old_list_tags771.i = load ptr, ptr %list_tag_base_slot703.i, align 8
  %new_list_values772.i = tail call ptr @realloc(ptr %old_list_values770.i, i32 %list_value_bytes764.i)
  %new_list_tags773.i = tail call ptr @realloc(ptr %old_list_tags771.i, i32 %list_tag_bytes765.i)
  store ptr %new_list_values772.i, ptr %list_value_base_slot699.i, align 8
  store ptr %new_list_tags773.i, ptr %list_tag_base_slot703.i, align 8
  store i32 %list_new_capacity763.i, ptr %list_capacity_ptr755.i, align 4
  br label %list_grow_after759.i

list_grow_after759.i:                             ; preds = %list_grow758.i, %list_grow_after682.i
  %list_value_base_slot_base775.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot776.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base775.i, i64 %0
  %list_value_base777.i = load ptr, ptr %list_value_base_slot776.i, align 8
  %12 = sext i32 %list_len752.i to i64
  %list_value_ptr778.i = getelementptr inbounds double, ptr %list_value_base777.i, i64 %12
  %list_tag_base_slot_base779.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot780.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base779.i, i64 %0
  %list_tag_base781.i = load ptr, ptr %list_tag_base_slot780.i, align 8
  %list_tag_ptr782.i = getelementptr inbounds i32, ptr %list_tag_base781.i, i64 %12
  store double 8.000000e+00, ptr %list_value_ptr778.i, align 8
  store i32 0, ptr %list_tag_ptr782.i, align 4
  %list_len_inc783.i = add i32 %list_len752.i, 1
  store i32 %list_len_inc783.i, ptr %list_length_ptr751.i, align 4
  %putchar1045.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base831.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr832.i = getelementptr inbounds i32, ptr %list_length_ptr_base831.i, i64 %0
  %list_len833.i = load i32, ptr %list_length_ptr832.i, align 4
  %print_list_keep_going8391056.not.i = icmp eq i32 %list_len833.i, 0
  br i1 %print_list_keep_going8391056.not.i, label %py_main.exit, label %print_list_value843.peel.i

print_list_value843.peel.i:                       ; preds = %list_grow_after759.i
  %list_value_base_slot_base846.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot847.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base846.peel.i, i64 %0
  %list_value_base848.peel.i = load ptr, ptr %list_value_base_slot847.peel.i, align 8
  %list_value854.peel.i = load double, ptr %list_value_base848.peel.i, align 8
  %print_inline_number_call856.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value854.peel.i)
  %print_list_keep_going839.peel.not.i = icmp eq i32 %list_len833.i, 1
  br i1 %print_list_keep_going839.peel.not.i, label %py_main.exit, label %print_list_body836.i

print_list_body836.i:                             ; preds = %print_list_value843.peel.i, %print_list_body836.i
  %storemerge10461057.i = phi i32 [ %print_list_next858.i, %print_list_body836.i ], [ 1, %print_list_value843.peel.i ]
  %print_list_comma_call844.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.46)
  %list_value_base_slot_base846.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot847.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base846.i, i64 %0
  %list_value_base848.i = load ptr, ptr %list_value_base_slot847.i, align 8
  %13 = sext i32 %storemerge10461057.i to i64
  %list_value_ptr849.i = getelementptr inbounds double, ptr %list_value_base848.i, i64 %13
  %list_value854.i = load double, ptr %list_value_ptr849.i, align 8
  %print_inline_number_call856.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.47, double %list_value854.i)
  %print_list_next858.i = add nuw i32 %storemerge10461057.i, 1
  %print_list_keep_going839.i = icmp ult i32 %print_list_next858.i, %list_len833.i
  br i1 %print_list_keep_going839.i, label %print_list_body836.i, label %py_main.exit, !llvm.loop !5

py_main.exit:                                     ; preds = %print_list_body836.i, %list_grow_after759.i, %print_list_value843.peel.i
  %puts1047.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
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
