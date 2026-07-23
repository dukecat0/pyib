; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@pyib_next_string_id = internal unnamed_addr global i32 0
@pyib_string_table_capacity = internal unnamed_addr global i32 0
@fmt_prefix = private unnamed_addr constant [6 x i8] c"n is \00", align 1
@fmt_suffix = private unnamed_addr constant [7 x i8] c" items\00", align 1
@fmt_prefix.50 = private unnamed_addr constant [7 x i8] c"value \00", align 1
@fmt_prefix.92 = private unnamed_addr constant [9 x i8] c"total = \00", align 1
@fmt_suffix.93 = private unnamed_addr constant [7 x i8] c" units\00", align 1
@fmt_prefix.115 = private unnamed_addr constant [5 x i8] c"row \00", align 1
@num_str_fmt.136 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_prefix.137 = private unnamed_addr constant [6 x i8] c"cell \00", align 1
@str_data_0 = private unnamed_addr constant [4 x i8] c"box\00", align 1
@str_data_1 = private unnamed_addr constant [8 x i8] c"n is %s\00", align 1
@str_data_2 = private unnamed_addr constant [9 x i8] c"%s items\00", align 1
@str_data_3 = private unnamed_addr constant [4 x i8] c"%s!\00", align 1
@str_data_4 = private unnamed_addr constant [5 x i8] c"box!\00", align 1
@str_data_5 = private unnamed_addr constant [9 x i8] c"value {}\00", align 1
@str_data_6 = private unnamed_addr constant [9 x i8] c"{} rocks\00", align 1
@str_data_7 = private unnamed_addr constant [10 x i8] c"box rocks\00", align 1
@str_data_8 = private unnamed_addr constant [17 x i8] c"total = {} units\00", align 1
@str_data_9 = private unnamed_addr constant [7 x i8] c"row %s\00", align 1
@str_data_10 = private unnamed_addr constant [8 x i8] c"cell {}\00", align 1
@str_data_11 = private unnamed_addr constant [4 x i8] c"end\00", align 1
@str_data_12 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_13 = private unnamed_addr constant [6 x i8] c"False\00", align 1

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
  store i32 3, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 7, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 2
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 2
  store i32 8, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 3
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 3
  store i32 3, ptr %string_init_len_slot6, align 4
  %string_init_ptr_slot7 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 4
  store ptr @str_data_4, ptr %string_init_ptr_slot7, align 8
  %string_init_len_slot8 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 4
  store i32 4, ptr %string_init_len_slot8, align 4
  %string_init_ptr_slot9 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 5
  store ptr @str_data_5, ptr %string_init_ptr_slot9, align 8
  %string_init_len_slot10 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 5
  store i32 8, ptr %string_init_len_slot10, align 4
  %string_init_ptr_slot11 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 6
  store ptr @str_data_6, ptr %string_init_ptr_slot11, align 8
  %string_init_len_slot12 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 6
  store i32 8, ptr %string_init_len_slot12, align 4
  %string_init_ptr_slot13 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 7
  store ptr @str_data_7, ptr %string_init_ptr_slot13, align 8
  %string_init_len_slot14 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 7
  store i32 9, ptr %string_init_len_slot14, align 4
  %string_init_ptr_slot15 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_8, ptr %string_init_ptr_slot15, align 8
  %string_init_len_slot16 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 8
  store i32 16, ptr %string_init_len_slot16, align 4
  %string_init_ptr_slot17 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 9
  store ptr @str_data_9, ptr %string_init_ptr_slot17, align 8
  %string_init_len_slot18 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 9
  store i32 6, ptr %string_init_len_slot18, align 4
  %string_init_ptr_slot19 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 10
  store ptr @str_data_10, ptr %string_init_ptr_slot19, align 8
  %string_init_len_slot20 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 10
  store i32 7, ptr %string_init_len_slot20, align 4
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
  %num_str_len.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf.i, i32 32, ptr nonnull @num_str_fmt.136, double 4.200000e+01)
  %new_string_id.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth.not.i = icmp ult i32 %new_string_id.i, %string_table_capacity.i
  br i1 %string_table_needs_growth.not.i, label %string_table_grow_after.i, label %string_table_grow.i

string_table_grow.i:                              ; preds = %entry
  %string_table_is_empty.i = icmp eq i32 %string_table_capacity.i, 0
  %string_table_doubled.i = shl i32 %string_table_capacity.i, 1
  %string_table_new_capacity.i = select i1 %string_table_is_empty.i, i32 256, i32 %string_table_doubled.i
  %string_table_ptr_bytes.i = shl i32 %string_table_new_capacity.i, 3
  %string_table_i32_bytes.i = shl i32 %string_table_new_capacity.i, 2
  %string_table_old.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new.i = tail call ptr @realloc(ptr %string_table_old.i, i32 %string_table_ptr_bytes.i)
  store ptr %string_table_new.i, ptr @pyib_string_ptrs, align 8
  %string_table_old33.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new34.i = tail call ptr @realloc(ptr %string_table_old33.i, i32 %string_table_i32_bytes.i)
  store ptr %string_table_new34.i, ptr @pyib_string_lengths, align 8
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
  %fmt_prefix_arg.i = add i32 %num_str_len.i, 5
  %fmt_buf_size.i = add i32 %num_str_len.i, 6
  %fmt_buf.i = tail call ptr @malloc(i32 %fmt_buf_size.i)
  %fmt_copy_prefix.i = tail call ptr @memcpy(ptr %fmt_buf.i, ptr nonnull @fmt_prefix, i32 5)
  %fmt_after_prefix.i = getelementptr inbounds i8, ptr %fmt_buf.i, i64 5
  %fmt_copy_arg.i = tail call ptr @memcpy(ptr nonnull %fmt_after_prefix.i, ptr %string_ptr.i, i32 %num_str_len.i)
  %1 = sext i32 %fmt_prefix_arg.i to i64
  %fmt_terminator.i = getelementptr inbounds i8, ptr %fmt_buf.i, i64 %1
  store i8 0, ptr %fmt_terminator.i, align 1
  %new_string_id35.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity36.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth37.not.i = icmp ult i32 %new_string_id35.i, %string_table_capacity36.i
  br i1 %string_table_needs_growth37.not.i, label %string_table_grow_after39.i, label %string_table_grow38.i

string_table_grow38.i:                            ; preds = %string_table_grow_after.i
  %string_table_is_empty40.i = icmp eq i32 %string_table_capacity36.i, 0
  %string_table_doubled41.i = shl i32 %string_table_capacity36.i, 1
  %string_table_new_capacity42.i = select i1 %string_table_is_empty40.i, i32 256, i32 %string_table_doubled41.i
  %string_table_ptr_bytes43.i = shl i32 %string_table_new_capacity42.i, 3
  %string_table_i32_bytes44.i = shl i32 %string_table_new_capacity42.i, 2
  %string_table_old45.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new46.i = tail call ptr @realloc(ptr %string_table_old45.i, i32 %string_table_ptr_bytes43.i)
  store ptr %string_table_new46.i, ptr @pyib_string_ptrs, align 8
  %string_table_old47.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new48.i = tail call ptr @realloc(ptr %string_table_old47.i, i32 %string_table_i32_bytes44.i)
  store ptr %string_table_new48.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity42.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after39.i

string_table_grow_after39.i:                      ; preds = %string_table_grow38.i, %string_table_grow_after.i
  %string_ptrs_store_base49.i = load ptr, ptr @pyib_string_ptrs, align 8
  %2 = sext i32 %new_string_id35.i to i64
  %string_store_ptr_slot50.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base49.i, i64 %2
  store ptr %fmt_buf.i, ptr %string_store_ptr_slot50.i, align 8
  %string_lengths_store_base51.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot52.i = getelementptr inbounds i32, ptr %string_lengths_store_base51.i, i64 %2
  store i32 %fmt_prefix_arg.i, ptr %string_store_len_slot52.i, align 4
  %next_string_id53.i = add i32 %new_string_id35.i, 1
  store i32 %next_string_id53.i, ptr @pyib_next_string_id, align 4
  %string_ptr67.i = load ptr, ptr %string_store_ptr_slot50.i, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr67.i)
  %num_str_buf155.i = tail call ptr @malloc(i32 32)
  %num_str_len156.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf155.i, i32 32, ptr nonnull @num_str_fmt.136, double 8.400000e+01)
  %new_string_id157.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity158.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth159.not.i = icmp ult i32 %new_string_id157.i, %string_table_capacity158.i
  br i1 %string_table_needs_growth159.not.i, label %string_table_grow_after161.i, label %string_table_grow160.i

string_table_grow160.i:                           ; preds = %string_table_grow_after39.i
  %string_table_is_empty162.i = icmp eq i32 %string_table_capacity158.i, 0
  %string_table_doubled163.i = shl i32 %string_table_capacity158.i, 1
  %string_table_new_capacity164.i = select i1 %string_table_is_empty162.i, i32 256, i32 %string_table_doubled163.i
  %string_table_ptr_bytes165.i = shl i32 %string_table_new_capacity164.i, 3
  %string_table_i32_bytes166.i = shl i32 %string_table_new_capacity164.i, 2
  %string_table_old167.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new168.i = tail call ptr @realloc(ptr %string_table_old167.i, i32 %string_table_ptr_bytes165.i)
  store ptr %string_table_new168.i, ptr @pyib_string_ptrs, align 8
  %string_table_old169.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new170.i = tail call ptr @realloc(ptr %string_table_old169.i, i32 %string_table_i32_bytes166.i)
  store ptr %string_table_new170.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity164.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after161.i

string_table_grow_after161.i:                     ; preds = %string_table_grow160.i, %string_table_grow_after39.i
  %string_ptrs_store_base171.i = load ptr, ptr @pyib_string_ptrs, align 8
  %3 = sext i32 %new_string_id157.i to i64
  %string_store_ptr_slot172.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base171.i, i64 %3
  store ptr %num_str_buf155.i, ptr %string_store_ptr_slot172.i, align 8
  %string_lengths_store_base173.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot174.i = getelementptr inbounds i32, ptr %string_lengths_store_base173.i, i64 %3
  store i32 %num_str_len156.i, ptr %string_store_len_slot174.i, align 4
  %next_string_id175.i = add i32 %new_string_id157.i, 1
  store i32 %next_string_id175.i, ptr @pyib_next_string_id, align 4
  %string_ptr180.i = load ptr, ptr %string_store_ptr_slot172.i, align 8
  %fmt_total_bytes185.i = add i32 %num_str_len156.i, 6
  %fmt_buf_size186.i = add i32 %num_str_len156.i, 7
  %fmt_buf187.i = tail call ptr @malloc(i32 %fmt_buf_size186.i)
  %fmt_copy_arg189.i = tail call ptr @memcpy(ptr %fmt_buf187.i, ptr %string_ptr180.i, i32 %num_str_len156.i)
  %4 = sext i32 %num_str_len156.i to i64
  %fmt_after_arg.i = getelementptr inbounds i8, ptr %fmt_buf187.i, i64 %4
  %fmt_copy_suffix.i = tail call ptr @memcpy(ptr %fmt_after_arg.i, ptr nonnull @fmt_suffix, i32 6)
  %5 = sext i32 %fmt_total_bytes185.i to i64
  %fmt_terminator190.i = getelementptr inbounds i8, ptr %fmt_buf187.i, i64 %5
  store i8 0, ptr %fmt_terminator190.i, align 1
  %new_string_id192.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity193.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth194.not.i = icmp ult i32 %new_string_id192.i, %string_table_capacity193.i
  br i1 %string_table_needs_growth194.not.i, label %string_table_grow_after196.i, label %string_table_grow195.i

string_table_grow195.i:                           ; preds = %string_table_grow_after161.i
  %string_table_is_empty197.i = icmp eq i32 %string_table_capacity193.i, 0
  %string_table_doubled198.i = shl i32 %string_table_capacity193.i, 1
  %string_table_new_capacity199.i = select i1 %string_table_is_empty197.i, i32 256, i32 %string_table_doubled198.i
  %string_table_ptr_bytes200.i = shl i32 %string_table_new_capacity199.i, 3
  %string_table_i32_bytes201.i = shl i32 %string_table_new_capacity199.i, 2
  %string_table_old202.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new203.i = tail call ptr @realloc(ptr %string_table_old202.i, i32 %string_table_ptr_bytes200.i)
  store ptr %string_table_new203.i, ptr @pyib_string_ptrs, align 8
  %string_table_old204.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new205.i = tail call ptr @realloc(ptr %string_table_old204.i, i32 %string_table_i32_bytes201.i)
  store ptr %string_table_new205.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity199.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after196.i

string_table_grow_after196.i:                     ; preds = %string_table_grow195.i, %string_table_grow_after161.i
  %string_ptrs_store_base206.i = load ptr, ptr @pyib_string_ptrs, align 8
  %6 = sext i32 %new_string_id192.i to i64
  %string_store_ptr_slot207.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base206.i, i64 %6
  store ptr %fmt_buf187.i, ptr %string_store_ptr_slot207.i, align 8
  %string_lengths_store_base208.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot209.i = getelementptr inbounds i32, ptr %string_lengths_store_base208.i, i64 %6
  store i32 %fmt_total_bytes185.i, ptr %string_store_len_slot209.i, align 4
  %next_string_id210.i = add i32 %new_string_id192.i, 1
  store i32 %next_string_id210.i, ptr @pyib_next_string_id, align 4
  %string_ptr249.i = load ptr, ptr %string_store_ptr_slot207.i, align 8
  %puts2044.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr249.i)
  %string_ptrs_base427.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot428.i = getelementptr inbounds ptr, ptr %string_ptrs_base427.i, i64 4
  %string_ptr429.i = load ptr, ptr %string_ptr_slot428.i, align 8
  %puts2045.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr429.i)
  %num_str_buf573.i = tail call ptr @malloc(i32 32)
  %num_str_len574.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf573.i, i32 32, ptr nonnull @num_str_fmt.136, double 4.200000e+01)
  %new_string_id575.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity576.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth577.not.i = icmp ult i32 %new_string_id575.i, %string_table_capacity576.i
  br i1 %string_table_needs_growth577.not.i, label %string_table_grow_after579.i, label %string_table_grow578.i

string_table_grow578.i:                           ; preds = %string_table_grow_after196.i
  %string_table_is_empty580.i = icmp eq i32 %string_table_capacity576.i, 0
  %string_table_doubled581.i = shl i32 %string_table_capacity576.i, 1
  %string_table_new_capacity582.i = select i1 %string_table_is_empty580.i, i32 256, i32 %string_table_doubled581.i
  %string_table_ptr_bytes583.i = shl i32 %string_table_new_capacity582.i, 3
  %string_table_i32_bytes584.i = shl i32 %string_table_new_capacity582.i, 2
  %string_table_old585.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new586.i = tail call ptr @realloc(ptr %string_table_old585.i, i32 %string_table_ptr_bytes583.i)
  store ptr %string_table_new586.i, ptr @pyib_string_ptrs, align 8
  %string_table_old587.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new588.i = tail call ptr @realloc(ptr %string_table_old587.i, i32 %string_table_i32_bytes584.i)
  store ptr %string_table_new588.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity582.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after579.i

string_table_grow_after579.i:                     ; preds = %string_table_grow578.i, %string_table_grow_after196.i
  %string_ptrs_store_base589.i = load ptr, ptr @pyib_string_ptrs, align 8
  %7 = sext i32 %new_string_id575.i to i64
  %string_store_ptr_slot590.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base589.i, i64 %7
  store ptr %num_str_buf573.i, ptr %string_store_ptr_slot590.i, align 8
  %string_lengths_store_base591.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot592.i = getelementptr inbounds i32, ptr %string_lengths_store_base591.i, i64 %7
  store i32 %num_str_len574.i, ptr %string_store_len_slot592.i, align 4
  %next_string_id593.i = add i32 %new_string_id575.i, 1
  store i32 %next_string_id593.i, ptr @pyib_next_string_id, align 4
  %string_ptr598.i = load ptr, ptr %string_store_ptr_slot590.i, align 8
  %fmt_prefix_arg602.i = add i32 %num_str_len574.i, 6
  %fmt_buf_size604.i = add i32 %num_str_len574.i, 7
  %fmt_buf605.i = tail call ptr @malloc(i32 %fmt_buf_size604.i)
  %fmt_copy_prefix606.i = tail call ptr @memcpy(ptr %fmt_buf605.i, ptr nonnull @fmt_prefix.50, i32 6)
  %fmt_after_prefix607.i = getelementptr inbounds i8, ptr %fmt_buf605.i, i64 6
  %fmt_copy_arg608.i = tail call ptr @memcpy(ptr nonnull %fmt_after_prefix607.i, ptr %string_ptr598.i, i32 %num_str_len574.i)
  %8 = sext i32 %fmt_prefix_arg602.i to i64
  %fmt_terminator609.i = getelementptr inbounds i8, ptr %fmt_buf605.i, i64 %8
  store i8 0, ptr %fmt_terminator609.i, align 1
  %new_string_id611.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity612.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth613.not.i = icmp ult i32 %new_string_id611.i, %string_table_capacity612.i
  br i1 %string_table_needs_growth613.not.i, label %string_table_grow_after615.i, label %string_table_grow614.i

string_table_grow614.i:                           ; preds = %string_table_grow_after579.i
  %string_table_is_empty616.i = icmp eq i32 %string_table_capacity612.i, 0
  %string_table_doubled617.i = shl i32 %string_table_capacity612.i, 1
  %string_table_new_capacity618.i = select i1 %string_table_is_empty616.i, i32 256, i32 %string_table_doubled617.i
  %string_table_ptr_bytes619.i = shl i32 %string_table_new_capacity618.i, 3
  %string_table_i32_bytes620.i = shl i32 %string_table_new_capacity618.i, 2
  %string_table_old621.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new622.i = tail call ptr @realloc(ptr %string_table_old621.i, i32 %string_table_ptr_bytes619.i)
  store ptr %string_table_new622.i, ptr @pyib_string_ptrs, align 8
  %string_table_old623.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new624.i = tail call ptr @realloc(ptr %string_table_old623.i, i32 %string_table_i32_bytes620.i)
  store ptr %string_table_new624.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity618.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after615.i

string_table_grow_after615.i:                     ; preds = %string_table_grow614.i, %string_table_grow_after579.i
  %string_ptrs_store_base625.i = load ptr, ptr @pyib_string_ptrs, align 8
  %9 = sext i32 %new_string_id611.i to i64
  %string_store_ptr_slot626.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base625.i, i64 %9
  store ptr %fmt_buf605.i, ptr %string_store_ptr_slot626.i, align 8
  %string_lengths_store_base627.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot628.i = getelementptr inbounds i32, ptr %string_lengths_store_base627.i, i64 %9
  store i32 %fmt_prefix_arg602.i, ptr %string_store_len_slot628.i, align 4
  %next_string_id629.i = add i32 %new_string_id611.i, 1
  store i32 %next_string_id629.i, ptr @pyib_next_string_id, align 4
  %string_ptr668.i = load ptr, ptr %string_store_ptr_slot626.i, align 8
  %puts2046.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr668.i)
  %string_ptrs_base846.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot847.i = getelementptr inbounds ptr, ptr %string_ptrs_base846.i, i64 7
  %string_ptr848.i = load ptr, ptr %string_ptr_slot847.i, align 8
  %puts2047.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr848.i)
  %num_str_buf1012.i = tail call ptr @malloc(i32 32)
  %num_str_len1013.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1012.i, i32 32, ptr nonnull @num_str_fmt.136, double 5.000000e+01)
  %new_string_id1014.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1015.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1016.not.i = icmp ult i32 %new_string_id1014.i, %string_table_capacity1015.i
  br i1 %string_table_needs_growth1016.not.i, label %string_table_grow_after1018.i, label %string_table_grow1017.i

string_table_grow1017.i:                          ; preds = %string_table_grow_after615.i
  %string_table_is_empty1019.i = icmp eq i32 %string_table_capacity1015.i, 0
  %string_table_doubled1020.i = shl i32 %string_table_capacity1015.i, 1
  %string_table_new_capacity1021.i = select i1 %string_table_is_empty1019.i, i32 256, i32 %string_table_doubled1020.i
  %string_table_ptr_bytes1022.i = shl i32 %string_table_new_capacity1021.i, 3
  %string_table_i32_bytes1023.i = shl i32 %string_table_new_capacity1021.i, 2
  %string_table_old1024.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1025.i = tail call ptr @realloc(ptr %string_table_old1024.i, i32 %string_table_ptr_bytes1022.i)
  store ptr %string_table_new1025.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1026.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1027.i = tail call ptr @realloc(ptr %string_table_old1026.i, i32 %string_table_i32_bytes1023.i)
  store ptr %string_table_new1027.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1021.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1018.i

string_table_grow_after1018.i:                    ; preds = %string_table_grow1017.i, %string_table_grow_after615.i
  %string_ptrs_store_base1028.i = load ptr, ptr @pyib_string_ptrs, align 8
  %10 = sext i32 %new_string_id1014.i to i64
  %string_store_ptr_slot1029.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1028.i, i64 %10
  store ptr %num_str_buf1012.i, ptr %string_store_ptr_slot1029.i, align 8
  %string_lengths_store_base1030.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1031.i = getelementptr inbounds i32, ptr %string_lengths_store_base1030.i, i64 %10
  store i32 %num_str_len1013.i, ptr %string_store_len_slot1031.i, align 4
  %next_string_id1032.i = add i32 %new_string_id1014.i, 1
  store i32 %next_string_id1032.i, ptr @pyib_next_string_id, align 4
  %string_ptr1037.i = load ptr, ptr %string_store_ptr_slot1029.i, align 8
  %fmt_prefix_arg1041.i = add i32 %num_str_len1013.i, 8
  %fmt_total_bytes1042.i = add i32 %num_str_len1013.i, 14
  %fmt_buf_size1043.i = add i32 %num_str_len1013.i, 15
  %fmt_buf1044.i = tail call ptr @malloc(i32 %fmt_buf_size1043.i)
  %fmt_copy_prefix1045.i = tail call ptr @memcpy(ptr %fmt_buf1044.i, ptr nonnull @fmt_prefix.92, i32 8)
  %fmt_after_prefix1046.i = getelementptr inbounds i8, ptr %fmt_buf1044.i, i64 8
  %fmt_copy_arg1047.i = tail call ptr @memcpy(ptr nonnull %fmt_after_prefix1046.i, ptr %string_ptr1037.i, i32 %num_str_len1013.i)
  %11 = sext i32 %fmt_prefix_arg1041.i to i64
  %fmt_after_arg1049.i = getelementptr inbounds i8, ptr %fmt_buf1044.i, i64 %11
  %fmt_copy_suffix1050.i = tail call ptr @memcpy(ptr %fmt_after_arg1049.i, ptr nonnull @fmt_suffix.93, i32 6)
  %12 = sext i32 %fmt_total_bytes1042.i to i64
  %fmt_terminator1051.i = getelementptr inbounds i8, ptr %fmt_buf1044.i, i64 %12
  store i8 0, ptr %fmt_terminator1051.i, align 1
  %new_string_id1053.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1054.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1055.not.i = icmp ult i32 %new_string_id1053.i, %string_table_capacity1054.i
  br i1 %string_table_needs_growth1055.not.i, label %string_table_grow_after1057.i, label %string_table_grow1056.i

string_table_grow1056.i:                          ; preds = %string_table_grow_after1018.i
  %string_table_is_empty1058.i = icmp eq i32 %string_table_capacity1054.i, 0
  %string_table_doubled1059.i = shl i32 %string_table_capacity1054.i, 1
  %string_table_new_capacity1060.i = select i1 %string_table_is_empty1058.i, i32 256, i32 %string_table_doubled1059.i
  %string_table_ptr_bytes1061.i = shl i32 %string_table_new_capacity1060.i, 3
  %string_table_i32_bytes1062.i = shl i32 %string_table_new_capacity1060.i, 2
  %string_table_old1063.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1064.i = tail call ptr @realloc(ptr %string_table_old1063.i, i32 %string_table_ptr_bytes1061.i)
  store ptr %string_table_new1064.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1065.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1066.i = tail call ptr @realloc(ptr %string_table_old1065.i, i32 %string_table_i32_bytes1062.i)
  store ptr %string_table_new1066.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1060.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1057.i

string_table_grow_after1057.i:                    ; preds = %string_table_grow1056.i, %string_table_grow_after1018.i
  %string_ptrs_store_base1067.i = load ptr, ptr @pyib_string_ptrs, align 8
  %13 = sext i32 %new_string_id1053.i to i64
  %string_store_ptr_slot1068.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1067.i, i64 %13
  store ptr %fmt_buf1044.i, ptr %string_store_ptr_slot1068.i, align 8
  %string_lengths_store_base1069.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1070.i = getelementptr inbounds i32, ptr %string_lengths_store_base1069.i, i64 %13
  store i32 %fmt_total_bytes1042.i, ptr %string_store_len_slot1070.i, align 4
  %next_string_id1071.i = add i32 %new_string_id1053.i, 1
  store i32 %next_string_id1071.i, ptr @pyib_next_string_id, align 4
  %string_ptr1110.i = load ptr, ptr %string_store_ptr_slot1068.i, align 8
  %puts2048.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1110.i)
  br label %for308_yield.i

for308_yield.i:                                   ; preds = %string_table_grow_after1602.i, %string_table_grow_after1057.i
  %iter_next20522054.int.i = phi i32 [ 0, %string_table_grow_after1057.i ], [ %iter_next.int.i, %string_table_grow_after1602.i ]
  %indvar.conv.i = sitofp i32 %iter_next20522054.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter_next20522054.int.i, 1
  %num_str_buf1297.i = tail call ptr @malloc(i32 32)
  %num_str_len1298.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1297.i, i32 32, ptr nonnull @num_str_fmt.136, double %indvar.conv.i)
  %new_string_id1299.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1300.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1301.not.i = icmp ult i32 %new_string_id1299.i, %string_table_capacity1300.i
  br i1 %string_table_needs_growth1301.not.i, label %string_table_grow_after1303.i, label %string_table_grow1302.i

string_table_grow1302.i:                          ; preds = %for308_yield.i
  %string_table_is_empty1304.i = icmp eq i32 %string_table_capacity1300.i, 0
  %string_table_doubled1305.i = shl i32 %string_table_capacity1300.i, 1
  %string_table_new_capacity1306.i = select i1 %string_table_is_empty1304.i, i32 256, i32 %string_table_doubled1305.i
  %string_table_ptr_bytes1307.i = shl i32 %string_table_new_capacity1306.i, 3
  %string_table_i32_bytes1308.i = shl i32 %string_table_new_capacity1306.i, 2
  %string_table_old1309.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1310.i = tail call ptr @realloc(ptr %string_table_old1309.i, i32 %string_table_ptr_bytes1307.i)
  store ptr %string_table_new1310.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1311.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1312.i = tail call ptr @realloc(ptr %string_table_old1311.i, i32 %string_table_i32_bytes1308.i)
  store ptr %string_table_new1312.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1306.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1303.i

string_table_grow_after1303.i:                    ; preds = %string_table_grow1302.i, %for308_yield.i
  %string_ptrs_store_base1313.i = load ptr, ptr @pyib_string_ptrs, align 8
  %14 = sext i32 %new_string_id1299.i to i64
  %string_store_ptr_slot1314.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1313.i, i64 %14
  store ptr %num_str_buf1297.i, ptr %string_store_ptr_slot1314.i, align 8
  %string_lengths_store_base1315.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1316.i = getelementptr inbounds i32, ptr %string_lengths_store_base1315.i, i64 %14
  store i32 %num_str_len1298.i, ptr %string_store_len_slot1316.i, align 4
  %next_string_id1317.i = add i32 %new_string_id1299.i, 1
  store i32 %next_string_id1317.i, ptr @pyib_next_string_id, align 4
  %string_ptr1322.i = load ptr, ptr %string_store_ptr_slot1314.i, align 8
  %fmt_prefix_arg1326.i = add i32 %num_str_len1298.i, 4
  %fmt_buf_size1328.i = add i32 %num_str_len1298.i, 5
  %fmt_buf1329.i = tail call ptr @malloc(i32 %fmt_buf_size1328.i)
  %fmt_copy_prefix1330.i = tail call ptr @memcpy(ptr %fmt_buf1329.i, ptr nonnull @fmt_prefix.115, i32 4)
  %fmt_after_prefix1331.i = getelementptr inbounds i8, ptr %fmt_buf1329.i, i64 4
  %fmt_copy_arg1332.i = tail call ptr @memcpy(ptr nonnull %fmt_after_prefix1331.i, ptr %string_ptr1322.i, i32 %num_str_len1298.i)
  %15 = sext i32 %fmt_prefix_arg1326.i to i64
  %fmt_terminator1333.i = getelementptr inbounds i8, ptr %fmt_buf1329.i, i64 %15
  store i8 0, ptr %fmt_terminator1333.i, align 1
  %new_string_id1335.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1336.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1337.not.i = icmp ult i32 %new_string_id1335.i, %string_table_capacity1336.i
  br i1 %string_table_needs_growth1337.not.i, label %string_table_grow_after1339.i, label %string_table_grow1338.i

string_table_grow1338.i:                          ; preds = %string_table_grow_after1303.i
  %string_table_is_empty1340.i = icmp eq i32 %string_table_capacity1336.i, 0
  %string_table_doubled1341.i = shl i32 %string_table_capacity1336.i, 1
  %string_table_new_capacity1342.i = select i1 %string_table_is_empty1340.i, i32 256, i32 %string_table_doubled1341.i
  %string_table_ptr_bytes1343.i = shl i32 %string_table_new_capacity1342.i, 3
  %string_table_i32_bytes1344.i = shl i32 %string_table_new_capacity1342.i, 2
  %string_table_old1345.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1346.i = tail call ptr @realloc(ptr %string_table_old1345.i, i32 %string_table_ptr_bytes1343.i)
  store ptr %string_table_new1346.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1347.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1348.i = tail call ptr @realloc(ptr %string_table_old1347.i, i32 %string_table_i32_bytes1344.i)
  store ptr %string_table_new1348.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1342.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1339.i

string_table_grow_after1339.i:                    ; preds = %string_table_grow1338.i, %string_table_grow_after1303.i
  %string_ptrs_store_base1349.i = load ptr, ptr @pyib_string_ptrs, align 8
  %16 = sext i32 %new_string_id1335.i to i64
  %string_store_ptr_slot1350.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1349.i, i64 %16
  store ptr %fmt_buf1329.i, ptr %string_store_ptr_slot1350.i, align 8
  %string_lengths_store_base1351.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1352.i = getelementptr inbounds i32, ptr %string_lengths_store_base1351.i, i64 %16
  store i32 %fmt_prefix_arg1326.i, ptr %string_store_len_slot1352.i, align 4
  %next_string_id1353.i = add i32 %new_string_id1335.i, 1
  store i32 %next_string_id1353.i, ptr @pyib_next_string_id, align 4
  %string_ptr1392.i = load ptr, ptr %string_store_ptr_slot1350.i, align 8
  %puts2050.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1392.i)
  %fmul1543.i = fmul double %indvar.conv.i, %indvar.conv.i
  %num_str_buf1560.i = tail call ptr @malloc(i32 32)
  %num_str_len1561.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1560.i, i32 32, ptr nonnull @num_str_fmt.136, double %fmul1543.i)
  %new_string_id1562.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1563.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1564.not.i = icmp ult i32 %new_string_id1562.i, %string_table_capacity1563.i
  br i1 %string_table_needs_growth1564.not.i, label %string_table_grow_after1566.i, label %string_table_grow1565.i

string_table_grow1565.i:                          ; preds = %string_table_grow_after1339.i
  %string_table_is_empty1567.i = icmp eq i32 %string_table_capacity1563.i, 0
  %string_table_doubled1568.i = shl i32 %string_table_capacity1563.i, 1
  %string_table_new_capacity1569.i = select i1 %string_table_is_empty1567.i, i32 256, i32 %string_table_doubled1568.i
  %string_table_ptr_bytes1570.i = shl i32 %string_table_new_capacity1569.i, 3
  %string_table_i32_bytes1571.i = shl i32 %string_table_new_capacity1569.i, 2
  %string_table_old1572.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1573.i = tail call ptr @realloc(ptr %string_table_old1572.i, i32 %string_table_ptr_bytes1570.i)
  store ptr %string_table_new1573.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1574.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1575.i = tail call ptr @realloc(ptr %string_table_old1574.i, i32 %string_table_i32_bytes1571.i)
  store ptr %string_table_new1575.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1569.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1566.i

string_table_grow_after1566.i:                    ; preds = %string_table_grow1565.i, %string_table_grow_after1339.i
  %string_ptrs_store_base1576.i = load ptr, ptr @pyib_string_ptrs, align 8
  %17 = sext i32 %new_string_id1562.i to i64
  %string_store_ptr_slot1577.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1576.i, i64 %17
  store ptr %num_str_buf1560.i, ptr %string_store_ptr_slot1577.i, align 8
  %string_lengths_store_base1578.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1579.i = getelementptr inbounds i32, ptr %string_lengths_store_base1578.i, i64 %17
  store i32 %num_str_len1561.i, ptr %string_store_len_slot1579.i, align 4
  %next_string_id1580.i = add i32 %new_string_id1562.i, 1
  store i32 %next_string_id1580.i, ptr @pyib_next_string_id, align 4
  %string_ptr1585.i = load ptr, ptr %string_store_ptr_slot1577.i, align 8
  %fmt_prefix_arg1589.i = add i32 %num_str_len1561.i, 5
  %fmt_buf_size1591.i = add i32 %num_str_len1561.i, 6
  %fmt_buf1592.i = tail call ptr @malloc(i32 %fmt_buf_size1591.i)
  %fmt_copy_prefix1593.i = tail call ptr @memcpy(ptr %fmt_buf1592.i, ptr nonnull @fmt_prefix.137, i32 5)
  %fmt_after_prefix1594.i = getelementptr inbounds i8, ptr %fmt_buf1592.i, i64 5
  %fmt_copy_arg1595.i = tail call ptr @memcpy(ptr nonnull %fmt_after_prefix1594.i, ptr %string_ptr1585.i, i32 %num_str_len1561.i)
  %18 = sext i32 %fmt_prefix_arg1589.i to i64
  %fmt_terminator1596.i = getelementptr inbounds i8, ptr %fmt_buf1592.i, i64 %18
  store i8 0, ptr %fmt_terminator1596.i, align 1
  %new_string_id1598.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1599.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1600.not.i = icmp ult i32 %new_string_id1598.i, %string_table_capacity1599.i
  br i1 %string_table_needs_growth1600.not.i, label %string_table_grow_after1602.i, label %string_table_grow1601.i

string_table_grow1601.i:                          ; preds = %string_table_grow_after1566.i
  %string_table_is_empty1603.i = icmp eq i32 %string_table_capacity1599.i, 0
  %string_table_doubled1604.i = shl i32 %string_table_capacity1599.i, 1
  %string_table_new_capacity1605.i = select i1 %string_table_is_empty1603.i, i32 256, i32 %string_table_doubled1604.i
  %string_table_ptr_bytes1606.i = shl i32 %string_table_new_capacity1605.i, 3
  %string_table_i32_bytes1607.i = shl i32 %string_table_new_capacity1605.i, 2
  %string_table_old1608.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1609.i = tail call ptr @realloc(ptr %string_table_old1608.i, i32 %string_table_ptr_bytes1606.i)
  store ptr %string_table_new1609.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1610.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1611.i = tail call ptr @realloc(ptr %string_table_old1610.i, i32 %string_table_i32_bytes1607.i)
  store ptr %string_table_new1611.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1605.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1602.i

string_table_grow_after1602.i:                    ; preds = %string_table_grow1601.i, %string_table_grow_after1566.i
  %string_ptrs_store_base1612.i = load ptr, ptr @pyib_string_ptrs, align 8
  %19 = sext i32 %new_string_id1598.i to i64
  %string_store_ptr_slot1613.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1612.i, i64 %19
  store ptr %fmt_buf1592.i, ptr %string_store_ptr_slot1613.i, align 8
  %string_lengths_store_base1614.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1615.i = getelementptr inbounds i32, ptr %string_lengths_store_base1614.i, i64 %19
  store i32 %fmt_prefix_arg1589.i, ptr %string_store_len_slot1615.i, align 4
  %next_string_id1616.i = add i32 %new_string_id1598.i, 1
  store i32 %next_string_id1616.i, ptr @pyib_next_string_id, align 4
  %string_ptr1655.i = load ptr, ptr %string_store_ptr_slot1613.i, align 8
  %puts2051.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1655.i)
  %iter_has_next_pos.i = icmp ult i32 %iter_next20522054.int.i, 2
  br i1 %iter_has_next_pos.i, label %for308_yield.i, label %py_main.exit

py_main.exit:                                     ; preds = %string_table_grow_after1602.i
  %string_ptrs_base1813.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot1814.i = getelementptr inbounds ptr, ptr %string_ptrs_base1813.i, i64 11
  %string_ptr1815.i = load ptr, ptr %string_ptr_slot1814.i, align 8
  %puts2049.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1815.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
