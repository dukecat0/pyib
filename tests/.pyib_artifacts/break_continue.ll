; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [5 x i8] c"main\00", align 1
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
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 4, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 5, ptr %string_init_len_slot4, align 4
  br label %b12.outer.i.i

b12.outer.i.i:                                    ; preds = %b38.i.i, %entry
  %total_ptr.0.ph.i.i = phi double [ %fadd.i.i, %b38.i.i ], [ 0.000000e+00, %entry ]
  %iter12_current.0.ph.i.i = phi double [ %iter_next.i.i, %b38.i.i ], [ 0.000000e+00, %entry ]
  br label %b12.i.i

b12.i.i:                                          ; preds = %for12_yield.i.i, %b12.outer.i.i
  %iter12_current.0.i.i = phi double [ %iter_next.i.i, %for12_yield.i.i ], [ %iter12_current.0.ph.i.i, %b12.outer.i.i ]
  %iter_has_next_pos.i.i = fcmp olt double %iter12_current.0.i.i, 1.000000e+01
  br i1 %iter_has_next_pos.i.i, label %for12_yield.i.i, label %b52.outer.i.i.preheader

b52.outer.i.i.preheader:                          ; preds = %b26.i.i, %b12.i.i
  br label %b52.outer.i.i

b26.i.i:                                          ; preds = %for12_yield.i.i
  %cmp99.i.i = fcmp oeq double %iter12_current.0.i.i, 7.000000e+00
  br i1 %cmp99.i.i, label %b52.outer.i.i.preheader, label %b38.i.i

b38.i.i:                                          ; preds = %b26.i.i
  %fadd.i.i = fadd double %total_ptr.0.ph.i.i, %iter12_current.0.i.i
  br label %b12.outer.i.i

b52.outer.i.i:                                    ; preds = %b52.outer.i.i.preheader, %b88.i.i
  %j_num.0.ph.i.i = phi double [ %fadd216.i.i, %b88.i.i ], [ 0.000000e+00, %b52.outer.i.i.preheader ]
  %total_ptr.1.ph.i.i = phi double [ %fadd318.i.i, %b88.i.i ], [ %total_ptr.0.ph.i.i, %b52.outer.i.i.preheader ]
  br label %b52.i.i

b52.i.i:                                          ; preds = %b60.i.i, %b52.outer.i.i
  %j_num.0.i.i = phi double [ %fadd216.i.i, %b60.i.i ], [ %j_num.0.ph.i.i, %b52.outer.i.i ]
  %cmp182.i.i = fcmp olt double %j_num.0.i.i, 7.000000e+00
  br i1 %cmp182.i.i, label %b60.i.i, label %py_main.exit

b60.i.i:                                          ; preds = %b52.i.i
  %fadd216.i.i = fadd double %j_num.0.i.i, 1.000000e+00
  %cmp248.i.i = fcmp oeq double %fadd216.i.i, 3.000000e+00
  br i1 %cmp248.i.i, label %b52.i.i, label %b78.i.i

b78.i.i:                                          ; preds = %b60.i.i
  %cmp282.i.i = fcmp oeq double %fadd216.i.i, 6.000000e+00
  br i1 %cmp282.i.i, label %py_main.exit, label %b88.i.i

b88.i.i:                                          ; preds = %b78.i.i
  %fadd318.i.i = fadd double %total_ptr.1.ph.i.i, %fadd216.i.i
  br label %b52.outer.i.i

for12_yield.i.i:                                  ; preds = %b12.i.i
  %iter_next.i.i = fadd double %iter12_current.0.i.i, 1.000000e+00
  %cmp.i.i = fcmp oeq double %iter12_current.0.i.i, 2.000000e+00
  br i1 %cmp.i.i, label %b12.i.i, label %b26.i.i

py_main.exit:                                     ; preds = %b78.i.i, %b52.i.i
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %total_ptr.1.ph.i.i)
  ret i32 0
}

attributes #0 = { nofree nounwind }
