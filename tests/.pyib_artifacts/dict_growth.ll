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
@dict_comma.49 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.51 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.52 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.54 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.66 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.67 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.68 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.69 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

; Function Attrs: mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite)
declare void @free(ptr allocptr nocapture noundef) local_unnamed_addr #1

define noundef i32 @main() local_unnamed_addr {
entry:
  %dict_id.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id.i = add i32 %dict_id.i, 1
  store i32 %next_dict_id.i, ptr @pyib_next_dict_id, align 4
  %0 = sext i32 %dict_id.i to i64
  %dict_length_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %0
  store i32 0, ptr %dict_length_ptr.i, align 4
  %dict_capacity_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_capacities, i64 0, i64 %0
  store i32 8, ptr %dict_capacity_ptr.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %0
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %0
  store ptr %dict_key_tags_alloc.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %0
  store ptr %dict_values_alloc.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %0
  store ptr %dict_value_tags_alloc.i, ptr %dict_value_tags_slot.i, align 8
  br label %for12_yield.i

b30.i:                                            ; preds = %dict_grow_after.i
  %len_f64.i = uitofp i32 %dict_next_len.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %len_f64.i)
  %dict_len214.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going221987.not.i = icmp eq i32 %dict_len214.i, 0
  br i1 %dict_find_keep_going221987.not.i, label %dict_find_after219.i, label %dict_find_body218.lr.ph.i

dict_find_body218.lr.ph.i:                        ; preds = %b30.i
  %dict_key_values_base226.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base230.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body218.i

for12_yield.i:                                    ; preds = %dict_grow_after.i, %entry
  %iter12_current.0984.int.i = phi i32 [ 0, %entry ], [ %iter_next.int.i, %dict_grow_after.i ]
  %indvar.conv.i = uitofp nneg i32 %iter12_current.0984.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter12_current.0984.int.i, 1
  %fadd.i = uitofp nneg i32 %iter_next.int.i to double
  %dict_len.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going980.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going980.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %for12_yield.i
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next978982.i = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i, %dict_find_body.i ]
  %dict_find_next_result979981.i = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result979981.i, -1
  %1 = sext i32 %dict_find_next978982.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %1
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %1
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, 0
  %value_eq.i = fcmp oeq double %dict_key_value.i, %indvar.conv.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next978982.i, i32 %dict_find_next_result979981.i
  %dict_find_next.i = add nuw i32 %dict_find_next978982.i, 1
  %dict_find_keep_going.i = icmp ult i32 %dict_find_next.i, %dict_len.i
  br i1 %dict_find_keep_going.i, label %dict_find_body.i, label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i, %for12_yield.i
  %dict_find_next_result979.lcssa.i = phi i32 [ -1, %for12_yield.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result979.lcssa.i, -1
  %dict_capacity.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth.not.i = icmp ult i32 %dict_len.i, %dict_capacity.i
  br i1 %dict_needs_growth.not.i, label %dict_grow_after.i, label %dict_grow.i

dict_grow.i:                                      ; preds = %dict_find_after.i
  %dict_capacity_doubled.i = shl i32 %dict_capacity.i, 1
  %dict_value_bytes.i = shl i32 %dict_capacity.i, 4
  %dict_tag_bytes.i = shl i32 %dict_capacity.i, 3
  %dict_key_values.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_values112.i = tail call ptr @realloc(ptr %dict_key_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_key_values112.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags113.i = tail call ptr @realloc(ptr %dict_key_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_key_tags113.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values114.i = tail call ptr @realloc(ptr %dict_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_values114.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags115.i = tail call ptr @realloc(ptr %dict_value_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_value_tags115.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after.i

dict_grow_after.i:                                ; preds = %dict_grow.i, %dict_find_after.i
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result979.lcssa.i
  %dict_key_values_base117.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %2 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr118.i = getelementptr inbounds double, ptr %dict_key_values_base117.i, i64 %2
  store double %indvar.conv.i, ptr %dict_key_value_ptr118.i, align 8
  %dict_key_tags_base120.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr121.i = getelementptr inbounds i32, ptr %dict_key_tags_base120.i, i64 %2
  store i32 0, ptr %dict_key_tag_ptr121.i, align 4
  %dict_values_base.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %2
  store double %fadd.i, ptr %dict_value_ptr.i, align 8
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %2
  store i32 0, ptr %dict_value_tag_ptr.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr.i, align 4
  %iter_has_next.i = icmp samesign ult i32 %iter12_current.0984.int.i, 24
  br i1 %iter_has_next.i, label %for12_yield.i, label %b30.i

dict_find_body218.i:                              ; preds = %dict_find_body218.i, %dict_find_body218.lr.ph.i
  %dict_find_next239985989.i = phi i32 [ 0, %dict_find_body218.lr.ph.i ], [ %dict_find_next239.i, %dict_find_body218.i ]
  %dict_find_next_result237986988.i = phi i32 [ -1, %dict_find_body218.lr.ph.i ], [ %dict_find_next_result237.i, %dict_find_body218.i ]
  %dict_find_not_found_yet224.i = icmp eq i32 %dict_find_next_result237986988.i, -1
  %3 = sext i32 %dict_find_next239985989.i to i64
  %dict_key_value_ptr227.i = getelementptr inbounds double, ptr %dict_key_values_base226.i, i64 %3
  %dict_key_value228.i = load double, ptr %dict_key_value_ptr227.i, align 8
  %dict_key_tag_ptr231.i = getelementptr inbounds i32, ptr %dict_key_tags_base230.i, i64 %3
  %dict_key_tag232.i = load i32, ptr %dict_key_tag_ptr231.i, align 4
  %value_tag_eq233.i = icmp eq i32 %dict_key_tag232.i, 0
  %value_eq234.i = fcmp oeq double %dict_key_value228.i, 0.000000e+00
  %runtime_eq235.i = and i1 %value_eq234.i, %value_tag_eq233.i
  %dict_find_should_store236.i = and i1 %dict_find_not_found_yet224.i, %runtime_eq235.i
  %dict_find_next_result237.i = select i1 %dict_find_should_store236.i, i32 %dict_find_next239985989.i, i32 %dict_find_next_result237986988.i
  %dict_find_next239.i = add nuw i32 %dict_find_next239985989.i, 1
  %dict_find_keep_going221.i = icmp ult i32 %dict_find_next239.i, %dict_len214.i
  br i1 %dict_find_keep_going221.i, label %dict_find_body218.i, label %dict_find_after219.i

dict_find_after219.i:                             ; preds = %dict_find_body218.i, %b30.i
  %dict_find_next_result237986.lcssa.i = phi i32 [ -1, %b30.i ], [ %dict_find_next_result237.i, %dict_find_body218.i ]
  %dict_values_base242.i = load ptr, ptr %dict_values_slot.i, align 8
  %4 = sext i32 %dict_find_next_result237986.lcssa.i to i64
  %dict_value_ptr243.i = getelementptr inbounds double, ptr %dict_values_base242.i, i64 %4
  %dict_value_tags_base245.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr246.i = getelementptr inbounds i32, ptr %dict_value_tags_base245.i, i64 %4
  %dict_value.i = load double, ptr %dict_value_ptr243.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr246.i, align 4
  switch i32 %dict_value_tag.i, label %print_number261.i [
    i32 1, label %print_bool257.i
    i32 5, label %print_list259.i
    i32 6, label %print_dict260.i
    i32 4, label %print_after262.i
  ]

print_bool257.i:                                  ; preds = %dict_find_after219.i
  %bool_true270.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true270.i, label %print_false272.i, label %print_true271.i

print_list259.i:                                  ; preds = %dict_find_after219.i
  %putchar945.i = tail call i32 @putchar(i32 91)
  %list_len_id278.i = fptoui double %dict_value.i to i32
  %5 = sext i32 %list_len_id278.i to i64
  %list_length_ptr279.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %5
  %list_len280.i = load i32, ptr %list_length_ptr279.i, align 4
  %print_list_keep_going286994.not.i = icmp eq i32 %list_len280.i, 0
  br i1 %print_list_keep_going286994.not.i, label %print_list_after284.i, label %print_list_body283.lr.ph.i

print_list_body283.lr.ph.i:                       ; preds = %print_list259.i
  %list_value_base_slot293.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %5
  %list_value_base294.peel.i = load ptr, ptr %list_value_base_slot293.i, align 8
  %list_value299.peel.i = load double, ptr %list_value_base294.peel.i, align 8
  %print_inline_number_call301.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value299.peel.i)
  %print_list_keep_going286.peel.not.i = icmp eq i32 %list_len280.i, 1
  br i1 %print_list_keep_going286.peel.not.i, label %print_list_after284.i, label %print_list_body283.i

print_dict260.i:                                  ; preds = %dict_find_after219.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id306.i = fptoui double %dict_value.i to i32
  %6 = sext i32 %dict_len_id306.i to i64
  %dict_length_ptr307.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %6
  %dict_len308.i = load i32, ptr %dict_length_ptr307.i, align 4
  %print_dict_keep_going315992.not.i = icmp eq i32 %dict_len308.i, 0
  br i1 %print_dict_keep_going315992.not.i, label %print_dict_after313.i, label %print_dict_body312.lr.ph.i

print_dict_body312.lr.ph.i:                       ; preds = %print_dict260.i
  %dict_key_values_slot321.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %6
  %dict_values_slot329.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %6
  %dict_key_values_base322.peel.i = load ptr, ptr %dict_key_values_slot321.i, align 8
  %print_dict_key324.peel.i = load double, ptr %dict_key_values_base322.peel.i, align 8
  %dict_values_base330.peel.i = load ptr, ptr %dict_values_slot329.i, align 8
  %print_dict_value332.peel.i = load double, ptr %dict_values_base330.peel.i, align 8
  %print_inline_number_call337.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key324.peel.i)
  %print_dict_colon338.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call339.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value332.peel.i)
  %print_dict_keep_going315.peel.not.i = icmp eq i32 %dict_len308.i, 1
  br i1 %print_dict_keep_going315.peel.not.i, label %print_dict_after313.i, label %print_dict_body312.i

print_number261.i:                                ; preds = %dict_find_after219.i
  %print_number_call343.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value.i)
  br label %print_after262.i

print_after262.i:                                 ; preds = %print_dict_after313.i, %print_list_after284.i, %print_false272.i, %print_true271.i, %print_number261.i, %dict_find_after219.i
  %dict_len379.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going386998.not.i = icmp eq i32 %dict_len379.i, 0
  br i1 %dict_find_keep_going386998.not.i, label %dict_find_after384.i, label %dict_find_body383.lr.ph.i

dict_find_body383.lr.ph.i:                        ; preds = %print_after262.i
  %dict_key_values_base391.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base395.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body383.i

print_true271.i:                                  ; preds = %print_bool257.i
  %puts949.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after262.i

print_false272.i:                                 ; preds = %print_bool257.i
  %puts948.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after262.i

print_list_body283.i:                             ; preds = %print_list_body283.lr.ph.i, %print_list_body283.i
  %storemerge946995.i = phi i32 [ %print_list_next303.i, %print_list_body283.i ], [ 1, %print_list_body283.lr.ph.i ]
  %print_list_comma_call291.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base294.i = load ptr, ptr %list_value_base_slot293.i, align 8
  %7 = sext i32 %storemerge946995.i to i64
  %list_value_ptr295.i = getelementptr inbounds double, ptr %list_value_base294.i, i64 %7
  %list_value299.i = load double, ptr %list_value_ptr295.i, align 8
  %print_inline_number_call301.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value299.i)
  %print_list_next303.i = add nuw i32 %storemerge946995.i, 1
  %print_list_keep_going286.i = icmp ult i32 %print_list_next303.i, %list_len280.i
  br i1 %print_list_keep_going286.i, label %print_list_body283.i, label %print_list_after284.i, !llvm.loop !0

print_list_after284.i:                            ; preds = %print_list_body283.i, %print_list_body283.lr.ph.i, %print_list259.i
  %puts947.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after262.i

print_dict_body312.i:                             ; preds = %print_dict_body312.lr.ph.i, %print_dict_body312.i
  %storemerge993.i = phi i32 [ %print_dict_next341.i, %print_dict_body312.i ], [ 1, %print_dict_body312.lr.ph.i ]
  %print_dict_comma_call320.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base322.i = load ptr, ptr %dict_key_values_slot321.i, align 8
  %8 = sext i32 %storemerge993.i to i64
  %dict_key_value_ptr323.i = getelementptr inbounds double, ptr %dict_key_values_base322.i, i64 %8
  %print_dict_key324.i = load double, ptr %dict_key_value_ptr323.i, align 8
  %dict_values_base330.i = load ptr, ptr %dict_values_slot329.i, align 8
  %dict_value_ptr331.i = getelementptr inbounds double, ptr %dict_values_base330.i, i64 %8
  %print_dict_value332.i = load double, ptr %dict_value_ptr331.i, align 8
  %print_inline_number_call337.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key324.i)
  %print_dict_colon338.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call339.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value332.i)
  %print_dict_next341.i = add nuw i32 %storemerge993.i, 1
  %print_dict_keep_going315.i = icmp ult i32 %print_dict_next341.i, %dict_len308.i
  br i1 %print_dict_keep_going315.i, label %print_dict_body312.i, label %print_dict_after313.i, !llvm.loop !2

print_dict_after313.i:                            ; preds = %print_dict_body312.i, %print_dict_body312.lr.ph.i, %print_dict260.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after262.i

dict_find_body383.i:                              ; preds = %dict_find_body383.i, %dict_find_body383.lr.ph.i
  %dict_find_next4049961000.i = phi i32 [ 0, %dict_find_body383.lr.ph.i ], [ %dict_find_next404.i, %dict_find_body383.i ]
  %dict_find_next_result402997999.i = phi i32 [ -1, %dict_find_body383.lr.ph.i ], [ %dict_find_next_result402.i, %dict_find_body383.i ]
  %dict_find_not_found_yet389.i = icmp eq i32 %dict_find_next_result402997999.i, -1
  %9 = sext i32 %dict_find_next4049961000.i to i64
  %dict_key_value_ptr392.i = getelementptr inbounds double, ptr %dict_key_values_base391.i, i64 %9
  %dict_key_value393.i = load double, ptr %dict_key_value_ptr392.i, align 8
  %dict_key_tag_ptr396.i = getelementptr inbounds i32, ptr %dict_key_tags_base395.i, i64 %9
  %dict_key_tag397.i = load i32, ptr %dict_key_tag_ptr396.i, align 4
  %value_tag_eq398.i = icmp eq i32 %dict_key_tag397.i, 0
  %value_eq399.i = fcmp oeq double %dict_key_value393.i, 7.000000e+00
  %runtime_eq400.i = and i1 %value_eq399.i, %value_tag_eq398.i
  %dict_find_should_store401.i = and i1 %dict_find_not_found_yet389.i, %runtime_eq400.i
  %dict_find_next_result402.i = select i1 %dict_find_should_store401.i, i32 %dict_find_next4049961000.i, i32 %dict_find_next_result402997999.i
  %dict_find_next404.i = add nuw i32 %dict_find_next4049961000.i, 1
  %dict_find_keep_going386.i = icmp ult i32 %dict_find_next404.i, %dict_len379.i
  br i1 %dict_find_keep_going386.i, label %dict_find_body383.i, label %dict_find_after384.i

dict_find_after384.i:                             ; preds = %dict_find_body383.i, %print_after262.i
  %dict_find_next_result402997.lcssa.i = phi i32 [ -1, %print_after262.i ], [ %dict_find_next_result402.i, %dict_find_body383.i ]
  %dict_values_base407.i = load ptr, ptr %dict_values_slot.i, align 8
  %10 = sext i32 %dict_find_next_result402997.lcssa.i to i64
  %dict_value_ptr408.i = getelementptr inbounds double, ptr %dict_values_base407.i, i64 %10
  %dict_value_tags_base410.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr411.i = getelementptr inbounds i32, ptr %dict_value_tags_base410.i, i64 %10
  %dict_value412.i = load double, ptr %dict_value_ptr408.i, align 8
  %dict_value_tag413.i = load i32, ptr %dict_value_tag_ptr411.i, align 4
  switch i32 %dict_value_tag413.i, label %print_number428.i [
    i32 1, label %print_bool424.i
    i32 5, label %print_list426.i
    i32 6, label %print_dict427.i
    i32 4, label %print_after429.i
  ]

print_bool424.i:                                  ; preds = %dict_find_after384.i
  %bool_true437.i = fcmp ueq double %dict_value412.i, 0.000000e+00
  br i1 %bool_true437.i, label %print_false439.i, label %print_true438.i

print_list426.i:                                  ; preds = %dict_find_after384.i
  %putchar953.i = tail call i32 @putchar(i32 91)
  %list_len_id445.i = fptoui double %dict_value412.i to i32
  %11 = sext i32 %list_len_id445.i to i64
  %list_length_ptr446.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %11
  %list_len447.i = load i32, ptr %list_length_ptr446.i, align 4
  %print_list_keep_going4531005.not.i = icmp eq i32 %list_len447.i, 0
  br i1 %print_list_keep_going4531005.not.i, label %print_list_after451.i, label %print_list_body450.lr.ph.i

print_list_body450.lr.ph.i:                       ; preds = %print_list426.i
  %list_value_base_slot460.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %11
  %list_value_base461.peel.i = load ptr, ptr %list_value_base_slot460.i, align 8
  %list_value466.peel.i = load double, ptr %list_value_base461.peel.i, align 8
  %print_inline_number_call468.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value466.peel.i)
  %print_list_keep_going453.peel.not.i = icmp eq i32 %list_len447.i, 1
  br i1 %print_list_keep_going453.peel.not.i, label %print_list_after451.i, label %print_list_body450.i

print_dict427.i:                                  ; preds = %dict_find_after384.i
  %putchar950.i = tail call i32 @putchar(i32 123)
  %dict_len_id473.i = fptoui double %dict_value412.i to i32
  %12 = sext i32 %dict_len_id473.i to i64
  %dict_length_ptr474.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %12
  %dict_len475.i = load i32, ptr %dict_length_ptr474.i, align 4
  %print_dict_keep_going4821003.not.i = icmp eq i32 %dict_len475.i, 0
  br i1 %print_dict_keep_going4821003.not.i, label %print_dict_after480.i, label %print_dict_body479.lr.ph.i

print_dict_body479.lr.ph.i:                       ; preds = %print_dict427.i
  %dict_key_values_slot488.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %12
  %dict_values_slot496.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %12
  %dict_key_values_base489.peel.i = load ptr, ptr %dict_key_values_slot488.i, align 8
  %print_dict_key491.peel.i = load double, ptr %dict_key_values_base489.peel.i, align 8
  %dict_values_base497.peel.i = load ptr, ptr %dict_values_slot496.i, align 8
  %print_dict_value499.peel.i = load double, ptr %dict_values_base497.peel.i, align 8
  %print_inline_number_call504.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key491.peel.i)
  %print_dict_colon505.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call506.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value499.peel.i)
  %print_dict_keep_going482.peel.not.i = icmp eq i32 %dict_len475.i, 1
  br i1 %print_dict_keep_going482.peel.not.i, label %print_dict_after480.i, label %print_dict_body479.i

print_number428.i:                                ; preds = %dict_find_after384.i
  %print_number_call510.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value412.i)
  br label %print_after429.i

print_after429.i:                                 ; preds = %print_dict_after480.i, %print_list_after451.i, %print_false439.i, %print_true438.i, %print_number428.i, %dict_find_after384.i
  %dict_len546.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going5531009.not.i = icmp eq i32 %dict_len546.i, 0
  br i1 %dict_find_keep_going5531009.not.i, label %dict_find_after551.i, label %dict_find_body550.lr.ph.i

dict_find_body550.lr.ph.i:                        ; preds = %print_after429.i
  %dict_key_values_base558.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base562.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body550.i

print_true438.i:                                  ; preds = %print_bool424.i
  %puts957.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after429.i

print_false439.i:                                 ; preds = %print_bool424.i
  %puts956.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after429.i

print_list_body450.i:                             ; preds = %print_list_body450.lr.ph.i, %print_list_body450.i
  %storemerge9541006.i = phi i32 [ %print_list_next470.i, %print_list_body450.i ], [ 1, %print_list_body450.lr.ph.i ]
  %print_list_comma_call458.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base461.i = load ptr, ptr %list_value_base_slot460.i, align 8
  %13 = sext i32 %storemerge9541006.i to i64
  %list_value_ptr462.i = getelementptr inbounds double, ptr %list_value_base461.i, i64 %13
  %list_value466.i = load double, ptr %list_value_ptr462.i, align 8
  %print_inline_number_call468.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value466.i)
  %print_list_next470.i = add nuw i32 %storemerge9541006.i, 1
  %print_list_keep_going453.i = icmp ult i32 %print_list_next470.i, %list_len447.i
  br i1 %print_list_keep_going453.i, label %print_list_body450.i, label %print_list_after451.i, !llvm.loop !3

print_list_after451.i:                            ; preds = %print_list_body450.i, %print_list_body450.lr.ph.i, %print_list426.i
  %puts955.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after429.i

print_dict_body479.i:                             ; preds = %print_dict_body479.lr.ph.i, %print_dict_body479.i
  %storemerge9511004.i = phi i32 [ %print_dict_next508.i, %print_dict_body479.i ], [ 1, %print_dict_body479.lr.ph.i ]
  %print_dict_comma_call487.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base489.i = load ptr, ptr %dict_key_values_slot488.i, align 8
  %14 = sext i32 %storemerge9511004.i to i64
  %dict_key_value_ptr490.i = getelementptr inbounds double, ptr %dict_key_values_base489.i, i64 %14
  %print_dict_key491.i = load double, ptr %dict_key_value_ptr490.i, align 8
  %dict_values_base497.i = load ptr, ptr %dict_values_slot496.i, align 8
  %dict_value_ptr498.i = getelementptr inbounds double, ptr %dict_values_base497.i, i64 %14
  %print_dict_value499.i = load double, ptr %dict_value_ptr498.i, align 8
  %print_inline_number_call504.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key491.i)
  %print_dict_colon505.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call506.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value499.i)
  %print_dict_next508.i = add nuw i32 %storemerge9511004.i, 1
  %print_dict_keep_going482.i = icmp ult i32 %print_dict_next508.i, %dict_len475.i
  br i1 %print_dict_keep_going482.i, label %print_dict_body479.i, label %print_dict_after480.i, !llvm.loop !4

print_dict_after480.i:                            ; preds = %print_dict_body479.i, %print_dict_body479.lr.ph.i, %print_dict427.i
  %puts952.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after429.i

dict_find_body550.i:                              ; preds = %dict_find_body550.i, %dict_find_body550.lr.ph.i
  %dict_find_next57110071011.i = phi i32 [ 0, %dict_find_body550.lr.ph.i ], [ %dict_find_next571.i, %dict_find_body550.i ]
  %dict_find_next_result56910081010.i = phi i32 [ -1, %dict_find_body550.lr.ph.i ], [ %dict_find_next_result569.i, %dict_find_body550.i ]
  %dict_find_not_found_yet556.i = icmp eq i32 %dict_find_next_result56910081010.i, -1
  %15 = sext i32 %dict_find_next57110071011.i to i64
  %dict_key_value_ptr559.i = getelementptr inbounds double, ptr %dict_key_values_base558.i, i64 %15
  %dict_key_value560.i = load double, ptr %dict_key_value_ptr559.i, align 8
  %dict_key_tag_ptr563.i = getelementptr inbounds i32, ptr %dict_key_tags_base562.i, i64 %15
  %dict_key_tag564.i = load i32, ptr %dict_key_tag_ptr563.i, align 4
  %value_tag_eq565.i = icmp eq i32 %dict_key_tag564.i, 0
  %value_eq566.i = fcmp oeq double %dict_key_value560.i, 8.000000e+00
  %runtime_eq567.i = and i1 %value_eq566.i, %value_tag_eq565.i
  %dict_find_should_store568.i = and i1 %dict_find_not_found_yet556.i, %runtime_eq567.i
  %dict_find_next_result569.i = select i1 %dict_find_should_store568.i, i32 %dict_find_next57110071011.i, i32 %dict_find_next_result56910081010.i
  %dict_find_next571.i = add nuw i32 %dict_find_next57110071011.i, 1
  %dict_find_keep_going553.i = icmp ult i32 %dict_find_next571.i, %dict_len546.i
  br i1 %dict_find_keep_going553.i, label %dict_find_body550.i, label %dict_find_after551.i

dict_find_after551.i:                             ; preds = %dict_find_body550.i, %print_after429.i
  %dict_find_next_result5691008.lcssa.i = phi i32 [ -1, %print_after429.i ], [ %dict_find_next_result569.i, %dict_find_body550.i ]
  %dict_values_base574.i = load ptr, ptr %dict_values_slot.i, align 8
  %16 = sext i32 %dict_find_next_result5691008.lcssa.i to i64
  %dict_value_ptr575.i = getelementptr inbounds double, ptr %dict_values_base574.i, i64 %16
  %dict_value_tags_base577.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr578.i = getelementptr inbounds i32, ptr %dict_value_tags_base577.i, i64 %16
  %dict_value579.i = load double, ptr %dict_value_ptr575.i, align 8
  %dict_value_tag580.i = load i32, ptr %dict_value_tag_ptr578.i, align 4
  switch i32 %dict_value_tag580.i, label %print_number595.i [
    i32 1, label %print_bool591.i
    i32 5, label %print_list593.i
    i32 6, label %print_dict594.i
    i32 4, label %print_after596.i
  ]

print_bool591.i:                                  ; preds = %dict_find_after551.i
  %bool_true604.i = fcmp ueq double %dict_value579.i, 0.000000e+00
  br i1 %bool_true604.i, label %print_false606.i, label %print_true605.i

print_list593.i:                                  ; preds = %dict_find_after551.i
  %putchar961.i = tail call i32 @putchar(i32 91)
  %list_len_id612.i = fptoui double %dict_value579.i to i32
  %17 = sext i32 %list_len_id612.i to i64
  %list_length_ptr613.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %17
  %list_len614.i = load i32, ptr %list_length_ptr613.i, align 4
  %print_list_keep_going6201016.not.i = icmp eq i32 %list_len614.i, 0
  br i1 %print_list_keep_going6201016.not.i, label %print_list_after618.i, label %print_list_body617.lr.ph.i

print_list_body617.lr.ph.i:                       ; preds = %print_list593.i
  %list_value_base_slot627.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %17
  %list_value_base628.peel.i = load ptr, ptr %list_value_base_slot627.i, align 8
  %list_value633.peel.i = load double, ptr %list_value_base628.peel.i, align 8
  %print_inline_number_call635.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value633.peel.i)
  %print_list_keep_going620.peel.not.i = icmp eq i32 %list_len614.i, 1
  br i1 %print_list_keep_going620.peel.not.i, label %print_list_after618.i, label %print_list_body617.i

print_dict594.i:                                  ; preds = %dict_find_after551.i
  %putchar958.i = tail call i32 @putchar(i32 123)
  %dict_len_id640.i = fptoui double %dict_value579.i to i32
  %18 = sext i32 %dict_len_id640.i to i64
  %dict_length_ptr641.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %18
  %dict_len642.i = load i32, ptr %dict_length_ptr641.i, align 4
  %print_dict_keep_going6491014.not.i = icmp eq i32 %dict_len642.i, 0
  br i1 %print_dict_keep_going6491014.not.i, label %print_dict_after647.i, label %print_dict_body646.lr.ph.i

print_dict_body646.lr.ph.i:                       ; preds = %print_dict594.i
  %dict_key_values_slot655.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %18
  %dict_values_slot663.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %18
  %dict_key_values_base656.peel.i = load ptr, ptr %dict_key_values_slot655.i, align 8
  %print_dict_key658.peel.i = load double, ptr %dict_key_values_base656.peel.i, align 8
  %dict_values_base664.peel.i = load ptr, ptr %dict_values_slot663.i, align 8
  %print_dict_value666.peel.i = load double, ptr %dict_values_base664.peel.i, align 8
  %print_inline_number_call671.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key658.peel.i)
  %print_dict_colon672.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call673.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value666.peel.i)
  %print_dict_keep_going649.peel.not.i = icmp eq i32 %dict_len642.i, 1
  br i1 %print_dict_keep_going649.peel.not.i, label %print_dict_after647.i, label %print_dict_body646.i

print_number595.i:                                ; preds = %dict_find_after551.i
  %print_number_call677.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value579.i)
  br label %print_after596.i

print_after596.i:                                 ; preds = %print_dict_after647.i, %print_list_after618.i, %print_false606.i, %print_true605.i, %print_number595.i, %dict_find_after551.i
  %dict_len713.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going7201020.not.i = icmp eq i32 %dict_len713.i, 0
  br i1 %dict_find_keep_going7201020.not.i, label %dict_find_after718.i, label %dict_find_body717.lr.ph.i

dict_find_body717.lr.ph.i:                        ; preds = %print_after596.i
  %dict_key_values_base725.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base729.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body717.i

print_true605.i:                                  ; preds = %print_bool591.i
  %puts965.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after596.i

print_false606.i:                                 ; preds = %print_bool591.i
  %puts964.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after596.i

print_list_body617.i:                             ; preds = %print_list_body617.lr.ph.i, %print_list_body617.i
  %storemerge9621017.i = phi i32 [ %print_list_next637.i, %print_list_body617.i ], [ 1, %print_list_body617.lr.ph.i ]
  %print_list_comma_call625.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base628.i = load ptr, ptr %list_value_base_slot627.i, align 8
  %19 = sext i32 %storemerge9621017.i to i64
  %list_value_ptr629.i = getelementptr inbounds double, ptr %list_value_base628.i, i64 %19
  %list_value633.i = load double, ptr %list_value_ptr629.i, align 8
  %print_inline_number_call635.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value633.i)
  %print_list_next637.i = add nuw i32 %storemerge9621017.i, 1
  %print_list_keep_going620.i = icmp ult i32 %print_list_next637.i, %list_len614.i
  br i1 %print_list_keep_going620.i, label %print_list_body617.i, label %print_list_after618.i, !llvm.loop !5

print_list_after618.i:                            ; preds = %print_list_body617.i, %print_list_body617.lr.ph.i, %print_list593.i
  %puts963.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after596.i

print_dict_body646.i:                             ; preds = %print_dict_body646.lr.ph.i, %print_dict_body646.i
  %storemerge9591015.i = phi i32 [ %print_dict_next675.i, %print_dict_body646.i ], [ 1, %print_dict_body646.lr.ph.i ]
  %print_dict_comma_call654.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base656.i = load ptr, ptr %dict_key_values_slot655.i, align 8
  %20 = sext i32 %storemerge9591015.i to i64
  %dict_key_value_ptr657.i = getelementptr inbounds double, ptr %dict_key_values_base656.i, i64 %20
  %print_dict_key658.i = load double, ptr %dict_key_value_ptr657.i, align 8
  %dict_values_base664.i = load ptr, ptr %dict_values_slot663.i, align 8
  %dict_value_ptr665.i = getelementptr inbounds double, ptr %dict_values_base664.i, i64 %20
  %print_dict_value666.i = load double, ptr %dict_value_ptr665.i, align 8
  %print_inline_number_call671.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key658.i)
  %print_dict_colon672.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call673.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value666.i)
  %print_dict_next675.i = add nuw i32 %storemerge9591015.i, 1
  %print_dict_keep_going649.i = icmp ult i32 %print_dict_next675.i, %dict_len642.i
  br i1 %print_dict_keep_going649.i, label %print_dict_body646.i, label %print_dict_after647.i, !llvm.loop !6

print_dict_after647.i:                            ; preds = %print_dict_body646.i, %print_dict_body646.lr.ph.i, %print_dict594.i
  %puts960.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after596.i

dict_find_body717.i:                              ; preds = %dict_find_body717.i, %dict_find_body717.lr.ph.i
  %dict_find_next73810181022.i = phi i32 [ 0, %dict_find_body717.lr.ph.i ], [ %dict_find_next738.i, %dict_find_body717.i ]
  %dict_find_next_result73610191021.i = phi i32 [ -1, %dict_find_body717.lr.ph.i ], [ %dict_find_next_result736.i, %dict_find_body717.i ]
  %dict_find_not_found_yet723.i = icmp eq i32 %dict_find_next_result73610191021.i, -1
  %21 = sext i32 %dict_find_next73810181022.i to i64
  %dict_key_value_ptr726.i = getelementptr inbounds double, ptr %dict_key_values_base725.i, i64 %21
  %dict_key_value727.i = load double, ptr %dict_key_value_ptr726.i, align 8
  %dict_key_tag_ptr730.i = getelementptr inbounds i32, ptr %dict_key_tags_base729.i, i64 %21
  %dict_key_tag731.i = load i32, ptr %dict_key_tag_ptr730.i, align 4
  %value_tag_eq732.i = icmp eq i32 %dict_key_tag731.i, 0
  %value_eq733.i = fcmp oeq double %dict_key_value727.i, 2.400000e+01
  %runtime_eq734.i = and i1 %value_eq733.i, %value_tag_eq732.i
  %dict_find_should_store735.i = and i1 %dict_find_not_found_yet723.i, %runtime_eq734.i
  %dict_find_next_result736.i = select i1 %dict_find_should_store735.i, i32 %dict_find_next73810181022.i, i32 %dict_find_next_result73610191021.i
  %dict_find_next738.i = add nuw i32 %dict_find_next73810181022.i, 1
  %dict_find_keep_going720.i = icmp ult i32 %dict_find_next738.i, %dict_len713.i
  br i1 %dict_find_keep_going720.i, label %dict_find_body717.i, label %dict_find_after718.i

dict_find_after718.i:                             ; preds = %dict_find_body717.i, %print_after596.i
  %dict_find_next_result7361019.lcssa.i = phi i32 [ -1, %print_after596.i ], [ %dict_find_next_result736.i, %dict_find_body717.i ]
  %dict_values_base741.i = load ptr, ptr %dict_values_slot.i, align 8
  %22 = sext i32 %dict_find_next_result7361019.lcssa.i to i64
  %dict_value_ptr742.i = getelementptr inbounds double, ptr %dict_values_base741.i, i64 %22
  %dict_value_tags_base744.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr745.i = getelementptr inbounds i32, ptr %dict_value_tags_base744.i, i64 %22
  %dict_value746.i = load double, ptr %dict_value_ptr742.i, align 8
  %dict_value_tag747.i = load i32, ptr %dict_value_tag_ptr745.i, align 4
  switch i32 %dict_value_tag747.i, label %print_number762.i [
    i32 1, label %print_bool758.i
    i32 5, label %print_list760.i
    i32 6, label %print_dict761.i
    i32 4, label %print_after763.i
  ]

print_bool758.i:                                  ; preds = %dict_find_after718.i
  %bool_true771.i = fcmp ueq double %dict_value746.i, 0.000000e+00
  br i1 %bool_true771.i, label %print_false773.i, label %print_true772.i

print_list760.i:                                  ; preds = %dict_find_after718.i
  %putchar969.i = tail call i32 @putchar(i32 91)
  %list_len_id779.i = fptoui double %dict_value746.i to i32
  %23 = sext i32 %list_len_id779.i to i64
  %list_length_ptr780.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %23
  %list_len781.i = load i32, ptr %list_length_ptr780.i, align 4
  %print_list_keep_going7871027.not.i = icmp eq i32 %list_len781.i, 0
  br i1 %print_list_keep_going7871027.not.i, label %print_list_after785.i, label %print_list_body784.lr.ph.i

print_list_body784.lr.ph.i:                       ; preds = %print_list760.i
  %list_value_base_slot794.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %23
  %list_value_base795.peel.i = load ptr, ptr %list_value_base_slot794.i, align 8
  %list_value800.peel.i = load double, ptr %list_value_base795.peel.i, align 8
  %print_inline_number_call802.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value800.peel.i)
  %print_list_keep_going787.peel.not.i = icmp eq i32 %list_len781.i, 1
  br i1 %print_list_keep_going787.peel.not.i, label %print_list_after785.i, label %print_list_body784.i

print_dict761.i:                                  ; preds = %dict_find_after718.i
  %putchar966.i = tail call i32 @putchar(i32 123)
  %dict_len_id807.i = fptoui double %dict_value746.i to i32
  %24 = sext i32 %dict_len_id807.i to i64
  %dict_length_ptr808.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %24
  %dict_len809.i = load i32, ptr %dict_length_ptr808.i, align 4
  %print_dict_keep_going8161025.not.i = icmp eq i32 %dict_len809.i, 0
  br i1 %print_dict_keep_going8161025.not.i, label %print_dict_after814.i, label %print_dict_body813.lr.ph.i

print_dict_body813.lr.ph.i:                       ; preds = %print_dict761.i
  %dict_key_values_slot822.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %24
  %dict_values_slot830.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %24
  %dict_key_values_base823.peel.i = load ptr, ptr %dict_key_values_slot822.i, align 8
  %print_dict_key825.peel.i = load double, ptr %dict_key_values_base823.peel.i, align 8
  %dict_values_base831.peel.i = load ptr, ptr %dict_values_slot830.i, align 8
  %print_dict_value833.peel.i = load double, ptr %dict_values_base831.peel.i, align 8
  %print_inline_number_call838.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key825.peel.i)
  %print_dict_colon839.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call840.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value833.peel.i)
  %print_dict_keep_going816.peel.not.i = icmp eq i32 %dict_len809.i, 1
  br i1 %print_dict_keep_going816.peel.not.i, label %print_dict_after814.i, label %print_dict_body813.i

print_number762.i:                                ; preds = %dict_find_after718.i
  %print_number_call844.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value746.i)
  br label %print_after763.i

print_after763.i:                                 ; preds = %print_dict_after814.i, %print_list_after785.i, %print_false773.i, %print_true772.i, %print_number762.i, %dict_find_after718.i
  %list_free_count.i = load i32, ptr @pyib_next_list_id, align 4
  %list_free_keep_going1029.not.i = icmp eq i32 %list_free_count.i, 0
  br i1 %list_free_keep_going1029.not.i, label %list_free_after.i, label %list_free_body.i

print_true772.i:                                  ; preds = %print_bool758.i
  %puts973.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after763.i

print_false773.i:                                 ; preds = %print_bool758.i
  %puts972.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after763.i

print_list_body784.i:                             ; preds = %print_list_body784.lr.ph.i, %print_list_body784.i
  %storemerge9701028.i = phi i32 [ %print_list_next804.i, %print_list_body784.i ], [ 1, %print_list_body784.lr.ph.i ]
  %print_list_comma_call792.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base795.i = load ptr, ptr %list_value_base_slot794.i, align 8
  %25 = sext i32 %storemerge9701028.i to i64
  %list_value_ptr796.i = getelementptr inbounds double, ptr %list_value_base795.i, i64 %25
  %list_value800.i = load double, ptr %list_value_ptr796.i, align 8
  %print_inline_number_call802.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value800.i)
  %print_list_next804.i = add nuw i32 %storemerge9701028.i, 1
  %print_list_keep_going787.i = icmp ult i32 %print_list_next804.i, %list_len781.i
  br i1 %print_list_keep_going787.i, label %print_list_body784.i, label %print_list_after785.i, !llvm.loop !7

print_list_after785.i:                            ; preds = %print_list_body784.i, %print_list_body784.lr.ph.i, %print_list760.i
  %puts971.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after763.i

print_dict_body813.i:                             ; preds = %print_dict_body813.lr.ph.i, %print_dict_body813.i
  %storemerge9671026.i = phi i32 [ %print_dict_next842.i, %print_dict_body813.i ], [ 1, %print_dict_body813.lr.ph.i ]
  %print_dict_comma_call821.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base823.i = load ptr, ptr %dict_key_values_slot822.i, align 8
  %26 = sext i32 %storemerge9671026.i to i64
  %dict_key_value_ptr824.i = getelementptr inbounds double, ptr %dict_key_values_base823.i, i64 %26
  %print_dict_key825.i = load double, ptr %dict_key_value_ptr824.i, align 8
  %dict_values_base831.i = load ptr, ptr %dict_values_slot830.i, align 8
  %dict_value_ptr832.i = getelementptr inbounds double, ptr %dict_values_base831.i, i64 %26
  %print_dict_value833.i = load double, ptr %dict_value_ptr832.i, align 8
  %print_inline_number_call838.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key825.i)
  %print_dict_colon839.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call840.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value833.i)
  %print_dict_next842.i = add nuw i32 %storemerge9671026.i, 1
  %print_dict_keep_going816.i = icmp ult i32 %print_dict_next842.i, %dict_len809.i
  br i1 %print_dict_keep_going816.i, label %print_dict_body813.i, label %print_dict_after814.i, !llvm.loop !8

print_dict_after814.i:                            ; preds = %print_dict_body813.i, %print_dict_body813.lr.ph.i, %print_dict761.i
  %puts968.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after763.i

list_free_body.i:                                 ; preds = %print_after763.i, %list_free_body.i
  %storemerge9741030.i = phi i32 [ %list_free_next.i, %list_free_body.i ], [ 0, %print_after763.i ]
  %27 = sext i32 %storemerge9741030.i to i64
  %list_value_base_slot866.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %27
  %list_value_base867.i = load ptr, ptr %list_value_base_slot866.i, align 8
  %list_tag_base_slot868.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %27
  %list_tag_base869.i = load ptr, ptr %list_tag_base_slot868.i, align 8
  tail call void @free(ptr %list_value_base867.i)
  tail call void @free(ptr %list_tag_base869.i)
  %list_free_next.i = add nuw i32 %storemerge9741030.i, 1
  %list_free_keep_going.i = icmp ult i32 %list_free_next.i, %list_free_count.i
  br i1 %list_free_keep_going.i, label %list_free_body.i, label %list_free_after.i

list_free_after.i:                                ; preds = %list_free_body.i, %print_after763.i
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going1031.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going1031.not.i, label %py_main.exit, label %dict_free_body.i

dict_free_body.i:                                 ; preds = %list_free_after.i, %dict_free_body.i
  %storemerge9751032.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %list_free_after.i ]
  %28 = sext i32 %storemerge9751032.i to i64
  %dict_key_values_slot871.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %28
  %dict_key_values_base872.i = load ptr, ptr %dict_key_values_slot871.i, align 8
  %dict_key_tags_slot873.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %28
  %dict_key_tags_base874.i = load ptr, ptr %dict_key_tags_slot873.i, align 8
  %dict_values_slot875.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %28
  %dict_values_base876.i = load ptr, ptr %dict_values_slot875.i, align 8
  %dict_value_tags_slot877.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %28
  %dict_value_tags_base878.i = load ptr, ptr %dict_value_tags_slot877.i, align 8
  tail call void @free(ptr %dict_key_values_base872.i)
  tail call void @free(ptr %dict_key_tags_base874.i)
  tail call void @free(ptr %dict_values_base876.i)
  tail call void @free(ptr %dict_value_tags_base878.i)
  %dict_free_next.i = add nuw i32 %storemerge9751032.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %list_free_after.i
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { mustprogress nounwind willreturn allockind("free") memory(argmem: readwrite, inaccessiblemem: readwrite) "alloc-family"="malloc" }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
!7 = distinct !{!7, !1}
!8 = distinct !{!8, !1}
