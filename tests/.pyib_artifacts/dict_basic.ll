; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_dict_key_values = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_dict_key_tags = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_dict_values = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_dict_value_tags = internal unnamed_addr global [256 x ptr] zeroinitializer
@pyib_dict_lengths = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_dict_capacities = internal unnamed_addr global [256 x i32] zeroinitializer
@pyib_next_dict_id = internal unnamed_addr global i32 0
@dict_comma.141 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.143 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.144 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.146 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.182 = private unnamed_addr constant [2 x i8] c"b\00", align 1
@str.183 = private unnamed_addr constant [2 x i8] c"a\00", align 1
@str.184 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.185 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.186 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.187 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.188 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %0 = sext i32 %list_id.i to i64
  %list_length_ptr.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %0
  store i32 0, ptr %list_length_ptr.i, align 4
  %list_capacity_ptr.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %0
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_tag_base_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
  store ptr %list_values_alloc.i, ptr %list_value_base_slot.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_base_slot.i, align 8
  %list_len.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %entry
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %new_list_values.i = tail call ptr @realloc(ptr %list_values_alloc.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %entry
  %list_value_base.i = load ptr, ptr %list_value_base_slot.i, align 8
  %1 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %1
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %1
  store double 1.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr.i, align 4
  %list_capacity17.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth18.not.i = icmp ult i32 %list_len_inc.i, %list_capacity17.i
  br i1 %list_needs_growth18.not.i, label %list_grow_after20.i, label %list_grow19.i

list_grow19.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled21.i = shl i32 %list_capacity17.i, 1
  %list_required_capacity22.i = add i32 %list_len.i, 2
  %list_new_capacity24.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled21.i, i32 %list_required_capacity22.i)
  %list_value_bytes25.i = shl i32 %list_new_capacity24.i, 3
  %list_tag_bytes26.i = shl i32 %list_new_capacity24.i, 2
  %new_list_values31.i = tail call ptr @realloc(ptr %list_value_base.i, i32 %list_value_bytes25.i)
  %new_list_tags32.i = tail call ptr @realloc(ptr %list_tag_base.i, i32 %list_tag_bytes26.i)
  store ptr %new_list_values31.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags32.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity24.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after20.i

list_grow_after20.i:                              ; preds = %list_grow19.i, %list_grow_after.i
  %list_value_base35.i = load ptr, ptr %list_value_base_slot.i, align 8
  %2 = sext i32 %list_len_inc.i to i64
  %list_value_ptr36.i = getelementptr inbounds double, ptr %list_value_base35.i, i64 %2
  %list_tag_base38.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr39.i = getelementptr inbounds i32, ptr %list_tag_base38.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr36.i, align 8
  store i32 0, ptr %list_tag_ptr39.i, align 4
  %list_len_inc40.i = add i32 %list_len.i, 2
  store i32 %list_len_inc40.i, ptr %list_length_ptr.i, align 4
  %dict_id.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id.i = add i32 %dict_id.i, 1
  store i32 %next_dict_id.i, ptr @pyib_next_dict_id, align 4
  %3 = sext i32 %dict_id.i to i64
  %dict_length_ptr.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %3
  store i32 0, ptr %dict_length_ptr.i, align 4
  %dict_capacity_ptr.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_capacities, i64 0, i64 %3
  store i32 8, ptr %dict_capacity_ptr.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %3
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %3
  store ptr %dict_key_tags_alloc.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %3
  store ptr %dict_values_alloc.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %3
  store ptr %dict_value_tags_alloc.i, ptr %dict_value_tags_slot.i, align 8
  %list_value_base59.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base62.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_value.i = load double, ptr %list_value_base59.i, align 8
  %list_tag.i = load i32, ptr %list_tag_base62.i, align 4
  %dict_len.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going2545.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going2545.not.i, label %dict_find_after.i, label %dict_find_body.i.preheader

dict_find_body.i.preheader:                       ; preds = %list_grow_after20.i
  %xtraiter = and i32 %dict_len.i, 1
  %4 = icmp eq i32 %dict_len.i, 1
  br i1 %4, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i.preheader.new

dict_find_body.i.preheader.new:                   ; preds = %dict_find_body.i.preheader
  %unroll_iter = and i32 %dict_len.i, -2
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.i.preheader.new
  %dict_find_next25432547.i = phi i32 [ 0, %dict_find_body.i.preheader.new ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result25442546.i = phi i32 [ -1, %dict_find_body.i.preheader.new ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %niter = phi i32 [ 0, %dict_find_body.i.preheader.new ], [ %niter.next.1, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result25442546.i, -1
  %5 = sext i32 %dict_find_next25432547.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_alloc.i, i64 %5
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc.i, i64 %5
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, %list_tag.i
  %value_eq.i = fcmp oeq double %dict_key_value.i, %list_value.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next25432547.i, i32 %dict_find_next_result25442546.i
  %dict_find_next.i = or disjoint i32 %dict_find_next25432547.i, 1
  %dict_find_not_found_yet.i.1 = icmp eq i32 %dict_find_next_result.i, -1
  %6 = sext i32 %dict_find_next.i to i64
  %dict_key_value_ptr.i.1 = getelementptr inbounds double, ptr %dict_key_values_alloc.i, i64 %6
  %dict_key_value.i.1 = load double, ptr %dict_key_value_ptr.i.1, align 8
  %dict_key_tag_ptr.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_alloc.i, i64 %6
  %dict_key_tag.i.1 = load i32, ptr %dict_key_tag_ptr.i.1, align 4
  %value_tag_eq.i.1 = icmp eq i32 %dict_key_tag.i.1, %list_tag.i
  %value_eq.i.1 = fcmp oeq double %dict_key_value.i.1, %list_value.i
  %runtime_eq.i.1 = and i1 %value_eq.i.1, %value_tag_eq.i.1
  %dict_find_should_store.i.1 = and i1 %dict_find_not_found_yet.i.1, %runtime_eq.i.1
  %dict_find_next_result.i.1 = select i1 %dict_find_should_store.i.1, i32 %dict_find_next.i, i32 %dict_find_next_result.i
  %dict_find_next.i.1 = add nuw i32 %dict_find_next25432547.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i

dict_find_after.i.loopexit.unr-lcssa:             ; preds = %dict_find_body.i, %dict_find_body.i.preheader
  %dict_find_next_result.i.lcssa.ph = phi i32 [ undef, %dict_find_body.i.preheader ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %dict_find_next25432547.i.unr = phi i32 [ 0, %dict_find_body.i.preheader ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result25442546.i.unr = phi i32 [ -1, %dict_find_body.i.preheader ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after.i, label %dict_find_body.i.epil

dict_find_body.i.epil:                            ; preds = %dict_find_after.i.loopexit.unr-lcssa
  %dict_find_not_found_yet.i.epil = icmp eq i32 %dict_find_next_result25442546.i.unr, -1
  %7 = sext i32 %dict_find_next25432547.i.unr to i64
  %dict_key_value_ptr.i.epil = getelementptr inbounds double, ptr %dict_key_values_alloc.i, i64 %7
  %dict_key_value.i.epil = load double, ptr %dict_key_value_ptr.i.epil, align 8
  %dict_key_tag_ptr.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_alloc.i, i64 %7
  %dict_key_tag.i.epil = load i32, ptr %dict_key_tag_ptr.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %dict_key_tag.i.epil, %list_tag.i
  %value_eq.i.epil = fcmp oeq double %dict_key_value.i.epil, %list_value.i
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %dict_find_should_store.i.epil = and i1 %dict_find_not_found_yet.i.epil, %runtime_eq.i.epil
  %dict_find_next_result.i.epil = select i1 %dict_find_should_store.i.epil, i32 %dict_find_next25432547.i.unr, i32 %dict_find_next_result25442546.i.unr
  br label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i.epil, %dict_find_after.i.loopexit.unr-lcssa, %list_grow_after20.i
  %dict_find_next_result2544.lcssa.i = phi i32 [ -1, %list_grow_after20.i ], [ %dict_find_next_result.i.lcssa.ph, %dict_find_after.i.loopexit.unr-lcssa ], [ %dict_find_next_result.i.epil, %dict_find_body.i.epil ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result2544.lcssa.i, -1
  %dict_capacity.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth.not.i = icmp ult i32 %dict_len.i, %dict_capacity.i
  br i1 %dict_needs_growth.not.i, label %dict_grow_after.i, label %dict_grow.i

dict_grow.i:                                      ; preds = %dict_find_after.i
  %dict_capacity_doubled.i = shl i32 %dict_capacity.i, 1
  %dict_value_bytes.i = shl i32 %dict_capacity.i, 4
  %dict_tag_bytes.i = shl i32 %dict_capacity.i, 3
  %dict_key_values75.i = tail call ptr @realloc(ptr %dict_key_values_alloc.i, i32 %dict_value_bytes.i)
  store ptr %dict_key_values75.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags76.i = tail call ptr @realloc(ptr %dict_key_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_key_tags76.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values77.i = tail call ptr @realloc(ptr %dict_values.i, i32 %dict_value_bytes.i)
  store ptr %dict_values77.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags78.i = tail call ptr @realloc(ptr %dict_value_tags.i, i32 %dict_tag_bytes.i)
  store ptr %dict_value_tags78.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after.i

dict_grow_after.i:                                ; preds = %dict_grow.i, %dict_find_after.i
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result2544.lcssa.i
  %dict_key_values_base80.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %8 = sext i32 %dict_store_index.i to i64
  %dict_key_value_ptr81.i = getelementptr inbounds double, ptr %dict_key_values_base80.i, i64 %8
  store double %list_value.i, ptr %dict_key_value_ptr81.i, align 8
  %dict_key_tags_base83.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr84.i = getelementptr inbounds i32, ptr %dict_key_tags_base83.i, i64 %8
  store i32 %list_tag.i, ptr %dict_key_tag_ptr84.i, align 4
  %dict_values_base.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr.i = getelementptr inbounds double, ptr %dict_values_base.i, i64 %8
  store double 1.000000e+01, ptr %dict_value_ptr.i, align 8
  %dict_value_tags_base.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr.i = getelementptr inbounds i32, ptr %dict_value_tags_base.i, i64 %8
  store i32 0, ptr %dict_value_tag_ptr.i, align 4
  %dict_len_inc.i = zext i1 %dict_not_found.i to i32
  %dict_next_len.i = add i32 %dict_len.i, %dict_len_inc.i
  store i32 %dict_next_len.i, ptr %dict_length_ptr.i, align 4
  %list_value_base89.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr90.i = getelementptr inbounds double, ptr %list_value_base89.i, i64 1
  %list_tag_base92.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr93.i = getelementptr inbounds i32, ptr %list_tag_base92.i, i64 1
  %list_value94.i = load double, ptr %list_value_ptr90.i, align 8
  %list_tag95.i = load i32, ptr %list_tag_ptr93.i, align 4
  %dict_find_keep_going1052551.not.i = icmp eq i32 %dict_next_len.i, 0
  br i1 %dict_find_keep_going1052551.not.i, label %dict_find_after103.i, label %dict_find_body102.i.preheader

dict_find_body102.i.preheader:                    ; preds = %dict_grow_after.i
  %9 = add i32 %dict_len.i, %dict_len_inc.i
  %xtraiter2 = and i32 %dict_next_len.i, 1
  %10 = icmp eq i32 %9, 1
  br i1 %10, label %dict_find_after103.i.loopexit.unr-lcssa, label %dict_find_body102.i.preheader.new

dict_find_body102.i.preheader.new:                ; preds = %dict_find_body102.i.preheader
  %unroll_iter5 = and i32 %dict_next_len.i, -2
  br label %dict_find_body102.i

dict_find_body102.i:                              ; preds = %dict_find_body102.i, %dict_find_body102.i.preheader.new
  %dict_find_next12325492553.i = phi i32 [ 0, %dict_find_body102.i.preheader.new ], [ %dict_find_next123.i.1, %dict_find_body102.i ]
  %dict_find_next_result12125502552.i = phi i32 [ -1, %dict_find_body102.i.preheader.new ], [ %dict_find_next_result121.i.1, %dict_find_body102.i ]
  %niter6 = phi i32 [ 0, %dict_find_body102.i.preheader.new ], [ %niter6.next.1, %dict_find_body102.i ]
  %dict_find_not_found_yet108.i = icmp eq i32 %dict_find_next_result12125502552.i, -1
  %11 = sext i32 %dict_find_next12325492553.i to i64
  %dict_key_value_ptr111.i = getelementptr inbounds double, ptr %dict_key_values_base80.i, i64 %11
  %dict_key_value112.i = load double, ptr %dict_key_value_ptr111.i, align 8
  %dict_key_tag_ptr115.i = getelementptr inbounds i32, ptr %dict_key_tags_base83.i, i64 %11
  %dict_key_tag116.i = load i32, ptr %dict_key_tag_ptr115.i, align 4
  %value_tag_eq117.i = icmp eq i32 %dict_key_tag116.i, %list_tag95.i
  %value_eq118.i = fcmp oeq double %dict_key_value112.i, %list_value94.i
  %runtime_eq119.i = and i1 %value_eq118.i, %value_tag_eq117.i
  %dict_find_should_store120.i = and i1 %dict_find_not_found_yet108.i, %runtime_eq119.i
  %dict_find_next_result121.i = select i1 %dict_find_should_store120.i, i32 %dict_find_next12325492553.i, i32 %dict_find_next_result12125502552.i
  %dict_find_next123.i = or disjoint i32 %dict_find_next12325492553.i, 1
  %dict_find_not_found_yet108.i.1 = icmp eq i32 %dict_find_next_result121.i, -1
  %12 = sext i32 %dict_find_next123.i to i64
  %dict_key_value_ptr111.i.1 = getelementptr inbounds double, ptr %dict_key_values_base80.i, i64 %12
  %dict_key_value112.i.1 = load double, ptr %dict_key_value_ptr111.i.1, align 8
  %dict_key_tag_ptr115.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base83.i, i64 %12
  %dict_key_tag116.i.1 = load i32, ptr %dict_key_tag_ptr115.i.1, align 4
  %value_tag_eq117.i.1 = icmp eq i32 %dict_key_tag116.i.1, %list_tag95.i
  %value_eq118.i.1 = fcmp oeq double %dict_key_value112.i.1, %list_value94.i
  %runtime_eq119.i.1 = and i1 %value_eq118.i.1, %value_tag_eq117.i.1
  %dict_find_should_store120.i.1 = and i1 %dict_find_not_found_yet108.i.1, %runtime_eq119.i.1
  %dict_find_next_result121.i.1 = select i1 %dict_find_should_store120.i.1, i32 %dict_find_next123.i, i32 %dict_find_next_result121.i
  %dict_find_next123.i.1 = add nuw i32 %dict_find_next12325492553.i, 2
  %niter6.next.1 = add i32 %niter6, 2
  %niter6.ncmp.1.not = icmp eq i32 %niter6.next.1, %unroll_iter5
  br i1 %niter6.ncmp.1.not, label %dict_find_after103.i.loopexit.unr-lcssa, label %dict_find_body102.i

dict_find_after103.i.loopexit.unr-lcssa:          ; preds = %dict_find_body102.i, %dict_find_body102.i.preheader
  %dict_find_next_result121.i.lcssa.ph = phi i32 [ undef, %dict_find_body102.i.preheader ], [ %dict_find_next_result121.i.1, %dict_find_body102.i ]
  %dict_find_next12325492553.i.unr = phi i32 [ 0, %dict_find_body102.i.preheader ], [ %dict_find_next123.i.1, %dict_find_body102.i ]
  %dict_find_next_result12125502552.i.unr = phi i32 [ -1, %dict_find_body102.i.preheader ], [ %dict_find_next_result121.i.1, %dict_find_body102.i ]
  %lcmp.mod3.not = icmp eq i32 %xtraiter2, 0
  br i1 %lcmp.mod3.not, label %dict_find_after103.i, label %dict_find_body102.i.epil

dict_find_body102.i.epil:                         ; preds = %dict_find_after103.i.loopexit.unr-lcssa
  %dict_find_not_found_yet108.i.epil = icmp eq i32 %dict_find_next_result12125502552.i.unr, -1
  %13 = sext i32 %dict_find_next12325492553.i.unr to i64
  %dict_key_value_ptr111.i.epil = getelementptr inbounds double, ptr %dict_key_values_base80.i, i64 %13
  %dict_key_value112.i.epil = load double, ptr %dict_key_value_ptr111.i.epil, align 8
  %dict_key_tag_ptr115.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base83.i, i64 %13
  %dict_key_tag116.i.epil = load i32, ptr %dict_key_tag_ptr115.i.epil, align 4
  %value_tag_eq117.i.epil = icmp eq i32 %dict_key_tag116.i.epil, %list_tag95.i
  %value_eq118.i.epil = fcmp oeq double %dict_key_value112.i.epil, %list_value94.i
  %runtime_eq119.i.epil = and i1 %value_eq118.i.epil, %value_tag_eq117.i.epil
  %dict_find_should_store120.i.epil = and i1 %dict_find_not_found_yet108.i.epil, %runtime_eq119.i.epil
  %dict_find_next_result121.i.epil = select i1 %dict_find_should_store120.i.epil, i32 %dict_find_next12325492553.i.unr, i32 %dict_find_next_result12125502552.i.unr
  br label %dict_find_after103.i

dict_find_after103.i:                             ; preds = %dict_find_body102.i.epil, %dict_find_after103.i.loopexit.unr-lcssa, %dict_grow_after.i
  %dict_find_next_result1212550.lcssa.i = phi i32 [ -1, %dict_grow_after.i ], [ %dict_find_next_result121.i.lcssa.ph, %dict_find_after103.i.loopexit.unr-lcssa ], [ %dict_find_next_result121.i.epil, %dict_find_body102.i.epil ]
  %dict_not_found125.i = icmp eq i32 %dict_find_next_result1212550.lcssa.i, -1
  %dict_capacity127.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth128.not.i = icmp ult i32 %dict_next_len.i, %dict_capacity127.i
  br i1 %dict_needs_growth128.not.i, label %dict_grow_after130.i, label %dict_grow129.i

dict_grow129.i:                                   ; preds = %dict_find_after103.i
  %dict_capacity_doubled131.i = shl i32 %dict_capacity127.i, 1
  %dict_value_bytes132.i = shl i32 %dict_capacity127.i, 4
  %dict_tag_bytes133.i = shl i32 %dict_capacity127.i, 3
  %dict_key_values139.i = tail call ptr @realloc(ptr %dict_key_values_base80.i, i32 %dict_value_bytes132.i)
  store ptr %dict_key_values139.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags140.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags141.i = tail call ptr @realloc(ptr %dict_key_tags140.i, i32 %dict_tag_bytes133.i)
  store ptr %dict_key_tags141.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values142.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values143.i = tail call ptr @realloc(ptr %dict_values142.i, i32 %dict_value_bytes132.i)
  store ptr %dict_values143.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags144.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags145.i = tail call ptr @realloc(ptr %dict_value_tags144.i, i32 %dict_tag_bytes133.i)
  store ptr %dict_value_tags145.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled131.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after130.i

dict_grow_after130.i:                             ; preds = %dict_grow129.i, %dict_find_after103.i
  %dict_store_index146.i = select i1 %dict_not_found125.i, i32 %dict_next_len.i, i32 %dict_find_next_result1212550.lcssa.i
  %dict_key_values_base148.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %14 = sext i32 %dict_store_index146.i to i64
  %dict_key_value_ptr149.i = getelementptr inbounds double, ptr %dict_key_values_base148.i, i64 %14
  store double %list_value94.i, ptr %dict_key_value_ptr149.i, align 8
  %dict_key_tags_base151.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr152.i = getelementptr inbounds i32, ptr %dict_key_tags_base151.i, i64 %14
  store i32 %list_tag95.i, ptr %dict_key_tag_ptr152.i, align 4
  %dict_values_base154.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr155.i = getelementptr inbounds double, ptr %dict_values_base154.i, i64 %14
  store double 2.000000e+01, ptr %dict_value_ptr155.i, align 8
  %dict_value_tags_base157.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr158.i = getelementptr inbounds i32, ptr %dict_value_tags_base157.i, i64 %14
  store i32 0, ptr %dict_value_tag_ptr158.i, align 4
  %dict_len_inc159.i = zext i1 %dict_not_found125.i to i32
  %dict_next_len160.i = add i32 %dict_next_len.i, %dict_len_inc159.i
  store i32 %dict_next_len160.i, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going1992558.not.i = icmp eq i32 %dict_next_len160.i, 0
  br i1 %dict_find_keep_going1992558.not.i, label %dict_find_after197.i, label %dict_find_body196.i.preheader

dict_find_body196.i.preheader:                    ; preds = %dict_grow_after130.i
  %15 = add i32 %dict_len.i, %dict_len_inc.i
  %16 = add i32 %15, %dict_len_inc159.i
  %xtraiter7 = and i32 %dict_next_len160.i, 1
  %17 = icmp eq i32 %16, 1
  br i1 %17, label %dict_find_after197.i.loopexit.unr-lcssa, label %dict_find_body196.i.preheader.new

dict_find_body196.i.preheader.new:                ; preds = %dict_find_body196.i.preheader
  %unroll_iter10 = and i32 %dict_next_len160.i, -2
  br label %dict_find_body196.i

dict_find_body196.i:                              ; preds = %dict_find_body196.i, %dict_find_body196.i.preheader.new
  %dict_find_next21725562560.i = phi i32 [ 0, %dict_find_body196.i.preheader.new ], [ %dict_find_next217.i.1, %dict_find_body196.i ]
  %dict_find_next_result21525572559.i = phi i32 [ -1, %dict_find_body196.i.preheader.new ], [ %dict_find_next_result215.i.1, %dict_find_body196.i ]
  %niter11 = phi i32 [ 0, %dict_find_body196.i.preheader.new ], [ %niter11.next.1, %dict_find_body196.i ]
  %dict_find_not_found_yet202.i = icmp eq i32 %dict_find_next_result21525572559.i, -1
  %18 = sext i32 %dict_find_next21725562560.i to i64
  %dict_key_value_ptr205.i = getelementptr inbounds double, ptr %dict_key_values_base148.i, i64 %18
  %dict_key_value206.i = load double, ptr %dict_key_value_ptr205.i, align 8
  %dict_key_tag_ptr209.i = getelementptr inbounds i32, ptr %dict_key_tags_base151.i, i64 %18
  %dict_key_tag210.i = load i32, ptr %dict_key_tag_ptr209.i, align 4
  %value_tag_eq211.i = icmp eq i32 %dict_key_tag210.i, 0
  %value_eq212.i = fcmp oeq double %dict_key_value206.i, 1.000000e+00
  %runtime_eq213.i = and i1 %value_eq212.i, %value_tag_eq211.i
  %dict_find_should_store214.i = and i1 %dict_find_not_found_yet202.i, %runtime_eq213.i
  %dict_find_next_result215.i = select i1 %dict_find_should_store214.i, i32 %dict_find_next21725562560.i, i32 %dict_find_next_result21525572559.i
  %dict_find_next217.i = or disjoint i32 %dict_find_next21725562560.i, 1
  %dict_find_not_found_yet202.i.1 = icmp eq i32 %dict_find_next_result215.i, -1
  %19 = sext i32 %dict_find_next217.i to i64
  %dict_key_value_ptr205.i.1 = getelementptr inbounds double, ptr %dict_key_values_base148.i, i64 %19
  %dict_key_value206.i.1 = load double, ptr %dict_key_value_ptr205.i.1, align 8
  %dict_key_tag_ptr209.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base151.i, i64 %19
  %dict_key_tag210.i.1 = load i32, ptr %dict_key_tag_ptr209.i.1, align 4
  %value_tag_eq211.i.1 = icmp eq i32 %dict_key_tag210.i.1, 0
  %value_eq212.i.1 = fcmp oeq double %dict_key_value206.i.1, 1.000000e+00
  %runtime_eq213.i.1 = and i1 %value_eq212.i.1, %value_tag_eq211.i.1
  %dict_find_should_store214.i.1 = and i1 %dict_find_not_found_yet202.i.1, %runtime_eq213.i.1
  %dict_find_next_result215.i.1 = select i1 %dict_find_should_store214.i.1, i32 %dict_find_next217.i, i32 %dict_find_next_result215.i
  %dict_find_next217.i.1 = add nuw i32 %dict_find_next21725562560.i, 2
  %niter11.next.1 = add i32 %niter11, 2
  %niter11.ncmp.1.not = icmp eq i32 %niter11.next.1, %unroll_iter10
  br i1 %niter11.ncmp.1.not, label %dict_find_after197.i.loopexit.unr-lcssa, label %dict_find_body196.i

dict_find_after197.i.loopexit.unr-lcssa:          ; preds = %dict_find_body196.i, %dict_find_body196.i.preheader
  %dict_find_next_result215.i.lcssa.ph = phi i32 [ undef, %dict_find_body196.i.preheader ], [ %dict_find_next_result215.i.1, %dict_find_body196.i ]
  %dict_find_next21725562560.i.unr = phi i32 [ 0, %dict_find_body196.i.preheader ], [ %dict_find_next217.i.1, %dict_find_body196.i ]
  %dict_find_next_result21525572559.i.unr = phi i32 [ -1, %dict_find_body196.i.preheader ], [ %dict_find_next_result215.i.1, %dict_find_body196.i ]
  %lcmp.mod8.not = icmp eq i32 %xtraiter7, 0
  br i1 %lcmp.mod8.not, label %dict_find_after197.i, label %dict_find_body196.i.epil

dict_find_body196.i.epil:                         ; preds = %dict_find_after197.i.loopexit.unr-lcssa
  %dict_find_not_found_yet202.i.epil = icmp eq i32 %dict_find_next_result21525572559.i.unr, -1
  %20 = sext i32 %dict_find_next21725562560.i.unr to i64
  %dict_key_value_ptr205.i.epil = getelementptr inbounds double, ptr %dict_key_values_base148.i, i64 %20
  %dict_key_value206.i.epil = load double, ptr %dict_key_value_ptr205.i.epil, align 8
  %dict_key_tag_ptr209.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base151.i, i64 %20
  %dict_key_tag210.i.epil = load i32, ptr %dict_key_tag_ptr209.i.epil, align 4
  %value_tag_eq211.i.epil = icmp eq i32 %dict_key_tag210.i.epil, 0
  %value_eq212.i.epil = fcmp oeq double %dict_key_value206.i.epil, 1.000000e+00
  %runtime_eq213.i.epil = and i1 %value_eq212.i.epil, %value_tag_eq211.i.epil
  %dict_find_should_store214.i.epil = and i1 %dict_find_not_found_yet202.i.epil, %runtime_eq213.i.epil
  %dict_find_next_result215.i.epil = select i1 %dict_find_should_store214.i.epil, i32 %dict_find_next21725562560.i.unr, i32 %dict_find_next_result21525572559.i.unr
  br label %dict_find_after197.i

dict_find_after197.i:                             ; preds = %dict_find_body196.i.epil, %dict_find_after197.i.loopexit.unr-lcssa, %dict_grow_after130.i
  %dict_find_next_result2152557.lcssa.i = phi i32 [ -1, %dict_grow_after130.i ], [ %dict_find_next_result215.i.lcssa.ph, %dict_find_after197.i.loopexit.unr-lcssa ], [ %dict_find_next_result215.i.epil, %dict_find_body196.i.epil ]
  %21 = sext i32 %dict_find_next_result2152557.lcssa.i to i64
  %dict_value_ptr221.i = getelementptr inbounds double, ptr %dict_values_base154.i, i64 %21
  %dict_value_tag_ptr224.i = getelementptr inbounds i32, ptr %dict_value_tags_base157.i, i64 %21
  %dict_value.i = load double, ptr %dict_value_ptr221.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr224.i, align 4
  switch i32 %dict_value_tag.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 7, label %print_tuple.i
    i32 6, label %print_dict.i
    i32 4, label %print_string.i
  ]

print_bool.i:                                     ; preds = %dict_find_after197.i
  %bool_true.i = fcmp ueq double %dict_value.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_string.i:                                   ; preds = %dict_find_after197.i
  %string_id.i = fptoui double %dict_value.i to i32
  switch i32 %string_id.i, label %print_after.i [
    i32 0, label %print_string_0.i
    i32 1, label %print_string_1.i
  ]

print_list.i:                                     ; preds = %dict_find_after197.i
  %putchar2463.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %dict_value.i to i32
  %22 = sext i32 %list_len_id.i to i64
  %list_length_ptr236.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %22
  %list_len237.i = load i32, ptr %list_length_ptr236.i, align 4
  %print_list_keep_going2567.not.i = icmp eq i32 %list_len237.i, 0
  br i1 %print_list_keep_going2567.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot240.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %22
  %list_value_base241.peel.i = load ptr, ptr %list_value_base_slot240.i, align 8
  %list_value246.peel.i = load double, ptr %list_value_base241.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value246.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len237.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %dict_find_after197.i
  %putchar2459.i = tail call i32 @putchar(i32 40)
  %list_len_id249.i = fptoui double %dict_value.i to i32
  %23 = sext i32 %list_len_id249.i to i64
  %list_length_ptr250.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %23
  %list_len251.i = load i32, ptr %list_length_ptr250.i, align 4
  %cond.i = icmp eq i32 %list_len251.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_body254.lr.ph.i

print_list_body254.lr.ph.i:                       ; preds = %print_tuple.i
  %list_value_base_slot264.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %23
  %list_value_base265.peel.i = load ptr, ptr %list_value_base_slot264.i, align 8
  %list_value270.peel.i = load double, ptr %list_value_base265.peel.i, align 8
  %print_inline_number_call272.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value270.peel.i)
  %cond2704.i = icmp eq i32 %list_len251.i, 1
  br i1 %cond2704.i, label %print_tuple_single_comma.i, label %print_list_body254.i

print_dict.i:                                     ; preds = %dict_find_after197.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id276.i = fptoui double %dict_value.i to i32
  %24 = sext i32 %dict_len_id276.i to i64
  %dict_length_ptr277.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %24
  %dict_len278.i = load i32, ptr %dict_length_ptr277.i, align 4
  %print_dict_keep_going2563.not.i = icmp eq i32 %dict_len278.i, 0
  br i1 %print_dict_keep_going2563.not.i, label %print_dict_after.i, label %print_dict_body.lr.ph.i

print_dict_body.lr.ph.i:                          ; preds = %print_dict.i
  %dict_key_values_slot280.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %24
  %dict_values_slot286.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %24
  %dict_key_values_base281.peel.i = load ptr, ptr %dict_key_values_slot280.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base281.peel.i, align 8
  %dict_values_base287.peel.i = load ptr, ptr %dict_values_slot286.i, align 8
  %print_dict_value289.peel.i = load double, ptr %dict_values_base287.peel.i, align 8
  %print_inline_number_call293.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call294.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value289.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len278.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_number.i:                                   ; preds = %dict_find_after197.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_dict_after.i, %print_tuple_close.i, %print_list_after.i, %print_string_1.i, %print_string_0.i, %print_false.i, %print_true.i, %print_number.i, %print_string.i
  %dict_len330.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going3372571.not.i = icmp eq i32 %dict_len330.i, 0
  br i1 %dict_find_keep_going3372571.not.i, label %dict_find_after335.i, label %dict_find_body334.lr.ph.i

dict_find_body334.lr.ph.i:                        ; preds = %print_after.i
  %dict_key_values_base342.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base346.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter12 = and i32 %dict_len330.i, 1
  %25 = icmp eq i32 %dict_len330.i, 1
  br i1 %25, label %dict_find_after335.i.loopexit.unr-lcssa, label %dict_find_body334.lr.ph.i.new

dict_find_body334.lr.ph.i.new:                    ; preds = %dict_find_body334.lr.ph.i
  %unroll_iter15 = and i32 %dict_len330.i, -2
  br label %dict_find_body334.i

print_true.i:                                     ; preds = %print_bool.i
  %puts2467.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts2466.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after.i

print_string_0.i:                                 ; preds = %print_string.i
  %puts2457.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after.i

print_string_1.i:                                 ; preds = %print_string.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge24642568.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base241.i = load ptr, ptr %list_value_base_slot240.i, align 8
  %26 = sext i32 %storemerge24642568.i to i64
  %list_value_ptr242.i = getelementptr inbounds double, ptr %list_value_base241.i, i64 %26
  %list_value246.i = load double, ptr %list_value_ptr242.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value246.i)
  %print_list_next.i = add nuw i32 %storemerge24642568.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len237.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts2465.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after.i

print_list_body254.i:                             ; preds = %print_list_body254.lr.ph.i, %print_list_body254.i
  %storemerge24602566.i = phi i32 [ %print_list_next274.i, %print_list_body254.i ], [ 1, %print_list_body254.lr.ph.i ]
  %print_list_comma_call262.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base265.i = load ptr, ptr %list_value_base_slot264.i, align 8
  %27 = sext i32 %storemerge24602566.i to i64
  %list_value_ptr266.i = getelementptr inbounds double, ptr %list_value_base265.i, i64 %27
  %list_value270.i = load double, ptr %list_value_ptr266.i, align 8
  %print_inline_number_call272.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value270.i)
  %print_list_next274.i = add nuw i32 %storemerge24602566.i, 1
  %print_list_keep_going257.i = icmp ult i32 %print_list_next274.i, %list_len251.i
  br i1 %print_list_keep_going257.i, label %print_list_body254.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_body254.lr.ph.i
  %putchar2461.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body254.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts2462.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_body.lr.ph.i, %print_dict_body.i
  %storemerge2564.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_body.lr.ph.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base281.i = load ptr, ptr %dict_key_values_slot280.i, align 8
  %28 = sext i32 %storemerge2564.i to i64
  %dict_key_value_ptr282.i = getelementptr inbounds double, ptr %dict_key_values_base281.i, i64 %28
  %print_dict_key.i = load double, ptr %dict_key_value_ptr282.i, align 8
  %dict_values_base287.i = load ptr, ptr %dict_values_slot286.i, align 8
  %dict_value_ptr288.i = getelementptr inbounds double, ptr %dict_values_base287.i, i64 %28
  %print_dict_value289.i = load double, ptr %dict_value_ptr288.i, align 8
  %print_inline_number_call293.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call294.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value289.i)
  %print_dict_next.i = add nuw i32 %storemerge2564.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len278.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !3

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_body.lr.ph.i, %print_dict.i
  %puts2458.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after.i

dict_find_body334.i:                              ; preds = %dict_find_body334.i, %dict_find_body334.lr.ph.i.new
  %dict_find_next35525692573.i = phi i32 [ 0, %dict_find_body334.lr.ph.i.new ], [ %dict_find_next355.i.1, %dict_find_body334.i ]
  %dict_find_next_result35325702572.i = phi i32 [ -1, %dict_find_body334.lr.ph.i.new ], [ %dict_find_next_result353.i.1, %dict_find_body334.i ]
  %niter16 = phi i32 [ 0, %dict_find_body334.lr.ph.i.new ], [ %niter16.next.1, %dict_find_body334.i ]
  %dict_find_not_found_yet340.i = icmp eq i32 %dict_find_next_result35325702572.i, -1
  %29 = sext i32 %dict_find_next35525692573.i to i64
  %dict_key_value_ptr343.i = getelementptr inbounds double, ptr %dict_key_values_base342.i, i64 %29
  %dict_key_value344.i = load double, ptr %dict_key_value_ptr343.i, align 8
  %dict_key_tag_ptr347.i = getelementptr inbounds i32, ptr %dict_key_tags_base346.i, i64 %29
  %dict_key_tag348.i = load i32, ptr %dict_key_tag_ptr347.i, align 4
  %value_tag_eq349.i = icmp eq i32 %dict_key_tag348.i, 0
  %value_eq350.i = fcmp oeq double %dict_key_value344.i, 2.000000e+00
  %runtime_eq351.i = and i1 %value_eq350.i, %value_tag_eq349.i
  %dict_find_should_store352.i = and i1 %dict_find_not_found_yet340.i, %runtime_eq351.i
  %dict_find_next_result353.i = select i1 %dict_find_should_store352.i, i32 %dict_find_next35525692573.i, i32 %dict_find_next_result35325702572.i
  %dict_find_next355.i = or disjoint i32 %dict_find_next35525692573.i, 1
  %dict_find_not_found_yet340.i.1 = icmp eq i32 %dict_find_next_result353.i, -1
  %30 = sext i32 %dict_find_next355.i to i64
  %dict_key_value_ptr343.i.1 = getelementptr inbounds double, ptr %dict_key_values_base342.i, i64 %30
  %dict_key_value344.i.1 = load double, ptr %dict_key_value_ptr343.i.1, align 8
  %dict_key_tag_ptr347.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base346.i, i64 %30
  %dict_key_tag348.i.1 = load i32, ptr %dict_key_tag_ptr347.i.1, align 4
  %value_tag_eq349.i.1 = icmp eq i32 %dict_key_tag348.i.1, 0
  %value_eq350.i.1 = fcmp oeq double %dict_key_value344.i.1, 2.000000e+00
  %runtime_eq351.i.1 = and i1 %value_eq350.i.1, %value_tag_eq349.i.1
  %dict_find_should_store352.i.1 = and i1 %dict_find_not_found_yet340.i.1, %runtime_eq351.i.1
  %dict_find_next_result353.i.1 = select i1 %dict_find_should_store352.i.1, i32 %dict_find_next355.i, i32 %dict_find_next_result353.i
  %dict_find_next355.i.1 = add nuw i32 %dict_find_next35525692573.i, 2
  %niter16.next.1 = add i32 %niter16, 2
  %niter16.ncmp.1.not = icmp eq i32 %niter16.next.1, %unroll_iter15
  br i1 %niter16.ncmp.1.not, label %dict_find_after335.i.loopexit.unr-lcssa, label %dict_find_body334.i

dict_find_after335.i.loopexit.unr-lcssa:          ; preds = %dict_find_body334.i, %dict_find_body334.lr.ph.i
  %dict_find_next_result353.i.lcssa.ph = phi i32 [ undef, %dict_find_body334.lr.ph.i ], [ %dict_find_next_result353.i.1, %dict_find_body334.i ]
  %dict_find_next35525692573.i.unr = phi i32 [ 0, %dict_find_body334.lr.ph.i ], [ %dict_find_next355.i.1, %dict_find_body334.i ]
  %dict_find_next_result35325702572.i.unr = phi i32 [ -1, %dict_find_body334.lr.ph.i ], [ %dict_find_next_result353.i.1, %dict_find_body334.i ]
  %lcmp.mod13.not = icmp eq i32 %xtraiter12, 0
  br i1 %lcmp.mod13.not, label %dict_find_after335.i, label %dict_find_body334.i.epil

dict_find_body334.i.epil:                         ; preds = %dict_find_after335.i.loopexit.unr-lcssa
  %dict_find_not_found_yet340.i.epil = icmp eq i32 %dict_find_next_result35325702572.i.unr, -1
  %31 = sext i32 %dict_find_next35525692573.i.unr to i64
  %dict_key_value_ptr343.i.epil = getelementptr inbounds double, ptr %dict_key_values_base342.i, i64 %31
  %dict_key_value344.i.epil = load double, ptr %dict_key_value_ptr343.i.epil, align 8
  %dict_key_tag_ptr347.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base346.i, i64 %31
  %dict_key_tag348.i.epil = load i32, ptr %dict_key_tag_ptr347.i.epil, align 4
  %value_tag_eq349.i.epil = icmp eq i32 %dict_key_tag348.i.epil, 0
  %value_eq350.i.epil = fcmp oeq double %dict_key_value344.i.epil, 2.000000e+00
  %runtime_eq351.i.epil = and i1 %value_eq350.i.epil, %value_tag_eq349.i.epil
  %dict_find_should_store352.i.epil = and i1 %dict_find_not_found_yet340.i.epil, %runtime_eq351.i.epil
  %dict_find_next_result353.i.epil = select i1 %dict_find_should_store352.i.epil, i32 %dict_find_next35525692573.i.unr, i32 %dict_find_next_result35325702572.i.unr
  br label %dict_find_after335.i

dict_find_after335.i:                             ; preds = %dict_find_body334.i.epil, %dict_find_after335.i.loopexit.unr-lcssa, %print_after.i
  %dict_find_next_result3532570.lcssa.i = phi i32 [ -1, %print_after.i ], [ %dict_find_next_result353.i.lcssa.ph, %dict_find_after335.i.loopexit.unr-lcssa ], [ %dict_find_next_result353.i.epil, %dict_find_body334.i.epil ]
  %dict_values_base358.i = load ptr, ptr %dict_values_slot.i, align 8
  %32 = sext i32 %dict_find_next_result3532570.lcssa.i to i64
  %dict_value_ptr359.i = getelementptr inbounds double, ptr %dict_values_base358.i, i64 %32
  %dict_value_tags_base361.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr362.i = getelementptr inbounds i32, ptr %dict_value_tags_base361.i, i64 %32
  %dict_value363.i = load double, ptr %dict_value_ptr359.i, align 8
  %dict_value_tag364.i = load i32, ptr %dict_value_tag_ptr362.i, align 4
  switch i32 %dict_value_tag364.i, label %print_number380.i [
    i32 1, label %print_bool375.i
    i32 5, label %print_list377.i
    i32 7, label %print_tuple378.i
    i32 6, label %print_dict379.i
    i32 4, label %print_string376.i
  ]

print_bool375.i:                                  ; preds = %dict_find_after335.i
  %bool_true391.i = fcmp ueq double %dict_value363.i, 0.000000e+00
  br i1 %bool_true391.i, label %print_false393.i, label %print_true392.i

print_string376.i:                                ; preds = %dict_find_after335.i
  %string_id396.i = fptoui double %dict_value363.i to i32
  switch i32 %string_id396.i, label %print_after381.i [
    i32 0, label %print_string_0398.i
    i32 1, label %print_string_1399.i
  ]

print_list377.i:                                  ; preds = %dict_find_after335.i
  %putchar2477.i = tail call i32 @putchar(i32 91)
  %list_len_id403.i = fptoui double %dict_value363.i to i32
  %33 = sext i32 %list_len_id403.i to i64
  %list_length_ptr404.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %33
  %list_len405.i = load i32, ptr %list_length_ptr404.i, align 4
  %print_list_keep_going4112580.not.i = icmp eq i32 %list_len405.i, 0
  br i1 %print_list_keep_going4112580.not.i, label %print_list_after409.i, label %print_list_body408.lr.ph.i

print_list_body408.lr.ph.i:                       ; preds = %print_list377.i
  %list_value_base_slot418.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %33
  %list_value_base419.peel.i = load ptr, ptr %list_value_base_slot418.i, align 8
  %list_value424.peel.i = load double, ptr %list_value_base419.peel.i, align 8
  %print_inline_number_call426.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value424.peel.i)
  %print_list_keep_going411.peel.not.i = icmp eq i32 %list_len405.i, 1
  br i1 %print_list_keep_going411.peel.not.i, label %print_list_after409.i, label %print_list_body408.i

print_tuple378.i:                                 ; preds = %dict_find_after335.i
  %putchar2473.i = tail call i32 @putchar(i32 40)
  %list_len_id431.i = fptoui double %dict_value363.i to i32
  %34 = sext i32 %list_len_id431.i to i64
  %list_length_ptr432.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %34
  %list_len433.i = load i32, ptr %list_length_ptr432.i, align 4
  %cond2705.i = icmp eq i32 %list_len433.i, 0
  br i1 %cond2705.i, label %print_tuple_close458.i, label %print_list_body436.lr.ph.i

print_list_body436.lr.ph.i:                       ; preds = %print_tuple378.i
  %list_value_base_slot446.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %34
  %list_value_base447.peel.i = load ptr, ptr %list_value_base_slot446.i, align 8
  %list_value452.peel.i = load double, ptr %list_value_base447.peel.i, align 8
  %print_inline_number_call454.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value452.peel.i)
  %cond2706.i = icmp eq i32 %list_len433.i, 1
  br i1 %cond2706.i, label %print_tuple_single_comma457.i, label %print_list_body436.i

print_dict379.i:                                  ; preds = %dict_find_after335.i
  %putchar2470.i = tail call i32 @putchar(i32 123)
  %dict_len_id463.i = fptoui double %dict_value363.i to i32
  %35 = sext i32 %dict_len_id463.i to i64
  %dict_length_ptr464.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %35
  %dict_len465.i = load i32, ptr %dict_length_ptr464.i, align 4
  %print_dict_keep_going4722576.not.i = icmp eq i32 %dict_len465.i, 0
  br i1 %print_dict_keep_going4722576.not.i, label %print_dict_after470.i, label %print_dict_body469.lr.ph.i

print_dict_body469.lr.ph.i:                       ; preds = %print_dict379.i
  %dict_key_values_slot478.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %35
  %dict_values_slot486.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %35
  %dict_key_values_base479.peel.i = load ptr, ptr %dict_key_values_slot478.i, align 8
  %print_dict_key481.peel.i = load double, ptr %dict_key_values_base479.peel.i, align 8
  %dict_values_base487.peel.i = load ptr, ptr %dict_values_slot486.i, align 8
  %print_dict_value489.peel.i = load double, ptr %dict_values_base487.peel.i, align 8
  %print_inline_number_call494.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key481.peel.i)
  %print_dict_colon495.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call496.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value489.peel.i)
  %print_dict_keep_going472.peel.not.i = icmp eq i32 %dict_len465.i, 1
  br i1 %print_dict_keep_going472.peel.not.i, label %print_dict_after470.i, label %print_dict_body469.i

print_number380.i:                                ; preds = %dict_find_after335.i
  %print_number_call500.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value363.i)
  br label %print_after381.i

print_after381.i:                                 ; preds = %print_dict_after470.i, %print_tuple_close458.i, %print_list_after409.i, %print_string_1399.i, %print_string_0398.i, %print_false393.i, %print_true392.i, %print_number380.i, %print_string376.i
  %dict_len545.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going5522584.not.i = icmp eq i32 %dict_len545.i, 0
  br i1 %dict_find_keep_going5522584.not.i, label %dict_find_after550.i, label %dict_find_body549.lr.ph.i

dict_find_body549.lr.ph.i:                        ; preds = %print_after381.i
  %dict_key_values_base557.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base561.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter17 = and i32 %dict_len545.i, 1
  %36 = icmp eq i32 %dict_len545.i, 1
  br i1 %36, label %dict_find_after550.i.loopexit.unr-lcssa, label %dict_find_body549.lr.ph.i.new

dict_find_body549.lr.ph.i.new:                    ; preds = %dict_find_body549.lr.ph.i
  %unroll_iter20 = and i32 %dict_len545.i, -2
  br label %dict_find_body549.i

print_true392.i:                                  ; preds = %print_bool375.i
  %puts2481.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after381.i

print_false393.i:                                 ; preds = %print_bool375.i
  %puts2480.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after381.i

print_string_0398.i:                              ; preds = %print_string376.i
  %puts2469.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after381.i

print_string_1399.i:                              ; preds = %print_string376.i
  %puts2468.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after381.i

print_list_body408.i:                             ; preds = %print_list_body408.lr.ph.i, %print_list_body408.i
  %storemerge24782581.i = phi i32 [ %print_list_next428.i, %print_list_body408.i ], [ 1, %print_list_body408.lr.ph.i ]
  %print_list_comma_call416.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base419.i = load ptr, ptr %list_value_base_slot418.i, align 8
  %37 = sext i32 %storemerge24782581.i to i64
  %list_value_ptr420.i = getelementptr inbounds double, ptr %list_value_base419.i, i64 %37
  %list_value424.i = load double, ptr %list_value_ptr420.i, align 8
  %print_inline_number_call426.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value424.i)
  %print_list_next428.i = add nuw i32 %storemerge24782581.i, 1
  %print_list_keep_going411.i = icmp ult i32 %print_list_next428.i, %list_len405.i
  br i1 %print_list_keep_going411.i, label %print_list_body408.i, label %print_list_after409.i, !llvm.loop !4

print_list_after409.i:                            ; preds = %print_list_body408.i, %print_list_body408.lr.ph.i, %print_list377.i
  %puts2479.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after381.i

print_list_body436.i:                             ; preds = %print_list_body436.lr.ph.i, %print_list_body436.i
  %storemerge24742579.i = phi i32 [ %print_list_next456.i, %print_list_body436.i ], [ 1, %print_list_body436.lr.ph.i ]
  %print_list_comma_call444.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base447.i = load ptr, ptr %list_value_base_slot446.i, align 8
  %38 = sext i32 %storemerge24742579.i to i64
  %list_value_ptr448.i = getelementptr inbounds double, ptr %list_value_base447.i, i64 %38
  %list_value452.i = load double, ptr %list_value_ptr448.i, align 8
  %print_inline_number_call454.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value452.i)
  %print_list_next456.i = add nuw i32 %storemerge24742579.i, 1
  %print_list_keep_going439.i = icmp ult i32 %print_list_next456.i, %list_len433.i
  br i1 %print_list_keep_going439.i, label %print_list_body436.i, label %print_tuple_close458.i, !llvm.loop !5

print_tuple_single_comma457.i:                    ; preds = %print_list_body436.lr.ph.i
  %putchar2475.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close458.i

print_tuple_close458.i:                           ; preds = %print_list_body436.i, %print_tuple_single_comma457.i, %print_tuple378.i
  %puts2476.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after381.i

print_dict_body469.i:                             ; preds = %print_dict_body469.lr.ph.i, %print_dict_body469.i
  %storemerge24712577.i = phi i32 [ %print_dict_next498.i, %print_dict_body469.i ], [ 1, %print_dict_body469.lr.ph.i ]
  %print_dict_comma_call477.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base479.i = load ptr, ptr %dict_key_values_slot478.i, align 8
  %39 = sext i32 %storemerge24712577.i to i64
  %dict_key_value_ptr480.i = getelementptr inbounds double, ptr %dict_key_values_base479.i, i64 %39
  %print_dict_key481.i = load double, ptr %dict_key_value_ptr480.i, align 8
  %dict_values_base487.i = load ptr, ptr %dict_values_slot486.i, align 8
  %dict_value_ptr488.i = getelementptr inbounds double, ptr %dict_values_base487.i, i64 %39
  %print_dict_value489.i = load double, ptr %dict_value_ptr488.i, align 8
  %print_inline_number_call494.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key481.i)
  %print_dict_colon495.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call496.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value489.i)
  %print_dict_next498.i = add nuw i32 %storemerge24712577.i, 1
  %print_dict_keep_going472.i = icmp ult i32 %print_dict_next498.i, %dict_len465.i
  br i1 %print_dict_keep_going472.i, label %print_dict_body469.i, label %print_dict_after470.i, !llvm.loop !6

print_dict_after470.i:                            ; preds = %print_dict_body469.i, %print_dict_body469.lr.ph.i, %print_dict379.i
  %puts2472.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after381.i

dict_find_body549.i:                              ; preds = %dict_find_body549.i, %dict_find_body549.lr.ph.i.new
  %dict_find_next57025822586.i = phi i32 [ 0, %dict_find_body549.lr.ph.i.new ], [ %dict_find_next570.i.1, %dict_find_body549.i ]
  %dict_find_next_result56825832585.i = phi i32 [ -1, %dict_find_body549.lr.ph.i.new ], [ %dict_find_next_result568.i.1, %dict_find_body549.i ]
  %niter21 = phi i32 [ 0, %dict_find_body549.lr.ph.i.new ], [ %niter21.next.1, %dict_find_body549.i ]
  %dict_find_not_found_yet555.i = icmp eq i32 %dict_find_next_result56825832585.i, -1
  %40 = sext i32 %dict_find_next57025822586.i to i64
  %dict_key_value_ptr558.i = getelementptr inbounds double, ptr %dict_key_values_base557.i, i64 %40
  %dict_key_value559.i = load double, ptr %dict_key_value_ptr558.i, align 8
  %dict_key_tag_ptr562.i = getelementptr inbounds i32, ptr %dict_key_tags_base561.i, i64 %40
  %dict_key_tag563.i = load i32, ptr %dict_key_tag_ptr562.i, align 4
  %value_tag_eq564.i = icmp eq i32 %dict_key_tag563.i, 0
  %value_eq565.i = fcmp oeq double %dict_key_value559.i, 2.000000e+00
  %runtime_eq566.i = and i1 %value_eq565.i, %value_tag_eq564.i
  %dict_find_should_store567.i = and i1 %dict_find_not_found_yet555.i, %runtime_eq566.i
  %dict_find_next_result568.i = select i1 %dict_find_should_store567.i, i32 %dict_find_next57025822586.i, i32 %dict_find_next_result56825832585.i
  %dict_find_next570.i = or disjoint i32 %dict_find_next57025822586.i, 1
  %dict_find_not_found_yet555.i.1 = icmp eq i32 %dict_find_next_result568.i, -1
  %41 = sext i32 %dict_find_next570.i to i64
  %dict_key_value_ptr558.i.1 = getelementptr inbounds double, ptr %dict_key_values_base557.i, i64 %41
  %dict_key_value559.i.1 = load double, ptr %dict_key_value_ptr558.i.1, align 8
  %dict_key_tag_ptr562.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base561.i, i64 %41
  %dict_key_tag563.i.1 = load i32, ptr %dict_key_tag_ptr562.i.1, align 4
  %value_tag_eq564.i.1 = icmp eq i32 %dict_key_tag563.i.1, 0
  %value_eq565.i.1 = fcmp oeq double %dict_key_value559.i.1, 2.000000e+00
  %runtime_eq566.i.1 = and i1 %value_eq565.i.1, %value_tag_eq564.i.1
  %dict_find_should_store567.i.1 = and i1 %dict_find_not_found_yet555.i.1, %runtime_eq566.i.1
  %dict_find_next_result568.i.1 = select i1 %dict_find_should_store567.i.1, i32 %dict_find_next570.i, i32 %dict_find_next_result568.i
  %dict_find_next570.i.1 = add nuw i32 %dict_find_next57025822586.i, 2
  %niter21.next.1 = add i32 %niter21, 2
  %niter21.ncmp.1.not = icmp eq i32 %niter21.next.1, %unroll_iter20
  br i1 %niter21.ncmp.1.not, label %dict_find_after550.i.loopexit.unr-lcssa, label %dict_find_body549.i

dict_find_after550.i.loopexit.unr-lcssa:          ; preds = %dict_find_body549.i, %dict_find_body549.lr.ph.i
  %dict_find_next_result568.i.lcssa.ph = phi i32 [ undef, %dict_find_body549.lr.ph.i ], [ %dict_find_next_result568.i.1, %dict_find_body549.i ]
  %dict_find_next57025822586.i.unr = phi i32 [ 0, %dict_find_body549.lr.ph.i ], [ %dict_find_next570.i.1, %dict_find_body549.i ]
  %dict_find_next_result56825832585.i.unr = phi i32 [ -1, %dict_find_body549.lr.ph.i ], [ %dict_find_next_result568.i.1, %dict_find_body549.i ]
  %lcmp.mod18.not = icmp eq i32 %xtraiter17, 0
  br i1 %lcmp.mod18.not, label %dict_find_after550.i, label %dict_find_body549.i.epil

dict_find_body549.i.epil:                         ; preds = %dict_find_after550.i.loopexit.unr-lcssa
  %dict_find_not_found_yet555.i.epil = icmp eq i32 %dict_find_next_result56825832585.i.unr, -1
  %42 = sext i32 %dict_find_next57025822586.i.unr to i64
  %dict_key_value_ptr558.i.epil = getelementptr inbounds double, ptr %dict_key_values_base557.i, i64 %42
  %dict_key_value559.i.epil = load double, ptr %dict_key_value_ptr558.i.epil, align 8
  %dict_key_tag_ptr562.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base561.i, i64 %42
  %dict_key_tag563.i.epil = load i32, ptr %dict_key_tag_ptr562.i.epil, align 4
  %value_tag_eq564.i.epil = icmp eq i32 %dict_key_tag563.i.epil, 0
  %value_eq565.i.epil = fcmp oeq double %dict_key_value559.i.epil, 2.000000e+00
  %runtime_eq566.i.epil = and i1 %value_eq565.i.epil, %value_tag_eq564.i.epil
  %dict_find_should_store567.i.epil = and i1 %dict_find_not_found_yet555.i.epil, %runtime_eq566.i.epil
  %dict_find_next_result568.i.epil = select i1 %dict_find_should_store567.i.epil, i32 %dict_find_next57025822586.i.unr, i32 %dict_find_next_result56825832585.i.unr
  br label %dict_find_after550.i

dict_find_after550.i:                             ; preds = %dict_find_body549.i.epil, %dict_find_after550.i.loopexit.unr-lcssa, %print_after381.i
  %dict_find_next_result5682583.lcssa.i = phi i32 [ -1, %print_after381.i ], [ %dict_find_next_result568.i.lcssa.ph, %dict_find_after550.i.loopexit.unr-lcssa ], [ %dict_find_next_result568.i.epil, %dict_find_body549.i.epil ]
  %dict_not_found572.i = icmp eq i32 %dict_find_next_result5682583.lcssa.i, -1
  %dict_capacity574.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth575.not.i = icmp ult i32 %dict_len545.i, %dict_capacity574.i
  br i1 %dict_needs_growth575.not.i, label %dict_grow_after577.i, label %dict_grow576.i

dict_grow576.i:                                   ; preds = %dict_find_after550.i
  %dict_capacity_doubled578.i = shl i32 %dict_capacity574.i, 1
  %dict_value_bytes579.i = shl i32 %dict_capacity574.i, 4
  %dict_tag_bytes580.i = shl i32 %dict_capacity574.i, 3
  %dict_key_values585.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_values586.i = tail call ptr @realloc(ptr %dict_key_values585.i, i32 %dict_value_bytes579.i)
  store ptr %dict_key_values586.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags587.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags588.i = tail call ptr @realloc(ptr %dict_key_tags587.i, i32 %dict_tag_bytes580.i)
  store ptr %dict_key_tags588.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values589.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values590.i = tail call ptr @realloc(ptr %dict_values589.i, i32 %dict_value_bytes579.i)
  store ptr %dict_values590.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags591.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags592.i = tail call ptr @realloc(ptr %dict_value_tags591.i, i32 %dict_tag_bytes580.i)
  store ptr %dict_value_tags592.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled578.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after577.i

dict_grow_after577.i:                             ; preds = %dict_grow576.i, %dict_find_after550.i
  %dict_store_index593.i = select i1 %dict_not_found572.i, i32 %dict_len545.i, i32 %dict_find_next_result5682583.lcssa.i
  %dict_key_values_base595.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %43 = sext i32 %dict_store_index593.i to i64
  %dict_key_value_ptr596.i = getelementptr inbounds double, ptr %dict_key_values_base595.i, i64 %43
  store double 2.000000e+00, ptr %dict_key_value_ptr596.i, align 8
  %dict_key_tags_base598.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr599.i = getelementptr inbounds i32, ptr %dict_key_tags_base598.i, i64 %43
  store i32 0, ptr %dict_key_tag_ptr599.i, align 4
  %dict_values_base601.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr602.i = getelementptr inbounds double, ptr %dict_values_base601.i, i64 %43
  store double 9.900000e+01, ptr %dict_value_ptr602.i, align 8
  %dict_value_tags_base604.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr605.i = getelementptr inbounds i32, ptr %dict_value_tags_base604.i, i64 %43
  store i32 0, ptr %dict_value_tag_ptr605.i, align 4
  %dict_len_inc606.i = zext i1 %dict_not_found572.i to i32
  %dict_next_len607.i = add i32 %dict_len545.i, %dict_len_inc606.i
  store i32 %dict_next_len607.i, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going6402591.not.i = icmp eq i32 %dict_next_len607.i, 0
  br i1 %dict_find_keep_going6402591.not.i, label %dict_find_after638.i, label %dict_find_body637.i.preheader

dict_find_body637.i.preheader:                    ; preds = %dict_grow_after577.i
  %44 = add i32 %dict_len545.i, %dict_len_inc606.i
  %xtraiter22 = and i32 %dict_next_len607.i, 1
  %45 = icmp eq i32 %44, 1
  br i1 %45, label %dict_find_after638.i.loopexit.unr-lcssa, label %dict_find_body637.i.preheader.new

dict_find_body637.i.preheader.new:                ; preds = %dict_find_body637.i.preheader
  %unroll_iter25 = and i32 %dict_next_len607.i, -2
  br label %dict_find_body637.i

dict_find_body637.i:                              ; preds = %dict_find_body637.i, %dict_find_body637.i.preheader.new
  %dict_find_next65825892593.i = phi i32 [ 0, %dict_find_body637.i.preheader.new ], [ %dict_find_next658.i.1, %dict_find_body637.i ]
  %dict_find_next_result65625902592.i = phi i32 [ -1, %dict_find_body637.i.preheader.new ], [ %dict_find_next_result656.i.1, %dict_find_body637.i ]
  %niter26 = phi i32 [ 0, %dict_find_body637.i.preheader.new ], [ %niter26.next.1, %dict_find_body637.i ]
  %dict_find_not_found_yet643.i = icmp eq i32 %dict_find_next_result65625902592.i, -1
  %46 = sext i32 %dict_find_next65825892593.i to i64
  %dict_key_value_ptr646.i = getelementptr inbounds double, ptr %dict_key_values_base595.i, i64 %46
  %dict_key_value647.i = load double, ptr %dict_key_value_ptr646.i, align 8
  %dict_key_tag_ptr650.i = getelementptr inbounds i32, ptr %dict_key_tags_base598.i, i64 %46
  %dict_key_tag651.i = load i32, ptr %dict_key_tag_ptr650.i, align 4
  %value_tag_eq652.i = icmp eq i32 %dict_key_tag651.i, 0
  %value_eq653.i = fcmp oeq double %dict_key_value647.i, 1.000000e+00
  %runtime_eq654.i = and i1 %value_eq653.i, %value_tag_eq652.i
  %dict_find_should_store655.i = and i1 %dict_find_not_found_yet643.i, %runtime_eq654.i
  %dict_find_next_result656.i = select i1 %dict_find_should_store655.i, i32 %dict_find_next65825892593.i, i32 %dict_find_next_result65625902592.i
  %dict_find_next658.i = or disjoint i32 %dict_find_next65825892593.i, 1
  %dict_find_not_found_yet643.i.1 = icmp eq i32 %dict_find_next_result656.i, -1
  %47 = sext i32 %dict_find_next658.i to i64
  %dict_key_value_ptr646.i.1 = getelementptr inbounds double, ptr %dict_key_values_base595.i, i64 %47
  %dict_key_value647.i.1 = load double, ptr %dict_key_value_ptr646.i.1, align 8
  %dict_key_tag_ptr650.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base598.i, i64 %47
  %dict_key_tag651.i.1 = load i32, ptr %dict_key_tag_ptr650.i.1, align 4
  %value_tag_eq652.i.1 = icmp eq i32 %dict_key_tag651.i.1, 0
  %value_eq653.i.1 = fcmp oeq double %dict_key_value647.i.1, 1.000000e+00
  %runtime_eq654.i.1 = and i1 %value_eq653.i.1, %value_tag_eq652.i.1
  %dict_find_should_store655.i.1 = and i1 %dict_find_not_found_yet643.i.1, %runtime_eq654.i.1
  %dict_find_next_result656.i.1 = select i1 %dict_find_should_store655.i.1, i32 %dict_find_next658.i, i32 %dict_find_next_result656.i
  %dict_find_next658.i.1 = add nuw i32 %dict_find_next65825892593.i, 2
  %niter26.next.1 = add i32 %niter26, 2
  %niter26.ncmp.1.not = icmp eq i32 %niter26.next.1, %unroll_iter25
  br i1 %niter26.ncmp.1.not, label %dict_find_after638.i.loopexit.unr-lcssa, label %dict_find_body637.i

dict_find_after638.i.loopexit.unr-lcssa:          ; preds = %dict_find_body637.i, %dict_find_body637.i.preheader
  %dict_find_next_result656.i.lcssa.ph = phi i32 [ undef, %dict_find_body637.i.preheader ], [ %dict_find_next_result656.i.1, %dict_find_body637.i ]
  %dict_find_next65825892593.i.unr = phi i32 [ 0, %dict_find_body637.i.preheader ], [ %dict_find_next658.i.1, %dict_find_body637.i ]
  %dict_find_next_result65625902592.i.unr = phi i32 [ -1, %dict_find_body637.i.preheader ], [ %dict_find_next_result656.i.1, %dict_find_body637.i ]
  %lcmp.mod23.not = icmp eq i32 %xtraiter22, 0
  br i1 %lcmp.mod23.not, label %dict_find_after638.i, label %dict_find_body637.i.epil

dict_find_body637.i.epil:                         ; preds = %dict_find_after638.i.loopexit.unr-lcssa
  %dict_find_not_found_yet643.i.epil = icmp eq i32 %dict_find_next_result65625902592.i.unr, -1
  %48 = sext i32 %dict_find_next65825892593.i.unr to i64
  %dict_key_value_ptr646.i.epil = getelementptr inbounds double, ptr %dict_key_values_base595.i, i64 %48
  %dict_key_value647.i.epil = load double, ptr %dict_key_value_ptr646.i.epil, align 8
  %dict_key_tag_ptr650.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base598.i, i64 %48
  %dict_key_tag651.i.epil = load i32, ptr %dict_key_tag_ptr650.i.epil, align 4
  %value_tag_eq652.i.epil = icmp eq i32 %dict_key_tag651.i.epil, 0
  %value_eq653.i.epil = fcmp oeq double %dict_key_value647.i.epil, 1.000000e+00
  %runtime_eq654.i.epil = and i1 %value_eq653.i.epil, %value_tag_eq652.i.epil
  %dict_find_should_store655.i.epil = and i1 %dict_find_not_found_yet643.i.epil, %runtime_eq654.i.epil
  %dict_find_next_result656.i.epil = select i1 %dict_find_should_store655.i.epil, i32 %dict_find_next65825892593.i.unr, i32 %dict_find_next_result65625902592.i.unr
  br label %dict_find_after638.i

dict_find_after638.i:                             ; preds = %dict_find_body637.i.epil, %dict_find_after638.i.loopexit.unr-lcssa, %dict_grow_after577.i
  %dict_find_next_result6562590.lcssa.i = phi i32 [ -1, %dict_grow_after577.i ], [ %dict_find_next_result656.i.lcssa.ph, %dict_find_after638.i.loopexit.unr-lcssa ], [ %dict_find_next_result656.i.epil, %dict_find_body637.i.epil ]
  %49 = sext i32 %dict_find_next_result6562590.lcssa.i to i64
  %dict_value_ptr662.i = getelementptr inbounds double, ptr %dict_values_base601.i, i64 %49
  %dict_value666.i = load double, ptr %dict_value_ptr662.i, align 8
  br i1 %dict_find_keep_going6402591.not.i, label %dict_find_after702.i, label %dict_find_body701.i.preheader

dict_find_body701.i.preheader:                    ; preds = %dict_find_after638.i
  %50 = add i32 %dict_len545.i, %dict_len_inc606.i
  %xtraiter27 = and i32 %dict_next_len607.i, 1
  %51 = icmp eq i32 %50, 1
  br i1 %51, label %dict_find_after702.i.loopexit.unr-lcssa, label %dict_find_body701.i.preheader.new

dict_find_body701.i.preheader.new:                ; preds = %dict_find_body701.i.preheader
  %unroll_iter30 = and i32 %dict_next_len607.i, -2
  br label %dict_find_body701.i

dict_find_body701.i:                              ; preds = %dict_find_body701.i, %dict_find_body701.i.preheader.new
  %dict_find_next72225962600.i = phi i32 [ 0, %dict_find_body701.i.preheader.new ], [ %dict_find_next722.i.1, %dict_find_body701.i ]
  %dict_find_next_result72025972599.i = phi i32 [ -1, %dict_find_body701.i.preheader.new ], [ %dict_find_next_result720.i.1, %dict_find_body701.i ]
  %niter31 = phi i32 [ 0, %dict_find_body701.i.preheader.new ], [ %niter31.next.1, %dict_find_body701.i ]
  %dict_find_not_found_yet707.i = icmp eq i32 %dict_find_next_result72025972599.i, -1
  %52 = sext i32 %dict_find_next72225962600.i to i64
  %dict_key_value_ptr710.i = getelementptr inbounds double, ptr %dict_key_values_base595.i, i64 %52
  %dict_key_value711.i = load double, ptr %dict_key_value_ptr710.i, align 8
  %dict_key_tag_ptr714.i = getelementptr inbounds i32, ptr %dict_key_tags_base598.i, i64 %52
  %dict_key_tag715.i = load i32, ptr %dict_key_tag_ptr714.i, align 4
  %value_tag_eq716.i = icmp eq i32 %dict_key_tag715.i, 0
  %value_eq717.i = fcmp oeq double %dict_key_value711.i, 2.000000e+00
  %runtime_eq718.i = and i1 %value_eq717.i, %value_tag_eq716.i
  %dict_find_should_store719.i = and i1 %dict_find_not_found_yet707.i, %runtime_eq718.i
  %dict_find_next_result720.i = select i1 %dict_find_should_store719.i, i32 %dict_find_next72225962600.i, i32 %dict_find_next_result72025972599.i
  %dict_find_next722.i = or disjoint i32 %dict_find_next72225962600.i, 1
  %dict_find_not_found_yet707.i.1 = icmp eq i32 %dict_find_next_result720.i, -1
  %53 = sext i32 %dict_find_next722.i to i64
  %dict_key_value_ptr710.i.1 = getelementptr inbounds double, ptr %dict_key_values_base595.i, i64 %53
  %dict_key_value711.i.1 = load double, ptr %dict_key_value_ptr710.i.1, align 8
  %dict_key_tag_ptr714.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base598.i, i64 %53
  %dict_key_tag715.i.1 = load i32, ptr %dict_key_tag_ptr714.i.1, align 4
  %value_tag_eq716.i.1 = icmp eq i32 %dict_key_tag715.i.1, 0
  %value_eq717.i.1 = fcmp oeq double %dict_key_value711.i.1, 2.000000e+00
  %runtime_eq718.i.1 = and i1 %value_eq717.i.1, %value_tag_eq716.i.1
  %dict_find_should_store719.i.1 = and i1 %dict_find_not_found_yet707.i.1, %runtime_eq718.i.1
  %dict_find_next_result720.i.1 = select i1 %dict_find_should_store719.i.1, i32 %dict_find_next722.i, i32 %dict_find_next_result720.i
  %dict_find_next722.i.1 = add nuw i32 %dict_find_next72225962600.i, 2
  %niter31.next.1 = add i32 %niter31, 2
  %niter31.ncmp.1.not = icmp eq i32 %niter31.next.1, %unroll_iter30
  br i1 %niter31.ncmp.1.not, label %dict_find_after702.i.loopexit.unr-lcssa, label %dict_find_body701.i

dict_find_after702.i.loopexit.unr-lcssa:          ; preds = %dict_find_body701.i, %dict_find_body701.i.preheader
  %dict_find_next_result720.i.lcssa.ph = phi i32 [ undef, %dict_find_body701.i.preheader ], [ %dict_find_next_result720.i.1, %dict_find_body701.i ]
  %dict_find_next72225962600.i.unr = phi i32 [ 0, %dict_find_body701.i.preheader ], [ %dict_find_next722.i.1, %dict_find_body701.i ]
  %dict_find_next_result72025972599.i.unr = phi i32 [ -1, %dict_find_body701.i.preheader ], [ %dict_find_next_result720.i.1, %dict_find_body701.i ]
  %lcmp.mod28.not = icmp eq i32 %xtraiter27, 0
  br i1 %lcmp.mod28.not, label %dict_find_after702.i, label %dict_find_body701.i.epil

dict_find_body701.i.epil:                         ; preds = %dict_find_after702.i.loopexit.unr-lcssa
  %dict_find_not_found_yet707.i.epil = icmp eq i32 %dict_find_next_result72025972599.i.unr, -1
  %54 = sext i32 %dict_find_next72225962600.i.unr to i64
  %dict_key_value_ptr710.i.epil = getelementptr inbounds double, ptr %dict_key_values_base595.i, i64 %54
  %dict_key_value711.i.epil = load double, ptr %dict_key_value_ptr710.i.epil, align 8
  %dict_key_tag_ptr714.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base598.i, i64 %54
  %dict_key_tag715.i.epil = load i32, ptr %dict_key_tag_ptr714.i.epil, align 4
  %value_tag_eq716.i.epil = icmp eq i32 %dict_key_tag715.i.epil, 0
  %value_eq717.i.epil = fcmp oeq double %dict_key_value711.i.epil, 2.000000e+00
  %runtime_eq718.i.epil = and i1 %value_eq717.i.epil, %value_tag_eq716.i.epil
  %dict_find_should_store719.i.epil = and i1 %dict_find_not_found_yet707.i.epil, %runtime_eq718.i.epil
  %dict_find_next_result720.i.epil = select i1 %dict_find_should_store719.i.epil, i32 %dict_find_next72225962600.i.unr, i32 %dict_find_next_result72025972599.i.unr
  br label %dict_find_after702.i

dict_find_after702.i:                             ; preds = %dict_find_body701.i.epil, %dict_find_after702.i.loopexit.unr-lcssa, %dict_find_after638.i
  %dict_find_next_result7202597.lcssa.i = phi i32 [ -1, %dict_find_after638.i ], [ %dict_find_next_result720.i.lcssa.ph, %dict_find_after702.i.loopexit.unr-lcssa ], [ %dict_find_next_result720.i.epil, %dict_find_body701.i.epil ]
  %55 = sext i32 %dict_find_next_result7202597.lcssa.i to i64
  %dict_value_ptr726.i = getelementptr inbounds double, ptr %dict_values_base601.i, i64 %55
  %dict_value730.i = load double, ptr %dict_value_ptr726.i, align 8
  %fadd.i = fadd double %dict_value666.i, %dict_value730.i
  br i1 %dict_find_keep_going6402591.not.i, label %dict_find_after787.i, label %dict_find_body786.i.preheader

dict_find_body786.i.preheader:                    ; preds = %dict_find_after702.i
  %56 = add i32 %dict_len545.i, %dict_len_inc606.i
  %xtraiter32 = and i32 %dict_next_len607.i, 1
  %57 = icmp eq i32 %56, 1
  br i1 %57, label %dict_find_after787.i.loopexit.unr-lcssa, label %dict_find_body786.i.preheader.new

dict_find_body786.i.preheader.new:                ; preds = %dict_find_body786.i.preheader
  %unroll_iter35 = and i32 %dict_next_len607.i, -2
  br label %dict_find_body786.i

dict_find_body786.i:                              ; preds = %dict_find_body786.i, %dict_find_body786.i.preheader.new
  %dict_find_next80726032607.i = phi i32 [ 0, %dict_find_body786.i.preheader.new ], [ %dict_find_next807.i.1, %dict_find_body786.i ]
  %dict_find_next_result80526042606.i = phi i32 [ -1, %dict_find_body786.i.preheader.new ], [ %dict_find_next_result805.i.1, %dict_find_body786.i ]
  %niter36 = phi i32 [ 0, %dict_find_body786.i.preheader.new ], [ %niter36.next.1, %dict_find_body786.i ]
  %dict_find_not_found_yet792.i = icmp eq i32 %dict_find_next_result80526042606.i, -1
  %58 = sext i32 %dict_find_next80726032607.i to i64
  %dict_key_value_ptr795.i = getelementptr inbounds double, ptr %dict_key_values_base595.i, i64 %58
  %dict_key_value796.i = load double, ptr %dict_key_value_ptr795.i, align 8
  %dict_key_tag_ptr799.i = getelementptr inbounds i32, ptr %dict_key_tags_base598.i, i64 %58
  %dict_key_tag800.i = load i32, ptr %dict_key_tag_ptr799.i, align 4
  %value_tag_eq801.i = icmp eq i32 %dict_key_tag800.i, 0
  %value_eq802.i = fcmp oeq double %dict_key_value796.i, 3.000000e+00
  %runtime_eq803.i = and i1 %value_eq802.i, %value_tag_eq801.i
  %dict_find_should_store804.i = and i1 %dict_find_not_found_yet792.i, %runtime_eq803.i
  %dict_find_next_result805.i = select i1 %dict_find_should_store804.i, i32 %dict_find_next80726032607.i, i32 %dict_find_next_result80526042606.i
  %dict_find_next807.i = or disjoint i32 %dict_find_next80726032607.i, 1
  %dict_find_not_found_yet792.i.1 = icmp eq i32 %dict_find_next_result805.i, -1
  %59 = sext i32 %dict_find_next807.i to i64
  %dict_key_value_ptr795.i.1 = getelementptr inbounds double, ptr %dict_key_values_base595.i, i64 %59
  %dict_key_value796.i.1 = load double, ptr %dict_key_value_ptr795.i.1, align 8
  %dict_key_tag_ptr799.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base598.i, i64 %59
  %dict_key_tag800.i.1 = load i32, ptr %dict_key_tag_ptr799.i.1, align 4
  %value_tag_eq801.i.1 = icmp eq i32 %dict_key_tag800.i.1, 0
  %value_eq802.i.1 = fcmp oeq double %dict_key_value796.i.1, 3.000000e+00
  %runtime_eq803.i.1 = and i1 %value_eq802.i.1, %value_tag_eq801.i.1
  %dict_find_should_store804.i.1 = and i1 %dict_find_not_found_yet792.i.1, %runtime_eq803.i.1
  %dict_find_next_result805.i.1 = select i1 %dict_find_should_store804.i.1, i32 %dict_find_next807.i, i32 %dict_find_next_result805.i
  %dict_find_next807.i.1 = add nuw i32 %dict_find_next80726032607.i, 2
  %niter36.next.1 = add i32 %niter36, 2
  %niter36.ncmp.1.not = icmp eq i32 %niter36.next.1, %unroll_iter35
  br i1 %niter36.ncmp.1.not, label %dict_find_after787.i.loopexit.unr-lcssa, label %dict_find_body786.i

dict_find_after787.i.loopexit.unr-lcssa:          ; preds = %dict_find_body786.i, %dict_find_body786.i.preheader
  %dict_find_next_result805.i.lcssa.ph = phi i32 [ undef, %dict_find_body786.i.preheader ], [ %dict_find_next_result805.i.1, %dict_find_body786.i ]
  %dict_find_next80726032607.i.unr = phi i32 [ 0, %dict_find_body786.i.preheader ], [ %dict_find_next807.i.1, %dict_find_body786.i ]
  %dict_find_next_result80526042606.i.unr = phi i32 [ -1, %dict_find_body786.i.preheader ], [ %dict_find_next_result805.i.1, %dict_find_body786.i ]
  %lcmp.mod33.not = icmp eq i32 %xtraiter32, 0
  br i1 %lcmp.mod33.not, label %dict_find_after787.i, label %dict_find_body786.i.epil

dict_find_body786.i.epil:                         ; preds = %dict_find_after787.i.loopexit.unr-lcssa
  %dict_find_not_found_yet792.i.epil = icmp eq i32 %dict_find_next_result80526042606.i.unr, -1
  %60 = sext i32 %dict_find_next80726032607.i.unr to i64
  %dict_key_value_ptr795.i.epil = getelementptr inbounds double, ptr %dict_key_values_base595.i, i64 %60
  %dict_key_value796.i.epil = load double, ptr %dict_key_value_ptr795.i.epil, align 8
  %dict_key_tag_ptr799.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base598.i, i64 %60
  %dict_key_tag800.i.epil = load i32, ptr %dict_key_tag_ptr799.i.epil, align 4
  %value_tag_eq801.i.epil = icmp eq i32 %dict_key_tag800.i.epil, 0
  %value_eq802.i.epil = fcmp oeq double %dict_key_value796.i.epil, 3.000000e+00
  %runtime_eq803.i.epil = and i1 %value_eq802.i.epil, %value_tag_eq801.i.epil
  %dict_find_should_store804.i.epil = and i1 %dict_find_not_found_yet792.i.epil, %runtime_eq803.i.epil
  %dict_find_next_result805.i.epil = select i1 %dict_find_should_store804.i.epil, i32 %dict_find_next80726032607.i.unr, i32 %dict_find_next_result80526042606.i.unr
  br label %dict_find_after787.i

dict_find_after787.i:                             ; preds = %dict_find_body786.i.epil, %dict_find_after787.i.loopexit.unr-lcssa, %dict_find_after702.i
  %dict_find_next_result8052604.lcssa.i = phi i32 [ -1, %dict_find_after702.i ], [ %dict_find_next_result805.i.lcssa.ph, %dict_find_after787.i.loopexit.unr-lcssa ], [ %dict_find_next_result805.i.epil, %dict_find_body786.i.epil ]
  %dict_not_found809.i = icmp eq i32 %dict_find_next_result8052604.lcssa.i, -1
  %dict_capacity811.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth812.not.i = icmp ult i32 %dict_next_len607.i, %dict_capacity811.i
  br i1 %dict_needs_growth812.not.i, label %dict_grow_after814.i, label %dict_grow813.i

dict_grow813.i:                                   ; preds = %dict_find_after787.i
  %dict_capacity_doubled815.i = shl i32 %dict_capacity811.i, 1
  %dict_value_bytes816.i = shl i32 %dict_capacity811.i, 4
  %dict_tag_bytes817.i = shl i32 %dict_capacity811.i, 3
  %dict_key_values823.i = tail call ptr @realloc(ptr %dict_key_values_base595.i, i32 %dict_value_bytes816.i)
  store ptr %dict_key_values823.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags824.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags825.i = tail call ptr @realloc(ptr %dict_key_tags824.i, i32 %dict_tag_bytes817.i)
  store ptr %dict_key_tags825.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values826.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values827.i = tail call ptr @realloc(ptr %dict_values826.i, i32 %dict_value_bytes816.i)
  store ptr %dict_values827.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags828.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags829.i = tail call ptr @realloc(ptr %dict_value_tags828.i, i32 %dict_tag_bytes817.i)
  store ptr %dict_value_tags829.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled815.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after814.i

dict_grow_after814.i:                             ; preds = %dict_grow813.i, %dict_find_after787.i
  %dict_store_index830.i = select i1 %dict_not_found809.i, i32 %dict_next_len607.i, i32 %dict_find_next_result8052604.lcssa.i
  %dict_key_values_base832.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %61 = sext i32 %dict_store_index830.i to i64
  %dict_key_value_ptr833.i = getelementptr inbounds double, ptr %dict_key_values_base832.i, i64 %61
  store double 3.000000e+00, ptr %dict_key_value_ptr833.i, align 8
  %dict_key_tags_base835.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr836.i = getelementptr inbounds i32, ptr %dict_key_tags_base835.i, i64 %61
  store i32 0, ptr %dict_key_tag_ptr836.i, align 4
  %dict_values_base838.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr839.i = getelementptr inbounds double, ptr %dict_values_base838.i, i64 %61
  store double %fadd.i, ptr %dict_value_ptr839.i, align 8
  %dict_value_tags_base841.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr842.i = getelementptr inbounds i32, ptr %dict_value_tags_base841.i, i64 %61
  store i32 0, ptr %dict_value_tag_ptr842.i, align 4
  %dict_len_inc843.i = zext i1 %dict_not_found809.i to i32
  %dict_next_len844.i = add i32 %dict_next_len607.i, %dict_len_inc843.i
  store i32 %dict_next_len844.i, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going8772612.not.i = icmp eq i32 %dict_next_len844.i, 0
  br i1 %dict_find_keep_going8772612.not.i, label %dict_find_after875.i, label %dict_find_body874.i.preheader

dict_find_body874.i.preheader:                    ; preds = %dict_grow_after814.i
  %62 = add i32 %dict_len545.i, %dict_len_inc606.i
  %63 = add i32 %62, %dict_len_inc843.i
  %xtraiter37 = and i32 %dict_next_len844.i, 1
  %64 = icmp eq i32 %63, 1
  br i1 %64, label %dict_find_after875.i.loopexit.unr-lcssa, label %dict_find_body874.i.preheader.new

dict_find_body874.i.preheader.new:                ; preds = %dict_find_body874.i.preheader
  %unroll_iter40 = and i32 %dict_next_len844.i, -2
  br label %dict_find_body874.i

dict_find_body874.i:                              ; preds = %dict_find_body874.i, %dict_find_body874.i.preheader.new
  %dict_find_next89526102614.i = phi i32 [ 0, %dict_find_body874.i.preheader.new ], [ %dict_find_next895.i.1, %dict_find_body874.i ]
  %dict_find_next_result89326112613.i = phi i32 [ -1, %dict_find_body874.i.preheader.new ], [ %dict_find_next_result893.i.1, %dict_find_body874.i ]
  %niter41 = phi i32 [ 0, %dict_find_body874.i.preheader.new ], [ %niter41.next.1, %dict_find_body874.i ]
  %dict_find_not_found_yet880.i = icmp eq i32 %dict_find_next_result89326112613.i, -1
  %65 = sext i32 %dict_find_next89526102614.i to i64
  %dict_key_value_ptr883.i = getelementptr inbounds double, ptr %dict_key_values_base832.i, i64 %65
  %dict_key_value884.i = load double, ptr %dict_key_value_ptr883.i, align 8
  %dict_key_tag_ptr887.i = getelementptr inbounds i32, ptr %dict_key_tags_base835.i, i64 %65
  %dict_key_tag888.i = load i32, ptr %dict_key_tag_ptr887.i, align 4
  %value_tag_eq889.i = icmp eq i32 %dict_key_tag888.i, 0
  %value_eq890.i = fcmp oeq double %dict_key_value884.i, 2.000000e+00
  %runtime_eq891.i = and i1 %value_eq890.i, %value_tag_eq889.i
  %dict_find_should_store892.i = and i1 %dict_find_not_found_yet880.i, %runtime_eq891.i
  %dict_find_next_result893.i = select i1 %dict_find_should_store892.i, i32 %dict_find_next89526102614.i, i32 %dict_find_next_result89326112613.i
  %dict_find_next895.i = or disjoint i32 %dict_find_next89526102614.i, 1
  %dict_find_not_found_yet880.i.1 = icmp eq i32 %dict_find_next_result893.i, -1
  %66 = sext i32 %dict_find_next895.i to i64
  %dict_key_value_ptr883.i.1 = getelementptr inbounds double, ptr %dict_key_values_base832.i, i64 %66
  %dict_key_value884.i.1 = load double, ptr %dict_key_value_ptr883.i.1, align 8
  %dict_key_tag_ptr887.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base835.i, i64 %66
  %dict_key_tag888.i.1 = load i32, ptr %dict_key_tag_ptr887.i.1, align 4
  %value_tag_eq889.i.1 = icmp eq i32 %dict_key_tag888.i.1, 0
  %value_eq890.i.1 = fcmp oeq double %dict_key_value884.i.1, 2.000000e+00
  %runtime_eq891.i.1 = and i1 %value_eq890.i.1, %value_tag_eq889.i.1
  %dict_find_should_store892.i.1 = and i1 %dict_find_not_found_yet880.i.1, %runtime_eq891.i.1
  %dict_find_next_result893.i.1 = select i1 %dict_find_should_store892.i.1, i32 %dict_find_next895.i, i32 %dict_find_next_result893.i
  %dict_find_next895.i.1 = add nuw i32 %dict_find_next89526102614.i, 2
  %niter41.next.1 = add i32 %niter41, 2
  %niter41.ncmp.1.not = icmp eq i32 %niter41.next.1, %unroll_iter40
  br i1 %niter41.ncmp.1.not, label %dict_find_after875.i.loopexit.unr-lcssa, label %dict_find_body874.i

dict_find_after875.i.loopexit.unr-lcssa:          ; preds = %dict_find_body874.i, %dict_find_body874.i.preheader
  %dict_find_next_result893.i.lcssa.ph = phi i32 [ undef, %dict_find_body874.i.preheader ], [ %dict_find_next_result893.i.1, %dict_find_body874.i ]
  %dict_find_next89526102614.i.unr = phi i32 [ 0, %dict_find_body874.i.preheader ], [ %dict_find_next895.i.1, %dict_find_body874.i ]
  %dict_find_next_result89326112613.i.unr = phi i32 [ -1, %dict_find_body874.i.preheader ], [ %dict_find_next_result893.i.1, %dict_find_body874.i ]
  %lcmp.mod38.not = icmp eq i32 %xtraiter37, 0
  br i1 %lcmp.mod38.not, label %dict_find_after875.i, label %dict_find_body874.i.epil

dict_find_body874.i.epil:                         ; preds = %dict_find_after875.i.loopexit.unr-lcssa
  %dict_find_not_found_yet880.i.epil = icmp eq i32 %dict_find_next_result89326112613.i.unr, -1
  %67 = sext i32 %dict_find_next89526102614.i.unr to i64
  %dict_key_value_ptr883.i.epil = getelementptr inbounds double, ptr %dict_key_values_base832.i, i64 %67
  %dict_key_value884.i.epil = load double, ptr %dict_key_value_ptr883.i.epil, align 8
  %dict_key_tag_ptr887.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base835.i, i64 %67
  %dict_key_tag888.i.epil = load i32, ptr %dict_key_tag_ptr887.i.epil, align 4
  %value_tag_eq889.i.epil = icmp eq i32 %dict_key_tag888.i.epil, 0
  %value_eq890.i.epil = fcmp oeq double %dict_key_value884.i.epil, 2.000000e+00
  %runtime_eq891.i.epil = and i1 %value_eq890.i.epil, %value_tag_eq889.i.epil
  %dict_find_should_store892.i.epil = and i1 %dict_find_not_found_yet880.i.epil, %runtime_eq891.i.epil
  %dict_find_next_result893.i.epil = select i1 %dict_find_should_store892.i.epil, i32 %dict_find_next89526102614.i.unr, i32 %dict_find_next_result89326112613.i.unr
  br label %dict_find_after875.i

dict_find_after875.i:                             ; preds = %dict_find_body874.i.epil, %dict_find_after875.i.loopexit.unr-lcssa, %dict_grow_after814.i
  %dict_find_next_result8932611.lcssa.i = phi i32 [ -1, %dict_grow_after814.i ], [ %dict_find_next_result893.i.lcssa.ph, %dict_find_after875.i.loopexit.unr-lcssa ], [ %dict_find_next_result893.i.epil, %dict_find_body874.i.epil ]
  %68 = sext i32 %dict_find_next_result8932611.lcssa.i to i64
  %dict_value_ptr899.i = getelementptr inbounds double, ptr %dict_values_base838.i, i64 %68
  %dict_value_tag_ptr902.i = getelementptr inbounds i32, ptr %dict_value_tags_base841.i, i64 %68
  %dict_value903.i = load double, ptr %dict_value_ptr899.i, align 8
  %dict_value_tag904.i = load i32, ptr %dict_value_tag_ptr902.i, align 4
  switch i32 %dict_value_tag904.i, label %print_number920.i [
    i32 1, label %print_bool915.i
    i32 5, label %print_list917.i
    i32 7, label %print_tuple918.i
    i32 6, label %print_dict919.i
    i32 4, label %print_string916.i
  ]

print_bool915.i:                                  ; preds = %dict_find_after875.i
  %bool_true931.i = fcmp ueq double %dict_value903.i, 0.000000e+00
  br i1 %bool_true931.i, label %print_false933.i, label %print_true932.i

print_string916.i:                                ; preds = %dict_find_after875.i
  %string_id936.i = fptoui double %dict_value903.i to i32
  switch i32 %string_id936.i, label %print_after921.i [
    i32 0, label %print_string_0938.i
    i32 1, label %print_string_1939.i
  ]

print_list917.i:                                  ; preds = %dict_find_after875.i
  %putchar2491.i = tail call i32 @putchar(i32 91)
  %list_len_id943.i = fptoui double %dict_value903.i to i32
  %69 = sext i32 %list_len_id943.i to i64
  %list_length_ptr944.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %69
  %list_len945.i = load i32, ptr %list_length_ptr944.i, align 4
  %print_list_keep_going9512621.not.i = icmp eq i32 %list_len945.i, 0
  br i1 %print_list_keep_going9512621.not.i, label %print_list_after949.i, label %print_list_body948.lr.ph.i

print_list_body948.lr.ph.i:                       ; preds = %print_list917.i
  %list_value_base_slot958.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %69
  %list_value_base959.peel.i = load ptr, ptr %list_value_base_slot958.i, align 8
  %list_value964.peel.i = load double, ptr %list_value_base959.peel.i, align 8
  %print_inline_number_call966.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value964.peel.i)
  %print_list_keep_going951.peel.not.i = icmp eq i32 %list_len945.i, 1
  br i1 %print_list_keep_going951.peel.not.i, label %print_list_after949.i, label %print_list_body948.i

print_tuple918.i:                                 ; preds = %dict_find_after875.i
  %putchar2487.i = tail call i32 @putchar(i32 40)
  %list_len_id971.i = fptoui double %dict_value903.i to i32
  %70 = sext i32 %list_len_id971.i to i64
  %list_length_ptr972.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %70
  %list_len973.i = load i32, ptr %list_length_ptr972.i, align 4
  %cond2707.i = icmp eq i32 %list_len973.i, 0
  br i1 %cond2707.i, label %print_tuple_close998.i, label %print_list_body976.lr.ph.i

print_list_body976.lr.ph.i:                       ; preds = %print_tuple918.i
  %list_value_base_slot986.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %70
  %list_value_base987.peel.i = load ptr, ptr %list_value_base_slot986.i, align 8
  %list_value992.peel.i = load double, ptr %list_value_base987.peel.i, align 8
  %print_inline_number_call994.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value992.peel.i)
  %cond2708.i = icmp eq i32 %list_len973.i, 1
  br i1 %cond2708.i, label %print_tuple_single_comma997.i, label %print_list_body976.i

print_dict919.i:                                  ; preds = %dict_find_after875.i
  %putchar2484.i = tail call i32 @putchar(i32 123)
  %dict_len_id1003.i = fptoui double %dict_value903.i to i32
  %71 = sext i32 %dict_len_id1003.i to i64
  %dict_length_ptr1004.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %71
  %dict_len1005.i = load i32, ptr %dict_length_ptr1004.i, align 4
  %print_dict_keep_going10122617.not.i = icmp eq i32 %dict_len1005.i, 0
  br i1 %print_dict_keep_going10122617.not.i, label %print_dict_after1010.i, label %print_dict_body1009.lr.ph.i

print_dict_body1009.lr.ph.i:                      ; preds = %print_dict919.i
  %dict_key_values_slot1018.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %71
  %dict_values_slot1026.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %71
  %dict_key_values_base1019.peel.i = load ptr, ptr %dict_key_values_slot1018.i, align 8
  %print_dict_key1021.peel.i = load double, ptr %dict_key_values_base1019.peel.i, align 8
  %dict_values_base1027.peel.i = load ptr, ptr %dict_values_slot1026.i, align 8
  %print_dict_value1029.peel.i = load double, ptr %dict_values_base1027.peel.i, align 8
  %print_inline_number_call1034.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1021.peel.i)
  %print_dict_colon1035.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1036.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1029.peel.i)
  %print_dict_keep_going1012.peel.not.i = icmp eq i32 %dict_len1005.i, 1
  br i1 %print_dict_keep_going1012.peel.not.i, label %print_dict_after1010.i, label %print_dict_body1009.i

print_number920.i:                                ; preds = %dict_find_after875.i
  %print_number_call1040.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value903.i)
  br label %print_after921.i

print_after921.i:                                 ; preds = %print_dict_after1010.i, %print_tuple_close998.i, %print_list_after949.i, %print_string_1939.i, %print_string_0938.i, %print_false933.i, %print_true932.i, %print_number920.i, %print_string916.i
  %dict_len1076.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going10832625.not.i = icmp eq i32 %dict_len1076.i, 0
  br i1 %dict_find_keep_going10832625.not.i, label %dict_find_after1081.i, label %dict_find_body1080.lr.ph.i

dict_find_body1080.lr.ph.i:                       ; preds = %print_after921.i
  %dict_key_values_base1088.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base1092.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter42 = and i32 %dict_len1076.i, 1
  %72 = icmp eq i32 %dict_len1076.i, 1
  br i1 %72, label %dict_find_after1081.i.loopexit.unr-lcssa, label %dict_find_body1080.lr.ph.i.new

dict_find_body1080.lr.ph.i.new:                   ; preds = %dict_find_body1080.lr.ph.i
  %unroll_iter45 = and i32 %dict_len1076.i, -2
  br label %dict_find_body1080.i

print_true932.i:                                  ; preds = %print_bool915.i
  %puts2495.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after921.i

print_false933.i:                                 ; preds = %print_bool915.i
  %puts2494.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after921.i

print_string_0938.i:                              ; preds = %print_string916.i
  %puts2483.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after921.i

print_string_1939.i:                              ; preds = %print_string916.i
  %puts2482.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after921.i

print_list_body948.i:                             ; preds = %print_list_body948.lr.ph.i, %print_list_body948.i
  %storemerge24922622.i = phi i32 [ %print_list_next968.i, %print_list_body948.i ], [ 1, %print_list_body948.lr.ph.i ]
  %print_list_comma_call956.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base959.i = load ptr, ptr %list_value_base_slot958.i, align 8
  %73 = sext i32 %storemerge24922622.i to i64
  %list_value_ptr960.i = getelementptr inbounds double, ptr %list_value_base959.i, i64 %73
  %list_value964.i = load double, ptr %list_value_ptr960.i, align 8
  %print_inline_number_call966.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value964.i)
  %print_list_next968.i = add nuw i32 %storemerge24922622.i, 1
  %print_list_keep_going951.i = icmp ult i32 %print_list_next968.i, %list_len945.i
  br i1 %print_list_keep_going951.i, label %print_list_body948.i, label %print_list_after949.i, !llvm.loop !7

print_list_after949.i:                            ; preds = %print_list_body948.i, %print_list_body948.lr.ph.i, %print_list917.i
  %puts2493.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after921.i

print_list_body976.i:                             ; preds = %print_list_body976.lr.ph.i, %print_list_body976.i
  %storemerge24882620.i = phi i32 [ %print_list_next996.i, %print_list_body976.i ], [ 1, %print_list_body976.lr.ph.i ]
  %print_list_comma_call984.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base987.i = load ptr, ptr %list_value_base_slot986.i, align 8
  %74 = sext i32 %storemerge24882620.i to i64
  %list_value_ptr988.i = getelementptr inbounds double, ptr %list_value_base987.i, i64 %74
  %list_value992.i = load double, ptr %list_value_ptr988.i, align 8
  %print_inline_number_call994.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value992.i)
  %print_list_next996.i = add nuw i32 %storemerge24882620.i, 1
  %print_list_keep_going979.i = icmp ult i32 %print_list_next996.i, %list_len973.i
  br i1 %print_list_keep_going979.i, label %print_list_body976.i, label %print_tuple_close998.i, !llvm.loop !8

print_tuple_single_comma997.i:                    ; preds = %print_list_body976.lr.ph.i
  %putchar2489.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close998.i

print_tuple_close998.i:                           ; preds = %print_list_body976.i, %print_tuple_single_comma997.i, %print_tuple918.i
  %puts2490.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after921.i

print_dict_body1009.i:                            ; preds = %print_dict_body1009.lr.ph.i, %print_dict_body1009.i
  %storemerge24852618.i = phi i32 [ %print_dict_next1038.i, %print_dict_body1009.i ], [ 1, %print_dict_body1009.lr.ph.i ]
  %print_dict_comma_call1017.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base1019.i = load ptr, ptr %dict_key_values_slot1018.i, align 8
  %75 = sext i32 %storemerge24852618.i to i64
  %dict_key_value_ptr1020.i = getelementptr inbounds double, ptr %dict_key_values_base1019.i, i64 %75
  %print_dict_key1021.i = load double, ptr %dict_key_value_ptr1020.i, align 8
  %dict_values_base1027.i = load ptr, ptr %dict_values_slot1026.i, align 8
  %dict_value_ptr1028.i = getelementptr inbounds double, ptr %dict_values_base1027.i, i64 %75
  %print_dict_value1029.i = load double, ptr %dict_value_ptr1028.i, align 8
  %print_inline_number_call1034.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1021.i)
  %print_dict_colon1035.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1036.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1029.i)
  %print_dict_next1038.i = add nuw i32 %storemerge24852618.i, 1
  %print_dict_keep_going1012.i = icmp ult i32 %print_dict_next1038.i, %dict_len1005.i
  br i1 %print_dict_keep_going1012.i, label %print_dict_body1009.i, label %print_dict_after1010.i, !llvm.loop !9

print_dict_after1010.i:                           ; preds = %print_dict_body1009.i, %print_dict_body1009.lr.ph.i, %print_dict919.i
  %puts2486.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after921.i

dict_find_body1080.i:                             ; preds = %dict_find_body1080.i, %dict_find_body1080.lr.ph.i.new
  %dict_find_next110126232627.i = phi i32 [ 0, %dict_find_body1080.lr.ph.i.new ], [ %dict_find_next1101.i.1, %dict_find_body1080.i ]
  %dict_find_next_result109926242626.i = phi i32 [ -1, %dict_find_body1080.lr.ph.i.new ], [ %dict_find_next_result1099.i.1, %dict_find_body1080.i ]
  %niter46 = phi i32 [ 0, %dict_find_body1080.lr.ph.i.new ], [ %niter46.next.1, %dict_find_body1080.i ]
  %dict_find_not_found_yet1086.i = icmp eq i32 %dict_find_next_result109926242626.i, -1
  %76 = sext i32 %dict_find_next110126232627.i to i64
  %dict_key_value_ptr1089.i = getelementptr inbounds double, ptr %dict_key_values_base1088.i, i64 %76
  %dict_key_value1090.i = load double, ptr %dict_key_value_ptr1089.i, align 8
  %dict_key_tag_ptr1093.i = getelementptr inbounds i32, ptr %dict_key_tags_base1092.i, i64 %76
  %dict_key_tag1094.i = load i32, ptr %dict_key_tag_ptr1093.i, align 4
  %value_tag_eq1095.i = icmp eq i32 %dict_key_tag1094.i, 0
  %value_eq1096.i = fcmp oeq double %dict_key_value1090.i, 3.000000e+00
  %runtime_eq1097.i = and i1 %value_eq1096.i, %value_tag_eq1095.i
  %dict_find_should_store1098.i = and i1 %dict_find_not_found_yet1086.i, %runtime_eq1097.i
  %dict_find_next_result1099.i = select i1 %dict_find_should_store1098.i, i32 %dict_find_next110126232627.i, i32 %dict_find_next_result109926242626.i
  %dict_find_next1101.i = or disjoint i32 %dict_find_next110126232627.i, 1
  %dict_find_not_found_yet1086.i.1 = icmp eq i32 %dict_find_next_result1099.i, -1
  %77 = sext i32 %dict_find_next1101.i to i64
  %dict_key_value_ptr1089.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1088.i, i64 %77
  %dict_key_value1090.i.1 = load double, ptr %dict_key_value_ptr1089.i.1, align 8
  %dict_key_tag_ptr1093.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1092.i, i64 %77
  %dict_key_tag1094.i.1 = load i32, ptr %dict_key_tag_ptr1093.i.1, align 4
  %value_tag_eq1095.i.1 = icmp eq i32 %dict_key_tag1094.i.1, 0
  %value_eq1096.i.1 = fcmp oeq double %dict_key_value1090.i.1, 3.000000e+00
  %runtime_eq1097.i.1 = and i1 %value_eq1096.i.1, %value_tag_eq1095.i.1
  %dict_find_should_store1098.i.1 = and i1 %dict_find_not_found_yet1086.i.1, %runtime_eq1097.i.1
  %dict_find_next_result1099.i.1 = select i1 %dict_find_should_store1098.i.1, i32 %dict_find_next1101.i, i32 %dict_find_next_result1099.i
  %dict_find_next1101.i.1 = add nuw i32 %dict_find_next110126232627.i, 2
  %niter46.next.1 = add i32 %niter46, 2
  %niter46.ncmp.1.not = icmp eq i32 %niter46.next.1, %unroll_iter45
  br i1 %niter46.ncmp.1.not, label %dict_find_after1081.i.loopexit.unr-lcssa, label %dict_find_body1080.i

dict_find_after1081.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1080.i, %dict_find_body1080.lr.ph.i
  %dict_find_next_result1099.i.lcssa.ph = phi i32 [ undef, %dict_find_body1080.lr.ph.i ], [ %dict_find_next_result1099.i.1, %dict_find_body1080.i ]
  %dict_find_next110126232627.i.unr = phi i32 [ 0, %dict_find_body1080.lr.ph.i ], [ %dict_find_next1101.i.1, %dict_find_body1080.i ]
  %dict_find_next_result109926242626.i.unr = phi i32 [ -1, %dict_find_body1080.lr.ph.i ], [ %dict_find_next_result1099.i.1, %dict_find_body1080.i ]
  %lcmp.mod43.not = icmp eq i32 %xtraiter42, 0
  br i1 %lcmp.mod43.not, label %dict_find_after1081.i, label %dict_find_body1080.i.epil

dict_find_body1080.i.epil:                        ; preds = %dict_find_after1081.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1086.i.epil = icmp eq i32 %dict_find_next_result109926242626.i.unr, -1
  %78 = sext i32 %dict_find_next110126232627.i.unr to i64
  %dict_key_value_ptr1089.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1088.i, i64 %78
  %dict_key_value1090.i.epil = load double, ptr %dict_key_value_ptr1089.i.epil, align 8
  %dict_key_tag_ptr1093.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1092.i, i64 %78
  %dict_key_tag1094.i.epil = load i32, ptr %dict_key_tag_ptr1093.i.epil, align 4
  %value_tag_eq1095.i.epil = icmp eq i32 %dict_key_tag1094.i.epil, 0
  %value_eq1096.i.epil = fcmp oeq double %dict_key_value1090.i.epil, 3.000000e+00
  %runtime_eq1097.i.epil = and i1 %value_eq1096.i.epil, %value_tag_eq1095.i.epil
  %dict_find_should_store1098.i.epil = and i1 %dict_find_not_found_yet1086.i.epil, %runtime_eq1097.i.epil
  %dict_find_next_result1099.i.epil = select i1 %dict_find_should_store1098.i.epil, i32 %dict_find_next110126232627.i.unr, i32 %dict_find_next_result109926242626.i.unr
  br label %dict_find_after1081.i

dict_find_after1081.i:                            ; preds = %dict_find_body1080.i.epil, %dict_find_after1081.i.loopexit.unr-lcssa, %print_after921.i
  %dict_find_next_result10992624.lcssa.i = phi i32 [ -1, %print_after921.i ], [ %dict_find_next_result1099.i.lcssa.ph, %dict_find_after1081.i.loopexit.unr-lcssa ], [ %dict_find_next_result1099.i.epil, %dict_find_body1080.i.epil ]
  %dict_values_base1104.i = load ptr, ptr %dict_values_slot.i, align 8
  %79 = sext i32 %dict_find_next_result10992624.lcssa.i to i64
  %dict_value_ptr1105.i = getelementptr inbounds double, ptr %dict_values_base1104.i, i64 %79
  %dict_value_tags_base1107.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr1108.i = getelementptr inbounds i32, ptr %dict_value_tags_base1107.i, i64 %79
  %dict_value1109.i = load double, ptr %dict_value_ptr1105.i, align 8
  %dict_value_tag1110.i = load i32, ptr %dict_value_tag_ptr1108.i, align 4
  switch i32 %dict_value_tag1110.i, label %print_number1126.i [
    i32 1, label %print_bool1121.i
    i32 5, label %print_list1123.i
    i32 7, label %print_tuple1124.i
    i32 6, label %print_dict1125.i
    i32 4, label %print_string1122.i
  ]

print_bool1121.i:                                 ; preds = %dict_find_after1081.i
  %bool_true1137.i = fcmp ueq double %dict_value1109.i, 0.000000e+00
  br i1 %bool_true1137.i, label %print_false1139.i, label %print_true1138.i

print_string1122.i:                               ; preds = %dict_find_after1081.i
  %string_id1142.i = fptoui double %dict_value1109.i to i32
  switch i32 %string_id1142.i, label %print_after1127.i [
    i32 0, label %print_string_01144.i
    i32 1, label %print_string_11145.i
  ]

print_list1123.i:                                 ; preds = %dict_find_after1081.i
  %putchar2505.i = tail call i32 @putchar(i32 91)
  %list_len_id1149.i = fptoui double %dict_value1109.i to i32
  %80 = sext i32 %list_len_id1149.i to i64
  %list_length_ptr1150.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %80
  %list_len1151.i = load i32, ptr %list_length_ptr1150.i, align 4
  %print_list_keep_going11572634.not.i = icmp eq i32 %list_len1151.i, 0
  br i1 %print_list_keep_going11572634.not.i, label %print_list_after1155.i, label %print_list_body1154.lr.ph.i

print_list_body1154.lr.ph.i:                      ; preds = %print_list1123.i
  %list_value_base_slot1164.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %80
  %list_value_base1165.peel.i = load ptr, ptr %list_value_base_slot1164.i, align 8
  %list_value1170.peel.i = load double, ptr %list_value_base1165.peel.i, align 8
  %print_inline_number_call1172.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1170.peel.i)
  %print_list_keep_going1157.peel.not.i = icmp eq i32 %list_len1151.i, 1
  br i1 %print_list_keep_going1157.peel.not.i, label %print_list_after1155.i, label %print_list_body1154.i

print_tuple1124.i:                                ; preds = %dict_find_after1081.i
  %putchar2501.i = tail call i32 @putchar(i32 40)
  %list_len_id1177.i = fptoui double %dict_value1109.i to i32
  %81 = sext i32 %list_len_id1177.i to i64
  %list_length_ptr1178.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %81
  %list_len1179.i = load i32, ptr %list_length_ptr1178.i, align 4
  %cond2709.i = icmp eq i32 %list_len1179.i, 0
  br i1 %cond2709.i, label %print_tuple_close1204.i, label %print_list_body1182.lr.ph.i

print_list_body1182.lr.ph.i:                      ; preds = %print_tuple1124.i
  %list_value_base_slot1192.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %81
  %list_value_base1193.peel.i = load ptr, ptr %list_value_base_slot1192.i, align 8
  %list_value1198.peel.i = load double, ptr %list_value_base1193.peel.i, align 8
  %print_inline_number_call1200.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1198.peel.i)
  %cond2710.i = icmp eq i32 %list_len1179.i, 1
  br i1 %cond2710.i, label %print_tuple_single_comma1203.i, label %print_list_body1182.i

print_dict1125.i:                                 ; preds = %dict_find_after1081.i
  %putchar2498.i = tail call i32 @putchar(i32 123)
  %dict_len_id1209.i = fptoui double %dict_value1109.i to i32
  %82 = sext i32 %dict_len_id1209.i to i64
  %dict_length_ptr1210.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %82
  %dict_len1211.i = load i32, ptr %dict_length_ptr1210.i, align 4
  %print_dict_keep_going12182630.not.i = icmp eq i32 %dict_len1211.i, 0
  br i1 %print_dict_keep_going12182630.not.i, label %print_dict_after1216.i, label %print_dict_body1215.lr.ph.i

print_dict_body1215.lr.ph.i:                      ; preds = %print_dict1125.i
  %dict_key_values_slot1224.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %82
  %dict_values_slot1232.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %82
  %dict_key_values_base1225.peel.i = load ptr, ptr %dict_key_values_slot1224.i, align 8
  %print_dict_key1227.peel.i = load double, ptr %dict_key_values_base1225.peel.i, align 8
  %dict_values_base1233.peel.i = load ptr, ptr %dict_values_slot1232.i, align 8
  %print_dict_value1235.peel.i = load double, ptr %dict_values_base1233.peel.i, align 8
  %print_inline_number_call1240.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1227.peel.i)
  %print_dict_colon1241.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1242.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1235.peel.i)
  %print_dict_keep_going1218.peel.not.i = icmp eq i32 %dict_len1211.i, 1
  br i1 %print_dict_keep_going1218.peel.not.i, label %print_dict_after1216.i, label %print_dict_body1215.i

print_number1126.i:                               ; preds = %dict_find_after1081.i
  %print_number_call1246.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value1109.i)
  br label %print_after1127.i

print_after1127.i:                                ; preds = %print_dict_after1216.i, %print_tuple_close1204.i, %print_list_after1155.i, %print_string_11145.i, %print_string_01144.i, %print_false1139.i, %print_true1138.i, %print_number1126.i, %print_string1122.i
  %dict_len1271.i = load i32, ptr %dict_length_ptr.i, align 4
  %len_f64.i = uitofp i32 %dict_len1271.i to double
  %print_number_call1407.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %len_f64.i)
  %putchar2510.i = tail call i32 @putchar(i32 123)
  %dict_len1520.i = load i32, ptr %dict_length_ptr.i, align 4
  %print_dict_keep_going15272636.not.i = icmp eq i32 %dict_len1520.i, 0
  br i1 %print_dict_keep_going15272636.not.i, label %print_dict_after1525.i, label %print_dict_body1524.lr.ph.i

print_dict_body1524.lr.ph.i:                      ; preds = %print_after1127.i
  %dict_key_values_base1534.peel.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %print_dict_key1536.peel.i = load double, ptr %dict_key_values_base1534.peel.i, align 8
  %dict_values_base1542.peel.i = load ptr, ptr %dict_values_slot.i, align 8
  %print_dict_value1544.peel.i = load double, ptr %dict_values_base1542.peel.i, align 8
  %print_inline_number_call1549.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1536.peel.i)
  %print_dict_colon1550.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1551.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1544.peel.i)
  %print_dict_keep_going1527.peel.not.i = icmp eq i32 %dict_len1520.i, 1
  br i1 %print_dict_keep_going1527.peel.not.i, label %print_dict_after1525.i, label %print_dict_body1524.i

print_true1138.i:                                 ; preds = %print_bool1121.i
  %puts2509.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after1127.i

print_false1139.i:                                ; preds = %print_bool1121.i
  %puts2508.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after1127.i

print_string_01144.i:                             ; preds = %print_string1122.i
  %puts2497.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after1127.i

print_string_11145.i:                             ; preds = %print_string1122.i
  %puts2496.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after1127.i

print_list_body1154.i:                            ; preds = %print_list_body1154.lr.ph.i, %print_list_body1154.i
  %storemerge25062635.i = phi i32 [ %print_list_next1174.i, %print_list_body1154.i ], [ 1, %print_list_body1154.lr.ph.i ]
  %print_list_comma_call1162.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base1165.i = load ptr, ptr %list_value_base_slot1164.i, align 8
  %83 = sext i32 %storemerge25062635.i to i64
  %list_value_ptr1166.i = getelementptr inbounds double, ptr %list_value_base1165.i, i64 %83
  %list_value1170.i = load double, ptr %list_value_ptr1166.i, align 8
  %print_inline_number_call1172.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1170.i)
  %print_list_next1174.i = add nuw i32 %storemerge25062635.i, 1
  %print_list_keep_going1157.i = icmp ult i32 %print_list_next1174.i, %list_len1151.i
  br i1 %print_list_keep_going1157.i, label %print_list_body1154.i, label %print_list_after1155.i, !llvm.loop !10

print_list_after1155.i:                           ; preds = %print_list_body1154.i, %print_list_body1154.lr.ph.i, %print_list1123.i
  %puts2507.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after1127.i

print_list_body1182.i:                            ; preds = %print_list_body1182.lr.ph.i, %print_list_body1182.i
  %storemerge25022633.i = phi i32 [ %print_list_next1202.i, %print_list_body1182.i ], [ 1, %print_list_body1182.lr.ph.i ]
  %print_list_comma_call1190.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base1193.i = load ptr, ptr %list_value_base_slot1192.i, align 8
  %84 = sext i32 %storemerge25022633.i to i64
  %list_value_ptr1194.i = getelementptr inbounds double, ptr %list_value_base1193.i, i64 %84
  %list_value1198.i = load double, ptr %list_value_ptr1194.i, align 8
  %print_inline_number_call1200.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1198.i)
  %print_list_next1202.i = add nuw i32 %storemerge25022633.i, 1
  %print_list_keep_going1185.i = icmp ult i32 %print_list_next1202.i, %list_len1179.i
  br i1 %print_list_keep_going1185.i, label %print_list_body1182.i, label %print_tuple_close1204.i, !llvm.loop !11

print_tuple_single_comma1203.i:                   ; preds = %print_list_body1182.lr.ph.i
  %putchar2503.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1204.i

print_tuple_close1204.i:                          ; preds = %print_list_body1182.i, %print_tuple_single_comma1203.i, %print_tuple1124.i
  %puts2504.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after1127.i

print_dict_body1215.i:                            ; preds = %print_dict_body1215.lr.ph.i, %print_dict_body1215.i
  %storemerge24992631.i = phi i32 [ %print_dict_next1244.i, %print_dict_body1215.i ], [ 1, %print_dict_body1215.lr.ph.i ]
  %print_dict_comma_call1223.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base1225.i = load ptr, ptr %dict_key_values_slot1224.i, align 8
  %85 = sext i32 %storemerge24992631.i to i64
  %dict_key_value_ptr1226.i = getelementptr inbounds double, ptr %dict_key_values_base1225.i, i64 %85
  %print_dict_key1227.i = load double, ptr %dict_key_value_ptr1226.i, align 8
  %dict_values_base1233.i = load ptr, ptr %dict_values_slot1232.i, align 8
  %dict_value_ptr1234.i = getelementptr inbounds double, ptr %dict_values_base1233.i, i64 %85
  %print_dict_value1235.i = load double, ptr %dict_value_ptr1234.i, align 8
  %print_inline_number_call1240.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1227.i)
  %print_dict_colon1241.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1242.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1235.i)
  %print_dict_next1244.i = add nuw i32 %storemerge24992631.i, 1
  %print_dict_keep_going1218.i = icmp ult i32 %print_dict_next1244.i, %dict_len1211.i
  br i1 %print_dict_keep_going1218.i, label %print_dict_body1215.i, label %print_dict_after1216.i, !llvm.loop !12

print_dict_after1216.i:                           ; preds = %print_dict_body1215.i, %print_dict_body1215.lr.ph.i, %print_dict1125.i
  %puts2500.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after1127.i

print_dict_body1524.i:                            ; preds = %print_dict_body1524.lr.ph.i, %print_dict_body1524.i
  %storemerge25112637.i = phi i32 [ %print_dict_next1553.i, %print_dict_body1524.i ], [ 1, %print_dict_body1524.lr.ph.i ]
  %print_dict_comma_call1532.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base1534.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %86 = sext i32 %storemerge25112637.i to i64
  %dict_key_value_ptr1535.i = getelementptr inbounds double, ptr %dict_key_values_base1534.i, i64 %86
  %print_dict_key1536.i = load double, ptr %dict_key_value_ptr1535.i, align 8
  %dict_values_base1542.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr1543.i = getelementptr inbounds double, ptr %dict_values_base1542.i, i64 %86
  %print_dict_value1544.i = load double, ptr %dict_value_ptr1543.i, align 8
  %print_inline_number_call1549.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1536.i)
  %print_dict_colon1550.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1551.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1544.i)
  %print_dict_next1553.i = add nuw i32 %storemerge25112637.i, 1
  %print_dict_keep_going1527.i = icmp ult i32 %print_dict_next1553.i, %dict_len1520.i
  br i1 %print_dict_keep_going1527.i, label %print_dict_body1524.i, label %print_dict_after1525.i, !llvm.loop !13

print_dict_after1525.i:                           ; preds = %print_dict_body1524.i, %print_dict_body1524.lr.ph.i, %print_after1127.i
  %puts2512.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  %list_id1574.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1575.i = add i32 %list_id1574.i, 1
  store i32 %next_list_id1575.i, ptr @pyib_next_list_id, align 4
  %87 = sext i32 %list_id1574.i to i64
  %list_length_ptr1576.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %87
  store i32 0, ptr %list_length_ptr1576.i, align 4
  %list_capacity_ptr1577.i = getelementptr inbounds [256 x i32], ptr @pyib_list_capacities, i64 0, i64 %87
  store i32 8, ptr %list_capacity_ptr1577.i, align 4
  %list_values_alloc1578.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1579.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot1580.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %87
  %list_tag_base_slot1581.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %87
  store ptr %list_values_alloc1578.i, ptr %list_value_base_slot1580.i, align 8
  store ptr %list_tags_alloc1579.i, ptr %list_tag_base_slot1581.i, align 8
  %list_len1585.i = load i32, ptr %list_length_ptr1576.i, align 4
  %list_capacity1588.i = load i32, ptr %list_capacity_ptr1577.i, align 4
  %list_needs_growth1589.not.i = icmp ult i32 %list_len1585.i, %list_capacity1588.i
  br i1 %list_needs_growth1589.not.i, label %list_grow_after1591.i, label %list_grow1590.i

list_grow1590.i:                                  ; preds = %print_dict_after1525.i
  %list_capacity_doubled1592.i = shl i32 %list_capacity1588.i, 1
  %list_required_capacity1593.i = add i32 %list_len1585.i, 1
  %list_new_capacity1595.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1592.i, i32 %list_required_capacity1593.i)
  %list_value_bytes1596.i = shl i32 %list_new_capacity1595.i, 3
  %list_tag_bytes1597.i = shl i32 %list_new_capacity1595.i, 2
  %new_list_values1602.i = tail call ptr @realloc(ptr %list_values_alloc1578.i, i32 %list_value_bytes1596.i)
  %new_list_tags1603.i = tail call ptr @realloc(ptr %list_tags_alloc1579.i, i32 %list_tag_bytes1597.i)
  store ptr %new_list_values1602.i, ptr %list_value_base_slot1580.i, align 8
  store ptr %new_list_tags1603.i, ptr %list_tag_base_slot1581.i, align 8
  store i32 %list_new_capacity1595.i, ptr %list_capacity_ptr1577.i, align 4
  br label %list_grow_after1591.i

list_grow_after1591.i:                            ; preds = %list_grow1590.i, %print_dict_after1525.i
  %list_value_base1606.i = load ptr, ptr %list_value_base_slot1580.i, align 8
  %88 = sext i32 %list_len1585.i to i64
  %list_value_ptr1607.i = getelementptr inbounds double, ptr %list_value_base1606.i, i64 %88
  %list_tag_base1609.i = load ptr, ptr %list_tag_base_slot1581.i, align 8
  %list_tag_ptr1610.i = getelementptr inbounds i32, ptr %list_tag_base1609.i, i64 %88
  store double 0.000000e+00, ptr %list_value_ptr1607.i, align 8
  store i32 4, ptr %list_tag_ptr1610.i, align 4
  %list_len_inc1611.i = add i32 %list_len1585.i, 1
  store i32 %list_len_inc1611.i, ptr %list_length_ptr1576.i, align 4
  %list_capacity1617.i = load i32, ptr %list_capacity_ptr1577.i, align 4
  %list_needs_growth1618.not.i = icmp ult i32 %list_len_inc1611.i, %list_capacity1617.i
  br i1 %list_needs_growth1618.not.i, label %list_grow_after1620.i, label %list_grow1619.i

list_grow1619.i:                                  ; preds = %list_grow_after1591.i
  %list_capacity_doubled1621.i = shl i32 %list_capacity1617.i, 1
  %list_required_capacity1622.i = add i32 %list_len1585.i, 2
  %list_new_capacity1624.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1621.i, i32 %list_required_capacity1622.i)
  %list_value_bytes1625.i = shl i32 %list_new_capacity1624.i, 3
  %list_tag_bytes1626.i = shl i32 %list_new_capacity1624.i, 2
  %new_list_values1631.i = tail call ptr @realloc(ptr %list_value_base1606.i, i32 %list_value_bytes1625.i)
  %new_list_tags1632.i = tail call ptr @realloc(ptr %list_tag_base1609.i, i32 %list_tag_bytes1626.i)
  store ptr %new_list_values1631.i, ptr %list_value_base_slot1580.i, align 8
  store ptr %new_list_tags1632.i, ptr %list_tag_base_slot1581.i, align 8
  store i32 %list_new_capacity1624.i, ptr %list_capacity_ptr1577.i, align 4
  br label %list_grow_after1620.i

list_grow_after1620.i:                            ; preds = %list_grow1619.i, %list_grow_after1591.i
  %list_value_base1635.i = load ptr, ptr %list_value_base_slot1580.i, align 8
  %89 = sext i32 %list_len_inc1611.i to i64
  %list_value_ptr1636.i = getelementptr inbounds double, ptr %list_value_base1635.i, i64 %89
  %list_tag_base1638.i = load ptr, ptr %list_tag_base_slot1581.i, align 8
  %list_tag_ptr1639.i = getelementptr inbounds i32, ptr %list_tag_base1638.i, i64 %89
  store double 1.000000e+00, ptr %list_value_ptr1636.i, align 8
  store i32 4, ptr %list_tag_ptr1639.i, align 4
  %list_len_inc1640.i = add i32 %list_len1585.i, 2
  store i32 %list_len_inc1640.i, ptr %list_length_ptr1576.i, align 4
  %dict_id1663.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id1664.i = add i32 %dict_id1663.i, 1
  store i32 %next_dict_id1664.i, ptr @pyib_next_dict_id, align 4
  %90 = sext i32 %dict_id1663.i to i64
  %dict_length_ptr1665.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %90
  store i32 0, ptr %dict_length_ptr1665.i, align 4
  %dict_capacity_ptr1666.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_capacities, i64 0, i64 %90
  store i32 8, ptr %dict_capacity_ptr1666.i, align 4
  %dict_key_values_alloc1667.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc1668.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc1669.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc1670.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot1671.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %90
  store ptr %dict_key_values_alloc1667.i, ptr %dict_key_values_slot1671.i, align 8
  %dict_key_tags_slot1672.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %90
  store ptr %dict_key_tags_alloc1668.i, ptr %dict_key_tags_slot1672.i, align 8
  %dict_values_slot1673.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %90
  store ptr %dict_values_alloc1669.i, ptr %dict_values_slot1673.i, align 8
  %dict_value_tags_slot1674.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %90
  store ptr %dict_value_tags_alloc1670.i, ptr %dict_value_tags_slot1674.i, align 8
  %list_value_base1678.i = load ptr, ptr %list_value_base_slot1580.i, align 8
  %list_tag_base1681.i = load ptr, ptr %list_tag_base_slot1581.i, align 8
  %list_value1683.i = load double, ptr %list_value_base1678.i, align 8
  %list_tag1684.i = load i32, ptr %list_tag_base1681.i, align 4
  %dict_len1687.i = load i32, ptr %dict_length_ptr1665.i, align 4
  %dict_find_keep_going16942640.not.i = icmp eq i32 %dict_len1687.i, 0
  br i1 %dict_find_keep_going16942640.not.i, label %dict_find_after1692.i, label %dict_find_body1691.i.preheader

dict_find_body1691.i.preheader:                   ; preds = %list_grow_after1620.i
  %xtraiter47 = and i32 %dict_len1687.i, 1
  %91 = icmp eq i32 %dict_len1687.i, 1
  br i1 %91, label %dict_find_after1692.i.loopexit.unr-lcssa, label %dict_find_body1691.i.preheader.new

dict_find_body1691.i.preheader.new:               ; preds = %dict_find_body1691.i.preheader
  %unroll_iter50 = and i32 %dict_len1687.i, -2
  br label %dict_find_body1691.i

dict_find_body1691.i:                             ; preds = %dict_find_body1691.i, %dict_find_body1691.i.preheader.new
  %dict_find_next171226382642.i = phi i32 [ 0, %dict_find_body1691.i.preheader.new ], [ %dict_find_next1712.i.1, %dict_find_body1691.i ]
  %dict_find_next_result171026392641.i = phi i32 [ -1, %dict_find_body1691.i.preheader.new ], [ %dict_find_next_result1710.i.1, %dict_find_body1691.i ]
  %niter51 = phi i32 [ 0, %dict_find_body1691.i.preheader.new ], [ %niter51.next.1, %dict_find_body1691.i ]
  %dict_find_not_found_yet1697.i = icmp eq i32 %dict_find_next_result171026392641.i, -1
  %92 = sext i32 %dict_find_next171226382642.i to i64
  %dict_key_value_ptr1700.i = getelementptr inbounds double, ptr %dict_key_values_alloc1667.i, i64 %92
  %dict_key_value1701.i = load double, ptr %dict_key_value_ptr1700.i, align 8
  %dict_key_tag_ptr1704.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc1668.i, i64 %92
  %dict_key_tag1705.i = load i32, ptr %dict_key_tag_ptr1704.i, align 4
  %value_tag_eq1706.i = icmp eq i32 %dict_key_tag1705.i, %list_tag1684.i
  %value_eq1707.i = fcmp oeq double %dict_key_value1701.i, %list_value1683.i
  %runtime_eq1708.i = and i1 %value_eq1707.i, %value_tag_eq1706.i
  %dict_find_should_store1709.i = and i1 %dict_find_not_found_yet1697.i, %runtime_eq1708.i
  %dict_find_next_result1710.i = select i1 %dict_find_should_store1709.i, i32 %dict_find_next171226382642.i, i32 %dict_find_next_result171026392641.i
  %dict_find_next1712.i = or disjoint i32 %dict_find_next171226382642.i, 1
  %dict_find_not_found_yet1697.i.1 = icmp eq i32 %dict_find_next_result1710.i, -1
  %93 = sext i32 %dict_find_next1712.i to i64
  %dict_key_value_ptr1700.i.1 = getelementptr inbounds double, ptr %dict_key_values_alloc1667.i, i64 %93
  %dict_key_value1701.i.1 = load double, ptr %dict_key_value_ptr1700.i.1, align 8
  %dict_key_tag_ptr1704.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_alloc1668.i, i64 %93
  %dict_key_tag1705.i.1 = load i32, ptr %dict_key_tag_ptr1704.i.1, align 4
  %value_tag_eq1706.i.1 = icmp eq i32 %dict_key_tag1705.i.1, %list_tag1684.i
  %value_eq1707.i.1 = fcmp oeq double %dict_key_value1701.i.1, %list_value1683.i
  %runtime_eq1708.i.1 = and i1 %value_eq1707.i.1, %value_tag_eq1706.i.1
  %dict_find_should_store1709.i.1 = and i1 %dict_find_not_found_yet1697.i.1, %runtime_eq1708.i.1
  %dict_find_next_result1710.i.1 = select i1 %dict_find_should_store1709.i.1, i32 %dict_find_next1712.i, i32 %dict_find_next_result1710.i
  %dict_find_next1712.i.1 = add nuw i32 %dict_find_next171226382642.i, 2
  %niter51.next.1 = add i32 %niter51, 2
  %niter51.ncmp.1.not = icmp eq i32 %niter51.next.1, %unroll_iter50
  br i1 %niter51.ncmp.1.not, label %dict_find_after1692.i.loopexit.unr-lcssa, label %dict_find_body1691.i

dict_find_after1692.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1691.i, %dict_find_body1691.i.preheader
  %dict_find_next_result1710.i.lcssa.ph = phi i32 [ undef, %dict_find_body1691.i.preheader ], [ %dict_find_next_result1710.i.1, %dict_find_body1691.i ]
  %dict_find_next171226382642.i.unr = phi i32 [ 0, %dict_find_body1691.i.preheader ], [ %dict_find_next1712.i.1, %dict_find_body1691.i ]
  %dict_find_next_result171026392641.i.unr = phi i32 [ -1, %dict_find_body1691.i.preheader ], [ %dict_find_next_result1710.i.1, %dict_find_body1691.i ]
  %lcmp.mod48.not = icmp eq i32 %xtraiter47, 0
  br i1 %lcmp.mod48.not, label %dict_find_after1692.i, label %dict_find_body1691.i.epil

dict_find_body1691.i.epil:                        ; preds = %dict_find_after1692.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1697.i.epil = icmp eq i32 %dict_find_next_result171026392641.i.unr, -1
  %94 = sext i32 %dict_find_next171226382642.i.unr to i64
  %dict_key_value_ptr1700.i.epil = getelementptr inbounds double, ptr %dict_key_values_alloc1667.i, i64 %94
  %dict_key_value1701.i.epil = load double, ptr %dict_key_value_ptr1700.i.epil, align 8
  %dict_key_tag_ptr1704.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_alloc1668.i, i64 %94
  %dict_key_tag1705.i.epil = load i32, ptr %dict_key_tag_ptr1704.i.epil, align 4
  %value_tag_eq1706.i.epil = icmp eq i32 %dict_key_tag1705.i.epil, %list_tag1684.i
  %value_eq1707.i.epil = fcmp oeq double %dict_key_value1701.i.epil, %list_value1683.i
  %runtime_eq1708.i.epil = and i1 %value_eq1707.i.epil, %value_tag_eq1706.i.epil
  %dict_find_should_store1709.i.epil = and i1 %dict_find_not_found_yet1697.i.epil, %runtime_eq1708.i.epil
  %dict_find_next_result1710.i.epil = select i1 %dict_find_should_store1709.i.epil, i32 %dict_find_next171226382642.i.unr, i32 %dict_find_next_result171026392641.i.unr
  br label %dict_find_after1692.i

dict_find_after1692.i:                            ; preds = %dict_find_body1691.i.epil, %dict_find_after1692.i.loopexit.unr-lcssa, %list_grow_after1620.i
  %dict_find_next_result17102639.lcssa.i = phi i32 [ -1, %list_grow_after1620.i ], [ %dict_find_next_result1710.i.lcssa.ph, %dict_find_after1692.i.loopexit.unr-lcssa ], [ %dict_find_next_result1710.i.epil, %dict_find_body1691.i.epil ]
  %dict_not_found1714.i = icmp eq i32 %dict_find_next_result17102639.lcssa.i, -1
  %dict_capacity1716.i = load i32, ptr %dict_capacity_ptr1666.i, align 4
  %dict_needs_growth1717.not.i = icmp ult i32 %dict_len1687.i, %dict_capacity1716.i
  br i1 %dict_needs_growth1717.not.i, label %dict_grow_after1719.i, label %dict_grow1718.i

dict_grow1718.i:                                  ; preds = %dict_find_after1692.i
  %dict_capacity_doubled1720.i = shl i32 %dict_capacity1716.i, 1
  %dict_value_bytes1721.i = shl i32 %dict_capacity1716.i, 4
  %dict_tag_bytes1722.i = shl i32 %dict_capacity1716.i, 3
  %dict_key_values1728.i = tail call ptr @realloc(ptr %dict_key_values_alloc1667.i, i32 %dict_value_bytes1721.i)
  store ptr %dict_key_values1728.i, ptr %dict_key_values_slot1671.i, align 8
  %dict_key_tags1729.i = load ptr, ptr %dict_key_tags_slot1672.i, align 8
  %dict_key_tags1730.i = tail call ptr @realloc(ptr %dict_key_tags1729.i, i32 %dict_tag_bytes1722.i)
  store ptr %dict_key_tags1730.i, ptr %dict_key_tags_slot1672.i, align 8
  %dict_values1731.i = load ptr, ptr %dict_values_slot1673.i, align 8
  %dict_values1732.i = tail call ptr @realloc(ptr %dict_values1731.i, i32 %dict_value_bytes1721.i)
  store ptr %dict_values1732.i, ptr %dict_values_slot1673.i, align 8
  %dict_value_tags1733.i = load ptr, ptr %dict_value_tags_slot1674.i, align 8
  %dict_value_tags1734.i = tail call ptr @realloc(ptr %dict_value_tags1733.i, i32 %dict_tag_bytes1722.i)
  store ptr %dict_value_tags1734.i, ptr %dict_value_tags_slot1674.i, align 8
  store i32 %dict_capacity_doubled1720.i, ptr %dict_capacity_ptr1666.i, align 4
  br label %dict_grow_after1719.i

dict_grow_after1719.i:                            ; preds = %dict_grow1718.i, %dict_find_after1692.i
  %dict_store_index1735.i = select i1 %dict_not_found1714.i, i32 %dict_len1687.i, i32 %dict_find_next_result17102639.lcssa.i
  %dict_key_values_base1737.i = load ptr, ptr %dict_key_values_slot1671.i, align 8
  %95 = sext i32 %dict_store_index1735.i to i64
  %dict_key_value_ptr1738.i = getelementptr inbounds double, ptr %dict_key_values_base1737.i, i64 %95
  store double %list_value1683.i, ptr %dict_key_value_ptr1738.i, align 8
  %dict_key_tags_base1740.i = load ptr, ptr %dict_key_tags_slot1672.i, align 8
  %dict_key_tag_ptr1741.i = getelementptr inbounds i32, ptr %dict_key_tags_base1740.i, i64 %95
  store i32 %list_tag1684.i, ptr %dict_key_tag_ptr1741.i, align 4
  %dict_values_base1743.i = load ptr, ptr %dict_values_slot1673.i, align 8
  %dict_value_ptr1744.i = getelementptr inbounds double, ptr %dict_values_base1743.i, i64 %95
  store double 4.000000e+00, ptr %dict_value_ptr1744.i, align 8
  %dict_value_tags_base1746.i = load ptr, ptr %dict_value_tags_slot1674.i, align 8
  %dict_value_tag_ptr1747.i = getelementptr inbounds i32, ptr %dict_value_tags_base1746.i, i64 %95
  store i32 0, ptr %dict_value_tag_ptr1747.i, align 4
  %dict_len_inc1748.i = zext i1 %dict_not_found1714.i to i32
  %dict_next_len1749.i = add i32 %dict_len1687.i, %dict_len_inc1748.i
  store i32 %dict_next_len1749.i, ptr %dict_length_ptr1665.i, align 4
  %list_value_base1752.i = load ptr, ptr %list_value_base_slot1580.i, align 8
  %list_value_ptr1753.i = getelementptr inbounds double, ptr %list_value_base1752.i, i64 1
  %list_tag_base1755.i = load ptr, ptr %list_tag_base_slot1581.i, align 8
  %list_tag_ptr1756.i = getelementptr inbounds i32, ptr %list_tag_base1755.i, i64 1
  %list_value1757.i = load double, ptr %list_value_ptr1753.i, align 8
  %list_tag1758.i = load i32, ptr %list_tag_ptr1756.i, align 4
  %dict_find_keep_going17682647.not.i = icmp eq i32 %dict_next_len1749.i, 0
  br i1 %dict_find_keep_going17682647.not.i, label %dict_find_after1766.i, label %dict_find_body1765.i.preheader

dict_find_body1765.i.preheader:                   ; preds = %dict_grow_after1719.i
  %96 = add i32 %dict_len1687.i, %dict_len_inc1748.i
  %xtraiter52 = and i32 %dict_next_len1749.i, 1
  %97 = icmp eq i32 %96, 1
  br i1 %97, label %dict_find_after1766.i.loopexit.unr-lcssa, label %dict_find_body1765.i.preheader.new

dict_find_body1765.i.preheader.new:               ; preds = %dict_find_body1765.i.preheader
  %unroll_iter55 = and i32 %dict_next_len1749.i, -2
  br label %dict_find_body1765.i

dict_find_body1765.i:                             ; preds = %dict_find_body1765.i, %dict_find_body1765.i.preheader.new
  %dict_find_next178626452649.i = phi i32 [ 0, %dict_find_body1765.i.preheader.new ], [ %dict_find_next1786.i.1, %dict_find_body1765.i ]
  %dict_find_next_result178426462648.i = phi i32 [ -1, %dict_find_body1765.i.preheader.new ], [ %dict_find_next_result1784.i.1, %dict_find_body1765.i ]
  %niter56 = phi i32 [ 0, %dict_find_body1765.i.preheader.new ], [ %niter56.next.1, %dict_find_body1765.i ]
  %dict_find_not_found_yet1771.i = icmp eq i32 %dict_find_next_result178426462648.i, -1
  %98 = sext i32 %dict_find_next178626452649.i to i64
  %dict_key_value_ptr1774.i = getelementptr inbounds double, ptr %dict_key_values_base1737.i, i64 %98
  %dict_key_value1775.i = load double, ptr %dict_key_value_ptr1774.i, align 8
  %dict_key_tag_ptr1778.i = getelementptr inbounds i32, ptr %dict_key_tags_base1740.i, i64 %98
  %dict_key_tag1779.i = load i32, ptr %dict_key_tag_ptr1778.i, align 4
  %value_tag_eq1780.i = icmp eq i32 %dict_key_tag1779.i, %list_tag1758.i
  %value_eq1781.i = fcmp oeq double %dict_key_value1775.i, %list_value1757.i
  %runtime_eq1782.i = and i1 %value_eq1781.i, %value_tag_eq1780.i
  %dict_find_should_store1783.i = and i1 %dict_find_not_found_yet1771.i, %runtime_eq1782.i
  %dict_find_next_result1784.i = select i1 %dict_find_should_store1783.i, i32 %dict_find_next178626452649.i, i32 %dict_find_next_result178426462648.i
  %dict_find_next1786.i = or disjoint i32 %dict_find_next178626452649.i, 1
  %dict_find_not_found_yet1771.i.1 = icmp eq i32 %dict_find_next_result1784.i, -1
  %99 = sext i32 %dict_find_next1786.i to i64
  %dict_key_value_ptr1774.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1737.i, i64 %99
  %dict_key_value1775.i.1 = load double, ptr %dict_key_value_ptr1774.i.1, align 8
  %dict_key_tag_ptr1778.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1740.i, i64 %99
  %dict_key_tag1779.i.1 = load i32, ptr %dict_key_tag_ptr1778.i.1, align 4
  %value_tag_eq1780.i.1 = icmp eq i32 %dict_key_tag1779.i.1, %list_tag1758.i
  %value_eq1781.i.1 = fcmp oeq double %dict_key_value1775.i.1, %list_value1757.i
  %runtime_eq1782.i.1 = and i1 %value_eq1781.i.1, %value_tag_eq1780.i.1
  %dict_find_should_store1783.i.1 = and i1 %dict_find_not_found_yet1771.i.1, %runtime_eq1782.i.1
  %dict_find_next_result1784.i.1 = select i1 %dict_find_should_store1783.i.1, i32 %dict_find_next1786.i, i32 %dict_find_next_result1784.i
  %dict_find_next1786.i.1 = add nuw i32 %dict_find_next178626452649.i, 2
  %niter56.next.1 = add i32 %niter56, 2
  %niter56.ncmp.1.not = icmp eq i32 %niter56.next.1, %unroll_iter55
  br i1 %niter56.ncmp.1.not, label %dict_find_after1766.i.loopexit.unr-lcssa, label %dict_find_body1765.i

dict_find_after1766.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1765.i, %dict_find_body1765.i.preheader
  %dict_find_next_result1784.i.lcssa.ph = phi i32 [ undef, %dict_find_body1765.i.preheader ], [ %dict_find_next_result1784.i.1, %dict_find_body1765.i ]
  %dict_find_next178626452649.i.unr = phi i32 [ 0, %dict_find_body1765.i.preheader ], [ %dict_find_next1786.i.1, %dict_find_body1765.i ]
  %dict_find_next_result178426462648.i.unr = phi i32 [ -1, %dict_find_body1765.i.preheader ], [ %dict_find_next_result1784.i.1, %dict_find_body1765.i ]
  %lcmp.mod53.not = icmp eq i32 %xtraiter52, 0
  br i1 %lcmp.mod53.not, label %dict_find_after1766.i, label %dict_find_body1765.i.epil

dict_find_body1765.i.epil:                        ; preds = %dict_find_after1766.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1771.i.epil = icmp eq i32 %dict_find_next_result178426462648.i.unr, -1
  %100 = sext i32 %dict_find_next178626452649.i.unr to i64
  %dict_key_value_ptr1774.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1737.i, i64 %100
  %dict_key_value1775.i.epil = load double, ptr %dict_key_value_ptr1774.i.epil, align 8
  %dict_key_tag_ptr1778.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1740.i, i64 %100
  %dict_key_tag1779.i.epil = load i32, ptr %dict_key_tag_ptr1778.i.epil, align 4
  %value_tag_eq1780.i.epil = icmp eq i32 %dict_key_tag1779.i.epil, %list_tag1758.i
  %value_eq1781.i.epil = fcmp oeq double %dict_key_value1775.i.epil, %list_value1757.i
  %runtime_eq1782.i.epil = and i1 %value_eq1781.i.epil, %value_tag_eq1780.i.epil
  %dict_find_should_store1783.i.epil = and i1 %dict_find_not_found_yet1771.i.epil, %runtime_eq1782.i.epil
  %dict_find_next_result1784.i.epil = select i1 %dict_find_should_store1783.i.epil, i32 %dict_find_next178626452649.i.unr, i32 %dict_find_next_result178426462648.i.unr
  br label %dict_find_after1766.i

dict_find_after1766.i:                            ; preds = %dict_find_body1765.i.epil, %dict_find_after1766.i.loopexit.unr-lcssa, %dict_grow_after1719.i
  %dict_find_next_result17842646.lcssa.i = phi i32 [ -1, %dict_grow_after1719.i ], [ %dict_find_next_result1784.i.lcssa.ph, %dict_find_after1766.i.loopexit.unr-lcssa ], [ %dict_find_next_result1784.i.epil, %dict_find_body1765.i.epil ]
  %dict_not_found1788.i = icmp eq i32 %dict_find_next_result17842646.lcssa.i, -1
  %dict_capacity1790.i = load i32, ptr %dict_capacity_ptr1666.i, align 4
  %dict_needs_growth1791.not.i = icmp ult i32 %dict_next_len1749.i, %dict_capacity1790.i
  br i1 %dict_needs_growth1791.not.i, label %dict_grow_after1793.i, label %dict_grow1792.i

dict_grow1792.i:                                  ; preds = %dict_find_after1766.i
  %dict_capacity_doubled1794.i = shl i32 %dict_capacity1790.i, 1
  %dict_value_bytes1795.i = shl i32 %dict_capacity1790.i, 4
  %dict_tag_bytes1796.i = shl i32 %dict_capacity1790.i, 3
  %dict_key_values1802.i = tail call ptr @realloc(ptr %dict_key_values_base1737.i, i32 %dict_value_bytes1795.i)
  store ptr %dict_key_values1802.i, ptr %dict_key_values_slot1671.i, align 8
  %dict_key_tags1803.i = load ptr, ptr %dict_key_tags_slot1672.i, align 8
  %dict_key_tags1804.i = tail call ptr @realloc(ptr %dict_key_tags1803.i, i32 %dict_tag_bytes1796.i)
  store ptr %dict_key_tags1804.i, ptr %dict_key_tags_slot1672.i, align 8
  %dict_values1805.i = load ptr, ptr %dict_values_slot1673.i, align 8
  %dict_values1806.i = tail call ptr @realloc(ptr %dict_values1805.i, i32 %dict_value_bytes1795.i)
  store ptr %dict_values1806.i, ptr %dict_values_slot1673.i, align 8
  %dict_value_tags1807.i = load ptr, ptr %dict_value_tags_slot1674.i, align 8
  %dict_value_tags1808.i = tail call ptr @realloc(ptr %dict_value_tags1807.i, i32 %dict_tag_bytes1796.i)
  store ptr %dict_value_tags1808.i, ptr %dict_value_tags_slot1674.i, align 8
  store i32 %dict_capacity_doubled1794.i, ptr %dict_capacity_ptr1666.i, align 4
  br label %dict_grow_after1793.i

dict_grow_after1793.i:                            ; preds = %dict_grow1792.i, %dict_find_after1766.i
  %dict_store_index1809.i = select i1 %dict_not_found1788.i, i32 %dict_next_len1749.i, i32 %dict_find_next_result17842646.lcssa.i
  %dict_key_values_base1811.i = load ptr, ptr %dict_key_values_slot1671.i, align 8
  %101 = sext i32 %dict_store_index1809.i to i64
  %dict_key_value_ptr1812.i = getelementptr inbounds double, ptr %dict_key_values_base1811.i, i64 %101
  store double %list_value1757.i, ptr %dict_key_value_ptr1812.i, align 8
  %dict_key_tags_base1814.i = load ptr, ptr %dict_key_tags_slot1672.i, align 8
  %dict_key_tag_ptr1815.i = getelementptr inbounds i32, ptr %dict_key_tags_base1814.i, i64 %101
  store i32 %list_tag1758.i, ptr %dict_key_tag_ptr1815.i, align 4
  %dict_values_base1817.i = load ptr, ptr %dict_values_slot1673.i, align 8
  %dict_value_ptr1818.i = getelementptr inbounds double, ptr %dict_values_base1817.i, i64 %101
  store double 5.000000e+00, ptr %dict_value_ptr1818.i, align 8
  %dict_value_tags_base1820.i = load ptr, ptr %dict_value_tags_slot1674.i, align 8
  %dict_value_tag_ptr1821.i = getelementptr inbounds i32, ptr %dict_value_tags_base1820.i, i64 %101
  store i32 0, ptr %dict_value_tag_ptr1821.i, align 4
  %dict_len_inc1822.i = zext i1 %dict_not_found1788.i to i32
  %dict_next_len1823.i = add i32 %dict_next_len1749.i, %dict_len_inc1822.i
  store i32 %dict_next_len1823.i, ptr %dict_length_ptr1665.i, align 4
  %dict_find_keep_going18662654.not.i = icmp eq i32 %dict_next_len1823.i, 0
  br i1 %dict_find_keep_going18662654.not.i, label %dict_find_after1864.i, label %dict_find_body1863.i.preheader

dict_find_body1863.i.preheader:                   ; preds = %dict_grow_after1793.i
  %102 = add i32 %dict_len1687.i, %dict_len_inc1748.i
  %103 = add i32 %102, %dict_len_inc1822.i
  %xtraiter57 = and i32 %dict_next_len1823.i, 1
  %104 = icmp eq i32 %103, 1
  br i1 %104, label %dict_find_after1864.i.loopexit.unr-lcssa, label %dict_find_body1863.i.preheader.new

dict_find_body1863.i.preheader.new:               ; preds = %dict_find_body1863.i.preheader
  %unroll_iter60 = and i32 %dict_next_len1823.i, -2
  br label %dict_find_body1863.i

dict_find_body1863.i:                             ; preds = %dict_find_body1863.i, %dict_find_body1863.i.preheader.new
  %dict_find_next188426522656.i = phi i32 [ 0, %dict_find_body1863.i.preheader.new ], [ %dict_find_next1884.i.1, %dict_find_body1863.i ]
  %dict_find_next_result188226532655.i = phi i32 [ -1, %dict_find_body1863.i.preheader.new ], [ %dict_find_next_result1882.i.1, %dict_find_body1863.i ]
  %niter61 = phi i32 [ 0, %dict_find_body1863.i.preheader.new ], [ %niter61.next.1, %dict_find_body1863.i ]
  %dict_find_not_found_yet1869.i = icmp eq i32 %dict_find_next_result188226532655.i, -1
  %105 = sext i32 %dict_find_next188426522656.i to i64
  %dict_key_value_ptr1872.i = getelementptr inbounds double, ptr %dict_key_values_base1811.i, i64 %105
  %dict_key_value1873.i = load double, ptr %dict_key_value_ptr1872.i, align 8
  %dict_key_tag_ptr1876.i = getelementptr inbounds i32, ptr %dict_key_tags_base1814.i, i64 %105
  %dict_key_tag1877.i = load i32, ptr %dict_key_tag_ptr1876.i, align 4
  %value_tag_eq1878.i = icmp eq i32 %dict_key_tag1877.i, 4
  %value_eq1879.i = fcmp oeq double %dict_key_value1873.i, 0.000000e+00
  %runtime_eq1880.i = and i1 %value_eq1879.i, %value_tag_eq1878.i
  %dict_find_should_store1881.i = and i1 %dict_find_not_found_yet1869.i, %runtime_eq1880.i
  %dict_find_next_result1882.i = select i1 %dict_find_should_store1881.i, i32 %dict_find_next188426522656.i, i32 %dict_find_next_result188226532655.i
  %dict_find_next1884.i = or disjoint i32 %dict_find_next188426522656.i, 1
  %dict_find_not_found_yet1869.i.1 = icmp eq i32 %dict_find_next_result1882.i, -1
  %106 = sext i32 %dict_find_next1884.i to i64
  %dict_key_value_ptr1872.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1811.i, i64 %106
  %dict_key_value1873.i.1 = load double, ptr %dict_key_value_ptr1872.i.1, align 8
  %dict_key_tag_ptr1876.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1814.i, i64 %106
  %dict_key_tag1877.i.1 = load i32, ptr %dict_key_tag_ptr1876.i.1, align 4
  %value_tag_eq1878.i.1 = icmp eq i32 %dict_key_tag1877.i.1, 4
  %value_eq1879.i.1 = fcmp oeq double %dict_key_value1873.i.1, 0.000000e+00
  %runtime_eq1880.i.1 = and i1 %value_eq1879.i.1, %value_tag_eq1878.i.1
  %dict_find_should_store1881.i.1 = and i1 %dict_find_not_found_yet1869.i.1, %runtime_eq1880.i.1
  %dict_find_next_result1882.i.1 = select i1 %dict_find_should_store1881.i.1, i32 %dict_find_next1884.i, i32 %dict_find_next_result1882.i
  %dict_find_next1884.i.1 = add nuw i32 %dict_find_next188426522656.i, 2
  %niter61.next.1 = add i32 %niter61, 2
  %niter61.ncmp.1.not = icmp eq i32 %niter61.next.1, %unroll_iter60
  br i1 %niter61.ncmp.1.not, label %dict_find_after1864.i.loopexit.unr-lcssa, label %dict_find_body1863.i

dict_find_after1864.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1863.i, %dict_find_body1863.i.preheader
  %dict_find_next_result1882.i.lcssa.ph = phi i32 [ undef, %dict_find_body1863.i.preheader ], [ %dict_find_next_result1882.i.1, %dict_find_body1863.i ]
  %dict_find_next188426522656.i.unr = phi i32 [ 0, %dict_find_body1863.i.preheader ], [ %dict_find_next1884.i.1, %dict_find_body1863.i ]
  %dict_find_next_result188226532655.i.unr = phi i32 [ -1, %dict_find_body1863.i.preheader ], [ %dict_find_next_result1882.i.1, %dict_find_body1863.i ]
  %lcmp.mod58.not = icmp eq i32 %xtraiter57, 0
  br i1 %lcmp.mod58.not, label %dict_find_after1864.i, label %dict_find_body1863.i.epil

dict_find_body1863.i.epil:                        ; preds = %dict_find_after1864.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1869.i.epil = icmp eq i32 %dict_find_next_result188226532655.i.unr, -1
  %107 = sext i32 %dict_find_next188426522656.i.unr to i64
  %dict_key_value_ptr1872.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1811.i, i64 %107
  %dict_key_value1873.i.epil = load double, ptr %dict_key_value_ptr1872.i.epil, align 8
  %dict_key_tag_ptr1876.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1814.i, i64 %107
  %dict_key_tag1877.i.epil = load i32, ptr %dict_key_tag_ptr1876.i.epil, align 4
  %value_tag_eq1878.i.epil = icmp eq i32 %dict_key_tag1877.i.epil, 4
  %value_eq1879.i.epil = fcmp oeq double %dict_key_value1873.i.epil, 0.000000e+00
  %runtime_eq1880.i.epil = and i1 %value_eq1879.i.epil, %value_tag_eq1878.i.epil
  %dict_find_should_store1881.i.epil = and i1 %dict_find_not_found_yet1869.i.epil, %runtime_eq1880.i.epil
  %dict_find_next_result1882.i.epil = select i1 %dict_find_should_store1881.i.epil, i32 %dict_find_next188426522656.i.unr, i32 %dict_find_next_result188226532655.i.unr
  br label %dict_find_after1864.i

dict_find_after1864.i:                            ; preds = %dict_find_body1863.i.epil, %dict_find_after1864.i.loopexit.unr-lcssa, %dict_grow_after1793.i
  %dict_find_next_result18822653.lcssa.i = phi i32 [ -1, %dict_grow_after1793.i ], [ %dict_find_next_result1882.i.lcssa.ph, %dict_find_after1864.i.loopexit.unr-lcssa ], [ %dict_find_next_result1882.i.epil, %dict_find_body1863.i.epil ]
  %108 = sext i32 %dict_find_next_result18822653.lcssa.i to i64
  %dict_value_ptr1888.i = getelementptr inbounds double, ptr %dict_values_base1817.i, i64 %108
  %dict_value_tag_ptr1891.i = getelementptr inbounds i32, ptr %dict_value_tags_base1820.i, i64 %108
  %dict_value1892.i = load double, ptr %dict_value_ptr1888.i, align 8
  %dict_value_tag1893.i = load i32, ptr %dict_value_tag_ptr1891.i, align 4
  switch i32 %dict_value_tag1893.i, label %print_number1909.i [
    i32 1, label %print_bool1904.i
    i32 5, label %print_list1906.i
    i32 7, label %print_tuple1907.i
    i32 6, label %print_dict1908.i
    i32 4, label %print_string1905.i
  ]

print_bool1904.i:                                 ; preds = %dict_find_after1864.i
  %bool_true1920.i = fcmp ueq double %dict_value1892.i, 0.000000e+00
  br i1 %bool_true1920.i, label %print_false1922.i, label %print_true1921.i

print_string1905.i:                               ; preds = %dict_find_after1864.i
  %string_id1925.i = fptoui double %dict_value1892.i to i32
  switch i32 %string_id1925.i, label %print_after1910.i [
    i32 0, label %print_string_01927.i
    i32 1, label %print_string_11928.i
  ]

print_list1906.i:                                 ; preds = %dict_find_after1864.i
  %putchar2522.i = tail call i32 @putchar(i32 91)
  %list_len_id1932.i = fptoui double %dict_value1892.i to i32
  %109 = sext i32 %list_len_id1932.i to i64
  %list_length_ptr1933.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %109
  %list_len1934.i = load i32, ptr %list_length_ptr1933.i, align 4
  %print_list_keep_going19402663.not.i = icmp eq i32 %list_len1934.i, 0
  br i1 %print_list_keep_going19402663.not.i, label %print_list_after1938.i, label %print_list_body1937.lr.ph.i

print_list_body1937.lr.ph.i:                      ; preds = %print_list1906.i
  %list_value_base_slot1947.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %109
  %list_value_base1948.peel.i = load ptr, ptr %list_value_base_slot1947.i, align 8
  %list_value1953.peel.i = load double, ptr %list_value_base1948.peel.i, align 8
  %print_inline_number_call1955.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1953.peel.i)
  %print_list_keep_going1940.peel.not.i = icmp eq i32 %list_len1934.i, 1
  br i1 %print_list_keep_going1940.peel.not.i, label %print_list_after1938.i, label %print_list_body1937.i

print_tuple1907.i:                                ; preds = %dict_find_after1864.i
  %putchar2518.i = tail call i32 @putchar(i32 40)
  %list_len_id1960.i = fptoui double %dict_value1892.i to i32
  %110 = sext i32 %list_len_id1960.i to i64
  %list_length_ptr1961.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %110
  %list_len1962.i = load i32, ptr %list_length_ptr1961.i, align 4
  %cond2711.i = icmp eq i32 %list_len1962.i, 0
  br i1 %cond2711.i, label %print_tuple_close1987.i, label %print_list_body1965.lr.ph.i

print_list_body1965.lr.ph.i:                      ; preds = %print_tuple1907.i
  %list_value_base_slot1975.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %110
  %list_value_base1976.peel.i = load ptr, ptr %list_value_base_slot1975.i, align 8
  %list_value1981.peel.i = load double, ptr %list_value_base1976.peel.i, align 8
  %print_inline_number_call1983.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1981.peel.i)
  %cond2712.i = icmp eq i32 %list_len1962.i, 1
  br i1 %cond2712.i, label %print_tuple_single_comma1986.i, label %print_list_body1965.i

print_dict1908.i:                                 ; preds = %dict_find_after1864.i
  %putchar2515.i = tail call i32 @putchar(i32 123)
  %dict_len_id1992.i = fptoui double %dict_value1892.i to i32
  %111 = sext i32 %dict_len_id1992.i to i64
  %dict_length_ptr1993.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %111
  %dict_len1994.i = load i32, ptr %dict_length_ptr1993.i, align 4
  %print_dict_keep_going20012659.not.i = icmp eq i32 %dict_len1994.i, 0
  br i1 %print_dict_keep_going20012659.not.i, label %print_dict_after1999.i, label %print_dict_body1998.lr.ph.i

print_dict_body1998.lr.ph.i:                      ; preds = %print_dict1908.i
  %dict_key_values_slot2007.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %111
  %dict_values_slot2015.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %111
  %dict_key_values_base2008.peel.i = load ptr, ptr %dict_key_values_slot2007.i, align 8
  %print_dict_key2010.peel.i = load double, ptr %dict_key_values_base2008.peel.i, align 8
  %dict_values_base2016.peel.i = load ptr, ptr %dict_values_slot2015.i, align 8
  %print_dict_value2018.peel.i = load double, ptr %dict_values_base2016.peel.i, align 8
  %print_inline_number_call2023.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key2010.peel.i)
  %print_dict_colon2024.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call2025.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value2018.peel.i)
  %print_dict_keep_going2001.peel.not.i = icmp eq i32 %dict_len1994.i, 1
  br i1 %print_dict_keep_going2001.peel.not.i, label %print_dict_after1999.i, label %print_dict_body1998.i

print_number1909.i:                               ; preds = %dict_find_after1864.i
  %print_number_call2029.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value1892.i)
  br label %print_after1910.i

print_after1910.i:                                ; preds = %print_dict_after1999.i, %print_tuple_close1987.i, %print_list_after1938.i, %print_string_11928.i, %print_string_01927.i, %print_false1922.i, %print_true1921.i, %print_number1909.i, %print_string1905.i
  %dict_len2074.i = load i32, ptr %dict_length_ptr1665.i, align 4
  %dict_find_keep_going20812667.not.i = icmp eq i32 %dict_len2074.i, 0
  br i1 %dict_find_keep_going20812667.not.i, label %dict_find_after2079.i, label %dict_find_body2078.lr.ph.i

dict_find_body2078.lr.ph.i:                       ; preds = %print_after1910.i
  %dict_key_values_base2086.i = load ptr, ptr %dict_key_values_slot1671.i, align 8
  %dict_key_tags_base2090.i = load ptr, ptr %dict_key_tags_slot1672.i, align 8
  %xtraiter62 = and i32 %dict_len2074.i, 1
  %112 = icmp eq i32 %dict_len2074.i, 1
  br i1 %112, label %dict_find_after2079.i.loopexit.unr-lcssa, label %dict_find_body2078.lr.ph.i.new

dict_find_body2078.lr.ph.i.new:                   ; preds = %dict_find_body2078.lr.ph.i
  %unroll_iter65 = and i32 %dict_len2074.i, -2
  br label %dict_find_body2078.i

print_true1921.i:                                 ; preds = %print_bool1904.i
  %puts2526.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after1910.i

print_false1922.i:                                ; preds = %print_bool1904.i
  %puts2525.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after1910.i

print_string_01927.i:                             ; preds = %print_string1905.i
  %puts2514.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after1910.i

print_string_11928.i:                             ; preds = %print_string1905.i
  %puts2513.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after1910.i

print_list_body1937.i:                            ; preds = %print_list_body1937.lr.ph.i, %print_list_body1937.i
  %storemerge25232664.i = phi i32 [ %print_list_next1957.i, %print_list_body1937.i ], [ 1, %print_list_body1937.lr.ph.i ]
  %print_list_comma_call1945.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base1948.i = load ptr, ptr %list_value_base_slot1947.i, align 8
  %113 = sext i32 %storemerge25232664.i to i64
  %list_value_ptr1949.i = getelementptr inbounds double, ptr %list_value_base1948.i, i64 %113
  %list_value1953.i = load double, ptr %list_value_ptr1949.i, align 8
  %print_inline_number_call1955.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1953.i)
  %print_list_next1957.i = add nuw i32 %storemerge25232664.i, 1
  %print_list_keep_going1940.i = icmp ult i32 %print_list_next1957.i, %list_len1934.i
  br i1 %print_list_keep_going1940.i, label %print_list_body1937.i, label %print_list_after1938.i, !llvm.loop !14

print_list_after1938.i:                           ; preds = %print_list_body1937.i, %print_list_body1937.lr.ph.i, %print_list1906.i
  %puts2524.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after1910.i

print_list_body1965.i:                            ; preds = %print_list_body1965.lr.ph.i, %print_list_body1965.i
  %storemerge25192662.i = phi i32 [ %print_list_next1985.i, %print_list_body1965.i ], [ 1, %print_list_body1965.lr.ph.i ]
  %print_list_comma_call1973.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base1976.i = load ptr, ptr %list_value_base_slot1975.i, align 8
  %114 = sext i32 %storemerge25192662.i to i64
  %list_value_ptr1977.i = getelementptr inbounds double, ptr %list_value_base1976.i, i64 %114
  %list_value1981.i = load double, ptr %list_value_ptr1977.i, align 8
  %print_inline_number_call1983.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1981.i)
  %print_list_next1985.i = add nuw i32 %storemerge25192662.i, 1
  %print_list_keep_going1968.i = icmp ult i32 %print_list_next1985.i, %list_len1962.i
  br i1 %print_list_keep_going1968.i, label %print_list_body1965.i, label %print_tuple_close1987.i, !llvm.loop !15

print_tuple_single_comma1986.i:                   ; preds = %print_list_body1965.lr.ph.i
  %putchar2520.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1987.i

print_tuple_close1987.i:                          ; preds = %print_list_body1965.i, %print_tuple_single_comma1986.i, %print_tuple1907.i
  %puts2521.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after1910.i

print_dict_body1998.i:                            ; preds = %print_dict_body1998.lr.ph.i, %print_dict_body1998.i
  %storemerge25162660.i = phi i32 [ %print_dict_next2027.i, %print_dict_body1998.i ], [ 1, %print_dict_body1998.lr.ph.i ]
  %print_dict_comma_call2006.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base2008.i = load ptr, ptr %dict_key_values_slot2007.i, align 8
  %115 = sext i32 %storemerge25162660.i to i64
  %dict_key_value_ptr2009.i = getelementptr inbounds double, ptr %dict_key_values_base2008.i, i64 %115
  %print_dict_key2010.i = load double, ptr %dict_key_value_ptr2009.i, align 8
  %dict_values_base2016.i = load ptr, ptr %dict_values_slot2015.i, align 8
  %dict_value_ptr2017.i = getelementptr inbounds double, ptr %dict_values_base2016.i, i64 %115
  %print_dict_value2018.i = load double, ptr %dict_value_ptr2017.i, align 8
  %print_inline_number_call2023.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key2010.i)
  %print_dict_colon2024.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call2025.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value2018.i)
  %print_dict_next2027.i = add nuw i32 %storemerge25162660.i, 1
  %print_dict_keep_going2001.i = icmp ult i32 %print_dict_next2027.i, %dict_len1994.i
  br i1 %print_dict_keep_going2001.i, label %print_dict_body1998.i, label %print_dict_after1999.i, !llvm.loop !16

print_dict_after1999.i:                           ; preds = %print_dict_body1998.i, %print_dict_body1998.lr.ph.i, %print_dict1908.i
  %puts2517.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after1910.i

dict_find_body2078.i:                             ; preds = %dict_find_body2078.i, %dict_find_body2078.lr.ph.i.new
  %dict_find_next209926652669.i = phi i32 [ 0, %dict_find_body2078.lr.ph.i.new ], [ %dict_find_next2099.i.1, %dict_find_body2078.i ]
  %dict_find_next_result209726662668.i = phi i32 [ -1, %dict_find_body2078.lr.ph.i.new ], [ %dict_find_next_result2097.i.1, %dict_find_body2078.i ]
  %niter66 = phi i32 [ 0, %dict_find_body2078.lr.ph.i.new ], [ %niter66.next.1, %dict_find_body2078.i ]
  %dict_find_not_found_yet2084.i = icmp eq i32 %dict_find_next_result209726662668.i, -1
  %116 = sext i32 %dict_find_next209926652669.i to i64
  %dict_key_value_ptr2087.i = getelementptr inbounds double, ptr %dict_key_values_base2086.i, i64 %116
  %dict_key_value2088.i = load double, ptr %dict_key_value_ptr2087.i, align 8
  %dict_key_tag_ptr2091.i = getelementptr inbounds i32, ptr %dict_key_tags_base2090.i, i64 %116
  %dict_key_tag2092.i = load i32, ptr %dict_key_tag_ptr2091.i, align 4
  %value_tag_eq2093.i = icmp eq i32 %dict_key_tag2092.i, 4
  %value_eq2094.i = fcmp oeq double %dict_key_value2088.i, 1.000000e+00
  %runtime_eq2095.i = and i1 %value_eq2094.i, %value_tag_eq2093.i
  %dict_find_should_store2096.i = and i1 %dict_find_not_found_yet2084.i, %runtime_eq2095.i
  %dict_find_next_result2097.i = select i1 %dict_find_should_store2096.i, i32 %dict_find_next209926652669.i, i32 %dict_find_next_result209726662668.i
  %dict_find_next2099.i = or disjoint i32 %dict_find_next209926652669.i, 1
  %dict_find_not_found_yet2084.i.1 = icmp eq i32 %dict_find_next_result2097.i, -1
  %117 = sext i32 %dict_find_next2099.i to i64
  %dict_key_value_ptr2087.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2086.i, i64 %117
  %dict_key_value2088.i.1 = load double, ptr %dict_key_value_ptr2087.i.1, align 8
  %dict_key_tag_ptr2091.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2090.i, i64 %117
  %dict_key_tag2092.i.1 = load i32, ptr %dict_key_tag_ptr2091.i.1, align 4
  %value_tag_eq2093.i.1 = icmp eq i32 %dict_key_tag2092.i.1, 4
  %value_eq2094.i.1 = fcmp oeq double %dict_key_value2088.i.1, 1.000000e+00
  %runtime_eq2095.i.1 = and i1 %value_eq2094.i.1, %value_tag_eq2093.i.1
  %dict_find_should_store2096.i.1 = and i1 %dict_find_not_found_yet2084.i.1, %runtime_eq2095.i.1
  %dict_find_next_result2097.i.1 = select i1 %dict_find_should_store2096.i.1, i32 %dict_find_next2099.i, i32 %dict_find_next_result2097.i
  %dict_find_next2099.i.1 = add nuw i32 %dict_find_next209926652669.i, 2
  %niter66.next.1 = add i32 %niter66, 2
  %niter66.ncmp.1.not = icmp eq i32 %niter66.next.1, %unroll_iter65
  br i1 %niter66.ncmp.1.not, label %dict_find_after2079.i.loopexit.unr-lcssa, label %dict_find_body2078.i

dict_find_after2079.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2078.i, %dict_find_body2078.lr.ph.i
  %dict_find_next_result2097.i.lcssa.ph = phi i32 [ undef, %dict_find_body2078.lr.ph.i ], [ %dict_find_next_result2097.i.1, %dict_find_body2078.i ]
  %dict_find_next209926652669.i.unr = phi i32 [ 0, %dict_find_body2078.lr.ph.i ], [ %dict_find_next2099.i.1, %dict_find_body2078.i ]
  %dict_find_next_result209726662668.i.unr = phi i32 [ -1, %dict_find_body2078.lr.ph.i ], [ %dict_find_next_result2097.i.1, %dict_find_body2078.i ]
  %lcmp.mod63.not = icmp eq i32 %xtraiter62, 0
  br i1 %lcmp.mod63.not, label %dict_find_after2079.i, label %dict_find_body2078.i.epil

dict_find_body2078.i.epil:                        ; preds = %dict_find_after2079.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2084.i.epil = icmp eq i32 %dict_find_next_result209726662668.i.unr, -1
  %118 = sext i32 %dict_find_next209926652669.i.unr to i64
  %dict_key_value_ptr2087.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2086.i, i64 %118
  %dict_key_value2088.i.epil = load double, ptr %dict_key_value_ptr2087.i.epil, align 8
  %dict_key_tag_ptr2091.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2090.i, i64 %118
  %dict_key_tag2092.i.epil = load i32, ptr %dict_key_tag_ptr2091.i.epil, align 4
  %value_tag_eq2093.i.epil = icmp eq i32 %dict_key_tag2092.i.epil, 4
  %value_eq2094.i.epil = fcmp oeq double %dict_key_value2088.i.epil, 1.000000e+00
  %runtime_eq2095.i.epil = and i1 %value_eq2094.i.epil, %value_tag_eq2093.i.epil
  %dict_find_should_store2096.i.epil = and i1 %dict_find_not_found_yet2084.i.epil, %runtime_eq2095.i.epil
  %dict_find_next_result2097.i.epil = select i1 %dict_find_should_store2096.i.epil, i32 %dict_find_next209926652669.i.unr, i32 %dict_find_next_result209726662668.i.unr
  br label %dict_find_after2079.i

dict_find_after2079.i:                            ; preds = %dict_find_body2078.i.epil, %dict_find_after2079.i.loopexit.unr-lcssa, %print_after1910.i
  %dict_find_next_result20972666.lcssa.i = phi i32 [ -1, %print_after1910.i ], [ %dict_find_next_result2097.i.lcssa.ph, %dict_find_after2079.i.loopexit.unr-lcssa ], [ %dict_find_next_result2097.i.epil, %dict_find_body2078.i.epil ]
  %dict_not_found2101.i = icmp eq i32 %dict_find_next_result20972666.lcssa.i, -1
  %dict_capacity2103.i = load i32, ptr %dict_capacity_ptr1666.i, align 4
  %dict_needs_growth2104.not.i = icmp ult i32 %dict_len2074.i, %dict_capacity2103.i
  br i1 %dict_needs_growth2104.not.i, label %dict_grow_after2106.i, label %dict_grow2105.i

dict_grow2105.i:                                  ; preds = %dict_find_after2079.i
  %dict_capacity_doubled2107.i = shl i32 %dict_capacity2103.i, 1
  %dict_value_bytes2108.i = shl i32 %dict_capacity2103.i, 4
  %dict_tag_bytes2109.i = shl i32 %dict_capacity2103.i, 3
  %dict_key_values2114.i = load ptr, ptr %dict_key_values_slot1671.i, align 8
  %dict_key_values2115.i = tail call ptr @realloc(ptr %dict_key_values2114.i, i32 %dict_value_bytes2108.i)
  store ptr %dict_key_values2115.i, ptr %dict_key_values_slot1671.i, align 8
  %dict_key_tags2116.i = load ptr, ptr %dict_key_tags_slot1672.i, align 8
  %dict_key_tags2117.i = tail call ptr @realloc(ptr %dict_key_tags2116.i, i32 %dict_tag_bytes2109.i)
  store ptr %dict_key_tags2117.i, ptr %dict_key_tags_slot1672.i, align 8
  %dict_values2118.i = load ptr, ptr %dict_values_slot1673.i, align 8
  %dict_values2119.i = tail call ptr @realloc(ptr %dict_values2118.i, i32 %dict_value_bytes2108.i)
  store ptr %dict_values2119.i, ptr %dict_values_slot1673.i, align 8
  %dict_value_tags2120.i = load ptr, ptr %dict_value_tags_slot1674.i, align 8
  %dict_value_tags2121.i = tail call ptr @realloc(ptr %dict_value_tags2120.i, i32 %dict_tag_bytes2109.i)
  store ptr %dict_value_tags2121.i, ptr %dict_value_tags_slot1674.i, align 8
  store i32 %dict_capacity_doubled2107.i, ptr %dict_capacity_ptr1666.i, align 4
  br label %dict_grow_after2106.i

dict_grow_after2106.i:                            ; preds = %dict_grow2105.i, %dict_find_after2079.i
  %dict_store_index2122.i = select i1 %dict_not_found2101.i, i32 %dict_len2074.i, i32 %dict_find_next_result20972666.lcssa.i
  %dict_key_values_base2124.i = load ptr, ptr %dict_key_values_slot1671.i, align 8
  %119 = sext i32 %dict_store_index2122.i to i64
  %dict_key_value_ptr2125.i = getelementptr inbounds double, ptr %dict_key_values_base2124.i, i64 %119
  store double 1.000000e+00, ptr %dict_key_value_ptr2125.i, align 8
  %dict_key_tags_base2127.i = load ptr, ptr %dict_key_tags_slot1672.i, align 8
  %dict_key_tag_ptr2128.i = getelementptr inbounds i32, ptr %dict_key_tags_base2127.i, i64 %119
  store i32 4, ptr %dict_key_tag_ptr2128.i, align 4
  %dict_values_base2130.i = load ptr, ptr %dict_values_slot1673.i, align 8
  %dict_value_ptr2131.i = getelementptr inbounds double, ptr %dict_values_base2130.i, i64 %119
  store double 8.000000e+00, ptr %dict_value_ptr2131.i, align 8
  %dict_value_tags_base2133.i = load ptr, ptr %dict_value_tags_slot1674.i, align 8
  %dict_value_tag_ptr2134.i = getelementptr inbounds i32, ptr %dict_value_tags_base2133.i, i64 %119
  store i32 0, ptr %dict_value_tag_ptr2134.i, align 4
  %dict_len_inc2135.i = zext i1 %dict_not_found2101.i to i32
  %dict_next_len2136.i = add i32 %dict_len2074.i, %dict_len_inc2135.i
  store i32 %dict_next_len2136.i, ptr %dict_length_ptr1665.i, align 4
  %dict_find_keep_going21692674.not.i = icmp eq i32 %dict_next_len2136.i, 0
  br i1 %dict_find_keep_going21692674.not.i, label %dict_find_after2167.i, label %dict_find_body2166.i.preheader

dict_find_body2166.i.preheader:                   ; preds = %dict_grow_after2106.i
  %120 = add i32 %dict_len2074.i, %dict_len_inc2135.i
  %xtraiter67 = and i32 %dict_next_len2136.i, 1
  %121 = icmp eq i32 %120, 1
  br i1 %121, label %dict_find_after2167.i.loopexit.unr-lcssa, label %dict_find_body2166.i.preheader.new

dict_find_body2166.i.preheader.new:               ; preds = %dict_find_body2166.i.preheader
  %unroll_iter70 = and i32 %dict_next_len2136.i, -2
  br label %dict_find_body2166.i

dict_find_body2166.i:                             ; preds = %dict_find_body2166.i, %dict_find_body2166.i.preheader.new
  %dict_find_next218726722676.i = phi i32 [ 0, %dict_find_body2166.i.preheader.new ], [ %dict_find_next2187.i.1, %dict_find_body2166.i ]
  %dict_find_next_result218526732675.i = phi i32 [ -1, %dict_find_body2166.i.preheader.new ], [ %dict_find_next_result2185.i.1, %dict_find_body2166.i ]
  %niter71 = phi i32 [ 0, %dict_find_body2166.i.preheader.new ], [ %niter71.next.1, %dict_find_body2166.i ]
  %dict_find_not_found_yet2172.i = icmp eq i32 %dict_find_next_result218526732675.i, -1
  %122 = sext i32 %dict_find_next218726722676.i to i64
  %dict_key_value_ptr2175.i = getelementptr inbounds double, ptr %dict_key_values_base2124.i, i64 %122
  %dict_key_value2176.i = load double, ptr %dict_key_value_ptr2175.i, align 8
  %dict_key_tag_ptr2179.i = getelementptr inbounds i32, ptr %dict_key_tags_base2127.i, i64 %122
  %dict_key_tag2180.i = load i32, ptr %dict_key_tag_ptr2179.i, align 4
  %value_tag_eq2181.i = icmp eq i32 %dict_key_tag2180.i, 4
  %value_eq2182.i = fcmp oeq double %dict_key_value2176.i, 1.000000e+00
  %runtime_eq2183.i = and i1 %value_eq2182.i, %value_tag_eq2181.i
  %dict_find_should_store2184.i = and i1 %dict_find_not_found_yet2172.i, %runtime_eq2183.i
  %dict_find_next_result2185.i = select i1 %dict_find_should_store2184.i, i32 %dict_find_next218726722676.i, i32 %dict_find_next_result218526732675.i
  %dict_find_next2187.i = or disjoint i32 %dict_find_next218726722676.i, 1
  %dict_find_not_found_yet2172.i.1 = icmp eq i32 %dict_find_next_result2185.i, -1
  %123 = sext i32 %dict_find_next2187.i to i64
  %dict_key_value_ptr2175.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2124.i, i64 %123
  %dict_key_value2176.i.1 = load double, ptr %dict_key_value_ptr2175.i.1, align 8
  %dict_key_tag_ptr2179.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2127.i, i64 %123
  %dict_key_tag2180.i.1 = load i32, ptr %dict_key_tag_ptr2179.i.1, align 4
  %value_tag_eq2181.i.1 = icmp eq i32 %dict_key_tag2180.i.1, 4
  %value_eq2182.i.1 = fcmp oeq double %dict_key_value2176.i.1, 1.000000e+00
  %runtime_eq2183.i.1 = and i1 %value_eq2182.i.1, %value_tag_eq2181.i.1
  %dict_find_should_store2184.i.1 = and i1 %dict_find_not_found_yet2172.i.1, %runtime_eq2183.i.1
  %dict_find_next_result2185.i.1 = select i1 %dict_find_should_store2184.i.1, i32 %dict_find_next2187.i, i32 %dict_find_next_result2185.i
  %dict_find_next2187.i.1 = add nuw i32 %dict_find_next218726722676.i, 2
  %niter71.next.1 = add i32 %niter71, 2
  %niter71.ncmp.1.not = icmp eq i32 %niter71.next.1, %unroll_iter70
  br i1 %niter71.ncmp.1.not, label %dict_find_after2167.i.loopexit.unr-lcssa, label %dict_find_body2166.i

dict_find_after2167.i.loopexit.unr-lcssa:         ; preds = %dict_find_body2166.i, %dict_find_body2166.i.preheader
  %dict_find_next_result2185.i.lcssa.ph = phi i32 [ undef, %dict_find_body2166.i.preheader ], [ %dict_find_next_result2185.i.1, %dict_find_body2166.i ]
  %dict_find_next218726722676.i.unr = phi i32 [ 0, %dict_find_body2166.i.preheader ], [ %dict_find_next2187.i.1, %dict_find_body2166.i ]
  %dict_find_next_result218526732675.i.unr = phi i32 [ -1, %dict_find_body2166.i.preheader ], [ %dict_find_next_result2185.i.1, %dict_find_body2166.i ]
  %lcmp.mod68.not = icmp eq i32 %xtraiter67, 0
  br i1 %lcmp.mod68.not, label %dict_find_after2167.i, label %dict_find_body2166.i.epil

dict_find_body2166.i.epil:                        ; preds = %dict_find_after2167.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2172.i.epil = icmp eq i32 %dict_find_next_result218526732675.i.unr, -1
  %124 = sext i32 %dict_find_next218726722676.i.unr to i64
  %dict_key_value_ptr2175.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2124.i, i64 %124
  %dict_key_value2176.i.epil = load double, ptr %dict_key_value_ptr2175.i.epil, align 8
  %dict_key_tag_ptr2179.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2127.i, i64 %124
  %dict_key_tag2180.i.epil = load i32, ptr %dict_key_tag_ptr2179.i.epil, align 4
  %value_tag_eq2181.i.epil = icmp eq i32 %dict_key_tag2180.i.epil, 4
  %value_eq2182.i.epil = fcmp oeq double %dict_key_value2176.i.epil, 1.000000e+00
  %runtime_eq2183.i.epil = and i1 %value_eq2182.i.epil, %value_tag_eq2181.i.epil
  %dict_find_should_store2184.i.epil = and i1 %dict_find_not_found_yet2172.i.epil, %runtime_eq2183.i.epil
  %dict_find_next_result2185.i.epil = select i1 %dict_find_should_store2184.i.epil, i32 %dict_find_next218726722676.i.unr, i32 %dict_find_next_result218526732675.i.unr
  br label %dict_find_after2167.i

dict_find_after2167.i:                            ; preds = %dict_find_body2166.i.epil, %dict_find_after2167.i.loopexit.unr-lcssa, %dict_grow_after2106.i
  %dict_find_next_result21852673.lcssa.i = phi i32 [ -1, %dict_grow_after2106.i ], [ %dict_find_next_result2185.i.lcssa.ph, %dict_find_after2167.i.loopexit.unr-lcssa ], [ %dict_find_next_result2185.i.epil, %dict_find_body2166.i.epil ]
  %125 = sext i32 %dict_find_next_result21852673.lcssa.i to i64
  %dict_value_ptr2191.i = getelementptr inbounds double, ptr %dict_values_base2130.i, i64 %125
  %dict_value_tag_ptr2194.i = getelementptr inbounds i32, ptr %dict_value_tags_base2133.i, i64 %125
  %dict_value2195.i = load double, ptr %dict_value_ptr2191.i, align 8
  %dict_value_tag2196.i = load i32, ptr %dict_value_tag_ptr2194.i, align 4
  switch i32 %dict_value_tag2196.i, label %print_number2212.i [
    i32 1, label %print_bool2207.i
    i32 5, label %print_list2209.i
    i32 7, label %print_tuple2210.i
    i32 6, label %print_dict2211.i
    i32 4, label %print_string2208.i
  ]

print_bool2207.i:                                 ; preds = %dict_find_after2167.i
  %bool_true2223.i = fcmp ueq double %dict_value2195.i, 0.000000e+00
  br i1 %bool_true2223.i, label %print_false2225.i, label %print_true2224.i

print_string2208.i:                               ; preds = %dict_find_after2167.i
  %string_id2228.i = fptoui double %dict_value2195.i to i32
  switch i32 %string_id2228.i, label %py_main.exit [
    i32 0, label %print_string_02230.i
    i32 1, label %print_string_12231.i
  ]

print_list2209.i:                                 ; preds = %dict_find_after2167.i
  %putchar2536.i = tail call i32 @putchar(i32 91)
  %list_len_id2235.i = fptoui double %dict_value2195.i to i32
  %126 = sext i32 %list_len_id2235.i to i64
  %list_length_ptr2236.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %126
  %list_len2237.i = load i32, ptr %list_length_ptr2236.i, align 4
  %print_list_keep_going22432683.not.i = icmp eq i32 %list_len2237.i, 0
  br i1 %print_list_keep_going22432683.not.i, label %print_list_after2241.i, label %print_list_body2240.lr.ph.i

print_list_body2240.lr.ph.i:                      ; preds = %print_list2209.i
  %list_value_base_slot2250.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %126
  %list_value_base2251.peel.i = load ptr, ptr %list_value_base_slot2250.i, align 8
  %list_value2256.peel.i = load double, ptr %list_value_base2251.peel.i, align 8
  %print_inline_number_call2258.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2256.peel.i)
  %print_list_keep_going2243.peel.not.i = icmp eq i32 %list_len2237.i, 1
  br i1 %print_list_keep_going2243.peel.not.i, label %print_list_after2241.i, label %print_list_body2240.i

print_tuple2210.i:                                ; preds = %dict_find_after2167.i
  %putchar2532.i = tail call i32 @putchar(i32 40)
  %list_len_id2263.i = fptoui double %dict_value2195.i to i32
  %127 = sext i32 %list_len_id2263.i to i64
  %list_length_ptr2264.i = getelementptr inbounds [256 x i32], ptr @pyib_list_lengths, i64 0, i64 %127
  %list_len2265.i = load i32, ptr %list_length_ptr2264.i, align 4
  %cond2713.i = icmp eq i32 %list_len2265.i, 0
  br i1 %cond2713.i, label %print_tuple_close2290.i, label %print_list_body2268.lr.ph.i

print_list_body2268.lr.ph.i:                      ; preds = %print_tuple2210.i
  %list_value_base_slot2278.i = getelementptr inbounds [256 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %127
  %list_value_base2279.peel.i = load ptr, ptr %list_value_base_slot2278.i, align 8
  %list_value2284.peel.i = load double, ptr %list_value_base2279.peel.i, align 8
  %print_inline_number_call2286.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2284.peel.i)
  %cond2714.i = icmp eq i32 %list_len2265.i, 1
  br i1 %cond2714.i, label %print_tuple_single_comma2289.i, label %print_list_body2268.i

print_dict2211.i:                                 ; preds = %dict_find_after2167.i
  %putchar2529.i = tail call i32 @putchar(i32 123)
  %dict_len_id2295.i = fptoui double %dict_value2195.i to i32
  %128 = sext i32 %dict_len_id2295.i to i64
  %dict_length_ptr2296.i = getelementptr inbounds [256 x i32], ptr @pyib_dict_lengths, i64 0, i64 %128
  %dict_len2297.i = load i32, ptr %dict_length_ptr2296.i, align 4
  %print_dict_keep_going23042679.not.i = icmp eq i32 %dict_len2297.i, 0
  br i1 %print_dict_keep_going23042679.not.i, label %print_dict_after2302.i, label %print_dict_body2301.lr.ph.i

print_dict_body2301.lr.ph.i:                      ; preds = %print_dict2211.i
  %dict_key_values_slot2310.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %128
  %dict_values_slot2318.i = getelementptr inbounds [256 x ptr], ptr @pyib_dict_values, i64 0, i64 %128
  %dict_key_values_base2311.peel.i = load ptr, ptr %dict_key_values_slot2310.i, align 8
  %print_dict_key2313.peel.i = load double, ptr %dict_key_values_base2311.peel.i, align 8
  %dict_values_base2319.peel.i = load ptr, ptr %dict_values_slot2318.i, align 8
  %print_dict_value2321.peel.i = load double, ptr %dict_values_base2319.peel.i, align 8
  %print_inline_number_call2326.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key2313.peel.i)
  %print_dict_colon2327.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call2328.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value2321.peel.i)
  %print_dict_keep_going2304.peel.not.i = icmp eq i32 %dict_len2297.i, 1
  br i1 %print_dict_keep_going2304.peel.not.i, label %print_dict_after2302.i, label %print_dict_body2301.i

print_number2212.i:                               ; preds = %dict_find_after2167.i
  %print_number_call2332.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value2195.i)
  br label %py_main.exit

print_true2224.i:                                 ; preds = %print_bool2207.i
  %puts2540.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %py_main.exit

print_false2225.i:                                ; preds = %print_bool2207.i
  %puts2539.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %py_main.exit

print_string_02230.i:                             ; preds = %print_string2208.i
  %puts2528.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %py_main.exit

print_string_12231.i:                             ; preds = %print_string2208.i
  %puts2527.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %py_main.exit

print_list_body2240.i:                            ; preds = %print_list_body2240.lr.ph.i, %print_list_body2240.i
  %storemerge25372684.i = phi i32 [ %print_list_next2260.i, %print_list_body2240.i ], [ 1, %print_list_body2240.lr.ph.i ]
  %print_list_comma_call2248.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base2251.i = load ptr, ptr %list_value_base_slot2250.i, align 8
  %129 = sext i32 %storemerge25372684.i to i64
  %list_value_ptr2252.i = getelementptr inbounds double, ptr %list_value_base2251.i, i64 %129
  %list_value2256.i = load double, ptr %list_value_ptr2252.i, align 8
  %print_inline_number_call2258.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2256.i)
  %print_list_next2260.i = add nuw i32 %storemerge25372684.i, 1
  %print_list_keep_going2243.i = icmp ult i32 %print_list_next2260.i, %list_len2237.i
  br i1 %print_list_keep_going2243.i, label %print_list_body2240.i, label %print_list_after2241.i, !llvm.loop !17

print_list_after2241.i:                           ; preds = %print_list_body2240.i, %print_list_body2240.lr.ph.i, %print_list2209.i
  %puts2538.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %py_main.exit

print_list_body2268.i:                            ; preds = %print_list_body2268.lr.ph.i, %print_list_body2268.i
  %storemerge25332682.i = phi i32 [ %print_list_next2288.i, %print_list_body2268.i ], [ 1, %print_list_body2268.lr.ph.i ]
  %print_list_comma_call2276.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base2279.i = load ptr, ptr %list_value_base_slot2278.i, align 8
  %130 = sext i32 %storemerge25332682.i to i64
  %list_value_ptr2280.i = getelementptr inbounds double, ptr %list_value_base2279.i, i64 %130
  %list_value2284.i = load double, ptr %list_value_ptr2280.i, align 8
  %print_inline_number_call2286.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2284.i)
  %print_list_next2288.i = add nuw i32 %storemerge25332682.i, 1
  %print_list_keep_going2271.i = icmp ult i32 %print_list_next2288.i, %list_len2265.i
  br i1 %print_list_keep_going2271.i, label %print_list_body2268.i, label %print_tuple_close2290.i, !llvm.loop !18

print_tuple_single_comma2289.i:                   ; preds = %print_list_body2268.lr.ph.i
  %putchar2534.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2290.i

print_tuple_close2290.i:                          ; preds = %print_list_body2268.i, %print_tuple_single_comma2289.i, %print_tuple2210.i
  %puts2535.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %py_main.exit

print_dict_body2301.i:                            ; preds = %print_dict_body2301.lr.ph.i, %print_dict_body2301.i
  %storemerge25302680.i = phi i32 [ %print_dict_next2330.i, %print_dict_body2301.i ], [ 1, %print_dict_body2301.lr.ph.i ]
  %print_dict_comma_call2309.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base2311.i = load ptr, ptr %dict_key_values_slot2310.i, align 8
  %131 = sext i32 %storemerge25302680.i to i64
  %dict_key_value_ptr2312.i = getelementptr inbounds double, ptr %dict_key_values_base2311.i, i64 %131
  %print_dict_key2313.i = load double, ptr %dict_key_value_ptr2312.i, align 8
  %dict_values_base2319.i = load ptr, ptr %dict_values_slot2318.i, align 8
  %dict_value_ptr2320.i = getelementptr inbounds double, ptr %dict_values_base2319.i, i64 %131
  %print_dict_value2321.i = load double, ptr %dict_value_ptr2320.i, align 8
  %print_inline_number_call2326.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key2313.i)
  %print_dict_colon2327.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call2328.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value2321.i)
  %print_dict_next2330.i = add nuw i32 %storemerge25302680.i, 1
  %print_dict_keep_going2304.i = icmp ult i32 %print_dict_next2330.i, %dict_len2297.i
  br i1 %print_dict_keep_going2304.i, label %print_dict_body2301.i, label %print_dict_after2302.i, !llvm.loop !19

print_dict_after2302.i:                           ; preds = %print_dict_body2301.i, %print_dict_body2301.lr.ph.i, %print_dict2211.i
  %puts2531.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_string2208.i, %print_number2212.i, %print_true2224.i, %print_false2225.i, %print_string_02230.i, %print_string_12231.i, %print_list_after2241.i, %print_tuple_close2290.i, %print_dict_after2302.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
!7 = distinct !{!7, !1}
!8 = distinct !{!8, !1}
!9 = distinct !{!9, !1}
!10 = distinct !{!10, !1}
!11 = distinct !{!11, !1}
!12 = distinct !{!12, !1}
!13 = distinct !{!13, !1}
!14 = distinct !{!14, !1}
!15 = distinct !{!15, !1}
!16 = distinct !{!16, !1}
!17 = distinct !{!17, !1}
!18 = distinct !{!18, !1}
!19 = distinct !{!19, !1}
