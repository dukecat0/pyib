; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@pyib_next_string_id = internal unnamed_addr global i32 0
@pyib_string_table_capacity = internal unnamed_addr global i32 0
@fmt_prefix = private unnamed_addr constant [6 x i8] c"n is \00", align 1
@fmt_suffix = private unnamed_addr constant [7 x i8] c" items\00", align 1
@fmt_prefix.48 = private unnamed_addr constant [7 x i8] c"value \00", align 1
@fmt_prefix.88 = private unnamed_addr constant [9 x i8] c"total = \00", align 1
@fmt_suffix.89 = private unnamed_addr constant [7 x i8] c" units\00", align 1
@fmt_prefix.110 = private unnamed_addr constant [5 x i8] c"row \00", align 1
@num_str_fmt.130 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_prefix.131 = private unnamed_addr constant [6 x i8] c"cell \00", align 1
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
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 7, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 8, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 24
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 12
  store i32 3, ptr %string_init_len_slot6, align 4
  %string_init_ptr_slot7 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 32
  store ptr @str_data_4, ptr %string_init_ptr_slot7, align 8
  %string_init_len_slot8 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 16
  store i32 4, ptr %string_init_len_slot8, align 4
  %string_init_ptr_slot9 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 40
  store ptr @str_data_5, ptr %string_init_ptr_slot9, align 8
  %string_init_len_slot10 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 20
  store i32 8, ptr %string_init_len_slot10, align 4
  %string_init_ptr_slot11 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 48
  store ptr @str_data_6, ptr %string_init_ptr_slot11, align 8
  %string_init_len_slot12 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 24
  store i32 8, ptr %string_init_len_slot12, align 4
  %string_init_ptr_slot13 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 56
  store ptr @str_data_7, ptr %string_init_ptr_slot13, align 8
  %string_init_len_slot14 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 28
  store i32 9, ptr %string_init_len_slot14, align 4
  %string_init_ptr_slot15 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 64
  store ptr @str_data_8, ptr %string_init_ptr_slot15, align 8
  %string_init_len_slot16 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 32
  store i32 16, ptr %string_init_len_slot16, align 4
  %string_init_ptr_slot17 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 72
  store ptr @str_data_9, ptr %string_init_ptr_slot17, align 8
  %string_init_len_slot18 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 36
  store i32 6, ptr %string_init_len_slot18, align 4
  %string_init_ptr_slot19 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 80
  store ptr @str_data_10, ptr %string_init_ptr_slot19, align 8
  %string_init_len_slot20 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 40
  store i32 7, ptr %string_init_len_slot20, align 4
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
  %num_str_len.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf.i, i32 32, ptr nonnull @num_str_fmt.130, double 4.200000e+01)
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
  %fmt_after_prefix.i = getelementptr inbounds nuw i8, ptr %fmt_buf.i, i64 5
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
  %num_str_len156.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf155.i, i32 32, ptr nonnull @num_str_fmt.130, double 8.400000e+01)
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
  %string_ptr246.i = load ptr, ptr %string_store_ptr_slot207.i, align 8
  %puts2012.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr246.i)
  %string_ptrs_base420.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot421.i = getelementptr inbounds nuw i8, ptr %string_ptrs_base420.i, i64 32
  %string_ptr422.i = load ptr, ptr %string_ptr_slot421.i, align 8
  %puts2013.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr422.i)
  %num_str_buf565.i = tail call ptr @malloc(i32 32)
  %num_str_len566.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf565.i, i32 32, ptr nonnull @num_str_fmt.130, double 4.200000e+01)
  %new_string_id567.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity568.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth569.not.i = icmp ult i32 %new_string_id567.i, %string_table_capacity568.i
  br i1 %string_table_needs_growth569.not.i, label %string_table_grow_after571.i, label %string_table_grow570.i

string_table_grow570.i:                           ; preds = %string_table_grow_after196.i
  %string_table_is_empty572.i = icmp eq i32 %string_table_capacity568.i, 0
  %string_table_doubled573.i = shl i32 %string_table_capacity568.i, 1
  %string_table_new_capacity574.i = select i1 %string_table_is_empty572.i, i32 256, i32 %string_table_doubled573.i
  %string_table_ptr_bytes575.i = shl i32 %string_table_new_capacity574.i, 3
  %string_table_i32_bytes576.i = shl i32 %string_table_new_capacity574.i, 2
  %string_table_old577.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new578.i = tail call ptr @realloc(ptr %string_table_old577.i, i32 %string_table_ptr_bytes575.i)
  store ptr %string_table_new578.i, ptr @pyib_string_ptrs, align 8
  %string_table_old579.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new580.i = tail call ptr @realloc(ptr %string_table_old579.i, i32 %string_table_i32_bytes576.i)
  store ptr %string_table_new580.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity574.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after571.i

string_table_grow_after571.i:                     ; preds = %string_table_grow570.i, %string_table_grow_after196.i
  %string_ptrs_store_base581.i = load ptr, ptr @pyib_string_ptrs, align 8
  %7 = sext i32 %new_string_id567.i to i64
  %string_store_ptr_slot582.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base581.i, i64 %7
  store ptr %num_str_buf565.i, ptr %string_store_ptr_slot582.i, align 8
  %string_lengths_store_base583.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot584.i = getelementptr inbounds i32, ptr %string_lengths_store_base583.i, i64 %7
  store i32 %num_str_len566.i, ptr %string_store_len_slot584.i, align 4
  %next_string_id585.i = add i32 %new_string_id567.i, 1
  store i32 %next_string_id585.i, ptr @pyib_next_string_id, align 4
  %string_ptr590.i = load ptr, ptr %string_store_ptr_slot582.i, align 8
  %fmt_prefix_arg594.i = add i32 %num_str_len566.i, 6
  %fmt_buf_size596.i = add i32 %num_str_len566.i, 7
  %fmt_buf597.i = tail call ptr @malloc(i32 %fmt_buf_size596.i)
  %fmt_copy_prefix598.i = tail call ptr @memcpy(ptr %fmt_buf597.i, ptr nonnull @fmt_prefix.48, i32 6)
  %fmt_after_prefix599.i = getelementptr inbounds nuw i8, ptr %fmt_buf597.i, i64 6
  %fmt_copy_arg600.i = tail call ptr @memcpy(ptr nonnull %fmt_after_prefix599.i, ptr %string_ptr590.i, i32 %num_str_len566.i)
  %8 = sext i32 %fmt_prefix_arg594.i to i64
  %fmt_terminator601.i = getelementptr inbounds i8, ptr %fmt_buf597.i, i64 %8
  store i8 0, ptr %fmt_terminator601.i, align 1
  %new_string_id603.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity604.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth605.not.i = icmp ult i32 %new_string_id603.i, %string_table_capacity604.i
  br i1 %string_table_needs_growth605.not.i, label %string_table_grow_after607.i, label %string_table_grow606.i

string_table_grow606.i:                           ; preds = %string_table_grow_after571.i
  %string_table_is_empty608.i = icmp eq i32 %string_table_capacity604.i, 0
  %string_table_doubled609.i = shl i32 %string_table_capacity604.i, 1
  %string_table_new_capacity610.i = select i1 %string_table_is_empty608.i, i32 256, i32 %string_table_doubled609.i
  %string_table_ptr_bytes611.i = shl i32 %string_table_new_capacity610.i, 3
  %string_table_i32_bytes612.i = shl i32 %string_table_new_capacity610.i, 2
  %string_table_old613.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new614.i = tail call ptr @realloc(ptr %string_table_old613.i, i32 %string_table_ptr_bytes611.i)
  store ptr %string_table_new614.i, ptr @pyib_string_ptrs, align 8
  %string_table_old615.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new616.i = tail call ptr @realloc(ptr %string_table_old615.i, i32 %string_table_i32_bytes612.i)
  store ptr %string_table_new616.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity610.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after607.i

string_table_grow_after607.i:                     ; preds = %string_table_grow606.i, %string_table_grow_after571.i
  %string_ptrs_store_base617.i = load ptr, ptr @pyib_string_ptrs, align 8
  %9 = sext i32 %new_string_id603.i to i64
  %string_store_ptr_slot618.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base617.i, i64 %9
  store ptr %fmt_buf597.i, ptr %string_store_ptr_slot618.i, align 8
  %string_lengths_store_base619.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot620.i = getelementptr inbounds i32, ptr %string_lengths_store_base619.i, i64 %9
  store i32 %fmt_prefix_arg594.i, ptr %string_store_len_slot620.i, align 4
  %next_string_id621.i = add i32 %new_string_id603.i, 1
  store i32 %next_string_id621.i, ptr @pyib_next_string_id, align 4
  %string_ptr657.i = load ptr, ptr %string_store_ptr_slot618.i, align 8
  %puts2014.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr657.i)
  %string_ptrs_base831.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot832.i = getelementptr inbounds nuw i8, ptr %string_ptrs_base831.i, i64 56
  %string_ptr833.i = load ptr, ptr %string_ptr_slot832.i, align 8
  %puts2015.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr833.i)
  %num_str_buf996.i = tail call ptr @malloc(i32 32)
  %num_str_len997.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf996.i, i32 32, ptr nonnull @num_str_fmt.130, double 5.000000e+01)
  %new_string_id998.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity999.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1000.not.i = icmp ult i32 %new_string_id998.i, %string_table_capacity999.i
  br i1 %string_table_needs_growth1000.not.i, label %string_table_grow_after1002.i, label %string_table_grow1001.i

string_table_grow1001.i:                          ; preds = %string_table_grow_after607.i
  %string_table_is_empty1003.i = icmp eq i32 %string_table_capacity999.i, 0
  %string_table_doubled1004.i = shl i32 %string_table_capacity999.i, 1
  %string_table_new_capacity1005.i = select i1 %string_table_is_empty1003.i, i32 256, i32 %string_table_doubled1004.i
  %string_table_ptr_bytes1006.i = shl i32 %string_table_new_capacity1005.i, 3
  %string_table_i32_bytes1007.i = shl i32 %string_table_new_capacity1005.i, 2
  %string_table_old1008.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1009.i = tail call ptr @realloc(ptr %string_table_old1008.i, i32 %string_table_ptr_bytes1006.i)
  store ptr %string_table_new1009.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1010.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1011.i = tail call ptr @realloc(ptr %string_table_old1010.i, i32 %string_table_i32_bytes1007.i)
  store ptr %string_table_new1011.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1005.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1002.i

string_table_grow_after1002.i:                    ; preds = %string_table_grow1001.i, %string_table_grow_after607.i
  %string_ptrs_store_base1012.i = load ptr, ptr @pyib_string_ptrs, align 8
  %10 = sext i32 %new_string_id998.i to i64
  %string_store_ptr_slot1013.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1012.i, i64 %10
  store ptr %num_str_buf996.i, ptr %string_store_ptr_slot1013.i, align 8
  %string_lengths_store_base1014.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1015.i = getelementptr inbounds i32, ptr %string_lengths_store_base1014.i, i64 %10
  store i32 %num_str_len997.i, ptr %string_store_len_slot1015.i, align 4
  %next_string_id1016.i = add i32 %new_string_id998.i, 1
  store i32 %next_string_id1016.i, ptr @pyib_next_string_id, align 4
  %string_ptr1021.i = load ptr, ptr %string_store_ptr_slot1013.i, align 8
  %fmt_prefix_arg1025.i = add i32 %num_str_len997.i, 8
  %fmt_total_bytes1026.i = add i32 %num_str_len997.i, 14
  %fmt_buf_size1027.i = add i32 %num_str_len997.i, 15
  %fmt_buf1028.i = tail call ptr @malloc(i32 %fmt_buf_size1027.i)
  %fmt_copy_prefix1029.i = tail call ptr @memcpy(ptr %fmt_buf1028.i, ptr nonnull @fmt_prefix.88, i32 8)
  %fmt_after_prefix1030.i = getelementptr inbounds nuw i8, ptr %fmt_buf1028.i, i64 8
  %fmt_copy_arg1031.i = tail call ptr @memcpy(ptr nonnull %fmt_after_prefix1030.i, ptr %string_ptr1021.i, i32 %num_str_len997.i)
  %11 = sext i32 %fmt_prefix_arg1025.i to i64
  %fmt_after_arg1033.i = getelementptr inbounds i8, ptr %fmt_buf1028.i, i64 %11
  %fmt_copy_suffix1034.i = tail call ptr @memcpy(ptr %fmt_after_arg1033.i, ptr nonnull @fmt_suffix.89, i32 6)
  %12 = sext i32 %fmt_total_bytes1026.i to i64
  %fmt_terminator1035.i = getelementptr inbounds i8, ptr %fmt_buf1028.i, i64 %12
  store i8 0, ptr %fmt_terminator1035.i, align 1
  %new_string_id1037.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1038.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1039.not.i = icmp ult i32 %new_string_id1037.i, %string_table_capacity1038.i
  br i1 %string_table_needs_growth1039.not.i, label %string_table_grow_after1041.i, label %string_table_grow1040.i

string_table_grow1040.i:                          ; preds = %string_table_grow_after1002.i
  %string_table_is_empty1042.i = icmp eq i32 %string_table_capacity1038.i, 0
  %string_table_doubled1043.i = shl i32 %string_table_capacity1038.i, 1
  %string_table_new_capacity1044.i = select i1 %string_table_is_empty1042.i, i32 256, i32 %string_table_doubled1043.i
  %string_table_ptr_bytes1045.i = shl i32 %string_table_new_capacity1044.i, 3
  %string_table_i32_bytes1046.i = shl i32 %string_table_new_capacity1044.i, 2
  %string_table_old1047.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1048.i = tail call ptr @realloc(ptr %string_table_old1047.i, i32 %string_table_ptr_bytes1045.i)
  store ptr %string_table_new1048.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1049.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1050.i = tail call ptr @realloc(ptr %string_table_old1049.i, i32 %string_table_i32_bytes1046.i)
  store ptr %string_table_new1050.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1044.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1041.i

string_table_grow_after1041.i:                    ; preds = %string_table_grow1040.i, %string_table_grow_after1002.i
  %string_ptrs_store_base1051.i = load ptr, ptr @pyib_string_ptrs, align 8
  %13 = sext i32 %new_string_id1037.i to i64
  %string_store_ptr_slot1052.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1051.i, i64 %13
  store ptr %fmt_buf1028.i, ptr %string_store_ptr_slot1052.i, align 8
  %string_lengths_store_base1053.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1054.i = getelementptr inbounds i32, ptr %string_lengths_store_base1053.i, i64 %13
  store i32 %fmt_total_bytes1026.i, ptr %string_store_len_slot1054.i, align 4
  %next_string_id1055.i = add i32 %new_string_id1037.i, 1
  store i32 %next_string_id1055.i, ptr @pyib_next_string_id, align 4
  %string_ptr1091.i = load ptr, ptr %string_store_ptr_slot1052.i, align 8
  %puts2016.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1091.i)
  br label %for102_yield.i

for102_yield.i:                                   ; preds = %string_table_grow_after1578.i, %string_table_grow_after1041.i
  %iter_next20202022.int.i = phi i32 [ 0, %string_table_grow_after1041.i ], [ %iter_next.int.i, %string_table_grow_after1578.i ]
  %indvar.conv.i = uitofp nneg i32 %iter_next20202022.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter_next20202022.int.i, 1
  %num_str_buf1277.i = tail call ptr @malloc(i32 32)
  %num_str_len1278.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1277.i, i32 32, ptr nonnull @num_str_fmt.130, double %indvar.conv.i)
  %new_string_id1279.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1280.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1281.not.i = icmp ult i32 %new_string_id1279.i, %string_table_capacity1280.i
  br i1 %string_table_needs_growth1281.not.i, label %string_table_grow_after1283.i, label %string_table_grow1282.i

string_table_grow1282.i:                          ; preds = %for102_yield.i
  %string_table_is_empty1284.i = icmp eq i32 %string_table_capacity1280.i, 0
  %string_table_doubled1285.i = shl i32 %string_table_capacity1280.i, 1
  %string_table_new_capacity1286.i = select i1 %string_table_is_empty1284.i, i32 256, i32 %string_table_doubled1285.i
  %string_table_ptr_bytes1287.i = shl i32 %string_table_new_capacity1286.i, 3
  %string_table_i32_bytes1288.i = shl i32 %string_table_new_capacity1286.i, 2
  %string_table_old1289.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1290.i = tail call ptr @realloc(ptr %string_table_old1289.i, i32 %string_table_ptr_bytes1287.i)
  store ptr %string_table_new1290.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1291.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1292.i = tail call ptr @realloc(ptr %string_table_old1291.i, i32 %string_table_i32_bytes1288.i)
  store ptr %string_table_new1292.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1286.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1283.i

string_table_grow_after1283.i:                    ; preds = %string_table_grow1282.i, %for102_yield.i
  %string_ptrs_store_base1293.i = load ptr, ptr @pyib_string_ptrs, align 8
  %14 = sext i32 %new_string_id1279.i to i64
  %string_store_ptr_slot1294.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1293.i, i64 %14
  store ptr %num_str_buf1277.i, ptr %string_store_ptr_slot1294.i, align 8
  %string_lengths_store_base1295.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1296.i = getelementptr inbounds i32, ptr %string_lengths_store_base1295.i, i64 %14
  store i32 %num_str_len1278.i, ptr %string_store_len_slot1296.i, align 4
  %next_string_id1297.i = add i32 %new_string_id1279.i, 1
  store i32 %next_string_id1297.i, ptr @pyib_next_string_id, align 4
  %string_ptr1302.i = load ptr, ptr %string_store_ptr_slot1294.i, align 8
  %fmt_prefix_arg1306.i = add i32 %num_str_len1278.i, 4
  %fmt_buf_size1308.i = add i32 %num_str_len1278.i, 5
  %fmt_buf1309.i = tail call ptr @malloc(i32 %fmt_buf_size1308.i)
  %fmt_copy_prefix1310.i = tail call ptr @memcpy(ptr %fmt_buf1309.i, ptr nonnull @fmt_prefix.110, i32 4)
  %fmt_after_prefix1311.i = getelementptr inbounds nuw i8, ptr %fmt_buf1309.i, i64 4
  %fmt_copy_arg1312.i = tail call ptr @memcpy(ptr nonnull %fmt_after_prefix1311.i, ptr %string_ptr1302.i, i32 %num_str_len1278.i)
  %15 = sext i32 %fmt_prefix_arg1306.i to i64
  %fmt_terminator1313.i = getelementptr inbounds i8, ptr %fmt_buf1309.i, i64 %15
  store i8 0, ptr %fmt_terminator1313.i, align 1
  %new_string_id1315.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1316.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1317.not.i = icmp ult i32 %new_string_id1315.i, %string_table_capacity1316.i
  br i1 %string_table_needs_growth1317.not.i, label %string_table_grow_after1319.i, label %string_table_grow1318.i

string_table_grow1318.i:                          ; preds = %string_table_grow_after1283.i
  %string_table_is_empty1320.i = icmp eq i32 %string_table_capacity1316.i, 0
  %string_table_doubled1321.i = shl i32 %string_table_capacity1316.i, 1
  %string_table_new_capacity1322.i = select i1 %string_table_is_empty1320.i, i32 256, i32 %string_table_doubled1321.i
  %string_table_ptr_bytes1323.i = shl i32 %string_table_new_capacity1322.i, 3
  %string_table_i32_bytes1324.i = shl i32 %string_table_new_capacity1322.i, 2
  %string_table_old1325.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1326.i = tail call ptr @realloc(ptr %string_table_old1325.i, i32 %string_table_ptr_bytes1323.i)
  store ptr %string_table_new1326.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1327.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1328.i = tail call ptr @realloc(ptr %string_table_old1327.i, i32 %string_table_i32_bytes1324.i)
  store ptr %string_table_new1328.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1322.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1319.i

string_table_grow_after1319.i:                    ; preds = %string_table_grow1318.i, %string_table_grow_after1283.i
  %string_ptrs_store_base1329.i = load ptr, ptr @pyib_string_ptrs, align 8
  %16 = sext i32 %new_string_id1315.i to i64
  %string_store_ptr_slot1330.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1329.i, i64 %16
  store ptr %fmt_buf1309.i, ptr %string_store_ptr_slot1330.i, align 8
  %string_lengths_store_base1331.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1332.i = getelementptr inbounds i32, ptr %string_lengths_store_base1331.i, i64 %16
  store i32 %fmt_prefix_arg1306.i, ptr %string_store_len_slot1332.i, align 4
  %next_string_id1333.i = add i32 %new_string_id1315.i, 1
  store i32 %next_string_id1333.i, ptr @pyib_next_string_id, align 4
  %string_ptr1369.i = load ptr, ptr %string_store_ptr_slot1330.i, align 8
  %puts2018.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1369.i)
  %fmul1519.i = fmul double %indvar.conv.i, %indvar.conv.i
  %num_str_buf1536.i = tail call ptr @malloc(i32 32)
  %num_str_len1537.i = tail call i32 (ptr, i32, ptr, ...) @snprintf(ptr %num_str_buf1536.i, i32 32, ptr nonnull @num_str_fmt.130, double %fmul1519.i)
  %new_string_id1538.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1539.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1540.not.i = icmp ult i32 %new_string_id1538.i, %string_table_capacity1539.i
  br i1 %string_table_needs_growth1540.not.i, label %string_table_grow_after1542.i, label %string_table_grow1541.i

string_table_grow1541.i:                          ; preds = %string_table_grow_after1319.i
  %string_table_is_empty1543.i = icmp eq i32 %string_table_capacity1539.i, 0
  %string_table_doubled1544.i = shl i32 %string_table_capacity1539.i, 1
  %string_table_new_capacity1545.i = select i1 %string_table_is_empty1543.i, i32 256, i32 %string_table_doubled1544.i
  %string_table_ptr_bytes1546.i = shl i32 %string_table_new_capacity1545.i, 3
  %string_table_i32_bytes1547.i = shl i32 %string_table_new_capacity1545.i, 2
  %string_table_old1548.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1549.i = tail call ptr @realloc(ptr %string_table_old1548.i, i32 %string_table_ptr_bytes1546.i)
  store ptr %string_table_new1549.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1550.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1551.i = tail call ptr @realloc(ptr %string_table_old1550.i, i32 %string_table_i32_bytes1547.i)
  store ptr %string_table_new1551.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1545.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1542.i

string_table_grow_after1542.i:                    ; preds = %string_table_grow1541.i, %string_table_grow_after1319.i
  %string_ptrs_store_base1552.i = load ptr, ptr @pyib_string_ptrs, align 8
  %17 = sext i32 %new_string_id1538.i to i64
  %string_store_ptr_slot1553.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1552.i, i64 %17
  store ptr %num_str_buf1536.i, ptr %string_store_ptr_slot1553.i, align 8
  %string_lengths_store_base1554.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1555.i = getelementptr inbounds i32, ptr %string_lengths_store_base1554.i, i64 %17
  store i32 %num_str_len1537.i, ptr %string_store_len_slot1555.i, align 4
  %next_string_id1556.i = add i32 %new_string_id1538.i, 1
  store i32 %next_string_id1556.i, ptr @pyib_next_string_id, align 4
  %string_ptr1561.i = load ptr, ptr %string_store_ptr_slot1553.i, align 8
  %fmt_prefix_arg1565.i = add i32 %num_str_len1537.i, 5
  %fmt_buf_size1567.i = add i32 %num_str_len1537.i, 6
  %fmt_buf1568.i = tail call ptr @malloc(i32 %fmt_buf_size1567.i)
  %fmt_copy_prefix1569.i = tail call ptr @memcpy(ptr %fmt_buf1568.i, ptr nonnull @fmt_prefix.131, i32 5)
  %fmt_after_prefix1570.i = getelementptr inbounds nuw i8, ptr %fmt_buf1568.i, i64 5
  %fmt_copy_arg1571.i = tail call ptr @memcpy(ptr nonnull %fmt_after_prefix1570.i, ptr %string_ptr1561.i, i32 %num_str_len1537.i)
  %18 = sext i32 %fmt_prefix_arg1565.i to i64
  %fmt_terminator1572.i = getelementptr inbounds i8, ptr %fmt_buf1568.i, i64 %18
  store i8 0, ptr %fmt_terminator1572.i, align 1
  %new_string_id1574.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity1575.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth1576.not.i = icmp ult i32 %new_string_id1574.i, %string_table_capacity1575.i
  br i1 %string_table_needs_growth1576.not.i, label %string_table_grow_after1578.i, label %string_table_grow1577.i

string_table_grow1577.i:                          ; preds = %string_table_grow_after1542.i
  %string_table_is_empty1579.i = icmp eq i32 %string_table_capacity1575.i, 0
  %string_table_doubled1580.i = shl i32 %string_table_capacity1575.i, 1
  %string_table_new_capacity1581.i = select i1 %string_table_is_empty1579.i, i32 256, i32 %string_table_doubled1580.i
  %string_table_ptr_bytes1582.i = shl i32 %string_table_new_capacity1581.i, 3
  %string_table_i32_bytes1583.i = shl i32 %string_table_new_capacity1581.i, 2
  %string_table_old1584.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new1585.i = tail call ptr @realloc(ptr %string_table_old1584.i, i32 %string_table_ptr_bytes1582.i)
  store ptr %string_table_new1585.i, ptr @pyib_string_ptrs, align 8
  %string_table_old1586.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new1587.i = tail call ptr @realloc(ptr %string_table_old1586.i, i32 %string_table_i32_bytes1583.i)
  store ptr %string_table_new1587.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity1581.i, ptr @pyib_string_table_capacity, align 4
  br label %string_table_grow_after1578.i

string_table_grow_after1578.i:                    ; preds = %string_table_grow1577.i, %string_table_grow_after1542.i
  %string_ptrs_store_base1588.i = load ptr, ptr @pyib_string_ptrs, align 8
  %19 = sext i32 %new_string_id1574.i to i64
  %string_store_ptr_slot1589.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base1588.i, i64 %19
  store ptr %fmt_buf1568.i, ptr %string_store_ptr_slot1589.i, align 8
  %string_lengths_store_base1590.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot1591.i = getelementptr inbounds i32, ptr %string_lengths_store_base1590.i, i64 %19
  store i32 %fmt_prefix_arg1565.i, ptr %string_store_len_slot1591.i, align 4
  %next_string_id1592.i = add i32 %new_string_id1574.i, 1
  store i32 %next_string_id1592.i, ptr @pyib_next_string_id, align 4
  %string_ptr1628.i = load ptr, ptr %string_store_ptr_slot1589.i, align 8
  %puts2019.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1628.i)
  %iter_has_next_pos.i = icmp samesign ult i32 %iter_next20202022.int.i, 2
  br i1 %iter_has_next_pos.i, label %for102_yield.i, label %py_main.exit

py_main.exit:                                     ; preds = %string_table_grow_after1578.i
  %string_ptrs_base1782.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot1783.i = getelementptr inbounds nuw i8, ptr %string_ptrs_base1782.i, i64 88
  %string_ptr1784.i = load ptr, ptr %string_ptr_slot1783.i, align 8
  %puts2017.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1784.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
