; ModuleID = 'pyib'
source_filename = "pyib"

@fmt_print.79 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

; Function Attrs: nofree nounwind
define noundef i32 @main() local_unnamed_addr #0 {
entry:
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 3.000000e+00)
  %print_number_call.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 4.000000e+00)
  %print_number_call.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 5.000000e+00)
  %print_number_call.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 6.000000e+00)
  %print_number_call319.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 0.000000e+00)
  %print_number_call319.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 2.000000e+00)
  %print_number_call319.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 4.000000e+00)
  %print_number_call319.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 6.000000e+00)
  %print_number_call319.4.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 8.000000e+00)
  %print_number_call546.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 1.000000e+01)
  %print_number_call546.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 8.000000e+00)
  %print_number_call546.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 6.000000e+00)
  %print_number_call546.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 4.000000e+00)
  %print_number_call546.4.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 2.000000e+00)
  %print_number_call990.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 0.000000e+00)
  %print_number_call990.1.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 3.000000e+00)
  %print_number_call990.2.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 6.000000e+00)
  %print_number_call990.3.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.79, double 9.000000e+00)
  ret i32 0
}

attributes #0 = { nofree nounwind }
