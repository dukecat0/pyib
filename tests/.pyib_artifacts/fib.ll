; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [14 x i8] c"fib_recursive\00", align 1
@str_data_1 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_2 = private unnamed_addr constant [6 x i8] c"False\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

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

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 24)
  %string_lengths_alloc = tail call ptr @malloc(i32 12)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 13, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 8
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 4
  store i32 4, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds nuw i8, ptr %string_ptrs_alloc, i64 16
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds nuw i8, ptr %string_lengths_alloc, i64 8
  store i32 5, ptr %string_init_len_slot4, align 4
  %call.i = tail call fastcc double @py_fn_fib_recursive(double 4.000000e+01)
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %call.i)
  ret i32 0
}

attributes #0 = { nofree nounwind }
attributes #1 = { nofree nosync nounwind memory(none) }
