; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@pyib_next_string_id = internal unnamed_addr global i32 0
@pyib_string_table_capacity = internal unnamed_addr global i32 0
@num_str_fmt.282 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.302 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [17 x i8] c"already a string\00", align 1
@str_data_1 = private unnamed_addr constant [9 x i8] c"value = \00", align 1
@str_data_2 = private unnamed_addr constant [6 x i8] c" and \00", align 1
@str_data_3 = private unnamed_addr constant [3 x i8] c"n=\00", align 1
@str_data_4 = private unnamed_addr constant [13 x i8] c" doubled is \00", align 1
@str_data_5 = private unnamed_addr constant [7 x i8] c"widget\00", align 1
@str_data_6 = private unnamed_addr constant [3 x i8] c": \00", align 1
@str_data_7 = private unnamed_addr constant [7 x i8] c"sum = \00", align 1
@str_data_8 = private unnamed_addr constant [13 x i8] c", product = \00", align 1
@str_data_9 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@str_data_10 = private unnamed_addr constant [4 x i8] c"abc\00", align 1
@str_data_11 = private unnamed_addr constant [4 x i8] c"end\00", align 1
@str_data_12 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_13 = private unnamed_addr constant [6 x i8] c"False\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

declare i32 @snprintf(ptr, i32, ptr, ...) local_unnamed_addr

declare ptr @memcpy(ptr, ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 112)
  %string_lengths_alloc = tail call ptr @malloc(i32 56)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store i32 14, ptr @pyib_string_table_capacity, align 4
  store i32 14, ptr @pyib_next_string_id, align 4
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 16, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 8, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 2
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 2
  store i32 5, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 3
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 3
  store i32 2, ptr %string_init_len_slot6, align 4
  %string_init_ptr_slot7 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 4
  store ptr @str_data_4, ptr %string_init_ptr_slot7, align 8
  %string_init_len_slot8 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 4
  store i32 12, ptr %string_init_len_slot8, align 4
  %string_init_ptr_slot9 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 5
  store ptr @str_data_5, ptr %string_init_ptr_slot9, align 8
  %string_init_len_slot10 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 5
  store i32 6, ptr %string_init_len_slot10, align 4
  %string_init_ptr_slot11 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 6
  store ptr @str_data_6, ptr %string_init_ptr_slot11, align 8
  %string_init_len_slot12 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 6
  store i32 2, ptr %string_init_len_slot12, align 4
  %string_init_ptr_slot13 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 7
  store ptr @str_data_7, ptr %string_init_ptr_slot13, align 8
  %string_init_len_slot14 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 7
  store i32 6, ptr %string_init_len_slot14, align 4
  %string_init_ptr_slot15 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_8, ptr %string_init_ptr_slot15, align 8
  %string_init_len_slot16 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 8
  store i32 12, ptr %string_init_len_slot16, align 4
  %string_init_ptr_slot17 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 9
  store ptr @str_data_9, ptr %string_init_ptr_slot17, align 8
  %string_init_len_slot18 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 9
  store i32 0, ptr %string_init_len_slot18, align 4
  %string_init_ptr_slot19 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 10
  store ptr @str_data_10, ptr %string_init_ptr_slot19, align 8
  %string_init_len_slot20 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 10
  store i32 3, ptr %string_init_len_slot20, align 4
  %string_init_ptr_slot21 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 11
  store ptr @str_data_11, ptr %string_init_ptr_slot21, align 8
  %string_init_len_slot22 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 11
  store i32 3, ptr %string_init_len_slot22, align 4
  %string_init_ptr_slot23 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 12
  store ptr @str_data_12, ptr %string_init_ptr_slot23, align 8
  %string_init_len_slot24 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 12
  store i32 4, ptr %string_init_len_slot24, align 4
  %string_init_ptr_slot25 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 13
  store ptr @str_data_13, ptr %string_init_ptr_slot25, align 8
  %string_init_len_slot26 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 13
  store i32 5, ptr %string_init_len_slot26, align 4
  %num_str_buf.i = tail call ptr @malloc(i32 32)
  %num_str_len.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf.i, i32 32, ptr nonnull @num_str_fmt.282, double 4.200000e+01)
  %new_string_id.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth.not.i = icmp ult i32 %new_string_id.i, %string_table_capacity.i
  br i1 %string_table_needs_growth.not.i, label %string_table_grow_after.i, label %string_table_grow.i

b610.i:                                           ; preds = %string_table_grow_after3272.i
  %string_store_ptr_slot3283.i.le = getelementptr inbounds ptr, ptr %string_ptrs_store_base3282.i, i64 %46
  %string_ptr3337.i = load ptr, ptr %string_store_ptr_slot3283.i.le, align 8
  %puts4269.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3337.i)
  %num_str_buf3475.i = tail call ptr @malloc(i32 32)
  %num_str_len3476.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf3475.i, i32 32, ptr nonnull @num_str_fmt.282, double 4.200000e+01)
  %new_string_id3477.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity3478.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth3479.not.i = icmp ult i32 %new_string_id3477.i, %string_table_capacity3478.i
  br i1 %string_table_needs_growth3479.not.i, label %string_table_grow_after3481.i, label %string_table_grow3480.i

string_table_grow.i:                              ; preds = %entry
  %string_table_is_empty.i = icmp eq i32 %string_table_capacity.i, 0
  %string_table_doubled.i = shl i32 %string_table_capacity.i, 1
  %string_table_new_capacity.i = select i1 %string_table_is_empty.i, i32 256, i32 %string_table_doubled.i
  %string_table_ptr_bytes.i = shl i32 %string_table_new_capacity.i, 3
  %string_table_i32_bytes.i = shl i32 %string_table_new_capacity.i, 2
  %string_table_old.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new.i = tail call ptr @realloc(ptr %string_table_old.i, i32 %string_table_ptr_bytes.i)
  store ptr %string_table_new.i, ptr @pyib_string_ptrs, align 8
  %string_table_old13.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new14.i = tail call ptr @realloc(ptr %string_table_old13.i, i32 %string_table_i32_bytes.i)
  store ptr %string_table_new14.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after.i

string_table_grow_after.i:                        ; preds = %string_table_grow.i, %entry
  %string_ptrs_store_base.i = load ptr, ptr @pyib_string_ptrs, align 8
  %0 = sext i32 %new_string_id.i to i64
  %string_store_ptr_slot.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base.i, i64 %0
  store ptr %num_str_buf.i, ptr %string_store_ptr_slot.i, align 8
  %string_lengths_store_base.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot.i = getelementptr inbounds i32, ptr %string_lengths_store_base.i, i64 %0
  store i32 %num_str_len.i, ptr %string_store_len_slot.i, align 4
  %next_string_id.i = add i32 %new_string_id.i, 1
  store i32 %next_string_id.i, ptr @pyib_next_string_id, align 4
  %string_ptr.i = load ptr, ptr %string_store_ptr_slot.i, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr.i)
  %num_str_buf102.i = tail call ptr @malloc(i32 32)
  %num_str_len103.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf102.i, i32 32, ptr nonnull @num_str_fmt.282, double 8.400000e+01)
  %new_string_id104.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity105.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth106.not.i = icmp ult i32 %new_string_id104.i, %string_table_capacity105.i
  br i1 %string_table_needs_growth106.not.i, label %string_table_grow_after108.i, label %string_table_grow107.i

string_table_grow107.i:                           ; preds = %string_table_grow_after.i
  %string_table_is_empty109.i = icmp eq i32 %string_table_capacity105.i, 0
  %string_table_doubled110.i = shl i32 %string_table_capacity105.i, 1
  %string_table_new_capacity111.i = select i1 %string_table_is_empty109.i, i32 256, i32 %string_table_doubled110.i
  %string_table_ptr_bytes112.i = shl i32 %string_table_new_capacity111.i, 3
  %string_table_i32_bytes113.i = shl i32 %string_table_new_capacity111.i, 2
  %string_table_old114.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new115.i = tail call ptr @realloc(ptr %string_table_old114.i, i32 %string_table_ptr_bytes112.i)
  store ptr %string_table_new115.i, ptr @pyib_string_ptrs, align 8
  %string_table_old116.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new117.i = tail call ptr @realloc(ptr %string_table_old116.i, i32 %string_table_i32_bytes113.i)
  store ptr %string_table_new117.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity111.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after108.i

string_table_grow_after108.i:                     ; preds = %string_table_grow107.i, %string_table_grow_after.i
  %string_ptrs_store_base118.i = load ptr, ptr @pyib_string_ptrs, align 8
  %1 = sext i32 %new_string_id104.i to i64
  %string_store_ptr_slot119.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base118.i, i64 %1
  store ptr %num_str_buf102.i, ptr %string_store_ptr_slot119.i, align 8
  %string_lengths_store_base120.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot121.i = getelementptr inbounds i32, ptr %string_lengths_store_base120.i, i64 %1
  store i32 %num_str_len103.i, ptr %string_store_len_slot121.i, align 4
  %next_string_id122.i = add i32 %new_string_id104.i, 1
  store i32 %next_string_id122.i, ptr @pyib_next_string_id, align 4
  %string_ptr161.i = load ptr, ptr %string_store_ptr_slot119.i, align 8
  %puts4257.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr161.i)
  %num_str_buf294.i = tail call ptr @malloc(i32 32)
  %num_str_len295.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf294.i, i32 32, ptr nonnull @num_str_fmt.282, double -7.000000e+00)
  %new_string_id296.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity297.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth298.not.i = icmp ult i32 %new_string_id296.i, %string_table_capacity297.i
  br i1 %string_table_needs_growth298.not.i, label %string_table_grow_after300.i, label %string_table_grow299.i

string_table_grow299.i:                           ; preds = %string_table_grow_after108.i
  %string_table_is_empty301.i = icmp eq i32 %string_table_capacity297.i, 0
  %string_table_doubled302.i = shl i32 %string_table_capacity297.i, 1
  %string_table_new_capacity303.i = select i1 %string_table_is_empty301.i, i32 256, i32 %string_table_doubled302.i
  %string_table_ptr_bytes304.i = shl i32 %string_table_new_capacity303.i, 3
  %string_table_i32_bytes305.i = shl i32 %string_table_new_capacity303.i, 2
  %string_table_old306.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new307.i = tail call ptr @realloc(ptr %string_table_old306.i, i32 %string_table_ptr_bytes304.i)
  store ptr %string_table_new307.i, ptr @pyib_string_ptrs, align 8
  %string_table_old308.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new309.i = tail call ptr @realloc(ptr %string_table_old308.i, i32 %string_table_i32_bytes305.i)
  store ptr %string_table_new309.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity303.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after300.i

string_table_grow_after300.i:                     ; preds = %string_table_grow299.i, %string_table_grow_after108.i
  %string_ptrs_store_base310.i = load ptr, ptr @pyib_string_ptrs, align 8
  %2 = sext i32 %new_string_id296.i to i64
  %string_store_ptr_slot311.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base310.i, i64 %2
  store ptr %num_str_buf294.i, ptr %string_store_ptr_slot311.i, align 8
  %string_lengths_store_base312.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot313.i = getelementptr inbounds i32, ptr %string_lengths_store_base312.i, i64 %2
  store i32 %num_str_len295.i, ptr %string_store_len_slot313.i, align 4
  %next_string_id314.i = add i32 %new_string_id296.i, 1
  store i32 %next_string_id314.i, ptr @pyib_next_string_id, align 4
  %string_ptr353.i = load ptr, ptr %string_store_ptr_slot311.i, align 8
  %puts4258.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr353.i)
  %num_str_buf486.i = tail call ptr @malloc(i32 32)
  %num_str_len487.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf486.i, i32 32, ptr nonnull @num_str_fmt.282, double 3.500000e+00)
  %new_string_id488.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity489.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth490.not.i = icmp ult i32 %new_string_id488.i, %string_table_capacity489.i
  br i1 %string_table_needs_growth490.not.i, label %string_table_grow_after492.i, label %string_table_grow491.i

string_table_grow491.i:                           ; preds = %string_table_grow_after300.i
  %string_table_is_empty493.i = icmp eq i32 %string_table_capacity489.i, 0
  %string_table_doubled494.i = shl i32 %string_table_capacity489.i, 1
  %string_table_new_capacity495.i = select i1 %string_table_is_empty493.i, i32 256, i32 %string_table_doubled494.i
  %string_table_ptr_bytes496.i = shl i32 %string_table_new_capacity495.i, 3
  %string_table_i32_bytes497.i = shl i32 %string_table_new_capacity495.i, 2
  %string_table_old498.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new499.i = tail call ptr @realloc(ptr %string_table_old498.i, i32 %string_table_ptr_bytes496.i)
  store ptr %string_table_new499.i, ptr @pyib_string_ptrs, align 8
  %string_table_old500.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new501.i = tail call ptr @realloc(ptr %string_table_old500.i, i32 %string_table_i32_bytes497.i)
  store ptr %string_table_new501.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity495.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after492.i

string_table_grow_after492.i:                     ; preds = %string_table_grow491.i, %string_table_grow_after300.i
  %string_ptrs_store_base502.i = load ptr, ptr @pyib_string_ptrs, align 8
  %3 = sext i32 %new_string_id488.i to i64
  %string_store_ptr_slot503.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base502.i, i64 %3
  store ptr %num_str_buf486.i, ptr %string_store_ptr_slot503.i, align 8
  %string_lengths_store_base504.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot505.i = getelementptr inbounds i32, ptr %string_lengths_store_base504.i, i64 %3
  store i32 %num_str_len487.i, ptr %string_store_len_slot505.i, align 4
  %next_string_id506.i = add i32 %new_string_id488.i, 1
  store i32 %next_string_id506.i, ptr @pyib_next_string_id, align 4
  %string_ptr545.i = load ptr, ptr %string_store_ptr_slot503.i, align 8
  %puts4259.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr545.i)
  %string_ptrs_base713.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot714.i = getelementptr inbounds ptr, ptr %string_ptrs_base713.i, i64 12
  %string_ptr715.i = load ptr, ptr %string_ptr_slot714.i, align 8
  %puts4260.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr715.i)
  %string_ptrs_base885.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot886.i = getelementptr inbounds ptr, ptr %string_ptrs_base885.i, i64 13
  %string_ptr887.i = load ptr, ptr %string_ptr_slot886.i, align 8
  %puts4261.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr887.i)
  %string_ptrs_base1055.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr1057.i = load ptr, ptr %string_ptrs_base1055.i, align 8
  %puts4262.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1057.i)
  %num_str_buf1195.i = tail call ptr @malloc(i32 32)
  %num_str_len1196.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1195.i, i32 32, ptr nonnull @num_str_fmt.282, double 4.200000e+01)
  %new_string_id1197.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1198.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1199.not.i = icmp ult i32 %new_string_id1197.i, %string_table_capacity1198.i
  br i1 %string_table_needs_growth1199.not.i, label %string_table_grow_after1201.i, label %string_table_grow1200.i

string_table_grow1200.i:                          ; preds = %string_table_grow_after492.i
  %string_table_is_empty1202.i = icmp eq i32 %string_table_capacity1198.i, 0
  %string_table_doubled1203.i = shl i32 %string_table_capacity1198.i, 1
  %string_table_new_capacity1204.i = select i1 %string_table_is_empty1202.i, i32 256, i32 %string_table_doubled1203.i
  %string_table_ptr_bytes1205.i = shl i32 %string_table_new_capacity1204.i, 3
  %string_table_i32_bytes1206.i = shl i32 %string_table_new_capacity1204.i, 2
  %string_table_old1207.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1208.i = tail call ptr @realloc(ptr %string_table_old1207.i, i32 %string_table_ptr_bytes1205.i)
  store ptr %string_table_new1208.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1209.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1210.i = tail call ptr @realloc(ptr %string_table_old1209.i, i32 %string_table_i32_bytes1206.i)
  store ptr %string_table_new1210.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1204.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1201.i

string_table_grow_after1201.i:                    ; preds = %string_table_grow1200.i, %string_table_grow_after492.i
  %string_ptrs_store_base1211.i = load ptr, ptr @pyib_string_ptrs, align 8
  %4 = sext i32 %new_string_id1197.i to i64
  %string_store_ptr_slot1212.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1211.i, i64 %4
  store ptr %num_str_buf1195.i, ptr %string_store_ptr_slot1212.i, align 8
  %string_lengths_store_base1213.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1214.i = getelementptr inbounds i32, ptr %string_lengths_store_base1213.i, i64 %4
  store i32 %num_str_len1196.i, ptr %string_store_len_slot1214.i, align 4
  %next_string_id1215.i = add i32 %new_string_id1197.i, 1
  store i32 %next_string_id1215.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot1234.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1211.i, i64 1
  %string_ptr1235.i = load ptr, ptr %string_ptr_slot1234.i, align 8
  %string_len_slot.i = getelementptr inbounds i32, ptr %string_lengths_store_base1213.i, i64 1
  %string_len.i = load i32, ptr %string_len_slot.i, align 4
  %string_ptr1238.i = load ptr, ptr %string_store_ptr_slot1212.i, align 8
  %concat_len.i = add i32 %string_len.i, %num_str_len1196.i
  %concat_buf_size.i = add i32 %concat_len.i, 1
  %concat_buf.i = tail call ptr @malloc(i32 %concat_buf_size.i)
  %concat_copy_lhs.i = tail call ptr @memcpy(ptr %concat_buf.i, ptr %string_ptr1235.i, i32 %string_len.i)
  %5 = sext i32 %string_len.i to i64
  %concat_second.i = getelementptr inbounds i8, ptr %concat_buf.i, i64 %5
  %concat_copy_rhs.i = tail call ptr @memcpy(ptr %concat_second.i, ptr %string_ptr1238.i, i32 %num_str_len1196.i)
  %6 = sext i32 %concat_len.i to i64
  %concat_terminator.i = getelementptr inbounds i8, ptr %concat_buf.i, i64 %6
  store i8 0, ptr %concat_terminator.i, align 1
  %new_string_id1242.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1243.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1244.not.i = icmp ult i32 %new_string_id1242.i, %string_table_capacity1243.i
  br i1 %string_table_needs_growth1244.not.i, label %string_table_grow_after1246.i, label %string_table_grow1245.i

string_table_grow1245.i:                          ; preds = %string_table_grow_after1201.i
  %string_table_is_empty1247.i = icmp eq i32 %string_table_capacity1243.i, 0
  %string_table_doubled1248.i = shl i32 %string_table_capacity1243.i, 1
  %string_table_new_capacity1249.i = select i1 %string_table_is_empty1247.i, i32 256, i32 %string_table_doubled1248.i
  %string_table_ptr_bytes1250.i = shl i32 %string_table_new_capacity1249.i, 3
  %string_table_i32_bytes1251.i = shl i32 %string_table_new_capacity1249.i, 2
  %string_table_old1252.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1253.i = tail call ptr @realloc(ptr %string_table_old1252.i, i32 %string_table_ptr_bytes1250.i)
  store ptr %string_table_new1253.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1254.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1255.i = tail call ptr @realloc(ptr %string_table_old1254.i, i32 %string_table_i32_bytes1251.i)
  store ptr %string_table_new1255.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1249.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1246.i

string_table_grow_after1246.i:                    ; preds = %string_table_grow1245.i, %string_table_grow_after1201.i
  %string_ptrs_store_base1256.i = load ptr, ptr @pyib_string_ptrs, align 8
  %7 = sext i32 %new_string_id1242.i to i64
  %string_store_ptr_slot1257.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1256.i, i64 %7
  store ptr %concat_buf.i, ptr %string_store_ptr_slot1257.i, align 8
  %string_lengths_store_base1258.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1259.i = getelementptr inbounds i32, ptr %string_lengths_store_base1258.i, i64 %7
  store i32 %concat_len.i, ptr %string_store_len_slot1259.i, align 4
  %next_string_id1260.i = add i32 %new_string_id1242.i, 1
  store i32 %next_string_id1260.i, ptr @pyib_next_string_id, align 4
  %string_ptr1299.i = load ptr, ptr %string_store_ptr_slot1257.i, align 8
  %puts4263.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1299.i)
  %num_str_buf1433.i = tail call ptr @malloc(i32 32)
  %num_str_len1434.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1433.i, i32 32, ptr nonnull @num_str_fmt.282, double 4.200000e+01)
  %new_string_id1435.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1436.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1437.not.i = icmp ult i32 %new_string_id1435.i, %string_table_capacity1436.i
  br i1 %string_table_needs_growth1437.not.i, label %string_table_grow_after1439.i, label %string_table_grow1438.i

string_table_grow1438.i:                          ; preds = %string_table_grow_after1246.i
  %string_table_is_empty1440.i = icmp eq i32 %string_table_capacity1436.i, 0
  %string_table_doubled1441.i = shl i32 %string_table_capacity1436.i, 1
  %string_table_new_capacity1442.i = select i1 %string_table_is_empty1440.i, i32 256, i32 %string_table_doubled1441.i
  %string_table_ptr_bytes1443.i = shl i32 %string_table_new_capacity1442.i, 3
  %string_table_i32_bytes1444.i = shl i32 %string_table_new_capacity1442.i, 2
  %string_table_old1445.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1446.i = tail call ptr @realloc(ptr %string_table_old1445.i, i32 %string_table_ptr_bytes1443.i)
  store ptr %string_table_new1446.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1447.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1448.i = tail call ptr @realloc(ptr %string_table_old1447.i, i32 %string_table_i32_bytes1444.i)
  store ptr %string_table_new1448.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1442.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1439.i

string_table_grow_after1439.i:                    ; preds = %string_table_grow1438.i, %string_table_grow_after1246.i
  %string_ptrs_store_base1449.i = load ptr, ptr @pyib_string_ptrs, align 8
  %8 = sext i32 %new_string_id1435.i to i64
  %string_store_ptr_slot1450.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1449.i, i64 %8
  store ptr %num_str_buf1433.i, ptr %string_store_ptr_slot1450.i, align 8
  %string_lengths_store_base1451.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1452.i = getelementptr inbounds i32, ptr %string_lengths_store_base1451.i, i64 %8
  store i32 %num_str_len1434.i, ptr %string_store_len_slot1452.i, align 4
  %next_string_id1453.i = add i32 %new_string_id1435.i, 1
  store i32 %next_string_id1453.i, ptr @pyib_next_string_id, align 4
  %string_ptr1479.i = load ptr, ptr %string_store_ptr_slot1450.i, align 8
  %string_ptr_slot1484.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1449.i, i64 2
  %string_ptr1485.i = load ptr, ptr %string_ptr_slot1484.i, align 8
  %string_len_slot1487.i = getelementptr inbounds i32, ptr %string_lengths_store_base1451.i, i64 2
  %string_len1488.i = load i32, ptr %string_len_slot1487.i, align 4
  %concat_len1489.i = add i32 %string_len1488.i, %num_str_len1434.i
  %concat_buf_size1490.i = add i32 %concat_len1489.i, 1
  %concat_buf1491.i = tail call ptr @malloc(i32 %concat_buf_size1490.i)
  %concat_copy_lhs1492.i = tail call ptr @memcpy(ptr %concat_buf1491.i, ptr %string_ptr1479.i, i32 %num_str_len1434.i)
  %9 = sext i32 %num_str_len1434.i to i64
  %concat_second1493.i = getelementptr inbounds i8, ptr %concat_buf1491.i, i64 %9
  %concat_copy_rhs1494.i = tail call ptr @memcpy(ptr %concat_second1493.i, ptr %string_ptr1485.i, i32 %string_len1488.i)
  %10 = sext i32 %concat_len1489.i to i64
  %concat_terminator1495.i = getelementptr inbounds i8, ptr %concat_buf1491.i, i64 %10
  store i8 0, ptr %concat_terminator1495.i, align 1
  %new_string_id1496.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1497.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1498.not.i = icmp ult i32 %new_string_id1496.i, %string_table_capacity1497.i
  br i1 %string_table_needs_growth1498.not.i, label %string_table_grow_after1500.i, label %string_table_grow1499.i

string_table_grow1499.i:                          ; preds = %string_table_grow_after1439.i
  %string_table_is_empty1501.i = icmp eq i32 %string_table_capacity1497.i, 0
  %string_table_doubled1502.i = shl i32 %string_table_capacity1497.i, 1
  %string_table_new_capacity1503.i = select i1 %string_table_is_empty1501.i, i32 256, i32 %string_table_doubled1502.i
  %string_table_ptr_bytes1504.i = shl i32 %string_table_new_capacity1503.i, 3
  %string_table_i32_bytes1505.i = shl i32 %string_table_new_capacity1503.i, 2
  %string_table_old1506.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1507.i = tail call ptr @realloc(ptr %string_table_old1506.i, i32 %string_table_ptr_bytes1504.i)
  store ptr %string_table_new1507.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1508.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1509.i = tail call ptr @realloc(ptr %string_table_old1508.i, i32 %string_table_i32_bytes1505.i)
  store ptr %string_table_new1509.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1503.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1500.i

string_table_grow_after1500.i:                    ; preds = %string_table_grow1499.i, %string_table_grow_after1439.i
  %string_ptrs_store_base1510.i = load ptr, ptr @pyib_string_ptrs, align 8
  %11 = sext i32 %new_string_id1496.i to i64
  %string_store_ptr_slot1511.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1510.i, i64 %11
  store ptr %concat_buf1491.i, ptr %string_store_ptr_slot1511.i, align 8
  %string_lengths_store_base1512.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1513.i = getelementptr inbounds i32, ptr %string_lengths_store_base1512.i, i64 %11
  store i32 %concat_len1489.i, ptr %string_store_len_slot1513.i, align 4
  %next_string_id1514.i = add i32 %new_string_id1496.i, 1
  store i32 %next_string_id1514.i, ptr @pyib_next_string_id, align 4
  %num_str_buf1551.i = tail call ptr @malloc(i32 32)
  %num_str_len1552.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1551.i, i32 32, ptr nonnull @num_str_fmt.282, double 4.300000e+01)
  %new_string_id1553.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1554.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1555.not.i = icmp ult i32 %new_string_id1553.i, %string_table_capacity1554.i
  br i1 %string_table_needs_growth1555.not.i, label %string_table_grow_after1557.i, label %string_table_grow1556.i

string_table_grow1556.i:                          ; preds = %string_table_grow_after1500.i
  %string_table_is_empty1558.i = icmp eq i32 %string_table_capacity1554.i, 0
  %string_table_doubled1559.i = shl i32 %string_table_capacity1554.i, 1
  %string_table_new_capacity1560.i = select i1 %string_table_is_empty1558.i, i32 256, i32 %string_table_doubled1559.i
  %string_table_ptr_bytes1561.i = shl i32 %string_table_new_capacity1560.i, 3
  %string_table_i32_bytes1562.i = shl i32 %string_table_new_capacity1560.i, 2
  %string_table_old1563.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1564.i = tail call ptr @realloc(ptr %string_table_old1563.i, i32 %string_table_ptr_bytes1561.i)
  store ptr %string_table_new1564.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1565.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1566.i = tail call ptr @realloc(ptr %string_table_old1565.i, i32 %string_table_i32_bytes1562.i)
  store ptr %string_table_new1566.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1560.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1557.i

string_table_grow_after1557.i:                    ; preds = %string_table_grow1556.i, %string_table_grow_after1500.i
  %string_ptrs_store_base1567.i = load ptr, ptr @pyib_string_ptrs, align 8
  %12 = sext i32 %new_string_id1553.i to i64
  %string_store_ptr_slot1568.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1567.i, i64 %12
  store ptr %num_str_buf1551.i, ptr %string_store_ptr_slot1568.i, align 8
  %string_lengths_store_base1569.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1570.i = getelementptr inbounds i32, ptr %string_lengths_store_base1569.i, i64 %12
  store i32 %num_str_len1552.i, ptr %string_store_len_slot1570.i, align 4
  %next_string_id1571.i = add i32 %new_string_id1553.i, 1
  store i32 %next_string_id1571.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot1592.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1567.i, i64 %11
  %string_ptr1593.i = load ptr, ptr %string_ptr_slot1592.i, align 8
  %string_len_slot1595.i = getelementptr inbounds i32, ptr %string_lengths_store_base1569.i, i64 %11
  %string_len1596.i = load i32, ptr %string_len_slot1595.i, align 4
  %string_ptr1599.i = load ptr, ptr %string_store_ptr_slot1568.i, align 8
  %concat_len1603.i = add i32 %string_len1596.i, %num_str_len1552.i
  %concat_buf_size1604.i = add i32 %concat_len1603.i, 1
  %concat_buf1605.i = tail call ptr @malloc(i32 %concat_buf_size1604.i)
  %concat_copy_lhs1606.i = tail call ptr @memcpy(ptr %concat_buf1605.i, ptr %string_ptr1593.i, i32 %string_len1596.i)
  %13 = sext i32 %string_len1596.i to i64
  %concat_second1607.i = getelementptr inbounds i8, ptr %concat_buf1605.i, i64 %13
  %concat_copy_rhs1608.i = tail call ptr @memcpy(ptr %concat_second1607.i, ptr %string_ptr1599.i, i32 %num_str_len1552.i)
  %14 = sext i32 %concat_len1603.i to i64
  %concat_terminator1609.i = getelementptr inbounds i8, ptr %concat_buf1605.i, i64 %14
  store i8 0, ptr %concat_terminator1609.i, align 1
  %new_string_id1610.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1611.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1612.not.i = icmp ult i32 %new_string_id1610.i, %string_table_capacity1611.i
  br i1 %string_table_needs_growth1612.not.i, label %string_table_grow_after1614.i, label %string_table_grow1613.i

string_table_grow1613.i:                          ; preds = %string_table_grow_after1557.i
  %string_table_is_empty1615.i = icmp eq i32 %string_table_capacity1611.i, 0
  %string_table_doubled1616.i = shl i32 %string_table_capacity1611.i, 1
  %string_table_new_capacity1617.i = select i1 %string_table_is_empty1615.i, i32 256, i32 %string_table_doubled1616.i
  %string_table_ptr_bytes1618.i = shl i32 %string_table_new_capacity1617.i, 3
  %string_table_i32_bytes1619.i = shl i32 %string_table_new_capacity1617.i, 2
  %string_table_old1620.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1621.i = tail call ptr @realloc(ptr %string_table_old1620.i, i32 %string_table_ptr_bytes1618.i)
  store ptr %string_table_new1621.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1622.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1623.i = tail call ptr @realloc(ptr %string_table_old1622.i, i32 %string_table_i32_bytes1619.i)
  store ptr %string_table_new1623.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1617.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1614.i

string_table_grow_after1614.i:                    ; preds = %string_table_grow1613.i, %string_table_grow_after1557.i
  %string_ptrs_store_base1624.i = load ptr, ptr @pyib_string_ptrs, align 8
  %15 = sext i32 %new_string_id1610.i to i64
  %string_store_ptr_slot1625.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1624.i, i64 %15
  store ptr %concat_buf1605.i, ptr %string_store_ptr_slot1625.i, align 8
  %string_lengths_store_base1626.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1627.i = getelementptr inbounds i32, ptr %string_lengths_store_base1626.i, i64 %15
  store i32 %concat_len1603.i, ptr %string_store_len_slot1627.i, align 4
  %next_string_id1628.i = add i32 %new_string_id1610.i, 1
  store i32 %next_string_id1628.i, ptr @pyib_next_string_id, align 4
  %string_ptr1667.i = load ptr, ptr %string_store_ptr_slot1625.i, align 8
  %puts4264.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1667.i)
  %num_str_buf1805.i = tail call ptr @malloc(i32 32)
  %num_str_len1806.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1805.i, i32 32, ptr nonnull @num_str_fmt.282, double 4.200000e+01)
  %new_string_id1807.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1808.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1809.not.i = icmp ult i32 %new_string_id1807.i, %string_table_capacity1808.i
  br i1 %string_table_needs_growth1809.not.i, label %string_table_grow_after1811.i, label %string_table_grow1810.i

string_table_grow1810.i:                          ; preds = %string_table_grow_after1614.i
  %string_table_is_empty1812.i = icmp eq i32 %string_table_capacity1808.i, 0
  %string_table_doubled1813.i = shl i32 %string_table_capacity1808.i, 1
  %string_table_new_capacity1814.i = select i1 %string_table_is_empty1812.i, i32 256, i32 %string_table_doubled1813.i
  %string_table_ptr_bytes1815.i = shl i32 %string_table_new_capacity1814.i, 3
  %string_table_i32_bytes1816.i = shl i32 %string_table_new_capacity1814.i, 2
  %string_table_old1817.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1818.i = tail call ptr @realloc(ptr %string_table_old1817.i, i32 %string_table_ptr_bytes1815.i)
  store ptr %string_table_new1818.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1819.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1820.i = tail call ptr @realloc(ptr %string_table_old1819.i, i32 %string_table_i32_bytes1816.i)
  store ptr %string_table_new1820.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1814.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1811.i

string_table_grow_after1811.i:                    ; preds = %string_table_grow1810.i, %string_table_grow_after1614.i
  %string_ptrs_store_base1821.i = load ptr, ptr @pyib_string_ptrs, align 8
  %16 = sext i32 %new_string_id1807.i to i64
  %string_store_ptr_slot1822.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1821.i, i64 %16
  store ptr %num_str_buf1805.i, ptr %string_store_ptr_slot1822.i, align 8
  %string_lengths_store_base1823.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1824.i = getelementptr inbounds i32, ptr %string_lengths_store_base1823.i, i64 %16
  store i32 %num_str_len1806.i, ptr %string_store_len_slot1824.i, align 4
  %next_string_id1825.i = add i32 %new_string_id1807.i, 1
  store i32 %next_string_id1825.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot1846.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1821.i, i64 3
  %string_ptr1847.i = load ptr, ptr %string_ptr_slot1846.i, align 8
  %string_len_slot1849.i = getelementptr inbounds i32, ptr %string_lengths_store_base1823.i, i64 3
  %string_len1850.i = load i32, ptr %string_len_slot1849.i, align 4
  %string_ptr1853.i = load ptr, ptr %string_store_ptr_slot1822.i, align 8
  %concat_len1857.i = add i32 %string_len1850.i, %num_str_len1806.i
  %concat_buf_size1858.i = add i32 %concat_len1857.i, 1
  %concat_buf1859.i = tail call ptr @malloc(i32 %concat_buf_size1858.i)
  %concat_copy_lhs1860.i = tail call ptr @memcpy(ptr %concat_buf1859.i, ptr %string_ptr1847.i, i32 %string_len1850.i)
  %17 = sext i32 %string_len1850.i to i64
  %concat_second1861.i = getelementptr inbounds i8, ptr %concat_buf1859.i, i64 %17
  %concat_copy_rhs1862.i = tail call ptr @memcpy(ptr %concat_second1861.i, ptr %string_ptr1853.i, i32 %num_str_len1806.i)
  %18 = sext i32 %concat_len1857.i to i64
  %concat_terminator1863.i = getelementptr inbounds i8, ptr %concat_buf1859.i, i64 %18
  store i8 0, ptr %concat_terminator1863.i, align 1
  %new_string_id1864.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1865.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1866.not.i = icmp ult i32 %new_string_id1864.i, %string_table_capacity1865.i
  br i1 %string_table_needs_growth1866.not.i, label %string_table_grow_after1868.i, label %string_table_grow1867.i

string_table_grow1867.i:                          ; preds = %string_table_grow_after1811.i
  %string_table_is_empty1869.i = icmp eq i32 %string_table_capacity1865.i, 0
  %string_table_doubled1870.i = shl i32 %string_table_capacity1865.i, 1
  %string_table_new_capacity1871.i = select i1 %string_table_is_empty1869.i, i32 256, i32 %string_table_doubled1870.i
  %string_table_ptr_bytes1872.i = shl i32 %string_table_new_capacity1871.i, 3
  %string_table_i32_bytes1873.i = shl i32 %string_table_new_capacity1871.i, 2
  %string_table_old1874.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1875.i = tail call ptr @realloc(ptr %string_table_old1874.i, i32 %string_table_ptr_bytes1872.i)
  store ptr %string_table_new1875.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1876.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1877.i = tail call ptr @realloc(ptr %string_table_old1876.i, i32 %string_table_i32_bytes1873.i)
  store ptr %string_table_new1877.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1871.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1868.i

string_table_grow_after1868.i:                    ; preds = %string_table_grow1867.i, %string_table_grow_after1811.i
  %string_ptrs_store_base1878.i = load ptr, ptr @pyib_string_ptrs, align 8
  %19 = sext i32 %new_string_id1864.i to i64
  %string_store_ptr_slot1879.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1878.i, i64 %19
  store ptr %concat_buf1859.i, ptr %string_store_ptr_slot1879.i, align 8
  %string_lengths_store_base1880.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1881.i = getelementptr inbounds i32, ptr %string_lengths_store_base1880.i, i64 %19
  store i32 %concat_len1857.i, ptr %string_store_len_slot1881.i, align 4
  %next_string_id1882.i = add i32 %new_string_id1864.i, 1
  store i32 %next_string_id1882.i, ptr @pyib_next_string_id, align 4
  %string_ptr1921.i = load ptr, ptr %string_store_ptr_slot1879.i, align 8
  %puts4265.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1921.i)
  %num_str_buf2055.i = tail call ptr @malloc(i32 32)
  %num_str_len2056.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf2055.i, i32 32, ptr nonnull @num_str_fmt.282, double 4.200000e+01)
  %new_string_id2057.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2058.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2059.not.i = icmp ult i32 %new_string_id2057.i, %string_table_capacity2058.i
  br i1 %string_table_needs_growth2059.not.i, label %string_table_grow_after2061.i, label %string_table_grow2060.i

string_table_grow2060.i:                          ; preds = %string_table_grow_after1868.i
  %string_table_is_empty2062.i = icmp eq i32 %string_table_capacity2058.i, 0
  %string_table_doubled2063.i = shl i32 %string_table_capacity2058.i, 1
  %string_table_new_capacity2064.i = select i1 %string_table_is_empty2062.i, i32 256, i32 %string_table_doubled2063.i
  %string_table_ptr_bytes2065.i = shl i32 %string_table_new_capacity2064.i, 3
  %string_table_i32_bytes2066.i = shl i32 %string_table_new_capacity2064.i, 2
  %string_table_old2067.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2068.i = tail call ptr @realloc(ptr %string_table_old2067.i, i32 %string_table_ptr_bytes2065.i)
  store ptr %string_table_new2068.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2069.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2070.i = tail call ptr @realloc(ptr %string_table_old2069.i, i32 %string_table_i32_bytes2066.i)
  store ptr %string_table_new2070.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2064.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2061.i

string_table_grow_after2061.i:                    ; preds = %string_table_grow2060.i, %string_table_grow_after1868.i
  %string_ptrs_store_base2071.i = load ptr, ptr @pyib_string_ptrs, align 8
  %20 = sext i32 %new_string_id2057.i to i64
  %string_store_ptr_slot2072.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2071.i, i64 %20
  store ptr %num_str_buf2055.i, ptr %string_store_ptr_slot2072.i, align 8
  %string_lengths_store_base2073.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2074.i = getelementptr inbounds i32, ptr %string_lengths_store_base2073.i, i64 %20
  store i32 %num_str_len2056.i, ptr %string_store_len_slot2074.i, align 4
  %next_string_id2075.i = add i32 %new_string_id2057.i, 1
  store i32 %next_string_id2075.i, ptr @pyib_next_string_id, align 4
  %num_str_buf2117.i = tail call ptr @malloc(i32 32)
  %num_str_len2118.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf2117.i, i32 32, ptr nonnull @num_str_fmt.282, double 8.400000e+01)
  %new_string_id2119.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2120.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2121.not.i = icmp ult i32 %new_string_id2119.i, %string_table_capacity2120.i
  br i1 %string_table_needs_growth2121.not.i, label %string_table_grow_after2123.i, label %string_table_grow2122.i

string_table_grow2122.i:                          ; preds = %string_table_grow_after2061.i
  %string_table_is_empty2124.i = icmp eq i32 %string_table_capacity2120.i, 0
  %string_table_doubled2125.i = shl i32 %string_table_capacity2120.i, 1
  %string_table_new_capacity2126.i = select i1 %string_table_is_empty2124.i, i32 256, i32 %string_table_doubled2125.i
  %string_table_ptr_bytes2127.i = shl i32 %string_table_new_capacity2126.i, 3
  %string_table_i32_bytes2128.i = shl i32 %string_table_new_capacity2126.i, 2
  %string_table_old2129.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2130.i = tail call ptr @realloc(ptr %string_table_old2129.i, i32 %string_table_ptr_bytes2127.i)
  store ptr %string_table_new2130.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2131.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2132.i = tail call ptr @realloc(ptr %string_table_old2131.i, i32 %string_table_i32_bytes2128.i)
  store ptr %string_table_new2132.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2126.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2123.i

string_table_grow_after2123.i:                    ; preds = %string_table_grow2122.i, %string_table_grow_after2061.i
  %string_ptrs_store_base2133.i = load ptr, ptr @pyib_string_ptrs, align 8
  %21 = sext i32 %new_string_id2119.i to i64
  %string_store_ptr_slot2134.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2133.i, i64 %21
  store ptr %num_str_buf2117.i, ptr %string_store_ptr_slot2134.i, align 8
  %string_lengths_store_base2135.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2136.i = getelementptr inbounds i32, ptr %string_lengths_store_base2135.i, i64 %21
  store i32 %num_str_len2118.i, ptr %string_store_len_slot2136.i, align 4
  %next_string_id2137.i = add i32 %new_string_id2119.i, 1
  store i32 %next_string_id2137.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot2164.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2133.i, i64 %20
  %string_ptr2165.i = load ptr, ptr %string_ptr_slot2164.i, align 8
  %string_len_slot2167.i = getelementptr inbounds i32, ptr %string_lengths_store_base2135.i, i64 %20
  %string_len2168.i = load i32, ptr %string_len_slot2167.i, align 4
  %string_ptr_slot2170.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2133.i, i64 4
  %string_ptr2171.i = load ptr, ptr %string_ptr_slot2170.i, align 8
  %string_len_slot2173.i = getelementptr inbounds i32, ptr %string_lengths_store_base2135.i, i64 4
  %string_len2174.i = load i32, ptr %string_len_slot2173.i, align 4
  %concat_len2175.i = add i32 %string_len2174.i, %string_len2168.i
  %concat_buf_size2176.i = add i32 %concat_len2175.i, 1
  %concat_buf2177.i = tail call ptr @malloc(i32 %concat_buf_size2176.i)
  %concat_copy_lhs2178.i = tail call ptr @memcpy(ptr %concat_buf2177.i, ptr %string_ptr2165.i, i32 %string_len2168.i)
  %22 = sext i32 %string_len2168.i to i64
  %concat_second2179.i = getelementptr inbounds i8, ptr %concat_buf2177.i, i64 %22
  %concat_copy_rhs2180.i = tail call ptr @memcpy(ptr %concat_second2179.i, ptr %string_ptr2171.i, i32 %string_len2174.i)
  %23 = sext i32 %concat_len2175.i to i64
  %concat_terminator2181.i = getelementptr inbounds i8, ptr %concat_buf2177.i, i64 %23
  store i8 0, ptr %concat_terminator2181.i, align 1
  %new_string_id2182.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2183.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2184.not.i = icmp ult i32 %new_string_id2182.i, %string_table_capacity2183.i
  br i1 %string_table_needs_growth2184.not.i, label %string_table_grow_after2186.i, label %string_table_grow2185.i

string_table_grow2185.i:                          ; preds = %string_table_grow_after2123.i
  %string_table_is_empty2187.i = icmp eq i32 %string_table_capacity2183.i, 0
  %string_table_doubled2188.i = shl i32 %string_table_capacity2183.i, 1
  %string_table_new_capacity2189.i = select i1 %string_table_is_empty2187.i, i32 256, i32 %string_table_doubled2188.i
  %string_table_ptr_bytes2190.i = shl i32 %string_table_new_capacity2189.i, 3
  %string_table_i32_bytes2191.i = shl i32 %string_table_new_capacity2189.i, 2
  %string_table_old2192.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2193.i = tail call ptr @realloc(ptr %string_table_old2192.i, i32 %string_table_ptr_bytes2190.i)
  store ptr %string_table_new2193.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2194.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2195.i = tail call ptr @realloc(ptr %string_table_old2194.i, i32 %string_table_i32_bytes2191.i)
  store ptr %string_table_new2195.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2189.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2186.i

string_table_grow_after2186.i:                    ; preds = %string_table_grow2185.i, %string_table_grow_after2123.i
  %string_ptrs_store_base2196.i = load ptr, ptr @pyib_string_ptrs, align 8
  %24 = sext i32 %new_string_id2182.i to i64
  %string_store_ptr_slot2197.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2196.i, i64 %24
  store ptr %concat_buf2177.i, ptr %string_store_ptr_slot2197.i, align 8
  %string_lengths_store_base2198.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2199.i = getelementptr inbounds i32, ptr %string_lengths_store_base2198.i, i64 %24
  store i32 %concat_len2175.i, ptr %string_store_len_slot2199.i, align 4
  %next_string_id2200.i = add i32 %new_string_id2182.i, 1
  store i32 %next_string_id2200.i, ptr @pyib_next_string_id, align 4
  %string_ptr2206.i = load ptr, ptr %string_store_ptr_slot2197.i, align 8
  %string_ptr_slot2211.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2196.i, i64 %21
  %string_ptr2212.i = load ptr, ptr %string_ptr_slot2211.i, align 8
  %string_len_slot2214.i = getelementptr inbounds i32, ptr %string_lengths_store_base2198.i, i64 %21
  %string_len2215.i = load i32, ptr %string_len_slot2214.i, align 4
  %concat_len2216.i = add i32 %string_len2215.i, %concat_len2175.i
  %concat_buf_size2217.i = add i32 %concat_len2216.i, 1
  %concat_buf2218.i = tail call ptr @malloc(i32 %concat_buf_size2217.i)
  %concat_copy_lhs2219.i = tail call ptr @memcpy(ptr %concat_buf2218.i, ptr %string_ptr2206.i, i32 %concat_len2175.i)
  %concat_second2220.i = getelementptr inbounds i8, ptr %concat_buf2218.i, i64 %23
  %concat_copy_rhs2221.i = tail call ptr @memcpy(ptr %concat_second2220.i, ptr %string_ptr2212.i, i32 %string_len2215.i)
  %25 = sext i32 %concat_len2216.i to i64
  %concat_terminator2222.i = getelementptr inbounds i8, ptr %concat_buf2218.i, i64 %25
  store i8 0, ptr %concat_terminator2222.i, align 1
  %new_string_id2223.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2224.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2225.not.i = icmp ult i32 %new_string_id2223.i, %string_table_capacity2224.i
  br i1 %string_table_needs_growth2225.not.i, label %string_table_grow_after2227.i, label %string_table_grow2226.i

string_table_grow2226.i:                          ; preds = %string_table_grow_after2186.i
  %string_table_is_empty2228.i = icmp eq i32 %string_table_capacity2224.i, 0
  %string_table_doubled2229.i = shl i32 %string_table_capacity2224.i, 1
  %string_table_new_capacity2230.i = select i1 %string_table_is_empty2228.i, i32 256, i32 %string_table_doubled2229.i
  %string_table_ptr_bytes2231.i = shl i32 %string_table_new_capacity2230.i, 3
  %string_table_i32_bytes2232.i = shl i32 %string_table_new_capacity2230.i, 2
  %string_table_old2233.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2234.i = tail call ptr @realloc(ptr %string_table_old2233.i, i32 %string_table_ptr_bytes2231.i)
  store ptr %string_table_new2234.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2235.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2236.i = tail call ptr @realloc(ptr %string_table_old2235.i, i32 %string_table_i32_bytes2232.i)
  store ptr %string_table_new2236.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2230.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2227.i

string_table_grow_after2227.i:                    ; preds = %string_table_grow2226.i, %string_table_grow_after2186.i
  %string_ptrs_store_base2237.i = load ptr, ptr @pyib_string_ptrs, align 8
  %26 = sext i32 %new_string_id2223.i to i64
  %string_store_ptr_slot2238.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2237.i, i64 %26
  store ptr %concat_buf2218.i, ptr %string_store_ptr_slot2238.i, align 8
  %string_lengths_store_base2239.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2240.i = getelementptr inbounds i32, ptr %string_lengths_store_base2239.i, i64 %26
  store i32 %concat_len2216.i, ptr %string_store_len_slot2240.i, align 4
  %next_string_id2241.i = add i32 %new_string_id2223.i, 1
  store i32 %next_string_id2241.i, ptr @pyib_next_string_id, align 4
  %string_ptr2280.i = load ptr, ptr %string_store_ptr_slot2238.i, align 8
  %puts4266.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2280.i)
  %num_str_buf2442.i = tail call ptr @malloc(i32 32)
  %num_str_len2443.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf2442.i, i32 32, ptr nonnull @num_str_fmt.282, double 4.200000e+01)
  %new_string_id2444.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2445.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2446.not.i = icmp ult i32 %new_string_id2444.i, %string_table_capacity2445.i
  br i1 %string_table_needs_growth2446.not.i, label %string_table_grow_after2448.i, label %string_table_grow2447.i

string_table_grow2447.i:                          ; preds = %string_table_grow_after2227.i
  %string_table_is_empty2449.i = icmp eq i32 %string_table_capacity2445.i, 0
  %string_table_doubled2450.i = shl i32 %string_table_capacity2445.i, 1
  %string_table_new_capacity2451.i = select i1 %string_table_is_empty2449.i, i32 256, i32 %string_table_doubled2450.i
  %string_table_ptr_bytes2452.i = shl i32 %string_table_new_capacity2451.i, 3
  %string_table_i32_bytes2453.i = shl i32 %string_table_new_capacity2451.i, 2
  %string_table_old2454.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2455.i = tail call ptr @realloc(ptr %string_table_old2454.i, i32 %string_table_ptr_bytes2452.i)
  store ptr %string_table_new2455.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2456.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2457.i = tail call ptr @realloc(ptr %string_table_old2456.i, i32 %string_table_i32_bytes2453.i)
  store ptr %string_table_new2457.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2451.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2448.i

string_table_grow_after2448.i:                    ; preds = %string_table_grow2447.i, %string_table_grow_after2227.i
  %string_ptrs_store_base2458.i = load ptr, ptr @pyib_string_ptrs, align 8
  %27 = sext i32 %new_string_id2444.i to i64
  %string_store_ptr_slot2459.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2458.i, i64 %27
  store ptr %num_str_buf2442.i, ptr %string_store_ptr_slot2459.i, align 8
  %string_lengths_store_base2460.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2461.i = getelementptr inbounds i32, ptr %string_lengths_store_base2460.i, i64 %27
  store i32 %num_str_len2443.i, ptr %string_store_len_slot2461.i, align 4
  %next_string_id2462.i = add i32 %new_string_id2444.i, 1
  store i32 %next_string_id2462.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot2513.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2458.i, i64 5
  %string_ptr2514.i = load ptr, ptr %string_ptr_slot2513.i, align 8
  %string_len_slot2516.i = getelementptr inbounds i32, ptr %string_lengths_store_base2460.i, i64 5
  %string_len2517.i = load i32, ptr %string_len_slot2516.i, align 4
  %string_ptr_slot2519.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2458.i, i64 6
  %string_ptr2520.i = load ptr, ptr %string_ptr_slot2519.i, align 8
  %string_len_slot2522.i = getelementptr inbounds i32, ptr %string_lengths_store_base2460.i, i64 6
  %string_len2523.i = load i32, ptr %string_len_slot2522.i, align 4
  %concat_len2524.i = add i32 %string_len2523.i, %string_len2517.i
  %concat_buf_size2525.i = add i32 %concat_len2524.i, 1
  %concat_buf2526.i = tail call ptr @malloc(i32 %concat_buf_size2525.i)
  %concat_copy_lhs2527.i = tail call ptr @memcpy(ptr %concat_buf2526.i, ptr %string_ptr2514.i, i32 %string_len2517.i)
  %28 = sext i32 %string_len2517.i to i64
  %concat_second2528.i = getelementptr inbounds i8, ptr %concat_buf2526.i, i64 %28
  %concat_copy_rhs2529.i = tail call ptr @memcpy(ptr %concat_second2528.i, ptr %string_ptr2520.i, i32 %string_len2523.i)
  %29 = sext i32 %concat_len2524.i to i64
  %concat_terminator2530.i = getelementptr inbounds i8, ptr %concat_buf2526.i, i64 %29
  store i8 0, ptr %concat_terminator2530.i, align 1
  %new_string_id2531.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2532.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2533.not.i = icmp ult i32 %new_string_id2531.i, %string_table_capacity2532.i
  br i1 %string_table_needs_growth2533.not.i, label %string_table_grow_after2535.i, label %string_table_grow2534.i

string_table_grow2534.i:                          ; preds = %string_table_grow_after2448.i
  %string_table_is_empty2536.i = icmp eq i32 %string_table_capacity2532.i, 0
  %string_table_doubled2537.i = shl i32 %string_table_capacity2532.i, 1
  %string_table_new_capacity2538.i = select i1 %string_table_is_empty2536.i, i32 256, i32 %string_table_doubled2537.i
  %string_table_ptr_bytes2539.i = shl i32 %string_table_new_capacity2538.i, 3
  %string_table_i32_bytes2540.i = shl i32 %string_table_new_capacity2538.i, 2
  %string_table_old2541.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2542.i = tail call ptr @realloc(ptr %string_table_old2541.i, i32 %string_table_ptr_bytes2539.i)
  store ptr %string_table_new2542.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2543.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2544.i = tail call ptr @realloc(ptr %string_table_old2543.i, i32 %string_table_i32_bytes2540.i)
  store ptr %string_table_new2544.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2538.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2535.i

string_table_grow_after2535.i:                    ; preds = %string_table_grow2534.i, %string_table_grow_after2448.i
  %string_ptrs_store_base2545.i = load ptr, ptr @pyib_string_ptrs, align 8
  %30 = sext i32 %new_string_id2531.i to i64
  %string_store_ptr_slot2546.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2545.i, i64 %30
  store ptr %concat_buf2526.i, ptr %string_store_ptr_slot2546.i, align 8
  %string_lengths_store_base2547.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2548.i = getelementptr inbounds i32, ptr %string_lengths_store_base2547.i, i64 %30
  store i32 %concat_len2524.i, ptr %string_store_len_slot2548.i, align 4
  %next_string_id2549.i = add i32 %new_string_id2531.i, 1
  store i32 %next_string_id2549.i, ptr @pyib_next_string_id, align 4
  %string_ptr2555.i = load ptr, ptr %string_store_ptr_slot2546.i, align 8
  %string_ptr_slot2560.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2545.i, i64 %27
  %string_ptr2561.i = load ptr, ptr %string_ptr_slot2560.i, align 8
  %string_len_slot2563.i = getelementptr inbounds i32, ptr %string_lengths_store_base2547.i, i64 %27
  %string_len2564.i = load i32, ptr %string_len_slot2563.i, align 4
  %concat_len2565.i = add i32 %string_len2564.i, %concat_len2524.i
  %concat_buf_size2566.i = add i32 %concat_len2565.i, 1
  %concat_buf2567.i = tail call ptr @malloc(i32 %concat_buf_size2566.i)
  %concat_copy_lhs2568.i = tail call ptr @memcpy(ptr %concat_buf2567.i, ptr %string_ptr2555.i, i32 %concat_len2524.i)
  %concat_second2569.i = getelementptr inbounds i8, ptr %concat_buf2567.i, i64 %29
  %concat_copy_rhs2570.i = tail call ptr @memcpy(ptr %concat_second2569.i, ptr %string_ptr2561.i, i32 %string_len2564.i)
  %31 = sext i32 %concat_len2565.i to i64
  %concat_terminator2571.i = getelementptr inbounds i8, ptr %concat_buf2567.i, i64 %31
  store i8 0, ptr %concat_terminator2571.i, align 1
  %new_string_id2572.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2573.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2574.not.i = icmp ult i32 %new_string_id2572.i, %string_table_capacity2573.i
  br i1 %string_table_needs_growth2574.not.i, label %string_table_grow_after2576.i, label %string_table_grow2575.i

string_table_grow2575.i:                          ; preds = %string_table_grow_after2535.i
  %string_table_is_empty2577.i = icmp eq i32 %string_table_capacity2573.i, 0
  %string_table_doubled2578.i = shl i32 %string_table_capacity2573.i, 1
  %string_table_new_capacity2579.i = select i1 %string_table_is_empty2577.i, i32 256, i32 %string_table_doubled2578.i
  %string_table_ptr_bytes2580.i = shl i32 %string_table_new_capacity2579.i, 3
  %string_table_i32_bytes2581.i = shl i32 %string_table_new_capacity2579.i, 2
  %string_table_old2582.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2583.i = tail call ptr @realloc(ptr %string_table_old2582.i, i32 %string_table_ptr_bytes2580.i)
  store ptr %string_table_new2583.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2584.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2585.i = tail call ptr @realloc(ptr %string_table_old2584.i, i32 %string_table_i32_bytes2581.i)
  store ptr %string_table_new2585.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2579.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2576.i

string_table_grow_after2576.i:                    ; preds = %string_table_grow2575.i, %string_table_grow_after2535.i
  %string_ptrs_store_base2586.i = load ptr, ptr @pyib_string_ptrs, align 8
  %32 = sext i32 %new_string_id2572.i to i64
  %string_store_ptr_slot2587.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2586.i, i64 %32
  store ptr %concat_buf2567.i, ptr %string_store_ptr_slot2587.i, align 8
  %string_lengths_store_base2588.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2589.i = getelementptr inbounds i32, ptr %string_lengths_store_base2588.i, i64 %32
  store i32 %concat_len2565.i, ptr %string_store_len_slot2589.i, align 4
  %next_string_id2590.i = add i32 %new_string_id2572.i, 1
  store i32 %next_string_id2590.i, ptr @pyib_next_string_id, align 4
  %string_ptr2629.i = load ptr, ptr %string_store_ptr_slot2587.i, align 8
  %puts4267.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2629.i)
  %num_str_buf2766.i = tail call ptr @malloc(i32 32)
  %num_str_len2767.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf2766.i, i32 32, ptr nonnull @num_str_fmt.282, double 7.000000e+00)
  %new_string_id2768.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2769.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2770.not.i = icmp ult i32 %new_string_id2768.i, %string_table_capacity2769.i
  br i1 %string_table_needs_growth2770.not.i, label %string_table_grow_after2772.i, label %string_table_grow2771.i

string_table_grow2771.i:                          ; preds = %string_table_grow_after2576.i
  %string_table_is_empty2773.i = icmp eq i32 %string_table_capacity2769.i, 0
  %string_table_doubled2774.i = shl i32 %string_table_capacity2769.i, 1
  %string_table_new_capacity2775.i = select i1 %string_table_is_empty2773.i, i32 256, i32 %string_table_doubled2774.i
  %string_table_ptr_bytes2776.i = shl i32 %string_table_new_capacity2775.i, 3
  %string_table_i32_bytes2777.i = shl i32 %string_table_new_capacity2775.i, 2
  %string_table_old2778.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2779.i = tail call ptr @realloc(ptr %string_table_old2778.i, i32 %string_table_ptr_bytes2776.i)
  store ptr %string_table_new2779.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2780.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2781.i = tail call ptr @realloc(ptr %string_table_old2780.i, i32 %string_table_i32_bytes2777.i)
  store ptr %string_table_new2781.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2775.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2772.i

string_table_grow_after2772.i:                    ; preds = %string_table_grow2771.i, %string_table_grow_after2576.i
  %string_ptrs_store_base2782.i = load ptr, ptr @pyib_string_ptrs, align 8
  %33 = sext i32 %new_string_id2768.i to i64
  %string_store_ptr_slot2783.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2782.i, i64 %33
  store ptr %num_str_buf2766.i, ptr %string_store_ptr_slot2783.i, align 8
  %string_lengths_store_base2784.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2785.i = getelementptr inbounds i32, ptr %string_lengths_store_base2784.i, i64 %33
  store i32 %num_str_len2767.i, ptr %string_store_len_slot2785.i, align 4
  %next_string_id2786.i = add i32 %new_string_id2768.i, 1
  store i32 %next_string_id2786.i, ptr @pyib_next_string_id, align 4
  %num_str_buf2806.i = tail call ptr @malloc(i32 32)
  %num_str_len2807.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf2806.i, i32 32, ptr nonnull @num_str_fmt.282, double 1.200000e+01)
  %new_string_id2808.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2809.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2810.not.i = icmp ult i32 %new_string_id2808.i, %string_table_capacity2809.i
  br i1 %string_table_needs_growth2810.not.i, label %string_table_grow_after2812.i, label %string_table_grow2811.i

string_table_grow2811.i:                          ; preds = %string_table_grow_after2772.i
  %string_table_is_empty2813.i = icmp eq i32 %string_table_capacity2809.i, 0
  %string_table_doubled2814.i = shl i32 %string_table_capacity2809.i, 1
  %string_table_new_capacity2815.i = select i1 %string_table_is_empty2813.i, i32 256, i32 %string_table_doubled2814.i
  %string_table_ptr_bytes2816.i = shl i32 %string_table_new_capacity2815.i, 3
  %string_table_i32_bytes2817.i = shl i32 %string_table_new_capacity2815.i, 2
  %string_table_old2818.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2819.i = tail call ptr @realloc(ptr %string_table_old2818.i, i32 %string_table_ptr_bytes2816.i)
  store ptr %string_table_new2819.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2820.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2821.i = tail call ptr @realloc(ptr %string_table_old2820.i, i32 %string_table_i32_bytes2817.i)
  store ptr %string_table_new2821.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2815.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2812.i

string_table_grow_after2812.i:                    ; preds = %string_table_grow2811.i, %string_table_grow_after2772.i
  %string_ptrs_store_base2822.i = load ptr, ptr @pyib_string_ptrs, align 8
  %34 = sext i32 %new_string_id2808.i to i64
  %string_store_ptr_slot2823.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2822.i, i64 %34
  store ptr %num_str_buf2806.i, ptr %string_store_ptr_slot2823.i, align 8
  %string_lengths_store_base2824.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2825.i = getelementptr inbounds i32, ptr %string_lengths_store_base2824.i, i64 %34
  store i32 %num_str_len2807.i, ptr %string_store_len_slot2825.i, align 4
  %next_string_id2826.i = add i32 %new_string_id2808.i, 1
  store i32 %next_string_id2826.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot2859.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2822.i, i64 7
  %string_ptr2860.i = load ptr, ptr %string_ptr_slot2859.i, align 8
  %string_len_slot2862.i = getelementptr inbounds i32, ptr %string_lengths_store_base2824.i, i64 7
  %string_len2863.i = load i32, ptr %string_len_slot2862.i, align 4
  %string_ptr_slot2865.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2822.i, i64 %33
  %string_ptr2866.i = load ptr, ptr %string_ptr_slot2865.i, align 8
  %string_len_slot2868.i = getelementptr inbounds i32, ptr %string_lengths_store_base2824.i, i64 %33
  %string_len2869.i = load i32, ptr %string_len_slot2868.i, align 4
  %concat_len2870.i = add i32 %string_len2869.i, %string_len2863.i
  %concat_buf_size2871.i = add i32 %concat_len2870.i, 1
  %concat_buf2872.i = tail call ptr @malloc(i32 %concat_buf_size2871.i)
  %concat_copy_lhs2873.i = tail call ptr @memcpy(ptr %concat_buf2872.i, ptr %string_ptr2860.i, i32 %string_len2863.i)
  %35 = sext i32 %string_len2863.i to i64
  %concat_second2874.i = getelementptr inbounds i8, ptr %concat_buf2872.i, i64 %35
  %concat_copy_rhs2875.i = tail call ptr @memcpy(ptr %concat_second2874.i, ptr %string_ptr2866.i, i32 %string_len2869.i)
  %36 = sext i32 %concat_len2870.i to i64
  %concat_terminator2876.i = getelementptr inbounds i8, ptr %concat_buf2872.i, i64 %36
  store i8 0, ptr %concat_terminator2876.i, align 1
  %new_string_id2877.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2878.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2879.not.i = icmp ult i32 %new_string_id2877.i, %string_table_capacity2878.i
  br i1 %string_table_needs_growth2879.not.i, label %string_table_grow_after2881.i, label %string_table_grow2880.i

string_table_grow2880.i:                          ; preds = %string_table_grow_after2812.i
  %string_table_is_empty2882.i = icmp eq i32 %string_table_capacity2878.i, 0
  %string_table_doubled2883.i = shl i32 %string_table_capacity2878.i, 1
  %string_table_new_capacity2884.i = select i1 %string_table_is_empty2882.i, i32 256, i32 %string_table_doubled2883.i
  %string_table_ptr_bytes2885.i = shl i32 %string_table_new_capacity2884.i, 3
  %string_table_i32_bytes2886.i = shl i32 %string_table_new_capacity2884.i, 2
  %string_table_old2887.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2888.i = tail call ptr @realloc(ptr %string_table_old2887.i, i32 %string_table_ptr_bytes2885.i)
  store ptr %string_table_new2888.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2889.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2890.i = tail call ptr @realloc(ptr %string_table_old2889.i, i32 %string_table_i32_bytes2886.i)
  store ptr %string_table_new2890.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2884.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2881.i

string_table_grow_after2881.i:                    ; preds = %string_table_grow2880.i, %string_table_grow_after2812.i
  %string_ptrs_store_base2891.i = load ptr, ptr @pyib_string_ptrs, align 8
  %37 = sext i32 %new_string_id2877.i to i64
  %string_store_ptr_slot2892.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2891.i, i64 %37
  store ptr %concat_buf2872.i, ptr %string_store_ptr_slot2892.i, align 8
  %string_lengths_store_base2893.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2894.i = getelementptr inbounds i32, ptr %string_lengths_store_base2893.i, i64 %37
  store i32 %concat_len2870.i, ptr %string_store_len_slot2894.i, align 4
  %next_string_id2895.i = add i32 %new_string_id2877.i, 1
  store i32 %next_string_id2895.i, ptr @pyib_next_string_id, align 4
  %string_ptr2901.i = load ptr, ptr %string_store_ptr_slot2892.i, align 8
  %string_ptr_slot2906.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2891.i, i64 8
  %string_ptr2907.i = load ptr, ptr %string_ptr_slot2906.i, align 8
  %string_len_slot2909.i = getelementptr inbounds i32, ptr %string_lengths_store_base2893.i, i64 8
  %string_len2910.i = load i32, ptr %string_len_slot2909.i, align 4
  %concat_len2911.i = add i32 %string_len2910.i, %concat_len2870.i
  %concat_buf_size2912.i = add i32 %concat_len2911.i, 1
  %concat_buf2913.i = tail call ptr @malloc(i32 %concat_buf_size2912.i)
  %concat_copy_lhs2914.i = tail call ptr @memcpy(ptr %concat_buf2913.i, ptr %string_ptr2901.i, i32 %concat_len2870.i)
  %concat_second2915.i = getelementptr inbounds i8, ptr %concat_buf2913.i, i64 %36
  %concat_copy_rhs2916.i = tail call ptr @memcpy(ptr %concat_second2915.i, ptr %string_ptr2907.i, i32 %string_len2910.i)
  %38 = sext i32 %concat_len2911.i to i64
  %concat_terminator2917.i = getelementptr inbounds i8, ptr %concat_buf2913.i, i64 %38
  store i8 0, ptr %concat_terminator2917.i, align 1
  %new_string_id2918.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2919.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2920.not.i = icmp ult i32 %new_string_id2918.i, %string_table_capacity2919.i
  br i1 %string_table_needs_growth2920.not.i, label %string_table_grow_after2922.i, label %string_table_grow2921.i

string_table_grow2921.i:                          ; preds = %string_table_grow_after2881.i
  %string_table_is_empty2923.i = icmp eq i32 %string_table_capacity2919.i, 0
  %string_table_doubled2924.i = shl i32 %string_table_capacity2919.i, 1
  %string_table_new_capacity2925.i = select i1 %string_table_is_empty2923.i, i32 256, i32 %string_table_doubled2924.i
  %string_table_ptr_bytes2926.i = shl i32 %string_table_new_capacity2925.i, 3
  %string_table_i32_bytes2927.i = shl i32 %string_table_new_capacity2925.i, 2
  %string_table_old2928.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2929.i = tail call ptr @realloc(ptr %string_table_old2928.i, i32 %string_table_ptr_bytes2926.i)
  store ptr %string_table_new2929.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2930.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2931.i = tail call ptr @realloc(ptr %string_table_old2930.i, i32 %string_table_i32_bytes2927.i)
  store ptr %string_table_new2931.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2925.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2922.i

string_table_grow_after2922.i:                    ; preds = %string_table_grow2921.i, %string_table_grow_after2881.i
  %string_ptrs_store_base2932.i = load ptr, ptr @pyib_string_ptrs, align 8
  %39 = sext i32 %new_string_id2918.i to i64
  %string_store_ptr_slot2933.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2932.i, i64 %39
  store ptr %concat_buf2913.i, ptr %string_store_ptr_slot2933.i, align 8
  %string_lengths_store_base2934.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2935.i = getelementptr inbounds i32, ptr %string_lengths_store_base2934.i, i64 %39
  store i32 %concat_len2911.i, ptr %string_store_len_slot2935.i, align 4
  %next_string_id2936.i = add i32 %new_string_id2918.i, 1
  store i32 %next_string_id2936.i, ptr @pyib_next_string_id, align 4
  %string_ptr2942.i = load ptr, ptr %string_store_ptr_slot2933.i, align 8
  %string_ptr_slot2947.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2932.i, i64 %34
  %string_ptr2948.i = load ptr, ptr %string_ptr_slot2947.i, align 8
  %string_len_slot2950.i = getelementptr inbounds i32, ptr %string_lengths_store_base2934.i, i64 %34
  %string_len2951.i = load i32, ptr %string_len_slot2950.i, align 4
  %concat_len2952.i = add i32 %string_len2951.i, %concat_len2911.i
  %concat_buf_size2953.i = add i32 %concat_len2952.i, 1
  %concat_buf2954.i = tail call ptr @malloc(i32 %concat_buf_size2953.i)
  %concat_copy_lhs2955.i = tail call ptr @memcpy(ptr %concat_buf2954.i, ptr %string_ptr2942.i, i32 %concat_len2911.i)
  %concat_second2956.i = getelementptr inbounds i8, ptr %concat_buf2954.i, i64 %38
  %concat_copy_rhs2957.i = tail call ptr @memcpy(ptr %concat_second2956.i, ptr %string_ptr2948.i, i32 %string_len2951.i)
  %40 = sext i32 %concat_len2952.i to i64
  %concat_terminator2958.i = getelementptr inbounds i8, ptr %concat_buf2954.i, i64 %40
  store i8 0, ptr %concat_terminator2958.i, align 1
  %new_string_id2959.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2960.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2961.not.i = icmp ult i32 %new_string_id2959.i, %string_table_capacity2960.i
  br i1 %string_table_needs_growth2961.not.i, label %string_table_grow_after2963.i, label %string_table_grow2962.i

string_table_grow2962.i:                          ; preds = %string_table_grow_after2922.i
  %string_table_is_empty2964.i = icmp eq i32 %string_table_capacity2960.i, 0
  %string_table_doubled2965.i = shl i32 %string_table_capacity2960.i, 1
  %string_table_new_capacity2966.i = select i1 %string_table_is_empty2964.i, i32 256, i32 %string_table_doubled2965.i
  %string_table_ptr_bytes2967.i = shl i32 %string_table_new_capacity2966.i, 3
  %string_table_i32_bytes2968.i = shl i32 %string_table_new_capacity2966.i, 2
  %string_table_old2969.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2970.i = tail call ptr @realloc(ptr %string_table_old2969.i, i32 %string_table_ptr_bytes2967.i)
  store ptr %string_table_new2970.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2971.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2972.i = tail call ptr @realloc(ptr %string_table_old2971.i, i32 %string_table_i32_bytes2968.i)
  store ptr %string_table_new2972.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2966.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2963.i

string_table_grow_after2963.i:                    ; preds = %string_table_grow2962.i, %string_table_grow_after2922.i
  %string_ptrs_store_base2973.i = load ptr, ptr @pyib_string_ptrs, align 8
  %41 = sext i32 %new_string_id2959.i to i64
  %string_store_ptr_slot2974.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2973.i, i64 %41
  store ptr %concat_buf2954.i, ptr %string_store_ptr_slot2974.i, align 8
  %string_lengths_store_base2975.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2976.i = getelementptr inbounds i32, ptr %string_lengths_store_base2975.i, i64 %41
  store i32 %concat_len2952.i, ptr %string_store_len_slot2976.i, align 4
  %next_string_id2977.i = add i32 %new_string_id2959.i, 1
  store i32 %next_string_id2977.i, ptr @pyib_next_string_id, align 4
  %string_ptr3016.i = load ptr, ptr %string_store_ptr_slot2974.i, align 8
  %puts4268.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3016.i)
  br label %for576_yield.i

for576_yield.i:                                   ; preds = %string_table_grow_after3272.i, %string_table_grow_after2963.i
  %joined_ptr.04276.i = phi double [ %new_string_id_f643287.i, %string_table_grow_after3272.i ], [ 9.000000e+00, %string_table_grow_after2963.i ]
  %iter_next42734275.int.i = phi i32 [ %iter_next.int.i, %string_table_grow_after3272.i ], [ 0, %string_table_grow_after2963.i ]
  %indvar.conv.i = sitofp i32 %iter_next42734275.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter_next42734275.int.i, 1
  %num_str_buf3209.i = tail call ptr @malloc(i32 32)
  %num_str_len3210.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf3209.i, i32 32, ptr nonnull @num_str_fmt.282, double %indvar.conv.i)
  %new_string_id3211.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity3212.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth3213.not.i = icmp ult i32 %new_string_id3211.i, %string_table_capacity3212.i
  br i1 %string_table_needs_growth3213.not.i, label %string_table_grow_after3215.i, label %string_table_grow3214.i

string_table_grow3214.i:                          ; preds = %for576_yield.i
  %string_table_is_empty3216.i = icmp eq i32 %string_table_capacity3212.i, 0
  %string_table_doubled3217.i = shl i32 %string_table_capacity3212.i, 1
  %string_table_new_capacity3218.i = select i1 %string_table_is_empty3216.i, i32 256, i32 %string_table_doubled3217.i
  %string_table_ptr_bytes3219.i = shl i32 %string_table_new_capacity3218.i, 3
  %string_table_i32_bytes3220.i = shl i32 %string_table_new_capacity3218.i, 2
  %string_table_old3221.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new3222.i = tail call ptr @realloc(ptr %string_table_old3221.i, i32 %string_table_ptr_bytes3219.i)
  store ptr %string_table_new3222.i, ptr @pyib_string_ptrs, align 8
  %string_table_old3223.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new3224.i = tail call ptr @realloc(ptr %string_table_old3223.i, i32 %string_table_i32_bytes3220.i)
  store ptr %string_table_new3224.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity3218.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after3215.i

string_table_grow_after3215.i:                    ; preds = %string_table_grow3214.i, %for576_yield.i
  %string_ptrs_store_base3225.i = load ptr, ptr @pyib_string_ptrs, align 8
  %42 = sext i32 %new_string_id3211.i to i64
  %string_store_ptr_slot3226.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3225.i, i64 %42
  store ptr %num_str_buf3209.i, ptr %string_store_ptr_slot3226.i, align 8
  %string_lengths_store_base3227.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot3228.i = getelementptr inbounds i32, ptr %string_lengths_store_base3227.i, i64 %42
  store i32 %num_str_len3210.i, ptr %string_store_len_slot3228.i, align 4
  %next_string_id3229.i = add i32 %new_string_id3211.i, 1
  store i32 %next_string_id3229.i, ptr @pyib_next_string_id, align 4
  %concat_lhs_id3247.i = fptoui double %joined_ptr.04276.i to i32
  %43 = sext i32 %concat_lhs_id3247.i to i64
  %string_ptr_slot3250.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3225.i, i64 %43
  %string_ptr3251.i = load ptr, ptr %string_ptr_slot3250.i, align 8
  %string_len_slot3253.i = getelementptr inbounds i32, ptr %string_lengths_store_base3227.i, i64 %43
  %string_len3254.i = load i32, ptr %string_len_slot3253.i, align 4
  %string_ptr3257.i = load ptr, ptr %string_store_ptr_slot3226.i, align 8
  %concat_len3261.i = add i32 %string_len3254.i, %num_str_len3210.i
  %concat_buf_size3262.i = add i32 %concat_len3261.i, 1
  %concat_buf3263.i = tail call ptr @malloc(i32 %concat_buf_size3262.i)
  %concat_copy_lhs3264.i = tail call ptr @memcpy(ptr %concat_buf3263.i, ptr %string_ptr3251.i, i32 %string_len3254.i)
  %44 = sext i32 %string_len3254.i to i64
  %concat_second3265.i = getelementptr inbounds i8, ptr %concat_buf3263.i, i64 %44
  %concat_copy_rhs3266.i = tail call ptr @memcpy(ptr %concat_second3265.i, ptr %string_ptr3257.i, i32 %num_str_len3210.i)
  %45 = sext i32 %concat_len3261.i to i64
  %concat_terminator3267.i = getelementptr inbounds i8, ptr %concat_buf3263.i, i64 %45
  store i8 0, ptr %concat_terminator3267.i, align 1
  %new_string_id3268.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity3269.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth3270.not.i = icmp ult i32 %new_string_id3268.i, %string_table_capacity3269.i
  br i1 %string_table_needs_growth3270.not.i, label %string_table_grow_after3272.i, label %string_table_grow3271.i

string_table_grow3271.i:                          ; preds = %string_table_grow_after3215.i
  %string_table_is_empty3273.i = icmp eq i32 %string_table_capacity3269.i, 0
  %string_table_doubled3274.i = shl i32 %string_table_capacity3269.i, 1
  %string_table_new_capacity3275.i = select i1 %string_table_is_empty3273.i, i32 256, i32 %string_table_doubled3274.i
  %string_table_ptr_bytes3276.i = shl i32 %string_table_new_capacity3275.i, 3
  %string_table_i32_bytes3277.i = shl i32 %string_table_new_capacity3275.i, 2
  %string_table_old3278.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new3279.i = tail call ptr @realloc(ptr %string_table_old3278.i, i32 %string_table_ptr_bytes3276.i)
  store ptr %string_table_new3279.i, ptr @pyib_string_ptrs, align 8
  %string_table_old3280.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new3281.i = tail call ptr @realloc(ptr %string_table_old3280.i, i32 %string_table_i32_bytes3277.i)
  store ptr %string_table_new3281.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity3275.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after3272.i

string_table_grow_after3272.i:                    ; preds = %string_table_grow3271.i, %string_table_grow_after3215.i
  %string_ptrs_store_base3282.i = load ptr, ptr @pyib_string_ptrs, align 8
  %46 = sext i32 %new_string_id3268.i to i64
  %string_store_ptr_slot3283.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3282.i, i64 %46
  store ptr %concat_buf3263.i, ptr %string_store_ptr_slot3283.i, align 8
  %string_lengths_store_base3284.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot3285.i = getelementptr inbounds i32, ptr %string_lengths_store_base3284.i, i64 %46
  store i32 %concat_len3261.i, ptr %string_store_len_slot3285.i, align 4
  %next_string_id3286.i = add i32 %new_string_id3268.i, 1
  store i32 %next_string_id3286.i, ptr @pyib_next_string_id, align 4
  %new_string_id_f643287.i = uitofp i32 %new_string_id3268.i to double
  %iter_has_next_pos.i = icmp ult i32 %iter_next42734275.int.i, 4
  br i1 %iter_has_next_pos.i, label %for576_yield.i, label %b610.i

string_table_grow3480.i:                          ; preds = %b610.i
  %string_table_is_empty3482.i = icmp eq i32 %string_table_capacity3478.i, 0
  %string_table_doubled3483.i = shl i32 %string_table_capacity3478.i, 1
  %string_table_new_capacity3484.i = select i1 %string_table_is_empty3482.i, i32 256, i32 %string_table_doubled3483.i
  %string_table_ptr_bytes3485.i = shl i32 %string_table_new_capacity3484.i, 3
  %string_table_i32_bytes3486.i = shl i32 %string_table_new_capacity3484.i, 2
  %string_table_old3487.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new3488.i = tail call ptr @realloc(ptr %string_table_old3487.i, i32 %string_table_ptr_bytes3485.i)
  store ptr %string_table_new3488.i, ptr @pyib_string_ptrs, align 8
  %string_table_old3489.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new3490.i = tail call ptr @realloc(ptr %string_table_old3489.i, i32 %string_table_i32_bytes3486.i)
  store ptr %string_table_new3490.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity3484.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after3481.i

string_table_grow_after3481.i:                    ; preds = %string_table_grow3480.i, %b610.i
  %string_ptrs_store_base3491.i = load ptr, ptr @pyib_string_ptrs, align 8
  %47 = sext i32 %new_string_id3477.i to i64
  %string_store_ptr_slot3492.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3491.i, i64 %47
  store ptr %num_str_buf3475.i, ptr %string_store_ptr_slot3492.i, align 8
  %string_lengths_store_base3493.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot3494.i = getelementptr inbounds i32, ptr %string_lengths_store_base3493.i, i64 %47
  store i32 %num_str_len3476.i, ptr %string_store_len_slot3494.i, align 4
  %next_string_id3495.i = add i32 %new_string_id3477.i, 1
  store i32 %next_string_id3495.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot3516.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3491.i, i64 10
  %string_ptr3517.i = load ptr, ptr %string_ptr_slot3516.i, align 8
  %string_len_slot3519.i = getelementptr inbounds i32, ptr %string_lengths_store_base3493.i, i64 10
  %string_len3520.i = load i32, ptr %string_len_slot3519.i, align 4
  %string_ptr3523.i = load ptr, ptr %string_store_ptr_slot3492.i, align 8
  %concat_len3527.i = add i32 %string_len3520.i, %num_str_len3476.i
  %concat_buf_size3528.i = add i32 %concat_len3527.i, 1
  %concat_buf3529.i = tail call ptr @malloc(i32 %concat_buf_size3528.i)
  %concat_copy_lhs3530.i = tail call ptr @memcpy(ptr %concat_buf3529.i, ptr %string_ptr3517.i, i32 %string_len3520.i)
  %48 = sext i32 %string_len3520.i to i64
  %concat_second3531.i = getelementptr inbounds i8, ptr %concat_buf3529.i, i64 %48
  %concat_copy_rhs3532.i = tail call ptr @memcpy(ptr %concat_second3531.i, ptr %string_ptr3523.i, i32 %num_str_len3476.i)
  %49 = sext i32 %concat_len3527.i to i64
  %concat_terminator3533.i = getelementptr inbounds i8, ptr %concat_buf3529.i, i64 %49
  store i8 0, ptr %concat_terminator3533.i, align 1
  %new_string_id3534.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity3535.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth3536.not.i = icmp ult i32 %new_string_id3534.i, %string_table_capacity3535.i
  br i1 %string_table_needs_growth3536.not.i, label %py_main.exit, label %string_table_grow3537.i

string_table_grow3537.i:                          ; preds = %string_table_grow_after3481.i
  %string_table_is_empty3539.i = icmp eq i32 %string_table_capacity3535.i, 0
  %string_table_doubled3540.i = shl i32 %string_table_capacity3535.i, 1
  %string_table_new_capacity3541.i = select i1 %string_table_is_empty3539.i, i32 256, i32 %string_table_doubled3540.i
  %string_table_ptr_bytes3542.i = shl i32 %string_table_new_capacity3541.i, 3
  %string_table_i32_bytes3543.i = shl i32 %string_table_new_capacity3541.i, 2
  %string_table_old3544.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new3545.i = tail call ptr @realloc(ptr %string_table_old3544.i, i32 %string_table_ptr_bytes3542.i)
  store ptr %string_table_new3545.i, ptr @pyib_string_ptrs, align 8
  %string_table_old3546.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new3547.i = tail call ptr @realloc(ptr %string_table_old3546.i, i32 %string_table_i32_bytes3543.i)
  store ptr %string_table_new3547.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity3541.i, ptr @pyib_string_table_capacity, align 4
  br label %py_main.exit

py_main.exit:                                     ; preds = %string_table_grow_after3481.i, %string_table_grow3537.i
  %string_ptrs_store_base3548.i = load ptr, ptr @pyib_string_ptrs, align 8
  %50 = sext i32 %new_string_id3534.i to i64
  %string_store_ptr_slot3549.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3548.i, i64 %50
  store ptr %concat_buf3529.i, ptr %string_store_ptr_slot3549.i, align 8
  %string_lengths_store_base3550.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot3551.i = getelementptr inbounds i32, ptr %string_lengths_store_base3550.i, i64 %50
  store i32 %concat_len3527.i, ptr %string_store_len_slot3551.i, align 4
  %next_string_id3552.i = add i32 %new_string_id3534.i, 1
  store i32 %next_string_id3552.i, ptr @pyib_next_string_id, align 4
  %len_string_f64.i = uitofp i32 %concat_len3527.i to double
  %print_number_call3728.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.302, double %len_string_f64.i)
  %string_ptrs_base3776.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot3777.i = getelementptr inbounds ptr, ptr %string_ptrs_base3776.i, i64 %50
  %string_ptr3778.i = load ptr, ptr %string_ptr_slot3777.i, align 8
  %puts4270.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3778.i)
  %string_ptrs_base3936.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot3937.i = getelementptr inbounds ptr, ptr %string_ptrs_base3936.i, i64 11
  %string_ptr3938.i = load ptr, ptr %string_ptr_slot3937.i, align 8
  %puts4271.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3938.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
