; ModuleID = 'pyib'
source_filename = "pyib"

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

define internal fastcc void @py_main() unnamed_addr {
entry:
  %list_value_ptrs = alloca [16 x ptr], align 8
  %list_lengths = alloca [16 x i32], align 4
  %dict_key_values = alloca [16 x ptr], align 8
  %dict_values = alloca [16 x ptr], align 8
  %dict_lengths = alloca [16 x i32], align 4
  store i32 0, ptr %dict_lengths, align 4
  %dict_key_values_alloc = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc = tail call ptr @malloc(i32 32)
  %dict_values_alloc = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc = tail call ptr @malloc(i32 32)
  store ptr %dict_key_values_alloc, ptr %dict_key_values, align 8
  store ptr %dict_values_alloc, ptr %dict_values, align 8
  br label %for12_yield

b30:                                              ; preds = %dict_grow_after
  %dict_len142 = load i32, ptr %dict_lengths, align 4
  %len_f64 = uitofp i32 %dict_len142 to double
  %print_number_call = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %len_f64)
  %dict_find_result221 = alloca i32, align 4
  store i32 -1, ptr %dict_find_result221, align 4
  %dict_find_keep_going226994.not = icmp eq i32 %dict_len142, 0
  br i1 %dict_find_keep_going226994.not, label %dict_find_after224, label %dict_find_body223.lr.ph

dict_find_body223.lr.ph:                          ; preds = %b30
  %dict_find_result221.promoted = load i32, ptr %dict_find_result221, align 4
  %dict_key_values_base231 = load ptr, ptr %dict_key_values, align 8
  br label %dict_find_body223

for12_yield:                                      ; preds = %entry, %dict_grow_after
  %iter12_current.0991.int = phi i32 [ 0, %entry ], [ %iter_next.int, %dict_grow_after ]
  %dict_capacities.sroa.0.0990 = phi i32 [ 8, %entry ], [ %dict_capacities.sroa.0.1, %dict_grow_after ]
  %dict_value_tags.sroa.0.0989 = phi ptr [ %dict_value_tags_alloc, %entry ], [ %dict_value_tags.sroa.0.1, %dict_grow_after ]
  %dict_key_tags.sroa.0.0988 = phi ptr [ %dict_key_tags_alloc, %entry ], [ %dict_key_tags.sroa.0.1, %dict_grow_after ]
  %indvar.conv = uitofp nneg i32 %iter12_current.0991.int to double
  %iter_next.int = add nuw nsw i32 %iter12_current.0991.int, 1
  %0 = add nuw i32 %iter12_current.0991.int, 1
  %fadd = uitofp i32 %0 to double
  %dict_len = load i32, ptr %dict_lengths, align 4
  %dict_find_result = alloca i32, align 4
  store i32 -1, ptr %dict_find_result, align 4
  %dict_find_keep_going985.not = icmp eq i32 %dict_len, 0
  br i1 %dict_find_keep_going985.not, label %dict_find_after, label %dict_find_body.lr.ph

dict_find_body.lr.ph:                             ; preds = %for12_yield
  %dict_find_result.promoted = load i32, ptr %dict_find_result, align 4
  %dict_key_values_base = load ptr, ptr %dict_key_values, align 8
  br label %dict_find_body

dict_find_body:                                   ; preds = %dict_find_body.lr.ph, %dict_find_body
  %dict_find_next983987 = phi i32 [ 0, %dict_find_body.lr.ph ], [ %dict_find_next, %dict_find_body ]
  %dict_find_next_result984986 = phi i32 [ %dict_find_result.promoted, %dict_find_body.lr.ph ], [ %dict_find_next_result, %dict_find_body ]
  %dict_find_not_found_yet = icmp eq i32 %dict_find_next_result984986, -1
  %1 = sext i32 %dict_find_next983987 to i64
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i64 %1
  %dict_key_value = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags.sroa.0.0988, i64 %1
  %dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %value_tag_eq = icmp eq i32 %dict_key_tag, 0
  %value_eq = fcmp oeq double %dict_key_value, %indvar.conv
  %runtime_eq = and i1 %value_eq, %value_tag_eq
  %dict_find_should_store = and i1 %dict_find_not_found_yet, %runtime_eq
  %dict_find_next_result = select i1 %dict_find_should_store, i32 %dict_find_next983987, i32 %dict_find_next_result984986
  store i32 %dict_find_next_result, ptr %dict_find_result, align 4
  %dict_find_next = add nuw i32 %dict_find_next983987, 1
  %dict_find_keep_going = icmp ult i32 %dict_find_next, %dict_len
  br i1 %dict_find_keep_going, label %dict_find_body, label %dict_find_after

dict_find_after:                                  ; preds = %dict_find_body, %for12_yield
  %dict_find_result107 = load i32, ptr %dict_find_result, align 4
  %dict_not_found = icmp eq i32 %dict_find_result107, -1
  %dict_needs_growth.not = icmp ult i32 %dict_len, %dict_capacities.sroa.0.0990
  br i1 %dict_needs_growth.not, label %dict_grow_after, label %dict_grow

dict_grow:                                        ; preds = %dict_find_after
  %dict_capacity_doubled = shl i32 %dict_capacities.sroa.0.0990, 1
  %dict_value_bytes = shl i32 %dict_capacities.sroa.0.0990, 4
  %dict_tag_bytes = shl i32 %dict_capacities.sroa.0.0990, 3
  %dict_key_values113 = load ptr, ptr %dict_key_values, align 8
  %dict_key_values114 = tail call ptr @realloc(ptr %dict_key_values113, i32 %dict_value_bytes)
  store ptr %dict_key_values114, ptr %dict_key_values, align 8
  %dict_key_tags116 = tail call ptr @realloc(ptr %dict_key_tags.sroa.0.0988, i32 %dict_tag_bytes)
  %dict_values117 = load ptr, ptr %dict_values, align 8
  %dict_values118 = tail call ptr @realloc(ptr %dict_values117, i32 %dict_value_bytes)
  store ptr %dict_values118, ptr %dict_values, align 8
  %dict_value_tags120 = tail call ptr @realloc(ptr %dict_value_tags.sroa.0.0989, i32 %dict_tag_bytes)
  br label %dict_grow_after

dict_grow_after:                                  ; preds = %dict_grow, %dict_find_after
  %dict_key_tags.sroa.0.1 = phi ptr [ %dict_key_tags.sroa.0.0988, %dict_find_after ], [ %dict_key_tags116, %dict_grow ]
  %dict_value_tags.sroa.0.1 = phi ptr [ %dict_value_tags.sroa.0.0989, %dict_find_after ], [ %dict_value_tags120, %dict_grow ]
  %dict_capacities.sroa.0.1 = phi i32 [ %dict_capacities.sroa.0.0990, %dict_find_after ], [ %dict_capacity_doubled, %dict_grow ]
  %dict_store_index = select i1 %dict_not_found, i32 %dict_len, i32 %dict_find_result107
  %dict_key_values_base122 = load ptr, ptr %dict_key_values, align 8
  %2 = sext i32 %dict_store_index to i64
  %dict_key_value_ptr123 = getelementptr inbounds double, ptr %dict_key_values_base122, i64 %2
  store double %indvar.conv, ptr %dict_key_value_ptr123, align 8
  %dict_key_tag_ptr126 = getelementptr inbounds i32, ptr %dict_key_tags.sroa.0.1, i64 %2
  store i32 0, ptr %dict_key_tag_ptr126, align 4
  %dict_values_base = load ptr, ptr %dict_values, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i64 %2
  store double %fadd, ptr %dict_value_ptr, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags.sroa.0.1, i64 %2
  store i32 0, ptr %dict_value_tag_ptr, align 4
  %dict_len_inc = zext i1 %dict_not_found to i32
  %dict_next_len = add i32 %dict_len, %dict_len_inc
  store i32 %dict_next_len, ptr %dict_lengths, align 4
  %iter_has_next = icmp samesign ult i32 %iter12_current.0991.int, 24
  br i1 %iter_has_next, label %for12_yield, label %b30

dict_find_body223:                                ; preds = %dict_find_body223.lr.ph, %dict_find_body223
  %dict_find_next244992996 = phi i32 [ 0, %dict_find_body223.lr.ph ], [ %dict_find_next244, %dict_find_body223 ]
  %dict_find_next_result242993995 = phi i32 [ %dict_find_result221.promoted, %dict_find_body223.lr.ph ], [ %dict_find_next_result242, %dict_find_body223 ]
  %dict_find_not_found_yet229 = icmp eq i32 %dict_find_next_result242993995, -1
  %3 = sext i32 %dict_find_next244992996 to i64
  %dict_key_value_ptr232 = getelementptr inbounds double, ptr %dict_key_values_base231, i64 %3
  %dict_key_value233 = load double, ptr %dict_key_value_ptr232, align 8
  %dict_key_tag_ptr236 = getelementptr inbounds i32, ptr %dict_key_tags.sroa.0.1, i64 %3
  %dict_key_tag237 = load i32, ptr %dict_key_tag_ptr236, align 4
  %value_tag_eq238 = icmp eq i32 %dict_key_tag237, 0
  %value_eq239 = fcmp oeq double %dict_key_value233, 0.000000e+00
  %runtime_eq240 = and i1 %value_eq239, %value_tag_eq238
  %dict_find_should_store241 = and i1 %dict_find_not_found_yet229, %runtime_eq240
  %dict_find_next_result242 = select i1 %dict_find_should_store241, i32 %dict_find_next244992996, i32 %dict_find_next_result242993995
  store i32 %dict_find_next_result242, ptr %dict_find_result221, align 4
  %dict_find_next244 = add nuw i32 %dict_find_next244992996, 1
  %dict_find_keep_going226 = icmp ult i32 %dict_find_next244, %dict_len142
  br i1 %dict_find_keep_going226, label %dict_find_body223, label %dict_find_after224

dict_find_after224:                               ; preds = %dict_find_body223, %b30
  %dict_find_result245 = load i32, ptr %dict_find_result221, align 4
  %dict_values_base247 = load ptr, ptr %dict_values, align 8
  %4 = sext i32 %dict_find_result245 to i64
  %dict_value_ptr248 = getelementptr inbounds double, ptr %dict_values_base247, i64 %4
  %dict_value_tag_ptr251 = getelementptr inbounds i32, ptr %dict_value_tags.sroa.0.1, i64 %4
  %dict_value = load double, ptr %dict_value_ptr248, align 8
  %dict_value_tag = load i32, ptr %dict_value_tag_ptr251, align 4
  switch i32 %dict_value_tag, label %print_number266 [
    i32 1, label %print_bool262
    i32 5, label %print_list264
    i32 6, label %print_dict265
    i32 4, label %print_after267
  ]

print_bool262:                                    ; preds = %dict_find_after224
  %bool_true275 = fcmp ueq double %dict_value, 0.000000e+00
  br i1 %bool_true275, label %print_false277, label %print_true276

print_list264:                                    ; preds = %dict_find_after224
  %putchar951 = tail call i32 @putchar(i32 91)
  %list_len_id283 = fptoui double %dict_value to i32
  %5 = sext i32 %list_len_id283 to i64
  %list_length_ptr284 = getelementptr inbounds [16 x i32], ptr %list_lengths, i64 0, i64 %5
  %list_len285 = load i32, ptr %list_length_ptr284, align 4
  %print_list_keep_going291999.not = icmp eq i32 %list_len285, 0
  br i1 %print_list_keep_going291999.not, label %print_list_after289, label %print_list_body288.lr.ph

print_list_body288.lr.ph:                         ; preds = %print_list264
  %list_value_base_slot298 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i64 0, i64 %5
  %list_value_base299.peel = load ptr, ptr %list_value_base_slot298, align 8
  %list_value304.peel = load double, ptr %list_value_base299.peel, align 8
  %print_inline_number_call306.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value304.peel)
  %print_list_keep_going291.peel.not = icmp eq i32 %list_len285, 1
  br i1 %print_list_keep_going291.peel.not, label %print_list_after289, label %print_list_body288

print_dict265:                                    ; preds = %dict_find_after224
  %putchar = tail call i32 @putchar(i32 123)
  %dict_len_id311 = fptoui double %dict_value to i32
  %6 = sext i32 %dict_len_id311 to i64
  %dict_length_ptr312 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i64 0, i64 %6
  %dict_len313 = load i32, ptr %dict_length_ptr312, align 4
  %print_dict_keep_going320997.not = icmp eq i32 %dict_len313, 0
  br i1 %print_dict_keep_going320997.not, label %print_dict_after318, label %print_dict_body317.lr.ph

print_dict_body317.lr.ph:                         ; preds = %print_dict265
  %dict_key_values_slot326 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i64 0, i64 %6
  %dict_values_slot334 = getelementptr inbounds [16 x ptr], ptr %dict_values, i64 0, i64 %6
  %dict_key_values_base327.peel = load ptr, ptr %dict_key_values_slot326, align 8
  %print_dict_key329.peel = load double, ptr %dict_key_values_base327.peel, align 8
  %dict_values_base335.peel = load ptr, ptr %dict_values_slot334, align 8
  %print_dict_value337.peel = load double, ptr %dict_values_base335.peel, align 8
  %print_inline_number_call342.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key329.peel)
  %print_dict_colon343.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call344.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value337.peel)
  %print_dict_keep_going320.peel.not = icmp eq i32 %dict_len313, 1
  br i1 %print_dict_keep_going320.peel.not, label %print_dict_after318, label %print_dict_body317

print_number266:                                  ; preds = %dict_find_after224
  %print_number_call348 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value)
  br label %print_after267

print_after267:                                   ; preds = %dict_find_after224, %print_number266, %print_dict_after318, %print_list_after289, %print_false277, %print_true276
  %dict_find_result386 = alloca i32, align 4
  store i32 -1, ptr %dict_find_result386, align 4
  %dict_find_keep_going3911003.not = icmp eq i32 %dict_len142, 0
  br i1 %dict_find_keep_going3911003.not, label %dict_find_after389, label %dict_find_body388.lr.ph

dict_find_body388.lr.ph:                          ; preds = %print_after267
  %dict_find_result386.promoted = load i32, ptr %dict_find_result386, align 4
  %dict_key_values_base396 = load ptr, ptr %dict_key_values, align 8
  br label %dict_find_body388

print_true276:                                    ; preds = %print_bool262
  %puts955 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after267

print_false277:                                   ; preds = %print_bool262
  %puts954 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after267

print_list_body288:                               ; preds = %print_list_body288.lr.ph, %print_list_body288
  %storemerge9521000 = phi i32 [ %print_list_next308, %print_list_body288 ], [ 1, %print_list_body288.lr.ph ]
  %print_list_comma_call296 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base299 = load ptr, ptr %list_value_base_slot298, align 8
  %7 = sext i32 %storemerge9521000 to i64
  %list_value_ptr300 = getelementptr inbounds double, ptr %list_value_base299, i64 %7
  %list_value304 = load double, ptr %list_value_ptr300, align 8
  %print_inline_number_call306 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value304)
  %print_list_next308 = add nuw i32 %storemerge9521000, 1
  %print_list_keep_going291 = icmp ult i32 %print_list_next308, %list_len285
  br i1 %print_list_keep_going291, label %print_list_body288, label %print_list_after289, !llvm.loop !0

print_list_after289:                              ; preds = %print_list_body288, %print_list_body288.lr.ph, %print_list264
  %puts953 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after267

print_dict_body317:                               ; preds = %print_dict_body317.lr.ph, %print_dict_body317
  %storemerge998 = phi i32 [ %print_dict_next346, %print_dict_body317 ], [ 1, %print_dict_body317.lr.ph ]
  %print_dict_comma_call325 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base327 = load ptr, ptr %dict_key_values_slot326, align 8
  %8 = sext i32 %storemerge998 to i64
  %dict_key_value_ptr328 = getelementptr inbounds double, ptr %dict_key_values_base327, i64 %8
  %print_dict_key329 = load double, ptr %dict_key_value_ptr328, align 8
  %dict_values_base335 = load ptr, ptr %dict_values_slot334, align 8
  %dict_value_ptr336 = getelementptr inbounds double, ptr %dict_values_base335, i64 %8
  %print_dict_value337 = load double, ptr %dict_value_ptr336, align 8
  %print_inline_number_call342 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key329)
  %print_dict_colon343 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call344 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value337)
  %print_dict_next346 = add nuw i32 %storemerge998, 1
  %print_dict_keep_going320 = icmp ult i32 %print_dict_next346, %dict_len313
  br i1 %print_dict_keep_going320, label %print_dict_body317, label %print_dict_after318, !llvm.loop !2

print_dict_after318:                              ; preds = %print_dict_body317, %print_dict_body317.lr.ph, %print_dict265
  %puts = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after267

dict_find_body388:                                ; preds = %dict_find_body388.lr.ph, %dict_find_body388
  %dict_find_next40910011005 = phi i32 [ 0, %dict_find_body388.lr.ph ], [ %dict_find_next409, %dict_find_body388 ]
  %dict_find_next_result40710021004 = phi i32 [ %dict_find_result386.promoted, %dict_find_body388.lr.ph ], [ %dict_find_next_result407, %dict_find_body388 ]
  %dict_find_not_found_yet394 = icmp eq i32 %dict_find_next_result40710021004, -1
  %9 = sext i32 %dict_find_next40910011005 to i64
  %dict_key_value_ptr397 = getelementptr inbounds double, ptr %dict_key_values_base396, i64 %9
  %dict_key_value398 = load double, ptr %dict_key_value_ptr397, align 8
  %dict_key_tag_ptr401 = getelementptr inbounds i32, ptr %dict_key_tags.sroa.0.1, i64 %9
  %dict_key_tag402 = load i32, ptr %dict_key_tag_ptr401, align 4
  %value_tag_eq403 = icmp eq i32 %dict_key_tag402, 0
  %value_eq404 = fcmp oeq double %dict_key_value398, 7.000000e+00
  %runtime_eq405 = and i1 %value_eq404, %value_tag_eq403
  %dict_find_should_store406 = and i1 %dict_find_not_found_yet394, %runtime_eq405
  %dict_find_next_result407 = select i1 %dict_find_should_store406, i32 %dict_find_next40910011005, i32 %dict_find_next_result40710021004
  store i32 %dict_find_next_result407, ptr %dict_find_result386, align 4
  %dict_find_next409 = add nuw i32 %dict_find_next40910011005, 1
  %dict_find_keep_going391 = icmp ult i32 %dict_find_next409, %dict_len142
  br i1 %dict_find_keep_going391, label %dict_find_body388, label %dict_find_after389

dict_find_after389:                               ; preds = %dict_find_body388, %print_after267
  %dict_find_result410 = load i32, ptr %dict_find_result386, align 4
  %10 = sext i32 %dict_find_result410 to i64
  %dict_value_ptr413 = getelementptr inbounds double, ptr %dict_values_base247, i64 %10
  %dict_value_tag_ptr416 = getelementptr inbounds i32, ptr %dict_value_tags.sroa.0.1, i64 %10
  %dict_value417 = load double, ptr %dict_value_ptr413, align 8
  %dict_value_tag418 = load i32, ptr %dict_value_tag_ptr416, align 4
  switch i32 %dict_value_tag418, label %print_number433 [
    i32 1, label %print_bool429
    i32 5, label %print_list431
    i32 6, label %print_dict432
    i32 4, label %print_after434
  ]

print_bool429:                                    ; preds = %dict_find_after389
  %bool_true442 = fcmp ueq double %dict_value417, 0.000000e+00
  br i1 %bool_true442, label %print_false444, label %print_true443

print_list431:                                    ; preds = %dict_find_after389
  %putchar959 = tail call i32 @putchar(i32 91)
  %list_len_id450 = fptoui double %dict_value417 to i32
  %11 = sext i32 %list_len_id450 to i64
  %list_length_ptr451 = getelementptr inbounds [16 x i32], ptr %list_lengths, i64 0, i64 %11
  %list_len452 = load i32, ptr %list_length_ptr451, align 4
  %print_list_keep_going4581008.not = icmp eq i32 %list_len452, 0
  br i1 %print_list_keep_going4581008.not, label %print_list_after456, label %print_list_body455.lr.ph

print_list_body455.lr.ph:                         ; preds = %print_list431
  %list_value_base_slot465 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i64 0, i64 %11
  %list_value_base466.peel = load ptr, ptr %list_value_base_slot465, align 8
  %list_value471.peel = load double, ptr %list_value_base466.peel, align 8
  %print_inline_number_call473.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value471.peel)
  %print_list_keep_going458.peel.not = icmp eq i32 %list_len452, 1
  br i1 %print_list_keep_going458.peel.not, label %print_list_after456, label %print_list_body455

print_dict432:                                    ; preds = %dict_find_after389
  %putchar956 = tail call i32 @putchar(i32 123)
  %dict_len_id478 = fptoui double %dict_value417 to i32
  %12 = sext i32 %dict_len_id478 to i64
  %dict_length_ptr479 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i64 0, i64 %12
  %dict_len480 = load i32, ptr %dict_length_ptr479, align 4
  %print_dict_keep_going4871006.not = icmp eq i32 %dict_len480, 0
  br i1 %print_dict_keep_going4871006.not, label %print_dict_after485, label %print_dict_body484.lr.ph

print_dict_body484.lr.ph:                         ; preds = %print_dict432
  %dict_key_values_slot493 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i64 0, i64 %12
  %dict_values_slot501 = getelementptr inbounds [16 x ptr], ptr %dict_values, i64 0, i64 %12
  %dict_key_values_base494.peel = load ptr, ptr %dict_key_values_slot493, align 8
  %print_dict_key496.peel = load double, ptr %dict_key_values_base494.peel, align 8
  %dict_values_base502.peel = load ptr, ptr %dict_values_slot501, align 8
  %print_dict_value504.peel = load double, ptr %dict_values_base502.peel, align 8
  %print_inline_number_call509.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key496.peel)
  %print_dict_colon510.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call511.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value504.peel)
  %print_dict_keep_going487.peel.not = icmp eq i32 %dict_len480, 1
  br i1 %print_dict_keep_going487.peel.not, label %print_dict_after485, label %print_dict_body484

print_number433:                                  ; preds = %dict_find_after389
  %print_number_call515 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value417)
  br label %print_after434

print_after434:                                   ; preds = %dict_find_after389, %print_number433, %print_dict_after485, %print_list_after456, %print_false444, %print_true443
  %dict_find_result553 = alloca i32, align 4
  store i32 -1, ptr %dict_find_result553, align 4
  %dict_find_keep_going5581012.not = icmp eq i32 %dict_len142, 0
  br i1 %dict_find_keep_going5581012.not, label %dict_find_after556, label %dict_find_body555.lr.ph

dict_find_body555.lr.ph:                          ; preds = %print_after434
  %dict_find_result553.promoted = load i32, ptr %dict_find_result553, align 4
  %dict_key_values_base563 = load ptr, ptr %dict_key_values, align 8
  br label %dict_find_body555

print_true443:                                    ; preds = %print_bool429
  %puts963 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after434

print_false444:                                   ; preds = %print_bool429
  %puts962 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after434

print_list_body455:                               ; preds = %print_list_body455.lr.ph, %print_list_body455
  %storemerge9601009 = phi i32 [ %print_list_next475, %print_list_body455 ], [ 1, %print_list_body455.lr.ph ]
  %print_list_comma_call463 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base466 = load ptr, ptr %list_value_base_slot465, align 8
  %13 = sext i32 %storemerge9601009 to i64
  %list_value_ptr467 = getelementptr inbounds double, ptr %list_value_base466, i64 %13
  %list_value471 = load double, ptr %list_value_ptr467, align 8
  %print_inline_number_call473 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value471)
  %print_list_next475 = add nuw i32 %storemerge9601009, 1
  %print_list_keep_going458 = icmp ult i32 %print_list_next475, %list_len452
  br i1 %print_list_keep_going458, label %print_list_body455, label %print_list_after456, !llvm.loop !3

print_list_after456:                              ; preds = %print_list_body455, %print_list_body455.lr.ph, %print_list431
  %puts961 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after434

print_dict_body484:                               ; preds = %print_dict_body484.lr.ph, %print_dict_body484
  %storemerge9571007 = phi i32 [ %print_dict_next513, %print_dict_body484 ], [ 1, %print_dict_body484.lr.ph ]
  %print_dict_comma_call492 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base494 = load ptr, ptr %dict_key_values_slot493, align 8
  %14 = sext i32 %storemerge9571007 to i64
  %dict_key_value_ptr495 = getelementptr inbounds double, ptr %dict_key_values_base494, i64 %14
  %print_dict_key496 = load double, ptr %dict_key_value_ptr495, align 8
  %dict_values_base502 = load ptr, ptr %dict_values_slot501, align 8
  %dict_value_ptr503 = getelementptr inbounds double, ptr %dict_values_base502, i64 %14
  %print_dict_value504 = load double, ptr %dict_value_ptr503, align 8
  %print_inline_number_call509 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key496)
  %print_dict_colon510 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call511 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value504)
  %print_dict_next513 = add nuw i32 %storemerge9571007, 1
  %print_dict_keep_going487 = icmp ult i32 %print_dict_next513, %dict_len480
  br i1 %print_dict_keep_going487, label %print_dict_body484, label %print_dict_after485, !llvm.loop !4

print_dict_after485:                              ; preds = %print_dict_body484, %print_dict_body484.lr.ph, %print_dict432
  %puts958 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after434

dict_find_body555:                                ; preds = %dict_find_body555.lr.ph, %dict_find_body555
  %dict_find_next57610101014 = phi i32 [ 0, %dict_find_body555.lr.ph ], [ %dict_find_next576, %dict_find_body555 ]
  %dict_find_next_result57410111013 = phi i32 [ %dict_find_result553.promoted, %dict_find_body555.lr.ph ], [ %dict_find_next_result574, %dict_find_body555 ]
  %dict_find_not_found_yet561 = icmp eq i32 %dict_find_next_result57410111013, -1
  %15 = sext i32 %dict_find_next57610101014 to i64
  %dict_key_value_ptr564 = getelementptr inbounds double, ptr %dict_key_values_base563, i64 %15
  %dict_key_value565 = load double, ptr %dict_key_value_ptr564, align 8
  %dict_key_tag_ptr568 = getelementptr inbounds i32, ptr %dict_key_tags.sroa.0.1, i64 %15
  %dict_key_tag569 = load i32, ptr %dict_key_tag_ptr568, align 4
  %value_tag_eq570 = icmp eq i32 %dict_key_tag569, 0
  %value_eq571 = fcmp oeq double %dict_key_value565, 8.000000e+00
  %runtime_eq572 = and i1 %value_eq571, %value_tag_eq570
  %dict_find_should_store573 = and i1 %dict_find_not_found_yet561, %runtime_eq572
  %dict_find_next_result574 = select i1 %dict_find_should_store573, i32 %dict_find_next57610101014, i32 %dict_find_next_result57410111013
  store i32 %dict_find_next_result574, ptr %dict_find_result553, align 4
  %dict_find_next576 = add nuw i32 %dict_find_next57610101014, 1
  %dict_find_keep_going558 = icmp ult i32 %dict_find_next576, %dict_len142
  br i1 %dict_find_keep_going558, label %dict_find_body555, label %dict_find_after556

dict_find_after556:                               ; preds = %dict_find_body555, %print_after434
  %dict_find_result577 = load i32, ptr %dict_find_result553, align 4
  %16 = sext i32 %dict_find_result577 to i64
  %dict_value_ptr580 = getelementptr inbounds double, ptr %dict_values_base247, i64 %16
  %dict_value_tag_ptr583 = getelementptr inbounds i32, ptr %dict_value_tags.sroa.0.1, i64 %16
  %dict_value584 = load double, ptr %dict_value_ptr580, align 8
  %dict_value_tag585 = load i32, ptr %dict_value_tag_ptr583, align 4
  switch i32 %dict_value_tag585, label %print_number600 [
    i32 1, label %print_bool596
    i32 5, label %print_list598
    i32 6, label %print_dict599
    i32 4, label %print_after601
  ]

print_bool596:                                    ; preds = %dict_find_after556
  %bool_true609 = fcmp ueq double %dict_value584, 0.000000e+00
  br i1 %bool_true609, label %print_false611, label %print_true610

print_list598:                                    ; preds = %dict_find_after556
  %putchar967 = tail call i32 @putchar(i32 91)
  %list_len_id617 = fptoui double %dict_value584 to i32
  %17 = sext i32 %list_len_id617 to i64
  %list_length_ptr618 = getelementptr inbounds [16 x i32], ptr %list_lengths, i64 0, i64 %17
  %list_len619 = load i32, ptr %list_length_ptr618, align 4
  %print_list_keep_going6251017.not = icmp eq i32 %list_len619, 0
  br i1 %print_list_keep_going6251017.not, label %print_list_after623, label %print_list_body622.lr.ph

print_list_body622.lr.ph:                         ; preds = %print_list598
  %list_value_base_slot632 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i64 0, i64 %17
  %list_value_base633.peel = load ptr, ptr %list_value_base_slot632, align 8
  %list_value638.peel = load double, ptr %list_value_base633.peel, align 8
  %print_inline_number_call640.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value638.peel)
  %print_list_keep_going625.peel.not = icmp eq i32 %list_len619, 1
  br i1 %print_list_keep_going625.peel.not, label %print_list_after623, label %print_list_body622

print_dict599:                                    ; preds = %dict_find_after556
  %putchar964 = tail call i32 @putchar(i32 123)
  %dict_len_id645 = fptoui double %dict_value584 to i32
  %18 = sext i32 %dict_len_id645 to i64
  %dict_length_ptr646 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i64 0, i64 %18
  %dict_len647 = load i32, ptr %dict_length_ptr646, align 4
  %print_dict_keep_going6541015.not = icmp eq i32 %dict_len647, 0
  br i1 %print_dict_keep_going6541015.not, label %print_dict_after652, label %print_dict_body651.lr.ph

print_dict_body651.lr.ph:                         ; preds = %print_dict599
  %dict_key_values_slot660 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i64 0, i64 %18
  %dict_values_slot668 = getelementptr inbounds [16 x ptr], ptr %dict_values, i64 0, i64 %18
  %dict_key_values_base661.peel = load ptr, ptr %dict_key_values_slot660, align 8
  %print_dict_key663.peel = load double, ptr %dict_key_values_base661.peel, align 8
  %dict_values_base669.peel = load ptr, ptr %dict_values_slot668, align 8
  %print_dict_value671.peel = load double, ptr %dict_values_base669.peel, align 8
  %print_inline_number_call676.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key663.peel)
  %print_dict_colon677.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call678.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value671.peel)
  %print_dict_keep_going654.peel.not = icmp eq i32 %dict_len647, 1
  br i1 %print_dict_keep_going654.peel.not, label %print_dict_after652, label %print_dict_body651

print_number600:                                  ; preds = %dict_find_after556
  %print_number_call682 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value584)
  br label %print_after601

print_after601:                                   ; preds = %dict_find_after556, %print_number600, %print_dict_after652, %print_list_after623, %print_false611, %print_true610
  %dict_find_result720 = alloca i32, align 4
  store i32 -1, ptr %dict_find_result720, align 4
  %dict_find_keep_going7251021.not = icmp eq i32 %dict_len142, 0
  br i1 %dict_find_keep_going7251021.not, label %dict_find_after723, label %dict_find_body722.lr.ph

dict_find_body722.lr.ph:                          ; preds = %print_after601
  %dict_find_result720.promoted = load i32, ptr %dict_find_result720, align 4
  %dict_key_values_base730 = load ptr, ptr %dict_key_values, align 8
  br label %dict_find_body722

print_true610:                                    ; preds = %print_bool596
  %puts971 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after601

print_false611:                                   ; preds = %print_bool596
  %puts970 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after601

print_list_body622:                               ; preds = %print_list_body622.lr.ph, %print_list_body622
  %storemerge9681018 = phi i32 [ %print_list_next642, %print_list_body622 ], [ 1, %print_list_body622.lr.ph ]
  %print_list_comma_call630 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base633 = load ptr, ptr %list_value_base_slot632, align 8
  %19 = sext i32 %storemerge9681018 to i64
  %list_value_ptr634 = getelementptr inbounds double, ptr %list_value_base633, i64 %19
  %list_value638 = load double, ptr %list_value_ptr634, align 8
  %print_inline_number_call640 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value638)
  %print_list_next642 = add nuw i32 %storemerge9681018, 1
  %print_list_keep_going625 = icmp ult i32 %print_list_next642, %list_len619
  br i1 %print_list_keep_going625, label %print_list_body622, label %print_list_after623, !llvm.loop !5

print_list_after623:                              ; preds = %print_list_body622, %print_list_body622.lr.ph, %print_list598
  %puts969 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after601

print_dict_body651:                               ; preds = %print_dict_body651.lr.ph, %print_dict_body651
  %storemerge9651016 = phi i32 [ %print_dict_next680, %print_dict_body651 ], [ 1, %print_dict_body651.lr.ph ]
  %print_dict_comma_call659 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base661 = load ptr, ptr %dict_key_values_slot660, align 8
  %20 = sext i32 %storemerge9651016 to i64
  %dict_key_value_ptr662 = getelementptr inbounds double, ptr %dict_key_values_base661, i64 %20
  %print_dict_key663 = load double, ptr %dict_key_value_ptr662, align 8
  %dict_values_base669 = load ptr, ptr %dict_values_slot668, align 8
  %dict_value_ptr670 = getelementptr inbounds double, ptr %dict_values_base669, i64 %20
  %print_dict_value671 = load double, ptr %dict_value_ptr670, align 8
  %print_inline_number_call676 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key663)
  %print_dict_colon677 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call678 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value671)
  %print_dict_next680 = add nuw i32 %storemerge9651016, 1
  %print_dict_keep_going654 = icmp ult i32 %print_dict_next680, %dict_len647
  br i1 %print_dict_keep_going654, label %print_dict_body651, label %print_dict_after652, !llvm.loop !6

print_dict_after652:                              ; preds = %print_dict_body651, %print_dict_body651.lr.ph, %print_dict599
  %puts966 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after601

dict_find_body722:                                ; preds = %dict_find_body722.lr.ph, %dict_find_body722
  %dict_find_next74310191023 = phi i32 [ 0, %dict_find_body722.lr.ph ], [ %dict_find_next743, %dict_find_body722 ]
  %dict_find_next_result74110201022 = phi i32 [ %dict_find_result720.promoted, %dict_find_body722.lr.ph ], [ %dict_find_next_result741, %dict_find_body722 ]
  %dict_find_not_found_yet728 = icmp eq i32 %dict_find_next_result74110201022, -1
  %21 = sext i32 %dict_find_next74310191023 to i64
  %dict_key_value_ptr731 = getelementptr inbounds double, ptr %dict_key_values_base730, i64 %21
  %dict_key_value732 = load double, ptr %dict_key_value_ptr731, align 8
  %dict_key_tag_ptr735 = getelementptr inbounds i32, ptr %dict_key_tags.sroa.0.1, i64 %21
  %dict_key_tag736 = load i32, ptr %dict_key_tag_ptr735, align 4
  %value_tag_eq737 = icmp eq i32 %dict_key_tag736, 0
  %value_eq738 = fcmp oeq double %dict_key_value732, 2.400000e+01
  %runtime_eq739 = and i1 %value_eq738, %value_tag_eq737
  %dict_find_should_store740 = and i1 %dict_find_not_found_yet728, %runtime_eq739
  %dict_find_next_result741 = select i1 %dict_find_should_store740, i32 %dict_find_next74310191023, i32 %dict_find_next_result74110201022
  store i32 %dict_find_next_result741, ptr %dict_find_result720, align 4
  %dict_find_next743 = add nuw i32 %dict_find_next74310191023, 1
  %dict_find_keep_going725 = icmp ult i32 %dict_find_next743, %dict_len142
  br i1 %dict_find_keep_going725, label %dict_find_body722, label %dict_find_after723

dict_find_after723:                               ; preds = %dict_find_body722, %print_after601
  %dict_find_result744 = load i32, ptr %dict_find_result720, align 4
  %22 = sext i32 %dict_find_result744 to i64
  %dict_value_ptr747 = getelementptr inbounds double, ptr %dict_values_base247, i64 %22
  %dict_value_tag_ptr750 = getelementptr inbounds i32, ptr %dict_value_tags.sroa.0.1, i64 %22
  %dict_value751 = load double, ptr %dict_value_ptr747, align 8
  %dict_value_tag752 = load i32, ptr %dict_value_tag_ptr750, align 4
  switch i32 %dict_value_tag752, label %print_number767 [
    i32 1, label %print_bool763
    i32 5, label %print_list765
    i32 6, label %print_dict766
    i32 4, label %print_after768
  ]

print_bool763:                                    ; preds = %dict_find_after723
  %bool_true776 = fcmp ueq double %dict_value751, 0.000000e+00
  br i1 %bool_true776, label %print_false778, label %print_true777

print_list765:                                    ; preds = %dict_find_after723
  %putchar975 = tail call i32 @putchar(i32 91)
  %list_len_id784 = fptoui double %dict_value751 to i32
  %23 = sext i32 %list_len_id784 to i64
  %list_length_ptr785 = getelementptr inbounds [16 x i32], ptr %list_lengths, i64 0, i64 %23
  %list_len786 = load i32, ptr %list_length_ptr785, align 4
  %print_list_keep_going7921026.not = icmp eq i32 %list_len786, 0
  br i1 %print_list_keep_going7921026.not, label %print_list_after790, label %print_list_body789.lr.ph

print_list_body789.lr.ph:                         ; preds = %print_list765
  %list_value_base_slot799 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i64 0, i64 %23
  %list_value_base800.peel = load ptr, ptr %list_value_base_slot799, align 8
  %list_value805.peel = load double, ptr %list_value_base800.peel, align 8
  %print_inline_number_call807.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value805.peel)
  %print_list_keep_going792.peel.not = icmp eq i32 %list_len786, 1
  br i1 %print_list_keep_going792.peel.not, label %print_list_after790, label %print_list_body789

print_dict766:                                    ; preds = %dict_find_after723
  %putchar972 = tail call i32 @putchar(i32 123)
  %dict_len_id812 = fptoui double %dict_value751 to i32
  %24 = sext i32 %dict_len_id812 to i64
  %dict_length_ptr813 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i64 0, i64 %24
  %dict_len814 = load i32, ptr %dict_length_ptr813, align 4
  %print_dict_keep_going8211024.not = icmp eq i32 %dict_len814, 0
  br i1 %print_dict_keep_going8211024.not, label %print_dict_after819, label %print_dict_body818.lr.ph

print_dict_body818.lr.ph:                         ; preds = %print_dict766
  %dict_key_values_slot827 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i64 0, i64 %24
  %dict_values_slot835 = getelementptr inbounds [16 x ptr], ptr %dict_values, i64 0, i64 %24
  %dict_key_values_base828.peel = load ptr, ptr %dict_key_values_slot827, align 8
  %print_dict_key830.peel = load double, ptr %dict_key_values_base828.peel, align 8
  %dict_values_base836.peel = load ptr, ptr %dict_values_slot835, align 8
  %print_dict_value838.peel = load double, ptr %dict_values_base836.peel, align 8
  %print_inline_number_call843.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key830.peel)
  %print_dict_colon844.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call845.peel = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value838.peel)
  %print_dict_keep_going821.peel.not = icmp eq i32 %dict_len814, 1
  br i1 %print_dict_keep_going821.peel.not, label %print_dict_after819, label %print_dict_body818

print_number767:                                  ; preds = %dict_find_after723
  %print_number_call849 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.54, double %dict_value751)
  br label %print_after768

print_after768:                                   ; preds = %dict_find_after723, %print_number767, %print_dict_after819, %print_list_after790, %print_false778, %print_true777
  %dict_free_i = alloca i32, align 4
  store i32 0, ptr %dict_free_i, align 4
  br label %dict_free_body

print_true777:                                    ; preds = %print_bool763
  %puts979 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.69)
  br label %print_after768

print_false778:                                   ; preds = %print_bool763
  %puts978 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.68)
  br label %print_after768

print_list_body789:                               ; preds = %print_list_body789.lr.ph, %print_list_body789
  %storemerge9761027 = phi i32 [ %print_list_next809, %print_list_body789 ], [ 1, %print_list_body789.lr.ph ]
  %print_list_comma_call797 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %list_value_base800 = load ptr, ptr %list_value_base_slot799, align 8
  %25 = sext i32 %storemerge9761027 to i64
  %list_value_ptr801 = getelementptr inbounds double, ptr %list_value_base800, i64 %25
  %list_value805 = load double, ptr %list_value_ptr801, align 8
  %print_inline_number_call807 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %list_value805)
  %print_list_next809 = add nuw i32 %storemerge9761027, 1
  %print_list_keep_going792 = icmp ult i32 %print_list_next809, %list_len786
  br i1 %print_list_keep_going792, label %print_list_body789, label %print_list_after790, !llvm.loop !7

print_list_after790:                              ; preds = %print_list_body789, %print_list_body789.lr.ph, %print_list765
  %puts977 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.67)
  br label %print_after768

print_dict_body818:                               ; preds = %print_dict_body818.lr.ph, %print_dict_body818
  %storemerge9731025 = phi i32 [ %print_dict_next847, %print_dict_body818 ], [ 1, %print_dict_body818.lr.ph ]
  %print_dict_comma_call826 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.49)
  %dict_key_values_base828 = load ptr, ptr %dict_key_values_slot827, align 8
  %26 = sext i32 %storemerge9731025 to i64
  %dict_key_value_ptr829 = getelementptr inbounds double, ptr %dict_key_values_base828, i64 %26
  %print_dict_key830 = load double, ptr %dict_key_value_ptr829, align 8
  %dict_values_base836 = load ptr, ptr %dict_values_slot835, align 8
  %dict_value_ptr837 = getelementptr inbounds double, ptr %dict_values_base836, i64 %26
  %print_dict_value838 = load double, ptr %dict_value_ptr837, align 8
  %print_inline_number_call843 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_key830)
  %print_dict_colon844 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.51)
  %print_inline_number_call845 = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.52, double %print_dict_value838)
  %print_dict_next847 = add nuw i32 %storemerge9731025, 1
  %print_dict_keep_going821 = icmp ult i32 %print_dict_next847, %dict_len814
  br i1 %print_dict_keep_going821, label %print_dict_body818, label %print_dict_after819, !llvm.loop !8

print_dict_after819:                              ; preds = %print_dict_body818, %print_dict_body818.lr.ph, %print_dict766
  %puts974 = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.66)
  br label %print_after768

dict_free_body:                                   ; preds = %print_after768, %dict_free_body
  %dict_key_values_base877 = load ptr, ptr %dict_key_values, align 8
  %dict_values_base881 = load ptr, ptr %dict_values, align 8
  tail call void @free(ptr %dict_key_values_base877)
  tail call void @free(ptr %dict_key_tags.sroa.0.1)
  tail call void @free(ptr %dict_values_base881)
  tail call void @free(ptr %dict_value_tags.sroa.0.1)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  %dict_free_keep_going = icmp eq i32 %dict_free_next, 0
  br i1 %dict_free_keep_going, label %dict_free_body, label %dict_free_after

dict_free_after:                                  ; preds = %dict_free_body
  ret void
}

define noundef i32 @main() local_unnamed_addr {
entry:
  tail call fastcc void @py_main()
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
