; ModuleID = 'pyib'
source_filename = "pyib"

@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

; Function Attrs: nofree nosync nounwind memory(none)
define internal fastcc double @py_fn_fib_recursive(double %0) unnamed_addr #1 {
entry:
  %cmp = fcmp ugt double %0, 1.000000e+00
  br i1 %cmp, label %b12, label %common.ret1

common.ret1:                                      ; preds = %entry, %b12
  %common.ret1.op = phi double [ %fadd, %b12 ], [ %0, %entry ]
  ret double %common.ret1.op

b12:                                              ; preds = %entry
  %fsub = fadd double %0, -1.000000e+00
  %call = tail call fastcc double @py_fn_fib_recursive(double %fsub)
  %fsub93 = fadd double %0, -2.000000e+00
  %call104 = tail call fastcc double @py_fn_fib_recursive(double %fsub93)
  %fadd = fadd double %call, %call104
  br label %common.ret1
}

; Function Attrs: nofree nounwind
define noundef i32 @main() local_unnamed_addr #0 {
entry:
  %call.i = tail call fastcc double @py_fn_fib_recursive(double 4.000000e+01)
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %call.i)
  ret i32 0
}

attributes #0 = { nofree nounwind }
attributes #1 = { nofree nosync nounwind memory(none) }
