; ModuleID = 'pyib'
source_filename = "pyib"

@fmt_print.114 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  store double 3.000000e+00, ptr %list_values_alloc7.i, align 8
  store i32 0, ptr %list_tags_alloc8.i, align 4
  %list_value_ptr41.i = getelementptr inbounds nuw i8, ptr %list_values_alloc7.i, i64 8
  %list_tag_ptr44.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc8.i, i64 4
  store double -7.000000e+00, ptr %list_value_ptr41.i, align 8
  store i32 0, ptr %list_tag_ptr44.i, align 4
  %list_value_ptr70.i = getelementptr inbounds nuw i8, ptr %list_values_alloc7.i, i64 16
  %list_tag_ptr73.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc8.i, i64 8
  store double 2.000000e+00, ptr %list_value_ptr70.i, align 8
  store i32 0, ptr %list_tag_ptr73.i, align 4
  %list_value_ptr99.i = getelementptr inbounds nuw i8, ptr %list_values_alloc7.i, i64 24
  %list_tag_ptr102.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc8.i, i64 12
  store double 9.000000e+00, ptr %list_value_ptr99.i, align 8
  store i32 0, ptr %list_tag_ptr102.i, align 4
  %list_tag.i = load i32, ptr %list_tags_alloc8.i, align 4
  %list_value.i = load double, ptr %list_values_alloc7.i, align 8
  store double %list_value.i, ptr %list_values_alloc.i, align 8
  store i32 %list_tag.i, ptr %list_tags_alloc.i, align 4
  %list_tag.1.i = load i32, ptr %list_tag_ptr44.i, align 4
  %list_value.1.i = load double, ptr %list_value_ptr41.i, align 8
  %list_value_ptr148.1.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_tag_ptr151.1.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 4
  store double %list_value.1.i, ptr %list_value_ptr148.1.i, align 8
  store i32 %list_tag.1.i, ptr %list_tag_ptr151.1.i, align 4
  %list_tag.2.i = load i32, ptr %list_tag_ptr73.i, align 4
  %list_value.2.i = load double, ptr %list_value_ptr70.i, align 8
  %list_value_ptr148.2.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_tag_ptr151.2.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 8
  store double %list_value.2.i, ptr %list_value_ptr148.2.i, align 8
  store i32 %list_tag.2.i, ptr %list_tag_ptr151.2.i, align 4
  %list_tag.3.i = load i32, ptr %list_tag_ptr102.i, align 4
  %list_value.3.i = load double, ptr %list_value_ptr99.i, align 8
  %list_value_ptr148.3.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_tag_ptr151.3.i = getelementptr inbounds nuw i8, ptr %list_tags_alloc.i, i64 12
  store double %list_value.3.i, ptr %list_value_ptr148.3.i, align 8
  store i32 %list_tag.3.i, ptr %list_tag_ptr151.3.i, align 4
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 4.000000e+00)
  %list_value236.i = load double, ptr %list_values_alloc.i, align 8
  %list_sum_next.i = fadd double %list_value236.i, 0.000000e+00
  %list_value_ptr232.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_value236.i.1 = load double, ptr %list_value_ptr232.i.1, align 8
  %list_sum_next.i.1 = fadd double %list_sum_next.i, %list_value236.i.1
  %list_value_ptr232.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_value236.i.2 = load double, ptr %list_value_ptr232.i.2, align 8
  %list_sum_next.i.2 = fadd double %list_sum_next.i.1, %list_value236.i.2
  %list_value_ptr232.i.3 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_value236.i.3 = load double, ptr %list_value_ptr232.i.3, align 8
  %list_sum_next.i.3 = fadd double %list_sum_next.i.2, %list_value236.i.3
  %print_number_call338.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %list_sum_next.i.3)
  %list_value371.i = load double, ptr %list_values_alloc.i, align 8
  %list_value_ptr377.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_value381.i = load double, ptr %list_value_ptr377.i, align 8
  %list_min_max_cmp.i = fcmp olt double %list_value381.i, %list_value371.i
  %list_min_max_next.i = select i1 %list_min_max_cmp.i, double %list_value381.i, double %list_value371.i
  %list_value_ptr377.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_value381.i.1 = load double, ptr %list_value_ptr377.i.1, align 8
  %list_min_max_cmp.i.1 = fcmp olt double %list_value381.i.1, %list_min_max_next.i
  %list_min_max_next.i.1 = select i1 %list_min_max_cmp.i.1, double %list_value381.i.1, double %list_min_max_next.i
  %list_value_ptr377.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_value381.i.2 = load double, ptr %list_value_ptr377.i.2, align 8
  %list_min_max_cmp.i.2 = fcmp olt double %list_value381.i.2, %list_min_max_next.i.1
  %list_min_max_next.i.2 = select i1 %list_min_max_cmp.i.2, double %list_value381.i.2, double %list_min_max_next.i.1
  %print_number_call483.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %list_min_max_next.i.2)
  %list_value517.i = load double, ptr %list_values_alloc.i, align 8
  %list_value_ptr529.i = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 8
  %list_value533.i = load double, ptr %list_value_ptr529.i, align 8
  %list_min_max_cmp536.i = fcmp ogt double %list_value533.i, %list_value517.i
  %list_min_max_next537.i = select i1 %list_min_max_cmp536.i, double %list_value533.i, double %list_value517.i
  %list_value_ptr529.i.1 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 16
  %list_value533.i.1 = load double, ptr %list_value_ptr529.i.1, align 8
  %list_min_max_cmp536.i.1 = fcmp ogt double %list_value533.i.1, %list_min_max_next537.i
  %list_min_max_next537.i.1 = select i1 %list_min_max_cmp536.i.1, double %list_value533.i.1, double %list_min_max_next537.i
  %list_value_ptr529.i.2 = getelementptr inbounds nuw i8, ptr %list_values_alloc.i, i64 24
  %list_value533.i.2 = load double, ptr %list_value_ptr529.i.2, align 8
  %list_min_max_cmp536.i.2 = fcmp ogt double %list_value533.i.2, %list_min_max_next537.i.1
  %list_min_max_next537.i.2 = select i1 %list_min_max_cmp536.i.2, double %list_value533.i.2, double %list_min_max_next537.i.1
  %print_number_call639.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double %list_min_max_next537.i.2)
  %print_number_call758.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 1.200000e+01)
  %print_number_call877.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 4.000000e+00)
  %print_number_call996.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 6.500000e+00)
  %print_number_call1115.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 1.230000e+02)
  %print_number_call1234.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.114, double 5.000000e+00)
  tail call void @free(ptr %list_values_alloc.i)
  tail call void @free(ptr %list_tags_alloc.i)
  tail call void @free(ptr %list_values_alloc7.i)
  tail call void @free(ptr %list_tags_alloc8.i)
  ret i32 0
}

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
