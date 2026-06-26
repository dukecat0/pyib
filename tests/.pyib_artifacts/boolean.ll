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
@str.18 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.19 = private unnamed_addr constant [6 x i8] c"False\00", align 1

; Function Attrs: mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite)
declare void @free(ptr allocptr nocapture noundef) local_unnamed_addr #0

; Function Attrs: nounwind
define noundef i32 @main() local_unnamed_addr #1 {
entry:
  %puts222.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.18)
  %puts223.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.19)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going226.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going226.not.i, label %list_free_after.i, label %list_free_body.i

list_free_body.i:                                 ; preds = %entry, %list_free_body.i
  %storemerge227.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %entry ]
  %0 = sext i32 %storemerge227.i to i64
  %list_value_base_slot190.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_value_base191.i = load ptr, ptr %list_value_base_slot190.i, align 8
  %list_tag_base_slot192.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  %list_tag_base193.i = load ptr, ptr %list_tag_base_slot192.i, align 8
  tail call void @free(ptr %list_value_base191.i)
  tail call void @free(ptr %list_tag_base193.i)
  %list_free_next.i = add nuw i32 %storemerge227.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %entry
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going228.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going228.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge225229.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %1 = sext i32 %storemerge225229.i to i64
  %dict_key_values_slot195.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %1
  %dict_key_values_base196.i = load ptr, ptr %dict_key_values_slot195.i, align 8
  %dict_key_tags_slot197.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %1
  %dict_key_tags_base198.i = load ptr, ptr %dict_key_tags_slot197.i, align 8
  %dict_values_slot199.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %1
  %dict_values_base200.i = load ptr, ptr %dict_values_slot199.i, align 8
  %dict_value_tags_slot201.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %1
  %dict_value_tags_base202.i = load ptr, ptr %dict_value_tags_slot201.i, align 8
  tail call void @free(ptr %dict_key_values_base196.i)
  tail call void @free(ptr %dict_key_tags_base198.i)
  tail call void @free(ptr %dict_values_base200.i)
  tail call void @free(ptr %dict_value_tags_base202.i)
  %dict_free_next.i = add nuw i32 %storemerge225229.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #2

attributes #0 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #1 = { nounwind }
attributes #2 = { nofree nounwind }
