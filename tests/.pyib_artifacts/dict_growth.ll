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
@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@dict_comma.80 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.82 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.83 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.86 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.98 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.99 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.100 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.101 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 16)
  %string_lengths_alloc = tail call ptr @malloc(i32 8)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str.101, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str.100, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 5, ptr %string_init_len_slot2, align 4
  %dict_id.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id.i = add i32 %dict_id.i, 1
  store i32 %next_dict_id.i, ptr @pyib_next_dict_id, align 4
  %dict_table_capacity.i = load i32, ptr @pyib_dict_table_capacity, align 4
  %dict_table_needs_growth.not.i = icmp ult i32 %dict_id.i, %dict_table_capacity.i
  br i1 %dict_table_needs_growth.not.i, label %dict_table_grow_after.i, label %dict_table_grow.i

b50.i:                                            ; preds = %dict_grow_after.i
  %dict_length_ptr_base158.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr159.i = getelementptr inbounds i32, ptr %dict_length_ptr_base158.i, i64 %1
  %dict_len160.i = load i32, ptr %dict_length_ptr159.i, align 4
  %len_f64.i = uitofp i32 %dict_len160.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.86, double %len_f64.i)
  %dict_length_ptr_base260.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr261.i = getelementptr inbounds i32, ptr %dict_length_ptr_base260.i, i64 %1
  %dict_len262.i = load i32, ptr %dict_length_ptr261.i, align 4
  %dict_find_keep_going2691255.not.i = icmp eq i32 %dict_len262.i, 0
  br i1 %dict_find_keep_going2691255.not.i, label %dict_find_after267.i, label %dict_find_body266.lr.ph.i

dict_find_body266.lr.ph.i:                        ; preds = %b50.i
  %dict_key_values_slot_base273.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot274.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base273.i, i64 %1
  %dict_key_values_base275.i = load ptr, ptr %dict_key_values_slot274.i, align 8
  %dict_key_tags_slot_base278.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot279.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base278.i, i64 %1
  %dict_key_tags_base280.i = load ptr, ptr %dict_key_tags_slot279.i, align 8
  %xtraiter4 = and i32 %dict_len262.i, 1
  %0 = icmp eq i32 %dict_len262.i, 1
  br i1 %0, label %dict_find_after267.i.loopexit.unr-lcssa, label %dict_find_body266.lr.ph.i.new

dict_find_body266.lr.ph.i.new:                    ; preds = %dict_find_body266.lr.ph.i
  %unroll_iter7 = and i32 %dict_len262.i, -2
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
  br label %for28_yield.i

for28_yield.i:                                    ; preds = %dict_grow_after.i, %dict_table_grow_after.i
  %iter_next12491251.i = phi double [ %iter_next.i, %dict_grow_after.i ], [ 0.000000e+00, %dict_table_grow_after.i ]
  %iter_next.i = fadd double %iter_next12491251.i, 1.000000e+00
  %dict_length_ptr_base111.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr112.i = getelementptr inbounds i32, ptr %dict_length_ptr_base111.i, i64 %1
  %dict_len.i = load i32, ptr %dict_length_ptr112.i, align 4
  %dict_find_keep_going1245.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going1245.not.i, label %dict_find_after.i, label %dict_find_body.lr.ph.i

dict_find_body.lr.ph.i:                           ; preds = %for28_yield.i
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
  %dict_find_next12431247.i = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result12441246.i = phi i32 [ -1, %dict_find_body.lr.ph.i.new ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %niter = phi i32 [ 0, %dict_find_body.lr.ph.i.new ], [ %niter.next.1, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result12441246.i, -1
  %3 = sext i32 %dict_find_next12431247.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %3
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %3
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, 0
  %value_eq.i = fcmp oeq double %dict_key_value.i, %iter_next12491251.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next12431247.i, i32 %dict_find_next_result12441246.i
  %dict_find_next.i = or disjoint i32 %dict_find_next12431247.i, 1
  %dict_find_not_found_yet.i.1 = icmp eq i32 %dict_find_next_result.i, -1
  %4 = sext i32 %dict_find_next.i to i64
  %dict_key_value_ptr.i.1 = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %4
  %dict_key_value.i.1 = load double, ptr %dict_key_value_ptr.i.1, align 8
  %dict_key_tag_ptr.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %4
  %dict_key_tag.i.1 = load i32, ptr %dict_key_tag_ptr.i.1, align 4
  %value_tag_eq.i.1 = icmp eq i32 %dict_key_tag.i.1, 0
  %value_eq.i.1 = fcmp oeq double %dict_key_value.i.1, %iter_next12491251.i
  %runtime_eq.i.1 = and i1 %value_eq.i.1, %value_tag_eq.i.1
  %dict_find_should_store.i.1 = and i1 %dict_find_not_found_yet.i.1, %runtime_eq.i.1
  %dict_find_next_result.i.1 = select i1 %dict_find_should_store.i.1, i32 %dict_find_next.i, i32 %dict_find_next_result.i
  %dict_find_next.i.1 = add nuw i32 %dict_find_next12431247.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i

dict_find_after.i.loopexit.unr-lcssa:             ; preds = %dict_find_body.i, %dict_find_body.lr.ph.i
  %dict_find_next_result.i.lcssa.ph = phi i32 [ undef, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %dict_find_next12431247.i.unr = phi i32 [ 0, %dict_find_body.lr.ph.i ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result12441246.i.unr = phi i32 [ -1, %dict_find_body.lr.ph.i ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after.i, label %dict_find_body.i.epil

dict_find_body.i.epil:                            ; preds = %dict_find_after.i.loopexit.unr-lcssa
  %dict_find_not_found_yet.i.epil = icmp eq i32 %dict_find_next_result12441246.i.unr, -1
  %5 = sext i32 %dict_find_next12431247.i.unr to i64
  %dict_key_value_ptr.i.epil = getelementptr inbounds double, ptr %dict_key_values_base.i, i64 %5
  %dict_key_value.i.epil = load double, ptr %dict_key_value_ptr.i.epil, align 8
  %dict_key_tag_ptr.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base.i, i64 %5
  %dict_key_tag.i.epil = load i32, ptr %dict_key_tag_ptr.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %dict_key_tag.i.epil, 0
  %value_eq.i.epil = fcmp oeq double %dict_key_value.i.epil, %iter_next12491251.i
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %dict_find_should_store.i.epil = and i1 %dict_find_not_found_yet.i.epil, %runtime_eq.i.epil
  %dict_find_next_result.i.epil = select i1 %dict_find_should_store.i.epil, i32 %dict_find_next12431247.i.unr, i32 %dict_find_next_result12441246.i.unr
  br label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i.epil, %dict_find_after.i.loopexit.unr-lcssa, %for28_yield.i
  %dict_find_next_result1244.lcssa.i = phi i32 [ -1, %for28_yield.i ], [ %dict_find_next_result.i.lcssa.ph, %dict_find_after.i.loopexit.unr-lcssa ], [ %dict_find_next_result.i.epil, %dict_find_body.i.epil ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result1244.lcssa.i, -1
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
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result1244.lcssa.i
  %dict_key_values_slot_base134.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot135.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base134.i, i64 %1
  %dict_key_values_base136.i = load ptr, ptr %dict_key_values_slot135.i, align 8
  %6 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr137.i = getelementptr inbounds double, ptr %dict_key_values_base136.i, i64 %6
  store double %iter_next12491251.i, ptr %dict_key_value_ptr137.i, align 8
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
  %iter_has_next_pos.i = fcmp olt double %iter_next.i, 2.500000e+01
  br i1 %iter_has_next_pos.i, label %for28_yield.i, label %b50.i

dict_find_body266.i:                              ; preds = %dict_find_body266.i, %dict_find_body266.lr.ph.i.new
  %dict_find_next28912531257.i = phi i32 [ 0, %dict_find_body266.lr.ph.i.new ], [ %dict_find_next289.i.1, %dict_find_body266.i ]
  %dict_find_next_result28712541256.i = phi i32 [ -1, %dict_find_body266.lr.ph.i.new ], [ %dict_find_next_result287.i.1, %dict_find_body266.i ]
  %niter8 = phi i32 [ 0, %dict_find_body266.lr.ph.i.new ], [ %niter8.next.1, %dict_find_body266.i ]
  %dict_find_not_found_yet272.i = icmp eq i32 %dict_find_next_result28712541256.i, -1
  %7 = sext i32 %dict_find_next28912531257.i to i64
  %dict_key_value_ptr276.i = getelementptr inbounds double, ptr %dict_key_values_base275.i, i64 %7
  %dict_key_value277.i = load double, ptr %dict_key_value_ptr276.i, align 8
  %dict_key_tag_ptr281.i = getelementptr inbounds i32, ptr %dict_key_tags_base280.i, i64 %7
  %dict_key_tag282.i = load i32, ptr %dict_key_tag_ptr281.i, align 4
  %value_tag_eq283.i = icmp eq i32 %dict_key_tag282.i, 0
  %value_eq284.i = fcmp oeq double %dict_key_value277.i, 0.000000e+00
  %runtime_eq285.i = and i1 %value_eq284.i, %value_tag_eq283.i
  %dict_find_should_store286.i = and i1 %dict_find_not_found_yet272.i, %runtime_eq285.i
  %dict_find_next_result287.i = select i1 %dict_find_should_store286.i, i32 %dict_find_next28912531257.i, i32 %dict_find_next_result28712541256.i
  %dict_find_next289.i = or disjoint i32 %dict_find_next28912531257.i, 1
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
  %dict_find_next289.i.1 = add nuw i32 %dict_find_next28912531257.i, 2
  %niter8.next.1 = add i32 %niter8, 2
  %niter8.ncmp.1.not = icmp eq i32 %niter8.next.1, %unroll_iter7
  br i1 %niter8.ncmp.1.not, label %dict_find_after267.i.loopexit.unr-lcssa, label %dict_find_body266.i

dict_find_after267.i.loopexit.unr-lcssa:          ; preds = %dict_find_body266.i, %dict_find_body266.lr.ph.i
  %dict_find_next_result287.i.lcssa.ph = phi i32 [ undef, %dict_find_body266.lr.ph.i ], [ %dict_find_next_result287.i.1, %dict_find_body266.i ]
  %dict_find_next28912531257.i.unr = phi i32 [ 0, %dict_find_body266.lr.ph.i ], [ %dict_find_next289.i.1, %dict_find_body266.i ]
  %dict_find_next_result28712541256.i.unr = phi i32 [ -1, %dict_find_body266.lr.ph.i ], [ %dict_find_next_result287.i.1, %dict_find_body266.i ]
  %lcmp.mod5.not = icmp eq i32 %xtraiter4, 0
  br i1 %lcmp.mod5.not, label %dict_find_after267.i, label %dict_find_body266.i.epil

dict_find_body266.i.epil:                         ; preds = %dict_find_after267.i.loopexit.unr-lcssa
  %dict_find_not_found_yet272.i.epil = icmp eq i32 %dict_find_next_result28712541256.i.unr, -1
  %9 = sext i32 %dict_find_next28912531257.i.unr to i64
  %dict_key_value_ptr276.i.epil = getelementptr inbounds double, ptr %dict_key_values_base275.i, i64 %9
  %dict_key_value277.i.epil = load double, ptr %dict_key_value_ptr276.i.epil, align 8
  %dict_key_tag_ptr281.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base280.i, i64 %9
  %dict_key_tag282.i.epil = load i32, ptr %dict_key_tag_ptr281.i.epil, align 4
  %value_tag_eq283.i.epil = icmp eq i32 %dict_key_tag282.i.epil, 0
  %value_eq284.i.epil = fcmp oeq double %dict_key_value277.i.epil, 0.000000e+00
  %runtime_eq285.i.epil = and i1 %value_eq284.i.epil, %value_tag_eq283.i.epil
  %dict_find_should_store286.i.epil = and i1 %dict_find_not_found_yet272.i.epil, %runtime_eq285.i.epil
  %dict_find_next_result287.i.epil = select i1 %dict_find_should_store286.i.epil, i32 %dict_find_next28912531257.i.unr, i32 %dict_find_next_result28712541256.i.unr
  br label %dict_find_after267.i

dict_find_after267.i:                             ; preds = %dict_find_body266.i.epil, %dict_find_after267.i.loopexit.unr-lcssa, %b50.i
  %dict_find_next_result2871254.lcssa.i = phi i32 [ -1, %b50.i ], [ %dict_find_next_result287.i.lcssa.ph, %dict_find_after267.i.loopexit.unr-lcssa ], [ %dict_find_next_result287.i.epil, %dict_find_body266.i.epil ]
  %dict_values_slot_base291.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot292.i = getelementptr inbounds ptr, ptr %dict_values_slot_base291.i, i64 %1
  %dict_values_base293.i = load ptr, ptr %dict_values_slot292.i, align 8
  %10 = sext i32 %dict_find_next_result2871254.lcssa.i to i64
  %dict_value_ptr294.i = getelementptr inbounds double, ptr %dict_values_base293.i, i64 %10
  %dict_value_tags_slot_base295.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot296.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base295.i, i64 %1
  %dict_value_tags_base297.i = load ptr, ptr %dict_value_tags_slot296.i, align 8
  %dict_value_tag_ptr298.i = getelementptr inbounds i32, ptr %dict_value_tags_base297.i, i64 %10
  %dict_value.i = load double, ptr %dict_value_ptr294.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr298.i, align 4
  switch i32 %dict_value_tag.i, label %print_number315.i [
    i32 1, label %print_bool309.i
    i32 5, label %print_list311.i
    i32 7, label %print_tuple312.i
    i32 6, label %print_dict313.i
    i32 4, label %print_string310.i
    i32 10, label %print_none314.i
  ]

print_bool309.i:                                  ; preds = %dict_find_after267.i
  %bool_true328.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true328.i, label %print_false330.i, label %print_true329.i

print_string310.i:                                ; preds = %dict_find_after267.i
  %string_id333.i = fptoui double %dict_value.i to i32
  %string_ptrs_base334.i = load ptr, ptr @pyib_string_ptrs, align 8
  %11 = sext i32 %string_id333.i to i64
  %string_ptr_slot335.i = getelementptr inbounds ptr, ptr %string_ptrs_base334.i, i64 %11
  %string_ptr336.i = load ptr, ptr %string_ptr_slot335.i, align 8
  %puts1210.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr336.i)
  br label %print_after316.i

print_list311.i:                                  ; preds = %dict_find_after267.i
  %putchar1213.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple312.i:                                 ; preds = %dict_find_after267.i
  %putchar1212.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict313.i:                                  ; preds = %dict_find_after267.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id405.i = fptoui double %dict_value.i to i32
  %dict_length_ptr_base406.i = load ptr, ptr @pyib_dict_lengths, align 8
  %12 = sext i32 %dict_len_id405.i to i64
  %dict_length_ptr407.i = getelementptr inbounds i32, ptr %dict_length_ptr_base406.i, i64 %12
  %dict_len408.i = load i32, ptr %dict_length_ptr407.i, align 4
  %print_dict_keep_going4151260.not.i = icmp eq i32 %dict_len408.i, 0
  br i1 %print_dict_keep_going4151260.not.i, label %print_dict_after413.i, label %print_dict_value419.peel.i

print_dict_value419.peel.i:                       ; preds = %print_dict313.i
  %dict_key_values_slot_base421.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot422.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base421.peel.i, i64 %12
  %dict_key_values_base423.peel.i = load ptr, ptr %dict_key_values_slot422.peel.i, align 8
  %print_dict_key425.peel.i = load double, ptr %dict_key_values_base423.peel.i, align 8
  %dict_values_slot_base431.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot432.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base431.peel.i, i64 %12
  %dict_values_base433.peel.i = load ptr, ptr %dict_values_slot432.peel.i, align 8
  %print_dict_value435.peel.i = load double, ptr %dict_values_base433.peel.i, align 8
  %print_inline_number_call441.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key425.peel.i)
  %print_dict_colon442.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call443.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value435.peel.i)
  %print_dict_keep_going415.peel.not.i = icmp eq i32 %dict_len408.i, 1
  br i1 %print_dict_keep_going415.peel.not.i, label %print_dict_after413.i, label %print_dict_body412.i

print_none314.i:                                  ; preds = %dict_find_after267.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.98)
  br label %print_after316.i

print_number315.i:                                ; preds = %dict_find_after267.i
  %print_number_call448.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.86, double %dict_value.i)
  br label %print_after316.i

print_after316.i:                                 ; preds = %print_dict_after413.i, %print_false330.i, %print_true329.i, %print_number315.i, %print_none314.i, %print_string310.i
  %dict_length_ptr_base483.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr484.i = getelementptr inbounds i32, ptr %dict_length_ptr_base483.i, i64 %1
  %dict_len485.i = load i32, ptr %dict_length_ptr484.i, align 4
  %dict_find_keep_going4921264.not.i = icmp eq i32 %dict_len485.i, 0
  br i1 %dict_find_keep_going4921264.not.i, label %dict_find_after490.i, label %dict_find_body489.lr.ph.i

dict_find_body489.lr.ph.i:                        ; preds = %print_after316.i
  %dict_key_values_slot_base496.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot497.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base496.i, i64 %1
  %dict_key_values_base498.i = load ptr, ptr %dict_key_values_slot497.i, align 8
  %dict_key_tags_slot_base501.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot502.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base501.i, i64 %1
  %dict_key_tags_base503.i = load ptr, ptr %dict_key_tags_slot502.i, align 8
  %xtraiter9 = and i32 %dict_len485.i, 1
  %13 = icmp eq i32 %dict_len485.i, 1
  br i1 %13, label %dict_find_after490.i.loopexit.unr-lcssa, label %dict_find_body489.lr.ph.i.new

dict_find_body489.lr.ph.i.new:                    ; preds = %dict_find_body489.lr.ph.i
  %unroll_iter12 = and i32 %dict_len485.i, -2
  br label %dict_find_body489.i

print_true329.i:                                  ; preds = %print_bool309.i
  %puts1215.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.101)
  br label %print_after316.i

print_false330.i:                                 ; preds = %print_bool309.i
  %puts1214.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.100)
  br label %print_after316.i

print_dict_body412.i:                             ; preds = %print_dict_value419.peel.i, %print_dict_body412.i
  %storemerge1261.i = phi i32 [ %print_dict_next445.i, %print_dict_body412.i ], [ 1, %print_dict_value419.peel.i ]
  %print_dict_comma_call420.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %dict_key_values_slot_base421.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot422.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base421.i, i64 %12
  %dict_key_values_base423.i = load ptr, ptr %dict_key_values_slot422.i, align 8
  %14 = sext i32 %storemerge1261.i to i64
  %dict_key_value_ptr424.i = getelementptr inbounds double, ptr %dict_key_values_base423.i, i64 %14
  %print_dict_key425.i = load double, ptr %dict_key_value_ptr424.i, align 8
  %dict_values_slot_base431.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot432.i = getelementptr inbounds ptr, ptr %dict_values_slot_base431.i, i64 %12
  %dict_values_base433.i = load ptr, ptr %dict_values_slot432.i, align 8
  %dict_value_ptr434.i = getelementptr inbounds double, ptr %dict_values_base433.i, i64 %14
  %print_dict_value435.i = load double, ptr %dict_value_ptr434.i, align 8
  %print_inline_number_call441.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key425.i)
  %print_dict_colon442.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call443.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value435.i)
  %print_dict_next445.i = add nuw i32 %storemerge1261.i, 1
  %print_dict_keep_going415.i = icmp ult i32 %print_dict_next445.i, %dict_len408.i
  br i1 %print_dict_keep_going415.i, label %print_dict_body412.i, label %print_dict_after413.i, !llvm.loop !0

print_dict_after413.i:                            ; preds = %print_dict_body412.i, %print_dict_value419.peel.i, %print_dict313.i
  %puts1211.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.99)
  br label %print_after316.i

dict_find_body489.i:                              ; preds = %dict_find_body489.i, %dict_find_body489.lr.ph.i.new
  %dict_find_next51212621266.i = phi i32 [ 0, %dict_find_body489.lr.ph.i.new ], [ %dict_find_next512.i.1, %dict_find_body489.i ]
  %dict_find_next_result51012631265.i = phi i32 [ -1, %dict_find_body489.lr.ph.i.new ], [ %dict_find_next_result510.i.1, %dict_find_body489.i ]
  %niter13 = phi i32 [ 0, %dict_find_body489.lr.ph.i.new ], [ %niter13.next.1, %dict_find_body489.i ]
  %dict_find_not_found_yet495.i = icmp eq i32 %dict_find_next_result51012631265.i, -1
  %15 = sext i32 %dict_find_next51212621266.i to i64
  %dict_key_value_ptr499.i = getelementptr inbounds double, ptr %dict_key_values_base498.i, i64 %15
  %dict_key_value500.i = load double, ptr %dict_key_value_ptr499.i, align 8
  %dict_key_tag_ptr504.i = getelementptr inbounds i32, ptr %dict_key_tags_base503.i, i64 %15
  %dict_key_tag505.i = load i32, ptr %dict_key_tag_ptr504.i, align 4
  %value_tag_eq506.i = icmp eq i32 %dict_key_tag505.i, 0
  %value_eq507.i = fcmp oeq double %dict_key_value500.i, 7.000000e+00
  %runtime_eq508.i = and i1 %value_eq507.i, %value_tag_eq506.i
  %dict_find_should_store509.i = and i1 %dict_find_not_found_yet495.i, %runtime_eq508.i
  %dict_find_next_result510.i = select i1 %dict_find_should_store509.i, i32 %dict_find_next51212621266.i, i32 %dict_find_next_result51012631265.i
  %dict_find_next512.i = or disjoint i32 %dict_find_next51212621266.i, 1
  %dict_find_not_found_yet495.i.1 = icmp eq i32 %dict_find_next_result510.i, -1
  %16 = sext i32 %dict_find_next512.i to i64
  %dict_key_value_ptr499.i.1 = getelementptr inbounds double, ptr %dict_key_values_base498.i, i64 %16
  %dict_key_value500.i.1 = load double, ptr %dict_key_value_ptr499.i.1, align 8
  %dict_key_tag_ptr504.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base503.i, i64 %16
  %dict_key_tag505.i.1 = load i32, ptr %dict_key_tag_ptr504.i.1, align 4
  %value_tag_eq506.i.1 = icmp eq i32 %dict_key_tag505.i.1, 0
  %value_eq507.i.1 = fcmp oeq double %dict_key_value500.i.1, 7.000000e+00
  %runtime_eq508.i.1 = and i1 %value_eq507.i.1, %value_tag_eq506.i.1
  %dict_find_should_store509.i.1 = and i1 %dict_find_not_found_yet495.i.1, %runtime_eq508.i.1
  %dict_find_next_result510.i.1 = select i1 %dict_find_should_store509.i.1, i32 %dict_find_next512.i, i32 %dict_find_next_result510.i
  %dict_find_next512.i.1 = add nuw i32 %dict_find_next51212621266.i, 2
  %niter13.next.1 = add i32 %niter13, 2
  %niter13.ncmp.1.not = icmp eq i32 %niter13.next.1, %unroll_iter12
  br i1 %niter13.ncmp.1.not, label %dict_find_after490.i.loopexit.unr-lcssa, label %dict_find_body489.i

dict_find_after490.i.loopexit.unr-lcssa:          ; preds = %dict_find_body489.i, %dict_find_body489.lr.ph.i
  %dict_find_next_result510.i.lcssa.ph = phi i32 [ undef, %dict_find_body489.lr.ph.i ], [ %dict_find_next_result510.i.1, %dict_find_body489.i ]
  %dict_find_next51212621266.i.unr = phi i32 [ 0, %dict_find_body489.lr.ph.i ], [ %dict_find_next512.i.1, %dict_find_body489.i ]
  %dict_find_next_result51012631265.i.unr = phi i32 [ -1, %dict_find_body489.lr.ph.i ], [ %dict_find_next_result510.i.1, %dict_find_body489.i ]
  %lcmp.mod10.not = icmp eq i32 %xtraiter9, 0
  br i1 %lcmp.mod10.not, label %dict_find_after490.i, label %dict_find_body489.i.epil

dict_find_body489.i.epil:                         ; preds = %dict_find_after490.i.loopexit.unr-lcssa
  %dict_find_not_found_yet495.i.epil = icmp eq i32 %dict_find_next_result51012631265.i.unr, -1
  %17 = sext i32 %dict_find_next51212621266.i.unr to i64
  %dict_key_value_ptr499.i.epil = getelementptr inbounds double, ptr %dict_key_values_base498.i, i64 %17
  %dict_key_value500.i.epil = load double, ptr %dict_key_value_ptr499.i.epil, align 8
  %dict_key_tag_ptr504.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base503.i, i64 %17
  %dict_key_tag505.i.epil = load i32, ptr %dict_key_tag_ptr504.i.epil, align 4
  %value_tag_eq506.i.epil = icmp eq i32 %dict_key_tag505.i.epil, 0
  %value_eq507.i.epil = fcmp oeq double %dict_key_value500.i.epil, 7.000000e+00
  %runtime_eq508.i.epil = and i1 %value_eq507.i.epil, %value_tag_eq506.i.epil
  %dict_find_should_store509.i.epil = and i1 %dict_find_not_found_yet495.i.epil, %runtime_eq508.i.epil
  %dict_find_next_result510.i.epil = select i1 %dict_find_should_store509.i.epil, i32 %dict_find_next51212621266.i.unr, i32 %dict_find_next_result51012631265.i.unr
  br label %dict_find_after490.i

dict_find_after490.i:                             ; preds = %dict_find_body489.i.epil, %dict_find_after490.i.loopexit.unr-lcssa, %print_after316.i
  %dict_find_next_result5101263.lcssa.i = phi i32 [ -1, %print_after316.i ], [ %dict_find_next_result510.i.lcssa.ph, %dict_find_after490.i.loopexit.unr-lcssa ], [ %dict_find_next_result510.i.epil, %dict_find_body489.i.epil ]
  %dict_values_slot_base514.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot515.i = getelementptr inbounds ptr, ptr %dict_values_slot_base514.i, i64 %1
  %dict_values_base516.i = load ptr, ptr %dict_values_slot515.i, align 8
  %18 = sext i32 %dict_find_next_result5101263.lcssa.i to i64
  %dict_value_ptr517.i = getelementptr inbounds double, ptr %dict_values_base516.i, i64 %18
  %dict_value_tags_slot_base518.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot519.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base518.i, i64 %1
  %dict_value_tags_base520.i = load ptr, ptr %dict_value_tags_slot519.i, align 8
  %dict_value_tag_ptr521.i = getelementptr inbounds i32, ptr %dict_value_tags_base520.i, i64 %18
  %dict_value522.i = load double, ptr %dict_value_ptr517.i, align 8
  %dict_value_tag523.i = load i32, ptr %dict_value_tag_ptr521.i, align 4
  switch i32 %dict_value_tag523.i, label %print_number540.i [
    i32 1, label %print_bool534.i
    i32 5, label %print_list536.i
    i32 7, label %print_tuple537.i
    i32 6, label %print_dict538.i
    i32 4, label %print_string535.i
    i32 10, label %print_none539.i
  ]

print_bool534.i:                                  ; preds = %dict_find_after490.i
  %bool_true553.i = fcmp ueq double %dict_value522.i, 0.000000e+00
  br i1 %bool_true553.i, label %print_false555.i, label %print_true554.i

print_string535.i:                                ; preds = %dict_find_after490.i
  %string_id558.i = fptoui double %dict_value522.i to i32
  %string_ptrs_base559.i = load ptr, ptr @pyib_string_ptrs, align 8
  %19 = sext i32 %string_id558.i to i64
  %string_ptr_slot560.i = getelementptr inbounds ptr, ptr %string_ptrs_base559.i, i64 %19
  %string_ptr561.i = load ptr, ptr %string_ptr_slot560.i, align 8
  %puts1217.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr561.i)
  br label %print_after541.i

print_list536.i:                                  ; preds = %dict_find_after490.i
  %putchar1222.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple537.i:                                 ; preds = %dict_find_after490.i
  %putchar1221.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict538.i:                                  ; preds = %dict_find_after490.i
  %putchar1218.i = tail call i32 @putchar(i32 123)
  %dict_len_id630.i = fptoui double %dict_value522.i to i32
  %dict_length_ptr_base631.i = load ptr, ptr @pyib_dict_lengths, align 8
  %20 = sext i32 %dict_len_id630.i to i64
  %dict_length_ptr632.i = getelementptr inbounds i32, ptr %dict_length_ptr_base631.i, i64 %20
  %dict_len633.i = load i32, ptr %dict_length_ptr632.i, align 4
  %print_dict_keep_going6401269.not.i = icmp eq i32 %dict_len633.i, 0
  br i1 %print_dict_keep_going6401269.not.i, label %print_dict_after638.i, label %print_dict_value644.peel.i

print_dict_value644.peel.i:                       ; preds = %print_dict538.i
  %dict_key_values_slot_base646.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot647.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base646.peel.i, i64 %20
  %dict_key_values_base648.peel.i = load ptr, ptr %dict_key_values_slot647.peel.i, align 8
  %print_dict_key650.peel.i = load double, ptr %dict_key_values_base648.peel.i, align 8
  %dict_values_slot_base656.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot657.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base656.peel.i, i64 %20
  %dict_values_base658.peel.i = load ptr, ptr %dict_values_slot657.peel.i, align 8
  %print_dict_value660.peel.i = load double, ptr %dict_values_base658.peel.i, align 8
  %print_inline_number_call666.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key650.peel.i)
  %print_dict_colon667.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call668.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value660.peel.i)
  %print_dict_keep_going640.peel.not.i = icmp eq i32 %dict_len633.i, 1
  br i1 %print_dict_keep_going640.peel.not.i, label %print_dict_after638.i, label %print_dict_body637.i

print_none539.i:                                  ; preds = %dict_find_after490.i
  %puts1216.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.98)
  br label %print_after541.i

print_number540.i:                                ; preds = %dict_find_after490.i
  %print_number_call673.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.86, double %dict_value522.i)
  br label %print_after541.i

print_after541.i:                                 ; preds = %print_dict_after638.i, %print_false555.i, %print_true554.i, %print_number540.i, %print_none539.i, %print_string535.i
  %dict_length_ptr_base708.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr709.i = getelementptr inbounds i32, ptr %dict_length_ptr_base708.i, i64 %1
  %dict_len710.i = load i32, ptr %dict_length_ptr709.i, align 4
  %dict_find_keep_going7171273.not.i = icmp eq i32 %dict_len710.i, 0
  br i1 %dict_find_keep_going7171273.not.i, label %dict_find_after715.i, label %dict_find_body714.lr.ph.i

dict_find_body714.lr.ph.i:                        ; preds = %print_after541.i
  %dict_key_values_slot_base721.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot722.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base721.i, i64 %1
  %dict_key_values_base723.i = load ptr, ptr %dict_key_values_slot722.i, align 8
  %dict_key_tags_slot_base726.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot727.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base726.i, i64 %1
  %dict_key_tags_base728.i = load ptr, ptr %dict_key_tags_slot727.i, align 8
  %xtraiter14 = and i32 %dict_len710.i, 1
  %21 = icmp eq i32 %dict_len710.i, 1
  br i1 %21, label %dict_find_after715.i.loopexit.unr-lcssa, label %dict_find_body714.lr.ph.i.new

dict_find_body714.lr.ph.i.new:                    ; preds = %dict_find_body714.lr.ph.i
  %unroll_iter17 = and i32 %dict_len710.i, -2
  br label %dict_find_body714.i

print_true554.i:                                  ; preds = %print_bool534.i
  %puts1224.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.101)
  br label %print_after541.i

print_false555.i:                                 ; preds = %print_bool534.i
  %puts1223.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.100)
  br label %print_after541.i

print_dict_body637.i:                             ; preds = %print_dict_value644.peel.i, %print_dict_body637.i
  %storemerge12191270.i = phi i32 [ %print_dict_next670.i, %print_dict_body637.i ], [ 1, %print_dict_value644.peel.i ]
  %print_dict_comma_call645.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %dict_key_values_slot_base646.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot647.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base646.i, i64 %20
  %dict_key_values_base648.i = load ptr, ptr %dict_key_values_slot647.i, align 8
  %22 = sext i32 %storemerge12191270.i to i64
  %dict_key_value_ptr649.i = getelementptr inbounds double, ptr %dict_key_values_base648.i, i64 %22
  %print_dict_key650.i = load double, ptr %dict_key_value_ptr649.i, align 8
  %dict_values_slot_base656.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot657.i = getelementptr inbounds ptr, ptr %dict_values_slot_base656.i, i64 %20
  %dict_values_base658.i = load ptr, ptr %dict_values_slot657.i, align 8
  %dict_value_ptr659.i = getelementptr inbounds double, ptr %dict_values_base658.i, i64 %22
  %print_dict_value660.i = load double, ptr %dict_value_ptr659.i, align 8
  %print_inline_number_call666.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key650.i)
  %print_dict_colon667.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call668.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value660.i)
  %print_dict_next670.i = add nuw i32 %storemerge12191270.i, 1
  %print_dict_keep_going640.i = icmp ult i32 %print_dict_next670.i, %dict_len633.i
  br i1 %print_dict_keep_going640.i, label %print_dict_body637.i, label %print_dict_after638.i, !llvm.loop !2

print_dict_after638.i:                            ; preds = %print_dict_body637.i, %print_dict_value644.peel.i, %print_dict538.i
  %puts1220.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.99)
  br label %print_after541.i

dict_find_body714.i:                              ; preds = %dict_find_body714.i, %dict_find_body714.lr.ph.i.new
  %dict_find_next73712711275.i = phi i32 [ 0, %dict_find_body714.lr.ph.i.new ], [ %dict_find_next737.i.1, %dict_find_body714.i ]
  %dict_find_next_result73512721274.i = phi i32 [ -1, %dict_find_body714.lr.ph.i.new ], [ %dict_find_next_result735.i.1, %dict_find_body714.i ]
  %niter18 = phi i32 [ 0, %dict_find_body714.lr.ph.i.new ], [ %niter18.next.1, %dict_find_body714.i ]
  %dict_find_not_found_yet720.i = icmp eq i32 %dict_find_next_result73512721274.i, -1
  %23 = sext i32 %dict_find_next73712711275.i to i64
  %dict_key_value_ptr724.i = getelementptr inbounds double, ptr %dict_key_values_base723.i, i64 %23
  %dict_key_value725.i = load double, ptr %dict_key_value_ptr724.i, align 8
  %dict_key_tag_ptr729.i = getelementptr inbounds i32, ptr %dict_key_tags_base728.i, i64 %23
  %dict_key_tag730.i = load i32, ptr %dict_key_tag_ptr729.i, align 4
  %value_tag_eq731.i = icmp eq i32 %dict_key_tag730.i, 0
  %value_eq732.i = fcmp oeq double %dict_key_value725.i, 8.000000e+00
  %runtime_eq733.i = and i1 %value_eq732.i, %value_tag_eq731.i
  %dict_find_should_store734.i = and i1 %dict_find_not_found_yet720.i, %runtime_eq733.i
  %dict_find_next_result735.i = select i1 %dict_find_should_store734.i, i32 %dict_find_next73712711275.i, i32 %dict_find_next_result73512721274.i
  %dict_find_next737.i = or disjoint i32 %dict_find_next73712711275.i, 1
  %dict_find_not_found_yet720.i.1 = icmp eq i32 %dict_find_next_result735.i, -1
  %24 = sext i32 %dict_find_next737.i to i64
  %dict_key_value_ptr724.i.1 = getelementptr inbounds double, ptr %dict_key_values_base723.i, i64 %24
  %dict_key_value725.i.1 = load double, ptr %dict_key_value_ptr724.i.1, align 8
  %dict_key_tag_ptr729.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base728.i, i64 %24
  %dict_key_tag730.i.1 = load i32, ptr %dict_key_tag_ptr729.i.1, align 4
  %value_tag_eq731.i.1 = icmp eq i32 %dict_key_tag730.i.1, 0
  %value_eq732.i.1 = fcmp oeq double %dict_key_value725.i.1, 8.000000e+00
  %runtime_eq733.i.1 = and i1 %value_eq732.i.1, %value_tag_eq731.i.1
  %dict_find_should_store734.i.1 = and i1 %dict_find_not_found_yet720.i.1, %runtime_eq733.i.1
  %dict_find_next_result735.i.1 = select i1 %dict_find_should_store734.i.1, i32 %dict_find_next737.i, i32 %dict_find_next_result735.i
  %dict_find_next737.i.1 = add nuw i32 %dict_find_next73712711275.i, 2
  %niter18.next.1 = add i32 %niter18, 2
  %niter18.ncmp.1.not = icmp eq i32 %niter18.next.1, %unroll_iter17
  br i1 %niter18.ncmp.1.not, label %dict_find_after715.i.loopexit.unr-lcssa, label %dict_find_body714.i

dict_find_after715.i.loopexit.unr-lcssa:          ; preds = %dict_find_body714.i, %dict_find_body714.lr.ph.i
  %dict_find_next_result735.i.lcssa.ph = phi i32 [ undef, %dict_find_body714.lr.ph.i ], [ %dict_find_next_result735.i.1, %dict_find_body714.i ]
  %dict_find_next73712711275.i.unr = phi i32 [ 0, %dict_find_body714.lr.ph.i ], [ %dict_find_next737.i.1, %dict_find_body714.i ]
  %dict_find_next_result73512721274.i.unr = phi i32 [ -1, %dict_find_body714.lr.ph.i ], [ %dict_find_next_result735.i.1, %dict_find_body714.i ]
  %lcmp.mod15.not = icmp eq i32 %xtraiter14, 0
  br i1 %lcmp.mod15.not, label %dict_find_after715.i, label %dict_find_body714.i.epil

dict_find_body714.i.epil:                         ; preds = %dict_find_after715.i.loopexit.unr-lcssa
  %dict_find_not_found_yet720.i.epil = icmp eq i32 %dict_find_next_result73512721274.i.unr, -1
  %25 = sext i32 %dict_find_next73712711275.i.unr to i64
  %dict_key_value_ptr724.i.epil = getelementptr inbounds double, ptr %dict_key_values_base723.i, i64 %25
  %dict_key_value725.i.epil = load double, ptr %dict_key_value_ptr724.i.epil, align 8
  %dict_key_tag_ptr729.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base728.i, i64 %25
  %dict_key_tag730.i.epil = load i32, ptr %dict_key_tag_ptr729.i.epil, align 4
  %value_tag_eq731.i.epil = icmp eq i32 %dict_key_tag730.i.epil, 0
  %value_eq732.i.epil = fcmp oeq double %dict_key_value725.i.epil, 8.000000e+00
  %runtime_eq733.i.epil = and i1 %value_eq732.i.epil, %value_tag_eq731.i.epil
  %dict_find_should_store734.i.epil = and i1 %dict_find_not_found_yet720.i.epil, %runtime_eq733.i.epil
  %dict_find_next_result735.i.epil = select i1 %dict_find_should_store734.i.epil, i32 %dict_find_next73712711275.i.unr, i32 %dict_find_next_result73512721274.i.unr
  br label %dict_find_after715.i

dict_find_after715.i:                             ; preds = %dict_find_body714.i.epil, %dict_find_after715.i.loopexit.unr-lcssa, %print_after541.i
  %dict_find_next_result7351272.lcssa.i = phi i32 [ -1, %print_after541.i ], [ %dict_find_next_result735.i.lcssa.ph, %dict_find_after715.i.loopexit.unr-lcssa ], [ %dict_find_next_result735.i.epil, %dict_find_body714.i.epil ]
  %dict_values_slot_base739.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot740.i = getelementptr inbounds ptr, ptr %dict_values_slot_base739.i, i64 %1
  %dict_values_base741.i = load ptr, ptr %dict_values_slot740.i, align 8
  %26 = sext i32 %dict_find_next_result7351272.lcssa.i to i64
  %dict_value_ptr742.i = getelementptr inbounds double, ptr %dict_values_base741.i, i64 %26
  %dict_value_tags_slot_base743.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot744.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base743.i, i64 %1
  %dict_value_tags_base745.i = load ptr, ptr %dict_value_tags_slot744.i, align 8
  %dict_value_tag_ptr746.i = getelementptr inbounds i32, ptr %dict_value_tags_base745.i, i64 %26
  %dict_value747.i = load double, ptr %dict_value_ptr742.i, align 8
  %dict_value_tag748.i = load i32, ptr %dict_value_tag_ptr746.i, align 4
  switch i32 %dict_value_tag748.i, label %print_number765.i [
    i32 1, label %print_bool759.i
    i32 5, label %print_list761.i
    i32 7, label %print_tuple762.i
    i32 6, label %print_dict763.i
    i32 4, label %print_string760.i
    i32 10, label %print_none764.i
  ]

print_bool759.i:                                  ; preds = %dict_find_after715.i
  %bool_true778.i = fcmp ueq double %dict_value747.i, 0.000000e+00
  br i1 %bool_true778.i, label %print_false780.i, label %print_true779.i

print_string760.i:                                ; preds = %dict_find_after715.i
  %string_id783.i = fptoui double %dict_value747.i to i32
  %string_ptrs_base784.i = load ptr, ptr @pyib_string_ptrs, align 8
  %27 = sext i32 %string_id783.i to i64
  %string_ptr_slot785.i = getelementptr inbounds ptr, ptr %string_ptrs_base784.i, i64 %27
  %string_ptr786.i = load ptr, ptr %string_ptr_slot785.i, align 8
  %puts1226.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr786.i)
  br label %print_after766.i

print_list761.i:                                  ; preds = %dict_find_after715.i
  %putchar1231.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple762.i:                                 ; preds = %dict_find_after715.i
  %putchar1230.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict763.i:                                  ; preds = %dict_find_after715.i
  %putchar1227.i = tail call i32 @putchar(i32 123)
  %dict_len_id855.i = fptoui double %dict_value747.i to i32
  %dict_length_ptr_base856.i = load ptr, ptr @pyib_dict_lengths, align 8
  %28 = sext i32 %dict_len_id855.i to i64
  %dict_length_ptr857.i = getelementptr inbounds i32, ptr %dict_length_ptr_base856.i, i64 %28
  %dict_len858.i = load i32, ptr %dict_length_ptr857.i, align 4
  %print_dict_keep_going8651278.not.i = icmp eq i32 %dict_len858.i, 0
  br i1 %print_dict_keep_going8651278.not.i, label %print_dict_after863.i, label %print_dict_value869.peel.i

print_dict_value869.peel.i:                       ; preds = %print_dict763.i
  %dict_key_values_slot_base871.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot872.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base871.peel.i, i64 %28
  %dict_key_values_base873.peel.i = load ptr, ptr %dict_key_values_slot872.peel.i, align 8
  %print_dict_key875.peel.i = load double, ptr %dict_key_values_base873.peel.i, align 8
  %dict_values_slot_base881.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot882.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base881.peel.i, i64 %28
  %dict_values_base883.peel.i = load ptr, ptr %dict_values_slot882.peel.i, align 8
  %print_dict_value885.peel.i = load double, ptr %dict_values_base883.peel.i, align 8
  %print_inline_number_call891.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key875.peel.i)
  %print_dict_colon892.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call893.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value885.peel.i)
  %print_dict_keep_going865.peel.not.i = icmp eq i32 %dict_len858.i, 1
  br i1 %print_dict_keep_going865.peel.not.i, label %print_dict_after863.i, label %print_dict_body862.i

print_none764.i:                                  ; preds = %dict_find_after715.i
  %puts1225.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.98)
  br label %print_after766.i

print_number765.i:                                ; preds = %dict_find_after715.i
  %print_number_call898.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.86, double %dict_value747.i)
  br label %print_after766.i

print_after766.i:                                 ; preds = %print_dict_after863.i, %print_false780.i, %print_true779.i, %print_number765.i, %print_none764.i, %print_string760.i
  %dict_length_ptr_base933.i = load ptr, ptr @pyib_dict_lengths, align 8
  %dict_length_ptr934.i = getelementptr inbounds i32, ptr %dict_length_ptr_base933.i, i64 %1
  %dict_len935.i = load i32, ptr %dict_length_ptr934.i, align 4
  %dict_find_keep_going9421282.not.i = icmp eq i32 %dict_len935.i, 0
  br i1 %dict_find_keep_going9421282.not.i, label %dict_find_after940.i, label %dict_find_body939.lr.ph.i

dict_find_body939.lr.ph.i:                        ; preds = %print_after766.i
  %dict_key_values_slot_base946.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot947.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base946.i, i64 %1
  %dict_key_values_base948.i = load ptr, ptr %dict_key_values_slot947.i, align 8
  %dict_key_tags_slot_base951.i = load ptr, ptr @pyib_dict_key_tags, align 8
  %dict_key_tags_slot952.i = getelementptr inbounds ptr, ptr %dict_key_tags_slot_base951.i, i64 %1
  %dict_key_tags_base953.i = load ptr, ptr %dict_key_tags_slot952.i, align 8
  %xtraiter19 = and i32 %dict_len935.i, 1
  %29 = icmp eq i32 %dict_len935.i, 1
  br i1 %29, label %dict_find_after940.i.loopexit.unr-lcssa, label %dict_find_body939.lr.ph.i.new

dict_find_body939.lr.ph.i.new:                    ; preds = %dict_find_body939.lr.ph.i
  %unroll_iter22 = and i32 %dict_len935.i, -2
  br label %dict_find_body939.i

print_true779.i:                                  ; preds = %print_bool759.i
  %puts1233.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.101)
  br label %print_after766.i

print_false780.i:                                 ; preds = %print_bool759.i
  %puts1232.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.100)
  br label %print_after766.i

print_dict_body862.i:                             ; preds = %print_dict_value869.peel.i, %print_dict_body862.i
  %storemerge12281279.i = phi i32 [ %print_dict_next895.i, %print_dict_body862.i ], [ 1, %print_dict_value869.peel.i ]
  %print_dict_comma_call870.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %dict_key_values_slot_base871.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot872.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base871.i, i64 %28
  %dict_key_values_base873.i = load ptr, ptr %dict_key_values_slot872.i, align 8
  %30 = sext i32 %storemerge12281279.i to i64
  %dict_key_value_ptr874.i = getelementptr inbounds double, ptr %dict_key_values_base873.i, i64 %30
  %print_dict_key875.i = load double, ptr %dict_key_value_ptr874.i, align 8
  %dict_values_slot_base881.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot882.i = getelementptr inbounds ptr, ptr %dict_values_slot_base881.i, i64 %28
  %dict_values_base883.i = load ptr, ptr %dict_values_slot882.i, align 8
  %dict_value_ptr884.i = getelementptr inbounds double, ptr %dict_values_base883.i, i64 %30
  %print_dict_value885.i = load double, ptr %dict_value_ptr884.i, align 8
  %print_inline_number_call891.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key875.i)
  %print_dict_colon892.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call893.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value885.i)
  %print_dict_next895.i = add nuw i32 %storemerge12281279.i, 1
  %print_dict_keep_going865.i = icmp ult i32 %print_dict_next895.i, %dict_len858.i
  br i1 %print_dict_keep_going865.i, label %print_dict_body862.i, label %print_dict_after863.i, !llvm.loop !3

print_dict_after863.i:                            ; preds = %print_dict_body862.i, %print_dict_value869.peel.i, %print_dict763.i
  %puts1229.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.99)
  br label %print_after766.i

dict_find_body939.i:                              ; preds = %dict_find_body939.i, %dict_find_body939.lr.ph.i.new
  %dict_find_next96212801284.i = phi i32 [ 0, %dict_find_body939.lr.ph.i.new ], [ %dict_find_next962.i.1, %dict_find_body939.i ]
  %dict_find_next_result96012811283.i = phi i32 [ -1, %dict_find_body939.lr.ph.i.new ], [ %dict_find_next_result960.i.1, %dict_find_body939.i ]
  %niter23 = phi i32 [ 0, %dict_find_body939.lr.ph.i.new ], [ %niter23.next.1, %dict_find_body939.i ]
  %dict_find_not_found_yet945.i = icmp eq i32 %dict_find_next_result96012811283.i, -1
  %31 = sext i32 %dict_find_next96212801284.i to i64
  %dict_key_value_ptr949.i = getelementptr inbounds double, ptr %dict_key_values_base948.i, i64 %31
  %dict_key_value950.i = load double, ptr %dict_key_value_ptr949.i, align 8
  %dict_key_tag_ptr954.i = getelementptr inbounds i32, ptr %dict_key_tags_base953.i, i64 %31
  %dict_key_tag955.i = load i32, ptr %dict_key_tag_ptr954.i, align 4
  %value_tag_eq956.i = icmp eq i32 %dict_key_tag955.i, 0
  %value_eq957.i = fcmp oeq double %dict_key_value950.i, 2.400000e+01
  %runtime_eq958.i = and i1 %value_eq957.i, %value_tag_eq956.i
  %dict_find_should_store959.i = and i1 %dict_find_not_found_yet945.i, %runtime_eq958.i
  %dict_find_next_result960.i = select i1 %dict_find_should_store959.i, i32 %dict_find_next96212801284.i, i32 %dict_find_next_result96012811283.i
  %dict_find_next962.i = or disjoint i32 %dict_find_next96212801284.i, 1
  %dict_find_not_found_yet945.i.1 = icmp eq i32 %dict_find_next_result960.i, -1
  %32 = sext i32 %dict_find_next962.i to i64
  %dict_key_value_ptr949.i.1 = getelementptr inbounds double, ptr %dict_key_values_base948.i, i64 %32
  %dict_key_value950.i.1 = load double, ptr %dict_key_value_ptr949.i.1, align 8
  %dict_key_tag_ptr954.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base953.i, i64 %32
  %dict_key_tag955.i.1 = load i32, ptr %dict_key_tag_ptr954.i.1, align 4
  %value_tag_eq956.i.1 = icmp eq i32 %dict_key_tag955.i.1, 0
  %value_eq957.i.1 = fcmp oeq double %dict_key_value950.i.1, 2.400000e+01
  %runtime_eq958.i.1 = and i1 %value_eq957.i.1, %value_tag_eq956.i.1
  %dict_find_should_store959.i.1 = and i1 %dict_find_not_found_yet945.i.1, %runtime_eq958.i.1
  %dict_find_next_result960.i.1 = select i1 %dict_find_should_store959.i.1, i32 %dict_find_next962.i, i32 %dict_find_next_result960.i
  %dict_find_next962.i.1 = add nuw i32 %dict_find_next96212801284.i, 2
  %niter23.next.1 = add i32 %niter23, 2
  %niter23.ncmp.1.not = icmp eq i32 %niter23.next.1, %unroll_iter22
  br i1 %niter23.ncmp.1.not, label %dict_find_after940.i.loopexit.unr-lcssa, label %dict_find_body939.i

dict_find_after940.i.loopexit.unr-lcssa:          ; preds = %dict_find_body939.i, %dict_find_body939.lr.ph.i
  %dict_find_next_result960.i.lcssa.ph = phi i32 [ undef, %dict_find_body939.lr.ph.i ], [ %dict_find_next_result960.i.1, %dict_find_body939.i ]
  %dict_find_next96212801284.i.unr = phi i32 [ 0, %dict_find_body939.lr.ph.i ], [ %dict_find_next962.i.1, %dict_find_body939.i ]
  %dict_find_next_result96012811283.i.unr = phi i32 [ -1, %dict_find_body939.lr.ph.i ], [ %dict_find_next_result960.i.1, %dict_find_body939.i ]
  %lcmp.mod20.not = icmp eq i32 %xtraiter19, 0
  br i1 %lcmp.mod20.not, label %dict_find_after940.i, label %dict_find_body939.i.epil

dict_find_body939.i.epil:                         ; preds = %dict_find_after940.i.loopexit.unr-lcssa
  %dict_find_not_found_yet945.i.epil = icmp eq i32 %dict_find_next_result96012811283.i.unr, -1
  %33 = sext i32 %dict_find_next96212801284.i.unr to i64
  %dict_key_value_ptr949.i.epil = getelementptr inbounds double, ptr %dict_key_values_base948.i, i64 %33
  %dict_key_value950.i.epil = load double, ptr %dict_key_value_ptr949.i.epil, align 8
  %dict_key_tag_ptr954.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base953.i, i64 %33
  %dict_key_tag955.i.epil = load i32, ptr %dict_key_tag_ptr954.i.epil, align 4
  %value_tag_eq956.i.epil = icmp eq i32 %dict_key_tag955.i.epil, 0
  %value_eq957.i.epil = fcmp oeq double %dict_key_value950.i.epil, 2.400000e+01
  %runtime_eq958.i.epil = and i1 %value_eq957.i.epil, %value_tag_eq956.i.epil
  %dict_find_should_store959.i.epil = and i1 %dict_find_not_found_yet945.i.epil, %runtime_eq958.i.epil
  %dict_find_next_result960.i.epil = select i1 %dict_find_should_store959.i.epil, i32 %dict_find_next96212801284.i.unr, i32 %dict_find_next_result96012811283.i.unr
  br label %dict_find_after940.i

dict_find_after940.i:                             ; preds = %dict_find_body939.i.epil, %dict_find_after940.i.loopexit.unr-lcssa, %print_after766.i
  %dict_find_next_result9601281.lcssa.i = phi i32 [ -1, %print_after766.i ], [ %dict_find_next_result960.i.lcssa.ph, %dict_find_after940.i.loopexit.unr-lcssa ], [ %dict_find_next_result960.i.epil, %dict_find_body939.i.epil ]
  %dict_values_slot_base964.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot965.i = getelementptr inbounds ptr, ptr %dict_values_slot_base964.i, i64 %1
  %dict_values_base966.i = load ptr, ptr %dict_values_slot965.i, align 8
  %34 = sext i32 %dict_find_next_result9601281.lcssa.i to i64
  %dict_value_ptr967.i = getelementptr inbounds double, ptr %dict_values_base966.i, i64 %34
  %dict_value_tags_slot_base968.i = load ptr, ptr @pyib_dict_value_tags, align 8
  %dict_value_tags_slot969.i = getelementptr inbounds ptr, ptr %dict_value_tags_slot_base968.i, i64 %1
  %dict_value_tags_base970.i = load ptr, ptr %dict_value_tags_slot969.i, align 8
  %dict_value_tag_ptr971.i = getelementptr inbounds i32, ptr %dict_value_tags_base970.i, i64 %34
  %dict_value972.i = load double, ptr %dict_value_ptr967.i, align 8
  %dict_value_tag973.i = load i32, ptr %dict_value_tag_ptr971.i, align 4
  switch i32 %dict_value_tag973.i, label %print_number990.i [
    i32 1, label %print_bool984.i
    i32 5, label %print_list986.i
    i32 7, label %print_tuple987.i
    i32 6, label %print_dict988.i
    i32 4, label %print_string985.i
    i32 10, label %print_none989.i
  ]

print_bool984.i:                                  ; preds = %dict_find_after940.i
  %bool_true1003.i = fcmp ueq double %dict_value972.i, 0.000000e+00
  br i1 %bool_true1003.i, label %print_false1005.i, label %print_true1004.i

print_string985.i:                                ; preds = %dict_find_after940.i
  %string_id1008.i = fptoui double %dict_value972.i to i32
  %string_ptrs_base1009.i = load ptr, ptr @pyib_string_ptrs, align 8
  %35 = sext i32 %string_id1008.i to i64
  %string_ptr_slot1010.i = getelementptr inbounds ptr, ptr %string_ptrs_base1009.i, i64 %35
  %string_ptr1011.i = load ptr, ptr %string_ptr_slot1010.i, align 8
  %puts1235.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1011.i)
  br label %py_main.exit

print_list986.i:                                  ; preds = %dict_find_after940.i
  %putchar1240.i = tail call i32 @putchar(i32 91)
  unreachable

print_tuple987.i:                                 ; preds = %dict_find_after940.i
  %putchar1239.i = tail call i32 @putchar(i32 40)
  unreachable

print_dict988.i:                                  ; preds = %dict_find_after940.i
  %putchar1236.i = tail call i32 @putchar(i32 123)
  %dict_len_id1080.i = fptoui double %dict_value972.i to i32
  %dict_length_ptr_base1081.i = load ptr, ptr @pyib_dict_lengths, align 8
  %36 = sext i32 %dict_len_id1080.i to i64
  %dict_length_ptr1082.i = getelementptr inbounds i32, ptr %dict_length_ptr_base1081.i, i64 %36
  %dict_len1083.i = load i32, ptr %dict_length_ptr1082.i, align 4
  %print_dict_keep_going10901287.not.i = icmp eq i32 %dict_len1083.i, 0
  br i1 %print_dict_keep_going10901287.not.i, label %print_dict_after1088.i, label %print_dict_value1094.peel.i

print_dict_value1094.peel.i:                      ; preds = %print_dict988.i
  %dict_key_values_slot_base1096.peel.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1097.peel.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1096.peel.i, i64 %36
  %dict_key_values_base1098.peel.i = load ptr, ptr %dict_key_values_slot1097.peel.i, align 8
  %print_dict_key1100.peel.i = load double, ptr %dict_key_values_base1098.peel.i, align 8
  %dict_values_slot_base1106.peel.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1107.peel.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1106.peel.i, i64 %36
  %dict_values_base1108.peel.i = load ptr, ptr %dict_values_slot1107.peel.i, align 8
  %print_dict_value1110.peel.i = load double, ptr %dict_values_base1108.peel.i, align 8
  %print_inline_number_call1116.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key1100.peel.i)
  %print_dict_colon1117.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call1118.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value1110.peel.i)
  %print_dict_keep_going1090.peel.not.i = icmp eq i32 %dict_len1083.i, 1
  br i1 %print_dict_keep_going1090.peel.not.i, label %print_dict_after1088.i, label %print_dict_body1087.i

print_none989.i:                                  ; preds = %dict_find_after940.i
  %puts1234.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.98)
  br label %py_main.exit

print_number990.i:                                ; preds = %dict_find_after940.i
  %print_number_call1123.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.86, double %dict_value972.i)
  br label %py_main.exit

print_true1004.i:                                 ; preds = %print_bool984.i
  %puts1242.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.101)
  br label %py_main.exit

print_false1005.i:                                ; preds = %print_bool984.i
  %puts1241.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.100)
  br label %py_main.exit

print_dict_body1087.i:                            ; preds = %print_dict_value1094.peel.i, %print_dict_body1087.i
  %storemerge12371288.i = phi i32 [ %print_dict_next1120.i, %print_dict_body1087.i ], [ 1, %print_dict_value1094.peel.i ]
  %print_dict_comma_call1095.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.80)
  %dict_key_values_slot_base1096.i = load ptr, ptr @pyib_dict_key_values, align 8
  %dict_key_values_slot1097.i = getelementptr inbounds ptr, ptr %dict_key_values_slot_base1096.i, i64 %36
  %dict_key_values_base1098.i = load ptr, ptr %dict_key_values_slot1097.i, align 8
  %37 = sext i32 %storemerge12371288.i to i64
  %dict_key_value_ptr1099.i = getelementptr inbounds double, ptr %dict_key_values_base1098.i, i64 %37
  %print_dict_key1100.i = load double, ptr %dict_key_value_ptr1099.i, align 8
  %dict_values_slot_base1106.i = load ptr, ptr @pyib_dict_values, align 8
  %dict_values_slot1107.i = getelementptr inbounds ptr, ptr %dict_values_slot_base1106.i, i64 %36
  %dict_values_base1108.i = load ptr, ptr %dict_values_slot1107.i, align 8
  %dict_value_ptr1109.i = getelementptr inbounds double, ptr %dict_values_base1108.i, i64 %37
  %print_dict_value1110.i = load double, ptr %dict_value_ptr1109.i, align 8
  %print_inline_number_call1116.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_key1100.i)
  %print_dict_colon1117.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.82)
  %print_inline_number_call1118.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.83, double %print_dict_value1110.i)
  %print_dict_next1120.i = add nuw i32 %storemerge12371288.i, 1
  %print_dict_keep_going1090.i = icmp ult i32 %print_dict_next1120.i, %dict_len1083.i
  br i1 %print_dict_keep_going1090.i, label %print_dict_body1087.i, label %print_dict_after1088.i, !llvm.loop !4

print_dict_after1088.i:                           ; preds = %print_dict_body1087.i, %print_dict_value1094.peel.i, %print_dict988.i
  %puts1238.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.99)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_string985.i, %print_none989.i, %print_number990.i, %print_true1004.i, %print_false1005.i, %print_dict_after1088.i
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

attributes #0 = { nofree nounwind }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
