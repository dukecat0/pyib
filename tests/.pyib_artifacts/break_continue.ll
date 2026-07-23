; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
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
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 5, ptr %string_init_len_slot2, align 4
  br label %b36.outer.i.i

b36.outer.i.i:                                    ; preds = %b70.i.i, %entry
  %total_ptr.0.ph.i.i = phi double [ %fadd.i.i, %b70.i.i ], [ 0.000000e+00, %entry ]
  %iter36_current.0.ph.i.i = phi double [ %iter_next.i.i, %b70.i.i ], [ 0.000000e+00, %entry ]
  br label %b36.i.i

b36.i.i:                                          ; preds = %for36_yield.i.i, %b36.outer.i.i
  %iter36_current.0.i.i = phi double [ %iter_next.i.i, %for36_yield.i.i ], [ %iter36_current.0.ph.i.i, %b36.outer.i.i ]
  %iter_has_next_pos.i.i = fcmp olt double %iter36_current.0.i.i, 1.000000e+01
  br i1 %iter_has_next_pos.i.i, label %for36_yield.i.i, label %b98.i.i.preheader

b54.i.i:                                          ; preds = %for36_yield.i.i
  %cmp99.i.i = fcmp oeq double %iter36_current.0.i.i, 7.000000e+00
  br i1 %cmp99.i.i, label %b98.i.i.preheader, label %b70.i.i

b98.i.i.preheader:                                ; preds = %b54.i.i, %b36.i.i
  br label %b98.i.i.outer

b70.i.i:                                          ; preds = %b54.i.i
  %fadd.i.i = fadd double %total_ptr.0.ph.i.i, %iter36_current.0.i.i
  br label %b36.outer.i.i

b86.loopexit.i.i:                                 ; preds = %b98.i.i
  %cmp182.i.i = fcmp olt double %fadd216.i.i, 7.000000e+00
  br i1 %cmp182.i.i, label %b98.i.i, label %py_main.exit

b98.i.i:                                          ; preds = %b98.i.i.outer, %b86.loopexit.i.i
  %j_num.1.i.i = phi double [ %fadd216.i.i, %b86.loopexit.i.i ], [ %j_num.1.i.i.ph, %b98.i.i.outer ]
  %fadd216.i.i = fadd double %j_num.1.i.i, 1.000000e+00
  %cmp248.i.i = fcmp oeq double %fadd216.i.i, 3.000000e+00
  br i1 %cmp248.i.i, label %b86.loopexit.i.i, label %b122.i.i

b122.i.i:                                         ; preds = %b98.i.i
  %cmp282.i.i = fcmp oeq double %fadd216.i.i, 6.000000e+00
  br i1 %cmp282.i.i, label %py_main.exit, label %b136.i.i

b136.i.i:                                         ; preds = %b122.i.i
  %fadd318.i.i = fadd double %total_ptr.2.i.i.ph, %fadd216.i.i
  %cmp350.i.i = fcmp olt double %fadd216.i.i, 7.000000e+00
  br i1 %cmp350.i.i, label %b98.i.i.outer, label %py_main.exit

b98.i.i.outer:                                    ; preds = %b98.i.i.preheader, %b136.i.i
  %j_num.1.i.i.ph = phi double [ 0.000000e+00, %b98.i.i.preheader ], [ %fadd216.i.i, %b136.i.i ]
  %total_ptr.2.i.i.ph = phi double [ %total_ptr.0.ph.i.i, %b98.i.i.preheader ], [ %fadd318.i.i, %b136.i.i ]
  br label %b98.i.i

for36_yield.i.i:                                  ; preds = %b36.i.i
  %iter_next.i.i = fadd double %iter36_current.0.i.i, 1.000000e+00
  %cmp.i.i = fcmp oeq double %iter36_current.0.i.i, 2.000000e+00
  br i1 %cmp.i.i, label %b36.i.i, label %b54.i.i

py_main.exit:                                     ; preds = %b122.i.i, %b136.i.i, %b86.loopexit.i.i
  %total_ptr.3.i.i = phi double [ %total_ptr.2.i.i.ph, %b86.loopexit.i.i ], [ %total_ptr.2.i.i.ph, %b122.i.i ], [ %fadd318.i.i, %b136.i.i ]
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %total_ptr.3.i.i)
  ret i32 0
}

attributes #0 = { nofree nounwind }
