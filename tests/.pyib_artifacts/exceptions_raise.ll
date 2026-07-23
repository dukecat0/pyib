; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_exc_type = internal unnamed_addr global i32 0
@pyib_exc_current = internal unnamed_addr global i32 0
@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@fmt_print.167 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [5 x i8] c"boom\00", align 1
@str_data_1 = private unnamed_addr constant [4 x i8] c"end\00", align 1
@str_data_2 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_3 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@pyib_msg_Exception_ = internal constant [10 x i8] c"Exception\0A"
@pyib_msg_ZeroDivisionError_ = internal constant [18 x i8] c"ZeroDivisionError\0A"
@pyib_msg_ValueError_ = internal constant [11 x i8] c"ValueError\0A"
@pyib_msg_TypeError_ = internal constant [10 x i8] c"TypeError\0A"
@pyib_msg_IndexError_ = internal constant [11 x i8] c"IndexError\0A"
@pyib_msg_KeyError_ = internal constant [9 x i8] c"KeyError\0A"
@pyib_msg_RuntimeError_ = internal constant [13 x i8] c"RuntimeError\0A"
@pyib_msg_StopIteration_ = internal constant [14 x i8] c"StopIteration\0A"
@pyib_msg_OverflowError_ = internal constant [14 x i8] c"OverflowError\0A"
@pyib_msg_NameError_ = internal constant [10 x i8] c"NameError\0A"
@pyib_msg_AssertionError_ = internal constant [15 x i8] c"AssertionError\0A"
@pyib_msg_ArithmeticError_ = internal constant [16 x i8] c"ArithmeticError\0A"
@pyib_msg_LookupError_ = internal constant [12 x i8] c"LookupError\0A"
@pyib_msg_BaseException_ = internal constant [14 x i8] c"BaseException\0A"

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare void @exit(i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 32)
  %string_lengths_alloc = tail call ptr @malloc(i32 16)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 3, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 2
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 2
  store i32 4, ptr %string_init_len_slot4, align 4
  %string_init_ptr_slot5 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 3
  store ptr @str_data_3, ptr %string_init_ptr_slot5, align 8
  %string_init_len_slot6 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 3
  store i32 5, ptr %string_init_len_slot6, align 4
  store i32 3, ptr @pyib_exc_type, align 4
  store i32 3, ptr @pyib_exc_current, align 4
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.167, double 1.000000e+00)
  store i32 7, ptr @pyib_exc_type, align 4
  store i32 7, ptr @pyib_exc_current, align 4
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call403.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.167, double 2.000000e+00)
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call682.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.167, double 2.000000e+01)
  store i32 2, ptr @pyib_exc_type, align 4
  store i32 2, ptr @pyib_exc_current, align 4
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call857.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.167, double -1.000000e+00)
  %exc_before_div.i.i1867.i = load i32, ptr @pyib_exc_type, align 4
  %exc_raised.not.i.i1868.i = icmp eq i32 %exc_before_div.i.i1867.i, 0
  %common.ret.op.i.i1869.i = select i1 %exc_raised.not.i.i1868.i, double 2.500000e+01, double 0.000000e+00
  br i1 %exc_raised.not.i.i1868.i, label %py_fn_run.exit1875.i, label %exc_pad_34.i1870.i

b324.i:                                           ; preds = %exc_pad_316.i
  %print_number_call1453.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.167, double 4.000000e+00)
  store i32 0, ptr @pyib_exc_type, align 4
  br label %b360.i

b352.i:                                           ; preds = %exc_pad_316.i
  store i32 %storemerge.i.i, ptr @pyib_exc_type, align 4
  br label %py_main.exit

b360.i:                                           ; preds = %print_number1093.i, %b324.i
  %string_ptrs_base1547.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr_slot1548.i = getelementptr inbounds ptr, ptr %string_ptrs_base1547.i, i64 1
  %string_ptr1549.i = load ptr, ptr %string_ptr_slot1548.i, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1549.i)
  br label %py_main.exit

exc_pad_316.i:                                    ; preds = %print_number899.i
  store i32 0, ptr @pyib_exc_type, align 4
  %exc_eq_cls1268.i = icmp eq i32 %storemerge.i.i, 2
  br i1 %exc_eq_cls1268.i, label %b324.i, label %b352.i

b60.i1872.i:                                      ; preds = %exc_pad_34.i1870.i
  store i32 %exc_before_div.i.i1867.i, ptr @pyib_exc_type, align 4
  store i32 %exc_before_div.i.i1867.i, ptr @pyib_exc_current, align 4
  br label %py_fn_run.exit1875.i.sink.split

exc_pad_34.i1870.i:                               ; preds = %entry
  store i32 %exc_before_div.i.i1867.i, ptr @pyib_exc_current, align 4
  store i32 0, ptr @pyib_exc_type, align 4
  %exc_eq_cls.i1871.i = icmp eq i32 %exc_before_div.i.i1867.i, 2
  br i1 %exc_eq_cls.i1871.i, label %py_fn_run.exit1875.i.sink.split, label %b60.i1872.i

py_fn_run.exit1875.i.sink.split:                  ; preds = %exc_pad_34.i1870.i, %b60.i1872.i
  %exc_before_div.i.i1867.i.sink = phi i32 [ %exc_before_div.i.i1867.i, %b60.i1872.i ], [ 0, %exc_pad_34.i1870.i ]
  %common.ret.op.i1873.i.ph = phi double [ 0.000000e+00, %b60.i1872.i ], [ -1.000000e+00, %exc_pad_34.i1870.i ]
  store i32 %exc_before_div.i.i1867.i.sink, ptr @pyib_exc_type, align 4
  br label %py_fn_run.exit1875.i

py_fn_run.exit1875.i:                             ; preds = %py_fn_run.exit1875.i.sink.split, %entry
  %common.ret.op.i1873.i = phi double [ %common.ret.op.i.i1869.i, %entry ], [ %common.ret.op.i1873.i.ph, %py_fn_run.exit1875.i.sink.split ]
  %exc_check883.i = load i32, ptr @pyib_exc_type, align 4
  %exc_raised884.not.i = icmp eq i32 %exc_check883.i, 0
  br i1 %exc_raised884.not.i, label %print_number899.i, label %py_main.exit

print_number899.i:                                ; preds = %py_fn_run.exit1875.i
  %print_number_call1032.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.167, double %common.ret.op.i1873.i)
  store i32 2, ptr @pyib_exc_type, align 4
  store i32 2, ptr @pyib_exc_current, align 4
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.167, double 3.000000e+00)
  %storemerge.i.i = load i32, ptr @pyib_exc_current, align 4
  store i32 %storemerge.i.i, ptr @pyib_exc_type, align 4
  %exc_raised1079.not.i = icmp eq i32 %storemerge.i.i, 0
  br i1 %exc_raised1079.not.i, label %print_number1093.i, label %exc_pad_316.i

print_number1093.i:                               ; preds = %print_number899.i
  %print_number_call1226.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.167, double 0.000000e+00)
  br label %b360.i

py_main.exit:                                     ; preds = %b352.i, %b360.i, %py_fn_run.exit1875.i
  %main_exc = load i32, ptr @pyib_exc_type, align 4
  switch i32 %main_exc, label %uncaught_default [
    i32 0, label %main_done
    i32 1, label %uncaught_case
    i32 2, label %uncaught_case7
    i32 3, label %uncaught_case8
    i32 4, label %uncaught_case9
    i32 5, label %uncaught_case10
    i32 6, label %uncaught_case11
    i32 7, label %uncaught_case12
    i32 8, label %uncaught_case13
    i32 9, label %uncaught_case14
    i32 10, label %uncaught_case15
    i32 11, label %uncaught_case16
    i32 12, label %uncaught_case17
    i32 13, label %uncaught_case18
  ]

main_done:                                        ; preds = %py_main.exit
  ret i32 0

uncaught_case:                                    ; preds = %py_main.exit
  %write_stderr = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_Exception_, i32 10)
  tail call void @exit(i32 1)
  unreachable

uncaught_case7:                                   ; preds = %py_main.exit
  %write_stderr19 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_ZeroDivisionError_, i32 18)
  tail call void @exit(i32 1)
  unreachable

uncaught_case8:                                   ; preds = %py_main.exit
  %write_stderr20 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_ValueError_, i32 11)
  tail call void @exit(i32 1)
  unreachable

uncaught_case9:                                   ; preds = %py_main.exit
  %write_stderr21 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_TypeError_, i32 10)
  tail call void @exit(i32 1)
  unreachable

uncaught_case10:                                  ; preds = %py_main.exit
  %write_stderr22 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_IndexError_, i32 11)
  tail call void @exit(i32 1)
  unreachable

uncaught_case11:                                  ; preds = %py_main.exit
  %write_stderr23 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_KeyError_, i32 9)
  tail call void @exit(i32 1)
  unreachable

uncaught_case12:                                  ; preds = %py_main.exit
  %write_stderr24 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_RuntimeError_, i32 13)
  tail call void @exit(i32 1)
  unreachable

uncaught_case13:                                  ; preds = %py_main.exit
  %write_stderr25 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_StopIteration_, i32 14)
  tail call void @exit(i32 1)
  unreachable

uncaught_case14:                                  ; preds = %py_main.exit
  %write_stderr26 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_OverflowError_, i32 14)
  tail call void @exit(i32 1)
  unreachable

uncaught_case15:                                  ; preds = %py_main.exit
  %write_stderr27 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_NameError_, i32 10)
  tail call void @exit(i32 1)
  unreachable

uncaught_case16:                                  ; preds = %py_main.exit
  %write_stderr28 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_AssertionError_, i32 15)
  tail call void @exit(i32 1)
  unreachable

uncaught_case17:                                  ; preds = %py_main.exit
  %write_stderr29 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_ArithmeticError_, i32 16)
  tail call void @exit(i32 1)
  unreachable

uncaught_case18:                                  ; preds = %py_main.exit
  %write_stderr30 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_LookupError_, i32 12)
  tail call void @exit(i32 1)
  unreachable

uncaught_default:                                 ; preds = %py_main.exit
  %write_stderr_default = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_BaseException_, i32 14)
  tail call void @exit(i32 1)
  unreachable
}

declare i32 @write(i32, ptr, i32) local_unnamed_addr

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
