; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_tag_ptrs = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_lengths = local_unnamed_addr global [16 x i32] zeroinitializer
@pyib_list_capacities = local_unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_list_id = local_unnamed_addr global i32 0
@pyib_dict_key_values = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_key_tags = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_values = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_value_tags = local_unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_lengths = local_unnamed_addr global [16 x i32] zeroinitializer
@pyib_dict_capacities = local_unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_dict_id = local_unnamed_addr global i32 0
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

; Function Attrs: mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite)
declare void @free(ptr allocptr nocapture noundef) local_unnamed_addr #1

; Function Attrs: nofree nosync nounwind memory(none)
define internal fastcc double @py_fn_fib_recursive(double %0) unnamed_addr #2 {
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

; Function Attrs: nounwind
define noundef i32 @main() local_unnamed_addr #3 {
entry:
  %call.i = tail call fastcc double @py_fn_fib_recursive(double 4.000000e+01)
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %call.i)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going89.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going89.not.i, label %list_free_after.i, label %list_free_body.i

list_free_body.i:                                 ; preds = %entry, %list_free_body.i
  %storemerge90.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %entry ]
  %0 = sext i32 %storemerge90.i to i64
  %list_value_base_slot63.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_value_base64.i = load ptr, ptr %list_value_base_slot63.i, align 8
  %list_tag_base_slot65.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  %list_tag_base66.i = load ptr, ptr %list_tag_base_slot65.i, align 8
  tail call void @free(ptr %list_value_base64.i)
  tail call void @free(ptr %list_tag_base66.i)
  %list_free_next.i = add nuw i32 %storemerge90.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %entry
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going91.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going91.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge8892.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %1 = sext i32 %storemerge8892.i to i64
  %dict_key_values_slot68.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %1
  %dict_key_values_base69.i = load ptr, ptr %dict_key_values_slot68.i, align 8
  %dict_key_tags_slot70.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %1
  %dict_key_tags_base71.i = load ptr, ptr %dict_key_tags_slot70.i, align 8
  %dict_values_slot72.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %1
  %dict_values_base73.i = load ptr, ptr %dict_values_slot72.i, align 8
  %dict_value_tags_slot74.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %1
  %dict_value_tags_base75.i = load ptr, ptr %dict_value_tags_slot74.i, align 8
  tail call void @free(ptr %dict_key_values_base69.i)
  tail call void @free(ptr %dict_key_tags_base71.i)
  tail call void @free(ptr %dict_values_base73.i)
  tail call void @free(ptr %dict_value_tags_base75.i)
  %dict_free_next.i = add nuw i32 %storemerge8892.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
  ret i32 0
}

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nofree nosync nounwind memory(none) }
attributes #3 = { nounwind }
