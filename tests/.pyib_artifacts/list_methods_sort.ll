; ModuleID = 'pyib'
source_filename = "pyib"

@fmt_print.15 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@list_comma.45 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.46 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@str.62 = private unnamed_addr constant [2 x i8] c"]\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

; Function Attrs: mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite)
declare void @free(ptr allocptr nocapture noundef) local_unnamed_addr #1

define noundef i32 @main() local_unnamed_addr {
entry:
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_values_alloc7.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc8.i = tail call ptr @malloc(i32 32)
  store double 4.000000e+00, ptr %list_values_alloc7.i, align 8
  store i32 0, ptr %list_tags_alloc8.i, align 4
  %list_value_ptr41.i = getelementptr inbounds nuw i8, ptr %list_values_alloc7.i, i64 8
  %list_tag_ptr44.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc8.i, i64 4
  store double 1.000000e+00, ptr %list_value_ptr41.i, align 8
  store i32 0, ptr %list_tag_ptr44.i, align 4
  %list_value_ptr70.i = getelementptr inbounds nuw i8, ptr %list_values_alloc7.i, i64 16
  %list_tag_ptr73.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc8.i, i64 8
  store double 3.000000e+00, ptr %list_value_ptr70.i, align 8
  store i32 0, ptr %list_tag_ptr73.i, align 4
  %list_value_ptr99.i = getelementptr inbounds nuw i8, ptr %list_values_alloc7.i, i64 24
  %list_tag_ptr102.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc8.i, i64 12
  store double 1.000000e+00, ptr %list_value_ptr99.i, align 8
  store i32 0, ptr %list_tag_ptr102.i, align 4
  %list_value_ptr128.i = getelementptr inbounds nuw i8, ptr %list_values_alloc7.i, i64 32
  %list_tag_ptr131.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc8.i, i64 16
  store double 2.000000e+00, ptr %list_value_ptr128.i, align 8
  store i32 0, ptr %list_tag_ptr131.i, align 4
  %list_tag.i = load i32, ptr %list_tags_alloc8.i, align 4
  %list_value.i = load double, ptr %list_values_alloc7.i, align 8
  store double %list_value.i, ptr %list_values_alloc.i, align 8
  store i32 %list_tag.i, ptr %list_tags_alloc.i, align 4
  %list_tag.1.i = load i32, ptr %list_tag_ptr44.i, align 4
  %list_value.1.i = load double, ptr %list_value_ptr41.i, align 8
  %list_value_ptr177.1.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr180.1.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  store double %list_value.1.i, ptr %list_value_ptr177.1.i, align 8
  store i32 %list_tag.1.i, ptr %list_tag_ptr180.1.i, align 4
  %list_tag.2.i = load i32, ptr %list_tag_ptr73.i, align 4
  %list_value.2.i = load double, ptr %list_value_ptr70.i, align 8
  %list_value_ptr177.2.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_tag_ptr180.2.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 8
  store double %list_value.2.i, ptr %list_value_ptr177.2.i, align 8
  store i32 %list_tag.2.i, ptr %list_tag_ptr180.2.i, align 4
  %list_tag.3.i = load i32, ptr %list_tag_ptr102.i, align 4
  %list_value.3.i = load double, ptr %list_value_ptr99.i, align 8
  %list_value_ptr177.3.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_tag_ptr180.3.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 12
  store double %list_value.3.i, ptr %list_value_ptr177.3.i, align 8
  store i32 %list_tag.3.i, ptr %list_tag_ptr180.3.i, align 4
  %list_tag.4.i = load i32, ptr %list_tag_ptr131.i, align 4
  %list_value.4.i = load double, ptr %list_value_ptr128.i, align 8
  %list_value_ptr177.4.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 32
  %list_tag_ptr180.4.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 16
  store double %list_value.4.i, ptr %list_value_ptr177.4.i, align 8
  store i32 %list_tag.4.i, ptr %list_tag_ptr180.4.i, align 4
  %list_value233.i = load double, ptr %list_values_alloc.i, align 8
  %list_tag234.i = load i32, ptr %list_tags_alloc.i, align 4
  %value_tag_eq.i = icmp eq i32 %list_tag234.i, 0
  %value_eq.i = fcmp oeq double %list_value233.i, 1.000000e+00
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %list_count_addend.i = uitofp i1 %runtime_eq.i to double
  %list_value_ptr229.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr232.i.1 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  %list_value233.i.1 = load double, ptr %list_value_ptr229.i.1, align 8
  %list_tag234.i.1 = load i32, ptr %list_tag_ptr232.i.1, align 4
  %value_tag_eq.i.1 = icmp eq i32 %list_tag234.i.1, 0
  %value_eq.i.1 = fcmp oeq double %list_value233.i.1, 1.000000e+00
  %runtime_eq.i.1 = and i1 %value_eq.i.1, %value_tag_eq.i.1
  %list_count_addend.i.1 = uitofp i1 %runtime_eq.i.1 to double
  %list_count_next.i.1 = fadd double %list_count_addend.i, %list_count_addend.i.1
  %list_value_ptr229.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_tag_ptr232.i.2 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 8
  %list_value233.i.2 = load double, ptr %list_value_ptr229.i.2, align 8
  %list_tag234.i.2 = load i32, ptr %list_tag_ptr232.i.2, align 4
  %value_tag_eq.i.2 = icmp eq i32 %list_tag234.i.2, 0
  %value_eq.i.2 = fcmp oeq double %list_value233.i.2, 1.000000e+00
  %runtime_eq.i.2 = and i1 %value_eq.i.2, %value_tag_eq.i.2
  %list_count_addend.i.2 = uitofp i1 %runtime_eq.i.2 to double
  %list_count_next.i.2 = fadd double %list_count_next.i.1, %list_count_addend.i.2
  %list_value_ptr229.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_tag_ptr232.i.3 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 12
  %list_value233.i.3 = load double, ptr %list_value_ptr229.i.3, align 8
  %list_tag234.i.3 = load i32, ptr %list_tag_ptr232.i.3, align 4
  %value_tag_eq.i.3 = icmp eq i32 %list_tag234.i.3, 0
  %value_eq.i.3 = fcmp oeq double %list_value233.i.3, 1.000000e+00
  %runtime_eq.i.3 = and i1 %value_eq.i.3, %value_tag_eq.i.3
  %list_count_addend.i.3 = uitofp i1 %runtime_eq.i.3 to double
  %list_count_next.i.3 = fadd double %list_count_next.i.2, %list_count_addend.i.3
  %list_value_ptr229.i.4 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 32
  %list_tag_ptr232.i.4 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 16
  %list_value233.i.4 = load double, ptr %list_value_ptr229.i.4, align 8
  %list_tag234.i.4 = load i32, ptr %list_tag_ptr232.i.4, align 4
  %value_tag_eq.i.4 = icmp eq i32 %list_tag234.i.4, 0
  %value_eq.i.4 = fcmp oeq double %list_value233.i.4, 1.000000e+00
  %runtime_eq.i.4 = and i1 %value_eq.i.4, %value_tag_eq.i.4
  %list_count_addend.i.4 = uitofp i1 %runtime_eq.i.4 to double
  %list_count_next.i.4 = fadd double %list_count_next.i.3, %list_count_addend.i.4
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.15, double %list_count_next.i.4)
  %list_value317.i = load double, ptr %list_values_alloc.i, align 8
  %list_tag318.i = load i32, ptr %list_tags_alloc.i, align 4
  %value_tag_eq319.i = icmp ne i32 %list_tag318.i, 0
  %value_eq320.i = fcmp une double %list_value317.i, 3.000000e+00
  %runtime_eq321.i.not = or i1 %value_eq320.i, %value_tag_eq319.i
  %list_index_next_result.i = sext i1 %runtime_eq321.i.not to i32
  %list_value_ptr313.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr316.i.1 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  %list_value317.i.1 = load double, ptr %list_value_ptr313.i.1, align 8
  %list_tag318.i.1 = load i32, ptr %list_tag_ptr316.i.1, align 4
  %value_tag_eq319.i.1 = icmp eq i32 %list_tag318.i.1, 0
  %value_eq320.i.1 = fcmp oeq double %list_value317.i.1, 3.000000e+00
  %runtime_eq321.i.1 = and i1 %value_eq320.i.1, %value_tag_eq319.i.1
  %list_index_should_store.i.1 = and i1 %runtime_eq321.i.not, %runtime_eq321.i.1
  %list_index_next_result.i.1 = select i1 %list_index_should_store.i.1, i32 1, i32 %list_index_next_result.i
  %list_index_not_found.i.2 = xor i1 %list_index_should_store.i.1, %runtime_eq321.i.not
  %list_value_ptr313.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_tag_ptr316.i.2 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 8
  %list_value317.i.2 = load double, ptr %list_value_ptr313.i.2, align 8
  %list_tag318.i.2 = load i32, ptr %list_tag_ptr316.i.2, align 4
  %value_tag_eq319.i.2 = icmp eq i32 %list_tag318.i.2, 0
  %value_eq320.i.2 = fcmp oeq double %list_value317.i.2, 3.000000e+00
  %runtime_eq321.i.2 = and i1 %value_eq320.i.2, %value_tag_eq319.i.2
  %list_index_should_store.i.2 = and i1 %list_index_not_found.i.2, %runtime_eq321.i.2
  %list_index_next_result.i.2 = select i1 %list_index_should_store.i.2, i32 2, i32 %list_index_next_result.i.1
  %list_index_not_found.i.3 = icmp eq i32 %list_index_next_result.i.2, -1
  %list_value_ptr313.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_tag_ptr316.i.3 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 12
  %list_value317.i.3 = load double, ptr %list_value_ptr313.i.3, align 8
  %list_tag318.i.3 = load i32, ptr %list_tag_ptr316.i.3, align 4
  %value_tag_eq319.i.3 = icmp eq i32 %list_tag318.i.3, 0
  %value_eq320.i.3 = fcmp oeq double %list_value317.i.3, 3.000000e+00
  %runtime_eq321.i.3 = and i1 %value_eq320.i.3, %value_tag_eq319.i.3
  %list_index_should_store.i.3 = and i1 %list_index_not_found.i.3, %runtime_eq321.i.3
  %list_index_next_result.i.3 = select i1 %list_index_should_store.i.3, i32 3, i32 %list_index_next_result.i.2
  %list_index_not_found.i.4 = icmp eq i32 %list_index_next_result.i.3, -1
  %list_value_ptr313.i.4 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 32
  %list_tag_ptr316.i.4 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 16
  %list_value317.i.4 = load double, ptr %list_value_ptr313.i.4, align 8
  %list_tag318.i.4 = load i32, ptr %list_tag_ptr316.i.4, align 4
  %value_tag_eq319.i.4 = icmp eq i32 %list_tag318.i.4, 0
  %value_eq320.i.4 = fcmp oeq double %list_value317.i.4, 3.000000e+00
  %runtime_eq321.i.4 = and i1 %value_eq320.i.4, %value_tag_eq319.i.4
  %list_index_should_store.i.4 = and i1 %list_index_not_found.i.4, %runtime_eq321.i.4
  %0 = sitofp i32 %list_index_next_result.i.3 to double
  %list_index_result_f64.i = select i1 %list_index_should_store.i.4, double 4.000000e+00, double %0
  %print_number_call420.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.15, double %list_index_result_f64.i)
  %list_value_ptr468.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr471.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  %list_value_ptr459.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_value_ptr468.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_tag_ptr471.i.1 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 8
  %list_tag_ptr462.i.1 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  %list_value_ptr459.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_value_ptr468.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_tag_ptr471.i.2 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 12
  %list_tag_ptr462.i.2 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 8
  %list_value_ptr459.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_value_ptr468.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 32
  %list_tag_ptr471.i.3 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 16
  %list_tag_ptr462.i.3 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 12
  br label %list_sort_inner_cond.preheader.i

list_sort_inner_cond.preheader.i:                 ; preds = %list_sort_after_compare.i.3, %entry
  %storemerge11121163.i = phi i32 [ 0, %entry ], [ %list_sort_outer_next.i, %list_sort_after_compare.i.3 ]
  %list_value463.i = load double, ptr %list_values_alloc.i, align 8
  %list_value472.i = load double, ptr %list_value_ptr468.i, align 8
  %list_sort_swap.i = fcmp ogt double %list_value463.i, %list_value472.i
  br i1 %list_sort_swap.i, label %list_sort_swap474.i, label %list_sort_after_compare.i

list_sort_after_compare.i:                        ; preds = %list_sort_swap474.i, %list_sort_inner_cond.preheader.i
  %list_value463.i.1 = load double, ptr %list_value_ptr459.i.1, align 8
  %list_value472.i.1 = load double, ptr %list_value_ptr468.i.1, align 8
  %list_sort_swap.i.1 = fcmp ogt double %list_value463.i.1, %list_value472.i.1
  br i1 %list_sort_swap.i.1, label %list_sort_swap474.i.1, label %list_sort_after_compare.i.1

list_sort_swap474.i.1:                            ; preds = %list_sort_after_compare.i
  %list_tag473.i.1 = load i32, ptr %list_tag_ptr471.i.1, align 4
  %list_tag464.i.1 = load i32, ptr %list_tag_ptr462.i.1, align 4
  store double %list_value472.i.1, ptr %list_value_ptr459.i.1, align 8
  store i32 %list_tag473.i.1, ptr %list_tag_ptr462.i.1, align 4
  store double %list_value463.i.1, ptr %list_value_ptr468.i.1, align 8
  store i32 %list_tag464.i.1, ptr %list_tag_ptr471.i.1, align 4
  br label %list_sort_after_compare.i.1

list_sort_after_compare.i.1:                      ; preds = %list_sort_swap474.i.1, %list_sort_after_compare.i
  %list_value463.i.2 = load double, ptr %list_value_ptr459.i.2, align 8
  %list_value472.i.2 = load double, ptr %list_value_ptr468.i.2, align 8
  %list_sort_swap.i.2 = fcmp ogt double %list_value463.i.2, %list_value472.i.2
  br i1 %list_sort_swap.i.2, label %list_sort_swap474.i.2, label %list_sort_after_compare.i.2

list_sort_swap474.i.2:                            ; preds = %list_sort_after_compare.i.1
  %list_tag473.i.2 = load i32, ptr %list_tag_ptr471.i.2, align 4
  %list_tag464.i.2 = load i32, ptr %list_tag_ptr462.i.2, align 4
  store double %list_value472.i.2, ptr %list_value_ptr459.i.2, align 8
  store i32 %list_tag473.i.2, ptr %list_tag_ptr462.i.2, align 4
  store double %list_value463.i.2, ptr %list_value_ptr468.i.2, align 8
  store i32 %list_tag464.i.2, ptr %list_tag_ptr471.i.2, align 4
  br label %list_sort_after_compare.i.2

list_sort_after_compare.i.2:                      ; preds = %list_sort_swap474.i.2, %list_sort_after_compare.i.1
  %list_value463.i.3 = load double, ptr %list_value_ptr459.i.3, align 8
  %list_value472.i.3 = load double, ptr %list_value_ptr468.i.3, align 8
  %list_sort_swap.i.3 = fcmp ogt double %list_value463.i.3, %list_value472.i.3
  br i1 %list_sort_swap.i.3, label %list_sort_swap474.i.3, label %list_sort_after_compare.i.3

list_sort_swap474.i.3:                            ; preds = %list_sort_after_compare.i.2
  %list_tag473.i.3 = load i32, ptr %list_tag_ptr471.i.3, align 4
  %list_tag464.i.3 = load i32, ptr %list_tag_ptr462.i.3, align 4
  store double %list_value472.i.3, ptr %list_value_ptr459.i.3, align 8
  store i32 %list_tag473.i.3, ptr %list_tag_ptr462.i.3, align 4
  store double %list_value463.i.3, ptr %list_value_ptr468.i.3, align 8
  store i32 %list_tag464.i.3, ptr %list_tag_ptr471.i.3, align 4
  br label %list_sort_after_compare.i.3

list_sort_after_compare.i.3:                      ; preds = %list_sort_swap474.i.3, %list_sort_after_compare.i.2
  %list_sort_outer_next.i = add nuw nsw i32 %storemerge11121163.i, 1
  %list_sort_outer_keep_going.i = icmp samesign ult i32 %storemerge11121163.i, 4
  br i1 %list_sort_outer_keep_going.i, label %list_sort_inner_cond.preheader.i, label %print_list513.i

list_sort_swap474.i:                              ; preds = %list_sort_inner_cond.preheader.i
  %list_tag473.i = load i32, ptr %list_tag_ptr471.i, align 4
  %list_tag464.i = load i32, ptr %list_tags_alloc.i, align 4
  store double %list_value472.i, ptr %list_values_alloc.i, align 8
  store i32 %list_tag473.i, ptr %list_tags_alloc.i, align 4
  store double %list_value463.i, ptr %list_value_ptr468.i, align 8
  store i32 %list_tag464.i, ptr %list_tag_ptr471.i, align 4
  br label %list_sort_after_compare.i

print_list513.i:                                  ; preds = %list_sort_after_compare.i.3
  %putchar1114.i = tail call i32 @putchar(i32 91)
  %list_value553.peel.i = load double, ptr %list_values_alloc.i, align 8
  %print_inline_number_call555.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value553.peel.i)
  %print_list_comma_call545.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr549.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_value553.i = load double, ptr %list_value_ptr549.i, align 8
  %print_inline_number_call555.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value553.i)
  %print_list_comma_call545.i.1 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr549.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_value553.i.1 = load double, ptr %list_value_ptr549.i.1, align 8
  %print_inline_number_call555.i.1 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value553.i.1)
  %print_list_comma_call545.i.2 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr549.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_value553.i.2 = load double, ptr %list_value_ptr549.i.2, align 8
  %print_inline_number_call555.i.2 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value553.i.2)
  %print_list_comma_call545.i.3 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr549.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 32
  %list_value553.i.3 = load double, ptr %list_value_ptr549.i.3, align 8
  %print_inline_number_call555.i.3 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value553.i.3)
  %puts1116.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.62)
  %list_value641.i = load double, ptr %list_values_alloc.i, align 8
  %list_tag642.i = load i32, ptr %list_tags_alloc.i, align 4
  %list_value_ptr646.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 32
  %list_tag_ptr649.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 16
  %list_value650.i = load double, ptr %list_value_ptr646.i, align 8
  %list_tag651.i = load i32, ptr %list_tag_ptr649.i, align 4
  store double %list_value650.i, ptr %list_values_alloc.i, align 8
  store i32 %list_tag651.i, ptr %list_tags_alloc.i, align 4
  store double %list_value641.i, ptr %list_value_ptr646.i, align 8
  store i32 %list_tag642.i, ptr %list_tag_ptr649.i, align 4
  %list_value_ptr637.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr640.i.1 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  %list_value641.i.1 = load double, ptr %list_value_ptr637.i.1, align 8
  %list_tag642.i.1 = load i32, ptr %list_tag_ptr640.i.1, align 4
  %list_value_ptr646.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_tag_ptr649.i.1 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 12
  %list_value650.i.1 = load double, ptr %list_value_ptr646.i.1, align 8
  %list_tag651.i.1 = load i32, ptr %list_tag_ptr649.i.1, align 4
  store double %list_value650.i.1, ptr %list_value_ptr637.i.1, align 8
  store i32 %list_tag651.i.1, ptr %list_tag_ptr640.i.1, align 4
  store double %list_value641.i.1, ptr %list_value_ptr646.i.1, align 8
  store i32 %list_tag642.i.1, ptr %list_tag_ptr649.i.1, align 4
  %putchar1124.i = tail call i32 @putchar(i32 91)
  %list_value730.peel.i = load double, ptr %list_values_alloc.i, align 8
  %print_inline_number_call732.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value730.peel.i)
  %print_list_comma_call722.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr726.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_value730.i = load double, ptr %list_value_ptr726.i, align 8
  %print_inline_number_call732.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value730.i)
  %print_list_comma_call722.i.1 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr726.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_value730.i.1 = load double, ptr %list_value_ptr726.i.1, align 8
  %print_inline_number_call732.i.1 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value730.i.1)
  %print_list_comma_call722.i.2 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr726.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_value730.i.2 = load double, ptr %list_value_ptr726.i.2, align 8
  %print_inline_number_call732.i.2 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value730.i.2)
  %print_list_comma_call722.i.3 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr726.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 32
  %list_value730.i.3 = load double, ptr %list_value_ptr726.i.3, align 8
  %print_inline_number_call732.i.3 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value730.i.3)
  %puts1126.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.62)
  %list_values_alloc801.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc802.i = tail call ptr @malloc(i32 32)
  %list_tag_ptr815.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 16
  %list_tag817.i = load i32, ptr %list_tag_ptr815.i, align 4
  %list_value_ptr812.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 32
  %list_value816.i = load double, ptr %list_value_ptr812.i, align 8
  store double %list_value816.i, ptr %list_values_alloc801.i, align 8
  store i32 %list_tag817.i, ptr %list_tags_alloc802.i, align 4
  %list_tag_ptr815.i.1 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 12
  %list_tag817.i.1 = load i32, ptr %list_tag_ptr815.i.1, align 4
  %list_value_ptr812.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_value816.i.1 = load double, ptr %list_value_ptr812.i.1, align 8
  %list_value_ptr842.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc801.i, i64 8
  %list_tag_ptr845.i.1 = getelementptr inbounds nuw i8, ptr %list_tags_alloc802.i, i64 4
  store double %list_value816.i.1, ptr %list_value_ptr842.i.1, align 8
  store i32 %list_tag817.i.1, ptr %list_tag_ptr845.i.1, align 4
  %list_tag_ptr815.i.2 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 8
  %list_tag817.i.2 = load i32, ptr %list_tag_ptr815.i.2, align 4
  %list_value_ptr812.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_value816.i.2 = load double, ptr %list_value_ptr812.i.2, align 8
  %list_value_ptr842.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc801.i, i64 16
  %list_tag_ptr845.i.2 = getelementptr inbounds nuw i8, ptr %list_tags_alloc802.i, i64 8
  store double %list_value816.i.2, ptr %list_value_ptr842.i.2, align 8
  store i32 %list_tag817.i.2, ptr %list_tag_ptr845.i.2, align 4
  %list_tag_ptr815.i.3 = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  %list_tag817.i.3 = load i32, ptr %list_tag_ptr815.i.3, align 4
  %list_value_ptr812.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_value816.i.3 = load double, ptr %list_value_ptr812.i.3, align 8
  %list_value_ptr842.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc801.i, i64 24
  %list_tag_ptr845.i.3 = getelementptr inbounds nuw i8, ptr %list_tags_alloc802.i, i64 12
  store double %list_value816.i.3, ptr %list_value_ptr842.i.3, align 8
  store i32 %list_tag817.i.3, ptr %list_tag_ptr845.i.3, align 4
  %list_tag817.i.4 = load i32, ptr %list_tags_alloc.i, align 4
  %list_value816.i.4 = load double, ptr %list_values_alloc.i, align 8
  %list_value_ptr842.i.4 = getelementptr inbounds nuw i8, ptr %list_values_alloc801.i, i64 32
  %list_tag_ptr845.i.4 = getelementptr inbounds nuw i8, ptr %list_tags_alloc802.i, i64 16
  store double %list_value816.i.4, ptr %list_value_ptr842.i.4, align 8
  store i32 %list_tag817.i.4, ptr %list_tag_ptr845.i.4, align 4
  %list_values_alloc861.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc862.i = tail call ptr @malloc(i32 32)
  %list_tag884.i = load i32, ptr %list_tags_alloc802.i, align 4
  %list_value883.i = load double, ptr %list_values_alloc801.i, align 8
  store double %list_value883.i, ptr %list_values_alloc861.i, align 8
  store i32 %list_tag884.i, ptr %list_tags_alloc862.i, align 4
  %list_tag_ptr882.i.1 = getelementptr inbounds nuw i8, ptr %list_tags_alloc802.i, i64 4
  %list_tag884.i.1 = load i32, ptr %list_tag_ptr882.i.1, align 4
  %list_value_ptr879.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc801.i, i64 8
  %list_value883.i.1 = load double, ptr %list_value_ptr879.i.1, align 8
  %list_value_ptr909.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc861.i, i64 8
  %list_tag_ptr912.i.1 = getelementptr inbounds nuw i8, ptr %list_tags_alloc862.i, i64 4
  store double %list_value883.i.1, ptr %list_value_ptr909.i.1, align 8
  store i32 %list_tag884.i.1, ptr %list_tag_ptr912.i.1, align 4
  %list_tag_ptr882.i.2 = getelementptr inbounds nuw i8, ptr %list_tags_alloc802.i, i64 8
  %list_tag884.i.2 = load i32, ptr %list_tag_ptr882.i.2, align 4
  %list_value_ptr879.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc801.i, i64 16
  %list_value883.i.2 = load double, ptr %list_value_ptr879.i.2, align 8
  %list_value_ptr909.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc861.i, i64 16
  %list_tag_ptr912.i.2 = getelementptr inbounds nuw i8, ptr %list_tags_alloc862.i, i64 8
  store double %list_value883.i.2, ptr %list_value_ptr909.i.2, align 8
  store i32 %list_tag884.i.2, ptr %list_tag_ptr912.i.2, align 4
  %list_tag_ptr882.i.3 = getelementptr inbounds nuw i8, ptr %list_tags_alloc802.i, i64 12
  %list_tag884.i.3 = load i32, ptr %list_tag_ptr882.i.3, align 4
  %list_value_ptr879.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc801.i, i64 24
  %list_value883.i.3 = load double, ptr %list_value_ptr879.i.3, align 8
  %list_value_ptr909.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc861.i, i64 24
  %list_tag_ptr912.i.3 = getelementptr inbounds nuw i8, ptr %list_tags_alloc862.i, i64 12
  store double %list_value883.i.3, ptr %list_value_ptr909.i.3, align 8
  store i32 %list_tag884.i.3, ptr %list_tag_ptr912.i.3, align 4
  %list_tag_ptr882.i.4 = getelementptr inbounds nuw i8, ptr %list_tags_alloc802.i, i64 16
  %list_tag884.i.4 = load i32, ptr %list_tag_ptr882.i.4, align 4
  %list_value_ptr879.i.4 = getelementptr inbounds nuw i8, ptr %list_values_alloc801.i, i64 32
  %list_value883.i.4 = load double, ptr %list_value_ptr879.i.4, align 8
  %list_value_ptr909.i.4 = getelementptr inbounds nuw i8, ptr %list_values_alloc861.i, i64 32
  %list_tag_ptr912.i.4 = getelementptr inbounds nuw i8, ptr %list_tags_alloc862.i, i64 16
  store double %list_value883.i.4, ptr %list_value_ptr909.i.4, align 8
  store i32 %list_tag884.i.4, ptr %list_tag_ptr912.i.4, align 4
  %putchar1131.i = tail call i32 @putchar(i32 91)
  %list_value968.peel.i = load double, ptr %list_values_alloc861.i, align 8
  %print_inline_number_call970.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value968.peel.i)
  %print_list_comma_call960.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr964.i = getelementptr inbounds nuw i8, ptr %list_values_alloc861.i, i64 8
  %list_value968.i = load double, ptr %list_value_ptr964.i, align 8
  %print_inline_number_call970.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value968.i)
  %print_list_comma_call960.i.1 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr964.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc861.i, i64 16
  %list_value968.i.1 = load double, ptr %list_value_ptr964.i.1, align 8
  %print_inline_number_call970.i.1 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value968.i.1)
  %print_list_comma_call960.i.2 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr964.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc861.i, i64 24
  %list_value968.i.2 = load double, ptr %list_value_ptr964.i.2, align 8
  %print_inline_number_call970.i.2 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value968.i.2)
  %print_list_comma_call960.i.3 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_ptr964.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc861.i, i64 32
  %list_value968.i.3 = load double, ptr %list_value_ptr964.i.3, align 8
  %print_inline_number_call970.i.3 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value968.i.3)
  %puts1133.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.62)
  tail call void @free(ptr %list_values_alloc.i)
  tail call void @free(ptr %list_tags_alloc.i)
  tail call void @free(ptr %list_values_alloc7.i)
  tail call void @free(ptr %list_tags_alloc8.i)
  tail call void @free(ptr %list_values_alloc801.i)
  tail call void @free(ptr %list_tags_alloc802.i)
  tail call void @free(ptr %list_values_alloc861.i)
  tail call void @free(ptr %list_tags_alloc862.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
