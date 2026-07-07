; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_dict_key_values = internal unnamed_addr global ptr null
@pyib_dict_key_tags = internal unnamed_addr global ptr null
@pyib_dict_values = internal unnamed_addr global ptr null
@pyib_dict_value_tags = internal unnamed_addr global ptr null
@pyib_dict_lengths = internal unnamed_addr global ptr null
@pyib_dict_capacities = internal unnamed_addr global ptr null
@pyib_next_dict_id = internal unnamed_addr global i32 0
@pyib_dict_table_capacity = internal unnamed_addr global i32 0
@dict_comma.73 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.75 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.76 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.78 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.87 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.88 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.89 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %dict_id.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id.i = add i32 %dict_id.i, 1
  store i32 %next_dict_id.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not.i = icmp ult i32 %dict_id.i, %dict_table_capacity.i
  br i1 %dict_table_needs_growth.not.i, label %dict_table_grow_after.i, label %dict_table_grow.i

b46.i:                                            ; preds = %dict_grow_after.i
  %dict_length_ptr_base158.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr159.i = getelementptr inbounds i32, ptr %dict_length_ptr_base158.i, i64 %1
  %dict_len160.i = load i32, ptr %dict_length_ptr159.i, align 4
  %len_f64.i = uitofp i32 %dict_len160.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.78, double %len_f64.i)
  %dict_length_ptr_base260.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr261.i = getelementptr inbounds i32, ptr %dict_length_ptr_base260.i, i64 %1
  %dict_len262.i = load i32, ptr %dict_length_ptr261.i, align 4
  %dict_find_keep_going2691207.not.i = icmp eq i32 %dict_len262.i, 0
  br i1 %dict_find_keep_going2691207.not.i, label %dict_find_after267.i, label %dict_find_body266.lr.ph.i

dict_find_body266.lr.ph.i:                        ; preds = %b46.i
  %dict_key_values_slot_base273.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot274.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base273.i, i64 %1
  %dict_key_values_base275.i = load ptr, ptr %dict_key_values_slot274.i, align 8
  %dict_key_tags_slot_base278.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot279.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base278.i, i64 %1
  %dict_key_tags_base280.i = load ptr, ptr %dict_key_tags_slot279.i, align 8
  %xtraiter2 = and i32 %dict_len262.i, 1
  %0 = icmp eq i32 %dict_len262.i, 1
  br i1 %0, label %dict_find_after267.i.loopexit.unr-lcssa, label %dict_find_body266.lr.ph.i.new

dict_find_body266.lr.ph.i.new:                    ; preds = %dict_find_body266.lr.ph.i
  %unroll_iter5 = and i32 %dict_len262.i, -2
  br label %dict_find_body266.i

dict_table_grow.i:                                ; preds = %entry
  %dict_table_is_empty.i = icmp eq i32 %dict_table_capacity.i, 0
  %dict_table_doubled.i = shl i32 %dict_table_capacity.i, 1
  %dict_table_new_capacity.i = select i1 %dict_table_is_empty.i, i32 256, i32 %dict_table_doubled.i
  %dict_table_ptr_bytes.i = shl i32 %dict_table_new_capacity.i, 3
  %dict_table_i32_bytes.i = shl i32 %dict_table_new_capacity.i, 2
  %dict_table_old.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_table_new.i = tail call ptr @realloc(ptr %dict_table_old.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new.i, ptr @pyib_dict_key_values, align 8
  %dict_table_old1.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_table_new2.i = tail call ptr @realloc(ptr %dict_table_old1.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new2.i, ptr @pyib_dict_key_tags, align 8
  %dict_table_old3.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_table_new4.i = tail call ptr @realloc(ptr %dict_table_old3.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new4.i, ptr @pyib_dict_values, align 8
  %dict_table_old5.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_table_new6.i = tail call ptr @realloc(ptr %dict_table_old5.i, i32 %dict_table_ptr_bytes.i)
  store ptr %dict_table_new6.i, ptr @pyib_dict_value_tags, align 8
  %dict_table_old7.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_table_new8.i = tail call ptr @realloc(ptr %dict_table_old7.i, i32 %dict_table_i32_bytes.i)
  store ptr %dict_table_new8.i, ptr @pyib_dict_lengths, align 8
  %dict_table_old9.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_table_new10.i = tail call ptr @realloc(ptr %dict_table_old9.i, i32 %dict_table_i32_bytes.i)
  store ptr %dict_table_new10.i, ptr @pyib_dict_capacities, align 8
  store i32 %dict_table_new_capacity.i, ptr @pyib_dict_table_capacity, align 4
  br label %dict_table_grow_after.i

dict_table_grow_after.i:                          ; preds = %dict_table_grow.i, %entry
  %dict_length_ptr_base.i = load ptr, ptr @pyib_dict_lengths, align 8
  %1 = sext i32 %dict_id.i to i64
  %dict_length_ptr.i = getelementptr inbounds i32, ptr %dict_length_ptr_base.i, i64 %1
  store i32 0, ptr %dict_length_ptr.i, align 4
  %dict_capacity_ptr_base.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base.i, i64 %1
  store i32 8, ptr %dict_capacity_ptr.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot_base.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base.i, i64 %1
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot_base.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base.i, i64 %1
  store ptr %dict_key_tags_alloc.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot_base.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot.i = getelementptr inbounds ptr, ptr %dict_values_slot_base.i, i64 %1
  store ptr %dict_values_alloc.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot_base.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base.i, i64 %1
  store ptr %dict_value_tags_alloc.i, ptr %dict_value_tags_slot.i, align 8
  br label %for22_yield.i

for22_yield.i:                                    ; preds = %dict_grow_after.i, %dict_table_grow_after.i
  %iter_next12011203.i = phi double [ %iter_next.i, %dict_grow_after.i ], [ 0.000000e+00, %dict_table_grow_after.i ]
  %iter_next.i = fadd double %iter_next12011203.i, 1.000000e+00
  %dict_length_ptr_base111.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr112.i = getelementptr inbounds i32, ptr %dict_length_ptr_base111.i, i64 %1
  %dict_len.i = load i32, ptr %dict_length_ptr112.i, align 4
  %dict_find_keep_going1197.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going1197.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %for22_yield.i
  %dict_key_values_slot_base114.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot115.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base114.i, i64 %1
  %dict_key_values_base.i = load ptr, ptr %dict_key_values_slot115.i, align 8
  %dict_key_tags_slot_base116.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot117.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base116.i, i64 %1
  %dict_key_tags_base.i = load ptr, ptr %dict_key_tags_slot117.i, align 8
  %xtraiter = and i32 %dict_len.i, 1
  %2 = icmp eq i32 %dict_len.i, 1
  br i1 %2, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.lr.ph.i.new

dict_find_body.lr.ph.i.new:                       ; preds = %dict_find_body.lr.ph.i
  %unroll_iter = and i32 %dict_len.i, -2
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i.new
  %dict_find_next11951199.i = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result11961198.i = phi i32 [ -1, %dict_find_body.lr.ph.i.new ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %niter = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %niter.next.1, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result11961198.i, -1
  %3 = sext i32 %dict_find_next11951199.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %3
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %3
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, 0
  %value_eq.i = fcmp oeq double %dict_key_value.i, %iter_next12011203.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next11951199.i, i32 %dict_find_next_result11961198.i
  %dict_find_next.i = or disjoint i32 %dict_find_next11951199.i, 1
  %dict_find_not_found_yet.i.1 = icmp eq i32 %dict_find_next_result.i, -1
  %4 = sext i32 %dict_find_next.i to i64
  %dict_key_value_ptr.i.1 = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %4
  %dict_key_value.i.1 = load double, ptr %dict_key_value_ptr.i.1, align 8
  %dict_key_tag_ptr.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %4
  %dict_key_tag.i.1 = load i32, ptr %dict_key_tag_ptr.i.1, align 4
  %value_tag_eq.i.1 = icmp eq i32 %dict_key_tag.i.1, 0
  %value_eq.i.1 = fcmp oeq double %dict_key_value.i.1, %iter_next12011203.i
  %runtime_eq.i.1 = and i1 %value_eq.i.1, %value_tag_eq.i.1
  %dict_find_should_store.i.1 = and i1 %dict_find_not_found_yet.i.1, %runtime_eq.i.1
  %dict_find_next_result.i.1 = select i1 %dict_find_should_store.i.1, i32 %dict_find_next.i, i32 %dict_find_next_result.i
  %dict_find_next.i.1 = add nuw i32 %dict_find_next11951199.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i

dict_find_after.i.loopexit.unr-lcssa:             ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next_result.i.lcssa.ph = phi i32 [ undef, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %dict_find_next11951199.i.unr = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result11961198.i.unr = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after.i, label %dict_find_body.i.epil

dict_find_body.i.epil:                            ; preds = %dict_find_after.i.loopexit.unr-lcssa
  %dict_find_not_found_yet.i.epil = icmp eq i32 %dict_find_next_result11961198.i.unr, -1
  %5 = sext i32 %dict_find_next11951199.i.unr to i64
  %dict_key_value_ptr.i.epil = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %5
  %dict_key_value.i.epil = load double, ptr %dict_key_value_ptr.i.epil, align 8
  %dict_key_tag_ptr.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %5
  %dict_key_tag.i.epil = load i32, ptr %dict_key_tag_ptr.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %dict_key_tag.i.epil, 0
  %value_eq.i.epil = fcmp oeq double %dict_key_value.i.epil, %iter_next12011203.i
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %dict_find_should_store.i.epil = and i1 %dict_find_not_found_yet.i.epil, %runtime_eq.i.epil
  %dict_find_next_result.i.epil = select i1 %dict_find_should_store.i.epil, i32 %dict_find_next11951199.i.unr, i32 %dict_find_next_result11961198.i.unr
  br label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i.epil, %dict_find_after.i.loopexit.unr-lcssa, %for22_yield.i
  %dict_find_next_result1196.lcssa.i = phi i32 [ -1, %for22_yield.i ], [ %dict_find_next_result.i.lcssa.ph, %dict_find_after.i.loopexit.unr-lcssa ], [ %dict_find_next_result.i.epil, %dict_find_body.i.epil ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result1196.lcssa.i, -1
  %dict_capacity_ptr_base120.i = load ptr, ptr @pyib_dict_capacities, align 8
  %dict_capacity_ptr121.i = getelementptr inbounds i32, ptr %dict_capacity_ptr_base120.i, i64 %1
  %dict_capacity.i = load i32, ptr %dict_capacity_ptr121.i, align 4
  %dict_needs_growth.not.i = icmp ult i32 %dict_len.i, %dict_capacity.i
  br i1 %dict_needs_growth.not.i, label %dict_grow_after.i, label %dict_grow.i

dict_grow.i:                                      ; preds = %dict_find_after.i
  %dict_capacity_doubled.i = shl i32 %dict_capacity.i, 1
  %dict_value_bytes.i = shl i32 %dict_capacity.i, 4
  %dict_tag_bytes.i = shl i32 %dict_capacity.i, 3
  %dict_key_values_slot_base122.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot123.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base122.i, i64 %1
  %dict_key_tags_slot_base124.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot125.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base124.i, i64 %1
  %dict_values_slot_base126.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot127.i = getelementptr inbounds ptr, ptr %dict_values_slot_base126.i, i64 %1
  %dict_value_tags_slot_base128.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot129.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base128.i, i64 %1
  %dict_key_values.i = load ptr, ptr %dict_key_values_slot123.i, align 8
  %dict_key_values130.i = tail call ptr @realloc(ptr %dict_key_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_key_values130.i, ptr %dict_key_values_slot123.i, align 8
  %dict_key_tags.i = load ptr, ptr %dict_key_tags_slot125.i, align 8
  %dict_key_tags131.i = tail call ptr @realloc(ptr %dict_key_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_key_tags131.i, ptr %dict_key_tags_slot125.i, align 8
  %dict_values.i = load ptr, ptr %dict_values_slot127.i, align 8
  %dict_values132.i = tail call ptr @realloc(ptr %dict_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_values132.i, ptr %dict_values_slot127.i, align 8
  %dict_value_tags.i = load ptr, ptr %dict_value_tags_slot129.i, align 8
  %dict_value_tags133.i = tail call ptr @realloc(ptr %dict_value_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_value_tags133.i, ptr %dict_value_tags_slot129.i, align 8
  store i32 %dict_capacity_doubled.i, ptr %dict_capacity_ptr121.i, align 4
  br label %dict_grow_after.i

dict_grow_after.i:                                ; preds = %dict_grow.i, %dict_find_after.i
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result1196.lcssa.i
  %dict_key_values_slot_base134.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot135.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base134.i, i64 %1
  %dict_key_values_base136.i = load ptr, ptr %dict_key_values_slot135.i, align 8
  %6 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr137.i = getelementptr inbounds double, ptr %dict_key_values_base136.i, i64 %6
  store double %iter_next12011203.i, ptr %dict_key_value_ptr137.i, align 8
  %dict_key_tags_slot_base138.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot139.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base138.i, i64 %1
  %dict_key_tags_base140.i = load ptr, ptr %dict_key_tags_slot139.i, align 8
  %dict_key_tag_ptr141.i = getelementptr inbounds i32, ptr %dict_key_tags_base140.i, i64 %6
  store i32 0, ptr %dict_key_tag_ptr141.i, align 4
  %dict_values_slot_base142.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot143.i = getelementptr inbounds ptr, ptr %dict_values_slot_base142.i, i64 %1
  %dict_values_base.i = load ptr, ptr %dict_values_slot143.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %6
  store double %iter_next.i, ptr %dict_value_ptr.i, align 8
  %dict_value_tags_slot_base144.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot145.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base144.i, i64 %1
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot145.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %6
  store i32 0, ptr %dict_value_tag_ptr.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr112.i, align 4
  %iter_has_next.i = fcmp olt double %iter_next.i, 2.500000e+01
  br i1 %iter_has_next.i, label %for22_yield.i, label %b46.i

dict_find_body266.i:                              ; preds = %dict_find_body266.i, %dict_find_body266.lr.ph.i.new
  %dict_find_next28912051209.i = phi i32 [ 0, %dict_find_body266.lr.ph.i.new ], [ %dict_find_next289.i.1, %dict_find_body266.i ]
  %dict_find_next_result28712061208.i = phi i32 [ -1, %dict_find_body266.lr.ph.i.new ], [ %dict_find_next_result287.i.1, %dict_find_body266.i ]
  %niter6 = phi i32 [ 0, %dict_find_body266.lr.ph.i.new ], [ %niter6.next.1, %dict_find_body266.i ]
  %dict_find_not_found_yet272.i = icmp eq i32 %dict_find_next_result28712061208.i, -1
  %7 = sext i32 %dict_find_next28912051209.i to i64
  %dict_key_value_ptr276.i = getelementptr inbounds double, ptr %dict_key_values_base275.i, i64 %7
  %dict_key_value277.i = load double, ptr %dict_key_value_ptr276.i, align 8
  %dict_key_tag_ptr281.i = getelementptr inbounds i32, ptr %dict_key_tags_base280.i, i64 %7
  %dict_key_tag282.i = load i32, ptr %dict_key_tag_ptr281.i, align 4
  %value_tag_eq283.i = icmp eq i32 %dict_key_tag282.i, 0
  %value_eq284.i = fcmp oeq double %dict_key_value277.i, 0.000000e+00
  %runtime_eq285.i = and i1 %value_eq284.i, %value_tag_eq283.i
  %dict_find_should_store286.i = and i1 %dict_find_not_found_yet272.i, %runtime_eq285.i
  %dict_find_next_result287.i = select i1 %dict_find_should_store286.i, i32 %dict_find_next28912051209.i, i32 %dict_find_next_result28712061208.i
  %dict_find_next289.i = or disjoint i32 %dict_find_next28912051209.i, 1
  %dict_find_not_found_yet272.i.1 = icmp eq i32 %dict_find_next_result287.i, -1
  %8 = sext i32 %dict_find_next289.i to i64
  %dict_key_value_ptr276.i.1 = getelementptr inbounds double, ptr %dict_key_values_base275.i, i64 %8
  %dict_key_value277.i.1 = load double, ptr %dict_key_value_ptr276.i.1, align 8
  %dict_key_tag_ptr281.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base280.i, i64 %8
  %dict_key_tag282.i.1 = load i32, ptr %dict_key_tag_ptr281.i.1, align 4
  %value_tag_eq283.i.1 = icmp eq i32 %dict_key_tag282.i.1, 0
  %value_eq284.i.1 = fcmp oeq double %dict_key_value277.i.1, 0.000000e+00
  %runtime_eq285.i.1 = and i1 %value_eq284.i.1, %value_tag_eq283.i.1
  %dict_find_should_store286.i.1 = and i1 %dict_find_not_found_yet272.i.1, %runtime_eq285.i.1
  %dict_find_next_result287.i.1 = select i1 %dict_find_should_store286.i.1, i32 %dict_find_next289.i, i32 %dict_find_next_result287.i
  %dict_find_next289.i.1 = add nuw i32 %dict_find_next28912051209.i, 2
  %niter6.next.1 = add i32 %niter6, 2
  %niter6.ncmp.1.not = icmp eq i32 %niter6.next.1, %unroll_iter5
  br i1 %niter6.ncmp.1.not, label %dict_find_after267.i.loopexit.unr-lcssa, label %dict_find_body266.i

dict_find_after267.i.loopexit.unr-lcssa:          ; preds = %dict_find_body266.i, %dict_find_body266.lr.ph.i
  %dict_find_next_result287.i.lcssa.ph = phi i32 [ undef, %dict_find_body266.lr.ph.i ], [ %dict_find_next_result287.i.1, %dict_find_body266.i ]
  %dict_find_next28912051209.i.unr = phi i32 [ 0, %dict_find_body266.lr.ph.i ], [ %dict_find_next289.i.1, %dict_find_body266.i ]
  %dict_find_next_result28712061208.i.unr = phi i32 [ -1, %dict_find_body266.lr.ph.i ], [ %dict_find_next_result287.i.1, %dict_find_body266.i ]
  %lcmp.mod3.not = icmp eq i32 %xtraiter2, 0
  br i1 %lcmp.mod3.not, label %dict_find_after267.i, label %dict_find_body266.i.epil

dict_find_body266.i.epil:                         ; preds = %dict_find_after267.i.loopexit.unr-lcssa
  %dict_find_not_found_yet272.i.epil = icmp eq i32 %dict_find_next_result28712061208.i.unr, -1
  %9 = sext i32 %dict_find_next28912051209.i.unr to i64
  %dict_key_value_ptr276.i.epil = getelementptr inbounds double, ptr %dict_key_values_base275.i, i64 %9
  %dict_key_value277.i.epil = load double, ptr %dict_key_value_ptr276.i.epil, align 8
  %dict_key_tag_ptr281.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base280.i, i64 %9
  %dict_key_tag282.i.epil = load i32, ptr %dict_key_tag_ptr281.i.epil, align 4
  %value_tag_eq283.i.epil = icmp eq i32 %dict_key_tag282.i.epil, 0
  %value_eq284.i.epil = fcmp oeq double %dict_key_value277.i.epil, 0.000000e+00
  %runtime_eq285.i.epil = and i1 %value_eq284.i.epil, %value_tag_eq283.i.epil
  %dict_find_should_store286.i.epil = and i1 %dict_find_not_found_yet272.i.epil, %runtime_eq285.i.epil
  %dict_find_next_result287.i.epil = select i1 %dict_find_should_store286.i.epil, i32 %dict_find_next28912051209.i.unr, i32 %dict_find_next_result28712061208.i.unr
  br label %dict_find_after267.i

dict_find_after267.i:                             ; preds = %dict_find_body266.i.epil, %dict_find_after267.i.loopexit.unr-lcssa, %b46.i
  %dict_find_next_result2871206.lcssa.i = phi i32 [ -1, %b46.i ], [ %dict_find_next_result287.i.lcssa.ph, %dict_find_after267.i.loopexit.unr-lcssa ], [ %dict_find_next_result287.i.epil, %dict_find_body266.i.epil ]
  %dict_values_slot_base291.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot292.i = getelementptr inbounds ptr, ptr %dict_values_slot_base291.i, i64 %1
  %dict_values_base293.i = load ptr, ptr %dict_values_slot292.i, align 8
  %10 = sext i32 %dict_find_next_result2871206.lcssa.i to i64
  %dict_value_ptr294.i = getelementptr inbounds double, ptr %dict_values_base293.i, i64 %10
  %dict_value_tags_slot_base295.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot296.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base295.i, i64 %1
  %dict_value_tags_base297.i = load ptr, ptr %dict_value_tags_slot296.i, align 8
  %dict_value_tag_ptr298.i = getelementptr inbounds i32, ptr %dict_value_tags_base297.i, i64 %10
  %dict_value.i = load double, ptr %dict_value_ptr294.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr298.i, align 4
  switch i32 %dict_value_tag.i, label %print_number314.i [
    i32 1, label %print_bool309.i
    i32 5, label %print_list311.i
    i32 7, label %print_tuple312.i
    i32 6, label %print_dict313.i
    i32 4, label %print_after315.i
  ]

print_bool309.i:                                  ; preds = %dict_find_after267.i
  %bool_true325.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true325.i, label %print_false327.i, label %print_true326.i

print_list311.i:                                  ; preds = %dict_find_after267.i
  %putchar1171.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple312.i:                                 ; preds = %dict_find_after267.i
  %putchar1170.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict313.i:                                  ; preds = %dict_find_after267.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id399.i = fptoui double %dict_value.i to i32
  %dict_length_ptr_base400.i = load ptr, ptr @pyib_dict_lengths, align 8
  %11 = sext i32 %dict_len_id399.i to i64
  %dict_length_ptr401.i = getelementptr inbounds i32, ptr %dict_length_ptr_base400.i, i64 %11
  %dict_len402.i = load i32, ptr %dict_length_ptr401.i, align 4
  %print_dict_keep_going4091212.not.i = icmp eq i32 %dict_len402.i, 0
  br i1 %print_dict_keep_going4091212.not.i, label %print_dict_after407.i, label %print_dict_value413.peel.i

print_dict_value413.peel.i:                       ; preds = %print_dict313.i
  %dict_key_values_slot_base415.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot416.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base415.peel.i, i64 %11
  %dict_key_values_base417.peel.i = load ptr, ptr %dict_key_values_slot416.peel.i, align 8
  %print_dict_key419.peel.i = load double, ptr %dict_key_values_base417.peel.i, align 8
  %dict_values_slot_base425.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot426.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base425.peel.i, i64 %11
  %dict_values_base427.peel.i = load ptr, ptr %dict_values_slot426.peel.i, align 8
  %print_dict_value429.peel.i = load double, ptr %dict_values_base427.peel.i, align 8
  %print_inline_number_call435.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key419.peel.i)
  %print_dict_colon436.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call437.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value429.peel.i)
  %print_dict_keep_going409.peel.not.i = icmp eq i32 %dict_len402.i, 1
  br i1 %print_dict_keep_going409.peel.not.i, label %print_dict_after407.i, label %print_dict_body406.i

print_number314.i:                                ; preds = %dict_find_after267.i
  %print_number_call441.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.78, double %dict_value.i)
  br label %print_after315.i

print_after315.i:                                 ; preds = %print_dict_after407.i, %print_false327.i, %print_true326.i, %print_number314.i, %dict_find_after267.i
  %dict_length_ptr_base476.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr477.i = getelementptr inbounds i32, ptr %dict_length_ptr_base476.i, i64 %1
  %dict_len478.i = load i32, ptr %dict_length_ptr477.i, align 4
  %dict_find_keep_going4851216.not.i = icmp eq i32 %dict_len478.i, 0
  br i1 %dict_find_keep_going4851216.not.i, label %dict_find_after483.i, label %dict_find_body482.lr.ph.i

dict_find_body482.lr.ph.i:                        ; preds = %print_after315.i
  %dict_key_values_slot_base489.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot490.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base489.i, i64 %1
  %dict_key_values_base491.i = load ptr, ptr %dict_key_values_slot490.i, align 8
  %dict_key_tags_slot_base494.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot495.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base494.i, i64 %1
  %dict_key_tags_base496.i = load ptr, ptr %dict_key_tags_slot495.i, align 8
  %xtraiter7 = and i32 %dict_len478.i, 1
  %12 = icmp eq i32 %dict_len478.i, 1
  br i1 %12, label %dict_find_after483.i.loopexit.unr-lcssa, label %dict_find_body482.lr.ph.i.new

dict_find_body482.lr.ph.i.new:                    ; preds = %dict_find_body482.lr.ph.i
  %unroll_iter10 = and i32 %dict_len478.i, -2
  br label %dict_find_body482.i

print_true326.i:                                  ; preds = %print_bool309.i
  %puts1173.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.89)
  br label %print_after315.i

print_false327.i:                                 ; preds = %print_bool309.i
  %puts1172.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.88)
  br label %print_after315.i

print_dict_body406.i:                             ; preds = %print_dict_value413.peel.i, %print_dict_body406.i
  %storemerge1213.i = phi i32 [ %print_dict_next439.i, %print_dict_body406.i ], [ 1, %print_dict_value413.peel.i ]
  %print_dict_comma_call414.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.73)
  %dict_key_values_slot_base415.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot416.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base415.i, i64 %11
  %dict_key_values_base417.i = load ptr, ptr %dict_key_values_slot416.i, align 8
  %13 = sext i32 %storemerge1213.i to i64
  %dict_key_value_ptr418.i = getelementptr inbounds double, ptr %dict_key_values_base417.i, i64 %13
  %print_dict_key419.i = load double, ptr %dict_key_value_ptr418.i, align 8
  %dict_values_slot_base425.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot426.i = getelementptr inbounds ptr, ptr %dict_values_slot_base425.i, i64 %11
  %dict_values_base427.i = load ptr, ptr %dict_values_slot426.i, align 8
  %dict_value_ptr428.i = getelementptr inbounds double, ptr %dict_values_base427.i, i64 %13
  %print_dict_value429.i = load double, ptr %dict_value_ptr428.i, align 8
  %print_inline_number_call435.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key419.i)
  %print_dict_colon436.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call437.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value429.i)
  %print_dict_next439.i = add nuw i32 %storemerge1213.i, 1
  %print_dict_keep_going409.i = icmp ult i32 %print_dict_next439.i, %dict_len402.i
  br i1 %print_dict_keep_going409.i, label %print_dict_body406.i, label %print_dict_after407.i, !llvm.loop !0

print_dict_after407.i:                            ; preds = %print_dict_body406.i, %print_dict_value413.peel.i, %print_dict313.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.87)
  br label %print_after315.i

dict_find_body482.i:                              ; preds = %dict_find_body482.i, %dict_find_body482.lr.ph.i.new
  %dict_find_next50512141218.i = phi i32 [ 0, %dict_find_body482.lr.ph.i.new ], [ %dict_find_next505.i.1, %dict_find_body482.i ]
  %dict_find_next_result50312151217.i = phi i32 [ -1, %dict_find_body482.lr.ph.i.new ], [ %dict_find_next_result503.i.1, %dict_find_body482.i ]
  %niter11 = phi i32 [ 0, %dict_find_body482.lr.ph.i.new ], [ %niter11.next.1, %dict_find_body482.i ]
  %dict_find_not_found_yet488.i = icmp eq i32 %dict_find_next_result50312151217.i, -1
  %14 = sext i32 %dict_find_next50512141218.i to i64
  %dict_key_value_ptr492.i = getelementptr inbounds double, ptr %dict_key_values_base491.i, i64 %14
  %dict_key_value493.i = load double, ptr %dict_key_value_ptr492.i, align 8
  %dict_key_tag_ptr497.i = getelementptr inbounds i32, ptr %dict_key_tags_base496.i, i64 %14
  %dict_key_tag498.i = load i32, ptr %dict_key_tag_ptr497.i, align 4
  %value_tag_eq499.i = icmp eq i32 %dict_key_tag498.i, 0
  %value_eq500.i = fcmp oeq double %dict_key_value493.i, 7.000000e+00
  %runtime_eq501.i = and i1 %value_eq500.i, %value_tag_eq499.i
  %dict_find_should_store502.i = and i1 %dict_find_not_found_yet488.i, %runtime_eq501.i
  %dict_find_next_result503.i = select i1 %dict_find_should_store502.i, i32 %dict_find_next50512141218.i, i32 %dict_find_next_result50312151217.i
  %dict_find_next505.i = or disjoint i32 %dict_find_next50512141218.i, 1
  %dict_find_not_found_yet488.i.1 = icmp eq i32 %dict_find_next_result503.i, -1
  %15 = sext i32 %dict_find_next505.i to i64
  %dict_key_value_ptr492.i.1 = getelementptr inbounds double, ptr %dict_key_values_base491.i, i64 %15
  %dict_key_value493.i.1 = load double, ptr %dict_key_value_ptr492.i.1, align 8
  %dict_key_tag_ptr497.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base496.i, i64 %15
  %dict_key_tag498.i.1 = load i32, ptr %dict_key_tag_ptr497.i.1, align 4
  %value_tag_eq499.i.1 = icmp eq i32 %dict_key_tag498.i.1, 0
  %value_eq500.i.1 = fcmp oeq double %dict_key_value493.i.1, 7.000000e+00
  %runtime_eq501.i.1 = and i1 %value_eq500.i.1, %value_tag_eq499.i.1
  %dict_find_should_store502.i.1 = and i1 %dict_find_not_found_yet488.i.1, %runtime_eq501.i.1
  %dict_find_next_result503.i.1 = select i1 %dict_find_should_store502.i.1, i32 %dict_find_next505.i, i32 %dict_find_next_result503.i
  %dict_find_next505.i.1 = add nuw i32 %dict_find_next50512141218.i, 2
  %niter11.next.1 = add i32 %niter11, 2
  %niter11.ncmp.1.not = icmp eq i32 %niter11.next.1, %unroll_iter10
  br i1 %niter11.ncmp.1.not, label %dict_find_after483.i.loopexit.unr-lcssa, label %dict_find_body482.i

dict_find_after483.i.loopexit.unr-lcssa:          ; preds = %dict_find_body482.i, %dict_find_body482.lr.ph.i
  %dict_find_next_result503.i.lcssa.ph = phi i32 [ undef, %dict_find_body482.lr.ph.i ], [ %dict_find_next_result503.i.1, %dict_find_body482.i ]
  %dict_find_next50512141218.i.unr = phi i32 [ 0, %dict_find_body482.lr.ph.i ], [ %dict_find_next505.i.1, %dict_find_body482.i ]
  %dict_find_next_result50312151217.i.unr = phi i32 [ -1, %dict_find_body482.lr.ph.i ], [ %dict_find_next_result503.i.1, %dict_find_body482.i ]
  %lcmp.mod8.not = icmp eq i32 %xtraiter7, 0
  br i1 %lcmp.mod8.not, label %dict_find_after483.i, label %dict_find_body482.i.epil

dict_find_body482.i.epil:                         ; preds = %dict_find_after483.i.loopexit.unr-lcssa
  %dict_find_not_found_yet488.i.epil = icmp eq i32 %dict_find_next_result50312151217.i.unr, -1
  %16 = sext i32 %dict_find_next50512141218.i.unr to i64
  %dict_key_value_ptr492.i.epil = getelementptr inbounds double, ptr %dict_key_values_base491.i, i64 %16
  %dict_key_value493.i.epil = load double, ptr %dict_key_value_ptr492.i.epil, align 8
  %dict_key_tag_ptr497.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base496.i, i64 %16
  %dict_key_tag498.i.epil = load i32, ptr %dict_key_tag_ptr497.i.epil, align 4
  %value_tag_eq499.i.epil = icmp eq i32 %dict_key_tag498.i.epil, 0
  %value_eq500.i.epil = fcmp oeq double %dict_key_value493.i.epil, 7.000000e+00
  %runtime_eq501.i.epil = and i1 %value_eq500.i.epil, %value_tag_eq499.i.epil
  %dict_find_should_store502.i.epil = and i1 %dict_find_not_found_yet488.i.epil, %runtime_eq501.i.epil
  %dict_find_next_result503.i.epil = select i1 %dict_find_should_store502.i.epil, i32 %dict_find_next50512141218.i.unr, i32 %dict_find_next_result50312151217.i.unr
  br label %dict_find_after483.i

dict_find_after483.i:                             ; preds = %dict_find_body482.i.epil, %dict_find_after483.i.loopexit.unr-lcssa, %print_after315.i
  %dict_find_next_result5031215.lcssa.i = phi i32 [ -1, %print_after315.i ], [ %dict_find_next_result503.i.lcssa.ph, %dict_find_after483.i.loopexit.unr-lcssa ], [ %dict_find_next_result503.i.epil, %dict_find_body482.i.epil ]
  %dict_values_slot_base507.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot508.i = getelementptr inbounds ptr, ptr %dict_values_slot_base507.i, i64 %1
  %dict_values_base509.i = load ptr, ptr %dict_values_slot508.i, align 8
  %17 = sext i32 %dict_find_next_result5031215.lcssa.i to i64
  %dict_value_ptr510.i = getelementptr inbounds double, ptr %dict_values_base509.i, i64 %17
  %dict_value_tags_slot_base511.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot512.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base511.i, i64 %1
  %dict_value_tags_base513.i = load ptr, ptr %dict_value_tags_slot512.i, align 8
  %dict_value_tag_ptr514.i = getelementptr inbounds i32, ptr %dict_value_tags_base513.i, i64 %17
  %dict_value515.i = load double, ptr %dict_value_ptr510.i, align 8
  %dict_value_tag516.i = load i32, ptr %dict_value_tag_ptr514.i, align 4
  switch i32 %dict_value_tag516.i, label %print_number532.i [
    i32 1, label %print_bool527.i
    i32 5, label %print_list529.i
    i32 7, label %print_tuple530.i
    i32 6, label %print_dict531.i
    i32 4, label %print_after533.i
  ]

print_bool527.i:                                  ; preds = %dict_find_after483.i
  %bool_true543.i = fcmp ueq double %dict_value515.i, 0.000000e+00
  br i1 %bool_true543.i, label %print_false545.i, label %print_true544.i

print_list529.i:                                  ; preds = %dict_find_after483.i
  %putchar1178.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple530.i:                                 ; preds = %dict_find_after483.i
  %putchar1177.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict531.i:                                  ; preds = %dict_find_after483.i
  %putchar1174.i = tail call i32 @putchar(i32 123)
  %dict_len_id617.i = fptoui double %dict_value515.i to i32
  %dict_length_ptr_base618.i = load ptr, ptr @pyib_dict_lengths, align 8
  %18 = sext i32 %dict_len_id617.i to i64
  %dict_length_ptr619.i = getelementptr inbounds i32, ptr %dict_length_ptr_base618.i, i64 %18
  %dict_len620.i = load i32, ptr %dict_length_ptr619.i, align 4
  %print_dict_keep_going6271221.not.i = icmp eq i32 %dict_len620.i, 0
  br i1 %print_dict_keep_going6271221.not.i, label %print_dict_after625.i, label %print_dict_value631.peel.i

print_dict_value631.peel.i:                       ; preds = %print_dict531.i
  %dict_key_values_slot_base633.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot634.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base633.peel.i, i64 %18
  %dict_key_values_base635.peel.i = load ptr, ptr %dict_key_values_slot634.peel.i, align 8
  %print_dict_key637.peel.i = load double, ptr %dict_key_values_base635.peel.i, align 8
  %dict_values_slot_base643.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot644.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base643.peel.i, i64 %18
  %dict_values_base645.peel.i = load ptr, ptr %dict_values_slot644.peel.i, align 8
  %print_dict_value647.peel.i = load double, ptr %dict_values_base645.peel.i, align 8
  %print_inline_number_call653.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key637.peel.i)
  %print_dict_colon654.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call655.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value647.peel.i)
  %print_dict_keep_going627.peel.not.i = icmp eq i32 %dict_len620.i, 1
  br i1 %print_dict_keep_going627.peel.not.i, label %print_dict_after625.i, label %print_dict_body624.i

print_number532.i:                                ; preds = %dict_find_after483.i
  %print_number_call659.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.78, double %dict_value515.i)
  br label %print_after533.i

print_after533.i:                                 ; preds = %print_dict_after625.i, %print_false545.i, %print_true544.i, %print_number532.i, %dict_find_after483.i
  %dict_length_ptr_base694.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr695.i = getelementptr inbounds i32, ptr %dict_length_ptr_base694.i, i64 %1
  %dict_len696.i = load i32, ptr %dict_length_ptr695.i, align 4
  %dict_find_keep_going7031225.not.i = icmp eq i32 %dict_len696.i, 0
  br i1 %dict_find_keep_going7031225.not.i, label %dict_find_after701.i, label %dict_find_body700.lr.ph.i

dict_find_body700.lr.ph.i:                        ; preds = %print_after533.i
  %dict_key_values_slot_base707.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot708.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base707.i, i64 %1
  %dict_key_values_base709.i = load ptr, ptr %dict_key_values_slot708.i, align 8
  %dict_key_tags_slot_base712.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot713.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base712.i, i64 %1
  %dict_key_tags_base714.i = load ptr, ptr %dict_key_tags_slot713.i, align 8
  %xtraiter12 = and i32 %dict_len696.i, 1
  %19 = icmp eq i32 %dict_len696.i, 1
  br i1 %19, label %dict_find_after701.i.loopexit.unr-lcssa, label %dict_find_body700.lr.ph.i.new

dict_find_body700.lr.ph.i.new:                    ; preds = %dict_find_body700.lr.ph.i
  %unroll_iter15 = and i32 %dict_len696.i, -2
  br label %dict_find_body700.i

print_true544.i:                                  ; preds = %print_bool527.i
  %puts1180.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.89)
  br label %print_after533.i

print_false545.i:                                 ; preds = %print_bool527.i
  %puts1179.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.88)
  br label %print_after533.i

print_dict_body624.i:                             ; preds = %print_dict_value631.peel.i, %print_dict_body624.i
  %storemerge11751222.i = phi i32 [ %print_dict_next657.i, %print_dict_body624.i ], [ 1, %print_dict_value631.peel.i ]
  %print_dict_comma_call632.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.73)
  %dict_key_values_slot_base633.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot634.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base633.i, i64 %18
  %dict_key_values_base635.i = load ptr, ptr %dict_key_values_slot634.i, align 8
  %20 = sext i32 %storemerge11751222.i to i64
  %dict_key_value_ptr636.i = getelementptr inbounds double, ptr %dict_key_values_base635.i, i64 %20
  %print_dict_key637.i = load double, ptr %dict_key_value_ptr636.i, align 8
  %dict_values_slot_base643.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot644.i = getelementptr inbounds ptr, ptr %dict_values_slot_base643.i, i64 %18
  %dict_values_base645.i = load ptr, ptr %dict_values_slot644.i, align 8
  %dict_value_ptr646.i = getelementptr inbounds double, ptr %dict_values_base645.i, i64 %20
  %print_dict_value647.i = load double, ptr %dict_value_ptr646.i, align 8
  %print_inline_number_call653.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key637.i)
  %print_dict_colon654.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call655.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value647.i)
  %print_dict_next657.i = add nuw i32 %storemerge11751222.i, 1
  %print_dict_keep_going627.i = icmp ult i32 %print_dict_next657.i, %dict_len620.i
  br i1 %print_dict_keep_going627.i, label %print_dict_body624.i, label %print_dict_after625.i, !llvm.loop !2

print_dict_after625.i:                            ; preds = %print_dict_body624.i, %print_dict_value631.peel.i, %print_dict531.i
  %puts1176.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.87)
  br label %print_after533.i

dict_find_body700.i:                              ; preds = %dict_find_body700.i, %dict_find_body700.lr.ph.i.new
  %dict_find_next72312231227.i = phi i32 [ 0, %dict_find_body700.lr.ph.i.new ], [ %dict_find_next723.i.1, %dict_find_body700.i ]
  %dict_find_next_result72112241226.i = phi i32 [ -1, %dict_find_body700.lr.ph.i.new ], [ %dict_find_next_result721.i.1, %dict_find_body700.i ]
  %niter16 = phi i32 [ 0, %dict_find_body700.lr.ph.i.new ], [ %niter16.next.1, %dict_find_body700.i ]
  %dict_find_not_found_yet706.i = icmp eq i32 %dict_find_next_result72112241226.i, -1
  %21 = sext i32 %dict_find_next72312231227.i to i64
  %dict_key_value_ptr710.i = getelementptr inbounds double, ptr %dict_key_values_base709.i, i64 %21
  %dict_key_value711.i = load double, ptr %dict_key_value_ptr710.i, align 8
  %dict_key_tag_ptr715.i = getelementptr inbounds i32, ptr %dict_key_tags_base714.i, i64 %21
  %dict_key_tag716.i = load i32, ptr %dict_key_tag_ptr715.i, align 4
  %value_tag_eq717.i = icmp eq i32 %dict_key_tag716.i, 0
  %value_eq718.i = fcmp oeq double %dict_key_value711.i, 8.000000e+00
  %runtime_eq719.i = and i1 %value_eq718.i, %value_tag_eq717.i
  %dict_find_should_store720.i = and i1 %dict_find_not_found_yet706.i, %runtime_eq719.i
  %dict_find_next_result721.i = select i1 %dict_find_should_store720.i, i32 %dict_find_next72312231227.i, i32 %dict_find_next_result72112241226.i
  %dict_find_next723.i = or disjoint i32 %dict_find_next72312231227.i, 1
  %dict_find_not_found_yet706.i.1 = icmp eq i32 %dict_find_next_result721.i, -1
  %22 = sext i32 %dict_find_next723.i to i64
  %dict_key_value_ptr710.i.1 = getelementptr inbounds double, ptr %dict_key_values_base709.i, i64 %22
  %dict_key_value711.i.1 = load double, ptr %dict_key_value_ptr710.i.1, align 8
  %dict_key_tag_ptr715.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base714.i, i64 %22
  %dict_key_tag716.i.1 = load i32, ptr %dict_key_tag_ptr715.i.1, align 4
  %value_tag_eq717.i.1 = icmp eq i32 %dict_key_tag716.i.1, 0
  %value_eq718.i.1 = fcmp oeq double %dict_key_value711.i.1, 8.000000e+00
  %runtime_eq719.i.1 = and i1 %value_eq718.i.1, %value_tag_eq717.i.1
  %dict_find_should_store720.i.1 = and i1 %dict_find_not_found_yet706.i.1, %runtime_eq719.i.1
  %dict_find_next_result721.i.1 = select i1 %dict_find_should_store720.i.1, i32 %dict_find_next723.i, i32 %dict_find_next_result721.i
  %dict_find_next723.i.1 = add nuw i32 %dict_find_next72312231227.i, 2
  %niter16.next.1 = add i32 %niter16, 2
  %niter16.ncmp.1.not = icmp eq i32 %niter16.next.1, %unroll_iter15
  br i1 %niter16.ncmp.1.not, label %dict_find_after701.i.loopexit.unr-lcssa, label %dict_find_body700.i

dict_find_after701.i.loopexit.unr-lcssa:          ; preds = %dict_find_body700.i, %dict_find_body700.lr.ph.i
  %dict_find_next_result721.i.lcssa.ph = phi i32 [ undef, %dict_find_body700.lr.ph.i ], [ %dict_find_next_result721.i.1, %dict_find_body700.i ]
  %dict_find_next72312231227.i.unr = phi i32 [ 0, %dict_find_body700.lr.ph.i ], [ %dict_find_next723.i.1, %dict_find_body700.i ]
  %dict_find_next_result72112241226.i.unr = phi i32 [ -1, %dict_find_body700.lr.ph.i ], [ %dict_find_next_result721.i.1, %dict_find_body700.i ]
  %lcmp.mod13.not = icmp eq i32 %xtraiter12, 0
  br i1 %lcmp.mod13.not, label %dict_find_after701.i, label %dict_find_body700.i.epil

dict_find_body700.i.epil:                         ; preds = %dict_find_after701.i.loopexit.unr-lcssa
  %dict_find_not_found_yet706.i.epil = icmp eq i32 %dict_find_next_result72112241226.i.unr, -1
  %23 = sext i32 %dict_find_next72312231227.i.unr to i64
  %dict_key_value_ptr710.i.epil = getelementptr inbounds double, ptr %dict_key_values_base709.i, i64 %23
  %dict_key_value711.i.epil = load double, ptr %dict_key_value_ptr710.i.epil, align 8
  %dict_key_tag_ptr715.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base714.i, i64 %23
  %dict_key_tag716.i.epil = load i32, ptr %dict_key_tag_ptr715.i.epil, align 4
  %value_tag_eq717.i.epil = icmp eq i32 %dict_key_tag716.i.epil, 0
  %value_eq718.i.epil = fcmp oeq double %dict_key_value711.i.epil, 8.000000e+00
  %runtime_eq719.i.epil = and i1 %value_eq718.i.epil, %value_tag_eq717.i.epil
  %dict_find_should_store720.i.epil = and i1 %dict_find_not_found_yet706.i.epil, %runtime_eq719.i.epil
  %dict_find_next_result721.i.epil = select i1 %dict_find_should_store720.i.epil, i32 %dict_find_next72312231227.i.unr, i32 %dict_find_next_result72112241226.i.unr
  br label %dict_find_after701.i

dict_find_after701.i:                             ; preds = %dict_find_body700.i.epil, %dict_find_after701.i.loopexit.unr-lcssa, %print_after533.i
  %dict_find_next_result7211224.lcssa.i = phi i32 [ -1, %print_after533.i ], [ %dict_find_next_result721.i.lcssa.ph, %dict_find_after701.i.loopexit.unr-lcssa ], [ %dict_find_next_result721.i.epil, %dict_find_body700.i.epil ]
  %dict_values_slot_base725.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot726.i = getelementptr inbounds ptr, ptr %dict_values_slot_base725.i, i64 %1
  %dict_values_base727.i = load ptr, ptr %dict_values_slot726.i, align 8
  %24 = sext i32 %dict_find_next_result7211224.lcssa.i to i64
  %dict_value_ptr728.i = getelementptr inbounds double, ptr %dict_values_base727.i, i64 %24
  %dict_value_tags_slot_base729.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot730.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base729.i, i64 %1
  %dict_value_tags_base731.i = load ptr, ptr %dict_value_tags_slot730.i, align 8
  %dict_value_tag_ptr732.i = getelementptr inbounds i32, ptr %dict_value_tags_base731.i, i64 %24
  %dict_value733.i = load double, ptr %dict_value_ptr728.i, align 8
  %dict_value_tag734.i = load i32, ptr %dict_value_tag_ptr732.i, align 4
  switch i32 %dict_value_tag734.i, label %print_number750.i [
    i32 1, label %print_bool745.i
    i32 5, label %print_list747.i
    i32 7, label %print_tuple748.i
    i32 6, label %print_dict749.i
    i32 4, label %print_after751.i
  ]

print_bool745.i:                                  ; preds = %dict_find_after701.i
  %bool_true761.i = fcmp ueq double %dict_value733.i, 0.000000e+00
  br i1 %bool_true761.i, label %print_false763.i, label %print_true762.i

print_list747.i:                                  ; preds = %dict_find_after701.i
  %putchar1185.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple748.i:                                 ; preds = %dict_find_after701.i
  %putchar1184.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict749.i:                                  ; preds = %dict_find_after701.i
  %putchar1181.i = tail call i32 @putchar(i32 123)
  %dict_len_id835.i = fptoui double %dict_value733.i to i32
  %dict_length_ptr_base836.i = load ptr, ptr @pyib_dict_lengths, align 8
  %25 = sext i32 %dict_len_id835.i to i64
  %dict_length_ptr837.i = getelementptr inbounds i32, ptr %dict_length_ptr_base836.i, i64 %25
  %dict_len838.i = load i32, ptr %dict_length_ptr837.i, align 4
  %print_dict_keep_going8451230.not.i = icmp eq i32 %dict_len838.i, 0
  br i1 %print_dict_keep_going8451230.not.i, label %print_dict_after843.i, label %print_dict_value849.peel.i

print_dict_value849.peel.i:                       ; preds = %print_dict749.i
  %dict_key_values_slot_base851.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot852.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base851.peel.i, i64 %25
  %dict_key_values_base853.peel.i = load ptr, ptr %dict_key_values_slot852.peel.i, align 8
  %print_dict_key855.peel.i = load double, ptr %dict_key_values_base853.peel.i, align 8
  %dict_values_slot_base861.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot862.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base861.peel.i, i64 %25
  %dict_values_base863.peel.i = load ptr, ptr %dict_values_slot862.peel.i, align 8
  %print_dict_value865.peel.i = load double, ptr %dict_values_base863.peel.i, align 8
  %print_inline_number_call871.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key855.peel.i)
  %print_dict_colon872.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call873.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value865.peel.i)
  %print_dict_keep_going845.peel.not.i = icmp eq i32 %dict_len838.i, 1
  br i1 %print_dict_keep_going845.peel.not.i, label %print_dict_after843.i, label %print_dict_body842.i

print_number750.i:                                ; preds = %dict_find_after701.i
  %print_number_call877.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.78, double %dict_value733.i)
  br label %print_after751.i

print_after751.i:                                 ; preds = %print_dict_after843.i, %print_false763.i, %print_true762.i, %print_number750.i, %dict_find_after701.i
  %dict_length_ptr_base912.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr913.i = getelementptr inbounds i32, ptr %dict_length_ptr_base912.i, i64 %1
  %dict_len914.i = load i32, ptr %dict_length_ptr913.i, align 4
  %dict_find_keep_going9211234.not.i = icmp eq i32 %dict_len914.i, 0
  br i1 %dict_find_keep_going9211234.not.i, label %dict_find_after919.i, label %dict_find_body918.lr.ph.i

dict_find_body918.lr.ph.i:                        ; preds = %print_after751.i
  %dict_key_values_slot_base925.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot926.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base925.i, i64 %1
  %dict_key_values_base927.i = load ptr, ptr %dict_key_values_slot926.i, align 8
  %dict_key_tags_slot_base930.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot931.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base930.i, i64 %1
  %dict_key_tags_base932.i = load ptr, ptr %dict_key_tags_slot931.i, align 8
  %xtraiter17 = and i32 %dict_len914.i, 1
  %26 = icmp eq i32 %dict_len914.i, 1
  br i1 %26, label %dict_find_after919.i.loopexit.unr-lcssa, label %dict_find_body918.lr.ph.i.new

dict_find_body918.lr.ph.i.new:                    ; preds = %dict_find_body918.lr.ph.i
  %unroll_iter20 = and i32 %dict_len914.i, -2
  br label %dict_find_body918.i

print_true762.i:                                  ; preds = %print_bool745.i
  %puts1187.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.89)
  br label %print_after751.i

print_false763.i:                                 ; preds = %print_bool745.i
  %puts1186.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.88)
  br label %print_after751.i

print_dict_body842.i:                             ; preds = %print_dict_value849.peel.i, %print_dict_body842.i
  %storemerge11821231.i = phi i32 [ %print_dict_next875.i, %print_dict_body842.i ], [ 1, %print_dict_value849.peel.i ]
  %print_dict_comma_call850.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.73)
  %dict_key_values_slot_base851.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot852.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base851.i, i64 %25
  %dict_key_values_base853.i = load ptr, ptr %dict_key_values_slot852.i, align 8
  %27 = sext i32 %storemerge11821231.i to i64
  %dict_key_value_ptr854.i = getelementptr inbounds double, ptr %dict_key_values_base853.i, i64 %27
  %print_dict_key855.i = load double, ptr %dict_key_value_ptr854.i, align 8
  %dict_values_slot_base861.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot862.i = getelementptr inbounds ptr, ptr %dict_values_slot_base861.i, i64 %25
  %dict_values_base863.i = load ptr, ptr %dict_values_slot862.i, align 8
  %dict_value_ptr864.i = getelementptr inbounds double, ptr %dict_values_base863.i, i64 %27
  %print_dict_value865.i = load double, ptr %dict_value_ptr864.i, align 8
  %print_inline_number_call871.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key855.i)
  %print_dict_colon872.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call873.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value865.i)
  %print_dict_next875.i = add nuw i32 %storemerge11821231.i, 1
  %print_dict_keep_going845.i = icmp ult i32 %print_dict_next875.i, %dict_len838.i
  br i1 %print_dict_keep_going845.i, label %print_dict_body842.i, label %print_dict_after843.i, !llvm.loop !3

print_dict_after843.i:                            ; preds = %print_dict_body842.i, %print_dict_value849.peel.i, %print_dict749.i
  %puts1183.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.87)
  br label %print_after751.i

dict_find_body918.i:                              ; preds = %dict_find_body918.i, %dict_find_body918.lr.ph.i.new
  %dict_find_next94112321236.i = phi i32 [ 0, %dict_find_body918.lr.ph.i.new ], [ %dict_find_next941.i.1, %dict_find_body918.i ]
  %dict_find_next_result93912331235.i = phi i32 [ -1, %dict_find_body918.lr.ph.i.new ], [ %dict_find_next_result939.i.1, %dict_find_body918.i ]
  %niter21 = phi i32 [ 0, %dict_find_body918.lr.ph.i.new ], [ %niter21.next.1, %dict_find_body918.i ]
  %dict_find_not_found_yet924.i = icmp eq i32 %dict_find_next_result93912331235.i, -1
  %28 = sext i32 %dict_find_next94112321236.i to i64
  %dict_key_value_ptr928.i = getelementptr inbounds double, ptr %dict_key_values_base927.i, i64 %28
  %dict_key_value929.i = load double, ptr %dict_key_value_ptr928.i, align 8
  %dict_key_tag_ptr933.i = getelementptr inbounds i32, ptr %dict_key_tags_base932.i, i64 %28
  %dict_key_tag934.i = load i32, ptr %dict_key_tag_ptr933.i, align 4
  %value_tag_eq935.i = icmp eq i32 %dict_key_tag934.i, 0
  %value_eq936.i = fcmp oeq double %dict_key_value929.i, 2.400000e+01
  %runtime_eq937.i = and i1 %value_eq936.i, %value_tag_eq935.i
  %dict_find_should_store938.i = and i1 %dict_find_not_found_yet924.i, %runtime_eq937.i
  %dict_find_next_result939.i = select i1 %dict_find_should_store938.i, i32 %dict_find_next94112321236.i, i32 %dict_find_next_result93912331235.i
  %dict_find_next941.i = or disjoint i32 %dict_find_next94112321236.i, 1
  %dict_find_not_found_yet924.i.1 = icmp eq i32 %dict_find_next_result939.i, -1
  %29 = sext i32 %dict_find_next941.i to i64
  %dict_key_value_ptr928.i.1 = getelementptr inbounds double, ptr %dict_key_values_base927.i, i64 %29
  %dict_key_value929.i.1 = load double, ptr %dict_key_value_ptr928.i.1, align 8
  %dict_key_tag_ptr933.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base932.i, i64 %29
  %dict_key_tag934.i.1 = load i32, ptr %dict_key_tag_ptr933.i.1, align 4
  %value_tag_eq935.i.1 = icmp eq i32 %dict_key_tag934.i.1, 0
  %value_eq936.i.1 = fcmp oeq double %dict_key_value929.i.1, 2.400000e+01
  %runtime_eq937.i.1 = and i1 %value_eq936.i.1, %value_tag_eq935.i.1
  %dict_find_should_store938.i.1 = and i1 %dict_find_not_found_yet924.i.1, %runtime_eq937.i.1
  %dict_find_next_result939.i.1 = select i1 %dict_find_should_store938.i.1, i32 %dict_find_next941.i, i32 %dict_find_next_result939.i
  %dict_find_next941.i.1 = add nuw i32 %dict_find_next94112321236.i, 2
  %niter21.next.1 = add i32 %niter21, 2
  %niter21.ncmp.1.not = icmp eq i32 %niter21.next.1, %unroll_iter20
  br i1 %niter21.ncmp.1.not, label %dict_find_after919.i.loopexit.unr-lcssa, label %dict_find_body918.i

dict_find_after919.i.loopexit.unr-lcssa:          ; preds = %dict_find_body918.i, %dict_find_body918.lr.ph.i
  %dict_find_next_result939.i.lcssa.ph = phi i32 [ undef, %dict_find_body918.lr.ph.i ], [ %dict_find_next_result939.i.1, %dict_find_body918.i ]
  %dict_find_next94112321236.i.unr = phi i32 [ 0, %dict_find_body918.lr.ph.i ], [ %dict_find_next941.i.1, %dict_find_body918.i ]
  %dict_find_next_result93912331235.i.unr = phi i32 [ -1, %dict_find_body918.lr.ph.i ], [ %dict_find_next_result939.i.1, %dict_find_body918.i ]
  %lcmp.mod18.not = icmp eq i32 %xtraiter17, 0
  br i1 %lcmp.mod18.not, label %dict_find_after919.i, label %dict_find_body918.i.epil

dict_find_body918.i.epil:                         ; preds = %dict_find_after919.i.loopexit.unr-lcssa
  %dict_find_not_found_yet924.i.epil = icmp eq i32 %dict_find_next_result93912331235.i.unr, -1
  %30 = sext i32 %dict_find_next94112321236.i.unr to i64
  %dict_key_value_ptr928.i.epil = getelementptr inbounds double, ptr %dict_key_values_base927.i, i64 %30
  %dict_key_value929.i.epil = load double, ptr %dict_key_value_ptr928.i.epil, align 8
  %dict_key_tag_ptr933.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base932.i, i64 %30
  %dict_key_tag934.i.epil = load i32, ptr %dict_key_tag_ptr933.i.epil, align 4
  %value_tag_eq935.i.epil = icmp eq i32 %dict_key_tag934.i.epil, 0
  %value_eq936.i.epil = fcmp oeq double %dict_key_value929.i.epil, 2.400000e+01
  %runtime_eq937.i.epil = and i1 %value_eq936.i.epil, %value_tag_eq935.i.epil
  %dict_find_should_store938.i.epil = and i1 %dict_find_not_found_yet924.i.epil, %runtime_eq937.i.epil
  %dict_find_next_result939.i.epil = select i1 %dict_find_should_store938.i.epil, i32 %dict_find_next94112321236.i.unr, i32 %dict_find_next_result93912331235.i.unr
  br label %dict_find_after919.i

dict_find_after919.i:                             ; preds = %dict_find_body918.i.epil, %dict_find_after919.i.loopexit.unr-lcssa, %print_after751.i
  %dict_find_next_result9391233.lcssa.i = phi i32 [ -1, %print_after751.i ], [ %dict_find_next_result939.i.lcssa.ph, %dict_find_after919.i.loopexit.unr-lcssa ], [ %dict_find_next_result939.i.epil, %dict_find_body918.i.epil ]
  %dict_values_slot_base943.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot944.i = getelementptr inbounds ptr, ptr %dict_values_slot_base943.i, i64 %1
  %dict_values_base945.i = load ptr, ptr %dict_values_slot944.i, align 8
  %31 = sext i32 %dict_find_next_result9391233.lcssa.i to i64
  %dict_value_ptr946.i = getelementptr inbounds double, ptr %dict_values_base945.i, i64 %31
  %dict_value_tags_slot_base947.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot948.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base947.i, i64 %1
  %dict_value_tags_base949.i = load ptr, ptr %dict_value_tags_slot948.i, align 8
  %dict_value_tag_ptr950.i = getelementptr inbounds i32, ptr %dict_value_tags_base949.i, i64 %31
  %dict_value951.i = load double, ptr %dict_value_ptr946.i, align 8
  %dict_value_tag952.i = load i32, ptr %dict_value_tag_ptr950.i, align 4
  switch i32 %dict_value_tag952.i, label %print_number968.i [
    i32 1, label %print_bool963.i
    i32 5, label %print_list965.i
    i32 7, label %print_tuple966.i
    i32 6, label %print_dict967.i
    i32 4, label %py_main.exit
  ]

print_bool963.i:                                  ; preds = %dict_find_after919.i
  %bool_true979.i = fcmp ueq double %dict_value951.i, 0.000000e+00
  br i1 %bool_true979.i, label %print_false981.i, label %print_true980.i

print_list965.i:                                  ; preds = %dict_find_after919.i
  %putchar1192.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple966.i:                                 ; preds = %dict_find_after919.i
  %putchar1191.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict967.i:                                  ; preds = %dict_find_after919.i
  %putchar1188.i = tail call i32 @putchar(i32 123)
  %dict_len_id1053.i = fptoui double %dict_value951.i to i32
  %dict_length_ptr_base1054.i = load ptr, ptr @pyib_dict_lengths, align 8
  %32 = sext i32 %dict_len_id1053.i to i64
  %dict_length_ptr1055.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1054.i, i64 %32
  %dict_len1056.i = load i32, ptr %dict_length_ptr1055.i, align 4
  %print_dict_keep_going10631239.not.i = icmp eq i32 %dict_len1056.i, 0
  br i1 %print_dict_keep_going10631239.not.i, label %print_dict_after1061.i, label %print_dict_value1067.peel.i

print_dict_value1067.peel.i:                      ; preds = %print_dict967.i
  %dict_key_values_slot_base1069.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1070.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1069.peel.i, i64 %32
  %dict_key_values_base1071.peel.i = load ptr, ptr %dict_key_values_slot1070.peel.i, align 8
  %print_dict_key1073.peel.i = load double, ptr %dict_key_values_base1071.peel.i, align 8
  %dict_values_slot_base1079.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1080.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1079.peel.i, i64 %32
  %dict_values_base1081.peel.i = load ptr, ptr %dict_values_slot1080.peel.i, align 8
  %print_dict_value1083.peel.i = load double, ptr %dict_values_base1081.peel.i, align 8
  %print_inline_number_call1089.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key1073.peel.i)
  %print_dict_colon1090.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call1091.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value1083.peel.i)
  %print_dict_keep_going1063.peel.not.i = icmp eq i32 %dict_len1056.i, 1
  br i1 %print_dict_keep_going1063.peel.not.i, label %print_dict_after1061.i, label %print_dict_body1060.i

print_number968.i:                                ; preds = %dict_find_after919.i
  %print_number_call1095.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.78, double %dict_value951.i)
  br label %py_main.exit

print_true980.i:                                  ; preds = %print_bool963.i
  %puts1194.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.89)
  br label %py_main.exit

print_false981.i:                                 ; preds = %print_bool963.i
  %puts1193.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.88)
  br label %py_main.exit

print_dict_body1060.i:                            ; preds = %print_dict_value1067.peel.i, %print_dict_body1060.i
  %storemerge11891240.i = phi i32 [ %print_dict_next1093.i, %print_dict_body1060.i ], [ 1, %print_dict_value1067.peel.i ]
  %print_dict_comma_call1068.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.73)
  %dict_key_values_slot_base1069.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1070.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1069.i, i64 %32
  %dict_key_values_base1071.i = load ptr, ptr %dict_key_values_slot1070.i, align 8
  %33 = sext i32 %storemerge11891240.i to i64
  %dict_key_value_ptr1072.i = getelementptr inbounds double, ptr %dict_key_values_base1071.i, i64 %33
  %print_dict_key1073.i = load double, ptr %dict_key_value_ptr1072.i, align 8
  %dict_values_slot_base1079.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1080.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1079.i, i64 %32
  %dict_values_base1081.i = load ptr, ptr %dict_values_slot1080.i, align 8
  %dict_value_ptr1082.i = getelementptr inbounds double, ptr %dict_values_base1081.i, i64 %33
  %print_dict_value1083.i = load double, ptr %dict_value_ptr1082.i, align 8
  %print_inline_number_call1089.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_key1073.i)
  %print_dict_colon1090.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.75)
  %print_inline_number_call1091.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.76, double %print_dict_value1083.i)
  %print_dict_next1093.i = add nuw i32 %storemerge11891240.i, 1
  %print_dict_keep_going1063.i = icmp ult i32 %print_dict_next1093.i, %dict_len1056.i
  br i1 %print_dict_keep_going1063.i, label %print_dict_body1060.i, label %print_dict_after1061.i, !llvm.loop !4

print_dict_after1061.i:                           ; preds = %print_dict_body1060.i, %print_dict_value1067.peel.i, %print_dict967.i
  %puts1190.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.87)
  br label %py_main.exit

py_main.exit:                                     ; preds = %dict_find_after919.i, %print_number968.i, %print_true980.i, %print_false981.i, %print_dict_after1061.i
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
