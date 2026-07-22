; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@fmt_print.83 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_1 = private unnamed_addr constant [6 x i8] c"False\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 16)
  %string_lengths_alloc = tail call ptr @malloc(i32 8)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 5, ptr %string_init_len_slot2, align 4
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 3.000000e+00)
  %print_number_call.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 4.000000e+00)
  %print_number_call.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 5.000000e+00)
  %print_number_call.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 6.000000e+00)
  %print_number_call322.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 0.000000e+00)
  %print_number_call322.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 2.000000e+00)
  %print_number_call322.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 4.000000e+00)
  %print_number_call322.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 6.000000e+00)
  %print_number_call322.4.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 8.000000e+00)
  %print_number_call552.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 1.000000e+01)
  %print_number_call552.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 8.000000e+00)
  %print_number_call552.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 6.000000e+00)
  %print_number_call552.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 4.000000e+00)
  %print_number_call552.4.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 2.000000e+00)
  %print_number_call1002.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 0.000000e+00)
  %print_number_call1002.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 3.000000e+00)
  %print_number_call1002.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 6.000000e+00)
  %print_number_call1002.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.83, double 9.000000e+00)
  ret i32 0
}

attributes #0 = { nofree nounwind }
