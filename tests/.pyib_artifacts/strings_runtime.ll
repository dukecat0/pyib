; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@pyib_next_string_id = internal unnamed_addr global i32 0
@pyib_string_table_capacity = internal unnamed_addr global i32 0
@num_str_fmt.269 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.288 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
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
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 8, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 5, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 24
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 12
  store i32 2, ptr %string_init_len_slot6, align 4
  %string_init_ptr_slot7 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 32
  store ptr @str_data_4, ptr %string_init_ptr_slot7, align 8
  %string_init_len_slot8 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 16
  store i32 12, ptr %string_init_len_slot8, align 4
  %string_init_ptr_slot9 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 40
  store ptr @str_data_5, ptr %string_init_ptr_slot9, align 8
  %string_init_len_slot10 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 20
  store i32 6, ptr %string_init_len_slot10, align 4
  %string_init_ptr_slot11 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 48
  store ptr @str_data_6, ptr %string_init_ptr_slot11, align 8
  %string_init_len_slot12 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 24
  store i32 2, ptr %string_init_len_slot12, align 4
  %string_init_ptr_slot13 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 56
  store ptr @str_data_7, ptr %string_init_ptr_slot13, align 8
  %string_init_len_slot14 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 28
  store i32 6, ptr %string_init_len_slot14, align 4
  %string_init_ptr_slot15 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 64
  store ptr @str_data_8, ptr %string_init_ptr_slot15, align 8
  %string_init_len_slot16 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 32
  store i32 12, ptr %string_init_len_slot16, align 4
  %string_init_ptr_slot17 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 72
  store ptr @str_data_9, ptr %string_init_ptr_slot17, align 8
  %string_init_len_slot18 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 36
  store i32 0, ptr %string_init_len_slot18, align 4
  %string_init_ptr_slot19 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 80
  store ptr @str_data_10, ptr %string_init_ptr_slot19, align 8
  %string_init_len_slot20 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 40
  store i32 3, ptr %string_init_len_slot20, align 4
  %string_init_ptr_slot21 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 88
  store ptr @str_data_11, ptr %string_init_ptr_slot21, align 8
  %string_init_len_slot22 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 44
  store i32 3, ptr %string_init_len_slot22, align 4
  %string_init_ptr_slot23 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 96
  store ptr @str_data_12, ptr %string_init_ptr_slot23, align 8
  %string_init_len_slot24 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 48
  store i32 4, ptr %string_init_len_slot24, align 4
  %string_init_ptr_slot25 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 104
  store ptr @str_data_13, ptr %string_init_ptr_slot25, align 8
  %string_init_len_slot26 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 52
  store i32 5, ptr %string_init_len_slot26, align 4
  %num_str_buf.i = tail call ptr @malloc(i32 32)
  %num_str_len.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf.i, i32 32, ptr nonnull @num_str_fmt.269, double 4.200000e+01)
  %new_string_id.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth.not.i = icmp ult i32 %new_string_id.i, %string_table_capacity.i
  br i1 %string_table_needs_growth.not.i, label %string_table_grow_after.i, label %string_table_grow.i

b244.i:                                           ; preds = %string_table_grow_after3224.i
  %string_store_ptr_slot3235.i.le = getelementptr inbounds ptr, ptr %string_ptrs_store_base3234.i, i64 %46
  %string_ptr3286.i = load ptr, ptr %string_store_ptr_slot3235.i.le, align 8
  %puts4205.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3286.i)
  %num_str_buf3423.i = tail call ptr @malloc(i32 32)
  %num_str_len3424.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf3423.i, i32 32, ptr nonnull @num_str_fmt.269, double 4.200000e+01)
  %new_string_id3425.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity3426.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth3427.not.i = icmp ult i32 %new_string_id3425.i, %string_table_capacity3426.i
  br i1 %string_table_needs_growth3427.not.i, label %string_table_grow_after3429.i, label %string_table_grow3428.i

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
  %num_str_len103.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf102.i, i32 32, ptr nonnull @num_str_fmt.269, double 8.400000e+01)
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
  %string_ptr158.i = load ptr, ptr %string_store_ptr_slot119.i, align 8
  %puts4193.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr158.i)
  %num_str_buf290.i = tail call ptr @malloc(i32 32)
  %num_str_len291.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf290.i, i32 32, ptr nonnull @num_str_fmt.269, double -7.000000e+00)
  %new_string_id292.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity293.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth294.not.i = icmp ult i32 %new_string_id292.i, %string_table_capacity293.i
  br i1 %string_table_needs_growth294.not.i, label %string_table_grow_after296.i, label %string_table_grow295.i

string_table_grow295.i:                           ; preds = %string_table_grow_after108.i
  %string_table_is_empty297.i = icmp eq i32 %string_table_capacity293.i, 0
  %string_table_doubled298.i = shl i32 %string_table_capacity293.i, 1
  %string_table_new_capacity299.i = select i1 %string_table_is_empty297.i, i32 256, i32 %string_table_doubled298.i
  %string_table_ptr_bytes300.i = shl i32 %string_table_new_capacity299.i, 3
  %string_table_i32_bytes301.i = shl i32 %string_table_new_capacity299.i, 2
  %string_table_old302.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new303.i = tail call ptr @realloc(ptr %string_table_old302.i, i32 %string_table_ptr_bytes300.i)
  store ptr %string_table_new303.i, ptr @pyib_string_ptrs, align 8
  %string_table_old304.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new305.i = tail call ptr @realloc(ptr %string_table_old304.i, i32 %string_table_i32_bytes301.i)
  store ptr %string_table_new305.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity299.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after296.i

string_table_grow_after296.i:                     ; preds = %string_table_grow295.i, %string_table_grow_after108.i
  %string_ptrs_store_base306.i = load ptr, ptr @pyib_string_ptrs, align 8
  %2 = sext i32 %new_string_id292.i to i64
  %string_store_ptr_slot307.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base306.i, i64 %2
  store ptr %num_str_buf290.i, ptr %string_store_ptr_slot307.i, align 8
  %string_lengths_store_base308.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot309.i = getelementptr inbounds i32, ptr %string_lengths_store_base308.i, i64 %2
  store i32 %num_str_len291.i, ptr %string_store_len_slot309.i, align 4
  %next_string_id310.i = add i32 %new_string_id292.i, 1
  store i32 %next_string_id310.i, ptr @pyib_next_string_id, align 4
  %string_ptr346.i = load ptr, ptr %string_store_ptr_slot307.i, align 8
  %puts4194.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr346.i)
  %num_str_buf478.i = tail call ptr @malloc(i32 32)
  %num_str_len479.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf478.i, i32 32, ptr nonnull @num_str_fmt.269, double 3.500000e+00)
  %new_string_id480.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity481.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth482.not.i = icmp ult i32 %new_string_id480.i, %string_table_capacity481.i
  br i1 %string_table_needs_growth482.not.i, label %string_table_grow_after484.i, label %string_table_grow483.i

string_table_grow483.i:                           ; preds = %string_table_grow_after296.i
  %string_table_is_empty485.i = icmp eq i32 %string_table_capacity481.i, 0
  %string_table_doubled486.i = shl i32 %string_table_capacity481.i, 1
  %string_table_new_capacity487.i = select i1 %string_table_is_empty485.i, i32 256, i32 %string_table_doubled486.i
  %string_table_ptr_bytes488.i = shl i32 %string_table_new_capacity487.i, 3
  %string_table_i32_bytes489.i = shl i32 %string_table_new_capacity487.i, 2
  %string_table_old490.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new491.i = tail call ptr @realloc(ptr %string_table_old490.i, i32 %string_table_ptr_bytes488.i)
  store ptr %string_table_new491.i, ptr @pyib_string_ptrs, align 8
  %string_table_old492.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new493.i = tail call ptr @realloc(ptr %string_table_old492.i, i32 %string_table_i32_bytes489.i)
  store ptr %string_table_new493.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity487.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after484.i

string_table_grow_after484.i:                     ; preds = %string_table_grow483.i, %string_table_grow_after296.i
  %string_ptrs_store_base494.i = load ptr, ptr @pyib_string_ptrs, align 8
  %3 = sext i32 %new_string_id480.i to i64
  %string_store_ptr_slot495.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base494.i, i64 %3
  store ptr %num_str_buf478.i, ptr %string_store_ptr_slot495.i, align 8
  %string_lengths_store_base496.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot497.i = getelementptr inbounds i32, ptr %string_lengths_store_base496.i, i64 %3
  store i32 %num_str_len479.i, ptr %string_store_len_slot497.i, align 4
  %next_string_id498.i = add i32 %new_string_id480.i, 1
  store i32 %next_string_id498.i, ptr @pyib_next_string_id, align 4
  %string_ptr534.i = load ptr, ptr %string_store_ptr_slot495.i, align 8
  %puts4195.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr534.i)
  %string_ptrs_base698.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot699.i = getelementptr inbounds nuw i8, ptr %string_ptrs_base698.i, i64 96
  %string_ptr700.i = load ptr, ptr %string_ptr_slot699.i, align 8
  %puts4196.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr700.i)
  %string_ptrs_base866.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot867.i = getelementptr inbounds nuw i8, ptr %string_ptrs_base866.i, i64 104
  %string_ptr868.i = load ptr, ptr %string_ptr_slot867.i, align 8
  %puts4197.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr868.i)
  %string_ptrs_base1032.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr1034.i = load ptr, ptr %string_ptrs_base1032.i, align 8
  %puts4198.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1034.i)
  %num_str_buf1171.i = tail call ptr @malloc(i32 32)
  %num_str_len1172.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1171.i, i32 32, ptr nonnull @num_str_fmt.269, double 4.200000e+01)
  %new_string_id1173.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1174.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1175.not.i = icmp ult i32 %new_string_id1173.i, %string_table_capacity1174.i
  br i1 %string_table_needs_growth1175.not.i, label %string_table_grow_after1177.i, label %string_table_grow1176.i

string_table_grow1176.i:                          ; preds = %string_table_grow_after484.i
  %string_table_is_empty1178.i = icmp eq i32 %string_table_capacity1174.i, 0
  %string_table_doubled1179.i = shl i32 %string_table_capacity1174.i, 1
  %string_table_new_capacity1180.i = select i1 %string_table_is_empty1178.i, i32 256, i32 %string_table_doubled1179.i
  %string_table_ptr_bytes1181.i = shl i32 %string_table_new_capacity1180.i, 3
  %string_table_i32_bytes1182.i = shl i32 %string_table_new_capacity1180.i, 2
  %string_table_old1183.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1184.i = tail call ptr @realloc(ptr %string_table_old1183.i, i32 %string_table_ptr_bytes1181.i)
  store ptr %string_table_new1184.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1185.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1186.i = tail call ptr @realloc(ptr %string_table_old1185.i, i32 %string_table_i32_bytes1182.i)
  store ptr %string_table_new1186.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1180.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1177.i

string_table_grow_after1177.i:                    ; preds = %string_table_grow1176.i, %string_table_grow_after484.i
  %string_ptrs_store_base1187.i = load ptr, ptr @pyib_string_ptrs, align 8
  %4 = sext i32 %new_string_id1173.i to i64
  %string_store_ptr_slot1188.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1187.i, i64 %4
  store ptr %num_str_buf1171.i, ptr %string_store_ptr_slot1188.i, align 8
  %string_lengths_store_base1189.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1190.i = getelementptr inbounds i32, ptr %string_lengths_store_base1189.i, i64 %4
  store i32 %num_str_len1172.i, ptr %string_store_len_slot1190.i, align 4
  %next_string_id1191.i = add i32 %new_string_id1173.i, 1
  store i32 %next_string_id1191.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot1210.i = getelementptr inbounds nuw i8, ptr %string_ptrs_store_base1187.i, i64 8
  %string_ptr1211.i = load ptr, ptr %string_ptr_slot1210.i, align 8
  %string_len_slot.i = getelementptr inbounds nuw i8, ptr %string_lengths_store_base1189.i, i64 4
  %string_len.i = load i32, ptr %string_len_slot.i, align 4
  %string_ptr1214.i = load ptr, ptr %string_store_ptr_slot1188.i, align 8
  %concat_len.i = add i32 %string_len.i, %num_str_len1172.i
  %concat_buf_size.i = add i32 %concat_len.i, 1
  %concat_buf.i = tail call ptr @malloc(i32 %concat_buf_size.i)
  %concat_copy_lhs.i = tail call ptr @memcpy(ptr %concat_buf.i, ptr %string_ptr1211.i, i32 %string_len.i)
  %5 = sext i32 %string_len.i to i64
  %concat_second.i = getelementptr inbounds i8, ptr %concat_buf.i, i64 %5
  %concat_copy_rhs.i = tail call ptr @memcpy(ptr %concat_second.i, ptr %string_ptr1214.i, i32 %num_str_len1172.i)
  %6 = sext i32 %concat_len.i to i64
  %concat_terminator.i = getelementptr inbounds i8, ptr %concat_buf.i, i64 %6
  store i8 0, ptr %concat_terminator.i, align 1
  %new_string_id1218.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1219.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1220.not.i = icmp ult i32 %new_string_id1218.i, %string_table_capacity1219.i
  br i1 %string_table_needs_growth1220.not.i, label %string_table_grow_after1222.i, label %string_table_grow1221.i

string_table_grow1221.i:                          ; preds = %string_table_grow_after1177.i
  %string_table_is_empty1223.i = icmp eq i32 %string_table_capacity1219.i, 0
  %string_table_doubled1224.i = shl i32 %string_table_capacity1219.i, 1
  %string_table_new_capacity1225.i = select i1 %string_table_is_empty1223.i, i32 256, i32 %string_table_doubled1224.i
  %string_table_ptr_bytes1226.i = shl i32 %string_table_new_capacity1225.i, 3
  %string_table_i32_bytes1227.i = shl i32 %string_table_new_capacity1225.i, 2
  %string_table_old1228.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1229.i = tail call ptr @realloc(ptr %string_table_old1228.i, i32 %string_table_ptr_bytes1226.i)
  store ptr %string_table_new1229.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1230.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1231.i = tail call ptr @realloc(ptr %string_table_old1230.i, i32 %string_table_i32_bytes1227.i)
  store ptr %string_table_new1231.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1225.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1222.i

string_table_grow_after1222.i:                    ; preds = %string_table_grow1221.i, %string_table_grow_after1177.i
  %string_ptrs_store_base1232.i = load ptr, ptr @pyib_string_ptrs, align 8
  %7 = sext i32 %new_string_id1218.i to i64
  %string_store_ptr_slot1233.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1232.i, i64 %7
  store ptr %concat_buf.i, ptr %string_store_ptr_slot1233.i, align 8
  %string_lengths_store_base1234.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1235.i = getelementptr inbounds i32, ptr %string_lengths_store_base1234.i, i64 %7
  store i32 %concat_len.i, ptr %string_store_len_slot1235.i, align 4
  %next_string_id1236.i = add i32 %new_string_id1218.i, 1
  store i32 %next_string_id1236.i, ptr @pyib_next_string_id, align 4
  %string_ptr1272.i = load ptr, ptr %string_store_ptr_slot1233.i, align 8
  %puts4199.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1272.i)
  %num_str_buf1405.i = tail call ptr @malloc(i32 32)
  %num_str_len1406.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1405.i, i32 32, ptr nonnull @num_str_fmt.269, double 4.200000e+01)
  %new_string_id1407.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1408.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1409.not.i = icmp ult i32 %new_string_id1407.i, %string_table_capacity1408.i
  br i1 %string_table_needs_growth1409.not.i, label %string_table_grow_after1411.i, label %string_table_grow1410.i

string_table_grow1410.i:                          ; preds = %string_table_grow_after1222.i
  %string_table_is_empty1412.i = icmp eq i32 %string_table_capacity1408.i, 0
  %string_table_doubled1413.i = shl i32 %string_table_capacity1408.i, 1
  %string_table_new_capacity1414.i = select i1 %string_table_is_empty1412.i, i32 256, i32 %string_table_doubled1413.i
  %string_table_ptr_bytes1415.i = shl i32 %string_table_new_capacity1414.i, 3
  %string_table_i32_bytes1416.i = shl i32 %string_table_new_capacity1414.i, 2
  %string_table_old1417.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1418.i = tail call ptr @realloc(ptr %string_table_old1417.i, i32 %string_table_ptr_bytes1415.i)
  store ptr %string_table_new1418.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1419.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1420.i = tail call ptr @realloc(ptr %string_table_old1419.i, i32 %string_table_i32_bytes1416.i)
  store ptr %string_table_new1420.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1414.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1411.i

string_table_grow_after1411.i:                    ; preds = %string_table_grow1410.i, %string_table_grow_after1222.i
  %string_ptrs_store_base1421.i = load ptr, ptr @pyib_string_ptrs, align 8
  %8 = sext i32 %new_string_id1407.i to i64
  %string_store_ptr_slot1422.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1421.i, i64 %8
  store ptr %num_str_buf1405.i, ptr %string_store_ptr_slot1422.i, align 8
  %string_lengths_store_base1423.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1424.i = getelementptr inbounds i32, ptr %string_lengths_store_base1423.i, i64 %8
  store i32 %num_str_len1406.i, ptr %string_store_len_slot1424.i, align 4
  %next_string_id1425.i = add i32 %new_string_id1407.i, 1
  store i32 %next_string_id1425.i, ptr @pyib_next_string_id, align 4
  %string_ptr1451.i = load ptr, ptr %string_store_ptr_slot1422.i, align 8
  %string_ptr_slot1456.i = getelementptr inbounds nuw i8, ptr %string_ptrs_store_base1421.i, i64 16
  %string_ptr1457.i = load ptr, ptr %string_ptr_slot1456.i, align 8
  %string_len_slot1459.i = getelementptr inbounds nuw i8, ptr %string_lengths_store_base1423.i, i64 8
  %string_len1460.i = load i32, ptr %string_len_slot1459.i, align 4
  %concat_len1461.i = add i32 %string_len1460.i, %num_str_len1406.i
  %concat_buf_size1462.i = add i32 %concat_len1461.i, 1
  %concat_buf1463.i = tail call ptr @malloc(i32 %concat_buf_size1462.i)
  %concat_copy_lhs1464.i = tail call ptr @memcpy(ptr %concat_buf1463.i, ptr %string_ptr1451.i, i32 %num_str_len1406.i)
  %9 = sext i32 %num_str_len1406.i to i64
  %concat_second1465.i = getelementptr inbounds i8, ptr %concat_buf1463.i, i64 %9
  %concat_copy_rhs1466.i = tail call ptr @memcpy(ptr %concat_second1465.i, ptr %string_ptr1457.i, i32 %string_len1460.i)
  %10 = sext i32 %concat_len1461.i to i64
  %concat_terminator1467.i = getelementptr inbounds i8, ptr %concat_buf1463.i, i64 %10
  store i8 0, ptr %concat_terminator1467.i, align 1
  %new_string_id1468.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1469.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1470.not.i = icmp ult i32 %new_string_id1468.i, %string_table_capacity1469.i
  br i1 %string_table_needs_growth1470.not.i, label %string_table_grow_after1472.i, label %string_table_grow1471.i

string_table_grow1471.i:                          ; preds = %string_table_grow_after1411.i
  %string_table_is_empty1473.i = icmp eq i32 %string_table_capacity1469.i, 0
  %string_table_doubled1474.i = shl i32 %string_table_capacity1469.i, 1
  %string_table_new_capacity1475.i = select i1 %string_table_is_empty1473.i, i32 256, i32 %string_table_doubled1474.i
  %string_table_ptr_bytes1476.i = shl i32 %string_table_new_capacity1475.i, 3
  %string_table_i32_bytes1477.i = shl i32 %string_table_new_capacity1475.i, 2
  %string_table_old1478.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1479.i = tail call ptr @realloc(ptr %string_table_old1478.i, i32 %string_table_ptr_bytes1476.i)
  store ptr %string_table_new1479.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1480.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1481.i = tail call ptr @realloc(ptr %string_table_old1480.i, i32 %string_table_i32_bytes1477.i)
  store ptr %string_table_new1481.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1475.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1472.i

string_table_grow_after1472.i:                    ; preds = %string_table_grow1471.i, %string_table_grow_after1411.i
  %string_ptrs_store_base1482.i = load ptr, ptr @pyib_string_ptrs, align 8
  %11 = sext i32 %new_string_id1468.i to i64
  %string_store_ptr_slot1483.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1482.i, i64 %11
  store ptr %concat_buf1463.i, ptr %string_store_ptr_slot1483.i, align 8
  %string_lengths_store_base1484.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1485.i = getelementptr inbounds i32, ptr %string_lengths_store_base1484.i, i64 %11
  store i32 %concat_len1461.i, ptr %string_store_len_slot1485.i, align 4
  %next_string_id1486.i = add i32 %new_string_id1468.i, 1
  store i32 %next_string_id1486.i, ptr @pyib_next_string_id, align 4
  %num_str_buf1523.i = tail call ptr @malloc(i32 32)
  %num_str_len1524.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1523.i, i32 32, ptr nonnull @num_str_fmt.269, double 4.300000e+01)
  %new_string_id1525.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1526.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1527.not.i = icmp ult i32 %new_string_id1525.i, %string_table_capacity1526.i
  br i1 %string_table_needs_growth1527.not.i, label %string_table_grow_after1529.i, label %string_table_grow1528.i

string_table_grow1528.i:                          ; preds = %string_table_grow_after1472.i
  %string_table_is_empty1530.i = icmp eq i32 %string_table_capacity1526.i, 0
  %string_table_doubled1531.i = shl i32 %string_table_capacity1526.i, 1
  %string_table_new_capacity1532.i = select i1 %string_table_is_empty1530.i, i32 256, i32 %string_table_doubled1531.i
  %string_table_ptr_bytes1533.i = shl i32 %string_table_new_capacity1532.i, 3
  %string_table_i32_bytes1534.i = shl i32 %string_table_new_capacity1532.i, 2
  %string_table_old1535.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1536.i = tail call ptr @realloc(ptr %string_table_old1535.i, i32 %string_table_ptr_bytes1533.i)
  store ptr %string_table_new1536.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1537.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1538.i = tail call ptr @realloc(ptr %string_table_old1537.i, i32 %string_table_i32_bytes1534.i)
  store ptr %string_table_new1538.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1532.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1529.i

string_table_grow_after1529.i:                    ; preds = %string_table_grow1528.i, %string_table_grow_after1472.i
  %string_ptrs_store_base1539.i = load ptr, ptr @pyib_string_ptrs, align 8
  %12 = sext i32 %new_string_id1525.i to i64
  %string_store_ptr_slot1540.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1539.i, i64 %12
  store ptr %num_str_buf1523.i, ptr %string_store_ptr_slot1540.i, align 8
  %string_lengths_store_base1541.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1542.i = getelementptr inbounds i32, ptr %string_lengths_store_base1541.i, i64 %12
  store i32 %num_str_len1524.i, ptr %string_store_len_slot1542.i, align 4
  %next_string_id1543.i = add i32 %new_string_id1525.i, 1
  store i32 %next_string_id1543.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot1564.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1539.i, i64 %11
  %string_ptr1565.i = load ptr, ptr %string_ptr_slot1564.i, align 8
  %string_len_slot1567.i = getelementptr inbounds i32, ptr %string_lengths_store_base1541.i, i64 %11
  %string_len1568.i = load i32, ptr %string_len_slot1567.i, align 4
  %string_ptr1571.i = load ptr, ptr %string_store_ptr_slot1540.i, align 8
  %concat_len1575.i = add i32 %string_len1568.i, %num_str_len1524.i
  %concat_buf_size1576.i = add i32 %concat_len1575.i, 1
  %concat_buf1577.i = tail call ptr @malloc(i32 %concat_buf_size1576.i)
  %concat_copy_lhs1578.i = tail call ptr @memcpy(ptr %concat_buf1577.i, ptr %string_ptr1565.i, i32 %string_len1568.i)
  %13 = sext i32 %string_len1568.i to i64
  %concat_second1579.i = getelementptr inbounds i8, ptr %concat_buf1577.i, i64 %13
  %concat_copy_rhs1580.i = tail call ptr @memcpy(ptr %concat_second1579.i, ptr %string_ptr1571.i, i32 %num_str_len1524.i)
  %14 = sext i32 %concat_len1575.i to i64
  %concat_terminator1581.i = getelementptr inbounds i8, ptr %concat_buf1577.i, i64 %14
  store i8 0, ptr %concat_terminator1581.i, align 1
  %new_string_id1582.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1583.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1584.not.i = icmp ult i32 %new_string_id1582.i, %string_table_capacity1583.i
  br i1 %string_table_needs_growth1584.not.i, label %string_table_grow_after1586.i, label %string_table_grow1585.i

string_table_grow1585.i:                          ; preds = %string_table_grow_after1529.i
  %string_table_is_empty1587.i = icmp eq i32 %string_table_capacity1583.i, 0
  %string_table_doubled1588.i = shl i32 %string_table_capacity1583.i, 1
  %string_table_new_capacity1589.i = select i1 %string_table_is_empty1587.i, i32 256, i32 %string_table_doubled1588.i
  %string_table_ptr_bytes1590.i = shl i32 %string_table_new_capacity1589.i, 3
  %string_table_i32_bytes1591.i = shl i32 %string_table_new_capacity1589.i, 2
  %string_table_old1592.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1593.i = tail call ptr @realloc(ptr %string_table_old1592.i, i32 %string_table_ptr_bytes1590.i)
  store ptr %string_table_new1593.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1594.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1595.i = tail call ptr @realloc(ptr %string_table_old1594.i, i32 %string_table_i32_bytes1591.i)
  store ptr %string_table_new1595.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1589.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1586.i

string_table_grow_after1586.i:                    ; preds = %string_table_grow1585.i, %string_table_grow_after1529.i
  %string_ptrs_store_base1596.i = load ptr, ptr @pyib_string_ptrs, align 8
  %15 = sext i32 %new_string_id1582.i to i64
  %string_store_ptr_slot1597.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1596.i, i64 %15
  store ptr %concat_buf1577.i, ptr %string_store_ptr_slot1597.i, align 8
  %string_lengths_store_base1598.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1599.i = getelementptr inbounds i32, ptr %string_lengths_store_base1598.i, i64 %15
  store i32 %concat_len1575.i, ptr %string_store_len_slot1599.i, align 4
  %next_string_id1600.i = add i32 %new_string_id1582.i, 1
  store i32 %next_string_id1600.i, ptr @pyib_next_string_id, align 4
  %string_ptr1636.i = load ptr, ptr %string_store_ptr_slot1597.i, align 8
  %puts4200.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1636.i)
  %num_str_buf1773.i = tail call ptr @malloc(i32 32)
  %num_str_len1774.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1773.i, i32 32, ptr nonnull @num_str_fmt.269, double 4.200000e+01)
  %new_string_id1775.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1776.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1777.not.i = icmp ult i32 %new_string_id1775.i, %string_table_capacity1776.i
  br i1 %string_table_needs_growth1777.not.i, label %string_table_grow_after1779.i, label %string_table_grow1778.i

string_table_grow1778.i:                          ; preds = %string_table_grow_after1586.i
  %string_table_is_empty1780.i = icmp eq i32 %string_table_capacity1776.i, 0
  %string_table_doubled1781.i = shl i32 %string_table_capacity1776.i, 1
  %string_table_new_capacity1782.i = select i1 %string_table_is_empty1780.i, i32 256, i32 %string_table_doubled1781.i
  %string_table_ptr_bytes1783.i = shl i32 %string_table_new_capacity1782.i, 3
  %string_table_i32_bytes1784.i = shl i32 %string_table_new_capacity1782.i, 2
  %string_table_old1785.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1786.i = tail call ptr @realloc(ptr %string_table_old1785.i, i32 %string_table_ptr_bytes1783.i)
  store ptr %string_table_new1786.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1787.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1788.i = tail call ptr @realloc(ptr %string_table_old1787.i, i32 %string_table_i32_bytes1784.i)
  store ptr %string_table_new1788.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1782.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1779.i

string_table_grow_after1779.i:                    ; preds = %string_table_grow1778.i, %string_table_grow_after1586.i
  %string_ptrs_store_base1789.i = load ptr, ptr @pyib_string_ptrs, align 8
  %16 = sext i32 %new_string_id1775.i to i64
  %string_store_ptr_slot1790.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1789.i, i64 %16
  store ptr %num_str_buf1773.i, ptr %string_store_ptr_slot1790.i, align 8
  %string_lengths_store_base1791.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1792.i = getelementptr inbounds i32, ptr %string_lengths_store_base1791.i, i64 %16
  store i32 %num_str_len1774.i, ptr %string_store_len_slot1792.i, align 4
  %next_string_id1793.i = add i32 %new_string_id1775.i, 1
  store i32 %next_string_id1793.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot1814.i = getelementptr inbounds nuw i8, ptr %string_ptrs_store_base1789.i, i64 24
  %string_ptr1815.i = load ptr, ptr %string_ptr_slot1814.i, align 8
  %string_len_slot1817.i = getelementptr inbounds nuw i8, ptr %string_lengths_store_base1791.i, i64 12
  %string_len1818.i = load i32, ptr %string_len_slot1817.i, align 4
  %string_ptr1821.i = load ptr, ptr %string_store_ptr_slot1790.i, align 8
  %concat_len1825.i = add i32 %string_len1818.i, %num_str_len1774.i
  %concat_buf_size1826.i = add i32 %concat_len1825.i, 1
  %concat_buf1827.i = tail call ptr @malloc(i32 %concat_buf_size1826.i)
  %concat_copy_lhs1828.i = tail call ptr @memcpy(ptr %concat_buf1827.i, ptr %string_ptr1815.i, i32 %string_len1818.i)
  %17 = sext i32 %string_len1818.i to i64
  %concat_second1829.i = getelementptr inbounds i8, ptr %concat_buf1827.i, i64 %17
  %concat_copy_rhs1830.i = tail call ptr @memcpy(ptr %concat_second1829.i, ptr %string_ptr1821.i, i32 %num_str_len1774.i)
  %18 = sext i32 %concat_len1825.i to i64
  %concat_terminator1831.i = getelementptr inbounds i8, ptr %concat_buf1827.i, i64 %18
  store i8 0, ptr %concat_terminator1831.i, align 1
  %new_string_id1832.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1833.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1834.not.i = icmp ult i32 %new_string_id1832.i, %string_table_capacity1833.i
  br i1 %string_table_needs_growth1834.not.i, label %string_table_grow_after1836.i, label %string_table_grow1835.i

string_table_grow1835.i:                          ; preds = %string_table_grow_after1779.i
  %string_table_is_empty1837.i = icmp eq i32 %string_table_capacity1833.i, 0
  %string_table_doubled1838.i = shl i32 %string_table_capacity1833.i, 1
  %string_table_new_capacity1839.i = select i1 %string_table_is_empty1837.i, i32 256, i32 %string_table_doubled1838.i
  %string_table_ptr_bytes1840.i = shl i32 %string_table_new_capacity1839.i, 3
  %string_table_i32_bytes1841.i = shl i32 %string_table_new_capacity1839.i, 2
  %string_table_old1842.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1843.i = tail call ptr @realloc(ptr %string_table_old1842.i, i32 %string_table_ptr_bytes1840.i)
  store ptr %string_table_new1843.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1844.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1845.i = tail call ptr @realloc(ptr %string_table_old1844.i, i32 %string_table_i32_bytes1841.i)
  store ptr %string_table_new1845.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1839.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1836.i

string_table_grow_after1836.i:                    ; preds = %string_table_grow1835.i, %string_table_grow_after1779.i
  %string_ptrs_store_base1846.i = load ptr, ptr @pyib_string_ptrs, align 8
  %19 = sext i32 %new_string_id1832.i to i64
  %string_store_ptr_slot1847.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1846.i, i64 %19
  store ptr %concat_buf1827.i, ptr %string_store_ptr_slot1847.i, align 8
  %string_lengths_store_base1848.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1849.i = getelementptr inbounds i32, ptr %string_lengths_store_base1848.i, i64 %19
  store i32 %concat_len1825.i, ptr %string_store_len_slot1849.i, align 4
  %next_string_id1850.i = add i32 %new_string_id1832.i, 1
  store i32 %next_string_id1850.i, ptr @pyib_next_string_id, align 4
  %string_ptr1886.i = load ptr, ptr %string_store_ptr_slot1847.i, align 8
  %puts4201.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1886.i)
  %num_str_buf2019.i = tail call ptr @malloc(i32 32)
  %num_str_len2020.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf2019.i, i32 32, ptr nonnull @num_str_fmt.269, double 4.200000e+01)
  %new_string_id2021.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2022.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2023.not.i = icmp ult i32 %new_string_id2021.i, %string_table_capacity2022.i
  br i1 %string_table_needs_growth2023.not.i, label %string_table_grow_after2025.i, label %string_table_grow2024.i

string_table_grow2024.i:                          ; preds = %string_table_grow_after1836.i
  %string_table_is_empty2026.i = icmp eq i32 %string_table_capacity2022.i, 0
  %string_table_doubled2027.i = shl i32 %string_table_capacity2022.i, 1
  %string_table_new_capacity2028.i = select i1 %string_table_is_empty2026.i, i32 256, i32 %string_table_doubled2027.i
  %string_table_ptr_bytes2029.i = shl i32 %string_table_new_capacity2028.i, 3
  %string_table_i32_bytes2030.i = shl i32 %string_table_new_capacity2028.i, 2
  %string_table_old2031.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2032.i = tail call ptr @realloc(ptr %string_table_old2031.i, i32 %string_table_ptr_bytes2029.i)
  store ptr %string_table_new2032.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2033.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2034.i = tail call ptr @realloc(ptr %string_table_old2033.i, i32 %string_table_i32_bytes2030.i)
  store ptr %string_table_new2034.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2028.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2025.i

string_table_grow_after2025.i:                    ; preds = %string_table_grow2024.i, %string_table_grow_after1836.i
  %string_ptrs_store_base2035.i = load ptr, ptr @pyib_string_ptrs, align 8
  %20 = sext i32 %new_string_id2021.i to i64
  %string_store_ptr_slot2036.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2035.i, i64 %20
  store ptr %num_str_buf2019.i, ptr %string_store_ptr_slot2036.i, align 8
  %string_lengths_store_base2037.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2038.i = getelementptr inbounds i32, ptr %string_lengths_store_base2037.i, i64 %20
  store i32 %num_str_len2020.i, ptr %string_store_len_slot2038.i, align 4
  %next_string_id2039.i = add i32 %new_string_id2021.i, 1
  store i32 %next_string_id2039.i, ptr @pyib_next_string_id, align 4
  %num_str_buf2081.i = tail call ptr @malloc(i32 32)
  %num_str_len2082.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf2081.i, i32 32, ptr nonnull @num_str_fmt.269, double 8.400000e+01)
  %new_string_id2083.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2084.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2085.not.i = icmp ult i32 %new_string_id2083.i, %string_table_capacity2084.i
  br i1 %string_table_needs_growth2085.not.i, label %string_table_grow_after2087.i, label %string_table_grow2086.i

string_table_grow2086.i:                          ; preds = %string_table_grow_after2025.i
  %string_table_is_empty2088.i = icmp eq i32 %string_table_capacity2084.i, 0
  %string_table_doubled2089.i = shl i32 %string_table_capacity2084.i, 1
  %string_table_new_capacity2090.i = select i1 %string_table_is_empty2088.i, i32 256, i32 %string_table_doubled2089.i
  %string_table_ptr_bytes2091.i = shl i32 %string_table_new_capacity2090.i, 3
  %string_table_i32_bytes2092.i = shl i32 %string_table_new_capacity2090.i, 2
  %string_table_old2093.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2094.i = tail call ptr @realloc(ptr %string_table_old2093.i, i32 %string_table_ptr_bytes2091.i)
  store ptr %string_table_new2094.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2095.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2096.i = tail call ptr @realloc(ptr %string_table_old2095.i, i32 %string_table_i32_bytes2092.i)
  store ptr %string_table_new2096.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2090.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2087.i

string_table_grow_after2087.i:                    ; preds = %string_table_grow2086.i, %string_table_grow_after2025.i
  %string_ptrs_store_base2097.i = load ptr, ptr @pyib_string_ptrs, align 8
  %21 = sext i32 %new_string_id2083.i to i64
  %string_store_ptr_slot2098.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2097.i, i64 %21
  store ptr %num_str_buf2081.i, ptr %string_store_ptr_slot2098.i, align 8
  %string_lengths_store_base2099.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2100.i = getelementptr inbounds i32, ptr %string_lengths_store_base2099.i, i64 %21
  store i32 %num_str_len2082.i, ptr %string_store_len_slot2100.i, align 4
  %next_string_id2101.i = add i32 %new_string_id2083.i, 1
  store i32 %next_string_id2101.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot2128.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2097.i, i64 %20
  %string_ptr2129.i = load ptr, ptr %string_ptr_slot2128.i, align 8
  %string_len_slot2131.i = getelementptr inbounds i32, ptr %string_lengths_store_base2099.i, i64 %20
  %string_len2132.i = load i32, ptr %string_len_slot2131.i, align 4
  %string_ptr_slot2134.i = getelementptr inbounds nuw i8, ptr %string_ptrs_store_base2097.i, i64 32
  %string_ptr2135.i = load ptr, ptr %string_ptr_slot2134.i, align 8
  %string_len_slot2137.i = getelementptr inbounds nuw i8, ptr %string_lengths_store_base2099.i, i64 16
  %string_len2138.i = load i32, ptr %string_len_slot2137.i, align 4
  %concat_len2139.i = add i32 %string_len2138.i, %string_len2132.i
  %concat_buf_size2140.i = add i32 %concat_len2139.i, 1
  %concat_buf2141.i = tail call ptr @malloc(i32 %concat_buf_size2140.i)
  %concat_copy_lhs2142.i = tail call ptr @memcpy(ptr %concat_buf2141.i, ptr %string_ptr2129.i, i32 %string_len2132.i)
  %22 = sext i32 %string_len2132.i to i64
  %concat_second2143.i = getelementptr inbounds i8, ptr %concat_buf2141.i, i64 %22
  %concat_copy_rhs2144.i = tail call ptr @memcpy(ptr %concat_second2143.i, ptr %string_ptr2135.i, i32 %string_len2138.i)
  %23 = sext i32 %concat_len2139.i to i64
  %concat_terminator2145.i = getelementptr inbounds i8, ptr %concat_buf2141.i, i64 %23
  store i8 0, ptr %concat_terminator2145.i, align 1
  %new_string_id2146.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2147.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2148.not.i = icmp ult i32 %new_string_id2146.i, %string_table_capacity2147.i
  br i1 %string_table_needs_growth2148.not.i, label %string_table_grow_after2150.i, label %string_table_grow2149.i

string_table_grow2149.i:                          ; preds = %string_table_grow_after2087.i
  %string_table_is_empty2151.i = icmp eq i32 %string_table_capacity2147.i, 0
  %string_table_doubled2152.i = shl i32 %string_table_capacity2147.i, 1
  %string_table_new_capacity2153.i = select i1 %string_table_is_empty2151.i, i32 256, i32 %string_table_doubled2152.i
  %string_table_ptr_bytes2154.i = shl i32 %string_table_new_capacity2153.i, 3
  %string_table_i32_bytes2155.i = shl i32 %string_table_new_capacity2153.i, 2
  %string_table_old2156.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2157.i = tail call ptr @realloc(ptr %string_table_old2156.i, i32 %string_table_ptr_bytes2154.i)
  store ptr %string_table_new2157.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2158.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2159.i = tail call ptr @realloc(ptr %string_table_old2158.i, i32 %string_table_i32_bytes2155.i)
  store ptr %string_table_new2159.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2153.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2150.i

string_table_grow_after2150.i:                    ; preds = %string_table_grow2149.i, %string_table_grow_after2087.i
  %string_ptrs_store_base2160.i = load ptr, ptr @pyib_string_ptrs, align 8
  %24 = sext i32 %new_string_id2146.i to i64
  %string_store_ptr_slot2161.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2160.i, i64 %24
  store ptr %concat_buf2141.i, ptr %string_store_ptr_slot2161.i, align 8
  %string_lengths_store_base2162.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2163.i = getelementptr inbounds i32, ptr %string_lengths_store_base2162.i, i64 %24
  store i32 %concat_len2139.i, ptr %string_store_len_slot2163.i, align 4
  %next_string_id2164.i = add i32 %new_string_id2146.i, 1
  store i32 %next_string_id2164.i, ptr @pyib_next_string_id, align 4
  %string_ptr2170.i = load ptr, ptr %string_store_ptr_slot2161.i, align 8
  %string_ptr_slot2175.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2160.i, i64 %21
  %string_ptr2176.i = load ptr, ptr %string_ptr_slot2175.i, align 8
  %string_len_slot2178.i = getelementptr inbounds i32, ptr %string_lengths_store_base2162.i, i64 %21
  %string_len2179.i = load i32, ptr %string_len_slot2178.i, align 4
  %concat_len2180.i = add i32 %string_len2179.i, %concat_len2139.i
  %concat_buf_size2181.i = add i32 %concat_len2180.i, 1
  %concat_buf2182.i = tail call ptr @malloc(i32 %concat_buf_size2181.i)
  %concat_copy_lhs2183.i = tail call ptr @memcpy(ptr %concat_buf2182.i, ptr %string_ptr2170.i, i32 %concat_len2139.i)
  %concat_second2184.i = getelementptr inbounds i8, ptr %concat_buf2182.i, i64 %23
  %concat_copy_rhs2185.i = tail call ptr @memcpy(ptr %concat_second2184.i, ptr %string_ptr2176.i, i32 %string_len2179.i)
  %25 = sext i32 %concat_len2180.i to i64
  %concat_terminator2186.i = getelementptr inbounds i8, ptr %concat_buf2182.i, i64 %25
  store i8 0, ptr %concat_terminator2186.i, align 1
  %new_string_id2187.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2188.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2189.not.i = icmp ult i32 %new_string_id2187.i, %string_table_capacity2188.i
  br i1 %string_table_needs_growth2189.not.i, label %string_table_grow_after2191.i, label %string_table_grow2190.i

string_table_grow2190.i:                          ; preds = %string_table_grow_after2150.i
  %string_table_is_empty2192.i = icmp eq i32 %string_table_capacity2188.i, 0
  %string_table_doubled2193.i = shl i32 %string_table_capacity2188.i, 1
  %string_table_new_capacity2194.i = select i1 %string_table_is_empty2192.i, i32 256, i32 %string_table_doubled2193.i
  %string_table_ptr_bytes2195.i = shl i32 %string_table_new_capacity2194.i, 3
  %string_table_i32_bytes2196.i = shl i32 %string_table_new_capacity2194.i, 2
  %string_table_old2197.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2198.i = tail call ptr @realloc(ptr %string_table_old2197.i, i32 %string_table_ptr_bytes2195.i)
  store ptr %string_table_new2198.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2199.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2200.i = tail call ptr @realloc(ptr %string_table_old2199.i, i32 %string_table_i32_bytes2196.i)
  store ptr %string_table_new2200.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2194.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2191.i

string_table_grow_after2191.i:                    ; preds = %string_table_grow2190.i, %string_table_grow_after2150.i
  %string_ptrs_store_base2201.i = load ptr, ptr @pyib_string_ptrs, align 8
  %26 = sext i32 %new_string_id2187.i to i64
  %string_store_ptr_slot2202.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2201.i, i64 %26
  store ptr %concat_buf2182.i, ptr %string_store_ptr_slot2202.i, align 8
  %string_lengths_store_base2203.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2204.i = getelementptr inbounds i32, ptr %string_lengths_store_base2203.i, i64 %26
  store i32 %concat_len2180.i, ptr %string_store_len_slot2204.i, align 4
  %next_string_id2205.i = add i32 %new_string_id2187.i, 1
  store i32 %next_string_id2205.i, ptr @pyib_next_string_id, align 4
  %string_ptr2241.i = load ptr, ptr %string_store_ptr_slot2202.i, align 8
  %puts4202.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2241.i)
  %num_str_buf2402.i = tail call ptr @malloc(i32 32)
  %num_str_len2403.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf2402.i, i32 32, ptr nonnull @num_str_fmt.269, double 4.200000e+01)
  %new_string_id2404.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2405.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2406.not.i = icmp ult i32 %new_string_id2404.i, %string_table_capacity2405.i
  br i1 %string_table_needs_growth2406.not.i, label %string_table_grow_after2408.i, label %string_table_grow2407.i

string_table_grow2407.i:                          ; preds = %string_table_grow_after2191.i
  %string_table_is_empty2409.i = icmp eq i32 %string_table_capacity2405.i, 0
  %string_table_doubled2410.i = shl i32 %string_table_capacity2405.i, 1
  %string_table_new_capacity2411.i = select i1 %string_table_is_empty2409.i, i32 256, i32 %string_table_doubled2410.i
  %string_table_ptr_bytes2412.i = shl i32 %string_table_new_capacity2411.i, 3
  %string_table_i32_bytes2413.i = shl i32 %string_table_new_capacity2411.i, 2
  %string_table_old2414.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2415.i = tail call ptr @realloc(ptr %string_table_old2414.i, i32 %string_table_ptr_bytes2412.i)
  store ptr %string_table_new2415.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2416.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2417.i = tail call ptr @realloc(ptr %string_table_old2416.i, i32 %string_table_i32_bytes2413.i)
  store ptr %string_table_new2417.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2411.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2408.i

string_table_grow_after2408.i:                    ; preds = %string_table_grow2407.i, %string_table_grow_after2191.i
  %string_ptrs_store_base2418.i = load ptr, ptr @pyib_string_ptrs, align 8
  %27 = sext i32 %new_string_id2404.i to i64
  %string_store_ptr_slot2419.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2418.i, i64 %27
  store ptr %num_str_buf2402.i, ptr %string_store_ptr_slot2419.i, align 8
  %string_lengths_store_base2420.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2421.i = getelementptr inbounds i32, ptr %string_lengths_store_base2420.i, i64 %27
  store i32 %num_str_len2403.i, ptr %string_store_len_slot2421.i, align 4
  %next_string_id2422.i = add i32 %new_string_id2404.i, 1
  store i32 %next_string_id2422.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot2473.i = getelementptr inbounds nuw i8, ptr %string_ptrs_store_base2418.i, i64 40
  %string_ptr2474.i = load ptr, ptr %string_ptr_slot2473.i, align 8
  %string_len_slot2476.i = getelementptr inbounds nuw i8, ptr %string_lengths_store_base2420.i, i64 20
  %string_len2477.i = load i32, ptr %string_len_slot2476.i, align 4
  %string_ptr_slot2479.i = getelementptr inbounds nuw i8, ptr %string_ptrs_store_base2418.i, i64 48
  %string_ptr2480.i = load ptr, ptr %string_ptr_slot2479.i, align 8
  %string_len_slot2482.i = getelementptr inbounds nuw i8, ptr %string_lengths_store_base2420.i, i64 24
  %string_len2483.i = load i32, ptr %string_len_slot2482.i, align 4
  %concat_len2484.i = add i32 %string_len2483.i, %string_len2477.i
  %concat_buf_size2485.i = add i32 %concat_len2484.i, 1
  %concat_buf2486.i = tail call ptr @malloc(i32 %concat_buf_size2485.i)
  %concat_copy_lhs2487.i = tail call ptr @memcpy(ptr %concat_buf2486.i, ptr %string_ptr2474.i, i32 %string_len2477.i)
  %28 = sext i32 %string_len2477.i to i64
  %concat_second2488.i = getelementptr inbounds i8, ptr %concat_buf2486.i, i64 %28
  %concat_copy_rhs2489.i = tail call ptr @memcpy(ptr %concat_second2488.i, ptr %string_ptr2480.i, i32 %string_len2483.i)
  %29 = sext i32 %concat_len2484.i to i64
  %concat_terminator2490.i = getelementptr inbounds i8, ptr %concat_buf2486.i, i64 %29
  store i8 0, ptr %concat_terminator2490.i, align 1
  %new_string_id2491.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2492.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2493.not.i = icmp ult i32 %new_string_id2491.i, %string_table_capacity2492.i
  br i1 %string_table_needs_growth2493.not.i, label %string_table_grow_after2495.i, label %string_table_grow2494.i

string_table_grow2494.i:                          ; preds = %string_table_grow_after2408.i
  %string_table_is_empty2496.i = icmp eq i32 %string_table_capacity2492.i, 0
  %string_table_doubled2497.i = shl i32 %string_table_capacity2492.i, 1
  %string_table_new_capacity2498.i = select i1 %string_table_is_empty2496.i, i32 256, i32 %string_table_doubled2497.i
  %string_table_ptr_bytes2499.i = shl i32 %string_table_new_capacity2498.i, 3
  %string_table_i32_bytes2500.i = shl i32 %string_table_new_capacity2498.i, 2
  %string_table_old2501.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2502.i = tail call ptr @realloc(ptr %string_table_old2501.i, i32 %string_table_ptr_bytes2499.i)
  store ptr %string_table_new2502.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2503.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2504.i = tail call ptr @realloc(ptr %string_table_old2503.i, i32 %string_table_i32_bytes2500.i)
  store ptr %string_table_new2504.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2498.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2495.i

string_table_grow_after2495.i:                    ; preds = %string_table_grow2494.i, %string_table_grow_after2408.i
  %string_ptrs_store_base2505.i = load ptr, ptr @pyib_string_ptrs, align 8
  %30 = sext i32 %new_string_id2491.i to i64
  %string_store_ptr_slot2506.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2505.i, i64 %30
  store ptr %concat_buf2486.i, ptr %string_store_ptr_slot2506.i, align 8
  %string_lengths_store_base2507.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2508.i = getelementptr inbounds i32, ptr %string_lengths_store_base2507.i, i64 %30
  store i32 %concat_len2484.i, ptr %string_store_len_slot2508.i, align 4
  %next_string_id2509.i = add i32 %new_string_id2491.i, 1
  store i32 %next_string_id2509.i, ptr @pyib_next_string_id, align 4
  %string_ptr2515.i = load ptr, ptr %string_store_ptr_slot2506.i, align 8
  %string_ptr_slot2520.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2505.i, i64 %27
  %string_ptr2521.i = load ptr, ptr %string_ptr_slot2520.i, align 8
  %string_len_slot2523.i = getelementptr inbounds i32, ptr %string_lengths_store_base2507.i, i64 %27
  %string_len2524.i = load i32, ptr %string_len_slot2523.i, align 4
  %concat_len2525.i = add i32 %string_len2524.i, %concat_len2484.i
  %concat_buf_size2526.i = add i32 %concat_len2525.i, 1
  %concat_buf2527.i = tail call ptr @malloc(i32 %concat_buf_size2526.i)
  %concat_copy_lhs2528.i = tail call ptr @memcpy(ptr %concat_buf2527.i, ptr %string_ptr2515.i, i32 %concat_len2484.i)
  %concat_second2529.i = getelementptr inbounds i8, ptr %concat_buf2527.i, i64 %29
  %concat_copy_rhs2530.i = tail call ptr @memcpy(ptr %concat_second2529.i, ptr %string_ptr2521.i, i32 %string_len2524.i)
  %31 = sext i32 %concat_len2525.i to i64
  %concat_terminator2531.i = getelementptr inbounds i8, ptr %concat_buf2527.i, i64 %31
  store i8 0, ptr %concat_terminator2531.i, align 1
  %new_string_id2532.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2533.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2534.not.i = icmp ult i32 %new_string_id2532.i, %string_table_capacity2533.i
  br i1 %string_table_needs_growth2534.not.i, label %string_table_grow_after2536.i, label %string_table_grow2535.i

string_table_grow2535.i:                          ; preds = %string_table_grow_after2495.i
  %string_table_is_empty2537.i = icmp eq i32 %string_table_capacity2533.i, 0
  %string_table_doubled2538.i = shl i32 %string_table_capacity2533.i, 1
  %string_table_new_capacity2539.i = select i1 %string_table_is_empty2537.i, i32 256, i32 %string_table_doubled2538.i
  %string_table_ptr_bytes2540.i = shl i32 %string_table_new_capacity2539.i, 3
  %string_table_i32_bytes2541.i = shl i32 %string_table_new_capacity2539.i, 2
  %string_table_old2542.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2543.i = tail call ptr @realloc(ptr %string_table_old2542.i, i32 %string_table_ptr_bytes2540.i)
  store ptr %string_table_new2543.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2544.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2545.i = tail call ptr @realloc(ptr %string_table_old2544.i, i32 %string_table_i32_bytes2541.i)
  store ptr %string_table_new2545.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2539.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2536.i

string_table_grow_after2536.i:                    ; preds = %string_table_grow2535.i, %string_table_grow_after2495.i
  %string_ptrs_store_base2546.i = load ptr, ptr @pyib_string_ptrs, align 8
  %32 = sext i32 %new_string_id2532.i to i64
  %string_store_ptr_slot2547.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2546.i, i64 %32
  store ptr %concat_buf2527.i, ptr %string_store_ptr_slot2547.i, align 8
  %string_lengths_store_base2548.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2549.i = getelementptr inbounds i32, ptr %string_lengths_store_base2548.i, i64 %32
  store i32 %concat_len2525.i, ptr %string_store_len_slot2549.i, align 4
  %next_string_id2550.i = add i32 %new_string_id2532.i, 1
  store i32 %next_string_id2550.i, ptr @pyib_next_string_id, align 4
  %string_ptr2586.i = load ptr, ptr %string_store_ptr_slot2547.i, align 8
  %puts4203.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2586.i)
  %num_str_buf2722.i = tail call ptr @malloc(i32 32)
  %num_str_len2723.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf2722.i, i32 32, ptr nonnull @num_str_fmt.269, double 7.000000e+00)
  %new_string_id2724.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2725.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2726.not.i = icmp ult i32 %new_string_id2724.i, %string_table_capacity2725.i
  br i1 %string_table_needs_growth2726.not.i, label %string_table_grow_after2728.i, label %string_table_grow2727.i

string_table_grow2727.i:                          ; preds = %string_table_grow_after2536.i
  %string_table_is_empty2729.i = icmp eq i32 %string_table_capacity2725.i, 0
  %string_table_doubled2730.i = shl i32 %string_table_capacity2725.i, 1
  %string_table_new_capacity2731.i = select i1 %string_table_is_empty2729.i, i32 256, i32 %string_table_doubled2730.i
  %string_table_ptr_bytes2732.i = shl i32 %string_table_new_capacity2731.i, 3
  %string_table_i32_bytes2733.i = shl i32 %string_table_new_capacity2731.i, 2
  %string_table_old2734.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2735.i = tail call ptr @realloc(ptr %string_table_old2734.i, i32 %string_table_ptr_bytes2732.i)
  store ptr %string_table_new2735.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2736.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2737.i = tail call ptr @realloc(ptr %string_table_old2736.i, i32 %string_table_i32_bytes2733.i)
  store ptr %string_table_new2737.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2731.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2728.i

string_table_grow_after2728.i:                    ; preds = %string_table_grow2727.i, %string_table_grow_after2536.i
  %string_ptrs_store_base2738.i = load ptr, ptr @pyib_string_ptrs, align 8
  %33 = sext i32 %new_string_id2724.i to i64
  %string_store_ptr_slot2739.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2738.i, i64 %33
  store ptr %num_str_buf2722.i, ptr %string_store_ptr_slot2739.i, align 8
  %string_lengths_store_base2740.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2741.i = getelementptr inbounds i32, ptr %string_lengths_store_base2740.i, i64 %33
  store i32 %num_str_len2723.i, ptr %string_store_len_slot2741.i, align 4
  %next_string_id2742.i = add i32 %new_string_id2724.i, 1
  store i32 %next_string_id2742.i, ptr @pyib_next_string_id, align 4
  %num_str_buf2762.i = tail call ptr @malloc(i32 32)
  %num_str_len2763.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf2762.i, i32 32, ptr nonnull @num_str_fmt.269, double 1.200000e+01)
  %new_string_id2764.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2765.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2766.not.i = icmp ult i32 %new_string_id2764.i, %string_table_capacity2765.i
  br i1 %string_table_needs_growth2766.not.i, label %string_table_grow_after2768.i, label %string_table_grow2767.i

string_table_grow2767.i:                          ; preds = %string_table_grow_after2728.i
  %string_table_is_empty2769.i = icmp eq i32 %string_table_capacity2765.i, 0
  %string_table_doubled2770.i = shl i32 %string_table_capacity2765.i, 1
  %string_table_new_capacity2771.i = select i1 %string_table_is_empty2769.i, i32 256, i32 %string_table_doubled2770.i
  %string_table_ptr_bytes2772.i = shl i32 %string_table_new_capacity2771.i, 3
  %string_table_i32_bytes2773.i = shl i32 %string_table_new_capacity2771.i, 2
  %string_table_old2774.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2775.i = tail call ptr @realloc(ptr %string_table_old2774.i, i32 %string_table_ptr_bytes2772.i)
  store ptr %string_table_new2775.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2776.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2777.i = tail call ptr @realloc(ptr %string_table_old2776.i, i32 %string_table_i32_bytes2773.i)
  store ptr %string_table_new2777.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2771.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2768.i

string_table_grow_after2768.i:                    ; preds = %string_table_grow2767.i, %string_table_grow_after2728.i
  %string_ptrs_store_base2778.i = load ptr, ptr @pyib_string_ptrs, align 8
  %34 = sext i32 %new_string_id2764.i to i64
  %string_store_ptr_slot2779.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2778.i, i64 %34
  store ptr %num_str_buf2762.i, ptr %string_store_ptr_slot2779.i, align 8
  %string_lengths_store_base2780.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2781.i = getelementptr inbounds i32, ptr %string_lengths_store_base2780.i, i64 %34
  store i32 %num_str_len2763.i, ptr %string_store_len_slot2781.i, align 4
  %next_string_id2782.i = add i32 %new_string_id2764.i, 1
  store i32 %next_string_id2782.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot2815.i = getelementptr inbounds nuw i8, ptr %string_ptrs_store_base2778.i, i64 56
  %string_ptr2816.i = load ptr, ptr %string_ptr_slot2815.i, align 8
  %string_len_slot2818.i = getelementptr inbounds nuw i8, ptr %string_lengths_store_base2780.i, i64 28
  %string_len2819.i = load i32, ptr %string_len_slot2818.i, align 4
  %string_ptr_slot2821.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2778.i, i64 %33
  %string_ptr2822.i = load ptr, ptr %string_ptr_slot2821.i, align 8
  %string_len_slot2824.i = getelementptr inbounds i32, ptr %string_lengths_store_base2780.i, i64 %33
  %string_len2825.i = load i32, ptr %string_len_slot2824.i, align 4
  %concat_len2826.i = add i32 %string_len2825.i, %string_len2819.i
  %concat_buf_size2827.i = add i32 %concat_len2826.i, 1
  %concat_buf2828.i = tail call ptr @malloc(i32 %concat_buf_size2827.i)
  %concat_copy_lhs2829.i = tail call ptr @memcpy(ptr %concat_buf2828.i, ptr %string_ptr2816.i, i32 %string_len2819.i)
  %35 = sext i32 %string_len2819.i to i64
  %concat_second2830.i = getelementptr inbounds i8, ptr %concat_buf2828.i, i64 %35
  %concat_copy_rhs2831.i = tail call ptr @memcpy(ptr %concat_second2830.i, ptr %string_ptr2822.i, i32 %string_len2825.i)
  %36 = sext i32 %concat_len2826.i to i64
  %concat_terminator2832.i = getelementptr inbounds i8, ptr %concat_buf2828.i, i64 %36
  store i8 0, ptr %concat_terminator2832.i, align 1
  %new_string_id2833.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2834.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2835.not.i = icmp ult i32 %new_string_id2833.i, %string_table_capacity2834.i
  br i1 %string_table_needs_growth2835.not.i, label %string_table_grow_after2837.i, label %string_table_grow2836.i

string_table_grow2836.i:                          ; preds = %string_table_grow_after2768.i
  %string_table_is_empty2838.i = icmp eq i32 %string_table_capacity2834.i, 0
  %string_table_doubled2839.i = shl i32 %string_table_capacity2834.i, 1
  %string_table_new_capacity2840.i = select i1 %string_table_is_empty2838.i, i32 256, i32 %string_table_doubled2839.i
  %string_table_ptr_bytes2841.i = shl i32 %string_table_new_capacity2840.i, 3
  %string_table_i32_bytes2842.i = shl i32 %string_table_new_capacity2840.i, 2
  %string_table_old2843.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2844.i = tail call ptr @realloc(ptr %string_table_old2843.i, i32 %string_table_ptr_bytes2841.i)
  store ptr %string_table_new2844.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2845.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2846.i = tail call ptr @realloc(ptr %string_table_old2845.i, i32 %string_table_i32_bytes2842.i)
  store ptr %string_table_new2846.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2840.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2837.i

string_table_grow_after2837.i:                    ; preds = %string_table_grow2836.i, %string_table_grow_after2768.i
  %string_ptrs_store_base2847.i = load ptr, ptr @pyib_string_ptrs, align 8
  %37 = sext i32 %new_string_id2833.i to i64
  %string_store_ptr_slot2848.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2847.i, i64 %37
  store ptr %concat_buf2828.i, ptr %string_store_ptr_slot2848.i, align 8
  %string_lengths_store_base2849.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2850.i = getelementptr inbounds i32, ptr %string_lengths_store_base2849.i, i64 %37
  store i32 %concat_len2826.i, ptr %string_store_len_slot2850.i, align 4
  %next_string_id2851.i = add i32 %new_string_id2833.i, 1
  store i32 %next_string_id2851.i, ptr @pyib_next_string_id, align 4
  %string_ptr2857.i = load ptr, ptr %string_store_ptr_slot2848.i, align 8
  %string_ptr_slot2862.i = getelementptr inbounds nuw i8, ptr %string_ptrs_store_base2847.i, i64 64
  %string_ptr2863.i = load ptr, ptr %string_ptr_slot2862.i, align 8
  %string_len_slot2865.i = getelementptr inbounds nuw i8, ptr %string_lengths_store_base2849.i, i64 32
  %string_len2866.i = load i32, ptr %string_len_slot2865.i, align 4
  %concat_len2867.i = add i32 %string_len2866.i, %concat_len2826.i
  %concat_buf_size2868.i = add i32 %concat_len2867.i, 1
  %concat_buf2869.i = tail call ptr @malloc(i32 %concat_buf_size2868.i)
  %concat_copy_lhs2870.i = tail call ptr @memcpy(ptr %concat_buf2869.i, ptr %string_ptr2857.i, i32 %concat_len2826.i)
  %concat_second2871.i = getelementptr inbounds i8, ptr %concat_buf2869.i, i64 %36
  %concat_copy_rhs2872.i = tail call ptr @memcpy(ptr %concat_second2871.i, ptr %string_ptr2863.i, i32 %string_len2866.i)
  %38 = sext i32 %concat_len2867.i to i64
  %concat_terminator2873.i = getelementptr inbounds i8, ptr %concat_buf2869.i, i64 %38
  store i8 0, ptr %concat_terminator2873.i, align 1
  %new_string_id2874.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2875.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2876.not.i = icmp ult i32 %new_string_id2874.i, %string_table_capacity2875.i
  br i1 %string_table_needs_growth2876.not.i, label %string_table_grow_after2878.i, label %string_table_grow2877.i

string_table_grow2877.i:                          ; preds = %string_table_grow_after2837.i
  %string_table_is_empty2879.i = icmp eq i32 %string_table_capacity2875.i, 0
  %string_table_doubled2880.i = shl i32 %string_table_capacity2875.i, 1
  %string_table_new_capacity2881.i = select i1 %string_table_is_empty2879.i, i32 256, i32 %string_table_doubled2880.i
  %string_table_ptr_bytes2882.i = shl i32 %string_table_new_capacity2881.i, 3
  %string_table_i32_bytes2883.i = shl i32 %string_table_new_capacity2881.i, 2
  %string_table_old2884.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2885.i = tail call ptr @realloc(ptr %string_table_old2884.i, i32 %string_table_ptr_bytes2882.i)
  store ptr %string_table_new2885.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2886.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2887.i = tail call ptr @realloc(ptr %string_table_old2886.i, i32 %string_table_i32_bytes2883.i)
  store ptr %string_table_new2887.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2881.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2878.i

string_table_grow_after2878.i:                    ; preds = %string_table_grow2877.i, %string_table_grow_after2837.i
  %string_ptrs_store_base2888.i = load ptr, ptr @pyib_string_ptrs, align 8
  %39 = sext i32 %new_string_id2874.i to i64
  %string_store_ptr_slot2889.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2888.i, i64 %39
  store ptr %concat_buf2869.i, ptr %string_store_ptr_slot2889.i, align 8
  %string_lengths_store_base2890.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2891.i = getelementptr inbounds i32, ptr %string_lengths_store_base2890.i, i64 %39
  store i32 %concat_len2867.i, ptr %string_store_len_slot2891.i, align 4
  %next_string_id2892.i = add i32 %new_string_id2874.i, 1
  store i32 %next_string_id2892.i, ptr @pyib_next_string_id, align 4
  %string_ptr2898.i = load ptr, ptr %string_store_ptr_slot2889.i, align 8
  %string_ptr_slot2903.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2888.i, i64 %34
  %string_ptr2904.i = load ptr, ptr %string_ptr_slot2903.i, align 8
  %string_len_slot2906.i = getelementptr inbounds i32, ptr %string_lengths_store_base2890.i, i64 %34
  %string_len2907.i = load i32, ptr %string_len_slot2906.i, align 4
  %concat_len2908.i = add i32 %string_len2907.i, %concat_len2867.i
  %concat_buf_size2909.i = add i32 %concat_len2908.i, 1
  %concat_buf2910.i = tail call ptr @malloc(i32 %concat_buf_size2909.i)
  %concat_copy_lhs2911.i = tail call ptr @memcpy(ptr %concat_buf2910.i, ptr %string_ptr2898.i, i32 %concat_len2867.i)
  %concat_second2912.i = getelementptr inbounds i8, ptr %concat_buf2910.i, i64 %38
  %concat_copy_rhs2913.i = tail call ptr @memcpy(ptr %concat_second2912.i, ptr %string_ptr2904.i, i32 %string_len2907.i)
  %40 = sext i32 %concat_len2908.i to i64
  %concat_terminator2914.i = getelementptr inbounds i8, ptr %concat_buf2910.i, i64 %40
  store i8 0, ptr %concat_terminator2914.i, align 1
  %new_string_id2915.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity2916.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth2917.not.i = icmp ult i32 %new_string_id2915.i, %string_table_capacity2916.i
  br i1 %string_table_needs_growth2917.not.i, label %string_table_grow_after2919.i, label %string_table_grow2918.i

string_table_grow2918.i:                          ; preds = %string_table_grow_after2878.i
  %string_table_is_empty2920.i = icmp eq i32 %string_table_capacity2916.i, 0
  %string_table_doubled2921.i = shl i32 %string_table_capacity2916.i, 1
  %string_table_new_capacity2922.i = select i1 %string_table_is_empty2920.i, i32 256, i32 %string_table_doubled2921.i
  %string_table_ptr_bytes2923.i = shl i32 %string_table_new_capacity2922.i, 3
  %string_table_i32_bytes2924.i = shl i32 %string_table_new_capacity2922.i, 2
  %string_table_old2925.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new2926.i = tail call ptr @realloc(ptr %string_table_old2925.i, i32 %string_table_ptr_bytes2923.i)
  store ptr %string_table_new2926.i, ptr @pyib_string_ptrs, align 8
  %string_table_old2927.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new2928.i = tail call ptr @realloc(ptr %string_table_old2927.i, i32 %string_table_i32_bytes2924.i)
  store ptr %string_table_new2928.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity2922.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after2919.i

string_table_grow_after2919.i:                    ; preds = %string_table_grow2918.i, %string_table_grow_after2878.i
  %string_ptrs_store_base2929.i = load ptr, ptr @pyib_string_ptrs, align 8
  %41 = sext i32 %new_string_id2915.i to i64
  %string_store_ptr_slot2930.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base2929.i, i64 %41
  store ptr %concat_buf2910.i, ptr %string_store_ptr_slot2930.i, align 8
  %string_lengths_store_base2931.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot2932.i = getelementptr inbounds i32, ptr %string_lengths_store_base2931.i, i64 %41
  store i32 %concat_len2908.i, ptr %string_store_len_slot2932.i, align 4
  %next_string_id2933.i = add i32 %new_string_id2915.i, 1
  store i32 %next_string_id2933.i, ptr @pyib_next_string_id, align 4
  %string_ptr2969.i = load ptr, ptr %string_store_ptr_slot2930.i, align 8
  %puts4204.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2969.i)
  br label %for226_yield.i

for226_yield.i:                                   ; preds = %string_table_grow_after3224.i, %string_table_grow_after2919.i
  %joined_ptr.04212.i = phi double [ %new_string_id_f643239.i, %string_table_grow_after3224.i ], [ 9.000000e+00, %string_table_grow_after2919.i ]
  %iter_next42094211.int.i = phi i32 [ %iter_next.int.i, %string_table_grow_after3224.i ], [ 0, %string_table_grow_after2919.i ]
  %indvar.conv.i = uitofp nneg i32 %iter_next42094211.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter_next42094211.int.i, 1
  %num_str_buf3161.i = tail call ptr @malloc(i32 32)
  %num_str_len3162.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf3161.i, i32 32, ptr nonnull @num_str_fmt.269, double %indvar.conv.i)
  %new_string_id3163.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity3164.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth3165.not.i = icmp ult i32 %new_string_id3163.i, %string_table_capacity3164.i
  br i1 %string_table_needs_growth3165.not.i, label %string_table_grow_after3167.i, label %string_table_grow3166.i

string_table_grow3166.i:                          ; preds = %for226_yield.i
  %string_table_is_empty3168.i = icmp eq i32 %string_table_capacity3164.i, 0
  %string_table_doubled3169.i = shl i32 %string_table_capacity3164.i, 1
  %string_table_new_capacity3170.i = select i1 %string_table_is_empty3168.i, i32 256, i32 %string_table_doubled3169.i
  %string_table_ptr_bytes3171.i = shl i32 %string_table_new_capacity3170.i, 3
  %string_table_i32_bytes3172.i = shl i32 %string_table_new_capacity3170.i, 2
  %string_table_old3173.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new3174.i = tail call ptr @realloc(ptr %string_table_old3173.i, i32 %string_table_ptr_bytes3171.i)
  store ptr %string_table_new3174.i, ptr @pyib_string_ptrs, align 8
  %string_table_old3175.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new3176.i = tail call ptr @realloc(ptr %string_table_old3175.i, i32 %string_table_i32_bytes3172.i)
  store ptr %string_table_new3176.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity3170.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after3167.i

string_table_grow_after3167.i:                    ; preds = %string_table_grow3166.i, %for226_yield.i
  %string_ptrs_store_base3177.i = load ptr, ptr @pyib_string_ptrs, align 8
  %42 = sext i32 %new_string_id3163.i to i64
  %string_store_ptr_slot3178.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3177.i, i64 %42
  store ptr %num_str_buf3161.i, ptr %string_store_ptr_slot3178.i, align 8
  %string_lengths_store_base3179.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot3180.i = getelementptr inbounds i32, ptr %string_lengths_store_base3179.i, i64 %42
  store i32 %num_str_len3162.i, ptr %string_store_len_slot3180.i, align 4
  %next_string_id3181.i = add i32 %new_string_id3163.i, 1
  store i32 %next_string_id3181.i, ptr @pyib_next_string_id, align 4
  %concat_lhs_id3199.i = fptoui double %joined_ptr.04212.i to i32
  %43 = sext i32 %concat_lhs_id3199.i to i64
  %string_ptr_slot3202.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3177.i, i64 %43
  %string_ptr3203.i = load ptr, ptr %string_ptr_slot3202.i, align 8
  %string_len_slot3205.i = getelementptr inbounds i32, ptr %string_lengths_store_base3179.i, i64 %43
  %string_len3206.i = load i32, ptr %string_len_slot3205.i, align 4
  %string_ptr3209.i = load ptr, ptr %string_store_ptr_slot3178.i, align 8
  %concat_len3213.i = add i32 %string_len3206.i, %num_str_len3162.i
  %concat_buf_size3214.i = add i32 %concat_len3213.i, 1
  %concat_buf3215.i = tail call ptr @malloc(i32 %concat_buf_size3214.i)
  %concat_copy_lhs3216.i = tail call ptr @memcpy(ptr %concat_buf3215.i, ptr %string_ptr3203.i, i32 %string_len3206.i)
  %44 = sext i32 %string_len3206.i to i64
  %concat_second3217.i = getelementptr inbounds i8, ptr %concat_buf3215.i, i64 %44
  %concat_copy_rhs3218.i = tail call ptr @memcpy(ptr %concat_second3217.i, ptr %string_ptr3209.i, i32 %num_str_len3162.i)
  %45 = sext i32 %concat_len3213.i to i64
  %concat_terminator3219.i = getelementptr inbounds i8, ptr %concat_buf3215.i, i64 %45
  store i8 0, ptr %concat_terminator3219.i, align 1
  %new_string_id3220.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity3221.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth3222.not.i = icmp ult i32 %new_string_id3220.i, %string_table_capacity3221.i
  br i1 %string_table_needs_growth3222.not.i, label %string_table_grow_after3224.i, label %string_table_grow3223.i

string_table_grow3223.i:                          ; preds = %string_table_grow_after3167.i
  %string_table_is_empty3225.i = icmp eq i32 %string_table_capacity3221.i, 0
  %string_table_doubled3226.i = shl i32 %string_table_capacity3221.i, 1
  %string_table_new_capacity3227.i = select i1 %string_table_is_empty3225.i, i32 256, i32 %string_table_doubled3226.i
  %string_table_ptr_bytes3228.i = shl i32 %string_table_new_capacity3227.i, 3
  %string_table_i32_bytes3229.i = shl i32 %string_table_new_capacity3227.i, 2
  %string_table_old3230.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new3231.i = tail call ptr @realloc(ptr %string_table_old3230.i, i32 %string_table_ptr_bytes3228.i)
  store ptr %string_table_new3231.i, ptr @pyib_string_ptrs, align 8
  %string_table_old3232.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new3233.i = tail call ptr @realloc(ptr %string_table_old3232.i, i32 %string_table_i32_bytes3229.i)
  store ptr %string_table_new3233.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity3227.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after3224.i

string_table_grow_after3224.i:                    ; preds = %string_table_grow3223.i, %string_table_grow_after3167.i
  %string_ptrs_store_base3234.i = load ptr, ptr @pyib_string_ptrs, align 8
  %46 = sext i32 %new_string_id3220.i to i64
  %string_store_ptr_slot3235.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3234.i, i64 %46
  store ptr %concat_buf3215.i, ptr %string_store_ptr_slot3235.i, align 8
  %string_lengths_store_base3236.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot3237.i = getelementptr inbounds i32, ptr %string_lengths_store_base3236.i, i64 %46
  store i32 %concat_len3213.i, ptr %string_store_len_slot3237.i, align 4
  %next_string_id3238.i = add i32 %new_string_id3220.i, 1
  store i32 %next_string_id3238.i, ptr @pyib_next_string_id, align 4
  %new_string_id_f643239.i = uitofp i32 %new_string_id3220.i to double
  %iter_has_next_pos.i = icmp samesign ult i32 %iter_next42094211.int.i, 4
  br i1 %iter_has_next_pos.i, label %for226_yield.i, label %b244.i

string_table_grow3428.i:                          ; preds = %b244.i
  %string_table_is_empty3430.i = icmp eq i32 %string_table_capacity3426.i, 0
  %string_table_doubled3431.i = shl i32 %string_table_capacity3426.i, 1
  %string_table_new_capacity3432.i = select i1 %string_table_is_empty3430.i, i32 256, i32 %string_table_doubled3431.i
  %string_table_ptr_bytes3433.i = shl i32 %string_table_new_capacity3432.i, 3
  %string_table_i32_bytes3434.i = shl i32 %string_table_new_capacity3432.i, 2
  %string_table_old3435.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new3436.i = tail call ptr @realloc(ptr %string_table_old3435.i, i32 %string_table_ptr_bytes3433.i)
  store ptr %string_table_new3436.i, ptr @pyib_string_ptrs, align 8
  %string_table_old3437.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new3438.i = tail call ptr @realloc(ptr %string_table_old3437.i, i32 %string_table_i32_bytes3434.i)
  store ptr %string_table_new3438.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity3432.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after3429.i

string_table_grow_after3429.i:                    ; preds = %string_table_grow3428.i, %b244.i
  %string_ptrs_store_base3439.i = load ptr, ptr @pyib_string_ptrs, align 8
  %47 = sext i32 %new_string_id3425.i to i64
  %string_store_ptr_slot3440.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3439.i, i64 %47
  store ptr %num_str_buf3423.i, ptr %string_store_ptr_slot3440.i, align 8
  %string_lengths_store_base3441.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot3442.i = getelementptr inbounds i32, ptr %string_lengths_store_base3441.i, i64 %47
  store i32 %num_str_len3424.i, ptr %string_store_len_slot3442.i, align 4
  %next_string_id3443.i = add i32 %new_string_id3425.i, 1
  store i32 %next_string_id3443.i, ptr @pyib_next_string_id, align 4
  %string_ptr_slot3464.i = getelementptr inbounds nuw i8, ptr %string_ptrs_store_base3439.i, i64 80
  %string_ptr3465.i = load ptr, ptr %string_ptr_slot3464.i, align 8
  %string_len_slot3467.i = getelementptr inbounds nuw i8, ptr %string_lengths_store_base3441.i, i64 40
  %string_len3468.i = load i32, ptr %string_len_slot3467.i, align 4
  %string_ptr3471.i = load ptr, ptr %string_store_ptr_slot3440.i, align 8
  %concat_len3475.i = add i32 %string_len3468.i, %num_str_len3424.i
  %concat_buf_size3476.i = add i32 %concat_len3475.i, 1
  %concat_buf3477.i = tail call ptr @malloc(i32 %concat_buf_size3476.i)
  %concat_copy_lhs3478.i = tail call ptr @memcpy(ptr %concat_buf3477.i, ptr %string_ptr3465.i, i32 %string_len3468.i)
  %48 = sext i32 %string_len3468.i to i64
  %concat_second3479.i = getelementptr inbounds i8, ptr %concat_buf3477.i, i64 %48
  %concat_copy_rhs3480.i = tail call ptr @memcpy(ptr %concat_second3479.i, ptr %string_ptr3471.i, i32 %num_str_len3424.i)
  %49 = sext i32 %concat_len3475.i to i64
  %concat_terminator3481.i = getelementptr inbounds i8, ptr %concat_buf3477.i, i64 %49
  store i8 0, ptr %concat_terminator3481.i, align 1
  %new_string_id3482.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity3483.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth3484.not.i = icmp ult i32 %new_string_id3482.i, %string_table_capacity3483.i
  br i1 %string_table_needs_growth3484.not.i, label %py_main.exit, label %string_table_grow3485.i

string_table_grow3485.i:                          ; preds = %string_table_grow_after3429.i
  %string_table_is_empty3487.i = icmp eq i32 %string_table_capacity3483.i, 0
  %string_table_doubled3488.i = shl i32 %string_table_capacity3483.i, 1
  %string_table_new_capacity3489.i = select i1 %string_table_is_empty3487.i, i32 256, i32 %string_table_doubled3488.i
  %string_table_ptr_bytes3490.i = shl i32 %string_table_new_capacity3489.i, 3
  %string_table_i32_bytes3491.i = shl i32 %string_table_new_capacity3489.i, 2
  %string_table_old3492.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new3493.i = tail call ptr @realloc(ptr %string_table_old3492.i, i32 %string_table_ptr_bytes3490.i)
  store ptr %string_table_new3493.i, ptr @pyib_string_ptrs, align 8
  %string_table_old3494.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new3495.i = tail call ptr @realloc(ptr %string_table_old3494.i, i32 %string_table_i32_bytes3491.i)
  store ptr %string_table_new3495.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity3489.i, ptr @pyib_string_table_capacity, align 4
  br label %py_main.exit

py_main.exit:                                     ; preds = %string_table_grow_after3429.i, %string_table_grow3485.i
  %string_ptrs_store_base3496.i = load ptr, ptr @pyib_string_ptrs, align 8
  %50 = sext i32 %new_string_id3482.i to i64
  %string_store_ptr_slot3497.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base3496.i, i64 %50
  store ptr %concat_buf3477.i, ptr %string_store_ptr_slot3497.i, align 8
  %string_lengths_store_base3498.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot3499.i = getelementptr inbounds i32, ptr %string_lengths_store_base3498.i, i64 %50
  store i32 %concat_len3475.i, ptr %string_store_len_slot3499.i, align 4
  %next_string_id3500.i = add i32 %new_string_id3482.i, 1
  store i32 %next_string_id3500.i, ptr @pyib_next_string_id, align 4
  %len_string_f64.i = uitofp i32 %concat_len3475.i to double
  %print_number_call3672.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.288, double %len_string_f64.i)
  %string_ptrs_base3717.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot3718.i = getelementptr inbounds ptr, ptr %string_ptrs_base3717.i, i64 %50
  %string_ptr3719.i = load ptr, ptr %string_ptr_slot3718.i, align 8
  %puts4206.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3719.i)
  %string_ptrs_base3873.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot3874.i = getelementptr inbounds nuw i8, ptr %string_ptrs_base3873.i, i64 88
  %string_ptr3875.i = load ptr, ptr %string_ptr_slot3874.i, align 8
  %puts4207.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr3875.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
