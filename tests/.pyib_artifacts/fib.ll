; ModuleID = 'pyib'
source_filename = "pyib"

@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

; Function Attrs: nofree nosync nounwind memory(none)
define internal fastcc double @py_fn_fib_recursive(double %0) unnamed_addr #1 {
entry:
  %cmp = fcmp ugt double %0, 1.000000e+00
  br i1 %cmp, label %b12, label %b8

b8:                                               ; preds = %entry
  %return_value = alloca double, align 8
  store double %0, ptr %return_value, align 8
  br label %common.ret

b12:                                              ; preds = %entry
  %fsub = fadd double %0, -1.000000e+00
  %call = tail call fastcc double @py_fn_fib_recursive(double %fsub)
  %fsub95 = fadd double %0, -2.000000e+00
  %call106 = tail call fastcc double @py_fn_fib_recursive(double %fsub95)
  %fadd = fadd double %call, %call106
  %return_value133 = alloca double, align 8
  store double %fadd, ptr %return_value133, align 8
  br label %common.ret

common.ret:                                       ; preds = %b12, %b8
  %common.ret.op.in = phi ptr [ %return_value, %b8 ], [ %return_value133, %b12 ]
  %common.ret.op = load double, ptr %common.ret.op.in, align 8
  ret double %common.ret.op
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
