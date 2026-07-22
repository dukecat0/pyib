; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@fmt_print.26 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [10 x i8] c"countdown\00", align 1
@str_data_1 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_2 = private unnamed_addr constant [6 x i8] c"False\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 24)
  %string_lengths_alloc = tail call ptr @malloc(i32 12)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 9, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 4, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 5, ptr %string_init_len_slot4, align 4
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double 0.000000e+00)
  %print_number_call.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double 1.000000e+00)
  %print_number_call.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double 2.000000e+00)
  %print_number_call.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double 3.000000e+00)
  %print_number_call.4.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double 4.000000e+00)
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double 3.000000e+00)
  %print_number_call.i.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double 2.000000e+00)
  %print_number_call.i.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.26, double 1.000000e+00)
  ret i32 0
}

attributes #0 = { nofree nounwind }
