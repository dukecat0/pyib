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
  br label %b12.outer.i.i

b12.outer.i.i:                                    ; preds = %b38.i.i, %entry
  %total_ptr.0.ph.i.i = phi double [ %fadd.i.i, %b38.i.i ], [ 0.000000e+00, %entry ]
  %iter12_current.0.ph.i.i = phi double [ %iter_next.i.i, %b38.i.i ], [ 0.000000e+00, %entry ]
  br label %b12.i.i

b12.i.i:                                          ; preds = %for12_yield.i.i, %b12.outer.i.i
  %iter12_current.0.i.i = phi double [ %iter_next.i.i, %for12_yield.i.i ], [ %iter12_current.0.ph.i.i, %b12.outer.i.i ]
  %iter_has_next.i.i = fcmp olt double %iter12_current.0.i.i, 1.000000e+01
  br i1 %iter_has_next.i.i, label %for12_yield.i.i, label %b52.outer.i.i.preheader

b52.outer.i.i.preheader:                          ; preds = %b26.i.i, %b12.i.i
  br label %b52.outer.i.i

b26.i.i:                                          ; preds = %for12_yield.i.i
  %cmp99.i.i = fcmp oeq double %iter12_current.0.i.i, 7.000000e+00
  br i1 %cmp99.i.i, label %b52.outer.i.i.preheader, label %b38.i.i

b38.i.i:                                          ; preds = %b26.i.i
  %fadd.i.i = fadd double %total_ptr.0.ph.i.i, %iter12_current.0.i.i
  br label %b12.outer.i.i

b52.outer.i.i:                                    ; preds = %b52.outer.i.i.preheader, %b88.i.i
  %j_ptr.0.ph.i.i = phi double [ %fadd219.i.i, %b88.i.i ], [ 0.000000e+00, %b52.outer.i.i.preheader ]
  %total_ptr.1.ph.i.i = phi double [ %fadd324.i.i, %b88.i.i ], [ %total_ptr.0.ph.i.i, %b52.outer.i.i.preheader ]
  br label %b52.i.i

b52.i.i:                                          ; preds = %b60.i.i, %b52.outer.i.i
  %j_ptr.0.i.i = phi double [ %fadd219.i.i, %b60.i.i ], [ %j_ptr.0.ph.i.i, %b52.outer.i.i ]
  %cmp184.i.i = fcmp olt double %j_ptr.0.i.i, 7.000000e+00
  br i1 %cmp184.i.i, label %b60.i.i, label %py_fn_main.exit.i

b60.i.i:                                          ; preds = %b52.i.i
  %fadd219.i.i = fadd double %j_ptr.0.i.i, 1.000000e+00
  %cmp252.i.i = fcmp oeq double %fadd219.i.i, 3.000000e+00
  br i1 %cmp252.i.i, label %b52.i.i, label %b78.i.i

b78.i.i:                                          ; preds = %b60.i.i
  %cmp287.i.i = fcmp oeq double %fadd219.i.i, 6.000000e+00
  br i1 %cmp287.i.i, label %py_fn_main.exit.i, label %b88.i.i

b88.i.i:                                          ; preds = %b78.i.i
  %fadd324.i.i = fadd double %total_ptr.1.ph.i.i, %fadd219.i.i
  br label %b52.outer.i.i

for12_yield.i.i:                                  ; preds = %b12.i.i
  %iter_next.i.i = fadd double %iter12_current.0.i.i, 1.000000e+00
  %cmp.i.i = fcmp oeq double %iter12_current.0.i.i, 2.000000e+00
  br i1 %cmp.i.i, label %b12.i.i, label %b26.i.i

py_fn_main.exit.i:                                ; preds = %b78.i.i, %b52.i.i
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print, double %total_ptr.1.ph.i.i)
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going56.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going56.not.i, label %list_free_after.i, label %list_free_body.i

list_free_body.i:                                 ; preds = %py_fn_main.exit.i, %list_free_body.i
  %list_free_i.057.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %py_fn_main.exit.i ]
  %0 = sext i32 %list_free_i.057.i to i64
  %list_value_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_value_base.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot.i, align 8
  tail call void @free(ptr %list_value_base.i)
  tail call void @free(ptr %list_tag_base.i)
  %list_free_next.i = add nuw i32 %list_free_i.057.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %py_fn_main.exit.i
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going58.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going58.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge59.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %1 = sext i32 %storemerge59.i to i64
  %dict_key_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %1
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %1
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %1
  %dict_values_base.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %1
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  tail call void @free(ptr %dict_key_values_base.i)
  tail call void @free(ptr %dict_key_tags_base.i)
  tail call void @free(ptr %dict_values_base.i)
  tail call void @free(ptr %dict_value_tags_base.i)
  %dict_free_next.i = add nuw i32 %storemerge59.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
  ret i32 0
}

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }
attributes #2 = { nounwind }
