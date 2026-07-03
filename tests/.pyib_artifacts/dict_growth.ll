; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_dict_key_values = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_key_tags = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_values = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_value_tags = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_lengths = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_dict_capacities = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_dict_id = internal unnamed_addr global i32 0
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
  %dict_len202.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going209967.not.i = icmp eq i32 %dict_len202.i, 0
  br i1 %dict_find_keep_going209967.not.i, label %dict_find_after207.i, label %dict_find_body206.lr.ph.i

dict_find_body206.lr.ph.i:                        ; preds = %b30.i
  %dict_key_values_base214.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base218.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body206.i

for12_yield.i:                                    ; preds = %dict_grow_after.i, %entry
  %iter12_current.0964.i = phi double [ 0.000000e+00, %entry ], [ %iter_next.i, %dict_grow_after.i ]
  %iter_next.i = fadd double %iter12_current.0964.i, 1.000000e+00
  %dict_len.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going960.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going960.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %for12_yield.i
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next958962.i = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i, %dict_find_body.i ]
  %dict_find_next_result959961.i = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result959961.i, -1
  %1 = sext i32 %dict_find_next958962.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %1
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %1
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, 0
  %value_eq.i = fcmp oeq double %dict_key_value.i, %iter12_current.0964.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next958962.i, i32 %dict_find_next_result959961.i
  %dict_find_next.i = add nuw i32 %dict_find_next958962.i, 1
  %dict_find_keep_going.i = icmp ult i32 %dict_find_next.i, %dict_len.i
  br i1 %dict_find_keep_going.i, label %dict_find_body.i, label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i, %for12_yield.i
  %dict_find_next_result959.lcssa.i = phi i32 [ -1, %for12_yield.i ], [ %dict_find_next_result.i, %dict_find_body.i ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result959.lcssa.i, -1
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
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result959.lcssa.i
  %dict_key_values_base117.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %2 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr118.i = getelementptr inbounds double, ptr %dict_key_values_base117.i, i64 %2
  store double %iter12_current.0964.i, ptr %dict_key_value_ptr118.i, align 8
  %dict_key_tags_base120.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr121.i = getelementptr inbounds i32, ptr %dict_key_tags_base120.i, i64 %2
  store i32 0, ptr %dict_key_tag_ptr121.i, align 4
  %dict_values_base.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %2
  store double %iter_next.i, ptr %dict_value_ptr.i, align 8
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %2
  store i32 0, ptr %dict_value_tag_ptr.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr.i, align 4
  %iter_has_next.i = fcmp olt double %iter_next.i, 2.500000e+01
  br i1 %iter_has_next.i, label %for12_yield.i, label %b30.i

dict_find_body206.i:                              ; preds = %dict_find_body206.i, %dict_find_body206.lr.ph.i
  %dict_find_next227965969.i = phi i32 [ 0, %dict_find_body206.lr.ph.i ], [ %dict_find_next227.i, %dict_find_body206.i ]
  %dict_find_next_result225966968.i = phi i32 [ -1, %dict_find_body206.lr.ph.i ], [ %dict_find_next_result225.i, %dict_find_body206.i ]
  %dict_find_not_found_yet212.i = icmp eq i32 %dict_find_next_result225966968.i, -1
  %3 = sext i32 %dict_find_next227965969.i to i64
  %dict_key_value_ptr215.i = getelementptr inbounds double, ptr %dict_key_values_base214.i, i64 %3
  %dict_key_value216.i = load double, ptr %dict_key_value_ptr215.i, align 8
  %dict_key_tag_ptr219.i = getelementptr inbounds i32, ptr %dict_key_tags_base218.i, i64 %3
  %dict_key_tag220.i = load i32, ptr %dict_key_tag_ptr219.i, align 4
  %value_tag_eq221.i = icmp eq i32 %dict_key_tag220.i, 0
  %value_eq222.i = fcmp oeq double %dict_key_value216.i, 0.000000e+00
  %runtime_eq223.i = and i1 %value_eq222.i, %value_tag_eq221.i
  %dict_find_should_store224.i = and i1 %dict_find_not_found_yet212.i, %runtime_eq223.i
  %dict_find_next_result225.i = select i1 %dict_find_should_store224.i, i32 %dict_find_next227965969.i, i32 %dict_find_next_result225966968.i
  %dict_find_next227.i = add nuw i32 %dict_find_next227965969.i, 1
  %dict_find_keep_going209.i = icmp ult i32 %dict_find_next227.i, %dict_len202.i
  br i1 %dict_find_keep_going209.i, label %dict_find_body206.i, label %dict_find_after207.i

dict_find_after207.i:                             ; preds = %dict_find_body206.i, %b30.i
  %dict_find_next_result225966.lcssa.i = phi i32 [ -1, %b30.i ], [ %dict_find_next_result225.i, %dict_find_body206.i ]
  %dict_values_base230.i = load ptr, ptr %dict_values_slot.i, align 8
  %4 = sext i32 %dict_find_next_result225966.lcssa.i to i64
  %dict_value_ptr231.i = getelementptr inbounds double, ptr %dict_values_base230.i, i64 %4
  %dict_value_tags_base233.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr234.i = getelementptr inbounds i32, ptr %dict_value_tags_base233.i, i64 %4
  %dict_value.i = load double, ptr %dict_value_ptr231.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr234.i, align 4
  switch i32 %dict_value_tag.i, label %print_number249.i [
    i32 1, label %print_bool245.i
    i32 5, label %print_list247.i
    i32 6, label %print_dict248.i
    i32 4, label %print_after250.i
  ]

print_bool245.i:                                  ; preds = %dict_find_after207.i
  %bool_true258.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true258.i, label %print_false260.i, label %print_true259.i

print_list247.i:                                  ; preds = %dict_find_after207.i
  %putchar928.i = tail call i32 @putchar(i32 91)
  %puts930.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after250.i

print_dict248.i:                                  ; preds = %dict_find_after207.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id294.i = fptoui double %dict_value.i to i32
  %5 = sext i32 %dict_len_id294.i to i64
  %dict_length_ptr295.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %5
  %dict_len296.i = load i32, ptr %dict_length_ptr295.i, align 4
  %print_dict_keep_going303972.not.i = icmp eq i32 %dict_len296.i, 0
  br i1 %print_dict_keep_going303972.not.i, label %print_dict_after301.i, label %print_dict_body300.lr.ph.i

print_dict_body300.lr.ph.i:                       ; preds = %print_dict248.i
  %dict_key_values_slot309.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %5
  %dict_values_slot317.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %5
  %dict_key_values_base310.peel.i = load ptr, ptr %dict_key_values_slot309.i, align 8
  %print_dict_key312.peel.i = load double, ptr %dict_key_values_base310.peel.i, align 8
  %dict_values_base318.peel.i = load ptr, ptr %dict_values_slot317.i, align 8
  %print_dict_value320.peel.i = load double, ptr %dict_values_base318.peel.i, align 8
  %print_inline_number_call325.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key312.peel.i)
  %print_dict_colon326.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call327.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value320.peel.i)
  %print_dict_keep_going303.peel.not.i = icmp eq i32 %dict_len296.i, 1
  br i1 %print_dict_keep_going303.peel.not.i, label %print_dict_after301.i, label %print_dict_body300.i

print_number249.i:                                ; preds = %dict_find_after207.i
  %print_number_call331.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value.i)
  br label %print_after250.i

print_after250.i:                                 ; preds = %print_dict_after301.i, %print_false260.i, %print_true259.i, %print_number249.i, %print_list247.i, %dict_find_after207.i
  %dict_len367.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going374976.not.i = icmp eq i32 %dict_len367.i, 0
  br i1 %dict_find_keep_going374976.not.i, label %dict_find_after372.i, label %dict_find_body371.lr.ph.i

dict_find_body371.lr.ph.i:                        ; preds = %print_after250.i
  %dict_key_values_base379.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base383.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body371.i

print_true259.i:                                  ; preds = %print_bool245.i
  %puts932.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after250.i

print_false260.i:                                 ; preds = %print_bool245.i
  %puts931.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after250.i

print_dict_body300.i:                             ; preds = %print_dict_body300.lr.ph.i, %print_dict_body300.i
  %storemerge973.i = phi i32 [ %print_dict_next329.i, %print_dict_body300.i ], [ 1, %print_dict_body300.lr.ph.i ]
  %print_dict_comma_call308.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base310.i = load ptr, ptr %dict_key_values_slot309.i, align 8
  %6 = sext i32 %storemerge973.i to i64
  %dict_key_value_ptr311.i = getelementptr inbounds double, ptr %dict_key_values_base310.i, i64 %6
  %print_dict_key312.i = load double, ptr %dict_key_value_ptr311.i, align 8
  %dict_values_base318.i = load ptr, ptr %dict_values_slot317.i, align 8
  %dict_value_ptr319.i = getelementptr inbounds double, ptr %dict_values_base318.i, i64 %6
  %print_dict_value320.i = load double, ptr %dict_value_ptr319.i, align 8
  %print_inline_number_call325.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key312.i)
  %print_dict_colon326.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call327.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value320.i)
  %print_dict_next329.i = add nuw i32 %storemerge973.i, 1
  %print_dict_keep_going303.i = icmp ult i32 %print_dict_next329.i, %dict_len296.i
  br i1 %print_dict_keep_going303.i, label %print_dict_body300.i, label %print_dict_after301.i, !llvm.loop !0

print_dict_after301.i:                            ; preds = %print_dict_body300.i, %print_dict_body300.lr.ph.i, %print_dict248.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after250.i

dict_find_body371.i:                              ; preds = %dict_find_body371.i, %dict_find_body371.lr.ph.i
  %dict_find_next392974978.i = phi i32 [ 0, %dict_find_body371.lr.ph.i ], [ %dict_find_next392.i, %dict_find_body371.i ]
  %dict_find_next_result390975977.i = phi i32 [ -1, %dict_find_body371.lr.ph.i ], [ %dict_find_next_result390.i, %dict_find_body371.i ]
  %dict_find_not_found_yet377.i = icmp eq i32 %dict_find_next_result390975977.i, -1
  %7 = sext i32 %dict_find_next392974978.i to i64
  %dict_key_value_ptr380.i = getelementptr inbounds double, ptr %dict_key_values_base379.i, i64 %7
  %dict_key_value381.i = load double, ptr %dict_key_value_ptr380.i, align 8
  %dict_key_tag_ptr384.i = getelementptr inbounds i32, ptr %dict_key_tags_base383.i, i64 %7
  %dict_key_tag385.i = load i32, ptr %dict_key_tag_ptr384.i, align 4
  %value_tag_eq386.i = icmp eq i32 %dict_key_tag385.i, 0
  %value_eq387.i = fcmp oeq double %dict_key_value381.i, 7.000000e+00
  %runtime_eq388.i = and i1 %value_eq387.i, %value_tag_eq386.i
  %dict_find_should_store389.i = and i1 %dict_find_not_found_yet377.i, %runtime_eq388.i
  %dict_find_next_result390.i = select i1 %dict_find_should_store389.i, i32 %dict_find_next392974978.i, i32 %dict_find_next_result390975977.i
  %dict_find_next392.i = add nuw i32 %dict_find_next392974978.i, 1
  %dict_find_keep_going374.i = icmp ult i32 %dict_find_next392.i, %dict_len367.i
  br i1 %dict_find_keep_going374.i, label %dict_find_body371.i, label %dict_find_after372.i

dict_find_after372.i:                             ; preds = %dict_find_body371.i, %print_after250.i
  %dict_find_next_result390975.lcssa.i = phi i32 [ -1, %print_after250.i ], [ %dict_find_next_result390.i, %dict_find_body371.i ]
  %dict_values_base395.i = load ptr, ptr %dict_values_slot.i, align 8
  %8 = sext i32 %dict_find_next_result390975.lcssa.i to i64
  %dict_value_ptr396.i = getelementptr inbounds double, ptr %dict_values_base395.i, i64 %8
  %dict_value_tags_base398.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr399.i = getelementptr inbounds i32, ptr %dict_value_tags_base398.i, i64 %8
  %dict_value400.i = load double, ptr %dict_value_ptr396.i, align 8
  %dict_value_tag401.i = load i32, ptr %dict_value_tag_ptr399.i, align 4
  switch i32 %dict_value_tag401.i, label %print_number416.i [
    i32 1, label %print_bool412.i
    i32 5, label %print_list414.i
    i32 6, label %print_dict415.i
    i32 4, label %print_after417.i
  ]

print_bool412.i:                                  ; preds = %dict_find_after372.i
  %bool_true425.i = fcmp ueq double %dict_value400.i, 0.000000e+00
  br i1 %bool_true425.i, label %print_false427.i, label %print_true426.i

print_list414.i:                                  ; preds = %dict_find_after372.i
  %putchar936.i = tail call i32 @putchar(i32 91)
  %puts938.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after417.i

print_dict415.i:                                  ; preds = %dict_find_after372.i
  %putchar933.i = tail call i32 @putchar(i32 123)
  %dict_len_id461.i = fptoui double %dict_value400.i to i32
  %9 = sext i32 %dict_len_id461.i to i64
  %dict_length_ptr462.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %9
  %dict_len463.i = load i32, ptr %dict_length_ptr462.i, align 4
  %print_dict_keep_going470981.not.i = icmp eq i32 %dict_len463.i, 0
  br i1 %print_dict_keep_going470981.not.i, label %print_dict_after468.i, label %print_dict_body467.lr.ph.i

print_dict_body467.lr.ph.i:                       ; preds = %print_dict415.i
  %dict_key_values_slot476.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %9
  %dict_values_slot484.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %9
  %dict_key_values_base477.peel.i = load ptr, ptr %dict_key_values_slot476.i, align 8
  %print_dict_key479.peel.i = load double, ptr %dict_key_values_base477.peel.i, align 8
  %dict_values_base485.peel.i = load ptr, ptr %dict_values_slot484.i, align 8
  %print_dict_value487.peel.i = load double, ptr %dict_values_base485.peel.i, align 8
  %print_inline_number_call492.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key479.peel.i)
  %print_dict_colon493.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call494.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value487.peel.i)
  %print_dict_keep_going470.peel.not.i = icmp eq i32 %dict_len463.i, 1
  br i1 %print_dict_keep_going470.peel.not.i, label %print_dict_after468.i, label %print_dict_body467.i

print_number416.i:                                ; preds = %dict_find_after372.i
  %print_number_call498.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value400.i)
  br label %print_after417.i

print_after417.i:                                 ; preds = %print_dict_after468.i, %print_false427.i, %print_true426.i, %print_number416.i, %print_list414.i, %dict_find_after372.i
  %dict_len534.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going541985.not.i = icmp eq i32 %dict_len534.i, 0
  br i1 %dict_find_keep_going541985.not.i, label %dict_find_after539.i, label %dict_find_body538.lr.ph.i

dict_find_body538.lr.ph.i:                        ; preds = %print_after417.i
  %dict_key_values_base546.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base550.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body538.i

print_true426.i:                                  ; preds = %print_bool412.i
  %puts940.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after417.i

print_false427.i:                                 ; preds = %print_bool412.i
  %puts939.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after417.i

print_dict_body467.i:                             ; preds = %print_dict_body467.lr.ph.i, %print_dict_body467.i
  %storemerge934982.i = phi i32 [ %print_dict_next496.i, %print_dict_body467.i ], [ 1, %print_dict_body467.lr.ph.i ]
  %print_dict_comma_call475.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base477.i = load ptr, ptr %dict_key_values_slot476.i, align 8
  %10 = sext i32 %storemerge934982.i to i64
  %dict_key_value_ptr478.i = getelementptr inbounds double, ptr %dict_key_values_base477.i, i64 %10
  %print_dict_key479.i = load double, ptr %dict_key_value_ptr478.i, align 8
  %dict_values_base485.i = load ptr, ptr %dict_values_slot484.i, align 8
  %dict_value_ptr486.i = getelementptr inbounds double, ptr %dict_values_base485.i, i64 %10
  %print_dict_value487.i = load double, ptr %dict_value_ptr486.i, align 8
  %print_inline_number_call492.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key479.i)
  %print_dict_colon493.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call494.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value487.i)
  %print_dict_next496.i = add nuw i32 %storemerge934982.i, 1
  %print_dict_keep_going470.i = icmp ult i32 %print_dict_next496.i, %dict_len463.i
  br i1 %print_dict_keep_going470.i, label %print_dict_body467.i, label %print_dict_after468.i, !llvm.loop !2

print_dict_after468.i:                            ; preds = %print_dict_body467.i, %print_dict_body467.lr.ph.i, %print_dict415.i
  %puts935.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after417.i

dict_find_body538.i:                              ; preds = %dict_find_body538.i, %dict_find_body538.lr.ph.i
  %dict_find_next559983987.i = phi i32 [ 0, %dict_find_body538.lr.ph.i ], [ %dict_find_next559.i, %dict_find_body538.i ]
  %dict_find_next_result557984986.i = phi i32 [ -1, %dict_find_body538.lr.ph.i ], [ %dict_find_next_result557.i, %dict_find_body538.i ]
  %dict_find_not_found_yet544.i = icmp eq i32 %dict_find_next_result557984986.i, -1
  %11 = sext i32 %dict_find_next559983987.i to i64
  %dict_key_value_ptr547.i = getelementptr inbounds double, ptr %dict_key_values_base546.i, i64 %11
  %dict_key_value548.i = load double, ptr %dict_key_value_ptr547.i, align 8
  %dict_key_tag_ptr551.i = getelementptr inbounds i32, ptr %dict_key_tags_base550.i, i64 %11
  %dict_key_tag552.i = load i32, ptr %dict_key_tag_ptr551.i, align 4
  %value_tag_eq553.i = icmp eq i32 %dict_key_tag552.i, 0
  %value_eq554.i = fcmp oeq double %dict_key_value548.i, 8.000000e+00
  %runtime_eq555.i = and i1 %value_eq554.i, %value_tag_eq553.i
  %dict_find_should_store556.i = and i1 %dict_find_not_found_yet544.i, %runtime_eq555.i
  %dict_find_next_result557.i = select i1 %dict_find_should_store556.i, i32 %dict_find_next559983987.i, i32 %dict_find_next_result557984986.i
  %dict_find_next559.i = add nuw i32 %dict_find_next559983987.i, 1
  %dict_find_keep_going541.i = icmp ult i32 %dict_find_next559.i, %dict_len534.i
  br i1 %dict_find_keep_going541.i, label %dict_find_body538.i, label %dict_find_after539.i

dict_find_after539.i:                             ; preds = %dict_find_body538.i, %print_after417.i
  %dict_find_next_result557984.lcssa.i = phi i32 [ -1, %print_after417.i ], [ %dict_find_next_result557.i, %dict_find_body538.i ]
  %dict_values_base562.i = load ptr, ptr %dict_values_slot.i, align 8
  %12 = sext i32 %dict_find_next_result557984.lcssa.i to i64
  %dict_value_ptr563.i = getelementptr inbounds double, ptr %dict_values_base562.i, i64 %12
  %dict_value_tags_base565.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr566.i = getelementptr inbounds i32, ptr %dict_value_tags_base565.i, i64 %12
  %dict_value567.i = load double, ptr %dict_value_ptr563.i, align 8
  %dict_value_tag568.i = load i32, ptr %dict_value_tag_ptr566.i, align 4
  switch i32 %dict_value_tag568.i, label %print_number583.i [
    i32 1, label %print_bool579.i
    i32 5, label %print_list581.i
    i32 6, label %print_dict582.i
    i32 4, label %print_after584.i
  ]

print_bool579.i:                                  ; preds = %dict_find_after539.i
  %bool_true592.i = fcmp ueq double %dict_value567.i, 0.000000e+00
  br i1 %bool_true592.i, label %print_false594.i, label %print_true593.i

print_list581.i:                                  ; preds = %dict_find_after539.i
  %putchar944.i = tail call i32 @putchar(i32 91)
  %puts946.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after584.i

print_dict582.i:                                  ; preds = %dict_find_after539.i
  %putchar941.i = tail call i32 @putchar(i32 123)
  %dict_len_id628.i = fptoui double %dict_value567.i to i32
  %13 = sext i32 %dict_len_id628.i to i64
  %dict_length_ptr629.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %13
  %dict_len630.i = load i32, ptr %dict_length_ptr629.i, align 4
  %print_dict_keep_going637990.not.i = icmp eq i32 %dict_len630.i, 0
  br i1 %print_dict_keep_going637990.not.i, label %print_dict_after635.i, label %print_dict_body634.lr.ph.i

print_dict_body634.lr.ph.i:                       ; preds = %print_dict582.i
  %dict_key_values_slot643.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %13
  %dict_values_slot651.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %13
  %dict_key_values_base644.peel.i = load ptr, ptr %dict_key_values_slot643.i, align 8
  %print_dict_key646.peel.i = load double, ptr %dict_key_values_base644.peel.i, align 8
  %dict_values_base652.peel.i = load ptr, ptr %dict_values_slot651.i, align 8
  %print_dict_value654.peel.i = load double, ptr %dict_values_base652.peel.i, align 8
  %print_inline_number_call659.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key646.peel.i)
  %print_dict_colon660.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call661.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value654.peel.i)
  %print_dict_keep_going637.peel.not.i = icmp eq i32 %dict_len630.i, 1
  br i1 %print_dict_keep_going637.peel.not.i, label %print_dict_after635.i, label %print_dict_body634.i

print_number583.i:                                ; preds = %dict_find_after539.i
  %print_number_call665.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value567.i)
  br label %print_after584.i

print_after584.i:                                 ; preds = %print_dict_after635.i, %print_false594.i, %print_true593.i, %print_number583.i, %print_list581.i, %dict_find_after539.i
  %dict_len701.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going708994.not.i = icmp eq i32 %dict_len701.i, 0
  br i1 %dict_find_keep_going708994.not.i, label %dict_find_after706.i, label %dict_find_body705.lr.ph.i

dict_find_body705.lr.ph.i:                        ; preds = %print_after584.i
  %dict_key_values_base713.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base717.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  br label %dict_find_body705.i

print_true593.i:                                  ; preds = %print_bool579.i
  %puts948.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after584.i

print_false594.i:                                 ; preds = %print_bool579.i
  %puts947.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after584.i

print_dict_body634.i:                             ; preds = %print_dict_body634.lr.ph.i, %print_dict_body634.i
  %storemerge942991.i = phi i32 [ %print_dict_next663.i, %print_dict_body634.i ], [ 1, %print_dict_body634.lr.ph.i ]
  %print_dict_comma_call642.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base644.i = load ptr, ptr %dict_key_values_slot643.i, align 8
  %14 = sext i32 %storemerge942991.i to i64
  %dict_key_value_ptr645.i = getelementptr inbounds double, ptr %dict_key_values_base644.i, i64 %14
  %print_dict_key646.i = load double, ptr %dict_key_value_ptr645.i, align 8
  %dict_values_base652.i = load ptr, ptr %dict_values_slot651.i, align 8
  %dict_value_ptr653.i = getelementptr inbounds double, ptr %dict_values_base652.i, i64 %14
  %print_dict_value654.i = load double, ptr %dict_value_ptr653.i, align 8
  %print_inline_number_call659.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key646.i)
  %print_dict_colon660.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call661.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value654.i)
  %print_dict_next663.i = add nuw i32 %storemerge942991.i, 1
  %print_dict_keep_going637.i = icmp ult i32 %print_dict_next663.i, %dict_len630.i
  br i1 %print_dict_keep_going637.i, label %print_dict_body634.i, label %print_dict_after635.i, !llvm.loop !3

print_dict_after635.i:                            ; preds = %print_dict_body634.i, %print_dict_body634.lr.ph.i, %print_dict582.i
  %puts943.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after584.i

dict_find_body705.i:                              ; preds = %dict_find_body705.i, %dict_find_body705.lr.ph.i
  %dict_find_next726992996.i = phi i32 [ 0, %dict_find_body705.lr.ph.i ], [ %dict_find_next726.i, %dict_find_body705.i ]
  %dict_find_next_result724993995.i = phi i32 [ -1, %dict_find_body705.lr.ph.i ], [ %dict_find_next_result724.i, %dict_find_body705.i ]
  %dict_find_not_found_yet711.i = icmp eq i32 %dict_find_next_result724993995.i, -1
  %15 = sext i32 %dict_find_next726992996.i to i64
  %dict_key_value_ptr714.i = getelementptr inbounds double, ptr %dict_key_values_base713.i, i64 %15
  %dict_key_value715.i = load double, ptr %dict_key_value_ptr714.i, align 8
  %dict_key_tag_ptr718.i = getelementptr inbounds i32, ptr %dict_key_tags_base717.i, i64 %15
  %dict_key_tag719.i = load i32, ptr %dict_key_tag_ptr718.i, align 4
  %value_tag_eq720.i = icmp eq i32 %dict_key_tag719.i, 0
  %value_eq721.i = fcmp oeq double %dict_key_value715.i, 2.400000e+01
  %runtime_eq722.i = and i1 %value_eq721.i, %value_tag_eq720.i
  %dict_find_should_store723.i = and i1 %dict_find_not_found_yet711.i, %runtime_eq722.i
  %dict_find_next_result724.i = select i1 %dict_find_should_store723.i, i32 %dict_find_next726992996.i, i32 %dict_find_next_result724993995.i
  %dict_find_next726.i = add nuw i32 %dict_find_next726992996.i, 1
  %dict_find_keep_going708.i = icmp ult i32 %dict_find_next726.i, %dict_len701.i
  br i1 %dict_find_keep_going708.i, label %dict_find_body705.i, label %dict_find_after706.i

dict_find_after706.i:                             ; preds = %dict_find_body705.i, %print_after584.i
  %dict_find_next_result724993.lcssa.i = phi i32 [ -1, %print_after584.i ], [ %dict_find_next_result724.i, %dict_find_body705.i ]
  %dict_values_base729.i = load ptr, ptr %dict_values_slot.i, align 8
  %16 = sext i32 %dict_find_next_result724993.lcssa.i to i64
  %dict_value_ptr730.i = getelementptr inbounds double, ptr %dict_values_base729.i, i64 %16
  %dict_value_tags_base732.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr733.i = getelementptr inbounds i32, ptr %dict_value_tags_base732.i, i64 %16
  %dict_value734.i = load double, ptr %dict_value_ptr730.i, align 8
  %dict_value_tag735.i = load i32, ptr %dict_value_tag_ptr733.i, align 4
  switch i32 %dict_value_tag735.i, label %print_number750.i [
    i32 1, label %print_bool746.i
    i32 5, label %print_list748.i
    i32 6, label %print_dict749.i
    i32 4, label %print_after751.i
  ]

print_bool746.i:                                  ; preds = %dict_find_after706.i
  %bool_true759.i = fcmp ueq double %dict_value734.i, 0.000000e+00
  br i1 %bool_true759.i, label %print_false761.i, label %print_true760.i

print_list748.i:                                  ; preds = %dict_find_after706.i
  %putchar952.i = tail call i32 @putchar(i32 91)
  %puts954.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after751.i

print_dict749.i:                                  ; preds = %dict_find_after706.i
  %putchar949.i = tail call i32 @putchar(i32 123)
  %dict_len_id795.i = fptoui double %dict_value734.i to i32
  %17 = sext i32 %dict_len_id795.i to i64
  %dict_length_ptr796.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %17
  %dict_len797.i = load i32, ptr %dict_length_ptr796.i, align 4
  %print_dict_keep_going804999.not.i = icmp eq i32 %dict_len797.i, 0
  br i1 %print_dict_keep_going804999.not.i, label %print_dict_after802.i, label %print_dict_body801.lr.ph.i

print_dict_body801.lr.ph.i:                       ; preds = %print_dict749.i
  %dict_key_values_slot810.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %17
  %dict_values_slot818.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %17
  %dict_key_values_base811.peel.i = load ptr, ptr %dict_key_values_slot810.i, align 8
  %print_dict_key813.peel.i = load double, ptr %dict_key_values_base811.peel.i, align 8
  %dict_values_base819.peel.i = load ptr, ptr %dict_values_slot818.i, align 8
  %print_dict_value821.peel.i = load double, ptr %dict_values_base819.peel.i, align 8
  %print_inline_number_call826.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key813.peel.i)
  %print_dict_colon827.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call828.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value821.peel.i)
  %print_dict_keep_going804.peel.not.i = icmp eq i32 %dict_len797.i, 1
  br i1 %print_dict_keep_going804.peel.not.i, label %print_dict_after802.i, label %print_dict_body801.i

print_number750.i:                                ; preds = %dict_find_after706.i
  %print_number_call832.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value734.i)
  br label %print_after751.i

print_after751.i:                                 ; preds = %print_dict_after802.i, %print_false761.i, %print_true760.i, %print_number750.i, %print_list748.i, %dict_find_after706.i
  %dict_free_count.i = load i32, ptr @pyib_next_dict_id, align 4
  %dict_free_keep_going1001.not.i = icmp eq i32 %dict_free_count.i, 0
  br i1 %dict_free_keep_going1001.not.i, label %py_main.exit, label %dict_free_body.i

print_true760.i:                                  ; preds = %print_bool746.i
  %puts956.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after751.i

print_false761.i:                                 ; preds = %print_bool746.i
  %puts955.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after751.i

print_dict_body801.i:                             ; preds = %print_dict_body801.lr.ph.i, %print_dict_body801.i
  %storemerge9501000.i = phi i32 [ %print_dict_next830.i, %print_dict_body801.i ], [ 1, %print_dict_body801.lr.ph.i ]
  %print_dict_comma_call809.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base811.i = load ptr, ptr %dict_key_values_slot810.i, align 8
  %18 = sext i32 %storemerge9501000.i to i64
  %dict_key_value_ptr812.i = getelementptr inbounds double, ptr %dict_key_values_base811.i, i64 %18
  %print_dict_key813.i = load double, ptr %dict_key_value_ptr812.i, align 8
  %dict_values_base819.i = load ptr, ptr %dict_values_slot818.i, align 8
  %dict_value_ptr820.i = getelementptr inbounds double, ptr %dict_values_base819.i, i64 %18
  %print_dict_value821.i = load double, ptr %dict_value_ptr820.i, align 8
  %print_inline_number_call826.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key813.i)
  %print_dict_colon827.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call828.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value821.i)
  %print_dict_next830.i = add nuw i32 %storemerge9501000.i, 1
  %print_dict_keep_going804.i = icmp ult i32 %print_dict_next830.i, %dict_len797.i
  br i1 %print_dict_keep_going804.i, label %print_dict_body801.i, label %print_dict_after802.i, !llvm.loop !4

print_dict_after802.i:                            ; preds = %print_dict_body801.i, %print_dict_body801.lr.ph.i, %print_dict749.i
  %puts951.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after751.i

dict_free_body.i:                                 ; preds = %print_after751.i, %dict_free_body.i
  %storemerge9571002.i = phi i32 [ %dict_free_next.i, %dict_free_body.i ], [ 0, %print_after751.i ]
  %19 = sext i32 %storemerge9571002.i to i64
  %dict_key_values_slot854.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %19
  %dict_key_values_base855.i = load ptr, ptr %dict_key_values_slot854.i, align 8
  %dict_key_tags_slot856.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %19
  %dict_key_tags_base857.i = load ptr, ptr %dict_key_tags_slot856.i, align 8
  %dict_values_slot858.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %19
  %dict_values_base859.i = load ptr, ptr %dict_values_slot858.i, align 8
  %dict_value_tags_slot860.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %19
  %dict_value_tags_base861.i = load ptr, ptr %dict_value_tags_slot860.i, align 8
  tail call void @free(ptr %dict_key_values_base855.i)
  tail call void @free(ptr %dict_key_tags_base857.i)
  tail call void @free(ptr %dict_values_base859.i)
  tail call void @free(ptr %dict_value_tags_base861.i)
  %dict_free_next.i = add nuw i32 %storemerge9571002.i, 1
  %dict_free_keep_going.i = icmp ult i32 %dict_free_next.i, %dict_free_count.i
  br i1 %dict_free_keep_going.i, label %dict_free_body.i, label %py_main.exit

py_main.exit:                                     ; preds = %dict_free_body.i, %print_after751.i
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
