; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_dict_key_values = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_dict_key_tags = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_dict_values = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_dict_value_tags = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_dict_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_dict_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_dict_id = internal unnamed_addr global i32 0
@dict_comma.73 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.75 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.76 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.78 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.93 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.94 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.95 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.96 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.97 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %dict_id.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id.i = add i32 %dict_id.i, 1
  store i32 %next_dict_id.i, ptr @pyib_next_dict_id, align 4
  %0 = sext i32 %dict_id.i to i64
  %dict_length_ptr.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %0
  store i32 0, ptr %dict_length_ptr.i, align 4
  %dict_capacity_ptr.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_capacities, i64 0, i64 %0
  store i32 8, ptr %dict_capacity_ptr.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %0
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %0
  store ptr %dict_key_tags_alloc.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %0
  store ptr %dict_values_alloc.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %0
  store ptr %dict_value_tags_alloc.i, ptr %dict_value_tags_slot.i, align 8
  br label %for22_yield.i

b46.i:                                            ; preds = %dict_grow_after.i
  %len_f64.i = uitofp i32 %dict_next_len.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.78, double %len_f64.i)
  %dict_len230.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going2371125.not.i = icmp eq i32 %dict_len230.i, 0
  br i1 %dict_find_keep_going2371125.not.i, label %dict_find_after235.i, label %dict_find_body234.lr.ph.i

dict_find_body234.lr.ph.i:                        ; preds = %b46.i
  %dict_key_values_base242.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base246.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter2 = and i32 %dict_len230.i, 1
  %1 = icmp eq i32 %dict_len230.i, 1
  br i1 %1, label %dict_find_after235.i.loopexit.unr-lcssa, label %dict_find_body234.lr.ph.i.new

dict_find_body234.lr.ph.i.new:                    ; preds = %dict_find_body234.lr.ph.i
  %unroll_iter5 = and i32 %dict_len230.i, -2
  br label %dict_find_body234.i

for22_yield.i:                                    ; preds = %dict_grow_after.i, %entry
  %iter22_current.01122.i = phi double [ 0.000000e+00, %entry ], [ %iter_next.i, %dict_grow_after.i ]
  %iter_next.i = fadd double %iter22_current.01122.i, 1.000000e+00
  %dict_len.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going1118.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going1118.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %for22_yield.i
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter = and i32 %dict_len.i, 1
  %2 = icmp eq i32 %dict_len.i, 1
  br i1 %2, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.lr.ph.i.new

dict_find_body.lr.ph.i.new:                       ; preds = %dict_find_body.lr.ph.i
  %unroll_iter = and i32 %dict_len.i, -2
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i.new
  %dict_find_next11161120.i = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result11171119.i = phi i32 [ -1, %dict_find_body.lr.ph.i.new ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %niter = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %niter.next.1, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result11171119.i, -1
  %3 = sext i32 %dict_find_next11161120.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %3
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %3
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, 0
  %value_eq.i = fcmp oeq double %dict_key_value.i, %iter22_current.01122.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next11161120.i, i32 %dict_find_next_result11171119.i
  %dict_find_next.i = or disjoint i32 %dict_find_next11161120.i, 1
  %dict_find_not_found_yet.i.1 = icmp eq i32 %dict_find_next_result.i, -1
  %4 = sext i32 %dict_find_next.i to i64
  %dict_key_value_ptr.i.1 = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %4
  %dict_key_value.i.1 = load double, ptr %dict_key_value_ptr.i.1, align 8
  %dict_key_tag_ptr.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %4
  %dict_key_tag.i.1 = load i32, ptr %dict_key_tag_ptr.i.1, align 4
  %value_tag_eq.i.1 = icmp eq i32 %dict_key_tag.i.1, 0
  %value_eq.i.1 = fcmp oeq double %dict_key_value.i.1, %iter22_current.01122.i
  %runtime_eq.i.1 = and i1 %value_eq.i.1, %value_tag_eq.i.1
  %dict_find_should_store.i.1 = and i1 %dict_find_not_found_yet.i.1, %runtime_eq.i.1
  %dict_find_next_result.i.1 = select i1 %dict_find_should_store.i.1, i32 %dict_find_next.i, i32 %dict_find_next_result.i
  %dict_find_next.i.1 = add nuw i32 %dict_find_next11161120.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i

dict_find_after.i.loopexit.unr-lcssa:             ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next_result.i.lcssa.ph = phi i32 [ undef, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %dict_find_next11161120.i.unr = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result11171119.i.unr = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after.i, label %dict_find_body.i.epil

dict_find_body.i.epil:                            ; preds = %dict_find_after.i.loopexit.unr-lcssa
  %dict_find_not_found_yet.i.epil = icmp eq i32 %dict_find_next_result11171119.i.unr, -1
  %5 = sext i32 %dict_find_next11161120.i.unr to i64
  %dict_key_value_ptr.i.epil = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %5
  %dict_key_value.i.epil = load double, ptr %dict_key_value_ptr.i.epil, align 8
  %dict_key_tag_ptr.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %5
  %dict_key_tag.i.epil = load i32, ptr %dict_key_tag_ptr.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %dict_key_tag.i.epil, 0
  %value_eq.i.epil = fcmp oeq double %dict_key_value.i.epil, %iter22_current.01122.i
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %dict_find_should_store.i.epil = and i1 %dict_find_not_found_yet.i.epil, %runtime_eq.i.epil
  %dict_find_next_result.i.epil = select i1 %dict_find_should_store.i.epil, i32 %dict_find_next11161120.i.unr, i32 %dict_find_next_result11171119.i.unr
  br label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i.epil, %dict_find_after.i.loopexit.unr-lcssa, %for22_yield.i
  %dict_find_next_result1117.lcssa.i = phi i32 [ -1, %for22_yield.i ], [ %dict_find_next_result.i.lcssa.ph, %dict_find_after.i.loopexit.unr-lcssa ], [ %dict_find_next_result.i.epil, %dict_find_body.i.epil ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result1117.lcssa.i, -1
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
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result1117.lcssa.i
  %dict_key_values_base117.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %6 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr118.i = getelementptr inbounds double, ptr %dict_key_values_base117.i, i64 %6
  store double %iter22_current.01122.i, ptr %dict_key_value_ptr118.i, align 8
  %dict_key_tags_base120.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr121.i = getelementptr inbounds i32, ptr %dict_key_tags_base120.i, i64 %6
  store i32 0, ptr %dict_key_tag_ptr121.i, align 4
  %dict_values_base.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %6
  store double %iter_next.i, ptr %dict_value_ptr.i, align 8
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %6
  store i32 0, ptr %dict_value_tag_ptr.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr.i, align 4
  %iter_has_next.i = fcmp olt double %iter_next.i, 2.500000e+01
  br i1 %iter_has_next.i, label %for22_yield.i, label %b46.i

dict_find_body234.i:                              ; preds = %dict_find_body234.i, %dict_find_body234.lr.ph.i.new
  %dict_find_next25511231127.i = phi i32 [ 0, %dict_find_body234.lr.ph.i.new ], [ %dict_find_next255.i.1, %dict_find_body234.i ]
  %dict_find_next_result25311241126.i = phi i32 [ -1, %dict_find_body234.lr.ph.i.new ], [ %dict_find_next_result253.i.1, %dict_find_body234.i ]
  %niter6 = phi i32 [ 0, %dict_find_body234.lr.ph.i.new ], [ %niter6.next.1, %dict_find_body234.i ]
  %dict_find_not_found_yet240.i = icmp eq i32 %dict_find_next_result25311241126.i, -1
  %7 = sext i32 %dict_find_next25511231127.i to i64
  %dict_key_value_ptr243.i = getelementptr inbounds double, ptr %dict_key_values_base242.i, i64 %7
  %dict_key_value244.i = load double, ptr %dict_key_value_ptr243.i, align 8
  %dict_key_tag_ptr247.i = getelementptr inbounds i32, ptr %dict_key_tags_base246.i, i64 %7
  %dict_key_tag248.i = load i32, ptr %dict_key_tag_ptr247.i, align 4
  %value_tag_eq249.i = icmp eq i32 %dict_key_tag248.i, 0
  %value_eq250.i = fcmp oeq double %dict_key_value244.i, 0.000000e+00
  %runtime_eq251.i = and i1 %value_eq250.i, %value_tag_eq249.i
  %dict_find_should_store252.i = and i1 %dict_find_not_found_yet240.i, %runtime_eq251.i
  %dict_find_next_result253.i = select i1 %dict_find_should_store252.i, i32 %dict_find_next25511231127.i, i32 %dict_find_next_result25311241126.i
  %dict_find_next255.i = or disjoint i32 %dict_find_next25511231127.i, 1
  %dict_find_not_found_yet240.i.1 = icmp eq i32 %dict_find_next_result253.i, -1
  %8 = sext i32 %dict_find_next255.i to i64
  %dict_key_value_ptr243.i.1 = getelementptr inbounds double, ptr %dict_key_values_base242.i, i64 %8
  %dict_key_value244.i.1 = load double, ptr %dict_key_value_ptr243.i.1, align 8
  %dict_key_tag_ptr247.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base246.i, i64 %8
  %dict_key_tag248.i.1 = load i32, ptr %dict_key_tag_ptr247.i.1, align 4
  %value_tag_eq249.i.1 = icmp eq i32 %dict_key_tag248.i.1, 0
  %value_eq250.i.1 = fcmp oeq double %dict_key_value244.i.1, 0.000000e+00
  %runtime_eq251.i.1 = and i1 %value_eq250.i.1, %value_tag_eq249.i.1
  %dict_find_should_store252.i.1 = and i1 %dict_find_not_found_yet240.i.1, %runtime_eq251.i.1
  %dict_find_next_result253.i.1 = select i1 %dict_find_should_store252.i.1, i32 %dict_find_next255.i, i32 %dict_find_next_result253.i
  %dict_find_next255.i.1 = add nuw i32 %dict_find_next25511231127.i, 2
  %niter6.next.1 = add i32 %niter6, 2
  %niter6.ncmp.1.not = icmp eq i32 %niter6.next.1, %unroll_iter5
  br i1 %niter6.ncmp.1.not, label %dict_find_after235.i.loopexit.unr-lcssa, label %dict_find_body234.i

dict_find_after235.i.loopexit.unr-lcssa:          ; preds = %dict_find_body234.i, %dict_find_body234.lr.ph.i
  %dict_find_next_result253.i.lcssa.ph = phi i32 [ undef, %dict_find_body234.lr.ph.i ], [ %dict_find_next_result253.i.1, %dict_find_body234.i ]
  %dict_find_next25511231127.i.unr = phi i32 [ 0, %dict_find_body234.lr.ph.i ], [ %dict_find_next255.i.1, %dict_find_body234.i ]
  %dict_find_next_result25311241126.i.unr = phi i32 [ -1, %dict_find_body234.lr.ph.i ], [ %dict_find_next_result253.i.1, %dict_find_body234.i ]
  %lcmp.mod3.not = icmp eq i32 %xtraiter2, 0
  br i1 %lcmp.mod3.not, label %dict_find_after235.i, label %dict_find_body234.i.epil

dict_find_body234.i.epil:                         ; preds = %dict_find_after235.i.loopexit.unr-lcssa
  %dict_find_not_found_yet240.i.epil = icmp eq i32 %dict_find_next_result25311241126.i.unr, -1
  %9 = sext i32 %dict_find_next25511231127.i.unr to i64
  %dict_key_value_ptr243.i.epil = getelementptr inbounds double, ptr %dict_key_values_base242.i, i64 %9
  %dict_key_value244.i.epil = load double, ptr %dict_key_value_ptr243.i.epil, align 8
  %dict_key_tag_ptr247.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base246.i, i64 %9
  %dict_key_tag248.i.epil = load i32, ptr %dict_key_tag_ptr247.i.epil, align 4
  %value_tag_eq249.i.epil = icmp eq i32 %dict_key_tag248.i.epil, 0
  %value_eq250.i.epil = fcmp oeq double %dict_key_value244.i.epil, 0.000000e+00
  %runtime_eq251.i.epil = and i1 %value_eq250.i.epil, %value_tag_eq249.i.epil
  %dict_find_should_store252.i.epil = and i1 %dict_find_not_found_yet240.i.epil, %runtime_eq251.i.epil
  %dict_find_next_result253.i.epil = select i1 %dict_find_should_store252.i.epil, i32 %dict_find_next25511231127.i.unr, i32 %dict_find_next_result25311241126.i.unr
  br label %dict_find_after235.i

dict_find_after235.i:                             ; preds = %dict_find_body234.i.epil, %dict_find_after235.i.loopexit.unr-lcssa, %b46.i
  %dict_find_next_result2531124.lcssa.i = phi i32 [ -1, %b46.i ], [ %dict_find_next_result253.i.lcssa.ph, %dict_find_after235.i.loopexit.unr-lcssa ], [ %dict_find_next_result253.i.epil, %dict_find_body234.i.epil ]
  %dict_values_base258.i = load ptr, ptr %dict_values_slot.i, align 8
  %10 = sext i32 %dict_find_next_result2531124.lcssa.i to i64
  %dict_value_ptr259.i = getelementptr inbounds double, ptr %dict_values_base258.i, i64 %10
  %dict_value_tags_base261.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr262.i = getelementptr inbounds i32, ptr %dict_value_tags_base261.i, i64 %10
  %dict_value.i = load double, ptr %dict_value_ptr259.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr262.i, align 4
  switch i32 %dict_value_tag.i, label %print_number278.i [
    i32 1, label %print_bool273.i
    i32 5, label %print_list275.i
    i32 7, label %print_tuple276.i
    i32 6, label %print_dict277.i
    i32 4, label %print_after279.i
  ]

print_bool273.i:                                  ; preds = %dict_find_after235.i
  %bool_true289.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true289.i, label %print_false291.i, label %print_true290.i

print_list275.i:                                  ; preds = %dict_find_after235.i
  %putchar1078.i = tail call i32 @putchar(i32 91)
  %puts1080.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.95)
  br label %print_after279.i

print_tuple276.i:                                 ; preds = %dict_find_after235.i
  %putchar1075.i = tail call i32 @putchar(i32 40)
  %puts1077.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.94)
  br label %print_after279.i

print_dict277.i:                                  ; preds = %dict_find_after235.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id357.i = fptoui double %dict_value.i to i32
  %11 = sext i32 %dict_len_id357.i to i64
  %dict_length_ptr358.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %11
  %dict_len359.i = load i32, ptr %dict_length_ptr358.i, align 4
  %print_dict_keep_going3661130.not.i = icmp eq i32 %dict_len359.i, 0
  br i1 %print_dict_keep_going3661130.not.i, label %print_dict_after364.i, label %print_dict_body363.lr.ph.i

print_dict_body363.lr.ph.i:                       ; preds = %print_dict277.i
  %dict_key_values_slot372.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %11
  %dict_values_slot380.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %11
  %dict_key_values_base373.peel.i = load ptr, ptr %dict_key_values_slot372.i, align 8
  %print_dict_key375.peel.i = load double, ptr %dict_key_values_base373.peel.i, align 8
  %dict_values_base381.peel.i = load ptr, ptr %dict_values_slot380.i, align 8
  %print_dict_value383.peel.i = load double, ptr %dict_values_base381.peel.i, align 8
  %print_inline_number_call388.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key375.peel.i)
  %print_dict_colon389.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call390.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value383.peel.i)
  %print_dict_keep_going366.peel.not.i = icmp eq i32 %dict_len359.i, 1
  br i1 %print_dict_keep_going366.peel.not.i, label %print_dict_after364.i, label %print_dict_body363.i

print_number278.i:                                ; preds = %dict_find_after235.i
  %print_number_call394.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.78, double %dict_value.i)
  br label %print_after279.i

print_after279.i:                                 ; preds = %print_dict_after364.i, %print_false291.i, %print_true290.i, %print_number278.i, %print_tuple276.i, %print_list275.i, %dict_find_after235.i
  %dict_len430.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going4371134.not.i = icmp eq i32 %dict_len430.i, 0
  br i1 %dict_find_keep_going4371134.not.i, label %dict_find_after435.i, label %dict_find_body434.lr.ph.i

dict_find_body434.lr.ph.i:                        ; preds = %print_after279.i
  %dict_key_values_base442.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base446.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter7 = and i32 %dict_len430.i, 1
  %12 = icmp eq i32 %dict_len430.i, 1
  br i1 %12, label %dict_find_after435.i.loopexit.unr-lcssa, label %dict_find_body434.lr.ph.i.new

dict_find_body434.lr.ph.i.new:                    ; preds = %dict_find_body434.lr.ph.i
  %unroll_iter10 = and i32 %dict_len430.i, -2
  br label %dict_find_body434.i

print_true290.i:                                  ; preds = %print_bool273.i
  %puts1082.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.97)
  br label %print_after279.i

print_false291.i:                                 ; preds = %print_bool273.i
  %puts1081.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.96)
  br label %print_after279.i

print_dict_body363.i:                             ; preds = %print_dict_body363.lr.ph.i, %print_dict_body363.i
  %storemerge1131.i = phi i32 [ %print_dict_next392.i, %print_dict_body363.i ], [ 1, %print_dict_body363.lr.ph.i ]
  %print_dict_comma_call371.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.73)
  %dict_key_values_base373.i = load ptr, ptr %dict_key_values_slot372.i, align 8
  %13 = sext i32 %storemerge1131.i to i64
  %dict_key_value_ptr374.i = getelementptr inbounds double, ptr %dict_key_values_base373.i, i64 %13
  %print_dict_key375.i = load double, ptr %dict_key_value_ptr374.i, align 8
  %dict_values_base381.i = load ptr, ptr %dict_values_slot380.i, align 8
  %dict_value_ptr382.i = getelementptr inbounds double, ptr %dict_values_base381.i, i64 %13
  %print_dict_value383.i = load double, ptr %dict_value_ptr382.i, align 8
  %print_inline_number_call388.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key375.i)
  %print_dict_colon389.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call390.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value383.i)
  %print_dict_next392.i = add nuw i32 %storemerge1131.i, 1
  %print_dict_keep_going366.i = icmp ult i32 %print_dict_next392.i, %dict_len359.i
  br i1 %print_dict_keep_going366.i, label %print_dict_body363.i, label %print_dict_after364.i, !llvm.loop !0

print_dict_after364.i:                            ; preds = %print_dict_body363.i, %print_dict_body363.lr.ph.i, %print_dict277.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.93)
  br label %print_after279.i

dict_find_body434.i:                              ; preds = %dict_find_body434.i, %dict_find_body434.lr.ph.i.new
  %dict_find_next45511321136.i = phi i32 [ 0, %dict_find_body434.lr.ph.i.new ], [ %dict_find_next455.i.1, %dict_find_body434.i ]
  %dict_find_next_result45311331135.i = phi i32 [ -1, %dict_find_body434.lr.ph.i.new ], [ %dict_find_next_result453.i.1, %dict_find_body434.i ]
  %niter11 = phi i32 [ 0, %dict_find_body434.lr.ph.i.new ], [ %niter11.next.1, %dict_find_body434.i ]
  %dict_find_not_found_yet440.i = icmp eq i32 %dict_find_next_result45311331135.i, -1
  %14 = sext i32 %dict_find_next45511321136.i to i64
  %dict_key_value_ptr443.i = getelementptr inbounds double, ptr %dict_key_values_base442.i, i64 %14
  %dict_key_value444.i = load double, ptr %dict_key_value_ptr443.i, align 8
  %dict_key_tag_ptr447.i = getelementptr inbounds i32, ptr %dict_key_tags_base446.i, i64 %14
  %dict_key_tag448.i = load i32, ptr %dict_key_tag_ptr447.i, align 4
  %value_tag_eq449.i = icmp eq i32 %dict_key_tag448.i, 0
  %value_eq450.i = fcmp oeq double %dict_key_value444.i, 7.000000e+00
  %runtime_eq451.i = and i1 %value_eq450.i, %value_tag_eq449.i
  %dict_find_should_store452.i = and i1 %dict_find_not_found_yet440.i, %runtime_eq451.i
  %dict_find_next_result453.i = select i1 %dict_find_should_store452.i, i32 %dict_find_next45511321136.i, i32 %dict_find_next_result45311331135.i
  %dict_find_next455.i = or disjoint i32 %dict_find_next45511321136.i, 1
  %dict_find_not_found_yet440.i.1 = icmp eq i32 %dict_find_next_result453.i, -1
  %15 = sext i32 %dict_find_next455.i to i64
  %dict_key_value_ptr443.i.1 = getelementptr inbounds double, ptr %dict_key_values_base442.i, i64 %15
  %dict_key_value444.i.1 = load double, ptr %dict_key_value_ptr443.i.1, align 8
  %dict_key_tag_ptr447.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base446.i, i64 %15
  %dict_key_tag448.i.1 = load i32, ptr %dict_key_tag_ptr447.i.1, align 4
  %value_tag_eq449.i.1 = icmp eq i32 %dict_key_tag448.i.1, 0
  %value_eq450.i.1 = fcmp oeq double %dict_key_value444.i.1, 7.000000e+00
  %runtime_eq451.i.1 = and i1 %value_eq450.i.1, %value_tag_eq449.i.1
  %dict_find_should_store452.i.1 = and i1 %dict_find_not_found_yet440.i.1, %runtime_eq451.i.1
  %dict_find_next_result453.i.1 = select i1 %dict_find_should_store452.i.1, i32 %dict_find_next455.i, i32 %dict_find_next_result453.i
  %dict_find_next455.i.1 = add nuw i32 %dict_find_next45511321136.i, 2
  %niter11.next.1 = add i32 %niter11, 2
  %niter11.ncmp.1.not = icmp eq i32 %niter11.next.1, %unroll_iter10
  br i1 %niter11.ncmp.1.not, label %dict_find_after435.i.loopexit.unr-lcssa, label %dict_find_body434.i

dict_find_after435.i.loopexit.unr-lcssa:          ; preds = %dict_find_body434.i, %dict_find_body434.lr.ph.i
  %dict_find_next_result453.i.lcssa.ph = phi i32 [ undef, %dict_find_body434.lr.ph.i ], [ %dict_find_next_result453.i.1, %dict_find_body434.i ]
  %dict_find_next45511321136.i.unr = phi i32 [ 0, %dict_find_body434.lr.ph.i ], [ %dict_find_next455.i.1, %dict_find_body434.i ]
  %dict_find_next_result45311331135.i.unr = phi i32 [ -1, %dict_find_body434.lr.ph.i ], [ %dict_find_next_result453.i.1, %dict_find_body434.i ]
  %lcmp.mod8.not = icmp eq i32 %xtraiter7, 0
  br i1 %lcmp.mod8.not, label %dict_find_after435.i, label %dict_find_body434.i.epil

dict_find_body434.i.epil:                         ; preds = %dict_find_after435.i.loopexit.unr-lcssa
  %dict_find_not_found_yet440.i.epil = icmp eq i32 %dict_find_next_result45311331135.i.unr, -1
  %16 = sext i32 %dict_find_next45511321136.i.unr to i64
  %dict_key_value_ptr443.i.epil = getelementptr inbounds double, ptr %dict_key_values_base442.i, i64 %16
  %dict_key_value444.i.epil = load double, ptr %dict_key_value_ptr443.i.epil, align 8
  %dict_key_tag_ptr447.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base446.i, i64 %16
  %dict_key_tag448.i.epil = load i32, ptr %dict_key_tag_ptr447.i.epil, align 4
  %value_tag_eq449.i.epil = icmp eq i32 %dict_key_tag448.i.epil, 0
  %value_eq450.i.epil = fcmp oeq double %dict_key_value444.i.epil, 7.000000e+00
  %runtime_eq451.i.epil = and i1 %value_eq450.i.epil, %value_tag_eq449.i.epil
  %dict_find_should_store452.i.epil = and i1 %dict_find_not_found_yet440.i.epil, %runtime_eq451.i.epil
  %dict_find_next_result453.i.epil = select i1 %dict_find_should_store452.i.epil, i32 %dict_find_next45511321136.i.unr, i32 %dict_find_next_result45311331135.i.unr
  br label %dict_find_after435.i

dict_find_after435.i:                             ; preds = %dict_find_body434.i.epil, %dict_find_after435.i.loopexit.unr-lcssa, %print_after279.i
  %dict_find_next_result4531133.lcssa.i = phi i32 [ -1, %print_after279.i ], [ %dict_find_next_result453.i.lcssa.ph, %dict_find_after435.i.loopexit.unr-lcssa ], [ %dict_find_next_result453.i.epil, %dict_find_body434.i.epil ]
  %dict_values_base458.i = load ptr, ptr %dict_values_slot.i, align 8
  %17 = sext i32 %dict_find_next_result4531133.lcssa.i to i64
  %dict_value_ptr459.i = getelementptr inbounds double, ptr %dict_values_base458.i, i64 %17
  %dict_value_tags_base461.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr462.i = getelementptr inbounds i32, ptr %dict_value_tags_base461.i, i64 %17
  %dict_value463.i = load double, ptr %dict_value_ptr459.i, align 8
  %dict_value_tag464.i = load i32, ptr %dict_value_tag_ptr462.i, align 4
  switch i32 %dict_value_tag464.i, label %print_number480.i [
    i32 1, label %print_bool475.i
    i32 5, label %print_list477.i
    i32 7, label %print_tuple478.i
    i32 6, label %print_dict479.i
    i32 4, label %print_after481.i
  ]

print_bool475.i:                                  ; preds = %dict_find_after435.i
  %bool_true491.i = fcmp ueq double %dict_value463.i, 0.000000e+00
  br i1 %bool_true491.i, label %print_false493.i, label %print_true492.i

print_list477.i:                                  ; preds = %dict_find_after435.i
  %putchar1089.i = tail call i32 @putchar(i32 91)
  %puts1091.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.95)
  br label %print_after481.i

print_tuple478.i:                                 ; preds = %dict_find_after435.i
  %putchar1086.i = tail call i32 @putchar(i32 40)
  %puts1088.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.94)
  br label %print_after481.i

print_dict479.i:                                  ; preds = %dict_find_after435.i
  %putchar1083.i = tail call i32 @putchar(i32 123)
  %dict_len_id559.i = fptoui double %dict_value463.i to i32
  %18 = sext i32 %dict_len_id559.i to i64
  %dict_length_ptr560.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %18
  %dict_len561.i = load i32, ptr %dict_length_ptr560.i, align 4
  %print_dict_keep_going5681139.not.i = icmp eq i32 %dict_len561.i, 0
  br i1 %print_dict_keep_going5681139.not.i, label %print_dict_after566.i, label %print_dict_body565.lr.ph.i

print_dict_body565.lr.ph.i:                       ; preds = %print_dict479.i
  %dict_key_values_slot574.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %18
  %dict_values_slot582.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %18
  %dict_key_values_base575.peel.i = load ptr, ptr %dict_key_values_slot574.i, align 8
  %print_dict_key577.peel.i = load double, ptr %dict_key_values_base575.peel.i, align 8
  %dict_values_base583.peel.i = load ptr, ptr %dict_values_slot582.i, align 8
  %print_dict_value585.peel.i = load double, ptr %dict_values_base583.peel.i, align 8
  %print_inline_number_call590.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key577.peel.i)
  %print_dict_colon591.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call592.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value585.peel.i)
  %print_dict_keep_going568.peel.not.i = icmp eq i32 %dict_len561.i, 1
  br i1 %print_dict_keep_going568.peel.not.i, label %print_dict_after566.i, label %print_dict_body565.i

print_number480.i:                                ; preds = %dict_find_after435.i
  %print_number_call596.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.78, double %dict_value463.i)
  br label %print_after481.i

print_after481.i:                                 ; preds = %print_dict_after566.i, %print_false493.i, %print_true492.i, %print_number480.i, %print_tuple478.i, %print_list477.i, %dict_find_after435.i
  %dict_len632.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going6391143.not.i = icmp eq i32 %dict_len632.i, 0
  br i1 %dict_find_keep_going6391143.not.i, label %dict_find_after637.i, label %dict_find_body636.lr.ph.i

dict_find_body636.lr.ph.i:                        ; preds = %print_after481.i
  %dict_key_values_base644.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base648.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter12 = and i32 %dict_len632.i, 1
  %19 = icmp eq i32 %dict_len632.i, 1
  br i1 %19, label %dict_find_after637.i.loopexit.unr-lcssa, label %dict_find_body636.lr.ph.i.new

dict_find_body636.lr.ph.i.new:                    ; preds = %dict_find_body636.lr.ph.i
  %unroll_iter15 = and i32 %dict_len632.i, -2
  br label %dict_find_body636.i

print_true492.i:                                  ; preds = %print_bool475.i
  %puts1093.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.97)
  br label %print_after481.i

print_false493.i:                                 ; preds = %print_bool475.i
  %puts1092.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.96)
  br label %print_after481.i

print_dict_body565.i:                             ; preds = %print_dict_body565.lr.ph.i, %print_dict_body565.i
  %storemerge10841140.i = phi i32 [ %print_dict_next594.i, %print_dict_body565.i ], [ 1, %print_dict_body565.lr.ph.i ]
  %print_dict_comma_call573.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.73)
  %dict_key_values_base575.i = load ptr, ptr %dict_key_values_slot574.i, align 8
  %20 = sext i32 %storemerge10841140.i to i64
  %dict_key_value_ptr576.i = getelementptr inbounds double, ptr %dict_key_values_base575.i, i64 %20
  %print_dict_key577.i = load double, ptr %dict_key_value_ptr576.i, align 8
  %dict_values_base583.i = load ptr, ptr %dict_values_slot582.i, align 8
  %dict_value_ptr584.i = getelementptr inbounds double, ptr %dict_values_base583.i, i64 %20
  %print_dict_value585.i = load double, ptr %dict_value_ptr584.i, align 8
  %print_inline_number_call590.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key577.i)
  %print_dict_colon591.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call592.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value585.i)
  %print_dict_next594.i = add nuw i32 %storemerge10841140.i, 1
  %print_dict_keep_going568.i = icmp ult i32 %print_dict_next594.i, %dict_len561.i
  br i1 %print_dict_keep_going568.i, label %print_dict_body565.i, label %print_dict_after566.i, !llvm.loop !2

print_dict_after566.i:                            ; preds = %print_dict_body565.i, %print_dict_body565.lr.ph.i, %print_dict479.i
  %puts1085.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.93)
  br label %print_after481.i

dict_find_body636.i:                              ; preds = %dict_find_body636.i, %dict_find_body636.lr.ph.i.new
  %dict_find_next65711411145.i = phi i32 [ 0, %dict_find_body636.lr.ph.i.new ], [ %dict_find_next657.i.1, %dict_find_body636.i ]
  %dict_find_next_result65511421144.i = phi i32 [ -1, %dict_find_body636.lr.ph.i.new ], [ %dict_find_next_result655.i.1, %dict_find_body636.i ]
  %niter16 = phi i32 [ 0, %dict_find_body636.lr.ph.i.new ], [ %niter16.next.1, %dict_find_body636.i ]
  %dict_find_not_found_yet642.i = icmp eq i32 %dict_find_next_result65511421144.i, -1
  %21 = sext i32 %dict_find_next65711411145.i to i64
  %dict_key_value_ptr645.i = getelementptr inbounds double, ptr %dict_key_values_base644.i, i64 %21
  %dict_key_value646.i = load double, ptr %dict_key_value_ptr645.i, align 8
  %dict_key_tag_ptr649.i = getelementptr inbounds i32, ptr %dict_key_tags_base648.i, i64 %21
  %dict_key_tag650.i = load i32, ptr %dict_key_tag_ptr649.i, align 4
  %value_tag_eq651.i = icmp eq i32 %dict_key_tag650.i, 0
  %value_eq652.i = fcmp oeq double %dict_key_value646.i, 8.000000e+00
  %runtime_eq653.i = and i1 %value_eq652.i, %value_tag_eq651.i
  %dict_find_should_store654.i = and i1 %dict_find_not_found_yet642.i, %runtime_eq653.i
  %dict_find_next_result655.i = select i1 %dict_find_should_store654.i, i32 %dict_find_next65711411145.i, i32 %dict_find_next_result65511421144.i
  %dict_find_next657.i = or disjoint i32 %dict_find_next65711411145.i, 1
  %dict_find_not_found_yet642.i.1 = icmp eq i32 %dict_find_next_result655.i, -1
  %22 = sext i32 %dict_find_next657.i to i64
  %dict_key_value_ptr645.i.1 = getelementptr inbounds double, ptr %dict_key_values_base644.i, i64 %22
  %dict_key_value646.i.1 = load double, ptr %dict_key_value_ptr645.i.1, align 8
  %dict_key_tag_ptr649.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base648.i, i64 %22
  %dict_key_tag650.i.1 = load i32, ptr %dict_key_tag_ptr649.i.1, align 4
  %value_tag_eq651.i.1 = icmp eq i32 %dict_key_tag650.i.1, 0
  %value_eq652.i.1 = fcmp oeq double %dict_key_value646.i.1, 8.000000e+00
  %runtime_eq653.i.1 = and i1 %value_eq652.i.1, %value_tag_eq651.i.1
  %dict_find_should_store654.i.1 = and i1 %dict_find_not_found_yet642.i.1, %runtime_eq653.i.1
  %dict_find_next_result655.i.1 = select i1 %dict_find_should_store654.i.1, i32 %dict_find_next657.i, i32 %dict_find_next_result655.i
  %dict_find_next657.i.1 = add nuw i32 %dict_find_next65711411145.i, 2
  %niter16.next.1 = add i32 %niter16, 2
  %niter16.ncmp.1.not = icmp eq i32 %niter16.next.1, %unroll_iter15
  br i1 %niter16.ncmp.1.not, label %dict_find_after637.i.loopexit.unr-lcssa, label %dict_find_body636.i

dict_find_after637.i.loopexit.unr-lcssa:          ; preds = %dict_find_body636.i, %dict_find_body636.lr.ph.i
  %dict_find_next_result655.i.lcssa.ph = phi i32 [ undef, %dict_find_body636.lr.ph.i ], [ %dict_find_next_result655.i.1, %dict_find_body636.i ]
  %dict_find_next65711411145.i.unr = phi i32 [ 0, %dict_find_body636.lr.ph.i ], [ %dict_find_next657.i.1, %dict_find_body636.i ]
  %dict_find_next_result65511421144.i.unr = phi i32 [ -1, %dict_find_body636.lr.ph.i ], [ %dict_find_next_result655.i.1, %dict_find_body636.i ]
  %lcmp.mod13.not = icmp eq i32 %xtraiter12, 0
  br i1 %lcmp.mod13.not, label %dict_find_after637.i, label %dict_find_body636.i.epil

dict_find_body636.i.epil:                         ; preds = %dict_find_after637.i.loopexit.unr-lcssa
  %dict_find_not_found_yet642.i.epil = icmp eq i32 %dict_find_next_result65511421144.i.unr, -1
  %23 = sext i32 %dict_find_next65711411145.i.unr to i64
  %dict_key_value_ptr645.i.epil = getelementptr inbounds double, ptr %dict_key_values_base644.i, i64 %23
  %dict_key_value646.i.epil = load double, ptr %dict_key_value_ptr645.i.epil, align 8
  %dict_key_tag_ptr649.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base648.i, i64 %23
  %dict_key_tag650.i.epil = load i32, ptr %dict_key_tag_ptr649.i.epil, align 4
  %value_tag_eq651.i.epil = icmp eq i32 %dict_key_tag650.i.epil, 0
  %value_eq652.i.epil = fcmp oeq double %dict_key_value646.i.epil, 8.000000e+00
  %runtime_eq653.i.epil = and i1 %value_eq652.i.epil, %value_tag_eq651.i.epil
  %dict_find_should_store654.i.epil = and i1 %dict_find_not_found_yet642.i.epil, %runtime_eq653.i.epil
  %dict_find_next_result655.i.epil = select i1 %dict_find_should_store654.i.epil, i32 %dict_find_next65711411145.i.unr, i32 %dict_find_next_result65511421144.i.unr
  br label %dict_find_after637.i

dict_find_after637.i:                             ; preds = %dict_find_body636.i.epil, %dict_find_after637.i.loopexit.unr-lcssa, %print_after481.i
  %dict_find_next_result6551142.lcssa.i = phi i32 [ -1, %print_after481.i ], [ %dict_find_next_result655.i.lcssa.ph, %dict_find_after637.i.loopexit.unr-lcssa ], [ %dict_find_next_result655.i.epil, %dict_find_body636.i.epil ]
  %dict_values_base660.i = load ptr, ptr %dict_values_slot.i, align 8
  %24 = sext i32 %dict_find_next_result6551142.lcssa.i to i64
  %dict_value_ptr661.i = getelementptr inbounds double, ptr %dict_values_base660.i, i64 %24
  %dict_value_tags_base663.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr664.i = getelementptr inbounds i32, ptr %dict_value_tags_base663.i, i64 %24
  %dict_value665.i = load double, ptr %dict_value_ptr661.i, align 8
  %dict_value_tag666.i = load i32, ptr %dict_value_tag_ptr664.i, align 4
  switch i32 %dict_value_tag666.i, label %print_number682.i [
    i32 1, label %print_bool677.i
    i32 5, label %print_list679.i
    i32 7, label %print_tuple680.i
    i32 6, label %print_dict681.i
    i32 4, label %print_after683.i
  ]

print_bool677.i:                                  ; preds = %dict_find_after637.i
  %bool_true693.i = fcmp ueq double %dict_value665.i, 0.000000e+00
  br i1 %bool_true693.i, label %print_false695.i, label %print_true694.i

print_list679.i:                                  ; preds = %dict_find_after637.i
  %putchar1100.i = tail call i32 @putchar(i32 91)
  %puts1102.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.95)
  br label %print_after683.i

print_tuple680.i:                                 ; preds = %dict_find_after637.i
  %putchar1097.i = tail call i32 @putchar(i32 40)
  %puts1099.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.94)
  br label %print_after683.i

print_dict681.i:                                  ; preds = %dict_find_after637.i
  %putchar1094.i = tail call i32 @putchar(i32 123)
  %dict_len_id761.i = fptoui double %dict_value665.i to i32
  %25 = sext i32 %dict_len_id761.i to i64
  %dict_length_ptr762.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %25
  %dict_len763.i = load i32, ptr %dict_length_ptr762.i, align 4
  %print_dict_keep_going7701148.not.i = icmp eq i32 %dict_len763.i, 0
  br i1 %print_dict_keep_going7701148.not.i, label %print_dict_after768.i, label %print_dict_body767.lr.ph.i

print_dict_body767.lr.ph.i:                       ; preds = %print_dict681.i
  %dict_key_values_slot776.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %25
  %dict_values_slot784.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %25
  %dict_key_values_base777.peel.i = load ptr, ptr %dict_key_values_slot776.i, align 8
  %print_dict_key779.peel.i = load double, ptr %dict_key_values_base777.peel.i, align 8
  %dict_values_base785.peel.i = load ptr, ptr %dict_values_slot784.i, align 8
  %print_dict_value787.peel.i = load double, ptr %dict_values_base785.peel.i, align 8
  %print_inline_number_call792.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key779.peel.i)
  %print_dict_colon793.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call794.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value787.peel.i)
  %print_dict_keep_going770.peel.not.i = icmp eq i32 %dict_len763.i, 1
  br i1 %print_dict_keep_going770.peel.not.i, label %print_dict_after768.i, label %print_dict_body767.i

print_number682.i:                                ; preds = %dict_find_after637.i
  %print_number_call798.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.78, double %dict_value665.i)
  br label %print_after683.i

print_after683.i:                                 ; preds = %print_dict_after768.i, %print_false695.i, %print_true694.i, %print_number682.i, %print_tuple680.i, %print_list679.i, %dict_find_after637.i
  %dict_len834.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going8411152.not.i = icmp eq i32 %dict_len834.i, 0
  br i1 %dict_find_keep_going8411152.not.i, label %dict_find_after839.i, label %dict_find_body838.lr.ph.i

dict_find_body838.lr.ph.i:                        ; preds = %print_after683.i
  %dict_key_values_base846.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base850.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter17 = and i32 %dict_len834.i, 1
  %26 = icmp eq i32 %dict_len834.i, 1
  br i1 %26, label %dict_find_after839.i.loopexit.unr-lcssa, label %dict_find_body838.lr.ph.i.new

dict_find_body838.lr.ph.i.new:                    ; preds = %dict_find_body838.lr.ph.i
  %unroll_iter20 = and i32 %dict_len834.i, -2
  br label %dict_find_body838.i

print_true694.i:                                  ; preds = %print_bool677.i
  %puts1104.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.97)
  br label %print_after683.i

print_false695.i:                                 ; preds = %print_bool677.i
  %puts1103.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.96)
  br label %print_after683.i

print_dict_body767.i:                             ; preds = %print_dict_body767.lr.ph.i, %print_dict_body767.i
  %storemerge10951149.i = phi i32 [ %print_dict_next796.i, %print_dict_body767.i ], [ 1, %print_dict_body767.lr.ph.i ]
  %print_dict_comma_call775.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.73)
  %dict_key_values_base777.i = load ptr, ptr %dict_key_values_slot776.i, align 8
  %27 = sext i32 %storemerge10951149.i to i64
  %dict_key_value_ptr778.i = getelementptr inbounds double, ptr %dict_key_values_base777.i, i64 %27
  %print_dict_key779.i = load double, ptr %dict_key_value_ptr778.i, align 8
  %dict_values_base785.i = load ptr, ptr %dict_values_slot784.i, align 8
  %dict_value_ptr786.i = getelementptr inbounds double, ptr %dict_values_base785.i, i64 %27
  %print_dict_value787.i = load double, ptr %dict_value_ptr786.i, align 8
  %print_inline_number_call792.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key779.i)
  %print_dict_colon793.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call794.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value787.i)
  %print_dict_next796.i = add nuw i32 %storemerge10951149.i, 1
  %print_dict_keep_going770.i = icmp ult i32 %print_dict_next796.i, %dict_len763.i
  br i1 %print_dict_keep_going770.i, label %print_dict_body767.i, label %print_dict_after768.i, !llvm.loop !3

print_dict_after768.i:                            ; preds = %print_dict_body767.i, %print_dict_body767.lr.ph.i, %print_dict681.i
  %puts1096.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.93)
  br label %print_after683.i

dict_find_body838.i:                              ; preds = %dict_find_body838.i, %dict_find_body838.lr.ph.i.new
  %dict_find_next85911501154.i = phi i32 [ 0, %dict_find_body838.lr.ph.i.new ], [ %dict_find_next859.i.1, %dict_find_body838.i ]
  %dict_find_next_result85711511153.i = phi i32 [ -1, %dict_find_body838.lr.ph.i.new ], [ %dict_find_next_result857.i.1, %dict_find_body838.i ]
  %niter21 = phi i32 [ 0, %dict_find_body838.lr.ph.i.new ], [ %niter21.next.1, %dict_find_body838.i ]
  %dict_find_not_found_yet844.i = icmp eq i32 %dict_find_next_result85711511153.i, -1
  %28 = sext i32 %dict_find_next85911501154.i to i64
  %dict_key_value_ptr847.i = getelementptr inbounds double, ptr %dict_key_values_base846.i, i64 %28
  %dict_key_value848.i = load double, ptr %dict_key_value_ptr847.i, align 8
  %dict_key_tag_ptr851.i = getelementptr inbounds i32, ptr %dict_key_tags_base850.i, i64 %28
  %dict_key_tag852.i = load i32, ptr %dict_key_tag_ptr851.i, align 4
  %value_tag_eq853.i = icmp eq i32 %dict_key_tag852.i, 0
  %value_eq854.i = fcmp oeq double %dict_key_value848.i, 2.400000e+01
  %runtime_eq855.i = and i1 %value_eq854.i, %value_tag_eq853.i
  %dict_find_should_store856.i = and i1 %dict_find_not_found_yet844.i, %runtime_eq855.i
  %dict_find_next_result857.i = select i1 %dict_find_should_store856.i, i32 %dict_find_next85911501154.i, i32 %dict_find_next_result85711511153.i
  %dict_find_next859.i = or disjoint i32 %dict_find_next85911501154.i, 1
  %dict_find_not_found_yet844.i.1 = icmp eq i32 %dict_find_next_result857.i, -1
  %29 = sext i32 %dict_find_next859.i to i64
  %dict_key_value_ptr847.i.1 = getelementptr inbounds double, ptr %dict_key_values_base846.i, i64 %29
  %dict_key_value848.i.1 = load double, ptr %dict_key_value_ptr847.i.1, align 8
  %dict_key_tag_ptr851.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base850.i, i64 %29
  %dict_key_tag852.i.1 = load i32, ptr %dict_key_tag_ptr851.i.1, align 4
  %value_tag_eq853.i.1 = icmp eq i32 %dict_key_tag852.i.1, 0
  %value_eq854.i.1 = fcmp oeq double %dict_key_value848.i.1, 2.400000e+01
  %runtime_eq855.i.1 = and i1 %value_eq854.i.1, %value_tag_eq853.i.1
  %dict_find_should_store856.i.1 = and i1 %dict_find_not_found_yet844.i.1, %runtime_eq855.i.1
  %dict_find_next_result857.i.1 = select i1 %dict_find_should_store856.i.1, i32 %dict_find_next859.i, i32 %dict_find_next_result857.i
  %dict_find_next859.i.1 = add nuw i32 %dict_find_next85911501154.i, 2
  %niter21.next.1 = add i32 %niter21, 2
  %niter21.ncmp.1.not = icmp eq i32 %niter21.next.1, %unroll_iter20
  br i1 %niter21.ncmp.1.not, label %dict_find_after839.i.loopexit.unr-lcssa, label %dict_find_body838.i

dict_find_after839.i.loopexit.unr-lcssa:          ; preds = %dict_find_body838.i, %dict_find_body838.lr.ph.i
  %dict_find_next_result857.i.lcssa.ph = phi i32 [ undef, %dict_find_body838.lr.ph.i ], [ %dict_find_next_result857.i.1, %dict_find_body838.i ]
  %dict_find_next85911501154.i.unr = phi i32 [ 0, %dict_find_body838.lr.ph.i ], [ %dict_find_next859.i.1, %dict_find_body838.i ]
  %dict_find_next_result85711511153.i.unr = phi i32 [ -1, %dict_find_body838.lr.ph.i ], [ %dict_find_next_result857.i.1, %dict_find_body838.i ]
  %lcmp.mod18.not = icmp eq i32 %xtraiter17, 0
  br i1 %lcmp.mod18.not, label %dict_find_after839.i, label %dict_find_body838.i.epil

dict_find_body838.i.epil:                         ; preds = %dict_find_after839.i.loopexit.unr-lcssa
  %dict_find_not_found_yet844.i.epil = icmp eq i32 %dict_find_next_result85711511153.i.unr, -1
  %30 = sext i32 %dict_find_next85911501154.i.unr to i64
  %dict_key_value_ptr847.i.epil = getelementptr inbounds double, ptr %dict_key_values_base846.i, i64 %30
  %dict_key_value848.i.epil = load double, ptr %dict_key_value_ptr847.i.epil, align 8
  %dict_key_tag_ptr851.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base850.i, i64 %30
  %dict_key_tag852.i.epil = load i32, ptr %dict_key_tag_ptr851.i.epil, align 4
  %value_tag_eq853.i.epil = icmp eq i32 %dict_key_tag852.i.epil, 0
  %value_eq854.i.epil = fcmp oeq double %dict_key_value848.i.epil, 2.400000e+01
  %runtime_eq855.i.epil = and i1 %value_eq854.i.epil, %value_tag_eq853.i.epil
  %dict_find_should_store856.i.epil = and i1 %dict_find_not_found_yet844.i.epil, %runtime_eq855.i.epil
  %dict_find_next_result857.i.epil = select i1 %dict_find_should_store856.i.epil, i32 %dict_find_next85911501154.i.unr, i32 %dict_find_next_result85711511153.i.unr
  br label %dict_find_after839.i

dict_find_after839.i:                             ; preds = %dict_find_body838.i.epil, %dict_find_after839.i.loopexit.unr-lcssa, %print_after683.i
  %dict_find_next_result8571151.lcssa.i = phi i32 [ -1, %print_after683.i ], [ %dict_find_next_result857.i.lcssa.ph, %dict_find_after839.i.loopexit.unr-lcssa ], [ %dict_find_next_result857.i.epil, %dict_find_body838.i.epil ]
  %dict_values_base862.i = load ptr, ptr %dict_values_slot.i, align 8
  %31 = sext i32 %dict_find_next_result8571151.lcssa.i to i64
  %dict_value_ptr863.i = getelementptr inbounds double, ptr %dict_values_base862.i, i64 %31
  %dict_value_tags_base865.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr866.i = getelementptr inbounds i32, ptr %dict_value_tags_base865.i, i64 %31
  %dict_value867.i = load double, ptr %dict_value_ptr863.i, align 8
  %dict_value_tag868.i = load i32, ptr %dict_value_tag_ptr866.i, align 4
  switch i32 %dict_value_tag868.i, label %print_number884.i [
    i32 1, label %print_bool879.i
    i32 5, label %print_list881.i
    i32 7, label %print_tuple882.i
    i32 6, label %print_dict883.i
    i32 4, label %py_main.exit
  ]

print_bool879.i:                                  ; preds = %dict_find_after839.i
  %bool_true895.i = fcmp ueq double %dict_value867.i, 0.000000e+00
  br i1 %bool_true895.i, label %print_false897.i, label %print_true896.i

print_list881.i:                                  ; preds = %dict_find_after839.i
  %putchar1111.i = tail call i32 @putchar(i32 91)
  %puts1113.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.95)
  br label %py_main.exit

print_tuple882.i:                                 ; preds = %dict_find_after839.i
  %putchar1108.i = tail call i32 @putchar(i32 40)
  %puts1110.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.94)
  br label %py_main.exit

print_dict883.i:                                  ; preds = %dict_find_after839.i
  %putchar1105.i = tail call i32 @putchar(i32 123)
  %dict_len_id963.i = fptoui double %dict_value867.i to i32
  %32 = sext i32 %dict_len_id963.i to i64
  %dict_length_ptr964.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %32
  %dict_len965.i = load i32, ptr %dict_length_ptr964.i, align 4
  %print_dict_keep_going9721157.not.i = icmp eq i32 %dict_len965.i, 0
  br i1 %print_dict_keep_going9721157.not.i, label %print_dict_after970.i, label %print_dict_body969.lr.ph.i

print_dict_body969.lr.ph.i:                       ; preds = %print_dict883.i
  %dict_key_values_slot978.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %32
  %dict_values_slot986.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %32
  %dict_key_values_base979.peel.i = load ptr, ptr %dict_key_values_slot978.i, align 8
  %print_dict_key981.peel.i = load double, ptr %dict_key_values_base979.peel.i, align 8
  %dict_values_base987.peel.i = load ptr, ptr %dict_values_slot986.i, align 8
  %print_dict_value989.peel.i = load double, ptr %dict_values_base987.peel.i, align 8
  %print_inline_number_call994.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key981.peel.i)
  %print_dict_colon995.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call996.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value989.peel.i)
  %print_dict_keep_going972.peel.not.i = icmp eq i32 %dict_len965.i, 1
  br i1 %print_dict_keep_going972.peel.not.i, label %print_dict_after970.i, label %print_dict_body969.i

print_number884.i:                                ; preds = %dict_find_after839.i
  %print_number_call1000.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.78, double %dict_value867.i)
  br label %py_main.exit

print_true896.i:                                  ; preds = %print_bool879.i
  %puts1115.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.97)
  br label %py_main.exit

print_false897.i:                                 ; preds = %print_bool879.i
  %puts1114.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.96)
  br label %py_main.exit

print_dict_body969.i:                             ; preds = %print_dict_body969.lr.ph.i, %print_dict_body969.i
  %storemerge11061158.i = phi i32 [ %print_dict_next998.i, %print_dict_body969.i ], [ 1, %print_dict_body969.lr.ph.i ]
  %print_dict_comma_call977.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.73)
  %dict_key_values_base979.i = load ptr, ptr %dict_key_values_slot978.i, align 8
  %33 = sext i32 %storemerge11061158.i to i64
  %dict_key_value_ptr980.i = getelementptr inbounds double, ptr %dict_key_values_base979.i, i64 %33
  %print_dict_key981.i = load double, ptr %dict_key_value_ptr980.i, align 8
  %dict_values_base987.i = load ptr, ptr %dict_values_slot986.i, align 8
  %dict_value_ptr988.i = getelementptr inbounds double, ptr %dict_values_base987.i, i64 %33
  %print_dict_value989.i = load double, ptr %dict_value_ptr988.i, align 8
  %print_inline_number_call994.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key981.i)
  %print_dict_colon995.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call996.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value989.i)
  %print_dict_next998.i = add nuw i32 %storemerge11061158.i, 1
  %print_dict_keep_going972.i = icmp ult i32 %print_dict_next998.i, %dict_len965.i
  br i1 %print_dict_keep_going972.i, label %print_dict_body969.i, label %print_dict_after970.i, !llvm.loop !4

print_dict_after970.i:                            ; preds = %print_dict_body969.i, %print_dict_body969.lr.ph.i, %print_dict883.i
  %puts1107.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.93)
  br label %py_main.exit

py_main.exit:                                     ; preds = %dict_find_after839.i, %print_list881.i, %print_tuple882.i, %print_number884.i, %print_true896.i, %print_false897.i, %print_dict_after970.i
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
