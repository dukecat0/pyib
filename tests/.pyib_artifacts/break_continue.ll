; ModuleID = 'pyib'
source_filename = "pyib"

@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

; Function Attrs: nofree nounwind
define noundef i32 @main() local_unnamed_addr #0 {
entry:
  br label %b28.outer.i.i

b28.outer.i.i:                                    ; preds = %b60.i.i, %entry
  %total_ptr.0.ph.i.i = phi double [ %fadd.i.i, %b60.i.i ], [ 0.000000e+00, %entry ]
  %iter28_current.0.ph.i.i = phi double [ %iter_next.i.i, %b60.i.i ], [ 0.000000e+00, %entry ]
  br label %b28.i.i

b28.i.i:                                          ; preds = %for28_yield.i.i, %b28.outer.i.i
  %iter28_current.0.i.i = phi double [ %iter_next.i.i, %for28_yield.i.i ], [ %iter28_current.0.ph.i.i, %b28.outer.i.i ]
  %iter_has_next.i.i = fcmp olt double %iter28_current.0.i.i, 1.000000e+01
  br i1 %iter_has_next.i.i, label %for28_yield.i.i, label %b88.i.i.preheader

b46.i.i:                                          ; preds = %for28_yield.i.i
  %cmp99.i.i = fcmp oeq double %iter28_current.0.i.i, 7.000000e+00
  br i1 %cmp99.i.i, label %b88.i.i.preheader, label %b60.i.i

b88.i.i.preheader:                                ; preds = %b46.i.i, %b28.i.i
  br label %b88.i.i.outer

b60.i.i:                                          ; preds = %b46.i.i
  %fadd.i.i = fadd double %total_ptr.0.ph.i.i, %iter28_current.0.i.i
  br label %b28.outer.i.i

b78.loopexit.i.i:                                 ; preds = %b88.i.i
  %cmp182.i.i = fcmp olt double %fadd216.i.i, 7.000000e+00
  br i1 %cmp182.i.i, label %b88.i.i, label %py_main.exit

b88.i.i:                                          ; preds = %b88.i.i.outer, %b78.loopexit.i.i
  %j_num.1.i.i = phi double [ %fadd216.i.i, %b78.loopexit.i.i ], [ %j_num.1.i.i.ph, %b88.i.i.outer ]
  %fadd216.i.i = fadd double %j_num.1.i.i, 1.000000e+00
  %cmp248.i.i = fcmp oeq double %fadd216.i.i, 3.000000e+00
  br i1 %cmp248.i.i, label %b78.loopexit.i.i, label %b110.i.i

b110.i.i:                                         ; preds = %b88.i.i
  %cmp282.i.i = fcmp oeq double %fadd216.i.i, 6.000000e+00
  br i1 %cmp282.i.i, label %py_main.exit, label %b122.i.i

b122.i.i:                                         ; preds = %b110.i.i
  %fadd318.i.i = fadd double %total_ptr.2.i.i.ph, %fadd216.i.i
  %cmp350.i.i = fcmp olt double %fadd216.i.i, 7.000000e+00
  br i1 %cmp350.i.i, label %b88.i.i.outer, label %py_main.exit

b88.i.i.outer:                                    ; preds = %b88.i.i.preheader, %b122.i.i
  %j_num.1.i.i.ph = phi double [ 0.000000e+00, %b88.i.i.preheader ], [ %fadd216.i.i, %b122.i.i ]
  %total_ptr.2.i.i.ph = phi double [ %total_ptr.0.ph.i.i, %b88.i.i.preheader ], [ %fadd318.i.i, %b122.i.i ]
  br label %b88.i.i

for28_yield.i.i:                                  ; preds = %b28.i.i
  %iter_next.i.i = fadd double %iter28_current.0.i.i, 1.000000e+00
  %cmp.i.i = fcmp oeq double %iter28_current.0.i.i, 2.000000e+00
  br i1 %cmp.i.i, label %b28.i.i, label %b46.i.i

py_main.exit:                                     ; preds = %b110.i.i, %b122.i.i, %b78.loopexit.i.i
  %total_ptr.3.i.i = phi double [ %total_ptr.2.i.i.ph, %b78.loopexit.i.i ], [ %total_ptr.2.i.i.ph, %b110.i.i ], [ %fadd318.i.i, %b122.i.i ]
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %total_ptr.3.i.i)
  ret i32 0
}

attributes #0 = { nofree nounwind }
