; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@pyib_exc_type = internal unnamed_addr global i32 0
@pyib_exc_current = internal unnamed_addr global i1 false
@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@fmt_print.126 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [4 x i8] c"end\00", align 1
@str_data_1 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_2 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@pyib_msg_Exception_ = internal constant [10 x i8] c"Exception\0A"
@pyib_msg_ZeroDivisionError_ = internal constant [18 x i8] c"ZeroDivisionError\0A"

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

declare void @exit(i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 24)
  %string_lengths_alloc = tail call ptr @malloc(i32 12)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 3, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 4, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 2
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 2
  store i32 5, ptr %string_init_len_slot4, align 4
  store i32 2, ptr @pyib_exc_type, align 4
  store i1 true, ptr @pyib_exc_current, align 1
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call248.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.126, double 1.000000e+00)
  store i32 2, ptr @pyib_exc_type, align 4
  store i1 true, ptr @pyib_exc_current, align 1
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call761.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.126, double 3.000000e+00)
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call1105.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.126, double 2.100000e+01)
  store i32 2, ptr @pyib_exc_type, align 4
  store i1 true, ptr @pyib_exc_current, align 1
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call1370.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.126, double 4.000000e+00)
  store i32 2, ptr @pyib_exc_type, align 4
  store i1 true, ptr @pyib_exc_current, align 1
  store i32 0, ptr @pyib_exc_type, align 4
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

b306.i:                                           ; preds = %exc_tuple_after.i
  %print_number_call1782.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.126, double 5.000000e+00)
  store i32 0, ptr @pyib_exc_type, align 4
  %string_ptrs_base1876.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr1878.i = load ptr, ptr %string_ptrs_base1876.i, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1878.i)
  br label %py_main.exit

b334.i:                                           ; preds = %exc_tuple_after.i, %list_grow_after1540.i
  %reraise_code1799.i.b = load i1, ptr @pyib_exc_current, align 1
  %reraise_code1799.i = select i1 %reraise_code1799.i.b, i32 2, i32 0
  store i32 %reraise_code1799.i, ptr @pyib_exc_type, align 4
  br label %py_main.exit

list_table_grow.i:                                ; preds = %entry
  %list_table_is_empty.i = icmp eq i32 %list_table_capacity.i, 0
  %list_table_doubled.i = shl i32 %list_table_capacity.i, 1
  %list_table_new_capacity.i = select i1 %list_table_is_empty.i, i32 256, i32 %list_table_doubled.i
  %list_table_ptr_bytes.i = shl i32 %list_table_new_capacity.i, 3
  %list_table_i32_bytes.i = shl i32 %list_table_new_capacity.i, 2
  %list_table_old.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new.i = tail call ptr @realloc(ptr %list_table_old.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1501.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1502.i = tail call ptr @realloc(ptr %list_table_old1501.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new1502.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1503.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1504.i = tail call ptr @realloc(ptr %list_table_old1503.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new1504.i, ptr @pyib_list_lengths, align 8
  %list_table_old1505.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1506.i = tail call ptr @realloc(ptr %list_table_old1505.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new1506.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after.i

list_table_grow_after.i:                          ; preds = %list_table_grow.i, %entry
  %list_length_ptr_base1507.i = load ptr, ptr @pyib_list_lengths, align 8
  %0 = sext i32 %list_id.i to i64
  %list_length_ptr1508.i = getelementptr inbounds i32, ptr %list_length_ptr_base1507.i, i64 %0
  store i32 0, ptr %list_length_ptr1508.i, align 4
  %list_capacity_ptr_base.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base.i, i64 %0
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1509.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1510.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1509.i, i64 %0
  %list_tag_base_slot_base1511.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1512.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1511.i, i64 %0
  store ptr %list_values_alloc.i, ptr %list_value_base_slot1510.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_base_slot1512.i, align 8
  %list_length_ptr_base1513.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1514.i = getelementptr inbounds i32, ptr %list_length_ptr_base1513.i, i64 %0
  %list_len1515.i = load i32, ptr %list_length_ptr1514.i, align 4
  %list_capacity_ptr_base1516.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1517.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1516.i, i64 %0
  %list_capacity.i = load i32, ptr %list_capacity_ptr1517.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len1515.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %list_table_grow_after.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len1515.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %old_list_values.i = load ptr, ptr %list_value_base_slot1510.i, align 8
  %new_list_values.i = tail call ptr @realloc(ptr %old_list_values.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot1510.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot1512.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr1517.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %list_table_grow_after.i
  %list_value_base_slot_base1522.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1523.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1522.i, i64 %0
  %list_value_base1524.i = load ptr, ptr %list_value_base_slot1523.i, align 8
  %1 = sext i32 %list_len1515.i to i64
  %list_value_ptr1525.i = getelementptr inbounds double, ptr %list_value_base1524.i, i64 %1
  %list_tag_base_slot_base1526.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1527.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1526.i, i64 %0
  %list_tag_base1528.i = load ptr, ptr %list_tag_base_slot1527.i, align 8
  %list_tag_ptr1529.i = getelementptr inbounds i32, ptr %list_tag_base1528.i, i64 %1
  store double 3.000000e+00, ptr %list_value_ptr1525.i, align 8
  store i32 9, ptr %list_tag_ptr1529.i, align 4
  %list_len_inc.i = add i32 %list_len1515.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr1514.i, align 4
  %list_length_ptr_base1531.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1532.i = getelementptr inbounds i32, ptr %list_length_ptr_base1531.i, i64 %0
  %list_len1533.i = load i32, ptr %list_length_ptr1532.i, align 4
  %list_capacity_ptr_base1535.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1536.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1535.i, i64 %0
  %list_capacity1537.i = load i32, ptr %list_capacity_ptr1536.i, align 4
  %list_needs_growth1538.not.i = icmp ult i32 %list_len1533.i, %list_capacity1537.i
  br i1 %list_needs_growth1538.not.i, label %list_grow_after1540.i, label %list_grow1539.i

list_grow1539.i:                                  ; preds = %list_grow_after.i
  %list_capacity_doubled1541.i = shl i32 %list_capacity1537.i, 1
  %list_required_capacity1542.i = add i32 %list_len1533.i, 1
  %list_new_capacity1544.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1541.i, i32 %list_required_capacity1542.i)
  %list_value_bytes1545.i = shl i32 %list_new_capacity1544.i, 3
  %list_tag_bytes1546.i = shl i32 %list_new_capacity1544.i, 2
  %old_list_values1551.i = load ptr, ptr %list_value_base_slot1523.i, align 8
  %old_list_tags1552.i = load ptr, ptr %list_tag_base_slot1527.i, align 8
  %new_list_values1553.i = tail call ptr @realloc(ptr %old_list_values1551.i, i32 %list_value_bytes1545.i)
  %new_list_tags1554.i = tail call ptr @realloc(ptr %old_list_tags1552.i, i32 %list_tag_bytes1546.i)
  store ptr %new_list_values1553.i, ptr %list_value_base_slot1523.i, align 8
  store ptr %new_list_tags1554.i, ptr %list_tag_base_slot1527.i, align 8
  store i32 %list_new_capacity1544.i, ptr %list_capacity_ptr1536.i, align 4
  br label %list_grow_after1540.i

list_grow_after1540.i:                            ; preds = %list_grow1539.i, %list_grow_after.i
  %list_value_base_slot_base1556.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1557.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1556.i, i64 %0
  %list_value_base1558.i = load ptr, ptr %list_value_base_slot1557.i, align 8
  %2 = sext i32 %list_len1533.i to i64
  %list_value_ptr1559.i = getelementptr inbounds double, ptr %list_value_base1558.i, i64 %2
  %list_tag_base_slot_base1560.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1561.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1560.i, i64 %0
  %list_tag_base1562.i = load ptr, ptr %list_tag_base_slot1561.i, align 8
  %list_tag_ptr1563.i = getelementptr inbounds i32, ptr %list_tag_base1562.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr1559.i, align 8
  store i32 9, ptr %list_tag_ptr1563.i, align 4
  %list_len_inc1564.i = add i32 %list_len1533.i, 1
  store i32 %list_len_inc1564.i, ptr %list_length_ptr1532.i, align 4
  %list_length_ptr_base1582.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1583.i = getelementptr inbounds i32, ptr %list_length_ptr_base1582.i, i64 %0
  %list_len1584.i = load i32, ptr %list_length_ptr1583.i, align 4
  %exc_tuple_keep_going2231.not.i = icmp eq i32 %list_len1584.i, 0
  br i1 %exc_tuple_keep_going2231.not.i, label %b334.i, label %exc_tuple_body.lr.ph.i

exc_tuple_body.lr.ph.i:                           ; preds = %list_grow_after1540.i
  %list_value_base1588.i = load ptr, ptr %list_value_base_slot1557.i, align 8
  %xtraiter = and i32 %list_len1584.i, 1
  %3 = icmp eq i32 %list_len1584.i, 1
  br i1 %3, label %exc_tuple_after.i.unr-lcssa, label %exc_tuple_body.lr.ph.i.new

exc_tuple_body.lr.ph.i.new:                       ; preds = %exc_tuple_body.lr.ph.i
  %unroll_iter = and i32 %list_len1584.i, -2
  br label %exc_tuple_body.i

exc_tuple_body.i:                                 ; preds = %exc_tuple_body.i, %exc_tuple_body.lr.ph.i.new
  %exc_tuple_next22292233.i = phi i32 [ 0, %exc_tuple_body.lr.ph.i.new ], [ %exc_tuple_next.i.1, %exc_tuple_body.i ]
  %exc_tuple_or22302232.i = phi i1 [ false, %exc_tuple_body.lr.ph.i.new ], [ %exc_tuple_or.i.1, %exc_tuple_body.i ]
  %niter = phi i32 [ 0, %exc_tuple_body.lr.ph.i.new ], [ %niter.next.1, %exc_tuple_body.i ]
  %4 = sext i32 %exc_tuple_next22292233.i to i64
  %list_value_ptr1589.i = getelementptr inbounds double, ptr %list_value_base1588.i, i64 %4
  %list_value1594.i = load double, ptr %list_value_ptr1589.i, align 8
  %cls_is_exception1596.i = fcmp oeq double %list_value1594.i, 1.000000e+00
  %exc_eq_cls1597.i = fcmp oeq double %list_value1594.i, 2.000000e+00
  %cls_is_arith1598.i = fcmp oeq double %list_value1594.i, 1.200000e+01
  %match_a1608.i = or i1 %cls_is_exception1596.i, %exc_eq_cls1597.i
  %match_b1609.i = or i1 %cls_is_arith1598.i, %match_a1608.i
  %exc_tuple_or.i = or i1 %exc_tuple_or22302232.i, %match_b1609.i
  %exc_tuple_next.i = or disjoint i32 %exc_tuple_next22292233.i, 1
  %5 = sext i32 %exc_tuple_next.i to i64
  %list_value_ptr1589.i.1 = getelementptr inbounds double, ptr %list_value_base1588.i, i64 %5
  %list_value1594.i.1 = load double, ptr %list_value_ptr1589.i.1, align 8
  %cls_is_exception1596.i.1 = fcmp oeq double %list_value1594.i.1, 1.000000e+00
  %exc_eq_cls1597.i.1 = fcmp oeq double %list_value1594.i.1, 2.000000e+00
  %cls_is_arith1598.i.1 = fcmp oeq double %list_value1594.i.1, 1.200000e+01
  %match_a1608.i.1 = or i1 %cls_is_exception1596.i.1, %exc_eq_cls1597.i.1
  %match_b1609.i.1 = or i1 %cls_is_arith1598.i.1, %match_a1608.i.1
  %exc_tuple_or.i.1 = or i1 %exc_tuple_or.i, %match_b1609.i.1
  %exc_tuple_next.i.1 = add nuw i32 %exc_tuple_next22292233.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %exc_tuple_after.i.unr-lcssa, label %exc_tuple_body.i

exc_tuple_after.i.unr-lcssa:                      ; preds = %exc_tuple_body.i, %exc_tuple_body.lr.ph.i
  %exc_tuple_or.i.lcssa.ph = phi i1 [ undef, %exc_tuple_body.lr.ph.i ], [ %exc_tuple_or.i.1, %exc_tuple_body.i ]
  %exc_tuple_next22292233.i.unr = phi i32 [ 0, %exc_tuple_body.lr.ph.i ], [ %exc_tuple_next.i.1, %exc_tuple_body.i ]
  %exc_tuple_or22302232.i.unr = phi i1 [ false, %exc_tuple_body.lr.ph.i ], [ %exc_tuple_or.i.1, %exc_tuple_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %exc_tuple_after.i, label %exc_tuple_body.i.epil

exc_tuple_body.i.epil:                            ; preds = %exc_tuple_after.i.unr-lcssa
  %6 = sext i32 %exc_tuple_next22292233.i.unr to i64
  %list_value_ptr1589.i.epil = getelementptr inbounds double, ptr %list_value_base1588.i, i64 %6
  %list_value1594.i.epil = load double, ptr %list_value_ptr1589.i.epil, align 8
  %cls_is_exception1596.i.epil = fcmp oeq double %list_value1594.i.epil, 1.000000e+00
  %exc_eq_cls1597.i.epil = fcmp oeq double %list_value1594.i.epil, 2.000000e+00
  %cls_is_arith1598.i.epil = fcmp oeq double %list_value1594.i.epil, 1.200000e+01
  %match_a1608.i.epil = or i1 %cls_is_exception1596.i.epil, %exc_eq_cls1597.i.epil
  %match_b1609.i.epil = or i1 %cls_is_arith1598.i.epil, %match_a1608.i.epil
  %exc_tuple_or.i.epil = or i1 %exc_tuple_or22302232.i.unr, %match_b1609.i.epil
  br label %exc_tuple_after.i

exc_tuple_after.i:                                ; preds = %exc_tuple_after.i.unr-lcssa, %exc_tuple_body.i.epil
  %exc_tuple_or.i.lcssa = phi i1 [ %exc_tuple_or.i.lcssa.ph, %exc_tuple_after.i.unr-lcssa ], [ %exc_tuple_or.i.epil, %exc_tuple_body.i.epil ]
  br i1 %exc_tuple_or.i.lcssa, label %b306.i, label %b334.i

py_main.exit:                                     ; preds = %b306.i, %b334.i
  %main_exc = load i32, ptr @pyib_exc_type, align 4
  switch i32 %main_exc, label %default.unreachable [
    i32 0, label %main_done
    i32 1, label %uncaught_case
    i32 2, label %uncaught_case5
  ]

main_done:                                        ; preds = %py_main.exit
  ret i32 0

uncaught_case:                                    ; preds = %py_main.exit
  %write_stderr = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_Exception_, i32 10)
  tail call void @exit(i32 1)
  unreachable

uncaught_case5:                                   ; preds = %py_main.exit
  %write_stderr17 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_ZeroDivisionError_, i32 18)
  tail call void @exit(i32 1)
  unreachable

default.unreachable:                              ; preds = %py_main.exit
  unreachable
}

declare i32 @write(i32, ptr, i32) local_unnamed_addr

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
