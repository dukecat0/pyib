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
@fmt_print.26 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.51 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.52 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str.67 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.68 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.70 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.71 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.73 = private unnamed_addr constant [2 x i8] c"]\00", align 1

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
  store ptr @str.71, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str.70, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 5, ptr %string_init_len_slot2, align 4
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
  %print_list_keep_going1071.not.i = icmp eq i32 %list_len229.i, 0
  br i1 %print_list_keep_going1071.not.i, label %print_list_after.i, label %print_list_value.peel.i

print_list_value.peel.i:                          ; preds = %list_grow_after180.i
  %list_value_base_slot_base231.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot232.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base231.peel.i, i64 %0
  %list_value_base233.peel.i = load ptr, ptr %list_value_base_slot232.peel.i, align 8
  %list_value.peel.i = load double, ptr %list_value_base233.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len229.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_list_body.i:                                ; preds = %print_list_value.peel.i, %print_list_body.i
  %storemerge1072.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_value.peel.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.51)
  %list_value_base_slot_base231.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot232.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base231.i, i64 %0
  %list_value_base233.i = load ptr, ptr %list_value_base_slot232.i, align 8
  %4 = sext i32 %storemerge1072.i to i64
  %list_value_ptr234.i = getelementptr inbounds double, ptr %list_value_base233.i, i64 %4
  %list_value.i = load double, ptr %list_value_ptr234.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value.i)
  %print_list_next.i = add nuw i32 %storemerge1072.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len229.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_value.peel.i, %list_grow_after180.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.73)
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
  switch i32 %list_tag319.i, label %print_number348.i [
    i32 1, label %print_bool342.i
    i32 5, label %print_list344.i
    i32 7, label %print_tuple345.i
    i32 6, label %print_dict346.i
    i32 4, label %print_string343.i
    i32 10, label %print_none347.i
  ]

print_bool342.i:                                  ; preds = %print_list_after.i
  %bool_true361.i = fcmp ueq double %list_value318.i, 0.000000e+00
  br i1 %bool_true361.i, label %print_false363.i, label %print_true362.i

print_string343.i:                                ; preds = %print_list_after.i
  %string_id366.i = fptoui double %list_value318.i to i32
  %string_ptrs_base367.i = load ptr, ptr @pyib_string_ptrs, align 8
  %6 = sext i32 %string_id366.i to i64
  %string_ptr_slot368.i = getelementptr inbounds ptr, ptr %string_ptrs_base367.i, i64 %6
  %string_ptr369.i = load ptr, ptr %string_ptr_slot368.i, align 8
  %puts1054.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr369.i)
  br label %print_after349.i

print_list344.i:                                  ; preds = %print_list_after.i
  %putchar1060.i = tail call i32 @putchar(i32 91)
  %list_len_id372.i = fptoui double %list_value318.i to i32
  %list_length_ptr_base373.i = load ptr, ptr @pyib_list_lengths, align 8
  %7 = sext i32 %list_len_id372.i to i64
  %list_length_ptr374.i = getelementptr inbounds i32, ptr %list_length_ptr_base373.i, i64 %7
  %list_len375.i = load i32, ptr %list_length_ptr374.i, align 4
  %print_list_keep_going3811075.not.i = icmp eq i32 %list_len375.i, 0
  br i1 %print_list_keep_going3811075.not.i, label %print_list_after379.i, label %print_list_value385.peel.i

print_list_value385.peel.i:                       ; preds = %print_list344.i
  %list_value_base_slot_base388.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot389.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base388.peel.i, i64 %7
  %list_value_base390.peel.i = load ptr, ptr %list_value_base_slot389.peel.i, align 8
  %list_value396.peel.i = load double, ptr %list_value_base390.peel.i, align 8
  %print_inline_number_call398.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value396.peel.i)
  %print_list_keep_going381.peel.not.i = icmp eq i32 %list_len375.i, 1
  br i1 %print_list_keep_going381.peel.not.i, label %print_list_after379.i, label %print_list_body378.i

print_tuple345.i:                                 ; preds = %print_list_after.i
  %putchar1056.i = tail call i32 @putchar(i32 40)
  %list_len_id403.i = fptoui double %list_value318.i to i32
  %list_length_ptr_base404.i = load ptr, ptr @pyib_list_lengths, align 8
  %8 = sext i32 %list_len_id403.i to i64
  %list_length_ptr405.i = getelementptr inbounds i32, ptr %list_length_ptr_base404.i, i64 %8
  %list_len406.i = load i32, ptr %list_length_ptr405.i, align 4
  %cond.i = icmp eq i32 %list_len406.i, 0
  br i1 %cond.i, label %print_tuple_close433.i, label %print_list_value416.peel.i

print_list_value416.peel.i:                       ; preds = %print_tuple345.i
  %list_value_base_slot_base419.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot420.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base419.peel.i, i64 %8
  %list_value_base421.peel.i = load ptr, ptr %list_value_base_slot420.peel.i, align 8
  %list_value427.peel.i = load double, ptr %list_value_base421.peel.i, align 8
  %print_inline_number_call429.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value427.peel.i)
  %cond1086.i = icmp eq i32 %list_len406.i, 1
  br i1 %cond1086.i, label %print_tuple_single_comma432.i, label %print_list_body409.i

print_dict346.i:                                  ; preds = %print_list_after.i
  %putchar1055.i = tail call i32 @putchar(i32 123)
  unreachable

print_none347.i:                                  ; preds = %print_list_after.i
  %puts1053.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after349.i

print_number348.i:                                ; preds = %print_list_after.i
  %print_number_call481.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double %list_value318.i)
  br label %print_after349.i

print_after349.i:                                 ; preds = %print_tuple_close433.i, %print_list_after379.i, %print_false363.i, %print_true362.i, %print_number348.i, %print_none347.i, %print_string343.i
  %putchar1065.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base535.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr536.i = getelementptr inbounds i32, ptr %list_length_ptr_base535.i, i64 %0
  %list_len537.i = load i32, ptr %list_length_ptr536.i, align 4
  %print_list_keep_going5431077.not.i = icmp eq i32 %list_len537.i, 0
  br i1 %print_list_keep_going5431077.not.i, label %print_list_after541.i, label %print_list_value547.peel.i

print_list_value547.peel.i:                       ; preds = %print_after349.i
  %list_value_base_slot_base550.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot551.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base550.peel.i, i64 %0
  %list_value_base552.peel.i = load ptr, ptr %list_value_base_slot551.peel.i, align 8
  %list_value558.peel.i = load double, ptr %list_value_base552.peel.i, align 8
  %print_inline_number_call560.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value558.peel.i)
  %print_list_keep_going543.peel.not.i = icmp eq i32 %list_len537.i, 1
  br i1 %print_list_keep_going543.peel.not.i, label %print_list_after541.i, label %print_list_body540.i

print_true362.i:                                  ; preds = %print_bool342.i
  %puts1064.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.71)
  br label %print_after349.i

print_false363.i:                                 ; preds = %print_bool342.i
  %puts1063.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.70)
  br label %print_after349.i

print_list_body378.i:                             ; preds = %print_list_value385.peel.i, %print_list_body378.i
  %storemerge10611076.i = phi i32 [ %print_list_next400.i, %print_list_body378.i ], [ 1, %print_list_value385.peel.i ]
  %print_list_comma_call386.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.51)
  %list_value_base_slot_base388.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot389.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base388.i, i64 %7
  %list_value_base390.i = load ptr, ptr %list_value_base_slot389.i, align 8
  %9 = sext i32 %storemerge10611076.i to i64
  %list_value_ptr391.i = getelementptr inbounds double, ptr %list_value_base390.i, i64 %9
  %list_value396.i = load double, ptr %list_value_ptr391.i, align 8
  %print_inline_number_call398.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value396.i)
  %print_list_next400.i = add nuw i32 %storemerge10611076.i, 1
  %print_list_keep_going381.i = icmp ult i32 %print_list_next400.i, %list_len375.i
  br i1 %print_list_keep_going381.i, label %print_list_body378.i, label %print_list_after379.i, !llvm.loop !2

print_list_after379.i:                            ; preds = %print_list_body378.i, %print_list_value385.peel.i, %print_list344.i
  %puts1062.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.73)
  br label %print_after349.i

print_list_body409.i:                             ; preds = %print_list_value416.peel.i, %print_list_body409.i
  %storemerge10571074.i = phi i32 [ %print_list_next431.i, %print_list_body409.i ], [ 1, %print_list_value416.peel.i ]
  %print_list_comma_call417.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.51)
  %list_value_base_slot_base419.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot420.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base419.i, i64 %8
  %list_value_base421.i = load ptr, ptr %list_value_base_slot420.i, align 8
  %10 = sext i32 %storemerge10571074.i to i64
  %list_value_ptr422.i = getelementptr inbounds double, ptr %list_value_base421.i, i64 %10
  %list_value427.i = load double, ptr %list_value_ptr422.i, align 8
  %print_inline_number_call429.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value427.i)
  %print_list_next431.i = add nuw i32 %storemerge10571074.i, 1
  %print_list_keep_going412.i = icmp ult i32 %print_list_next431.i, %list_len406.i
  br i1 %print_list_keep_going412.i, label %print_list_body409.i, label %print_tuple_close433.i, !llvm.loop !3

print_tuple_single_comma432.i:                    ; preds = %print_list_value416.peel.i
  %putchar1058.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close433.i

print_tuple_close433.i:                           ; preds = %print_list_body409.i, %print_tuple_single_comma432.i, %print_tuple345.i
  %puts1059.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after349.i

print_list_body540.i:                             ; preds = %print_list_value547.peel.i, %print_list_body540.i
  %storemerge10661078.i = phi i32 [ %print_list_next562.i, %print_list_body540.i ], [ 1, %print_list_value547.peel.i ]
  %print_list_comma_call548.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.51)
  %list_value_base_slot_base550.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot551.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base550.i, i64 %0
  %list_value_base552.i = load ptr, ptr %list_value_base_slot551.i, align 8
  %11 = sext i32 %storemerge10661078.i to i64
  %list_value_ptr553.i = getelementptr inbounds double, ptr %list_value_base552.i, i64 %11
  %list_value558.i = load double, ptr %list_value_ptr553.i, align 8
  %print_inline_number_call560.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value558.i)
  %print_list_next562.i = add nuw i32 %storemerge10661078.i, 1
  %print_list_keep_going543.i = icmp ult i32 %print_list_next562.i, %list_len537.i
  br i1 %print_list_keep_going543.i, label %print_list_body540.i, label %print_list_after541.i, !llvm.loop !4

print_list_after541.i:                            ; preds = %print_list_body540.i, %print_list_value547.peel.i, %print_after349.i
  %puts1067.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.73)
  %list_length_ptr_base687.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr688.i = getelementptr inbounds i32, ptr %list_length_ptr_base687.i, i64 %0
  %list_len689.i = load i32, ptr %list_length_ptr688.i, align 4
  %list_capacity_ptr_base691.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr692.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base691.i, i64 %0
  %list_capacity693.i = load i32, ptr %list_capacity_ptr692.i, align 4
  %list_needs_growth694.not.i = icmp ult i32 %list_len689.i, %list_capacity693.i
  br i1 %list_needs_growth694.not.i, label %list_grow_after696.i, label %list_grow695.i

list_grow695.i:                                   ; preds = %print_list_after541.i
  %list_capacity_doubled697.i = shl i32 %list_capacity693.i, 1
  %list_required_capacity698.i = add i32 %list_len689.i, 1
  %list_new_capacity700.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled697.i, i32 %list_required_capacity698.i)
  %list_value_bytes701.i = shl i32 %list_new_capacity700.i, 3
  %list_tag_bytes702.i = shl i32 %list_new_capacity700.i, 2
  %list_value_base_slot_base703.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot704.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base703.i, i64 %0
  %list_tag_base_slot_base705.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot706.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base705.i, i64 %0
  %old_list_values707.i = load ptr, ptr %list_value_base_slot704.i, align 8
  %old_list_tags708.i = load ptr, ptr %list_tag_base_slot706.i, align 8
  %new_list_values709.i = tail call ptr @realloc(ptr %old_list_values707.i, i32 %list_value_bytes701.i)
  %new_list_tags710.i = tail call ptr @realloc(ptr %old_list_tags708.i, i32 %list_tag_bytes702.i)
  store ptr %new_list_values709.i, ptr %list_value_base_slot704.i, align 8
  store ptr %new_list_tags710.i, ptr %list_tag_base_slot706.i, align 8
  store i32 %list_new_capacity700.i, ptr %list_capacity_ptr692.i, align 4
  br label %list_grow_after696.i

list_grow_after696.i:                             ; preds = %list_grow695.i, %print_list_after541.i
  %list_value_base_slot_base712.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot713.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base712.i, i64 %0
  %list_value_base714.i = load ptr, ptr %list_value_base_slot713.i, align 8
  %12 = sext i32 %list_len689.i to i64
  %list_value_ptr715.i = getelementptr inbounds double, ptr %list_value_base714.i, i64 %12
  %list_tag_base_slot_base716.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot717.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base716.i, i64 %0
  %list_tag_base718.i = load ptr, ptr %list_tag_base_slot717.i, align 8
  %list_tag_ptr719.i = getelementptr inbounds i32, ptr %list_tag_base718.i, i64 %12
  store double 7.000000e+00, ptr %list_value_ptr715.i, align 8
  store i32 0, ptr %list_tag_ptr719.i, align 4
  %list_len_inc720.i = add i32 %list_len689.i, 1
  store i32 %list_len_inc720.i, ptr %list_length_ptr688.i, align 4
  %list_length_ptr_base764.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr765.i = getelementptr inbounds i32, ptr %list_length_ptr_base764.i, i64 %0
  %list_len766.i = load i32, ptr %list_length_ptr765.i, align 4
  %list_capacity_ptr_base768.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr769.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base768.i, i64 %0
  %list_capacity770.i = load i32, ptr %list_capacity_ptr769.i, align 4
  %list_needs_growth771.not.i = icmp ult i32 %list_len766.i, %list_capacity770.i
  br i1 %list_needs_growth771.not.i, label %list_grow_after773.i, label %list_grow772.i

list_grow772.i:                                   ; preds = %list_grow_after696.i
  %list_capacity_doubled774.i = shl i32 %list_capacity770.i, 1
  %list_required_capacity775.i = add i32 %list_len766.i, 1
  %list_new_capacity777.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled774.i, i32 %list_required_capacity775.i)
  %list_value_bytes778.i = shl i32 %list_new_capacity777.i, 3
  %list_tag_bytes779.i = shl i32 %list_new_capacity777.i, 2
  %old_list_values784.i = load ptr, ptr %list_value_base_slot713.i, align 8
  %old_list_tags785.i = load ptr, ptr %list_tag_base_slot717.i, align 8
  %new_list_values786.i = tail call ptr @realloc(ptr %old_list_values784.i, i32 %list_value_bytes778.i)
  %new_list_tags787.i = tail call ptr @realloc(ptr %old_list_tags785.i, i32 %list_tag_bytes779.i)
  store ptr %new_list_values786.i, ptr %list_value_base_slot713.i, align 8
  store ptr %new_list_tags787.i, ptr %list_tag_base_slot717.i, align 8
  store i32 %list_new_capacity777.i, ptr %list_capacity_ptr769.i, align 4
  br label %list_grow_after773.i

list_grow_after773.i:                             ; preds = %list_grow772.i, %list_grow_after696.i
  %list_value_base_slot_base789.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot790.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base789.i, i64 %0
  %list_value_base791.i = load ptr, ptr %list_value_base_slot790.i, align 8
  %13 = sext i32 %list_len766.i to i64
  %list_value_ptr792.i = getelementptr inbounds double, ptr %list_value_base791.i, i64 %13
  %list_tag_base_slot_base793.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot794.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base793.i, i64 %0
  %list_tag_base795.i = load ptr, ptr %list_tag_base_slot794.i, align 8
  %list_tag_ptr796.i = getelementptr inbounds i32, ptr %list_tag_base795.i, i64 %13
  store double 8.000000e+00, ptr %list_value_ptr792.i, align 8
  store i32 0, ptr %list_tag_ptr796.i, align 4
  %list_len_inc797.i = add i32 %list_len766.i, 1
  store i32 %list_len_inc797.i, ptr %list_length_ptr765.i, align 4
  %putchar1068.i = tail call i32 @putchar(i32 91)
  %list_length_ptr_base851.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr852.i = getelementptr inbounds i32, ptr %list_length_ptr_base851.i, i64 %0
  %list_len853.i = load i32, ptr %list_length_ptr852.i, align 4
  %print_list_keep_going8591079.not.i = icmp eq i32 %list_len853.i, 0
  br i1 %print_list_keep_going8591079.not.i, label %py_main.exit, label %print_list_value863.peel.i

print_list_value863.peel.i:                       ; preds = %list_grow_after773.i
  %list_value_base_slot_base866.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot867.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base866.peel.i, i64 %0
  %list_value_base868.peel.i = load ptr, ptr %list_value_base_slot867.peel.i, align 8
  %list_value874.peel.i = load double, ptr %list_value_base868.peel.i, align 8
  %print_inline_number_call876.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value874.peel.i)
  %print_list_keep_going859.peel.not.i = icmp eq i32 %list_len853.i, 1
  br i1 %print_list_keep_going859.peel.not.i, label %py_main.exit, label %print_list_body856.i

print_list_body856.i:                             ; preds = %print_list_value863.peel.i, %print_list_body856.i
  %storemerge10691080.i = phi i32 [ %print_list_next878.i, %print_list_body856.i ], [ 1, %print_list_value863.peel.i ]
  %print_list_comma_call864.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.51)
  %list_value_base_slot_base866.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot867.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base866.i, i64 %0
  %list_value_base868.i = load ptr, ptr %list_value_base_slot867.i, align 8
  %14 = sext i32 %storemerge10691080.i to i64
  %list_value_ptr869.i = getelementptr inbounds double, ptr %list_value_base868.i, i64 %14
  %list_value874.i = load double, ptr %list_value_ptr869.i, align 8
  %print_inline_number_call876.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value874.i)
  %print_list_next878.i = add nuw i32 %storemerge10691080.i, 1
  %print_list_keep_going859.i = icmp ult i32 %print_list_next878.i, %list_len853.i
  br i1 %print_list_keep_going859.i, label %print_list_body856.i, label %py_main.exit, !llvm.loop !5

py_main.exit:                                     ; preds = %print_list_body856.i, %list_grow_after773.i, %print_list_value863.peel.i
  %puts1070.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.73)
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
