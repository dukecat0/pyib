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

; Function Attrs: nounwind
define noundef i32 @main() local_unnamed_addr #2 {
entry:
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double 2.100000e+01)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going149.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going149.not.i, label %list_free_after.i, label %list_free_body.i

list_free_body.i:                                 ; preds = %entry, %list_free_body.i
  %storemerge150.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %entry ]
  %0 = sext i32 %storemerge150.i to i64
  %list_value_base_slot113.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_value_base114.i = load ptr, ptr %list_value_base_slot113.i, align 8
  %list_tag_base_slot115.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  %list_tag_base116.i = load ptr, ptr %list_tag_base_slot115.i, align 8
  tail call void @free(ptr %list_value_base114.i)
  tail call void @free(ptr %list_tag_base116.i)
  %list_free_next.i = add nuw i32 %storemerge150.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %entry
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going151.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going151.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge148152.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %1 = sext i32 %storemerge148152.i to i64
  %dict_key_values_slot118.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %1
  %dict_key_values_base119.i = load ptr, ptr %dict_key_values_slot118.i, align 8
  %dict_key_tags_slot120.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %1
  %dict_key_tags_base121.i = load ptr, ptr %dict_key_tags_slot120.i, align 8
  %dict_values_slot122.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %1
  %dict_values_base123.i = load ptr, ptr %dict_values_slot122.i, align 8
  %dict_value_tags_slot124.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %1
  %dict_value_tags_base125.i = load ptr, ptr %dict_value_tags_slot124.i, align 8
  tail call void @free(ptr %dict_key_values_base119.i)
  tail call void @free(ptr %dict_key_tags_base121.i)
  tail call void @free(ptr %dict_values_base123.i)
  tail call void @free(ptr %dict_value_tags_base125.i)
  %dict_free_next.i = add nuw i32 %storemerge148152.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
  ret i32 0
}

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nounwind }
