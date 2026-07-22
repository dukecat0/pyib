; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@str_data_0 = private unnamed_addr constant [6 x i8] c"HELLO\00", align 1
@str_data_1 = private unnamed_addr constant [6 x i8] c"WORLD\00", align 1
@str_data_2 = private unnamed_addr constant [17 x i8] c"a is less than b\00", align 1
@str_data_3 = private unnamed_addr constant [20 x i8] c"c is not equal to d\00", align 1
@str_data_4 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_5 = private unnamed_addr constant [6 x i8] c"False\00", align 1

declare ptr @malloc(i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 48)
  %string_lengths_alloc = tail call ptr @malloc(i32 24)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 5, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 5, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 16, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 24
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 12
  store i32 19, ptr %string_init_len_slot6, align 4
  %string_init_ptr_slot7 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 32
  store ptr @str_data_4, ptr %string_init_ptr_slot7, align 8
  %string_init_len_slot8 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 16
  store i32 4, ptr %string_init_len_slot8, align 4
  %string_init_ptr_slot9 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 40
  store ptr @str_data_5, ptr %string_init_ptr_slot9, align 8
  %string_init_len_slot10 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 20
  store i32 5, ptr %string_init_len_slot10, align 4
  %string_ptr.i = load ptr, ptr %string_init_ptr_slot3, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr.i)
  %string_ptrs_base187.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot188.i = getelementptr inbounds nuw i8, ptr %string_ptrs_base187.i, i64 24
  %string_ptr189.i = load ptr, ptr %string_ptr_slot188.i, align 8
  %puts350.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr189.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
