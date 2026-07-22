; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@pyib_next_string_id = internal unnamed_addr global i32 0
@pyib_string_table_capacity = internal unnamed_addr global i32 0
@str_data_0 = private unnamed_addr constant [7 x i8] c"Python\00", align 1
@str_data_1 = private unnamed_addr constant [39 x i8] c" is my favourite programming language.\00", align 1
@str_data_2 = private unnamed_addr constant [45 x i8] c"Python is my favourite programming language.\00", align 1
@str_data_3 = private unnamed_addr constant [11 x i8] c"I code in \00", align 1
@str_data_4 = private unnamed_addr constant [17 x i8] c"I code in Python\00", align 1
@str_data_5 = private unnamed_addr constant [26 x i8] c"%s is very easy to learn.\00", align 1
@str_data_6 = private unnamed_addr constant [30 x i8] c"Python is very easy to learn.\00", align 1
@str_data_7 = private unnamed_addr constant [36 x i8] c"I like the {} programming language.\00", align 1
@str_data_8 = private unnamed_addr constant [40 x i8] c"I like the Python programming language.\00", align 1
@str_data_9 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_10 = private unnamed_addr constant [6 x i8] c"False\00", align 1

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

declare ptr @memcpy(ptr, ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 88)
  %string_lengths_alloc = tail call ptr @malloc(i32 44)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store i32 11, ptr @pyib_string_table_capacity, align 4
  store i32 11, ptr @pyib_next_string_id, align 4
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 6, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 38, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 44, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 24
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 12
  store i32 10, ptr %string_init_len_slot6, align 4
  %string_init_ptr_slot7 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 32
  store ptr @str_data_4, ptr %string_init_ptr_slot7, align 8
  %string_init_len_slot8 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 16
  store i32 16, ptr %string_init_len_slot8, align 4
  %string_init_ptr_slot9 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 40
  store ptr @str_data_5, ptr %string_init_ptr_slot9, align 8
  %string_init_len_slot10 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 20
  store i32 25, ptr %string_init_len_slot10, align 4
  %string_init_ptr_slot11 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 48
  store ptr @str_data_6, ptr %string_init_ptr_slot11, align 8
  %string_init_len_slot12 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 24
  store i32 29, ptr %string_init_len_slot12, align 4
  %string_init_ptr_slot13 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 56
  store ptr @str_data_7, ptr %string_init_ptr_slot13, align 8
  %string_init_len_slot14 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 28
  store i32 35, ptr %string_init_len_slot14, align 4
  %string_init_ptr_slot15 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 64
  store ptr @str_data_8, ptr %string_init_ptr_slot15, align 8
  %string_init_len_slot16 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 32
  store i32 39, ptr %string_init_len_slot16, align 4
  %string_init_ptr_slot17 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 72
  store ptr @str_data_9, ptr %string_init_ptr_slot17, align 8
  %string_init_len_slot18 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 36
  store i32 4, ptr %string_init_len_slot18, align 4
  %string_init_ptr_slot19 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 80
  store ptr @str_data_10, ptr %string_init_ptr_slot19, align 8
  %string_init_len_slot20 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 40
  store i32 5, ptr %string_init_len_slot20, align 4
  %string_ptr.i = load ptr, ptr %string_init_ptr_slot3, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr.i)
  %string_ptrs_base111.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot112.i = getelementptr inbounds nuw i8, ptr %string_ptrs_base111.i, i64 24
  %string_ptr113.i = load ptr, ptr %string_ptr_slot112.i, align 8
  %string_lengths_base.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_len_slot.i = getelementptr inbounds nuw i8, ptr %string_lengths_base.i, i64 12
  %string_len.i = load i32, ptr %string_len_slot.i, align 4
  %string_ptr116.i = load ptr, ptr %string_ptrs_base111.i, align 8
  %string_len119.i = load i32, ptr %string_lengths_base.i, align 4
  %concat_len.i = add i32 %string_len119.i, %string_len.i
  %concat_buf_size.i = add i32 %concat_len.i, 1
  %concat_buf.i = tail call ptr @malloc(i32 %concat_buf_size.i)
  %concat_copy_lhs.i = tail call ptr @memcpy(ptr %concat_buf.i, ptr %string_ptr113.i, i32 %string_len.i)
  %0 = sext i32 %string_len.i to i64
  %concat_second.i = getelementptr inbounds i8, ptr %concat_buf.i, i64 %0
  %concat_copy_rhs.i = tail call ptr @memcpy(ptr %concat_second.i, ptr %string_ptr116.i, i32 %string_len119.i)
  %1 = sext i32 %concat_len.i to i64
  %concat_terminator.i = getelementptr inbounds i8, ptr %concat_buf.i, i64 %1
  store i8 0, ptr %concat_terminator.i, align 1
  %new_string_id120.i = load i32, ptr @pyib_next_string_id, align 4
  %string_table_capacity121.i = load i32, ptr @pyib_string_table_capacity, align 4
  %string_table_needs_growth122.not.i = icmp ult i32 %new_string_id120.i, %string_table_capacity121.i
  br i1 %string_table_needs_growth122.not.i, label %py_main.exit, label %string_table_grow123.i

string_table_grow123.i:                           ; preds = %entry
  %string_table_is_empty125.i = icmp eq i32 %string_table_capacity121.i, 0
  %string_table_doubled126.i = shl i32 %string_table_capacity121.i, 1
  %string_table_new_capacity127.i = select i1 %string_table_is_empty125.i, i32 256, i32 %string_table_doubled126.i
  %string_table_ptr_bytes128.i = shl i32 %string_table_new_capacity127.i, 3
  %string_table_i32_bytes129.i = shl i32 %string_table_new_capacity127.i, 2
  %string_table_old130.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_table_new131.i = tail call ptr @realloc(ptr %string_table_old130.i, i32 %string_table_ptr_bytes128.i)
  store ptr %string_table_new131.i, ptr @pyib_string_ptrs, align 8
  %string_table_old132.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_table_new133.i = tail call ptr @realloc(ptr %string_table_old132.i, i32 %string_table_i32_bytes129.i)
  store ptr %string_table_new133.i, ptr @pyib_string_lengths, align 8
  store i32 %string_table_new_capacity127.i, ptr @pyib_string_table_capacity, align 4
  br label %py_main.exit

py_main.exit:                                     ; preds = %entry, %string_table_grow123.i
  %string_ptrs_store_base134.i = load ptr, ptr @pyib_string_ptrs, align 8
  %2 = sext i32 %new_string_id120.i to i64
  %string_store_ptr_slot135.i = getelementptr inbounds ptr, ptr %string_ptrs_store_base134.i, i64 %2
  store ptr %concat_buf.i, ptr %string_store_ptr_slot135.i, align 8
  %string_lengths_store_base136.i = load ptr, ptr @pyib_string_lengths, align 8
  %string_store_len_slot137.i = getelementptr inbounds i32, ptr %string_lengths_store_base136.i, i64 %2
  store i32 %concat_len.i, ptr %string_store_len_slot137.i, align 4
  %next_string_id138.i = add i32 %new_string_id120.i, 1
  store i32 %next_string_id138.i, ptr @pyib_next_string_id, align 4
  %string_ptr174.i = load ptr, ptr %string_store_ptr_slot135.i, align 8
  %puts695.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr174.i)
  %string_ptrs_base348.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot349.i = getelementptr inbounds nuw i8, ptr %string_ptrs_base348.i, i64 48
  %string_ptr350.i = load ptr, ptr %string_ptr_slot349.i, align 8
  %puts696.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr350.i)
  %string_ptrs_base524.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot525.i = getelementptr inbounds nuw i8, ptr %string_ptrs_base524.i, i64 64
  %string_ptr526.i = load ptr, ptr %string_ptr_slot525.i, align 8
  %puts697.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr526.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
